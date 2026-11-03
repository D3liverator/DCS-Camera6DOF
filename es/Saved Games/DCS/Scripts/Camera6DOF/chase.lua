-- Camera6DOF - chase.lua   (entorno Export)
-- Hecho por Deliverator. Se puede redistribuir citando la autoria; no se permite su uso comercial sin contacto previo con el autor.
-- Vista de avion propia (paso 2 de dev/PLAN.md): dentro de la camara libre (F11), la camara sigue a una aeronave leyendo su
-- posicion (LoGetObjectById), sin usar F2 ni Ctrl der.+F2. Se coloca a chase.distance metros, chase.elevation grados por encima y
-- chase.azimuth grados alrededor del avion (180 = detras), en sus ejes de rumbo (frame 'heading'), en los ejes del mundo ('world')
-- o en los del avion con su alabeo ('attitude'), con un retraso suave (chase.lag) y mirandolo siempre. Con los ejes: giro =
-- orbitar, cabeceo = subir / bajar el angulo, adelante = acercarse / alejarse.
-- Se enciende con la funcion 'chase' (bit 16 de los modos de Camera6DOF_Set); 'next' / 'prev' pasan al grupo siguiente / anterior
-- (orden natural de los nombres) y 'leader' al lider del grupo (Camera6DOF_Chase). Al empezar y al cambiar de avion, la camara
-- viaja suave (duracion de view_transition). Un marcador, un salto de grupo o salir de F11 la apagan.
return function(C)
local vec = C.vec
local dot, cross, scale, sub, add3, unit, finiteVec = vec.dot, vec.cross, vec.scale, vec.sub, vec.add3, vec.unit, vec.finiteVec
local quat, axes, slerp = vec.quat, vec.axes, vec.slerp
local CH = { on = false, wantPrev = false, id = nil, group = nil, unit = nil, az = 0, el = 0, dist = 0, off = nil, blend = nil,
             lastT = nil, cur = { fwd = 0, pan = 0, tilt = 0 }, hand = 1, logs = 0 }
local UP = { x = 0, y = 1, z = 0 }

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
    if not (F and U and finiteVec(p)) then return false end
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
    local m = o.PositionAsMatrix
    local Fw = (type(m) == 'table' and finiteVec(m.x)) and m.x or nil
    if not Fw then
        local h = tonumber(o.Heading) or 0
        Fw = { x = math.cos(h), y = 0, z = math.sin(h) }
    end
    if fr == 'world' then return { x = 1, y = 0, z = 0 }, { x = 0, y = 0, z = 1 }, UP end
    if fr == 'attitude' and type(m) == 'table' and finiteVec(m.y) then
        local f = unit(Fw); local u = f and unit(sub(m.y, scale(f, dot(f, m.y))))
        if f and u then return f, cross(f, u), u end
    end
    local fh = unit({ x = Fw.x, y = 0, z = Fw.z }) or { x = 1, y = 0, z = 0 }
    return fh, cross(fh, UP), UP
end
-- desplazamiento de la camara respecto al avion para az / el / dist
local function offsetFor(o)
    local f, r, u = frameOf(o)
    local az, el = math.rad(CH.az), math.rad(CH.el)
    local hor = add3(scale(f, math.cos(az)), scale(r, math.sin(az)))
    return add3(scale(hor, math.cos(el) * CH.dist), scale(u, math.sin(el) * CH.dist)), u
end
local function smooth(x) x = math.max(0, math.min(1, x)); return x * x * (3 - 2 * x) end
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
    C.hookSend('ch', CH.on and ('1 ' .. (tostring(CH.group):gsub('[\t\r\n]', ' ')) .. '\t' .. (tostring(CH.unit or ''):gsub('[\t\r\n]', ' '))) or '0')
end
-- empieza a seguir a e (o cambia a e): viaje suave desde la pose actual
local function follow(e, why, now)
    local cam = readCam()
    CH.id, CH.group, CH.unit = e.id, groupOf(e.o), e.o.UnitName or e.o.Name
    CH.flt = nil
    local off = offsetFor(e.o)
    CH.off = off
    local dest = add3(e.o.Position, off)
    if cam then
        CH.hand = cam.hand
        local d = math.sqrt(dot(sub(dest, cam.p), sub(dest, cam.p)))
        local dur = blendDur(d)
        CH.blend = dur > 0 and { p = cam.p, F = cam.F, U = cam.U, t0 = now, dur = dur } or nil
        log(string.format('%s: %s (%s), %.0f m, %s', why, tostring(CH.group), tostring(CH.unit), d, dur > 0 and string.format('viaje de %.1f s', dur) or 'de golpe'))
    else
        CH.blend = nil
        log(string.format('%s: %s (%s)', why, tostring(CH.group), tostring(CH.unit)))
    end
    notify()
end
function CH.stop(why)
    if not CH.on then return end
    CH.on, CH.blend, CH.off, CH.lastT = false, nil, nil, nil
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
    -- desde fuera de F11 (avion siguiente / anterior en F2 o en la cabina): el lider que se eligio, si es reciente
    local pend = CH.pend
    CH.pend = nil
    if pend and now - pend.t < 5 then for _, x in ipairs(list) do if x.id == pend.id then e = x end end end
    local tid = C.BM and C.BM.trackSeed and C.BM.trackSeed()
    if not e and tid then for _, x in ipairs(list) do if x.id == tid then e = x end end end
    if not e and cam then e = lookedAt(cam, list) end
    if not e then log('no hay ningun avion delante de la camara (a menos de 20 km)'); C.hookSend('ch', '0'); return end
    CH.on = true
    CH.az, CH.el, CH.dist = cfg.azimuth, cfg.elevation, cfg.distance
    CH.cur.fwd, CH.cur.pan, CH.cur.tilt = 0, 0, 0
    CH.lastT = now
    follow(e, 'ACTIVADA', now)
end
-- bit 16 de los modos: se enciende en el flanco de subida (si Export la apaga, el hook deja de pedirla)
function CH.set(want, now)
    if want and not CH.wantPrev then pcall(CH.start, now or C.now()) end
    if not want and CH.wantPrev then CH.stop('boton') end
    CH.wantPrev = want
end
function CH.active() return CH.on end
-- 'next' / 'prev': grupo siguiente / anterior en orden natural de los nombres (a su lider); 'leader': lider del grupo actual
function CH.command(op, now)
    now = now or C.now()
    if op == 'f2next' or op == 'f2prev' then
        -- desde F2: se elige el lider del grupo siguiente / anterior al avion de la F2; el hook pasa a F11 y enciende la vista de
        -- avion, que empieza en el (viaje suave desde la pose de la F2)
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
                local j = cur + (op == 'f2prev' and -1 or 1)
                if j > #groups then j = 1 elseif j < 1 then j = #groups end
                tg = groups[j].g
            end
        end
        local e = tg and leaderOf(list, tg)
        if e then
            CH.pend = { id = e.id, t = now }
            log(string.format('desde F2 (%s): de %s al lider de %s (%s)', op == 'f2prev' and 'anterior' or 'siguiente', tostring(g), tostring(tg), tostring(e.o.UnitName)))
            if C.trans and C.trans.skipEntry then pcall(C.trans.skipEntry, 3) end     -- la entrada en F11 que viene no vuelve a la F11 de antes
        else
            log('desde F2: no encuentro el avion de la vista')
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
-- un paso (cada fotograma, si esta activa). ax = ejes del hook (fwd, pan, tilt de -1 a 1)
function CH.step(now, ax)
    if not CH.on then return false end
    local o = getObj(CH.id)
    if not o then CH.stop('el avion ya no esta'); return false end
    local cfg = C.cfg.chase
    -- Posicion del avion. La camara de este fotograma se dibuja con el avion del siguiente: con chase.predict se usa la posicion
    -- prevista para ese fotograma (C.ahead, export.lua) y la camara va rigida con el avion. chase.stabilize (v0.8.1, filtro
    -- alfa-beta por fotograma: 0 = tal cual, 1 = muy suave) queda para probar; con la prediccion debe ir a 0.
    local Pm = o.Position
    if cfg.predict and C.ahead then Pm = C.ahead('ch:' .. tostring(CH.id), Pm) or Pm end
    local s = math.max(0, math.min(1, tonumber(cfg.stabilize) or 0))
    local f = CH.flt
    if s <= 0 then
        CH.flt = nil
    elseif not f then
        CH.flt = { p = { x = Pm.x, y = Pm.y, z = Pm.z }, v = nil, last = { x = Pm.x, y = Pm.y, z = Pm.z } }
    else
        local al = 1 - 0.92 * s
        local be = al * al / (2 - al)
        if not f.v then f.v = sub(Pm, f.last) end
        local pred = add3(f.p, f.v)
        local r = sub(Pm, pred)
        if dot(r, r) > 2500 then                                   -- salto de mas de 50 m: de cero
            f.p, f.v = { x = Pm.x, y = Pm.y, z = Pm.z }, sub(Pm, f.last)
        else
            f.p = add3(pred, scale(r, al))
            f.v = add3(f.v, scale(r, be))
        end
        f.last = { x = Pm.x, y = Pm.y, z = Pm.z }
    end
    local OP = CH.flt and CH.flt.p or Pm
    local dt = CH.lastT and math.max(0, math.min(0.1, now - CH.lastT)) or 0
    CH.lastT = now
    -- ejes, con el suavizado general
    local a = (C.cfg.smoothing > 0) and (1 - math.exp(-dt / C.cfg.smoothing)) or 1
    for _, k in ipairs({ 'fwd', 'pan', 'tilt' }) do CH.cur[k] = CH.cur[k] + ((ax and ax[k] or 0) - CH.cur[k]) * a end
    CH.az = CH.az + CH.cur.pan * cfg.orbit_rate * dt
    if CH.az > 180 then CH.az = CH.az - 360 elseif CH.az < -180 then CH.az = CH.az + 360 end
    CH.el = math.max(-80, math.min(80, CH.el + CH.cur.tilt * cfg.orbit_rate * dt))
    CH.dist = math.max(cfg.min_distance, math.min(cfg.max_distance, CH.dist * math.exp(-CH.cur.fwd * cfg.zoom_rate * dt)))
    -- desplazamiento con retraso: la camara va con el avion y los giros del avion le llegan suavizados
    local want, upRef = offsetFor(o)
    if not CH.off or cfg.lag <= 0 then CH.off = want
    else
        local k = 1 - math.exp(-dt / cfg.lag)
        CH.off = add3(CH.off, scale(sub(want, CH.off), k))
    end
    local p = add3(OP, CH.off)
    local F = unit(sub(OP, p))
    if not F then return false end
    local U = unit(sub(upRef, scale(F, dot(F, upRef)))) or UP
    local B = CH.blend
    if B then
        local u = B.dur > 0 and (now - B.t0) / B.dur or 1
        if u >= 1 then
            CH.blend = nil
        else
            local e = smooth(u)
            p = add3(scale(B.p, 1 - e), scale(p, e))
            local Fl = unit(sub(OP, p))
            if Fl then
                local Ul = unit(sub(upRef, scale(Fl, dot(Fl, upRef)))) or UP
                F, U = axes(slerp(quat(B.F, B.U), quat(Fl, Ul), smooth(u / 0.25)))
            end
        end
    end
    setCam(p, F, U)
    C.lastApplied = nil
    return true
end
function CH.info() return CH.on, CH.group, CH.unit end
return CH
end
