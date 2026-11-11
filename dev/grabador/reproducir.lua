-- Reproduce una grabacion del grabador (recorder.lua) con el export.lua de DIR (ver reproducir.py).
-- Globales de entrada: DIR (carpeta Saved Games de prueba, ya con Scripts y Config), FRAMES (archivo con las lineas desde el
-- primer fotograma), MAXF (fotogramas como mucho, 0 = todos), TOL_P (metros), TOL_A (coseno minimo entre ejes).
-- Salida: tabla RESULT.
local unpack = unpack or table.unpack
local function split(s) local t = {} for w in s:gmatch('%S+') do t[#t + 1] = w end return t end
local function vec(t, i) return { x = tonumber(t[i]), y = tonumber(t[i + 1]), z = tonumber(t[i + 2]) } end
local function cam(t, i) return { p = vec(t, i), x = vec(t, i + 3), y = vec(t, i + 6), z = vec(t, i + 9) } end
local function copyCam(c) if not c then return nil end
    return { p = { x = c.p.x, y = c.p.y, z = c.p.z }, x = { x = c.x.x, y = c.x.y, z = c.x.z }, y = { x = c.y.x, y = c.y.y, z = c.y.z },
             z = c.z and { x = c.z.x, y = c.z.y, z = c.z.z } or nil } end
local function unesc(s) return (s:gsub('\\(.)', function(c) if c == 'n' then return '\n' elseif c == 'r' then return '\r' else return c end end)) end

package.preload['lfs'] = function() return { writedir = function() return DIR end, mkdir = function(p) return PYMK(p) end,
    attributes = function() return nil end, currentdir = function() return '.' end } end

local CLK = 0
local env = setmetatable({}, { __index = _G })
env.os = setmetatable({ clock = function() return CLK end }, { __index = os })
env.__Camera6DOF_replay = true
if rawget(_G, 'RAWCLOCK') then env.__Camera6DOF_rawclock = true end
local objs = {}
local Rq, Gq, Sq, Pq, Wout, Cout = {}, {}, {}, {}, {}, {}
local Tq, lastT = {}, nil
local lastR, lastSet, lastG, lastS, lastP = nil, nil, 0, nil, nil
-- La camara de DCS en cada fotograma es la primera lectura grabada del fotograma. Como en DCS (grabacion real del 3-11), aunque
-- el mod la ponga, LoGetCameraPosition sigue devolviendo la del comienzo del fotograma hasta el siguiente. Asi la reproduccion no
-- depende de cuantas veces lea el mod.
local nReads, frameCam, setThis = 0, nil, nil
env.LoGetCameraPosition = function()
    nReads = nReads + 1
    return copyCam(frameCam or lastSet)
end
env.LoSetCameraPosition = function(c) Wout[#Wout + 1] = copyCam(c); lastSet = copyCam(c); setThis = copyCam(c) end
env.LoGetWorldObjects = function() local r = {} for id, o in pairs(objs) do r[id] = o end return r end
env.LoGetObjectById = function(id) return objs[tonumber(id) or id] end
env.LoGetAltitude = function() local g = table.remove(Gq, 1); if g ~= nil then lastG = g end; return lastG end
env.LoGetSelfData = function() local s = table.remove(Sq, 1); if s ~= nil then lastS = s end; if lastS == false then return nil end; return lastS end
env.LoGetPlayerPlaneId = function() local p = table.remove(Pq, 1); if p ~= nil then lastP = p end; if lastP == false then return nil end; return lastP end
-- LoGetModelTime: solo en grabaciones de la v0.8.2 en adelante (en las anteriores no existe y el mod no predice)
env.LoGetModelTime = function() local t = table.remove(Tq, 1); if t ~= nil then lastT = t end; if lastT == false then return nil end; return lastT end
env.LoSetCommand = function(c, v) Cout[#Cout + 1] = tostring(c) .. ' ' .. tostring(v) end

-- bookmarks.lua se carga con dofile y usa las funciones de _G (en DCS, el mismo entorno que export.lua)
for _, n in ipairs({ 'LoGetCameraPosition', 'LoSetCameraPosition', 'LoGetWorldObjects', 'LoGetObjectById', 'LoGetAltitude',
                     'LoGetSelfData', 'LoGetPlayerPlaneId', 'LoSetCommand', 'LoGetModelTime' }) do _G[n] = env[n] end
os.clock = env.os.clock
local S = dofile(DIR .. 'Scripts/Camera6DOF/shared.lua')
local cfg = S.load()
local KEY = S.instanceKey()

-- Ordenes del hook de grabaciones anteriores a la v0.10.0 (otro formato): Camera6DOF_Set llevaba la vista externa (argumento 12 de
-- 13) y Camera6DOF_BM el comando nativo y la pausa (accion, tipo, mapa, fov, duracion, codigo, pausa, n...). Se pasan al formato
-- de ahora para que el codigo actual las entienda; las que no existen ya (vistas de DCS) se quedan como estan y Export las ignora.
local function argsOf(body)
    local t, pos = {}, 1
    while pos <= #body do
        local q = body:match('^"[^"]*"', pos)
        local tok = q or body:match('^[^,]*', pos)
        t[#t + 1] = tok
        pos = pos + #tok
        if body:sub(pos, pos) == ',' then pos = pos + 1 else break end
    end
    return t
end
-- v0.11.0: la vista de avion ya no va en el bit 16 de las banderas de Camera6DOF_Set sino por Camera6DOF_Btn('chase', 'on' / 'off'):
-- al cambiar el bit se anade esa orden (las ordenes se renumeran: 2n las grabadas, 2n + 1 la anadida).
local chaseBit = false
local function oldCall(kind, data)
    if kind ~= 'call' then return data end
    local head, fn, body = data:match('^(.-)return (Camera6DOF_%a+)%((.*)%)$')
    if not head then return data end
    local a = argsOf(body)
    local extra = nil
    if fn == 'Camera6DOF_Set' and (#a == 13 or #a == 12) then
        if #a == 13 then table.remove(a, 12) end
        local fl = math.floor(tonumber(a[11]) or 0)
        local on = math.floor(fl / 16) % 2 == 1
        if fl >= 16 then a[11] = tostring(fl % 16) end
        if on ~= chaseBit then chaseBit = on; extra = string.format('return Camera6DOF_Btn("chase","%s",0,"",0)', on and 'on' or 'off') end
    elseif fn == 'Camera6DOF_BM' and #a >= 7 then
        local act = a[1]
        local n = (act == '"view"' and a[6]) or ((act == '"goto"' or act == '"gotoview"') and (a[8] or '0')) or '0'
        a = { a[1], a[2], a[3], a[4], a[5], n }
    end
    -- v0.11.0: los botones van por Camera6DOF_Btn; Camera6DOF_BM solo avisa de la vista ('enter') y Camera6DOF_Chase ya no existe
    if fn == 'Camera6DOF_BM' and a[1] ~= '"enter"' then
        local act = (a[1] or ''):gsub('"', '')
        local b
        if act == 'save' or act == 'next' or act == 'prev' or act == 'delete' then b = { '"bm_' .. act .. '"', '""', a[4], a[3] }
        elseif act == 'goto' or act == 'gotoview' then b = { '"bm_goto"', '"' .. tostring(math.floor(tonumber(a[6]) or 0)) .. '"', a[4], a[3] }
        elseif act == 'gonext' or act == 'goprev' then b = { act == 'gonext' and '"next_aircraft"' or '"prev_aircraft"', '""', a[4], a[3] }
        elseif act == 'view' and a[2] == '"free"' then b = { '"view_free"', '""', '0', '""', a[6] }      -- con el comando de F11
        end
        if not b then return nil end                -- (vistas de DCS, navegacion por F2...: ya no existen)
        fn, a = 'Camera6DOF_Btn', b
        for i = #a + 1, 5 do a[i] = (i == 5) and '0' or '""' end
    elseif fn == 'Camera6DOF_Chase' then
        local op = (a[1] or ''):gsub('"', '')
        local name = ({ next = 'next_aircraft', prev = 'prev_aircraft', f2next = 'next_aircraft', f2prev = 'prev_aircraft', leader = 'leader',
            mode_chase = 'view_f2', mode_onboard = 'view_object' })[op]
        if not name then return nil end
        fn, a = 'Camera6DOF_Btn', { '"' .. name .. '"', '""', '0', '""', '0' }
    end
    local sess, num, rest = head:match('^(%S+) (%d+)(\t)$')
    local src = 'return ' .. fn .. '(' .. table.concat(a, ',') .. ')'
    if not sess then chaseBit = false; return head .. src end   -- (linea Y: sin numero de orden; la vista de avion se enciende con la primera orden)
    local out = sess .. ' ' .. (2 * tonumber(num)) .. rest .. src
    if extra then return out, sess .. ' ' .. (2 * tonumber(num) + 1) .. rest .. extra end
    return out
end
local fh = assert(io.open(FRAMES, 'rb'))
-- lineas antes del primer fotograma: estado inicial (Z, Y) y mensajes del hook que llegaron al empezar a grabar (M)
local pre = { msgs = {} }
while true do
    local pos = fh:seek()
    local l = fh:read('*l')
    if not l then break end
    if l:sub(1, 2) == 'F ' then fh:seek('set', pos); break end
    if l:sub(1, 2) == 'Z ' then pre.Z = split(l:sub(3))
    elseif l:sub(1, 2) == 'Y ' then pre.Y = oldCall('call', unesc(l:sub(3)))
    elseif l:sub(1, 2) == 'M ' then local kind, data = l:match('^M (%S+) ?(.*)$')
        if kind then local d1, d2 = oldCall(kind, unesc(data)); if d1 then pre.msgs[#pre.msgs + 1] = { kind, d1 } end; if d2 then pre.msgs[#pre.msgs + 1] = { kind, d2 } end end end
end
local function nextFrame()
    -- devuelve la hora y las lineas del fotograma siguiente
    while true do
        local l = fh:read('*l')
        if not l then return nil end
        if l:sub(1, 2) == 'F ' then
            local fr = { t = tonumber(l:sub(3)), lines = {} }
            while true do
                local pos = fh:seek()
                local m = fh:read('*l')
                if not m then break end
                if m:sub(1, 2) == 'F ' then fh:seek('set', pos); break end
                fr.lines[#fr.lines + 1] = m
            end
            return fr
        end
    end
end

local RESULT = { frames = 0, diffFrames = 0, firstDiff = nil, maxP = 0, minDot = 1, cmdDiff = 0, firstCmdDiff = nil, errors = {}, ownerDiff = 0, diffList = {} }
_G.RESULT = RESULT
local loaded = false
local function cmp(a, b)
    local dp = math.sqrt((a.p.x - b.p.x) ^ 2 + (a.p.y - b.p.y) ^ 2 + (a.p.z - b.p.z) ^ 2)
    local function d(u, v) local n1 = math.sqrt(u.x * u.x + u.y * u.y + u.z * u.z); local n2 = math.sqrt(v.x * v.x + v.y * v.y + v.z * v.z)
        if n1 < 1e-9 or n2 < 1e-9 then return 1 end; return (u.x * v.x + u.y * v.y + u.z * v.z) / (n1 * n2) end
    return dp, math.min(d(a.x, b.x), d(a.y, b.y))
end
local idx = 0
while true do
    local fr = nextFrame()
    if not fr then break end
    idx = idx + 1
    if MAXF > 0 and idx > MAXF then break end
    CLK = fr.t
    Rq, Gq, Sq, Pq, Wout, Cout = {}, {}, {}, {}, {}, {}
    Tq = {}
    local prevSet = setThis
    nReads, setThis = 0, nil
    local Wrec, Crec, msgs = {}, {}, {}
    local firstR = nil
    for _, l in ipairs(fr.lines) do
        local k = l:sub(1, 1)
        if k == 'R' then
            local c
            if l == 'R=' or l == 'R -' then c = lastR else c = cam(split(l:sub(3)), 1) end
            if firstR == nil then firstR = c or false end
            if c then lastR = c end
            Rq[#Rq + 1] = c
        elseif k == 'W' then local t = split(l:sub(3)); if t[1] ~= '-' then Wrec[#Wrec + 1] = cam(t, 1) end
        elseif k == 'N' then
            local head, name, grp, unit = l:match('^N ([^\t]*)\t([^\t]*)\t([^\t]*)\t?(.*)$')
            local t = split(head or l:sub(3))
            local id = tonumber(t[1])
            objs[id] = objs[id] or {}
            local o = objs[id]
            o.Name, o.GroupName, o.UnitName = name, grp, unit
            o.Type = { level1 = tonumber(t[2]), level2 = tonumber(t[3]), level3 = tonumber(t[4]), level4 = tonumber(t[5]) }
        elseif k == 'O' then
            local t = split(l:sub(3))
            local id = tonumber(t[1])
            local o = objs[id] or {}
            objs[id] = o
            o.Position = vec(t, 2)
            o.Heading, o.Pitch, o.Bank = tonumber(t[5]), tonumber(t[6]), tonumber(t[7])
            if t[8] and t[8] ~= '-' then o.PositionAsMatrix = { x = vec(t, 8), y = vec(t, 11), z = vec(t, 14), p = o.Position } else o.PositionAsMatrix = nil end
        elseif k == 'X' then objs[tonumber(l:sub(3))] = nil
        elseif k == 'G' then Gq[#Gq + 1] = tonumber(l:sub(3)) or 0
        elseif k == 'T' then local v = l:sub(3); Tq[#Tq + 1] = (v ~= '-') and tonumber(v) or false
        elseif k == 'S' then local t = split(l:sub(3)); Sq[#Sq + 1] = (t[1] ~= '-') and { Position = vec(t, 1) } or false
        elseif k == 'P' then local v = l:sub(3); Pq[#Pq + 1] = (v ~= '-') and tonumber(v) or false
        elseif k == 'C' then Crec[#Crec + 1] = l:sub(3)
        elseif k == 'M' then local kind, data = l:match('^M (%S+) ?(.*)$')
            if kind then local d1, d2 = oldCall(kind, unesc(data)); if d1 then msgs[#msgs + 1] = { kind, d1 } end; if d2 then msgs[#msgs + 1] = { kind, d2 } end end
        end
    end
    if not loaded then
        loaded = true
        -- grabacion con el motor en el hook (engine = 'hook', v0.14.0): se reproduce igual que alli (sin prevision)
        do local cf = io.open(DIR .. 'Config/Camera6DOF.lua', 'rb'); local ct = cf and cf:read('*a') or ''; if cf then cf:close() end
            if ct:find("engine%s*=%s*'hook'") or ct:find('engine%s*=%s*"hook"') then env.__Camera6DOF_host = 'hook' end end
        local f = assert(loadfile(DIR .. 'Scripts/Camera6DOF/export.lua')); setfenv(f, env)
        local okL, errL = pcall(f)
        if not okL then RESULT.errors[#RESULT.errors + 1] = 'carga de export.lua: ' .. tostring(errL); break end
        local Cx = rawget(env, '__Camera6DOF_C')
        if pre.Z and Cx and Cx.views then
            local V = Cx.views
            V.layer = pre.Z[1]
            V.ext = pre.Z[2] == 'true'
            V.map = pre.Z[3] == 'true'
            V.mode = tonumber(pre.Z[4]) or V.mode
        end
        if pre.Y then
            local g = loadstring(pre.Y)
            if g then setfenv(g, env); local okY, eY = pcall(g); if not okY then RESULT.errors[#RESULT.errors + 1] = 'estado inicial: ' .. tostring(eY) end end
        end
        for i = #pre.msgs, 1, -1 do table.insert(msgs, 1, pre.msgs[i]) end
    end
    for _, m in ipairs(msgs) do BUS.send(cfg.udp_port, 'C6L1 ' .. KEY .. ' ' .. m[1] .. ((m[2] ~= '' and (' ' .. m[2])) or '')) end
    local nRrec = #Rq
    if firstR then frameCam = firstR end
    -- MODCAM (reproducir.py camara_mod=True): la camara de DCS al empezar el fotograma es la que puso el mod en el anterior, como
    -- hace DCS en F11, en vez de la grabada (sirve cuando el codigo nuevo mueve la camara de otra forma: si no, el mod veria saltos)
    if rawget(_G, 'MODCAM') and prevSet then frameCam = copyCam(prevSet) end
    local okF, errF = pcall(env.LuaExportAfterNextFrame)
    if not okF and #RESULT.errors < 10 then RESULT.errors[#RESULT.errors + 1] = string.format('fotograma %d: %s', idx, tostring(errF)) end
    RESULT.frames = idx
    local DUMP = rawget(_G, 'DUMPF')
    if DUMP then local w = Wout[#Wout]; if w then DUMP:write(string.format('%d %.17g %.6f %.6f %.6f %.7f %.7f %.7f %.7f %.7f %.7f\n', idx, fr.t, w.p.x, w.p.y, w.p.z, w.x.x, w.x.y, w.x.z, w.y.x, w.y.y, w.y.z)) else DUMP:write(string.format('%d %.17g -\n', idx, fr.t)) end end
    if nReads ~= nRrec then
        RESULT.readDiff = (RESULT.readDiff or 0) + 1
        if rawget(_G, 'DBGR') and RESULT.readDiff <= 12 then print('lecturas', idx, nReads, nRrec) end
        if not RESULT.firstReadDiff then RESULT.firstReadDiff = string.format('fotograma %d: el mod lee la camara %d veces (grabacion: %d)', idx, nReads, nRrec) end
    end
    local DBG = rawget(_G, 'DBG')
    if DBG and idx >= DBG[1] and idx <= DBG[2] then for i, w in ipairs(Wout) do print(idx, "mod", w.p.x, w.p.y, w.p.z, w.x.z) end for i, w in ipairs(Wrec) do print(idx, "rec", w.p.x, w.p.y, w.p.z, w.x.z) end end
    -- comparacion: las poses que pone el mod (en orden) y los comandos
    local bad = #Wout ~= #Wrec
    local why = bad and string.format('%d poses (grabacion: %d)', #Wout, #Wrec) or nil
    for i = 1, math.min(#Wout, #Wrec) do
        local dp, dd = cmp(Wout[i], Wrec[i])
        if dp > RESULT.maxP then RESULT.maxP = dp end
        if dd < RESULT.minDot then RESULT.minDot = dd end
        if dp > TOL_P or dd < TOL_A then
            bad = true
            why = why or string.format('pose %d a %.3f m y %.3f grados de la grabada', i, dp, math.deg(math.acos(math.max(-1, math.min(1, dd)))))
        end
    end
    if bad then
        RESULT.diffFrames = RESULT.diffFrames + 1
        if RESULT.diffFrames <= 20000 then RESULT.diffList[RESULT.diffFrames] = idx end
        if not RESULT.firstDiff then RESULT.firstDiff = string.format('fotograma %d (t=%.3f): %s', idx, fr.t, why) end
    end
    if table.concat(Cout, ';') ~= table.concat(Crec, ';') then
        RESULT.cmdDiff = RESULT.cmdDiff + 1
        if not RESULT.firstCmdDiff then RESULT.firstCmdDiff = string.format('fotograma %d: mod [%s], grabacion [%s]', idx, table.concat(Cout, ';'), table.concat(Crec, ';')) end
    end
end
fh:close()
if rawget(_G, "DUMPF") then DUMPF:close() end
