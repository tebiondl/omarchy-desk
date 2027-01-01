"""Read known 0.1 settings without executing arbitrary Lua."""
import json
import re
from .catalog import CONFIG, profile, resolve, setting, toggle


def current(d, receipt):
    raw = d.read(CONFIG)
    if raw is not None:
        return resolve(json.loads(raw))
    if receipt.get("format") == 2:
        return resolve(receipt["config"])
    if not receipt:
        return profile("minimal")
    data = profile("classic")
    # Freeze the historical defaults in effect for the installed source.
    source = (d.read(d.DATA / "src/hypr/terminals.lua") or b"").decode()
    titles = d.read(d.DATA / "src/hypr/titlebars.lua") or b""
    values = {}
    text = (d.read(d.OPTIONS) or b"return {}").decode()
    text = re.sub(r"--[^\n]*", "", text)
    match = re.fullmatch(r"\s*return\s*\{(.*)\}\s*", text, re.S)
    d.check(match, "Custom options.lua. Review and supply config.json explicitly.")
    for row in match[1].split(","):
        if not row.strip():
            continue
        m = re.fullmatch(r'''\s*(\w+)\s*=\s*(true|false|nil|"[^"\\]*"|'[^'\\]*')\s*''', row)
        d.check(m, "Cannot safely import custom options.lua. Supply config.json explicitly.")
        key, value = m.groups()
        values[key] = {"true": True, "false": False, "nil": None}.get(value, value[1:-1])
    known = {"mouse", "desktopKeys", "memory", "touchpad", "terminalTabs", "fileTabs",
             "bambuTooltips", "borders", "shortcuts", "mediaDevice", "launchDevice", "volumeDevice"}
    d.check(not set(values) - known, "Unknown custom Lua preferences. Review migration manually.")
    for key, feature in {"mouse": "windows.focus", "desktopKeys": "input.shortcuts",
                         "memory": "windows.memory", "touchpad": "input.touchpad",
                         "terminalTabs": "apps.terminal.tabs", "fileTabs": "apps.folio.tabs",
                         "bambuTooltips": "apps.bambu.tooltips"}.items():
        prior = (key == "terminalTabs" and bool(source) or key == "fileTabs" and "desk-files" in source
                 or key == "bambuTooltips" and b"desk-bambu-tooltip" in titles)
        toggle(data, feature, bool(values.get(key, prior)))
    for key in ("windows.resize", "windows.magnets"):
        toggle(data, key, bool(values.get("borders")))
    setting(data, "windows.snap.keyboard", json.dumps(bool(values.get("shortcuts"))))
    for key in ("mediaDevice", "launchDevice", "volumeDevice"):
        if values.get(key):
            toggle(data, "input.media", True)
            setting(data, "input.media." + key, values[key])
    cfg = json.loads(d.read(d.SHELL))
    widget = next(((sec, x) for sec, items in cfg["bar"]["layout"].items()
                   for x in items if x["id"] == d.WIDGET), None)
    if widget:
        sec, w = widget
        setting(data, "taskbar.section", sec)
        setting(data, "taskbar.previews", json.dumps(w.get("previews", True)))
        toggle(data, "oled.bar", w.get("oledCare", True))
        for key in ("desktop.menu", "desktop.doubleClick"):
            toggle(data, key, w.get("desktopMenu", True))
    if receipt.get("replace"):
        setting(data, "taskbar.replace", receipt["replace"])
    setting(data, "bar.position.position", cfg["bar"]["position"])
    setting(data, "dock.visibility.visibility", cfg["dock"].get("visibility", "first-app"))
    if d.read(d.LAYOUT) != d.FLOAT.encode():
        toggle(data, "windows.floating", False)
    hidden = (d.read(CONFIG.parent / "hidden-titlebars") or b"").decode().splitlines()
    for app, cls in d.BARS.items():
        if cls in hidden:
            toggle(data, "apps." + app + ".controls", True)
    return resolve(data)


def external(d):
    result = []
    lua = (d.read(d.LUA) or b"").decode()
    for ref in ("hypr.desk-tabs", "hypr.desk-titlebars", "hypr.stable-windows",
                "hypr.maximize-history", "hypr.desk-oled"):
        if f'require("{ref}")' in lua:
            result.append(ref)
    shell = json.loads(d.read(d.SHELL) or b"{}")
    for items in shell.get("bar", {}).get("layout", {}).values():
        result.extend(w["id"] for w in items if w["id"].endswith((".tasks", ".tray"))
                      and w["id"] not in ("omarchy.tray", "desk.tray"))
    for name, p in (("folio-cmd", d.FOLIO_STATE), ("bambu-scale", d.BAMBU_STATE),
                    ("browser", d.BROWSER_STATE), ("pixel-shift", d.SHIFT_RECEIPT)):
        if d.read(p):
            result.append(name)
    return result
