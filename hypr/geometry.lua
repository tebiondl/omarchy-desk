-- Use logical work areas, excluding panels. Never store titles, URLs or file paths.
local M = {}
function M.area(m)
  local w, h = math.floor(m.width / m.scale + 0.5), math.floor(m.height / m.scale + 0.5)
  if (m.transform or 0) % 2 == 1 then w, h = h, w end
  local r = m.reserved or {}
  return {x = m.x + (r.left or 0), y = m.y + (r.top or 0),
    w = w - (r.left or 0) - (r.right or 0), h = h - (r.top or 0) - (r.bottom or 0)}
end
function M.clamp(entry, area, header)
  local w, h = math.min(entry.w, area.w), math.min(entry.h, area.h - header)
  if w < 1 or h < 1 then return nil end
  return {x = area.x + math.max(0, math.min(entry.x, area.w - w)),
    y = area.y + math.max(header, math.min(entry.y, area.h - h)), w = w, h = h}
end
function M.key(class)
  if type(class) ~= "string" or #class > 128 or not class:match("^[%w_%.%+%-][%w_%.%+%- ]*$") then return end
  return class:lower()
end
function M.decode(line)
  if #line > 190 then return end
  local id,x,y,w,h,max = line:match("^([%w_%.%+%- ]+) (%-?%d+) (%-?%d+) (%d+) (%d+) ([01])$")
  id = M.key(id)
  if not id then return end
  x,y,w,h = tonumber(x),tonumber(y),tonumber(w),tonumber(h)
  if math.abs(x)>100000 or math.abs(y)>100000 or w<1 or h<1 or w>100000 or h>100000 then return end
  return id, {x=x, y=y, w=w, h=h, max=max=="1"}
end
return M
