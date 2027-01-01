-- Cargar la versión instalada de Omarchy sin la desmaximización automática.
-- No alterar los eventos de foco, pantalla completa, movimiento o cambio de tamaño.
local module = "default.hypr.workspace-modes"
local path = (os.getenv("OMARCHY_PATH") or "/usr/share/omarchy") .. "/default/hypr/workspace-modes.lua"
local file = io.open(path, "r")
if not file then return false end
local source = file:read("*a")
file:close()
local patched, count = source:gsub("\n[ \t]+unmaximize_others%([ \t]*window[ \t]*%)[ \t]*\n", "\n")
-- Si cambia la implementación, conservar el módulo original.
if count ~= 1 or package.loaded[module] or not load then return false end
local init = load(patched, "@" .. path, "t")
if not init then return false end
package.loaded[module] = init(module, path)
return true
