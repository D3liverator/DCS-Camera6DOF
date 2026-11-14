-- Camera6DOF - hook_engine.lua   (entorno GUI de DCS; lo carga Scripts\Hooks\Camera6DOF-hook.lua)
-- Hecho por Deliverator. Se puede redistribuir citando la autoria; no se permite su uso comercial sin contacto previo con el autor.
-- Motor del mod en el hook (v0.14.0; desde la v0.15.0 es el unico sitio donde corre).
-- H = estado comun del hook y sus modulos (ver Camera6DOF-hook.lua).
return function(H)

-- Hasta la v0.13 el motor (engine.lua, entonces export.lua, y sus modulos: director, camara libre, vista de avion, marcadores, botones, grabador) corria
-- en el entorno Export de DCS, que pone la camara antes de mover los aviones: habia que prever el fotograma siguiente y, en
-- multijugador, eso no se puede hacer bien. El hook corre despues de mover los aviones y antes de dibujar, y tiene la misma API
-- (tabla Export: sonda del 11-11, en un jugador y en multijugador):
--   - engine.lua se carga con un entorno propio (ENV) en el que las funciones Lo* son las de la tabla Export del hook.
--   - se arranca en cada mision (onSimulationStart) y se para al acabar (Camera6DOF_Stop); en cada fotograma corre despues de lo del
--     hook (onSimulationFrame: tick y luego el motor), asi que las ordenes que el hook manda en ese fotograma le llegan en el mismo.
--   - el hook y el motor se hablan por dos colas (EN.bus, v0.16.0; antes, un canal UDP local): inbox = ordenes del hook, que el
--     motor recoge al empezar su fotograma; outbox = lo que el motor cuenta, que el hook recoge en su tick siguiente.
local EN = { env = nil, bus = nil, errs = 0, frames = 0 }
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

function H.engineStop(why)
    local env = EN.env
    if not env then return end
    EN.env, EN.bus = nil, nil
    _G.__Camera6DOF_engine = nil
    if type(env.Camera6DOF_Stop) == 'function' then
        local ok, e = pcall(env.Camera6DOF_Stop)
        if not ok then err('al parar: ' .. tostring(e)) end
    end
    note(string.format('parado (%s; %d fotogramas)', tostring(why), EN.frames))
end

function H.engineStart(why)
    H.engineStop('arranque nuevo')
    EN.errs, EN.frames = 0, 0
    local E = exportApi()
    if not E or type(E.LoSetCameraPosition) ~= 'function' or type(E.LoGetCameraPosition) ~= 'function' then
        note('AVISO: el hook no tiene la API de Export (tabla Export); el mod no movera la camara')
        return false
    end
    -- entorno del motor: lo del hook (_G) mas las funciones Lo* de la tabla Export (se buscan en ella cada vez: lo que se lee de DCS
    -- es siempre lo de la tabla; el grabador puede poner sus envolturas en el propio entorno)
    local n = 0
    for k, v in pairs(E) do if type(k) == 'string' and k:sub(1, 2) == 'Lo' and type(v) == 'function' then n = n + 1 end end
    local env = setmetatable({}, { __index = function(_, k)
        if type(k) == 'string' and k:sub(1, 2) == 'Lo' then
            -- primero la tabla Export (la de DCS); v0.16.2: las pruebas tambien van por aqui (antes, por las Lo* sueltas de _G, y el
            -- camino de DCS no se probaba). Si no esta en la tabla, una suelta (solo pruebas antiguas que la ponen solo ahi).
            local X = rawget(_G, 'Export')
            local v = type(X) == 'table' and rawget(X, k) or nil
            if v ~= nil then return v end
            local g = rawget(_G, k)
            if type(g) == 'function' then return g end
        end
        return _G[k]
    end })
    -- lo de Lua que el motor usa a cada paso, directamente en su entorno (sin pasar por la funcion de arriba en cada acceso)
    for _, k in ipairs({ 'math', 'string', 'table', 'type', 'pairs', 'ipairs', 'tostring', 'tonumber', 'pcall', 'select', 'unpack', 'next',
        'rawget', 'rawset', 'setmetatable', 'getmetatable', 'error', 'io', 'os' }) do env[k] = _G[k] end
    if type(rawget(E, 'os')) == 'table' then env.os = rawget(E, 'os') end    -- pruebas (dev/tests): reloj del arnes
    local bus = { inbox = {}, outbox = {} }
    env.__Camera6DOF_bus = bus
    bus.tr = H.tr                          -- idioma de los avisos que el motor muestra por su cuenta (dof.lua)
    local f, e = loadfile(H.lfs.writedir() .. 'Scripts/Camera6DOF/engine.lua')
    if not f then err('no se pudo cargar engine.lua: ' .. tostring(e)); return false end
    setfenv(f, env)
    local ok, e2 = pcall(f)
    if not ok then err('engine.lua: ' .. tostring(e2)); return false end
    if type(env.Camera6DOF_Frame) ~= 'function' then
        err('engine.lua no ha arrancado (mira Camera6DOF_Engine.log)'); return false
    end
    EN.env, EN.bus = env, bus
    _G.__Camera6DOF_engine = env                 -- para las pruebas (dev/tests) y para depurar
    note(string.format('arrancado (%s): %d funciones Lo* de la tabla Export', tostring(why), n))
    return true
end

-- cada fotograma, despues del tick del hook
function H.engineFrame()
    local env = EN.env
    if not env then return end
    EN.frames = EN.frames + 1
    local ok, e = pcall(env.Camera6DOF_Frame)
    if not ok then err('fotograma: ' .. tostring(e)) end
end

end
