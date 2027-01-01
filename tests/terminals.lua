-- Minimal compositor model. Only a fresh map can trigger automatic grouping.
local windows, handlers, active, rule = {}, {}, nil, nil
local closeRule, fileRule
local function command(op)
  return function(args) return {op=op, window=args.window, args=args} end
end
local function add(group,w,index)
  assert(index == group.size+1, "new tabs must append even when the first is selected")
  group.size = group.size+1
  table.insert(group.members,index,w)
  w.workspace = group.current.workspace
  w.fullscreen = group.current.fullscreen
  w.group, group.current = group, w
end
o = {has_tag=function(w,tag) return w.tags[tag] == true end}
hl = {
  on=function(name, fn) handlers[name]=fn end,
  window_rule=function(r)
    if r.tag=="+desk-terminal" then rule=r end
    if r.tag=="+desk-files" then fileRule=r end
    if r.no_anim then closeRule=r end
  end,
  plugin={hyprbars=true, desk_tabs={settle=function(w)
    assert(w.group and w.group.size>1 and w.group.current==w and not w.settled)
    w.settled={x=w.at.x, y=w.at.y}
  end}},
  get_monitors=function() return {{scale=1},{scale=1.5}} end,
  get_config=function(key)
    return ({["decoration.rounding"]=8,["group.groupbar.gradients"]=true,
      ["group.groupbar.gradient_rounding"]=0,["group.drag_into_group"]=1, ["group.groupbar.height"]=22,
      ["group.groupbar.indicator_height"]=1, ["group.groupbar.indicator_gap"]=5,
      ["plugin.hyprbars.bar_height"]=30})[key]
  end,
  config=function(cfg)
    assert(cfg.group.drag_into_group==nil and cfg.group.groupbar.render_titles==nil)
    assert(cfg.group.groupbar.gradient_rounding==13 and cfg.group.groupbar.gradient_round_only_edges)
  end,
  get_windows=function() return windows end,
  get_active_window=function() return active end,
  dsp={group={toggle=command("toggle")},focus=command("focus"),
       window={tag=command("tag"),center=command("center"),move=command("move"),fullscreen=command("fullscreen"),alter_zorder=command("top")}},
  dispatch=function(cmd)
    local w=cmd.window
    if cmd.op=="tag" then
      local tag=cmd.args.tag
      w.tags[tag:sub(2)]=tag:sub(1,1)=="+"
    elseif cmd.op=="toggle" then
      assert(not w.group)
      w.fullscreen=0
      w.group={add=add, size=1, members={w}, current=w}
    elseif cmd.op=="center" then w.at={x=230,y=108}
    elseif cmd.op=="move" and not cmd.args.workspace then
      local x,y=cmd.args.x,cmd.args.y
      if cmd.args.relative then x,y=x+w.at.x,y+w.at.y end
      w.at={x=x,y=y}
    elseif cmd.op=="move" then
      w.workspace={id=tonumber(cmd.args.workspace)}
    elseif cmd.op=="focus" then active=w
    elseif cmd.op=="fullscreen" then w.fullscreen=cmd.args.mode=="maximized" and 1 or 2 end
  end
}
dofile("hypr/terminals.lua")
assert(rule.match.modal==false and rule.group=="barred" and rule.tag=="+desk-terminal")
assert(fileRule.match.class==[[^(folio|org\.omarchy\.folio)$]] and fileRule.match.modal==false and fileRule.group=="barred")
local function open(class, tag, ws)
  local w={class=class, address=tostring(#windows+1), floating=true, mapped=true,
    at={x=338,y=216}, workspace={id=ws or 1}, tags={["omarchy-mode-opened"]=true,["omarchy-titlebar"]=true,["desk-app-tab"]=tag=="custom",["desk-terminal"]=tag==true,["desk-files"]=tag=="files",["omarchy-floating-workspace"]=true},
    focus_history_id=#windows, fullscreen=0}
  table.insert(windows,w)
  active=w
  handlers["window.open"](w)
  return w
end
local first=open("foot",true)
assert(first.group.size==1 and first.at.x==230 and first.at.y==122 and first.tags["desk-tab-frame"])
first.fullscreen=1
local second=open("foot",true)
assert(first.group==second.group and second.group.size==2 and active==second and active.fullscreen==1)
local third=open("foot",true)
assert(third.group==first.group and first.group.size==3 and active==third)
assert(not open("TUI.float",false).group)
assert(not open("chatgpt",false).group and first.group.size==3)
assert(not open("foot",false).group)
local kitty=open("kitty",true)
assert(kitty.group.size==1 and not kitty.settled)
kitty.at={x=479,y=162}
local added=open("kitty",true)
assert(added.group==kitty.group and added.at.x==479 and added.at.y==162)
assert(added.settled.x==479 and added.settled.y==162)
kitty.group.current=kitty
local last=open("kitty",true)
local members=kitty.group.members
assert(members[1]==kitty and members[2]==added and members[3]==last and last.settled)
assert(last.group.current==last and not kitty.settled)
assert(not open("foot",true,-1).group)
-- Detaching and changing focus does not emit a new open event.
local group=third.group
table.remove(group.members)
group.current,group.size,third.group=second,2,nil
handlers["window.active"](third)
assert(not third.tags["desk-tab-frame"])
third.focus_history_id=0
second.focus_history_id=3
local fourth=open("foot",true)
assert(fourth.group==third.group and fourth.group~=group and group.size==2)
assert(third.tags["desk-tab-frame"] and fourth.tags["desk-tab-frame"])
fourth.group.locked=true
second.workspace={name="special:minimized",id=-5}
local fifth=open("foot",true,4)
assert(fifth.group==group and active==fifth and second.workspace.id==4)
assert(fifth.workspace.id==4)
-- A close must affect only the departing client. Include background tabs,
-- shell exits, the last tab and a client reusing a previously closed surface.
local function closing(w)
  handlers["window.close"](w)
  return o.has_tag(w,closeRule.match.tag)
end
assert(closeRule and closeRule.no_anim==true)
assert(closing(added) and not o.has_tag(last,closeRule.match.tag))
table.remove(members,2)
kitty.group.size=2
assert(closing(last) and not o.has_tag(kitty,closeRule.match.tag))
table.remove(members,2)
kitty.group.current,kitty.group.size=kitty,1
assert(not closing(kitty))
last.group=nil
handlers["window.open_early"](last)
assert(not closing(last))
local tui=open("TUI.float",false)
table.insert(members,tui)
kitty.group.size=2
assert(not closing(kitty) and not closing(tui))
local docs=open("folio","files")
local projects=open("folio","files")
assert(docs.group==projects.group and projects.group.size==2 and projects.settled)
assert(docs.tags["desk-tab-frame"] and projects.tags["desk-tab-frame"])
assert(projects.group~=group and closing(docs) and not o.has_tag(first,closeRule.match.tag))
assert(not open("folio-chooser",false).group and not open("folio-preview",false).group)
assert(not open("folio",false).group)
local alternate=open("org.omarchy.folio","files")
assert(alternate.group.size==1 and alternate.group~=projects.group)
local a = open("app.one","custom")
local b = open("app.two","custom")
local c = open("app.one","custom")
assert(a.group == c.group and a.group ~= b.group and a.group.size==2)
for _,enabled in ipairs({"terminalTabs","fileTabs"}) do
  package.loaded["hypr.desk.options"]={terminalTabs=false,fileTabs=false,[enabled]=true}
  rule,fileRule=nil,nil
  dofile("hypr/terminals.lua")
  assert((rule~=nil)==(enabled=="terminalTabs") and (fileRule~=nil)==(enabled=="fileTabs"))
end
print("Terminal and folder groups, close animations, detach, focus selection and minimized recovery OK")
