-- An exact class match keeps user input out of Lua code and regular expressions.
if not hl.plugin.hyprbars or o.desk_refresh_titlebars then return end
local path = os.getenv("HOME") .. "/.config/omarchy-desk/hidden-titlebars"
local tag = "desk-hide-titlebar"
local hidden = {}

hl.window_rule({name="desk-hide-titlebar", match={tag=tag}, ["hyprbars:no_bar"]=true})

-- Bambu's GTK tooltips have the executable name as their initial title.
-- Clear Omarchy's floating-window size and cascade position for these popups.
local options = package.loaded["hypr.desk.options"] or {}
if options.bambuTooltips ~= false then
  hl.window_rule({
    name="desk-bambu-tooltip",
    match={xwayland=true, initial_class="^BambuStudio$", initial_title="^bambu-studio$", modal=false},
    size="", move="", no_anim=true, ["hyprbars:no_bar"]=true,
  })
end

local function apply(w, opening)
  if not w or not w.mapped then return end
  local hide = hidden[w.class] == true
  if o.has_tag(w, tag) ~= hide then
    hl.dispatch(hl.dsp.window.tag({window=w, tag=(hide and "+" or "-")..tag}))
  end
  -- A pending native upgrade must never override the titlebar preference.
  if opening and hide and options.steamControls and w.xwayland and w.class == "steam"
      and o.has_tag(w, "omarchy-mode-opened") and o.has_tag(w, "omarchy-floating-workspace")
      and hl.plugin.desk and hl.plugin.desk.fitSteam then
    -- Let the workspace finish placement and XWayland publish size hints.
    local address = w.address
    hl.timer(function()
      local current = hl.get_window("address:" .. address)
      if current and current.mapped and o.has_tag(current, tag) then hl.plugin.desk.fitSteam(current) end
    end, {type="oneshot", timeout=2})
  end
end

function o.desk_refresh_titlebars()
  local file = options.readHidden ~= false and io.open(path, "r")
  hidden = {}
  if file then
    for id in file:lines() do
      if #id > 0 and #id <= 255 then hidden[id] = true end
    end
    file:close()
  end
  for id, enabled in pairs(options.forcedTitles or {}) do hidden[id] = enabled end
  for _,w in ipairs(hl.get_windows()) do apply(w) end
end

o.desk_refresh_titlebars()
hl.on("window.open", function(w) apply(w, true) end)
hl.on("window.class", function(w) apply(w) end)
