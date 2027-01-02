"""Plan and apply the same file set in a single reversible transaction."""
import base64
import contextlib
import io
import json
import os
import re
import shutil
import subprocess
import tempfile
from pathlib import Path
from . import VERSION, runtime, shared
from .catalog import CAT, CONFIG, ROOT
from .migration import external

UNDO = Path(".local/state/omarchy-desk/rollback.json")
PLUGIN_DIR = Path(".config/omarchy/plugins")
NEW_TEXT_PLUGIN = Path(".local/share/folio/plugins/desk-new-text")


def sources():
    for name in ("desk", "LICENSE"):
        yield Path(name)
    for folder in ("desk_core", "profiles", "features", "apps", "scripts", "hypr", "native", "plugin", "tray", "oled"):
        for path in sorted((ROOT / folder).rglob("*")):
            if path.name != "catalog-docs.py" and path.is_file() and (path.suffix in (".py", ".json", ".lua", ".hpp", ".cpp", ".js", ".qml", ".frag", ".patch")
                                   or path.parent.name == "scripts" and not path.suffix):
                yield path.relative_to(ROOT)


def preflight(d, a, native, lua):
    for key, path in (("CONFIG", ".config"), ("DATA", ".local/share"), ("STATE", ".local/state")):
        value = os.getenv("XDG_" + key + "_HOME")
        d.check(not value or Path(value) == d.HOME / path, "Custom XDG directories are unsupported")
    tools = set()
    if "taskbar" in a:
        custom = [s for s in external(d) if s.endswith(".tasks")]
        d.check(not custom or a["taskbar"]["replace"] in custom,
                "Custom taskbar detected. Use --replace-widget ID to explicitly replace it.")
    if native:
        tools.update(["pkg-config", os.getenv("CXX", "g++"), "jq"])
        d.pkg("--exists", "hyprland", "lua", "pangocairo")
        d.check("hypr.desk-tabs" not in d.target(d.LUA).read_text(),
                "Independent desk-tabs loader detected. Preserve the existing setup. Test native modules in a clean session.")
    if "windows.stacking" in a:
        modes = (d.SYSTEM / "default/hypr/workspace-modes.lua").read_text()
        d.check(len(re.findall(r"(?m)^[ \t]+unmaximize_others\([ \t]*window[ \t]*\)[ \t]*$", modes)) == 1,
                "Incompatible workspace-modes.lua")
    if lua or "oled.screen" in a or "windows.floating" in a:
        tools.update(["Hyprland", "hyprctl", "luac"])
    if "taskbar" in a:
        tools.update(["jq", "hyprctl"])
    if a.get("tabs", {}).get("launchers"):
        tools.add("gtk-launch")
    if "tray.apps" in a:
        tools.add("patch")
        if a["tray.apps"].get("recoverIcons"):
            d.check(subprocess.run(["python3", "-c", "import dbus"], capture_output=True).returncode == 0,
                    "Install python-dbus for tray.apps.recoverIcons")
    for tool in tools:
        d.check(shutil.which(tool), f"Missing {tool}")


def snapshot(d, changes):
    contents = {}
    for path, (before, mode, new, _) in changes.items.items():
        contents[str(path)] = [base64.b64encode(before).decode() if before is not None else None,
                               mode, d.fingerprint(new) if new is not None else None]
    if contents:
        changes.add(UNDO, d.encode(contents), 0o600)


def rollback(d):
    saved = json.loads(d.read(UNDO) or b"{}")
    d.check(saved, "No operation to roll back")
    changes = d.Changes()
    for path, (data, mode, digest) in saved.items():
        raw = d.read(path)
        d.check((d.fingerprint(raw) if raw is not None else None) == digest, f"Edited since apply: {path}")
        changes.add(Path(path), base64.b64decode(data) if data is not None else None, mode)
    changes.add(UNDO, None)
    changes.commit(d.verify if d.LUA in changes.items else None)


def folio_settings(a):
    # The path bar and empty-space menu share one Qt launcher.
    if a.get("apps.folio.newText", {}).get("background"):
        return dict(a.get("apps.folio.path", {"blankClick": False, "terminal": False}), newText=True)
    return a.get("apps.folio.path")


def app_changes(d, changes, old, a, record, builds, preview):
    if folio_settings(a) is not None:
        d.check(old.get("folioSource") or not d.read(d.FOLIO_STATE),
                "Folio already managed by a standalone command. Disable it explicitly before adopting.")
        record["folioSource"] = d.fingerprint((ROOT / "native/folio_cmd.cpp").read_bytes() +
                                             (ROOT / "scripts/folio").read_bytes())
        if (old.get("folioSource") != record["folioSource"] or not d.read(d.FOLIO_PLUGIN)
                or not d.read(d.FOLIO)):
            builds.append(str(d.FOLIO_PLUGIN))
            d.folio_cmd("on", changes, preview=preview)
    elif old.get("folioSource"):
        d.folio_cmd("off", changes)

    managed = {k for k, v in old.get("config", {}).get("features", {}).items() if v["enabled"]}
    for key, state, op in (("apps.bambu.scale", d.BAMBU_STATE, d.bambu_scale),
                           ("apps.browser.links", d.BROWSER_STATE, d.browser_links)):
        if key not in managed and key not in a:
            continue
        d.check(key in managed or not d.read(state),
                f"{key} already managed by a standalone command. Disable it explicitly before adopting.")
        action = a[key].get("scale", "on") if key in a else "off"
        with contextlib.redirect_stdout(io.StringIO()):
            op(action, changes)


def files_for(d, a, outputs, native, lua):
    files = {}

    def add(path, data, mode=0o600):
        files[path] = (data, mode)

    for rel in sources():
        add(d.DATA / "src" / rel, (ROOT / rel).read_bytes(),
            0o700 if rel.name == "desk" or rel.parent.name == "scripts" else 0o600)
    if a:
        add(d.HOOK, (ROOT / "scripts/post-update").read_bytes(), 0o700)
    for name, items in outputs.items():
        for path, data in items.items():
            add(PLUGIN_DIR / name / path, data)
    if lua:
        for path in (ROOT / "hypr").glob("*.lua"):
            if path.name != "options.lua":
                add(d.OPTIONS.parent / path.name, path.read_bytes())
        add(d.OPTIONS, runtime.options(a, native))
        subprocess.run(["luac", "-p", "-"], input=files[d.OPTIONS][0], check=True)
    for script, used in (("desk-titlebar", "windows.titles" in a),
                         ("desk-tray-recover", a.get("tray.apps", {}).get("recoverIcons")),
                         ("desktop-action", "desk.desktop" in outputs),
                         ("omarchy-hyprland-window-minimize", native or "taskbar" in a)):
        if used:
            add(d.DATA / "bin" / script, (ROOT / "scripts" / script).read_bytes(), 0o700)
    if "oled.screen" in a:
        for path, data in d.shift_files().items():
            if path.suffix == ".lua":
                data = data.replace(b"local interval = 240", f'local interval = {a["oled.screen"]["seconds"]}'.encode())
            add(path, data)
    prefs = folio_settings(a)
    if prefs is not None:
        add(d.DATA / "apps/folio/settings.json", d.encode(prefs).encode())
    if "apps.folio.newText" in a:
        source = ROOT / "features/apps.folio.newText/plugin"
        for name in ("create.py", "i18n/en.json", "i18n/es.json", "manifest.json"):
            add(NEW_TEXT_PLUGIN / name, (source / name).read_bytes(), 0o700 if name == "create.py" else 0o600)
    return files


def prepare(d, old, data, preview=True, remove=False, rebuild=False):
    a = {} if remove else {k: v["settings"] for k, v in data["features"].items() if v["enabled"]}
    engines = {CAT[k]["engine"] for k in a}
    native = "native" in engines
    lua = native or "lua" in engines or "taskbar" in a or "windows.floating" in a
    if not remove:
        preflight(d, a, native, lua)
    outputs = runtime.plugins(d, a)
    configs, changes = d.Changes(), d.Changes()
    if old and "taskbar" not in a and d.WIDGET in (old.get("shared", {}).get(str(d.SHELL), {}).get("installed") or ""):
        if os.getenv("HYPRLAND_INSTANCE_SIGNATURE"):
            windows = json.loads(subprocess.check_output(["hyprctl", "-j", "clients"], timeout=4))
            d.check(not any(w.get("workspace", {}).get("name") == "special:minimized" for w in windows),
                    "Restore minimized windows before removing the taskbar.")
    record = dict(format=2, version=VERSION, config=data, files={})
    record["shared"] = shared.compose(d, configs, old, a, outputs, lua)
    files = {} if remove else files_for(d, a, outputs, native, lua)
    previous = old.get("files", {})
    warnings = []
    builds = []
    if native:
        path = d.DATA / f"desk-{d.version()}.so"
        header = runtime.header(a)
        inputs = {rel: value for rel, (value, _) in sorted(files.items()) if rel.parent.name == "native"}
        record["nativeSource"] = d.fingerprint(header.encode() + b"".join(
            value for rel, value in inputs.items() if rel.stem != "folio_cmd"))
        unchanged = old.get("nativeSource") == record["nativeSource"]
        if not unchanged and old.get("nativeSource"):
            # Older receipts counted Folio's separate Qt plugin as part of Hyprland.
            unchanged = old["nativeSource"] == d.fingerprint(header.encode() + b"".join(
                (d.read(rel) or b"") if rel.stem == "folio_cmd" else value for rel, value in inputs.items()))
        existing = d.read(path)
        if rebuild or not existing or not unchanged:
            builds.append(str(path))
            if not preview:
                with tempfile.TemporaryDirectory() as work:
                    existing = d.build(Path(work), header).read_bytes()
        files[path] = (existing or b"", 0o700)
    for path, (content, mode) in files.items():
        raw = d.read(path)
        migrate = path == d.OPTIONS and old and old.get("format") != 2
        d.check(raw is None or migrate or previous.get(str(path)) == d.fingerprint(raw),
                f"Refusing to overwrite {path}")
        changes.add(path, content, mode)
        record["files"][str(path)] = d.fingerprint(content)
    app_changes(d, changes, old, a, record, builds, preview)
    if not remove:
        changes.add(CONFIG, d.encode(data))
    changes.items.update(configs.items)
    for rel, digest in previous.items():
        if Path(rel) not in files:
            raw = d.read(rel)
            if raw is not None and d.fingerprint(raw) != digest:
                warnings.append("Keeping edited file " + rel)
            else:
                changes.add(Path(rel), None)
    if remove:
        changes.add(d.STATE / "last-installation.json", d.encode(old))
    changes.add(d.RECEIPT, None if remove else d.encode(record))
    paths = [str(p) for p in changes.items]
    fingerprint = d.encode([record, old, d.fingerprint(d.read(CONFIG) or b""),
                            [(str(p), d.fingerprint(before or b""), mode,
                              d.fingerprint(after or b"")) for p, (before, mode, after, _) in changes.items.items()]])
    info = dict(planId=d.fingerprint(fingerprint.encode()), version=VERSION,
                enabled=sorted(a), changeCount=len(paths), files=paths, build=builds,
                previous=old.get("config", {}).get("features", {}), features=data["features"] if not remove else {},
                external=external(d), warnings=warnings,
                restart="Sign out and back in" if native or d.LUA in configs.items else "Reload affected apps")
    if str(d.FOLIO_PLUGIN) in builds:
        info["buildOutputs"] = [str(d.FOLIO), str(d.FOLIO_STATE), str(d.FOLIO_PLUGIN)]
    if d.DATA / "apps/folio/settings.json" in changes.items or str(d.FOLIO_PLUGIN) in builds:
        folio_files = {CONFIG, d.RECEIPT, d.FOLIO, d.FOLIO_STATE, d.FOLIO_PLUGIN}
        if all(p in folio_files or p.is_relative_to(d.DATA / "src") or
               p.is_relative_to(d.DATA / "apps/folio") or p.is_relative_to(NEW_TEXT_PLUGIN)
               for p in changes.items) and set(builds) <= {str(d.FOLIO_PLUGIN)}:
            info["restart"] = "Reopen Folio"
    if not paths and not builds:
        info["restart"] = "No changes"
    if "windows.floating" not in a and native:
        info["warnings"].append("Native window features operate only on compatible floating workspaces.")
    if old and old.get("format") != 2 and not remove:
        info["warnings"].append("Legacy migration. Review imported values before applying and keep a copy of options.lua.")
    return changes, info


def execute(d, old, data, remove=False, rebuild=False):
    changes, info = prepare(d, old, data, False, remove, rebuild)
    snapshot(d, changes)
    changes.commit(d.verify if d.LUA in changes.items or d.LAYOUT in changes.items or d.OPTIONS in changes.items else None)
    return info


def doctor(d, old):
    problems = []
    for rel, digest in old.get("files", {}).items():
        if d.fingerprint(d.read(rel) or b"") != digest:
            problems.append("Missing or edited: " + rel)
    if old:
        if old.get("format") == 2 and json.loads(d.read(CONFIG) or b"{}") != old["config"]:
            problems.append("Unapplied settings or missing config.json")
        bambu = old.get("config", {}).get("features", {}).get("apps.bambu.scale", {}).get("enabled")
        for enabled, state, files in ((old.get("folioSource"), d.FOLIO_STATE, [d.FOLIO, d.FOLIO_PLUGIN]),
                                      (bambu, d.BAMBU_STATE, [d.LAUNCHER, d.RUNNER])):
            if enabled:
                saved = json.loads(d.read(state) or b"{}")
                for path in files:
                    if d.fingerprint(d.read(path) or b"") != saved.get(str(path)):
                        problems.append("Missing or edited: " + str(path))
        for rel, record in old["shared"].items():
            current = (d.read(rel) or b"").decode()
            if rel == str(d.LUA):
                for block in (d.AFTER, d.BEFORE, d.SHIFT_BLOCK):
                    if block in record["installed"] and block not in current:
                        problems.append("Missing import in " + rel)
                if not problems:
                    d.verify()
            elif rel == str(d.SHELL):
                cfg = json.loads(current)
                for widget in record.get("resources", {}).get("widgets", []):
                    if not shared.location(cfg["bar"]["layout"], widget["id"]):
                        problems.append("Missing " + widget["id"])
    live = "not required"
    if old.get("nativeSource"):
        if not d.read(d.DATA / f"desk-{d.version()}.so"):
            problems.append("Native module needs rebuild")
        live = "offline"
        if os.getenv("HYPRLAND_INSTANCE_SIGNATURE"):
            run = subprocess.run(["hyprctl", "plugin", "list"], capture_output=True, timeout=5)
            live = "loaded" if b"omarchy-desk" in run.stdout else "not loaded"
    return dict(installed=bool(old), version=old.get("version"), native=live, external=external(d), problems=problems)
