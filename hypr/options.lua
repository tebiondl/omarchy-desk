-- Historical 0.1 defaults, kept for reference. Beta uses generated options from config.json.
return {
  memory = true,
  fileTabs = true,        -- Open new Folio windows as folder tabs
  terminalTabs = true,    -- Reuse the most recently focused terminal of the same kind
  shortcuts = true,       -- Super + arrows
  desktopKeys = true,     -- Alt + F4, Super + E, Super + R
  mouse = true,           -- Click to focus, no pointer warping
  borders = true,         -- Easier edge resizing and magnetic borders
  touchpad = false,       -- Optional natural scrolling and physical click zones
  bambuTooltips = true,   -- Let Bambu Studio size its XWayland tooltips
  mediaDevice = nil,      -- Full media row, Super + F1-F12 sends the original key
  launchDevice = nil,     -- Optional separate XF86Launch2 keyboard
  volumeDevice = nil,     -- Set to a keyboard name from hyprctl devices for F7/F8
}
