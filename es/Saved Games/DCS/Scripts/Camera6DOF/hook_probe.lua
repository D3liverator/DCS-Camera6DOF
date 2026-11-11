-- Camera6DOF - hook_probe.lua   (entorno GUI de DCS; lo carga Scripts\Hooks\Camera6DOF-hook.lua)
-- Hecho por Deliverator. Se puede redistribuir citando la autoria; no se permite su uso comercial sin contacto previo con el autor.
-- Sonda del hook (v0.13.4): comprueba si todo lo que hace Export se podria hacer desde el hook (la API de Export que DCS da al
-- hook como tabla Export). Solo lee y escribe Logs\Camera6DOF_HookProbe.log: no mueve la camara ni manda ordenes a DCS.
-- En cada mision:
--   A (a los 3 s de simulacion) funciones de la tabla Export, que devuelve cada una que importa al mod, permisos de exportacion
--     del servidor (LoIs*ExportAllowed) y si es multijugador.
--   B (10 s) fotogramas del hook por segundo, pasos del tiempo de simulacion y coste de LoGetWorldObjects en el hook.
--   C (los primeros 400 fotogramas con la camara puesta por el hook, hook_camera) que devuelve LoGetCameraPosition en el hook antes
--     y despues de ponerla: si al empezar el fotograma ya da la del hook del fotograma anterior y si despues da la recien puesta.
--   D (a los 60 s y luego cada 5 min) se repite A en corto, por si el servidor cambia los permisos al entrar en un avion o en la
--     partida.
-- H = estado comun del hook y sus modulos (ver Camera6DOF-hook.lua).
return function(H)

local PB = {}
H.PB = PB
local path = H.lfs.writedir() .. 'Logs/Camera6DOF_HookProbe.log'

local function out(s)
    local f = io.open(path, PB.started and 'ab' or 'wb')
    if not f then return end
    if not PB.started then
        PB.started = true
        f:write(string.format('Camera6DOF v%s - sonda del hook (%s)\r\n', tostring(H.S.VERSION), os.date('%Y-%m-%d %H:%M:%S')))
    end
    f:write(os.date('%H:%M:%S  ') .. s .. '\r\n'); f:close()
end
local function E() local t = rawget(_G, 'Export'); return type(t) == 'table' and t or nil end
local function ms() return os.clock() * 1000 end

-- resumen corto de un valor devuelto
local function show(v, depth)
    depth = depth or 0
    local t = type(v)
    if t == 'number' then return string.format('%.6g', v) end
    if t == 'string' then return string.format('%q', #v > 40 and (v:sub(1, 40) .. '...') or v) end
    if t ~= 'table' then return tostring(v) end
    local keys, n = {}, 0
    for k in pairs(v) do n = n + 1; if #keys < 12 then keys[#keys + 1] = tostring(k) end end
    table.sort(keys)
    if depth >= 1 then return 'tabla(' .. n .. ')' end
    local parts = {}
    for _, k in ipairs(keys) do parts[#parts + 1] = k .. '=' .. show(v[k], depth + 1) end
    return '{' .. table.concat(parts, ', ') .. (n > #keys and ', ...' or '') .. '} (' .. n .. ' campos)'
end
local function try(name, ...)
    local X = E()
    local f = X and X[name]
    if type(f) ~= 'function' then return 'NO EXISTE', nil end
    local t0 = ms()
    local ok, r = pcall(f, ...)
    local dt = ms() - t0
    if not ok then return 'ERROR ' .. tostring(r), nil end
    return show(r) .. string.format('  [%.2f ms]', dt), r
end

local IMPORTANT = { 'LoGetModelTime', 'LoGetMissionStartTime', 'LoGetCameraPosition', 'LoSetCameraPosition', 'LoGetWorldObjects',
    'LoGetObjectById', 'LoSetCommand', 'LoGetSelfData', 'LoGetPlayerPlaneId', 'LoIsOwnshipExportAllowed', 'LoIsObjectExportAllowed',
    'LoIsSensorExportAllowed', 'LoGetAltitude', 'LoGetVersionInfo' }

local function aircraftIn(list)
    local n, ac, first = 0, 0, nil
    if type(list) ~= 'table' then return 0, 0, nil end
    for id, o in pairs(list) do
        n = n + 1
        if type(o) == 'table' and type(o.Type) == 'table' and o.Type.level1 == 1 then ac = ac + 1; first = first or id end
    end
    return n, ac, first
end

local function phaseA(short)
    local X = E()
    out(short and '--- D: repeticion corta ---' or '--- A: API de Export en el hook ---')
    if not X then out('Export = ' .. type(rawget(_G, 'Export')) .. ': el hook NO tiene la API de Export'); return end
    if not short then
        local names = {}
        for k, v in pairs(X) do if type(v) == 'function' then names[#names + 1] = tostring(k) end end
        table.sort(names)
        out(string.format('funciones en la tabla Export: %d', #names))
        for i = 1, #names, 8 do out('  ' .. table.concat(names, ' ', i, math.min(#names, i + 7))) end
        for _, n in ipairs(IMPORTANT) do if type(X[n]) ~= 'function' then out('  FALTA: ' .. n) end end
    end
    local okM, mp = pcall(function() return DCS.isMultiplayer and DCS.isMultiplayer() end)
    local okS, sv = pcall(function() return DCS.isServer and DCS.isServer() end)
    out(string.format('multijugador=%s servidor=%s pausa=%s', tostring(okM and mp), tostring(okS and sv),
        tostring(select(2, pcall(function() return DCS.getPause and DCS.getPause() end)))))
    for _, n in ipairs({ 'LoIsOwnshipExportAllowed', 'LoIsObjectExportAllowed', 'LoIsSensorExportAllowed' }) do
        out(n .. ' -> ' .. (try(n)))
    end
    out('LoGetModelTime -> ' .. (try('LoGetModelTime')) .. '   DCS.getModelTime -> ' .. tostring(select(2, pcall(DCS.getModelTime))))
    out('LoGetCameraPosition -> ' .. (try('LoGetCameraPosition')))
    local s, list = try('LoGetWorldObjects')
    local n, ac, first = aircraftIn(list)
    out(string.format('LoGetWorldObjects -> %d objetos, %d aeronaves%s', n, ac, s:match('%s+%[.-%]$') or ''))
    if first then
        out('LoGetObjectById(' .. tostring(first) .. ') -> ' .. (try('LoGetObjectById', first)))
        local o = list[first]
        if type(o) == 'table' then out('  campos del objeto: ' .. show(o)) end
    end
    if not short then
        out('LoGetSelfData -> ' .. (try('LoGetSelfData')))
        out('LoGetPlayerPlaneId -> ' .. (try('LoGetPlayerPlaneId')))
        out('LoGetMissionStartTime -> ' .. (try('LoGetMissionStartTime')))
        out('LoGetVersionInfo -> ' .. (try('LoGetVersionInfo')))
        out('LoSetCommand: ' .. (X.LoSetCommand and 'existe (no se prueba: cambiaria la vista)' or 'NO EXISTE'))
        out('LoSetCameraPosition: ' .. (X.LoSetCameraPosition and 'existe (se prueba en C si hook_camera esta encendida)' or 'NO EXISTE'))
    end
end

function H.probeReset()
    PB.t0, PB.phase, PB.frames, PB.steps, PB.wo, PB.lastMT = nil, 'wait', 0, {}, {}, nil
    PB.c = { n = 0, startEqPrevSet = 0, startEqPrevSetNear = 0, afterEqSet = 0, startChanged = 0, cases = 0, lines = 0 }
    PB.nextD = nil
end
H.probeReset()

local function dist(a, b)
    if type(a) ~= 'table' or type(b) ~= 'table' or type(a.p) ~= 'table' or type(b.p) ~= 'table' then return nil end
    local dx, dy, dz = (a.p.x or 0) - b.p.x, (a.p.y or 0) - b.p.y, (a.p.z or 0) - b.p.z
    return math.sqrt(dx * dx + dy * dy + dz * dz)
end
local function readCam()
    local X = E()
    if not (X and type(X.LoGetCameraPosition) == 'function') then return nil end
    local ok, c = pcall(X.LoGetCameraPosition)
    if ok and type(c) == 'table' and type(c.p) == 'table' then return { p = { x = c.p.x, y = c.p.y, z = c.p.z } } end
    return nil
end

-- stage = 'pre' (al empezar el tick, antes de poner la camara) o 'post' (despues)
function H.probeTick(now, stage)
    local okT, mt = pcall(DCS.getModelTime)
    mt = okT and tonumber(mt) or nil
    if not mt then return end
    if stage == 'pre' then
        if PB.phase == 'wait' then
            if mt < 1 then return end
            PB.t0 = PB.t0 or now
            if now - PB.t0 >= 3 then
                PB.phase = 'B'; PB.tB = now; PB.mtB = mt
                local ok, err = pcall(phaseA, false)
                if not ok then out('ERROR en la fase A: ' .. tostring(err)) end
                out('--- B: 10 s de fotogramas ---')
            end
            return
        end
        if PB.phase == 'B' then
            PB.frames = PB.frames + 1
            if PB.lastMT then
                local d = math.floor((mt - PB.lastMT) * 1000 + 0.5)
                PB.steps[d] = (PB.steps[d] or 0) + 1
            end
            if PB.frames % 10 == 0 then
                local X = E()
                if X and type(X.LoGetWorldObjects) == 'function' then
                    local t0 = ms(); pcall(X.LoGetWorldObjects); PB.wo[#PB.wo + 1] = ms() - t0
                end
            end
            if now - PB.tB >= 10 then
                local keys = {}
                for d, c in pairs(PB.steps) do keys[#keys + 1] = d end
                table.sort(keys)
                local parts = {}
                for _, d in ipairs(keys) do parts[#parts + 1] = d .. 'ms x' .. PB.steps[d] end
                local sum, mx = 0, 0
                for _, v in ipairs(PB.wo) do sum = sum + v; mx = math.max(mx, v) end
                out(string.format('fotogramas del hook: %d en %.1f s (%.1f por segundo); tiempo de simulacion: %.2f s', PB.frames,
                    now - PB.tB, PB.frames / math.max(0.001, now - PB.tB), mt - PB.mtB))
                out('pasos del tiempo de simulacion entre fotogramas del hook: ' .. table.concat(parts, ', '))
                out(string.format('LoGetWorldObjects en el hook: %d llamadas, media %.2f ms, maximo %.2f ms', #PB.wo,
                    #PB.wo > 0 and sum / #PB.wo or 0, mx))
                PB.phase = 'C'; PB.nextD = now + 50
                out('--- C: camara (espera a que la ponga el hook: vista de avion con hook_camera) ---')
            end
            PB.lastMT = mt
            return
        end
        if PB.phase == 'C' or PB.phase == 'done' then
            local c = PB.c
            local OB = H.OB
            -- al empezar el tick: que da LoGetCameraPosition comparado con la que puso el hook en el fotograma anterior
            if PB.phase == 'C' and OB and OB.lastSet and OB.setN and PB.prevSetN == OB.setN and PB.prevSet then
                local r = readCam()
                local d = dist(r, PB.prevSet)
                if d then
                    c.n = c.n + 1
                    if d < 0.001 then c.startEqPrevSet = c.startEqPrevSet + 1 end
                    if d < 0.5 then c.startEqPrevSetNear = c.startEqPrevSetNear + 1 end
                    if c.lines < 20 then c.lines = c.lines + 1
                        out(string.format('C pre  fot %d: camara al empezar - la del hook del fotograma anterior = %.4f m', c.n, d)) end
                end
            end
            PB.preCam = readCam()
            if PB.nextD and now >= PB.nextD then
                PB.nextD = now + 300
                local ok, err = pcall(phaseA, true)
                if not ok then out('ERROR en la fase D: ' .. tostring(err)) end
            end
        end
        return
    end
    -- 'post': despues de que el hook haya podido poner la camara
    if PB.phase ~= 'C' then return end
    local OB = H.OB
    local c = PB.c
    if OB and OB.setN and OB.setN ~= PB.prevSetN and OB.lastSet then
        -- se acaba de poner: lo que devuelve ahora LoGetCameraPosition
        local r = readCam()
        local d = dist(r, OB.lastSet)
        local d0 = dist(PB.preCam, OB.lastSet)
        if d then
            c.cases = c.cases + 1
            if d < 0.001 then c.afterEqSet = c.afterEqSet + 1 end
            if d0 and d0 > 0.001 then c.startChanged = c.startChanged + 1 end
            if c.lines < 40 and c.cases <= 20 then c.lines = c.lines + 1
                out(string.format('C post fot %d: recien puesta - leida = %.4f m (antes de ponerla: %.4f m)', c.cases, d, d0 or -1)) end
        end
        PB.prevSet = { p = { x = OB.lastSet.p.x, y = OB.lastSet.p.y, z = OB.lastSet.p.z } }
        PB.prevSetN = OB.setN
    else
        PB.prevSetN, PB.prevSet = nil, nil
    end
    if c.cases >= 400 then
        out(string.format('C resumen: %d fotogramas puestos por el hook. Leida justo despues de ponerla = la puesta: %d. Al empezar el ' ..
            'fotograma siguiente = la puesta en el anterior: %d exacta, %d a menos de 0,5 m (de %d).', c.cases, c.afterEqSet,
            c.startEqPrevSet, c.startEqPrevSetNear, c.n))
        PB.phase = 'done'
        out('--- sonda terminada (sigue la fase D cada 5 min) ---')
    end
end

end
