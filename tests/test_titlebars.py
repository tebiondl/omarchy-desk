import os
from pathlib import Path
import subprocess
import tempfile
import unittest


class Titlebars(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.home = Path(tmp.name)

    def cli(self, *args, check=True):
        return subprocess.run(["scripts/desk-titlebar", *args], env={"HOME": str(self.home),
                              "PATH": os.environ["PATH"]}, capture_output=True, text=True, check=check)

    def test_exact_classes(self):
        self.assertEqual(self.cli("status", "chatgpt").stdout, "default\n")
        self.cli("hide", "chatgpt")
        self.cli("hide", "chatgpt")
        self.cli("hide", "app.with+literal[1]")
        self.assertEqual(self.cli("list").stdout, "app.with+literal[1]\nchatgpt\n")
        self.assertEqual(self.cli("status", "chatgpt-beta").stdout, "default\n")
        self.assertEqual(self.cli("toggle", "chatgpt").stdout, "default\n")
        self.assertEqual(self.cli("toggle", "chatgpt").stdout, "hidden\n")
        self.cli("show", "chatgpt")
        self.assertEqual(self.cli("list").stdout, "app.with+literal[1]\n")
        self.assertEqual((self.home / ".config/omarchy-desk/hidden-titlebars").stat().st_mode & 0o777, 0o600)

    def test_invalid_class(self):
        for value in ["", "one\ntwo", "a" * 256]:
            self.assertNotEqual(self.cli("hide", "--", value, check=False).returncode, 0)
        self.assertEqual(self.cli("list").stdout, "")
