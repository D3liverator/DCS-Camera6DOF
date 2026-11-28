-- Camera6DOF v0.46.0 - configuracion (Saved Games\DCS\Config\Camera6DOF.lua; la de partida: sin ejes ni botones, que se asignan con Camera6DOF-Configurador.html)
-- Se vuelve a leer al iniciar cada mision (no hace falta reiniciar DCS).
return {
    enabled = true,
    language = 'en',   -- idioma de los avisos en pantalla y de los textos para Touch Portal: 'en' (ingles) o 'es' (espanol)
    device_patterns = {},   -- dispositivos usados por los ejes sin "device"
    cockpit_release = true,   -- fuera de F11 (cabina, vistas de DCS, mapa) el mod suelta sus ejes y botones para que los use DCS

    speed = { move = 160, turn = 55 },   -- metros/s y grados/s a fondo de eje
    smoothing = 0.15,   -- suavizado en segundos (0 = sin suavizado)
    deadzone = 0.01,   -- zona muerta (0..0.95)
    expo = 0.1,   -- curva: 0 = lineal, 1 = cubica
    axis_release = 1,   -- s sin valores nuevos de un eje desviado: se suelta (DCS a veces no manda la vuelta al centro; 0 = nunca)
    input_source = 'auto',   -- lectura de los mandos: 'auto' = directa (c6input.dll) en cuanto se comprueba cada eje; 'compare' = por DCS y la directa solo se compara en el log; 'dcs' = solo DCS

    axes = {
    },

    zoom = { mode = 'fov', fov_min = 3, fov_max = 140, fov_rate = 1 },

    -- botones opcionales (sin "button" la funcion esta desactivada)
    boost = {
        move = { factor = 0.25, toggle = true, ramp = 0.5 },
        turn = { factor = 0.12, toggle = true, ramp = 0.5 },
    },
    -- subir / bajar la velocidad base mientras vuelas (cada pulsacion multiplica o divide por step)
    speed_step = {
        move = { step = 1.25, min = 0.5, max = 500, repeat_delay = 0.4, repeat_rate = 8 },
        turn = { step = 1.25, min = 1, max = 120, repeat_delay = 0.4, repeat_rate = 8 },
    },
    level = { toggle = true, roll = true, pitch = false, rate = 90, smoothing = 0.2, vertical_off = 88.5, vertical_on = 80 },
    -- seguimiento de objetivo: la camara apunta al avion mas cercano o al centro del grupo (radius = metros entre aviones del grupo)
    -- approach = segundos de prevision (se prefieren los que se acercan), switch_margin = % para cambiar de grupo, hop_hold = segundos del grupo elegido con avion siguiente, regroup = segundos de la transicion cuando el grupo cambia
    track = { toggle = true, radius = 150, smoothing = 1, rate = 180, lead = 0.15, offset_max = 10, offset_return = 1.5, stabilize = 0, approach = 4, switch_margin = 25, hop_hold = 10, regroup = 3, compensate = 100, offset_frame = 80 },
    -- seguimiento fijo: se queda con el objetivo actual (o el elegido con avion siguiente / anterior)
    sticky = { toggle = true },
    autozoom = { toggle = true, auto = false, strength = 75, smoothing = 1, fit = 75 },
    group_fit = { toggle = true, auto = false },
    shake = { toggle = true, amplitude = 0.1, position = 0, frequency = 0.15, ramp = 2, onboard_gain = 0.6, onboard_frequency = 2.5, onboard_damping = 0.3 },
    -- vista de avion: la camara libre (F11) sigue a un avion sin usar F2 (giro / cabeceo = orbitar, adelante = acercarse)
    chase = { toggle = true, distance = 60, elevation = 8, azimuth = 180, frame = 'heading', lag = 0.6, orbit_rate = 60, zoom_rate = 1, min_distance = 10, max_distance = 3000, onboard_speed = 5, onboard_turn = 45, speed_blend = 3 },
    -- marcadores de camara (F11 y vista de avion onboard): botones y duracion del viaje (0 = instantaneo); route_time / route_speed / route_blend = recorridos: segundos (viaje inicial) y m/s de cada keyframe nuevo y segundos de la transicion
    bookmarks = { duration = 10, route_time = 5, route_speed = 30, route_blend = 3 },
    -- botones de vista: f2 = vista de avion en persecucion, object = onboard, free = F11 (apaga la vista de avion), avion siguiente / anterior;
    -- codes = { free = n } fuerza el codigo de comando de DCS para entrar en F11
    views = { cockpit_exit = true },
    -- viaje al encender la vista de avion o cambiar de avion (duration 0 = salto instantaneo; max_distance = metros;
    -- duration_long = segundos en max_distance: los viajes de mas de 1 km tardan mas, hasta ese valor)
    view_transition = { duration = 10, duration_long = 15, max_distance = 20000 },
    -- varias instancias de DCS: boton que pasa el foco a la siguiente instancia (hace falta Camera6DOF-SwitchHelper.cmd en marcha; autostart = que lo lance DCS)
    instance = {},
    -- botones para Touch Portal (b1..b8): al pulsarlos el plugin dispara su evento Controller button (acciones de Touch Portal, OBS...)
    tp_buttons = {},

    debug = { overlay = false, timing = false, record = false, record_minutes = 10, record_radius = 20000, record_keep = 10 },

    udp_port = 47613,
}
