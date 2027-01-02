local settings = (package.loaded["hypr.desk.options"] or {}).remember or {}
local geo = require("hypr.desk.geometry")
local file = os.getenv("HOME") .. "/.local/state/omarchy-desk/windows"
local records, entries, primary = {}, {}, {}
local manual = settings.size ~= false and settings.manualSize == true
local pending = {}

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

local function parked(w)
  return o.has_tag(w,"desk-max-behind") or o.has_tag(w,"local-max-behind")
end

local function primaryFrame(w,id)
  if primary[id] == w.address then return true end
  if w.group then
    for _,member in ipairs(w.group.members) do
      if primary[id] == member.address then return true end
    end
  end
  return false
end

local function bounds(w)
  local a = geo.area(w.monitor)
  return {x=math.floor(w.at.x-a.x), y=math.floor(w.at.y-a.y),
    w=math.floor(w.size.x), h=math.floor(w.size.y), max=false}
end

-- Observe the native border drag without consuming clicks or replacing Super + RMB.
-- A move that snaps on drop still has its free size at button release.
if manual then
  for _,button in ipairs({"mouse:272","mouse:273"}) do
    local start
    hl.bind(button,function()
      local w = hl.get_active_window()
      start = nil
      if eligible(w) and w.fullscreen == 0 and not parked(w) then
        start = {address=w.address, w=w.size.x, h=w.size.y}
      end
    end,{ignore_mods=true,non_consuming=true,transparent=true})
    hl.bind(button,function()
      local before = start
      start = nil
      if not before then return end
      local w = hl.get_active_window()
      if not eligible(w) or w.address ~= before.address or w.fullscreen ~= 0 or parked(w)
          or (w.size.x == before.w and w.size.y == before.h) then return end
      local id = geo.key(w.class)
      if not id or not primaryFrame(w,id) then return end
      local r = bounds(w)
      if r.w < 1 or r.h < 1 then return end
      remember(id,r)
      save()
    end,{release=true,ignore_mods=true,non_consuming=true,transparent=true})
  end
end

local function restore(win,r)
  local header = hl.plugin.hyprbars and not o.has_tag(win,"desk-hide-titlebar") and hl.get_config("plugin.hyprbars.bar_height") or 0
  local area = geo.area(win.monitor)
  local p = geo.clamp(r,area,tonumber(header) or 0)
  if not p then return end
  if settings.size ~= false then hl.dispatch(hl.dsp.window.resize({window=win,relative=false,x=p.w,y=p.h})) end
  if settings.position == false then
    if not manual then return end
    -- Keep the opening cascade unless the larger frame would leave the work area.
    p = geo.clamp(bounds(win),area,tonumber(header) or 0)
    if not p or (p.x == win.at.x and p.y == win.at.y) then return end
  end
  hl.dispatch(hl.dsp.window.move({window=win,relative=false,x=p.x,y=p.y}))
end

local function place(address,id,opening)
  hl.timer(function()
    local win = hl.get_window("address:" .. address)
    local r = records[id]
    if not r or not eligible(win) or not win.mapped or primary[id] ~= address then return end
    if win.group and win.group.size > 1 and (manual or o.has_tag(win,"desk-terminal")
        or o.has_tag(win,"desk-files") or o.has_tag(win,"desk-app-tab")) then return end
    if win.fullscreen == 1 and opening and manual and settings.maximized ~= false and not r.max then
      hl.dispatch(hl.dsp.window.fullscreen({window=win,mode="maximized",action="unset"}))
    end
    -- A client may open maximized. Defer its normal bounds until the first
    -- real restore, skipping transfers of the workspace's maximized slot.
    if win.fullscreen ~= 0 or parked(win) then
      if manual then pending[address] = id end
      return
    end
    pending[address] = nil
    restore(win,r)
    local cover, active = win.workspace.fullscreen_window, hl.get_active_window()
    if opening and settings.maximized ~= false and r.max and (not cover or (cover.fullscreen == 1 and active and active.address == win.address)) then
      hl.dispatch(hl.dsp.window.fullscreen({window=win,mode="maximized",action="set"}))
      if hl.plugin.desk_stack then hl.plugin.desk_stack.settle(win, true) end
    end
  end, {type="oneshot",timeout=1})
end

hl.on("window.open",function(w)
  local id = claim(w)
  if id and records[id] then place(w.address,id,true) end
end)

hl.on("window.fullscreen",function(w)
  local id = pending[w.address]
  if id and w.fullscreen == 0 then place(w.address,id,false) end
end)

hl.on("window.close",function(w)
  pending[w.address] = nil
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
  local r = bounds(w)
  if w.fullscreen == 1 or parked(w) then
    local a = geo.area(w.monitor)
    r = records[id] or {x=math.floor(a.w*.18),y=math.floor(a.h*.16),
      w=math.floor(a.w*.64),h=math.floor(a.h*.68)}
    r.max = true
  elseif manual and records[id] then
    -- Closing after a snap or a clamp on a smaller display must not
    -- replace the last intentional resize. Still record a manual restore.
    r.w,r.h = records[id].w,records[id].h
  end
  remember(id,r)
  save()
end)
