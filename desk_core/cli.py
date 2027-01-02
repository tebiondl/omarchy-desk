"""One interface for interactive users and agents."""
import argparse
import json
import os
import subprocess
from . import VERSION
from .catalog import APPS, CAT, CONFIG, profile, resolve, select_variant, setting, toggle, variants
from . import install, migration


def label(value):
    if not value or not value["enabled"]:
        return "off"
    return "on " + json.dumps(value["settings"], ensure_ascii=False)


def show(args, obj):
    if args.json or not isinstance(obj, dict) or "planId" not in obj:
        print(json.dumps(obj, ensure_ascii=False, indent=2))
        return
    print("Selected:", ", ".join(obj["enabled"]) or "none")
    for key in sorted(obj["features"].keys() | obj["previous"].keys()):
        before, after = obj["previous"].get(key), obj["features"].get(key)
        if before != after:
            print(key, label(before), "→", label(after))
    print("Files changed:", obj["changeCount"])
    for name in obj["files"]:
        if ".local/share/omarchy-desk/src/" not in name:
            print(" ", name)
    if any(".local/share/omarchy-desk/src/" in name for name in obj["files"]):
        print("  .local/share/omarchy-desk/src/ (private source copy)")
    for name in obj["build"]:
        print("Build", name)
    for warning in obj["warnings"]:
        print(warning)
    if obj["external"]:
        print("External components:", ", ".join(obj["external"]))
    print(obj["restart"])


def setup(data):
    es = os.environ.get("LANG", "").startswith("es")
    print("Selecciona funciones por número" if es else "Select features by number")
    names = sorted(CAT)
    while True:
        for i, key in enumerate(names, 1):
            flag = "x" if data["features"].get(key, {}).get("enabled") else " "
            print(f"{i:2}. [{flag}] {CAT[key]['name']['es' if es else 'en']} ({key})")
        choice = input("Nº / Enter → " if es else "Number / Enter → ").strip()
        if not choice:
            return
        if not choice.isdigit() or not 1 <= int(choice) <= len(names):
            continue
        key = names[int(choice)-1]
        on = not data["features"].get(key, {}).get("enabled")
        toggle(data, key, on)
        if on:
            for dep in CAT[key]["requires"]:
                toggle(data, dep, True)
            for field, value in data["features"][key]["settings"].items():
                spec = CAT[key]["settings"][field]
                prompt = " | ".join(spec.get("enum", [])) or spec["type"]
                raw = input(f"{key}.{field} ({prompt}) [{json.dumps(value)}] ").strip()
                if raw:
                    setting(data, key + "." + field, raw)


def arguments():
    p = argparse.ArgumentParser(description="Omarchy Desk · plan is read-only. Settings accept JSON except strings.")
    p.add_argument("--version", action="version", version=VERSION)
    p.add_argument("command", nargs="?", default="plan", choices=[
        "plan", "apply", "install", "update", "maintain", "uninstall", "rollback", "doctor",
        "list", "describe", "enable", "disable", "set", "setup", "tabs", "apps", "variant",
        "variants", "pixel-shift", "build", "migrate", "status"])
    p.add_argument("key", nargs="?")
    p.add_argument("value", nargs="?")
    for name in ("enable", "disable", "set"):
        p.add_argument("--" + name, action="append", default=[], metavar="ID" if name != "set" else "KEY=VALUE")
    p.add_argument("--profile", choices=["minimal", "windows", "classic"])
    p.add_argument("--replace-widget")
    p.add_argument("--variant")
    p.add_argument("--launcher", help="Desktop ID for the new-tab button")
    p.add_argument("--plan-id", help="Reject if the same arguments now produce a different plan")
    p.add_argument("--json", action="store_true")
    return p.parse_args()


def main(d):
    args = arguments()
    cmd = args.command
    old = json.loads(d.read(d.RECEIPT) or b"{}")
    d.check(not args.key or cmd in ("apps", "tabs", "pixel-shift", "variant", "describe", "enable", "disable", "set"),
            "Unexpected positional argument")
    d.check(args.value is None or cmd in ("apps", "tabs", "set"), "Unexpected value")
    if args.enable or args.disable or args.set or args.profile or args.replace_widget or args.variant:
        d.check(cmd in ("plan", "apply", "install", "setup", "migrate"), "Use plan or apply for combined changes")
    if cmd == "build":
        return d.build()
    if cmd == "rollback":
        d.check(os.geteuid() != 0, "Run as your desktop user")
        install.rollback(d)
        return show(args, {"rolledBack": True})
    if cmd == "doctor":
        report = install.doctor(d, old)
        show(args, report)
        if report["problems"]:
            raise SystemExit(1)
        return
    if cmd == "apps" and not args.key and not args.json and old.get("format") == 2:
        for name in sorted(APPS):
            print(name, " · ", APPS[name]["compatibility"])
            for key in APPS[name]["features"]:
                print(" [x]" if old["config"]["features"].get(key, {}).get("enabled") else " [ ]", key)
        print("External components:", ", ".join(migration.external(d)) or "none")
        return
    if cmd == "apps" and args.json:
        d.check(not args.key, "For machine-readable app changes use enable, disable or set")
        return show(args, APPS)
    if cmd == "variants":
        return show(args, {**APPS, **variants(d.HOME)})
    if cmd == "describe":
        return show(args, CAT[args.key])
    if cmd == "pixel-shift" or cmd == "apps":
        feature = {"bambu-scale": "apps.bambu.scale", "browser": "apps.browser.links",
                   "folio-cmd": "apps.folio.path", "chatgpt": "apps.chatgpt.controls",
                   "bambu": "apps.bambu.controls"}.get(args.key)
        if cmd == "pixel-shift":
            feature = "oled.screen"
            d.check(args.key in (None, "on", "off", "status"), "Expected on, off or status")
        if feature == "apps.folio.path" and old.get("folioSource"):
            raise ValueError("Folio launcher managed by Desk. Check apps.folio.path and apps.folio.newText.background.")
        if feature not in ("apps.chatgpt.controls", "apps.bambu.controls") and old.get("config", {}).get("features", {}).get(feature, {}).get("enabled"):
            if cmd == "pixel-shift" and args.key in (None, "status"):
                return show(args, {"managed": feature, "runtime": d.shift_runtime()})
            raise ValueError(f"Managed by Desk. Use ./desk disable {feature} or ./desk set")
        if feature in ("apps.chatgpt.controls", "apps.bambu.controls") and old.get("format") == 2:
            d.check(args.value in ("on","off"), "Expected on or off")
            cmd, args.key = ("enable" if args.value == "on" else "disable"), feature
        else:
            return d.pixel_shift(args.key or "status") if cmd == "pixel-shift" else d.app_command(args.key, args.value)
    if cmd == "uninstall":
        d.check(os.geteuid() != 0, "Run as your desktop user")
        if not old:
            return show(args, {"installed": False})
        return show(args, install.execute(d, old, profile("minimal"), remove=True))
    data = migration.current(d, old)
    if cmd in ("list", "status"):
        if args.json or cmd == "status":
            return show(args, dict(installed=bool(old), version=VERSION, config=data,
                                   available=sorted(CAT), external=migration.external(d)))
        for key in sorted(CAT):
            print("[x]" if data["features"].get(key, {}).get("enabled") else "[ ]", key, CAT[key]["name"]["en"])
        return
    if cmd == "tabs" and args.key in (None, "list"):
        run = subprocess.check_output(["hyprctl", "-j", "clients"], timeout=4)
        return show(args, sorted({w["class"] for w in json.loads(run) if w.get("class")}))
    if cmd in ("update", "maintain"):
        d.check(old, "Run ./desk install first")
    if cmd == "maintain" and old.get("config"):
        data = resolve(old["config"])
        d.check(not d.read(CONFIG) or data == migration.current(d, old),
                "Unapplied config changes. Review ./desk plan before maintaining.")
    if args.profile:
        d.check(not old, "Profiles initialize new installs only. Use enable, disable or set.")
        data = profile(args.profile)
    elif not old and not d.read(CONFIG) and cmd in ("install", "plan", "apply") and not (
            args.enable or args.disable or args.set or args.variant):
        data = profile("classic")
    if args.replace_widget:
        setting(data, "taskbar.replace", args.replace_widget)
    if cmd == "variant" or args.variant:
        select_variant(data, args.variant or args.key, d.HOME)
    if cmd == "tabs":
        d.check(args.key in ("add", "remove") and args.value, "Use tabs add CLASS [--launcher ID] or tabs remove CLASS")
        toggle(data, "tabs", True)
        t = data["features"]["tabs"]["settings"]
        cls = args.value
        if args.key == "add":
            if cls not in t["classes"]:
                t["classes"].append(cls)
            if args.launcher:
                t["launchers"][cls] = args.launcher
        else:
            d.check(cls in t["classes"], "Class not selected. For bundled presets disable apps.terminal.tabs or apps.folio.tabs.")
            t["classes"].remove(cls)
            t["launchers"].pop(cls, None)
            if not t["classes"]:
                toggle(data, "tabs", False)
    if cmd in ("enable", "disable"):
        getattr(args, cmd).append(args.key)
    if cmd == "set":
        d.check(args.key and args.value is not None, "Use set FEATURE.KEY VALUE")
        args.set.append(args.key + "=" + args.value)
    for key in args.enable:
        toggle(data, key, True)
    for key in args.disable:
        toggle(data, key, False)
    for change in args.set:
        key, sep, raw = change.partition("=")
        d.check(sep, "Use --set FEATURE.KEY=VALUE")
        setting(data, key, raw)
    if cmd == "setup":
        setup(data)
    if cmd == "migrate":
        d.check(old, "No managed legacy installation. External files will not be adopted.")
    data = resolve(data)
    _, info = install.prepare(d, old, data, rebuild=cmd == "maintain")
    if cmd == "plan":
        show(args, info)
        if not args.json:
            print("Plan ID", info["planId"])
        return
    if cmd == "setup":
        show(args, info)
        if input("Apply / Aplicar [y/N] ").strip().lower() not in ("y", "s", "yes", "sí"):
            return
    d.check(os.geteuid() != 0, "Run as your desktop user")
    if args.plan_id or cmd == "setup":
        _, checked = install.prepare(d, old, data, rebuild=cmd == "maintain")
        d.check(checked["planId"] == info["planId"], "Plan changed while reviewing")
    if args.plan_id:
        d.check(args.plan_id == info["planId"], "Stale plan. Repeat plan with the same options.")
    result = install.execute(d, old, data, rebuild=cmd == "maintain")
    for refresh, key in ((d.browser_links, "apps.browser.links"), (d.bambu_scale, "apps.bambu.scale")):
        if key in info["enabled"] or cmd not in ("maintain", "update"):
            continue
        try:
            optional = d.Changes()
            refresh("refresh", optional)
            optional.commit()
        except (OSError, ValueError, KeyError) as err:
            result["warnings"].append(str(err))
    show(args, result)
