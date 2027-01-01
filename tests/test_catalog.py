import copy
import json
import os
from pathlib import Path
import subprocess
import tempfile
import unittest
from unittest.mock import patch

from desk_core.catalog import CAT, profile, resolve, select_variant, setting, toggle
from desk_core import runtime


class CatalogTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.home = Path(temp.name)
        self.env = {"HOME": temp.name, "PATH": os.environ["PATH"], "OMARCHY_PATH": temp.name}

    def cli(self, *args, ok=True):
        result = subprocess.run(["./desk", *args, "--json"], env=self.env, capture_output=True, text=True)
        self.assertEqual(result.returncode == 0, ok, result.stderr + result.stdout[:300])
        return json.loads(result.stdout)

    def test_feature_addition_and_new_defaults(self):
        data = profile("windows")
        fresh = copy.deepcopy(CAT)
        fresh["new"] = copy.deepcopy(CAT["taskbar"])
        fresh["taskbar"]["settings"]["previewDelay"]["default"] = 2000
        with patch.dict(CAT, fresh):
            self.assertEqual(resolve(data), data)
            self.assertNotIn("new", resolve(data)["features"])
            self.assertEqual(profile("windows")["features"]["taskbar"]["settings"]["previewDelay"], 2000)

    def test_plan_and_rollback(self):
        plan = self.cli("plan", "--profile", "minimal")
        self.assertFalse(any(self.home.iterdir()))
        self.cli("apply", "--profile", "minimal", "--plan-id", "expired", ok=False)
        self.cli("apply", "--profile", "minimal", "--plan-id", plan["planId"])
        self.assertEqual(self.cli("update")["changeCount"], 0)
        self.cli("set", "tray.apps.menuSide", "right")
        self.assertFalse(self.cli("status")["config"]["features"]["tray.apps"]["enabled"])
        self.cli("rollback")
        self.assertEqual(self.cli("status")["config"], profile("minimal"))

    def test_edited_rollback_refused(self):
        self.cli("install", "--profile", "minimal")
        path = self.home / ".config/omarchy-desk/config.json"
        path.write_text("manual edit")
        self.cli("rollback", ok=False)
        self.assertEqual(path.read_text(), "manual edit")

    def test_variants(self):
        data = profile("minimal")
        select_variant(data, "community/compact-folio", self.home)
        self.assertTrue(data["features"]["apps.folio.tabs"]["enabled"])
        folder = self.home / ".config/omarchy-desk/variants"
        folder.mkdir(parents=True)
        spec = dict(id="local/own", extends="desk/folio@1", author="Demo",
                    features={"apps.folio.path": {"enabled": True, "settings": {"keyword": "console"}}})
        (folder / "own.json").write_text(json.dumps(spec))
        select_variant(data, "local/own", self.home)
        self.assertEqual(data["variants"]["desk/folio"], "local/own")
        self.assertEqual(data["features"]["apps.folio.path"]["settings"]["keyword"], "console")
        self.assertTrue(data["features"]["apps.folio.tabs"]["enabled"])

    def test_invalid_combinations(self):
        self.cli("plan", "--enable", "windows.guides", ok=False)
        self.cli("set", "taskbar.previews", "1", ok=False)
        self.cli("set", "tray.apps.menuSide", "elsewhere", ok=False)
        self.cli("set", "tabs.detachDistance", "0", ok=False)
        self.cli("set", "tabs.launchers", '{"foo":"terminal --shell"}', ok=False)
        self.cli("set", "tray.apps.typo", "true", ok=False)
        self.assertFalse(any(self.home.iterdir()))

    def test_native_data(self):
        data = profile("minimal")
        toggle(data, "tabs", True)
        setting(data, "tabs.classes", '["One.X+Y","second"]')
        setting(data, "tabs.launchers", '{"One.X+Y":"example.app"}')
        active = {"tabs": resolve(data)["features"]["tabs"]["settings"]}
        header = runtime.header(active)
        self.assertIn("gtk-launch example.app", header)
        self.assertIn("DESK_STACK false", header)
        self.assertIn("DESK_DRAG false", header)
        self.assertEqual(runtime.literal("One.X+Y"), r"One\.X\+Y")
        subprocess.run(["luac", "-p", "-"], input=runtime.options(active, True), check=True)

    def test_examples_and_links(self):
        import re
        docs = [*Path(".").glob("*.md"), *Path("docs").glob("*.md"), Path("tray/README.md")]
        for doc in docs:
            text = doc.read_text()
            for link in re.findall(r"\]\(([^)]+)\)", text):
                if not link.startswith(("https://", "#")):
                    self.assertTrue((doc.parent / link.split("#")[0]).exists(), (doc, link))
            for block in re.findall(r"```json\n(.*?)\n```", text, re.S):
                data = json.loads(block)
                if "schemaVersion" in data:
                    resolve(data)
        for folder in ("tray", "plugin"):
            langs = [json.loads(p.read_text()) for p in (Path(folder) / "i18n").glob("*.json")]
            self.assertGreaterEqual(len(langs), 2)
            self.assertTrue(all(set(lang) == set(langs[0]) for lang in langs))

    def test_safe_legacy_import(self):
        from desk_core.migration import current
        import runpy
        with patch.dict(os.environ, self.env):
            d = type("Desk", (), runpy.run_path("desk"))
        shell = self.home / d.SHELL
        shell.parent.mkdir(parents=True)
        shell.write_text(json.dumps({"bar": {"layout": {"left": [{"id":"desk.taskbar"}]},
                                             "position":"bottom"}, "dock":{"visibility":"off"}}))
        opt = self.home / d.OPTIONS
        opt.parent.mkdir(parents=True)
        opt.write_text("return {terminalTabs=true, memory=false, shortcuts=false}")
        data = current(d, {"files": { "legacy": "1" }})
        self.assertFalse(data["features"]["apps.folio.tabs"]["enabled"])
        self.assertFalse(data["features"]["apps.bambu.tooltips"]["enabled"])
        self.assertTrue(data["features"]["apps.terminal.tabs"]["enabled"])
        self.assertFalse(data["features"]["windows.snap"]["settings"]["keyboard"])
        opt.write_text("return {memory=os.execute('invalid')}")
        with self.assertRaises(ValueError):
            current(d, {"files": {"legacy": "1"}})
