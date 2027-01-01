local home = assert(os.getenv("DESK_TEST_HOME"))
assert(home == os.getenv("HOME"))
local path = home .. "/.config/omarchy-desk/hidden-titlebars"
local function write(data)
  local f = assert(io.open(path,"w"))
  f:write(data)
  f:close()
end

local windows = {{class="chatgpt", mapped=true}, {class="chatgpt-extra", mapped=true}}
local handlers = {}
o = {has_tag=function(w,tag) return w.tag == tag end}
hl = {
  plugin={hyprbars=true},
  window_rule=function(r) assert(r.match.tag=="desk-hide-titlebar" and r["hyprbars:no_bar"]) end,
  get_windows=function() return windows end,
  on=function(event,fn) handlers[event]=fn end,
  dsp={window={tag=function(args) return args end}},
  dispatch=function(cmd) cmd.window.tag = cmd.tag:sub(1,1)=="+" and cmd.tag:sub(2) or nil end
}
write("chatgpt\n")
dofile("hypr/titlebars.lua")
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
