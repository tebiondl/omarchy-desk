import QtQuick
import QtTest
import "../plugin/Safe.js" as Safe

TestCase {
  name: "TerminalTabs"
  function tab(index, active, grouped) {
    return {key: "omarchy-terminal", win: {
      address: String(index),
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
  function test_lateRecordAndReorder() {
    const a=tab(1,false,["0x1","0x2"])
    const b=tab(2,true,[])
    const c=tab(3,false,["0x3","0x4"])
    const d=tab(4,false,["0x4","0x3"])
    compare(Safe.collapseTabs([a,b,c,d]),[b,c])
    b.win.lastIpcObject.grouped=["0x2","0x1"]
    compare(Safe.collapseTabs([a,b,c,d]),[b,c])
    a.win.lastIpcObject.grouped=["0x1"]
    b.win.lastIpcObject.grouped=["0x2"]
    compare(Safe.collapseTabs([a,b,c,d]),[a,b,c])
  }
  function test_separateFolderAndTerminalGroups() {
    const term = tab(1,true,["0x1","0x2"])
    const other = tab(2,false,["0x1","0x2"])
    const a = tab(3,false,["0x3","0x4"])
    const b = tab(4,true,[])
    for (const folder of [a,b]) {
      folder.key = "folio"
      folder.win.lastIpcObject.tags = ["desk-files*"]
    }
    const items = [a,term,b,other]
    compare(Safe.collapseTabs(items),[b,term])
    a.win.lastIpcObject.grouped = ["0x3"]
    compare(Safe.collapseTabs(items),[a,term,b])
  }
  function test_customClasses() {
    const a=tab(1,false,["0x1","0x2"]), b=tab(2,true,["0x1","0x2"])
    const other=tab(3,false,[])
    for (const t of [a,b,other]) t.win.lastIpcObject.tags = ["desk-app-tab*"]
    a.key = b.key = "org.example.Demo"
    other.key = "org.example.Second"
    compare(Safe.collapseTabs([a,b,other]), [b,other])
  }
  function test_unmanaged() {
    const group = ["0x1", "0x2"]
    const items = [tab(1, false, group), tab(0, true, group)]
    for (const item of items) item.win.lastIpcObject.tags = []
    compare(Safe.collapseTabs(items), items)
  }
}
