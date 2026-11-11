-- Camera6DOF - export.lua   (motor del mod; lo carga hook_engine.lua dentro del hook)
-- Hecho por Deliverator. Se puede redistribuir citando la autoria; no se permite su uso comercial sin contacto previo con el autor.
-- Desde la v0.15.0 corre solo en el hook de DCS (hook_engine.lua lo carga con las funciones Lo* de la tabla Export del hook), despues
-- de mover los aviones y antes de dibujar. Si lo carga Scripts\Export.lua (instalaciones anteriores), no hace nada.
-- Define Camera6DOF_Set() / _BM() / _Reload(), que el hook llama por el canal UDP local (link.lua), y mueve la camara
-- con LoGetCameraPosition / LoSetCameraPosition. Lo que el hook necesita saber (vista externa, avisos, objetivo...) va por el
-- mismo canal.
-- Desde la v0.6.0 el trabajo esta repartido en modulos (misma carpeta), que este archivo carga y une:
--   vec.lua         vectores y cuaterniones
--   views.lua       vista en la que esta la camara (F11 u otra)
--   motion.lua      modelo de movimiento de los viajes
--   chase.lua       vista de avion (persecucion, onboard, orbita libre)
--   control.lua     botones
--   freecam.lua     movimiento con los ejes, seguimiento, nivelado, camara en mano
--   director.lua    quien mueve la camara en cada fotograma
--   bookmarks.lua   marcadores, salto de grupo, eleccion del objetivo (ya era un modulo)
--
-- Convenciones (comprobadas en el autotest: la camara avanza por cam.x):
--   cam.x = hacia donde mira, cam.y = arriba, cam.p = posicion.
--   "derecha" se calcula como adelante x arriba (sistema dextrogiro), sin
--   depender de cam.z; al guardar, cam.z conserva su signo original.

local lfs = require('lfs')
local S   = dofile(lfs.writedir() .. 'Scripts/Camera6DOF/shared.lua')
-- El motor corre en el hook (v0.14.0; desde la v0.15.0 solo ahi): la camara se pone despues de mover los aviones, con los de ese
-- mismo fotograma. Cargado desde Scripts\Export.lua (la linea de versiones anteriores) no hace nada; al reproducir una grabacion
-- (dev/grabador, __Camera6DOF_replay) se carga como en el hook.
local ENV0 = (getfenv and getfenv(1)) or _G
if rawget(ENV0, '__Camera6DOF_host') ~= 'hook' and not rawget(ENV0, '__Camera6DOF_replay') then
    -- (sin abrir Camera6DOF_Export.log: es el log del motor, que lo abre el hook)
    pcall(S.journal, 'export', 'export.lua cargado desde Scripts\\Export.lua: ya no hace falta (el mod corre en el hook); se puede quitar su linea')
    return
end
S.journal('export', 'carga del motor (hook); Export.log anterior: ' .. S.fileInfo(lfs.writedir() .. 'Logs/Camera6DOF_Export.log'))
local cfg = S.load()
S.setJournal(cfg.debug.journal)
local log = S.logger('Camera6DOF_Export.log', 1500)

-- Canal con el hook (link.lua): Export escucha en cfg.udp_port y envia al hook en udp_port + 200.
local LINKMOD = dofile(lfs.writedir() .. 'Scripts/Camera6DOF/link.lua')
local LINK = nil
local C = { S = S, log = log, cfg = cfg }   -- contexto comun de los modulos (C.cfg se cambia al recargar)
local linkSess = string.format('%x-%x', os.time() % 16777216, math.floor((os.clock() * 1000) % 65536))
local function hookSend(kind, data) if LINK then return LINK:send(kind, data) end return false end
C.hookSend = hookSend
-- Hora del fotograma: todos los modulos usan la misma hora en un fotograma (la de su comienzo; fuera de un fotograma, os.clock).
-- Asi el resultado no depende de lo que tarden los demas scripts de Export.lua ni el propio mod dentro del fotograma, y una
-- grabacion (recorder.lua) se reproduce igual.
local frameT = nil
function C.now() return frameT or os.clock() end
function C.setFrameTime(t) frameT = t end
-- Reloj suavizado (v0.8.1). os.clock en DCS va a saltos de 1 ms: a 90 fotogramas por segundo los fotogramas miden 11 o 12 ms segun
-- el redondeo, aunque en realidad son iguales. Con esa hora, todo lo que se mueve con la velocidad (seguimiento, vista de avion,
-- marcadores) avanzaba un 9 % de mas o de menos en fotogramas sueltos y el avion "vibraba" adelante y atras en pantalla. La hora
-- del fotograma sale de la media de los ultimos fotogramas y se corrige poco a poco hacia os.clock (sin acumular desfase).
-- Tras una pausa (mas de 0.25 s) o si el reloj va hacia atras, se empieza de nuevo.
local CLK = { raw = nil, t = nil, dt = 1 / 60 }
function C.frameClock(raw)
    if rawget((getfenv and getfenv(1)) or _G, '__Camera6DOF_rawclock') then return raw end   -- reproduccion fiel de grabaciones antiguas (dev/grabador)
    if not CLK.raw or raw - CLK.raw > 0.25 or raw <= CLK.raw then
        CLK.t = raw
    elseif raw - CLK.raw > 2.5 * CLK.dt then
        -- tiron (un fotograma que tarda mucho mas): la hora salta con el, sin tocar la duracion media (v0.8.3; antes la media se
        -- desajustaba y lo que se mueve con la hora iba a tirones durante un par de segundos)
        CLK.t = raw
    else
        local d = raw - CLK.raw
        CLK.dt = CLK.dt + (d - CLK.dt) * 0.05
        local pred = CLK.t + CLK.dt
        CLK.t = pred + (raw - pred) * 0.02
    end
    CLK.raw = raw
    return CLK.t
end
-- tiempo de simulacion de este fotograma en ms (camara en mano onboard, chase.lua), o nil
function C.modelTimeMs()
    local ok, t = pcall(function() return type(LoGetModelTime) == 'function' and LoGetModelTime() or nil end)
    t = ok and tonumber(t) or nil
    if not t or t ~= t then return nil end
    return math.floor(t * 1000 + 0.5)
end
-- los datos que antes iban a archivos de Logs\: se escriben igual (write / close) y salen como un mensaje al cerrar
local function hookFile(kind)
    local b = {}
    return { write = function(_, x) b[#b + 1] = tostring(x) end,
             close = function() hookSend(kind, (table.concat(b):gsub('[\r\n]+$', ''))) end }
end
S.hookFile = hookFile      -- por S (ya visible en todas las funciones): step() no admite mas upvalues (limite de Lua 5.1)
local function openLink()
    -- En el entorno Export, require('socket') encuentra bin\lua-socket.dll (que no es el modulo 'socket') y falla con
    -- "No se encontro el proceso especificado". Hay que anadir antes la carpeta LuaSocket de DCS (lo mismo que hacen SRS o Tacview).
    if not _G.__Camera6DOF_luasocket then
        _G.__Camera6DOF_luasocket = true
        local okD, dir = pcall(lfs.currentdir)
        dir = (okD and type(dir) == 'string' and dir ~= '') and dir:gsub('[\\/]$', '') or '.'
        package.path = dir .. '/LuaSocket/?.lua;' .. package.path
        package.cpath = package.cpath .. ';' .. dir .. '/LuaSocket/?.dll'
    end
    local peer = LINKMOD.hookPort(cfg.udp_port)
    if LINK and LINK:isOpen() and LINK.port == cfg.udp_port then LINK.peer = peer; return true end
    if _G.__Camera6DOF_link then pcall(function() _G.__Camera6DOF_link:close() end); _G.__Camera6DOF_link = nil end   -- Export recargado
    local ok, socket = pcall(require, 'socket')
    if not ok or type(socket) ~= 'table' then log('ERROR canal: no se pudo cargar socket: ' .. tostring(socket)); return false end
    LINK = LINK or LINKMOD.new(socket, S.instanceKey(), log)
    local okO, why = LINK:open(cfg.udp_port, peer)
    if not okO then
        log('ERROR canal: no se pudo abrir 127.0.0.1:' .. cfg.udp_port .. ' (' .. tostring(why) .. '). ?Otra instancia de DCS usa el mismo ' ..
            'udp_port? Pon uno distinto en el Config\\Camera6DOF.lua de cada instancia.')
        return false
    end
    _G.__Camera6DOF_link = LINK
    log(string.format('canal: escuchando al hook en 127.0.0.1:%d; envio al hook en 127.0.0.1:%d', cfg.udp_port, peer))
    LINK:send('hello', linkSess .. ' ' .. S.VERSION)
    return true
end

-- Marcadores de camara (bookmarks.lua). Export avisa al hook por archivo (texto y FOV del marcador).
local BM, bmRun, bmN = nil, string.format('%x', os.time() % 1000000), 0
do
    local okM, modOrErr = pcall(function()
        -- en el hook, _G no tiene las funciones Lo*: se carga con el entorno del motor
        local f, e = loadfile(lfs.writedir() .. 'Scripts/Camera6DOF/bookmarks.lua')
        if not f then error(e) end
        setfenv(f, (getfenv and getfenv(1)) or _G)
        return f()
    end)
    if okM and type(modOrErr) == 'function' then
        local okB, m = pcall(modOrErr, { log = log, now = function() return C.now() end,
            -- velocidad de la camara al empezar este fotograma (m/s y rad/s; nil si no se sabe), para viajes sin tiron
            camVel = function() if C.camObs then return C.camObs.vel(C.now()) end return nil end,
            -- vista de avion (chase.lua): con ella encendida, los marcadores son los del avion seguido (v0.9.3)
            chase = function() return C.chase end,
            -- nivelado pedido (0 nada, 1 cabeceo, 2 alabeo, 3 ambos): los viajes a marcadores de F11 llegan nivelados (v0.13.0)
            level = function() if C.free and C.free.level then return C.free.level() end return 0 end })
        if okB and type(m) == 'table' then
            BM = m
            if BM.setTrackParams then BM.setTrackParams(cfg.track.approach, cfg.track.switch_margin / 100, cfg.track.hop_hold) end
            BM.setNotify(function(text, fov, dur, label)
                bmN = bmN + 1
                local f = S.hookFile('bm')
                if f then
                    -- quinto campo: etiqueta para el control remoto ("bm i n nombre" o "grp i n nombre"), vacia si no hay
                    f:write(string.format('%s-%d\t%s\t%s\t%s\t%s\n', bmRun, bmN, fov and string.format('%.3f', fov) or '-',
                        string.format('%.3f', tonumber(dur) or 0), (tostring(text):gsub('[\r\n\t]', ' ')), (tostring(label or ''):gsub('[\r\n\t]', ' '))))
                    f:close()
                end
                log('marcadores: ' .. tostring(text))
            end)
        else
            log('ERROR cargando marcadores: ' .. tostring(m))
        end
    else
        log('ERROR cargando bookmarks.lua: ' .. tostring(modOrErr))
    end
end

local seenErrors, nErrors = {}, 0
local function noteError(msg)
    if seenErrors[msg] or nErrors >= 10 then return end
    seenErrors[msg] = true
    nErrors = nErrors + 1
    log('ERROR: ' .. msg)
end
C.noteError, C.BM = noteError, BM
-- aviso en pantalla (lo muestra el hook, como los de los marcadores)
function C.notifyText(text)
    bmN = bmN + 1
    hookSend('bm', string.format('%s-%d\t-\t0.000\t%s\t', bmRun, bmN, (tostring(text):gsub('[\r\n\t]', ' '))))
    log(tostring(text))
end

-- Modulos: se cargan en el mismo entorno que este archivo (el de Export)
local ENV = (getfenv and getfenv(1)) or _G      -- entorno donde se definen las funciones Camera6DOF_*
local function module(name)
    local f, err = loadfile(lfs.writedir() .. 'Scripts/Camera6DOF/' .. name)
    if not f then error(name .. ': ' .. tostring(err)) end
    if setfenv then setfenv(f, ENV) end
    return f()
end
local okMods, errMods = pcall(function()
    C.vec = module('vec.lua')
    do      -- modelo de movimiento (motion.lua; recibe vec.lua)
        local f, err = loadfile(lfs.writedir() .. 'Scripts/Camera6DOF/motion.lua')
        if not f then error('motion.lua: ' .. tostring(err)) end
        if setfenv then setfenv(f, ENV) end
        C.motion = f(C.vec)
        C.camObs = C.motion.observer()
    end
    C.views = module('views.lua')(C)
    C.free = module('freecam.lua')(C)
    C.chase = module('chase.lua')(C)
    C.control = module('control.lua')(C)
    C.director = module('director.lua')(C)
    C.rec = module('recorder.lua')(C)
end)
if not okMods then
    log('ERROR: no se pudieron cargar los modulos de Camera6DOF (' .. tostring(errMods) .. '). Reinstala la carpeta Scripts\\Camera6DOF completa.')
    return                       -- sin el mod, pero sin romper Export.lua ni a los demas scripts
end
local V, FC, D, REC = C.views, C.free, C.director, C.rec
ENV.__Camera6DOF_C = C          -- contexto comun, para reproducir grabaciones (dev/grabador) y depurar

-- Camara dentro del fotograma. DCS devuelve en LoGetCameraPosition la camara del comienzo del fotograma aunque el mod ya la haya
-- puesto en ese fotograma (se ve en la grabacion del 3-11). Si dos partes del mod mueven la camara en el mismo fotograma (p. ej. el
-- marcador termina y el movimiento normal sigue), la segunda partia de la pose vieja y deshacia el ultimo paso de la primera.
-- Ahora, dentro de un fotograma, leer la camara despues de ponerla devuelve la que puso el mod (todos los modulos, tambien
-- bookmarks.lua, usan las funciones de este entorno).
do
    local camSet = nil
    local function copyCam(c)
        if type(c) ~= 'table' then return c end
        local r = {}
        for k, v in pairs(c) do
            if type(v) == 'table' then r[k] = { x = v.x, y = v.y, z = v.z } else r[k] = v end
        end
        return r
    end
    local realGet, realSet = ENV.LoGetCameraPosition, ENV.LoSetCameraPosition
    function C.frameCamGet() return camSet end
    if type(realGet) == 'function' and type(realSet) == 'function' then
        local function get(...)
            if camSet then return copyCam(camSet) end
            return realGet(...)
        end
        local function set(c, ...) local r = realSet(c, ...); if type(c) == 'table' then camSet = copyCam(c) end; return r end
        ENV.LoGetCameraPosition, ENV.LoSetCameraPosition = get, set
    end
    function C.frameCamReset() camSet = nil end
end

-- Botones (control.lua, v0.11.0): el hook dice que boton se ha pulsado; Export decide que hace segun la vista
function Camera6DOF_Btn(name, arg, fov, map, freeCode)
    if not cfg.enabled then return 'ok' end
    local ok, res = pcall(C.control.button, name, arg, fov, map, freeCode)
    if not ok then noteError('botones: ' .. tostring(res)); return 'err:' .. tostring(res) end
    return res
end

-- Grabador (recorder.lua): op = on | off | toggle
function Camera6DOF_Rec(op)
    op = tostring(op)
    local want = (op == 'on') or (op == 'toggle' and not REC.active())
    if want then REC.start('orden ' .. op) else REC.stop('orden ' .. op) end
    return 'ok'
end

-- El hook lo llama al iniciar cada mision: relee Config\Camera6DOF.lua tambien aqui
function Camera6DOF_Set(...) return FC.set(...) end

function Camera6DOF_Reload()
    cfg = S.load()
    C.cfg = cfg
    if BM then pcall(BM.reset) end
    if C.control then pcall(C.control.reset) end
    if BM and BM.setTrackParams then pcall(BM.setTrackParams, cfg.track.approach, cfg.track.switch_margin / 100, cfg.track.hop_hold) end
    pcall(openLink)
    if cfg.debug.record and not REC.active() then
        local okR, errR = pcall(REC.start, 'debug.record al empezar la mision')
        if not okR then noteError('grabador: ' .. tostring(errR)) end
    end
    log(string.format('configuracion recargada (velocidad=%g m/s y %g grad/s)%s', cfg.speed.move, cfg.speed.turn,
        S.lastError and ('  AVISO: ' .. S.lastError) or ''))
    return 'ok'
end

---------------------------------------------------------------------------
-- Vista nueva: return Camera6DOF_BM('enter', capa, mapa, fov, duracion, 0). El hook avisa de la capa de entrada de DCS
-- (free = F11, object = vista de objeto de DCS, none = cualquier otra), que solo ve el. Desde la v0.11.0 es lo unico que hace
-- Camera6DOF_BM: los botones (marcadores, vistas, vista de avion) van por Camera6DOF_Btn (control.lua).
---------------------------------------------------------------------------
function Camera6DOF_BM(action, kind, map, fov, duration, n)
    if not cfg.enabled then return 'ok' end
    if action ~= 'enter' then return 'err:Camera6DOF_BM solo admite enter (los botones van por Camera6DOF_Btn)' end
    local k = (kind == 'free' or kind == 'object') and kind or 'none'
    if k ~= V.layer then
        if BM and BM.setView then pcall(BM.setView, k) end
        V.setLayer(k)
    end
    if not BM then return 'ok' end
    local ok, res = pcall(BM.command, 'enter', k, map, fov, duration, n)
    if not ok then
        noteError('marcadores: ' .. tostring(res))
        return 'err:' .. tostring(res)
    end
    return 'ok'
end

---------------------------------------------------------------------------
-- Ordenes del hook por el canal (link.lua): 'call <sesion> <n>\t<llamada>'. Solo se ejecutan las de numero nuevo de cada sesion
-- del hook y solo si son llamadas exactas a Camera6DOF_Set/BM/Btn/Rec/Reload. Si la llamada no devuelve 'ok', se le contesta
-- 'res <n>\t<resultado>' para que lo anote.
---------------------------------------------------------------------------
-- Las ordenes NO se pasan a loadstring: se analizan con un tokenizador estricto (solo numeros y cadenas simples entre
-- comillas) y se llama a la funcion directamente. Asi no cabe ninguna otra sintaxis aunque otro proceso escriba en el puerto.
local BRIDGE_FN = { Camera6DOF_Set = true, Camera6DOF_BM = true, Camera6DOF_Rec = true, Camera6DOF_Btn = true }
local function parseCall(src)
    if src:find('^return Camera6DOF_Reload and Camera6DOF_Reload%(%) or "[%w _]*"$')
        or src == 'return Camera6DOF_Reload and Camera6DOF_Reload()' then
        return 'Camera6DOF_Reload', {}
    end
    local name, body = src:match('^return (Camera6DOF_%a+)%((.*)%)$')
    if not name or not BRIDGE_FN[name] or #body > 400 then return nil end
    local args, pos = {}, 1
    if body == '' then return name, args end
    while true do
        local tok
        local str, e = body:match('^"([%w%.,%+%-_ ]*)"()', pos)
        if str then
            args[#args + 1] = str; pos = e
        else
            local num; num, e = body:match('^([%+%-]?%d+%.?%d*[eE]?[%+%-]?%d*)()', pos)
            if not num then num, e = body:match('^([%+%-]?%.%d+)()', pos) end
            local v = num and tonumber(num)
            if not v or v ~= v or v == math.huge or v == -math.huge then return nil end
            args[#args + 1] = v; pos = e
        end
        if #args > 16 then return nil end
        if pos == #body + 1 then return name, args end
        if body:sub(pos, pos) ~= ',' then return nil end
        pos = pos + 1
    end
end
local callSess, callLast, callRuns, callBad = nil, 0, 0, 0
local function onCall(data)
    local sess, n, src = data:match('^(%S+) (%d+)\t([^\r\n]+)$')
    n = tonumber(n)
    if not n then callBad = callBad + 1; return end
    if sess ~= callSess then callSess, callLast = sess, 0 end          -- hook nuevo (DCS reiniciado): se empieza de cero
    if n <= callLast then return end                                   -- repetida o atrasada
    callLast = n
    local name, args = parseCall(src)
    local fn = name and ENV[name]
    if not fn then
        callBad = callBad + 1
        noteError('canal: orden rechazada: ' .. src:sub(1, 60))
        return
    end
    if name == 'Camera6DOF_Set' then C.lastSetSrc = src end        -- para el estado inicial de una grabacion (recorder.lua)
    local ok, res
    if name == 'Camera6DOF_Reload' then ok, res = pcall(fn) else ok, res = pcall(fn, unpack(args)) end
    callRuns = callRuns + 1
    if callRuns == 1 then log('canal: primera orden del hook recibida') end
    if not ok then res = 'err:' .. tostring(res); noteError('canal: ' .. tostring(res)) end
    if res ~= 'ok' then hookSend('res', n .. '\t' .. tostring(res):gsub('[\r\n]', ' ')) end
end
local aliveT = -1e9
local function linkTick(now)
    if not LINK or not LINK:isOpen() then
        if now >= (_G.__Camera6DOF_linkRetry or 0) then _G.__Camera6DOF_linkRetry = now + 5; pcall(openLink) end
        if not LINK or not LINK:isOpen() then return end
    end
    LINK:poll(function(kind, data)
        REC.msg(kind, data)
        if kind == 'call' then onCall(data)
        elseif kind == 'hi' then LINK:send('hello', linkSess .. ' ' .. S.VERSION) end   -- el hook pregunta si hay Export
    end)
    if now - aliveT >= 1 then aliveT = now; LINK:send('alive', linkSess) end
end
pcall(openLink)

---------------------------------------------------------------------------
-- Lo que llama hook_engine.lua: cada fotograma (antes y despues, como en Export: los nombres se conservan) y al acabar la mision
---------------------------------------------------------------------------
C.linkTick = linkTick

function LuaExportAfterNextFrame() D.frame() end
-- solo para el grabador (tiempo de simulacion, lineas U; v0.8.3)
function LuaExportBeforeNextFrame()
    if REC and REC.on then pcall(REC.before) end
end

function LuaExportStop()
    pcall(REC.stop, 'fin de la mision')
    if LINK then pcall(function() LINK:close() end) end
    _G.__Camera6DOF_link = nil
    log(string.format('canal: ordenes del hook ejecutadas=%d rechazadas=%d; mensajes enviados=%d recibidos=%d', callRuns, callBad,
        LINK and LINK.sent or 0, LINK and LINK.recv or 0))
    log(string.format('LuaExportStop (pasos con movimiento=%d, camara recolocada por DCS=%d)', FC.stats()))
end

log(string.format('export.lua v%s cargado en el hook (modo=%s, velocidad=%g m/s y %g grad/s)%s',
    S.VERSION, cfg.apply_mode, cfg.speed.move, cfg.speed.turn,
    S.lastError and ('  AVISO: ' .. S.lastError) or ''))
