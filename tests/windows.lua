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
assert(geo.decode("Example App+1 20 30 640 480 0")=="example app+1")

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
  dsp={window={move=action("move"), resize=action("resize"), center=action("center"), fullscreen=action("fullscreen")},
       focus=action("focus")}
}
o = {
  has_tag=function(w,tag) return w.tags[tag] == true end,
  rebind=function(key,desc,fn) keys[key]=fn end,
  shell_quote=function(value) return value end
}
local function open(addr, regular, class, state, props)
  local w = {
    address=addr, class=class or "Browser", mapped=true, floating=true, fullscreen=state or 0,
    tags={["omarchy-mode-opened"]=regular,["omarchy-floating-workspace"]=true},
    monitor={x=10,y=0,width=1440,height=900,scale=1,reserved={bottom=50}},
    size={x=800,y=450},at={x=80,y=80},workspace={id=1},
  }
  for key,value in pairs(props or {}) do w[key]=value end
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

-- Restart the Lua module between launches. Only its on-disk state survives.
windows, calls, events = {}, {}, {}
local press, release = {}, {}
hl.bind=function(button,callback,opts)
  assert(opts.non_consuming and opts.transparent and opts.ignore_mods)
  local bindings=opts.release and release or press
  bindings[button]=callback
end
hl.get_windows=function()
  local list={}
  for _,w in pairs(windows) do table.insert(list,w) end
  return list
end
hl.plugin.desk_stack=nil
hl.dispatch=function(cmd)
  local a=cmd.args
  if cmd.name=="resize" then
    a.window.size={x=a.x,y=a.y}
  elseif cmd.name=="move" then
    a.window.at={x=a.x,y=a.y}
  elseif cmd.name=="fullscreen" then
    a.window.fullscreen=a.action=="set" and 1 or 0
  end
  table.insert(calls,cmd)
end
local openingRule
hl.window_rule=function(rule) openingRule=rule end
package.loaded["hypr.desk.options"]={remember={manualSize=false}}
dofile("hypr/memory.lua")
assert(not openingRule)
package.loaded["hypr.desk.options"]={remember={manualSize=true,position=false,maximized=true}}
local function launch(state)
  dofile("hypr/memory.lua")
  active=open("0xa",true,"Editor",state)
  -- The compositor can send a configure before the first timer fires.
  assert(#pending==0, "Window memory must finish placement during window.open")
  return active
end
local function drag(button,width,height)
  press[button]()
  active.size={x=width,y=height}
  release[button]()
end
local w=launch(0)
assert(w.fullscreen==0)
drag("mouse:272",1024,650)
local f=assert(io.open(os.getenv("HOME").."/.local/state/omarchy-desk/windows","r"))
assert(f:read("*a"):match("editor %d+ %d+ 1024 650 0"))
f:close()
active=open("0xb",true,"Editor")
drag("mouse:272",400,300)
close(active)
active=w
w.fullscreen=1
w.size={x=1440,y=850}
close(w)
calls={}
w=launch(0)
assert(#calls==2 and calls[1].name=="resize" and calls[2].name=="fullscreen")
assert(w.fullscreen==1 and w.size.x==1024 and w.size.y==650)
-- A client that starts maximized needs its free size when first restored.
close(w)
calls={}
w=launch(1)
assert(w.fullscreen==1 and #calls==0)
w.fullscreen=0
events["window.fullscreen"](w)
flush()
assert(w.size.x==1024 and w.size.y==650 and w.fullscreen==0)
drag("mouse:273",901,620)
w.size={x=720,y=850} -- snap, then close in the normal state
close(w)
w=launch(1)
assert(w.fullscreen==0 and w.size.x==901 and w.size.y==620)
w.tags["desk-max-behind"]=true
w.size={x=1440,y=850}
close(w)
w=launch(0)
assert(w.fullscreen==1 and w.size.x==901 and w.size.y==620)
close(w)
print("Manual resize, snap, maximized relaunch and client-requested maximize OK")

-- Preserve the splash's requested X11 size even when it later gains focus.
assert(openingRule.name=="desk-bambu-native-opening" and openingRule.size=="" and not openingRule.move)
assert(openingRule.match.xwayland and openingRule.match.initial_class=="^BambuStudio$")
assert(openingRule.match.modal==false and openingRule.match.tag=="omarchy-mode-opened")
local file=assert(io.open(os.getenv("HOME").."/.local/state/omarchy-desk/windows","a"))
file:write("bambustudio 0 0 320 320 1\n")
file:close()
local function openBambu(side)
  dofile("hypr/memory.lua")
  calls={}
  local props={xwayland=true,active=false,size=side and {x=side,y=side}}
  close(open("0xe",false,"BambuStudio",0,props))
  assert(#calls==0)
  local splash=open("0xc",true,"BambuStudio",0,props)
  splash.active=true
  close(splash)
  if side then
    assert(#calls==1 and calls[1].name=="center" and calls[1].args.window==splash)
  else
    assert(#calls==0) -- another rule gave the splash generic workspace dimensions
  end
  active=open("0xd",true,"BambuStudio",0,{xwayland=true,active=true})
  return active
end
w=openBambu(320)
assert(w.fullscreen==1 and w.size.x==800 and w.size.y==450)
w.fullscreen=0
drag("mouse:272",1000,610)
w.fullscreen=1
close(w)
w=openBambu(480)
assert(w.fullscreen==1 and w.size.x==1000 and w.size.y==610)
w.fullscreen=0
close(w)
w=openBambu()
assert(w.fullscreen==0 and w.size.x==1000 and w.size.y==610)
close(w)
print("Bambu Studio splash exclusion, stale bounds and main window memory OK")
