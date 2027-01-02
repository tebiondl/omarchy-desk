import QtTest
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Commons
import "Desk"

ShellRoot {
  id: demo
  property bool hover: ToplevelManager.toplevels.values.length > 0
  // Repeated snapshots must keep the same button under a stationary pointer.
  property int refresh: 0
  Timer {
    interval: 65
    repeat: true
    running: demo.hover
    onTriggered: demo.refresh++
  }
  TestEvent { id: pointerEvents }
  Timer {
    interval: 450
    running: demo.hover
    onTriggered: pointerEvents.mouseMove(tasks, 114, 20, 1, 0, 0)
  }
  Timer {
    interval: 3100
    running: demo.hover
    onTriggered: pointerEvents.mouseClick(tasks, 114, 20, Qt.RightButton, Qt.NoModifier, 1)
  }
  QtObject {
    id: host
    property int barSize: 40
    property bool vertical: false
    property bool sessionLocked: false
    property string position: "bottom"
    property var activePopout: null
    function requestPopout(tile) { activePopout = tile; console.log("CARD_OPEN") }
    function releasePopout(tile) { activePopout = null }
    function hideTooltip(tile) {}
    function showTooltip(tile, label) {}
  }
  Translations { id: labels; directory: Qt.resolvedUrl("Desk/i18n") }
  Image {
    visible: false
    readonly property var entry: tasks.taskEntry("org.localsend.localsend_app")
    source: entry ? tasks.taskIcon(entry.icon) : ""
    onStatusChanged: if (status === Image.Ready && source.toString().endsWith("/org.example.DeskIcon.svg"))
      console.log("TASK_ICON_READY")
  }
  PanelWindow {
    anchors { left: true; right: true; top: true; bottom: true }
    WlrLayershell.layer: WlrLayer.Background
    exclusionMode: ExclusionMode.Ignore
    Rectangle {
      anchors.fill: parent
      gradient: Gradient {
        orientation: Gradient.Horizontal
        GradientStop { position: 0.0; color: "#283858" }
        GradientStop { position: 1.0; color: "#151e32" }
      }
    }
  }
  Desktop {
    output: Quickshell.screens[0]
    strings: labels
    originX: 70; originY: 94
    menuOpen: !demo.hover
    zone: demo.hover ? null : [450, 0, 450, 436]
  }
  PanelWindow {
    anchors { left: true; right: true; bottom: true }
    implicitHeight: 44
    color: "#101824"
    Tasks {
      id: tasks
      x: 16
      bar: host
      settings: ({desktopMenu: false})
      windows: ToplevelManager.toplevels.values.map(t => ({wayland: t, workspace: {id: 1}, lastIpcObject: {serial: demo.refresh}}))
      anchors.verticalCenter: parent.verticalCenter
    }
  }
}
