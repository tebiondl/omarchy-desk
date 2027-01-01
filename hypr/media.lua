-- Optional media row for keyboards that send plain F1-F12.
local options = require("hypr.desk.options")
local actions = {
  {"Displays", {panel="omarchy.monitor"}},
  {"Emoji", {panel="omarchy.emojis"}},
  {"Brightness down", {brightness="lower"}, true, true},
  {"Brightness up", {brightness="raise"}, true, true},
  {"Keyboard backlight", "omarchy-brightness-keyboard cycle", true},
  {"Mute", {audio="mute-toggle"}, true},
  {"Volume down", {audio="lower"}, true, true},
  {"Volume up", {audio="raise"}, true, true},
  {"Microphone mute", "omarchy-audio-input-mute", true},
  {"Play or pause", {ipc="media.playPause"}},
  {"Applications", {ipc="omarchy.dock.apps"}},
  {"Screenshot", "omarchy-capture-screenshot"},
}

local function device(name)
  if type(name) == "string" and name ~= "" then return {inclusive=true, list={name}} end
end

local function bind(index, target, passthrough)
  local key, a = "F"..index, actions[index]
  o.bind(key, a[1], a[2], {device=target, locked=a[3], repeating=a[4]})
  if not passthrough then return end
  o.bind("SUPER + "..key, "Send "..key, function()
    hl.dispatch(hl.dsp.send_key_state({mods="", key=key, state="down"}))
    hl.timer(function()
      hl.dispatch(hl.dsp.send_key_state({mods="", key=key, state="up"}))
    end, {timeout=50, type="oneshot"})
  end, {device=target})
end

local row, volume = device(options.mediaDevice), device(options.volumeDevice)
if row then
  for i=1,#actions do bind(i, row, true) end
end
if volume and options.mediaDevice ~= options.volumeDevice then
  bind(7, volume)
  bind(8, volume)
end
local hotkey = device(options.launchDevice)
if hotkey then
  o.bind("XF86Launch2", "Applications", {ipc="omarchy.dock.apps"}, {device=hotkey})
end
