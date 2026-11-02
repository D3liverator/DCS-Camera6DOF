-- Camera6DOF - Camera6DOF-hook.lua   (entorno GUI de DCS)
-- Hecho por Deliverator. Se puede redistribuir citando la autoria; no se permite su uso comercial sin contacto previo con el autor.
-- Lee los ejes y botones de los dispositivos configurados (mando, pedales, SpaceMouse...) creando una capa de entrada
-- propia, como hace el visualizador de dispositivos de DCS, y mueve la camara (F11, vista de objeto y vistas externas)
-- enviando las ordenes al script de Export por el canal UDP local (link.lua), igual en un jugador y en multijugador.
-- Cada eje puede venir de un dispositivo distinto.
-- El zoom cambia el campo de vision con DCS.setCurrentFOV (modo 'fov'); los modos 'keys' / 'axis' usan comandos de DCS.

if _G.__Camera6DOF_hook_loaded then return end
_G.__Camera6DOF_hook_loaded = true

local lfs = require('lfs')
local S   = dofile(lfs.writedir() .. 'Scripts/Camera6DOF/shared.lua')
S.journal('hook', 'v' .. S.VERSION .. ' carga del hook; Hook.log anterior: ' .. S.fileInfo(lfs.writedir() .. 'Logs/Camera6DOF_Hook.log'))
local cfg = S.load()
S.setJournal(cfg.debug.journal)
local log, logReset = S.logger('Camera6DOF_Hook.log', cfg.debug.max_log_lines)
local logCmd, logCmdReset = S.logger('Camera6DOF_Commands.log', 2500)

local LAYER  = 'Camera6DOF'
local OFFSET = 99999           -- mismo desplazamiento de accion que usa el visualizador de DCS

local Input, InputUtils
local srcByKey = {}            -- clave(deviceId, evento) -> { dev = nombre del dispositivo, src = JOY_X... }
local raw      = {}            -- raw[dispositivo][eje] = ultimo valor leido
local rawUsed  = {}            -- movimiento -> lectura cruda que lo gobierna (para el indicador)
local ORDER    = { 'forward', 'right', 'up', 'tilt', 'roll', 'pan', 'zoom' }
local layerOk, rebuilds, lastEnsure = false, 0, -1e9
local freecam, lastStackCheck = false, -1e9
local lastSend, lastSentZero = -1e9, true
local sentCount, sendFail = 0, 0
local seenResults, nResults = {}, 0
local overlayFail, lastOverlay, readyAt = 0, -1e9, nil
local keyByKey = {}        -- clave(deviceId, evento) -> { dev = nombre, src = JOY_BTN1... } (botones enlazados)
local FEATS    = {}        -- funciones con boton: boostMove, boostTurn, level
local BOOST    = { move = 1, turn = 1 }   -- multiplicadores actuales (rampa)
local ADJ      = { move = 1, turn = 1 }   -- ajuste de la velocidad base con los botones speed_step
local azFlag, shakeFlag = 0, 0   -- zoom automatico (por distancia y / o encuadre de grupo) / camara en mano activos
local azDist, azFit = false, false   -- que partes del zoom automatico estan activas: por distancia / encuadre de grupo
local stickyFlag = 0       -- seguimiento fijo
local trackFlag = 0         -- 1 = seguimiento de objetivo activo
local levelCode = 0        -- 0 = nada, 1 = cabeceo, 2 = alabeo, 3 = ambos
local targets = { forward = 0, up = 0, right = 0, pan = 0, tilt = 0, roll = 0, zoom = 0 }
local lastInfo = -1e9

---------------------------------------------------------------------------
-- Utilidades
---------------------------------------------------------------------------
-- Clave numerica (dispositivo, evento): evita crear cadenas por cada evento de entrada
local function ekey(deviceId, event)
    deviceId, event = tonumber(deviceId), tonumber(event)
    if not deviceId or not event then return nil end
    return deviceId * 16777216 + event
end

local function noteResult(msg)
    if msg:find('Invalid state name', 1, true) then return end    -- al terminar la mision el estado Export ya no existe: no es un fallo
    if seenResults[msg] or nResults >= 10 then return end
    seenResults[msg] = true
    nResults = nResults + 1
    log('respuesta/fallo de Export: ' .. msg)
end

local function wanted(deviceName, patterns)
    if #patterns == 0 then return true end
    for _, p in ipairs(patterns) do
        if S.deviceMatches(deviceName, p) then return true end
    end
    return false
end

local function eventName(event)
    if InputUtils then
        local ok, n = pcall(InputUtils.getDeviceEventName, event)
        if ok and n then return tostring(n) end
    end
    return 'EVENTO' .. tostring(event)
end

-- force = true: aviso importante que se muestra aunque el indicador de depuracion este desactivado
local function overlay(text, seconds, force)
    if not (cfg.debug.overlay or force) or overlayFail >= 5 then return end
    local code = 'return trigger.action.outText(' .. string.format('%q', text) ..
                 ', ' .. tostring(seconds or 1) .. ', true)'
    local ok, res = pcall(net.dostring_in, 'mission', code)
    if not ok then
        overlayFail = overlayFail + 1
        log('indicador en pantalla fallo: ' .. tostring(res))
    end
end

---------------------------------------------------------------------------
-- Botones: velocidad aumentada (move / turn) y nivelado de la camara
---------------------------------------------------------------------------
local FEAT_LABEL = { boostMove = 'velocidad de traslacion aumentada', boostTurn = 'velocidad de giro aumentada', level = 'nivelado con el horizonte',
    moveUp = 'subir velocidad de traslacion', moveDown = 'bajar velocidad de traslacion',
    turnUp = 'subir velocidad de giro', turnDown = 'bajar velocidad de giro',
    bmSave = 'guardar marcador de camara', bmNext = 'marcador siguiente', bmPrev = 'marcador anterior', bmDelete = 'borrar marcador',
    instSwitch = 'pasar a la otra instancia de DCS', shift = 'shift',
    track = 'seguimiento de objetivo',
    vw_f2 = 'vista F2', vw_object = 'vista Object local camera (Ctrl der.+F2)', vw_free = 'vista camara libre (F11)',
    autozoom = 'zoom automatico', groupFit = 'encuadre de grupo', shake = 'camara en mano', sticky = 'seguimiento fijo',
    vw_next_aircraft = 'avion siguiente', vw_prev_aircraft = 'avion anterior' }
local bookmarkCmd                   -- (se define tras el puente hook->Export)
local viewCmd                       -- (se define junto al diagnostico de comandos)
local switchInstance                -- (se define mas abajo)
local bmLayerNow = nil              -- capa de camara con marcadores (CameraFree / CameraObject) mas alta de la pila
local STEP_LABEL = { move = { 'Velocidad de traslacion', 'm/s' }, turn = { 'Velocidad de giro', 'grados/s' } }

-- Sube (dir = 1) o baja (dir = -1) la velocidad base de traslacion o de giro
local function stepSpeed(k, dir)
    local c, base = cfg.speed_step[k], tonumber(cfg.speed[k]) or 0
    if base <= 0 then return end
    local cur = base * ADJ[k]
    local new = dir > 0 and cur * c.step or cur / c.step
    if new < c.min then new = c.min elseif new > c.max then new = c.max end
    if (dir > 0 and new < cur) or (dir < 0 and new > cur) then new = cur end   -- ya fuera de rango: no empujar al reves
    ADJ[k] = new / base
    overlay(string.format('%s: %.1f %s (x%.2f)', STEP_LABEL[k][1], new, STEP_LABEL[k][2], ADJ[k]), 1.2, true)
end
local function setupFeats()
    FEATS = {}
    BOOST.move, BOOST.turn, levelCode = 1, 1, 0
    -- con el control remoto (plugin de Touch Portal) activo, todas las funciones existen aunque no tengan boton (spec = nil)
    local all = cfg.remote.enabled
    local function addStep(name, k, dir, btn)
        if btn or all then
            FEATS[name] = { name = name, spec = btn, toggle = false, on = false, held = false, stepK = k, dir = dir, nextT = 0 }
        end
    end
    for _, k in ipairs({ 'move', 'turn' }) do
        local c = cfg.speed_step[k]
        addStep(k .. 'Up', k, 1, c.up)
        addStep(k .. 'Down', k, -1, c.down)
    end
    local function add(name, conf)
        if type(conf) == 'table' and (conf.button or all) then
            FEATS[name] = { name = name, conf = conf, spec = conf.button, toggle = conf.toggle and true or false, on = false, held = false }
        end
    end
    add('boostMove', cfg.boost.move)
    add('boostTurn', cfg.boost.turn)
    add('level', cfg.level)
    add('track', cfg.track)
    add('autozoom', cfg.autozoom)
    add('shake', cfg.shake)
    add('groupFit', cfg.group_fit)
    add('sticky', cfg.sticky)
    for name, key in pairs({ bmSave = 'save', bmNext = 'next', bmPrev = 'prev', bmDelete = 'delete' }) do
        local b = cfg.bookmarks[key]
        if b or all then FEATS[name] = { name = name, spec = b, toggle = false, on = false, held = false, bm = key } end
    end
    for _, key in ipairs({ 'f2', 'object', 'free', 'next_aircraft', 'prev_aircraft' }) do
        local b = cfg.views[key]
        if b or all then FEATS['vw_' .. key] = { name = 'vw_' .. key, spec = b, toggle = false, on = false, held = false, vw = key } end
    end
    if cfg.instance.switch or all then
        FEATS.instSwitch = { name = 'instSwitch', spec = cfg.instance.switch, toggle = false, on = false, held = false, inst = true }
    end
    -- boton shift: mientras se mantiene, los botones y ejes marcados con shift = true sustituyen a los normales
    if cfg.shift then FEATS.shift = { name = 'shift', spec = cfg.shift, toggle = false, on = false, held = false, isShift = true } end
end

local curLayer = nil                         -- ultima capa de camara con marcadores vista (CameraFree / CameraObject)

local function featActive(f)
    if not f then return false end
    -- nivelado y seguimiento no actuan en la vista de objeto (F4) salvo in_object = true
    if curLayer == 'CameraObject' and (f.name == 'level' or f.name == 'track') and cfg[f.name].in_object ~= true then return false end
    if f.toggle then return f.on end
    return f.held
end

local function featDeviceOk(f, dev)
    if not f.spec then return false end                 -- funcion sin boton (solo control remoto)
    if f.spec.device then return S.deviceMatches(dev, f.spec.device) end
    return wanted(dev, cfg.device_patterns)
end

-- Pulsacion (down = true) o liberacion de la funcion f. who = quien la pide, para el log ("JOY_BTN5 (mando)", "remoto")
local function featPress(f, down, who)
    if f.isShift then
        if (down and true or false) ~= f.held then
            f.held = down and true or false
            if f.held then log('boton ' .. who .. ': shift') end
        end
    elseif f.inst then
        if down and not f.held then
            log(string.format('boton %s: %s', who, FEAT_LABEL[f.name]))
            switchInstance()
        end
        f.held = down and true or false
    elseif f.vw then
        if down and not f.held then
            log(string.format('boton %s: %s', who, FEAT_LABEL[f.name]))
            viewCmd(f.vw)
        end
        f.held = down and true or false
    elseif f.bm then
        if down and not f.held then
            log(string.format('boton %s: %s', who, FEAT_LABEL[f.name]))
            bookmarkCmd(f.bm)
        end
        f.held = down and true or false
    elseif f.stepK then
        if down and not f.held then
            stepSpeed(f.stepK, f.dir)
            f.nextT = DCS.getRealTime() + cfg.speed_step[f.stepK].repeat_delay
            log(string.format('boton %s: %s', who, FEAT_LABEL[f.name]))
        end
        f.held = down and true or false
    elseif f.toggle then
        if down then
            f.on = not f.on
            log(string.format('boton %s: %s -> %s', who, FEAT_LABEL[f.name], f.on and 'ACTIVADO' or 'desactivado'))
            if f.name == 'sticky' then overlay('Seguimiento fijo: ' .. (f.on and 'ACTIVADO' or 'desactivado'), 2, true) end
        end
    else
        if down ~= f.held then
            f.held = down
            if down then log(string.format('boton %s: %s activada', who, FEAT_LABEL[f.name])) end
        end
    end
end

-- Con el boton shift pulsado, un boton activa las funciones que lo tienen con shift = true; si ese boton no tiene ninguna
-- combinacion con shift, las normales. Sin shift, solo las normales. Al soltar se sueltan todas (las no pulsadas no cambian).
local function onButton(dev, src, down)
    local lsrc, who = src:lower(), src .. ' (' .. dev .. ')'
    local sh = FEATS.shift
    if sh and sh.spec.src:lower() == lsrc and featDeviceOk(sh, dev) then
        featPress(sh, down, who)                -- el boton shift solo hace de shift
        return
    end
    local useShift = false
    if down and sh and sh.held then
        for _, f in pairs(FEATS) do
            if f.spec and f.spec.shift and f.spec.src:lower() == lsrc and featDeviceOk(f, dev) then useShift = true end
        end
    end
    for _, f in pairs(FEATS) do
        if f ~= sh and f.spec and f.spec.src:lower() == lsrc and featDeviceOk(f, dev) then
            if not down or (f.spec.shift == true) == useShift then featPress(f, down, (f.spec.shift and 'shift + ' or '') .. who) end
        end
    end
end

---------------------------------------------------------------------------
-- Capa de entrada
---------------------------------------------------------------------------
local function buildLayer(tag)
    layerOk = false
    srcByKey = {}
    keyByKey = {}
    raw = {}
    local oldFeats = FEATS
    setupFeats()
    -- un cambio de dispositivo reconstruye la capa: los interruptores (toggle) conservan su estado
    for name, f in pairs(FEATS) do
        local o = oldFeats and oldFeats[name]
        if o and f.toggle and o.toggle then f.on = o.on end
    end
    if not cfg.enabled then
        pcall(Input.deleteLayer, LAYER)          -- mod desactivado: no se capturan ejes ni botones
        return false
    end
    local patterns = S.devicePatterns(cfg)
    pcall(Input.deleteLayer, LAYER)
    local ok, err = pcall(Input.createLayer, LAYER)
    if not ok then
        log('createLayer fallo: ' .. tostring(err))
        return false
    end
    local okD, devices = pcall(Input.getDevices)
    if not okD or type(devices) ~= 'table' then
        log('getDevices fallo: ' .. tostring(devices))
        return false
    end

    local bound, used = 0, {}
    for _, deviceName in ipairs(devices) do
        local okT, typeName = pcall(Input.getDeviceTypeName, deviceName)
        if okT and (typeName == 'keyboard' or typeName == 'mouse') then
            -- nunca tocamos teclado ni raton
        else
            local okId, deviceId = pcall(Input.getDeviceId, deviceName)
            if not okId then log('getDeviceId fallo para ' .. tostring(deviceName) .. ': ' .. tostring(deviceId)); deviceId = nil end
            if deviceId ~= nil then
            if wanted(deviceName, patterns) then
                local okA, axes = pcall(Input.getDeviceAxes, deviceName)
                if okA and type(axes) == 'table' then
                    local n = 0
                    for _, event in pairs(axes) do
                        local okC, errC = pcall(Input.addAxisCombo, LAYER, event, deviceId, nil, event + OFFSET, nil)
                        local k = ekey(deviceId, event)
                        if okC and k then
                            srcByKey[k] = { dev = deviceName, src = eventName(event) }
                            bound = bound + 1
                            n = n + 1
                        else
                            log('addAxisCombo fallo (evento ' .. tostring(event) .. '): ' .. tostring(errC or 'identificador no numerico'))
                        end
                    end
                    used[#used + 1] = deviceName .. ' (' .. n .. ' ejes)'
                else
                    log('getDeviceAxes fallo para ' .. deviceName .. ': ' .. tostring(axes))
                end
            end
            -- botones: solo se enlazan los que se han configurado (el resto de botones del
            -- dispositivo siguen funcionando en DCS)
            local okK, keys = pcall(Input.getDeviceKeys, deviceName)
            for fname, f in pairs(FEATS) do
                if featDeviceOk(f, deviceName) then
                    if okK and type(keys) == 'table' then
                        local found = false
                        local names = {}
                        for _, event in pairs(keys) do
                            local nm = eventName(event)
                            names[#names + 1] = nm
                            if nm:lower() == f.spec.src:lower() then
                                local okC, errC = pcall(Input.addKeyCombo, LAYER, event, deviceId, nil, event + OFFSET, nil, -(event + OFFSET))
                                local k = ekey(deviceId, event)
                                if okC and k then
                                    keyByKey[k] = { dev = deviceName, src = nm }
                                    bound = bound + 1
                                    found = true
                                    used[#used + 1] = deviceName .. ' (boton ' .. nm .. ': ' .. FEAT_LABEL[fname] .. ')'
                                else
                                    log('addKeyCombo fallo (' .. nm .. '): ' .. tostring(errC))
                                end
                            end
                        end
                        if not found and f.spec.device then
                            table.sort(names)
                            log(string.format('AVISO: %s no tiene un boton llamado %s (%s). Botones: %s', deviceName, f.spec.src,
                                FEAT_LABEL[fname], table.concat(names, ' '):sub(1, 600)))
                        end
                    end
                end
            end
            end     -- deviceId ~= nil
        end
    end

    local okTop, errTop = pcall(Input.setTopLayer, LAYER)
    if not okTop then log('setTopLayer fallo: ' .. tostring(errTop)) end
    layerOk = bound > 0 and okTop
    log(string.format('capa construida (%s): %s -> %s', tag,
        #used > 0 and table.concat(used, ', ') or 'ningun dispositivo',
        layerOk and 'OK' or 'SIN ENTRADA'))
    if bound == 0 then
        log('AVISO: ningun dispositivo coincide con device_patterns / device de los ejes; dispositivos presentes:')
        for _, d in ipairs(devices) do log('    ' .. tostring(d)) end
    end
    return layerOk
end

local function poll()
    local ok, acts = pcall(Input.getInputActions)
    if not ok or type(acts) ~= 'table' then return end
    for _, a in ipairs(acts) do
        if not a.hasValue then
            local act = tonumber(a.action)
            if act and math.abs(act) > OFFSET then
                local info = keyByKey[ekey(a.deviceId, math.abs(act) - OFFSET) or 0]
                if info then onButton(info.dev, info.src, act > 0) end
            end
        elseif a.hasValue then
            local act = tonumber(a.action)
            if act and act > OFFSET then       -- las acciones de otras capas son < OFFSET
                local info = srcByKey[ekey(a.deviceId, act - OFFSET) or 0]
                if info then
                    local t = raw[info.dev]
                    if not t then t = {}; raw[info.dev] = t end
                    t[info.src] = tonumber(a.value) or 0
                end
            end
        end
    end
end

local lastStackSig, stackLogs = nil, 0
local function isFreeCam()
    local ok, st = pcall(Input.getLayerStack)
    if not ok or type(st) ~= 'table' then return false end
    -- el log anota cada cambio de la pila de entrada (sirve para saber que capas
    -- activa cada vista de DCS: F1, F2, F4, F11...)
    local names = {}
    for _, name in pairs(st) do names[#names + 1] = tostring(name) end
    local sig = table.concat(names, ' > ')
    if sig ~= lastStackSig then
        lastStackSig = sig
        if stackLogs < 60 then
            stackLogs = stackLogs + 1
            log('pila de entrada: ' .. sig)
        end
    end
    bmLayerNow = nil
    for i = 1, #st do
        if st[i] == 'CameraFree' or st[i] == 'CameraObject' then bmLayerNow = st[i]; break end   -- la mas alta de la pila
    end
    for _, name in pairs(st) do
        for _, want in ipairs(cfg.active_layers) do
            if name == want then return true, name end
        end
    end
    return false
end

---------------------------------------------------------------------------
-- Procesado y envio
---------------------------------------------------------------------------
-- Lectura de un eje: entre los dispositivos que casan se toma el de mayor valor
-- absoluto. Con 'device' casa por fragmento de nombre; sin el, solo valen los
-- dispositivos de device_patterns (asi un eje sin 'device' no se mezcla con un
-- mando anadido para otro eje).
local devOkCache = setmetatable({}, { __mode = 'k' })   -- spec -> { dispositivo -> coincide? }
local defOkCache = {}                                       -- dispositivo -> coincide con device_patterns?
local function deviceOk(spec, dev)
    if not spec.device then
        local r = defOkCache[dev]
        if r == nil then r = wanted(dev, cfg.device_patterns); defOkCache[dev] = r end
        return r
    end
    local c = devOkCache[spec]
    if not c then c = {}; devOkCache[spec] = c end
    local r = c[dev]
    if r == nil then r = S.deviceMatches(dev, spec.device); c[dev] = r end
    return r
end

local function readSpec(spec)
    local best, bestAbs = 0, -1
    for dev, t in pairs(raw) do
        if deviceOk(spec, dev) then
            local v = t[spec.src]
            if v ~= nil then
                if spec.mode == 'unsigned' then v = (v + 1) / 2 end
                if math.abs(v) > bestAbs then best, bestAbs = v, math.abs(v) end
            end
        end
    end
    return best
end

local function readAxis(ax)
    local v = readSpec(ax)
    if ax.minus then v = v - readSpec(ax.minus) end
    if v > 1 then v = 1 elseif v < -1 then v = -1 end
    return v
end

-- Ejes con shift: un eje con shift = true solo cuenta con el boton shift pulsado; mientras tanto, el eje normal que use el
-- mismo control fisico (mismo src y dispositivo que puede coincidir) queda a 0.
local function specOverlap(a, b)
    if a.src ~= b.src then return false end
    if not a.device or not b.device then return true end
    local x, y = a.device:lower(), b.device:lower()
    return x:find(y, 1, true) ~= nil or y:find(x, 1, true) ~= nil
end
local SHIFTAX = { cfg = nil, blocked = {} }
local function shiftBlocked(name)
    if SHIFTAX.cfg ~= cfg.axes then                 -- se recalcula al cambiar la configuracion
        SHIFTAX.cfg, SHIFTAX.blocked = cfg.axes, {}
        for n, ax in pairs(cfg.axes) do
            if not ax.shift then
                for _, o in pairs(cfg.axes) do
                    if o.shift and (specOverlap(ax, o) or (o.minus and specOverlap(ax, o.minus))
                        or (ax.minus and (specOverlap(ax.minus, o) or (o.minus and specOverlap(ax.minus, o.minus))))) then
                        SHIFTAX.blocked[n] = true
                    end
                end
            end
        end
    end
    return SHIFTAX.blocked[name]
end

local function computeTargets()
    local anyNonZero = false
    local shiftOn = FEATS.shift and FEATS.shift.held
    for name, ax in pairs(cfg.axes) do
        local r = readAxis(ax)
        if ax.shift then
            if not shiftOn then r = 0 end
        elseif shiftOn and shiftBlocked(name) then
            r = 0
        end
        rawUsed[name] = r
        local v = S.shape(r, ax.deadzone or cfg.deadzone, ax.expo or cfg.expo)
        if ax.invert then v = -v end
        v = v * ax.scale
        if v > 1 then v = 1 elseif v < -1 then v = -1 end
        targets[name] = v
        if v ~= 0 and name ~= 'zoom' then anyNonZero = true end
    end
    -- nivelado: mientras esta activo, los ejes de los giros que se fuerzan se ignoran
    levelCode = 0
    if featActive(FEATS.level) then
        if cfg.level.pitch and not featActive(FEATS.track) then levelCode = levelCode + 1; targets.tilt = 0 end   -- con seguimiento activo el cabeceo a 0 se suspende y tilt mueve el encuadre
        if cfg.level.roll then levelCode = levelCode + 2; targets.roll = 0 end
        anyNonZero = true                       -- hay que seguir enviando mientras nivela
    end
    trackFlag = featActive(FEATS.track) and 1 or 0
    if trackFlag == 1 then anyNonZero = true end   -- hay que seguir enviando mientras se sigue un objetivo (el objetivo se mueve solo)
    -- zoom automatico: por distancia (autozoom) y encuadre de grupo (group_fit), cada uno con su interruptor
    azDist = trackFlag == 1 and cfg.autozoom.strength > 0 and (cfg.autozoom.auto or featActive(FEATS.autozoom))
    azFit = trackFlag == 1 and cfg.autozoom.fit > 0 and (cfg.group_fit.auto or featActive(FEATS.groupFit))
    azFlag = (azDist or azFit) and 1 or 0
    shakeFlag = featActive(FEATS.shake) and 1 or 0
    if shakeFlag == 1 then anyNonZero = true end
    stickyFlag = featActive(FEATS.sticky) and 1 or 0
    return anyNonZero
end

-- repeticion de los botones de velocidad mientras se mantienen pulsados
local function updateSteps(now)
    for _, f in pairs(FEATS) do
        if f.stepK and f.held then
            local rate = cfg.speed_step[f.stepK].repeat_rate
            if rate > 0 and now >= f.nextT then
                stepSpeed(f.stepK, f.dir)
                f.nextT = now + 1 / rate
            end
        end
    end
end
local function releaseSteps()
    for _, f in pairs(FEATS) do if f.stepK then f.held = false end end
end

local lastBoostT = nil
local function updateBoost(now)
    if not FEATS.boostMove and not FEATS.boostTurn then return end
    local dt = lastBoostT and math.min(now - lastBoostT, 0.1) or 0
    lastBoostT = now
    for _, k in ipairs({ 'move', 'turn' }) do
        local conf = cfg.boost[k]
        local target = featActive(FEATS[k == 'move' and 'boostMove' or 'boostTurn']) and conf.factor or 1
        local m = BOOST[k]
        local step = (conf.ramp > 0) and (math.abs(conf.factor - 1) / conf.ramp * dt) or math.huge
        if m < target then m = math.min(target, m + step) else m = math.max(target, m - step) end
        BOOST[k] = m
    end
end

local function zeroTargets()
    for k in pairs(targets) do targets[k] = 0 end
    levelCode = 0
end

-- Canal con Export (link.lua): el hook escucha en udp_port + 200 y manda a Export en udp_port. Es el unico camino, igual en un
-- jugador y en multijugador. Ordenes: 'call <sesion> <n>\t<llamada>' (Export solo ejecuta las de numero nuevo y de una lista
-- cerrada de funciones Camera6DOF_*); Export solo contesta si algo falla ('res'). Lo que Export publica (vista externa, avisos,
-- objetivo, aeronave en vista, zoom automatico, peticiones) llega por el mismo canal y se guarda en LK.last.
local LINKMOD = dofile(lfs.writedir() .. 'Scripts/Camera6DOF/link.lua')
local LINK, linkSeq = nil, 0
local linkSess = string.format('%x%x', os.time() % 16777216, math.floor((os.clock() * 1000) % 4096))
local LK = { heard = -1e9, exportSess = nil, failAt = -1e9, warned = false, last = {}, lastT = {}, since = -1e9 }
local RELOAD_SRC = 'return Camera6DOF_Reload and Camera6DOF_Reload()'
local function linkOpen(now)
    local port = LINKMOD.hookPort(cfg.udp_port)
    if LINK and LINK:isOpen() and LINK.port == port then LINK.peer = cfg.udp_port; return true end
    if now - LK.failAt < 5 then return false end
    local ok, socket = pcall(require, 'socket')
    if not ok or type(socket) ~= 'table' then
        LK.failAt = now
        log('ERROR canal: no se pudo cargar socket: ' .. tostring(socket))
        return false
    end
    if not LINK and _G.__Camera6DOF_hooklink then pcall(function() _G.__Camera6DOF_hooklink:close() end) end   -- hook recargado
    LINK = LINK or LINKMOD.new(socket, S.instanceKey(), log)
    _G.__Camera6DOF_hooklink = LINK
    local okO, why = LINK:open(port, cfg.udp_port)
    if not okO then
        LK.failAt = now
        log(string.format('ERROR canal: no se pudo abrir 127.0.0.1:%d (%s). ?Otra instancia de DCS usa el mismo udp_port? Pon uno ' ..
            'distinto en el Config\\Camera6DOF.lua de cada instancia. Se reintenta cada 5 s', port, tostring(why)))
        return false
    end
    LK.since = now
    log(string.format('canal: escuchando a Export en 127.0.0.1:%d; ordenes a Export en 127.0.0.1:%d', port, cfg.udp_port))
    LINK:send('hi')
    return true
end
-- Devuelve ok, respuesta. La respuesta de Export no se espera: si algo falla, llega luego como 'res'.
local function toExport(src)
    if not linkOpen(DCS.getRealTime()) then return false, 'canal cerrado' end
    linkSeq = linkSeq + 1
    if LINK:send('call', linkSess .. ' ' .. linkSeq .. '\t' .. src) then return true, 'ok' end
    return false, 'no se pudo enviar por el canal'
end
local function linkLabel(now)
    if not LINK or not LINK:isOpen() then return 'canal cerrado' end
    return (now - LK.heard < 3) and 'canal OK' or 'canal sin respuesta de Export'
end
---------------------------------------------------------------------------
-- Marcadores de camara. El trabajo (leer/escribir archivos, transicion de la camara) lo hace Export;
-- aqui se mandan las ordenes y se aplica el campo de vision (DCS.setCurrentFOV solo existe en el hook).
-- Export avisa por el canal ('bm'): "id<TAB>fov<TAB>duracion<TAB>texto<TAB>etiqueta".
---------------------------------------------------------------------------
local bmLast = nil
-- ultimo aviso de Export y ultimo marcador / grupo (para el control remoto)
local NOTE = { msg = '', bm_i = 0, bm_n = 0, bm_name = '', grp_i = 0, grp_n = 0, grp_name = '' }
local function noteReset(all)
    NOTE.bm_i, NOTE.bm_n, NOTE.bm_name = 0, 0, ''
    if all then NOTE.msg, NOTE.grp_i, NOTE.grp_n, NOTE.grp_name = '', 0, 0, '' end
end
local fovT = nil                             -- transicion del FOV { from, to, t0, dur }
local function fovSet(v)
    local ok, e = pcall(DCS.setCurrentFOV, v)
    if not ok then log('setCurrentFOV fallo: ' .. tostring(e)) end
end
local function mapName()
    local ok, m = pcall(DCS.getMissionTheatre)
    m = ok and tostring(m or '') or ''
    m = m:gsub('[^%w_%- ]', '_')
    if m == '' then m = 'Mapa' end
    return m
end
local function bmKind()
    if curLayer == 'CameraObject' then return 'object' end
    if curLayer == 'CameraFree' then return 'free' end
    return nil
end
local nativeNextCode = nil
local function nativeNext()
    if nativeNextCode then return nativeNextCode end
    local code
    if Input and type(Input.getEnvTable) == 'function' then
        local ok, env = pcall(Input.getEnvTable)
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
        (okF and tonumber(fov)) or 0, dur or cfg.bookmarks.duration, nativeNext(), cfg.bookmarks.native_gap, tonumber(index) or 0)
    local ok, res = toExport(code)
    if not ok or (res ~= nil and tostring(res) ~= 'ok') then noteResult('[marcadores ' .. tostring(res) .. ']') end
end
bookmarkCmd = function(action, index, dur)
    local kind = bmKind()
    if not kind then
        return          -- fuera de F11 / Object local camera el boton no hace nada (y no se avisa en cada pulsacion)
    end
    fovT = nil
    bmSendRaw(action, kind, index, dur)
end
-- estado de la vista externa que publica Export (ver extPoll en export.lua)
local extActive = false
local extMap = false                              -- la vista externa es el mapa (F10): ejes y zoom si, zoom automatico no
local simOn = false                               -- hay una mision en marcha (entre onSimulationStart y onSimulationStop)
-- Ir a marcador N (control remoto 'bm_goto N'): en F11 salta ya; desde F2 / Ctrl der.+F2, transicion de vista hasta el marcador;
-- desde otra vista entra antes en F11 y salta al llegar
local BMG = nil          -- { n, t0, at }: salto pendiente hasta que la capa CameraFree este activa
local function bookmarkGoto(n)
    n = math.floor(tonumber(n) or 0)
    if n < 1 then return end
    if curLayer == 'CameraFree' then
        BMG = nil
        log(string.format('boton remoto: ir a marcador %d', n))
        bookmarkCmd('goto', n)
    elseif simOn and cfg.view_transition.duration > 0 and (curLayer == 'CameraObject' or (extActive and not extMap)) then
        -- desde F2 o Ctrl der.+F2: el marcador es el destino de la transicion hacia F11, con las reglas de las transiciones a F11
        -- (mirando al avion de partida, FOV suave, seguimiento al llegar). Si no se puede, Export salta al marcador como siempre.
        log(string.format('boton remoto: ir a marcador %d (transicion desde %s a F11)', n, curLayer == 'CameraObject' and 'la vista de objeto' or 'F2'))
        BMG = nil
        fovT = nil
        bmSendRaw('gotoview', 'free', n)
        viewCmd('free')
    else
        log(string.format('boton remoto: ir a marcador %d (antes se entra en F11; salto directo, sin transicion)', n))
        BMG = { n = n, t0 = DCS.getRealTime() }
        bmSendRaw('goto_pending', 'free', n)          -- Export: la entrada en F11 que viene no lleva transicion de vista
        viewCmd('free')
    end
end
local function bmGotoTick(now)
    if not BMG then return end
    if curLayer == 'CameraFree' then
        BMG.at = BMG.at or (now + 0.15)          -- deja que Export reciba antes el cambio de vista
        if now >= BMG.at then local n = BMG.n; BMG = nil; bookmarkCmd('goto', n, 0) end   -- desde otra vista: salto directo
    elseif now - BMG.t0 > 3 then
        log('ir a marcador: no se entro en F11 en 3 s; se cancela')
        BMG = nil
    end
end
-- Varias instancias de DCS: solo la ventana con el foco recibe el mando. El boton escribe una senal en un archivo y un
-- vigilante de PowerShell (switch_instance.ps1) pasa el foco a la siguiente ventana de DCS (en orden de proceso, dando
-- la vuelta). Por defecto el vigilante lo arranca el usuario (Camera6DOF-SwitchHelper.cmd); con instance.autostart = true
-- lo lanza DCS una sola vez, pero os.execute bloquea DCS varios segundos (medido: ~6 s) y en una instalacion no funciona.
-- Lo que hace el hook queda en Logs\\Camera6DOF_Switch.log para poder diagnosticar fallos.
-- La senal y el archivo "vivo" van en la carpeta temporal de Windows para que las dos instancias compartan un solo vigilante.
local swLog = lfs.writedir() .. 'Logs/Camera6DOF_Switch.log'
local function swNote(msg)
    log('cambio de instancia: ' .. msg)
    local f = io.open(swLog, 'ab')
    if f then f:write(os.date('%H:%M:%S') .. '  hook: ' .. msg .. '\r\n'); f:close() end
end
local swDir = nil
local function swPaths()
    if not swDir then
        local t = type(os) == 'table' and type(os.getenv) == 'function' and os.getenv('TEMP') or nil
        if type(t) ~= 'string' or t == '' then t = lfs.writedir() .. 'Logs' end
        swDir = (t:gsub('\\', '/'):gsub('/+$', ''))
    end
    return swDir .. '/Camera6DOF_switch.trigger', swDir .. '/Camera6DOF_switch.alive'
end
local function swWatcherAlive()
    local _, alive = swPaths()
    if type(lfs.attributes) ~= 'function' then return false end
    local okA, m = pcall(lfs.attributes, alive, 'modification')
    return okA and type(m) == 'number' and math.abs(os.time() - m) <= 5
end
local swLaunchAt = -1e9
local function swLaunchWatcher(why)
    local t0 = DCS.getRealTime()
    if t0 - swLaunchAt < 20 then return end           -- no relanzar en bucle si algo falla
    swLaunchAt = t0
    local ps1 = lfs.writedir() .. 'Scripts/Camera6DOF/switch_instance.ps1'
    local fh = io.open(ps1, 'rb')
    if not fh then swNote('falta Scripts\\Camera6DOF\\switch_instance.ps1'); return false end
    fh:close()
    if type(os) ~= 'table' or type(os.execute) ~= 'function' then
        swNote('os.execute no esta disponible en el entorno de hooks de este DCS: no se puede lanzar PowerShell desde el mod')
        return false
    end
    local trig, alive = swPaths()
    local win = function(path) return (path:gsub('/', '\\')) end
    -- 'start /B' lanza PowerShell sin esperar; la politica de ejecucion se salta solo para este script
    local cmd = string.format('start "" /B powershell.exe -NoProfile -NonInteractive -WindowStyle Hidden -ExecutionPolicy Bypass -File "%s" -Trigger "%s" -Alive "%s" -Log "%s"',
        win(ps1), win(trig), win(alive), win(swLog))
    local ok, r1, r2, r3 = pcall(os.execute, cmd)
    swNote(string.format('vigilante lanzado (%s): pcall=%s resultado=%s %s %s | os.execute tardo %.2f s | orden: %s',
        why, tostring(ok), tostring(r1), tostring(r2), tostring(r3), DCS.getRealTime() - t0, cmd))
    if not ok or r1 ~= 0 then
        -- el os.execute normal de Lua 5.1 devuelve siempre un numero (0 = bien). Si devuelve otra cosa, algo lo ha sustituido
        local what = 'sin informacion'
        if type(debug) == 'table' and type(debug.getinfo) == 'function' then
            local okI, i = pcall(debug.getinfo, os.execute, 'S')
            if okI and type(i) == 'table' then what = string.format('tipo=%s origen=%s linea=%s', tostring(i.what), tostring(i.short_src), tostring(i.linedefined)) end
        end
        swNote('AVISO: os.execute no devolvio 0, es probable que NO haya lanzado nada (otro mod puede haberlo sustituido) | ' .. what ..
            ' | si otra instancia de DCS lo lanza bien, basta con eso: esta solo escribe la senal')
    end
    return ok
end
local swCount = 0
local swHintAt = -1e9
local swAt = -10
switchInstance = function()
    local now = DCS.getRealTime()
    if now - swAt < 0.6 then return end               -- antirrebote
    swAt = now
    local trig = swPaths()
    local alive = swWatcherAlive()
    swNote(string.format('boton pulsado | vigilante %s | senal=%s', alive and 'vivo' or 'NO vivo', trig))
    if not alive then
        if cfg.instance.autostart then
            swLaunchWatcher('al pulsar: no estaba vivo')
        else
            swNote('el vigilante NO esta activo: ejecuta Scripts\\Camera6DOF\\Camera6DOF-SwitchHelper.cmd (o pon instance.autostart = true para que lo lance DCS)')
            if now - swHintAt > 20 then
                swHintAt = now
                overlay('Camera6DOF: el vigilante de cambio de instancia no esta activo (Camera6DOF-SwitchHelper.cmd)', 6, true)
            end
        end
    end
    swCount = swCount + 1
    local f, e = io.open(trig, 'wb')
    if not f then swNote('no se pudo escribir la senal: ' .. tostring(e)); return end
    f:write(string.format('%d %d', os.time(), swCount)); f:close()
end
-- al cargar DCS (y al empezar cada mision) se deja el vigilante listo, para que el boton responda al instante
local function swEnsureWatcher(why)
    if cfg.instance.switch and cfg.instance.autostart and not swWatcherAlive() then swLaunchWatcher(why) end
end

-- (extActive, extMap y simOn se declaran mas arriba, antes de bookmarkGoto)
local reqLast = nil
local function reqApply(t)
    -- peticion de Export: activar el seguimiento al terminar una transicion hacia F11 mirando al avion de partida
    if not t or t == reqLast then return end
    reqLast = t
    local ts, what = t:match('^(%d+)%-%d+%s+(%a+)')
    if not ts or math.abs(os.time() - tonumber(ts)) > 5 then return end      -- peticion vieja (de otra mision)
    if what == 'track' and simOn then
        local ft = FEATS.track
        if not ft then log('transicion de vista: no se puede activar el seguimiento (no hay funcion de seguimiento)'); return end
        if not (ft.toggle and ft.on or ft.held) then
            if ft.toggle then ft.on = true else ft.held = true end
            log('transicion de vista: seguimiento ACTIVADO (grupo de partida)')
        end
    end
end
local function extRead(now)
    local t = LK.last.ext
    extActive = (t == '1' or t == '2')
    extMap = (t == '2')
end

local function bmTick(now)
    if fovT then
        if targets.zoom ~= 0 then
            fovT = nil
        else
            local t = fovT.dur > 0 and (now - fovT.t0) / fovT.dur or 1
            if t >= 1 then fovSet(fovT.to); fovT = nil
            else fovSet(fovT.from + (fovT.to - fovT.from) * t * t * (3 - 2 * t)) end
        end
    end
end
-- aviso de Export (marcador, salto de grupo, cambio de avion): texto en pantalla, estado para el control remoto y FOV
local function bmApply(t, now)
    if not t or t == bmLast then return end
    bmLast = t
    local id, fov, dur, text, label = t:match('^(%S+)\t(%S+)\t(%S+)\t([^\t\r\n]*)\t?([^\r\n]*)')
    if not id then return end
    if text and text ~= '' then overlay(text, 2.5, true); NOTE.msg = text end
    local kind, li, ln, lname = (label or ''):match('^(%a+) (%d+) (%d+) ?(.*)$')
    if kind == 'bm' then NOTE.bm_i, NOTE.bm_n, NOTE.bm_name = tonumber(li), tonumber(ln), lname
    elseif kind == 'grp' then NOTE.grp_i, NOTE.grp_n, NOTE.grp_name = tonumber(li), tonumber(ln), lname end
    local fv, du = tonumber(fov), tonumber(dur) or 0
    if fv and fv > 1 and fv < 170 then
        local okC, cur = pcall(DCS.getCurrentFOV)
        cur = okC and tonumber(cur)
        if cur and du > 0 then fovT = { from = cur, to = fv, t0 = now, dur = du } else fovT = nil; fovSet(fv) end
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
        targets.forward or 0, targets.up or 0, targets.right or 0,
        targets.pan or 0, targets.tilt or 0, targets.roll or 0, cfg.apply_mode,
        BOOST.move * ADJ.move, BOOST.turn * ADJ.turn, levelCode, trackFlag + 2 * azFlag + 4 * shakeFlag + 8 * stickyFlag, freecam and 0 or 1, fov)
    local now = DCS.getRealTime()
    if not force and cfg.apply_mode ~= 'direct' and code == lastCode and now - lastCodeT < cfg.watchdog * 0.3 then return true end
    lastCode, lastCodeT = code, now
    sentCount = sentCount + 1
    local ok, res = toExport(code)
    if not ok then
        lastCode = nil          -- que se reintente en el siguiente ciclo
        sendFail = sendFail + 1
        noteResult(tostring(res))
        return false
    end
    res = tostring(res)
    if res ~= 'ok' then
        lastCode = nil
        sendFail = sendFail + 1
        noteResult('[' .. res .. ']')
        return false
    end
    return true
end

-- Al salir de la camara libre: Export debe parar YA (sin acabar el suavizado) para no
-- pelearse con DCS por la posicion de la camara en la otra vista.
local function sendStop()
    zeroTargets()
    levelCode, trackFlag, azFlag, shakeFlag, azDist, azFit = -1, 0, 0, 0, false, false
    send(true)
    levelCode = 0
end

---------------------------------------------------------------------------
-- Zoom de la camara libre
-- DCS no tiene API de campo de vision; se lanza el comando de zoom del perfil de
-- entrada 'CameraFree' con LoSetCommand (en el entorno Export).
---------------------------------------------------------------------------
local Z = { mode = nil, axisAction = nil, axisName = nil, inCmd = nil, outCmd = nil,
            cur = 0, pos = 0, cycleStart = 0, cycleEnd = 0, carry = 0, onAcc = 0, wanted = 0,
            st = { { t = 0, on = 0 }, { t = 0, on = 0 }, { t = 0, on = 0 }, { t = 0, on = 0 } },
            lastSent = 0, lastSendT = -1e9, lastT = nil, dir = 0, req = 0,
            tried = 0, dumped = false, fail = 0, sends = 0 }

local function zoomWanted()
    return cfg.axes.zoom ~= nil and cfg.zoom.mode ~= 'off'
end

local BAD_WORDS = { 'slow', 'fast', 'stop', 'default', 'normal', 'reset', 'mouse', 'wheel',
                    'lento', 'rapido', 'parar', 'raton', 'rueda', 'cockpit', 'cabina' }
local function hasAny(n, list)
    for _, w in ipairs(list) do
        if string.find(n, w, 1, true) then return true end
    end
    return false
end
local IN_WORDS  = { 'zoom external in', 'external zoom in', 'zoom ext in', 'zoom in', 'zoom +', 'zoom+', 'acercar zoom', 'zoom acerc', 'zoom aument', 'zoom increase', 'increase zoom' }
local OUT_WORDS = { 'zoom external out', 'external zoom out', 'zoom ext out', 'zoom out', 'zoom -', 'zoom-', 'alejar zoom', 'zoom alej', 'zoom reduc', 'zoom decrease', 'decrease zoom', 'zoom disminu' }

local function cmdName(c) return string.lower(tostring(c.name or '')) end

-- Entre varias coincidencias se prefiere la que no tiene palabras de variante
-- (lento, rapido, parar...) y, a igualdad, el nombre mas corto.
local function pickBest(list)
    local best
    for _, c in ipairs(list) do
        local n = cmdName(c)
        local score = (hasAny(n, BAD_WORDS) and 1000 or 0) + #n
        if not best or score < best.score then best = { c = c, score = score } end
    end
    return best and best.c
end

local function keyCmdInfo(c)
    return { name = tostring(c.name), down = tonumber(c.down), pressed = tonumber(c.pressed), up = tonumber(c.up),
             vdown = tonumber(c.value_down), vpressed = tonumber(c.value_pressed), vup = tonumber(c.value_up) }
end

local function fmt(v) return v ~= nil and tostring(v) or '-' end

-- Carga directa de los archivos de perfiles de entrada. Los comandos de zoom de
-- las vistas (incluida la camara libre) no estan en el perfil CameraFree sino en
-- el perfil general de vista (Aircrafts/Default). Input.Data solo tiene perfiles
-- cuando DCS los ha registrado en ese estado, asi que se leen los archivos con la
-- misma funcion que usa DCS (resuelve iCommand* a su codigo numerico).
local DIRECT_DIRS = { './Config/Input/CameraFree/', './Config/Input/Aircrafts/Default/' }
local DIRECT_TYPES = { { 'keyboard', 'Keyboard' }, { 'mouse', 'Mouse' }, { 'joystick', nil },
                       { 'headtracker', nil }, { 'trackir', nil } }
local function loadCameraFreeDirect(InputData, dirs)
    local keys, axes = {}, {}
    if type(InputData.loadDeviceProfileFromFile) ~= 'function' then
        logCmd('carga directa: Input.Data no ofrece loadDeviceProfileFromFile')
        return keys, axes
    end
    for _, dir in ipairs(dirs or DIRECT_DIRS) do
        for _, sub in ipairs(DIRECT_TYPES) do
            local folder = dir .. sub[1] .. '/'
            local ok, res, err = pcall(InputData.loadDeviceProfileFromFile, folder .. 'default.lua', sub[2], folder)
            if not ok then
                logCmd(string.format('carga directa %s: error: %s', folder, tostring(res)))
            elseif type(res) ~= 'table' then
                logCmd(string.format('carga directa %s: sin archivo (%s)', folder, tostring(err)))
            else
                local nk, na = 0, 0
                for _, c in ipairs(res.keyCommands or {}) do keys[#keys + 1] = c; nk = nk + 1 end
                for _, c in ipairs(res.axisCommands or {}) do axes[#axes + 1] = c; na = na + 1 end
                logCmd(string.format('carga directa %s: %d comandos de tecla, %d de eje', folder, nk, na))
            end
        end
    end
    return keys, axes
end

-- Comandos de zoom por su nombre simbolico (no depende del idioma de DCS ni de que
-- el perfil este registrado): los codigos salen de Input.getEnvTable().Actions, la
-- misma tabla con la que DCS resuelve los iCommand* de sus archivos de perfil.
--   external     = "Zoom external in/out" (Ctrl der. + Num* / Num/): zoom de las vistas externas
--   cockpit      = "Zoom in/out" (Mayus der. + Num* / Num/)
--   cockpit_slow = "Zoom in/out slow" (Num* / Num/)
local ZOOM_SETS = {
    external     = { 'iCommandViewExternalZoomIn', 'iCommandViewExternalZoomInStop',
                     'iCommandViewExternalZoomOut', 'iCommandViewExternalZoomOutStop' },
    cockpit      = { 'iCommandViewForward', 'iCommandViewForwardStop', 'iCommandViewBack', 'iCommandViewBackStop' },
    cockpit_slow = { 'iCommandViewForwardSlow', 'iCommandViewForwardSlowStop', 'iCommandViewBackSlow', 'iCommandViewBackSlowStop' },
}

local function getActions()
    if not Input or type(Input.getEnvTable) ~= 'function' then return nil, 'Input.getEnvTable no existe' end
    local ok, env = pcall(Input.getEnvTable)
    if not ok then return nil, tostring(env) end
    if type(env) ~= 'table' or type(env.Actions) ~= 'table' then return nil, 'getEnvTable().Actions no es una tabla' end
    return env.Actions
end


---------------------------------------------------------------------------
-- Vistas (F2, Ctrl der.+F2, F11) y cambio de avion por nombre de grupo (Prefijo-N)
-- Los codigos de los comandos de DCS se buscan (1) en los perfiles de teclado de DCS por la tecla (F2, Ctrl der.+F2,
-- F11) y (2) por nombre simbolico en Input.getEnvTable().Actions; views.codes los fuerza a mano. Todo queda en
-- Logs\Camera6DOF_Commands.log. El cambio de avion lo ejecuta Export (bookmarks.lua): pulsa el comando nativo
-- "siguiente avion" hasta que la camara sigue al grupo Prefijo-N que toca.
---------------------------------------------------------------------------
local VW = { codes = nil, keys = { f2 = { 'F2', '' }, object = { 'F2', 'rctrl' }, free = { 'F11', '' } } }
local function vwMods(t)
    local r = {}
    for _, m in ipairs(type(t) == 'table' and t or {}) do r[#r + 1] = (tostring(m):lower():gsub('%s', '')) end   -- 'RCtrl' -> 'rctrl'
    table.sort(r)
    return table.concat(r, '+')
end
local function vwResolve()
    if VW.codes then return VW.codes end
    local codes = {}
    VW.codes = codes
    local vc = cfg.views.codes or {}
    for k, v in pairs(vc) do codes[k] = v end
    logCmd('Camera6DOF v' .. S.VERSION .. ' - vistas y cambio de avion: busqueda de comandos')
    -- F11: "F11 Jump to free camera" (iCommandViewFreeJump) entra en la camara libre DESDE LA VISTA ACTUAL, como la tecla F11 del
    -- usuario. "F11 Airport free camera" (iCommandViewFree, la F11 del perfil por defecto) la lleva a un aeropuerto: se pierde el
    -- objeto de F2 y luego Ctrl der.+F2 no entra (en los logs: 0 de 60 desde F11 con el boton, 12 de 14 entrando con la tecla).
    if not codes.free then
        local A0 = getActions()
        local okJ, j = pcall(function() return A0 and A0.iCommandViewFreeJump end)
        if okJ and tonumber(j) then codes.free = tonumber(j); logCmd('vista free: iCommandViewFreeJump = ' .. codes.free .. ' (F11 desde la vista actual)') end
    end
    -- 1) perfiles de teclado de DCS: la combinacion de teclas dice que comando es
    local okD, InputData = pcall(require, 'Input.Data')
    if okD and type(InputData) == 'table' and not (codes.f2 and codes.object and codes.free) then
        local keys = loadCameraFreeDirect(InputData, { './Config/Input/Aircrafts/Default/', './Config/Input/CameraFree/', './Config/Input/View/' })
        local dumped = 0
        for _, c in ipairs(keys) do
            for _, cb in ipairs(type(c.combos) == 'table' and c.combos or {}) do
                if type(cb) == 'table' then
                    local key, mods = tostring(cb.key or ''):upper(), vwMods(cb.reformers or cb.reqModifiers)   -- DCS: 'reformers'
                    for name, spec in pairs(VW.keys) do
                        if key == spec[1] and mods == spec[2] and not codes[name] and tonumber(c.down) then
                            codes[name] = tonumber(c.down)
                            logCmd(string.format('vista %s: tecla %s%s = "%s" -> comando %s', name, spec[2] ~= '' and (spec[2] .. '+') or '', spec[1], tostring(c.name), tostring(c.down)))
                        end
                    end
                    if (key == 'F2' or key == 'F3' or key == 'F11') and dumped < 60 then
                        dumped = dumped + 1
                        logCmd(string.format('  tecla %s%s -> "%s" down=%s', mods ~= '' and (mods .. '+') or '', key, tostring(c.name), tostring(c.down)))
                    end
                end
            end
        end
    elseif not okD then
        logCmd('vistas: require("Input.Data") fallo: ' .. tostring(InputData))
    end
    -- 2) nombres simbolicos de Actions (avion siguiente / anterior; y las vistas si la busqueda por tecla fallo)
    local A = getActions()
    if A then
        local names = {}
        pcall(function() for k, v in pairs(A) do if type(k) == 'string' and k:find('^iCommandView') and tonumber(v) then names[#names + 1] = k end end end)
        table.sort(names)
        logCmd(string.format('simbolos iCommandView*: %d', #names))
        for i, k in ipairs(names) do if i <= 800 then logCmd(string.format('  %s = %s', k, tostring(A[k]))) end end
        local function pick(pred)
            for _, k in ipairs(names) do local l = k:lower(); if pred(l) then return k end end
        end
        local function isUnit(l) return l:find('aircraft') or l:find('plane') or l:find('unit') or l:find('object') end
        if not codes.aircraft_next then
            local k = pick(function(l) return l:find('next') and isUnit(l) and not l:find('bookmark') and not l:find('camera') end)
                or pick(function(l) return l:find('next') and isUnit(l) and not l:find('bookmark') end)
            if k then codes.aircraft_next = tonumber(A[k]); logCmd('avion siguiente: ' .. k .. ' = ' .. tostring(A[k])) end
        end
        if not codes.aircraft_prev then
            local k = pick(function(l) return (l:find('prev') or l:find('last')) and isUnit(l) and not l:find('bookmark') and not l:find('camera') end)
                or pick(function(l) return (l:find('prev') or l:find('last')) and isUnit(l) and not l:find('bookmark') end)
            if k then codes.aircraft_prev = tonumber(A[k]); logCmd('avion anterior: ' .. k .. ' = ' .. tostring(A[k])) end
        end
    end
    -- vistas por nombre simbolico si la tecla no se encontro (perfiles personalizados)
    if A then
        local function sym(n) local ok, v = pcall(function() return A[n] end); return ok and tonumber(v) or nil end
        if not codes.f2 and sym('iCommandViewAir') then codes.f2 = sym('iCommandViewAir'); logCmd('vista f2: iCommandViewAir = ' .. codes.f2) end
        if not codes.object and sym('iCommandViewObject') then codes.object = sym('iCommandViewObject'); logCmd('vista object: iCommandViewObject = ' .. codes.object) end
        if not codes.free and sym('iCommandViewFree') then codes.free = sym('iCommandViewFree'); logCmd('vista free: iCommandViewFree = ' .. codes.free) end
    end
    logCmd(string.format('vistas resueltas: f2=%s object=%s free=%s aircraft_next=%s aircraft_prev=%s', fmt(codes.f2), fmt(codes.object), fmt(codes.free), fmt(codes.aircraft_next), fmt(codes.aircraft_prev)))
    return codes
end
viewCmd = function(key)
    local c = vwResolve()
    local v = cfg.views
    local src
    if (key == 'next_aircraft' or key == 'prev_aircraft') and curLayer == 'CameraFree' then
        -- camara libre (F11): salta al siguiente / anterior grupo de aviones y lo fija como objetivo del seguimiento
        src = string.format('return Camera6DOF_BM(%q,%q,%q,0,%.3f,0,0,0,0)', key == 'next_aircraft' and 'gonext' or 'goprev', 'free', '', cfg.bookmarks.duration)
        log('camara libre: salto de grupo (' .. key .. ')')
    elseif key == 'next_aircraft' or key == 'prev_aircraft' then
        local nC, pC = c.aircraft_next, c.aircraft_prev
        local after = 0
        if curLayer == 'CameraObject' then
            -- vista de objeto (Ctrl der.+F2): volver a pulsar Ctrl der.+F2 recorre los marcadores del avion actual (no cambia de
            -- avion). Se navega en F2 y al llegar se vuelve a la vista de objeto.
            nC, pC = c.f2, nil
            after = c.object or 0
            if nC then log(string.format('cambio de avion desde la vista de objeto: se navega con F2 (%d) y se vuelve con %s', nC, tostring(c.object))) end
        elseif not nC and not pC then
            -- sin comando propio: se repite F2 (en DCS, volver a pulsar F2 pasa al siguiente objeto); 'anterior' da la vuelta
            -- completa hasta llegar al grupo que toca
            nC = c.f2
            if nC then log(string.format('cambio de avion: sin comando "avion siguiente"; se repite F2 (%d)', nC)) end
        end
        if not nC and not pC then
            noteResult('[cambio de avion: no se encontro el comando de DCS; mira Logs\\Camera6DOF_Commands.log o pon views.codes]')
            return
        end
        if not nC then nC, pC = pC, nil end
        src = string.format('return Camera6DOF_BM(%q,%q,%q,0,0,%d,%.3f,%d,%d,%d)', key == 'next_aircraft' and 'acnext' or 'acprev', 'any', '',
            nC, v.aircraft_gap, pC or 0, v.aircraft_max, after)
    else
        if not c[key] then
            noteResult('[vista ' .. key .. ': no se encontro el comando de DCS; mira Logs\\Camera6DOF_Commands.log o pon views.codes]')
            return
        end
        src = string.format('return Camera6DOF_BM(%q,%q,%q,0,0,%d,0)', 'view', key, '', c[key])
    end
    local ok, res = toExport(src)
    if not ok or (res ~= nil and tostring(res) ~= 'ok') then noteResult('[vistas ' .. tostring(res) .. ']') end
end

local function discoverZoom(tag)
    Z.tried = Z.tried + 1
    if cfg.zoom.mode == 'fov' then
        -- zoom por campo de vision (DCS.setCurrentFOV): no hace falta ningun comando de DCS
        Z.mode, Z.axisAction, Z.axisName, Z.inCmd, Z.outCmd = 'fov', nil, nil, nil, nil
        log(string.format('zoom (%s): modo=fov | FOV %g..%g grados | rate %g/s', tag, cfg.zoom.fov_min, cfg.zoom.fov_max, cfg.zoom.fov_rate))
        return
    end
    Z.mode, Z.axisAction, Z.axisName, Z.inCmd, Z.outCmd = nil, nil, nil, nil, nil
    local zc = cfg.zoom
    local axisAct, axisName, inC, outC = zc.axis_action, zc.axis_action and 'manual' or nil, zc.in_cmd, zc.out_cmd

    if not Z.diagDone then logCmd('Camera6DOF v' .. S.VERSION .. ' - diagnostico de comandos de zoom (' .. tag .. ')') end

    -- 1) Por nombre simbolico (preferente)
    do
        local A, why = getActions()
        if not A then
            logCmd('simbolos iCommand*: no disponibles (' .. tostring(why) .. ')')
        else
            local set = ZOOM_SETS[zc.set] or ZOOM_SETS.external
            local function sym(name)
                local okV, v = pcall(function() return A[name] end)
                return okV and tonumber(v) or nil
            end
            local vals = {}
            for _, name in ipairs(set) do vals[#vals + 1] = string.format('%s=%s', name, fmt(sym(name))) end
            if zc.axis_symbol then vals[#vals + 1] = string.format('%s=%s', zc.axis_symbol, fmt(sym(zc.axis_symbol))) end
            logCmd(string.format('simbolos iCommand* (set "%s"): %s', zc.set, table.concat(vals, ', ')))
            if not inC and sym(set[1]) then inC = { name = set[1], pressed = sym(set[1]), up = sym(set[2]) } end
            if not outC and sym(set[3]) then outC = { name = set[3], pressed = sym(set[3]), up = sym(set[4]) } end
            -- en modo 'axis' sin simbolo se usa el "Zoom View" analogico de DCS
            local axisSym = zc.axis_symbol or (zc.mode == 'axis' and 'iCommandViewZoomAbs' or nil)
            if not axisAct and axisSym and sym(axisSym) then
                axisAct, axisName = sym(axisSym), axisSym
            end
        end
    end

    -- Si los simbolos ya dan lo que pide el modo elegido no hace falta buscar en los perfiles
    -- (lectura de archivos y volcado al log). zoom.dump = true fuerza la busqueda completa.
    local m0 = zc.mode
    local enough = (m0 == 'axis' and axisAct) or ((m0 == 'auto' or m0 == 'keys') and inC and outC)
    local okD, InputData
    if enough and not zc.dump then
        logCmd('simbolos suficientes: no se consultan los perfiles de entrada (zoom.dump = true para el diagnostico completo)')
        okD, InputData = false, 'omitido'
    else
        okD, InputData = pcall(require, 'Input.Data')
    end
    if enough and not zc.dump then
        -- nada mas que hacer
    elseif not okD or type(InputData) ~= 'table' then
        log('zoom: require("Input.Data") fallo: ' .. tostring(InputData))
        logCmd('require("Input.Data") fallo: ' .. tostring(InputData))
    else
        local cands, seenC = {}, {}
        local function addC(n)
            if type(n) ~= 'string' or n == '' or seenC[n] then return end
            seenC[n] = true
            cands[#cands + 1] = n
        end
        local function isCamName(n)
            local l = string.lower(n)
            return string.find(l, 'camera', 1, true) or string.find(l, 'view', 1, true) or string.find(l, 'free', 1, true)
        end

        -- Diagnostico unico: que ofrece el modulo y que perfiles conoce DCS
        if not Z.diagDone then
            local fnames = {}
            for k, v in pairs(InputData) do
                if type(v) == 'function' then fnames[#fnames + 1] = tostring(k) end
            end
            table.sort(fnames)
            logCmd('funciones de Input.Data: ' .. table.concat(fnames, ', '))
            if type(DCS) == 'table' and type(DCS.getInputProfiles) == 'function' then
                local okP, pr = pcall(DCS.getInputProfiles)
                if okP and type(pr) == 'table' then
                    local names = {}
                    for k, v in pairs(pr) do
                        names[#names + 1] = type(v) == 'string' and v or tostring(k)
                    end
                    table.sort(names)
                    logCmd(string.format('DCS.getInputProfiles(): %d entradas', #names))
                    for _, nm in ipairs(names) do
                        if isCamName(nm) then logCmd('    ' .. nm) end
                    end
                else
                    logCmd('DCS.getInputProfiles() fallo: ' .. tostring(pr))
                end
            end
        end

        -- Candidatos: nombre segun DCS, capas de la pila de entrada, y nombres tipicos
        for _, unit in ipairs({ 'CameraFree', 'Camera Free', 'FreeCamera' }) do
            local okN, n = pcall(InputData.getProfileNameByUnitName, unit)
            if okN then addC(n) end
        end
        local okS, stack = pcall(Input.getLayerStack)
        if okS and type(stack) == 'table' then
            for _, nm in pairs(stack) do
                if type(nm) == 'string' and string.find(string.lower(nm), 'camera', 1, true) then addC(nm) end
            end
        end
        for _, nm in ipairs({ 'CameraFree', 'Camera Free', 'FreeCamera', 'Free Camera', 'Camera', 'CameraObject' }) do addC(nm) end
        if type(DCS) == 'table' and type(DCS.getInputProfiles) == 'function' then
            local okP, pr = pcall(DCS.getInputProfiles)
            if okP and type(pr) == 'table' then
                for k, v in pairs(pr) do
                    local nm = type(v) == 'string' and v or tostring(k)
                    if string.find(string.lower(nm), 'camera', 1, true) then addC(nm) end
                end
            end
        end

        local keyCmds, axisCmds, profile
        for _, name in ipairs(cands) do
            local okK, k = pcall(InputData.getProfileKeyCommands, name)
            local okA, a = pcall(InputData.getProfileAxisCommands, name)
            logCmd(string.format('candidato "%s": teclas %s, ejes %s', name,
                okK and (type(k) == 'table' and (#k .. ' comandos') or type(k)) or ('error: ' .. tostring(k)),
                okA and (type(a) == 'table' and (#a .. ' comandos') or type(a)) or ('error: ' .. tostring(a))))
            if not profile and ((okK and type(k) == 'table' and #k > 0) or (okA and type(a) == 'table' and #a > 0)) then
                -- copias: no se debe anadir nada a las tablas que devuelve DCS
                local function copy(src) local c = {}; if type(src) == 'table' then for i, v in ipairs(src) do c[i] = v end end; return c end
                profile, keyCmds, axisCmds = name, copy(okK and k), copy(okA and a)
            end
        end
        Z.diagDone = true
        keyCmds, axisCmds = keyCmds or {}, axisCmds or {}
        local dk, da = loadCameraFreeDirect(InputData)
        for _, c in ipairs(dk) do keyCmds[#keyCmds + 1] = c end
        for _, c in ipairs(da) do axisCmds[#axisCmds + 1] = c end
        if #keyCmds == 0 and #axisCmds == 0 then
            log('zoom (' .. tag .. '): no encuentro comandos de vista (perfiles probados: ' ..
                table.concat(cands, ', ') .. '). Detalle en Camera6DOF_Commands.log')
        else
            if not Z.dumped then
                Z.dumped = true
                logCmd(string.format('%d comandos de tecla y %d de eje (solo se listan los de zoom/vista/camara)', #keyCmds, #axisCmds))
                local seen = {}
                local function interesting(c)
                    local n = cmdName(c)
                    return string.find(n, 'zoom', 1, true) or string.find(n, 'fov', 1, true)
                        or string.find(n, 'camera', 1, true) or string.find(n, 'view', 1, true)
                        or string.find(n, 'extern', 1, true)
                end
                for _, c in ipairs(axisCmds) do
                    local line = string.format('[eje]   %s | accion=%s', tostring(c.name), fmt(c.action))
                    if interesting(c) and not seen[line] then seen[line] = true; logCmd(line) end
                end
                for _, c in ipairs(keyCmds) do
                    local line = string.format('[tecla] %s | down=%s pressed=%s up=%s | valores %s/%s/%s', tostring(c.name),
                        fmt(c.down), fmt(c.pressed), fmt(c.up), fmt(c.value_down), fmt(c.value_pressed), fmt(c.value_up))
                    if interesting(c) and not seen[line] then seen[line] = true; logCmd(line) end
                end
            end
            if not axisAct then
                local list = {}
                for _, c in ipairs(axisCmds) do
                    if string.find(cmdName(c), 'zoom', 1, true) and tonumber(c.action) then list[#list + 1] = c end
                end
                local b = pickBest(list)
                if b then axisAct, axisName = tonumber(b.action), tostring(b.name) end
            end
            if not inC or not outC then
                local ins, outs = {}, {}
                for _, c in ipairs(keyCmds) do
                    local nm = cmdName(c)
                    if string.find(nm, 'zoom', 1, true) and (tonumber(c.down) or tonumber(c.pressed)) then
                        if hasAny(nm, IN_WORDS) then ins[#ins + 1] = c
                        elseif hasAny(nm, OUT_WORDS) then outs[#outs + 1] = c end
                    end
                end
                -- en la camara libre (vista externa) mandan los comandos "external"
                local function preferExternal(list)
                    local ext = {}
                    for _, c in ipairs(list) do
                        if string.find(cmdName(c), 'extern', 1, true) then ext[#ext + 1] = c end
                    end
                    return #ext > 0 and ext or list
                end
                local bi, bo = pickBest(preferExternal(ins)), pickBest(preferExternal(outs))
                if not inC and bi then inC = keyCmdInfo(bi) end
                if not outC and bo then outC = keyCmdInfo(bo) end
            end
        end
    end

    Z.axisAction, Z.axisName, Z.inCmd, Z.outCmd = axisAct, axisName, inC, outC
    local m = zc.mode
    if m == 'auto' then
        if inC and outC then Z.mode = 'keys' elseif axisAct then Z.mode = 'axis' end
    elseif m == 'axis' then
        if axisAct then Z.mode = 'axis' end
    elseif m == 'keys' then
        if inC and outC then Z.mode = 'keys' end
    end
    log(string.format('zoom (%s): modo=%s | eje=%s (%s) | acercar=%s alejar=%s', tag, Z.mode or 'SIN COMANDO',
        axisAct and tostring(axisAct) or '-', axisName or '-',
        inC and (inC.name or 'manual') or '-', outC and (outC.name or 'manual') or '-'))
    if zoomWanted() and not Z.mode then
        log('zoom: AVISO: no hay comando de zoom utilizable. Mira Logs\\Camera6DOF_Commands.log y ' ..
            'pon axis_action o in_cmd/out_cmd en la configuracion.')
    end
end

local function exportCall(code, value)
    local src
    if value ~= nil then
        src = string.format('return Camera6DOF_Cmd(%d,%.4f)', code, value)
    else
        src = string.format('return Camera6DOF_Cmd(%d)', code)
    end
    Z.sends = Z.sends + 1
    local ok, res = toExport(src)
    if not ok or tostring(res) ~= 'ok' then
        Z.fail = Z.fail + 1
        noteResult('zoom: ' .. tostring(ok and ('[' .. tostring(res) .. ']') or res))
        return false
    end
    return true
end

local function keySend(code, value)
    if not code then return end
    exportCall(code, value)
end

-- Suelta cualquier pulsacion/eje de zoom pendiente (al salir de F11 o terminar la mision)
local FZ = { on = false, fov = nil, n = 0, t0 = 0, last = nil, distinct = 0 }
-- Limites de FOV que impone DCS. El motor no baja nunca de 3 grados (S.FOV_MIN) aunque View.lua diga menos; View.lua
-- (ExternalViewAngleMin / ExternalViewAngleMax) puede ademas estrecharlo. El mod los lee de View.lua al empezar cada mision
-- y, ademas, los aprende si ve que DCS recorta lo pedido.
local DZ = { min = S.FOV_MIN, max = nil, src = nil, warned = false }
local function viewLuaLimits()
    local paths = { lfs.writedir() .. 'Config/View/View.lua' }               -- copia completa en Saved Games (manda sobre la de la instalacion)
    local okD, dir = pcall(lfs.currentdir)
    if okD and type(dir) == 'string' then paths[#paths + 1] = dir:gsub('[\\/]$', '') .. '/Config/View/View.lua' end
    for _, p in ipairs(paths) do
        local f = io.open(p, 'rb')
        if f then
            local t = f:read('*a'); f:close()
            local mn = tonumber((t or ''):match('\nExternalViewAngleMin%s*=%s*([%d%.]+)') or (t or ''):match('^ExternalViewAngleMin%s*=%s*([%d%.]+)'))
            local mx = tonumber((t or ''):match('\nExternalViewAngleMax%s*=%s*([%d%.]+)'))
            if mn or mx then return mn, mx, p end
        end
    end
    return nil, nil, nil
end
local function dzRefresh()
    local vmin
    vmin, DZ.max, DZ.src = viewLuaLimits()
    DZ.min = math.max(vmin or S.FOV_MIN, S.FOV_MIN)
    DZ.baseMin, DZ.baseMax = DZ.min, DZ.max          -- los de View.lua: se vuelve a ellos al cambiar de vista
    DZ.warned = false
    if vmin then
        log(string.format('zoom: View.lua de DCS limita el FOV a %g..%s grados (ExternalViewAngleMin/Max, %s)%s%s', vmin, DZ.max and string.format('%g', DZ.max) or '?', DZ.src,
            (vmin < S.FOV_MIN) and string.format('; DCS no baja de %g grados aunque View.lua diga menos', S.FOV_MIN) or '',
            (DZ.min > cfg.zoom.fov_min + 1e-6) and string.format('; el fov_min del mod (%g) no se alcanzara: baja ExternalViewAngleMin (minimo %g) en el configurador, pestana View.lua, y reinicia DCS', cfg.zoom.fov_min, S.FOV_MIN) or ''))
    end
end
-- Cambio de vista: al cambiar de vista DCS pone el FOV de la vista nueva y durante un momento no acepta otro, asi que un zoom
-- que cruza el cambio parece "atascado". Se termina el movimiento (el siguiente parte del FOV de la vista nueva), se olvidan
-- los limites aprendidos (vuelven los de View.lua) y durante 1.5 s no se aprende ninguno.
local zoomViewT = -1e9
-- FOV de las ultimas fracciones de segundo (para saber el de la vista anterior al cambiar de vista: DCS pone el de la nueva al
-- instante) y el de la ultima F11, al que se vuelve con la camara.
local VF = { hist = {}, before = nil, t = -1e9, freeFov = nil }
local function vfSample(now)
    local ok, f = pcall(DCS.getCurrentFOV)
    f = ok and tonumber(f) or nil
    if not f or f <= 0 then return end
    local h = VF.hist
    h[#h + 1] = { t = now, f = f }
    if #h > 40 then table.remove(h, 1) end
end
local function vfBefore(now)
    -- el FOV de hace 0.1 s (el aviso del cambio de vista llega hasta 0.05 s despues del salto de DCS)
    local best
    for i = #VF.hist, 1, -1 do if VF.hist[i].t <= now - 0.1 then best = VF.hist[i].f; break end end
    return best or (VF.hist[1] and VF.hist[1].f)
end
local function zoomViewChanged(now, oldLayer)
    zoomViewT = now
    VF.before, VF.t = vfBefore(now), now
    if oldLayer == 'CameraFree' and VF.before then VF.freeFov = VF.before end
    if FZ.on then
        FZ.on = false
        log('zoom fov: movimiento cortado por el cambio de vista; sigue desde el FOV de la vista nueva')
    end
    FZ.last, FZ.prevReal, FZ.stuck = nil, nil, 0
    if DZ.baseMin ~= nil or DZ.baseMax ~= nil then DZ.min, DZ.max = DZ.baseMin, DZ.baseMax end
end
-- limites efectivos del zoom: los del mod, recortados por los de DCS
local function fovLimits()
    local lo, hi = cfg.zoom.fov_min, cfg.zoom.fov_max
    if DZ.min and DZ.min > lo then lo = DZ.min end
    if DZ.max and DZ.max < hi then hi = DZ.max end
    if hi < lo then hi = lo end
    return lo, hi
end
local function zoomRelease()
    if Z.mode == 'axis' and cfg.zoom.axis_mode == 'rate' then
        -- modo velocidad: el nivel de zoom se queda donde esta (no se manda 0)
    elseif Z.mode == 'axis' and Z.lastSent ~= 0 then
        exportCall(Z.axisAction, 0)
    elseif Z.mode == 'keys' and Z.dir ~= 0 then
        local c = Z.dir > 0 and Z.inCmd or Z.outCmd
        if c then keySend(c.up, c.vup) end
    end
    Z.cur, Z.lastSent, Z.dir, Z.req = 0, 0, 0, 0
    FZ.on = false
end

-- Zoom por campo de vision. La deflexion del eje (tras el suavizado) cambia
-- ln(FOV) a razon de zoom.fov_rate por segundo: sensacion uniforme a cualquier FOV. El FOV se
-- lee de DCS al empezar cada movimiento (asi respeta cambios hechos por DCS o por marcadores).
local function fovZoomStep(dt, now)
    local zc = cfg.zoom
    if Z.cur == 0 then
        if FZ.on then
            FZ.on = false
            local okR, real = pcall(DCS.getCurrentFOV)
            real = okR and tonumber(real) or nil
            log(string.format('zoom fov: fin del movimiento: %d ajustes en %.2f s (%.1f/s), %d valores distintos, FOV final %.2f (pedido %.2f)',
                FZ.n, now - FZ.t0, FZ.n / math.max(now - FZ.t0, 1e-3), FZ.distinct, real or -1, FZ.fov or -1))
        end
        return
    end
    if not FZ.on then
        local ok, v = pcall(DCS.getCurrentFOV)
        v = ok and tonumber(v) or nil
        if not v or v <= 0 then noteResult('zoom fov: getCurrentFOV no devuelve un valor') return end
        FZ.on, FZ.fov, FZ.n, FZ.t0, FZ.last, FZ.distinct, FZ.prevReal, FZ.stuck = true, v, 0, now, nil, 0, nil, 0
        fovT = nil                              -- cancela una transicion de marcador en curso
        log(string.format('zoom fov: inicio desde FOV %.2f', v))
    end
    if dt <= 0 then return end
    -- lo que DCS aplico de verdad la ultima vez: si recorto lo pedido, ese es su limite (se aprende y se avisa una vez)
    if FZ.last then
        local okR, real = pcall(DCS.getCurrentFOV)
        real = okR and tonumber(real) or nil
        -- solo cuenta si DCS se queda quieto varios pasos seguidos mientras se le pide menos (por si aplica el FOV con un fotograma de retraso)
        local stuckIn = real and real > FZ.last * 1.01 + 0.005 and Z.cur > 0 and FZ.prevReal and real >= FZ.prevReal - 1e-4
        local stuckOut = real and real < FZ.last * 0.99 - 0.005 and Z.cur < 0 and FZ.prevReal and real <= FZ.prevReal + 1e-4
        FZ.stuck = (stuckIn or stuckOut) and (FZ.stuck or 0) + 1 or 0
        FZ.prevReal = real
        if real and real > 0 and FZ.stuck >= 3 and now - zoomViewT > 1.5 then
            if stuckIn then
                if not DZ.min or real > DZ.min + 1e-3 then DZ.min = real end
                if not DZ.warned then
                    DZ.warned = true
                    if real <= S.FOV_MIN + 0.05 then
                        log(string.format('zoom: DCS no deja bajar el FOV de %.2f grados (pedido %.2f): es el minimo del motor de DCS', real, FZ.last))
                    else
                        log(string.format('zoom: DCS no deja bajar el FOV de %.2f grados (pedido %.2f). Es ExternalViewAngleMin de View.lua: bajalo (minimo %g) en el configurador, pestana View.lua, y reinicia DCS', real, FZ.last, S.FOV_MIN))
                        overlay(string.format('Camera6DOF: DCS limita el zoom a %.2f grados (View.lua: ExternalViewAngleMin)', real), 4, true)
                    end
                end
                FZ.fov = real
            else
                if not DZ.max or real < DZ.max - 1e-3 then DZ.max = real end
                FZ.fov = real
            end
        end
    end
    local f = FZ.fov * math.exp(-Z.cur * zc.fov_rate * dt)      -- eje positivo = acercar (FOV menor)
    local lo, hi = fovLimits()                                   -- sin "recorrido en vacio" por debajo del limite de DCS
    if f < lo then f = lo elseif f > hi then f = hi end
    if f ~= FZ.fov then
        FZ.fov = f
        fovSet(f)
        FZ.n = FZ.n + 1
        if FZ.last == nil or math.abs(f - FZ.last) > 1e-9 then FZ.distinct = FZ.distinct + 1 end
        FZ.last = f
    end
end

local function zoomApply(now, active)
    if not Z.mode or not zoomWanted() then return end
    local t = (active and zoomWanted()) and targets.zoom or 0
    local dt = Z.lastT and math.min(now - Z.lastT, 0.1) or 0
    Z.lastT = now
    if dt > 0 then
        local a = 1
        if cfg.smoothing > 0 then a = 1 - math.exp(-dt / cfg.smoothing) end
        Z.cur = Z.cur + (t - Z.cur) * a
        if t == 0 and math.abs(Z.cur) < 0.0005 then Z.cur = 0 end
    end
    if Z.mode == 'fov' then return fovZoomStep(dt, now) end
    local interval = 1 / cfg.send_hz
    if Z.mode == 'axis' and cfg.zoom.axis_mode == 'rate' then
        -- modo velocidad: la deflexion del eje mueve el nivel de zoom (-1..1) a razon de
        -- zoom.rate por segundo; al soltar el eje el zoom se queda donde esta.
        if dt > 0 and Z.cur ~= 0 then
            Z.pos = Z.pos + Z.cur * cfg.zoom.rate * dt
            if Z.pos > 1 then Z.pos = 1 elseif Z.pos < -1 then Z.pos = -1 end
        end
        if Z.pos ~= Z.lastSent and now - Z.lastSendT >= interval then
            if exportCall(Z.axisAction, Z.pos) then
                Z.lastSent, Z.lastSendT = Z.pos, now
            end
        end
    elseif Z.mode == 'axis' then
        -- modo absoluto: la posicion del eje es el nivel de zoom. Se reenvia mientras
        -- haya deflexion (por si DCS consume el valor en cada fotograma) y se envia el
        -- 0 final de inmediato
        local dirty = (Z.cur ~= Z.lastSent) or (Z.cur ~= 0)
        if dirty and (Z.cur == 0 or now - Z.lastSendT >= interval) then
            if exportCall(Z.axisAction, Z.cur) then
                Z.lastSent, Z.lastSendT = Z.cur, now
            end
        end
    else
        local th = cfg.zoom.threshold
        local req = 0
        if Z.cur > th then req = 1 elseif Z.cur < -th then req = -1 end
        if Z.req ~= 0 and req == 0 and math.abs(Z.cur) > th * 0.5 and (Z.cur > 0) == (Z.req > 0) then
            req = Z.req                               -- histeresis: no soltar al rozar el umbral
        end
        Z.req = req
        local want = req
        if req == 0 then Z.cycleEnd, Z.carry = 0, 0 end
        local mag = math.abs(Z.cur)
        if want ~= 0 and cfg.zoom.proportional and mag < 0.95 then
            -- zoom proporcional por modulacion de ancho de pulso: la tecla se mantiene pulsada
            -- una fraccion de cada 'period' igual a la deflexion del eje. El tiempo que sobra
            -- o falta por la granularidad de los fotogramas se arrastra al ciclo siguiente
            -- (asi la media es exacta aunque el periodo no sea multiplo de la duracion del fotograma)
            local period = cfg.zoom.period
            if now >= Z.cycleEnd - 1e-6 then
                if Z.cycleEnd > 0 then
                    Z.carry = math.max(-period, math.min(period, Z.wanted - Z.onAcc))
                end
                -- los ciclos se encadenan sobre el reloj ideal (no sobre el fotograma en que se detecta
                -- el cambio) para que su duracion media sea exactamente 'period'
                local startT = (Z.cycleEnd > 0 and now - Z.cycleEnd < period) and Z.cycleEnd or now
                Z.cycleStart, Z.cycleEnd, Z.onAcc = startT, startT + period, 0
                Z.wanted = mag * period + Z.carry
            end
            if now - Z.cycleStart >= math.max(0, math.min(period, Z.wanted)) - 1e-9 then want = 0 end
            if want ~= 0 then Z.onAcc = Z.onAcc + dt end
        end
        if req ~= 0 and dt > 0 then
            local b = Z.st[math.min(4, math.floor(mag * 4) + 1)]
            b.t = b.t + dt
            if want ~= 0 then b.on = b.on + dt end
        end
        if want ~= Z.dir then
            if Z.dir ~= 0 then
                local c = Z.dir > 0 and Z.inCmd or Z.outCmd
                if c then keySend(c.up, c.vup) end
            end
            if want ~= 0 then
                local c = want > 0 and Z.inCmd or Z.outCmd
                if c then
                    if c.down then keySend(c.down, c.vdown) else keySend(c.pressed, c.vpressed) end
                end
                Z.lastSendT = now
            end
            Z.dir = want
        elseif want ~= 0 and now - Z.lastSendT >= interval then
            local c = want > 0 and Z.inCmd or Z.outCmd
            if c and c.pressed then keySend(c.pressed, c.vpressed) end
            Z.lastSendT = now
        end
    end
end

-- Zoom automatico: Export publica por el canal ('az') 'contador objetivo distancia' (10 veces/s) mientras sigue un objetivo;
-- aqui se convierte en FOV: tan(fov/2) = tan(fov0/2) * (d0/d)^k, con k = strength/100 (referencia fov0, d0 al empezar).
local AZ = { readT = -1e9, seq = nil, seqT = -1e9, seed = nil, d = nil, need = nil, base = nil, fov = nil, want = nil, lastT = nil, lastSet = nil }
local function azReset() AZ.base, AZ.fov, AZ.want, AZ.lastSet, AZ.lastT = nil, nil, nil, nil, nil end
local function azTick(now)
    if azFlag ~= 1 then if AZ.base then azReset() end AZ.mode = nil return end
    local mode = (azDist and 'd' or '') .. (azFit and 'f' or '')
    if mode ~= AZ.mode then AZ.mode = mode; azReset() end           -- se enciende / apaga una parte: nueva referencia
    if now - AZ.readT >= 0.1 then
        AZ.readT = now
        local t = LK.last.az                       -- lo publica Export por el canal ('az')
        if t then
            local q, seed, dist, need = tostring(t or ''):match('^(%S+)%s+(%S+)%s+(%S+)%s*(%S*)')
            dist = tonumber(dist)
            need = tonumber(need)
            AZ.need = (need and need > 0) and need or nil
            if q and q ~= AZ.seq then                   -- solo cuenta si el contador cambia (un archivo viejo no vale)
                if AZ.seq ~= nil then AZ.seqT = now end
                AZ.seq = q
            end
            if dist and dist > 0.5 then
                if AZ.seed and seed ~= AZ.seed then AZ.base = nil end   -- otro objetivo: nueva referencia
                AZ.seed, AZ.d = seed, dist
            end
        end
    end
    if now - AZ.seqT > 0.6 or not AZ.d then return end            -- sin datos recientes de Export
    local okC, cur = pcall(DCS.getCurrentFOV)
    cur = okC and tonumber(cur)
    if not cur then return end
    -- zoom a mano, transicion de marcador o cambio externo del FOV: se toma nueva referencia al terminar
    if targets.zoom ~= 0 or FZ.on or fovT or (AZ.lastSet and math.abs(cur - AZ.lastSet) > math.min(0.5, math.max(0.01, AZ.lastSet * 0.05))) then azReset(); return end
    if not AZ.base then AZ.base = { fov = cur, d = AZ.d }; AZ.fov = cur; AZ.lastT = now; return end
    local k = cfg.autozoom.strength / 100
    local t0 = math.tan(math.rad(AZ.base.fov) / 2) * (AZ.base.d / AZ.d) ^ k
    local want = math.deg(2 * math.atan(t0))
    if not azDist then want = AZ.base.fov end                             -- solo encuadre de grupo: sin zoom por distancia
    local opening = false
    if azFit and AZ.need and AZ.need > want then want, opening = AZ.need, true end   -- todo el grupo en camara
    local lo, hi = fovLimits()
    if want < lo then want = lo elseif want > hi then want = hi end
    local dt = AZ.lastT and math.min(now - AZ.lastT, 0.2) or 0
    AZ.lastT = now
    local sm = cfg.autozoom.smoothing
    if opening and want > AZ.fov then sm = math.min(sm, 0.4) end           -- abrir rapido (que nadie se salga) y cerrar despacio
    local a = sm > 0 and (1 - math.exp(-dt / sm)) or 1
    AZ.fov = AZ.fov + (want - AZ.fov) * a
    if math.abs(AZ.fov - cur) > math.min(0.005, cur * 0.002) then fovSet(AZ.fov); AZ.lastSet = AZ.fov end   -- relativo: tambien con FOV muy cerrado
end

---------------------------------------------------------------------------
-- Control remoto (plugin de Touch Portal u otro programa del mismo PC). Solo escucha en 127.0.0.1.
-- Ordenes por UDP a 127.0.0.1:cfg.remote.port, una por datagrama:
--   C6R1 <ms> <funcion> <op>
--   ms  = hora de envio en milisegundos desde 1970 (UTC). Las ordenes con mas de 5 s de diferencia se descartan
--         (asi no se ejecutan ordenes que llegaron mientras DCS estaba en el menu).
--   funcion = boost_move, boost_turn, level, track, sticky, autozoom, group_fit, shake, move_up, move_down, turn_up, turn_down,
--         bm_save, bm_next, bm_prev, bm_delete, view_f2, view_object, view_free, aircraft_next, aircraft_prev,
--         bm_goto (con un numero en lugar de op: 'C6R1 <ms> bm_goto 3' = ir al marcador 3 de la camara libre),
--         instance_switch, speed_reset (velocidades base al valor del archivo) o ping (pide el estado ya).
--   op  = tap (pulsar y soltar; en las funciones de interruptor = alternar), toggle, on, off,
--         down / up (mantener pulsado y soltar). Mientras se mantiene, el remitente repite 'down' (cada 0.5 s);
--         si pasan 1.5 s sin repeticion la funcion se suelta sola (por si el programa se cierra con el boton pulsado).
-- Estado a 127.0.0.1:cfg.remote.notify_port, state_hz veces por segundo y en cuanto algo cambia:
--   C6S1 <puerto de ordenes> inst=<carpeta Saved Games> mission=0/1 view=free|object|external|other|none track=0/1 sticky=0/1
--        level=0/1 boost_move=0/1 boost_turn=0/1 autozoom=0/1 group_fit=0/1 shake=0/1 speed_move=<m/s> speed_turn=<grados/s> ver=<version>
--        bm=<i>/<n> bm_name=<texto> grp=<i>/<n> grp_name=<texto> msg=<ultimo aviso en pantalla>
--        tgt=<grupo seguido> tgt_type=<tipo> tgt_n=<aviones> tgt_dist=<m> tgt_alt=<m sobre el mar> tgt_agl=<m sobre el suelo> tgt_spd=<m/s>
--        (sin seguimiento: tgt vacio y -1)
--        vmode=free|ext|none veh=<grupo en vista> veh_unit=<unidad> veh_type=<tipo> veh_n=<aviones del grupo>
--        nxt=<grupo siguiente> nxt_n=<aviones> prv=<grupo anterior> prv_n=<aviones>   (nombres del editor de misiones)
--        bmv_n=<marcadores> bmv_cur=<actual, 0 = ninguno> bmv_ni=<siguiente> bmv_next=<nombre> bmv_pi=<anterior> bmv_prev=<nombre>
--        (los textos van codificados: todo lo que no sea letra, numero o - . _ ~ se escribe %XX; i = 0 = ninguno)
---------------------------------------------------------------------------
local REMOTE_FEAT = { boost_move = 'boostMove', boost_turn = 'boostTurn', level = 'level', track = 'track', sticky = 'sticky',
    autozoom = 'autozoom', group_fit = 'groupFit', shake = 'shake', move_up = 'moveUp', move_down = 'moveDown', turn_up = 'turnUp', turn_down = 'turnDown',
    bm_save = 'bmSave', bm_next = 'bmNext', bm_prev = 'bmPrev', bm_delete = 'bmDelete',
    view_f2 = 'vw_f2', view_object = 'vw_object', view_free = 'vw_free',
    aircraft_next = 'vw_next_aircraft', aircraft_prev = 'vw_prev_aircraft', instance_switch = 'instSwitch' }
local LATCH = { boostMove = true, boostTurn = true, level = true, track = true, autozoom = true, groupFit = true, shake = true, sticky = true }   -- funciones con estado on/off
local RM = { sock = nil, tx = nil, port = nil, failAt = -1e9, warned = false, lastState = nil, stateT = -1e9, mission = false, bad = 0,
    inst = ((lfs.writedir():gsub('[\\/]+$', '')):match('([^\\/]+)$') or 'DCS'):gsub('%s', '_') }

local function remoteClose()
    if RM.sock then pcall(function() RM.sock:close() end) end
    if RM.tx then pcall(function() RM.tx:close() end) end
    RM.sock, RM.tx, RM.port = nil, nil, nil
end
local function remoteOpen(now)
    if not cfg.remote.enabled then
        if RM.sock then remoteClose(); log('control remoto: desactivado (remote.enabled = false o puerto repetido)') end
        return false
    end
    if RM.sock and RM.port == cfg.remote.port then return true end
    if now - RM.failAt < 10 then return false end
    remoteClose()
    local ok, socket = pcall(require, 'socket')
    local ok2, s = false, nil
    if ok and type(socket) == 'table' then ok2, s = pcall(socket.udp) end
    if not ok2 or not s then
        RM.failAt = now
        log('control remoto: no se pudo crear el socket UDP: ' .. tostring(ok and s or socket))
        return false
    end
    local okb, eb = s:setsockname('127.0.0.1', cfg.remote.port)
    if not okb then
        pcall(function() s:close() end)
        RM.failAt = now
        if not RM.warned then
            RM.warned = true
            log(string.format('control remoto: no se pudo abrir 127.0.0.1:%d (%s). Otra instancia de DCS puede estar usando ese puerto: ' ..
                'pon un udp_port distinto en cada una (o remote.port). Se reintenta cada 10 s', cfg.remote.port, tostring(eb)))
        end
        return false
    end
    s:settimeout(0)
    -- el estado sale por otro socket: en Windows, enviar a un puerto sin nadie escuchando (plugin cerrado) hace que el
    -- siguiente receivefrom del mismo socket falle con "connection reset" y retrasaria las ordenes
    local okT, tx = pcall(socket.udp)
    RM.sock, RM.tx, RM.port, RM.warned, RM.lastState = s, okT and tx or nil, cfg.remote.port, false, nil
    log(string.format('control remoto: escuchando ordenes en 127.0.0.1:%d; estado a 127.0.0.1:%d (instancia %s)',
        RM.port, cfg.remote.notify_port, RM.inst))
    return true
end
-- descarta las ordenes acumuladas mientras no se leia el puerto (menu de DCS, carga de mision)
local function remoteDrain()
    if not RM.sock then return end
    for _ = 1, 500 do
        local ok, d = pcall(RM.sock.receivefrom, RM.sock)
        if not ok or not d then break end
    end
end

local function latched(f)
    if not f then return false end
    if f.toggle then return f.on end
    return f.held
end

local function remoteCmd(data, now)
    do  -- 'bm_goto N': ir directamente al marcador N
        local msG, nG = data:match('^C6R1%s+(%d+)%s+bm_goto%s+(%d+)')
        if msG then
            local ageG = os.time() - tonumber(msG) / 1000
            if ageG > 5 or ageG < -5 then
                if RM.bad < 5 then RM.bad = RM.bad + 1; log(string.format('control remoto: orden bm_goto %s descartada (enviada hace %.1f s)', nG, ageG)) end
                return
            end
            RM.lastState = nil
            bookmarkGoto(nG)
            return
        end
    end
    local ms, name, op = data:match('^C6R1%s+(%d+)%s+([%w_]+)%s+(%a+)')
    if not ms then
        if RM.bad < 5 then RM.bad = RM.bad + 1; log('control remoto: mensaje no valido: ' .. data:sub(1, 80)) end
        return
    end
    local age = os.time() - tonumber(ms) / 1000
    if age > 5 or age < -5 then
        if RM.bad < 5 then RM.bad = RM.bad + 1; log(string.format('control remoto: orden %s %s descartada (enviada hace %.1f s)', name, op, age)) end
        return
    end
    RM.lastState = nil                                  -- tras cualquier orden se manda el estado en el siguiente ciclo
    if name == 'ping' then return end
    if name == 'speed_reset' then
        ADJ.move, ADJ.turn = 1, 1
        log('boton remoto: velocidades base restablecidas')
        overlay(string.format('Velocidades: %.1f m/s, %.1f grados/s', cfg.speed.move, cfg.speed.turn), 1.5, true)
        return
    end
    local f = FEATS[REMOTE_FEAT[name] or '']
    if not f then
        if RM.bad < 5 then RM.bad = RM.bad + 1; log('control remoto: funcion desconocida o no disponible: ' .. name) end
        return
    end
    local who = 'remoto'
    if op == 'down' then
        if not f.rHeld then featPress(f, true, who) end   -- las repeticiones de 'down' solo renuevan el plazo
        f.rHeld, f.rT = true, now
        return
    elseif op == 'up' then
        if f.rHeld then f.rHeld = false; featPress(f, false, who) end
        return
    end
    if op == 'tap' then op = LATCH[f.name] and 'toggle' or 'pulse' end
    if not LATCH[f.name] then
        if op ~= 'off' then featPress(f, true, who); featPress(f, false, who) end   -- funciones de un solo pulso
        return
    end
    if op ~= 'toggle' and op ~= 'on' and op ~= 'off' then
        if RM.bad < 5 then RM.bad = RM.bad + 1; log('control remoto: operacion desconocida: ' .. op) end
        return
    end
    local cur = latched(f)
    local want = (op == 'on') or (op == 'toggle' and not cur)
    f.rHeld = false
    if want ~= cur then
        if f.toggle then f.on = want else f.held = want end
        log(string.format('boton %s: %s -> %s', who, FEAT_LABEL[f.name], want and 'ACTIVADO' or 'desactivado'))
    end
end

local function remoteView()
    if curLayer == 'CameraFree' then return 'free' end
    if curLayer == 'CameraObject' then return 'object' end
    if freecam then return 'other' end
    if cfg.external_views and extActive then return 'external' end
    return 'none'
end
-- datos que Export publica por el canal dos veces por segundo; si dejan de llegar (mas de 3 s), se dan por vacios
local function linkLine(kind, now) if RM.mission and LK.last[kind] and now - (LK.lastT[kind] or -1e9) < 3 then return LK.last[kind] end return nil end
-- objetivo del seguimiento ('tgt'): se lee como mucho cada 0.5 s
local TGT = { t = -1e9, s = '' }
local function tgtRead(now, enc)
    if now - TGT.t < 0.5 then return TGT.s end
    TGT.t = now
    local line = linkLine('tgt', now)
    local g, ty, n, d, alt, agl, spd = (line or ''):match('^([^\t]*)\t([^\t]*)\t(%d+)\t([%-%d%.]+)\t([%-%d%.]+)\t([%-%d%.]+)\t([%-%d%.]+)')
    if g then
        TGT.s = string.format(' tgt=%s tgt_type=%s tgt_n=%s tgt_dist=%s tgt_alt=%s tgt_agl=%s tgt_spd=%s', enc(g), enc(ty), n, d, alt, agl, spd)
    else
        TGT.s = ' tgt= tgt_type= tgt_n=0 tgt_dist=-1 tgt_alt=-1 tgt_agl=-1 tgt_spd=-1'
    end
    return TGT.s
end
-- aeronave / grupo en vista y siguiente / anterior ('view'): se lee como mucho cada 0.5 s
local VINFO = { t = -1e9, s = '' }
local function viewRead(now, enc)
    if now - VINFO.t < 0.5 then return VINFO.s end
    VINFO.t = now
    local line = linkLine('view', now)
    local m, g, u, ty, n, nx, nxn, pv, pvn, rest = (line or ''):match('^(%a+)\t([^\t]*)\t([^\t]*)\t([^\t]*)\t(%d+)\t([^\t]*)\t(%d+)\t([^\t]*)\t(%d+)(.*)$')
    if m then
        -- marcadores: total, actual, siguiente (indice y nombre) y anterior (indice y nombre)
        local bn, bc, bni, bnx, bpi, bpv = (rest or ''):match('^\t(%d+)\t(%d+)\t(%d+)\t([^\t]*)\t(%d+)\t([^\t\r\n]*)')
        VINFO.s = string.format(' vmode=%s veh=%s veh_unit=%s veh_type=%s veh_n=%s nxt=%s nxt_n=%s prv=%s prv_n=%s bmv_n=%s bmv_cur=%s bmv_ni=%s bmv_next=%s bmv_pi=%s bmv_prev=%s',
            m, enc(g), enc(u), enc(ty), n, enc(nx), nxn, enc(pv), pvn, bn or 0, bc or 0, bni or 0, enc(bnx or ''), bpi or 0, enc(bpv or ''))
    else
        VINFO.s = ' vmode=none veh= veh_unit= veh_type= veh_n=0 nxt= nxt_n=0 prv= prv_n=0 bmv_n=0 bmv_cur=0 bmv_ni=0 bmv_next= bmv_pi=0 bmv_prev='
    end
    return VINFO.s
end
local function remoteState(now, force)
    if not RM.tx then return end
    local function b(name) return latched(FEATS[name]) and 1 or 0 end
    local function enc(s) return (tostring(s or ''):sub(1, 120):gsub('[^%w%-%._~]', function(c) return string.format('%%%02X', c:byte()) end)) end
    local st = string.format('inst=%s mission=%d view=%s track=%d sticky=%d level=%d boost_move=%d boost_turn=%d autozoom=%d group_fit=%d shake=%d speed_move=%.1f speed_turn=%.1f ver=%s' ..
        ' bm=%d/%d bm_name=%s grp=%d/%d grp_name=%s msg=%s',
        RM.inst, RM.mission and 1 or 0, remoteView(), b('track'), b('sticky'), b('level'), b('boostMove'), b('boostTurn'),
        cfg.autozoom.auto and 1 or b('autozoom'), cfg.group_fit.auto and 1 or b('groupFit'), b('shake'), cfg.speed.move * ADJ.move, cfg.speed.turn * ADJ.turn, S.VERSION,
        NOTE.bm_i, NOTE.bm_n, enc(NOTE.bm_name), NOTE.grp_i, NOTE.grp_n, enc(NOTE.grp_name), enc(NOTE.msg)) .. tgtRead(now, enc) .. viewRead(now, enc)
    if not force and st == RM.lastState and now - RM.stateT < 1 / cfg.remote.state_hz then return end
    RM.lastState, RM.stateT = st, now
    pcall(function() return RM.tx:sendto('C6S1 ' .. RM.port .. ' ' .. st, '127.0.0.1', cfg.remote.notify_port) end)
end

local function remoteTick(now)
    if not remoteOpen(now) then return end
    for _ = 1, 32 do
        local ok, data, err = pcall(RM.sock.receivefrom, RM.sock)
        if not ok or (not data and err == 'timeout') then break end
        if data then remoteCmd(data, now) end
    end
    for _, f in pairs(FEATS) do                          -- 'down' sin repeticion: se suelta
        if f.rHeld and now - f.rT > 1.5 then
            f.rHeld = false
            featPress(f, false, 'remoto (sin repeticion de down: se suelta)')
        end
    end
    remoteState(now)
end

local function overlayText()
    local zoomTxt = ''
    if zoomWanted() then
        zoomTxt = string.format('  zoom %+.2f (%s)', targets.zoom, Z.mode or 'SIN COMANDO')
    end
    local ins = {}
    for _, name in ipairs(ORDER) do
        if cfg.axes[name] then ins[#ins + 1] = string.format('%s %+.2f', name, rawUsed[name] or 0) end
    end
    local feats = ''
    if next(FEATS) then
        feats = string.format('\nvel x%.1f giro x%.1f%s', BOOST.move * ADJ.move, BOOST.turn * ADJ.turn, (levelCode ~= 0 and ' | NIVELADO' or '') .. (trackFlag == 1 and (stickyFlag == 1 and ' | SEGUIMIENTO FIJO' or ' | SEGUIMIENTO') or '') .. (azDist and ' | ZOOM AUTO' or '') .. (azFit and ' | ENCUADRE' or '') .. (shakeFlag == 1 and ' | EN MANO' or ''))
    end
    return string.format(
        'Camera6DOF [camara libre ACTIVA]\nfwd %+.2f  right %+.2f  up %+.2f | tilt %+.2f  roll %+.2f  pan %+.2f%s\nentrada %s | env %d err %d zoomerr %d | %s%s',
        targets.forward, targets.right, targets.up, targets.tilt, targets.roll, targets.pan, zoomTxt,
        table.concat(ins, '  '), sentCount, sendFail, Z.fail, linkLabel(DCS.getRealTime()), feats)
end

-- Mensajes de Export por el canal
local function linkTick(now)
    if not linkOpen(now) then return end
    LINK:poll(function(kind, data)
        LK.heard = now
        if kind == 'hello' then
            local sess, ver = data:match('^(%S+)%s*(%S*)')
            if sess ~= LK.exportSess then
                LK.exportSess = sess
                log(string.format('canal: Export conectado (v%s)%s', tostring(ver ~= '' and ver or '?'),
                    (ver ~= '' and ver ~= S.VERSION) and ('  AVISO: el hook es v' .. S.VERSION .. '; copia la carpeta Scripts entera') or ''))
                lastCode = nil                                 -- Export nuevo (ya ha leido la configuracion): se le manda el estado completo
            end
        elseif kind == 'alive' then
            if LK.exportSess == nil then LK.exportSess = data; log('canal: Export conectado') end
        elseif kind == 'res' then
            local _, txt = data:match('^(%d+)\t(.*)$')
            noteResult('[' .. tostring(txt or data) .. ']')
        elseif kind == 'vt' then
            -- transicion entre vistas: el FOV va del de la vista anterior al de la nueva (o al de la F11 de antes) en el mismo tiempo
            local dur, ret, bf = data:match('^(%S+)%s+(%d)%s*(%S*)')
            dur, bf = tonumber(dur) or 0, tonumber(bf)
            local from = (now - VF.t < 2) and VF.before or nil
            local okC, cur = pcall(DCS.getCurrentFOV)
            -- destino: el FOV del marcador (ir a marcador N), el de la F11 de antes (vuelta) o el que pone DCS en la vista nueva
            local to = (bf and bf > 1 and bf) or (ret == '1' and VF.freeFov) or (okC and tonumber(cur)) or nil
            if from and to and dur > 0 and math.abs(to - from) > 0.3 then
                fovSet(from)
                fovT = { from = from, to = to, t0 = now, dur = dur }
                log(string.format('transicion de vista: FOV %.1f -> %.1f grados en %.1f s%s', from, to, dur, ret == '1' and ' (el de la F11 de antes)' or ''))
            elseif ret == '1' and to and okC and tonumber(cur) and math.abs(to - tonumber(cur)) > 0.3 then
                fovT = { from = tonumber(cur), to = to, t0 = now, dur = dur }
            end
        elseif kind == 'bm' then bmApply(data, now)
        elseif kind == 'req' then reqApply(data)
        elseif kind == 'ext' or kind == 'tgt' or kind == 'view' or kind == 'az' then
            LK.last[kind], LK.lastT[kind] = data, now
        end
    end)
    -- Aviso solo si en esta mision Export no ha dicho nada en 10 s: si ya ha hablado, un silencio es DCS en pausa (briefing,
    -- menu de opciones), no un fallo.
    local simT = LK.simT or -1e9
    if LK.heard >= simT - 60 then          -- Export avisa al cargarse, unos segundos antes de onSimulationStart
        if LK.warned then LK.warned = false; log('canal: Export responde') end
    elseif simOn and not LK.warned and now - math.max(LK.since, simT) > 10 then
        LK.warned = true
        log(string.format('AVISO canal: Export no responde en 127.0.0.1:%d (sin mensajes en 10 s desde el inicio de la mision). ?Falta ' ..
            'la linea de Camera6DOF en Scripts\\Export.lua, u otra instancia usa el mismo udp_port?', cfg.udp_port))
        overlay('Camera6DOF: sin conexion con Export (mira Logs\\Camera6DOF_Hook.log)', 6)
    end
end

-- cockpit_release: en la cabina (F1) se borra la capa de entrada del mod para que DCS reciba sus ejes y botones; al salir
-- de la cabina se vuelve a crear. Cabina = mision en marcha, sin camara libre ni vista de objeto y sin vista externa.
local CK = { released = false, since = nil }
local function cockpitTick(now)
    local inCk = simOn and cfg.cockpit_release and not freecam and bmLayerNow == nil and not (cfg.external_views and extActive)
    if inCk then
        CK.since = CK.since or now
        if not CK.released and now - CK.since >= 0.5 then
            CK.released = true
            for _, f in pairs(FEATS) do
                if f.held and not f.rHeld then featPress(f, false, 'cabina') end
            end
            raw = {}
            pcall(Input.deleteLayer, LAYER)
            log('cabina (F1): capa del mod quitada, DCS recibe sus ejes y botones (cockpit_release)')
        end
    else
        CK.since = nil
        if CK.released then
            CK.released = false
            buildLayer('fuera de cabina')
        end
    end
end

local function tick()
    linkTick(DCS.getRealTime())
    if simOn then vfSample(DCS.getRealTime()) end
    if not Input or not cfg.enabled then return end
    local now = DCS.getRealTime()

    -- DCS borra las capas al terminar la mision: reconstruir si falta
    if now - lastEnsure >= 1 then
        lastEnsure = now
        local okE, exists = pcall(Input.getLayerExists, LAYER)
        if okE and not exists and rebuilds < 30 and not CK.released then
            rebuilds = rebuilds + 1
            buildLayer('reconstruccion #' .. rebuilds)
        end
    end

    poll()
    bmGotoTick(now)

    if readyAt and now >= readyAt then
        readyAt = nil
        if S.lastError then
            overlay('Camera6DOF: AVISO de configuracion (Config\\Camera6DOF.lua).\n' ..
                tostring(S.lastError):sub(1, 200), 12, true)
        end
        overlay(string.format('Camera6DOF v%s listo (entrada %s). Pulsa F11 para la camara libre.',
            S.VERSION, layerOk and 'OK' or 'SIN DATOS'), 5)
    end

    if now - lastStackCheck >= 0.05 then          -- cada 0.05 s: la transicion entre vistas espera este aviso
        lastStackCheck = now
        local fc, layerHit = isFreeCam()
        if bmLayerNow ~= curLayer then
            local oldLayer = curLayer
            curLayer = bmLayerNow
            noteReset(false)
            zoomViewChanged(now, oldLayer)
            if curLayer == 'CameraObject' then          -- al entrar en la vista de objeto: nivelado y seguimiento desactivados (salvo in_object)
                for _, k in ipairs({ 'level', 'track' }) do
                    if FEATS[k] and cfg[k].in_object ~= true then FEATS[k].on = false end
                end
            end
            if simOn then pcall(bmSendRaw, 'enter', curLayer == 'CameraObject' and 'object' or (curLayer == 'CameraFree' and 'free' or 'none')) end
        end
        if fc ~= freecam then
            freecam = fc
            log('camara libre ' .. (fc and ('ACTIVA (capa ' .. tostring(layerHit) .. ')') or 'inactiva'))
            if fc then
                overlay('Camera6DOF: camara libre ACTIVA', 3)
                if zoomWanted() and not Z.mode and Z.tried < 4 then discoverZoom('camara libre') end
            else
                if simOn then sendStop() end            -- tras onSimulationStop ya se mando la parada (y Export ya no existe)
                lastSentZero = true
                releaseSteps()
                zoomRelease()
            end
        end
    end

    cockpitTick(now)
    bmTick(now)
    remoteTick(now)
    if not simOn then return end                -- en el menu (entre misiones) no hay Export: no se envian ordenes
    local implicit = false                      -- vista externa del avion propio (F2...): sin capa propia, la detecta Export
    if not freecam then
        if not cfg.external_views or bmLayerNow then return end   -- con F11 / vista de objeto fuera de active_layers no se actua
        extRead(now)
        implicit = true
    end

    updateSteps(now)
    updateBoost(now)
    local nonZero = computeTargets()
    zoomApply(now, (not implicit) or extActive)
    if implicit and not extActive then                 -- cabina u otra vista: no se manda nada (ni zoom automatico)
        if AZ.base then azReset() end
        return
    end
    if implicit and extMap then                        -- mapa (F10): sin zoom automatico (los ejes y el zoom manual si)
        if AZ.base then azReset() end
    else
        azTick(now)
    end
    if nonZero then
        if now - lastSend >= 1 / cfg.send_hz then
            lastSend = now
            lastSentZero = false
            send()
        end
    elseif not lastSentZero then
        lastSentZero = true
        lastSend = now
        send()
    end

    if now - lastOverlay >= cfg.debug.overlay_period then
        lastOverlay = now
        overlay(overlayText(), 1)
    end

    if (nonZero or targets.zoom ~= 0) and now - lastInfo >= 5 then
        lastInfo = now
        log(string.format('activo: ordenes=%d fallos=%d  fwd %+.2f right %+.2f up %+.2f | tilt %+.2f roll %+.2f pan %+.2f | zoom %+.2f (%s, envios=%d fallos=%d)',
            sentCount, sendFail, targets.forward, targets.right, targets.up,
            targets.tilt, targets.roll, targets.pan, targets.zoom, Z.mode or 'sin comando', Z.sends, Z.fail))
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
            log('ERROR en ' .. name .. ': ' .. tostring(err))
        end
    end
end

local ok, err = pcall(function()
    log(string.format('Camera6DOF-hook v%s cargado%s', S.VERSION,
        S.lastError and ('  AVISO: ' .. S.lastError) or ''))
    local okI, mod = pcall(require, 'Input')
    if not okI then
        log('require("Input") fallo: ' .. tostring(mod))
    else
        Input = mod
        local okU, u = pcall(require, 'Input.Utils')
        if okU then InputUtils = u else log('Input.Utils no disponible: ' .. tostring(u)) end
        buildLayer('arranque')
        if zoomWanted() then pcall(discoverZoom, 'arranque') end
        pcall(Input.addDeviceChangeCallback, safe('cambio de dispositivo', function()
            buildLayer('cambio de dispositivo')
        end))
    end

    pcall(swEnsureWatcher, 'carga de DCS')
    local cb = {}
    cb.onSimulationStart = safe('onSimulationStart', function()
        S.journal('hook', 'onSimulationStart')
        pcall(logReset); pcall(logCmdReset)     -- cupo de lineas por mision (el hook dura toda la sesion de DCS)
        cfg = S.load()                  -- permite editar la configuracion entre misiones
        do                              -- views.codes cambiado: los comandos de las vistas se vuelven a resolver
            local t = {}
            for k, v in pairs(cfg.views.codes or {}) do t[#t + 1] = tostring(k) .. '=' .. tostring(v) end
            table.sort(t)
            local sig = table.concat(t, ',')
            if VW.sig ~= nil and VW.sig ~= sig then VW.codes = nil end
            VW.sig = sig
        end
        pcall(swEnsureWatcher, 'inicio de simulacion')
        ADJ.move, ADJ.turn = 1, 1
        defOkCache = {}
        LK.simT, LK.warned = DCS.getRealTime(), false
        pcall(toExport, RELOAD_SRC)            -- si Export aun no escucha, se repite cuando avise ('hello')
        log('onSimulationStart: configuracion recargada' ..
            (S.lastError and ('  AVISO: ' .. S.lastError) or ''))
        simOn = true
        pcall(dzRefresh)
        zeroTargets()
        freecam, lastSentZero, curLayer, fovT = false, true, nil, nil
        CK.released, CK.since = false, nil       -- la capa se crea de nuevo justo abajo
        rebuilds = 0
        seenResults, nResults, stackLogs, lastStackSig = {}, 0, 0, nil
        FEATS = {}                              -- los interruptores (toggle) no pasan de una mision a otra
        if Input then buildLayer('inicio de simulacion') end
        Z.tried, Z.cur, Z.pos, Z.lastSent, Z.dir, Z.req, Z.cycleEnd, Z.carry = 0, 0, 0, 0, 0, 0, 0, 0
        Z.diagDone, Z.dumped = false, false     -- el diagnostico se repite en cada mision
        Z.mode = nil
        if zoomWanted() then discoverZoom('inicio de simulacion') end
        RM.mission, RM.failAt, RM.lastState, RM.bad = true, -1e9, nil, 0
        noteReset(true)
        if remoteOpen(DCS.getRealTime()) then remoteDrain() end
        readyAt = DCS.getRealTime() + 3
    end)
    cb.onSimulationStop = safe('onSimulationStop', function()
        S.journal('hook', 'onSimulationStop')
        log(string.format('onSimulationStop: ordenes=%d fallos=%d zoom envios=%d fallos=%d',
            sentCount, sendFail, Z.sends, Z.fail))
        local parts = {}
        for i, b in ipairs(Z.st) do
            if b.t > 0 then
                parts[#parts + 1] = string.format('%d-%d%%: tecla pulsada %.0f%% de %.1f s', (i - 1) * 25, i * 25, 100 * b.on / b.t, b.t)
            end
            b.t, b.on = 0, 0
        end
        if #parts > 0 then log('zoom proporcional (tiempo con la tecla pulsada por tramo de deflexion): ' .. table.concat(parts, ' | ')) end
        log(string.format('canal: %s (ordenes enviadas=%d; mensajes de Export=%d)', linkLabel(DCS.getRealTime()), linkSeq, LINK and LINK.recv or 0))
        pcall(sendStop)
        simOn = false                           -- fuera de mision no se manda nada (antes seguia mandando ordenes que fallaban en el menu)
        extActive, extMap = false, false
        LK.last, LK.lastT = {}, {}              -- lo ultimo que publico Export era de esta mision
        freecam = false
        zeroTargets()
        pcall(zoomRelease)
        RM.mission = false
        pcall(remoteState, DCS.getRealTime(), true)     -- el plugin ve en seguida que ya no hay mision
    end)
    cb.onSimulationFrame = safe('onSimulationFrame', tick)
    DCS.setUserCallbacks(cb)
end)
if not ok then log('ERROR al inicializar: ' .. tostring(err)) end
