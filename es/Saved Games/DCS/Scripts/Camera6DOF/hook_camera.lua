-- Camera6DOF - hook_camera.lua   (entorno GUI de DCS; lo carga Scripts\Hooks\Camera6DOF-hook.lua)
-- Hecho por Deliverator. Se puede redistribuir citando la autoria; no se permite su uso comercial sin contacto previo con el autor.
-- Camara colocada por el hook (v0.13.1 onboard; v0.13.2 todas las vistas que siguen aviones; opcion hook_camera).
-- H = estado comun del hook y sus modulos (ver Camera6DOF-hook.lua).
return function(H)

-- Export pone la camara en LuaExportAfterNextFrame y DCS la dibuja con los aviones del fotograma siguiente: el mod tiene que prever
-- el paso de tiempo y el giro de los aviones, y en multijugador no se puede (pasos de 19 / 21 ms sin ritmo; la actitud de los
-- aviones de otros jugadores llega a saltos de la red cada 60-80 ms). El hook, en onSimulationFrame, corre despues de mover los
-- aviones y antes de dibujar (comprobado con la grabacion del 10-11 de las 20:26: la camara puesta aqui queda pegada al avion del
-- fotograma que se dibuja, igual que la vista de objeto de DCS). Export calcula la camara como siempre y manda en el mensaje 'ob'
-- como la ha calculado; el hook la corrige con los aviones que lee el (Export.LoGetObjectById / Export.LoSetCameraPosition, la API
-- de Export en el entorno del hook):
--   l   onboard: posicion y orientacion en los ejes del avion (el hook la pone con los ejes de ahora)
--   w   onboard con el nivelado: posicion en los ejes del avion, orientacion en los del mundo
--   t   persecucion / orbita: la camara se mueve con el avion (se le suma lo que el avion se aparta de su posicion prevista)
--   a   seguimiento: la camara apunta al avion (se gira lo que el avion se aparta, visto desde la camara, de su posicion prevista)
-- Logs\Camera6DOF_HookCamera.log guarda los primeros fotogramas de cada mision (hora, tiempo de simulacion, correccion).
local OB = { msg = nil, t = -1e9, api = nil, logs = 0, placed = 0, fails = 0, probe = 0, mode = nil }
H.OB = OB
local PROBE_MAX = 3000
local MAXCORR = 50                  -- metros: mas que esto no es un error de prevision (el avion ha reaparecido, otro id...): no se toca
local probePath = H.lfs.writedir() .. 'Logs/Camera6DOF_HookCamera.log'
local MODES = { l = 'onboard', w = 'onboard nivelada', t = 'persecucion', a = 'seguimiento' }

local function note(msg)
    if OB.logs < 60 then OB.logs = OB.logs + 1; H.log('camara (hook): ' .. msg) end
end
local function probe(line)
    if OB.probe >= PROBE_MAX then return end
    local f = io.open(probePath, OB.probe == 0 and 'wb' or 'ab')
    if not f then OB.probe = PROBE_MAX; return end
    if OB.probe == 0 then f:write('Camera6DOF v' .. tostring(H.S.VERSION) .. ' camara colocada por el hook: rt clk mt emt modo ids correccion_m\r\n') end
    f:write(line .. '\r\n'); f:close()
    OB.probe = OB.probe + 1
end

-- API de Export en el entorno del hook (se mira una vez)
local function api()
    if OB.api ~= nil then return OB.api end
    local E = rawget(_G, 'Export')
    local ok = type(E) == 'table' and type(E.LoGetObjectById) == 'function' and type(E.LoSetCameraPosition) == 'function'
    OB.api = ok and E or false
    note(ok and 'API de Export disponible en el hook (LoGetObjectById, LoSetCameraPosition)'
        or ('AVISO: el hook no tiene la API de Export (Export = ' .. type(E) .. '); la camara la sigue poniendo Export'))
    return OB.api
end

local function num(s) local v = tonumber(s); if v and v == v and v > -1e12 and v < 1e12 then return v end return nil end
local function dot(a, b) return a.x * b.x + a.y * b.y + a.z * b.z end
local function cross(a, b) return { x = a.y * b.z - a.z * b.y, y = a.z * b.x - a.x * b.z, z = a.x * b.y - a.y * b.x } end
local function add(a, b) return { x = a.x + b.x, y = a.y + b.y, z = a.z + b.z } end
local function sub(a, b) return { x = a.x - b.x, y = a.y - b.y, z = a.z - b.z } end
local function scale(a, k) return { x = a.x * k, y = a.y * k, z = a.z * k } end
local function unit(a) local l = math.sqrt(dot(a, a)); if l < 1e-9 or l ~= l then return nil end return scale(a, 1 / l) end
local function fvec(v) return type(v) == 'table' and num(v.x) and num(v.y) and num(v.z) and true or false end

-- ejes del avion (como B.objFrame de bm_world.lua: dos primeras filas de la PositionAsMatrix y la tercera su producto vectorial)
local function frame(o)
    local m = type(o) == 'table' and o.PositionAsMatrix
    if not fvec(o and o.Position) or type(m) ~= 'table' or not (fvec(m.x) and fvec(m.y) and fvec(m.z)) then return nil end
    local r1 = { x = m.x.x, y = m.y.x, z = m.z.x }
    local r2 = { x = m.x.y, y = m.y.y, z = m.z.y }
    if math.abs(dot(r1, r1) - 1) > 0.02 or math.abs(dot(r2, r2) - 1) > 0.02 or math.abs(dot(r1, r2)) > 0.02 then return nil end
    local r3 = cross(r1, r2)
    local X = unit({ x = r1.x, y = r2.x, z = r3.x })
    local U0 = { x = r1.y, y = r2.y, z = r3.y }
    if not X then return nil end
    local Y = unit(sub(U0, scale(X, dot(X, U0))))
    if not Y then return nil end
    return { p = o.Position, x = X, y = Y, z = cross(X, Y) }
end
local function W(fr, v) return { x = fr.x.x * v.x + fr.y.x * v.y + fr.z.x * v.z, y = fr.x.y * v.x + fr.y.y * v.y + fr.z.y * v.z,
                                 z = fr.x.z * v.x + fr.y.z * v.y + fr.z.z * v.z } end
-- giro que lleva el vector unitario a al b (Rodrigues), aplicado a v
local function rotTo(a, b, v)
    local k = cross(a, b)
    local s, c = math.sqrt(dot(k, k)), dot(a, b)
    if s < 1e-12 then return v end
    k = scale(k, 1 / s)
    return add(add(scale(v, c), scale(cross(k, v), s)), scale(k, dot(k, v) * (1 - c)))
end

-- mensaje 'ob' de Export: '<modo> <id[,id...]> Rx Ry Rz px py pz Fx Fy Fz Ux Uy Uz <mano>' (R = posicion prevista de los aviones con la
-- que se ha calculado, en t / a; en l / w, p, F y U van en los ejes del avion) o '0' (Export no pide nada)
function H.obMessage(data, now)
    if data == '0' then
        if OB.msg then note(string.format('fin (%d fotogramas colocados, %d sin colocar)', OB.placed, OB.fails)) end
        OB.msg, OB.mode = nil, nil; return
    end
    local f = {}
    for w in tostring(data):gmatch('%S+') do f[#f + 1] = w end
    if #f < 15 or not MODES[f[1]] then return end
    local ids = {}
    for s in f[2]:gmatch('[^,]+') do local id = num(s); if not id then return end ids[#ids + 1] = id end
    if #ids == 0 or #ids > 32 then return end
    local v = {}
    for i = 3, 15 do v[i] = num(f[i]); if not v[i] then return end end
    if OB.mode ~= f[1] then
        OB.placed, OB.fails = 0, 0
        note('empieza: ' .. MODES[f[1]] .. ' (avion ' .. f[2] .. ')')
        OB.mode = f[1]
    end
    OB.msg = { mode = f[1], ids = ids, R = { x = v[3], y = v[4], z = v[5] }, p = { x = v[6], y = v[7], z = v[8] },
               F = { x = v[9], y = v[10], z = v[11] }, U = { x = v[12], y = v[13], z = v[14] }, hand = v[15] < 0 and -1 or 1 }
    OB.t = now
end

local function getObj(E, id)
    local ok, o = pcall(E.LoGetObjectById, id)
    if ok and type(o) == 'table' then return o end
    return nil
end

-- cada fotograma (tick del hook)
function H.obPlace(now)
    local M = OB.msg
    if not M or not H.cfg.hook_camera then return end
    if now - OB.t > 0.25 then OB.msg, OB.mode = nil, nil; note('sin mensajes de Export; deja de colocarla'); return end
    local E = api()
    if not E then return end
    local p, F, U, corr
    if M.mode == 'l' or M.mode == 'w' then
        local fr = frame(getObj(E, M.ids[1]))
        if not fr then
            OB.fails = OB.fails + 1
            if OB.fails == 1 then note('no se pudo leer el avion ' .. tostring(M.ids[1])) end
            return
        end
        p = add(fr.p, W(fr, M.p))
        F, U = M.F, M.U
        if M.mode == 'l' then F, U = W(fr, F), W(fr, U) end
        corr = 0
    else
        -- donde estan de verdad los aviones (centro de los que se siguen) frente a donde los previo Export
        local sx, sy, sz = 0, 0, 0
        for _, id in ipairs(M.ids) do
            local o = getObj(E, id)
            if not (o and fvec(o.Position)) then
                OB.fails = OB.fails + 1
                if OB.fails == 1 then note('no se pudo leer el avion ' .. tostring(id)) end
                return
            end
            sx, sy, sz = sx + o.Position.x, sy + o.Position.y, sz + o.Position.z
        end
        local n = #M.ids
        local A = { x = sx / n, y = sy / n, z = sz / n }
        local d = sub(A, M.R)
        corr = math.sqrt(dot(d, d))
        if corr > MAXCORR then
            OB.fails = OB.fails + 1
            if OB.fails <= 3 then note(string.format('correccion de %.0f m: no se toca (lo pone Export)', corr)) end
            return
        end
        p, F, U = M.p, M.F, M.U
        if M.mode == 't' then
            p = add(p, d)
        else
            local a, b = unit(sub(M.R, p)), unit(sub(A, p))
            if a and b then F, U = rotTo(a, b, F), rotTo(a, b, U) end
        end
    end
    F = unit(F)
    if not F then return end
    U = unit(sub(U, scale(F, dot(F, U))))
    if not U then return end
    local Z = cross(F, U)
    if M.hand < 0 then Z = scale(Z, -1) end
    local okS, err = pcall(E.LoSetCameraPosition, { p = p, x = F, y = U, z = Z })
    if not okS then
        OB.fails = OB.fails + 1
        if OB.fails <= 3 then note('ERROR al poner la camara: ' .. tostring(err)) end
        return
    end
    OB.placed = OB.placed + 1
    OB.lastSet = { p = p, x = F, y = U, z = Z }; OB.setN = (OB.setN or 0) + 1   -- para la sonda (hook_probe.lua)
    if OB.probe < PROBE_MAX then
        local mt = (DCS and DCS.getModelTime) and select(2, pcall(DCS.getModelTime)) or nil
        local emt = type(E.LoGetModelTime) == 'function' and select(2, pcall(E.LoGetModelTime)) or nil
        probe(string.format('%.4f %.4f %.4f %.4f %s %s %.3f', now, os.clock(), tonumber(mt) or -1, tonumber(emt) or -1, M.mode,
            table.concat(M.ids, ','), corr or -1))
    end
end

function H.obReset() OB.msg, OB.mode, OB.probe = nil, nil, 0 end

end
