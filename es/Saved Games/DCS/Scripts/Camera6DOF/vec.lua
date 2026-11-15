-- Camera6DOF - vec.lua   (motor del mod)
-- Hecho por Deliverator. Se puede redistribuir citando la autoria; no se permite su uso comercial sin contacto previo con el autor.
-- Vectores {x,y,z} y cuaterniones {w,x,y,z} (orientacion de la camara: F = adelante, U = arriba).
local M = {}
local function finite(x) return type(x) == 'number' and x == x and x ~= math.huge and x ~= -math.huge end
local function finiteVec(v) return type(v) == 'table' and finite(v.x) and finite(v.y) and finite(v.z) end
local function dot(a, b) return a.x * b.x + a.y * b.y + a.z * b.z end
local function cross(a, b)
    return { x = a.y * b.z - a.z * b.y,
             y = a.z * b.x - a.x * b.z,
             z = a.x * b.y - a.y * b.x }
end
local function scale(a, s) return { x = a.x * s, y = a.y * s, z = a.z * s } end
local function sub(a, b) return { x = a.x - b.x, y = a.y - b.y, z = a.z - b.z } end
local function add3(a, b) return { x = a.x + b.x, y = a.y + b.y, z = a.z + b.z } end
local function unit(a)
    local n = math.sqrt(dot(a, a))
    if n < 1e-9 then return nil end
    return scale(a, 1 / n)
end
-- Gira v un angulo th (rad) alrededor del eje unitario a (regla de la mano derecha)
local function rot(v, a, th)
    local c, s = math.cos(th), math.sin(th)
    local k = dot(a, v) * (1 - c)
    local w = cross(a, v)
    return { x = v.x * c + w.x * s + a.x * k,
             y = v.y * c + w.y * s + a.y * k,
             z = v.z * c + w.z * s + a.z * k }
end
local function quat(F, U)          -- base (F, U, F x U) -> cuaternion
    local R = cross(F, U)
    local m00, m01, m02 = F.x, U.x, R.x
    local m10, m11, m12 = F.y, U.y, R.y
    local m20, m21, m22 = F.z, U.z, R.z
    local tr = m00 + m11 + m22
    local w, x, y, z
    if tr > 0 then
        local S2 = math.sqrt(tr + 1) * 2
        w, x, y, z = 0.25 * S2, (m21 - m12) / S2, (m02 - m20) / S2, (m10 - m01) / S2
    elseif m00 > m11 and m00 > m22 then
        local S2 = math.sqrt(1 + m00 - m11 - m22) * 2
        w, x, y, z = (m21 - m12) / S2, 0.25 * S2, (m01 + m10) / S2, (m02 + m20) / S2
    elseif m11 > m22 then
        local S2 = math.sqrt(1 + m11 - m00 - m22) * 2
        w, x, y, z = (m02 - m20) / S2, (m01 + m10) / S2, 0.25 * S2, (m12 + m21) / S2
    else
        local S2 = math.sqrt(1 + m22 - m00 - m11) * 2
        w, x, y, z = (m10 - m01) / S2, (m02 + m20) / S2, (m12 + m21) / S2, 0.25 * S2
    end
    return { w = w, x = x, y = y, z = z }
end
local function axes(q)
    local w, x, y, z = q.w, q.x, q.y, q.z
    local F = { x = 1 - 2 * (y * y + z * z), y = 2 * (x * y + w * z), z = 2 * (x * z - w * y) }
    local U = { x = 2 * (x * y - w * z), y = 1 - 2 * (x * x + z * z), z = 2 * (y * z + w * x) }
    return F, U
end
local function slerp(a, b, t)
    local d = a.w * b.w + a.x * b.x + a.y * b.y + a.z * b.z
    if d < 0 then b = { w = -b.w, x = -b.x, y = -b.y, z = -b.z }; d = -d end
    local ka, kb
    if d > 0.9995 then ka, kb = 1 - t, t
    else
        local th = math.acos(d)
        local sn = math.sin(th)
        ka, kb = math.sin((1 - t) * th) / sn, math.sin(t * th) / sn
    end
    local q = { w = a.w * ka + b.w * kb, x = a.x * ka + b.x * kb, y = a.y * ka + b.y * kb, z = a.z * ka + b.z * kb }
    local n = math.sqrt(q.w * q.w + q.x * q.x + q.y * q.y + q.z * q.z)
    if n < 1e-9 then return a end
    return { w = q.w / n, x = q.x / n, y = q.y / n, z = q.z / n }
end

M.finite, M.finiteVec, M.dot, M.cross, M.scale, M.sub, M.add3, M.unit, M.rot = finite, finiteVec, dot, cross, scale, sub, add3, unit, rot
-- Lleva x a 0 sin tirones (amortiguamiento critico; solucion exacta del paso, estable con cualquier dt): x = lo que falta, v = su
-- velocidad, ts = tiempo del nivelado (level.smoothing; ~95 % en 2,4 * ts, sin rebasar). Devuelve x y v nuevos. ts <= 0: de golpe.
local function settle(x, v, ts, dt)
    if not ts or ts <= 0 or not dt or dt <= 0 then return 0, 0 end
    local w = 2 / ts
    local e = math.exp(-w * dt)
    local k = (v + w * x) * dt
    local x2, v2 = (x + k) * e, (v - w * k) * e
    if math.abs(x2) < 1e-4 and math.abs(v2) < 1e-3 then return 0, 0 end
    return x2, v2
end

M.quat, M.axes, M.slerp, M.settle = quat, axes, slerp, settle
return M
