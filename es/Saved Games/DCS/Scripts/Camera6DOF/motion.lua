-- Camera6DOF - motion.lua   (entorno Export; lo cargan export.lua y bookmarks.lua)
-- Hecho por Deliverator. Se puede redistribuir citando la autoria; no se permite su uso comercial sin contacto previo con el autor.
-- Modelo de movimiento unico (paso 3 del plan, desde v0.9.0). La camara va hacia un objetivo (pose: posicion p y orientacion q)
-- que puede moverse; lo que se mueve en el viaje es el DESFASE entre la camara y el objetivo, que se extingue en el tiempo dado
-- (curva de quinto grado: sale con la velocidad que llevaba la camara y llega sin velocidad ni aceleracion). Asi:
--   * un viaje que empieza con la camara en movimiento (ejes, otro viaje a medias) no tiene tiron;
--   * si el objetivo se mueve (un avion), la camara llega a el y se queda con el;
--   * cambiar de objetivo a mitad de viaje es empezar un viaje nuevo desde la pose y la velocidad de ese momento.
-- Las orientaciones van como cuaterniones {w,x,y,z}; el desfase de orientacion es un vector de giro (eje * angulo, en el mundo).
local V = (...)                    -- vec.lua (lo pasa quien carga este archivo)
local M = {}
local dot, cross, scale, sub, add3 = V.dot, V.cross, V.scale, V.sub, V.add3

local function qmul(a, b)
    return { w = a.w * b.w - a.x * b.x - a.y * b.y - a.z * b.z,
             x = a.w * b.x + a.x * b.w + a.y * b.z - a.z * b.y,
             y = a.w * b.y - a.x * b.z + a.y * b.w + a.z * b.x,
             z = a.w * b.z + a.x * b.y - a.y * b.x + a.z * b.w }
end
local function qconj(a) return { w = a.w, x = -a.x, y = -a.y, z = -a.z } end
local function qnorm(a)
    local n = math.sqrt(a.w * a.w + a.x * a.x + a.y * a.y + a.z * a.z)
    if n < 1e-12 then return { w = 1, x = 0, y = 0, z = 0 } end
    return { w = a.w / n, x = a.x / n, y = a.y / n, z = a.z / n }
end
-- cuaternion -> vector de giro (eje * angulo, angulo en [0, pi])
local function qlog(q)
    q = qnorm(q)
    if q.w < 0 then q = { w = -q.w, x = -q.x, y = -q.y, z = -q.z } end
    local s = math.sqrt(q.x * q.x + q.y * q.y + q.z * q.z)
    if s < 1e-9 then return { x = 2 * q.x, y = 2 * q.y, z = 2 * q.z } end
    local th = 2 * math.atan2(s, q.w)
    return { x = q.x / s * th, y = q.y / s * th, z = q.z / s * th }
end
local function qexp(r)
    local th = math.sqrt(dot(r, r))
    if th < 1e-9 then return qnorm({ w = 1, x = r.x / 2, y = r.y / 2, z = r.z / 2 }) end
    local s = math.sin(th / 2) / th
    return { w = math.cos(th / 2), x = r.x * s, y = r.y * s, z = r.z * s }
end
M.qmul, M.qconj, M.qnorm, M.qlog, M.qexp = qmul, qconj, qnorm, qlog, qexp

-- Curva del desfase: valor 1 y pendiente 0 al salir (H0) y valor 0 y pendiente 1 al salir (H1); al llegar, todo 0 (tambien la
-- aceleracion). s = tiempo / duracion, de 0 a 1.
local function H0(s) return 1 - s * s * s * (10 - 15 * s + 6 * s * s) end
local function H1(s) return s * (1 - s * s * (6 - 8 * s + 3 * s * s)) end
M.H0, M.H1 = H0, H1

-- Viaje de la pose cur = {p, q, v, w} (v: velocidad en m/s, w: giro en rad/s, en el mundo; pueden faltar) a la pose de destino
-- tgt = {p, q, v, w} (v, w: velocidad y giro del destino; pueden faltar) en dur segundos. El desfase se guarda respecto al destino de partida; en cada paso se suma al destino de ese
-- momento (que puede haberse movido). vmax: velocidad de partida como mucho (m/s; una lectura rara no lanza la camara).
function M.travel(cur, tgt, dur, now)
    local tr = { t0 = now, dur = math.max(0, tonumber(dur) or 0) }
    tr.e0 = sub(cur.p, tgt.p)
    tr.r0 = qlog(qmul(cur.q, qconj(tgt.q)))
    local v = (cur.v and V.finiteVec(cur.v)) and cur.v or { x = 0, y = 0, z = 0 }
    local w = (cur.w and V.finiteVec(cur.w)) and cur.w or { x = 0, y = 0, z = 0 }
    local tv = (tgt.v and V.finiteVec(tgt.v)) and tgt.v or { x = 0, y = 0, z = 0 }
    tr.de0 = sub(v, tv)                       -- velocidad del desfase al salir
    -- giro del desfase al salir: el de la camara menos el del destino (v0.11.6; un destino que gira, como mirar a un punto desde una
    -- camara que se mueve, hacia saltar el giro en el primer fotograma)
    local tw = (tgt.w and V.finiteVec(tgt.w)) and tgt.w or { x = 0, y = 0, z = 0 }
    tr.dr0 = sub(w, tw)
    return tr
end
-- Pose del viaje en el instante now con el destino de ese momento tgt = {p, q}. Devuelve p, q, terminado.
function M.step(tr, tgt, now)
    local T = tr.dur
    local s = T > 0 and (now - tr.t0) / T or 1
    if s >= 1 then return tgt.p, tgt.q, true end
    if s < 0 then s = 0 end
    local h0, h1 = H0(s), H1(s) * T
    local e = add3(scale(tr.e0, h0), scale(tr.de0, h1))
    local r = add3(scale(tr.r0, h0), scale(tr.dr0, h1))
    return add3(tgt.p, e), qnorm(qmul(qexp(r), tgt.q)), false
end

-- Observador de la camara: pose al empezar cada fotograma y velocidades (para que un viaje salga con la velocidad que llevaba).
function M.observer()
    local O = { t = nil, p = nil, q = nil, v = nil, w = nil }
    function O.feed(now, p, q)
        if O.t and now > O.t and now - O.t < 0.2 and p and q then
            local dt = now - O.t
            O.dt = dt
            local v = scale(sub(p, O.p), 1 / dt)
            local w = scale(qlog(qmul(q, qconj(O.q))), 1 / dt)
            -- un salto (vista nueva, marcador nativo, DCS recolocando la camara) no es velocidad
            if dot(v, v) > 2000 * 2000 or dot(w, w) > 20 * 20 then v, w = nil, nil end
            O.v, O.w = v, w
        else
            O.v, O.w = nil, nil
        end
        O.t, O.p, O.q = now, p, q
    end
    -- velocidad, giro y duracion del ultimo fotograma (un viaje que empieza ahora parte de la pose de este fotograma, que ya se ve:
    -- su t0 es un fotograma antes, para que la camara avance ya en este)
    function O.vel(now) if O.t and now and math.abs(now - O.t) < 0.05 then return O.v, O.w, O.v and O.dt or nil end return nil, nil, nil end
    return O
end
return M
