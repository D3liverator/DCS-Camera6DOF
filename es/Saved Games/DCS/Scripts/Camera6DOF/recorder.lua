-- Camera6DOF - recorder.lua   (motor del mod; lo carga engine.lua)
-- Hecho por Deliverator. Se puede redistribuir citando la autoria; no se permite su uso comercial sin contacto previo con el autor.
-- Grabador de sesiones: guarda, fotograma a fotograma, lo que Export lee de DCS y lo que hace el mod, para leerlo
-- (dev/grabador/resumen.py) o reproducirlo con el codigo actual (dev/grabador/reproducir.py).
--
-- Se enciende con debug.record = true (desde el inicio de cada mision) o con Camera6DOF_Rec('on' | 'off' | 'toggle') (control
-- remoto 'record', Touch Portal). Archivo: Logs\Camera6DOF_Rec_<fecha>_<hora>.c6r, texto, un registro por linea:
--   C6REC1 <version> <fecha>                 cabecera
--   K <bytes>  + contenido                   Config\Camera6DOF.lua
--   B <ruta> <bytes> + contenido             archivos de Config\View\Bookmarks (ruta relativa a esa carpeta)
--   Z <capa> <ext> <mapa> <modo>             estado de las vistas al empezar a grabar
--   Y <llamada>                              ultima orden Camera6DOF_Set del hook antes de empezar a grabar
--   F <os.clock>                             empieza un fotograma (Camera6DOF_Frame)
--   R <p> <x> <y> <z>  | R=                  lo que devuelve LoGetCameraPosition (R= : lo mismo que la lectura anterior)
--   W <p> <x> <y> <z>                        LoSetCameraPosition del mod (p = posicion, x/y/z = ejes, 3 numeros cada uno)
--   N <id> <l1> <l2> <l3> <l4>\t<Name>\t<GroupName>\t<UnitName>       objeto nuevo
--   O <id> <px> <py> <pz> <hdg> <pitch> <bank> <mx> <my> <mz>         estado del objeto (solo cuando cambia)
--   X <id>                                   el objeto ya no esta (o se ha salido del radio grabado)
--   G <altura> | G -                         LoGetAltitude
--   T <segundos> | T -                       LoGetModelTime (tiempo de simulacion; desde v0.8.2)
--   U <segundos> <os.clock> | U -            LoGetModelTime al empezar el fotograma (desde v0.8.3; va antes de la F del
--                                            fotograma siguiente, para saber si ahi ya se conoce el paso que viene)
--   S <px> <py> <pz> | S -                   LoGetSelfData (posicion)
--   P <id> | P -                             LoGetPlayerPlaneId
--   C <codigo> <valor>                       LoSetCommand del mod
--   M <tipo> <datos>                         mensaje del hook por el canal (\ y saltos de linea escapados)
--   E <vista> <capa> <quien>                 fin del fotograma: vista (V.kind), capa y quien lleva la camara
--   Q <motivo>                               fin de la grabacion
--   H <datos>                                modo cabina del hook (hook_cabina.lua, v0.17.2): 'H ev <texto>' sucesos y
--                                            'H c ...' cada fotograma (ejes, pose pedida, comandos, pose medida; ver alli)
return function(C)
local S = C.S
local lfs = require('lfs')
local R = { on = false, path = nil }
local f, buf, nbuf, bytes, frames = nil, {}, 0, 0, 0
local t0, flushT, inFrame = 0, 0, false
local ENV = (getfenv and getfenv(1)) or _G
local orig = {}
local known, pinned, lastR = {}, {}, nil
local MAXBYTES = 400 * 1024 * 1024

local function put(line)
    nbuf = nbuf + 1
    buf[nbuf] = line
end
local function flush(force)
    if not f or nbuf == 0 then return end
    local s = table.concat(buf, '\n', 1, nbuf) .. '\n'
    for i = nbuf, 1, -1 do buf[i] = nil end
    nbuf = 0
    bytes = bytes + #s
    pcall(f.write, f, s)
    if force then pcall(f.flush, f) end
end
local function esc(s) return (tostring(s or ''):gsub('\\', '\\\\'):gsub('\n', '\\n'):gsub('\r', '\\r')) end
local function txt(s) return (tostring(s or ''):gsub('[\t\r\n]', ' ')) end
local function n3(v) return string.format('%.6f %.6f %.6f', v.x, v.y, v.z) end
local function fin(v) return type(v) == 'table' and type(v.x) == 'number' and type(v.y) == 'number' and type(v.z) == 'number' end
local function camLine(c)
    if type(c) ~= 'table' or not fin(c.p) or not fin(c.x) or not fin(c.y) then return nil end
    local z = fin(c.z) and c.z or { x = 0, y = 0, z = 0 }
    return string.format('%.4f %.4f %.4f %s %s %s', c.p.x, c.p.y, c.p.z, n3(c.x), n3(c.y), n3(z))
end

-- estado de un objeto: solo se escribe si ha cambiado desde la ultima vez
local function objLine(id, o)
    if type(o) ~= 'table' or not fin(o.Position) then return end
    local k = known[id]
    if not k then
        local t = type(o.Type) == 'table' and o.Type or {}
        put(string.format('N %s %s %s %s %s\t%s\t%s\t%s', tostring(id), tostring(t.level1 or 0), tostring(t.level2 or 0), tostring(t.level3 or 0),
            tostring(t.level4 or 0), txt(o.Name), txt(o.GroupName), txt(o.UnitName)))
        k = { air = t.level1 == 1 }
        known[id] = k
    end
    local m = o.PositionAsMatrix
    local ms
    if type(m) == 'table' and fin(m.x) and fin(m.y) and fin(m.z) then ms = n3(m.x) .. ' ' .. n3(m.y) .. ' ' .. n3(m.z) else ms = '-' end
    local s = string.format('%.3f %.3f %.3f %.5f %.5f %.5f %s', o.Position.x, o.Position.y, o.Position.z,
        tonumber(o.Heading) or 0, tonumber(o.Pitch) or 0, tonumber(o.Bank) or 0, ms)
    if s ~= k.s then k.s = s; put('O ' .. tostring(id) .. ' ' .. s) end
end

local function wrapAll()
    local function wrap(name, fn)
        if type(ENV[name]) ~= 'function' then return end
        orig[name] = ENV[name]
        local real = ENV[name]
        local w = function(...) return fn(real, ...) end
        orig[name .. '#w'] = w
        ENV[name] = w
    end
    wrap('LoGetCameraPosition', function(real)
        local c = real()
        if inFrame then
            local s = camLine(c)
            if s and s == lastR then put('R=') else put('R ' .. tostring(s or '-')); lastR = s end
        end
        return c
    end)
    wrap('LoSetCameraPosition', function(real, c)
        if inFrame then put('W ' .. tostring(camLine(c) or '-')) end
        return real(c)
    end)
    wrap('LoGetWorldObjects', function(real, ...)
        local list = real(...)
        if inFrame and type(list) == 'table' then
            local cam = orig.LoGetCameraPosition and orig.LoGetCameraPosition()
            local cp = type(cam) == 'table' and fin(cam.p) and cam.p or nil
            local rA, rO = C.cfg.debug.record_radius, 3000
            local seen = {}
            for id, o in pairs(list) do
                if type(o) == 'table' and fin(o.Position) then
                    local keep = true
                    if cp then
                        local dx, dy, dz = o.Position.x - cp.x, o.Position.y - cp.y, o.Position.z - cp.z
                        local dd = dx * dx + dy * dy + dz * dz
                        local air = type(o.Type) == 'table' and o.Type.level1 == 1
                        keep = dd <= (air and rA * rA or rO * rO)
                    end
                    if keep or (pinned[id] and os.clock() - pinned[id] < 2) then seen[id] = true; objLine(id, o) end
                end
            end
            for id in pairs(known) do
                if not seen[id] then known[id] = nil; put('X ' .. tostring(id)) end
            end
        end
        return list
    end)
    wrap('LoGetObjectById', function(real, id)
        local o = real(id)
        if inFrame and id ~= nil then
            pinned[id] = os.clock()
            if type(o) == 'table' then objLine(id, o)
            elseif known[id] then known[id] = nil; put('X ' .. tostring(id)) end
        end
        return o
    end)
    wrap('LoGetModelTime', function(real)
        local t = real()
        if inFrame then put(tonumber(t) and string.format('T %.6f', t) or 'T -') end
        return t
    end)
    wrap('LoGetAltitude', function(real, x, z)
        local h = real(x, z)
        if inFrame then put(tonumber(h) and string.format('G %.3f', h) or 'G -') end
        return h
    end)
    wrap('LoGetSelfData', function(real)
        local d = real()
        if inFrame then put((type(d) == 'table' and fin(d.Position)) and ('S ' .. string.format('%.3f %.3f %.3f', d.Position.x, d.Position.y, d.Position.z)) or 'S -') end
        return d
    end)
    wrap('LoGetPlayerPlaneId', function(real)
        local id = real()
        if inFrame then put('P ' .. (tonumber(id) and tostring(id) or '-')) end
        return id
    end)
    wrap('LoSetCommand', function(real, code, value)
        if inFrame then put(string.format('C %s %s', tostring(code), tostring(value))) end
        return real(code, value)
    end)
end
local function unwrapAll()
    for name, fn in pairs(orig) do
        if not name:find('#', 1, true) then
            if ENV[name] == orig[name .. '#w'] then ENV[name] = fn end
        end
    end
    orig = {}
end

local function readFile(p)
    local h = io.open(p, 'rb')
    if not h then return nil end
    local s = h:read('*a'); h:close()
    return s
end
-- archivos de Config\View\Bookmarks (para que la reproduccion tenga los mismos marcadores); hasta 4 MB
local function snapBookmarks()
    local base = lfs.writedir() .. 'Config/View/Bookmarks/'
    local total, n = 0, 0
    local function walk(rel, depth)
        if depth > 4 then return end
        local okD, it, st = pcall(lfs.dir, base .. rel)
        if not okD or not it then return end
        for name in it, st do
            if name ~= '.' and name ~= '..' then
                local r = rel .. name
                local okA, mode = pcall(lfs.attributes, base .. r, 'mode')
                if okA and mode == 'directory' then walk(r .. '/', depth + 1)
                elseif okA and mode == 'file' and r:lower():find('%.lua$') then
                    local s = readFile(base .. r)
                    if s and total + #s <= 4 * 1024 * 1024 then
                        total, n = total + #s, n + 1
                        put(string.format('B %s %d', (r:gsub('%s', '%%20')), #s)); put(s)
                    end
                end
            end
        end
    end
    pcall(walk, '', 0)
    return n
end

function R.active() return R.on end
-- borra las grabaciones mas antiguas de Logs para que, con la nueva, queden debug.record_keep (v0.11.9)
local function cleanOld()
    local dir = lfs.writedir() .. 'Logs/'
    local list = {}
    local okD, it, st = pcall(lfs.dir, dir)
    if not okD then return end
    for name in it, st do
        if name:match('^Camera6DOF_Rec_%d+_%d+.*%.c6r$') then list[#list + 1] = name end
    end
    table.sort(list)                                  -- el nombre lleva la fecha y la hora: de la mas antigua a la mas nueva
    local keep = math.max(1, math.floor(tonumber(C.cfg.debug.record_keep) or 10))
    local del = #list - (keep - 1)
    local n = 0
    for i = 1, del do
        if os.remove(dir .. list[i]) then n = n + 1 end
    end
    if n > 0 then C.log(string.format('grabador: borradas %d grabaciones antiguas (se guardan %d)', n, keep)) end
end
function R.start(why)
    if R.on then return true end
    if rawget(ENV, '__Camera6DOF_replay') then return false end    -- reproduciendo una grabacion (dev/grabador): no se graba
    pcall(cleanOld)
    local stamp = 'Camera6DOF_Rec_' .. os.date('%Y%m%d_%H%M%S')
    local name = stamp .. '.c6r'
    local path = lfs.writedir() .. 'Logs/' .. name
    for k = 2, 50 do                                  -- dos grabaciones en el mismo segundo: no se pisa la anterior
        local e = io.open(path, 'rb')
        if not e then break end
        e:close()
        name = stamp .. '_' .. k .. '.c6r'
        path = lfs.writedir() .. 'Logs/' .. name
    end
    local h = io.open(path, 'wb')
    if not h then C.log('grabador: no se pudo crear ' .. path); return false end
    f, R.path, R.name, bytes, frames, known, pinned, lastR = h, path, name, 0, 0, {}, {}, nil
    t0, flushT, inFrame = os.clock(), os.clock(), false
    put('C6REC1 ' .. tostring(S.VERSION) .. ' ' .. os.date('%Y-%m-%d %H:%M:%S'))
    local cfgText = readFile(lfs.writedir() .. 'Config/Camera6DOF.lua') or ''
    put('K ' .. #cfgText); put(cfgText)
    local nb = snapBookmarks()
    -- estado que el hook ya habia mandado antes de empezar a grabar: capa y vista externa, y la ultima orden de movimiento
    -- (modos de seguimiento, nivelado...). La reproduccion lo restaura antes del primer fotograma.
    local V = C.views
    put(string.format('Z %s false false 0', tostring(V.layer)))      -- (los tres ultimos campos, de la vista externa F2, ya no se usan: v0.10.0)
    if C.lastSetSrc then put('Y ' .. esc(C.lastSetSrc)) end
    flush(true)
    wrapAll()
    R.on = true
    C.log(string.format('grabador: GRABANDO en Logs\\%s (%s; %d archivos de marcadores; maximo %g min)', name, tostring(why), nb, C.cfg.debug.record_minutes))
    C.hookSend('rec', '1 ' .. name)
    return true
end
function R.stop(why)
    if not R.on then return end
    R.on, inFrame = false, false
    unwrapAll()
    put('Q ' .. txt(why))
    flush(true)
    pcall(f.close, f)
    f = nil
    C.log(string.format('grabador: parado (%s): %d fotogramas, %.1f s, %.1f MB en Logs\\%s', tostring(why), frames, os.clock() - t0, bytes / 1048576, tostring(R.name)))
    C.hookSend('rec', '0 ' .. tostring(R.name))
end
function R.frameBegin(now)
    if not R.on then return end
    now = now or os.clock()
    if now - t0 > C.cfg.debug.record_minutes * 60 then R.stop('tiempo maximo'); return end
    if bytes > MAXBYTES then R.stop('tamano maximo'); return end
    frames = frames + 1
    inFrame = true
    put(string.format('F %.17g', now))
end
-- al empezar el fotograma (Camera6DOF_Frame, antes del director): solo se anota, no lo usa el mod
function R.before()
    if not R.on or inFrame then return end
    local fn = orig.LoGetModelTime or (type(LoGetModelTime) == 'function' and LoGetModelTime) or nil
    local ok, t = false, nil
    if fn then ok, t = pcall(fn) end
    put((ok and tonumber(t)) and string.format('U %.6f %.17g', t, os.clock()) or 'U -')
end
function R.frameEnd(kind, layer, owner)
    if not R.on or not inFrame then return end
    -- v0.11.9: las aeronaves ya grabadas se graban en cada fotograma (si se mueven), las lea el mod o no: si no, las que el mod solo ve
    -- con LoGetWorldObjects (cada medio segundo) llegaban a saltos a la reproduccion (orbita de grupo, viajes a otro avion)
    local get = orig.LoGetObjectById
    if get then
        local nA = 0
        for id, k in pairs(known) do
            if k.air and nA < 80 then
                nA = nA + 1
                local ok, o = pcall(get, id)
                if ok and type(o) == 'table' then objLine(id, o) end
            end
        end
    end
    put(string.format('E %s %s %s', tostring(kind), tostring(layer), tostring(owner)))
    inFrame = false
    local now = os.clock()
    flush(now - flushT >= 1)
    if now - flushT >= 1 then flushT = now end
end
-- linea del modo cabina (lo escribe el hook despues del motor: va tras la E del fotograma)
function R.note(data)
    if R.on then put('H ' .. txt(data)) end
end
function R.msg(kind, data)
    -- tambien antes del primer fotograma (lo que llega en el mismo fotograma en que se empieza a grabar): la reproduccion lo
    -- entrega en su primer fotograma
    if R.on then put('M ' .. tostring(kind) .. ' ' .. esc(data)) end
end
return R
end
