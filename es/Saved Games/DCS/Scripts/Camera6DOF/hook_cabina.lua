-- Camera6DOF: modo cabina (v0.17.0). Modulo del hook (lo carga Camera6DOF-hook.lua con hookModule).
--
-- Con el boton "Cabina" (Touch Portal: Produccion -> Tomar Cabina; o views.cockpit) la camara de la cabina (F1) del avion propio se
-- mueve con los seis ejes, como en la orbita libre. Al llegar donde DCS ya no deja mover la cabeza (por ejemplo, delante del
-- parabrisas), pasa sola a F11 en orbita libre del mismo avion con la camara en el mismo sitio; al volver hacia la cabina, regresa a
-- F1 con la cabeza donde estaba la camara.
--
-- Lo que dijeron las sondas (v0.16.3 a v0.16.9, A-10C II, un jugador; en el CHANGELOG):
--   - en la cabina LoSetCameraPosition no mueve la cabeza de sitio; los comandos del head tracker "Normed" (los de TrackIR) si:
--     iHeadTrackerPosX/Y/ZNormed (posicion) y iHeadTrackerYaw/Pitch/RollNormed (giro), los seis a la vez y sin bloquearse;
--   - la posicion es lineal y sin tope al pasar de 1: la escala es la de limits_6DOF del avion (A-10C: 0,6 / 0,3 / 0,25 m por
--     unidad; X positivo = atras, Y = arriba, Z positivo = izquierda). Hacia delante DCS para la cabeza a ~1,3 m (A-10C);
--   - giros: guinada ~178, cabeceo ~-120 (desde el cabeceo por defecto de la cabeza), alabeo ~-90 grados por unidad;
--   - LoSetCommand(iCommandViewFreeJump) pasa a F11 en 1 fotograma con la camara en el mismo sitio; iCommandViewCockpit vuelve en 1.
-- Como la escala cambia con cada avion, al empezar se mide (calibracion: cada eje un poco, unos 0,3 s). En multijugador solo vale
-- la cabina del avion propio (DCS no deja ver la de otros).
return function(H)
local CB = { on = false, phase = nil }
H.CB = CB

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
local function clamp(v, a, b) if v < a then return a elseif v > b then return b end return v end

-- ejes del avion: igual que matFrame / objFrame de bm_world.lua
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
        if U then U = add(sc(U, math.cos(b)), sc(cross(F, U), math.sin(b))) end
    end
    if not F or not U then return nil end
    return { p = o.Position, x = F, y = U, z = cross(F, U) }
end
local function toL(fr, v) return { x = dot(v, fr.x), y = dot(v, fr.y), z = dot(v, fr.z) } end
local function toW(fr, l) return add(add(sc(fr.x, l.x), sc(fr.y, l.y)), sc(fr.z, l.z)) end
-- giro de la camara respecto al avion (grados): guinada (+ = derecha), cabeceo (+ = arriba), alabeo
local function angles(fr, c)
    local F, U = toL(fr, c.x), toL(fr, c.y)
    local yaw = math.deg(math.atan2(F.z, F.x))
    local pitch = math.deg(math.asin(clamp(F.y, -1, 1)))
    local R = unit(cross(F, { x = 0, y = 1, z = 0 }))
    local roll = 0
    if R then roll = math.deg(math.atan2(dot(U, R), dot(U, cross(R, F)))) end
    return yaw, pitch, roll
end
-- ejes (en el avion) de una camara con esos giros
local function axesOf(yaw, pitch, roll)
    local y, p, r = math.rad(yaw), math.rad(pitch), math.rad(roll)
    local F = { x = math.cos(p) * math.cos(y), y = math.sin(p), z = math.cos(p) * math.sin(y) }
    local R = unit(cross(F, { x = 0, y = 1, z = 0 })) or { x = 0, y = 0, z = 1 }
    local U0 = cross(R, F)
    local U = add(sc(U0, math.cos(r)), sc(R, math.sin(r)))
    return F, U, cross(F, U)
end

local function objById(id)
    local o = call('LoGetObjectById', id)
    if type(o) == 'table' then return o end
    local list = call('LoGetWorldObjects')
    return type(list) == 'table' and list[id] or nil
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

local A = nil
local function aid(name)
    if not A then local t = H.getActions and H.getActions(); A = type(t) == 'table' and t or {} end
    local v = A[name]; return type(v) == 'number' and v or nil
end
-- los seis comandos: posicion (adelante, arriba, derecha) y giro (guinada, cabeceo, alabeo)
local AX = {
    { key = 'px', cmd = 'iHeadTrackerPosXNormed', d = 0.05, k0 = -0.5 },
    { key = 'py', cmd = 'iHeadTrackerPosYNormed', d = 0.1, k0 = 0.3 },
    { key = 'pz', cmd = 'iHeadTrackerPosZNormed', d = 0.1, k0 = -0.25 },
    { key = 'yaw', cmd = 'iHeadTrackerYawNormed', d = 0.02, k0 = 178 },
    { key = 'pitch', cmd = 'iHeadTrackerPitchNormed', d = 0.02, k0 = -120 },
    { key = 'roll', cmd = 'iHeadTrackerRollNormed', d = 0.02, k0 = -90 },
}
local function send(vals)
    for _, a in ipairs(AX) do
        local id = aid(a.cmd)
        if id then call('LoSetCommand', id, vals[a.key] or 0) end
    end
end
local function zeros() return { px = 0, py = 0, pz = 0, yaw = 0, pitch = 0, roll = 0 } end
local function msg(text, sec) pcall(H.overlay, text, sec or 3, true) end

-- pose medida de la cabeza en el avion: posicion y giros
local function measure(fr, cam)
    local L = toL(fr, sub(cam.p, fr.p))
    local y, p, r = angles(fr, cam)
    return { px = L.x, py = L.y, pz = L.z, yaw = y, pitch = p, roll = r }
end
local function adiff(a, b) local d = (a - b) % 360; if d > 180 then d = d - 360 end; return d end
local function offs(m, z)   -- lo medido menos la cabeza neutra (comandos a 0)
    return { px = m.px - z.px, py = m.py - z.py, pz = m.pz - z.pz, yaw = adiff(m.yaw, z.yaw), pitch = m.pitch - z.pitch, roll = adiff(m.roll, z.roll) }
end

function CB.stop(why, keepOut)
    if not CB.on then return end
    if CB.phase ~= 'out' then send(zeros()) end
    H.log('modo cabina: apagado (' .. tostring(why) .. ')')
    CB.on, CB.phase, CB.pend = false, nil, nil
    if not keepOut then msg('Camera6DOF: modo cabina apagado', 2) end
end

-- boton "Cabina": alterna. Fuera de la cabina entra antes (iCommandViewCockpit)
function H.cockpitTake()
    local now = DCS.getRealTime()
    if CB.on then CB.stop('boton'); return end
    if not (aid('iHeadTrackerPosXNormed') and aid('iHeadTrackerYawNormed')) then
        H.log('modo cabina: DCS no tiene los comandos del head tracker (iHeadTracker*Normed)')
        msg('Camera6DOF: modo cabina no disponible (faltan los comandos del head tracker)', 5)
        return
    end
    CB.on, CB.phase, CB.t0 = true, 'enter', now
    if H.viewKind() ~= 'none' then
        local id = aid('iCommandViewCockpit')
        if id then call('LoSetCommand', id) end
        H.log('modo cabina: se entra en la cabina (iCommandViewCockpit)')
    end
    H.log('modo cabina: encendido')
end

-- cabina: el avion mas cercano a la camara a menos de 12 m
local function cockpitObj(cam)
    local o, d, id = nearest(cam)
    if o and d and d < 12 then return o, id end
    return nil
end

local function startCal(now, id, fr, cam)
    CB.id = id
    CB.phase, CB.cal = 'cal', { i = 0, step = 'zero', n = 0, t = now }
    CB.K = {}
    send(zeros())
end

-- calibracion: para cada eje, comando pequeno y se mide cuanto se mueve (con el retraso que tenga); despues a 0
local function calFrame(now, fr, cam)
    local C_ = CB.cal
    C_.n = C_.n + 1
    if C_.step == 'zero' then
        send(zeros())
        if C_.n >= 3 then
            CB.zero = measure(fr, cam)
            C_.step, C_.i, C_.n = 'go', 1, 0
        end
        return
    end
    local a = AX[C_.i]
    if C_.step == 'go' then
        if C_.n == 1 then local v = zeros(); v[a.key] = a.d; send(v) end
        local m = offs(measure(fr, cam), CB.zero)[a.key]
        if math.abs(m) > math.abs(a.k0 * a.d) * 0.2 or C_.n >= 5 then
            if math.abs(m) > 1e-4 then
                CB.K[a.key] = m / a.d
                CB.lag = math.max(CB.lag or 1, C_.n - 1)
            else
                CB.K[a.key] = a.k0
                H.log('modo cabina: el eje ' .. a.cmd .. ' no se mueve al medirlo; se usa ' .. a.k0)
            end
            send(zeros())
            C_.step, C_.n = 'back', 0
        end
        return
    end
    -- 'back': esperar a que vuelva a la cabeza neutra
    if C_.n >= 2 then
        C_.i = C_.i + 1
        if C_.i > #AX then
            local K = CB.K
            H.log(string.format('modo cabina: escala del avion (por unidad): adelante %.3f m, arriba %.3f m, derecha %.3f m, guinada %.1f, cabeceo %.1f, alabeo %.1f grados; retraso %d fotograma(s)',
                K.px, K.py, K.pz, K.yaw, K.pitch, K.roll, CB.lag or 1))
            CB.want = { px = CB.zero.px, py = CB.zero.py, pz = CB.zero.pz, yaw = CB.zero.yaw, pitch = CB.zero.pitch, roll = CB.zero.roll }
            CB.cur, CB.hist, CB.bad, CB.lastT = { fwd = 0, up = 0, right = 0, pan = 0, tilt = 0, roll = 0 }, {}, 0, now
            CB.phase = 'pit'
            msg('Camera6DOF: modo cabina (los ejes mueven la camara; fuera del alcance de la cabeza pasa a la orbita libre)', 3)
        else
            C_.step, C_.n = 'go', 0
        end
    end
end

-- comandos para una pose (en el avion) con la escala medida
local function cmdsFor(w)
    local K, z = CB.K, CB.zero
    return {
        px = (w.px - z.px) / K.px, py = (w.py - z.py) / K.py, pz = (w.pz - z.pz) / K.pz,
        yaw = adiff(w.yaw, z.yaw) / K.yaw, pitch = (w.pitch - z.pitch) / K.pitch, roll = adiff(w.roll, z.roll) / K.roll,
    }
end

local function goOut(now, fr, cam, m)
    CB.phase, CB.outT = 'out', now
    CB.outL = { p = toL(fr, sub(cam.p, fr.p)), x = toL(fr, cam.x), y = toL(fr, cam.y), z = toL(fr, cam.z or cross(cam.x, cam.y)) }
    local z = CB.zero
    CB.exitD = len({ x = m.px - z.px, y = m.py - z.py, z = m.pz - z.pz })
    H.log(string.format('modo cabina: la cabeza no pasa de ahi (%.2f m de su sitio): a F11 en orbita libre', CB.exitD))
    if H.sendBtn then H.sendBtn('cockpit_out', CB.id) end
end

local function pitFrame(now, fr, cam)
    local dt = clamp(now - (CB.lastT or now), 0, 0.1)
    CB.lastT = now
    local m = measure(fr, cam)
    -- sigue la cabeza a lo mandado (posicion; con el retraso medido) Si se queda atras 4 fotogramas: ahi DCS no la deja pasar
    local lag = CB.lag or 1
    local h = CB.hist
    local sent = h[#h - lag + 1]
    if sent then
        local e = 0
        for _, k in ipairs({ 'px', 'py', 'pz' }) do
            local d = math.abs((m[k] - CB.zero[k]) - sent[k] * CB.K[k])
            if d > e then e = d end
        end
        if e > 0.05 then CB.bad = CB.bad + 1 else CB.bad = 0 end
        if CB.bad >= 4 then goOut(now, fr, cam, m); return end
    end
    -- ejes del mod (suavizados como en F11) -> velocidad de la camara en sus propios ejes
    local T = H.targets
    local tgt = { fwd = T.forward or 0, up = T.up or 0, right = T.right or 0, pan = T.pan or 0, tilt = T.tilt or 0, roll = T.roll or 0 }
    local s = tonumber(H.cfg.smoothing) or 0
    local a = s > 0 and (1 - math.exp(-dt / s)) or 1
    for k, v in pairs(tgt) do CB.cur[k] = CB.cur[k] + (v - CB.cur[k]) * a end
    local c = CB.cur
    local ch = H.cfg.chase or {}
    local mv = (tonumber(ch.onboard_speed) or 1) * (H.BOOST and H.BOOST.move or 1) * (H.ADJ and H.ADJ.move or 1) * dt
    local tn = (tonumber(ch.onboard_turn) or 45) * (H.BOOST and H.BOOST.turn or 1) * (H.ADJ and H.ADJ.turn or 1) * dt
    local w = CB.want
    w.yaw = clamp(w.yaw + c.pan * tn, -179, 179)
    w.pitch = clamp(w.pitch + c.tilt * tn, -89, 89)
    w.roll = clamp(w.roll + c.roll * tn, -90, 90)
    local F, U, R = axesOf(w.yaw, w.pitch, w.roll)
    w.px = w.px + (F.x * c.fwd + U.x * c.up + R.x * c.right) * mv
    w.py = w.py + (F.y * c.fwd + U.y * c.up + R.y * c.right) * mv
    w.pz = w.pz + (F.z * c.fwd + U.z * c.up + R.z * c.right) * mv
    local v = cmdsFor(w)
    send(v)
    h[#h + 1] = v
    if #h > 8 then table.remove(h, 1) end
end

-- en F11 (orbita libre del motor): si la camara vuelve hacia la cabina, de nuevo a F1 con la cabeza donde esta la camara
local function outFrame(now, fr, cam)
    if H.viewKind() ~= 'free' then
        if now - CB.outT > 3 then CB.stop('no se pudo entrar en F11', true) end
        return
    end
    CB.inF11 = true
    -- hasta que el motor tiene la orbita libre (un fotograma despues de entrar en F11) la camara va con el avion desde aqui: si no, en
    -- vuelo se quedaria atras un fotograma (100 m/s = 1,7 m a 60 fps)
    if not (H.CHASE and H.CHASE.on) and now - CB.outT < 1 then
        if CB.outL then call('LoSetCameraPosition', { p = add(fr.p, toW(fr, CB.outL.p)), x = toW(fr, CB.outL.x), y = toW(fr, CB.outL.y), z = toW(fr, CB.outL.z) }) end
        return
    end
    if now - CB.outT < 0.5 then return end
    local m = measure(fr, cam)
    local z = CB.zero
    local d = len({ x = m.px - z.px, y = m.py - z.py, z = m.pz - z.pz })
    if d < CB.exitD - 0.1 then
        CB.want = m
        send(cmdsFor(m))                       -- la cabeza ya colocada antes de volver a la cabina
        CB.phase, CB.backT = 'back', now
        H.log(string.format('modo cabina: la camara vuelve a %.2f m de la cabeza: a la cabina', d))
    end
end

local function backFrame(now, fr, cam)
    send(cmdsFor(CB.want))
    if not CB.backSent then
        CB.backSent = true
        local id = aid('iCommandViewCockpit')
        if id then call('LoSetCommand', id) end
        return
    end
    if H.viewKind() == 'none' then
        CB.backSent, CB.inF11 = nil, nil
        CB.hist, CB.bad, CB.lastT = {}, 0, now
        for k in pairs(CB.cur) do CB.cur[k] = 0 end
        CB.phase = 'pit'
    elseif now - CB.backT > 2 then
        CB.backSent = nil
        CB.stop('no se pudo volver a la cabina', true)
    end
end

-- cada fotograma, despues del motor (Camera6DOF-hook.lua, onSimulationFrame)
function H.cockpitStep()
    if not CB.on then return end
    local now = DCS.getRealTime()
    local cam = call('LoGetCameraPosition')
    if not camOk(cam) then return end
    if CB.phase == 'enter' then
        if H.viewKind() == 'none' then
            local o, id = cockpitObj(cam)
            if o then startCal(now, id, frameOf(o), cam); H.log('modo cabina: cabina de ' .. tostring(o.Name) .. ' (id ' .. tostring(id) .. ')'); return end
        end
        if now - CB.t0 > 3 then
            CB.stop('no se encontro la cabina de un avion')
            msg('Camera6DOF: modo cabina: no se encontro la cabina (en multijugador, solo la de tu avion)', 4)
        end
        return
    end
    local o = objById(CB.id)
    local fr = frameOf(o)
    if not fr then CB.stop('el avion ya no esta', CB.phase == 'out'); return end
    if CB.phase == 'out' then outFrame(now, fr, cam); return end
    if CB.phase == 'back' then backFrame(now, fr, cam); return end
    -- en la cabina: si se sale a otra vista (o la camara ya no esta en el avion), se apaga
    if H.viewKind() ~= 'none' or len(sub(cam.p, fr.p)) > 40 then CB.stop('se ha cambiado de vista'); return end
    if CB.phase == 'cal' then calFrame(now, fr, cam); return end
    if CB.phase == 'pit' then pitFrame(now, fr, cam) end
end
function H.cockpitReset()
    CB.on, CB.phase, CB.pend, CB.backSent, CB.inF11 = false, nil, nil, nil, nil
    A = nil
end
-- otro boton de vista o de tomar la camara apaga el modo (en F11 la orbita libre sigue)
function H.cockpitOtherButton(name)
    if not CB.on or name == 'cockpit_out' then return end
    if name:sub(1, 5) == 'take_' or name:sub(1, 5) == 'view_' or name == 'bm_goto' or name == 'chase'
        or name == 'next_aircraft' or name == 'prev_aircraft' or name == 'bm_next' or name == 'bm_prev' then
        CB.stop('otro boton: ' .. name, CB.phase == 'out')
    end
end
H.CB = CB
end
