-- Camera6DOF: sonda de la vista de cabina (F1), v0.16.4 (segunda sonda). Modulo del hook (lo carga Camera6DOF-hook.lua).
--
-- Para saber como hacer una "orbita libre" en la cabina: la camara llevada con el avion y movida con los seis ejes.
-- No cambia nada de lo que hace el mod en F11. Se pone en marcha sola UNA vez por mision, cuando la camara lleva 3 s en la
-- cabina de un avion (en una vista de DCS, ni F11 ni la vista de objeto, a menos de 12 m del centro del mismo avion), y
-- escribe Logs\Camera6DOF_Cabina.log. Lo que dijo la primera sonda (v0.16.3, A-10C en tierra, un jugador):
--   - LoSetCameraPosition en la cabina SI cambia la cabeza y DCS la deja donde se puso (no la vuelve a poner), pero la
--     posicion se queda a unos 0,25 m (limites de la cabeza) y el giro no salio como se pidio. Justo despues de ponerla,
--     LoGetCameraPosition ya devuelve lo que DCS ha hecho con ella: se puede medir en el mismo fotograma.
--   - los ejes absolutos de vista (iCommandView*Abs) mueven la cabeza dentro de sus limites (unos 0,1-0,2 m, giros amplios).
--   - los ejes del avion salian girados (cabeza a 3,5 m a un lado): se apuntan los datos en bruto para revisarlo.
-- Esta sonda prueba, cada cosa unos segundos y volviendo a la cabeza del principio:
--   F. los datos en bruto del avion (PositionAsMatrix, Heading/Pitch/Bank, LoGetSelfData) y de la camara.
--   B. LoSetCameraPosition con un solo cambio cada vez: 0,2 m adelante, 0,2 m arriba, 0,2 m a la derecha, 20 grados de guinada,
--      20 de cabeceo, 20 de alabeo y 20 m detras del avion; con y sin el modo "transpose" de la camara de cabina
--      (iCommandViewTransposeModeOn / Off).
--   H. los comandos del head tracker (iHeadTracker*: posicion y giro) y los de la camara (iCommandViewCamera Px/Py/Pz/Yaw/
--      Pitch/Roll), de -0,7 a 0,7; y los botones de mover la camara de cabina (iCommandViewPitCameraMove*) con y sin transpose.
-- Al terminar: transpose apagado, iCommandViewCenter y la cabeza donde estaba.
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

-- ejes del avion (como objFrame de bm_world.lua)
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

-- fases. Tipos: set = LoSetCameraPosition cada fotograma con la pose que devuelve f(base en el avion de este fotograma, fr); ax = comando analogico de -0,7 a 0,7;
-- key = comando pulsado al empezar (y 'stop' al terminar). pre / post = comandos sueltos al empezar / terminar la fase
local PH = {}
local function addPh(t) PH[#PH + 1] = t end
local function moved(dl) return function(b, fr) local c = copyCam(b); c.p = add(b.p, toW(fr, dl)); return c end end
local function turned(axisName, deg) return function(b, fr)
    local k = (axisName == 'yaw' and fr.y) or (axisName == 'pitch' and fr.z) or b.x
    local a = math.rad(deg)
    local x, y = rot(b.x, k, a), rot(b.y, k, a)
    return { p = b.p, x = x, y = y, z = rot(b.z, k, a) } end end
-- (la z de la camara con la misma mano que la que da DCS, como hace el mod: CH.hand en chase.lua)
local function behind(b, fr) return { p = add(fr.p, add(sc(fr.x, -20), sc(fr.y, 3))), x = fr.x, y = fr.y, z = sc(fr.z, dot(b.z, cross(b.x, b.y)) >= 0 and 1 or -1) } end

local function buildPhases()
    PH = {}
    addPh({ name = 'A base (no se toca nada)', dur = 2 })
    addPh({ name = 'B1 Set: 0,2 m adelante', dur = 2.5, set = moved({ x = 0.2, y = 0, z = 0 }) })
    addPh({ name = 'B2 Set: 0,2 m arriba', dur = 2.5, set = moved({ x = 0, y = 0.2, z = 0 }) })
    addPh({ name = 'B3 Set: 0,2 m a la derecha', dur = 2.5, set = moved({ x = 0, y = 0, z = 0.2 }) })
    addPh({ name = 'B4 Set: guinada 20 grados', dur = 2.5, set = turned('yaw', 20) })
    addPh({ name = 'B5 Set: cabeceo 20 grados', dur = 2.5, set = turned('pitch', 20) })
    addPh({ name = 'B6 Set: alabeo 20 grados', dur = 2.5, set = turned('roll', 20) })
    addPh({ name = 'B7 Set: 20 m detras del avion', dur = 3, set = behind })
    addPh({ name = 'B8 Set: 20 m detras CON TRANSPOSE', dur = 3, set = behind, pre = { 'iCommandViewTransposeModeOn', 1 }, post = { 'iCommandViewTransposeModeOff', 1 } })
    addPh({ name = 'B9 Set: 2 m adelante CON TRANSPOSE', dur = 3, set = moved({ x = 2, y = 0, z = 0 }), pre = { 'iCommandViewTransposeModeOn', 1 }, post = { 'iCommandViewTransposeModeOff', 1 } })
    for _, n in ipairs({ 'iHeadTrackerPosX', 'iHeadTrackerPosY', 'iHeadTrackerPosZ', 'iHeadTrackerPosXNormed', 'iHeadTrackerPosYNormed',
        'iHeadTrackerPosZNormed', 'iHeadTrackerYawNormed', 'iHeadTrackerPitchNormed', 'iHeadTrackerRollNormed',
        'iCommandViewCameraPx', 'iCommandViewCameraPy', 'iCommandViewCameraPz', 'iCommandViewCameraYaw', 'iCommandViewCameraPitch',
        'iCommandViewCameraRoll' }) do
        if aid(n) then addPh({ name = 'H eje ' .. n .. ' (' .. aid(n) .. ')', dur = 2.5, ax = n }) end
    end
    addPh({ name = 'H eje iHeadTrackerPosZNormed CON TRANSPOSE', dur = 2.5, ax = 'iHeadTrackerPosZNormed', pre = { 'iCommandViewTransposeModeOn', 1 }, post = { 'iCommandViewTransposeModeOff', 1 } })
    addPh({ name = 'K boton iCommandViewPitCameraMoveBack 2 s', dur = 2.5, key = 'iCommandViewPitCameraMoveBack', stop = 'iCommandViewPitCameraMoveStop', after = 'iCommandViewPitCameraMoveCenter' })
    addPh({ name = 'K boton iCommandViewPitCameraMoveBack 2 s CON TRANSPOSE', dur = 2.5, key = 'iCommandViewPitCameraMoveBack', stop = 'iCommandViewPitCameraMoveStop', after = 'iCommandViewPitCameraMoveCenter', pre = { 'iCommandViewTransposeModeOn', 1 }, post = { 'iCommandViewTransposeModeOff', 1 } })
    addPh({ name = 'Z vuelta: iCommandViewCenter', dur = 1.5, pre = { 'iCommandViewCenter', 1 } })
end

local function restoreBase()
    local R = P.run
    if not R or not R.base then return end
    local o = objById(R.id); local fr = o and frameOf(o)
    if fr then call('LoSetCameraPosition', { p = add(fr.p, toW(fr, R.base.lp)), x = toW(fr, R.base.lx), y = toW(fr, R.base.ly), z = toW(fr, R.base.lz) }) end
end
local function endPhase(ph)
    if not ph then return end
    if ph.ax then cmd(ph.ax, 0) end
    if ph.key and ph.stop then cmd(ph.stop, 1) end
    if ph.after then cmd(ph.after, 1) end
    if ph.post then cmd(ph.post[1], ph.post[2]) end
    local s = ph.st
    if s and s.n > 0 then
        log(string.format('  RESUMEN %s: %d fotogramas; cabeza respecto a la base (en el avion): max %.3f m (adelante %.3f arriba %.3f derecha %.3f), giro max %.2f grados (morro), %.2f (arriba)',
            ph.name, s.n, s.dp, s.dx, s.dy, s.dz, s.da, s.du))
        if ph.set then
            log(string.format('  pedido frente a lo que hizo DCS (leido justo despues de ponerla): error max %.3f m y %.2f grados; al final: %.3f m y %.2f grados',
                s.ep, s.ea, s.lep or -1, s.lea or -1))
        end
    else
        log('  (sin medidas)')
    end
end

local function finish(why, ok)
    local ph = P.run and PH[P.run.i]
    endPhase(ph)
    cmd('iCommandViewTransposeModeOff', 1)
    restoreBase()
    log((ok and '== sonda terminada' or '== sonda parada') .. ' (' .. tostring(why) .. ')')
    msg(ok and 'terminada. Manda Logs\\Camera6DOF_Cabina.log' or ('parada (' .. tostring(why) .. ')'), 8)
    if ok then P.done = true end
    P.run = nil
end

local function startProbe(now, o, id, cam, d)
    inventory()
    buildPhases()
    log(string.format('== sonda de cabina 2 (v%s): avion %s (%s, id %s) a %.2f m; capa de entrada %s; multijugador %s; FOV %s',
        tostring(H.S.VERSION), tostring(o.Name), tostring(o.UnitName), tostring(id), d, tostring(H.curLayer),
        tostring(type(DCS) == 'table' and DCS.isMultiplayer and select(2, pcall(DCS.isMultiplayer))),
        tostring(type(DCS) == 'table' and DCS.getCurrentFOV and select(2, pcall(DCS.getCurrentFOV)))))
    rawInfo(o, cam)
    local fr = frameOf(o)
    P.run = { i = 0, t = now, id = id, lastLog = -1e9,
              base = { w = copyCam(cam), lp = toL(fr, sub(cam.p, fr.p)), lx = toL(fr, cam.x), ly = toL(fr, cam.y), lz = toL(fr, copyCam(cam).z) } }
end

local function nextPhase(now)
    local R = P.run
    endPhase(PH[R.i])
    if R.i > 0 then restoreBase() end
    R.i = R.i + 1
    local ph = PH[R.i]
    if not ph then finish('todas las fases', true); return end
    R.t, R.lastLog = now, -1e9
    ph.st = { n = 0, dp = 0, dx = 0, dy = 0, dz = 0, da = 0, du = 0, ep = 0, ea = 0 }
    log('== fase ' .. ph.name .. string.format(' (%d de %d)', R.i, #PH))
    msg(string.format('fase %d/%d: %s', R.i, #PH, ph.name), ph.dur + 0.5)
    if ph.pre then cmd(ph.pre[1], ph.pre[2]) end
    if ph.key then cmd(ph.key, 1) end
end

-- la base en el avion de este fotograma (la cabeza del principio, que va con el avion)
local function baseNow(fr)
    local b = P.run.base
    return { p = add(fr.p, toW(fr, b.lp)), x = toW(fr, b.lx), y = toW(fr, b.ly), z = toW(fr, b.lz) }
end

local function measure(ph, fr, cam, now, tag)
    local R, s = P.run, ph.st
    local bw = baseNow(fr)
    local d = toL(fr, sub(cam.p, bw.p))
    s.n = s.n + 1
    s.dp = math.max(s.dp, len(d))
    s.dx, s.dy, s.dz = math.max(s.dx, math.abs(d.x)), math.max(s.dy, math.abs(d.y)), math.max(s.dz, math.abs(d.z))
    s.da, s.du = math.max(s.da, ang(cam.x, bw.x)), math.max(s.du, ang(cam.y, bw.y))
    if now - R.lastLog >= 0.25 then
        R.lastLog = now
        log(string.format('  t=%.2f%s desde la base: adelante %.3f arriba %.3f derecha %.3f m; morro %.2f grados, arriba %.2f grados%s',
            now - R.t, tag or '', d.x, d.y, d.z, ang(cam.x, bw.x), ang(cam.y, bw.y), ph.ax and string.format('  valor %.2f', R.val or 0) or ''))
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
    if R.i == 0 then nextPhase(now); if not P.run then return end end
    local ph = PH[R.i]
    if now - R.t >= ph.dur then nextPhase(now); if not P.run then return end; ph = PH[R.i]; cam = call('LoGetCameraPosition') or cam end
    local t = now - R.t
    if ph.set then
        local c = ph.set(baseNow(fr), fr)
        if camOk(c) then
            call('LoSetCameraPosition', c)
            local back = call('LoGetCameraPosition')
            if camOk(back) then
                local e, ea = len(sub(back.p, c.p)), ang(back.x, c.x)
                ph.st.ep, ph.st.ea = math.max(ph.st.ep, e), math.max(ph.st.ea, ea)
                ph.st.lep, ph.st.lea = e, ea
                measure(ph, fr, back, now, ' (despues de ponerla)')
                return
            end
        end
    elseif ph.ax then
        R.val = 0.7 * math.sin(2 * math.pi * t / ph.dur)
        cmd(ph.ax, R.val)
    end
    measure(ph, fr, cam, now)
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
