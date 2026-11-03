-- Camera6DOF - Camera6DOF-hook.lua   (entorno GUI de DCS)
-- Hecho por Deliverator. Se puede redistribuir citando la autoria; no se permite su uso comercial sin contacto previo con el autor.
-- Lee los ejes y botones de los dispositivos configurados (mando, pedales, SpaceMouse...) creando una capa de entrada
-- propia, como hace el visualizador de dispositivos de DCS, y mueve la camara (F11, vista de objeto y vistas externas)
-- enviando las ordenes al script de Export por el canal UDP local (link.lua), igual en un jugador y en multijugador.
-- Cada eje puede venir de un dispositivo distinto.
-- El zoom cambia el campo de vision con DCS.setCurrentFOV (modo 'fov'); los modos 'keys' / 'axis' usan comandos de DCS.
-- Desde la v0.6.1 el trabajo esta repartido en modulos de Scripts\Camera6DOF (no en Hooks: DCS ejecutaria cualquier .lua de esa
-- carpeta como un hook), que se cargan en este orden:
--   hook_input.lua     botones, capa de entrada, lectura de ejes (con shift), velocidad
--   hook_instance.lua  varias instancias de DCS
--   hook_zoom.lua      zoom (FOV, teclas, limites de View.lua, cambio de vista) y zoom automatico
--   hook_viewcmd.lua   vistas F2 / Ctrl der.+F2 / F11 y cambio de avion (comandos de DCS)
--   hook_remote.lua    control remoto (Touch Portal)
-- Este archivo: configuracion, canal con Export, marcadores, envio de ordenes, bucle de cada fotograma y callbacks de DCS.
-- Lo que comparten se guarda en la tabla H (H.cfg, H.log, H.FEATS, H.curLayer, H.extActive...); lo propio de cada parte es local.

if _G.__Camera6DOF_hook_loaded then return end
_G.__Camera6DOF_hook_loaded = true

local H = {}                  -- estado comun del hook y sus modulos
H.lfs = require('lfs')
H.S   = dofile(H.lfs.writedir() .. 'Scripts/Camera6DOF/shared.lua')
H.S.journal('hook', 'v' .. H.S.VERSION .. ' carga del hook; Hook.log anterior: ' .. H.S.fileInfo(H.lfs.writedir() .. 'Logs/Camera6DOF_Hook.log'))
H.cfg = H.S.load()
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

H.Input, H.InputUtils = nil
H.srcByKey = {}            -- clave(deviceId, evento) -> { dev = nombre del dispositivo, src = JOY_X... }
H.raw      = {}            -- raw[dispositivo][eje] = ultimo valor leido
H.rawUsed  = {}            -- movimiento -> lectura cruda que lo gobierna (para el indicador)
local ORDER    = { 'forward', 'right', 'up', 'tilt', 'roll', 'pan', 'zoom' }
H.layerOk, H.rebuilds, H.lastEnsure = false, 0, -1e9
H.freecam, H.lastStackCheck = false, -1e9
local lastSend, lastSentZero = -1e9, true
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
    if msg:find('Invalid state name', 1, true) then return end    -- al terminar la mision el estado Export ya no existe: no es un fallo
    if seenResults[msg] or nResults >= 10 then return end
    seenResults[msg] = true
    nResults = nResults + 1
    H.log('respuesta/fallo de Export: ' .. msg)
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

-- force = true: aviso importante que se muestra aunque el indicador de depuracion este desactivado
function H.overlay(text, seconds, force)
    if not (H.cfg.debug.overlay or force) or overlayFail >= 5 then return end
    local code = 'return trigger.action.outText(' .. string.format('%q', text) ..
                 ', ' .. tostring(seconds or 1) .. ', true)'
    local ok, res = pcall(net.dostring_in, 'mission', code)
    if not ok then
        overlayFail = overlayFail + 1
        H.log('indicador en pantalla fallo: ' .. tostring(res))
    end
end

if not hookModule('hook_input.lua') then return end   -- Botones, capa de entrada de DCS, lectura de ejes (con shift) y velocidad (aumentada / subir-bajar).
-- Canal con Export (link.lua): el hook escucha en udp_port + 200 y manda a Export en udp_port. Es el unico camino, igual en un
-- jugador y en multijugador. Ordenes: 'call <sesion> <n>\t<llamada>' (Export solo ejecuta las de numero nuevo y de una lista
-- cerrada de funciones Camera6DOF_*); Export solo contesta si algo falla ('res'). Lo que Export publica (vista externa, avisos,
-- objetivo, aeronave en vista, zoom automatico, peticiones) llega por el mismo canal y se guarda en LK.last.
local LINKMOD = dofile(H.lfs.writedir() .. 'Scripts/Camera6DOF/link.lua')
local LINK, linkSeq = nil, 0
local linkSess = string.format('%x%x', os.time() % 16777216, math.floor((os.clock() * 1000) % 4096))
H.LK = { heard = -1e9, exportSess = nil, failAt = -1e9, warned = false, last = {}, lastT = {}, since = -1e9 }
local RELOAD_SRC = 'return Camera6DOF_Reload and Camera6DOF_Reload()'
local function linkOpen(now)
    local port = LINKMOD.hookPort(H.cfg.udp_port)
    if LINK and LINK:isOpen() and LINK.port == port then LINK.peer = H.cfg.udp_port; return true end
    if now - H.LK.failAt < 5 then return false end
    local ok, socket = pcall(require, 'socket')
    if not ok or type(socket) ~= 'table' then
        H.LK.failAt = now
        H.log('ERROR canal: no se pudo cargar socket: ' .. tostring(socket))
        return false
    end
    if not LINK and _G.__Camera6DOF_hooklink then pcall(function() _G.__Camera6DOF_hooklink:close() end) end   -- hook recargado
    LINK = LINK or LINKMOD.new(socket, H.S.instanceKey(), H.log)
    _G.__Camera6DOF_hooklink = LINK
    local okO, why = LINK:open(port, H.cfg.udp_port)
    if not okO then
        H.LK.failAt = now
        H.log(string.format('ERROR canal: no se pudo abrir 127.0.0.1:%d (%s). ?Otra instancia de DCS usa el mismo udp_port? Pon uno ' ..
            'distinto en el Config\\Camera6DOF.lua de cada instancia. Se reintenta cada 5 s', port, tostring(why)))
        return false
    end
    H.LK.since = now
    H.log(string.format('canal: escuchando a Export en 127.0.0.1:%d; ordenes a Export en 127.0.0.1:%d', port, H.cfg.udp_port))
    LINK:send('hi')
    return true
end
-- Devuelve ok, respuesta. La respuesta de Export no se espera: si algo falla, llega luego como 'res'.
function H.toExport(src)
    if not linkOpen(DCS.getRealTime()) then return false, 'canal cerrado' end
    linkSeq = linkSeq + 1
    if LINK:send('call', linkSess .. ' ' .. linkSeq .. '\t' .. src) then return true, 'ok' end
    return false, 'no se pudo enviar por el canal'
end
local function linkLabel(now)
    if not LINK or not LINK:isOpen() then return 'canal cerrado' end
    return (now - H.LK.heard < 3) and 'canal OK' or 'canal sin respuesta de Export'
end
---------------------------------------------------------------------------
-- Marcadores de camara. El trabajo (leer/escribir archivos, transicion de la camara) lo hace Export;
-- aqui se mandan las ordenes y se aplica el campo de vision (DCS.setCurrentFOV solo existe en el hook).
-- Export avisa por el canal ('bm'): "id<TAB>fov<TAB>duracion<TAB>texto<TAB>etiqueta".
---------------------------------------------------------------------------
local bmLast = nil
-- ultimo aviso de Export y ultimo marcador / grupo (para el control remoto)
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
local function bmKind()
    if H.curLayer == 'CameraObject' then return 'object' end
    -- vista de avion (v0.9.3): marcadores del avion seguido (los de su tipo, como la vista de objeto de DCS)
    -- (solo en el modo onboard; en persecucion los marcadores son los de F11 y apagan la vista de avion, v0.9.4)
    if H.curLayer == 'CameraFree' and H.CHASE and H.CHASE.on and H.CHASE.mode == 'onboard' then return 'chase' end
    if H.curLayer == 'CameraFree' then return 'free' end
    return nil
end
local nativeNextCode = nil
local function nativeNext()
    if nativeNextCode then return nativeNextCode end
    local code
    if H.Input and type(H.Input.getEnvTable) == 'function' then
        local ok, env = pcall(H.Input.getEnvTable)
        if ok and type(env) == 'table' and type(env.Actions) == 'table' then code = tonumber(env.Actions.iCommandViewNextBookmark) end
    end
    nativeNextCode = code or 1895          -- 1895 = iCommandViewNextBookmark en DCS 2.9
    return nativeNextCode
end
local function bmSendRaw(action, kind, index, dur)
    local okF, fov = pcall(DCS.getCurrentFOV)
    -- en Object local camera, Export pulsa el comando nativo de DCS (codigo y pausa entre pulsaciones van en la orden);
    -- 'goto' lleva el numero de marcador
    local code = string.format('return Camera6DOF_BM(%q,%q,%q,%.3f,%.3f,%d,%.3f,%d)', action, kind, mapName(),
        (okF and tonumber(fov)) or 0, dur or H.cfg.bookmarks.duration, nativeNext(), H.cfg.bookmarks.native_gap, tonumber(index) or 0)
    local ok, res = H.toExport(code)
    if not ok or (res ~= nil and tostring(res) ~= 'ok') then H.noteResult('[marcadores ' .. tostring(res) .. ']') end
end
H.bookmarkCmd = function(action, index, dur)
    local kind = bmKind()
    if not kind then
        return          -- fuera de F11 / Object local camera el boton no hace nada (y no se avisa en cada pulsacion)
    end
    H.fovT = nil
    bmSendRaw(action, kind, index, dur)
end
-- estado de la vista externa que publica Export (ver extPoll en export.lua)
H.extActive = false
local extMap = false                              -- la vista externa es el mapa (F10): ejes y zoom si, zoom automatico no
local simOn = false                               -- hay una mision en marcha (entre onSimulationStart y onSimulationStop)
-- Ir a marcador N (control remoto 'bm_goto N'): en F11 salta ya; desde F2 / Ctrl der.+F2, transicion de vista hasta el marcador;
-- desde otra vista entra antes en F11 y salta al llegar
local BMG = nil          -- { n, t0, at }: salto pendiente hasta que la capa CameraFree este activa
function H.bookmarkGoto(n)
    n = math.floor(tonumber(n) or 0)
    if n < 1 then return end
    if H.curLayer == 'CameraFree' then
        BMG = nil
        -- v0.9.6: desde la vista de avion (persecucion u onboard) el marcador N es siempre el de F11: se apaga la vista de avion
        -- y la camara viaja al marcador desde donde esta
        local fch = H.FEATS and H.FEATS.chase
        local chaseOn = (H.CHASE and H.CHASE.on) or (fch and (fch.on or fch.held))
        if fch and (fch.on or fch.held) then fch.on, fch.held, fch.pendT = false, false, nil end
        H.log(string.format('boton remoto: ir a marcador %d%s', n, chaseOn and ' (se apaga la vista de avion)' or ''))
        H.fovT = nil
        bmSendRaw('goto', 'free', n)
    elseif simOn and H.cfg.view_transition.duration > 0 and (H.curLayer == 'CameraObject' or (H.extActive and not extMap)) then
        -- desde F2 o Ctrl der.+F2: el marcador es el destino de la transicion hacia F11, con las reglas de las transiciones a F11
        -- (mirando al avion de partida, FOV suave, seguimiento al llegar). Si no se puede, Export salta al marcador como siempre.
        H.log(string.format('boton remoto: ir a marcador %d (transicion desde %s a F11)', n, H.curLayer == 'CameraObject' and 'la vista de objeto' or 'F2'))
        BMG = nil
        H.fovT = nil
        bmSendRaw('gotoview', 'free', n)
        H.viewCmd('free')
    else
        H.log(string.format('boton remoto: ir a marcador %d (antes se entra en F11; salto directo, sin transicion)', n))
        BMG = { n = n, t0 = DCS.getRealTime() }
        bmSendRaw('goto_pending', 'free', n)          -- Export: la entrada en F11 que viene no lleva transicion de vista
        H.viewCmd('free')
    end
end
local function bmGotoTick(now)
    if not BMG then return end
    if H.curLayer == 'CameraFree' then
        BMG.at = BMG.at or (now + 0.15)          -- deja que Export reciba antes el cambio de vista
        if now >= BMG.at then local n = BMG.n; BMG = nil; H.bookmarkCmd('goto', n, 0) end   -- desde otra vista: salto directo
    elseif now - BMG.t0 > 3 then
        H.log('ir a marcador: no se entro en F11 en 3 s; se cancela')
        BMG = nil
    end
end
if not hookModule('hook_instance.lua') then return end   -- Varias instancias de DCS: boton que pasa el foco a la siguiente (vigilante switch_instance.ps1).
-- (extActive, extMap y simOn se declaran mas arriba, antes de bookmarkGoto)
local reqLast = nil
local function reqApply(t)
    -- peticion de Export: activar el seguimiento al terminar una transicion hacia F11 mirando al avion de partida
    if not t or t == reqLast then return end
    reqLast = t
    local ts, what = t:match('^(%d+)%-%d+%s+(%a+)')
    if not ts or math.abs(os.time() - tonumber(ts)) > 5 then return end      -- peticion vieja (de otra mision)
    if what == 'track' and simOn then
        local ft = H.FEATS.track
        if not ft then H.log('transicion de vista: no se puede activar el seguimiento (no hay funcion de seguimiento)'); return end
        if not (ft.toggle and ft.on or ft.held) then
            if ft.toggle then ft.on = true else ft.held = true end
            H.log('transicion de vista: seguimiento ACTIVADO (grupo de partida)')
        end
    end
end
local function extRead(now)
    local t = H.LK.last.ext
    H.extActive = (t == '1')
    extMap = (H.exportView() == 'map')
end

local function bmTick(now)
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
-- aviso de Export (marcador, salto de grupo, cambio de avion): texto en pantalla, estado para el control remoto y FOV
local function bmApply(t, now)
    if not t or t == bmLast then return end
    bmLast = t
    local id, fov, dur, text, label = t:match('^(%S+)\t(%S+)\t(%S+)\t([^\t\r\n]*)\t?([^\r\n]*)')
    if not id then return end
    if text and text ~= '' then H.overlay(text, 2.5, true); H.NOTE.msg = text end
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
-- Las ordenes identicas a la anterior no se reenvian mientras el watchdog de Export no
-- este a punto de saltar (p. ej. con el nivelado activado y sin tocar ningun eje).
local function send(force)
    local okF, fov = pcall(DCS.getCurrentFOV)          -- el FOV actual: el encuadre del seguimiento se mide en fraccion de la imagen
    fov = okF and tonumber(fov) or 0
    if not (fov > 0 and fov < 180) then fov = 0 end
    local code = string.format('return Camera6DOF_Set(%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%q,%.4f,%.4f,%d,%d,%d,%.3f)',
        H.targets.forward or 0, H.targets.up or 0, H.targets.right or 0,
        H.targets.pan or 0, H.targets.tilt or 0, H.targets.roll or 0, H.cfg.apply_mode,
        H.BOOST.move * H.ADJ.move, H.BOOST.turn * H.ADJ.turn, H.levelCode, H.trackFlag + 2 * H.azFlag + 4 * H.shakeFlag + 8 * H.stickyFlag + 16 * (H.chaseFlag or 0), H.freecam and 0 or 1, fov)
    local now = DCS.getRealTime()
    if not force and H.cfg.apply_mode ~= 'direct' and code == lastCode and now - lastCodeT < H.cfg.watchdog * 0.3 then return true end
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
    H.levelCode, H.trackFlag, H.azFlag, H.shakeFlag, H.azDist, H.azFit, H.chaseFlag = -1, 0, 0, 0, false, false, 0
    send(true)
    H.levelCode = 0
end

if not hookModule('hook_zoom.lua') then return end   -- Zoom: campo de vision (DCS.setCurrentFOV), modos de teclas, limites de View.lua, cambio de vista y zoom automatico.
if not hookModule('hook_viewcmd.lua') then return end   -- Vistas (F2, Ctrl der.+F2, F11) y cambio de avion: busqueda de los comandos de DCS y orden a Export.
if not hookModule('hook_remote.lua') then return end   -- Control remoto (plugin de Touch Portal u otro programa): ordenes y estado por UDP local.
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
        table.concat(ins, '  '), sentCount, sendFail, linkLabel(DCS.getRealTime()), feats)
end

-- Mensajes de Export por el canal
local function linkTick(now)
    if not linkOpen(now) then return end
    LINK:poll(function(kind, data)
        H.LK.heard = now
        if kind == 'hello' then
            local sess, ver = data:match('^(%S+)%s*(%S*)')
            if sess ~= H.LK.exportSess then
                H.LK.exportSess = sess
                H.log(string.format('canal: Export conectado (v%s)%s', tostring(ver ~= '' and ver or '?'),
                    (ver ~= '' and ver ~= H.S.VERSION) and ('  AVISO: el hook es v' .. H.S.VERSION .. '; copia la carpeta Scripts entera') or ''))
                lastCode = nil                                 -- Export nuevo (ya ha leido la configuracion): se le manda el estado completo
            end
        elseif kind == 'alive' then
            if H.LK.exportSess == nil then H.LK.exportSess = data; H.log('canal: Export conectado') end
        elseif kind == 'res' then
            local _, txt = data:match('^(%d+)\t(.*)$')
            H.noteResult('[' .. tostring(txt or data) .. ']')
        elseif kind == 'vt' then
            -- transicion entre vistas: el FOV va del de la vista anterior al de la nueva (o al de la F11 de antes) en el mismo tiempo
            local dur, ret, bf = data:match('^(%S+)%s+(%d)%s*(%S*)')
            dur, bf = tonumber(dur) or 0, tonumber(bf)
            local from = (now - H.VF.t < 2) and H.VF.before or nil
            local okC, cur = pcall(DCS.getCurrentFOV)
            -- destino: el FOV del marcador (ir a marcador N), el de la F11 de antes (vuelta) o el que pone DCS en la vista nueva
            local to = (bf and bf > 1 and bf) or (ret == '1' and H.VF.freeFov) or (okC and tonumber(cur)) or nil
            if from and to and dur > 0 and math.abs(to - from) > 0.3 then
                H.fovSet(from)
                H.fovT = { from = from, to = to, t0 = now, dur = dur }
                H.log(string.format('transicion de vista: FOV %.1f -> %.1f grados en %.1f s%s', from, to, dur, ret == '1' and ' (el de la F11 de antes)' or ''))
            elseif ret == '1' and to and okC and tonumber(cur) and math.abs(to - tonumber(cur)) > 0.3 then
                H.fovT = { from = tonumber(cur), to = to, t0 = now, dur = dur }
            end
        elseif kind == 'ch' then
            -- vista de avion (chase.lua): '1 <grupo>\t<unidad>' = siguiendo a ese avion, '0' = apagada (por un marcador, al salir
            -- de F11, si el avion desaparece...): el boton se apaga tambien aqui
            local on, rest = data:match('^(%d)%s*(.*)$')
            local g, u, md = (rest or ''):match('^([^\t]*)\t?([^\t]*)\t?(.*)$')
            H.CHASE = { on = on == '1', group = g or '', unit = u or '', mode = (md ~= nil and md ~= '') and md or 'chase' }
            local f = H.FEATS.chase
            if on ~= '1' and f and (f.on or f.held) then f.on, f.held = false, false; H.log('vista de avion: desactivada por Export') end
            if on == '1' then H.overlay((md == 'onboard' and 'Onboard: ' or 'Vista de avion: ') .. tostring(g), 2, true) end
            if H.RM then H.RM.lastState = nil end
        elseif kind == 'rec' then
            -- grabador (recorder.lua de Export): '1 <archivo>' = grabando, '0 <archivo>' = parado
            local on, name = data:match('^(%d)%s*(.*)$')
            H.REC = { on = on == '1', name = name }
            H.log('grabador: ' .. (on == '1' and ('GRABANDO en Logs\\' .. tostring(name)) or ('parado (' .. tostring(name) .. ')')))
            H.overlay(on == '1' and ('Camera6DOF: grabando (Logs\\' .. tostring(name) .. ')') or 'Camera6DOF: grabacion parada', 3, true)
            if H.RM then H.RM.lastState = nil end
        elseif kind == 'bm' then bmApply(data, now)
        elseif kind == 'req' then reqApply(data)
        elseif kind == 'ext' or kind == 'tgt' or kind == 'view' or kind == 'az' or kind == 'vk' then
            H.LK.last[kind], H.LK.lastT[kind] = data, now
        end
    end)
    -- Aviso solo si en esta mision Export no ha dicho nada en 10 s: si ya ha hablado, un silencio es DCS en pausa (briefing,
    -- menu de opciones), no un fallo.
    local simT = H.LK.simT or -1e9
    if H.LK.heard >= simT - 60 then          -- Export avisa al cargarse, unos segundos antes de onSimulationStart
        if H.LK.warned then H.LK.warned = false; H.log('canal: Export responde') end
    elseif simOn and not H.LK.warned and now - math.max(H.LK.since, simT) > 10 then
        H.LK.warned = true
        H.log(string.format('AVISO canal: Export no responde en 127.0.0.1:%d (sin mensajes en 10 s desde el inicio de la mision). ?Falta ' ..
            'la linea de Camera6DOF en Scripts\\Export.lua, u otra instancia usa el mismo udp_port?', H.cfg.udp_port))
        H.overlay('Camera6DOF: sin conexion con Export (mira Logs\\Camera6DOF_Hook.log)', 6)
    end
end

-- cockpit_release: en la cabina (F1) se borra la capa de entrada del mod para que DCS reciba sus ejes y botones; al salir
-- de la cabina se vuelve a crear. Cabina = mision en marcha, sin camara libre ni vista de objeto y sin vista externa.
local CK = { released = false, since = nil }

-- Vista actual: una sola clasificacion para el hook y Export. 'free' (F11) y 'object' (Ctrl der.+F2) salen de la pila de
-- entrada que ve el hook (Export no la ve); el resto ('ext' = F2 y demas vistas externas, 'map' = F10, 'cockpit' = cabina u
-- otra vista) lo mide Export (views.lua: distancia al avion, camara del mapa) y lo manda por el canal ('vk <vista> <capa>').
-- Si Export no ha dicho nada en 3 s se usa el aviso 'ext' de siempre. Cada cambio queda en el log ("vista: ...").
local VK = { kind = nil, logs = 0, badT = nil, fixT = -1e9, fixes = 0 }
function H.exportView(now)
    now = now or DCS.getRealTime()
    local t = H.LK.last.vk
    if not t or now - (H.LK.lastT.vk or -1e9) > 3 then return nil, nil end
    return t:match('^(%a+)%s*(%a*)')
end
local function hookLayer()
    return (H.curLayer == 'CameraFree' and 'free') or (H.curLayer == 'CameraObject' and 'object') or 'none'
end
function H.viewKind()
    local l = hookLayer()
    if l ~= 'none' then return l end
    local ek, el = H.exportView()
    if ek and el == 'none' and (ek == 'ext' or ek == 'map' or ek == 'cockpit') then return ek end
    -- Export aun no ha medido la vista sin capa (acaba de dejar F11 o la vista de objeto): durante 1 s, 'pending' (ni cabina
    -- ni F2), para no anunciar "cabina" un instante ni empezar a contar para cockpit_release
    if ek and el ~= 'none' and VK.leftT and DCS.getRealTime() - VK.leftT < 1 then return 'pending' end
    if H.extActive then return extMap and 'map' or 'ext' end
    return 'cockpit'
end
local function viewKindTick(now)
    if not simOn then VK.kind, VK.badT = nil, nil; return end
    local hl = hookLayer()
    if hl ~= VK.layer then
        if hl == 'none' and VK.layer then VK.leftT = now end      -- se acaba de dejar F11 / vista de objeto
        VK.layer = hl
    end
    local k = H.viewKind()
    if k ~= VK.kind and k ~= 'pending' then
        if VK.logs < 300 then
            VK.logs = VK.logs + 1
            H.log('vista: ' .. k .. (CK.released and ' (capa del mod quitada en cabina)' or ''))
        end
        VK.kind = k
    end
    -- Export tiene que tener la misma capa que el hook (se la avisa el hook con 'enter'). Si no coinciden durante 1.5 s (aviso
    -- perdido, Export recargado...), se le vuelve a avisar.
    local _, el = H.exportView(now)
    if el and el ~= '' and el ~= hookLayer() then
        VK.badT = VK.badT or now
        if now - VK.badT >= 1.5 and now - VK.fixT >= 5 then
            VK.fixT = now
            VK.fixes = VK.fixes + 1
            if VK.fixes <= 20 then H.log(string.format('AVISO vista: Export tiene la capa %s y el hook ve %s; se le vuelve a avisar', el, hookLayer())) end
            pcall(bmSendRaw, 'enter', hookLayer())
        end
    else
        VK.badT = nil
    end
end
local function cockpitTick(now)
    -- cabina segun la vista comun (no el mapa F10 ni la F2); sin external_views, Export no mide la F2 y tambien cuenta como cabina
    local inCk = simOn and H.cfg.cockpit_release and not H.freecam and H.bmLayerNow == nil and H.viewKind() == 'cockpit'
    if inCk then
        CK.since = CK.since or now
        if not CK.released and now - CK.since >= 0.5 then
            CK.released = true
            for _, f in pairs(H.FEATS) do
                if f.held and not f.rHeld then H.featPress(f, false, 'cabina') end
            end
            H.raw = {}
            pcall(H.Input.deleteLayer, H.LAYER)
            H.log('cabina (F1): capa del mod quitada, DCS recibe sus ejes y botones (cockpit_release)')
        end
    else
        CK.since = nil
        if CK.released then
            CK.released = false
            H.buildLayer('fuera de cabina')
        end
    end
end

local function tick()
    linkTick(DCS.getRealTime())
    if simOn then H.vfSample(DCS.getRealTime()) end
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
    bmGotoTick(now)

    if readyAt and now >= readyAt then
        readyAt = nil
        if H.S.lastError then
            H.overlay('Camera6DOF: AVISO de configuracion (Config\\Camera6DOF.lua).\n' ..
                tostring(H.S.lastError):sub(1, 200), 12, true)
        end
        H.overlay(string.format('Camera6DOF v%s listo (entrada %s). Pulsa F11 para la camara libre.',
            H.S.VERSION, H.layerOk and 'OK' or 'SIN DATOS'), 5)
    end

    if now - H.lastStackCheck >= 0 then             -- en cada fotograma: la transicion entre vistas espera este aviso (antes cada 0.05 s)
        H.lastStackCheck = now
        local fc, layerHit = H.isFreeCam()
        if H.bmLayerNow ~= H.curLayer then
            local oldLayer = H.curLayer
            H.curLayer = H.bmLayerNow
            noteReset(false)
            H.zoomViewChanged(now, oldLayer)
            if H.curLayer == 'CameraObject' then          -- al entrar en la vista de objeto: nivelado y seguimiento desactivados (salvo in_object)
                for _, k in ipairs({ 'level', 'track' }) do
                    if H.FEATS[k] and H.cfg[k].in_object ~= true then H.FEATS[k].on = false end
                end
            end
            if simOn then pcall(bmSendRaw, 'enter', H.curLayer == 'CameraObject' and 'object' or (H.curLayer == 'CameraFree' and 'free' or 'none')) end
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
    pcall(viewKindTick, now)
    bmTick(now)
    H.remoteTick(now)
    if not simOn then return end                -- en el menu (entre misiones) no hay Export: no se envian ordenes
    local implicit = false                      -- vista externa del avion propio (F2...): sin capa propia, la detecta Export
    if not H.freecam then
        if not H.cfg.external_views or H.bmLayerNow then return end   -- con F11 / vista de objeto fuera de active_layers no se actua
        extRead(now)
        implicit = true
    end

    H.updateSteps(now)
    H.updateBoost(now)
    local nonZero = H.computeTargets()
    H.zoomApply(now, (not implicit) or H.extActive)
    if implicit and not H.extActive then                 -- cabina u otra vista: no se manda nada (ni zoom automatico)
        if H.AZ.base then H.azReset() end
        return
    end
    if implicit and extMap then                        -- mapa (F10): sin zoom automatico (los ejes y el zoom manual si)
        if H.AZ.base then H.azReset() end
    else
        H.azTick(now)
    end
    if nonZero then
        if now - lastSend >= 1 / H.cfg.send_hz then
            lastSend = now
            lastSentZero = false
            send()
        end
    elseif not lastSentZero then
        lastSentZero = true
        lastSend = now
        send()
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
local reportedError = {}
local function safe(name, fn)
    return function(...)
        local ok, err = pcall(fn, ...)
        if not ok and not reportedError[name] then
            reportedError[name] = true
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
        end))
    end

    pcall(H.swEnsureWatcher, 'carga de DCS')
    local cb = {}
    cb.onSimulationStart = safe('onSimulationStart', function()
        H.S.journal('hook', 'onSimulationStart')
        pcall(H.logReset); pcall(H.logCmdReset)     -- cupo de lineas por mision (el hook dura toda la sesion de DCS)
        H.cfg = H.S.load()                  -- permite editar la configuracion entre misiones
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
        H.LK.simT, H.LK.warned = DCS.getRealTime(), false
        pcall(H.toExport, RELOAD_SRC)            -- si Export aun no escucha, se repite cuando avise ('hello')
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
        if H.Input then H.buildLayer('inicio de simulacion') end
        H.Z.tried, H.Z.cur, H.Z.mode = 0, 0, nil
        if H.zoomWanted() then H.discoverZoom('inicio de simulacion') end
        H.RM.mission, H.RM.failAt, H.RM.lastState, H.RM.bad = true, -1e9, nil, 0
        noteReset(true)
        if H.remoteOpen(DCS.getRealTime()) then H.remoteDrain() end
        readyAt = DCS.getRealTime() + 3
    end)
    cb.onSimulationStop = safe('onSimulationStop', function()
        H.S.journal('hook', 'onSimulationStop')
        H.log(string.format('onSimulationStop: ordenes=%d fallos=%d', sentCount, sendFail))
        H.log(string.format('canal: %s (ordenes enviadas=%d; mensajes de Export=%d)', linkLabel(DCS.getRealTime()), linkSeq, LINK and LINK.recv or 0))
        pcall(sendStop)
        simOn = false                           -- fuera de mision no se manda nada (antes seguia mandando ordenes que fallaban en el menu)
        H.REC = nil                             -- Export para el grabador al terminar la mision
        H.CHASE = nil
        if H.FEATS.chase then H.FEATS.chase.on, H.FEATS.chase.held = false, false end
        H.extActive, extMap = false, false
        H.LK.last, H.LK.lastT = {}, {}              -- lo ultimo que publico Export era de esta mision
        H.freecam = false
        H.zeroTargets()
        pcall(H.zoomRelease)
        H.RM.mission = false
        pcall(H.remoteState, DCS.getRealTime(), true)     -- el plugin ve en seguida que ya no hay mision
    end)
    cb.onSimulationFrame = safe('onSimulationFrame', tick)
    DCS.setUserCallbacks(cb)
end)
if not ok then H.log('ERROR al inicializar: ' .. tostring(err)) end
