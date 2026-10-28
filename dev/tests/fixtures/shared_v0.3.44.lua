-- Camera6DOF v0.2.19 - shared.lua
-- Hecho por Deliverator. Se puede redistribuir citando la autoria; no se permite su uso comercial sin contacto previo con el autor.
-- Configuracion y utilidades comunes. Lo cargan con dofile tanto el hook
-- (entorno GUI) como el script de Export (entorno de simulacion).

local lfs = require('lfs')

local M = {}
M.VERSION = '0.3.44'

local CONFIG_REL = 'Config/Camera6DOF.lua'

---------------------------------------------------------------------------
-- Valores por defecto
---------------------------------------------------------------------------
M.defaults = {
    enabled         = true,
    -- Fragmentos (sin distinguir mayusculas) del nombre de los dispositivos a usar
    -- por defecto. Cada eje puede indicar ademas su propio 'device' (ver abajo);
    -- se usa la union de ambos.
    device_patterns = { 'spacemouse' },
    -- La camara se mueve solo mientras alguna de estas capas de entrada de DCS
    -- este activa (la camara libre F11 activa 'CameraFree').
    active_layers   = { 'CameraFree' },
    -- external_views: tambien mueve la camara en las vistas externas del avion propio (F2, F3...), que no activan ninguna capa de
    --   entrada propia: se detectan cuando la camara esta a mas de external_min_distance metros del avion propio (en cabina,
    --   F1, no actua). false = solo en las capas de active_layers.
    external_views  = true,
    external_min_distance = 12,
    -- 'export_frame': el movimiento se aplica en cada fotograma de simulacion.
    -- 'direct': se aplica en cuanto llega cada orden del hook (permite mover
    --           la camara tambien con la simulacion en pausa, si DCS lo admite).
    apply_mode      = 'export_frame',
    -- Puente hook -> Export. 'auto': net.dostring_in; si DCS no lo permite (multijugador), UDP local
    -- (127.0.0.1) y, si Export no lo confirma, un archivo pequeno en Logs\. 'dostring', 'udp' o 'file' fuerzan uno.
    bridge          = 'auto',
    -- Puerto UDP del puente. Cada instancia de DCS (cada carpeta de Saved Games) debe tener el suyo
    -- si ejecutas varias a la vez: pon un valor distinto en el Config\Camera6DOF.lua de cada una.
    udp_port        = 47613,
    send_hz         = 30,      -- ordenes por segundo del hook al entorno Export
    watchdog        = 0.35,    -- s sin ordenes -> la camara se detiene sola
    smoothing       = 0.15,    -- constante de tiempo del suavizado en s (0 = sin suavizado)
    deadzone        = 0.01,    -- zona muerta por defecto (0..0.95)
    expo            = 0.20,    -- curva: 0 = lineal, >0 = mas fino cerca del centro (1 = cubica), <0 = mas sensible (-1 = maxima)
    speed           = { move = 20, turn = 40 },   -- m/s y grados/s a fondo de eje
    -- salida = { src = eje del dispositivo (JOY_X, JOY_RZ, JOY_SLIDER1...),
    --            device = fragmento del nombre del dispositivo (opcional; sin el
    --                     se usan los de device_patterns),
    --            invert = invertir sentido,
    --            mode = 'full' (-1..1, por defecto) o 'unsigned' (-1..1 -> 0..1,
    --                   para gatillos que reposan en -1),
    --            minus = { src=, device=, mode= }  segundo eje que se RESTA
    --                   (dos gatillos: uno suma y otro resta),
    --            deadzone/expo/scale opcionales por eje }
    -- Ademas de los seis movimientos existe 'zoom' (no definido por defecto):
    --   zoom = { src = 'JOY_RZ', device = 'gamepad', invert = false }
    axes = {
        forward = { src = 'JOY_Y',  invert = true },
        right   = { src = 'JOY_X',  invert = false },
        up      = { src = 'JOY_Z',  invert = true },
        tilt    = { src = 'JOY_RX', invert = false },
        roll    = { src = 'JOY_RY', invert = true },
        pan     = { src = 'JOY_RZ', invert = false },
    },
    -- Zoom de la camara libre.
    --   mode: 'fov' (por defecto) = zoom por campo de vision real (DCS.setCurrentFOV): el eje cambia
    --         ln(FOV) a razon de fov_rate por segundo (1.0 = a fondo de eje el FOV se divide por e en
    --         ~1 s); fov_min / fov_max (grados, de 0.1 a 140) son los limites. Eje positivo = acercar.
    --         Los demas modos emulan el zoom con comandos de DCS:
    --         'auto' (eje analogico de zoom si existe; si no, teclas acercar/alejar),
    --         'axis', 'keys' u 'off' (este ultimo desactiva el zoom).
    --   Los comandos se buscan solos en el perfil de entrada 'CameraFree' y se
    --   vuelcan a Logs\Camera6DOF_Commands.log. Si no los encuentra, se pueden
    --   indicar a mano: axis_action = numero; in_cmd / out_cmd = { down=, pressed=, up= }.
    --   set: que comandos de DCS se usan en modo 'keys':
    --        'external' (por defecto) = Zoom external in/out, el de las vistas externas
    --        'cockpit' = Zoom in/out, 'cockpit_slow' = Zoom in/out slow
    --   axis_symbol: nombre de un comando analogico de DCS para el modo 'axis'
    --        (experimental; p. ej. 'iCommandViewZoomAbs' o 'iCommandPlaneZoomView')
    --   dump: true = busca ademas los comandos en los perfiles de entrada y los vuelca a
    --        Camera6DOF_Commands.log (diagnostico; normalmente no hace falta)
    --   proportional / period (modo teclas): true = la velocidad del zoom depende de cuanto
    --        empujes el eje (pulsa la tecla una fraccion de cada 'period' segundos)
    --   axis_mode (solo modo 'axis'): 'absolute' = la posicion del eje es el nivel de zoom
    --        (para ejes con reposo estable: slider, gatillo); 'rate' = la deflexion mueve el
    --        zoom a razon de 'rate' por segundo y al soltar se queda (para ejes con muelle).
    zoom = { mode = 'fov', threshold = 0.15, set = 'external', axis_mode = 'absolute', rate = 0.6, proportional = true, period = 0.1, fov_min = 5, fov_max = 120, fov_rate = 1.0 },
    -- Botones (opcionales; sin 'button' la funcion esta desactivada).
    --   button = { src = 'JOY_BTN5', device = 'gamepad' }   (device opcional, como en los ejes)
    -- boost: multiplica la velocidad de traslacion (move) o de giro (turn) mientras se
    --   mantiene el boton (o, con toggle = true, entre pulsacion y pulsacion). El cambio
    --   entre la velocidad normal y la aumentada es gradual: dura 'ramp' segundos.
    boost = {
        move = { factor = 3, toggle = false, ramp = 0.5 },
        turn = { factor = 2, toggle = false, ramp = 0.5 },
    },
    -- speed_step: pares de botones que suben (up) y bajan (down) la velocidad BASE de traslacion
    --   (move) o de giro (turn) mientras vuelas, sin tocar el archivo. Cada pulsacion multiplica
    --   (o divide) la velocidad por 'step' (1.25 = un 25 % mas / menos); manteniendo el boton se
    --   repite tras 'repeat_delay' segundos a 'repeat_rate' veces por segundo (0 = sin repeticion).
    --   La velocidad resultante queda entre 'min' y 'max' (m/s para move, grados/s para turn).
    --   Se mide sobre speed.move / speed.turn y se restablece al empezar cada mision.
    --   up/down = { src = 'JOY_BTN7', device = 'gamepad' }   (device opcional, como en los ejes)
    speed_step = {
        move = { step = 1.25, min = 0.5, max = 5000, repeat_delay = 0.4, repeat_rate = 8 },
        turn = { step = 1.25, min = 1,   max = 360,  repeat_delay = 0.4, repeat_rate = 8 },
    },
    -- level: nivela la camara con el horizonte. roll = true (por defecto): alabeo a 0 (la imagen
    --   queda sin inclinar, paralela al horizonte); pitch = true: ademas cabeceo a 0 (mira al
    --   horizonte). Mientras esta activo, los ejes de los giros forzados se ignoran.
    --   toggle = true: un pulso lo activa y otro lo desactiva; false: solo mientras se mantiene.
    --   rate: grados por segundo con que se nivela (velocidad maxima).
    --   smoothing: segundos de suavizado (como el global): el nivelado acelera poco a poco al
    --   empezar y frena poco a poco al llegar o al soltar el boton. 0 = sin suavizado.
    --   in_object = false (por defecto): al entrar en la vista de objeto (F4 / Object local camera) el nivelado se desactiva y no actua alli;
    --   true: tambien funciona en esa vista.
    level = { toggle = true, pitch = false, roll = true, rate = 90, smoothing = 0.3, in_object = false },
    -- bookmarks: marcadores de camara (posiciones guardadas). Funcionan en la camara libre (F11, un archivo por
    --   mapa) y en Object local camera (CameraObject, un archivo por tipo de unidad, en el formato nativo de DCS).
    --   Archivos: Saved Games\DCS\Config\View\Bookmarks\terrains\Camera6DOF_<Mapa>.lua  y  ...\CameraObject\<Unidad>.lua
    --   Botones: save = guardar la vista actual como marcador nuevo; next / prev = ir al siguiente / anterior;
    --   delete = borrar el marcador actual (al que acabas de ir). Cada uno es { src = 'JOY_BTN7', device = 'gamepad' }.
    --   duration: segundos que dura la transicion suave hasta el marcador (0 = instantanea). Mover los ejes la cancela.
    --   En Object local camera el salto lo hace SIEMPRE DCS (comando nativo "Next camera bookmark", Ctrl der. + F4), con
    --   su propia transicion y sus propios archivos: 'next' lo pulsa una vez y 'prev' lo pulsa (N-1) veces, porque DCS
    --   solo sabe ir hacia delante. native_gap = segundos entre pulsaciones de ese ciclo.
    --   Los archivos de Object local camera usan el formato nativo de DCS (posicion y direccion, sin alabeo).
    bookmarks = { duration = 1.0, native_gap = 0.1 },
    --   instance: varias instancias de DCS a la vez. Solo la ventana con el foco recibe el mando, asi que 'switch' es un
    --   boton { src = 'JOY_BTN3', device = 'gamepad' } que pasa el foco a la siguiente instancia. El boton solo escribe una
    --   senal; quien cambia de ventana es un vigilante de PowerShell que arrancas tu una vez (Scripts\Camera6DOF\
    --   Camera6DOF-SwitchHelper.cmd). 'autostart = true' hace que sea DCS quien lo lance (no recomendado: puede bloquear
    --   DCS unos segundos y no funciona en todas las instalaciones).
    --   views: botones para saltar a una vista y para cambiar de avion. f2 = vista F2, object = Ctrl der.+F2 (Object local
    --   camera), free = F11 (camara libre); cada uno es { src = 'JOY_BTN1', device = 'gamepad' }. next_aircraft / prev_aircraft:
    --   avion siguiente / anterior (F2, Ctrl der.+F2 y Ctrl izq.+F3) segun el nombre del grupo 'Prefijo-N': se sigue el orden
    --   numerico de N dentro del mismo prefijo (no el orden de DCS) pulsando el comando nativo de DCS hasta llegar al grupo
    --   destino. aircraft_gap = segundos entre pulsaciones; aircraft_max = tope de pulsaciones.
    --   codes = { f2 = n, object = n, free = n, aircraft_next = n, aircraft_prev = n } fuerza el codigo del comando de DCS si no se
    --   encuentra solo (ver Logs\Camera6DOF_Commands.log).
    views = {},
    --   track: seguimiento de objetivo. Con el boton activo la camara apunta (con amortiguacion) al avion mas cercano a ella o,
    --   si hay aviones a menos de 'radius' metros unos de otros, al CENTRO de ese grupo. Traslacion, alabeo y zoom siguen libres.
    --   smoothing = segundos de amortiguacion, rate = giro maximo en grados/s.
    --   lead = segundos de anticipacion: apunta a donde estara el objetivo (velocidad estimada x lead), es decir, deja aire por delante
    --   del avion en el encuadre; 0 = centrado (por defecto; con compensate ya no hace falta para no ir detras).
    --   pan / tilt no giran la camara: desplazan el encuadre respecto al objetivo y vuelven solos al soltar. offset_frame = hasta que
    --   % del medio encuadre (60 = el avion puede ir hasta el 60 % del camino al borde), igual con cualquier zoom; offset_frame = 0 usa
    --   el modo antiguo: hasta offset_max grados (con mucho zoom, unos pocos grados ya sacan el avion de la imagen)
    --   (offset_return = segundos; 0 = el desplazamiento se queda).
    --   stabilize = segundos de estabilizacion de la posicion del objetivo (DCS la da a saltos, sobre todo en multijugador);
    --   mas alto = mas suave pero reacciona algo mas tarde a los cambios bruscos. 0 = sin filtro.
    --   Con el nivelado activo, el alabeo a 0 sigue funcionando y el cabeceo a 0 (level.pitch) se suspende mientras se sigue.
    --   in_object = false (por defecto): al entrar en la vista de objeto (F4 / Object local camera) el seguimiento se desactiva y no actua alli;
    --   true: tambien funciona en esa vista.
    --   Eleccion del objetivo en F11: approach = segundos de prevision. Cuenta la distancia a la que estara cada avion dentro de
    --   'approach' s: los que se acercan a la camara se prefieren a los que se alejan (0 = solo la distancia actual).
    --   switch_margin = % que tiene que estar mas cerca otro grupo para cambiar de objetivo (con distancias parecidas se queda el actual).
    --   hop_hold = segundos que se mantiene el grupo elegido con "avion siguiente/anterior" antes de volver a la eleccion automatica
    --   (0 = hasta apagar el seguimiento). En F2 y en la vista de objeto el objetivo es el grupo del avion que se ve.
    --   compensate = 0..100 %: la camara gira por si sola con la velocidad del objetivo y la amortiguacion solo corrige lo que falta,
    --   asi no se queda detras del avion aunque smoothing sea alto (100 = sin retraso; 0 = como antes: cuanto mas suave, mas detras).
    track = { toggle = true, radius = 100, smoothing = 0.25, rate = 180, lead = 0, offset_max = 30, offset_return = 1.5, in_object = false, stabilize = 0.2,
              approach = 4, switch_margin = 25, hop_hold = 10, compensate = 100, offset_frame = 60 },
    -- sticky: seguimiento fijo. Con el interruptor activo el seguimiento se queda en el avion / grupo actual (o en el elegido con
    --   "avion siguiente/anterior") aunque otro quede mas cerca, tambien al cambiar de vista; al apagarlo vuelve la eleccion automatica.
    sticky = { toggle = true },
    -- view_transition: al cambiar entre F2, Ctrl der.+F2 y F11 la camara viaja suavemente de la vista anterior a la nueva.
    --   duration = segundos (0 = cambio instantaneo, como en DCS); max_distance = metros: si las dos vistas estan mas lejos, sin transicion.
    view_transition = { duration = 0.8, max_distance = 3000 },
    -- autozoom: con el seguimiento activo, el campo de vision (FOV) se ajusta con la distancia al objetivo.
    --   strength = 0..100 %: 0 = sin efecto; 100 = el objetivo ocupa siempre lo mismo en pantalla; entre medias, el tamano
    --   cambia con la distancia, pero menos. auto = true: siempre que haya seguimiento (sin boton). smoothing = segundos.
    --   Al empezar (o tras usar el zoom a mano) se toma como referencia el FOV y la distancia de ese momento.
    autozoom = { toggle = true, auto = false, strength = 50, smoothing = 1.0 },
    -- shake: camara en mano. amplitude = grados de giro, position = metros de vaiven, frequency = Hz (ritmo),
    --   ramp = segundos de entrada / salida suave.
    shake = { toggle = true, amplitude = 0.4, position = 0.1, frequency = 0.4, ramp = 1.0 },
    instance = {},
    -- remote: control desde otros programas del mismo PC (el plugin de Touch Portal). El mod escucha ordenes UDP en
    --   127.0.0.1:port (por defecto udp_port + 100: 47713 con udp_port = 47613) y envia su estado a 127.0.0.1:notify_port
    --   (por defecto 47700, comun a todas las instancias) state_hz veces por segundo y en cuanto cambia algo.
    --   Las ordenes hacen lo mismo que los botones y funcionan aunque la funcion no tenga boton asignado.
    --   Solo se aceptan desde el propio PC (127.0.0.1). enabled = false lo desactiva.
    remote = { enabled = true, notify_port = 47700, state_hz = 2 },
    debug = { overlay = false, overlay_period = 0.5, max_log_lines = 3000, journal = true },
}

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
    for _, k in ipairs({ 'speed', 'axes', 'debug', 'device_patterns', 'active_layers', 'zoom', 'boost', 'level', 'speed_step', 'bookmarks', 'views', 'track', 'instance', 'autozoom', 'shake', 'remote' }) do
        if type(cfg[k]) ~= 'table' then cfg[k] = copy(M.defaults[k]) end
    end
    -- listas de textos: se descartan los elementos que no sean texto (y si no queda ninguno
    -- teniendo el usuario alguno escrito, se usan los valores por defecto)
    for _, k in ipairs({ 'device_patterns', 'active_layers' }) do
        local clean = {}
        for _, p in ipairs(cfg[k]) do
            if type(p) == 'string' and p ~= '' then clean[#clean + 1] = p end
        end
        if #clean == 0 and cfg[k][1] ~= nil then clean = copy(M.defaults[k]) end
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
    z.fov_min  = num(z.fov_min, 5, 0.1, 139)
    z.fov_max  = num(z.fov_max, 120, 2, 140)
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
        if type(c) ~= 'table' then c = copy(M.defaults.boost[k]); cfg.boost[k] = c end
        c.button = cleanButton(c.button)
        c.factor = num(c.factor, M.defaults.boost[k].factor, 0.05, 20)
        c.toggle = c.toggle and true or false
        c.ramp   = num(c.ramp, M.defaults.boost[k].ramp, 0, 10)
    end
    for _, k in ipairs({ 'move', 'turn' }) do
        local d = M.defaults.speed_step[k]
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
        v.aircraft_gap = num(v.aircraft_gap, 0.4, 0.1, 3)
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
    end
    do
        local a = cfg.autozoom
        a.button = cleanButton(a.button)
        if a.toggle == nil then a.toggle = true else a.toggle = a.toggle and true or false end
        a.auto = a.auto == true
        a.strength = num(a.strength, 50, 0, 100)
        a.smoothing = num(a.smoothing, 1.0, 0, 10)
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
-- Plantilla de configuracion de usuario (se crea si no existe)
---------------------------------------------------------------------------
local TEMPLATE = [==[
-- Camera6DOF - configuracion de usuario
-- Solo hace falta dejar lo que quieras cambiar; lo que quites usa el valor por defecto.
-- Se vuelve a leer al iniciar cada mision (no hace falta reiniciar DCS).
return {
    -- Velocidad a fondo de eje: metros/s (traslacion) y grados/s (giro).
    speed = { move = 20, turn = 40 },

    smoothing = 0.15,   -- suavizado en segundos (0 = sin suavizado)
    deadzone  = 0.01,   -- zona muerta (0..0.95)
    expo      = 0.20,   -- curva: 0 = lineal, 1 = cubica, -1 = muy sensible en el centro

    -- Eje (src) que controla cada movimiento de la camara. Cada eje puede
    -- venir de un dispositivo distinto: device = fragmento del nombre del
    -- dispositivo (sin distinguir mayusculas). Sin 'device' se usan los de
    -- device_patterns (por defecto el SpaceMouse). Si algun sentido sale al reves,
    -- pon invert = true.
    axes = {
        forward = { src = 'JOY_Y',  invert = true },  -- adelante / atras
        right   = { src = 'JOY_X',  invert = false },  -- derecha / izquierda
        up      = { src = 'JOY_Z',  invert = true },  -- arriba / abajo
        tilt    = { src = 'JOY_RX', invert = false },  -- cabeceo (mirar arriba / abajo)
        roll    = { src = 'JOY_RY', invert = true },  -- alabeo
        pan     = { src = 'JOY_RZ', invert = false },  -- giro a derecha / izquierda
        -- Zoom (quita los -- para activarlo). Ejemplos:
        --  un eje de otro dispositivo:
        --   zoom = { src = 'JOY_SLIDER1', device = 'joystick', invert = false },
        --  dos gatillos de un mando (uno acerca, otro aleja):
        --   zoom = { src = 'JOY_RZ', device = 'gamepad', mode = 'unsigned',
        --            minus = { src = 'JOY_Z', device = 'gamepad', mode = 'unsigned' } },
    },

    -- Zoom: 'auto' | 'axis' | 'keys' | 'off'. Los comandos de DCS se buscan solos
    -- (ver Logs\Camera6DOF_Commands.log); si no los halla, se pueden dar a mano.
    zoom = { mode = 'fov' },

    -- Botones opcionales (quita los -- para activarlos; el nombre del boton es el de DCS:
    -- JOY_BTN1, JOY_BTN2... y, para la cruceta, JOY_BTN_POV1_U / _R / _D / _L).
    --  Velocidad aumentada de traslacion y de giro: factor = multiplicador, toggle = true
    --  para activarla con un pulso (y desactivarla con otro), ramp = segundos que tarda en
    --  pasar de la velocidad normal a la aumentada (y al reves).
    --   boost = {
    --       move = { button = { src = 'JOY_BTN6', device = 'gamepad' }, factor = 3, toggle = false, ramp = 0.5 },
    --       turn = { button = { src = 'JOY_BTN5', device = 'gamepad' }, factor = 2, toggle = false, ramp = 0.5 },
    --   },
    --  Subir / bajar la velocidad base mientras vuelas (cada pulsacion multiplica o divide por step):
    --   speed_step = {
    --       move = { up = { src = 'JOY_BTN_POV1_U', device = 'gamepad' }, down = { src = 'JOY_BTN_POV1_D', device = 'gamepad' }, step = 1.25, min = 0.5, max = 5000 },
    --       turn = { up = { src = 'JOY_BTN_POV1_R', device = 'gamepad' }, down = { src = 'JOY_BTN_POV1_L', device = 'gamepad' }, step = 1.25, min = 1, max = 360 },
    --   },
    --  Marcadores de camara (F11 y Object local camera): guardar, siguiente, anterior y borrar; duration = segundos
    --  de transicion suave (0 = instantanea):
    --   bookmarks = { duration = 1.0, save = { src = 'JOY_BTN1', device = 'gamepad' }, next = { src = 'JOY_BTN2', device = 'gamepad' },
    --       prev = { src = 'JOY_BTN3', device = 'gamepad' }, delete = { src = 'JOY_BTN4', device = 'gamepad' } },
    --  Nivelar la camara con el horizonte (alabeo a 0; pitch = true tambien el cabeceo):
    --   level = { button = { src = 'JOY_BTN4', device = 'gamepad' }, toggle = true, roll = true, pitch = false, rate = 90, smoothing = 0.3 },

    -- Indicador en pantalla de depuracion (desactivado por defecto; ponlo a true para verlo).
    debug = { overlay = false },

    -- Otras opciones: enabled, device_patterns (dispositivos usados por defecto), active_layers, apply_mode
    -- ('export_frame' o 'direct'), bridge ('auto', 'dostring', 'udp' o 'file'), udp_port, send_hz, watchdog,
    -- remote (control desde el plugin de Touch Portal; activado por defecto en el puerto udp_port + 100). Ver LEEME.
}
]==]

---------------------------------------------------------------------------
-- Carga de configuracion
---------------------------------------------------------------------------
function M.load()
    local cfg = copy(M.defaults)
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
                M.lastError = 'configuracion invalida (se usan valores por defecto): ' .. tostring(user)
            end
        else
            M.lastError = 'no se puede leer la configuracion (se usan valores por defecto): ' .. tostring(err)
        end
    else
        local w = io.open(path, 'w')
        if w then
            w:write(TEMPLATE)
            w:close()
        end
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
    end
end

return M
