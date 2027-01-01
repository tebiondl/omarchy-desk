assert(os.getenv("DESK_TEST_HOME") == os.getenv("HOME") and os.getenv("HOME"), "Use make test with an isolated home")
local geo = dofile("hypr/geometry.lua")
package.loaded["hypr.desk.geometry"] = geo
local area = geo.area({x=-960,y=0,width=1600,height=1200,scale=1.25,transform=1,
                        reserved={top=24,bottom=40,right=12,left=10}})
assert(area.x==-950 and area.y==24 and area.w==938 and area.h==1216)
local p = geo.clamp({x=-100,y=-20,w=1900,h=2400},area,30)
assert(p.x==-950 and p.y==54 and p.w==938 and p.h==1186)
assert(not geo.decode("app 0 0 100001 42 0"))
assert(not geo.decode("app 0 0 10 5 1 trailing"))
assert(not geo.key("user/path"))
assert(geo.key("Org.Example.App")=="org.example.app")

local calls, events, windows, keys = {}, {}, {}, {}
local function action(name)
  return function(args) return {name=name, args=args} end
end
local active
hl = {
  on=function(name, fn) events[name]=fn end, get_windows=function() return windows end,
  get_window=function(addr) return windows[addr:sub(9)] end,
  get_active_window=function() return active end,
  timer=function(callback) callback() end, get_config=function() return 30 end,
  dispatch=function(cmd) table.insert(calls,cmd) end, plugin={hyprbars={}},
  exec_cmd=function(cmd) table.insert(calls,{name=cmd}) end,
  version=function() return "test" end, env=function() end,
  dsp={window={move=action("move"), resize=action("resize"), fullscreen=action("fullscreen")},
       focus=action("focus")}
}
o = {
  has_tag=function(w,tag) return w.tags[tag] == true end,
  rebind=function(key,desc,fn) keys[key]=fn end,
  shell_quote=function(value) return value end
}
local function open(addr, regular)
  local w = {
    address=addr, class="Browser", mapped=true, floating=true, fullscreen=0,
    tags={["omarchy-mode-opened"]=regular,["omarchy-floating-workspace"]=true},
    monitor={x=10,y=0,width=1440,height=900,scale=1,reserved={bottom=50}},
    size={x=800,y=450},at={x=80,y=80},workspace={id=1},
  }
  windows[addr]=w
  events["window.open"](w)
  return w
end
local function close(w)
  events["window.close"](w)
  windows[w.address]=nil
end
dofile("hypr/memory.lua")
local first=open("0x1",true)
local second=open("0x2",true)
second.size.x=950
close(second)
close(first)
assert(#calls==0)
dofile("hypr/memory.lua")
close(open("0x3",false))
assert(#calls==0)
active=open("0x4",true)
assert(#calls==2 and calls[1].args.x==800 and calls[2].args.x==80)
active.fullscreen=1
close(active)
calls={}
active=open("0x5",true)
assert(#calls==3 and calls[3].name=="fullscreen")
calls={}
package.loaded["hypr.desk.options"]={shortcuts=true}
package.loaded["hypr.desk.history"]=true
package.loaded["hypr.desk.titlebars"]=true -- covered by tests/titlebars.lua
dofile("hypr/after.lua")
active.fullscreen=2
keys["SUPER + DOWN"]()
assert(#calls==0)
active.fullscreen=1
keys["SUPER + DOWN"]()
assert(calls[1].args.action=="unset")
active.fullscreen=0
keys["SUPER + UP"]()
assert(calls[2].args.action=="set")
keys["SUPER + DOWN"]()
assert(calls[3].name:match("minimize 0x5$"))
active.floating=false
keys["SUPER + LEFT"]()
assert(calls[4].args.direction=="l")
active.floating=true
hl.plugin.desk={snap=function(key) assert(key=="right"); return true end}
keys["SUPER + RIGHT"]()
assert(#calls==4)
print("Geometry, window memory, dialog exclusion and keyboard events OK")

-- A replacement maximization is distinguishable from a manual restore only
-- after Hyprland finishes the fullscreen transition.
local pending = {}
hl.timer=function(fn) table.insert(pending,fn) end
local function flush()
  while #pending>0 do table.remove(pending,1)() end
end
hl.dsp.window.tag=action("tag")
hl.dsp.window.alter_zorder=action("raise")
hl.dispatch=function(cmd)
  if cmd.name=="tag" then
    local tag=cmd.args.tag
    cmd.args.window.tags[tag:sub(2)]=tag:sub(1,1)=="+"
  elseif cmd.name=="fullscreen" then
    cmd.args.window.fullscreen=1
    cmd.args.window.workspace.fullscreen_window=cmd.args.window
  end
end
local behind=active
local front=open("0x6",true)
front.workspace=behind.workspace
hl.get_workspace=function() return behind.workspace end
hl.get_workspace_windows=function() return {behind,front} end
hl.get_windows=hl.get_workspace_windows
behind.fullscreen=1
dofile("hypr/history.lua")
behind.fullscreen=0
events["window.fullscreen"](behind)
front.fullscreen=1
front.workspace.fullscreen_window=front
events["window.fullscreen"](front)
flush()
assert(behind.tags["desk-max-behind"])
active=front
front.fullscreen=0
front.workspace.fullscreen_window=nil
events["window.fullscreen"](front)
flush()
assert(behind.fullscreen==1 and front.fullscreen==0 and not behind.tags["desk-max-behind"])
active=behind
events["window.fullscreen"](behind)
behind.fullscreen=2
events["window.fullscreen"](behind)
flush()
assert(behind.tags["desk-max-before-fullscreen"])
behind.fullscreen=0
behind.workspace.fullscreen_window=nil
events["window.fullscreen"](behind)
flush()
assert(behind.fullscreen==1 and not behind.tags["desk-max-before-fullscreen"])
print("Maximize history, manual restore and fullscreen transitions OK")
