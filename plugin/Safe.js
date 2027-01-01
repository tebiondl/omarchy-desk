function plain(value) {
  return String(value || "").replace(/</g,"‹").replace(/>/g,"›").replace(/&/g,"＆").replace(/[\x00-\x1f]/g," ").slice(0,120)
}

// A newly mapped tab can arrive before its own IPC record. Use either
// member's group list, and a stable key even while tabs change order.
function collapseTabs(tasks) {
  const byAddress = new Map()
  const metadata = tasks.map(task => {
    if (!task.win || (task.key !== "omarchy-terminal" && task.key !== "folio")) return null
    const tag = task.key === "folio" ? "desk-files" : "desk-terminal"
    const data = task.ipc ?? task.win.lastIpcObject
    const id = String(task.win.address || data?.address || "").replace(/^0x/,"")
    const members = data?.grouped
    if (members?.length > 1 && data.tags?.some(t => t === tag || t === tag + "*")) {
      const ids = Array.from(members, m => String(m).replace(/^0x/,"")).sort()
      for (const member of ids) byAddress.set(task.key + ":" + member,ids[0])
    }
    return {id:id, rank:task.win.wayland?.activated ? -1 :
      data?.focusHistoryID >= 0 ? data.focusHistoryID : Infinity}
  })
  const groups = new Map()
  const result = []
  tasks.forEach((task,i) => {
    const meta = metadata[i]
    const key = meta && byAddress.get(task.key + ":" + meta.id)
    if (!key) {
      result.push(task)
      return
    }
    const old = groups.get(key)
    if (!old) {
      groups.set(key, {index:result.length, rank:meta.rank})
      result.push(task)
    } else if (meta.rank < old.rank) {
      old.rank = meta.rank
      result[old.index] = task
    }
  })
  return result
}
