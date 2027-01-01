local settings = (package.loaded["hypr.desk.options"] or {}).remember or {}
local geo = require("hypr.desk.geometry")
local file = os.getenv("HOME") .. "/.local/state/omarchy-desk/windows"
local records, entries, primary = {}, {}, {}

local function remember(id, r)
  for i,key in ipairs(entries) do
    if key == id then table.remove(entries,i); break end
  end
  if #entries >= 256 then records[table.remove(entries,1)] = nil end
  records[id] = r
  entries[#entries+1] = id
end

local input = io.open(file, "r")
if input then
  for i = 1,256 do
    local line = input:read("*l")
    if not line then break end
    local id,r = geo.decode(line)
    if id then remember(id,r) end
  end
  input:close()
end

local function save()
  local out = io.open(file .. ".tmp","w")
  if not out then return end
  for _,id in ipairs(entries) do
    local r = records[id]
    if not out:write(string.format("%s %d %d %d %d %d\n",id,r.x,r.y,r.w,r.h,r.max and 1 or 0)) then
      out:close()
      return
    end
  end
  if out:close() then os.rename(file .. ".tmp",file) end
end

-- Only touch regular windows claimed by Omarchy. Independent float rules,
-- modals, PiP, and secondary windows of a running app keep their own geometry.
local function eligible(w)
  return w and w.floating and w.monitor and w.workspace and (tonumber(w.workspace.id) or 0)>0
    and not w.pinned and not o.has_tag(w,"pip") and o.has_tag(w,"omarchy-mode-opened")
    and o.has_tag(w,"omarchy-floating-workspace")
end
local function claim(w)
  local id = geo.key(w.class)
  if not id or not eligible(w) or primary[id] then return end
  primary[id] = w.address
  return id
end
for _,w in ipairs(hl.get_windows()) do claim(w) end

hl.on("window.open",function(w)
  local id = claim(w)
  if not id or not records[id] then return end
  local address, r = w.address, records[id]
  hl.timer(function()
    local win = hl.get_window("address:" .. address)
    if win and (o.has_tag(win,"desk-terminal") or (o.has_tag(win,"desk-files") or o.has_tag(win,"desk-app-tab"))) and win.group and win.group.size > 1 then return end
    if not eligible(win) or not win.mapped or win.fullscreen ~= 0 or primary[id] ~= address then return end
    local header = hl.plugin.hyprbars and not o.has_tag(win,"desk-hide-titlebar") and hl.get_config("plugin.hyprbars.bar_height") or 0
    local p = geo.clamp(r,geo.area(win.monitor),tonumber(header) or 0)
    if not p then return end
    if settings.size ~= false then hl.dispatch(hl.dsp.window.resize({window=win,relative=false,x=p.w,y=p.h})) end
    if settings.position ~= false then hl.dispatch(hl.dsp.window.move({window=win,relative=false,x=p.x,y=p.y})) end
    local cover, active = win.workspace.fullscreen_window, hl.get_active_window()
    if settings.maximized ~= false and r.max and (not cover or (cover.fullscreen == 1 and active and active.address == win.address)) then
      hl.dispatch(hl.dsp.window.fullscreen({window=win,mode="maximized",action="set"}))
      if hl.plugin.desk_stack then hl.plugin.desk_stack.settle(win, true) end
    end
  end, {type="oneshot",timeout=1})
end)

hl.on("window.close",function(w)
  local id = geo.key(w.class)
  if not id or primary[id] ~= w.address then return end
  primary[id] = nil
  for _,other in ipairs(hl.get_windows()) do
    if other.address ~= w.address and geo.key(other.class) == id and eligible(other) then
      primary[id] = other.address
      break
    end
  end
  if not eligible(w) or w.fullscreen == 2 or w.size.x<1 or w.size.y<1 then return end
  local a = geo.area(w.monitor)
  local r = {x=math.floor(w.at.x-a.x), y=math.floor(w.at.y-a.y),
    w=math.floor(w.size.x), h=math.floor(w.size.y), max=false}
  if w.fullscreen == 1 or o.has_tag(w,"desk-max-behind") or o.has_tag(w,"local-max-behind") then
    r = records[id] or {x=math.floor(a.w*.18),y=math.floor(a.h*.16),
      w=math.floor(a.w*.64),h=math.floor(a.h*.68)}
    r.max = true
  end
  remember(id,r)
  save()
end)
