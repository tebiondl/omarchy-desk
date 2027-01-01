import QtQuick
import QtTest
import "../plugin"

// Mirror the horizontal bar's Loader, WidgetPool and WidgetHost without
// depending on a running Wayland compositor or a user's shell.
Item {
  width: 640
  height: 100

  Loader {
    id: surface
    width: parent.width
    height: 40
    sourceComponent: Item {
      id: modules
      anchors.fill: parent
      property alias button: status
      property alias tasks: loader.item
      property alias host: hostItem
      Item { id: poolItem }
      Item {
        id: hostItem
        property Item pool: poolItem
        property Item activeItem: loader.item
        width: 140
        height: parent.height
        Loader {
          id: loader
          anchors.fill: parent
          sourceComponent: Item {
            id: tasks
            property bool vertical: false
            property bool underFullscreen: false
            property var bar: ({sessionLocked: false})
            property bool oledCare: true
            property alias care: effect
            property alias list: list
            function setting(key, fallback) { return tasks[key] ?? fallback }
            Item { id: list; anchors.fill: parent }
            OledCare { id: effect; widget: tasks; fallback: list; fadeDuration: 20 }
          }
        }
      }
      MouseArea {
        id: status
        anchors.right: parent.right
        width: 50
        height: parent.height
        property int clicks: 0
        onClicked: clicks++
      }
    }
  }

  TestCase {
    name: "OledCare"
    when: windowShown
    function init() {
      mouseMove(surface, 320, 70)
      surface.active = true
    }
    function cleanup() { surface.active = false }

    function test_row() {
      const row = surface.item
      const care = row.tasks.care
      compare(care.row, row)
      tryCompare(row, "opacity", 0.78)
      for (let i = 0; i < care.offsets.length; i++) {
        compare(care.phase, i)
        verify(Math.abs(row.x) <= 2 && Math.abs(row.y) <= 1)
        compare(row.width, surface.width)
        compare(row.height, surface.height)
        care.advance()
      }
      compare(care.phase, 0)
      care.advance()
      compare(row.y, -1)
      mouseMove(surface, 615, 20)
      tryCompare(row, "opacity", 1)
      care.advance()
      compare(care.phase, 1)
      mouseClick(surface, 615, 20)
      compare(row.button.clicks, 1)
      mouseMove(surface, 320, 70)
      tryCompare(row, "opacity", 0.78)
      row.tasks.oledCare = false
      compare(row.opacity, 1)
      compare(row.x, 0)
      compare(row.y, 0)
    }

    function test_global_keeps_only_dimming() {
      const row = surface.item
      row.tasks.care.advance()
      compare(row.x, 1)
      row.tasks.care.globalShift = true
      row.tasks.care.advance()
      compare(row.x, 0)
      compare(row.y, 0)
      compare(row.tasks.care.phase, 1)
      tryCompare(row, "opacity", 0.78)
      mouseMove(surface, 615, 20)
      tryCompare(row, "opacity", 1)
      row.tasks.care.globalShift = false
      compare(row.x, 1)
    }

    function test_fallback() {
      const row = surface.item
      row.host.pool = null
      compare(row.opacity, 1)
      compare(row.tasks.care.row, row.tasks.list)
      tryCompare(row.tasks.list, "opacity", 0.78)
      row.tasks.care.phase = 1
      compare(row.tasks.list.x, 1)
      compare(row.tasks.list.y, -1)
    }

    function test_unload() {
      const row = surface.item
      row.tasks.care.phase = 1
      row.tasks.parent.active = false
      tryCompare(row, "opacity", 1)
      compare(row.x, 0)
      compare(row.y, 0)
    }
  }
}
