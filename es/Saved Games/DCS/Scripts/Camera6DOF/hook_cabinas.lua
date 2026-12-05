-- Camera6DOF: cabinas conocidas (v0.23.0). Modulo del hook (lo carga Camera6DOF-hook.lua antes que hook_cabina.lua).
--
-- El modo cabina guarda lo que mide de cada avion en Saved Games\DCS\Config\Camera6DOF_Cabinas.lua (lo lee el configurador):
--   escala y retraso de los comandos de la cabeza (asi no hay que calibrar otra vez), la cabeza neutra, los topes medidos (la caja de
--   la cabina, en el convenio de limits_6DOF: metros respecto a la cabeza neutra; atras / abajo / derecha negativos), lo que se aparta
--   el cuerpo al girar (desfases por casillas de giro de 15 grados), y la copia del Views.lua del avion (para que el configurador pueda
--   ampliar la caja en Server.lua sin buscarlo).
-- Los topes dependen de los limits_6DOF que DCS cargo al arrancar (Server.lua de Saved Games o de la instalacion, o el Views.lua del
-- avion): con cada medida se guarda la "firma" de esos tres archivos (fecha y tamano). Si alguno cambia, los topes guardados no valen
-- y se miden de nuevo; la escala y los desfases si (no dependen de los limites).
return function(H)
local M = {}
H.CBM = M
local lfs = H.lfs
local FILE = 'Config/Camera6DOF_Cabinas.lua'

local function wdir() local ok, d = pcall(lfs.writedir); return ok and d or nil end
local function idir()
    if type(lfs.currentdir) ~= 'function' then return nil end
    local ok, d = pcall(lfs.currentdir)
    if not ok or type(d) ~= 'string' or d == '' then return nil end
    if not d:match('[/\\]$') then d = d .. '/' end
    return d
end
local function readFile(p)
    local f = io.open(p, 'rb'); if not f then return nil end
    local s = f:read('*a'); f:close(); return s
end
local function attr(p, k)
    if type(lfs.attributes) ~= 'function' then return nil end
    local ok, v = pcall(lfs.attributes, p, k)
    return ok and v or nil
end

-- ---------- archivo ----------
local data
function M.path() local w = wdir(); return w and (w .. FILE) or nil end
function M.all()
    if data then return data end
    data = {}
    local p = M.path(); local s = p and readFile(p)
    if not s then return data end
    local fn = loadstring(s)
    if not fn then H.log('cabinas: ' .. FILE .. ' no se puede leer (no es Lua valido); se empieza de nuevo'); return data end
    setfenv(fn, {})
    local ok, t = pcall(fn)
    if ok and type(t) == 'table' then data = t else H.log('cabinas: ' .. FILE .. ' no devuelve una tabla; se empieza de nuevo') end
    return data
end
function M.get(name) local t = M.all()[name]; return type(t) == 'table' and t or nil end

local function num(v) return string.format('%.4f', tonumber(v) or 0) end
local function long(s)
    local eq = ''
    while s:find(']' .. eq .. ']', 1, true) do eq = eq .. '=' end
    return '[' .. eq .. '[\n' .. s .. ']' .. eq .. ']'
end
local function sortedKeys(t) local k = {}; for n in pairs(t) do k[#k + 1] = n end; table.sort(k, function(a, b) return tostring(a) < tostring(b) end); return k end
local function tbl(t, keys)
    local p = {}
    for _, k in ipairs(keys) do if t[k] ~= nil then p[#p + 1] = string.format('[%q] = %s', k, num(t[k])) end end
    return '{ ' .. table.concat(p, ', ') .. ' }'
end
local function serialize()
    local L = { '-- Camera6DOF: cabinas medidas por el modo cabina (lo escribe el mod; el configurador lo lee). Se puede borrar: se vuelve a medir.',
        '-- topes = la caja de la cabina medida, en metros respecto a la cabeza neutra, como limits_6DOF (atras, abajo y derecha negativos).',
        'return {' }
    for _, name in ipairs(sortedKeys(data)) do
        local e = data[name]
        if type(e) == 'table' then
            L[#L + 1] = string.format('    [%q] = {', name)
            if e.fecha then L[#L + 1] = string.format('        ["fecha"] = %q,', tostring(e.fecha)) end
            if e.firma then L[#L + 1] = string.format('        ["firma"] = %q,', tostring(e.firma)) end
            if type(e.escala) == 'table' then L[#L + 1] = '        ["escala"] = ' .. tbl(e.escala, { 'px', 'py', 'pz', 'yaw', 'pitch', 'roll' }) .. ',' end
            if e.retraso then L[#L + 1] = '        ["retraso"] = ' .. math.floor(tonumber(e.retraso) or 1) .. ',' end
            if type(e.neutra) == 'table' then L[#L + 1] = '        ["neutra"] = ' .. tbl(e.neutra, { 'px', 'py', 'pz', 'yaw', 'pitch', 'roll' }) .. ',' end
            if type(e.topes) == 'table' then L[#L + 1] = '        ["topes"] = ' .. tbl(e.topes, { 'atras', 'delante', 'abajo', 'arriba', 'derecha', 'izquierda' }) .. ',' end
            if type(e.desfases) == 'table' and #e.desfases > 0 then
                L[#L + 1] = '        ["desfases"] = {'
                for _, d in ipairs(e.desfases) do
                    if type(d) == 'table' and #d >= 4 then L[#L + 1] = string.format('            { %d, %s, %s, %s },', math.floor(tonumber(d[1]) or 0), num(d[2]), num(d[3]), num(d[4])) end
                end
                L[#L + 1] = '        },'
            end
            if e.carpeta then L[#L + 1] = string.format('        ["carpeta"] = %q,', tostring(e.carpeta)) end
            if type(e.views) == 'string' and e.views ~= '' then L[#L + 1] = '        ["views"] = ' .. long(e.views) .. ',' end
            L[#L + 1] = '    },'
        end
    end
    L[#L + 1] = '}'
    return table.concat(L, '\r\n') .. '\r\n'
end
function M.put(name, e)
    M.all()[name] = e
    local p = M.path(); if not p then return false end
    local ok, err = pcall(function()
        local f = assert(io.open(p .. '.tmp', 'wb'))
        f:write(serialize()); f:close()
        -- en Windows os.rename no sustituye un archivo que ya existe: el viejo se aparta y solo se borra si el nuevo queda en su sitio
        -- (como los marcadores y los recorridos: si DCS se cierra a medias no se pierde lo guardado)
        local old = p .. '.old'
        pcall(os.remove, old)
        local moved = os.rename(p, old)
        if os.rename(p .. '.tmp', p) then pcall(os.remove, old)
        else
            if moved then os.rename(old, p) end
            error('no se pudo renombrar el temporal')
        end
    end)
    if not ok then H.log('cabinas: no se pudo guardar ' .. FILE .. ': ' .. tostring(err)) end
    return ok
end

-- ---------- Views.lua del avion ----------
-- carpeta del avion: la que tiene un entry.lua con make_flyable("<nombre>"); en la instalacion (Mods y CoreMods) y en Saved Games
local found = {}
local function scanRoot(root, label, name)
    if not root or type(lfs.dir) ~= 'function' then return nil end
    local ok, it = pcall(lfs.dir, root)
    if not ok or not it then return nil end
    for sub in it do
        if sub ~= '.' and sub ~= '..' then
            local s = readFile(root .. sub .. '/entry.lua')
            if s then
                for n in s:gmatch('make_flyable%s*%(%s*["\']([^"\']+)["\']') do
                    if n == name then return { path = root .. sub .. '/Views.lua', dir = root .. sub .. '/', label = label .. sub } end
                end
            end
        end
    end
    return nil
end
function M.views(name)
    if found[name] ~= nil then return found[name] or nil end
    local r
    local ok = pcall(function()
        local i, w = idir(), wdir()
        r = scanRoot(i and (i .. 'Mods/aircraft/'), 'Mods\\aircraft\\', name)
            or scanRoot(i and (i .. 'CoreMods/aircraft/'), 'CoreMods\\aircraft\\', name)
            or scanRoot(w and (w .. 'Mods/aircraft/'), 'Saved Games\\Mods\\aircraft\\', name)
    end)
    if not ok then r = nil end
    if r then r.text = readFile(r.path) end
    found[name] = r or false
    return r
end

-- firma de los archivos de los que salen los limits_6DOF (fecha y tamano de cada uno; '-' si no esta)
function M.sig(name)
    local parts = {}
    local function one(p) if not p then return '-' end; local t, s = attr(p, 'modification'), attr(p, 'size'); if not t and not s then return '-' end; return tostring(t or 0) .. ':' .. tostring(s or 0) end
    local w, i = wdir(), idir()
    parts[1] = one(w and (w .. 'Config/View/Server.lua'))
    parts[2] = one(i and (i .. 'Config/View/Server.lua'))
    local v = M.views(name)
    parts[3] = one(v and v.path)
    -- v0.46.1: hay aviones cuyas vistas no estan en Views.lua sino en otros archivos de su carpeta (F-104: ViewsF104A.lua y
    -- ViewsF104Cmn.lua): cuentan todos los Views*.lua. Con solo Views.lua la firma es la de siempre (no se pierde lo medido)
    if v and v.dir and type(lfs.dir) == 'function' then
        local extra = {}
        pcall(function()
            for f in lfs.dir(v.dir) do
                local l = tostring(f):lower()
                if l ~= 'views.lua' and l:match('^views.*%.lua$') then extra[#extra + 1] = f end
            end
        end)
        table.sort(extra)
        for _, f in ipairs(extra) do parts[#parts + 1] = f .. '=' .. one(v.dir .. f) end
    end
    return table.concat(parts, ' ')
end

return true
end
