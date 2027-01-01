import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

Item {
  id: menu
  required property var bar
  required property string helper
  property Item target: null
  property string appId: ""
  property string appName: ""
  property bool failed: false
  property bool forced: false
  readonly property bool opened: !!target && !!bar && !bar.sessionLocked

  function close() { target = null }
  function show(tile, id, name, managed) {
    forced = !!managed
    if (target === tile) { close(); return }
    if (!id || id.length > 255 || /[\x00-\x1f\x7f]/.test(id) || save.running) return
    failed = false
    appId = id
    appName = name || id
    rules.reload()
    target = tile
  }
  onOpenedChanged: if (!opened) close()

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }
  FileView {
    id: rules
    path: Quickshell.env("HOME") + "/.config/omarchy-desk/hidden-titlebars"
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
  }
  Process {
    id: save
    onExited: function(code) {
      rules.reload()
      menu.failed = code !== 0
    }
  }

  PopupCard {
    bar: menu.bar
    anchorItem: menu.target ?? menu
    owner: menu
    open: menu.opened
    contentWidth: fittedContentWidth(Style.space(352))
    contentHeight: fittedContentHeight(body.implicitHeight)
    Column {
      id: body
      width: parent.width
      spacing: Style.space(10)
      Text {
        width: parent.width
        textFormat: Text.PlainText
        text: menu.appName
        elide: Text.ElideRight
        color: Commons.Color.foreground
        font.pixelSize: Style.font.subtitle
        font.bold: true
      }
      Toggle {
        id: hideBar
        width: parent.width
        label: strings.t("hideTitlebar")
        description: strings.t(menu.forced ? "managedTitle" : "titlebarScope")
        checked: menu.forced || menu.appId !== "" && rules.text().split("\n").includes(menu.appId)
        enabled: !menu.forced && !save.running
        Accessible.name: label
        Accessible.role: Accessible.CheckBox
        Accessible.checked: checked
        Keys.onEscapePressed: menu.close()
        onClicked: {
          if (save.running || !menu.opened) return
          menu.failed = false
          save.command = [menu.helper, checked ? "show" : "hide", "--", menu.appId]
          save.running = true
        }
      }
      Text {
        visible: menu.failed
        width: parent.width
        textFormat: Text.PlainText
        text: strings.t("titlebarError")
        wrapMode: Text.WordWrap
        color: Commons.Color.urgent
        font.pixelSize: Style.font.caption
      }
    }
  }
}
