-- An exact class match keeps user input out of Lua code and regular expressions.
if not hl.plugin.hyprbars or o.desk_refresh_titlebars then return end
local path = os.getenv("HOME") .. "/.config/omarchy-desk/hidden-titlebars"
local tag = "desk-hide-titlebar"
local hidden = {}

hl.window_rule({name="desk-hide-titlebar", match={tag=tag}, ["hyprbars:no_bar"]=true})

local function apply(w)
  if not w or not w.mapped then return end
  local hide = hidden[w.class] == true
  if o.has_tag(w, tag) ~= hide then
    hl.dispatch(hl.dsp.window.tag({window=w, tag=(hide and "+" or "-")..tag}))
  end
end

function o.desk_refresh_titlebars()
  local file = io.open(path, "r")
  hidden = {}
  if file then
    for id in file:lines() do
      if #id > 0 and #id <= 255 then hidden[id] = true end
    end
    file:close()
  end
  for _,w in ipairs(hl.get_windows()) do apply(w) end
end

o.desk_refresh_titlebars()
hl.on("window.open", apply)
hl.on("window.class", apply)
