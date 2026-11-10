-- Camera6DOF - hook_onboard.lua   (entorno GUI de DCS; lo carga Scripts\Hooks\Camera6DOF-hook.lua)
-- Hecho por Deliverator. Se puede redistribuir citando la autoria; no se permite su uso comercial sin contacto previo con el autor.
-- Onboard colocada desde el hook (v0.13.1, experimental; chase.hook_onboard).
-- H = estado comun del hook y sus modulos (ver Camera6DOF-hook.lua).
return function(H)

-- Export pone la camara en LuaExportAfterNextFrame y DCS la dibuja con los aviones del fotograma siguiente: el mod tiene que prever
-- el paso de tiempo y el giro del avion, y en multijugador ninguno de los dos se puede saber (pasos de 19 / 21 ms y la actitud de
-- los aviones de otros jugadores llega con saltos de la red cada 60-80 ms; grabacion del 10-11 de las 17:01). La vista de objeto
-- de DCS no vibra porque se coloca despues del paso. Aqui se prueba lo mismo desde el hook: Export manda la camara onboard en los
-- ejes del avion (mensaje 'ob', chase.lua) y el hook, en onSimulationFrame, la pone con la posicion y los ejes del avion que lee
-- en ese momento (Export.LoGetObjectById / Export.LoSetCameraPosition, la API de Export en el entorno del hook). Si el hook
-- corre despues del paso de la simulacion y antes de dibujar, la camara queda pegada al avion como la de DCS.
-- Lo que se ve en Logs\Camera6DOF_HookOnboard.log (los primeros fotogramas de cada mision: hora, tiempo de simulacion y posicion
-- del avion) y en una grabacion permite saber en que momento del fotograma corre el hook.
local OB = { msg = nil, t = -1e9, api = nil, logs = 0, placed = 0, fails = 0, probe = 0, warned = false }
H.OB = OB
local PROBE_MAX = 3000
local probePath = H.lfs.writedir() .. 'Logs/Camera6DOF_HookOnboard.log'

local function note(msg)
    if OB.logs < 40 then OB.logs = OB.logs + 1; H.log('onboard (hook): ' .. msg) end
end
local function probe(line)
    if OB.probe >= PROBE_MAX then return end
    local f = io.open(probePath, OB.probe == 0 and 'wb' or 'ab')
    if not f then OB.probe = PROBE_MAX; return end
    if OB.probe == 0 then f:write('Camera6DOF v' .. tostring(H.S.VERSION) .. ' onboard desde el hook: rt clk mt emt id px py pz\r\n') end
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
        or ('AVISO: el hook no tiene la API de Export (Export = ' .. type(E) .. '); la onboard la sigue poniendo Export'))
    return OB.api
end

local function num(s) local v = tonumber(s); if v and v == v and v > -1e12 and v < 1e12 then return v end return nil end
local function dot(a, b) return a.x * b.x + a.y * b.y + a.z * b.z end
local function cross(a, b) return { x = a.y * b.z - a.z * b.y, y = a.z * b.x - a.x * b.z, z = a.x * b.y - a.y * b.x } end
local function unit(a) local l = math.sqrt(dot(a, a)); if l < 1e-9 or l ~= l then return nil end return { x = a.x / l, y = a.y / l, z = a.z / l } end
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
    local k = dot(X, U0)
    local Y = unit({ x = U0.x - X.x * k, y = U0.y - X.y * k, z = U0.z - X.z * k })
    if not Y then return nil end
    return { p = o.Position, x = X, y = Y, z = cross(X, Y) }
end
local function W(fr, v) return { x = fr.x.x * v.x + fr.y.x * v.y + fr.z.x * v.z, y = fr.x.y * v.x + fr.y.y * v.y + fr.z.y * v.z,
                                 z = fr.x.z * v.x + fr.y.z * v.y + fr.z.z * v.z } end

-- mensaje 'ob' de Export: '<id> <l|w> px py pz Fx Fy Fz Ux Uy Uz <mano>' (posicion en ejes del avion; orientacion en sus ejes, l, o
-- en los del mundo, w, con el nivelado) o '0' (no hay onboard)
function H.obMessage(data, now)
    if data == '0' then
        if OB.msg then note(string.format('fin (%d fotogramas colocados, %d fallos)', OB.placed, OB.fails)) end
        OB.msg = nil; return
    end
    local f = {}
    for w in tostring(data):gmatch('%S+') do f[#f + 1] = w end
    if #f < 12 then return end
    local id = num(f[1])
    local v = {}
    for i = 3, 12 do v[i] = num(f[i]) end
    for i = 3, 12 do if not v[i] then return end end
    if not id then return end
    if not OB.msg then OB.placed, OB.fails = 0, 0; note('empieza en el avion ' .. tostring(id)) end
    OB.msg = { id = id, world = f[2] == 'w', p = { x = v[3], y = v[4], z = v[5] }, F = { x = v[6], y = v[7], z = v[8] },
               U = { x = v[9], y = v[10], z = v[11] }, hand = (v[12] or 1) < 0 and -1 or 1 }
    OB.t = now
end

-- cada fotograma (tick del hook)
function H.obPlace(now)
    local M = OB.msg
    if not M or not (H.cfg.chase and H.cfg.chase.hook_onboard) then return end
    if now - OB.t > 0.25 then OB.msg = nil; note('sin mensajes de Export; deja de colocarla'); return end
    local E = api()
    if not E then return end
    local ok, o = pcall(E.LoGetObjectById, M.id)
    local fr = ok and frame(o) or nil
    if not fr then
        OB.fails = OB.fails + 1
        if OB.fails == 1 then note('no se pudo leer el avion ' .. tostring(M.id)) end
        return
    end
    local lp = W(fr, M.p)
    local p = { x = fr.p.x + lp.x, y = fr.p.y + lp.y, z = fr.p.z + lp.z }
    local F, U = M.F, M.U
    if not M.world then F, U = W(fr, F), W(fr, U) end
    F = unit(F)
    if not F then return end
    local k = dot(F, U)
    U = unit({ x = U.x - F.x * k, y = U.y - F.y * k, z = U.z - F.z * k })
    if not U then return end
    local Z = cross(F, U)
    if M.hand < 0 then Z = { x = -Z.x, y = -Z.y, z = -Z.z } end
    local okS, err = pcall(E.LoSetCameraPosition, { p = p, x = F, y = U, z = Z })
    if not okS then
        OB.fails = OB.fails + 1
        if OB.fails <= 3 then note('ERROR al poner la camara: ' .. tostring(err)) end
        return
    end
    OB.placed = OB.placed + 1
    if OB.probe < PROBE_MAX then
        local mt = (DCS and DCS.getModelTime) and select(2, pcall(DCS.getModelTime)) or nil
        local emt = type(E.LoGetModelTime) == 'function' and select(2, pcall(E.LoGetModelTime)) or nil
        probe(string.format('%.4f %.4f %.4f %.4f %s %.3f %.3f %.3f', now, os.clock(), tonumber(mt) or -1, tonumber(emt) or -1,
            tostring(M.id), fr.p.x, fr.p.y, fr.p.z))
    end
end

function H.obReset() OB.msg, OB.probe = nil, 0 end

end
