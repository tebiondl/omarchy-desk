local home = os.getenv("HOME")
local path = home .. "/.local/share/omarchy-desk"
local bin = path .. "/bin"
local options = require("hypr.desk.options")
local so = path .. "/desk-" .. hl.version() .. ".so"
local file = options.native ~= false and io.open(so, "rb")
if file then
  file:close()
  hl.plugin.load(so)
end
if options.stacking ~= false and not package.loaded["hypr.maximize-history"] then require("hypr.desk.history") end
if hl.plugin.desk and (options.terminalTabs ~= false or options.fileTabs ~= false or #(options.tabPatterns or {}) > 0) then
  require("hypr.desk.terminals")
end
if options.titles ~= false then require("hypr.desk.titlebars") end
if options.memory then require("hypr.desk.memory") end

-- The native Omarchy titlebar invokes this command by name, also with the dock off.
if options.minimize ~= false then
  local dirs = { bin }
  for entry in os.getenv("PATH"):gmatch("[^:]+") do
    if entry ~= bin then dirs[#dirs+1] = entry end
  end
  hl.env("PATH", table.concat(dirs, ":"))
end

if options.shortcuts then
  local function arrow(key)
    local w = hl.get_active_window()
    if not w then return end
    if not w.floating or not o.has_tag(w, "omarchy-floating-workspace") then
      hl.dispatch(hl.dsp.focus({direction=key:sub(1,1)}))
      return
    end
    if w.fullscreen == 2 or w.pinned or o.has_tag(w,"pip") then return end
    if w.fullscreen == 1 then
      if key == "up" then return end
      if key ~= "down" and not hl.plugin.desk then return end
      hl.dispatch(hl.dsp.window.fullscreen({window=w,mode="maximized",action="unset"}))
      if key == "down" then return end
    end
    if hl.plugin.desk and hl.plugin.desk.snap(key) then return end
    if key == "up" then
      hl.dispatch(hl.dsp.window.fullscreen({window=w,mode="maximized",action="set"}))
    elseif key == "down" then
      hl.exec_cmd(o.shell_quote(bin .. "/omarchy-hyprland-window-minimize") .. " " .. o.shell_quote(w.address))
    end
  end
  for _,key in ipairs({"left","right","up","down"}) do
    o.rebind("SUPER + " .. key:upper(), "Desk: " .. key, function() arrow(key) end)
  end
end

if options.desktopKeys then
  local keys = options.keys or {close="ALT + F4", files="SUPER + E", launcher="SUPER + R"}
  if keys.close ~= "" then o.rebind(keys.close, "Close window", hl.dsp.window.close()) end
  if keys.files ~= "" then o.rebind(keys.files, "Open files", {omarchy="files"}) end
  if keys.launcher ~= "" then o.rebind(keys.launcher, "Applications", {ipc="omarchy.dock.apps"}) end
end
if options.mouse then
  hl.config({ input = {follow_mouse=2}, cursor = {no_warps=options.noWarps ~= false} })
end
if options.grab or options.borders then
  hl.config({general = {resize_on_border=true, extend_border_grab_area=options.grab or 10}})
end
if options.magnets or options.borders then
  local gaps = options.magnets or {windowGap=10,monitorGap=14}
  hl.config({general = {snap = {enabled=true, window_gap=gaps.windowGap,
    monitor_gap=gaps.monitorGap, respect_gaps=false}}})
end
if options.touchpad then
  hl.config({input = {touchpad = {natural_scroll=options.naturalScroll ~= false,
    clickfinger_behavior=options.clickfinger == true}}})
end
require("hypr.desk.media")
