import json
from pathlib import Path
import runpy
import tempfile
import unittest
from unittest.mock import patch
import os
import subprocess
from types import SimpleNamespace

from desk_core import shared


class Installer(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.home = Path(tmp.name)
        with patch.dict(os.environ, HOME=tmp.name):
            self.api = runpy.run_path("desk")
        self.lua = 'require("hypr.input")\n' + self.api["ANCHOR"] + '\n'
        self.shell = json.dumps({
            "version": 1, "bar": {"position": "top", "layout": {
                "left": [{"id": "omarchy.menu"}, {"id": "site.tasks", "size": 24}],
                "right": [{"id": "omarchy.clock"}]}}, "dock": {"pinned": ["app"]}})

    def test_merge_after_edits(self):
        new = self.api["patch_shell"](self.shell, "site.tasks")
        edited = json.loads(new)
        edited["bar"]["layout"]["right"].append({"id": "custom"})
        edited["bar"]["position"] = "left"
        old = self.api["undo"](self.api["SHELL"], json.dumps(edited),
                               dict(original=self.shell, installed=new))
        expected = json.loads(self.shell)
        expected["bar"]["position"] = "left"
        expected["bar"]["layout"]["right"].append({"id": "custom"})
        self.assertEqual(expected, json.loads(old))

    def test_reapply_preserves_widgets_inserted_before_taskbar(self):
        desk = SimpleNamespace(**self.api)
        settings = {"taskbar": {"replace": "site.tasks", "section": "left"}}
        new, resources = shared.shell(desk, self.shell, settings, {})
        saved = dict(original=self.shell, installed=new, resources=resources)
        edited = json.loads(new)
        layout = edited["bar"]["layout"]
        layout["left"].insert(1, {"id": "omarchy.keyboard-layout"})
        original = shared.undo_shell(desk, json.dumps(edited), saved)
        self.assertEqual(json.loads(original)["bar"]["layout"]["left"][2]["id"], "site.tasks")
        reapplied, _ = shared.shell(desk, original, settings, {})
        self.assertEqual(json.loads(reapplied), edited)

    def test_shift_paths(self):
        points = self.api["OFFSETS"]
        self.assertEqual(set(points), {(x, y) for x in range(-1, 2) for y in range(-1, 2)})
        self.assertEqual(len(points), 9)
        for (x, y), (a, b) in zip(points, points[1:] + points[:1]):
            self.assertEqual(max(abs(x - a), abs(y - b)), 1)

    def test_shift_install(self):
        action = self.api["pixel_shift"]
        config = self.home / self.api["LUA"]
        config.parent.mkdir(parents=True)
        config.write_text(self.lua)
        with patch.dict(action.__globals__, verify=lambda: None), patch("os.geteuid", return_value=1000):
            action("on")
            action("on")
            self.assertEqual(config.read_text().count("hypr.desk-oled"), 1)
            config.write_text(config.read_text() + "-- more edits\n")
            shader = self.home / self.api["SHIFT_DIR"] / "2.frag"
            shader.write_text("custom")
            with self.assertRaises(ValueError):
                action("on")
            action("off")
            self.assertEqual(shader.read_text(), "custom")
            self.assertEqual(config.read_text(), self.lua + "-- more edits\n")
            self.assertFalse((self.home / ".config/hypr/desk-oled.lua").exists())

    def test_idle_unchanged(self):
        cfg = json.loads(self.shell)
        cfg["idle"] = {"screensaver": 150, "lock": 300}
        new = self.api["patch_shell"](json.dumps(cfg), "site.tasks")
        self.assertEqual(json.loads(new)["idle"], cfg["idle"])

    def test_missing_custom_widget(self):
        with self.assertRaises(ValueError):
            self.api["patch_shell"](self.shell, "not-present")

    def test_empty_left(self):
        cfg = json.loads(self.shell)
        cfg["bar"]["layout"]["left"] = []
        new = self.api["patch_shell"](json.dumps(cfg), None)
        self.assertEqual(json.loads(new)["bar"]["layout"]["left"], [{"id": "desk.taskbar"}])

    def test_lua_round_trip(self):
        new = self.api["patch_lua"](self.lua)
        comment = "-- My own edits\n"
        self.assertEqual(self.api["undo"](self.api["LUA"], new+comment,
                                          dict(original=self.lua, installed=new)), self.lua+comment)
        for text in (new, self.lua*2, "-- empty", self.lua+self.api["LEGACY"]):
            with self.assertRaises(ValueError):
                self.api["patch_lua"](text)

    def test_symlink_refusal(self):
        (self.home / ".config").symlink_to(self.home)
        with self.assertRaises(ValueError):
            self.api["read"](self.api["LUA"])

    def test_rollback(self):
        change = self.api["Changes"]()
        (self.home / "a").write_text("initial")
        change.add("a", "new")
        change.add("b", "new")
        with self.assertRaises(ValueError):
            change.commit(lambda: self.api["check"](False, "bad config"))
        self.assertEqual((self.home / "a").read_text(), "initial")
        self.assertFalse((self.home / "b").exists())

    def test_concurrent_edit(self):
        change = self.api["Changes"]()
        change.add("a", "new")
        (self.home / "a").write_text("user")
        with self.assertRaises(ValueError):
            change.commit()
        self.assertEqual((self.home / "a").read_text(), "user")

    def test_desktop_folder(self):
        for name, script in [("xdg-user-dir", 'echo "$HOME/Desk space"'), ("xdg-open", 'test -d "$1"')]:
            mock = self.home / name
            mock.write_text("#!/bin/sh\n"+script+"\n")
            mock.chmod(0o700)
        env = dict(os.environ, HOME=str(self.home), PATH=str(self.home)+":"+os.environ["PATH"], LC_ALL="C")
        for _ in range(2):
            subprocess.run(["scripts/desktop-action", "folder"], env=env, check=True)
        self.assertTrue((self.home / "Desk space/New folder (2)").is_dir())

    def test_catalogs(self):
        catalogs = [json.loads(p.read_text()) for p in Path("plugin/i18n").glob("*.json")]
        self.assertGreaterEqual(len(catalogs), 2)
        for catalog in catalogs:
            self.assertEqual(catalog.keys(), catalogs[0].keys())
            self.assertTrue(all(catalog.values()))
