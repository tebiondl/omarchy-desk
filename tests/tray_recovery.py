"""Run from tests/modular on a private session bus with a temporary HOME."""
import json
import os
from pathlib import Path
import subprocess

import dbus.service
from dbus.mainloop.glib import DBusGMainLoop
from gi.repository import GLib

DBusGMainLoop(set_as_default=True)
home = Path.home()
config = home / ".config/omarchy"
settings = json.loads((config / "shell.json").read_text())["bar"]["layout"]["right"][0]
assert settings["recoverIcons"] is True
settings["hidden"] = ["hidden"]
shell = home / "preview"
shell.mkdir()
for path in (Path(os.environ["OMARCHY_PATH"]) / "shell").iterdir():
    if path.name != "shell.qml":
        (shell / path.name).symlink_to(path)
(shell / "Desk").symlink_to(config / "plugins/desk.tray")
(shell / "shell.qml").write_text("""
import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import "Desk"
ShellRoot {
  Tray { id: tray; appsMode: true; settings: (%s) }
  Timer {
    interval: 2400
    running: true
    onTriggered: {
      console.log("TRAY_RESULT", SystemTray.items.values.length, tray.listedItems.map(i => i.id).sort().join(","))
      Qt.quit()
    }
  }
}
""" % json.dumps(settings))


class Icon(dbus.service.Object):
    def __init__(self, key, status="Active"):
        self.bus = dbus.SessionBus(private=True)
        self.bus.request_name("org.kde.StatusNotifierItem-" + key)
        self.props = {"Id": key, "Title": key, "Status": status, "Category": "ApplicationStatus", "IconName": "folder"}
        super().__init__(self.bus, "/StatusNotifierItem")

    @dbus.service.method(dbus.PROPERTIES_IFACE, in_signature="s", out_signature="a{sv}")
    def GetAll(self, interface):
        return self.props

    @dbus.service.method(dbus.PROPERTIES_IFACE, in_signature="ss", out_signature="v")
    def Get(self, interface, prop):
        return self.props[prop]


# The applications survive both shell starts. Only one registers itself.
existing = Icon("existing")
icons = [Icon("missing"), Icon("hidden", "NeedsAttention"), Icon("passive", "Passive")]
icons[0].bus.request_name("org.kde.StatusNotifierItem-alias")


def register_existing(name):
    if name:
        watcher = existing.bus.get_object(name, "/StatusNotifierWatcher", introspect=False)
        watcher.RegisterStatusNotifierItem("/StatusNotifierItem", dbus_interface="org.kde.StatusNotifierWatcher")


watch = existing.bus.watch_name_owner("org.kde.StatusNotifierWatcher", register_existing)
for _ in range(2):
    with subprocess.Popen(["timeout", "8", "quickshell", "-p", shell, "--no-color"],
                          stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True) as process:
        loop = GLib.MainLoop()
        def finished():
            if process.poll() is None:
                return True
            loop.quit()
            return False
        GLib.timeout_add(50, finished)
        loop.run()
        log = process.stdout.read()
        assert process.returncode == 0 and "TRAY_RESULT 3 existing,missing" in log, log
print("Tray icons recovered across shell restarts without duplicates")
