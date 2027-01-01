local home = os.getenv("HOME")
local path = home .. "/.local/share/omarchy-desk"
local bin = path .. "/bin"
local options = require("hypr.desk.options")
local so = path .. "/desk-" .. hl.version() .. ".so"
local file = io.open(so, "rb")
if file then
  file:close()
  hl.plugin.load(so)
end
if not package.loaded["hypr.maximize-history"] then require("hypr.desk.history") end
if hl.plugin.desk and (options.terminalTabs ~= false or options.fileTabs ~= false) then
  require("hypr.desk.terminals")
end
require("hypr.desk.titlebars")
if options.memory then require("hypr.desk.memory") end

-- The native Omarchy titlebar invokes this command by name, also with the dock off.
local dirs = { bin }
for entry in os.getenv("PATH"):gmatch("[^:]+") do
  if entry ~= bin then dirs[#dirs+1] = entry end
end
hl.env("PATH", table.concat(dirs, ":"))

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
  o.rebind("ALT + F4", "Close window", hl.dsp.window.close())
  o.rebind("SUPER + E", "Open files", { omarchy = "files" })
  o.rebind("SUPER + R", "Applications", { ipc = "omarchy.dock.apps" })
end
if options.mouse then
  hl.config({ input = {follow_mouse=2}, cursor = {no_warps=true} })
end
if options.borders then
  hl.config({general = {
    resize_on_border = true, extend_border_grab_area = 10,
    snap = {enabled=true, window_gap=10, monitor_gap=14, respect_gaps=false},
  }})
end
if options.touchpad then
  hl.config({input = {touchpad = {natural_scroll=true, clickfinger_behavior=false}}})
end
if type(options.volumeDevice) == "string" and options.volumeDevice ~= "" then
  local device = {inclusive=true, list={options.volumeDevice}}
  o.bind("F7", "Volume down", {audio="lower"}, {device=device,locked=true,repeating=true})
  o.bind("F8", "Volume up", {audio="raise"}, {device=device,locked=true,repeating=true})
end
