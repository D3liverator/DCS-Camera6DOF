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
local dot, cross, scale, sub, add3, unit, finiteVec, rot = vec.dot, vec.cross, vec.scale, vec.sub, vec.add3, vec.unit, vec.finiteVec, vec.rot
local quat, axes, finite = vec.quat, vec.axes, vec.finite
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

local function log(msg) if CH.logs < 200 then CH.logs = CH.logs + 1; C.log('vista de avion: ' .. msg) end end
local function getObj(id)
    if not id or type(LoGetObjectById) ~= 'function' then return nil end
    local ok, o = pcall(LoGetObjectById, id)
    if ok and type(o) == 'table' and finiteVec(o.Position) then return o end
    return nil
end
local function readCam()
    if type(LoGetCameraPosition) ~= 'function' then return nil end
    local ok, c = pcall(LoGetCameraPosition)
    if not ok or type(c) ~= 'table' or not (finiteVec(c.p) and finiteVec(c.x) and finiteVec(c.y)) then return nil end
    local F = unit(c.x)
    local U = F and unit(sub(c.y, scale(F, dot(F, c.y))))
    if not F or not U then return nil end
    local hand = (finiteVec(c.z) and dot(c.z, cross(F, U)) < 0) and -1 or 1
    return { p = c.p, F = F, U = U, hand = hand }
end
local function setCam(p, F, U)
    F = unit(F); U = F and unit(sub(U, scale(F, dot(F, U))))
    if not (F and U and finiteVec(p) and finiteVec(F) and finiteVec(U)) then return false end   -- (v0.16.2: nunca NaN a DCS)
    LoSetCameraPosition({ p = p, x = F, y = U, z = scale(cross(F, U), CH.hand or 1) })
    return true
end
local function natKey(s)
    return (tostring(s or ''):lower():gsub('%d+', function(n) return string.format('%09d', tonumber(n) or 0) end))
end
-- aeronaves del mundo: lista de { id, o }
local function aircraft()
    local r = {}
    if type(LoGetWorldObjects) ~= 'function' then return r end
    local ok, list = pcall(LoGetWorldObjects)
    if not ok or type(list) ~= 'table' then return r end
    for id, o in pairs(list) do
        if type(o) == 'table' and type(o.Type) == 'table' and o.Type.level1 == 1 and finiteVec(o.Position) then r[#r + 1] = { id = id, o = o } end
    end
    return r
end
local function groupOf(o)
    local g = o.GroupName
    if type(g) ~= 'string' or g == '' then g = o.UnitName end
    if type(g) ~= 'string' or g == '' then g = tostring(o.Name) end
    return g
end
-- lider de un grupo: la unidad de nombre mas bajo en orden natural (Grupo-1 antes que Grupo-2)
local function leaderOf(list, g)
    local best, bk
    for _, e in ipairs(list) do
        if groupOf(e.o) == g then
            local k = natKey(e.o.UnitName or e.id)
            if not bk or k < bk then best, bk = e, k end
        end
    end
    return best
end
-- avion al que mira la camara (el mas cercano a la linea de vista, hasta 20 km)
local function lookedAt(cam, list)
    local best, bs
    for _, e in ipairs(list) do
        local v = sub(e.o.Position, cam.p)
        local d = math.sqrt(dot(v, v))
        if d > 1 and d < 20000 then
            local c = dot(v, cam.F) / d
            if c > 0.7 then
                local s = (1 - c) * 20 + d / 20000
                if not bs or s < bs then best, bs = e, s end
            end
        end
    end
    return best
end
-- ejes de referencia de la vista: adelante (horizontal o del avion), derecha y arriba
local function frameOf(o)
    local fr = C.cfg.chase.frame
    if fr == 'world' then return { x = 1, y = 0, z = 0 }, { x = 0, y = 0, z = 1 }, UP end
    -- ejes del avion (bm_world.lua: de la PositionAsMatrix reparada desde v0.11.3)
    local of = C.BM and C.BM.objFrame and C.BM.objFrame(o)
    local Fw = of and of.x
    if not Fw then
        local h = tonumber(o.Heading) or 0
        Fw = { x = math.cos(h), y = 0, z = math.sin(h) }
    end
    if fr == 'attitude' and of then return of.x, of.z, of.y end
    local fh = unit({ x = Fw.x, y = 0, z = Fw.z }) or { x = 1, y = 0, z = 0 }
    return fh, cross(fh, UP), UP
end
-- desplazamiento de la camara respecto al avion para az / el / dist
local function offsetFor(o)
    local f, r, u = frameOf(o)
    local az, el = math.rad(CH.az), math.rad(CH.el)
    local hor = add3(scale(f, math.cos(az)), scale(r, math.sin(az)))
    local dist = CH.dTr or CH.dist                -- durante el paso a / desde la orbita de grupo, la distancia de la transicion
    return add3(scale(hor, math.cos(el) * dist), scale(u, math.sin(el) * dist)), u
end
-- v0.13.0: al entrar en persecucion la camara no va a la vista de detras: se queda donde la recta desde ella hasta el avion corta la
-- esfera de la distancia de persecucion (az / el = direccion del avion a la camara, en los ejes de la vista)
local function aimFromCam(o, cam)
    cam = cam or readCam()
    if not (cam and o and finiteVec(o.Position)) then return false end
    local d = sub(cam.p, o.Position)
    local n = math.sqrt(dot(d, d))
    if n < 0.5 then return false end
    local f, r, u = frameOf(o)
    CH.el = math.max(-80, math.min(80, math.deg(math.asin(math.max(-1, math.min(1, dot(d, u) / n))))))
    CH.az = math.deg(math.atan2(dot(d, r), dot(d, f)))
    return true
end
local function blendDur(d)
    local vt = C.cfg.view_transition
    if not vt or vt.duration <= 0 then return 0 end
    if d > vt.max_distance then return 0 end
    local dur = vt.duration
    if vt.duration_long and vt.duration_long > dur and vt.max_distance > 1000 then
        dur = dur + (vt.duration_long - dur) * math.max(0, math.min(1, (d - 1000) / (vt.max_distance - 1000)))
    end
    return dur
end
local function notify()
    C.hookSend('ch', CH.on and ('1 ' .. (tostring(CH.group):gsub('[\t\r\n]', ' ')) .. '\t' .. (tostring(CH.unit or ''):gsub('[\t\r\n]', ' '))
        .. '\t' .. tostring(CH.mode) .. '\t' .. (CH.orbit and 'grupo' or '')) or '0')
end
-- referencia de la orbita libre: el avion o el centro de su grupo (cambiar de una a otra no arrastra la camara ese fotograma)
local function refKey() return tostring(CH.id) .. ((CH.orbit and CH.mode ~= 'onboard') and ':grupo' or ':avion') end
-- centro del grupo del avion seguido y su radio. Los miembros se buscan
-- cada segundo; cuando entra o sale uno el centro no salta: la diferencia se va a cero en un segundo largo
local function groupCenter(lead, LP, now, dt)
    local G = CH.grp
    if not G or G.lead ~= CH.id or now - G.t > 1 or now < G.t then
        local list, lp = aircraft(), nil
        for _, e in ipairs(list) do if e.id == CH.id then lp = e.o.Position end end
        local rad = tonumber(C.cfg.track and C.cfg.track.radius) or 150
        -- v0.16.2: margen como el del seguimiento: entra a rad metros y no sale hasta 1,3 * rad (antes, un avion volando justo en el
        -- borde entraba y salia cada segundo y la camara iba y venia)
        local was = {}
        if G and G.lead == CH.id then for _, id in ipairs(G.ids) do was[id] = true end end
        local r2, r2out, ids, used, q, qi = rad * rad, (1.3 * rad) ^ 2, {}, {}, { lp or lead.Position }, 1
        while qi <= #q do
            local P = q[qi]; qi = qi + 1
            for i, e in ipairs(list) do
                if not used[i] and e.id ~= CH.id then
                    local d = sub(e.o.Position, P)
                    if dot(d, d) <= (was[e.id] and r2out or r2) then used[i] = true; ids[#ids + 1] = e.id; q[#q + 1] = e.o.Position end
                end
            end
        end
        local same = G and G.lead == CH.id
        G = { lead = CH.id, t = now, ids = ids, c = same and G.c or nil, off = same and G.off or nil, key = same and G.key or nil, n = same and G.n or nil, present = same and G.present or nil, rel = same and G.rel or nil }
        CH.grp = G
    end
    -- posiciones de los que estan ahora (el avion seguido y los de la formacion)
    local function posOf(id)
        local o = getObj(id)
        return o and o.Position or nil
    end
    local sum, n, pts, present = { x = LP.x, y = LP.y, z = LP.z }, 1, { LP }, {}
    local rel = {}                          -- donde esta cada uno respecto al lider (por si en el fotograma siguiente ya no esta)
    for _, id in ipairs(G.ids) do
        local P = posOf(id)
        if P then sum = add3(sum, P); n = n + 1; pts[#pts + 1] = P; present[#present + 1] = tostring(id); rel[tostring(id)] = sub(P, LP) end
    end
    table.sort(present)
    local key = tostring(CH.id) .. ',' .. table.concat(present, ',')
    local c = scale(sum, 1 / n)
    local r = 0
    for _, P in ipairs(pts) do local d = sub(P, c); r = math.max(r, math.sqrt(dot(d, d))) end
    -- entra o sale un avion: el centro no salta. La diferencia se mide ahora entre el centro de los de antes y el de los de ahora
    -- (v0.11.9: con el centro del fotograma anterior, al rehacer la lista cada segundo el centro se quedaba un paso atras)
    if G.key and G.key ~= key and G.present then
        local s2, n2 = { x = LP.x, y = LP.y, z = LP.z }, 1
        for _, ids in ipairs(G.present) do
            -- v0.16.2: el que ya no esta (se estrello, se desconecto) cuenta donde estaba respecto al lider en el fotograma anterior:
            -- antes no contaba, el centro de antes y el de ahora salian iguales y la camara saltaba (39 m con una pareja a 78 m)
            local P = posOf(tonumber(ids) or ids) or (G.rel and G.rel[ids] and add3(LP, G.rel[ids]))
            if P then s2 = add3(s2, P); n2 = n2 + 1 end
        end
        G.off = add3(G.off or { x = 0, y = 0, z = 0 }, sub(scale(s2, 1 / n2), c))
    end
    G.rel = rel
    G.key, G.present, G.c, G.n = key, present, c, n
    if G.off then
        G.off = scale(G.off, math.exp(-dt / 0.6))
        if dot(G.off, G.off) < 1e-4 then G.off = nil end
    end
    return G.off and add3(c, G.off) or c, r, n
end
-- distancia para que quepa un grupo de radio r
local function fitDist(r)
    local cfg = C.cfg.chase
    return math.max(cfg.min_distance, math.min(cfg.max_distance, math.max(cfg.distance, 2.5 * r + 30)))
end
-- onboard: camara (marcador del avion) para el avion o: la ultima usada en ese avion, o la del tipo, o la primera; sin marcadores,
-- detras y encima del avion mirando adelante (para colocarla con los ejes y guardarla)
local function onboardPick(o, dur)
    local pose, i
    if C.BM and C.BM.onboardPick then pose, i = C.BM.onboardPick(o, CH.bmIdx[tostring(CH.unit)], dur) end
    if pose then CH.bmIdx[tostring(CH.unit)] = i
    else
        pose = { p = { x = -15, y = 3, z = 0 }, F = { x = 1, y = 0, z = 0 }, U = { x = 0, y = 1, z = 0 } }
        log('onboard: ' .. tostring(o and o.Name) .. ' no tiene marcadores; camara detras y encima (coloca una con los ejes y guardala)')
    end
    CH.bm = { p = pose.p, F = pose.F, U = pose.U }
end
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
-- 'next' / 'prev': grupo siguiente / anterior en orden natural de los nombres (a su lider); 'leader': lider del grupo actual
-- cambio de modo ('chase' / 'onboard'); con la vista apagada se guarda para cuando se encienda
function CH.setMode(mode, now)
    now = now or C.now()
    if mode ~= 'onboard' and mode ~= 'ofree' then mode = 'chase' end
    if not CH.on then CH.reqMode = mode; return end
    if mode == CH.mode then return end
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
-- soporte de la camara onboard (camara en mano en onboard, v0.11.7). Devuelve F, U con el giro del soporte
local G0 = 9.81
local function mountShake(now, dt, o, F, U)
    local sk = C.cfg.shake or {}
    local want = (CH.bm and C.free and C.free.shakeOn and C.free.shakeOn()) and 1 or 0
    local S = CH.ms
    if not S or S.id ~= CH.id then S = { id = CH.id, w = 0, x = { 0, 0 }, v = { 0, 0 } }; CH.ms = S end
    local ramp = tonumber(sk.ramp) or 0
    if ramp > 0 then S.w = S.w + (want - S.w) * (1 - math.exp(-dt / ramp)) else S.w = want end
    if want == 0 and S.w < 0.002 then S.w = 0 end
    -- aceleracion del avion con su tiempo de simulacion (la posicion avanza a pasos de 11 o 12 ms: con la hora del fotograma saldria
    -- ruido), suavizada un poco
    local M = C.modelTimeMs and C.modelTimeMs() or nil
    local P = o.Position
    local fr = CH.curFr
    if not (M and P and fr) then S.P, S.M, S.vel = nil, nil, nil; return F, U end
    if S.M and M > S.M and M - S.M <= 100 then
        local h = (M - S.M) / 1000
        local vel = scale(sub(P, S.P), 1 / h)
        if S.vel then
            local acc = scale(sub(vel, S.vel), 1 / h)
            if dot(acc, acc) < 1e6 then                       -- < 100 g: si no, es un salto de la posicion
                local k = 1 - math.exp(-h / 0.08)
                S.acc = S.acc and add3(S.acc, scale(sub(acc, S.acc), k)) or acc
            end
        end
        S.vel = vel
    elseif not S.M or M ~= S.M then
        S.vel, S.acc = nil, nil
    end
    if not S.M or M ~= S.M then S.P, S.M = { x = P.x, y = P.y, z = P.z }, M end
    -- muelle del soporte (con la hora del mod: va suave)
    local gain = tonumber(sk.onboard_gain) or 0
    local wn = 2 * math.pi * (tonumber(sk.onboard_frequency) or 2.5)
    local z = tonumber(sk.onboard_damping) or 0.3
    local inT, inP = 0, 0
    if S.acc and S.w > 0 then
        local f = add3(S.acc, { x = 0, y = G0, z = 0 })     -- lo que nota el avion (aceleracion menos la gravedad)
        inT = -gain * (dot(f, fr.y) - G0) / G0               -- mas g: el soporte cede y la camara cabecea hacia abajo
        inP = gain * dot(f, fr.z) / G0                       -- aceleracion lateral: gira hacia ese lado
        inT = math.max(-15, math.min(15, inT)); inP = math.max(-15, math.min(15, inP))
    end
    if S.w <= 0 then S.x, S.v = { 0, 0 }, { 0, 0 }; return F, U end
    local tgt = { inP, inT }
    -- v0.16.2: en subpasos cortos frente al periodo del muelle (con un soporte rigido y pocos fps el paso unico divergia y la imagen
    -- giraba sin control) y con el giro acotado a 15 grados
    local tot = math.min(dt, 0.05)
    local nsub = math.max(1, math.min(50, math.ceil(tot * wn / 0.2)))
    local h = tot / nsub
    for _ = 1, nsub do
        for i = 1, 2 do
            local a = wn * wn * (tgt[i] - S.x[i]) - 2 * z * wn * S.v[i]
            S.v[i] = S.v[i] + a * h
            S.x[i] = S.x[i] + S.v[i] * h
        end
    end
    for i = 1, 2 do
        if not finite(S.x[i]) or not finite(S.v[i]) then S.x[i], S.v[i] = 0, 0 end
        if S.x[i] > 15 then S.x[i] = 15 elseif S.x[i] < -15 then S.x[i] = -15 end
    end
    local pan, tilt = math.rad(S.x[1] * S.w), math.rad(S.x[2] * S.w)
    local R = cross(F, U)
    if tilt ~= 0 then F = rot(F, R, tilt); U = rot(U, R, tilt) end
    if pan ~= 0 then F = rot(F, U, -pan) end
    F = unit(F) or F; U = unit(sub(U, scale(F, dot(F, U)))) or U
    return F, U
end
-- ---------------------------------------------------------------------------------------------------------------------------------
-- Cada fotograma (CH.step, v0.11.9 en partes): punto que se sigue -> ejes -> pose de persecucion u onboard -> viaje -> nivelado ->
-- soporte (camara en mano onboard) -> camara.
-- ---------------------------------------------------------------------------------------------------------------------------------

-- Punto que se sigue: el avion (el de este fotograma, que es con el que se dibuja la camara) o, con la orbita de grupo, el centro
-- de la formacion. Devuelve la posicion del avion y el punto.
local function followPoint(o, now, dt)
    local Pm = o.Position
    local OP = Pm
    local T = CH.otr
    if T and CH.mode ~= 'chase' then CH.otr, CH.dTr, CH.otrK, T = nil, nil, nil, nil end
    local gc, gr, gn
    if (CH.orbit and CH.mode ~= 'onboard') or T then gc, gr, gn = groupCenter(o, Pm, now, dt) end
    if CH.orbit and CH.mode ~= 'onboard' then
        OP = gc
        local fit = fitDist(gr)
        if CH.refit then
            CH.refit = nil
            if not CH.distSave then CH.distSave = CH.dist end
            CH.dist, CH.fitMax, CH.widen = fit, fit, 0
            log(string.format('orbita de grupo: %s, %d avion(es), radio %.0f m, distancia %.0f m', tostring(CH.group), gn, gr, CH.dist))
        elseif CH.fitMax then
            -- la formacion crece por encima de lo mas abierta que ha estado (entra un avion, se abre): la camara se aleja lo que haga
            -- falta, suave (v0.11.9). Si se cierra no se acerca sola: el zoom es del usuario
            if fit > CH.fitMax then CH.widen = (CH.widen or 0) + (fit - CH.fitMax); CH.fitMax = fit end
            if (CH.widen or 0) > 0.01 then
                local d = CH.widen * (1 - math.exp(-dt / 1.0))
                CH.widen = CH.widen - d
                CH.dist = math.min(C.cfg.chase.max_distance, CH.dist + d)
            end
        end
    else
        CH.fitMax, CH.widen = nil, nil
    end
    -- paso a / desde la orbita de grupo (v0.13.0): punto y distancia van del de antes al de ahora con una curva suave
    if T then
        local u = T.dur > 0 and math.max(0, math.min(1, (now - T.t0) / T.dur)) or 1
        local sm = u * u * (3 - 2 * u)
        local k = T.k0 + (T.k1 - T.k0) * sm
        OP = add3(Pm, scale(sub(gc, Pm), k))
        CH.dTr = T.d0 + (CH.dist - T.d0) * sm
        CH.otrK = k
        if u >= 1 then CH.otr, CH.dTr, CH.otrK = nil, nil, nil end
    end
    return Pm, OP
end

-- Ejes (con el suavizado general): en onboard mueven la camara de destino en los ejes del avion (adelante / derecha / arriba de la
-- propia camara y sus giros); en persecucion orbitan, cabecean y acercan. Durante un viaje no lo cortan: mueven el destino y el
-- viaje sigue hasta el (v0.11.8).
local function readAxes(ax, dt, cfg)
    local a = (C.cfg.smoothing > 0) and (1 - math.exp(-dt / C.cfg.smoothing)) or 1
    for k in pairs(CH.cur) do CH.cur[k] = CH.cur[k] + ((ax and tonumber(ax[k]) or 0) - CH.cur[k]) * a end
    local c = CH.cur
    if CH.mode == 'onboard' and CH.bm then
        -- v0.21.2: con los multiplicadores de velocidad (velocidad aumentada y ajuste), como la camara libre y el modo cabina
        local mm, tm = 1, 1
        if C.free and C.free.mul then mm, tm = C.free.mul() end
        local mv = (tonumber(cfg.onboard_speed) or 5) * (tonumber(mm) or 1) * dt
        local tr = math.rad(tonumber(cfg.onboard_turn) or 45) * (tonumber(tm) or 1) * dt
        local bF, bU = CH.bm.F, CH.bm.U
        local bR = cross(bF, bU)
        if math.abs(c.fwd) + math.abs(c.right) + math.abs(c.up) + math.abs(c.pan) + math.abs(c.tilt) + math.abs(c.roll) > 0.002 then
            CH.bm.p = add3(CH.bm.p, add3(add3(scale(bF, c.fwd * mv), scale(bR, c.right * mv)), scale(bU, c.up * mv)))
            if c.roll ~= 0 then bU = rot(bU, bF, c.roll * tr) end
            -- v0.13.0: con el nivelado, el giro (pan / tilt) va con el arriba del mundo y no con el del avion; la traslacion sigue en
            -- los ejes de la camara en el avion
            local fr = CH.curFr
            local lv = fr and C.BM.worldToLocal and C.free and C.free.level and (C.free.level() or 0) > 0
            local wF, wU
            if lv and (c.tilt ~= 0 or c.pan ~= 0) then
                local _, F1, U1 = C.BM.localToWorld(fr, CH.bm.p, bF, bU)
                wF = unit(F1); wU = wF and unit(sub(U1, scale(wF, dot(wF, U1))))
            end
            if wF and wU then
                if c.tilt ~= 0 then
                    local Rh = unit(cross(wF, UP))
                    if Rh then wF = rot(wF, Rh, c.tilt * tr); wU = rot(wU, Rh, c.tilt * tr) end
                end
                if c.pan ~= 0 then wF = rot(wF, UP, -c.pan * tr); wU = rot(wU, UP, -c.pan * tr) end
                local _, lF, lU = C.BM.worldToLocal(fr, fr.p, wF, wU)
                if lF and lU then bF, bU = lF, lU end
            else
                if c.tilt ~= 0 then local R2 = cross(bF, bU); bF = rot(bF, R2, c.tilt * tr); bU = rot(bU, R2, c.tilt * tr) end
                if c.pan ~= 0 then bF = rot(bF, bU, -c.pan * tr) end
            end
            bF = unit(bF); bU = bF and unit(sub(bU, scale(bF, dot(bF, bU))))
            if bF and bU then CH.bm.F, CH.bm.U = bF, bU end
        end
    else
        CH.az = CH.az + c.pan * cfg.orbit_rate * dt
        if CH.az > 180 then CH.az = CH.az - 360 elseif CH.az < -180 then CH.az = CH.az + 360 end
        CH.el = math.max(-80, math.min(80, CH.el + c.tilt * cfg.orbit_rate * dt))
        CH.dist = math.max(cfg.min_distance, math.min(cfg.max_distance, CH.dist * math.exp(-c.fwd * cfg.zoom_rate * dt)))
    end
end

-- Pose de persecucion: en az / el / dist del punto, con retraso en los giros (chase.lag), mirandolo. Devuelve p, F, U y el arriba
-- de referencia.
local function chasePose(o, OP, dt, cfg)
    local want, upRef = offsetFor(o)
    if not CH.off or cfg.lag <= 0 then CH.off = want
    else CH.off = add3(CH.off, scale(sub(want, CH.off), 1 - math.exp(-dt / cfg.lag))) end
    local p = add3(OP, CH.off)
    local F = unit(sub(OP, p))
    if not F then return nil end
    return p, F, unit(sub(upRef, scale(F, dot(F, upRef)))) or UP, upRef
end

-- Giro del avion (rad/s) entre los dos ultimos fotogramas en que se puso la camara en sus ejes (CH.hist), o nil
local function attitudeRate()
    local MO, h = C.motion, CH.hist
    local a, b = h and h.prev, h and h.cur
    if not (MO and a and b and a.fr and b.fr and a.id == CH.id and b.id == CH.id) then return nil end
    local dt = b.t - a.t
    if not (dt > 0.001 and dt < 0.25) then return nil end
    local qa, qb = MO.qnorm(quat(a.fr.x, a.fr.y)), MO.qnorm(quat(b.fr.x, b.fr.y))
    if not (qa and qb) then return nil end
    local w = scale(MO.qlog(MO.qmul(qb, MO.qconj(qa))), 1 / dt)
    if dot(w, w) > 36 then return nil end                   -- > ~6 rad/s: salto, no un giro
    return w
end

-- Pose onboard: la camara del avion (CH.bm, en sus ejes) con la posicion y el giro del avion en este fotograma. Deja los ejes
-- usados en CH.curFr. Devuelve p, F, U o nil.
local function onboardPose(o, OP)
    if not (CH.bm and C.BM and C.BM.objFrame) then return nil end
    local fr = C.BM.objFrame(o)
    if not fr then return nil end
    fr.p = OP
    CH.curFr = fr
    local bp, bF, bU = C.BM.localToWorld(fr, CH.bm.p, CH.bm.F, CH.bm.U)
    bF = unit(bF); bU = bF and unit(sub(bU, scale(bF, dot(bF, bU))))
    if bF and bU then return bp, bF, bU end
    return nil
end

-- Velocidad del punto que se sigue: la de este fotograma y la de los dos anteriores (la de la camara, C.camObs, se mide entre esos
-- mismos: v0.11.7). Con otra referencia que en el fotograma anterior (avion / centro del grupo) no hay velocidad (v0.11.6: el salto
-- entre los dos lanzaba la camara al encender o apagar la orbita de grupo).
local function pointVel(OP, dt)
    local tv = nil
    local ref = (CH.orbit and CH.mode ~= 'onboard') and 'grupo' or 'avion'
    if CH.otr and CH.prevRef then ref = CH.prevRef end    -- paso a / desde la orbita de grupo: el punto no salta
    if CH.prevOP and CH.prevId == CH.id and CH.prevRef == ref and dt > 0 then tv = scale(sub(OP, CH.prevOP), 1 / dt) end
    CH.prevOP, CH.prevId, CH.prevRef = { x = OP.x, y = OP.y, z = OP.z }, CH.id, ref
    local tvPrev = CH.tvLast
    CH.tvLast = tv
    return tv, tvPrev
end

-- Viaje en los ejes del avion (onboard, v0.11.7): en linea recta respecto a el, saliendo con la velocidad que la camara llevaba
-- respecto a el. Se usa si la camara sale a menos de LOCAL_MAX m del avion y el fotograma anterior ya era onboard en el mismo avion.
local function armLocal(B)
    B.loc = false
    local h = CH.hist and CH.hist.cur
    local MO = C.motion
    if not (CH.bm and CH.curFr and MO and h and h.fr and h.id == CH.id and C.BM.worldToLocal) then return end
    local d = sub(h.p, h.fr.p)
    if dot(d, d) >= LOCAL_MAX * LOCAL_MAX then return end
    local lp, lF, lU = C.BM.worldToLocal(h.fr, h.p, h.F, h.U)
    local v, w = nil, nil
    local hp = CH.hist.prev
    if hp and hp.fr and hp.id == CH.id and h.t > hp.t and h.t - hp.t < 0.2 then
        local pp, pF, pU = C.BM.worldToLocal(hp.fr, hp.p, hp.F, hp.U)
        v = scale(sub(lp, pp), 1 / (h.t - hp.t))
        w = scale(MO.qlog(MO.qmul(quat(lF, lU), MO.qconj(quat(pF, pU)))), 1 / (h.t - hp.t))
    end
    B.lt = MO.travel({ p = lp, q = quat(lF, lU), v = v, w = w }, { p = CH.bm.p, q = quat(CH.bm.F, CH.bm.U) }, B.dur, h.t)
    B.loc = true
end
local function stepLocal(B, now)
    local MO = C.motion
    local lp, lq, done = MO.step(B.lt, { p = CH.bm.p, q = quat(CH.bm.F, CH.bm.U) }, now)
    local lF, lU = axes(lq)
    local wp, wF, wU = C.BM.localToWorld(CH.curFr, lp, lF, lU)
    wF = unit(wF); wU = wF and unit(sub(wU, scale(wF, dot(wF, wU))))
    if done then CH.blend = nil end
    if wF and wU then return wp, wF, wU end
    return nil
end

-- Viaje en los ejes del mundo (al encender la vista, al cambiar de avion, entre persecucion y onboard lejos): la posicion va al
-- punto de la vista en B.dur; la orientacion, a mirar al punto en la cuarta parte (o, a una camara del avion, a la suya en todo el
-- viaje). Sin la velocidad del punto todavia, ese fotograma la camara sigue como iba (devuelve 'wait').
local function stepWorld(B, now, dt, p, F, U, OP, upRef, tv, tvPrev)
    local MO = C.motion
    if not B.mo then
        if not tv then
            local cam, v = readCam(), nil
            if C.camObs then v = C.camObs.vel(now) end
            local fdt = (dt > 0 and dt) or (C.camObs and C.camObs.dt) or 0     -- al encenderla, dt es 0: el del fotograma
            if cam and v and fdt > 0 then setCam(add3(cam.p, scale(v, fdt)), cam.F, cam.U); C.lastApplied = nil; return 'wait' end
            return 'none'
        end
        -- desde la pose y la velocidad de la camara de ahora (el fotograma de espera la ha podido mover)
        local cam = readCam()
        if cam then B.p, B.F, B.U = cam.p, cam.F, cam.U end
        local fdt = nil
        if C.camObs then B.v, B.w, fdt = C.camObs.vel(now) end
        local t0 = now - (fdt or 0)
        -- el desfase de partida es respecto al punto de la vista en t0 (un fotograma antes)
        B.mo = MO.travel({ p = B.p, q = quat(B.F, B.U), v = B.v }, { p = sub(p, scale(tv, now - t0)), q = quat(F, U), v = tvPrev or tv }, B.dur, t0)
        -- a donde mirar al salir: al punto en t0, como el destino de la posicion (v0.11.6: con el de ahora salia girada)
        local Fl0 = unit(sub(sub(OP, scale(tv, now - t0)), B.p)) or F
        local Ul0 = unit(sub(upRef, scale(Fl0, dot(Fl0, upRef)))) or UP
        if CH.bm then Fl0, Ul0 = F, U end                    -- a una camara del avion: gira a su orientacion en todo el viaje
        B.fixedRot = CH.bm ~= nil
        local tw = nil                                       -- giro del destino al salir: el del avion en sus camaras (v0.11.6)
        if B.fixedRot then tw = attitudeRate() end
        B.mr = MO.travel({ p = B.p, q = quat(B.F, B.U), w = B.w }, { p = B.p, q = quat(Fl0, Ul0), w = tw }, B.fixedRot and B.dur or B.dur * 0.25, t0)
    end
    local pc, _, done = MO.step(B.mo, { p = p, q = quat(F, U) }, now)
    local Fl = unit(sub(OP, pc))
    if B.fixedRot and CH.bm then
        local _, q = MO.step(B.mr, { p = pc, q = quat(F, U) }, now)
        F, U = axes(q)
    elseif Fl then
        local Ul = unit(sub(upRef, scale(Fl, dot(Fl, upRef)))) or UP
        local _, q = MO.step(B.mr, { p = pc, q = quat(Fl, Ul) }, now)
        F, U = axes(q)
    end
    if done then CH.blend = nil end
    return pc, F, U
end

-- Nivelado (boton de nivelar, v0.11.4): en onboard la camara sigue en su sitio del avion, pero con el horizonte recto (alabeo y, si
-- se pide, cabeceo a 0). Entra y sale suavizado (level.smoothing). En persecucion no hace falta.
local function applyLevel(dt, F, U)
    local lc = (CH.bm and C.free and C.free.level) and C.free.level() or 0
    local want = lc > 0
    if want then CH.lvlCode = lc end
    local ls = tonumber(C.cfg.level and C.cfg.level.smoothing) or 0
    local aL = ls > 0 and (1 - math.exp(-dt / ls)) or 1
    local w = (CH.lvlW or 0) + ((want and 1 or 0) - (CH.lvlW or 0)) * aL
    if not want and w < 0.002 then w = 0 end
    CH.lvlW = w
    if not (w > 0 and CH.bm and C.motion) then return F, U end
    local code = CH.lvlCode or 0
    local F2 = F
    if code % 2 == 1 then F2 = unit({ x = F.x, y = 0, z = F.z }) or F end      -- cabeceo a 0
    local U2
    if code >= 2 then U2 = unit(sub(UP, scale(F2, dot(F2, UP)))) end            -- alabeo a 0
    if not U2 then U2 = unit(sub(U, scale(F2, dot(F2, U)))) end
    if not U2 then return F, U end
    local MO = C.motion
    local q0 = quat(F, U)
    local r = MO.qlog(MO.qmul(quat(F2, U2), MO.qconj(q0)))
    local Fq, Uq = axes(MO.qnorm(MO.qmul(MO.qexp(scale(r, w)), q0)))
    if Fq and Uq then return Fq, Uq end
    return F, U
end

-- Orbita libre (v0.14.0): la camara se lleva lo que se ha movido el punto de referencia desde el fotograma anterior; los ejes los
-- aplica despues freecam.lua (el director lo llama si esto devuelve 'carry'). Al pasar de avion a grupo (o al reves) ese fotograma se
-- lleva lo que se movio el avion. Un salto (mas de 500 m en un fotograma, otro avion) no se arrastra.
local function freeOrbit(Pm, OP, dt, now)
    pointVel(OP, dt)                          -- la velocidad del punto sigue al dia (para el viaje al salir de la orbita libre)
    local cam = readCam()
    if not cam then return false end
    CH.hand = cam.hand
    local ref, fp = refKey(), CH.fprev
    local d = nil
    if fp and fp.ref == ref then d = sub(OP, fp.p)
    elseif fp and fp.id == CH.id and fp.pm then d = sub(Pm, fp.pm) end
    if d then
        -- un salto no se arrastra: mas de 1500 m/s (tras un tiron largo de DCS el avion se ha movido mucho, pero en ese tiempo)
        local lim = 1500 * math.max(now - (fp.t or now), 0.05)
        if dot(d, d) < lim * lim and dot(d, d) > 0 then
            setCam(add3(cam.p, d), cam.F, cam.U)
            if C.free and C.free.carry then C.free.carry(d) end
        end
    end
    CH.fprev = { ref = ref, id = CH.id, t = now, p = { x = OP.x, y = OP.y, z = OP.z }, pm = { x = Pm.x, y = Pm.y, z = Pm.z } }
    CH.refP = { x = OP.x, y = OP.y, z = OP.z }
    CH.hist = nil
    return 'carry'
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
    local Pm, OP = followPoint(o, now, dt)
    -- (con corte, CH.ofSnap: un fotograma en la pose de la orbita y desde ahi libre)
    if CH.mode == 'ofree' and not CH.blend and not CH.ofSnap then return freeOrbit(Pm, OP, dt, now) end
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
        if mode ~= 'onboard' then CH.bm = nil end
        follow(e, mode == 'onboard' and 'onboard elegido' or (mode == 'ofree' and 'orbita libre elegida' or 'persecucion elegida'), now)
        return 'ok'
    end
    if mode ~= CH.mode then CH.setMode(mode, now); return 'ok' end
    if mode == 'onboard' and vi then return 'goto' end
    return 'ok'
end
return CH
end
