-- Camera6DOF: sonda de la vista de cabina (F1), v0.16.3. Modulo del hook (lo carga Camera6DOF-hook.lua con hookModule).
--
-- Para saber si se puede hacer una "orbita libre" en la cabina: la camara llevada con el avion y movida con los seis ejes.
-- No cambia nada de lo que hace el mod. Se pone en marcha sola UNA vez por mision, cuando la camara lleva 3 s en la cabina
-- de un avion (en una vista de DCS, ni F11 ni la vista de objeto, a menos de 12 m del centro del mismo avion), y escribe Logs\Camera6DOF_Cabina.log:
--   0. lo que hay: capa de entrada, funciones DCS.*, comandos de DCS (Actions) de vista, cabeza, camara y zoom con su numero.
--   A. 2 s sin tocar nada: donde esta la cabeza respecto al avion (la base).
--   B. LoSetCameraPosition en cada fotograma, despues del motor y antes de que DCS dibuje (4 s cada una):
--      B1 la cabeza 1 m a la derecha, B2 girada 30 grados a la izquierda, B3 20 m detras del avion mirando hacia delante.
--      En un jugador LoGetCameraPosition devuelve lo puesto, asi que solo se ve en pantalla: el texto dice que fase es.
--   C. los ejes absolutos de vista de DCS (los comandos con Abs en el nombre): cada uno 3 s de -0,7 a 0,7 con LoSetCommand,
--      midiendo cuanto se mueve y gira la cabeza respecto al avion. Al terminar cada uno se deja en 0 (centro).
--   D. el campo de vision: DCS.setCurrentFOV al 60 % durante 2 s, se lee y se deja como estaba.
-- Si se vuelve a F11 o el avion desaparece, se para (y lo intenta otra vez la proxima vez que se este 3 s en la cabina).
return function(H)
local P = { done = false, run = nil, cand = nil, t0 = nil, keep = 0, lastChk = -1e9, ac = nil, baseInfo = false }
H.CP = P
local log = H.S.logger('Camera6DOF_Cabina.log', 8000)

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
local function f3(v) return string.format('%.3f %.3f %.3f', v.x, v.y, v.z) end
local function msg(text, sec) pcall(H.overlay, 'Camera6DOF sonda de cabina: ' .. text, sec or 4, true) end

-- ejes del avion (como objFrame de bm_world.lua: las dos primeras filas de PositionAsMatrix; la tercera = fila 1 x fila 2)
local function frameOf(o)
    if type(o) ~= 'table' or not vok(o.Position) then return nil end
    local m = o.PositionAsMatrix
    local F, U
    if type(m) == 'table' and vok(m.x) and vok(m.y) then F, U = unit(m.x), unit(m.y) end
    if not F then
        local h, p = tonumber(o.Heading), tonumber(o.Pitch)
        if not h or not p then return nil end
        F = { x = math.cos(p) * math.cos(h), y = math.sin(p), z = math.cos(p) * math.sin(h) }
        U = unit(sub({ x = 0, y = 1, z = 0 }, sc(F, F.y)))
    end
    if not F or not U then return nil end
    return { p = o.Position, x = F, y = U, z = cross(F, U) }
end
local function toL(fr, v) return { x = dot(v, fr.x), y = dot(v, fr.y), z = dot(v, fr.z) } end
local function toW(fr, l) return add(add(sc(fr.x, l.x), sc(fr.y, l.y)), sc(fr.z, l.z)) end
-- pose de la camara respecto al avion: posicion (m) y guinada / cabeceo / alabeo (grados)
local function rel(fr, c)
    local p = toL(fr, sub(c.p, fr.p))
    local F, U = toL(fr, c.x), toL(fr, c.y)
    local yaw = math.deg(math.atan2(F.z, F.x))
    local pitch = math.deg(math.asin(math.max(-1, math.min(1, F.y))))
    local R = unit(cross(F, { x = 0, y = 1, z = 0 }))
    local roll = 0
    if R then local Uq = cross(R, F); roll = math.deg(math.atan2(dot(U, R), dot(U, Uq))) end
    return { p = p, F = F, U = U, yaw = yaw, pitch = pitch, roll = roll }
end
local function adiff(a, b) local d = (a - b) % 360; if d > 180 then d = d - 360 end; return d end

-- el avion mas cercano a la camara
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

-- 0. lo que hay (una vez por sesion de DCS: no cambia entre misiones)
local function inventory()
    if P.baseInfo then return end
    P.baseInfo = true
    log('== 0. inventario (v' .. tostring(H.S.VERSION) .. ')')
    local t = {}
    if type(DCS) == 'table' then for k, v in pairs(DCS) do if type(v) == 'function' then t[#t + 1] = k end end end
    table.sort(t); log('DCS.*: ' .. table.concat(t, ' '))
    local A = H.getActions and H.getActions()
    local n = 0
    P.cand = {}
    if type(A) == 'table' then
        local names = {}
        for k, v in pairs(A) do
            local s = tostring(k)
            local l = s:lower()
            if type(v) == 'number' and (l:find('view') or l:find('head') or l:find('camera') or l:find('zoom') or l:find('fov') or l:find('trackir') or l:find('cockpit')) then
                names[#names + 1] = s
            end
        end
        table.sort(names)
        for _, s in ipairs(names) do
            n = n + 1
            log(string.format('accion %s = %d', s, A[s]))
            local l = s:lower()
            if l:find('abs') and (l:find('view') or l:find('camera') or l:find('head') or l:find('shift') or l:find('trans')) and #P.cand < 14 then
                P.cand[#P.cand + 1] = { name = s, id = A[s] }
            end
        end
    else
        log('Actions no disponible: ' .. tostring(select(2, H.getActions and H.getActions())))
    end
    log(string.format('%d acciones de vista / cabeza / camara / zoom; %d ejes absolutos para la fase C', n, #P.cand))
end

local PH = {}             -- fases: { name, dur, start(), frame(t, fr, cam) }
local function setCam(c) if camOk(c) then call('LoSetCameraPosition', c); P.sets = (P.sets or 0) + 1 end end
-- la cabeza en la pose base movida o girada respecto al avion de este fotograma
local function basePose(fr, dl, yawDeg)
    local b = P.base
    local F, U = b.F, b.U
    if yawDeg then
        local a = math.rad(yawDeg)
        local function ry(v) return { x = v.x * math.cos(a) - v.z * math.sin(a), y = v.y, z = v.x * math.sin(a) + v.z * math.cos(a) } end
        F, U = ry(F), ry(U)
    end
    local Fw, Uw = toW(fr, F), toW(fr, U)
    return { p = add(fr.p, toW(fr, add(b.p, dl or { x = 0, y = 0, z = 0 }))), x = Fw, y = Uw, z = cross(Fw, Uw) }
end

local function buildPhases()
    PH = {}
    PH[#PH + 1] = { name = 'A base (no se toca nada)', dur = 2 }
    PH[#PH + 1] = { name = 'B1 LoSetCameraPosition: cabeza 1 m a la derecha', dur = 4, set = function(fr) return basePose(fr, { x = 0, y = 0, z = 1 }) end }
    PH[#PH + 1] = { name = 'B2 LoSetCameraPosition: cabeza girada 30 grados a la izquierda', dur = 4, set = function(fr) return basePose(fr, nil, -30) end }
    PH[#PH + 1] = { name = 'B3 LoSetCameraPosition: 20 m detras del avion (orbita libre?)', dur = 4, set = function(fr)
        local p = add(fr.p, add(sc(fr.x, -20), sc(fr.y, 3)))
        return { p = p, x = fr.x, y = fr.y, z = fr.z } end }
    PH[#PH + 1] = { name = 'A2 base otra vez (DCS vuelve a poner la cabeza?)', dur = 2 }
    for i, c in ipairs(P.cand or {}) do
        PH[#PH + 1] = { name = string.format('C%d eje %s (%d) de -0,7 a 0,7', i, c.name, c.id), dur = 3, axis = c }
    end
    PH[#PH + 1] = { name = 'D campo de vision al 60 %', dur = 2, fov = true }
end

local function stopAxis(ph) if ph and ph.axis then call('LoSetCommand', ph.axis.id, 0) end end
local function restoreFov() if P.fov0 and type(DCS) == 'table' and DCS.setCurrentFOV then pcall(DCS.setCurrentFOV, P.fov0); P.fov0 = nil end end

local function summary(ph)
    local s = ph.st
    if not s or s.n == 0 then log('  (sin medidas)'); return end
    log(string.format('  RESUMEN %s: %d fotogramas; cabeza respecto a la base: posicion max %.3f m (x %.3f y %.3f z %.3f), guinada %.2f, cabeceo %.2f, alabeo %.2f grados',
        ph.name, s.n, s.dp, s.dx, s.dy, s.dz, s.dyaw, s.dpitch, s.droll))
    if ph.set then
        log(string.format('  lectura al empezar el fotograma = lo puesto en el anterior: %d de %d (dif. max %.3f m); justo despues de ponerla = lo puesto: %d de %d',
            s.keptN, s.n, s.keptMax, s.afterN, s.n))
    end
    if ph.fov then log(string.format('  FOV antes %s, pedido %s, leido %s', tostring(s.fov0), tostring(s.fovW), tostring(s.fovR))) end
end

local function finish(why, ok)
    local ph = P.run and PH[P.run.i]
    stopAxis(ph); restoreFov()
    if ph then summary(ph) end
    log((ok and '== sonda terminada' or '== sonda parada') .. ' (' .. tostring(why) .. ')')
    msg(ok and 'terminada. Manda Logs\\Camera6DOF_Cabina.log' or ('parada (' .. tostring(why) .. ')'), 8)
    if ok then P.done = true end
    P.run = nil
end

local function startProbe(now, o, id, cam, d)
    inventory()
    buildPhases()
    local fr = frameOf(o)
    local r = rel(fr, cam)
    log(string.format('== sonda de cabina: avion %s (%s, id %s) a %.2f m; capa de entrada %s; vista del mod %s; multijugador %s',
        tostring(o.Name), tostring(o.UnitName), tostring(id), d, tostring(H.curLayer), tostring(H.viewKind and H.viewKind()),
        tostring(type(DCS) == 'table' and DCS.isMultiplayer and select(2, pcall(DCS.isMultiplayer)))))
    log(string.format('   cabeza respecto al avion: %s m, guinada %.2f cabeceo %.2f alabeo %.2f; FOV %s', f3(r.p), r.yaw, r.pitch, r.roll,
        tostring(type(DCS) == 'table' and DCS.getCurrentFOV and select(2, pcall(DCS.getCurrentFOV)))))
    P.run = { i = 0, t = now, id = id, lastLog = -1e9 }
    P.base = { p = r.p, F = r.F, U = r.U, yaw = r.yaw, pitch = r.pitch, roll = r.roll }
end

local function nextPhase(now)
    local R = P.run
    local old = PH[R.i]
    if old then stopAxis(old); if old.fov then restoreFov() end; summary(old) end
    R.i = R.i + 1
    local ph = PH[R.i]
    if not ph then finish('todas las fases', true); return end
    R.t, R.prevSet, R.lastLog = now, nil, -1e9
    ph.st = { n = 0, dp = 0, dx = 0, dy = 0, dz = 0, dyaw = 0, dpitch = 0, droll = 0, keptN = 0, keptMax = 0, afterN = 0 }
    log('== fase ' .. ph.name .. string.format(' (%d de %d)', R.i, #PH))
    msg(string.format('fase %d/%d: %s', R.i, #PH, ph.name), ph.dur + 0.5)
    if ph.fov and type(DCS) == 'table' and DCS.getCurrentFOV and DCS.setCurrentFOV then
        local ok, f = pcall(DCS.getCurrentFOV)
        if ok and tonumber(f) then P.fov0 = tonumber(f); ph.st.fov0 = P.fov0; ph.st.fovW = P.fov0 * 0.6; pcall(DCS.setCurrentFOV, ph.st.fovW) end
    end
end

local function measure(ph, fr, cam, now)
    local R, s = P.run, ph.st
    local r = rel(fr, cam)
    local d = sub(r.p, P.base.p)
    s.n = s.n + 1
    s.dp = math.max(s.dp, len(d))
    s.dx, s.dy, s.dz = math.max(s.dx, math.abs(d.x)), math.max(s.dy, math.abs(d.y)), math.max(s.dz, math.abs(d.z))
    s.dyaw = math.max(s.dyaw, math.abs(adiff(r.yaw, P.base.yaw)))
    s.dpitch = math.max(s.dpitch, math.abs(r.pitch - P.base.pitch))
    s.droll = math.max(s.droll, math.abs(adiff(r.roll, P.base.roll)))
    if R.prevSet then
        local e = len(sub(cam.p, R.prevSet.p))
        if e < 0.01 then s.keptN = s.keptN + 1 end
        s.keptMax = math.max(s.keptMax, e)
    end
    if now - R.lastLog >= 0.25 then
        R.lastLog = now
        log(string.format('  t=%.2f cabeza %s m  guinada %.2f cabeceo %.2f alabeo %.2f%s', now - R.t, f3(r.p), r.yaw, r.pitch, r.roll,
            ph.axis and string.format('  valor %.2f', R.val or 0) or ''))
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
    if R.i == 0 then nextPhase(now) end
    local ph = PH[R.i]
    if not ph then return end
    if now - R.t >= ph.dur then nextPhase(now); ph = PH[R.i]; if not ph or not P.run then return end end
    measure(ph, fr, cam, now)
    local t = now - R.t
    if ph.set then
        local c = ph.set(fr)
        setCam(c)
        R.prevSet = c
        local back = call('LoGetCameraPosition')
        if camOk(back) and len(sub(back.p, c.p)) < 0.01 then ph.st.afterN = ph.st.afterN + 1 end
    elseif ph.axis then
        R.val = 0.7 * math.sin(2 * math.pi * t / ph.dur)
        call('LoSetCommand', ph.axis.id, R.val)
    elseif ph.fov and not ph.st.fovR and t > 1 and type(DCS) == 'table' and DCS.getCurrentFOV then
        local ok, f = pcall(DCS.getCurrentFOV); ph.st.fovR = ok and f or ('error ' .. tostring(f))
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
