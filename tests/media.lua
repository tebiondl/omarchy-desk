local bindings = {}
local options = {}
package.loaded["hypr.desk.options"] = options
o = {bind=function(key,_,action,settings)
  assert(settings.device.inclusive and not bindings[key])
  bindings[key] = {device=settings.device.list[1], action=action, repeating=settings.repeating}
end}
dofile("hypr/media.lua")
assert(not next(bindings))
options.volumeDevice = "laptop"
dofile("hypr/media.lua")
assert(bindings.F7.action.audio=="lower" and bindings.F8.action.audio=="raise")
assert(bindings.F7.repeating and not bindings.F6)
bindings = {}
options.mediaDevice = "laptop"
options.launchDevice = "hotkeys"
dofile("hypr/media.lua")
assert(bindings.F1.device=="laptop" and bindings.F12.device=="laptop")
assert(bindings.XF86Launch2.device=="hotkeys")
local states = {}
hl = {dispatch=function(event) states[#states+1]=event.state end,
      dsp={send_key_state=function(event) assert(event.key=="F7"); return event end},
      timer=function(callback) callback() end}
bindings["SUPER + F7"].action()
assert(states[1]=="down" and states[2]=="up")
