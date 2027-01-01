import QtQuick
import QtTest
import "../plugin/Safe.js" as Safe

TestCase {
  name: "TerminalTabs"
  function tab(index, active, grouped) {
    return {key: "omarchy-terminal", win: {
      wayland: {activated: active},
      lastIpcObject: {tags: ["desk-terminal*"], grouped: grouped, focusHistoryID: index}
    }}
  }
  function test_group() {
    const group = ["0x1", "0x2"]
    const first = tab(2, false, group)
    const second = tab(1, false, group)
    const detached = tab(0, true, [])
    const pinned = {key: "omarchy-browser", win: null}
    const items = [pinned, first, second, detached]
    compare(Safe.collapseTabs(items), [pinned, second, detached])
    first.win.wayland.activated = true
    compare(Safe.collapseTabs(items), [pinned, first, detached])
    first.win.lastIpcObject.grouped = []
    second.win.lastIpcObject.grouped = ["0x2"]
    compare(Safe.collapseTabs(items), items)
  }
  function test_unmanaged() {
    const group = ["0x1", "0x2"]
    const items = [tab(1, false, group), tab(0, true, group)]
    for (const item of items) item.win.lastIpcObject.tags = []
    compare(Safe.collapseTabs(items), items)
  }
}
