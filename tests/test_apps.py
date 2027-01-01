import os
from pathlib import Path
import runpy
import shlex
import subprocess
import tempfile
import unittest
from unittest.mock import patch


class Apps(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory(prefix="desk apps ")
        self.addCleanup(tmp.cleanup)
        self.home = Path(tmp.name)
        env = patch.dict(os.environ, {"HOME": tmp.name, "OMARCHY_PATH": tmp.name,
                                     "HYPRLAND_INSTANCE_SIGNATURE": ""})
        env.start()
        self.addCleanup(env.stop)
        self.desk = runpy.run_path("desk")
        self.launcher = self.home / self.desk["LAUNCHER"]
        self.runner = self.home / self.desk["RUNNER"]
        self.export = self.home / ".local/share/flatpak/exports/share/applications" / self.launcher.name
        self.export.parent.mkdir(parents=True)
        self.export.write_text("[Desktop Entry]\nName=Studio\nExec=/usr/bin/flatpak run --branch=stable "
                               "--file-forwarding com.bambulab.BambuStudio @@u %U @@\n")
        self.mime = self.home / self.desk["MIME"]
        self.mime.parent.mkdir()
        self.stock = ("[Default Applications]\nx-scheme-handler/http=omarchy-browser.desktop;\n"
                      "x-scheme-handler/https=omarchy-browser.desktop\ntext/plain=editor.desktop\n"
                      "[Added Associations]\nx-scheme-handler/http=omarchy-browser.desktop\n")
        self.mime.write_text(self.stock)

    def cli(self, *args, check=True):
        return subprocess.run(["./desk", "apps", *args], check=check, text=True, capture_output=True)

    def test_preserve_custom_folio_launcher(self):
        launcher = self.home / self.desk["FOLIO"]
        launcher.parent.mkdir(parents=True)
        launcher.write_text("custom")
        self.assertNotEqual(self.cli("folio-cmd", "on", check=False).returncode, 0)
        self.cli("folio-cmd", "off")
        self.assertEqual(launcher.read_text(), "custom")
        self.assertIn("folio-cmd off", self.cli().stdout)

    def test_titlebar_presets(self):
        self.cli("chatgpt", "on")
        self.cli("bambu", "on")
        self.cli("chatgpt", "off")
        self.assertIn("bambu on", self.cli().stdout)
        self.assertEqual((self.home / ".config/omarchy-desk/hidden-titlebars").read_text(), "BambuStudio\n")

    def test_direct_links(self):
        self.cli("browser", "on")
        self.cli("browser", "on")
        expected = self.stock.splitlines(keepends=True)
        del expected[1:3]
        self.assertEqual(self.mime.read_text(), "".join(expected))
        self.assertFalse((self.mime.parent / "mimeapps.list").exists())
        self.mime.write_text(self.stock)
        stock = self.home / "config" / self.mime.name
        stock.parent.mkdir()
        stock.write_text(self.stock)
        changes = self.desk["Changes"]()
        self.desk["browser_links"]("refresh", changes)
        changes.commit()
        self.assertEqual(self.mime.read_text(), "".join(expected))
        self.cli("browser", "off")
        self.assertEqual(self.mime.read_text(), self.stock)
        custom = self.stock.replace("omarchy-browser.desktop", "my-browser.desktop")
        self.mime.write_text(custom)
        self.cli("browser", "on")
        self.assertEqual(self.mime.read_text(), custom)

    def test_launcher(self):
        self.cli("bambu-scale", "auto")
        self.cli("bambu-scale", "auto")
        self.assertTrue(os.access(self.runner, os.X_OK))
        self.assertIn("bambu-scale auto", self.cli().stdout)
        self.cli("bambu-scale", "1.30")
        command = shlex.split(self.launcher.read_text().split("Exec=")[1])
        self.assertEqual(command[:2], [str(self.runner), "1.30"])
        self.assertEqual(command[2:], shlex.split(self.export.read_text().split("Exec=")[1])[2:])
        with patch("os.execvp") as execute, patch("sys.argv", command):
            runpy.run_path(str(self.runner), run_name="__main__")
            execute.assert_called_once_with("flatpak", ["flatpak", "run", "--env=GDK_SCALE=1",
                                                         "--env=GDK_DPI_SCALE=1.30", *command[2:]])
        self.cli("bambu-scale", "off")
        self.assertFalse(self.launcher.exists())
        self.assertFalse(self.runner.exists())
        self.assertTrue(self.export.exists())

    def test_protect_custom_launcher(self):
        for value in ("0", "nan", "2.5", "1.2 --bad", "refresh"):
            self.assertNotEqual(self.cli("bambu-scale", value, check=False).returncode, 0)
        self.assertFalse(self.launcher.exists())
        self.launcher.parent.mkdir()
        self.launcher.write_text("custom")
        self.assertNotEqual(self.cli("bambu-scale", "auto", check=False).returncode, 0)
        self.cli("bambu-scale", "off")
        self.assertEqual(self.launcher.read_text(), "custom")

    def test_refresh_and_edits(self):
        self.cli("bambu-scale", "1.25")
        self.launcher.unlink()
        self.export.write_text(self.export.read_text().replace("stable", "beta"))
        changes = self.desk["Changes"]()
        self.desk["bambu_scale"]("refresh", changes)
        changes.commit()
        self.assertIn("1.25 --branch=beta", self.launcher.read_text())
        self.launcher.write_text("custom")
        self.assertNotEqual(self.cli("bambu-scale", "off", check=False).returncode, 0)
        self.assertEqual(self.launcher.read_text(), "custom")
        self.cli("browser", "on")
        self.mime.write_text("manual edit")
        self.assertNotEqual(self.cli("browser", "off", check=False).returncode, 0)
        self.assertEqual(self.mime.read_text(), "manual edit")

    def test_auto(self):
        runner = runpy.run_path("scripts/desk-bambu")
        scale = runner["scale_for"]
        screen = dict(width=1920, height=1200, scale=1.5, reserved=[0, 0, 0, 40])
        self.assertEqual(scale(screen, True), 1.30)
        self.assertEqual(scale(screen, False), 1)
        self.assertEqual(scale(dict(screen, transform=1), True), 1)
        self.assertEqual(scale(dict(screen, width=3840, height=2160, scale=2), True), 2)
        with patch("subprocess.check_output", side_effect=FileNotFoundError):
            self.assertEqual(runner["current_scale"](), 1)
