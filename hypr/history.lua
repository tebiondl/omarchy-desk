-- Match the compositor state so restoring a window brings back its theme radius.
if (package.loaded["hypr.desk.options"] or {}).squareCorners ~= false then
  hl.window_rule({name="desk-square-maximized", match={fullscreen_state_internal=1}, rounding=0})
end

-- Hyprland has one native maximized surface per workspace. Keep the others
-- in their stacking order and transfer that slot before the next frame.
local parked = "desk-max-behind"
local video = "desk-max-before-fullscreen"
local minimized = "desk-max-minimized"
local last, leaving = {}, {}

local function normal(w)
  if not w or not w.workspace or (tonumber(w.workspace.id) or 0) <= 0 or not w.floating
      or w.pinned or o.has_tag(w,"pip") or not o.has_tag(w,"omarchy-floating-workspace") then return false end
  return not w.group or (w.group.current and w.group.current.address == w.address)
end

local function mark(w, tag, on)
  if o.has_tag(w, tag) ~= on then
    hl.dispatch(hl.dsp.window.tag({ window = w, tag = (on and "+" or "-") .. tag }))
  end
end

-- Group members share the frame. Alt-Tab can target an inactive member
-- and closing the selected tab can promote any remaining member.
local function park(w, on)
  if w.group and (o.has_tag(w,"desk-terminal") or (o.has_tag(w,"desk-files") or o.has_tag(w,"desk-app-tab"))) then
    for _, member in ipairs(w.group.members) do mark(member, parked, on) end
  else
    mark(w, parked, on)
  end
end

local function later(fn)
  hl.timer(fn, { type = "oneshot", timeout = 1 })
end

local function settle(w, opening)
  if hl.plugin.desk_stack then hl.plugin.desk_stack.settle(w, opening) end
end

local function recover(w)
  if not normal(w) or w.fullscreen ~= 0 or not w.mapped or w.hidden then return end
  hl.dispatch(hl.dsp.window.fullscreen({ mode = "maximized", action = "set", window = w }))
end

-- Reveal the next maximized window *under* all more recent normal windows.
-- Hyprland may drop keyboard focus when it temporarily blocks the floaters.
local function reveal(id)
  local ws = hl.get_workspace(tostring(id))
  if not ws or ws.fullscreen_window then return end
  -- Hyprland returns workspace windows in bottom-to-top order.
  local candidate
  for _, w in ipairs(hl.get_workspace_windows(tostring(id))) do
    if normal(w) and w.mapped and not w.hidden and o.has_tag(w, parked) then
      candidate = w
    end
  end
  if not candidate then return end
  local front = hl.get_active_window()
  recover(candidate)
  if normal(front) and front.mapped and front.workspace.id == id and front.address ~= candidate.address then
    local active = hl.get_active_window()
    if not active or active.address ~= front.address then hl.dispatch(hl.dsp.focus({ window = front })) end
    if not hl.plugin.desk_stack then
      hl.dispatch(hl.dsp.window.alter_zorder({ mode = "top", window = front }))
    end
  end
end

for _, w in ipairs(hl.get_windows()) do
  if w.fullscreen ~= 0 then last[w.address] = w.fullscreen end
end

local function fullscreen(w, opening)
  local prior, mode = last[w.address], w.fullscreen
  last[w.address] = mode ~= 0 and mode or nil
  if w.workspace and w.workspace.name == "special:minimized" and w.floating then
    if prior == 1 and mode == 0 then mark(w, minimized, true) end
    return
  end
  if not normal(w) then return end
  local id, address = w.workspace.id, w.address
  if mode ~= 0 then
    -- Replacement emits two consecutive events. Resolve the outgoing window
    -- synchronously so even a rapid A -> B -> A never sees stale tags.
    local previous = leaving[id]
    leaving[id] = nil
    if previous and previous.address ~= address then
      local old = hl.get_window("address:" .. previous.address)
      if normal(old) and old.mapped and old.workspace.id == id and old.fullscreen == 0
          and (previous.mode == 1 or o.has_tag(old, video)) then
        park(old, true)
      end
    end
    if mode == 1 then
      local transfer = previous or o.has_tag(w, parked) or o.has_tag(w, minimized) or o.has_tag(w, video)
      park(w, false)
      mark(w, video, false)
      mark(w, minimized, false)
      if transfer or opening then settle(w, opening) end
    elseif prior == 1 or (previous and previous.address == address and previous.mode == 1) then
      mark(w, video, true)
    end
    return
  end
  if prior ~= 1 and prior ~= 2 then return end
  -- With no replacement, this is a restore, close, move, or fullscreen exit.
  local change = {address=address,mode=prior}
  leaving[id] = change
  later(function()
    if leaving[id] ~= change then return end
    leaving[id] = nil
    local current = hl.get_window("address:" .. address)
    if prior == 2 and normal(current) and current.workspace.id == id and o.has_tag(current, video) then
      recover(current)
    end
    reveal(id)
  end)
end

hl.on("window.fullscreen", function(w) fullscreen(w, false) end)
-- Hyprland starts the opening animation after its fullscreen event. Omarchy
-- can also claim the new window for the floating workspace at this point.
hl.on("window.open", function(w)
  if w.fullscreen == 1 or w.fullscreen == 2 then fullscreen(w, true) end
end)

hl.on("window.move_to_workspace", function(w, ws)
  if not ws or (tonumber(ws.id) or 0) <= 0 or not o.has_tag(w, minimized) then return end
  local address = w.address
  later(function()
    local restored = hl.get_window("address:" .. address)
    if normal(restored) and o.has_tag(restored,minimized) then recover(restored) end
  end)
end)

hl.on("window.active", function(w)
  if not normal(w) or w.fullscreen ~= 0 then return end
  if w.group and (o.has_tag(w,"desk-terminal") or (o.has_tag(w,"desk-files") or o.has_tag(w,"desk-app-tab"))) then
    for _, member in ipairs(w.group.members) do
      if o.has_tag(member, parked) then park(w,true); break end
    end
  end
  if not o.has_tag(w,parked) and not o.has_tag(w,minimized) then return end
  local active = hl.get_active_window()
  if active and active.address == w.address then recover(w) end
end)

hl.on("window.close", function(w)
  last[w.address] = nil
  if not normal(w) or w.fullscreen == 0 then return end
  if w.fullscreen == 1 and w.group and w.group.size > 1 then park(w,true) end
  local id = w.workspace.id
  later(function() reveal(id) end)
end)
