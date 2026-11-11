-- Camera6DOF: sonda de la vista de cabina (F1), v0.16.7 (cuarta sonda). Modulo del hook (lo carga Camera6DOF-hook.lua).
--
-- Para hacer una "orbita libre" en la cabina: la camara llevada con el avion y movida con los seis ejes. No cambia nada de lo
-- que hace el mod en F11. Se pone en marcha sola UNA vez por mision, cuando la camara lleva 3 s en la cabina de un avion (en una
-- vista de DCS, ni F11 ni la vista de objeto, a menos de 12 m del centro del mismo avion), y escribe Logs\Camera6DOF_Cabina.log.
-- Lo que dijeron las sondas anteriores (A-10C en tierra, un jugador):
--   - LoSetCameraPosition en la cabina no mueve la cabeza de sitio (solo la gira, con limites) y el modo transpose no cambia nada;
--   - los comandos iCommandViewCamera* no hacen nada en la cabina;
--   - los del head tracker SI: iHeadTrackerPosX / Y / Z (2147-2149) mueven la cabeza unos 0,9-1 m por unidad (con 0,7 la camara
--     salio de la cabina) y iHeadTrackerYaw / Pitch / RollNormed (2144-2146) la giran (unos 110 / 80 / 60 grados con 0,67); las
--     versiones Normed de la posicion se quedan en los limites de la cabeza (0,1-0,2 m).
--   - (los ejes del avion de la segunda sonda salian girados: se leia la PositionAsMatrix al reves. Ahora, como bm_world.lua)
-- Tercera sonda (v0.16.5/6): iHeadTrackerPosX = adelante, PosY = arriba, PosZ = lado, 1 m por unidad (hasta 20 m sin tope hacia
--   delante, arriba y al lado); YawNormed 178, PitchNormed -120, RollNormed -90 grados por unidad; con el head tracker los giros
--   son absolutos (0 = al frente, sin el cabeceo de la cabeza por defecto). Pero en O1 / O2 (PosX muy negativo con los giros a la
--   vez, todo en cada fotograma) la cabeza NO se movio de sitio (solo giro).
-- Esta (cuarta) sonda busca por que: PosX hacia atras (-2 a -20) y combinaciones (atras / adelante, con y sin giros, en distinto
-- orden, una sola vez). Al final de cada combinacion apunta donde quedo la cabeza (FINAL ...) y lo vuelve todo a 0.
-- Al terminar deja todos los comandos del head tracker en 0.
return function(H)
local P = { done = false, run = nil, A = nil, keep = 0, lastChk = -1e9, ac = nil, inv = false }
H.CP = P
local log = H.S.logger('Camera6DOF_Cabina.log', 12000)

local function X() return rawget(_G, 'Export') end
local function call(name, ...)
    local E = X()
    local f = (type(E) == 'table' and E[name]) or rawget(_G, name)
    if type(f) ~= 'function' then return nil end
    local ok, a = pcall(f, ...)
    if ok then return a end
    return nil
end
local function sub(a, b) return { x = a.x - b.x, y = a.y - b.y, z = a.z - b.z } end
local function add(a, b) return { x = a.x + b.x, y = a.y + b.y, z = a.z + b.z } end
local function sc(a, k) return { x = a.x * k, y = a.y * k, z = a.z * k } end
local function dot(a, b) return a.x * b.x + a.y * b.y + a.z * b.z end
local function cross(a, b) return { x = a.y * b.z - a.z * b.y, y = a.z * b.x - a.x * b.z, z = a.x * b.y - a.y * b.x } end
local function len(a) return math.sqrt(dot(a, a)) end
local function unit(a) local n = len(a); if n < 1e-9 or n ~= n then return nil end; return sc(a, 1 / n) end
local function vok(v) return type(v) == 'table' and type(v.x) == 'number' and type(v.y) == 'number' and type(v.z) == 'number'
    and v.x == v.x and v.y == v.y and v.z == v.z and math.abs(v.x) < 1e9 and math.abs(v.y) < 1e9 and math.abs(v.z) < 1e9 end
local function camOk(c) return type(c) == 'table' and vok(c.p) and vok(c.x) and vok(c.y) end
local function f3(v) if not vok(v) then return tostring(v) end return string.format('%.3f %.3f %.3f', v.x, v.y, v.z) end
local function ang(a, b) local d = dot(a, b) / math.max(1e-9, len(a) * len(b)); return math.deg(math.acos(math.max(-1, math.min(1, d)))) end
local function msg(text, sec) pcall(H.overlay, 'Camera6DOF sonda de cabina: ' .. text, sec or 4, true) end
local function rot(v, k, a)          -- giro de v alrededor del eje unitario k (Rodrigues)
    local c, s = math.cos(a), math.sin(a)
    return add(add(sc(v, c), sc(cross(k, v), s)), sc(k, dot(k, v) * (1 - c)))
end
local function copyCam(c) return { p = c.p, x = c.x, y = c.y, z = c.z or cross(c.x, c.y) } end

-- ejes del avion: igual que matFrame / objFrame de bm_world.lua (la PositionAsMatrix va por columnas y su tercera componente esta mal;
-- se rehace con fila 1 x fila 2). (La segunda sonda usaba m.x y m.y como ejes: por eso salian girados)
local function frameOf(o)
    if type(o) ~= 'table' or not vok(o.Position) then return nil end
    local m = o.PositionAsMatrix
    local F, U
    if type(m) == 'table' and vok(m.x) and vok(m.y) and vok(m.z) then
        local r1 = { x = m.x.x, y = m.y.x, z = m.z.x }
        local r2 = { x = m.x.y, y = m.y.y, z = m.z.y }
        if math.abs(dot(r1, r1) - 1) < 0.02 and math.abs(dot(r2, r2) - 1) < 0.02 and math.abs(dot(r1, r2)) < 0.02 then
            local r3 = cross(r1, r2)
            F = unit({ x = r1.x, y = r2.x, z = r3.x })
            local U0 = { x = r1.y, y = r2.y, z = r3.y }
            U = F and unit(sub(U0, sc(F, dot(F, U0))))
        end
    end
    if not F then
        local h, p, b = tonumber(o.Heading), tonumber(o.Pitch), tonumber(o.Bank) or 0
        if not h or not p then return nil end
        F = { x = math.cos(p) * math.cos(h), y = math.sin(p), z = math.cos(p) * math.sin(h) }
        U = unit(sub({ x = 0, y = 1, z = 0 }, sc(F, F.y)))
        if U then U = rot(U, F, b) end
    end
    if not F or not U then return nil end
    return { p = o.Position, x = F, y = U, z = cross(F, U) }
end
local function toL(fr, v) return { x = dot(v, fr.x), y = dot(v, fr.y), z = dot(v, fr.z) } end
local function toW(fr, l) return add(add(sc(fr.x, l.x), sc(fr.y, l.y)), sc(fr.z, l.z)) end
-- giro de la camara respecto al avion: guinada, cabeceo y alabeo (grados)
local function angles(fr, c)
    local F, U = toL(fr, c.x), toL(fr, c.y)
    local yaw = math.deg(math.atan2(F.z, F.x))
    local pitch = math.deg(math.asin(math.max(-1, math.min(1, F.y))))
    local R = unit(cross(F, { x = 0, y = 1, z = 0 }))
    local roll = 0
    if R then roll = math.deg(math.atan2(dot(U, R), dot(U, cross(R, F)))) end
    return yaw, pitch, roll
end

local function nearest(cam)
    local list = call('LoGetWorldObjects')
    if type(list) ~= 'table' then return nil end
    local best, bd, bid
    for id, o in pairs(list) do
        if type(o) == 'table' and type(o.Type) == 'table' and o.Type.level1 == 1 and vok(o.Position) then
            local d = len(sub(o.Position, cam.p))
            if not bd or d < bd then best, bd, bid = o, d, id end
        end
    end
    return best, bd, bid
end
local function objById(id)
    local o = call('LoGetObjectById', id)
    if type(o) == 'table' then return o end
    local list = call('LoGetWorldObjects')
    return type(list) == 'table' and list[id] or nil
end

-- comandos de DCS por nombre (Input.getEnvTable().Actions)
local function actions()
    if P.A then return P.A end
    local A = H.getActions and H.getActions()
    P.A = type(A) == 'table' and A or {}
    return P.A
end
local function aid(name) local v = actions()[name]; return type(v) == 'number' and v or nil end
local function cmd(name, v) local id = aid(name); if id then call('LoSetCommand', id, v) end; return id end

local function inventory()
    if P.inv then return end
    P.inv = true
    local A = actions()
    local names = {}
    for k, v in pairs(A) do
        local l = tostring(k):lower()
        if type(v) == 'number' and (l:find('headtracker') or l:find('transpose') or l:find('viewpit') or l:find('viewcamera')
            or (l:find('view') and l:find('abs')) or l:find('viewcenter') or l:find('cockpit')) then names[#names + 1] = tostring(k) end
    end
    table.sort(names)
    local t = {}
    for _, s in ipairs(names) do t[#t + 1] = s .. '=' .. A[s] end
    log('== 0. comandos de cabeza / camara de cabina (' .. #names .. '): ' .. table.concat(t, ' '))
end

-- F. datos en bruto
local function rawInfo(o, cam)
    local m = o.PositionAsMatrix
    log(string.format('F avion %s: Position %s; Heading %.4f Pitch %.4f Bank %.4f (rad)', tostring(o.Name), f3(o.Position),
        tonumber(o.Heading) or 0/0, tonumber(o.Pitch) or 0/0, tonumber(o.Bank) or 0/0))
    if type(m) == 'table' then log(string.format('F PositionAsMatrix x %s | y %s | z %s | p %s', f3(m.x), f3(m.y), f3(m.z), f3(m.p))) end
    local sd = call('LoGetSelfData')
    if type(sd) == 'table' then
        local sm = sd.PositionAsMatrix
        log(string.format('F LoGetSelfData %s: Heading %.4f Pitch %.4f Bank %.4f; Position %s', tostring(sd.Name), tonumber(sd.Heading) or 0/0,
            tonumber(sd.Pitch) or 0/0, tonumber(sd.Bank) or 0/0, f3(sd.Position)))
        if type(sm) == 'table' then log(string.format('F LoGetSelfData PositionAsMatrix x %s | y %s | z %s | p %s', f3(sm.x), f3(sm.y), f3(sm.z), f3(sm.p))) end
    else
        log('F LoGetSelfData: nada (espectador o no disponible)')
    end
    log(string.format('F camara: p %s | x %s | y %s | z %s', f3(cam.p), f3(cam.x), f3(cam.y), f3(cam.z)))
end

-- fases (tercera sonda). Cada fase: dur (s) y una de estas:
--   steps = { comando, { valores } }: el comando con cada valor 1 s (mandado en cada fotograma); al final de cada valor se apunta
--           donde esta la cabeza respecto a la del principio (en los ejes del avion) y su giro respecto al avion;
--   once  = { comando, valor }: se manda una sola vez al empezar (para ver si DCS lo guarda);
--   orbit = 'still' | 'arc': la camara fuera del avion con los comandos del head tracker, calculados con lo medido en las fases steps.
local HT = { 'iHeadTrackerPosX', 'iHeadTrackerPosY', 'iHeadTrackerPosZ', 'iHeadTrackerYawNormed', 'iHeadTrackerPitchNormed', 'iHeadTrackerRollNormed' }
local PH = {}
local function addPh(t) PH[#PH + 1] = t end
local function zeroAll() for _, n in ipairs(HT) do cmd(n, 0) end end

local function buildPhases()
    PH = {}
    addPh({ name = 'A base (no se toca nada)', dur = 1.5 })
    -- (tercera sonda: iHeadTrackerPosX = adelante, PosY = arriba, PosZ = lado, 1 m por unidad, hasta 20 m sin tope hacia delante,
    -- arriba y a los lados; YawNormed 178 grados por unidad, PitchNormed -120, RollNormed -90. Pero las fases O1 / O2, con PosX muy
    -- negativo y los giros a la vez, no movieron la cabeza de sitio: aqui se busca por que)
    addPh({ name = 'N iHeadTrackerPosX hacia atras = -2 / -5 / -10 / -20 / 0', dur = 5, steps = { 'iHeadTrackerPosX', { -2, -5, -10, -20, 0 } } })
    local X, Y, Z, YW, PT = 'iHeadTrackerPosX', 'iHeadTrackerPosY', 'iHeadTrackerPosZ', 'iHeadTrackerYawNormed', 'iHeadTrackerPitchNormed'
    addPh({ name = 'C1 solo PosX = -10', dur = 2, seq = { { X, -10 } } })
    addPh({ name = 'C2 PosX = 5 y PosZ = 5 (adelante y al lado)', dur = 2, seq = { { X, 5 }, { Z, 5 } } })
    addPh({ name = 'C3 PosX = -10 y PosZ = 5 (atras y al lado)', dur = 2, seq = { { X, -10 }, { Z, 5 } } })
    addPh({ name = 'C4 PosX = 5 y despues Yaw = 0,1', dur = 2, seq = { { X, 5 }, { YW, 0.1 } } })
    addPh({ name = 'C5 Yaw = 0,1 y despues PosX = 5', dur = 2, seq = { { YW, 0.1 }, { X, 5 } } })
    addPh({ name = 'C6 PosX, PosY, PosZ = 5, 2, 3 a la vez', dur = 2, seq = { { X, 5 }, { Y, 2 }, { Z, 3 } } })
    addPh({ name = 'C7 PosX, PosY, PosZ = 5, 2, 3 y Yaw, Pitch = 0,1, 0,05', dur = 2, seq = { { X, 5 }, { Y, 2 }, { Z, 3 }, { YW, 0.1 }, { PT, 0.05 } } })
    addPh({ name = 'C8 como O1: PosX, PosY, PosZ = -19,5, 1,7, 0 (sin giros)', dur = 2, seq = { { X, -19.5 }, { Y, 1.7 }, { Z, 0 } } })
    addPh({ name = 'C9 como O1 con giros (Yaw, Pitch = 0, 0)', dur = 2, seq = { { X, -19.5 }, { Y, 1.7 }, { Z, 0 }, { YW, 0 }, { PT, 0 } } })
    addPh({ name = 'C10 PosX = -19,5 mandado una sola vez', dur = 2, once = { X, -19.5 } })
    addPh({ name = 'Z vuelta (todo a 0)', dur = 1.5, zero = true })
end

-- la cabeza en los ejes del avion de este fotograma
local function headL(fr, cam) return toL(fr, sub(cam.p, fr.p)) end

-- con lo medido: desplazamiento (m, ejes del avion) por unidad de cada iHeadTrackerPos y grados por unidad de cada giro
local function solveMap()
    local M = P.map
    if not (M.iHeadTrackerPosX and M.iHeadTrackerPosY and M.iHeadTrackerPosZ) then return nil end
    local a, b, c = M.iHeadTrackerPosX, M.iHeadTrackerPosY, M.iHeadTrackerPosZ      -- columnas
    local det = dot(a, cross(b, c))
    if math.abs(det) < 1e-6 then return nil end
    -- inversa: filas = (b x c, c x a, a x b) / det
    return { r1 = sc(cross(b, c), 1 / det), r2 = sc(cross(c, a), 1 / det), r3 = sc(cross(a, b), 1 / det) }
end
local function trackerFor(fr, target, yawDeg, pitchDeg)
    local inv = P.inv3
    if not inv then return false end
    local d = sub(target, P.run.base.lp)          -- lo que hay que mover la cabeza desde su sitio
    cmd('iHeadTrackerPosX', dot(inv.r1, d)); cmd('iHeadTrackerPosY', dot(inv.r2, d)); cmd('iHeadTrackerPosZ', dot(inv.r3, d))
    local ky, kp = P.deg.iHeadTrackerYawNormed, P.deg.iHeadTrackerPitchNormed
    if ky and math.abs(ky) > 1 then cmd('iHeadTrackerYawNormed', math.max(-1, math.min(1, (yawDeg - P.run.base.yaw) / ky))) end
    if kp and math.abs(kp) > 1 then cmd('iHeadTrackerPitchNormed', math.max(-1, math.min(1, (pitchDeg - P.run.base.pitch) / kp))) end
    return true
end

local function logStep(ph, k, fr, cam)
    local n, v = ph.steps[1], ph.steps[2][k]
    local L = headL(fr, cam)
    local d = sub(L, P.run.base.lp)
    local y, p, r = angles(fr, cam)
    local b = P.run.base
    log(string.format('  %s = %g: cabeza movida adelante %.3f arriba %.3f lado %.3f m (|%.3f|); giro respecto al avion guinada %.2f cabeceo %.2f alabeo %.2f (cambio %.2f / %.2f / %.2f grados)',
        n, v, d.x, d.y, d.z, len(d), y, p, r, y - b.yaw, p - b.pitch, r - b.roll))
    if v == 1 then
        if n:find('Pos') then P.map[n] = d end
    elseif v == 0.5 and not n:find('Pos') then
        local dv = (n:find('Yaw') and (y - b.yaw)) or (n:find('Pitch') and (p - b.pitch)) or (r - b.roll)
        P.deg[n] = dv / 0.5
    end
end

local function endPhase(ph, fr, cam)
    if not ph then return end
    if ph.steps then
        if fr and cam and ph.k then logStep(ph, ph.k, fr, cam) end
        cmd(ph.steps[1], 0)
    end
    if ph.orbit or ph.zero or ph.seq or ph.once then
        if fr and cam then local L = headL(fr, cam); local y, p, r = angles(fr, cam)
            log(string.format('  FINAL %s: cabeza en el avion adelante %.3f arriba %.3f lado %.3f m; guinada %.2f cabeceo %.2f alabeo %.2f', ph.name, L.x, L.y, L.z, y, p, r)) end
        zeroAll()
    end
end

local function finish(why, ok)
    endPhase(P.run and PH[P.run.i])
    zeroAll()
    local M = P.map or {}
    for _, n in ipairs({ 'iHeadTrackerPosX', 'iHeadTrackerPosY', 'iHeadTrackerPosZ' }) do
        if M[n] then log(string.format('MAPA %s = 1 -> adelante %.3f arriba %.3f lado %.3f m', n, M[n].x, M[n].y, M[n].z)) end
    end
    for n, k in pairs(P.deg or {}) do log(string.format('MAPA %s: %.1f grados por unidad (medido con 0,5)', n, k)) end
    log((ok and '== sonda terminada' or '== sonda parada') .. ' (' .. tostring(why) .. ')')
    msg(ok and 'terminada. Manda Logs\\Camera6DOF_Cabina.log' or ('parada (' .. tostring(why) .. ')'), 8)
    if ok then P.done = true end
    P.run = nil
end

local function startProbe(now, o, id, cam, d)
    inventory()
    buildPhases()
    P.map, P.deg, P.inv3 = {}, {}, nil
    local fr = frameOf(o)
    local L = headL(fr, cam)
    local y, p, r = angles(fr, cam)
    log(string.format('== sonda de cabina 4 (v%s): avion %s (%s, id %s) a %.2f m; multijugador %s; FOV %s',
        tostring(H.S.VERSION), tostring(o.Name), tostring(o.UnitName), tostring(id), d,
        tostring(type(DCS) == 'table' and DCS.isMultiplayer and select(2, pcall(DCS.isMultiplayer))),
        tostring(type(DCS) == 'table' and DCS.getCurrentFOV and select(2, pcall(DCS.getCurrentFOV)))))
    rawInfo(o, cam)
    log(string.format('   ejes del avion: adelante %s | arriba %s | lado %s', f3(fr.x), f3(fr.y), f3(fr.z)))
    log(string.format('   cabeza en el avion: adelante %.3f arriba %.3f lado %.3f m; guinada %.2f cabeceo %.2f alabeo %.2f grados', L.x, L.y, L.z, y, p, r))
    P.run = { i = 0, t = now, id = id, lastLog = -1e9, base = { lp = L, yaw = y, pitch = p, roll = r } }
end

local function nextPhase(now, fr, cam)
    local R = P.run
    endPhase(PH[R.i], fr, cam)
    R.i = R.i + 1
    local ph = PH[R.i]
    if not ph then finish('todas las fases', true); return end
    R.t, R.lastLog = now, -1e9
    ph.k = nil
    log('== fase ' .. ph.name .. string.format(' (%d de %d)', R.i, #PH))
    msg(string.format('fase %d/%d: %s', R.i, #PH, ph.name), ph.dur + 0.5)
    if ph.once then cmd(ph.once[1], ph.once[2]) end
    if ph.orbit and not P.inv3 then
        P.inv3 = solveMap()
        if not P.inv3 then log('  no se puede: falta lo medido de iHeadTrackerPosX / Y / Z (o no mueven la cabeza)') end
    end
end

local function runFrame(now)
    local R = P.run
    if H.viewKind and H.viewKind() ~= 'none' then finish('se ha salido a F11 o a la vista de objeto'); return end
    local o = objById(R.id)
    local fr = frameOf(o)
    if not fr then finish('el avion ya no esta'); return end
    local cam = call('LoGetCameraPosition')
    if not camOk(cam) then finish('no se puede leer la camara'); return end
    if R.i == 0 then nextPhase(now, fr, cam); if not P.run then return end end
    local ph = PH[R.i]
    if now - R.t >= ph.dur then nextPhase(now, fr, cam); if not P.run then return end; ph = PH[R.i] end
    local t = now - R.t
    if ph.steps then
        local k = math.min(#ph.steps[2], math.floor(t) + 1)
        if ph.k and k ~= ph.k then logStep(ph, ph.k, fr, cam) end
        ph.k = k
        cmd(ph.steps[1], ph.steps[2][k])
    elseif ph.seq then
        for _, c in ipairs(ph.seq) do cmd(c[1], c[2]) end
    elseif ph.orbit == 'still' then
        trackerFor(fr, { x = -15, y = 3, z = 0 }, 0, 0)
    elseif ph.orbit == 'arc' then
        local th = math.rad(130 + 100 * t / ph.dur)          -- de 130 a 230 grados: por detras, de un lado al otro
        local tgt = { x = 15 * math.cos(th), y = 3, z = 15 * math.sin(th) }
        local dir = unit(sub({ x = 0, y = 0, z = 0 }, tgt))
        trackerFor(fr, tgt, math.deg(math.atan2(dir.z, dir.x)), math.deg(math.asin(dir.y)))
    end
    if now - R.lastLog >= 0.5 and (ph.orbit or ph.once or ph.seq or not ph.steps) then
        R.lastLog = now
        local L = headL(fr, cam)
        local y, p, r = angles(fr, cam)
        log(string.format('  t=%.2f cabeza en el avion: adelante %.3f arriba %.3f lado %.3f m; guinada %.2f cabeceo %.2f alabeo %.2f', t, L.x, L.y, L.z, y, p, r))
    end
end

-- deteccion: en una vista de DCS (ni F11 ni la vista de objeto), a menos de 12 m del centro del mismo avion durante 3 s. (No se mira
-- si la cabeza esta quieta respecto al avion: en multijugador LoGetCameraPosition es la del comienzo del fotograma y va atrasada)
local function detect(now)
    if now - P.lastChk < 0.2 then return end
    P.lastChk = now
    if H.viewKind and H.viewKind() ~= 'none' then P.keep, P.ac = 0, nil; return end
    local cam = call('LoGetCameraPosition')
    if not camOk(cam) then return end
    local o, d, id = nearest(cam)
    if not o or d > 12 or not frameOf(o) then P.keep, P.ac = 0, nil; return end
    if P.ac == id then
        P.keep = P.keep + 1
        if P.keep >= 15 then P.keep = 0; startProbe(now, o, id, cam, d) end
    else
        P.keep, P.ac = 0, id
    end
end

function H.cockpitProbe()
    if P.done then return end
    local now = DCS.getRealTime()
    if P.run then runFrame(now) else detect(now) end
end
function H.cockpitProbeReset()
    if P.run then finish('fin de la mision') end
    P.done, P.keep, P.ac, P.run = false, 0, nil, nil
end
function H.cockpitProbeStop()
    if P.run then finish('fin de la mision') end
end

end
