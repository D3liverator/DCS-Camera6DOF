-- Camera6DOF - shared.lua
-- Hecho por Deliverator. Se puede redistribuir citando la autoria; no se permite su uso comercial sin contacto previo con el autor.
-- Configuracion y utilidades comunes. Lo cargan con dofile el hook y el motor del mod (los dos en el hook de DCS).

local lfs = require('lfs')

local M = {}
M.VERSION = '0.46.0'

local CONFIG_REL = 'Config/Camera6DOF.lua'

---------------------------------------------------------------------------
-- La configuracion completa (con todas las opciones comentadas) va en Saved Games\DCS\Config\Camera6DOF.lua,
-- que se entrega con el paquete. Aqui solo quedan los valores de seguridad que usa sanitize() si falta una opcion:
-- salen del esquema unico de opciones (dev/schema/opciones.py), igual que los limites del configurador.
---------------------------------------------------------------------------
-- >>> ESQUEMA (generado por dev/schema/build.py desde dev/schema/opciones.py: no editar a mano)
-- { ruta, tipo, valor de seguridad, lo / valores, hi, ruta del valor de seguridad }: ver applyRules()
local RULES = {
    { 'enabled', 'bool', true },
    { 'language', 'enum', 'en', { 'en', 'es' } },
    { 'active_layers', 'removed' },
    { 'external_views', 'removed' },
    { 'external_min_distance', 'removed' },
    { 'cockpit_release', 'bool', false },
    { 'hook_camera', 'removed' },
    { 'engine', 'removed' },
    { 'shift', 'button' },
    { 'apply_mode', 'removed' },
    { 'bridge', 'removed' },
    { 'udp_port', 'int', 47613, 1024, 65535 },
    { 'send_hz', 'removed' },
    { 'watchdog', 'removed' },
    { 'smoothing', 'num', 0.15, 0, 5 },
    { 'deadzone', 'num', 0.01, 0, 0.95 },
    { 'axis_release', 'num', 1, 0, 10 },
    { 'input_source', 'enum', 'auto', { 'auto', 'compare', 'dcs' } },
    { 'expo', 'num', 0.2, -1, 1 },
    { 'speed.move', 'num', 20, 0, 100000 },
    { 'speed.turn', 'num', 40, 0, 3600 },
    { 'zoom.mode', 'enum', 'fov', { 'fov', 'off' } },
    { 'zoom.fov_min', 'num', 5, 3, 139 },
    { 'zoom.fov_max', 'num', 120, 4, 140 },
    { 'zoom.fov_rate', 'num', 1, 0.05, 10 },
    { 'zoom.set', 'removed' },
    { 'zoom.threshold', 'removed' },
    { 'zoom.proportional', 'removed' },
    { 'zoom.period', 'removed' },
    { 'zoom.axis_mode', 'removed' },
    { 'zoom.rate', 'removed' },
    { 'zoom.axis_symbol', 'removed' },
    { 'zoom.axis_action', 'removed' },
    { 'zoom.dump', 'removed' },
    { 'zoom.in_cmd', 'removed' },
    { 'zoom.out_cmd', 'removed' },
    { 'boost.move.button', 'button' },
    { 'boost.move.factor', 'num', 3, 0.05, 20 },
    { 'boost.move.toggle', 'bool', false },
    { 'boost.move.ramp', 'num', 0.5, 0, 10 },
    { 'boost.turn.button', 'button' },
    { 'boost.turn.factor', 'num', 2, 0.05, 20 },
    { 'boost.turn.toggle', 'bool', false },
    { 'boost.turn.ramp', 'num', 0.5, 0, 10 },
    { 'speed_step.move.up', 'button' },
    { 'speed_step.move.down', 'button' },
    { 'speed_step.move.step', 'num', 1.25, 1.01, 4 },
    { 'speed_step.move.min', 'num', 0.5, 0.01, 100000 },
    { 'speed_step.move.max', 'num', 5000, 0.01, 100000 },
    { 'speed_step.move.repeat_delay', 'num', 0.4, 0.1, 2 },
    { 'speed_step.move.repeat_rate', 'num', 8, 0, 30 },
    { 'speed_step.turn.up', 'button' },
    { 'speed_step.turn.down', 'button' },
    { 'speed_step.turn.step', 'num', 1.25, 1.01, 4 },
    { 'speed_step.turn.min', 'num', 1, 0.01, 100000 },
    { 'speed_step.turn.max', 'num', 360, 0.01, 100000 },
    { 'speed_step.turn.repeat_delay', 'num', 0.4, 0.1, 2 },
    { 'speed_step.turn.repeat_rate', 'num', 8, 0, 30 },
    { 'level.button', 'button' },
    { 'level.toggle', 'bool', true },
    { 'level.roll', 'bool', true },
    { 'level.pitch', 'bool', false },
    { 'level.rate', 'num', 90, 5, 720 },
    { 'level.smoothing', 'num', 0.3, 0, 5 },
    { 'level.vertical_off', 'num', 88.5, 70, 90 },
    { 'level.vertical_on', 'num', 80, 45, 89 },
    { 'level.in_object', 'removed' },
    { 'track.button', 'button' },
    { 'track.toggle', 'bool', true },
    { 'track.radius', 'num', 100, 20, 5000 },
    { 'track.smoothing', 'num', 0.25, 0, 3 },
    { 'track.rate', 'num', 180, 5, 720 },
    { 'track.lead', 'num', 0, 0, 2 },
    { 'track.offset_max', 'num', 30, 0, 90 },
    { 'track.offset_return', 'num', 1.5, 0, 10 },
    { 'track.in_object', 'removed' },
    { 'track.stabilize', 'num', 0.2, 0, 2 },
    { 'track.predict', 'removed' },
    { 'track.approach', 'num', 4, 0, 15 },
    { 'track.switch_margin', 'num', 25, 0, 90 },
    { 'track.hop_hold', 'num', 10, 0, 600 },
    { 'track.regroup', 'num', 3, 0, 15 },
    { 'track.compensate', 'num', 100, 0, 100 },
    { 'track.offset_frame', 'num', 60, 0, 100 },
    { 'sticky.button', 'button' },
    { 'sticky.toggle', 'bool', true },
    { 'autozoom.button', 'button' },
    { 'autozoom.toggle', 'bool', true },
    { 'autozoom.auto', 'bool', false },
    { 'autozoom.strength', 'num', 50, 0, 100 },
    { 'autozoom.smoothing', 'num', 1, 0, 10 },
    { 'autozoom.fit', 'num', 75, 0, 100 },
    { 'group_fit.button', 'button' },
    { 'group_fit.toggle', 'bool', true },
    { 'group_fit.auto', 'bool', false },
    { 'shake.button', 'button' },
    { 'shake.toggle', 'bool', true },
    { 'shake.amplitude', 'num', 0.4, 0, 10 },
    { 'shake.position', 'num', 0.1, 0, 10 },
    { 'shake.frequency', 'num', 0.4, 0.02, 5 },
    { 'shake.ramp', 'num', 1, 0, 10 },
    { 'shake.onboard_gain', 'num', 0.5, 0, 10 },
    { 'shake.onboard_frequency', 'num', 2.5, 0.2, 15 },
    { 'shake.onboard_damping', 'num', 0.3, 0.02, 2 },
    { 'chase.button', 'button' },
    { 'chase.toggle', 'bool', true },
    { 'chase.distance', 'num', 60, 5, 5000 },
    { 'chase.elevation', 'num', 8, -80, 80 },
    { 'chase.azimuth', 'num', 180, -180, 180 },
    { 'chase.frame', 'enum', 'heading', { 'heading', 'world', 'attitude' } },
    { 'chase.lag', 'num', 0.6, 0, 10 },
    { 'chase.stabilize', 'removed' },
    { 'chase.predict', 'removed' },
    { 'chase.hook_onboard', 'removed' },
    { 'chase.orbit_rate', 'num', 60, 1, 360 },
    { 'chase.zoom_rate', 'num', 1, 0.05, 10 },
    { 'chase.min_distance', 'num', 10, 1, 1000 },
    { 'chase.max_distance', 'num', 3000, 10, 50000 },
    { 'chase.onboard_speed', 'num', 5, 0.1, 200 },
    { 'chase.onboard_turn', 'num', 45, 1, 360 },
    { 'chase.speed_blend', 'num', 3, 0, 30 },
    { 'chase.from_f2', 'removed' },
    { 'bookmarks.save', 'button' },
    { 'bookmarks.next', 'button' },
    { 'bookmarks.prev', 'button' },
    { 'bookmarks.delete', 'button' },
    { 'bookmarks.duration', 'num', 1, 0, 30 },
    { 'bookmarks.route_time', 'num', 5, 0.2, 600 },
    { 'bookmarks.route_speed', 'num', 30, 0.5, 2000 },
    { 'bookmarks.route_blend', 'num', 3, 0, 60 },
    { 'bookmarks.native_gap', 'removed' },
    { 'bookmarks.native_next', 'removed' },
    { 'views.buttons', 'enum', 'direct', { 'select', 'direct' } },
    { 'views.f2', 'button' },
    { 'views.object', 'button' },
    { 'views.free', 'button' },
    { 'views.orbit_free', 'button' },
    { 'views.cockpit', 'button' },
    { 'views.cockpit_exit', 'bool', true },
    { 'views.next_aircraft', 'button' },
    { 'views.prev_aircraft', 'button' },
    { 'views.aircraft_gap', 'removed' },
    { 'views.aircraft_max', 'removed' },
    { 'view_transition.duration', 'num', 0.8, 0, 30 },
    { 'view_transition.duration_long', 'num', nil, 0, 60, 'view_transition.duration' },
    { 'view_transition.max_distance', 'num', 3000, 10, 100000 },
    { 'view_transition.look_origin', 'removed' },
    { 'view_transition.track_origin', 'removed' },
    { 'instance.switch', 'button' },
    { 'instance.to1', 'button' },
    { 'instance.to2', 'button' },
    { 'tp_buttons.b1', 'button' },
    { 'tp_buttons.b2', 'button' },
    { 'tp_buttons.b3', 'button' },
    { 'tp_buttons.b4', 'button' },
    { 'tp_buttons.b5', 'button' },
    { 'tp_buttons.b6', 'button' },
    { 'tp_buttons.b7', 'button' },
    { 'tp_buttons.b8', 'button' },
    { 'remote.enabled', 'bool', true },
    { 'remote.notify_port', 'int', 47700, 1024, 65535 },
    { 'remote.notify_port2', 'int', 47701, 1024, 65535 },
    { 'remote.state_hz', 'num', 2, 0.2, 20 },
    { 'debug.overlay', 'bool', false },
    { 'debug.journal', 'bool', true },
    { 'debug.max_log_lines', 'num', 3000, 100, 100000 },
    { 'debug.overlay_period', 'num', 0.5, 0.1, 10 },
    { 'debug.timing', 'bool', false },
    { 'debug.record', 'bool', false },
    { 'debug.record_minutes', 'num', 10, 1, 120 },
    { 'debug.record_radius', 'num', 20000, 1000, 100000 },
    { 'debug.record_keep', 'int', 10, 1, 500 },
}
-- <<< ESQUEMA
-- Proporcion de la imagen (ancho / alto), para pasar del FOV horizontal al vertical (encuadre de grupo y encuadre del seguimiento).
-- Sale de las opciones de DCS (Saved Games\DCS\Config\options.lua: graphics.aspect o width / height), que es la de toda la imagen
-- (ultrapanoramica, tres pantallas...); si no se puede leer, 16:9. Se lee cada vez que se carga este archivo (el motor, en cada mision).
-- Un objeto del mundo de DCS es una aeronave (avion o helicoptero). v0.35.1: Type.level1 == 1 no basta: tambien lo llevan las
-- bengalas (objetos sin nombre) y el piloto eyectado (level2 = 3, caida libre), y el seguimiento automatico se iba tras ellos.
-- Aviones: level2 = 1; helicopteros: level2 = 2.
function M.isAircraft(o)
    if type(o) ~= 'table' then return false end
    local t = o.Type
    if type(t) ~= 'table' or t.level1 ~= 1 then return false end
    if t.level2 ~= nil and t.level2 ~= 1 and t.level2 ~= 2 then return false end
    return type(o.Name) == 'string' and o.Name ~= ''
end
M.ASPECT, M.ASPECT_SRC = 16 / 9, '16:9 (no se pudo leer options.lua de DCS)'
pcall(function()
    local chunk = loadfile(lfs.writedir() .. 'Config/options.lua')
    if not chunk then return end
    local env = {}
    if setfenv then setfenv(chunk, env) end
    if not pcall(chunk) then return end
    local g = type(env.options) == 'table' and env.options.graphics
    if type(g) ~= 'table' then return end
    local w, h, a = tonumber(g.width), tonumber(g.height), tonumber(g.aspect)
    local src
    if a and a == a and a >= 0.4 and a <= 12 then src = 'graphics.aspect'
    elseif w and h and w > 0 and h > 0 and w / h >= 0.4 and w / h <= 12 then a, src = w / h, 'graphics.width / height' end
    if src then M.ASPECT, M.ASPECT_SRC = a, string.format('%.3f (options.lua de DCS, %s)', a, src) end
end)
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

local function cleanButton(b)
    if type(b) ~= 'table' or type(b.src) ~= 'string' or b.src == '' then return nil end
    if type(b.device) ~= 'string' or b.device == '' then b.device = nil end
    if b.shift ~= true then b.shift = nil end       -- shift = true: solo con el boton shift pulsado
    return b
end

local function splitPath(path)
    local keys = {}
    for k in string.gmatch(path, '[^%.]+') do keys[#keys + 1] = k end
    return keys
end
for _, r in ipairs(RULES) do r.keys = splitPath(r[1]) end

local function getPath(cfg, path)
    local t = cfg
    for _, k in ipairs(splitPath(path)) do
        if type(t) ~= 'table' then return nil end
        t = t[k]
    end
    return t
end

-- Aplica las reglas del esquema en orden: crea las tablas intermedias que falten y deja cada opcion dentro de sus limites
local function applyRules(cfg)
    for _, r in ipairs(RULES) do
        local t, keys = cfg, r.keys
        for i = 1, #keys - 1 do
            if type(t[keys[i]]) ~= 'table' then t[keys[i]] = {} end
            t = t[keys[i]]
        end
        local k, kind, v = keys[#keys], r[2], t[keys[#keys]]
        if kind == 'num' or kind == 'int' then
            local d = r[3]
            if r[6] then d = getPath(cfg, r[6]) end
            v = num(v, d, r[4], r[5])
            if kind == 'int' then v = math.floor(v) end
        elseif kind == 'bool' then
            if r[3] then v = (v ~= false) else v = (v == true) end
        elseif kind == 'enum' then
            local ok = false
            for _, x in ipairs(r[4]) do if v == x then ok = true end end
            if not ok then v = r[3] end
        elseif kind == 'button' then
            v = cleanButton(v)
        elseif kind == 'removed' then
            v = nil
        end
        t[k] = v
    end
end

local function sanitize(cfg)
    for _, k in ipairs({ 'axes', 'device_patterns', 'zoom', 'views', 'instance', 'tp_buttons', 'remote' }) do
        if type(cfg[k]) ~= 'table' then cfg[k] = {} end
    end
    -- lista de textos: se descartan los elementos que no sean texto (device_patterns vacio = cualquier dispositivo)
    do
        local clean = {}
        for _, p in ipairs(cfg.device_patterns) do
            if type(p) == 'string' and p ~= '' then clean[#clean + 1] = p end
        end
        cfg.device_patterns = clean
    end
    applyRules(cfg)          -- todas las opciones sencillas (numeros, si/no, listas de valores, botones): ver el esquema

    -- lo que no cabe en una regla: relaciones entre opciones y estructuras propias
    local z = cfg.zoom
    if z.fov_max <= z.fov_min then z.fov_min, z.fov_max = 5, 120 end
    if cfg.level.vertical_on > cfg.level.vertical_off - 1 then cfg.level.vertical_on = cfg.level.vertical_off - 1 end
    for _, k in ipairs({ 'move', 'turn' }) do
        local c = cfg.speed_step[k]
        if c.min > c.max then c.min, c.max = c.max, c.min end
    end
    if not cfg.level.pitch and not cfg.level.roll then cfg.level.roll = true end
    do
        local v = cfg.views
        if type(v.codes) ~= 'table' then v.codes = {} end
        local n = tonumber(v.codes.free)          -- desde la v0.11.2 solo hace falta el de F11 (los demas se quitan)
        v.codes = { free = (n and n == n and n > 0 and n < 100000) and math.floor(n) or nil }
    end
    do
        local r = cfg.remote
        r.port = math.floor(num(r.port, math.min(cfg.udp_port + 100, 65535), 1024, 65535))
        -- el puerto de ordenes no puede ser el del estado (v0.16.2: udp_port ya no es un puerto abierto, no cuenta)
        if r.port == r.notify_port and r.enabled ~= false then r.enabled = false; r.why = 'remote.port igual a remote.notify_port' end
    end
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
            if ax.shift ~= true then ax.shift = nil end    -- shift = true: el eje solo cuenta con el boton shift pulsado
            if ax.minus then ax.minus.shift = nil end
            if ax.absolute ~= true or name ~= 'zoom' then ax.absolute = nil end    -- absolute = true (solo el zoom): la posicion del eje es el zoom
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

-- Diario de arranque compartido por todas las instancias de DCS: %TEMP%\Camera6DOF_boot_journal.log (si no hay TEMP, Logs\).
-- Una linea por suceso (carga del hook y del motor, inicio y fin de mision, fallos al escribir logs) con la hora, la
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
    local lastErr = nil
    local pend, pendT, pendTry = nil, 0, 0   -- lineas guardadas mientras el archivo principal esta bloqueado
    local function append(p, text)
        local ok, f, err = pcall(io.open, p, 'a')
        if not ok or not f then
            lastErr = tostring(ok and err or f)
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
    -- como DCS: sin esto, en una sesion larga el log se quedaba mudo al llegar al limite), repite la comprobacion de tamano y
    -- vuelve a probar el archivo principal (si estuvo bloqueado un momento, p. ej. abierto en un editor, no se queda en .alt1)
    local function reset()
        n, checked = 0, false
        path, altN, failNoted = dir .. fileName, 0, {}
    end
    return function(msg)
        if n >= max then return end
        n = n + 1
        if not checked then
            -- al primer uso del proceso: si el log de sesiones anteriores es enorme, se empieza de cero
            checked = true
            -- El tamano se pide a lfs, SIN abrir el archivo: en DCS, abrir el log para leerlo lo dejaba bloqueado para las
            -- escrituras siguientes (CreateFile(APPEND): being used by another process) y el log acababa en .alt1.log en cada
            -- mision (v0.39.1; logs del usuario: fallaba justo la primera linea tras esta comprobacion, y solo si el archivo existia)
            pcall(function()
                local a = lfs.attributes(path)
                local size = type(a) == 'table' and tonumber(a.size) or nil
                if size and size > 1000000 then os.remove(path) end
            end)
        end
        local line = os.date('%H:%M:%S') .. '  ' .. tostring(msg) .. '\n'
        if n == max then line = line .. '(limite de lineas alcanzado, no se registra mas)\n' end
        if pend then
            -- el archivo principal estaba bloqueado: se vuelve a probar con cada linea nueva
            pend[#pend + 1] = line
            -- como mucho un intento por segundo (cada intento fallido deja un ERROR en dcs.log)
            if os.time() == pendTry and #pend < 300 then return end
            pendTry = os.time()
            local note = os.date('%H:%M:%S') .. '  (' .. fileName .. ' estuvo bloqueado por otro programa unos ' .. (os.time() - pendT) ..
                ' s; estas ' .. #pend .. ' lineas se escriben con retraso)\n'
            if append(path, note .. table.concat(pend)) then
                M.journal('log', fileName .. ': vuelve a poder escribirse tras ' .. (os.time() - pendT) .. ' s')
                pend = nil
                return
            end
            if os.time() - pendT < 15 and #pend < 300 then return end
            line, pend = table.concat(pend), nil               -- sigue bloqueado: se pasa al archivo alternativo
        else
            if append(path, line) then return end
            if altN == 0 then
                -- Muchas veces el bloqueo dura poco (p. ej. el antivirus revisando el archivo al cargar la mision): antes de pasar
                -- a un archivo alternativo se guardan las lineas y se reintenta hasta 15 s (o 300 lineas).
                pend, pendT, pendTry = { line }, os.time(), os.time()
                M.journal('log', fileName .. ' bloqueado (' .. tostring(lastErr) .. '); se reintenta')
                return
            end
        end
        -- no se pudo escribir: se prueba con archivos alternativos (hasta 5 por proceso)
        while altN < 5 do
            altN = altN + 1
            local p = dir .. base .. '.alt' .. altN .. ext
            local head = os.date('%H:%M:%S') .. '  (no se pudo escribir en ' .. fileName .. ' durante 15 s: archivo en uso por otro proceso o sin permiso; se escribe aqui; motivo: ' ..
                (tostring(lastErr or '?'):gsub('[\r\n]', ' ')) .. ')\n'
            if append(p, head .. line) then path = p; M.journal('log', 'se escribe en el archivo alternativo ' .. p); return end
        end
    end, reset
end

return M
