-- Camera6DOF - chase_soporte.lua   (motor del mod; parte de chase.lua desde la v0.23.0)
-- Soporte de la camara onboard (camara en mano en onboard, v0.11.7): muelle que gira la camara con las aceleraciones del avion.
-- Lo carga chase.lua (C.module) y deja sus funciones en X (lo que comparten las partes de la vista de avion).
return function(C, CH, X)
local vec = C.vec
local dot, cross, scale, sub, add3, unit, finiteVec, rot = vec.dot, vec.cross, vec.scale, vec.sub, vec.add3, vec.unit, vec.finiteVec, vec.rot
local quat, axes, finite = vec.quat, vec.axes, vec.finite
local log, UP, LOCAL_MAX = X.log, X.UP, X.LOCAL_MAX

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
X.mountShake = mountShake
end
