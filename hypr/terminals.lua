-- Manage ordinary app windows only. Folio's chooser and preview have
-- separate IDs. Each app class has its own set of independent tab groups.
local options = package.loaded["hypr.desk.options"] or {}
local classes = [[^(foot|org\.codeberg\.dnkl\.foot|org\.omarchy\.terminal|kitty|Alacritty|com\.mitchellh\.ghostty|wezterm|org\.wezfurlong\.wezterm)$]]
local function tab_window(w)
  return w and w.mapped and w.floating and w.workspace and not w.pinned
    and (o.has_tag(w, "desk-terminal") or (o.has_tag(w, "desk-files") or o.has_tag(w,"desk-app-tab")))
    and not o.has_tag(w, "pip")
end

-- Keep initial placement independent of the focused group. A late open event
-- is the only time we add a tab. Moving or focusing a detached tab is inert.
if options.terminalTabs ~= false then
  hl.window_rule({name="desk-terminal-tabs", match={class=options.terminalPattern or classes, modal=false},
                  tag="+desk-terminal", group="barred"})
end
if options.fileTabs ~= false then
  hl.window_rule({name="desk-file-tabs", match={class=options.filePattern or [[^(folio|org\.omarchy\.folio)$]], modal=false},
                  tag="+desk-files", group="barred"})
end
for index, pattern in ipairs(options.tabPatterns or {}) do
  hl.window_rule({name="desk-app-tabs-"..index, match={class=pattern, modal=false},
                  tag="+desk-app-tab", group="barred"})
end
-- Desk handles tab drops locally. Leave unrelated Hyprland groups alone.
local bar = {enabled=true, disable_when_only=false}
-- Reserve space for the Desk strip even in themes without a background.
if not hl.get_config("group.groupbar.gradients") then bar.render_titles = true end
-- Hyprland draws a translucent gradient underneath the tab strip. Its
-- radius is in physical pixels and is shared by all native group bars.
local rounding = tonumber(hl.get_config("decoration.rounding")) or 0
if rounding > 0 and hl.get_config("group.groupbar.gradients")
    and hl.get_config("group.groupbar.gradient_rounding") == 0 then
  local scale = 1
  for _,monitor in ipairs(hl.get_monitors()) do scale = math.max(scale, monitor.scale) end
  bar.gradient_rounding = math.min(40, math.ceil(rounding * scale) + 1)
  bar.gradient_round_only_edges = true
end
hl.config({group={groupbar=bar}})

local function tab_group(w)
  if not tab_window(w) or not w.group then return false end
  for _,member in ipairs(w.group.members) do
    if not tab_window(member) or member.class ~= w.class then return false end
  end
  return true
end

-- Hyprland emits close before it snapshots the departing client and removes
-- it from its group. Skip only that snapshot, regardless of how the tab exits.
local closing = "desk-tab-closing"
hl.window_rule({name="desk-terminal-close",match={tag=closing},no_anim=true})
hl.on("window.close",function(w)
  if tab_group(w) and w.group.size > 1 then
    hl.dispatch(hl.dsp.window.tag({window=w,tag="+"..closing}))
  end
end)
-- A client may remap the same surface after closing it.
hl.on("window.open_early",function(w)
  if o.has_tag(w,closing) then
    hl.dispatch(hl.dsp.window.tag({window=w,tag="-"..closing}))
  end
end)

-- Hide the standard titlebar only while a floating group supplies controls.
-- Ungrouping manually must give the window its normal titlebar back.
local function frame(w)
  if not w or not w.mapped or not hl.plugin.hyprbars then return end
  local tagged = o.has_tag(w,"desk-tab-frame")
  local grouped = tab_group(w)
  if tagged ~= grouped then
    hl.dispatch(hl.dsp.window.tag({window=w,tag=(grouped and "+" or "-").."desk-tab-frame"}))
  end
end
if hl.plugin.hyprbars then
  hl.window_rule({name="desk-terminal-frame",match={tag="desk-tab-frame"},["hyprbars:no_bar"]=true})
  for _,w in ipairs(hl.get_windows()) do frame(w) end
  hl.on("window.active",frame)
end

-- Center the whole frame above the panel, including the tab strip.
-- Only override Omarchy's initial cascade. Explicit float rules keep their
-- placement, and optional per-app memory can still restore a saved position.
local function first_tab(w)
  hl.dispatch(hl.dsp.group.toggle({window=w}))
  frame(w)
  if not w.group or not o.has_tag(w,"omarchy-mode-opened") then return end
  local function value(key) return tonumber(hl.get_config(key)) or 0 end
  local height = value("group.groupbar.height") + value("group.groupbar.indicator_height")
    + value("group.groupbar.indicator_gap") + value("group.groupbar.gaps_out")
  if hl.get_config("group.groupbar.keep_upper_gap") then height = height + value("group.groupbar.gaps_out") end
  hl.dispatch(hl.dsp.window.center({window=w}))
  hl.dispatch(hl.dsp.window.move({window=w,relative=true,x=0,y=math.floor(height/2)}))
end

local function available(w, incoming)
  if not tab_window(w) or w.address == incoming.address or w.class ~= incoming.class then return false end
  if w.workspace.name ~= "special:minimized" and
      (w.workspace.id < 1 or w.hidden or not o.has_tag(w,"omarchy-floating-workspace")) then return false end
  if options.groupAcrossWorkspaces == false and w.workspace.id ~= incoming.workspace.id then return false end
  local group = w.group
  if group then
    if group.locked or group.denied or not group.current or group.current.address ~= w.address then return false end
    for _,member in ipairs(group.members) do
      if not tab_window(member) or member.class ~= incoming.class then return false end
    end
  end
  return true
end

local function rank(w)
  local index = w.focus_history_id
  return index and index >= 0 and index or math.huge
end

hl.on("window.open", function(w)
  if not tab_window(w) or w.group or w.workspace.id < 1 or w.fullscreen ~= 0
      or not o.has_tag(w,"omarchy-floating-workspace") then return end
  local active = hl.get_active_window()
  local focus = active and active.address == w.address
  local host
  for _,candidate in ipairs(hl.get_windows()) do
    if available(candidate, w) and (not host or rank(candidate) < rank(host)) then host = candidate end
  end
  if not host or options.autoGroup == false then return first_tab(w) end

  -- Moving the group out of the minimized workspace first keeps all tabs
  -- reachable and leaves their running shells in their original directories.
  if host.workspace.name == "special:minimized" then
    hl.dispatch(hl.dsp.window.move({window=host, workspace=tostring(w.workspace.id), follow=false}))
    if host.workspace.name == "special:minimized" then return end
  end
  local prior, pos = host.fullscreen, host.at
  local created = not host.group
  if created then hl.dispatch(hl.dsp.group.toggle({window=host})) end
  local group = host.group
  if not group or group.denied or group.locked then return end
  -- Group indices are one-based. An omitted index follows the global
  -- insert_after_current preference, which belongs to other window groups.
  group:add(w, group.size + 1)
  local joined = w.group == group
  if created and not joined and group.size == 1 then
    hl.dispatch(hl.dsp.group.toggle({window=host}))
  end
  -- Creating a group clears maximization. Later tab changes transfer it natively.
  if created and prior ~= 0 then
    hl.dispatch(hl.dsp.window.fullscreen({window=joined and w or host, action="set",
      mode=prior == 2 and "fullscreen" or "maximized"}))
  end
  if joined then frame(host); frame(w) end
  if joined and prior == 0 and w.fullscreen == 0 and (w.at.x ~= pos.x or w.at.y ~= pos.y) then
    hl.dispatch(hl.dsp.window.move({window=w,relative=false,x=pos.x,y=pos.y}))
  end
  -- The opening animation already started at the standalone window's
  -- cascade position. Commit this tab's final geometry before the first frame.
  if joined and hl.plugin.desk_tabs then hl.plugin.desk_tabs.settle(w) end
  if joined and focus then
    hl.dispatch(hl.dsp.focus({window=w}))
    hl.dispatch(hl.dsp.window.alter_zorder({window=w,mode="top"}))
  end
end)
