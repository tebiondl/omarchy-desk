-- Test the real Lua timer callbacks without starting a compositor.
local dir = os.getenv("HOME") .. "/.local/share/omarchy-desk/pixel-shift/"
local callbacks, monitors, active, tick = {}, {}, "other.frag", nil
local configured = 0
local timer = { enabled = true }
function timer:set_enabled(value) self.enabled = value end
hl = {
  on = function(name, f) callbacks[name] = f end,
  get_config = function(key) assert(key == "decoration.screen_shader"); return active end,
  get_monitors = function() return monitors end,
  config = function(spec)
    if configured == 0 then
      assert(spec.debug.damage_tracking == 1)
      assert(spec.cursor.no_hardware_cursors == 1)
      assert(spec.render.direct_scanout == 0)
    end
    configured = configured + 1
    active = spec.decoration.screen_shader
  end,
  timer = function(callback, opts)
    assert(not tick and opts.type == "repeat" and opts.timeout == 240000)
    tick = callback
    return timer
  end,
}
dofile("oled/shift.lua")
assert(active == "other.frag" and configured == 0)
active = ""
dofile("oled/shift.lua")
assert(configured == 0) -- incomplete installation
for i = 0, 8 do assert(io.open(dir .. i .. ".frag", "w")):close() end
dofile("oled/shift.lua")
assert(configured == 1)
callbacks["config.reloaded"]()
assert(not tick) -- --verify-config
monitors[1] = {name = "eDP-1"}
callbacks["monitor.added"]()
callbacks["hyprland.start"]()
callbacks["config.reloaded"]()
local first, seen = active, {}
for i = 1, 9 do
  assert(not seen[active] and active:sub(1, #dir) == dir)
  seen[active] = true
  tick()
end
assert(active == first and configured == 10)
active = "other.frag"
tick()
assert(not timer.enabled and active == "other.frag")
print("Pixel shift timer, cycle and shader coexistence OK")
