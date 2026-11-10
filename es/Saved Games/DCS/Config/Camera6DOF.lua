-- Camera6DOF v0.13.1 - configuracion (Saved Games\DCS\Config\Camera6DOF.lua)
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
    cockpit_release = true,   -- fuera de F11 (cabina, vistas de DCS, mapa) el mod suelta sus ejes y botones para que los use DCS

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
    level = { button = { src = 'JOY_BTN4' }, toggle = true, roll = true, pitch = false, rate = 90, smoothing = 0.2 },
    -- seguimiento de objetivo: la camara apunta al avion mas cercano o al centro del grupo (radius = metros entre aviones del grupo)
    -- approach = segundos de prevision (se prefieren los que se acercan), switch_margin = % para cambiar de grupo, hop_hold = segundos del grupo elegido con avion siguiente
    track = { toggle = true, radius = 150, smoothing = 1, rate = 180, lead = 0.15, offset_max = 10, offset_return = 1.5, stabilize = 0, predict = true, approach = 4, switch_margin = 25, hop_hold = 10, compensate = 100, offset_frame = 80 },
    -- seguimiento fijo: se queda con el objetivo actual (o el elegido con avion siguiente / anterior)
    sticky = { button = { src = 'JOY_BTN3' }, toggle = true },
    autozoom = { toggle = true, auto = false, strength = 75, smoothing = 1, fit = 75 },   -- fit = % de la imagen que puede ocupar el grupo
    -- encuadre de grupo: interruptor propio para mantener todo el grupo en camara (el % es autozoom.fit); sin boton, desde Touch Portal
    group_fit = { toggle = true, auto = false },
    shake = { toggle = true, amplitude = 0.1, position = 0, frequency = 0.15, ramp = 2, onboard_gain = 0.6, onboard_frequency = 2.5, onboard_damping = 0.3 },
    -- vista de avion: la camara libre (F11) sigue a un avion sin usar F2 (giro / cabeceo = orbitar, adelante = acercarse);
    -- sin boton, desde Touch Portal; avion siguiente / anterior pasan al grupo siguiente / anterior, a su lider;
    -- boton F2 = persecucion (marcadores de F11); boton de la vista de objeto = onboard: camaras fijas en el avion (sus marcadores,
    -- que los ejes mueven respecto al avion a onboard_speed m/s y onboard_turn grados/s); el boton F11 la apaga;
    -- hook_onboard (experimental): la camara onboard la pone el hook tras el paso de la simulacion, pegada al avion
    chase = { toggle = true, distance = 60, elevation = 8, azimuth = 180, frame = 'heading', lag = 0.6, orbit_rate = 60, zoom_rate = 1, min_distance = 10, max_distance = 3000, onboard_speed = 5, onboard_turn = 45, hook_onboard = true },
    -- marcadores de camara (F11 y vista de avion onboard): botones y duracion del viaje (0 = instantaneo)
    bookmarks = { duration = 5 },
    -- botones de vista: f2 = vista de avion en persecucion, object = onboard, free = F11 (apaga la vista de avion), avion siguiente /
    -- anterior (en F11, salto de grupo; con la vista de avion, al lider del grupo siguiente / anterior); codes = { free = n } fuerza el
    -- codigo de comando de DCS para entrar en F11
    views = { buttons = 'select', next_aircraft = { src = 'JOY_BTN2' }, prev_aircraft = { src = 'JOY_BTN1' } },
    -- viaje al encender la vista de avion o cambiar de avion (duration 0 = salto instantaneo; max_distance = metros;
    -- duration_long = segundos en max_distance: los viajes de mas de 1 km tardan mas, hasta ese valor)
    view_transition = { duration = 5, duration_long = 10, max_distance = 20000 },
    -- varias instancias de DCS: boton que pasa el foco a la siguiente instancia (hace falta Camera6DOF-SwitchHelper.cmd en marcha; autostart = que lo lance DCS)
    instance = { switch = { src = 'JOY_BTN10' } },

    -- grabador (debug.record = true: graba cada mision en Logs\Camera6DOF_Rec_*.c6r; tambien desde Touch Portal)
    debug = { overlay = true, record = true, record_minutes = 10, record_radius = 20000, record_keep = 10 },

    apply_mode = 'export_frame',
    udp_port = 47613,
    send_hz = 120,
    watchdog = 1,
}
