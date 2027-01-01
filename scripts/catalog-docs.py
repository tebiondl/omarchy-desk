#!/usr/bin/env python3
"""Regenerate the public settings reference and editor schema."""
import json
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
from desk_core.catalog import CAT, profile, variants, APPS

check = "--check" in sys.argv


def emit(name, text):
    path = ROOT / name
    if check:
        if not path.exists() or path.read_text() != text:
            sys.exit("Stale file " + name + ". Run python3 scripts/catalog-docs.py")
    else:
        path.write_text(text)


def obj(fields, *required):
    return {"type": "object", "additionalProperties": False, "properties": fields,
            "required": list(required)}


def literal(value):
    return json.dumps(value, ensure_ascii=False).replace("|", "&#124;")


profiles = {name: profile(name)["features"] for name in ("windows", "classic", "minimal")}
variants(ROOT / "tests" / "empty")
entries = {}
for key, spec in CAT.items():
    entries[key] = obj({"enabled": {"type": "boolean"}, "settings": obj(spec["settings"])}, "enabled")
    assert spec["id"] == key and set(spec["name"]) == {"en", "es"}
    assert all(x in CAT for x in spec["requires"])
for app in APPS.values():
    assert set(app["features"]) <= set(CAT)
ids = {app: APPS["desk/" + app]["classes"] for app in ("terminal", "folio", "bambu")}
emit("plugin/Apps.js", "var ids = " + json.dumps(ids, ensure_ascii=False, indent=2) + "\n")
schema = obj({"schemaVersion": {"const": 1}, "features": obj(entries),
              "variants": {"type": "object", "additionalProperties": {"type": "string"}}},
             "schemaVersion", "features")
schema["$schema"] = "https://json-schema.org/draft/2020-12/schema"
emit("schemas/config.schema.json", json.dumps(schema, indent=2, ensure_ascii=False) + "\n")

for lang in ["en", "es"]:
    es = lang == "es"
    lines = ["# " + ("Funciones y ajustes" if es else "Features and settings"), "",
             "Solo se activan las funciones elegidas. Los valores indicados se usan al activar cada función por primera vez."
             if es else "Only selected features run. The defaults below apply when you first enable a feature.",
             "", "```sh", "./desk list", "./desk describe tray.apps --json",
             "./desk plan --enable tray.apps --set tray.apps.menuSide=left",
             "./desk apply --enable tray.apps --set tray.apps.menuSide=left", "./desk disable tray.apps", "```", ""]
    for key, spec in CAT.items():
        enabled = [p for p, values in profiles.items() if key in values]
        lines.extend([f'## {spec["name"][lang]} · `{key}`', "",
                      ("Perfiles" if es else "Profiles") + " · " + (", ".join(enabled) or ("opcional" if es else "optional"))
                      + " · " + ("Motor" if es else "Engine") + " · " + spec["engine"], ""])
        if spec["requires"]:
            lines.extend([("Requiere " if es else "Requires ") + ", ".join(spec["requires"]), ""])
        if spec["settings"]:
            lines.extend(["| Ajuste | Inicial | Valores |" if es else "| Setting | Default | Values |",
                          "| --- | --- | --- |"])
            for name, opt in spec["settings"].items():
                kind = opt["type"]
                if "enum" in opt:
                    kind = ", ".join(opt["enum"])
                if "minimum" in opt:
                    kind += f' {opt["minimum"]}–{opt["maximum"]}'
                if kind == "array":
                    kind = "JSON " + kind
                if "pattern" in opt:
                    kind = "auto / 1.00–2.00"
                lines.append(f'| `{name}` | `{literal(opt["default"])}` | {kind} |')
            lines.append("")
    emit("docs/features" + (".es" if es else "") + ".md", "\n".join(lines))
