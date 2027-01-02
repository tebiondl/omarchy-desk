"""Compose only the resources selected by this installation."""
import json
import re
from .catalog import APPS


def location(layout, name):
    return [(sec, i, w) for sec, items in layout.items() for i, w in enumerate(items) if w["id"] == name]


def shell(d, text, a, plugins):
    cfg = json.loads(text)
    d.check(cfg.get("version") == 1, "Unsupported shell.json schema")
    bar, dock = cfg["bar"], cfg["dock"]
    layout = bar["layout"]
    resources = {"widgets": [], "fields": [], "service": "desk.desktop" in plugins}
    for key, group, field in (("bar.position", "bar", "position"), ("dock.visibility", "dock", "visibility")):
        if key in a:
            cfg[group][field] = a[key][field]
            resources["fields"].append([group, field])
    for key, name in (("taskbar", d.WIDGET), ("tray.apps", "desk.tray")):
        if key not in a:
            continue
        opts = dict(a[key])
        target = opts.pop("replace", "omarchy.tray")
        section = opts.pop("section", None)
        matches = location(layout, target) if target else []
        d.check(not location(layout, name), "Unmanaged widget: " + name)
        d.check(len(matches) == 1 or (not matches and target in ("", "omarchy.workspaces")),
                f"Expected one {target}. Existing custom widgets are protected.")
        d.check(bar["position"] in ("bottom", "top"), f"{key} requires a horizontal bar")
        if matches:
            prev, index, original = matches[0]
            layout[prev].pop(index)
        else:
            prev, index, original = section, 1, None
        section = section or prev
        if key == "taskbar":
            opts["forcedTitles"] = [APPS["desk/" + app]["classes"][0] for app in ("bambu", "chatgpt")
                                    if "apps." + app + ".controls" in a]
            opts.update(oledCare="oled.bar" in a, titles="windows.titles" in a, **a.get("oled.bar", {}))
        else:
            opts = {**original, **opts}
        entry = dict(opts, id=name)
        layout[section].insert(index if section == prev else len(layout[section]), entry)
        resources["widgets"].append(dict(id=name, section=prev, index=index, original=original))
    if resources["service"]:
        items = cfg.setdefault("plugins", [])
        d.check(not any(p.get("id") == "desk.desktop" for p in items), "Unmanaged desk.desktop")
        items.append({"id": "desk.desktop"})
    if dock.get("visibility") == "off" and ("dock.visibility" in a or "taskbar" in a):
        d.check(location(layout, d.WIDGET) or any(w["id"].endswith(".tasks") for v in layout.values() for w in v),
                "Keep a dock or taskbar to restore minimized windows")
    return d.encode(cfg), resources


def undo_shell(d, text, saved):
    new, orig, installed = (json.loads(x) for x in (text, saved["original"], saved["installed"]))
    res = saved["resources"]
    for group, field in res["fields"]:
        if new[group].get(field) == installed[group][field]:
            if field in orig[group]:
                new[group][field] = orig[group][field]
            else:
                new[group].pop(field, None)
    layout = new["bar"]["layout"]
    for item in reversed(res["widgets"]):
        matches = location(layout, item["id"])
        for section, i, w in reversed(matches):
            del layout[section][i]
        old = item["original"]
        if old and not location(layout, old["id"]):
            if item["id"] == "desk.tray" and matches:
                for key in ("pinned", "hidden"):
                    if key in matches[0][2]:
                        old[key] = matches[0][2][key]
            # Other widgets may have moved since installation. Restore the
            # replaced widget in place when it still belongs to this section.
            index = item["index"]
            if len(matches) == 1 and matches[0][0] == item["section"]:
                index = matches[0][1]
            layout[item["section"]].insert(index, old)
    if res["service"]:
        new["plugins"] = [p for p in new.get("plugins", []) if p.get("id") != "desk.desktop"]
        if not new["plugins"] and "plugins" not in orig:
            new.pop("plugins")
    return d.encode(new)


def baseline(d, path, text, saved):
    if not saved:
        return text
    if text in (saved["installed"], saved["original"], None):
        return saved["original"]
    if path == d.SHELL and json.loads(text) == json.loads(saved["installed"]):
        return saved["original"]
    if path == d.LAYOUT:
        return text
    stock = d.SYSTEM / "config" / path.relative_to(".config")
    if stock.is_file() and text == stock.read_text():
        return text
    if path == d.SHELL and "resources" in saved:
        return undo_shell(d, text, saved)
    if path == d.LUA and saved.get("shift"):
        text = text.replace(d.SHIFT_BLOCK, "", 1)
    return d.undo(path, text, saved)


def compose(d, changes, old, a, plugins, need_lua):
    result = {}
    previous = old.get("shared", {})
    for path, enabled in ((d.LAYOUT, "windows.floating" in a),
                          (d.SHELL, bool(plugins or {"dock.visibility", "bar.position"} & a.keys())),
                          (d.LUA, need_lua or "oled.screen" in a)):
        saved = previous.get(str(path))
        if not enabled and not saved:
            continue
        raw = d.read(path)
        text = raw.decode() if raw is not None else None
        original = baseline(d, path, text, saved)
        record = {"original": original}
        if enabled and saved and text != saved["installed"] and original == text and text != saved["original"]:
            stock = d.SYSTEM / "config" / path.relative_to(".config") if path != d.LAYOUT else None
            if path == d.LAYOUT:
                d.check(text is None, "Edited layout. Disable windows.floating to preserve it.")
            elif path == d.LUA:
                d.check(stock.is_file() and text == stock.read_text(), "Review edited Desk imports")
        if not enabled:
            new = original
        elif path == d.LAYOUT:
            d.check(not original or re.fullmatch(r'\s*o\.workspace_mode\(\{\s*default\s*=\s*"(floating|dwindle|scrolling)"\s*\}\)\s*', original),
                    "Custom workspace layout. Review manually.")
            new = d.FLOAT
        elif path == d.SHELL:
            new, record["resources"] = shell(d, original, a, plugins)
            # Preserve the shell's own formatting and avoid restarting widgets
            # when only an unrelated feature changed.
            if text and json.loads(text) == json.loads(new):
                new = text
            if saved and "resources" in saved and text and text != saved["installed"]:
                live, prior = json.loads(text), json.loads(saved["installed"])
                stock = d.SYSTEM / "config/omarchy/shell.json"
                reset = text == saved["original"] or (stock.is_file() and text == stock.read_text())
                if not reset:
                    for group, field in saved["resources"]["fields"]:
                        if [group, field] in record["resources"]["fields"]:
                            d.check(live[group].get(field) == prior[group].get(field),
                                    f"Manual change in {group}.{field}. Disable its Desk feature before updating.")
                    for widget in saved["resources"]["widgets"]:
                        name = widget["id"]
                        if name not in plugins:
                            continue
                        before = location(prior["bar"]["layout"], name)
                        now = location(live["bar"]["layout"], name)
                        def managed(entry):
                            return {k:v for k,v in entry.items() if k not in ("hidden", "pinned")}
                        d.check(len(now) == 1 and now[0][0] == before[0][0]
                                and managed(now[0][2]) == managed(before[0][2]),
                                f"Review manual changes to {name} before updating.")
        else:
            d.check(original, "Missing hyprland.lua")
            new = original
            if need_lua:
                d.check("hypr.desk." not in original, "Unmanaged Desk Lua blocks")
                workspace_rules = "windows.floating" in a or "windows.stacking" in a
                if workspace_rules or a.get("windows.snap", {}).get("drag"):
                    new = d.patch_lua(original)
                    if not workspace_rules:
                        new = new.replace(d.BEFORE, "")
                    if not a.get("windows.snap", {}).get("drag"):
                        new = new.replace(d.DISABLED, "")
                else:
                    new += d.AFTER
            if "oled.screen" in a:
                d.check("hypr.desk-oled" not in new, "Standalone pixel shift already installed")
                record["shift"] = True
                new += d.SHIFT_BLOCK
        if enabled:
            result[str(path)] = dict(record, installed=new)
        changes.add(path, new)
    return result
