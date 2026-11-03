-- Camera6DOF v0.9.5 - configuracion (Saved Games\DCS\Config\Camera6DOF.lua)
-- Hecho por Deliverator. Se puede redistribuir citando la autoria; no se permite su uso comercial sin contacto previo con el autor.
-- Es la configuracion completa del mod: el mod no lleva valores por defecto propios. Pensada para un mando ('Controller'),
-- pedales Saitek Pro (alabeo y zoom); marcadores, seguimiento, zoom automatico y camara en mano sin boton
-- (se manejan desde Touch Portal). Editala con Camera6DOF-Configurador.html; todas las opciones se explican en el LEEME.
-- Se vuelve a leer al iniciar cada mision (no hace falta reiniciar DCS).
-- Puertos UDP locales: Export escucha en udp_port, el hook en udp_port + 200 y el control remoto de Touch Portal en
-- udp_port + 100. Varias instancias de DCS a la vez: cada una necesita su propio udp_port (p. ej. 47613 en la primera y
-- 47614 en la segunda: 47613/47713/47813 y 47614/47714/47814; 47713 / 47714 son los puertos por defecto del plugin).
return {
    enabled = true,
    device_patterns = { 'Controller' },   -- dispositivos usados por los ejes sin "device"
    active_layers = { 'CameraFree', 'CameraObject' },   -- capas de entrada en las que se mueve la camara
    external_views = true,   -- tambien en las vistas externas del avion propio (F2, F3...)
    external_min_distance = 12,   -- metros de la camara al avion propio a partir de los cuales cuenta como vista externa
    cockpit_release = true,   -- en la cabina (F1) el mod suelta sus ejes y botones para que los use DCS

    speed = { move = 160, turn = 50 },   -- metros/s y grados/s a fondo de eje
    smoothing = 0.15,   -- suavizado en segundos (0 = sin suavizado)
    deadzone = 0.01,   -- zona muerta (0..0.95)
    expo = 0.1,   -- curva: 0 = lineal, 1 = cubica

    axes = {
        forward = { src = 'JOY_Y', invert = true },
        right = { src = 'JOY_X', invert = false },
        up = { src = 'JOY_Z', invert = true, scale = 0.5 },
        tilt = { src = 'JOY_RY', invert = true },
        roll = { src = 'JOY_RZ', device = 'Saitek Pro', invert = false, deadzone = 0.05 },
        pan = { src = 'JOY_RX', invert = false },
        zoom = { src = 'JOY_X', device = 'Saitek Pro', invert = true, mode = 'unsigned', deadzone = 0, expo = 0, minus = { src = 'JOY_Y', device = 'Saitek Pro', mode = 'unsigned' } },
    },

    zoom = { mode = 'fov', fov_min = 3, fov_max = 140, fov_rate = 1 },

    -- botones opcionales (sin "button" la funcion esta desactivada)
    boost = {
        move = { button = { src = 'JOY_BTN5' }, factor = 0.25, toggle = true, ramp = 0.5 },
        turn = { button = { src = 'JOY_BTN6' }, factor = 0.12, toggle = true, ramp = 0.5 },
    },
    -- subir / bajar la velocidad base mientras vuelas (cada pulsacion multiplica o divide por step)
    speed_step = {
        move = { up = { src = 'JOY_BTN_POV1_U' }, down = { src = 'JOY_BTN_POV1_D' }, step = 1.25, min = 0.5, max = 500, repeat_delay = 0.4, repeat_rate = 8 },
        turn = { up = { src = 'JOY_BTN_POV1_R' }, down = { src = 'JOY_BTN_POV1_L' }, step = 1.25, min = 1, max = 120, repeat_delay = 0.4, repeat_rate = 8 },
    },
    level = { button = { src = 'JOY_BTN4' }, toggle = true, roll = true, pitch = false, rate = 90, smoothing = 0.2, in_object = true },
    -- seguimiento de objetivo: la camara apunta al avion mas cercano o al centro del grupo (radius = metros entre aviones del grupo)
    -- approach = segundos de prevision (se prefieren los que se acercan), switch_margin = % para cambiar de grupo, hop_hold = segundos del grupo elegido con avion siguiente
    track = { toggle = true, radius = 150, smoothing = 1, rate = 180, lead = 0.15, offset_max = 10, offset_return = 1.5, in_object = false, stabilize = 0, predict = true, approach = 4, switch_margin = 25, hop_hold = 10, compensate = 100, offset_frame = 80 },
    -- seguimiento fijo: se queda con el objetivo actual (o el elegido con avion siguiente / anterior)
    sticky = { button = { src = 'JOY_BTN3' }, toggle = true },
    autozoom = { toggle = true, auto = false, strength = 75, smoothing = 1, fit = 75 },   -- fit = % de la imagen que puede ocupar el grupo
    -- encuadre de grupo: interruptor propio para mantener todo el grupo en camara (el % es autozoom.fit); sin boton, desde Touch Portal
    group_fit = { toggle = true, auto = false },
    shake = { toggle = true, amplitude = 0.1, position = 0, frequency = 0.15, ramp = 2 },
    -- vista de avion: la camara libre (F11) sigue a un avion sin usar F2 (giro / cabeceo = orbitar, adelante = acercarse);
    -- sin boton, desde Touch Portal; avion siguiente / anterior pasan al grupo siguiente / anterior, a su lider;
    -- boton F2 = persecucion (marcadores de F11); boton de la vista de objeto = onboard: camaras fijas en el avion (sus marcadores,
    -- que los ejes mueven respecto al avion a onboard_speed m/s y onboard_turn grados/s); el boton F11 la apaga
    chase = { toggle = true, distance = 60, elevation = 8, azimuth = 180, frame = 'heading', lag = 0.6, stabilize = 0, predict = true, orbit_rate = 60, zoom_rate = 1, min_distance = 10, max_distance = 3000, onboard_speed = 5, onboard_turn = 45 },
    -- marcadores de camara (F11 y Object local camera): botones y duracion de la transicion (0 = instantanea)
    bookmarks = { duration = 5, native_gap = 0.2 },
    -- vistas (F2, Ctrl der.+F2, F11) y avion siguiente / anterior por nombre de grupo Prefijo-N; codes fuerza el codigo de comando de DCS
    views = { next_aircraft = { src = 'JOY_BTN2' }, prev_aircraft = { src = 'JOY_BTN1' }, aircraft_gap = 0.1 },
    -- transicion suave al cambiar entre F2, Ctrl der.+F2 y F11 (duration 0 = cambio instantaneo; max_distance = metros;
    -- duration_long = segundos en max_distance: los viajes de mas de 1 km tardan mas, hasta ese valor;
    -- look_origin = de F2 o Ctrl der.+F2 a F11, la camara viaja y llega mirando al avion o grupo de partida (y de F11 a
    -- Ctrl der.+F2 viaja mirando al avion de destino y al final gira al encuadre);
    -- track_origin = y al llegar activa el seguimiento de ese grupo)
    view_transition = { duration = 5, duration_long = 10, max_distance = 20000, look_origin = true, track_origin = true },
    -- varias instancias de DCS: boton que pasa el foco a la siguiente instancia (hace falta Camera6DOF-SwitchHelper.cmd en marcha; autostart = que lo lance DCS)
    instance = { switch = { src = 'JOY_BTN10' } },

    -- grabador (debug.record = true: graba cada mision en Logs\Camera6DOF_Rec_*.c6r; tambien desde Touch Portal)
    debug = { overlay = true, record = true, record_minutes = 10, record_radius = 20000 },

    apply_mode = 'export_frame',
    udp_port = 47613,
    send_hz = 120,
    watchdog = 1,
}
