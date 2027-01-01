import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Safe.js" as Safe

BarWidget {
  id: root
  moduleName: "desk.taskbar"
  implicitHeight: barSize
  implicitWidth: vertical ? 0 : Math.min(list.contentWidth, Math.floor(Screen.width * 0.46))
  visible: !vertical
  readonly property var pins: ["folio", "omarchy-browser", "omarchy-terminal"]
  readonly property string configDir: Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config"
  readonly property bool canCapture: !!Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE")
  property string browserId: ""
  readonly property var browserEntry: browserId ? DesktopEntries.byId(browserId) : null

  // Consultar el mismo navegador que abre omarchy-launch-browser.
  Process {
    id: browserProbe
    command: ["omarchy-cmd-default-browser"]
    running: true
    stdout: StdioCollector {
      onStreamFinished: root.browserId = text.trim().replace(/\.desktop$/, "")
    }
  }
  Timer {
    id: refreshBrowser
    interval: 150
    onTriggered: {
      if (browserProbe.running) restart()
      else browserProbe.running = true
    }
  }
  FileView {
    path: root.configDir + "/mimeapps.list"
    watchChanges: true
    printErrors: false
    onFileChanged: { reload(); refreshBrowser.restart() }
  }
  FileView {
    path: root.configDir + "/hyprland-mimeapps.list"
    watchChanges: true
    printErrors: false
    onFileChanged: { reload(); refreshBrowser.restart() }
  }

  function keyFor(id) {
    if (/^(org\.omarchy\.)?folio$/i.test(id)) return "folio"
    const appId = id.toLowerCase()
    if (appId === browserId.toLowerCase() || appId === browserEntry?.startupClass?.toLowerCase()
        || (browserId && DesktopEntries.heuristicLookup(id)?.id === browserId)) return "omarchy-browser"
    if (/^(foot|org\.codeberg\.dnkl\.foot|org\.omarchy\.terminal|kitty|Alacritty|com\.mitchellh\.ghostty|wezterm|org\.wezfurlong\.wezterm)$/i.test(id)) return "omarchy-terminal"
    return id
  }
  // Group membership arrives after the initial openwindow notification.
  Timer {
    id: refreshTabs
    running: true
    interval: 60
    onTriggered: Hyprland.refreshToplevels()
  }
  Connections {
    target: Hyprland
    function onRawEvent(event) {
      if (["desktabs", "togglegroup", "openwindow", "closewindow", "moveoutofgroup",
           "moveintogroup", "changegroupactive", "movegroupwindow", "activewindowv2"].includes(event.name)) refreshTabs.restart()
    }
  }
  property var windows: Hyprland.toplevels.values
  readonly property var tasks: {
    const groups = pins.map(key => [])
    const others = []
    for (const win of windows) {
      const t = win.wayland
      if (!t || !t.appId || !win.workspace) continue
      const mini = win.workspace.name === "special:minimized"
      if (!mini && (t.parent || win.workspace.id < 1)) continue
      const key = keyFor(t.appId)
      const idx = pins.indexOf(key)
      const item = {key:key, win:win, mini:mini}
      // Track group membership directly in this QML binding, including a
      // detach that changes neither the window count nor the focused app.
      if (key === "omarchy-terminal" || key === "folio") item.ipc = win.lastIpcObject
      if (idx < 0) others.push(item)
      else groups[idx].push(item)
    }
    let out = []
    pins.forEach((key,i) => {out = out.concat(groups[i].length ? groups[i] : [{key:key,win:null,mini:false}])})
    return Safe.collapseTabs(out.concat(others))
  }

  Translations { id: labels; directory: Qt.resolvedUrl("i18n") }

  Desktop {
    output: root.bar && !root.bar.sessionLocked ? root.QsWindow.window?.screen ?? null : null
    strings: labels
    menuEnabled: root.setting("desktopMenu", true)
  }

  function closeWindow(task) {
    if (!task.win?.wayland) return
    const address = String(task.win.address).replace(/^0x/,"")
    if (/^[0-9a-f]+$/i.test(address))
      Hyprland.dispatch('hl.dsp.window.close({ window = "address:0x' + address + '" })')
  }

  function activate(task) {
    const w = task.win
    if (!w) {
      if (task.key === "folio") bar.run("omarchy-launch-files")
      if (task.key === "omarchy-browser") bar.run("omarchy-launch-browser")
      if (task.key === "omarchy-terminal") bar.run("omarchy-launch-terminal")
      return
    }
    if (!w.wayland) return
    const addr = "0x" + String(w.address).replace(/^0x/,"")
    if (!/^0x[0-9a-f]+$/i.test(addr)) return
    if (!task.mini && w.wayland.activated) {
      Quickshell.execDetached([Quickshell.env("HOME") + "/.local/share/omarchy-desk/bin/omarchy-hyprland-window-minimize", addr])
      return
    }
    const target = 'window = "address:' + addr + '"'
    if (task.mini) {
      const ws = Hyprland.focusedMonitor?.activeWorkspace?.id
      if (!Number.isInteger(ws) || ws < 1) return
      Hyprland.dispatch('hl.dsp.window.move({ workspace = "' + ws + '", ' + target + ' })')
    }
    Hyprland.dispatch("hl.dsp.focus({ " + target + " })")
    Hyprland.dispatch('hl.dsp.window.alter_zorder({ mode = "top", ' + target + ' })')
  }

  // Watch the persistent import, including when the standalone command toggles it.
  FileView {
    id: compositorConfig
    path: root.configDir + "/hypr/hyprland.lua"
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
  }
  OledCare {
    widget: root
    fallback: list
    fadeDuration: Style.duration(150)
    globalShift: compositorConfig.text().includes('\nrequire("hypr.desk-oled")\n')
  }

  TitlebarMenu {
    id: titlebars
    bar: root.bar
    helper: Quickshell.env("HOME") + "/.local/share/omarchy-desk/bin/desk-titlebar"
  }

  ListView {
    id: list
    anchors.fill: parent
    orientation: ListView.Horizontal
    boundsBehavior: Flickable.StopAtBounds
    clip: true
    // A fresh IPC snapshot replaces the JS array. Keep delegates alive so
    // a stationary pointer retains its hover, press and preview timer.
    model: root.tasks.length
    delegate: Item {
      id: tile
      required property int index
      readonly property var task: root.tasks[index] ?? {key:"", win:null, mini:false}
      width: Math.min(46, Math.max(32, Math.floor(Screen.width * 0.46 / Math.max(1,list.count))))
      height: root.barSize
      readonly property var app: task.win?.wayland ?? null
      function showTitlebarMenu() {
        const id = task.win?.lastIpcObject?.class || app?.appId || (task.key === "chatgpt" ? "chatgpt" : "")
        titlebars.show(tile, id, tile.entry?.name)
      }
      readonly property bool focused: !!app && app.activated && !task.mini
      readonly property var entry: (task.key === "omarchy-browser" && root.browserEntry)
                                   || DesktopEntries.byId(task.key) || DesktopEntries.heuristicLookup(task.key)
      readonly property string title: Safe.plain(app?.title || entry?.name || task.key)
      Rectangle {
        anchors.fill: parent
        anchors.margins: 2
        radius: 6
        color: Commons.Color.foreground
        opacity: mouse.containsMouse ? 0.18 : tile.focused ? 0.11 : 0
      }
      Image {
        id: icon
        anchors.centerIn: parent
        width: Math.min(24,root.barSize-6)
        height: width
        sourceSize: Qt.size(width*2,height*2)
        source: {
          const key = tile.entry?.icon || tile.task.key
          if (key.startsWith("/")) return "file://" + key
          return Quickshell.iconPath(key,true) || ""
        }
        opacity: tile.task.mini ? 0.64 : 1
      }
      Text {
        anchors.centerIn: parent
        visible: icon.status !== Image.Ready
        textFormat: Text.PlainText
        text: (tile.entry?.name || tile.task.key).split(".").pop().slice(0,2).toUpperCase()
        color: Commons.Color.foreground
        font.bold: true
        font.pixelSize: Style.font.body
      }
      Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 2
        visible: !!tile.app
        width: tile.focused ? 22 : 8
        height: 3
        radius: 2
        color: tile.focused ? Commons.Color.accent : Commons.Color.foreground
        opacity: tile.focused ? 1 : 0.6
      }
      property bool showing: false
      function close() { showing = false }
      Timer {
        id: enter
        interval: 380
        onTriggered: if (!titlebars.opened && mouse.containsMouse && tile.app && root.bar && !root.bar.sessionLocked) tile.showing = true
      }
      Timer {
        interval: 200
        running: tile.showing && !mouse.containsMouse && !card.containsMouse
        onTriggered: tile.close()
      }
      PopupCard {
        id: card
        bar: root.bar
        anchorItem: tile
        owner: tile
        open: tile.showing && !!tile.app && !!root.bar && !root.bar.sessionLocked
        triggerMode: "hover"
        contentWidth: fittedContentWidth(Style.space(268))
        contentHeight: fittedContentHeight(body.implicitHeight)
        Column {
          id: body
          spacing: 8
          width: parent.width
          Item {
            width: parent.width; height: 24
            Text {
              textFormat: Text.PlainText
              anchors.verticalCenter: parent.verticalCenter
              text: tile.title
              color: Commons.Color.foreground
              font.pixelSize: Style.font.body
              width: parent.width - 30
              elide: Text.ElideRight
            }
            Rectangle {
              width: 24; height: 24; radius: 6
              anchors.right: parent.right
              color: closeButton.containsMouse ? Commons.Color.urgent : "transparent"
              Accessible.name: labels.t("close")
              Text { anchors.centerIn: parent; text: "×"; color: Commons.Color.foreground; font.pixelSize: 18 }
              MouseArea {
                id: closeButton
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: { tile.close(); root.closeWindow(tile.task) }
              }
            }
          }
          Rectangle {
            width: parent.width; height: Math.round(width * 9 / 16)
            radius: 6
            color: Qt.alpha(Commons.Color.foreground, 0.055)
            Image {
              anchors.centerIn: parent
              source: icon.source
              visible: !capture.hasContent
              width: 36; height: width
            }
            ScreencopyView {
              id: capture
              anchors.centerIn: parent
              constraintSize: Qt.size(parent.width, parent.height)
              captureSource: root.canCapture && card.open && !tile.task.mini ? tile.app : null
              live: card.open
              paintCursor: false
            }
            Text {
              textFormat: Text.PlainText
              visible: tile.task.mini
              anchors.horizontalCenter: parent.horizontalCenter
              anchors.bottom: parent.bottom
              anchors.bottomMargin: 8
              text: labels.t("minimized")
              color: Commons.Color.foreground
              font.pixelSize: Style.font.body
            }
            MouseArea {
              anchors.fill: parent
              cursorShape: Qt.PointingHandCursor
              onClicked: { tile.close(); if (!tile.focused) root.activate(tile.task) }
            }
          }
        }
      }
      MouseArea {
        id: mouse
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        onEntered: {
          if (titlebars.opened) return
          if (tile.app && root.setting("previews", true)) enter.restart()
          else if (root.bar) root.bar.showTooltip(tile,tile.title)
        }
        onExited: { enter.stop(); if (root.bar) root.bar.hideTooltip(tile) }
        onClicked: function(event) {
          enter.stop()
          tile.close()
          if (root.bar) root.bar.hideTooltip(tile)
          if (event.button === Qt.RightButton) { tile.showTitlebarMenu(); return }
          titlebars.close()
          if (event.button === Qt.MiddleButton) root.closeWindow(tile.task)
          else if (tile.task.key === "folio" && (event.modifiers & Qt.ShiftModifier))
            root.bar.run("omarchy-launch-files")
          else if (tile.task.key === "omarchy-terminal" && (event.modifiers & Qt.ShiftModifier))
            root.bar.run("omarchy-launch-terminal")
          else root.activate(tile.task)
        }
        onWheel: function(e) {
          list.contentX = Math.max(0,Math.min(list.contentWidth-list.width,list.contentX-(e.angleDelta.y || e.angleDelta.x)/3))
        }
      }
    }
  }
}
