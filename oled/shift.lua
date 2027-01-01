-- Hyprland has a single final shader slot. Leave other effects alone.
local key = "decoration.screen_shader"
local path = os.getenv("HOME") .. "/.local/share/omarchy-desk/pixel-shift/"
local interval = 240
local count = 9
local phase = math.floor(os.time() / interval) % count
local function shader(i) return path .. i .. ".frag" end

if hl.get_config(key) ~= "" then
  print("Desk pixel shift skipped: another screen shader is configured")
  return
end
for i = 0, count - 1 do
  local file = io.open(shader(i), "r")
  if not file then
    print("Desk pixel shift skipped: missing " .. shader(i))
    return
  end
  file:close()
end

-- Repaint the monitor on damage, including pixels just outside a changed
-- region. Mode 1 still allows idle frames to be skipped. Compose the cursor
-- with the desktop so the visible pointer follows the same transform.
hl.config({
  debug = { damage_tracking = 1 },
  render = { direct_scanout = 0 },
  cursor = { no_hardware_cursors = 1 },
  decoration = { screen_shader = shader(phase) },
})

local timer
local function advance()
  if hl.get_config(key) ~= shader(phase) then
    timer:set_enabled(false)
    return
  end
  phase = (phase + 1) % count
  hl.config({ decoration = { screen_shader = shader(phase) } })
end

-- The config verifier has no outputs or event loop. Arm once per live config.
local function start()
  if not timer and #hl.get_monitors() > 0 then
    timer = hl.timer(advance, { type = "repeat", timeout = interval * 1000 })
  end
end
hl.on("hyprland.start", start)
hl.on("config.reloaded", start)
hl.on("monitor.added", start)
