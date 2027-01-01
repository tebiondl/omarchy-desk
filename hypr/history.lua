-- Hyprland solo permite una ventana maximizada por escritorio. Recordar las
-- desplazadas por otra, sin fijar píxeles ni tocar el tamaño de restauración.
local parked = "desk-max-behind"
local video = "desk-max-before-fullscreen"
local minimized = "desk-max-minimized"
local last = {}

local function normal(w)
  if w and (o.has_tag(w,"desk-terminal") or o.has_tag(w,"desk-files")) and w.group and w.group.current and w.group.current.address ~= w.address then return false end
  return w and w.workspace and (tonumber(w.workspace.id) or 0) > 0 and w.floating and not w.pinned
    and o.has_tag(w, "omarchy-floating-workspace")
end

local function mark(w, tag, on)
  if o.has_tag(w, tag) ~= on then
    hl.dispatch(hl.dsp.window.tag({ window = w, tag = (on and "+" or "-") .. tag }))
  end
end

local function later(fn)
  hl.timer(fn, { type = "oneshot", timeout = 1 })
end

local function recover(w)
  if not normal(w) or w.fullscreen ~= 0 or not w.mapped or w.hidden then return end
  mark(w, parked, false)
  mark(w, video, false)
  hl.dispatch(hl.dsp.window.fullscreen({ mode = "maximized", action = "set", window = w }))
end

-- Volver a mostrar la anterior detrás de una ventana que el usuario restaura.
local function reveal(id)
  local ws = hl.get_workspace(tostring(id))
  if not ws or ws.fullscreen_window then return end
  local candidate
  for _, w in ipairs(hl.get_workspace_windows(tostring(id))) do
    if normal(w) and w.mapped and not w.hidden and o.has_tag(w, parked)
        and (not candidate or w.focus_history_id < candidate.focus_history_id) then
      candidate = w
    end
  end
  if not candidate then return end
  local front = hl.get_active_window()
  recover(candidate)
  if front and front.workspace and front.workspace.id == id and front.address ~= candidate.address
      and front.floating and front.mapped and not front.hidden then
    hl.dispatch(hl.dsp.focus({ window = front }))
    hl.dispatch(hl.dsp.window.alter_zorder({ mode = "top", window = front }))
  end
end

for _, w in ipairs(hl.get_windows()) do
  if normal(w) then last[w.address] = w.fullscreen end
end

hl.on("window.fullscreen", function(w)
  local prior = last[w.address]
  last[w.address] = w.fullscreen ~= 0 and w.fullscreen or nil
  -- La barra reúne todas las ventanas minimizadas en un mismo escritorio.
  -- La segunda maximizada puede desplazar a la primera incluso allí.
  if w.workspace and w.workspace.name == "special:minimized" and w.floating then
    if prior == 1 and w.fullscreen == 0 then mark(w, minimized, true) end
    return
  end
  if not normal(w) then return end
  local id = w.workspace.id
  if w.fullscreen == 1 then
    mark(w, parked, false)
    mark(w, video, false)
  elseif prior == 1 or prior == 2 then
    -- Esperar a que termine el cambio. Una restauración manual deja libre
    -- el escritorio. Una sustitución asigna la maximización a otra ventana.
    local address = w.address
    later(function()
      local ws = hl.get_workspace(tostring(id))
      if not ws then return end
      local w = hl.get_window("address:" .. address)
      if normal(w) and w.mapped and w.workspace.id == id then
        local top = ws.fullscreen_window
        if w.fullscreen == 2 and prior == 1 then
          mark(w, video, true)
        elseif w.fullscreen == 0 then
          if top and top.address ~= w.address then
            if prior == 1 or o.has_tag(w, video) then mark(w, parked, true) end
          elseif prior == 2 and o.has_tag(w, video) then
            recover(w)
          end
        end
      end
      reveal(id)
    end)
  end
end)

hl.on("window.move_to_workspace", function(w, ws)
  if not ws or (tonumber(ws.id) or 0) <= 0 or not o.has_tag(w, minimized) then return end
  local address = w.address
  later(function()
    local restored = hl.get_window("address:" .. address)
    if not restored or not restored.workspace or restored.workspace.name == "special:minimized" then return end
    mark(restored, minimized, false)
    recover(restored)
  end)
end)

hl.on("window.active", function(w)
  if not w or not o.has_tag(w, parked) then return end
  later(function()
    local active = hl.get_active_window()
    if normal(active) and o.has_tag(active, parked) then recover(active) end
  end)
end)

hl.on("window.close", function(w)
  last[w.address] = nil
  if not normal(w) or w.fullscreen == 0 then return end
  local id = w.workspace.id
  later(function() reveal(id) end)
end)
