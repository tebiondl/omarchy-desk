import QtQuick
import Quickshell
import qs.Commons as Commons
import "Settings.js" as Settings

Item {
  id: service
  property var shell: null
  Commons.Translations { id: labels; directory: Qt.resolvedUrl("i18n") }
  Variants {
    model: Quickshell.screens
    Desktop {
      required property var modelData
      output: service.shell?.sessionLocked ? null : modelData
      strings: labels
      menuEnabled: Settings.config.menu
      order: Settings.config.actions
      doubleAction: Settings.config.doubleAction
      guides: Settings.config.guides
      guideOpacity: Settings.config.opacity
    }
  }
}
