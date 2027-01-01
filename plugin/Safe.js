function plain(value) {
  return String(value || "").replace(/</g,"‹").replace(/>/g,"›").replace(/&/g,"＆").replace(/[\x00-\x1f]/g," ").slice(0,120)
}

// A group uses one task button. Prefer the selected tab, then the last focused
// member when another application currently has focus.
function collapseTabs(tasks) {
  const result = []
  const groups = new Map()
  for (const task of tasks) {
    const data = task.key === "omarchy-terminal" && task.win?.lastIpcObject
    const members = data?.grouped
    if (!members || members.length < 2 || !data.tags?.some(t => /^desk-terminal\*?$/.test(t))) {
      result.push(task)
      continue
    }
    const key = members[0]
    const rank = task.win.wayland?.activated ? -1 : data.focusHistoryID >= 0 ? data.focusHistoryID : Infinity
    const old = groups.get(key)
    if (!old) {
      groups.set(key, {index:result.length, rank:rank})
      result.push(task)
    } else if (rank < old.rank) {
      old.rank = rank
      result[old.index] = task
    }
  }
  return result
}
