-- Valores por defecto de la v0.3.44 (base de las pruebas: cada prueba fija encima lo que necesita)
return {
    enabled         = true,
    language        = 'es',   -- (las pruebas comprueban los avisos en espanol)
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
    autozoom = { toggle = true, auto = false, strength = 50, smoothing = 1.0, fit = 0 },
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
