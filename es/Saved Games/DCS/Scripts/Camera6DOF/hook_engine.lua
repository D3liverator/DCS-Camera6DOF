-- Camera6DOF - hook_engine.lua   (entorno GUI de DCS; lo carga Scripts\Hooks\Camera6DOF-hook.lua)
-- Hecho por Deliverator. Se puede redistribuir citando la autoria; no se permite su uso comercial sin contacto previo con el autor.
-- Motor del mod en el hook (v0.14.0, opcion engine = 'hook').
-- H = estado comun del hook y sus modulos (ver Camera6DOF-hook.lua).
return function(H)

-- Hasta la v0.13 el motor (export.lua y sus modulos: director, camara libre, vista de avion, marcadores, botones, grabador) corria
-- en el entorno Export de DCS, que pone la camara antes de mover los aviones: habia que prever el fotograma siguiente y, en
-- multijugador, eso no se puede hacer bien (pasos de 19 / 21 ms, actitud de la red). El hook corre despues de mover los aviones y
-- antes de dibujar, y tiene la misma API (tabla Export: sonda del 11-11, en un jugador y en multijugador). Con engine = 'hook' el
-- motor se carga aqui, sin cambiar nada de el:
--   - export.lua se carga con un entorno propio (ENV) en el que las funciones Lo* son las de la tabla Export del hook; el motor
--     sabe que esta en el hook (ENV.__Camera6DOF_host = 'hook') y no preve nada (export.lua: C.ahead devuelve la posicion de ahora).
--   - se arranca en cada mision (onSimulationStart) y se para al acabar (LuaExportStop); en cada fotograma corre despues de lo del
--     hook (onSimulationFrame: tick y luego el motor), asi que las ordenes que el hook manda en ese fotograma le llegan en el mismo.
--   - el hook y el motor se siguen hablando por el canal UDP local (link.lua): el mismo codigo que con Export.
--   - el export.lua que carga DCS en el entorno Export ve engine = 'hook' y no hace nada (solo lo anota en su log).
local EN = { env = nil, t0 = nil, errs = 0, frames = 0 }
H.EN = EN

local function note(msg) H.log('motor (hook): ' .. msg) end
local function err(msg)
    if EN.errs < 10 then EN.errs = EN.errs + 1; note('ERROR ' .. tostring(msg)) end
end

-- funciones Lo* de la tabla Export del hook
local function exportApi()
    local E = rawget(_G, 'Export')
    if type(E) ~= 'table' then return nil end
    return E
end

function H.engineWanted() return H.cfg and H.cfg.engine == 'hook' end

function H.engineStop(why)
    local env = EN.env
    if not env then return end
    EN.env = nil
    _G.__Camera6DOF_engine = nil
    if type(env.LuaExportStop) == 'function' then
        local ok, e = pcall(env.LuaExportStop)
        if not ok then err('al parar: ' .. tostring(e)) end
    end
    note(string.format('parado (%s; %d fotogramas)', tostring(why), EN.frames))
end

function H.engineStart(why)
    H.engineStop('arranque nuevo')
    EN.errs, EN.frames = 0, 0
    if not H.engineWanted() then return false end
    local E = exportApi()
    if not E or type(E.LoSetCameraPosition) ~= 'function' or type(E.LoGetCameraPosition) ~= 'function' then
        note('AVISO: el hook no tiene la API de Export (tabla Export); el mod no movera la camara. Pon engine = \'export\'.')
        return false
    end
    -- entorno del motor: lo del hook (_G) mas las funciones Lo* de la tabla Export (se buscan en ella cada vez: lo que se lee de DCS
    -- es siempre lo de la tabla; el grabador puede poner sus envolturas en el propio entorno)
    local n = 0
    for k, v in pairs(E) do if type(k) == 'string' and k:sub(1, 2) == 'Lo' and type(v) == 'function' then n = n + 1 end end
    local env = setmetatable({}, { __index = function(_, k)
        if type(k) == 'string' and k:sub(1, 2) == 'Lo' then
            local g = rawget(_G, k)               -- en DCS el hook no tiene funciones Lo* sueltas; en las pruebas (dev/tests) si
            if type(g) == 'function' then return g end
            local X = rawget(_G, 'Export')
            local v = type(X) == 'table' and X[k] or nil
            if v ~= nil then return v end
        end
        return _G[k]
    end })
    if type(rawget(E, 'os')) == 'table' then env.os = rawget(E, 'os') end    -- pruebas (dev/tests): reloj del arnes
    env.__Camera6DOF_host = 'hook'
    local f, e = loadfile(H.lfs.writedir() .. 'Scripts/Camera6DOF/export.lua')
    if not f then err('no se pudo cargar export.lua: ' .. tostring(e)); return false end
    setfenv(f, env)
    local ok, e2 = pcall(f)
    if not ok then err('export.lua: ' .. tostring(e2)); return false end
    if type(env.LuaExportAfterNextFrame) ~= 'function' then
        err('export.lua no ha arrancado (mira Camera6DOF_Export.log)'); return false
    end
    EN.env = env
    _G.__Camera6DOF_engine = env                 -- para las pruebas (dev/tests) y para depurar
    note(string.format('arrancado (%s): %d funciones Lo* de la tabla Export', tostring(why), n))
    return true
end

-- cada fotograma, despues del tick del hook
function H.engineFrame()
    local env = EN.env
    if not env then return end
    EN.frames = EN.frames + 1
    if type(env.LuaExportBeforeNextFrame) == 'function' then
        local ok, e = pcall(env.LuaExportBeforeNextFrame)
        if not ok then err('antes del fotograma: ' .. tostring(e)) end
    end
    local ok, e = pcall(env.LuaExportAfterNextFrame)
    if not ok then err('fotograma: ' .. tostring(e)) end
end

end
