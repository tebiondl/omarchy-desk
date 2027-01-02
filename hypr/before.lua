-- Load the installed workspace module without changing packaged files.
local module = "default.hypr.workspace-modes"
if package.loaded[module] or not load then return false end
local path = (os.getenv("OMARCHY_PATH") or "/usr/share/omarchy") .. "/default/hypr/workspace-modes.lua"
local file = io.open(path, "r")
if not file then return false end
local source = file:read("*a")
file:close()
local options = require("hypr.desk.options")
if options.stacking ~= false then
  local patched, count = source:gsub("\n[ \t]+unmaximize_others%([ \t]*window[ \t]*%)[ \t]*\n", "\n")
  if count ~= 1 then return false end
  source = patched
end

-- Steam floats its secondary windows, so Omarchy excludes the entire class
-- from its normal open rule, then explicitly tiles the main client. Mirror
-- only that client into each floating range, including cascade and teardown.
local function window_rule(rule)
  local index = rule.name and rule.name:match("^omarchy%-floating%-open%-(%d+)$")
  if index then
    local steam = {name="desk-steam-open-" .. index, enabled=rule.enabled}
    if rule.enabled then
      steam.match = {workspace=rule.match.workspace, modal=false, class="^steam$", title="^Steam$"}
      steam.float, steam.tile = true, false
      steam.size, steam.move, steam.tag = rule.size, rule.move, rule.tag
    end
    hl.window_rule(steam)
  end
  return hl.window_rule(rule)
end

-- Only this module sees the wrapper. Keep personal and packaged rules intact.
local api = options.floating and setmetatable({window_rule=window_rule}, {__index=hl}) or hl
local init = load(source, "@" .. path, "t", setmetatable({hl=api}, {__index=_ENV}))
if not init then return false end
package.loaded[module] = init(module, path)
if not options.floating then return true end

-- Tag-based tiling (e.g. Chromium) can still win over a class float rule.
-- Resolve it before mapping, even if the client starts maximized.
hl.window_rule({name="desk-floating-open", match={tag="omarchy-mode-opened", modal=false},
                tile=false, float=true})
return true
