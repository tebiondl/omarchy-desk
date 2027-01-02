-- Run against Omarchy's own range generation in the disposable installation.
assert(os.getenv("DESK_TEST_HOME") == os.getenv("HOME"))
dofile(os.getenv("OMARCHY_PATH") .. "/default/hypr/bootstrap.lua")
local rules, events, windows = {}, {}, {}
local function register(rule)
  if rule.name then rules[rule.name] = rule end
end
local restored
hl = {
  window_rule=register, workspace_rule=function() end,
  get_config=function() return true end,
  get_workspace_windows=function() return windows end,
  get_windows=function() return {} end,
  on=function(name, fn) events[name]=fn end,
  dsp={window={tag=function(args) return args end, fullscreen=function(args) return args end}},
  dispatch=function(cmd)
    if cmd.action == "unset" then restored=cmd.window end
  end,
}
require("default.hypr.helpers")
require("default.hypr.apps.steam")
require("default.hypr.apps.browser")
assert(require("hypr.desk.before"))
assert(hl.window_rule == register)
local stacking = arg[1] ~= "standalone"
assert(require("hypr.desk.options").stacking == stacking)
o.workspace_mode({default="floating"})
if arg[1] == "stacking-only" then
  assert(not rules["desk-steam-open-1"] and not rules["desk-floating-open"])
  assert(rules["omarchy-floating-open-1"])
  return
end
o.workspace_mode({workspace=2,mode="dwindle"})
local generic = rules["desk-floating-open"]
assert(generic.float and generic.tile == false and generic.match.tag == "omarchy-mode-opened")
assert(generic.match.modal == false)
for i,range in ipairs({"r[1-1]", "r[3-2147483647]"}) do
  local default = rules["omarchy-floating-open-" .. i]
  local main = rules["desk-steam-open-" .. i]
  assert(main.enabled and main.match.workspace == range and main.float and main.tile == false)
  assert(main.match.class == "^steam$" and main.match.title == "^Steam$" and main.match.modal == false)
  assert(main.size == default.size and main.move == default.move and main.tag == "+omarchy-mode-opened")
end

local ws = {id=1}
local chat = {address="A", workspace=ws, class="chatgpt", floating=true, fullscreen=1}
local steam = {address="B", workspace=ws, class="steam", floating=true, fullscreen=1,
               tags={"omarchy-mode-opened*"}}
windows={chat,steam}
local position = rules["desk-steam-open-1"].move
events["window.open"](steam)
assert(rules["desk-steam-open-1"].move ~= position)
assert((stacking and not restored) or (not stacking and restored == chat))
windows={}
o.workspace_mode({workspace=2,mode="floating"})
assert(not rules["desk-steam-open-2"].enabled)
assert(rules["desk-steam-open-1"].match.workspace == "r[1-2147483647]")
print("Floating app rules, workspace changes and independent stacking OK")
