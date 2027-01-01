import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons

Item {
  id: root
  required property var output
  required property var strings
  property bool menuEnabled: true
  property bool guides: true
  property real guideOpacity: 0.19
  property string doubleAction: "wallpaper"
  property var order: allActions.map(a => a[0])
  readonly property var actions: order.map(id => allActions.find(a => a[0] === id)).filter(Boolean)
  property bool menuOpen: false
  onOutputChanged: if (!output) { menuOpen = false; zone = null }
  property real originX: 0
  property real originY: 0
  property var zone: null
  readonly property string helper: Quickshell.env("HOME") + "/.local/share/omarchy-desk/bin/desktop-action"
  readonly property var allActions: [
    ["folder", "󰉗", [helper, "folder"]],
    ["files", "󰉋", [helper, "files"]],
    ["terminal", "󰆍", [helper, "terminal"]],
    ["wallpaper", "󰋩", ["omarchy-theme-bg-switcher"]],
    ["theme", "󰏘", ["omarchy-theme-switcher"]],
    ["display", "󰍹", ["omarchy-shell", "shell", "toggle", "omarchy.monitor"]],
    ["settings", "󰒓", ["omarchy-menu", "toggle"]]
  ]

  Connections {
    target: Hyprland
    function onRawEvent(event) {
      if (!root.guides || event.name !== "deskpreview") return
      const data = event.data.split(",")
      const coords = data.slice(1).map(Number)
      root.zone = data[0] === root.output?.name && coords.length === 4 &&
        coords.every(Number.isFinite) && coords[2] > 0 && coords[3] > 0 ? coords : null
    }
  }

  PanelWindow {
    screen: root.output
    visible: !!root.output && !!root.zone
    anchors { left: true; right: true; top: true; bottom: true }
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "desk-snap-guide"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    mask: Region {}
    Rectangle {
      x: (root.zone?.[0] ?? 0) + 6
      y: (root.zone?.[1] ?? 0) + 6
      width: Math.max(0, (root.zone?.[2] ?? 0) - 12)
      height: Math.max(0, (root.zone?.[3] ?? 0) - 12)
      color: Qt.alpha(Commons.Color.accent, root.guideOpacity)
      radius: 14
      border.width: 2
      border.color: Commons.Color.accent
    }
  }

  // This layer sits above the wallpaper and below applications.
  PanelWindow {
    screen: root.output
    visible: !!root.output && (root.menuEnabled || !!root.doubleAction)
    anchors { left: true; right: true; top: true; bottom: true }
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "desk-background"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.LeftButton | Qt.RightButton
      onDoubleClicked: function(event) {
        const action = root.allActions.find(a => a[0] === root.doubleAction)
        if (event.button === Qt.LeftButton && action) Quickshell.execDetached(action[2])
      }
      onClicked: function(event) {
        if (!root.menuEnabled || event.button !== Qt.RightButton) return
        root.originX = event.x
        root.originY = event.y
        root.menuOpen = true
      }
    }
  }

  PanelWindow {
    id: popup
    visible: !!root.output && root.menuOpen
    screen: root.output
    anchors { left: true; right: true; top: true; bottom: true }
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "desk-context"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.AllButtons
      onPressed: root.menuOpen = false
    }
    Rectangle {
      id: menu
      x: Math.max(6, Math.min(root.originX, popup.width - width - 6))
      y: Math.max(6, Math.min(root.originY, popup.height - height - 6))
      width: Style.space(248)
      height: items.implicitHeight + 16
      color: Commons.Color.popups.background
      border.color: Qt.alpha(Commons.Color.foreground, 0.22)
      radius: 12
      focus: true
      Keys.onEscapePressed: root.menuOpen = false
      Column {
        id: items
        x: 8; y: 8
        width: parent.width - 16
        Repeater {
          model: root.actions
          delegate: Column {
            required property var modelData
            required property int index
            width: items.width
            Item {
              width: parent.width
              height: index === 3 || index === 5 ? 11 : 0
              visible: height > 0
              Rectangle {
                anchors.centerIn: parent
                width: parent.width - 16; height: 1
                color: Qt.alpha(Commons.Color.foreground, 0.15)
              }
            }
            Rectangle {
              width: parent.width
              height: Style.space(36)
              radius: 6
              color: hit.containsMouse ? Qt.alpha(Commons.Color.foreground, 0.11) : "transparent"
              Row {
                anchors.verticalCenter: parent.verticalCenter
                x: 12; spacing: 12
                Text {
                  textFormat: Text.PlainText
                  text: modelData[1]
                  width: 20
                  font.family: Style.font.family
                  font.pixelSize: Style.font.subtitle
                  color: Commons.Color.accent
                }
                Text {
                  textFormat: Text.PlainText
                  text: root.strings.t(modelData[0])
                  font.pixelSize: Style.font.body
                  color: Commons.Color.foreground
                }
              }
              MouseArea {
                id: hit
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                  root.menuOpen = false
                  Quickshell.execDetached(modelData[2])
                }
              }
            }
          }
        }
      }
    }
  }
}
