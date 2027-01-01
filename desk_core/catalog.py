"""Data only. Discovery never imports extension code."""
import copy
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CONFIG = Path(".config/omarchy-desk/config.json")


def load(path):
    return json.loads(path.read_text())


def index(paths):
    out = {}
    for path in sorted(paths):
        data = load(path)
        key = data["id"]
        if key in out:
            raise ValueError(f"Duplicate ID {key}")
        out[key] = data
    return out


CAT = index((ROOT / "features").glob("*/manifest.json"))
APPS = index((ROOT / "apps").glob("*/manifest.json"))


def variants(home):
    paths = list((ROOT / "apps").glob("*/variants/*.json"))
    paths.extend((home / CONFIG.parent / "variants").glob("*.json"))
    result = index(paths)
    for name, spec in result.items():
        base, _, version = spec["extends"].partition("@")
        if (set(spec) - {"id", "author", "extends", "features"} or not spec.get("author")
                or not re.fullmatch(r"(local|community)/[a-z0-9-]+", name)
                or base not in APPS or version != str(APPS[base]["version"])
                or not set(spec["features"]) <= set(APPS[base]["features"])):
            raise ValueError(f"Invalid variant or incompatible base: {name}")
        for key, entry in spec["features"].items():
            normalize(key, entry)
    return result


def valid(value, spec):
    kind = spec["type"]
    if kind == "boolean":
        return type(value) is bool
    if kind in ("integer", "number"):
        return (type(value) in ((int,) if kind == "integer" else (int, float))
                and spec["minimum"] <= value <= spec["maximum"])
    if kind == "string":
        return (isinstance(value, str) and (not value or value.isprintable())
                and spec.get("minLength", 0) <= len(value) <= spec.get("maxLength", 255)
                and value in spec.get("enum", [value])
                and re.fullmatch(spec.get("pattern", ".*"), value) is not None)
    if kind == "array":
        return (isinstance(value, list) and len(value) <= spec["maxItems"]
                and all(valid(v, spec["items"]) for v in value) and len(value) == len(set(value)))
    if kind == "object":
        return isinstance(value, dict) and all(valid(v, spec["additionalProperties"]) for v in value.values())
    return False


def normalize(key, entry):
    if key not in CAT or not isinstance(entry, dict) or set(entry) - {"enabled", "settings"}:
        raise ValueError(f"Unknown feature or invalid entry: {key}")
    settings = entry.get("settings", {})
    schema = CAT[key]["settings"]
    if (type(entry.get("enabled")) is not bool or not isinstance(settings, dict)
            or set(settings) - set(schema)):
        raise ValueError(f"Check enabled and settings for {key}")
    config = {}
    for name, spec in schema.items():
        val = settings.get(name, copy.deepcopy(spec["default"]))
        if not valid(val, spec):
            raise ValueError(f"Invalid {key}.{name}: {val!r}")
        config[name] = val
    return {"enabled": entry["enabled"], "settings": config}


def resolve(data):
    if (type(data.get("schemaVersion")) is not int or data.get("schemaVersion") != 1
            or not isinstance(data.get("features"), dict) or not isinstance(data.get("variants", {}), dict)
            or set(data) - {"schemaVersion", "features", "variants"}):
        raise ValueError("Invalid config or unsupported schemaVersion")
    for base, name in data.get("variants", {}).items():
        if base not in APPS or not isinstance(name, str) or not re.fullmatch(r"(desk|community|local)/[a-z0-9-]+", name):
            raise ValueError(f"Unknown variant reference {base}")
    features = {k: normalize(k, v) for k, v in data["features"].items()}
    active = {k: v["settings"] for k, v in features.items() if v["enabled"]}
    for key in active:
        for dep in CAT[key]["requires"]:
            if dep not in active:
                raise ValueError(f"{key} requires {dep}")
    tabs = active.get("tabs", {})
    if not set(tabs.get("launchers", {})) <= set(tabs.get("classes", [])):
        raise ValueError("Tab launchers must refer to selected classes")
    keys = [v.upper() for v in active.get("input.shortcuts", {}).values() if v]
    if active.get("windows.snap", {}).get("keyboard"):
        keys.extend("SUPER + " + k for k in ("UP", "DOWN", "LEFT", "RIGHT"))
    if len(set(keys)) != len(keys):
        raise ValueError("Duplicate desktop shortcuts")
    if "apps.folio.path" in active and not active["apps.folio.path"]["keyword"].strip():
        raise ValueError("Folio keyword cannot be empty")
    return dict(data, features=features)


def profile(name):
    if not re.fullmatch("[a-z0-9-]+", name):
        raise ValueError("Invalid profile")
    return resolve(load(ROOT / "profiles" / (name + ".json")))


def toggle(data, name, on):
    if name not in CAT:
        raise ValueError("Unknown feature: " + name)
    entry = data["features"].setdefault(name, {"enabled": on})
    entry["enabled"] = on
    data["features"][name] = normalize(name, entry)


def setting(data, path, raw):
    name, _, field = path.rpartition(".")
    spec = CAT.get(name, {}).get("settings", {}).get(field)
    if not spec:
        raise ValueError("Unknown setting: " + path)
    toggle(data, name, data["features"].get(name, {}).get("enabled", False))
    val = raw if spec["type"] == "string" else json.loads(raw)
    if not valid(val, spec):
        raise ValueError("Invalid value for " + path)
    data["features"][name]["settings"][field] = val


def select_variant(data, name, home):
    if name in APPS:
        base, entries = name, {}
    else:
        variant = variants(home)[name]
        base = variant["extends"].split("@")[0]
        entries = variant["features"]
    for key in APPS[base]["features"]:
        if key in entries:
            data["features"][key] = normalize(key, entries[key])
        elif name == base and key in data["features"]:
            toggle(data, key, False)
    data.setdefault("variants", {})[base] = name
