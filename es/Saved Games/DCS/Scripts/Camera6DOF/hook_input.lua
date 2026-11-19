-- Camera6DOF - hook_input.lua   (entorno GUI de DCS; lo carga Scripts\Hooks\Camera6DOF-hook.lua)
-- Hecho por Deliverator. Se puede redistribuir citando la autoria; no se permite su uso comercial sin contacto previo con el autor.
-- Botones, capa de entrada de DCS, lectura de ejes (con shift) y velocidad (aumentada / subir-bajar).
-- H = estado comun del hook y sus modulos (ver Camera6DOF-hook.lua).
return function(H)

---------------------------------------------------------------------------
-- Botones: velocidad aumentada (move / turn) y nivelado de la camara
---------------------------------------------------------------------------
H.FEAT_LABEL = { boostMove = 'velocidad de traslacion aumentada', boostTurn = 'velocidad de giro aumentada', level = 'nivelado con el horizonte',
    moveUp = 'subir velocidad de traslacion', moveDown = 'bajar velocidad de traslacion',
    turnUp = 'subir velocidad de giro', turnDown = 'bajar velocidad de giro',
    bmSave = 'guardar marcador de camara', bmNext = 'marcador siguiente', bmPrev = 'marcador anterior', bmDelete = 'borrar marcador',
    instSwitch = 'pasar a la otra instancia de DCS', instTo1 = 'pasar a la instancia 1 de DCS', instTo2 = 'pasar a la instancia 2 de DCS', shift = 'shift',
    track = 'seguimiento de objetivo',
    vw_f2 = 'vista de avion: persecucion (boton F2)', vw_object = 'vista de avion: onboard (boton Ctrl der.+F2)', vw_free = 'vista camara libre (F11)', vw_orbit_free = 'vista de avion: orbita libre', vw_cockpit = 'modo cabina',
    autozoom = 'zoom automatico', groupFit = 'encuadre de grupo', shake = 'camara en mano', sticky = 'seguimiento fijo', chase = 'vista de avion',
    vw_next_aircraft = 'avion siguiente', vw_prev_aircraft = 'avion anterior' }
for i = 1, 8 do H.FEAT_LABEL['tp' .. i] = 'boton ' .. i .. ' para Touch Portal' end
H.bookmarkCmd = nil  -- (se define tras la cola hook -> motor)
H.viewCmd = nil  -- (se define junto al diagnostico de comandos)
H.switchInstance = nil  -- (se define mas abajo)
H.bmLayerNow = nil              -- capa de camara de DCS (CameraFree / CameraObject) mas alta de la pila
local STEP_LABEL = { move = { 'Velocidad de traslacion', 'm/s' }, turn = { 'Velocidad de giro', 'grados/s' } }

-- Sube (dir = 1) o baja (dir = -1) la velocidad base de traslacion o de giro
local function stepSpeed(k, dir)
    local c, base = H.cfg.speed_step[k], tonumber(H.cfg.speed[k]) or 0
    if base <= 0 then return end
    local cur = base * H.ADJ[k]
    local new = dir > 0 and cur * c.step or cur / c.step
    if new < c.min then new = c.min elseif new > c.max then new = c.max end
    if (dir > 0 and new < cur) or (dir < 0 and new > cur) then new = cur end   -- ya fuera de rango: no empujar al reves
    H.ADJ[k] = new / base
    H.overlay(string.format('%s: %.1f %s (x%.2f)', STEP_LABEL[k][1], new, STEP_LABEL[k][2], H.ADJ[k]), 1.2, true)
end
local function setupFeats()
    H.FEATS = {}
    H.BOOST.move, H.BOOST.turn, H.levelCode = 1, 1, 0
    -- con el control remoto (plugin de Touch Portal) activo, todas las funciones existen aunque no tengan boton (spec = nil)
    local all = H.cfg.remote.enabled
    local function addStep(name, k, dir, btn)
        if btn or all then
            H.FEATS[name] = { name = name, spec = btn, toggle = false, on = false, held = false, stepK = k, dir = dir, nextT = 0 }
        end
    end
    for _, k in ipairs({ 'move', 'turn' }) do
        local c = H.cfg.speed_step[k]
        addStep(k .. 'Up', k, 1, c.up)
        addStep(k .. 'Down', k, -1, c.down)
    end
    local function add(name, conf)
        if type(conf) == 'table' and (conf.button or all) then
            H.FEATS[name] = { name = name, conf = conf, spec = conf.button, toggle = conf.toggle and true or false, on = false, held = false }
        end
    end
    add('boostMove', H.cfg.boost.move)
    add('boostTurn', H.cfg.boost.turn)
    add('level', H.cfg.level)
    add('track', H.cfg.track)
    add('autozoom', H.cfg.autozoom)
    add('shake', H.cfg.shake)
    -- vista de avion: la lleva el motor (v0.11.0); su boton solo se manda (Camera6DOF_Btn 'chase')
    if H.cfg.chase.button or all then
        H.FEATS.chase = { name = 'chase', conf = H.cfg.chase, spec = H.cfg.chase.button, toggle = H.cfg.chase.toggle and true or false, on = false, held = false, btn = 'chase' }
    end
    add('groupFit', H.cfg.group_fit)
    add('sticky', H.cfg.sticky)
    for name, key in pairs({ bmSave = 'save', bmNext = 'next', bmPrev = 'prev', bmDelete = 'delete' }) do
        local b = H.cfg.bookmarks[key]
        if b or all then H.FEATS[name] = { name = name, spec = b, toggle = false, on = false, held = false, bm = key } end
    end
    for _, key in ipairs({ 'f2', 'object', 'free', 'orbit_free', 'cockpit', 'next_aircraft', 'prev_aircraft' }) do
        local b = H.cfg.views[key]
        if b or all then H.FEATS['vw_' .. key] = { name = 'vw_' .. key, spec = b, toggle = false, on = false, held = false, vw = key } end
    end
    if H.cfg.instance.switch or all then
        H.FEATS.instSwitch = { name = 'instSwitch', spec = H.cfg.instance.switch, toggle = false, on = false, held = false, inst = true }
    end
    -- v0.32.0: botones que pasan a una instancia concreta (la 1 = la de udp_port mas bajo)
    for i = 1, 2 do
        local b = H.cfg.instance['to' .. i]
        if b or all then H.FEATS['instTo' .. i] = { name = 'instTo' .. i, spec = b, toggle = false, on = false, held = false, inst = i } end
    end
    -- v0.31.0: botones para Touch Portal (solo con boton): al pulsarlos y soltarlos se avisa al plugin en el acto (H.remoteEvent)
    for i = 1, 8 do
        local b = H.cfg.tp_buttons and H.cfg.tp_buttons['b' .. i]
        if b then H.FEATS['tp' .. i] = { name = 'tp' .. i, spec = b, toggle = false, on = false, held = false, tp = i } end
    end
    -- boton shift: mientras se mantiene, los botones y ejes marcados con shift = true sustituyen a los normales
    if H.cfg.shift then H.FEATS.shift = { name = 'shift', spec = H.cfg.shift, toggle = false, on = false, held = false, isShift = true } end
end

H.curLayer = nil                         -- ultima capa de camara vista (CameraFree / CameraObject)

local function featActive(f)
    if not f then return false end
    if f.toggle then return f.on end
    return f.held
end

local function featDeviceOk(f, dev)
    if not f.spec then return false end                 -- funcion sin boton (solo control remoto)
    if f.spec.device then return H.S.deviceMatches(dev, f.spec.device) end
    return H.wanted(dev, H.cfg.device_patterns)
end

-- Pulsacion (down = true) o liberacion de la funcion f. who = quien la pide, para el log ("JOY_BTN5 (mando)", "remoto")
function H.featPress(f, down, who)
    if f.isShift then
        if (down and true or false) ~= f.held then
            f.held = down and true or false
            if f.held then H.log('boton ' .. who .. ': shift') end
        end
    elseif f.tp then
        if (down and true or false) ~= f.held then
            f.held = down and true or false
            if down then H.log(string.format('boton %s: %s', who, H.FEAT_LABEL[f.name])) end
            if H.remoteEvent then H.remoteEvent('tpbtn', f.tp, down and 1 or 0) end
        end
    elseif f.inst then
        if down and not f.held then
            H.log(string.format('boton %s: %s', who, H.FEAT_LABEL[f.name]))
            H.switchInstance(type(f.inst) == 'number' and f.inst or nil)
        end
        f.held = down and true or false
    elseif f.btn then
        -- boton que decide el motor (vista de avion): con toggle, cada pulsacion alterna; sin el, encendida mientras se mantiene
        if (down and true or false) ~= f.held then
            f.held = down and true or false
            if f.toggle then
                if down then H.log(string.format('boton %s: %s', who, H.FEAT_LABEL[f.name])); H.sendBtn(f.btn, 'toggle') end
            else
                H.log(string.format('boton %s: %s %s', who, H.FEAT_LABEL[f.name], down and 'ACTIVADA' or 'desactivada'))
                H.sendBtn(f.btn, down and 'on' or 'off')
            end
        end
    elseif f.vw then
        if down and not f.held then
            H.log(string.format('boton %s: %s', who, H.FEAT_LABEL[f.name]))
            H.viewCmd(f.vw)
        end
        f.held = down and true or false
    elseif f.bm then
        if down and not f.held then
            H.log(string.format('boton %s: %s', who, H.FEAT_LABEL[f.name]))
            H.bookmarkCmd(f.bm)
        end
        f.held = down and true or false
    elseif f.stepK then
        if down and not f.held then
            stepSpeed(f.stepK, f.dir)
            f.nextT = DCS.getRealTime() + H.cfg.speed_step[f.stepK].repeat_delay
            H.log(string.format('boton %s: %s', who, H.FEAT_LABEL[f.name]))
        end
        f.held = down and true or false
    elseif f.toggle then
        if down then
            f.on = not f.on
            H.log(string.format('boton %s: %s -> %s', who, H.FEAT_LABEL[f.name], f.on and 'ACTIVADO' or 'desactivado'))
            if f.name == 'sticky' then H.overlay('Seguimiento fijo: ' .. (f.on and 'ACTIVADO' or 'desactivado'), 2, true) end
        end
    else
        if down ~= f.held then
            f.held = down
            if down then H.log(string.format('boton %s: %s activada', who, H.FEAT_LABEL[f.name])) end
        end
    end
end

-- Con el boton shift pulsado, un boton activa las funciones que lo tienen con shift = true; si ese boton no tiene ninguna
-- combinacion con shift, las normales. Sin shift, solo las normales. Al soltar se sueltan todas (las no pulsadas no cambian).
local function onButton(dev, src, down)
    local lsrc, who = src:lower(), src .. ' (' .. dev .. ')'
    local sh = H.FEATS.shift
    if sh and sh.spec.src:lower() == lsrc and featDeviceOk(sh, dev) then
        H.featPress(sh, down, who)                -- el boton shift solo hace de shift
        return
    end
    local useShift = false
    if down and sh and sh.held then
        for _, f in pairs(H.FEATS) do
            if f.spec and f.spec.shift and f.spec.src:lower() == lsrc and featDeviceOk(f, dev) then useShift = true end
        end
    end
    for _, f in pairs(H.FEATS) do
        if f ~= sh and f.spec and f.spec.src:lower() == lsrc and featDeviceOk(f, dev) then
            if not down or (f.spec.shift == true) == useShift then H.featPress(f, down, (f.spec.shift and 'shift + ' or '') .. who) end
        end
    end
end

H.onButton = onButton

---------------------------------------------------------------------------
-- Capa de entrada
---------------------------------------------------------------------------
-- Mandos que ve DCS, para el configurador (v0.28.0): Config\Camera6DOF_Dispositivos.lua (return { fecha, dispositivos = { { nombre,
-- ejes = { 'JOY_X', ... }, botones = { 'JOY_BTN1', ... } } } }), con los nombres tal como los da DCS (los de Windows). El configurador
-- los usa para dar nombre a los mandos al asignar ejes y botones moviendolos. Se escribe solo si la lista cambia.
local devFileLast = nil
function H.writeDevices(devices)
    local L = {}
    for _, name in ipairs(devices) do
        local okT, typeName = pcall(H.Input.getDeviceTypeName, name)
        if not (okT and (typeName == 'keyboard' or typeName == 'mouse')) then
            local function names(fn)
                local out = {}
                local ok, list = pcall(fn, name)
                if ok and type(list) == 'table' then
                    for _, ev in pairs(list) do out[#out + 1] = string.format('%q', H.eventName(ev)) end
                    table.sort(out)
                end
                return table.concat(out, ', ')
            end
            L[#L + 1] = string.format('        { ["nombre"] = %q, ["ejes"] = { %s }, ["botones"] = { %s } },', tostring(name):gsub('[%c]', ' '),
                names(H.Input.getDeviceAxes), names(H.Input.getDeviceKeys))
        end
    end
    local body = table.concat(L, '\r\n')
    if body == devFileLast then return end
    local path = H.lfs.writedir() .. 'Config/Camera6DOF_Dispositivos.lua'
    local f = io.open(path .. '.tmp', 'wb')
    if not f then return end
    f:write('-- Camera6DOF: mandos que ve DCS (lo escribe el mod; lo lee el configurador). Se puede borrar.\r\nreturn {\r\n    ["fecha"] = "' .. os.date('%Y-%m-%d %H:%M') ..
        '",\r\n    ["dispositivos"] = {\r\n' .. body .. '\r\n    },\r\n}\r\n')
    f:close()
    pcall(os.remove, path)
    if os.rename(path .. '.tmp', path) then devFileLast = body; H.log('dispositivos: ' .. #L .. ' mando(s) anotados en Config\\Camera6DOF_Dispositivos.lua') end
end

function H.buildLayer(tag)
    H.layerOk = false
    H.srcByKey = {}
    H.keyByKey = {}
    H.devById = {}
    H.raw = {}
    local oldFeats = H.FEATS
    setupFeats()
    -- un cambio de dispositivo reconstruye la capa: los interruptores (toggle) conservan su estado
    for name, f in pairs(H.FEATS) do
        local o = oldFeats and oldFeats[name]
        if o and f.toggle and o.toggle then f.on = o.on end
    end
    if not H.cfg.enabled then
        pcall(H.Input.deleteLayer, H.LAYER)          -- mod desactivado: no se capturan ejes ni botones
        return false
    end
    local patterns = H.S.devicePatterns(H.cfg)
    pcall(H.Input.deleteLayer, H.LAYER)
    local ok, err = pcall(H.Input.createLayer, H.LAYER)
    if not ok then
        H.log('createLayer fallo: ' .. tostring(err))
        return false
    end
    local okD, devices = pcall(H.Input.getDevices)
    if not okD or type(devices) ~= 'table' then
        H.log('getDevices fallo: ' .. tostring(devices))
        return false
    end

    pcall(H.writeDevices, devices)
    local bound, used, usedN = 0, {}, {}       -- used[mando] = { ejes = n, btn = { [boton] = { funciones } } }: para el log
    local function usedOf(dev)
        local u = used[dev]
        if not u then u = { ejes = nil, btn = {} }; used[dev] = u; usedN[#usedN + 1] = dev end
        return u
    end
    for _, deviceName in ipairs(devices) do
        local okT, typeName = pcall(H.Input.getDeviceTypeName, deviceName)
        if okT and (typeName == 'keyboard' or typeName == 'mouse') then
            -- nunca tocamos teclado ni raton
        else
            local okId, deviceId = pcall(H.Input.getDeviceId, deviceName)
            if not okId then H.log('getDeviceId fallo para ' .. tostring(deviceName) .. ': ' .. tostring(deviceId)); deviceId = nil end
            if deviceId ~= nil then
            if H.wanted(deviceName, patterns) then
                H.devById[deviceId] = deviceName
                local okA, axes = pcall(H.Input.getDeviceAxes, deviceName)
                if okA and type(axes) == 'table' then
                    local n = 0
                    for _, event in pairs(axes) do
                        local okC, errC = pcall(H.Input.addAxisCombo, H.LAYER, event, deviceId, nil, event + H.OFFSET, nil)
                        local k = H.ekey(deviceId, event)
                        if okC and k then
                            H.srcByKey[k] = { dev = deviceName, src = H.eventName(event) }
                            bound = bound + 1
                            n = n + 1
                        else
                            H.log('addAxisCombo fallo (evento ' .. tostring(event) .. '): ' .. tostring(errC or 'identificador no numerico'))
                        end
                    end
                    usedOf(deviceName).ejes = n
                else
                    H.log('getDeviceAxes fallo para ' .. deviceName .. ': ' .. tostring(axes))
                end
            end
            -- botones: solo se enlazan los que se han configurado (el resto de botones del
            -- dispositivo siguen funcionando en DCS)
            local okK, keys = pcall(H.Input.getDeviceKeys, deviceName)
            for fname, f in pairs(H.FEATS) do
                if featDeviceOk(f, deviceName) then
                    if okK and type(keys) == 'table' then
                        local found = false
                        local names = {}
                        for _, event in pairs(keys) do
                            local nm = H.eventName(event)
                            names[#names + 1] = nm
                            if nm:lower() == f.spec.src:lower() then
                                local okC, errC = pcall(H.Input.addKeyCombo, H.LAYER, event, deviceId, nil, event + H.OFFSET, nil, -(event + H.OFFSET))
                                local k = H.ekey(deviceId, event)
                                if okC and k then
                                    H.keyByKey[k] = { dev = deviceName, src = nm }
                                    bound = bound + 1
                                    found = true
                                    local ub = usedOf(deviceName).btn
                                    ub[nm] = ub[nm] or {}
                                    ub[nm][#ub[nm] + 1] = (f.spec.shift and 'shift + ' or '') .. H.FEAT_LABEL[fname]
                                else
                                    H.log('addKeyCombo fallo (' .. nm .. '): ' .. tostring(errC))
                                end
                            end
                        end
                        if not found and f.spec.device then
                            table.sort(names)
                            H.log(string.format('AVISO: %s no tiene un boton llamado %s (%s). Botones: %s', deviceName, f.spec.src,
                                H.FEAT_LABEL[fname], table.concat(names, ' '):sub(1, 600)))
                        end
                    end
                end
            end
            end     -- deviceId ~= nil
        end
    end

    local okTop, errTop = pcall(H.Input.setTopLayer, H.LAYER)
    if not okTop then H.log('setTopLayer fallo: ' .. tostring(errTop)) end
    H.layerOk = bound > 0 and okTop
    -- v0.40.0: una linea corta y, solo si cambia lo enlazado, una linea por mando (antes: una de 3 KB en cada mision, con el
    -- nombre entero del mando delante de cada boton)
    local detail = {}
    for _, dev in ipairs(usedN) do
        local u, bs = used[dev], {}
        for nm, fs in pairs(u.btn) do table.sort(fs); bs[#bs + 1] = nm .. ' = ' .. table.concat(fs, ' / ') end
        table.sort(bs)
        detail[#detail + 1] = string.format('    %s: %s%s', dev, u.ejes and (u.ejes .. ' ejes') or 'sin ejes',
            #bs > 0 and ('; ' .. #bs .. ' botones: ' .. table.concat(bs, ', ')) or '')
    end
    table.sort(detail)
    local sig = table.concat(detail, '\n')
    H.log(string.format('capa construida (%s): %s -> %s', tag,
        #usedN > 0 and (#usedN .. ' mando(s)' .. (sig == H.layerSig and ', lo mismo que antes' or '')) or 'ningun dispositivo',
        H.layerOk and 'OK' or 'SIN ENTRADA'))
    if sig ~= H.layerSig then
        H.layerSig = sig
        for _, l in ipairs(detail) do H.log(l) end
    end
    if bound == 0 then
        H.log('AVISO: ningun dispositivo coincide con device_patterns / device de los ejes; dispositivos presentes:')
        for _, d in ipairs(devices) do H.log('    ' .. tostring(d)) end
    end
    return H.layerOk
end

local STICK_PAIR = { JOY_X = 'JOY_Y', JOY_Y = 'JOY_X', JOY_RX = 'JOY_RY', JOY_RY = 'JOY_RX' }
H.STICK_PAIR = STICK_PAIR
-- unidad del campo time de las acciones (unidades por segundo): se deduce comparando con el reloj real tras 5 s
local function calTime(at, now)
    local EV = H.EV
    if EV.unit then return end
    if not EV.cal then EV.cal = { at, now }; return end
    local dn = now - EV.cal[2]
    if dn < 5 then return end
    local r = (at - EV.cal[1]) / dn
    local best, bd = nil, 1e9
    for _, u in ipairs({ 1, 1000, 1e6, 1e7, 1e9 }) do
        local d = math.abs(math.log(math.max(r, 1e-9) / u))
        if d < bd then best, bd = u, d end
    end
    if bd < 0.7 then
        EV.unit = best
        H.log(string.format('entrada: el campo time de las acciones de DCS cuenta %g unidades por segundo (medido %.4g)', best, r))
    else
        EV.cal = { at, now }
    end
end

function H.poll()
    local ok, acts = pcall(H.Input.getInputActions)
    if not ok or type(acts) ~= 'table' then return end
    local okT, now = pcall(DCS.getRealTime)
    now = okT and tonumber(now) or 0
    local EV = H.EV
    if #acts > EV.maxActs then EV.maxActs = #acts end
    if #acts > 0 then EV.poll = EV.poll + 1 end
    for i, a in ipairs(acts) do
        EV.n = EV.n + 1
        if not a.hasValue then
            local act = tonumber(a.action)
            if act and math.abs(act) > H.OFFSET then
                local info = H.keyByKey[H.ekey(a.deviceId, math.abs(act) - H.OFFSET) or 0]
                -- (un boton que ya se lee del mando lo lleva hook_mandos.lua: se pulsa con este aviso o con la DLL y se suelta con la DLL)
                if info and not (H.mandosButton and H.mandosButton(info.dev, info.src, act > 0, now)) then onButton(info.dev, info.src, act > 0) end
            end
        elseif a.hasValue then
            local act = tonumber(a.action)
            if act and act > H.OFFSET then       -- las acciones de otras capas son < OFFSET
                local info = H.srcByKey[H.ekey(a.deviceId, act - H.OFFSET) or 0]
                local k = info and (info.dev .. '|' .. info.src)
                -- v0.33.6: DCS entrega a veces un valor de un eje despues de otros mas recientes (lo dice su campo time): un valor
                -- mas antiguo que el ultimo usado se descarta (si no, el eje se quedaba en un valor de antes de volver al centro).
                -- Si el reloj de las acciones fuera muy atras (> 1e7 unidades), se acepta: seria otro reloj, no un desorden.
                local at = tonumber(a.time)
                local lt = k and EV.lastT[k]
                if info and at and lt and at < lt and lt - at < 1e7 then
                    EV.old = EV.old + 1
                    if EV.oldN < 30 then
                        EV.oldN = EV.oldN + 1
                        H.log(string.format('entrada: valor fuera de orden descartado: %s de %s %+.3f (time %s, anterior al ultimo usado, %s, en %s); ' ..
                            'en esta lectura %d de %d', info.src, info.dev, tonumber(a.value) or 0, tostring(at), tostring(lt),
                            tostring((H.raw[info.dev] or {})[info.src]), i, #acts))
                    end
                    info = nil
                end
                if info then
                    if at then EV.lastT[k] = at; calTime(at, now) end
                    local t = H.raw[info.dev]
                    if not t then t = {}; H.raw[info.dev] = t end
                    local v = tonumber(a.value) or 0
                    t[info.src] = v
                    H.rawT[k] = nil      -- valor nuevo: vuelve a contar (H.axisWatch)
                    local hs = EV.hist[k]
                    if not hs then hs = {}; EV.hist[k] = hs end
                    hs[#hs + 1] = { now, v, EV.poll, i, #acts, at }
                    -- contra el borde: el eje a fondo, o el stick entero (con su pareja: X-Y, RX-RY) en el borde, tambien en diagonal
                    local ps = STICK_PAIR[info.src]
                    local pv = ps and t[ps] or 0
                    if math.abs(v) >= 0.97 or math.sqrt(v * v + pv * pv) >= 0.95 then
                        EV.gateT[k] = now
                        if ps then EV.gateT[info.dev .. '|' .. ps] = now end
                    end
                    if not EV.dumped then        -- una vez: todos los campos de una accion de eje (por si DCS da su hora o su orden)
                        EV.dumped = true
                        local f = {}
                        for kk, vv in pairs(a) do f[#f + 1] = tostring(kk) .. '=' .. tostring(vv) end
                        table.sort(f)
                        H.log('entrada: campos de una accion de eje: ' .. table.concat(f, ' '))
                    end
                    if #hs > 10 then table.remove(hs, 1) end
                    EV.axisT = now
                end
            elseif act and H.devById and H.devById[a.deviceId] then
                -- v0.33.4: un eje de uno de nuestros mandos que va a otra capa (una asignacion de DCS): se anota una vez por accion
                local key = tostring(a.deviceId) .. ':' .. tostring(act)
                if not EV.other[key] and EV.otherN < 20 then
                    EV.other[key] = true; EV.otherN = EV.otherN + 1
                    H.log(string.format('entrada: un eje de %s va a otra capa de DCS (accion %s, valor %+.3f; pila: %s): una asignacion de ' ..
                        'DCS usa ese mando', H.devById[a.deviceId], tostring(act), tonumber(a.value) or 0, tostring(H.lastStackSig)))
                end
            end
        end
    end
end

H.lastStackSig, H.stackLogs = nil, 0
-- La pila se mira en cada fotograma: si es la misma que en el anterior (lo normal) se devuelve el resultado guardado sin crear
-- tablas ni textos nuevos.
local SK = { st = {}, n = -1, fc = false, hit = nil, bm = nil }
local function stackSame(st)
    local n = #st
    if n ~= SK.n then return false end
    for i = 1, n do if st[i] ~= SK.st[i] then return false end end
    return true
end
function H.isFreeCam()
    local ok, st = pcall(H.Input.getLayerStack)
    if not ok or type(st) ~= 'table' then return false end
    if stackSame(st) then H.bmLayerNow = SK.bm; return SK.fc, SK.hit end
    -- el log anota cada cambio de la pila de entrada (sirve para saber que capas
    -- activa cada vista de DCS: F1, F2, F4, F11...)
    local names = {}
    for _, name in pairs(st) do names[#names + 1] = tostring(name) end
    local sig = table.concat(names, ' > ')
    if sig ~= H.lastStackSig then
        H.lastStackSig = sig
        if H.stackLogs < 60 then
            H.stackLogs = H.stackLogs + 1
            H.log('pila de entrada: ' .. sig)
        end
    end
    H.bmLayerNow = nil
    for i = 1, #st do
        if st[i] == 'CameraFree' or st[i] == 'CameraObject' then H.bmLayerNow = st[i]; break end   -- la mas alta de la pila
    end
    -- el mod actua en la camara libre (F11): la capa CameraFree es la mas alta de las de camara (en la vista de objeto de DCS,
    -- Ctrl der.+F2, va encima CameraObject)
    local fc = H.bmLayerNow == 'CameraFree'
    local hit = fc and 'CameraFree' or nil
    SK.n, SK.fc, SK.hit, SK.bm = #st, fc, hit, H.bmLayerNow
    for i = 1, #st do SK.st[i] = st[i] end
    for i = #st + 1, #SK.st do SK.st[i] = nil end
    return fc, hit
end

---------------------------------------------------------------------------
-- Procesado y envio
---------------------------------------------------------------------------
-- Lectura de un eje: entre los dispositivos que casan se toma el de mayor valor
-- absoluto. Con 'device' casa por fragmento de nombre; sin el, solo valen los
-- dispositivos de device_patterns (asi un eje sin 'device' no se mezcla con un
-- mando anadido para otro eje).
local devOkCache = setmetatable({}, { __mode = 'k' })   -- spec -> { dispositivo -> coincide? }
H.defOkCache = {}                                       -- dispositivo -> coincide con device_patterns?
local function deviceOk(spec, dev)
    if not spec.device then
        local r = H.defOkCache[dev]
        if r == nil then r = H.wanted(dev, H.cfg.device_patterns); H.defOkCache[dev] = r end
        return r
    end
    local c = devOkCache[spec]
    if not c then c = {}; devOkCache[spec] = c end
    local r = c[dev]
    if r == nil then r = H.S.deviceMatches(dev, spec.device); c[dev] = r end
    return r
end

local function readSpec(spec)
    local best, bestAbs = 0, -1
    for dev, t in pairs(H.raw) do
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

-- el mando ya ha dado algun valor de ese eje (un eje absoluto no cuenta hasta entonces: su posicion no se sabe)
local function hasRaw(spec)
    for dev, t in pairs(H.raw) do
        if t[spec.src] ~= nil and deviceOk(spec, dev) then return true end
    end
    return false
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
    if SHIFTAX.cfg ~= H.cfg.axes then                 -- se recalcula al cambiar la configuracion
        SHIFTAX.cfg, SHIFTAX.blocked = H.cfg.axes, {}
        for n, ax in pairs(H.cfg.axes) do
            if not ax.shift then
                for _, o in pairs(H.cfg.axes) do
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

function H.computeTargets()
    local anyNonZero = false
    local shiftOn = H.FEATS.shift and H.FEATS.shift.held
    for name, ax in pairs(H.cfg.axes) do
        local r = readAxis(ax)
        if ax.shift then
            if not shiftOn then r = 0 end
        elseif shiftOn and shiftBlocked(name) then
            r = 0
        end
        H.rawUsed[name] = r
        local v = H.S.shape(r, ax.deadzone or H.cfg.deadzone, ax.expo or H.cfg.expo)
        if ax.invert then v = -v end
        v = v * ax.scale
        if v > 1 then v = 1 elseif v < -1 then v = -1 end
        if name == 'zoom' then
            -- eje absoluto (palanca de gases, deslizador): la posicion del eje es el zoom, no su velocidad. Lo lleva hook_zoom.lua
            -- (H.zoomAbs = posicion 0..1, 1 = lo mas cerrado; nil = el eje no cuenta ahora, por el modificador)
            H.zoomAbs = nil
            if ax.absolute then
                if hasRaw(ax) and not ((ax.shift and not shiftOn) or (not ax.shift and shiftOn and shiftBlocked(name))) then
                    local p = (ax.mode == 'unsigned' and not ax.minus) and r or (r + 1) / 2
                    if ax.invert then p = 1 - p end
                    if p < 0 then p = 0 elseif p > 1 then p = 1 end
                    H.zoomAbs = p
                end
                v = 0
            end
        end
        H.targets[name] = v
        if v ~= 0 and name ~= 'zoom' then anyNonZero = true end
    end
    -- nivelado: mientras esta activo, los ejes de los giros que se fuerzan se ignoran
    H.levelCode = 0
    if featActive(H.FEATS.level) then
        if H.cfg.level.pitch and not featActive(H.FEATS.track) then H.levelCode = H.levelCode + 1; H.targets.tilt = 0 end   -- con seguimiento activo el cabeceo a 0 se suspende y tilt mueve el encuadre
        if H.cfg.level.roll then H.levelCode = H.levelCode + 2; H.targets.roll = 0 end
        anyNonZero = true                       -- hay que seguir enviando mientras nivela
    end
    H.trackFlag = featActive(H.FEATS.track) and 1 or 0
    if H.trackFlag == 1 then anyNonZero = true end   -- hay que seguir enviando mientras se sigue un objetivo (el objetivo se mueve solo)
    -- zoom automatico: por distancia (autozoom) y encuadre de grupo (group_fit), cada uno con su interruptor
    H.azDist = H.trackFlag == 1 and H.cfg.autozoom.strength > 0 and (H.cfg.autozoom.auto or featActive(H.FEATS.autozoom))
    H.azFit = H.trackFlag == 1 and H.cfg.autozoom.fit > 0 and (H.cfg.group_fit.auto or featActive(H.FEATS.groupFit))
    H.azFlag = (H.azDist or H.azFit) and 1 or 0
    H.shakeFlag = featActive(H.FEATS.shake) and 1 or 0
    if H.shakeFlag == 1 then anyNonZero = true end
    if H.takeWatch then H.takeWatch() end
    H.stickyFlag = featActive(H.FEATS.sticky) and 1 or 0
    -- vista de avion: mientras esta encendida (lo avisa el motor) hay que seguir enviando (los ejes la mueven)
    if H.CHASE and H.CHASE.on then anyNonZero = true end
    return anyNonZero
end

-- repeticion de los botones de velocidad mientras se mantienen pulsados
function H.updateSteps(now)
    for _, f in pairs(H.FEATS) do
        if f.stepK and f.held then
            local rate = H.cfg.speed_step[f.stepK].repeat_rate
            if rate > 0 and now >= f.nextT then
                stepSpeed(f.stepK, f.dir)
                f.nextT = now + 1 / rate
            end
        end
    end
end
function H.releaseSteps()
    for _, f in pairs(H.FEATS) do if f.stepK then f.held = false end end
end

local lastBoostT = nil
function H.updateBoost(now)
    if not H.FEATS.boostMove and not H.FEATS.boostTurn then return end
    local dt = lastBoostT and math.min(now - lastBoostT, 0.1) or 0
    lastBoostT = now
    for _, k in ipairs({ 'move', 'turn' }) do
        local conf = H.cfg.boost[k]
        local target = featActive(H.FEATS[k == 'move' and 'boostMove' or 'boostTurn']) and conf.factor or 1
        local m = H.BOOST[k]
        local step = (conf.ramp > 0) and (math.abs(conf.factor - 1) / conf.ramp * dt) or math.huge
        if m < target then m = math.min(target, m + step) else m = math.max(target, m - step) end
        H.BOOST[k] = m
    end
end

-- v0.33.2, diagnostico: un eje que se queda desviado sin cambiar 10 s se anota en el log una vez. Si la camara se mueve sola, dice
-- si es el mando (un valor pequeno: el stick no vuelve del todo al centro y hace falta mas zona muerta) o un valor que DCS dejo
-- de actualizar (uno grande, el de cuando se movia: una perdida del foco que el mod no vio).
H.rawT = {}
-- v0.33.4: historial de los ultimos valores de cada eje (para el aviso "eje parado"), acciones de nuestros mandos en otras capas
H.EV = { n = 0, hist = {}, axisT = -1e9, other = {}, otherN = 0, stuckN = 0, relN = 0, maxActs = 0, poll = 0, dumped = false, lastT = {}, old = 0, oldN = 0, gateT = {} }
H.STUCK_LOG = 2            -- s fuera de la zona muerta sin ningun valor nuevo: se anota con su historial (diagnostico)
-- zona muerta de los ejes que usan esta entrada (la menor): un valor quieto dentro de ella no mueve nada (nil = ningun eje la usa)
local function watchDz(dev, src)
    local dz
    for _, ax in pairs(H.cfg.axes) do
        for _, sp in ipairs({ ax, ax.minus or false }) do
            if sp and sp.src == src and deviceOk(sp, dev) then
                local d = ax.deadzone or H.cfg.deadzone
                if not dz or d < dz then dz = d end
            end
        end
    end
    return dz
end
-- un eje absoluto (el zoom en una palanca de gases) se queda quieto donde se deja: ni se suelta ni se avisa
local function watchAbs(dev, src)
    local ax = H.cfg.axes.zoom
    if not ax or not ax.absolute then return false end
    return (ax.src == src and deviceOk(ax, dev)) or (ax.minus ~= nil and ax.minus.src == src and deviceOk(ax.minus, dev))
end
local function histText(k, now)
    local hs = H.EV.hist[k]
    if not hs or #hs == 0 then return 'ninguno' end
    local o = {}
    local tl = hs[#hs][6]
    for i = 1, #hs do
        local tt = ''
        if tl and hs[i][6] then tt = H.EV.unit and string.format(', time %+.0f ms', (hs[i][6] - tl) * 1000 / H.EV.unit) or (', time ' .. tostring(hs[i][6])) end
        o[#o + 1] = string.format('%+.3f a -%.3f s (lectura %d, %d de %d%s)', hs[i][2], now - hs[i][1], hs[i][3] or 0, hs[i][4] or 0, hs[i][5] or 0, tt)
    end
    return table.concat(o, ', ')
end
function H.axisWatch(now)
    for dev, t in pairs(H.raw) do
        for src, v in pairs(t) do
            local k = dev .. '|' .. src
            local w = H.rawT[k]
            -- (un eje que se lee directamente del mando, hook_mandos.lua, no se cuelga: ni avisos ni sueltas)
            if math.abs(v) < 0.005 or watchAbs(dev, src) or (H.MD and H.MD.dir[k]) then H.rawT[k] = nil
            elseif not w then H.rawT[k] = { t = now, n0 = H.EV.n }
            else
                local dz = watchDz(dev, src)
                local out = dz and math.abs(v) > dz       -- (dentro de la zona muerta no mueve nada: no se dice)
                -- v0.33.5: DCS a veces no manda la vuelta al centro de un stick (el eje se queda puesto, con una sola instancia y
                -- sin tocar nada mas). Un eje desviado sin ningun valor nuevo en axis_release s se suelta (a 0 hasta que se mueva);
                -- si los ultimos valores iban deprisa hacia el centro (un stick que se suelta y vuelve solo), a los 0,25 s.
                local rel = H.cfg.axis_release or 0
                if out and rel > 0 and not w.released then
                    local hs, fast = H.EV.hist[k], false
                    -- v0.33.7: cerca del tope (ha pasado por 0,97 en el ultimo medio segundo antes del ultimo valor y sigue por encima
                    -- de 0,85) es el stick sujeto contra el borde: sin valores nuevos aunque se sujete. Ahi solo se suelta si llego el centro
                    local gt = H.EV.gateT[k]
                    local ps = H.STICK_PAIR[src]
                    local pv = ps and t[ps] or 0
                    local nearGate = math.sqrt(v * v + pv * pv) >= 0.85 and gt ~= nil and gt >= w.t - 0.5
                    if hs and #hs >= 2 then
                        local a, b = hs[#hs - 1], hs[#hs]
                        -- los valores llegan en tandas: DCS les pone la misma hora (time) a todos los de una tanda, cada ~16 ms. El tiempo
                        -- entre dos es el de time; si es el mismo, el de una tanda. Y hace falta una bajada de verdad (0,1)
                        local dt = (H.EV.unit and a[6] and b[6] and b[6] > a[6]) and (b[6] - a[6]) / H.EV.unit or math.max(b[1] - a[1], 0.016)
                        local drop = math.abs(a[2]) - math.abs(b[2])
                        fast = not nearGate and drop >= 0.1 and drop / dt > 3 and (b[2] * a[2] >= 0)
                        -- lo que se ve en DCS: el stick vuelve al centro (llega un valor dentro de la zona muerta) y en la misma tanda llega
                        -- otro desviado, uno anterior (con la misma hora), que se queda como el ultimo. Si en la misma tanda (misma hora o
                        -- 30 ms) llego el centro y ya no llega nada, el stick esta quieto en el centro: se suelta enseguida
                        for jj = #hs - 1, math.max(1, #hs - 8), -1 do
                            -- v0.37.2: si los dos valores traen hora, manda la hora (antes, si la hora decia que no eran de la misma
                            -- tanda, se miraba ademas el reloj: un stick que cruza el centro deprisa y llega al tope, +0,000 y +1,000
                            -- a 31 ms, se tomaba por un valor fuera de orden y se soltaba el eje sujeto a fondo)
                            local same
                            if hs[jj][6] and b[6] then same = b[6] - hs[jj][6] <= (H.EV.unit or 1000) * 0.02
                            else same = b[1] - hs[jj][1] <= 0.03 end
                            if not same then break end
                            if math.abs(hs[jj][2]) <= dz then w.zc = true; break end
                        end
                    end
                    -- v0.37.2: quieto no es colgado. Un mando que no tiembla (XBOX 360: al sujetar el stick manda un cambio de 0,003
                    -- cada medio segundo o cada dos) se quedaba sin valores nuevos mas de axis_release y el eje se soltaba mientras
                    -- se sujetaba: la camara se paraba (58 de 63 sueltas en el log de un usuario). El plazo largo solo vale si el
                    -- eje venia bajando hacia el centro (0,05 como poco en el ultimo medio segundo) y se quedo a medias
                    local falling = false
                    if hs and #hs >= 2 then
                        local b = hs[#hs]
                        local top = math.abs(b[2])
                        for jj = #hs - 1, 1, -1 do
                            if b[1] - hs[jj][1] > 0.5 then break end
                            if hs[jj][2] * b[2] >= 0 and math.abs(hs[jj][2]) > top then top = math.abs(hs[jj][2]) end
                        end
                        falling = top - math.abs(b[2]) >= 0.05
                    end
                    local lim = w.zc and math.min(0.06, rel) or (fast and math.min(0.25, rel) or rel)
                    if now - w.t >= lim and (w.zc or fast or (falling and not nearGate and math.abs(v) < 0.97)) then
                        w.released = true
                        t[src] = 0
                        if H.EV.relN < 40 then
                            H.EV.relN = H.EV.relN + 1
                            H.log(string.format('eje soltado: %s de %s llevaba %.2f s en %+.3f sin ningun valor nuevo%s: a 0 hasta que se mueva. ' ..
                                'Ultimos valores: %s', src, dev, now - w.t, v, w.zc and ' (en la misma tanda habia llegado el centro: valor de antes fuera de orden)' or (fast and ' (venia deprisa hacia el centro)' or ' (venia bajando hacia el centro)'), histText(k, now)))
                        end
                    end
                end
                if out and not w.early and now - w.t >= H.STUCK_LOG then
                    w.early = true
                    if H.EV.stuckN < 40 then
                        H.EV.stuckN = H.EV.stuckN + 1
                        H.log(string.format('eje parado: %s de %s lleva %.1f s en %+.3f sin ningun valor nuevo (zona muerta %.2f). Ultimos ' ..
                            'valores: %s. Entre medias: %d acciones de entrada, ultimo valor de cualquier eje a -%.2f s (maximo %d acciones en un fotograma); pila: %s',
                            src, dev, now - w.t, v, dz, histText(k, now), H.EV.n - (w.n0 or H.EV.n), now - H.EV.axisT, H.EV.maxActs, tostring(H.lastStackSig)))
                    end
                end
                if not w.said and now - w.t >= 10 then
                    w.said = true
                    if out then
                        H.log(string.format('eje quieto: %s de %s lleva 10 s en %+.3f sin cambiar, fuera de la zona muerta (%.2f): mueve la ' ..
                            'camara. DCS no ha mandado el cambio del eje (perdida del foco?) o el stick se ha quedado desviado', src, dev, v, dz))
                    end
                end
            end
        end
    end
end

-- v0.37.2, diagnostico (una vez por arranque de DCS): que ofrece DCS para leer los mandos. El mod lee la lista de cambios de los
-- ejes (getInputActions) y DCS a veces no entrega la vuelta al centro; se busca una forma de leer la posicion real de cada eje:
-- una funcion de DCS que la de (si existe, saldra en estas listas) o, si no, una DLL propia (para la que hace falta saber como
-- carga DCS las DLL de los hooks: package.cpath, package.loadlib). Solo anota nombres: no llama a nada que no se usara ya.
function H.inputApiDump()
    if H.EV.apiDumped then return end
    H.EV.apiDumped = true
    local seen = {}
    local function dump(label, t, depth)
        if type(t) ~= 'table' then H.log('diagnostico entrada: ' .. label .. ' = ' .. type(t)); return end
        if seen[t] then return end
        seen[t] = true
        local names = {}
        for k, v in pairs(t) do
            local ty = type(v)
            names[#names + 1] = tostring(k) .. (ty == 'function' and '()' or (ty == 'table' and '{}' or (':' .. ty)))
            if #names >= 700 then break end
        end
        table.sort(names)
        H.log(string.format('diagnostico entrada: %s: %d entradas', label, #names))
        local line = ''
        for _, s in ipairs(names) do
            if #line + #s > 170 then H.log('diagnostico entrada:   ' .. line); line = '' end
            line = line .. (line ~= '' and ', ' or '') .. s
        end
        if line ~= '' then H.log('diagnostico entrada:   ' .. line) end
        local mt = getmetatable(t)
        if type(mt) == 'table' and (depth or 0) < 2 then
            dump(label .. ' (metatabla)', mt, (depth or 0) + 1)
            if type(mt.__index) == 'table' then dump(label .. ' (__index)', mt.__index, (depth or 0) + 1) end
        end
    end
    dump('Input', H.Input)
    dump('Input.Utils', H.InputUtils)
    dump('DCS', DCS)
    dump('entorno de los hooks (_G)', _G)
    dump('package.loaded', package.loaded)
    dump('package.preload', package.preload)
    local okF, ffi = pcall(require, 'ffi')
    local okW, wd = pcall(function() return lfs.writedir() end)
    H.log(string.format('diagnostico entrada: %s; jit %s; ffi %s; package.loadlib %s; io.popen %s; os.execute %s; carpeta de escritura %s',
        tostring(_VERSION), type(rawget(_G, 'jit')), okF and type(ffi) or 'no', type(package.loadlib), type(io and io.popen), type(os and os.execute), okW and tostring(wd) or '?'))
    H.log('diagnostico entrada: package.cpath = ' .. tostring(package.cpath))
    H.log('diagnostico entrada: package.path = ' .. tostring(package.path))
end

function H.zeroTargets()
    for k in pairs(H.targets) do H.targets[k] = 0 end
    H.levelCode = 0
end


-- La ventana de DCS pierde el foco (cambio de instancia, otra ventana): DCS deja de mandar los cambios de los ejes y el ultimo
-- valor leido se quedaria fijo (la camara seguiria girando sola). Se ponen los ejes a 0 hasta que se vuelvan a mover y se
-- sueltan los botones mantenidos.
function H.inputFocusLost(why)
    local any = false
    for _, t in pairs(H.raw) do for _, v in pairs(t) do if math.abs(v) > 0.05 then any = true end end end
    H.raw = {}; H.rawT = {}; H.EV.lastT = {}
    for _, f in pairs(H.FEATS) do
        if f.held and not f.rHeld and not f.inst then H.featPress(f, false, why) end
    end
    H.log('foco: ' .. why .. ': ejes a 0 hasta que se vuelvan a mover' .. (any and ' (habia ejes desviados)' or ''))
end

end
