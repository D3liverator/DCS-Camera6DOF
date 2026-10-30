-- Camera6DOF - shared.lua
-- Hecho por Deliverator. Se puede redistribuir citando la autoria; no se permite su uso comercial sin contacto previo con el autor.
-- Configuracion y utilidades comunes. Lo cargan con dofile tanto el hook
-- (entorno GUI) como el script de Export (entorno de simulacion).

local lfs = require('lfs')

local M = {}
M.VERSION = '0.3.62'

local CONFIG_REL = 'Config/Camera6DOF.lua'

---------------------------------------------------------------------------
-- La configuracion completa (con todas las opciones comentadas) va en Saved Games\DCS\Config\Camera6DOF.lua,
-- que se entrega con el paquete. Aqui solo quedan los valores de seguridad que usa sanitize() si falta una opcion.
---------------------------------------------------------------------------
local FALLBACK_LAYERS = { 'CameraFree' }
local BOOST = { move = { factor = 3, ramp = 0.5 }, turn = { factor = 2, ramp = 0.5 } }
local STEP = {
    move = { step = 1.25, min = 0.5, max = 5000, repeat_delay = 0.4, repeat_rate = 8 },
    turn = { step = 1.25, min = 1,   max = 360,  repeat_delay = 0.4, repeat_rate = 8 },
}
M.ASPECT = 16 / 9    -- proporcion de la imagen que se supone (ancho / alto) para pasar del FOV horizontal al vertical
M.FOV_MIN = 3        -- DCS no baja de 3 grados de FOV en las vistas externas ni en la camara libre (limite del motor)

---------------------------------------------------------------------------
-- Utilidades de tablas
---------------------------------------------------------------------------
local function copy(t)
    if type(t) ~= 'table' then return t end
    local r = {}
    for k, v in pairs(t) do r[k] = copy(v) end
    return r
end

local function isList(t)
    return type(t) == 'table' and t[1] ~= nil
end

local function merge(dst, src)
    for k, v in pairs(src) do
        if type(v) == 'table' and type(dst[k]) == 'table'
           and not isList(v) and not isList(dst[k]) then
            merge(dst[k], v)
        else
            dst[k] = copy(v)
        end
    end
end

local function num(v, default, lo, hi)
    v = tonumber(v)
    if not v or v ~= v then return default end          -- no es numero (o es NaN)
    if lo and v < lo then v = lo end
    if hi and v > hi then v = hi end
    return v
end

local function sanitize(cfg)
    for _, k in ipairs({ 'speed', 'axes', 'debug', 'device_patterns', 'active_layers', 'zoom', 'boost', 'level', 'speed_step', 'bookmarks', 'views', 'track', 'instance', 'autozoom', 'group_fit', 'shake', 'remote' }) do
        if type(cfg[k]) ~= 'table' then cfg[k] = {} end
    end
    -- listas de textos: se descartan los elementos que no sean texto. device_patterns vacio = cualquier dispositivo;
    -- active_layers vacio = solo la camara libre (CameraFree)
    for _, k in ipairs({ 'device_patterns', 'active_layers' }) do
        local clean = {}
        for _, p in ipairs(cfg[k]) do
            if type(p) == 'string' and p ~= '' then clean[#clean + 1] = p end
        end
        if #clean == 0 and k == 'active_layers' then clean = copy(FALLBACK_LAYERS) end
        cfg[k] = clean
    end
    cfg.enabled   = (cfg.enabled ~= false)
    cfg.external_views = (cfg.external_views ~= false)
    cfg.external_min_distance = num(cfg.external_min_distance, 12, 3, 500)
    cfg.deadzone  = num(cfg.deadzone, 0.01, 0, 0.95)
    cfg.expo      = num(cfg.expo, 0.20, -1, 1)
    cfg.smoothing = num(cfg.smoothing, 0.15, 0, 5)
    cfg.send_hz   = num(cfg.send_hz, 30, 1, 120)
    cfg.watchdog  = num(cfg.watchdog, 0.35, 0.1, 5)
    cfg.watchdog  = math.max(cfg.watchdog, 2.5 / cfg.send_hz)    -- con send_hz bajo, el watchdog no debe saltar entre ordenes
    cfg.speed.move = num(cfg.speed.move, 20, 0, 100000)
    cfg.speed.turn = num(cfg.speed.turn, 40, 0, 3600)
    if cfg.apply_mode ~= 'direct' then cfg.apply_mode = 'export_frame' end
    if cfg.bridge ~= 'dostring' and cfg.bridge ~= 'file' and cfg.bridge ~= 'udp' then cfg.bridge = 'auto' end
    cfg.udp_port = math.floor(num(cfg.udp_port, 47613, 1024, 65535))
    cfg.debug.overlay        = (cfg.debug.overlay == true)
    cfg.debug.journal        = (cfg.debug.journal ~= false)
    cfg.debug.overlay_period = num(cfg.debug.overlay_period, 0.5, 0.1, 10)
    cfg.debug.max_log_lines  = num(cfg.debug.max_log_lines, 3000, 100, 100000)
    local z = cfg.zoom
    if z.mode ~= 'axis' and z.mode ~= 'keys' and z.mode ~= 'off' and z.mode ~= 'auto' then z.mode = 'fov' end
    z.fov_min  = num(z.fov_min, 5, M.FOV_MIN, 139)
    z.fov_max  = num(z.fov_max, 120, M.FOV_MIN + 1, 140)
    if z.fov_max <= z.fov_min then z.fov_min, z.fov_max = 5, 120 end
    z.fov_rate = num(z.fov_rate, 1.0, 0.05, 10)
    z.threshold   = num(z.threshold, 0.15, 0.01, 0.95)
    if z.axis_mode ~= 'rate' then z.axis_mode = 'absolute' end
    if z.proportional == nil then z.proportional = true else z.proportional = z.proportional and true or false end
    z.period = num(z.period, 0.1, 0.05, 2)
    z.rate        = num(z.rate, 0.6, 0.01, 10)
    z.dump        = z.dump and true or false
    if z.set ~= 'cockpit' and z.set ~= 'cockpit_slow' then z.set = 'external' end
    if type(z.axis_symbol) ~= 'string' or z.axis_symbol == '' then z.axis_symbol = nil end
    z.axis_action = tonumber(z.axis_action)
    for _, k in ipairs({ 'in_cmd', 'out_cmd' }) do
        local c = z[k]
        if type(c) == 'table' then
            c.down, c.pressed, c.up = tonumber(c.down), tonumber(c.pressed), tonumber(c.up)
            if not (c.down or c.pressed) then z[k] = nil end
        else
            z[k] = nil
        end
    end
    local function cleanButton(b)
        if type(b) ~= 'table' or type(b.src) ~= 'string' or b.src == '' then return nil end
        if type(b.device) ~= 'string' or b.device == '' then b.device = nil end
        return b
    end
    for _, k in ipairs({ 'move', 'turn' }) do
        local c = cfg.boost[k]
        if type(c) ~= 'table' then c = {}; cfg.boost[k] = c end
        c.button = cleanButton(c.button)
        c.factor = num(c.factor, BOOST[k].factor, 0.05, 20)
        c.toggle = c.toggle and true or false
        c.ramp   = num(c.ramp, BOOST[k].ramp, 0, 10)
    end
    for _, k in ipairs({ 'move', 'turn' }) do
        local d = STEP[k]
        local c = cfg.speed_step[k]
        if type(c) ~= 'table' then c = copy(d); cfg.speed_step[k] = c end
        c.up = cleanButton(c.up)
        c.down = cleanButton(c.down)
        c.step = num(c.step, d.step, 1.01, 4)
        c.min = num(c.min, d.min, 0.01, 100000)
        c.max = num(c.max, d.max, 0.01, 100000)
        if c.min > c.max then c.min, c.max = c.max, c.min end
        c.repeat_delay = num(c.repeat_delay, d.repeat_delay, 0.1, 2)
        c.repeat_rate = num(c.repeat_rate, d.repeat_rate, 0, 30)
    end
    do
        local l = cfg.level
        l.button = cleanButton(l.button)
        if l.toggle == nil then l.toggle = true else l.toggle = l.toggle and true or false end
        l.pitch = l.pitch and true or false
        if l.roll == nil then l.roll = true else l.roll = l.roll and true or false end
        l.rate = num(l.rate, 90, 5, 720)
        l.smoothing = num(l.smoothing, 0.3, 0, 5)
        l.in_object = l.in_object == true
        if not l.pitch and not l.roll then l.roll = true end
    end
    do
        local b = cfg.bookmarks
        b.duration = num(b.duration, 1.0, 0, 30)
        b.native_next = nil                       -- opcion antigua: ahora la vista de objeto es siempre nativa
        b.native_gap = num(b.native_gap, 0.1, 0.02, 1)
        for _, k in ipairs({ 'save', 'next', 'prev', 'delete' }) do b[k] = cleanButton(b[k]) end
    end
    do
        local v = cfg.views
        for _, k in ipairs({ 'f2', 'object', 'free', 'next_aircraft', 'prev_aircraft' }) do v[k] = cleanButton(v[k]) end
        v.aircraft_gap = num(v.aircraft_gap, 0.4, 0.05, 3)
        v.aircraft_max = math.floor(num(v.aircraft_max, 60, 1, 500))
        if type(v.codes) ~= 'table' then v.codes = {} end
        for _, k in ipairs({ 'f2', 'object', 'free', 'aircraft_next', 'aircraft_prev' }) do
            local n = tonumber(v.codes[k])
            v.codes[k] = (n and n == n and n > 0 and n < 100000) and math.floor(n) or nil
        end
    end
    do
        local t = cfg.track
        t.button = cleanButton(t.button)
        if t.toggle == nil then t.toggle = true else t.toggle = t.toggle and true or false end
        t.radius = num(t.radius, 100, 20, 5000)
        t.smoothing = num(t.smoothing, 0.25, 0, 3)
        t.rate = num(t.rate, 180, 5, 720)
        t.lead = num(t.lead, 0, 0, 2)
        t.offset_max = num(t.offset_max, 30, 0, 90)
        t.offset_return = num(t.offset_return, 1.5, 0, 10)
        t.in_object = t.in_object == true
        t.stabilize = num(t.stabilize, 0.2, 0, 2)
        t.approach = num(t.approach, 4, 0, 15)
        t.switch_margin = num(t.switch_margin, 25, 0, 90)
        t.hop_hold = num(t.hop_hold, 10, 0, 600)
        t.compensate = num(t.compensate, 100, 0, 100)
        t.offset_frame = num(t.offset_frame, 60, 0, 100)
        if type(cfg.sticky) ~= 'table' then cfg.sticky = { toggle = true } end
        local k = cfg.sticky
        k.button = cleanButton(k.button)
        if k.toggle == nil then k.toggle = true else k.toggle = k.toggle and true or false end
        if type(cfg.view_transition) ~= 'table' then cfg.view_transition = {} end
        local v = cfg.view_transition
        v.duration = num(v.duration, 0.8, 0, 5)
        v.max_distance = num(v.max_distance, 3000, 10, 100000)
        v.duration_long = num(v.duration_long, v.duration, 0, 10)      -- duracion en max_distance (los viajes largos tardan mas)
        v.look_origin = v.look_origin == true                           -- hacia F11: mirar al avion / grupo de partida durante el viaje y al llegar
        v.track_origin = v.track_origin == true                         -- y activar el seguimiento de ese grupo al llegar
    end
    do
        local a = cfg.autozoom
        a.button = cleanButton(a.button)
        if a.toggle == nil then a.toggle = true else a.toggle = a.toggle and true or false end
        a.auto = a.auto == true
        a.strength = num(a.strength, 50, 0, 100)
        a.smoothing = num(a.smoothing, 1.0, 0, 10)
        a.fit = num(a.fit, 75, 0, 100)             -- % de la imagen que puede ocupar el grupo (0 = sin limite)
        local g = cfg.group_fit                        -- encuadre de grupo: interruptor propio (el % es autozoom.fit)
        g.button = cleanButton(g.button)
        if g.toggle == nil then g.toggle = true else g.toggle = g.toggle and true or false end
        g.auto = g.auto == true
        local k = cfg.shake
        k.button = cleanButton(k.button)
        if k.toggle == nil then k.toggle = true else k.toggle = k.toggle and true or false end
        k.amplitude = num(k.amplitude, 0.4, 0, 10)
        k.position = num(k.position, 0.1, 0, 10)
        k.frequency = num(k.frequency, 0.4, 0.02, 5)
        k.ramp = num(k.ramp, 1.0, 0, 10)
    end
    do
        local r = cfg.remote
        r.enabled = (r.enabled ~= false)
        r.port = math.floor(num(r.port, math.min(cfg.udp_port + 100, 65535), 1024, 65535))
        r.notify_port = math.floor(num(r.notify_port, 47700, 1024, 65535))
        if r.port == cfg.udp_port or r.port == r.notify_port then r.enabled = false end   -- puerto ya usado por el mod: se desactiva (se avisa en el log)
        r.state_hz = num(r.state_hz, 2, 0.2, 20)
    end
    cfg.instance.switch = cleanButton(cfg.instance.switch)
    if cfg.instance.autostart ~= true then cfg.instance.autostart = nil end
    local function cleanSpec(ax)
        ax.src = ax.src:upper()          -- los nombres de eje de DCS van en mayusculas (JOY_Y)
        if type(ax.device) ~= 'string' or ax.device == '' then ax.device = nil end
        if ax.mode ~= 'unsigned' then ax.mode = 'full' end
    end
    for name, ax in pairs(cfg.axes) do
        if type(ax) ~= 'table' or type(ax.src) ~= 'string' then
            cfg.axes[name] = nil
        else
            cleanSpec(ax)
            if type(ax.minus) == 'table' and type(ax.minus.src) == 'string' then
                cleanSpec(ax.minus)
            else
                ax.minus = nil
            end
            if ax.deadzone ~= nil then ax.deadzone = num(ax.deadzone, cfg.deadzone, 0, 0.95) end
            if ax.expo ~= nil then ax.expo = num(ax.expo, cfg.expo, -1, 1) end
            ax.scale  = num(ax.scale, 1, -100, 100)
            ax.invert = ax.invert and true or false
        end
    end
    return cfg
end

---------------------------------------------------------------------------
-- Carga de configuracion
---------------------------------------------------------------------------
function M.load()
    local cfg = {}
    M.lastError = nil
    local path = lfs.writedir() .. CONFIG_REL
    local f = io.open(path, 'r')
    if f then
        f:close()
        local chunk, err = loadfile(path)
        if chunk then
            if setfenv then setfenv(chunk, setmetatable({}, { __index = _G })) end   -- la config no puede pisar variables globales
            local ok, user = pcall(chunk)
            if ok and type(user) == 'table' then
                merge(cfg, user)
            else
                M.lastError = 'configuracion invalida (Config\\Camera6DOF.lua): ' .. tostring(user)
            end
        else
            M.lastError = 'no se puede leer Config\\Camera6DOF.lua: ' .. tostring(err)
        end
    else
        M.lastError = 'falta Config\\Camera6DOF.lua: copia el del paquete del mod (o crealo con el configurador)'
    end
    return sanitize(cfg)
end

---------------------------------------------------------------------------
-- Procesado de un eje: zona muerta + curva (resultado en -1..1)
---------------------------------------------------------------------------
function M.shape(v, deadzone, expo)
    v = tonumber(v) or 0
    local a = math.abs(v)
    if a <= deadzone then return 0 end
    if a > 1 then a = 1 end
    local x = (a - deadzone) / (1 - deadzone)
    local y
    if expo >= 0 then
        y = (1 - expo) * x + expo * x * x * x             -- expo > 0: fino cerca del centro
    else
        local e = -expo
        y = (1 - e) * x + e * (1 - (1 - x) ^ 3)           -- expo < 0: sensible cerca del centro
    end
    if v < 0 then return -y end
    return y
end

---------------------------------------------------------------------------
-- Dispositivos: coincidencia por fragmento de nombre y union de patrones
---------------------------------------------------------------------------
function M.deviceMatches(deviceName, pattern)
    if pattern == nil then return true end
    return string.find(string.lower(deviceName), string.lower(pattern), 1, true) ~= nil
end

-- Patrones de todos los dispositivos que hay que enlazar (por defecto + por eje).
-- Lista vacia = cualquiera (salvo teclado y raton).
function M.devicePatterns(cfg)
    local out, seen = {}, {}
    local function add(p)
        if type(p) == 'string' and p ~= '' and not seen[p:lower()] then
            seen[p:lower()] = true
            out[#out + 1] = p
        end
    end
    for _, p in ipairs(cfg.device_patterns) do add(p) end
    for _, ax in pairs(cfg.axes) do
        add(ax.device)
        if ax.minus then add(ax.minus.device) end
    end
    return out
end

---------------------------------------------------------------------------
-- Registro en Saved Games\DCS\Logs
---------------------------------------------------------------------------
-- Archivo del puente hook -> Export (se usa si net.dostring_in no llega a Export, p. ej. en multijugador)
-- Clave de esta instancia de DCS (derivada de su carpeta Saved Games): los mensajes UDP que no la llevan se ignoran,
-- asi una instancia nunca ejecuta ordenes de otra aunque compartan puerto
function M.instanceKey()
    local s = string.lower(lfs.writedir())
    local h = 5381
    for i = 1, #s do h = (h * 33 + s:byte(i)) % 4294967291 end
    return string.format('%x', h)
end
function M.bridgePath() return lfs.writedir() .. 'Logs/Camera6DOF_bridge.txt' end
-- Confirmacion de Export al puente UDP (contiene la clave que envio el hook)
-- Aviso de Export al hook (texto en pantalla y campo de vision del marcador al que se va)
function M.azPath() return lfs.writedir() .. 'Logs/Camera6DOF_az.txt' end
function M.tgtPath() return lfs.writedir() .. 'Logs/Camera6DOF_tgt.txt' end
-- aeronave / grupo en vista y siguiente / anterior (lo escribe Export dos veces por segundo para el control remoto)
function M.viewPath() return lfs.writedir() .. 'Logs/Camera6DOF_view.txt' end
function M.extPath() return lfs.writedir() .. 'Logs/Camera6DOF_ext.txt' end
function M.bmNotifyPath() return lfs.writedir() .. 'Logs/Camera6DOF_bm.txt' end
-- peticiones de Export al hook ('<n> track': activar el seguimiento al terminar una transicion hacia F11)
function M.reqPath() return lfs.writedir() .. 'Logs/Camera6DOF_req.txt' end
function M.bridgeAckPath() return lfs.writedir() .. 'Logs/Camera6DOF_udp_ack.txt' end

-- Diario de arranque compartido por todas las instancias de DCS: %TEMP%\Camera6DOF_boot_journal.log (si no hay TEMP, Logs\).
-- Una linea por suceso (carga del hook y de Export, inicio y fin de mision, fallos al escribir logs) con la hora, la
-- instancia (carpeta Saved Games) y el reloj del proceso. Como el archivo es comun, muestra en orden como se solapan los
-- arranques de varias instancias y que paso justo antes de un fallo de bloqueo de archivos. Nunca da error: todo va en pcall.
local journalOn = true
function M.setJournal(on) journalOn = (on ~= false) end
local function fileInfo(p)
    local okA, a = pcall(lfs.attributes, p)
    if not okA or type(a) ~= 'table' then return 'no existe' end
    return string.format('%s bytes, modificado hace %s s', tostring(a.size), tostring(os.time() - (tonumber(a.modification) or 0)))
end
M.fileInfo = fileInfo
function M.journal(who, event)
    if not journalOn then return end
    pcall(function()
        local dir = os.getenv and os.getenv('TEMP') or nil
        if type(dir) ~= 'string' or dir == '' then dir = os.getenv and os.getenv('TMP') or nil end
        if type(dir) ~= 'string' or dir == '' then dir = lfs.writedir() .. 'Logs' end
        local path = (dir:gsub('[\\/]+$', '')) .. '/Camera6DOF_boot_journal.log'
        local okA, a = pcall(lfs.attributes, path)
        if okA and type(a) == 'table' and (tonumber(a.size) or 0) > 150000 then pcall(os.remove, path) end
        local inst = (lfs.writedir():gsub('[\\/]+$', '')):match('([^\\/]+)$') or '?'
        local f = io.open(path, 'a')
        if not f then return end
        f:write(string.format('%s | %-18s | %-6s | clk=%.2f | %s\n', os.date('%Y-%m-%d %H:%M:%S'), inst, tostring(who), os.clock(), tostring(event)))
        f:close()
    end)
end

function M.logger(fileName, maxLines)
    local dir = lfs.writedir() .. 'Logs/'
    local base, ext = fileName:match('^(.*)(%.[^./\\]+)$')
    if not base then base, ext = fileName, '' end
    local path = dir .. fileName          -- archivo en uso (cambia a un alternativo si el principal esta bloqueado)
    local altN = 0
    local n, max = 0, maxLines or 3000
    local checked = false
    -- Un log nunca debe afectar al mod: toda operacion de archivo va protegida con pcall y, si DCS informa de que el
    -- archivo esta en uso por otro proceso, se pasa a <nombre>.alt1.log, .alt2.log... (se avisa en la primera linea)
    local failNoted = {}
    local function append(p, text)
        local ok, f, err = pcall(io.open, p, 'a')
        if not ok or not f then
            if not failNoted[p] then
                failNoted[p] = true
                M.journal('log', string.format('%s %s -> %s (%s)', 'NO SE PUDO ABRIR', p, tostring(ok and err or f), fileInfo(p)))
            end
            return false
        end
        local okw = pcall(f.write, f, text)
        pcall(f.close, f)
        return okw
    end
    -- segundo valor: reset() vuelve a abrir el cupo de lineas (el hook lo llama al empezar cada mision, porque vive tanto
    -- como DCS: sin esto, en una sesion larga el log se quedaba mudo al llegar al limite) y repite la comprobacion de tamano
    local function reset() n, checked = 0, false end
    return function(msg)
        if n >= max then return end
        n = n + 1
        if not checked then
            -- al primer uso del proceso: si el log de sesiones anteriores es enorme, se empieza de cero
            checked = true
            pcall(function()
                local fs = io.open(path, 'rb')
                if fs then
                    local size = fs:seek('end'); fs:close()
                    if size and size > 1000000 then local fz = io.open(path, 'wb'); if fz then fz:close() end end
                end
            end)
        end
        local line = os.date('%H:%M:%S') .. '  ' .. tostring(msg) .. '\n'
        if n == max then line = line .. '(limite de lineas alcanzado, no se registra mas)\n' end
        if append(path, line) then return end
        -- no se pudo escribir: se prueba con archivos alternativos (hasta 5 por proceso)
        while altN < 5 do
            altN = altN + 1
            local p = dir .. base .. '.alt' .. altN .. ext
            local head = os.date('%H:%M:%S') .. '  (no se pudo escribir en ' .. fileName .. ': archivo en uso por otro proceso o sin permiso; se escribe aqui)\n'
            if append(p, head .. line) then path = p; M.journal('log', 'se escribe en el archivo alternativo ' .. p); return end
        end
    end, reset
end

return M
