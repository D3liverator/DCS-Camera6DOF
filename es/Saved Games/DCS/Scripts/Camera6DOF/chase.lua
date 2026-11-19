-- Camera6DOF - chase.lua   (motor del mod)
-- Hecho por Deliverator. Se puede redistribuir citando la autoria; no se permite su uso comercial sin contacto previo con el autor.
-- Vista de avion propia (paso 2 de dev/PLAN.md): dentro de la camara libre (F11), la camara sigue a una aeronave leyendo su
-- posicion (LoGetObjectById), sin usar F2 ni Ctrl der.+F2. Se coloca a chase.distance metros, chase.elevation grados por encima y
-- chase.azimuth grados alrededor del avion (180 = detras), en sus ejes de rumbo (frame 'heading'), en los ejes del mundo ('world')
-- o en los del avion con su alabeo ('attitude'), con un retraso suave (chase.lag) y mirandolo siempre. Con los ejes: giro =
-- orbitar, cabeceo = subir / bajar el angulo, adelante = acercarse / alejarse.
-- Se enciende y se apaga con los botones (control.lua: vista F2 / onboard / F11, 'chase'); 'next' / 'prev' pasan al grupo
-- siguiente / anterior (orden natural de los nombres) y 'leader' al lider del grupo (CH.command). Al empezar y al cambiar de avion, la camara
-- viaja suave (duracion de view_transition). Un marcador, un salto de grupo o salir de F11 la apagan.
return function(C)
local vec = C.vec
local dot, scale, sub, add3, unit = vec.dot, vec.scale, vec.sub, vec.add3, vec.unit
local CH = { on = false, id = nil, group = nil, unit = nil, az = 0, el = 0, dist = 0, off = nil, blend = nil,
             lastT = nil, cur = { fwd = 0, pan = 0, tilt = 0, right = 0, up = 0, roll = 0 }, hand = 1, logs = 0,
             mode = 'chase', reqMode = nil, bmIdx = {}, orbit = false, grp = nil }
-- v0.9.4: dos modos. 'chase' (boton F2): persecucion, orbitando con los ejes; los marcadores son los de F11. 'onboard' (boton de la
-- vista de objeto, Ctrl der.+F2): "camaras GoPro" fijas en el avion en sus marcadores (CameraObject\<tipo>.lua), que los ejes mueven
-- en los ejes del avion; marcador siguiente / anterior cambian de camara; al volver a un avion, la ultima que se uso en el.
-- v0.11.5: orbita de grupo (CH.orbit, en persecucion): la camara orbita alrededor del centro del grupo del avion seguido, con la
-- distancia para que quepa, en los ejes de rumbo del avion seguido. El grupo es el mismo que el del seguimiento y el salto de grupo:
-- los aviones a menos de track.radius unos de otros (en cadena), sean o no del mismo grupo del editor (en multijugador cada piloto
-- es un grupo).
-- v0.14.0: orbita libre ('ofree', boton Orbita libre): la camara va con el avion (o con el centro del grupo, con la orbita de grupo)
-- pero se mueve con los seis ejes como en la camara libre: cada fotograma se le suma lo que se ha movido el punto de referencia y
-- despues freecam.lua la mueve con los ejes (velocidades, nivelado, seguimiento, camara en mano, todo igual que en F11). Se gira
-- libremente: no mira al avion. Al tomarla desde lejos viaja como la orbita y, al llegar, queda libre; desde otra vista del mismo
-- avion, se queda donde esta.
local UP = { x = 0, y = 1, z = 0 }
-- viajes de onboard en los ejes del avion si la camara sale a menos de estos metros de el (v0.11.7)
local LOCAL_MAX = 300
-- filtro de la actitud del avion en onboard (v0.11.6, alfa-beta-gamma): correccion de la actitud, del giro y de su cambio con cada
-- medida, y salto (rad) a partir del cual se empieza de cero

local X = {}
local function log(msg) if CH.logs < 200 then CH.logs = CH.logs + 1; C.log('vista de avion: ' .. msg) end end
X.log, X.UP, X.LOCAL_MAX = log, UP, LOCAL_MAX
-- v0.23.0: el resto de la vista de avion va en tres partes (chase_avion.lua, chase_soporte.lua y chase_pose.lua)
C.module('chase_avion.lua')(C, CH, X)
C.module('chase_soporte.lua')(C, CH, X)
C.module('chase_pose.lua')(C, CH, X)
local getObj = X.getObj
local readCam = X.readCam
local setCam = X.setCam
local natKey = X.natKey
local aircraft = X.aircraft
local groupOf = X.groupOf
local leaderOf = X.leaderOf
local lookedAt = X.lookedAt
local offsetFor = X.offsetFor
local aimFromCam = X.aimFromCam
local blendDur = X.blendDur
local notify = X.notify
local refKey = X.refKey
local onboardPick = X.onboardPick
local mountShake = X.mountShake
local followPoint = X.followPoint
local readAxes = X.readAxes
local chasePose = X.chasePose
local onboardPose = X.onboardPose
local pointVel = X.pointVel
local armLocal = X.armLocal
local stepLocal = X.stepLocal
local stepWorld = X.stepWorld
local applyLevel = X.applyLevel
local freeOrbit = X.freeOrbit
-- empieza a seguir a e (o cambia a e): viaje suave desde la pose actual
local function follow(e, why, now)
    local cam = readCam()
    CH.id, CH.group, CH.unit = e.id, groupOf(e.o), e.o.UnitName or e.o.Name
    CH.lastId = e.id                                   -- el avion elegido (para volver a el, v0.9.5)
    CH.grp = nil
    CH.otr, CH.dTr, CH.otrK = nil, nil, nil
    if CH.orbit then CH.refit = true end
    if CH.mode ~= 'onboard' and cam then aimFromCam(e.o, cam) end
    local off = offsetFor(e.o)
    CH.off = off
    local dest = add3(e.o.Position, off)
    if cam then
        CH.hand = cam.hand
        local d = math.sqrt(dot(sub(dest, cam.p), sub(dest, cam.p)))
        local dur = blendDur(d)
        -- viaje con el modelo de movimiento (motion.lua, v0.9.1): sale con la velocidad que llevaba la camara; se arma en el primer
        -- paso en que se conoce la velocidad del avion (CH.step)
        local v, w
        if C.camObs then v, w = C.camObs.vel(now) end
        CH.blend = dur > 0 and { p = cam.p, F = cam.F, U = cam.U, v = v, w = w, dur = dur } or nil
        log(string.format('%s: %s (%s), %.0f m, %s', why, tostring(CH.group), tostring(CH.unit), d, dur > 0 and string.format('viaje de %.1f s', dur) or 'de golpe'))
    else
        CH.blend = nil
        log(string.format('%s: %s (%s)', why, tostring(CH.group), tostring(CH.unit)))
    end
    if CH.mode == 'onboard' then
        -- v0.21.0: desde el modo cabina (hook_cabina.lua) la camara onboard es la de la cabeza en ese momento (sin marcador ni su zoom)
        if CH.herePose then CH.bm, CH.herePose, CH.blend = CH.herePose, nil, nil
        else onboardPick(e.o, CH.blend and CH.blend.dur or 0) end
    else CH.bm = nil end
    -- orbita libre sin viaje (duracion 0): primero a la pose de la orbita, y desde ahi libre
    if CH.mode == 'ofree' and not CH.blend then CH.ofSnap = true end
    notify()
end
function CH.stop(why)
    if not CH.on then return end
    CH.on, CH.blend, CH.off, CH.lastT, CH.prevOP, CH.bm, CH.mode, CH.grp = false, nil, nil, nil, nil, nil, 'chase', nil
    CH.spd, CH.here = nil, nil
    CH.distSave, CH.refit, CH.hist, CH.tvLast = nil, nil, nil, nil
    CH.otr, CH.dTr, CH.otrK = nil, nil, nil
    CH.fprev = nil
    log('apagada (' .. tostring(why) .. ')')
    C.lastApplied = nil
    notify()
end
function CH.start(now)
    if CH.on then return end
    local cfg = C.cfg.chase
    local list = aircraft()
    local cam = readCam()
    local e
    -- objetivo: el del seguimiento si lo hay; si no, el avion al que mira la camara
    -- desde fuera de F11 (avion siguiente / anterior en la cabina o una vista de DCS): el lider que se eligio, si es reciente
    local pend = CH.pend
    CH.pend = nil
    if pend and now - pend.t < 5 then for _, x in ipairs(list) do if x.id == pend.id then e = x end end end
    local tid = C.BM and C.BM.trackSeed and C.BM.trackSeed()
    if not e and tid then for _, x in ipairs(list) do if x.id == tid then e = x end end end
    if not e and cam then e = lookedAt(cam, list) end
    -- si la camara no mira a ningun avion (p. ej. tras ir a un marcador de F11): el ultimo avion elegido (v0.9.5)
    if not e and CH.lastId then for _, x in ipairs(list) do if x.id == CH.lastId then e = x end end end
    if not e then log('no hay ningun avion delante de la camara (a menos de 20 km)'); C.hookSend('ch', '0'); return end
    CH.on = true
    -- v0.18.0: un viaje a un marcador o un recorrido en marcha se acaba (si no, el director apagaba la vista de avion al momento)
    if C.BM and C.BM.active and C.BM.active() then pcall(C.BM.cancel) end
    CH.mode, CH.reqMode = CH.reqMode or 'chase', nil
    CH.az, CH.el, CH.dist = cfg.azimuth, cfg.elevation, cfg.distance
    for k in pairs(CH.cur) do CH.cur[k] = 0 end
    -- v0.21.3: desde el modo cabina, con los ejes suavizados que traia (la camara sigue con su inercia)
    if CH.curIn and now - CH.curIn.t < 2 then for k in pairs(CH.cur) do CH.cur[k] = tonumber(CH.curIn.v[k]) or 0 end end
    CH.curIn = nil
    CH.lastT = now
    follow(e, 'ACTIVADA', now)
    if pend and pend.cut then CH.blend = nil; CH.ofSnap = CH.mode == 'ofree' or nil; log('corte: sin viaje') end
    CH.herePose = nil
end
-- v0.21.0: modo cabina -> onboard del avion id con la camara en la pose local t = {p, F, U} (ejes del avion), sin viaje. Devuelve
-- 'start' si la vista de avion esta apagada (la enciende control.lua al llegar a F11) u 'ok'
function CH.fromCockpit(id, t, now, cur)
    CH.herePose = t
    CH.curIn = cur and { v = cur, t = now } or nil
    local r = CH.take(id, 'onboard', nil, now, true)
    if r == 'ok' and CH.on and CH.id == id then
        CH.bm, CH.herePose, CH.blend = t, nil, nil
        if CH.curIn then for k in pairs(CH.cur) do CH.cur[k] = tonumber(CH.curIn.v[k]) or 0 end end
        CH.curIn = nil
    end
    return r
end
function CH.active() return CH.on end
-- Factor de la velocidad de los ejes (traslacion, giro) en el modo actual mientras dura el cambio onboard <-> orbita libre:
-- empieza en la velocidad del modo anterior y acaba en 1 (la del modo actual), en escala logaritmica y sin saltos al empezar ni
-- al acabar. Fuera de ese cambio, 1 y 1. La usan freecam.lua (orbita libre) y chase_pose.lua (onboard).
function CH.speedScale(now)
    local sp = CH.spd
    if not (CH.on and sp) then return 1, 1 end
    if CH.mode ~= 'onboard' and CH.mode ~= 'ofree' then CH.spd = nil; return 1, 1 end
    local cfg = C.cfg
    local dur = tonumber(cfg.chase.speed_blend) or 0
    local u = dur > 0 and ((now or C.now()) - sp.t0) / dur or 1
    if u >= 1 then CH.spd = nil; return 1, 1 end
    if u < 0 then u = 0 end
    local s = u * u * u * (u * (u * 6 - 15) + 10)
    local fm, ft = tonumber(cfg.speed.move) or 0, tonumber(cfg.speed.turn) or 0
    local om, ot = tonumber(cfg.chase.onboard_speed) or 0, tonumber(cfg.chase.onboard_turn) or 0
    if not (fm > 0 and ft > 0 and om > 0 and ot > 0) then return 1, 1 end
    local rm, rt = om / fm, ot / ft                       -- onboard / libre
    if CH.mode == 'onboard' then rm, rt = 1 / rm, 1 / rt end
    return rm ^ (1 - s), rt ^ (1 - s)
end
-- 'next' / 'prev': grupo siguiente / anterior en orden natural de los nombres (a su lider); 'leader': lider del grupo actual
-- cambio de modo ('chase' / 'onboard'); con la vista apagada se guarda para cuando se encienda
-- v0.41.0 (pedido por el usuario): de la orbita libre a onboard sin viaje. Si la camara esta a menos de LOCAL_MAX m del avion,
-- onboard la toma donde esta (su pose en los ejes del avion pasa a ser la camara onboard) y se engancha al avion poco a poco: lo
-- contrario de soltarse (CH.spd.eng, rigEngage de chase_pose.lua). Mas lejos, el viaje de siempre a la camara elegida. Para ir a la
-- camara elegida del avion: Tomar onboard otra vez.
local function engageHere(o, now)
    if not (o and C.BM and C.BM.objFrame and C.BM.worldToLocal and C.vec) then return false end
    local cam, fr = readCam(), C.BM.objFrame(o)
    if not (cam and cam.p and cam.F and cam.U and fr and fr.x and fr.y and fr.z) then return false end
    -- la camara leida es la del fotograma anterior: su sitio respecto al avion se mide con la posicion del avion de entonces
    local fp = CH.fprev
    local P = (fp and fp.id == CH.id and fp.pm) or o.Position
    if not P then return false end
    fr.p = { x = P.x, y = P.y, z = P.z }
    local dx, dy, dz = cam.p.x - P.x, cam.p.y - P.y, cam.p.z - P.z
    if dx * dx + dy * dy + dz * dz >= LOCAL_MAX * LOCAL_MAX then return false end
    local lp, lF, lU = C.BM.worldToLocal(fr, cam.p, cam.F, cam.U)
    CH.bm, CH.blend, CH.off = { p = lp, F = lF, U = lU }, nil, nil
    CH.spd = CH.spd or { t0 = now }
    CH.spd.eng, CH.spd.q = true, C.vec.quat(fr.x, fr.y)
    CH.here = true                 -- la camara onboard es "donde estaba": otro Tomar onboard la lleva a la camara del avion
    local c = C.free and C.free.curAxes and C.free.curAxes()
    if c then for k in pairs(CH.cur) do CH.cur[k] = tonumber(c[k]) or 0 end end
    return true
end
function CH.setMode(mode, now)
    now = now or C.now()
    if mode ~= 'onboard' and mode ~= 'ofree' then mode = 'chase' end
    if not CH.on then CH.reqMode = mode; return end
    if mode == CH.mode then return end
    -- v0.40.0 (peticion del usuario): entre onboard y la orbita libre la velocidad de los ejes no salta (onboard va a
    -- chase.onboard_speed y la orbita libre a speed.move): pasa de una a otra en chase.speed_blend s (CH.speedScale)
    local old = CH.mode
    CH.here = nil
    CH.spd = ((old == 'onboard' and mode == 'ofree') or (old == 'ofree' and mode == 'onboard')) and { t0 = now } or nil
    -- v0.40.1 (el usuario: al pasar de onboard a la orbita libre la camara daba un tiron): en onboard la camara va rigida con el
    -- avion (gira con el) y en la orbita libre solo se lleva su desplazamiento; de golpe, la camara dejaba de girar alrededor del
    -- avion. Ahora se suelta poco a poco (CH.spd.rig: freeOrbit le aplica una parte cada vez menor del giro del avion) y los ejes
    -- suavizados siguen como iban
    if CH.spd and mode == 'ofree' then
        CH.spd.rig = true
        CH.spd.q = CH.rigQ
        if C.free and C.free.seedAxes then pcall(C.free.seedAxes, CH.cur, CH.lastDt) end
    end
    CH.mode = mode
    CH.prevOP, CH.tvLast = nil, nil          -- velocidad del punto: de cero (en la orbita libre no se mide; v0.14.0)
    for k in pairs(CH.cur) do CH.cur[k] = 0 end   -- v0.16.2: los ejes suavizados de antes no pasan al modo nuevo
    if mode == 'ofree' then
        -- orbita libre: la camara se queda donde esta y desde ahora va con el avion (CH.fprev: el punto del fotograma anterior)
        CH.bm, CH.blend = nil, nil
        CH.otr, CH.dTr, CH.otrK = nil, nil, nil
        log('modo orbita libre (los ejes mueven la camara alrededor del avion)')
        notify()
        return
    end
    local o = getObj(CH.id)
    if mode == 'onboard' and old == 'ofree' then
        local okE, eng = pcall(engageHere, o, now)
        if okE and eng then
            log('modo onboard (camaras en el avion): desde la orbita libre, la camara se queda donde esta y se engancha al avion')
            CH.fprev = nil
            notify()
            return
        end
    end
    local dur = math.max(0, tonumber(C.cfg.bookmarks.duration) or 0)
    local cam = readCam()
    if mode == 'onboard' and o then onboardPick(o, dur) else CH.bm, CH.off = nil, nil; aimFromCam(o, cam) end
    if cam and dur > 0 then
        local v, w
        if C.camObs then v, w = C.camObs.vel(now) end
        CH.blend = { p = cam.p, F = cam.F, U = cam.U, v = v, w = w, dur = dur }
    else CH.blend = nil end
    log('modo ' .. (mode == 'onboard' and 'onboard (camaras en el avion)' or 'persecucion'))
    CH.fprev = nil
    notify()
end
function CH.command(op, now)
    now = now or C.now()
    if op == 'mode_chase' or op == 'mode_onboard' or op == 'mode_ofree' then CH.setMode(op:sub(6), now); return 'ok' end
    if op == 'orbit_on' or op == 'orbit_off' or op == 'orbit_toggle' then
        local want = (op == 'orbit_on') or (op == 'orbit_toggle' and not CH.orbit)
        if want == CH.orbit then notify(); return 'ok' end
        CH.orbit = want
        if CH.on and CH.mode == 'ofree' then
            -- orbita libre: la camara se queda donde esta; desde ahora va con el centro del grupo (o con el avion). Ese fotograma se
            -- lleva lo que se movio el avion (freeOrbit)
            if want then CH.distSave = CH.distSave or CH.dist; CH.refit = true else CH.dist = CH.distSave or CH.dist; CH.distSave = nil end
        elseif CH.on and CH.mode == 'chase' then
            -- v0.13.0: el mismo movimiento al encenderla y al apagarla. La camara sigue en su orbita: el punto que se mira pasa del
            -- avion al centro del grupo (o al reves) y la distancia, a la nueva, suave (bookmarks.duration). Si ya habia un paso a
            -- medias, sale de donde iba
            local d0 = CH.dTr or CH.dist
            if want then CH.distSave = CH.distSave or CH.dist; CH.refit = true
            else CH.dist = CH.distSave or CH.dist; CH.distSave = nil end
            local dur = math.max(0, tonumber(C.cfg.bookmarks.duration) or 0)
            local k0 = (CH.otr and CH.otrK) or (want and 0 or 1)   -- k: cuanto del camino del avion al centro del grupo
            CH.otr = dur > 0 and { t0 = now, dur = dur, k0 = k0, k1 = want and 1 or 0, d0 = d0 } or nil
            if not CH.otr then CH.grp = nil; CH.off = nil; CH.dTr, CH.otrK = nil, nil end
        elseif want then CH.refit = true end
        log(want and 'orbita de grupo: encendida' or 'orbita de grupo: apagada')
        notify()
        return 'ok'
    end
    if op == 'out_next' or op == 'out_prev' then
        -- desde fuera de F11 (cabina, vistas de DCS): se elige el lider del grupo siguiente / anterior al avion que se ve; el hook
        -- pasa a F11 y enciende la vista de avion, que empieza en el (viaje suave desde donde este la camara)
        local list = aircraft()
        local _, o = nil, nil
        if C.BM and C.BM.camTarget then _, o = C.BM.camTarget() end
        local g = o and groupOf(o)
        local groups, seen = {}, {}
        for _, x in ipairs(list) do local gg = groupOf(x.o); if not seen[gg] then seen[gg] = true; groups[#groups + 1] = { g = gg, k = natKey(gg) } end end
        table.sort(groups, function(a, b) return a.k < b.k end)
        local tg = g
        if #groups >= 2 then
            local cur
            for i, x in ipairs(groups) do if x.g == g then cur = i end end
            if cur then
                local j = cur + (op == 'out_prev' and -1 or 1)
                if j > #groups then j = 1 elseif j < 1 then j = #groups end
                tg = groups[j].g
            end
        end
        local e = tg and leaderOf(list, tg)
        if e then
            CH.pend = { id = e.id, t = now }
            log(string.format('desde fuera de F11 (%s): de %s al lider de %s (%s)', op == 'out_prev' and 'anterior' or 'siguiente', tostring(g), tostring(tg), tostring(e.o.UnitName)))
        else
            log('desde fuera de F11: no encuentro el avion de la vista')
        end
        return 'ok'
    end
    if not CH.on then return 'ok' end
    local list = aircraft()
    if op == 'leader' then
        local e = leaderOf(list, CH.group)
        if e and e.id ~= CH.id then follow(e, 'lider del grupo', now) else log('ya es el lider de ' .. tostring(CH.group)) end
        return 'ok'
    end
    local groups, seen = {}, {}
    for _, x in ipairs(list) do local g = groupOf(x.o); if not seen[g] then seen[g] = true; groups[#groups + 1] = { g = g, k = natKey(g) } end end
    table.sort(groups, function(a, b) return a.k < b.k end)
    if #groups < 2 then log('no hay otros grupos de aeronaves'); return 'ok' end
    local cur = 1
    for i, x in ipairs(groups) do if x.g == CH.group then cur = i end end
    local j = cur + (op == 'prev' and -1 or 1)
    if j > #groups then j = 1 elseif j < 1 then j = #groups end
    local e = leaderOf(list, groups[j].g)
    if e then follow(e, op == 'prev' and 'grupo anterior' or 'grupo siguiente', now) end
    return 'ok'
end
-- un paso (cada fotograma, si esta activa). ax = ejes del hook (fwd, pan, tilt de -1 a 1). Devuelve true si ha puesto la camara,
-- 'carry' en la orbita libre (la mueve tambien freecam.lua) o false
function CH.step(now, ax)
    if not CH.on then return false end
    local o = getObj(CH.id)
    if not o then CH.stop('el avion ya no esta'); return false end
    local cfg = C.cfg.chase
    local dt = CH.lastT and math.max(0, math.min(0.1, now - CH.lastT)) or 0
    CH.lastT = now
    CH.lastDt = dt
    local Pm, OP = followPoint(o, now, dt)
    -- (con corte, CH.ofSnap: un fotograma en la pose de la orbita y desde ahi libre)
    if CH.mode == 'ofree' and not CH.blend and not CH.ofSnap then return freeOrbit(Pm, OP, dt, now, o) end
    CH.ofSnap = nil
    readAxes(ax, dt, cfg)
    local p, F, U, upRef = chasePose(o, OP, dt, cfg)
    if not p then return false end
    CH.curFr = nil
    local bp, bF, bU = onboardPose(o, OP)
    if bp then p, F, U = bp, bF, bU end
    local tv, tvPrev = pointVel(OP, dt)
    local B = CH.blend
    if B and B.loc == nil then armLocal(B) end
    if B and B.loc and CH.curFr and CH.bm then
        local wp, wF, wU = stepLocal(B, now)
        if wp then p, F, U = wp, wF, wU end
    elseif B then
        local wp, wF, wU = stepWorld(B, now, dt, p, F, U, OP, upRef, tv, tvPrev)
        if wp == 'wait' then return true elseif wp == 'none' then return false end
        p, F, U = wp, wF, wU
    end
    -- pose de este fotograma (antes del nivelado y del soporte) en los ejes del avion con que se pone: para los viajes de onboard
    CH.hist = { prev = CH.hist and CH.hist.cur, cur = { p = p, F = F, U = U, fr = CH.curFr, t = now, id = CH.id } }
    F, U = applyLevel(dt, F, U)
    -- v0.25.0: los ejes de la camara que se ve (con el nivelado, sin el temblor del soporte) en los ejes del avion: en onboard, la
    -- traslacion va con ellos (adelante = hacia donde mira la camara, arriba = el arriba de la imagen)
    CH.dispL = nil
    if CH.curFr and C.BM and C.BM.worldToLocal then
        local _, lF, lU = C.BM.worldToLocal(CH.curFr, CH.curFr.p, F, U)
        lF = lF and unit(lF); lU = lF and lU and unit(sub(lU, scale(lF, dot(lF, lU))))
        if lF and lU then CH.dispL = { F = lF, U = lU, id = CH.id } end
    end
    F, U = mountShake(now, dt, o, F, U)
    setCam(p, F, U)
    CH.refP = { x = OP.x, y = OP.y, z = OP.z }       -- posicion del avion con la que se ha puesto esta camara (marcadores)
    CH.fprev = { ref = refKey(), id = CH.id, t = now, p = CH.refP, pm = Pm and { x = Pm.x, y = Pm.y, z = Pm.z } }   -- para seguir sin tiron si se pasa a la orbita libre (o termina su viaje)
    C.lastApplied = nil
    return true
end
-- ir a un marcador del avion (pose local t = {p, F, U}, en metros y ejes del avion) en dur segundos (bookmarks.lua, kind 'chase')
function CH.goLocal(t, dur, now, i)
    if not CH.on or type(t) ~= 'table' then return false end
    now = now or C.now()
    if i then CH.bmIdx[tostring(CH.unit)] = i end
    CH.bm = { p = t.p, F = t.F, U = t.U }
    local cam = readCam()
    if cam and (tonumber(dur) or 0) > 0 then
        local v, w
        if C.camObs then v, w = C.camObs.vel(now) end
        CH.blend = { p = cam.p, F = cam.F, U = cam.U, v = v, w = w, dur = tonumber(dur) }
    else CH.blend = nil end
    return true
end
-- v0.16.2: la camara onboard en los ejes del avion, exacta (sin la camara en mano ni el giro del soporte), para guardarla como
-- marcador del avion. Con el nivelado se guarda como se ve (nil: bookmarks.lua la saca de la camara).
function CH.localPose()
    if not (CH.on and CH.mode == 'onboard' and CH.bm) or (CH.lvlW or 0) > 0 then return nil end
    return { x = CH.bm.p.x, y = CH.bm.p.y, z = CH.bm.p.z }, CH.bm.F, CH.bm.U
end
-- avion seguido y su posicion con la que se puso la camara que se ve ahora (para guardar un marcador del avion)
function CH.ref() if not CH.on then return nil end return CH.id, CH.refP end
function CH.setBmIdx(i) if CH.on then CH.bmIdx[tostring(CH.unit)] = i end end
function CH.mode_() return CH.on and CH.mode or nil end
function CH.info() return CH.on, CH.group, CH.unit end
-- v0.12.0: para la seleccion de Touch Portal (control.lua)
CH.list, CH.natKey = aircraft, natKey
function CH.looked(list) local cam = readCam(); return cam and lookedAt(cam, list or aircraft()) or nil end
-- aviones que se ven con la vista de avion: el seguido y, con la orbita de grupo, los de su formacion
function CH.shown()
    if not CH.on then return nil end
    local ids = { CH.id }
    if CH.orbit and CH.mode ~= 'onboard' and CH.grp and CH.grp.lead == CH.id then
        for _, id in ipairs(CH.grp.ids or {}) do ids[#ids + 1] = id end
    end
    return ids
end
-- tomar la camara (botones Orbita / Onboard de Touch Portal): vista de avion en el modo dado sobre el avion id y, en onboard, en su
-- camara vi. Con la vista apagada la deja pendiente para CH.start (devuelve 'start'); si ya es ese avion en onboard y solo cambia de
-- camara, devuelve 'goto' (la pone bookmarks.lua con el viaje de los marcadores)
function CH.take(id, mode, vi, now, cut)
    now = now or C.now()
    local r = CH.take_(id, mode, vi, now)
    if cut then
        if r == 'start' and CH.pend then CH.pend.cut = true
        elseif r == 'ok' and (CH.blend or CH.otr) then
            CH.blend = nil; CH.otr, CH.dTr, CH.otrK = nil, nil, nil; log('corte: sin viaje')
            if CH.mode == 'ofree' then CH.ofSnap = true end
        end
    end
    return r
end
function CH.take_(id, mode, vi, now)
    if mode ~= 'onboard' and mode ~= 'ofree' then mode = 'chase' end
    local e
    for _, x in ipairs(aircraft()) do if x.id == id then e = x end end
    if not e then return nil end
    if vi then CH.bmIdx[tostring(e.o.UnitName or e.o.Name)] = vi end
    if not CH.on then CH.reqMode = mode; CH.pend = { id = id, t = now }; return 'start' end
    if e.id ~= CH.id then
        CH.mode = mode
        CH.spd = nil
        if mode ~= 'onboard' then CH.bm = nil end
        follow(e, mode == 'onboard' and 'onboard elegido' or (mode == 'ofree' and 'orbita libre elegida' or 'persecucion elegida'), now)
        return 'ok'
    end
    if mode ~= CH.mode then CH.setMode(mode, now); return 'ok' end
    if mode == 'onboard' and vi then CH.here = nil; return 'goto' end
    if mode == 'onboard' and CH.here then
        -- enganchada donde estaba y el avion no tiene camaras guardadas: a la de por defecto, con el viaje de siempre
        CH.here = nil
        local dur = math.max(0, tonumber(C.cfg.bookmarks.duration) or 0)
        local cam = readCam()
        onboardPick(e.o, dur)
        if cam and dur > 0 then
            local v, w
            if C.camObs then v, w = C.camObs.vel(now) end
            CH.blend = { p = cam.p, F = cam.F, U = cam.U, v = v, w = w, dur = dur }
        end
        if CH.spd then CH.spd.eng = nil end
    end
    return 'ok'
end
return CH
end
