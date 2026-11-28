-- Camera6DOF - Camera6DOF-hook.lua   (entorno GUI de DCS)
-- Hecho por Deliverator. Se puede redistribuir citando la autoria; no se permite su uso comercial sin contacto previo con el autor.
-- Lee los ejes y botones de los dispositivos configurados (mando, pedales, SpaceMouse...) creando una capa de entrada
-- propia, como hace el visualizador de dispositivos de DCS, y mueve la camara libre (F11; dentro de ella, la vista de avion)
-- pasando las ordenes al motor del mod (engine.lua, que corre aqui mismo: hook_engine.lua), igual en un jugador y en multijugador. Las demas
-- vistas de DCS (cabina, F2, Ctrl der.+F2, mapa) son de DCS: el mod no las toca (desde la v0.10.0).
-- Cada eje puede venir de un dispositivo distinto.
-- El zoom cambia el campo de vision con DCS.setCurrentFOV (modo 'fov'); los modos 'keys' / 'axis' usan comandos de DCS.
-- Desde la v0.6.1 el trabajo esta repartido en modulos de Scripts\Camera6DOF (no en Hooks: DCS ejecutaria cualquier .lua de esa
-- carpeta como un hook), que se cargan en este orden:
--   hook_input.lua     botones, capa de entrada, lectura de ejes (con shift), velocidad
--   hook_instance.lua  varias instancias de DCS
--   hook_zoom.lua      zoom (FOV, limites de View.lua, cambio de vista) y zoom automatico
--   hook_viewcmd.lua   botones de vista y de marcadores: se mandan al motor (Camera6DOF_Btn), que decide (v0.11.0)
--   hook_remote.lua    control remoto (Touch Portal)
--   hook_engine.lua    motor del mod (v0.14.0): engine.lua y sus modulos corren dentro del hook
-- Este archivo: configuracion, canal con Export, marcadores, envio de ordenes, bucle de cada fotograma y callbacks de DCS.
-- Lo que comparten se guarda en la tabla H (H.cfg, H.log, H.FEATS, H.curLayer...); lo propio de cada parte es local.

if _G.__Camera6DOF_hook_loaded then return end
_G.__Camera6DOF_hook_loaded = true

local H = {}                  -- estado comun del hook y sus modulos
H.lfs = require('lfs')
H.S   = dofile(H.lfs.writedir() .. 'Scripts/Camera6DOF/shared.lua')
H.S.journal('hook', 'v' .. H.S.VERSION .. ' carga del hook; Hook.log anterior: ' .. H.S.fileInfo(H.lfs.writedir() .. 'Logs/Camera6DOF_Hook.log'))
H.cfg = H.S.load()
-- idioma de lo que ve el usuario (avisos en pantalla y textos para Touch Portal): i18n.lua traduce al mostrarlo
do
    local ok, I = pcall(dofile, H.lfs.writedir() .. 'Scripts/Camera6DOF/i18n.lua')
    if ok and type(I) == 'table' then H.I18N = I; I.set(H.cfg and H.cfg.language) else H.I18N = nil end
end
function H.tr(text) if H.I18N then return H.I18N.tr(text) end return text end
H.S.setJournal(H.cfg.debug.journal)
H.log, H.logReset = H.S.logger('Camera6DOF_Hook.log', H.cfg.debug.max_log_lines)
H.logCmd, H.logCmdReset = H.S.logger('Camera6DOF_Commands.log', 2500)

-- Carga un modulo del hook (Scripts\Camera6DOF\<nombre>) con el mismo entorno que este archivo. Si falta o tiene un error, se
-- anota y el hook no sigue (el mod no actua, pero DCS no se ve afectado).
local function hookModule(name)
    local ok, err = pcall(function()
        local f, e = loadfile(H.lfs.writedir() .. 'Scripts/Camera6DOF/' .. name)
        if not f then error(e) end
        if setfenv and getfenv then setfenv(f, getfenv(1)) end
        f()(H)
    end)
    if not ok then
        H.log('ERROR: no se pudo cargar ' .. name .. ' (' .. tostring(err) .. '). Reinstala la carpeta Scripts completa (Hooks y Camera6DOF).')
        H.S.journal('hook', 'ERROR modulo ' .. name .. ': ' .. tostring(err))
    end
    return ok
end

H.LAYER  = 'Camera6DOF'
H.OFFSET = 99999           -- mismo desplazamiento de accion que usa el visualizador de DCS

H.Input, H.InputUtils = nil, nil
H.srcByKey = {}            -- clave(deviceId, evento) -> { dev = nombre del dispositivo, src = JOY_X... }
H.raw      = {}            -- raw[dispositivo][eje] = ultimo valor leido
H.rawUsed  = {}            -- movimiento -> lectura cruda que lo gobierna (para el indicador)
local ORDER    = { 'forward', 'right', 'up', 'tilt', 'roll', 'pan', 'zoom' }
H.layerOk, H.rebuilds, H.lastEnsure = false, 0, -1e9
H.freecam = false
local lastSentZero = true
local sentCount, sendFail = 0, 0
local seenResults, nResults = {}, 0
local overlayFail, lastOverlay, readyAt = 0, -1e9, nil
H.keyByKey = {}        -- clave(deviceId, evento) -> { dev = nombre, src = JOY_BTN1... } (botones enlazados)
H.FEATS    = {}        -- funciones con boton: boostMove, boostTurn, level
H.BOOST    = { move = 1, turn = 1 }   -- multiplicadores actuales (rampa)
H.ADJ      = { move = 1, turn = 1 }   -- ajuste de la velocidad base con los botones speed_step
H.azFlag, H.shakeFlag = 0, 0   -- zoom automatico (por distancia y / o encuadre de grupo) / camara en mano activos
H.azDist, H.azFit = false, false   -- que partes del zoom automatico estan activas: por distancia / encuadre de grupo
H.stickyFlag = 0       -- seguimiento fijo
H.trackFlag = 0         -- 1 = seguimiento de objetivo activo
H.levelCode = 0        -- 0 = nada, 1 = cabeceo, 2 = alabeo, 3 = ambos
H.targets = { forward = 0, up = 0, right = 0, pan = 0, tilt = 0, roll = 0, zoom = 0 }
local lastInfo = -1e9

---------------------------------------------------------------------------
-- Utilidades
---------------------------------------------------------------------------
-- Clave numerica (dispositivo, evento): evita crear cadenas por cada evento de entrada
function H.ekey(deviceId, event)
    deviceId, event = tonumber(deviceId), tonumber(event)
    if not deviceId or not event then return nil end
    return deviceId * 16777216 + event
end

function H.noteResult(msg)
    if seenResults[msg] or nResults >= 10 then return end
    seenResults[msg] = true
    nResults = nResults + 1
    H.log('respuesta/fallo del motor: ' .. msg)
end

function H.wanted(deviceName, patterns)
    if #patterns == 0 then return true end
    for _, p in ipairs(patterns) do
        if H.S.deviceMatches(deviceName, p) then return true end
    end
    return false
end

function H.eventName(event)
    if H.InputUtils then
        local ok, n = pcall(H.InputUtils.getDeviceEventName, event)
        if ok and n then return tostring(n) end
    end
    return 'EVENTO' .. tostring(event)
end

-- Texto en pantalla (arriba a la derecha). Desde v0.17.5 SOLO con el indicador de depuracion encendido (debug.overlay): en produccion
-- no sale nada en pantalla. force = true: aviso (configuracion, motor, botones...) que, con el indicador apagado, se anota en el log.
-- (v0.16.6) El texto en pantalla se manda al entorno de la mision con a_do_script, como hacen otros mods: en ese entorno no hay
-- trigger.action y la llamada directa no daba error pero no salia nada (net.dostring_in devuelve el error como texto, no lo lanza).
-- Se prueba la forma con a_do_script y, si DCS dice que falla, la directa; la que funcione se queda para toda la sesion.
-- En multijugador como cliente el entorno de la mision no ejecuta scripts: ahi no hay texto en pantalla (los logs si).
local OV = { mode = nil, noted = false }
local function ovCode(mode, text, seconds)
    local call = 'trigger.action.outText(' .. string.format('%q', text) .. ', ' .. tostring(seconds or 1) .. ', true)'
    if mode == 'a_do_script' then return 'a_do_script(' .. string.format('%q', call) .. ')' end
    return 'return ' .. call
end
local function ovShow(text, seconds)
    if overlayFail >= 5 then return end
    text = H.tr(text)
    local modes = OV.mode and { OV.mode } or { 'a_do_script', 'directo' }
    local why = {}
    for _, mode in ipairs(modes) do
        local ok, res, good = pcall(net.dostring_in, 'mission', ovCode(mode, text, seconds))
        local bad = (not ok) or good == false or (type(res) == 'string' and (res:find('attempt to') or res:find('error') or res:find('nil value')))
        if not bad then
            if OV.mode ~= mode then OV.mode = mode; H.log('texto en pantalla: se manda con ' .. mode) end
            return
        end
        why[#why + 1] = mode .. ': ' .. tostring(res)
    end
    overlayFail = overlayFail + 1
    if not OV.noted then OV.noted = true; H.log('texto en pantalla: DCS no lo acepta (' .. table.concat(why, ' | ') .. '); en multijugador como cliente es lo normal') end
end
function H.overlay(text, seconds, force)
    if not (H.cfg and H.cfg.debug and H.cfg.debug.overlay == true) then
        if force then H.log('texto en pantalla (no se muestra: debug.overlay apagado): ' .. tostring(text):gsub('\n', ' / ')) end
        return
    end
    ovShow(text, seconds)
end
-- Aviso de que el mod no puede mover la camara (sin ejes, sin mandos, configuracion mal, motor parado): sale en pantalla aunque el
-- indicador de depuracion este apagado, una vez por mision, y queda en el log. Sin el, un usuario nuevo no ve nada y no sabe por que.
function H.notice(text, seconds)
    H.log('AVISO en pantalla: ' .. tostring(text):gsub('\n', ' / '))
    ovShow(text, seconds or 15)
end

if not hookModule('hook_input.lua') then return end   -- Botones, capa de entrada de DCS, lectura de ejes (con shift) y velocidad (aumentada / subir-bajar).
-- Ordenes al motor (engine.lua, hook_engine.lua): desde la v0.16.0 por una cola en memoria (H.EN.bus.inbox; antes, un canal UDP
-- local). Cada orden es el texto de una llamada a una funcion Camera6DOF_* (lo mismo que guarda el grabador); el motor las recoge
-- al empezar su fotograma, que va despues del tick del hook, y solo contesta si algo falla ('res'). Lo que el motor publica
-- (avisos, objetivo, aeronave en vista, zoom automatico, vista) llega por la cola de vuelta (outbox) y se guarda en LK.last.
H.LK = { last = {}, lastT = {} }
local linkSeq, linkRecv, engineFresh = 0, 0, false
-- Devuelve ok, respuesta. La respuesta del motor no se espera: si algo falla, llega luego como 'res'.
function H.toExport(src)
    local bus = H.EN and H.EN.bus
    if not bus then return false, 'motor parado' end
    linkSeq = linkSeq + 1
    bus.inbox[#bus.inbox + 1] = { 'call', src }
    local tap = rawget(_G, '__Camera6DOF_tap')         -- solo pruebas (dev/tests): copia de las ordenes
    if type(tap) == 'table' then tap[#tap + 1] = src end
    return true, 'ok'
end
local function linkLabel()
    return (H.EN and H.EN.env) and 'motor OK' or 'motor parado'
end
---------------------------------------------------------------------------
-- Marcadores de camara. El trabajo (leer/escribir archivos, viaje de la camara, que marcadores segun la vista) lo hace Export;
-- aqui se mandan los botones y se aplica el campo de vision (DCS.setCurrentFOV solo existe en el hook).
-- Export avisa por el canal ('bm'): "id<TAB>fov<TAB>duracion<TAB>texto<TAB>etiqueta".
---------------------------------------------------------------------------
local bmLast = nil
-- ultimo aviso del motor y ultimo marcador / grupo (para el control remoto)
H.NOTE = { msg = '', bm_i = 0, bm_n = 0, bm_name = '', grp_i = 0, grp_n = 0, grp_name = '' }
local function noteReset(all)
    H.NOTE.bm_i, H.NOTE.bm_n, H.NOTE.bm_name = 0, 0, ''
    if all then H.NOTE.msg, H.NOTE.grp_i, H.NOTE.grp_n, H.NOTE.grp_name = '', 0, 0, '' end
end
H.fovT = nil                             -- transicion del FOV { from, to, t0, dur }
function H.fovSet(v)
    local ok, e = pcall(DCS.setCurrentFOV, v)
    if not ok then H.log('setCurrentFOV fallo: ' .. tostring(e)) end
end
local function mapName()
    local ok, m = pcall(DCS.getMissionTheatre)
    m = ok and tostring(m or '') or ''
    m = m:gsub('[^%w_%- ]', '_')
    if m == '' then m = 'Mapa' end
    return m
end
-- aviso de la capa nueva al motor (Camera6DOF_BM 'enter'): la pila de entrada solo la ve el hook
local function bmSendRaw(action, kind, index, dur)
    local okF, fov = pcall(DCS.getCurrentFOV)
    local code = string.format('return Camera6DOF_BM(%q,%q,%q,%.3f,%.3f,%d)', action, kind, mapName(),
        (okF and tonumber(fov)) or 0, dur or H.cfg.bookmarks.duration, tonumber(index) or 0)
    local ok, res = H.toExport(code)
    if not ok or (res ~= nil and tostring(res) ~= 'ok') then H.noteResult('[marcadores ' .. tostring(res) .. ']') end
end
-- botones de marcadores e ir a marcador N (v0.11.0): los decide el motor (control.lua) segun la vista; ver H.sendBtn (hook_viewcmd.lua)
-- v0.12.0, con views.buttons = 'select': marcador siguiente / anterior solo eligen el marcador de F11 (Libre lo toma); guardar y
-- borrar, como antes
H.bookmarkCmd = function(action)
    if (action == 'next' or action == 'prev') and H.selectModel() then H.sendBtn('sel_bm_' .. action) else H.sendBtn('bm_' .. action) end
end
function H.bookmarkGoto(n)
    n = math.floor(tonumber(n) or 0)
    if n < 1 then return end
    H.log(string.format('boton remoto: ir a marcador %d', n))
    H.sendBtn('bm_goto', n)
end
local simOn = false                               -- hay una mision en marcha (entre onSimulationStart y onSimulationStop)
hookModule('hook_mandos.lua')     -- Lectura directa de los mandos (c6input.dll): por ahora solo compara con lo que entrega DCS. Si falta o falla, el mod sigue igual.
if not hookModule('hook_instance.lua') then return end   -- Varias instancias de DCS: boton que pasa el foco a la siguiente (vigilante switch_instance.ps1).
local function bmTick(now)
    -- v0.16.2: el zoom de un marcador solo en F11 y en mision (fuera seguia cambiando el zoom de la otra vista hasta acabar el viaje)
    if H.fovT and not (simOn and H.freecam) then H.fovT = nil end
    if H.fovT then
        if H.targets.zoom ~= 0 then
            H.fovT = nil
        else
            local t = H.fovT.dur > 0 and (now - H.fovT.t0) / H.fovT.dur or 1
            if t >= 1 then H.fovSet(H.fovT.to); H.fovT = nil
            else H.fovSet(H.fovT.from + (H.fovT.to - H.fovT.from) * t * t * (3 - 2 * t)) end
        end
    end
end
-- aviso del motor (marcador, salto de grupo, cambio de avion): texto en pantalla, estado para el control remoto y FOV
local function bmApply(t, now)
    if not t or t == bmLast then return end
    bmLast = t
    local id, fov, dur, text, label = t:match('^(%S+)\t(%S+)\t(%S+)\t([^\t\r\n]*)\t?([^\r\n]*)')
    if not id then return end
    if text and text ~= '' then H.overlay(text, 2.5, true); H.NOTE.msg = H.tr(text) end
    local kind, li, ln, lname = (label or ''):match('^(%a+) (%d+) (%d+) ?(.*)$')
    if kind == 'bm' then H.NOTE.bm_i, H.NOTE.bm_n, H.NOTE.bm_name = tonumber(li), tonumber(ln), lname
    elseif kind == 'grp' then H.NOTE.grp_i, H.NOTE.grp_n, H.NOTE.grp_name = tonumber(li), tonumber(ln), lname end
    local fv, du = tonumber(fov), tonumber(dur) or 0
    if fv and fv > 1 and fv < 170 then
        local okC, cur = pcall(DCS.getCurrentFOV)
        cur = okC and tonumber(cur)
        if cur and du > 0 then H.fovT = { from = cur, to = fv, t0 = now, dur = du } else H.fovT = nil; H.fovSet(fv) end
    end
end

local lastCode, lastCodeT = nil, -1e9
-- Las ordenes identicas a la anterior solo se repiten cada 0,3 s (p. ej. con el nivelado activado y sin tocar ningun eje): el
-- motor para la camara si pasa 1 s sin ordenes (freecam.lua).
local function send(force, onlyChanged)
    local okF, fov = pcall(DCS.getCurrentFOV)          -- el FOV actual: el encuadre del seguimiento se mide en fraccion de la imagen
    fov = okF and tonumber(fov) or 0
    if not (fov > 0 and fov < 180) then fov = 0 end
    local code = string.format('return Camera6DOF_Set(%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%q,%.4f,%.4f,%d,%d,%.3f)',
        H.targets.forward or 0, H.targets.up or 0, H.targets.right or 0,
        H.targets.pan or 0, H.targets.tilt or 0, H.targets.roll or 0, 'export_frame',     -- (el modo ya no se usa: se conserva el formato)
        H.BOOST.move * H.ADJ.move, H.BOOST.turn * H.ADJ.turn, H.levelCode, H.trackFlag + 2 * H.azFlag + 4 * H.shakeFlag + 8 * H.stickyFlag, fov)
    local now = DCS.getRealTime()
    if not force and code == lastCode and (onlyChanged or now - lastCodeT < 0.3) then return true end
    lastCode, lastCodeT = code, now
    sentCount = sentCount + 1
    local ok, res = H.toExport(code)
    if not ok then
        lastCode = nil          -- que se reintente en el siguiente ciclo
        sendFail = sendFail + 1
        H.noteResult(tostring(res))
        return false
    end
    res = tostring(res)
    if res ~= 'ok' then
        lastCode = nil
        sendFail = sendFail + 1
        H.noteResult('[' .. res .. ']')
        return false
    end
    return true
end

-- Al salir de la camara libre: Export debe parar YA (sin acabar el suavizado) para no
-- pelearse con DCS por la posicion de la camara en la otra vista.
local function sendStop()
    H.zeroTargets()
    H.levelCode, H.trackFlag, H.azFlag, H.shakeFlag, H.azDist, H.azFit = -1, 0, 0, 0, false, false
    send(true)
    H.levelCode = 0
end

if not hookModule('hook_zoom.lua') then return end   -- Zoom: campo de vision (DCS.setCurrentFOV), modos de teclas, limites de View.lua, cambio de vista y zoom automatico.
if not hookModule('hook_viewcmd.lua') then return end   -- Vistas (F2, Ctrl der.+F2, F11) y cambio de avion: busqueda de los comandos de DCS y orden a Export.
if not hookModule('hook_remote.lua') then return end   -- Control remoto (plugin de Touch Portal u otro programa): ordenes y estado por UDP local.
if not hookModule('hook_engine.lua') then return end   -- Motor del mod (v0.14.0; desde la v0.15.0 solo en el hook): engine.lua y sus modulos corren aqui.
hookModule('hook_cabinas.lua')    -- Cabinas conocidas (v0.23.0): lo que mide el modo cabina de cada avion, en Config\Camera6DOF_Cabinas.lua.
hookModule('hook_cabina.lua')     -- Modo cabina (v0.17.0): la camara de F1 con los seis ejes y paso a la orbita libre. Si falta o falla, el mod sigue igual.
hookModule('hook_dof.lua')        -- Profundidad de campo con DCS-Depth-of-Field (LensDOF), si esta instalado: botones remotos y estado.
local function overlayText()
    local zoomTxt = ''
    if H.zoomWanted() then
        zoomTxt = string.format('  zoom %+.2f', H.targets.zoom)
    end
    local ins = {}
    for _, name in ipairs(ORDER) do
        if H.cfg.axes[name] then ins[#ins + 1] = string.format('%s %+.2f', name, H.rawUsed[name] or 0) end
    end
    local feats = ''
    if next(H.FEATS) then
        feats = string.format('\nvel x%.1f giro x%.1f%s', H.BOOST.move * H.ADJ.move, H.BOOST.turn * H.ADJ.turn, (H.levelCode ~= 0 and ' | NIVELADO' or '') .. (H.trackFlag == 1 and (H.stickyFlag == 1 and ' | SEGUIMIENTO FIJO' or ' | SEGUIMIENTO') or '') .. (H.azDist and ' | ZOOM AUTO' or '') .. (H.azFit and ' | ENCUADRE' or '') .. (H.shakeFlag == 1 and ' | EN MANO' or ''))
    end
    return string.format(
        'Camera6DOF [camara libre ACTIVA]\nfwd %+.2f  right %+.2f  up %+.2f | tilt %+.2f  roll %+.2f  pan %+.2f%s\nentrada %s | env %d err %d | %s%s',
        H.targets.forward, H.targets.right, H.targets.up, H.targets.tilt, H.targets.roll, H.targets.pan, zoomTxt,
        table.concat(ins, '  '), sentCount, sendFail, linkLabel(), feats)
end

-- Mensajes del motor (cola outbox)
local function onEngineMsg(kind, data, now)
        if kind == 'res' then                 -- v0.16.2: el motor contesta un error (antes se perdia por una rama vacia)
            local _, txt = data:match('^(%d+)\t(.*)$')
            H.noteResult('[' .. tostring(txt or data) .. ']')
        elseif kind == 'ch' then
            -- vista de avion (chase.lua): '1 <grupo>\t<unidad>\t<modo>\t<grupo|>' = siguiendo a ese avion, '0' = apagada. La lleva el motor
            -- (v0.11.0); aqui solo se guarda para el control remoto y el aviso en pantalla
            local on, rest = data:match('^(%d)%s*(.*)$')
            local g, u, md = (rest or ''):match('^([^\t]*)\t?([^\t]*)\t?(.*)$')
            local orb = false                                  -- v0.11.5: cuarto campo 'grupo' = orbita de grupo
            if md then local m1, m2 = md:match('^([^\t]*)\t(.*)$'); if m1 then md, orb = m1, m2 == 'grupo' end end
            local prevCh = H.CHASE
            H.CHASE = { on = on == '1', group = g or '', unit = u or '', mode = (md ~= nil and md ~= '') and md or 'chase', orbit = orb }
            -- v0.39.1 (peticion del usuario): al ENTRAR en una vista de avion (onboard, orbita, orbita libre: se enciende, cambia de
            -- modo o de avion) el seguimiento se apaga: tan cerca del avion daba movimientos raros. Despues se puede encender con su boton
            if H.CHASE.on and not (prevCh and prevCh.on and prevCh.mode == H.CHASE.mode and prevCh.unit == H.CHASE.unit and prevCh.group == H.CHASE.group)
                and H.trackOffForView then H.trackOffForView(H.CHASE.mode) end
            if on == '1' then H.overlay((md == 'onboard' and 'Onboard: ' or (md == 'ofree' and (orb and 'Orbita libre de grupo: ' or 'Orbita libre: ') or (orb and 'Orbita de grupo: ' or 'Vista de avion: '))) .. tostring(g), 2, true) end
            if H.RM then H.RM.lastState = nil end
        elseif kind == 'rec' then
            -- grabador (recorder.lua, en el motor): '1 <archivo>' = grabando, '0 <archivo>' = parado
            local on, name = data:match('^(%d)%s*(.*)$')
            H.REC = { on = on == '1', name = name }
            H.log('grabador: ' .. (on == '1' and ('GRABANDO en Logs\\' .. tostring(name)) or ('parado (' .. tostring(name) .. ')')))
            H.overlay(on == '1' and ('Camera6DOF: grabando (Logs\\' .. tostring(name) .. ')') or 'Camera6DOF: grabacion parada', 3, true)
            if H.RM then H.RM.lastState = nil end
        elseif kind == 'trk' then
            if H.takeTrack then H.takeTrack(data == '1') end      -- v0.34.0: tomar seguimiento (lo decide el motor)
        elseif kind == 'grp' then
            H.GRPMODE = data == '1'                               -- modo grupo (orbita de grupo y seguimiento tomado del grupo)
            if H.RM then H.RM.lastState = nil end
        elseif kind == 'bm' then bmApply(data, now)
        elseif kind == 'rf' then
            -- v0.18.0: zoom de un recorrido (route.lua): '<n> <fov>' cada fotograma en que cambia; '<n> -' = se acabo. Si se toca el zoom
            -- (o con el zoom automatico) el recorrido deja de mandar en el zoom hasta el siguiente
            local n, fv = data:match('^(%d+) (%S+)$')
            fv = tonumber(fv)
            if n and fv and simOn and H.freecam then
                if H.targets.zoom ~= 0 or (H.ZA and H.ZA.fov) or H.azFlag == 1 then H.rfOff = n end
                if H.rfOff ~= n and fv > 1 and fv < 170 then H.fovT = nil; H.fovSet(fv) end
            end
        elseif kind == 'tgt' or kind == 'view' or kind == 'az' or kind == 'sel' or kind == 'rt' or kind == 'dof' then
            H.LK.last[kind], H.LK.lastT[kind] = data, now
        end
end
local function linkTick(now)
    local bus = H.EN and H.EN.bus
    if not bus then return end
    if engineFresh then                              -- motor recien arrancado: se le manda el estado completo y la vista en la que esta
        engineFresh = false
        lastCode = nil
        if simOn then pcall(bmSendRaw, 'enter', H.viewKind()) end
    end
    local q = bus.outbox
    if #q == 0 then return end
    bus.outbox = {}
    local tapIn = rawget(_G, '__Camera6DOF_tapIn')        -- solo pruebas (dev/tests): copia de los mensajes del motor
    for i = 1, #q do
        linkRecv = linkRecv + 1
        if type(tapIn) == 'table' then tapIn[#tapIn + 1] = q[i] end
        local ok, e = pcall(onEngineMsg, q[i][1], q[i][2], now)
        if not ok then H.log('ERROR mensaje del motor (' .. tostring(q[i][1]) .. '): ' .. tostring(e)) end
    end
end

-- cockpit_release: fuera de la camara libre (cabina, F2 y demas vistas de DCS, mapa) se borra la capa de entrada del mod para que
-- DCS reciba sus ejes y botones; al entrar en F11 se vuelve a crear (v0.10.0; antes solo en la cabina).
local CK = { released = false, since = nil }

-- Vista actual: 'free' (F11), 'object' (Ctrl der.+F2 de DCS) o 'none' (cualquier otra). Sale de la pila de entrada que ve el hook
-- y se avisa al motor ('enter'). (v0.16.2: el motor ya no la devuelve para comprobarla, 'vk': con la cola en memoria el aviso no se
-- puede perder)
local VK = { kind = nil, logs = 0 }
function H.viewKind()
    return (H.curLayer == 'CameraFree' and 'free') or (H.curLayer == 'CameraObject' and 'object') or 'none'
end
local function viewKindTick(now)
    if not simOn then VK.kind = nil; return end
    local k = H.viewKind()
    if k ~= VK.kind then
        if VK.logs < 300 then
            VK.logs = VK.logs + 1
            H.log('vista: ' .. k .. (CK.released and ' (capa del mod quitada fuera de F11)' or ''))
        end
        VK.kind = k
    end
end
local function cockpitTick(now)
    -- fuera de F11 (tras 0.5 s, para no quitarla y ponerla en un cambio de vista de paso)
    local out = simOn and H.cfg.cockpit_release and not H.freecam and not (H.CB and H.CB.on)   -- (en el modo cabina los ejes son del mod)
    if out then
        CK.since = CK.since or now
        if not CK.released and now - CK.since >= 0.5 then
            CK.released = true
            for _, f in pairs(H.FEATS) do
                if f.held and not f.rHeld then H.featPress(f, false, 'fuera de F11') end
            end
            H.raw = {}
            pcall(H.Input.deleteLayer, H.LAYER)
            H.log('fuera de F11: capa del mod quitada, DCS recibe sus ejes y botones (cockpit_release)')
        end
    else
        CK.since = nil
        if CK.released then
            CK.released = false
            H.buildLayer('camara libre')
        end
    end
end

local function tick()
    linkTick(DCS.getRealTime())
    if not H.Input or not H.cfg.enabled then return end
    local now = DCS.getRealTime()

    -- DCS borra las capas al terminar la mision: reconstruir si falta
    if now - H.lastEnsure >= 1 then
        H.lastEnsure = now
        local okE, exists = pcall(H.Input.getLayerExists, H.LAYER)
        if okE and not exists and H.rebuilds < 30 and not CK.released then
            H.rebuilds = H.rebuilds + 1
            H.buildLayer('reconstruccion #' .. H.rebuilds)
        end
    end

    H.poll()
    if H.mandosTick then                        -- lectura directa de los mandos (hook_mandos.lua)
        local okM, eM = pcall(H.mandosTick, now)
        if not okM and not H.mandosErr then
            H.mandosErr = true
            H.log('entrada directa: ERROR (se apaga: ejes a 0, botones soltados y todo vuelve por DCS): ' .. tostring(eM))
            H.mandosTick, H.mandosButton = nil, nil
            pcall(H.mandosPanic)
        end
    end

    if readyAt and now >= readyAt then
        readyAt = nil
        if H.S.lastError then
            H.notice('Camera6DOF: AVISO de configuracion (Config\\Camera6DOF.lua).\n' ..
                tostring(H.S.lastError):sub(1, 200), 12)
        end
        if H.engineFail then
            H.notice('Camera6DOF: el motor del mod no ha arrancado: la camara no se movera.\nMira Logs\\Camera6DOF_Hook.log (lineas "motor (hook)").', 15)
        elseif H.cfg.enabled ~= false and not H.S.lastError then   -- primer arranque (sin ejes) o mandos que no estan
            if next(H.cfg.axes or {}) == nil then
                H.notice('Camera6DOF v' .. H.S.VERSION .. ' instalado: todavia no hay ningun eje asignado.\nAbre Camera6DOF-Configurador.html (Primeros pasos), asigna los ejes, guarda y vuelve a cargar la mision.', 20)
            elseif not H.layerOk then
                H.notice('Camera6DOF v' .. H.S.VERSION .. ': no llegan datos de ningun mando de la configuracion (no estan conectados o se llaman de otra forma).\nRevisalos en Camera6DOF-Configurador.html (Movimiento > Mandos).', 15)
            end
        end
        H.overlay(string.format('Camera6DOF v%s listo (entrada %s). Pulsa F11 para la camara libre.',
            H.S.VERSION, H.layerOk and 'OK' or 'SIN DATOS'), 5)
    end

    do                                              -- en cada fotograma: la transicion entre vistas espera este aviso
        local fc, layerHit = H.isFreeCam()
        if H.bmLayerNow ~= H.curLayer then
            local oldLayer = H.curLayer
            H.curLayer = H.bmLayerNow
            noteReset(false)
            H.zoomViewChanged(now, oldLayer)
            if simOn then pcall(bmSendRaw, 'enter', H.viewKind()) end
        end
        if fc ~= H.freecam then
            H.freecam = fc
            H.log('camara libre ' .. (fc and ('ACTIVA (capa ' .. tostring(layerHit) .. ')') or 'inactiva'))
            if fc then
                H.overlay('Camera6DOF: camara libre ACTIVA', 3)
                if H.zoomWanted() and not H.Z.mode and H.Z.tried < 4 then H.discoverZoom('camara libre') end
            else
                if simOn then sendStop() end            -- tras onSimulationStop ya se mando la parada (y Export ya no existe)
                lastSentZero = true
                H.releaseSteps()
                H.zoomRelease()
            end
        end
    end

    cockpitTick(now)
    pcall(H.focusTick, now)
    if H.axisWatch then pcall(H.axisWatch, now) end
    pcall(viewKindTick, now)
    bmTick(now)
    do                                          -- v0.45.2: un fallo del control remoto no deja a la camara sin ordenes
        local okR, errR = pcall(H.remoteTick, now)
        if not okR and (H.rmErrN or 0) < 5 then H.rmErrN = (H.rmErrN or 0) + 1; H.log('ERROR en el control remoto: ' .. tostring(errR)) end
    end
    if not simOn then return end                -- en el menu (entre misiones) no hay Export: no se envian ordenes
    if not H.freecam then                       -- fuera de F11 el mod no mueve la camara (ni el zoom)...
        if H.CB and H.CB.on then                -- ...salvo en el modo cabina (v0.17.0): los ejes los usa hook_cabina.lua
            H.updateSteps(now)
            H.updateBoost(now)
            H.computeTargets()
            H.zoomApply(now, true)
        end
        return
    end

    H.updateSteps(now)
    H.updateBoost(now)
    local nonZero = H.computeTargets()
    H.zoomApply(now, true)
    H.azTick(now)
    if nonZero then                      -- cada fotograma (la orden va al motor por la cola: sin coste)
        lastSentZero = false
        send()
    elseif not lastSentZero then
        lastSentZero = true
        send()
    else
        send(false, true)                -- v0.16.2: en reposo, solo si algo cambio (p. ej. el seguimiento fijo: antes no llegaba)
    end

    if now - lastOverlay >= H.cfg.debug.overlay_period then
        lastOverlay = now
        H.overlay(overlayText(), 1)
    end

    if (nonZero or H.targets.zoom ~= 0) and now - lastInfo >= 5 then
        lastInfo = now
        H.log(string.format('activo: ordenes=%d fallos=%d  fwd %+.2f right %+.2f up %+.2f | tilt %+.2f roll %+.2f pan %+.2f | zoom %+.2f (%s)',
            sentCount, sendFail, H.targets.forward, H.targets.right, H.targets.up,
            H.targets.tilt, H.targets.roll, H.targets.pan, H.targets.zoom, H.Z.mode or 'desactivado'))
    end
end

---------------------------------------------------------------------------
-- Arranque y callbacks de DCS
---------------------------------------------------------------------------
-- cada error distinto de un callback se anota una vez por mision (como mucho 5 por callback: el de cada fotograma no llena el log)
local reportedError = {}
local function safe(name, fn)
    return function(...)
        local ok, err = pcall(fn, ...)
        local r = reportedError[name]
        if not r then r = { n = 0 }; reportedError[name] = r end
        if not ok and not r[tostring(err)] and r.n < 5 then
            r[tostring(err)] = true; r.n = r.n + 1
            H.log('ERROR en ' .. name .. ': ' .. tostring(err))
        end
    end
end

local ok, err = pcall(function()
    H.log(string.format('Camera6DOF-hook v%s cargado%s', H.S.VERSION,
        H.S.lastError and ('  AVISO: ' .. H.S.lastError) or ''))
    local okI, mod = pcall(require, 'Input')
    if not okI then
        H.log('require("Input") fallo: ' .. tostring(mod))
    else
        H.Input = mod
        local okU, u = pcall(require, 'Input.Utils')
        if okU then H.InputUtils = u else H.log('Input.Utils no disponible: ' .. tostring(u)) end
        H.buildLayer('arranque')
        if H.zoomWanted() then pcall(H.discoverZoom, 'arranque') end
        pcall(H.Input.addDeviceChangeCallback, safe('cambio de dispositivo', function()
            H.buildLayer('cambio de dispositivo')
            -- v0.16.2: fuera de F11 con cockpit_release la capa se vuelve a quitar (un mando que se reconectaba en F2 o en cabina dejaba
            -- al mod capturando sus ejes y botones hasta volver a entrar y salir de F11)
            if CK.released then
                H.raw = {}
                pcall(H.Input.deleteLayer, H.LAYER)
                H.log('cambio de dispositivo fuera de F11: capa del mod quitada otra vez (cockpit_release)')
            end
        end))
    end

    pcall(H.swEnsureWatcher, 'carga de DCS')
    local cb = {}
    cb.onSimulationStart = safe('onSimulationStart', function()
        H.S.journal('hook', 'onSimulationStart')
        reportedError = {}                  -- los errores se vuelven a anotar en cada mision
        if H.mandosReset then pcall(H.mandosReset) end
        pcall(H.logReset); pcall(H.logCmdReset)     -- cupo de lineas por mision (el hook dura toda la sesion de DCS)
        H.cfg = H.S.load()                  -- permite editar la configuracion entre misiones
        if H.I18N then H.I18N.set(H.cfg and H.cfg.language) end
        do                              -- views.codes cambiado: los comandos de las vistas se vuelven a resolver
            local t = {}
            for k, v in pairs(H.cfg.views.codes or {}) do t[#t + 1] = tostring(k) .. '=' .. tostring(v) end
            table.sort(t)
            local sig = table.concat(t, ',')
            if H.VW.sig ~= nil and H.VW.sig ~= sig then H.VW.codes = nil end
            H.VW.sig = sig
        end
        pcall(H.swEnsureWatcher, 'inicio de simulacion')
        H.ADJ.move, H.ADJ.turn = 1, 1
        H.defOkCache = {}
        do                                     -- motor del mod (hook_engine.lua): arranca de cero en cada mision, con la configuracion nueva
            local okE, resE = pcall(H.engineStart, 'inicio de simulacion')
            if not okE then H.log('ERROR motor (hook): ' .. tostring(resE)) end
            engineFresh = okE and resE == true
            H.engineFail = not engineFresh
            if not engineFresh then
                H.log('AVISO: el motor del mod no ha arrancado (mira las lineas "motor (hook)" de este log y Camera6DOF_Engine.log)')
            end
        end
        -- puesta en marcha del motor para la mision (parametros del seguimiento, grabador con debug.record...)
        pcall(H.toExport, 'return Camera6DOF_Reload and Camera6DOF_Reload()')
        H.CHASE, H.REC, H.LK.last, H.LK.lastT = nil, nil, {}, {}      -- v0.16.2: nada de la mision anterior (aunque no hubiera Stop)
        H.TAKE, H.GRPMODE = false, false                              -- v0.45.2: tampoco el seguimiento tomado ni el modo grupo
        H.rmErrN = 0
        overlayFail, VK.logs, sentCount, sendFail, linkSeq, linkRecv = 0, 0, 0, 0, 0, 0   -- v0.16.2: cupos y cuentas por mision
        H.log('onSimulationStart: configuracion recargada' ..
            (H.S.lastError and ('  AVISO: ' .. H.S.lastError) or ''))
        simOn = true
        pcall(H.dzRefresh)
        H.zeroTargets()
        H.freecam, lastSentZero, H.curLayer, H.fovT = false, true, nil, nil
        CK.released, CK.since = false, nil       -- la capa se crea de nuevo justo abajo
        H.rebuilds = 0
        seenResults, nResults, H.stackLogs, H.lastStackSig = {}, 0, 0, nil
        H.FEATS = {}                              -- los interruptores (toggle) no pasan de una mision a otra
        if H.EV then H.EV.stuckN, H.EV.otherN, H.EV.other, H.EV.hist, H.EV.relN, H.EV.maxActs, H.EV.lastT, H.EV.oldN, H.EV.gateT = 0, 0, {}, {}, 0, 0, {}, 0, {} end   -- cupos de los avisos de entrada, por mision
        if H.Input then H.buildLayer('inicio de simulacion') end
        H.Z.tried, H.Z.cur, H.Z.mode = 0, 0, nil
        if H.zoomWanted() then H.discoverZoom('inicio de simulacion') end
        H.RM.mission, H.RM.failAt, H.RM.lastState, H.RM.bad = true, -1e9, nil, 0
        noteReset(true)
        if H.remoteOpen(DCS.getRealTime()) then H.remoteDrain() end
        readyAt = DCS.getRealTime() + 3
        if H.cockpitReset then pcall(H.cockpitReset) end; H.cpErr = nil
    end)
    cb.onSimulationStop = safe('onSimulationStop', function()
        H.S.journal('hook', 'onSimulationStop')
        H.log(string.format('onSimulationStop: ordenes=%d fallos=%d', sentCount, sendFail))
        if H.mandosSummary then H.mandosSummary() end
        if H.timingFlush then H.timingFlush('el ultimo tramo') end
        H.log(string.format('motor: %s (ordenes=%d; mensajes del motor=%d)', linkLabel(), linkSeq, linkRecv))
        simOn = false                           -- fuera de mision no se manda nada (antes seguia mandando ordenes que fallaban en el menu)
        H.REC = nil                             -- Export para el grabador al terminar la mision
        H.CHASE = nil; H.TAKE, H.GRPMODE = false, false
        H.LK.last, H.LK.lastT = {}, {}              -- lo ultimo que publico Export era de esta mision
        H.freecam, H.fovT = false, nil
        H.zeroTargets()
        pcall(H.zoomRelease)
        H.RM.mission = false
        pcall(H.remoteState, DCS.getRealTime(), true)     -- el plugin ve en seguida que ya no hay mision
        if H.CB and H.CB.stop then pcall(H.CB.stop, 'fin de la mision', true) end
        pcall(H.engineStop, 'fin de la mision')
    end)
    -- cada fotograma: lo del hook (mandos, botones, zoom, ordenes) y despues el motor (hook_engine.lua)
    -- v0.46.0: lo que tarda el mod en cada fotograma (debug.timing): cada 30 s una linea 'tiempos en 30 s:' con la media y el
    -- peor fotograma del hook (mandos, control remoto, modo cabina) y del motor (la camara). Reloj: el de c6input.dll
    -- (QueryPerformanceCounter); sin la DLL, os.clock(), que en Windows va de 1 ms en 1 ms (las medias valen; los maximos, no)
    local TM = { n = 0 }
    H.TM = TM
    local function tmClock()
        local c = rawget(_G, 'C6Input')
        if type(c) == 'table' and type(c.clock) == 'function' then
            local okC, v = pcall(c.clock)
            if okC and type(v) == 'number' then return v, true end
        end
        return os.clock(), false
    end
    local function tmReset(t) TM.n, TM.t0, TM.sh, TM.se, TM.mh, TM.me, TM.mt, TM.o1, TM.o3, TM.fine = 0, t, 0, 0, 0, 0, 0, 0, 0, true end
    function H.timingFlush(why)
        if TM.n > 0 then
            local n = TM.n
            H.log(string.format('tiempos en %s: %d fotogramas | hook media %.3f ms, max %.2f | motor media %.3f ms, max %.2f | total media %.3f ms, max %.2f'
                .. ' | fotogramas de mas de 1 ms: %d, de mas de 3 ms: %d | %s', why, n, TM.sh / n * 1000, TM.mh * 1000, TM.se / n * 1000, TM.me * 1000,
                (TM.sh + TM.se) / n * 1000, TM.mt * 1000, TM.o1, TM.o3,
                TM.fine and 'reloj preciso (c6input.dll)' or 'reloj de 1 ms (sin c6input.dll: las medias valen, los maximos y las cuentas no)'))
        end
        TM.n, TM.t0 = 0, nil
    end
    local function tmNote(t0, t1, t2, t3, fine)
        if not TM.t0 or t0 < TM.t0 then tmReset(t0) end
        local dh, de = (t1 - t0) + (t3 - t2), t2 - t1
        local dt = dh + de
        TM.n, TM.sh, TM.se = TM.n + 1, TM.sh + dh, TM.se + de
        if dh > TM.mh then TM.mh = dh end
        if de > TM.me then TM.me = de end
        if dt > TM.mt then TM.mt = dt end
        if dt > 0.001 then TM.o1 = TM.o1 + 1 end
        if dt > 0.003 then TM.o3 = TM.o3 + 1 end
        if not fine then TM.fine = false end
        if t3 - TM.t0 >= 30 then H.timingFlush('30 s') end
    end
    cb.onSimulationFrame = safe('onSimulationFrame', function()
        local tmOn = H.cfg and H.cfg.debug and H.cfg.debug.timing
        local t0, t1, t2, t3, fine
        if tmOn then t0, fine = tmClock() end
        local okT, errT = pcall(tick)
        if tmOn then t1 = tmClock() end
        if H.EN and H.EN.env then H.engineFrame() end
        if tmOn then t2 = tmClock() end
        if H.cockpitStep then                   -- modo cabina (v0.17.0): despues del motor, antes de que DCS dibuje
            local okP, errP = pcall(H.cockpitStep)
            if not okP and not H.cpErr then H.cpErr = true; H.log('ERROR modo cabina: ' .. tostring(errP)) end
        end
        if tmOn then t3 = tmClock(); pcall(tmNote, t0, t1, t2, t3, fine) elseif TM.n > 0 then H.timingFlush('la medida (apagada)') end
        if not okT then error(errT, 0) end
    end)
    DCS.setUserCallbacks(cb)
end)
if not ok then H.log('ERROR al inicializar: ' .. tostring(err)) end
