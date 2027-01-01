import QtQuick

Item {
  id: care
  required property Item widget
  required property Item fallback
  required property int fadeDuration
  property bool globalShift: false

  // Omarchy 4.6 hosts each widget in a Loader. The pool belongs to this
  // screen's row of modules, separate from the background and reserved area.
  // If that structure changes, limit the effect to Desk's own ListView.
  readonly property Item row: {
    const host = widget.parent?.parent
    const modules = host?.pool?.parent
    if (host?.activeItem === widget && modules?.parent instanceof Loader
        && modules.parent.item === modules && modules.anchors.fill === modules.parent)
      return modules
    return fallback
  }
  property bool active: widget.visible && !widget.vertical && widget.setting("oledCare", true) === true
  // Release bindings while the host row is still alive during a plugin reload.
  Component.onDestruction: active = false

  property real strength: hover.hovered || !widget.setting("dim",true) ? 1 : widget.setting("dimOpacity",0.78)
  Behavior on strength {
    NumberAnimation { duration: care.fadeDuration; easing.type: Easing.OutCubic }
  }

  HoverHandler {
    id: hover
    parent: care.row.parent
    enabled: care.active
    blocking: false
  }

  // A small loop in whole logical pixels keeps text sharp and leaves room
  // for the active-window underline. Never move a target under the pointer.
  readonly property var offsets: [[0,0], [1,-1], [2,0], [1,1], [0,1], [-1,1], [-2,0], [-1,-1], [0,-1]]
  property int phase: 0
  readonly property int dx: globalShift ? 0 : offsets[phase][0]
  readonly property int dy: globalShift ? 0 : offsets[phase][1]
  function advance() {
    if (!globalShift && !hover.hovered) phase = (phase + 1) % offsets.length
  }

  Timer {
    interval: care.widget.setting("seconds",240) * 1000
    repeat: true
    running: care.active && care.widget.setting("shift",true) && !care.globalShift && !care.widget.underFullscreen && !care.widget.bar?.sessionLocked
    onTriggered: care.advance()
  }

  // Opposite margins preserve the row's dimensions. Binding restores the
  // host's values when this feature is disabled or the widget is removed.
  Binding { target: care.row; property: "opacity"; value: care.strength; when: care.active }
  Binding { target: care.row.anchors; property: "leftMargin"; value: care.dx; when: care.active }
  Binding { target: care.row.anchors; property: "rightMargin"; value: -care.dx; when: care.active }
  Binding { target: care.row.anchors; property: "topMargin"; value: care.dy; when: care.active }
  Binding { target: care.row.anchors; property: "bottomMargin"; value: -care.dy; when: care.active }
}
