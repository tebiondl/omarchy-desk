local home = assert(os.getenv("DESK_TEST_HOME"))
assert(home == os.getenv("HOME"))
local path = home .. "/.config/omarchy-desk/hidden-titlebars"
local function write(data)
  local f = assert(io.open(path,"w"))
  f:write(data)
  f:close()
end

local windows = {{class="chatgpt", mapped=true}, {class="chatgpt-extra", mapped=true}}
local handlers, rules = {}, {}
o = {has_tag=function(w,tag) return w.tag == tag end}
hl = {
  plugin={hyprbars=true},
  window_rule=function(r) rules[r.name]=r end,
  get_windows=function() return windows end,
  on=function(event,fn) handlers[event]=fn end,
  dsp={window={tag=function(args) return args end}},
  dispatch=function(cmd) cmd.window.tag = cmd.tag:sub(1,1)=="+" and cmd.tag:sub(2) or nil end
}
write("chatgpt\n")
dofile("hypr/titlebars.lua")
local bar, tip = rules["desk-hide-titlebar"], rules["desk-bambu-tooltip"]
assert(bar.match.tag=="desk-hide-titlebar" and bar["hyprbars:no_bar"])
assert(tip.match.xwayland and tip.match.modal==false)
assert(tip.match.initial_class=="^BambuStudio$" and tip.match.initial_title=="^bambu-studio$")
assert(tip.size=="" and tip.move=="" and tip.no_anim and tip["hyprbars:no_bar"])
assert(windows[1].tag and not windows[2].tag)
windows[3] = {class="chatgpt", mapped=true}
handlers["window.open"](windows[3])
assert(windows[3].tag)
windows[2].class = "chatgpt"
handlers["window.class"](windows[2])
assert(windows[2].tag)
windows[2].class = "other"
handlers["window.class"](windows[2])
assert(not windows[2].tag)
write("")
o.desk_refresh_titlebars()
assert(not windows[1].tag and not windows[3].tag)
print("Titlebar overrides, class changes and live reset OK")
rules, o.desk_refresh_titlebars = {}, nil
package.loaded["hypr.desk.options"] = {bambuTooltips=false}
dofile("hypr/titlebars.lua")
assert(not rules["desk-bambu-tooltip"] and rules["desk-hide-titlebar"])

-- Only the opted-in Steam main window should use Desk's native controls.
rules, o.desk_refresh_titlebars = {}, nil
package.loaded["hypr.desk.options"] = {steamControls=true}
local main = {class="steam", mapped=true, xwayland=true, address="0x1", opened=true}
local friends = {class="steam", mapped=true, xwayland=true}
windows = {main,friends}
o.has_tag=function(w, tag)
  if tag == "omarchy-mode-opened" then return w.opened == true end
  return tag == "omarchy-floating-workspace" or w.tag == tag
end
write("steam\n")
hl.plugin.desk={}
dofile("hypr/titlebars.lua")
assert(main.tag and friends.tag) -- the saved choice also works with the old plugin
write("")
o.desk_refresh_titlebars()
assert(not main.tag and not friends.tag)
write("steam\n")
o.desk_refresh_titlebars()
assert(main.tag and friends.tag)
hl.plugin.desk=nil
main.tag=nil
handlers["window.open"](main)
assert(main.tag)
hl.plugin.desk={}
local fitted
hl.plugin.desk.fitSteam=function(w) fitted=w end
hl.get_window=function(address) assert(address=="address:0x1"); return main end
hl.timer=function(callback) callback() end
handlers["window.open"](friends)
assert(not fitted)
handlers["window.open"](main)
assert(main.tag and fitted==main)
write("")
o.desk_refresh_titlebars()
assert(not main.tag and not friends.tag)
print("Steam titlebar toggle with missing, old and current native controls OK")
