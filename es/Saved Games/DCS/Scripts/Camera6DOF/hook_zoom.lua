-- Camera6DOF - hook_zoom.lua   (entorno GUI de DCS; lo carga Scripts\Hooks\Camera6DOF-hook.lua)
-- Hecho por Deliverator. Se puede redistribuir citando la autoria; no se permite su uso comercial sin contacto previo con el autor.
-- Zoom: campo de vision (DCS.setCurrentFOV), modos de teclas, limites de View.lua, cambio de vista y zoom automatico.
-- H = estado comun del hook y sus modulos (ver Camera6DOF-hook.lua).
return function(H)

---------------------------------------------------------------------------
-- Zoom de la camara libre
-- DCS no tiene API de campo de vision; se lanza el comando de zoom del perfil de
-- entrada 'CameraFree' con LoSetCommand (en el entorno Export).
---------------------------------------------------------------------------
H.Z = { mode = nil, axisAction = nil, axisName = nil, inCmd = nil, outCmd = nil,
            cur = 0, pos = 0, cycleStart = 0, cycleEnd = 0, carry = 0, onAcc = 0, wanted = 0,
            st = { { t = 0, on = 0 }, { t = 0, on = 0 }, { t = 0, on = 0 }, { t = 0, on = 0 } },
            lastSent = 0, lastSendT = -1e9, lastT = nil, dir = 0, req = 0,
            tried = 0, dumped = false, fail = 0, sends = 0 }

function H.zoomWanted()
    return H.cfg.axes.zoom ~= nil and H.cfg.zoom.mode ~= 'off'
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

function H.fmt(v) return v ~= nil and tostring(v) or '-' end

-- Carga directa de los archivos de perfiles de entrada. Los comandos de zoom de
-- las vistas (incluida la camara libre) no estan en el perfil CameraFree sino en
-- el perfil general de vista (Aircrafts/Default). Input.Data solo tiene perfiles
-- cuando DCS los ha registrado en ese estado, asi que se leen los archivos con la
-- misma funcion que usa DCS (resuelve iCommand* a su codigo numerico).
local DIRECT_DIRS = { './Config/Input/CameraFree/', './Config/Input/Aircrafts/Default/' }
local DIRECT_TYPES = { { 'keyboard', 'Keyboard' }, { 'mouse', 'Mouse' }, { 'joystick', nil },
                       { 'headtracker', nil }, { 'trackir', nil } }
function H.loadCameraFreeDirect(InputData, dirs)
    local keys, axes = {}, {}
    if type(InputData.loadDeviceProfileFromFile) ~= 'function' then
        H.logCmd('carga directa: Input.Data no ofrece loadDeviceProfileFromFile')
        return keys, axes
    end
    for _, dir in ipairs(dirs or DIRECT_DIRS) do
        for _, sub in ipairs(DIRECT_TYPES) do
            local folder = dir .. sub[1] .. '/'
            local ok, res, err = pcall(InputData.loadDeviceProfileFromFile, folder .. 'default.lua', sub[2], folder)
            if not ok then
                H.logCmd(string.format('carga directa %s: error: %s', folder, tostring(res)))
            elseif type(res) ~= 'table' then
                H.logCmd(string.format('carga directa %s: sin archivo (%s)', folder, tostring(err)))
            else
                local nk, na = 0, 0
                for _, c in ipairs(res.keyCommands or {}) do keys[#keys + 1] = c; nk = nk + 1 end
                for _, c in ipairs(res.axisCommands or {}) do axes[#axes + 1] = c; na = na + 1 end
                H.logCmd(string.format('carga directa %s: %d comandos de tecla, %d de eje', folder, nk, na))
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

function H.getActions()
    if not H.Input or type(H.Input.getEnvTable) ~= 'function' then return nil, 'Input.getEnvTable no existe' end
    local ok, env = pcall(H.Input.getEnvTable)
    if not ok then return nil, tostring(env) end
    if type(env) ~= 'table' or type(env.Actions) ~= 'table' then return nil, 'getEnvTable().Actions no es una tabla' end
    return env.Actions
end



function H.discoverZoom(tag)
    H.Z.tried = H.Z.tried + 1
    if H.cfg.zoom.mode == 'fov' then
        -- zoom por campo de vision (DCS.setCurrentFOV): no hace falta ningun comando de DCS
        H.Z.mode, H.Z.axisAction, H.Z.axisName, H.Z.inCmd, H.Z.outCmd = 'fov', nil, nil, nil, nil
        H.log(string.format('zoom (%s): modo=fov | FOV %g..%g grados | rate %g/s', tag, H.cfg.zoom.fov_min, H.cfg.zoom.fov_max, H.cfg.zoom.fov_rate))
        return
    end
    H.Z.mode, H.Z.axisAction, H.Z.axisName, H.Z.inCmd, H.Z.outCmd = nil, nil, nil, nil, nil
    local zc = H.cfg.zoom
    local axisAct, axisName, inC, outC = zc.axis_action, zc.axis_action and 'manual' or nil, zc.in_cmd, zc.out_cmd

    if not H.Z.diagDone then H.logCmd('Camera6DOF v' .. H.S.VERSION .. ' - diagnostico de comandos de zoom (' .. tag .. ')') end

    -- 1) Por nombre simbolico (preferente)
    do
        local A, why = H.getActions()
        if not A then
            H.logCmd('simbolos iCommand*: no disponibles (' .. tostring(why) .. ')')
        else
            local set = ZOOM_SETS[zc.set] or ZOOM_SETS.external
            local function sym(name)
                local okV, v = pcall(function() return A[name] end)
                return okV and tonumber(v) or nil
            end
            local vals = {}
            for _, name in ipairs(set) do vals[#vals + 1] = string.format('%s=%s', name, H.fmt(sym(name))) end
            if zc.axis_symbol then vals[#vals + 1] = string.format('%s=%s', zc.axis_symbol, H.fmt(sym(zc.axis_symbol))) end
            H.logCmd(string.format('simbolos iCommand* (set "%s"): %s', zc.set, table.concat(vals, ', ')))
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
        H.logCmd('simbolos suficientes: no se consultan los perfiles de entrada (zoom.dump = true para el diagnostico completo)')
        okD, InputData = false, 'omitido'
    else
        okD, InputData = pcall(require, 'Input.Data')
    end
    if enough and not zc.dump then
        -- nada mas que hacer
    elseif not okD or type(InputData) ~= 'table' then
        H.log('zoom: require("Input.Data") fallo: ' .. tostring(InputData))
        H.logCmd('require("Input.Data") fallo: ' .. tostring(InputData))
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
        if not H.Z.diagDone then
            local fnames = {}
            for k, v in pairs(InputData) do
                if type(v) == 'function' then fnames[#fnames + 1] = tostring(k) end
            end
            table.sort(fnames)
            H.logCmd('funciones de Input.Data: ' .. table.concat(fnames, ', '))
            if type(DCS) == 'table' and type(DCS.getInputProfiles) == 'function' then
                local okP, pr = pcall(DCS.getInputProfiles)
                if okP and type(pr) == 'table' then
                    local names = {}
                    for k, v in pairs(pr) do
                        names[#names + 1] = type(v) == 'string' and v or tostring(k)
                    end
                    table.sort(names)
                    H.logCmd(string.format('DCS.getInputProfiles(): %d entradas', #names))
                    for _, nm in ipairs(names) do
                        if isCamName(nm) then H.logCmd('    ' .. nm) end
                    end
                else
                    H.logCmd('DCS.getInputProfiles() fallo: ' .. tostring(pr))
                end
            end
        end

        -- Candidatos: nombre segun DCS, capas de la pila de entrada, y nombres tipicos
        for _, unit in ipairs({ 'CameraFree', 'Camera Free', 'FreeCamera' }) do
            local okN, n = pcall(InputData.getProfileNameByUnitName, unit)
            if okN then addC(n) end
        end
        local okS, stack = pcall(H.Input.getLayerStack)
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
            H.logCmd(string.format('candidato "%s": teclas %s, ejes %s', name,
                okK and (type(k) == 'table' and (#k .. ' comandos') or type(k)) or ('error: ' .. tostring(k)),
                okA and (type(a) == 'table' and (#a .. ' comandos') or type(a)) or ('error: ' .. tostring(a))))
            if not profile and ((okK and type(k) == 'table' and #k > 0) or (okA and type(a) == 'table' and #a > 0)) then
                -- copias: no se debe anadir nada a las tablas que devuelve DCS
                local function copy(src) local c = {}; if type(src) == 'table' then for i, v in ipairs(src) do c[i] = v end end; return c end
                profile, keyCmds, axisCmds = name, copy(okK and k), copy(okA and a)
            end
        end
        H.Z.diagDone = true
        keyCmds, axisCmds = keyCmds or {}, axisCmds or {}
        local dk, da = H.loadCameraFreeDirect(InputData)
        for _, c in ipairs(dk) do keyCmds[#keyCmds + 1] = c end
        for _, c in ipairs(da) do axisCmds[#axisCmds + 1] = c end
        if #keyCmds == 0 and #axisCmds == 0 then
            H.log('zoom (' .. tag .. '): no encuentro comandos de vista (perfiles probados: ' ..
                table.concat(cands, ', ') .. '). Detalle en Camera6DOF_Commands.log')
        else
            if not H.Z.dumped then
                H.Z.dumped = true
                H.logCmd(string.format('%d comandos de tecla y %d de eje (solo se listan los de zoom/vista/camara)', #keyCmds, #axisCmds))
                local seen = {}
                local function interesting(c)
                    local n = cmdName(c)
                    return string.find(n, 'zoom', 1, true) or string.find(n, 'fov', 1, true)
                        or string.find(n, 'camera', 1, true) or string.find(n, 'view', 1, true)
                        or string.find(n, 'extern', 1, true)
                end
                for _, c in ipairs(axisCmds) do
                    local line = string.format('[eje]   %s | accion=%s', tostring(c.name), H.fmt(c.action))
                    if interesting(c) and not seen[line] then seen[line] = true; H.logCmd(line) end
                end
                for _, c in ipairs(keyCmds) do
                    local line = string.format('[tecla] %s | down=%s pressed=%s up=%s | valores %s/%s/%s', tostring(c.name),
                        H.fmt(c.down), H.fmt(c.pressed), H.fmt(c.up), H.fmt(c.value_down), H.fmt(c.value_pressed), H.fmt(c.value_up))
                    if interesting(c) and not seen[line] then seen[line] = true; H.logCmd(line) end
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

    H.Z.axisAction, H.Z.axisName, H.Z.inCmd, H.Z.outCmd = axisAct, axisName, inC, outC
    local m = zc.mode
    if m == 'auto' then
        if inC and outC then H.Z.mode = 'keys' elseif axisAct then H.Z.mode = 'axis' end
    elseif m == 'axis' then
        if axisAct then H.Z.mode = 'axis' end
    elseif m == 'keys' then
        if inC and outC then H.Z.mode = 'keys' end
    end
    H.log(string.format('zoom (%s): modo=%s | eje=%s (%s) | acercar=%s alejar=%s', tag, H.Z.mode or 'SIN COMANDO',
        axisAct and tostring(axisAct) or '-', axisName or '-',
        inC and (inC.name or 'manual') or '-', outC and (outC.name or 'manual') or '-'))
    if H.zoomWanted() and not H.Z.mode then
        H.log('zoom: AVISO: no hay comando de zoom utilizable. Mira Logs\\Camera6DOF_Commands.log y ' ..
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
    H.Z.sends = H.Z.sends + 1
    local ok, res = H.toExport(src)
    if not ok or tostring(res) ~= 'ok' then
        H.Z.fail = H.Z.fail + 1
        H.noteResult('zoom: ' .. tostring(ok and ('[' .. tostring(res) .. ']') or res))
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
local DZ = { min = H.S.FOV_MIN, max = nil, src = nil, warned = false }
local function viewLuaLimits()
    local paths = { H.lfs.writedir() .. 'Config/View/View.lua' }               -- copia completa en Saved Games (manda sobre la de la instalacion)
    local okD, dir = pcall(H.lfs.currentdir)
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
function H.dzRefresh()
    local vmin
    vmin, DZ.max, DZ.src = viewLuaLimits()
    DZ.min = math.max(vmin or H.S.FOV_MIN, H.S.FOV_MIN)
    DZ.baseMin, DZ.baseMax = DZ.min, DZ.max          -- los de View.lua: se vuelve a ellos al cambiar de vista
    DZ.warned = false
    if vmin then
        H.log(string.format('zoom: View.lua de DCS limita el FOV a %g..%s grados (ExternalViewAngleMin/Max, %s)%s%s', vmin, DZ.max and string.format('%g', DZ.max) or '?', DZ.src,
            (vmin < H.S.FOV_MIN) and string.format('; DCS no baja de %g grados aunque View.lua diga menos', H.S.FOV_MIN) or '',
            (DZ.min > H.cfg.zoom.fov_min + 1e-6) and string.format('; el fov_min del mod (%g) no se alcanzara: baja ExternalViewAngleMin (minimo %g) en el configurador, pestana View.lua, y reinicia DCS', H.cfg.zoom.fov_min, H.S.FOV_MIN) or ''))
    end
end
-- Cambio de vista: al cambiar de vista DCS pone el FOV de la vista nueva y durante un momento no acepta otro, asi que un zoom
-- que cruza el cambio parece "atascado". Se termina el movimiento (el siguiente parte del FOV de la vista nueva), se olvidan
-- los limites aprendidos (vuelven los de View.lua) y durante 1.5 s no se aprende ninguno.
local zoomViewT = -1e9
-- FOV de las ultimas fracciones de segundo (para saber el de la vista anterior al cambiar de vista: DCS pone el de la nueva al
-- instante) y el de la ultima F11, al que se vuelve con la camara.
H.VF = { hist = {}, before = nil, t = -1e9, freeFov = nil }
function H.vfSample(now)
    local ok, f = pcall(DCS.getCurrentFOV)
    f = ok and tonumber(f) or nil
    if not f or f <= 0 then return end
    local h = H.VF.hist
    h[#h + 1] = { t = now, f = f }
    if #h > 40 then table.remove(h, 1) end
end
local function vfBefore(now)
    -- el FOV de hace 0.1 s (el aviso del cambio de vista llega hasta 0.05 s despues del salto de DCS)
    local best
    for i = #H.VF.hist, 1, -1 do if H.VF.hist[i].t <= now - 0.1 then best = H.VF.hist[i].f; break end end
    return best or (H.VF.hist[1] and H.VF.hist[1].f)
end
function H.zoomViewChanged(now, oldLayer)
    zoomViewT = now
    H.VF.before, H.VF.t = vfBefore(now), now
    if oldLayer == 'CameraFree' and H.VF.before then H.VF.freeFov = H.VF.before end
    if FZ.on then
        FZ.on = false
        H.log('zoom fov: movimiento cortado por el cambio de vista; sigue desde el FOV de la vista nueva')
    end
    FZ.last, FZ.prevReal, FZ.stuck = nil, nil, 0
    if DZ.baseMin ~= nil or DZ.baseMax ~= nil then DZ.min, DZ.max = DZ.baseMin, DZ.baseMax end
end
-- limites efectivos del zoom: los del mod, recortados por los de DCS
local function fovLimits()
    local lo, hi = H.cfg.zoom.fov_min, H.cfg.zoom.fov_max
    if DZ.min and DZ.min > lo then lo = DZ.min end
    if DZ.max and DZ.max < hi then hi = DZ.max end
    if hi < lo then hi = lo end
    return lo, hi
end
function H.zoomRelease()
    if H.Z.mode == 'axis' and H.cfg.zoom.axis_mode == 'rate' then
        -- modo velocidad: el nivel de zoom se queda donde esta (no se manda 0)
    elseif H.Z.mode == 'axis' and H.Z.lastSent ~= 0 then
        exportCall(H.Z.axisAction, 0)
    elseif H.Z.mode == 'keys' and H.Z.dir ~= 0 then
        local c = H.Z.dir > 0 and H.Z.inCmd or H.Z.outCmd
        if c then keySend(c.up, c.vup) end
    end
    H.Z.cur, H.Z.lastSent, H.Z.dir, H.Z.req = 0, 0, 0, 0
    FZ.on = false
end

-- Zoom por campo de vision. La deflexion del eje (tras el suavizado) cambia
-- ln(FOV) a razon de zoom.fov_rate por segundo: sensacion uniforme a cualquier FOV. El FOV se
-- lee de DCS al empezar cada movimiento (asi respeta cambios hechos por DCS o por marcadores).
local function fovZoomStep(dt, now)
    local zc = H.cfg.zoom
    if H.Z.cur == 0 then
        if FZ.on then
            FZ.on = false
            local okR, real = pcall(DCS.getCurrentFOV)
            real = okR and tonumber(real) or nil
            H.log(string.format('zoom fov: fin del movimiento: %d ajustes en %.2f s (%.1f/s), %d valores distintos, FOV final %.2f (pedido %.2f)',
                FZ.n, now - FZ.t0, FZ.n / math.max(now - FZ.t0, 1e-3), FZ.distinct, real or -1, FZ.fov or -1))
        end
        return
    end
    if not FZ.on then
        local ok, v = pcall(DCS.getCurrentFOV)
        v = ok and tonumber(v) or nil
        if not v or v <= 0 then H.noteResult('zoom fov: getCurrentFOV no devuelve un valor') return end
        FZ.on, FZ.fov, FZ.n, FZ.t0, FZ.last, FZ.distinct, FZ.prevReal, FZ.stuck = true, v, 0, now, nil, 0, nil, 0
        H.fovT = nil                              -- cancela una transicion de marcador en curso
        H.log(string.format('zoom fov: inicio desde FOV %.2f', v))
    end
    if dt <= 0 then return end
    -- lo que DCS aplico de verdad la ultima vez: si recorto lo pedido, ese es su limite (se aprende y se avisa una vez)
    if FZ.last then
        local okR, real = pcall(DCS.getCurrentFOV)
        real = okR and tonumber(real) or nil
        -- solo cuenta si DCS se queda quieto varios pasos seguidos mientras se le pide menos (por si aplica el FOV con un fotograma de retraso)
        local stuckIn = real and real > FZ.last * 1.01 + 0.005 and H.Z.cur > 0 and FZ.prevReal and real >= FZ.prevReal - 1e-4
        local stuckOut = real and real < FZ.last * 0.99 - 0.005 and H.Z.cur < 0 and FZ.prevReal and real <= FZ.prevReal + 1e-4
        FZ.stuck = (stuckIn or stuckOut) and (FZ.stuck or 0) + 1 or 0
        FZ.prevReal = real
        if real and real > 0 and FZ.stuck >= 3 and now - zoomViewT > 1.5 then
            if stuckIn then
                if not DZ.min or real > DZ.min + 1e-3 then DZ.min = real end
                if not DZ.warned then
                    DZ.warned = true
                    if real <= H.S.FOV_MIN + 0.05 then
                        H.log(string.format('zoom: DCS no deja bajar el FOV de %.2f grados (pedido %.2f): es el minimo del motor de DCS', real, FZ.last))
                    else
                        H.log(string.format('zoom: DCS no deja bajar el FOV de %.2f grados (pedido %.2f). Es ExternalViewAngleMin de View.lua: bajalo (minimo %g) en el configurador, pestana View.lua, y reinicia DCS', real, FZ.last, H.S.FOV_MIN))
                        H.overlay(string.format('Camera6DOF: DCS limita el zoom a %.2f grados (View.lua: ExternalViewAngleMin)', real), 4, true)
                    end
                end
                FZ.fov = real
            else
                if not DZ.max or real < DZ.max - 1e-3 then DZ.max = real end
                FZ.fov = real
            end
        end
    end
    local f = FZ.fov * math.exp(-H.Z.cur * zc.fov_rate * dt)      -- eje positivo = acercar (FOV menor)
    local lo, hi = fovLimits()                                   -- sin "recorrido en vacio" por debajo del limite de DCS
    if f < lo then f = lo elseif f > hi then f = hi end
    if f ~= FZ.fov then
        FZ.fov = f
        H.fovSet(f)
        FZ.n = FZ.n + 1
        if FZ.last == nil or math.abs(f - FZ.last) > 1e-9 then FZ.distinct = FZ.distinct + 1 end
        FZ.last = f
    end
end

function H.zoomApply(now, active)
    if not H.Z.mode or not H.zoomWanted() then return end
    local t = (active and H.zoomWanted()) and H.targets.zoom or 0
    local dt = H.Z.lastT and math.min(now - H.Z.lastT, 0.1) or 0
    H.Z.lastT = now
    if dt > 0 then
        local a = 1
        if H.cfg.smoothing > 0 then a = 1 - math.exp(-dt / H.cfg.smoothing) end
        H.Z.cur = H.Z.cur + (t - H.Z.cur) * a
        if t == 0 and math.abs(H.Z.cur) < 0.0005 then H.Z.cur = 0 end
    end
    if H.Z.mode == 'fov' then return fovZoomStep(dt, now) end
    local interval = 1 / H.cfg.send_hz
    if H.Z.mode == 'axis' and H.cfg.zoom.axis_mode == 'rate' then
        -- modo velocidad: la deflexion del eje mueve el nivel de zoom (-1..1) a razon de
        -- zoom.rate por segundo; al soltar el eje el zoom se queda donde esta.
        if dt > 0 and H.Z.cur ~= 0 then
            H.Z.pos = H.Z.pos + H.Z.cur * H.cfg.zoom.rate * dt
            if H.Z.pos > 1 then H.Z.pos = 1 elseif H.Z.pos < -1 then H.Z.pos = -1 end
        end
        if H.Z.pos ~= H.Z.lastSent and now - H.Z.lastSendT >= interval then
            if exportCall(H.Z.axisAction, H.Z.pos) then
                H.Z.lastSent, H.Z.lastSendT = H.Z.pos, now
            end
        end
    elseif H.Z.mode == 'axis' then
        -- modo absoluto: la posicion del eje es el nivel de zoom. Se reenvia mientras
        -- haya deflexion (por si DCS consume el valor en cada fotograma) y se envia el
        -- 0 final de inmediato
        local dirty = (H.Z.cur ~= H.Z.lastSent) or (H.Z.cur ~= 0)
        if dirty and (H.Z.cur == 0 or now - H.Z.lastSendT >= interval) then
            if exportCall(H.Z.axisAction, H.Z.cur) then
                H.Z.lastSent, H.Z.lastSendT = H.Z.cur, now
            end
        end
    else
        local th = H.cfg.zoom.threshold
        local req = 0
        if H.Z.cur > th then req = 1 elseif H.Z.cur < -th then req = -1 end
        if H.Z.req ~= 0 and req == 0 and math.abs(H.Z.cur) > th * 0.5 and (H.Z.cur > 0) == (H.Z.req > 0) then
            req = H.Z.req                               -- histeresis: no soltar al rozar el umbral
        end
        H.Z.req = req
        local want = req
        if req == 0 then H.Z.cycleEnd, H.Z.carry = 0, 0 end
        local mag = math.abs(H.Z.cur)
        if want ~= 0 and H.cfg.zoom.proportional and mag < 0.95 then
            -- zoom proporcional por modulacion de ancho de pulso: la tecla se mantiene pulsada
            -- una fraccion de cada 'period' igual a la deflexion del eje. El tiempo que sobra
            -- o falta por la granularidad de los fotogramas se arrastra al ciclo siguiente
            -- (asi la media es exacta aunque el periodo no sea multiplo de la duracion del fotograma)
            local period = H.cfg.zoom.period
            if now >= H.Z.cycleEnd - 1e-6 then
                if H.Z.cycleEnd > 0 then
                    H.Z.carry = math.max(-period, math.min(period, H.Z.wanted - H.Z.onAcc))
                end
                -- los ciclos se encadenan sobre el reloj ideal (no sobre el fotograma en que se detecta
                -- el cambio) para que su duracion media sea exactamente 'period'
                local startT = (H.Z.cycleEnd > 0 and now - H.Z.cycleEnd < period) and H.Z.cycleEnd or now
                H.Z.cycleStart, H.Z.cycleEnd, H.Z.onAcc = startT, startT + period, 0
                H.Z.wanted = mag * period + H.Z.carry
            end
            if now - H.Z.cycleStart >= math.max(0, math.min(period, H.Z.wanted)) - 1e-9 then want = 0 end
            if want ~= 0 then H.Z.onAcc = H.Z.onAcc + dt end
        end
        if req ~= 0 and dt > 0 then
            local b = H.Z.st[math.min(4, math.floor(mag * 4) + 1)]
            b.t = b.t + dt
            if want ~= 0 then b.on = b.on + dt end
        end
        if want ~= H.Z.dir then
            if H.Z.dir ~= 0 then
                local c = H.Z.dir > 0 and H.Z.inCmd or H.Z.outCmd
                if c then keySend(c.up, c.vup) end
            end
            if want ~= 0 then
                local c = want > 0 and H.Z.inCmd or H.Z.outCmd
                if c then
                    if c.down then keySend(c.down, c.vdown) else keySend(c.pressed, c.vpressed) end
                end
                H.Z.lastSendT = now
            end
            H.Z.dir = want
        elseif want ~= 0 and now - H.Z.lastSendT >= interval then
            local c = want > 0 and H.Z.inCmd or H.Z.outCmd
            if c and c.pressed then keySend(c.pressed, c.vpressed) end
            H.Z.lastSendT = now
        end
    end
end

-- Zoom automatico: Export publica por el canal ('az') 'contador objetivo distancia' (10 veces/s) mientras sigue un objetivo;
-- aqui se convierte en FOV: tan(fov/2) = tan(fov0/2) * (d0/d)^k, con k = strength/100 (referencia fov0, d0 al empezar).
H.AZ = { readT = -1e9, seq = nil, seqT = -1e9, seed = nil, d = nil, need = nil, base = nil, fov = nil, want = nil, lastT = nil, lastSet = nil }
function H.azReset() H.AZ.base, H.AZ.fov, H.AZ.want, H.AZ.lastSet, H.AZ.lastT = nil, nil, nil, nil, nil end
function H.azTick(now)
    if H.azFlag ~= 1 then if H.AZ.base then H.azReset() end H.AZ.mode = nil return end
    local mode = (H.azDist and 'd' or '') .. (H.azFit and 'f' or '')
    if mode ~= H.AZ.mode then H.AZ.mode = mode; H.azReset() end           -- se enciende / apaga una parte: nueva referencia
    if now - H.AZ.readT >= 0.1 then
        H.AZ.readT = now
        local t = H.LK.last.az                       -- lo publica Export por el canal ('az')
        if t then
            local q, seed, dist, need = tostring(t or ''):match('^(%S+)%s+(%S+)%s+(%S+)%s*(%S*)')
            dist = tonumber(dist)
            need = tonumber(need)
            H.AZ.need = (need and need > 0) and need or nil
            if q and q ~= H.AZ.seq then                   -- solo cuenta si el contador cambia (un archivo viejo no vale)
                if H.AZ.seq ~= nil then H.AZ.seqT = now end
                H.AZ.seq = q
            end
            if dist and dist > 0.5 then
                if H.AZ.seed and seed ~= H.AZ.seed then H.AZ.base = nil end   -- otro objetivo: nueva referencia
                H.AZ.seed, H.AZ.d = seed, dist
            end
        end
    end
    if now - H.AZ.seqT > 0.6 or not H.AZ.d then return end            -- sin datos recientes de Export
    local okC, cur = pcall(DCS.getCurrentFOV)
    cur = okC and tonumber(cur)
    if not cur then return end
    -- zoom a mano, transicion de marcador o cambio externo del FOV: se toma nueva referencia al terminar
    if H.targets.zoom ~= 0 or FZ.on or H.fovT or (H.AZ.lastSet and math.abs(cur - H.AZ.lastSet) > math.min(0.5, math.max(0.01, H.AZ.lastSet * 0.05))) then H.azReset(); return end
    if not H.AZ.base then H.AZ.base = { fov = cur, d = H.AZ.d }; H.AZ.fov = cur; H.AZ.lastT = now; return end
    local k = H.cfg.autozoom.strength / 100
    local t0 = math.tan(math.rad(H.AZ.base.fov) / 2) * (H.AZ.base.d / H.AZ.d) ^ k
    local want = math.deg(2 * math.atan(t0))
    if not H.azDist then want = H.AZ.base.fov end                             -- solo encuadre de grupo: sin zoom por distancia
    local opening = false
    if H.azFit and H.AZ.need and H.AZ.need > want then want, opening = H.AZ.need, true end   -- todo el grupo en camara
    local lo, hi = fovLimits()
    if want < lo then want = lo elseif want > hi then want = hi end
    local dt = H.AZ.lastT and math.min(now - H.AZ.lastT, 0.2) or 0
    H.AZ.lastT = now
    local sm = H.cfg.autozoom.smoothing
    if opening and want > H.AZ.fov then sm = math.min(sm, 0.4) end           -- abrir rapido (que nadie se salga) y cerrar despacio
    local a = sm > 0 and (1 - math.exp(-dt / sm)) or 1
    H.AZ.fov = H.AZ.fov + (want - H.AZ.fov) * a
    if math.abs(H.AZ.fov - cur) > math.min(0.005, cur * 0.002) then H.fovSet(H.AZ.fov); H.AZ.lastSet = H.AZ.fov end   -- relativo: tambien con FOV muy cerrado
end

end
