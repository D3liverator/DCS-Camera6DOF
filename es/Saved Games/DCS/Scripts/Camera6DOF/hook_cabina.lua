-- Camera6DOF: modo cabina (v0.17.0; v0.17.1 solo en la cabina, con topes; v0.17.3 topes por distancia; v0.17.4 topes en lo medido;
-- v0.21.0 salida a onboard). Modulo del hook (lo carga Camera6DOF-hook.lua).
--
-- Con el boton "Cabina" (Touch Portal: Produccion -> Tomar Cabina; o views.cockpit) la camara de la cabina (F1) del avion propio se
-- mueve con los seis ejes, como en la orbita libre. Donde DCS ya no deja mover la cabeza hay un tope. Con views.cockpit_exit (v0.21.0),
-- si se sigue empujando contra el tope, pasa a F11 en la vista onboard del mismo avion con la camara donde esta (gira con el avion,
-- como la cabina) y, cuando la camara vuelve a estar dentro de la caja de la cabina (con margen) y su giro y su zoom caben en la cabina,
-- vuelve a la cabina con la cabeza en ese sitio. (En la v0.17.0 pasaba a la orbita libre en cuanto la cabeza se quedaba atras, y al
-- girar la cabeza saltaba sin motivo: ahora solo con un tope ya medido y empujando contra el.)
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
-- grabador (v0.17.2): si el motor esta grabando, el modo cabina apunta lo suyo en la grabacion (lineas H, recorder.lua):
--   H ev <texto>   sucesos (encendido, calibracion, topes, apagado)
--   H c t ph | ax fwd up right pan tilt roll | w px py pz yaw pitch roll | c (comandos, mismo orden) | m (medido) | bm bt | v
--     t = DCS.getRealTime, ph = fase, ax = ejes del mod (-1..1, ya suavizados), w = pose pedida de la camara en el avion (m, grados),
--     c = valores mandados (iHeadTracker*Normed), m = pose medida, bm / bt = multiplicadores de velocidad, v = vista
local function rec()
    local C_ = H.EN and H.EN.env and rawget(H.EN.env, '__Camera6DOF_C')
    local R_ = C_ and C_.rec
    if R_ and R_.active and R_.active() and R_.note then return R_ end
    return nil
end
local function recEv(text) local R_ = rec(); if R_ then pcall(R_.note, 'ev ' .. text) end end
local function clog(text) H.log(text); recEv(text) end
local function f6(t) if not t then return '- - - - - -' end
    return string.format('%.4f %.4f %.4f %.3f %.3f %.3f', t.px or t.fwd or 0, t.py or t.up or 0, t.pz or t.right or 0, t.yaw or t.pan or 0, t.pitch or t.tilt or 0, t.roll or 0) end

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
    if CB.memDirty and CB.memSave then CB.memSave(DCS.getRealTime(), 'al apagar') end
    send(zeros())
    clog('modo cabina: apagado (' .. tostring(why) .. ')')
    CB.on, CB.phase, CB.pend, CB.req = false, nil, nil, nil
    if not keepOut then msg('Camera6DOF: modo cabina apagado', 2) end
end

-- boton "Cabina": alterna. Fuera de la cabina entra antes (iCommandViewCockpit)
function H.cockpitTake()
    local now = DCS.getRealTime()
    if CB.on then CB.stop('boton'); return end
    if not (aid('iHeadTrackerPosXNormed') and aid('iHeadTrackerYawNormed')) then
        clog('modo cabina: DCS no tiene los comandos del head tracker (iHeadTracker*Normed)')
        msg('Camera6DOF: modo cabina no disponible (faltan los comandos del head tracker)', 5)
        return
    end
    CB.on, CB.phase, CB.t0 = true, 'enter', now
    if H.viewKind() ~= 'none' then
        local id = aid('iCommandViewCockpit')
        if id then call('LoSetCommand', id) end
        clog('modo cabina: se entra en la cabina (iCommandViewCockpit)')
    end
    clog('modo cabina: encendido')
end

-- cabina: el avion mas cercano a la camara a menos de 12 m
local function cockpitObj(cam)
    local o, d, id = nearest(cam)
    if o and d and d < 12 then return o, id end
    return nil
end

local toPit
local function startCal(now, id, fr, cam)
    CB.id = id
    local o = objById(id)
    CB.type = o and type(o.Name) == 'string' and o.Name ~= '' and o.Name or nil
    CB.memDirty, CB.memT = false, now
    CB.phase, CB.cal = 'cal', { i = 0, step = 'zero', n = 0, t = now }
    CB.K = {}
    send(zeros())
end

-- v0.23.0: cabinas conocidas (hook_cabinas.lua). La caja se guarda en el convenio de limits_6DOF (respecto a la cabeza neutra; atras,
-- abajo y derecha negativos): x = adelante (px), y = arriba (py), z = izquierda (-pz)
local PK = { 'px', 'py', 'pz' }
local TOPE = { { 'atras', 'px', -1, 1 }, { 'delante', 'px', 1, 1 }, { 'abajo', 'py', -1, 1 }, { 'arriba', 'py', 1, 1 },
    { 'derecha', 'pz', 1, -1 }, { 'izquierda', 'pz', -1, -1 } }   -- nombre, eje, lado en lo medido, signo
local function scaleOk(e)
    if type(e) ~= 'table' then return false end
    for _, a in ipairs(AX) do local v = tonumber(e[a.key]); if not v or v ~= v or math.abs(v) < 1e-3 or math.abs(v) > 1e4 then return false end end
    return true
end
local function memSave(now, why)
    if not (CB.type and H.CBM and CB.K and CB.zero and CB.lim) then return end
    local z = CB.zero
    local e = { fecha = os.date('%Y-%m-%d %H:%M'), firma = H.CBM.sig(CB.type), escala = {}, retraso = CB.lag or 1,
        neutra = { px = z.px, py = z.py, pz = z.pz, yaw = z.yaw, pitch = z.pitch, roll = z.roll }, topes = {}, desfases = {} }
    for _, a in ipairs(AX) do e.escala[a.key] = CB.K[a.key] end
    for _, t in ipairs(TOPE) do local l = CB.lim[t[2]][t[3]]; if l then e.topes[t[1]] = (l - z[t[2]]) * t[4] end end
    for b, tb in pairs(CB.otab or {}) do
        if tb.px and tb.py and tb.pz then e.desfases[#e.desfases + 1] = { b, tb.px, tb.py, tb.pz } end
    end
    table.sort(e.desfases, function(a, b) return a[1] < b[1] end)
    local v = H.CBM.views(CB.type)
    if v then e.carpeta, e.views = v.label, v.text end
    if H.CBM.put(CB.type, e) then
        CB.memDirty, CB.memT = false, now
        H.log('cabinas: guardado ' .. CB.type .. ' (' .. tostring(why) .. ')')
    end
end
CB.memSave = memSave
-- a la cabina: estado inicial; con lo guardado del avion (st), los desfases y, si los limites no han cambiado desde que se midieron,
-- los topes (si no, se miden de nuevo)
function toPit(now, st)
    CB.want = { px = CB.zero.px, py = CB.zero.py, pz = CB.zero.pz, yaw = CB.zero.yaw, pitch = CB.zero.pitch, roll = CB.zero.roll }
    CB.cur, CB.hist, CB.anc, CB.lastT = { fwd = 0, up = 0, right = 0, pan = 0, tilt = 0, roll = 0 }, {}, {}, now
    CB.lim, CB.off, CB.otab, CB.mh = { px = {}, py = {}, pz = {} }, { px = 0, py = 0, pz = 0 }, {}, {}
    CB.phase = 'pit'
    if st then
        local n = 0
        for _, d in ipairs(type(st.desfases) == 'table' and st.desfases or {}) do
            local b, x, y, zz = tonumber(d[1]), tonumber(d[2]), tonumber(d[3]), tonumber(d[4])
            if b and x and y and zz then CB.otab[b] = { px = x, py = y, pz = zz }; n = n + 1 end
        end
        local N, z = type(st.neutra) == 'table' and st.neutra or {}, CB.zero
        local dn = math.sqrt(((tonumber(N.px) or 1e9) - z.px) ^ 2 + ((tonumber(N.py) or 1e9) - z.py) ^ 2 + ((tonumber(N.pz) or 1e9) - z.pz) ^ 2)
        local sig = H.CBM.sig(CB.type)
        local why
        if st.firma ~= sig then why = 'han cambiado Server.lua o el Views.lua del avion desde que se midieron'
        elseif dn > 0.03 then why = string.format('la cabeza neutra esta a %.2f m de la guardada', dn) end
        local nt = 0
        if not why and type(st.topes) == 'table' then
            for _, t in ipairs(TOPE) do
                local v = tonumber(st.topes[t[1]])
                if v then CB.lim[t[2]][t[3]] = z[t[2]] + v * t[4]; nt = nt + 1 end
            end
        end
        clog(string.format('modo cabina: %s: %d desfases de giro y %d topes guardados%s', CB.type, n, nt, why and (' (los topes se miden de nuevo: ' .. why .. ')') or ''))
    end
    memSave(now, st and 'al entrar' or 'calibrado')
    msg('Camera6DOF: modo cabina (los ejes mueven la camara)', 3)
end

-- calibracion: para cada eje, comando pequeno y se mide cuanto se mueve (con el retraso que tenga); despues a 0
local function calFrame(now, fr, cam)
    local C_ = CB.cal
    C_.n = C_.n + 1
    do local R_ = rec(); if R_ then pcall(R_.note, string.format('c %.3f cal | paso %s eje %s n %d | m %s', now, C_.step, tostring(C_.i), C_.n, f6(measure(fr, cam)))) end end
    if C_.step == 'zero' then
        send(zeros())
        if C_.n >= 3 then
            CB.zero = measure(fr, cam)
            C_.step, C_.i, C_.n = 'go', 1, 0
            -- v0.23.0: avion conocido: la escala guardada (no hace falta calibrar)
            local st = CB.type and H.CBM and H.CBM.get(CB.type)
            if st and scaleOk(st.escala) then
                CB.K = {}
                for _, a in ipairs(AX) do CB.K[a.key] = tonumber(st.escala[a.key]) end
                CB.lag = math.max(1, math.min(6, math.floor(tonumber(st.retraso) or 2)))
                clog('modo cabina: ' .. CB.type .. ' ya es conocido (Config\\Camera6DOF_Cabinas.lua): sin calibrar')
                toPit(now, st)
            end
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
                clog('modo cabina: el eje ' .. a.cmd .. ' no se mueve al medirlo; se usa ' .. a.k0)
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
            clog(string.format('modo cabina: escala del avion (por unidad): adelante %.3f m, arriba %.3f m, derecha %.3f m, guinada %.1f, cabeceo %.1f, alabeo %.1f grados; retraso %d fotograma(s)',
                K.px, K.py, K.pz, K.yaw, K.pitch, K.roll, CB.lag or 1))
            toPit(now, CB.type and H.CBM and H.CBM.get(CB.type))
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

-- Topes (v0.17.1; v0.17.3 por distancia; v0.17.4 en lo medido y con el desfase de los giros): donde DCS ya no deja mover la cabeza
-- la camara se queda ahi. DCS limita la cabeza a los limits_6DOF del avion (A-10C: arriba 0,1 m y abajo 0,3 m; delante y atras unos
-- 0,25-0,4 m; a los lados 0,25 m) DESPUES de sumar lo que la mueve el giro (los ojos van con el cuello y, mirando hacia atras, el
-- cuerpo se aparta: a 180 grados, 0,25 m a un lado y 0,15 m adelante). Por eso los topes se guardan en lo medido (fijos en la cabina)
-- y lo pedido se limita a tope - desfase (medido = pedido + desfase).
-- El desfase (CB.off) se sigue fuera de los topes, pero solo tan deprisa como lo puede mover el giro (6 mm por grado girado, y
-- 0,5 mm por fotograma sin girar); en un tope se toma el guardado para ese giro (casillas de 15 grados). Asi, si la cabeza no llega a
-- donde se pide, el desfase no se lo "come": la diferencia (pedido + desfase - medido) crece y, si pasa de 3 cm mientras lo pedido va
-- hacia alli y la cabeza avanza menos del 30 % de eso (3 fotogramas), hay un tope en ese sentido (en lo medido).
-- Un tope que no era se corrige solo: lo pedido puede pasar 2 cm del tope y, si la cabeza pasa de el, el tope se mueve con ella.
local GROW = 0.02
local function abin(m) return math.floor((m.yaw + 187.5) / 15) * 100 + math.floor((m.pitch + 97.5) / 15) end
local function rateTo(v, t, step) local d = t - v; if d > step then d = step elseif d < -step then d = -step end; return v + d end
local function checkStops(m)
    local h, lag = CB.hist, CB.lag or 1
    local cur = h[#h - lag + 1]                       -- lo pedido que ya deberia verse ahora
    local mh = CB.mh
    mh[#mh + 1] = m
    if #mh > 4 then table.remove(mh, 1) end
    local mp = mh[#mh - 1]
    local dang = mp and (math.abs(adiff(m.yaw, mp.yaw)) + math.abs(m.pitch - mp.pitch) + math.abs(adiff(m.roll, mp.roll))) or 0
    if not cur then return end
    local old = h[#h - lag - 2]                       -- lo pedido 3 fotogramas antes
    local m3 = (#mh >= 4) and mh[1] or nil
    local L, O = CB.lim, CB.off
    local b = abin(m)
    local tb = CB.otab[b]
    local step = 0.0005 + 0.006 * dang
    for _, k in ipairs(PK) do
        local lim, mk = L[k], m[k]
        if lim[1] and mk > lim[1] + 0.01 then lim[1] = mk; CB.memDirty = true end      -- la cabeza paso del tope: no era (o se movio con el giro)
        if lim[-1] and mk < lim[-1] - 0.01 then lim[-1] = mk; CB.memDirty = true end
        local e = cur.w[k] + O[k] - mk                             -- lo que la cabeza no ha llegado a hacer
        if math.abs(e) > 0.03 and old and m3 then
            local dir = e > 0 and 1 or -1
            local dW, dM = (cur.w[k] - old.w[k]) * dir, (mk - m3[k]) * dir
            -- v0.19.1: un tope esta siempre a su lado de la cabeza neutra (la caja de DCS la contiene) y a 5 cm como poco: con giros
            -- grandes (cabeceo -60 y guinada 120, grabacion del F/A-18C) salian topes al otro lado y la caja se cerraba (arriba y abajo
            -- a 6 mm: la cabeza no se podia mover en vertical)
            if dW > 0.002 and dM < 0.3 * dW and (mk - CB.zero[k]) * dir >= 0.05 then
                if not (lim[dir] and math.abs(lim[dir] - mk) < 0.01) then
                    clog(string.format('modo cabina: tope en %s %s a %.2f m de la cabeza neutra', k, dir > 0 and '+' or '-', math.abs(mk - CB.zero[k])))
                end
                lim[dir] = mk
                CB.memDirty = true
            end
        end
        -- desfase (medido - pedido): fuera de los topes, a la velocidad que lo puede mover el giro; en el tope, el guardado para este giro
        local atHi = lim[1] and mk >= lim[1] - 0.015
        local atLo = lim[-1] and mk <= lim[-1] + 0.015
        if not atHi and not atLo then
            local o = mk - cur.w[k]
            O[k] = rateTo(O[k], O[k] + (o - O[k]) * 0.3, step)
            if not tb then tb = {}; CB.otab[b] = tb; CB.memDirty = true end
            tb[k] = tb[k] and (tb[k] + (O[k] - tb[k]) * 0.3) or O[k]
        elseif tb and tb[k] then
            O[k] = rateTo(O[k], tb[k], step)
        end
    end
end
-- lo pedido, dentro de los topes (en lo medido, menos el desfase; con 2 cm de margen para ver si el tope se ha movido)
local function applyStops(w)
    for _, k in ipairs(PK) do
        local lim, o = CB.lim[k], CB.off[k]
        if lim[1] and w[k] > lim[1] - o + GROW then w[k] = lim[1] - o + GROW end
        if lim[-1] and w[k] < lim[-1] - o - GROW then w[k] = lim[-1] - o - GROW end
    end
end

-- v0.21.0: salida a onboard. Se suma lo que se empuja hacia fuera de un tope ya medido (lo pedido mas alla del tope, fotograma a
-- fotograma); desde la v0.21.4 se sale en cuanto llega al tope (EXIT_PUSH = 0).
local EXIT_PUSH, BACK_IN = 0, 0.06
local function poseArg(fr, cam)
    local L = toL(fr, sub(cam.p, fr.p))
    local F, U = toL(fr, cam.x), toL(fr, cam.y)
    -- v0.21.3: y los ejes suavizados, para que la vista onboard siga con la misma inercia
    local c = CB.cur or {}
    return string.format('%d,%.4f,%.4f,%.4f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f', CB.id, L.x, L.y, L.z, F.x, F.y, F.z, U.x, U.y, U.z,
        c.fwd or 0, c.up or 0, c.right or 0, c.pan or 0, c.tilt or 0, c.roll or 0)
end
local function goOut(now, fr, cam, k, dir)
    if CB.memDirty then memSave(now, 'al salir') end
    CB.phase, CB.outT, CB.outChase = 'out', now, false
    CB.outL = { p = toL(fr, sub(cam.p, fr.p)), x = toL(fr, cam.x), y = toL(fr, cam.y), z = toL(fr, cam.z or cross(cam.x, cam.y)) }
    local okF, fov = pcall(DCS.getCurrentFOV)
    CB.outFov = okF and tonumber(fov) or nil
    if k then clog(string.format('modo cabina: se empuja contra el tope %s %s: a F11 en onboard', k, dir > 0 and '+' or '-'))
    else clog('modo cabina: salir a mano (control remoto): a F11 en onboard') end
    local id = aid('iCommandViewFreeJump')
    if id then call('LoSetCommand', id) end
    -- v0.21.2: la cabeza a cero al pasar a F11. Grabaciones v0.21.0/1: los primeros ~8 fotogramas de F11 DCS no hace caso de
    -- LoSetCameraPosition y pone la camara en la de la cabina MAS otra vez el desplazamiento de la cabeza (a ~1 m): con los Normed a
    -- cero (2 fotogramas de retraso) se queda en la de la cabina, que es donde la queremos
    send(zeros())
    if H.sendBtn then H.sendBtn('cockpit_out', poseArg(fr, cam)) end
end
local function exitCheck(now, fr, cam, m, w)
    if not (H.cfg.views and H.cfg.views.cockpit_exit) or CB.noExit then return false end
    CB.push = CB.push or {}
    for _, k in ipairs(PK) do
        for _, dir in ipairs({ 1, -1 }) do
            local lim, key = CB.lim[k][dir], k .. dir
            local over = lim and ((w[k] + CB.off[k]) - lim) * dir or -1
            local prev = CB.wPrev and CB.wPrev[k]
            local step = prev and (w[k] - prev) * dir or 0
            -- v0.21.4: sale en cuanto lo pedido llega al tope y se sigue empujando (antes, 5 cm mas alla: se notaba la parada)
            if over >= EXIT_PUSH and step > 0 then CB.push = {}; CB.wPrev = nil; goOut(now, fr, cam, k, dir); return true end
        end
    end
    return false
end

local function pitFrame(now, fr, cam)
    -- v0.22.0: salir a mano (control remoto, cockpit_swap)
    if CB.req == 'out' then
        CB.req = nil
        if not CB.noExit then CB.push, CB.wPrev = {}, nil; goOut(now, fr, cam); return end
    end
    local dt = clamp(now - (CB.lastT or now), 0, 0.1)
    CB.lastT = now
    local m = measure(fr, cam)
    checkStops(m)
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
    if exitCheck(now, fr, cam, m, w) then return end
    applyStops(w)
    local cv = cmdsFor(w)
    send(cv)
    local R_ = rec()
    if R_ then
        if not CB.recInfo then
            CB.recInfo = true
            local K = CB.K
            pcall(R_.note, string.format('ev estado: escala %s | cabeza neutra %s | retraso %d | velocidad %.3f m/s %.1f grados/s',
                f6({ px = K.px, py = K.py, pz = K.pz, yaw = K.yaw, pitch = K.pitch, roll = K.roll }), f6(CB.zero), CB.lag or 1,
                tonumber(ch.onboard_speed) or 1, tonumber(ch.onboard_turn) or 45))
        end
        local Lm, O = CB.lim, CB.off
        local function lv(v) return v and string.format('%.3f', v) or '-' end
        pcall(R_.note, string.format('c %.3f %s | ax %s | w %s | c %s | m %s | %.2f %.2f | %s | o %.3f %.3f %.3f | lim %s %s %s %s %s %s', now, tostring(CB.phase), f6(c), f6(w), f6(cv), f6(m),
            (H.BOOST and H.BOOST.move or 1) * (H.ADJ and H.ADJ.move or 1), (H.BOOST and H.BOOST.turn or 1) * (H.ADJ and H.ADJ.turn or 1), tostring(H.viewKind()),
            O.px, O.py, O.pz, lv(Lm.px[-1]), lv(Lm.px[1]), lv(Lm.py[-1]), lv(Lm.py[1]), lv(Lm.pz[-1]), lv(Lm.pz[1])))
    else
        CB.recInfo = nil
    end
    CB.wPrev = { px = w.px, py = w.py, pz = w.pz }
    local h = CB.hist
    h[#h + 1] = { w = { px = w.px, py = w.py, pz = w.pz } }
    if #h > 12 then table.remove(h, 1) end
end

-- v0.21.0: fuera (F11, vista onboard del motor). Hasta que el motor tiene la onboard (un par de fotogramas) la camara va con el avion
-- desde aqui (si no, en vuelo se quedaria atras). Vuelve a la cabina cuando la camara esta dentro de la caja (topes medidos, con 6 cm
-- de margen) y su giro y su zoom caben en la cabina.
local function inBox(m)
    -- los lados que aun no tienen tope medido: a la mayor distancia medida de cualquier tope (0,3 m si no hay ninguno)
    local Rm = 0.3
    for _, k in ipairs(PK) do for _, d in ipairs({ -1, 1 }) do local l = CB.lim[k][d]; if l then Rm = math.max(Rm, math.abs(l - CB.zero[k])) end end end
    for _, k in ipairs(PK) do
        local lo, hi = CB.lim[k][-1] or (CB.zero[k] - Rm), CB.lim[k][1] or (CB.zero[k] + Rm)
        if m[k] < lo + BACK_IN or m[k] > hi - BACK_IN then return false end
    end
    return true
end
-- el desfase guardado para el giro de m: su casilla o, si no la hay, la vecina mas cercana (giros a menos de 15 grados mas)
local function otabNear(m)
    local b = abin(m)
    local tb = CB.otab[b]
    if tb and tb.px and tb.py and tb.pz then return tb end
    local cy, cp = (m.yaw + 187.5) / 15, (m.pitch + 97.5) / 15
    local best, bd
    for dy = -1, 1 do
        for dp = -1, 1 do
            local yb, pb = math.floor(cy) + dy, math.floor(cp) + dp
            local t = CB.otab[yb * 100 + pb]
            if t and t.px and t.py and t.pz then
                local d = (yb + 0.5 - cy) ^ 2 + (pb + 0.5 - cp) ^ 2
                if not bd or d < bd then best, bd = t, d end
            end
        end
    end
    return best
end
-- v0.21.3: los ejes suavizados de la cabina siguen al dia fuera (mismo suavizado que la vista onboard), para volver con la inercia
local function smoothAxes(now)
    local dt = clamp(now - (CB.lastT or now), 0, 0.1)
    CB.lastT = now
    local T = H.targets or {}
    local tgt = { fwd = T.forward or 0, up = T.up or 0, right = T.right or 0, pan = T.pan or 0, tilt = T.tilt or 0, roll = T.roll or 0 }
    local s = tonumber(H.cfg.smoothing) or 0
    local a = s > 0 and (1 - math.exp(-dt / s)) or 1
    for k, v in pairs(tgt) do CB.cur[k] = (CB.cur[k] or 0) + (v - (CB.cur[k] or 0)) * a end
    return dt
end
local function outFrame(now, fr, cam)
    send(zeros())                                    -- v0.21.2: fuera, la cabeza a cero (ver goOut)
    smoothAxes(now)
    local vk = H.viewKind()
    if vk ~= 'free' then
        if now - CB.outT > 1.5 then
            -- F11 no ha entrado (p. ej. un servidor sin vistas externas): se queda en la cabina con el tope y sin volver a intentarlo
            CB.noExit = true
            clog('modo cabina: no se pudo pasar a F11; la camara se queda en los topes de la cabina')
            CB.phase, CB.hist, CB.lastT = 'pit', {}, now
        end
        return
    end
    if H.CHASE and H.CHASE.on then CB.outChase = true
    elseif CB.outChase then CB.stop('se apago la vista de avion', true); return
    elseif now - CB.outT < 1.5 then
        if CB.outL then call('LoSetCameraPosition', { p = add(fr.p, toW(fr, CB.outL.p)), x = toW(fr, CB.outL.x), y = toW(fr, CB.outL.y), z = toW(fr, CB.outL.z) }) end
        if CB.outFov and not CB.fovSet then CB.fovSet = true; pcall(H.fovSet, CB.outFov) end
        return
    else CB.stop('la vista onboard no empezo', true); return end
    if now - CB.outT < 0.5 then return end
    local m = measure(fr, cam)
    local okF, fov = pcall(DCS.getCurrentFOV)
    fov = okF and tonumber(fov) or 60
    local tb = inBox(m) and math.abs(m.yaw) < 170 and math.abs(m.pitch) < 85 and math.abs(m.roll) < 80 and fov >= 20 and fov <= 140 and otabNear(m)
    local forced
    if CB.req == 'in' then
        -- v0.22.0: volver a mano (control remoto): si la camara esta fuera de la caja, la cabeza va al punto de la caja mas cercano,
        -- con el giro y el zoom dentro de los limites de la cabina (es un corte: la imagen salta a donde cabe)
        CB.req = nil
        if not tb then
            local Rm = 0.3
            for _, k in ipairs(PK) do for _, d in ipairs({ -1, 1 }) do local l = CB.lim[k][d]; if l then Rm = math.max(Rm, math.abs(l - CB.zero[k])) end end end
            local mc = { yaw = clamp(m.yaw, -165, 165), pitch = clamp(m.pitch, -80, 80), roll = clamp(m.roll, -75, 75) }
            for _, k in ipairs(PK) do
                local lo, hi = CB.lim[k][-1] or (CB.zero[k] - Rm), CB.lim[k][1] or (CB.zero[k] + Rm)
                mc[k] = clamp(m[k], lo + BACK_IN, hi - BACK_IN)
            end
            m, fov = mc, clamp(fov, 20, 140)
            tb = otabNear(m) or CB.off
            forced = true
        end
    end
    if tb then
        -- la cabeza: lo medido menos el desfase de los giros. v0.21.1: solo con el desfase de ese giro ya visto en la cabina (su casilla
        -- de 15 grados o una vecina): mirando atras el cuerpo se aparta 0,2 m o mas, y con el desfase de otro giro la cabeza saltaba
        local o = { px = tb.px or CB.off.px, py = tb.py or CB.off.py, pz = tb.pz or CB.off.pz }
        CB.want = { px = m.px - o.px, py = m.py - o.py, pz = m.pz - o.pz, yaw = m.yaw, pitch = m.pitch, roll = m.roll }
        CB.off = o
        -- v0.21.2: la cabeza sigue a cero hasta la orden de volver (backFrame): al entrar en la cabina, el primer fotograma DCS pone la
        -- cabeza en la camara de F11 MAS el desplazamiento de los Normed (grabacion v0.21.1); con ellos a cero, en la camara
        CB.phase, CB.backT, CB.backSent, CB.backFov, CB.backEv = 'back', now, nil, fov, nil
        clog(string.format('modo cabina: %s (%.2f %.2f %.2f m): a la cabina', forced and 'volver a mano, con corte a la caja' or 'la camara vuelve a la caja',
            m.px - CB.zero.px, m.py - CB.zero.py, m.pz - CB.zero.pz))
    end
end
local function backFrame(now, fr, cam)
    if not CB.backSent then
        -- v0.21.1: primero el paso a la cabina y despues la cabeza (al entrar en la cabina DCS pone la cabeza en su sitio: con la
        -- cabeza mandada antes, el primer fotograma de la cabina salia con la cabeza neutra)
        CB.backSent = true
        local id = aid('iCommandViewCockpit')
        if id then call('LoSetCommand', id) end
        send(cmdsFor(CB.want))
        return
    end
    send(cmdsFor(CB.want))
    if not CB.backEv and H.viewKind() == 'none' then
        CB.backEv = true
        local m = measure(fr, cam)
        local o = CB.off
        recEv(string.format('vuelta: primer fotograma en la cabina, cabeza %.3f %.3f %.3f (pedida %.3f %.3f %.3f) giro %.1f %.1f (pedido %.1f %.1f)',
            m.px, m.py, m.pz, CB.want.px + o.px, CB.want.py + o.py, CB.want.pz + o.pz, m.yaw, m.pitch, CB.want.yaw, CB.want.pitch))
    end
    if H.viewKind() == 'none' then
        CB.backSent, CB.fovSet = nil, nil
        CB.hist, CB.mh, CB.lastT, CB.push, CB.wPrev = {}, {}, now, {}, nil
        -- v0.21.3: CB.cur se conserva (los ejes suavizados de fuera): la cabeza sigue con la misma inercia
        if CB.backFov then pcall(H.fovSet, CB.backFov) end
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
            if o then startCal(now, id, frameOf(o), cam); clog('modo cabina: cabina de ' .. tostring(o.Name) .. ' (id ' .. tostring(id) .. ')'); return end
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
    -- v0.23.0: lo medido se guarda (como mucho cada 10 s)
    if CB.memDirty and now - (CB.memT or 0) > 10 then memSave(now, 'topes o giros nuevos') end
end
-- v0.22.0: control remoto. Alternar dentro (cabina) / fuera (onboard) sin tener que empujar contra un tope; estado para Touch Portal
function H.cockpitSwap()
    if not CB.on then clog('modo cabina: salir / volver: el modo cabina esta apagado'); return end
    if CB.phase == 'pit' then CB.req = 'out'
    elseif CB.phase == 'out' then CB.req = 'in'
    else clog('modo cabina: salir / volver: ahora no (' .. tostring(CB.phase) .. ')') end
end
-- 0 = apagado, 1 = en la cabina (tambien mientras entra o calibra), 2 = fuera, en la vista onboard
function H.cockpitState()
    if not CB.on then return 0 end
    if CB.phase == 'out' then return 2 end
    return 1
end
function H.cockpitReset()
    CB.on, CB.phase, CB.pend, CB.noExit, CB.backSent, CB.fovSet = false, nil, nil, nil, nil, nil
    A = nil
end
-- otro boton de vista o de tomar la camara apaga el modo
function H.cockpitOtherButton(name)
    if not CB.on or name == 'cockpit_out' then return end
    if name:sub(1, 5) == 'take_' or name:sub(1, 5) == 'view_' or name == 'bm_goto' or name == 'chase'
        or name == 'next_aircraft' or name == 'prev_aircraft' or name == 'bm_next' or name == 'bm_prev' or name == 'rt_play' or name == 'rt_goto' then
        CB.stop('otro boton: ' .. name, CB.phase == 'out')
    end
end
H.CB = CB
end
