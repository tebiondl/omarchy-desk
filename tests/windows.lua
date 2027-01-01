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
package.preload["hypr.desk.media"]=function() dofile("hypr/media.lua") end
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

-- Model Hyprland's single native slot and synchronous fullscreen events.
local pending, transfers = {}, {}
hl.timer=function(fn) table.insert(pending,fn) end
local function flush()
  while #pending>0 do table.remove(pending,1)() end
end
hl.dsp.window.tag=action("tag")
hl.dsp.window.alter_zorder=action("raise")
hl.plugin.desk_stack={settle=function(w)
  assert(w.fullscreen==1)
  table.insert(transfers,w)
end}
local function mode(w, value)
  local old=w.workspace.fullscreen_window
  if old and value~=0 then
    old.fullscreen=0
    w.workspace.fullscreen_window=nil
    events["window.fullscreen"](old)
  end
  w.fullscreen=value
  w.workspace.fullscreen_window=value~=0 and w or nil
  events["window.fullscreen"](w)
end
hl.dispatch=function(cmd)
  if cmd.name=="tag" then
    local tag=cmd.args.tag
    cmd.args.window.tags[tag:sub(2)]=tag:sub(1,1)=="+"
  elseif cmd.name=="fullscreen" then
    mode(cmd.args.window,1)
  elseif cmd.name=="focus" then
    active=cmd.args.window
  end
end
local behind=active
local front=open("0x6",true)
local middle=open("0x7",true)
local tab=open("0x8",true)
local ws=behind.workspace
front.workspace,middle.workspace,tab.workspace=ws,ws,ws
hl.get_workspace=function() return ws end
local z={behind,middle,front}
hl.get_workspace_windows=function() return z end
hl.get_windows=hl.get_workspace_windows
local corners
hl.window_rule=function(rule) if rule.name=="desk-square-maximized" then corners=rule end end
dofile("hypr/history.lua")
assert(corners and corners.match.fullscreen_state_internal==1 and corners.rounding==0)
local parked="desk-max-behind"
mode(behind,1)
assert(#transfers==0) -- ordinary manual maximize
active=front
mode(front,1)
assert(behind.tags[parked] and transfers[1]==front)
-- Return twice before timers run. Neither old timer may restore stale state.
active=behind
events["window.active"](active)
assert(front.tags[parked] and not behind.tags[parked] and behind.fullscreen==1)
active=front
events["window.active"](active)
flush()
assert(front.fullscreen==1 and behind.tags[parked] and #transfers==3)
mode(front,0)
flush()
assert(behind.fullscreen==1 and front.fullscreen==0 and not behind.tags[parked])
assert(active==front and middle.fullscreen==0)
active=behind
mode(behind,2)
flush()
assert(behind.tags["desk-max-before-fullscreen"])
mode(behind,0)
flush()
assert(behind.fullscreen==1 and not behind.tags["desk-max-before-fullscreen"])
-- Switching to another member and closing that tab keeps the same frame.
local group={size=2,current=behind,members={behind,tab}}
behind.group,tab.group=group,group
behind.tags["desk-terminal"],tab.tags["desk-terminal"]=true,true
z={behind,tab,middle,front}
active=front
mode(front,1)
assert(behind.tags[parked] and tab.tags[parked])
group.current,active=tab,tab
events["window.active"](tab)
assert(tab.fullscreen==1 and not behind.tags[parked] and not tab.tags[parked])
events["window.close"](tab)
mode(tab,0)
group.current,group.size,group.members,active=behind,1,{behind},behind
events["window.active"](behind)
flush()
assert(behind.fullscreen==1 and front.tags[parked])
-- A different maximized client can displace an already minimized one.
local special={name="special:minimized",id=-2}
behind.workspace=special
mode(behind,0)
assert(behind.tags["desk-max-minimized"])
behind.workspace=ws
ws.fullscreen_window=nil
events["window.move_to_workspace"](behind,ws)
flush()
assert(behind.fullscreen==1 and not behind.tags["desk-max-minimized"])
-- A client can request maximization before Omarchy claims it on window.open.
front.tags["omarchy-floating-workspace"]=false
mode(front,1)
front.tags["omarchy-floating-workspace"]=true
local opening
hl.plugin.desk_stack.settle=function(w,initial) assert(w==front); opening=initial end
events["window.open"](front)
flush()
assert(opening and behind.tags[parked] and front.fullscreen==1)
print("Rapid switches, restore, fullscreen, grouped tabs, minimization and initial maximize OK")
