-- Camera6DOF: idioma de los textos que ve el usuario (avisos en pantalla, aviso de DCS-Depth-of-Field y textos del estado para
-- Touch Portal). El mod los escribe en espanol y, si language no es 'es', se traducen aqui, en el momento de mostrarlos: una sola
-- tabla, sin tocar el codigo que los genera. Los logs no se traducen. Un texto que no este en la tabla sale en espanol.
-- Cada entrada: { patron de Lua (anclado al principio), sustitucion }; %1, %2... = lo capturado.
local M = {}

local T = {
    -- arranque y avisos del hook
    { '^Camera6DOF: AVISO de configuracion %(Config\\Camera6DOF%.lua%)%.', 'Camera6DOF: configuration WARNING (Config\\Camera6DOF.lua).' },
    { '^Camera6DOF: el motor del mod no ha arrancado: la camara no se movera%.\nMira Logs\\Camera6DOF_Hook%.log %(lineas "motor %(hook%)"%)%.',
      'Camera6DOF: the mod engine did not start: the camera will not move.\nSee Logs\\Camera6DOF_Hook.log (lines "motor (hook)").' },
    { '^Camera6DOF v(%S+) instalado: todavia no hay ningun eje asignado%.\nAbre Camera6DOF%-Configurador%.html %(Primeros pasos%), asigna los ejes, guarda y vuelve a cargar la mision%.',
      'Camera6DOF v%1 installed: no axis is assigned yet.\nOpen Camera6DOF-Configurador.html (First steps), assign the axes, save and load the mission again.' },
    { '^Camera6DOF v(%S+): no llegan datos de ningun mando de la configuracion %(no estan conectados o se llaman de otra forma%)%.\nRevisalos en Camera6DOF%-Configurador%.html %(Movimiento > Mandos%)%.',
      'Camera6DOF v%1: no data from any controller in the configuration (not connected, or named differently).\nCheck them in Camera6DOF-Configurador.html (Movement > Controllers).' },
    { '^Camera6DOF v(%S+) listo %(entrada OK%)%. Pulsa F11 para la camara libre%.', 'Camera6DOF v%1 ready (input OK). Press F11 for the free camera.' },
    { '^Camera6DOF v(%S+) listo %(entrada SIN DATOS%)%. Pulsa F11 para la camara libre%.', 'Camera6DOF v%1 ready (input: NO DATA). Press F11 for the free camera.' },
    { '^Camera6DOF: camara libre ACTIVA$', 'Camera6DOF: free camera ACTIVE' },
    { '^Camera6DOF: grabando %(Logs\\(.*)%)$', 'Camera6DOF: recording (Logs\\%1)' },
    { '^Camera6DOF: grabacion parada$', 'Camera6DOF: recording stopped' },
    { '^Camera6DOF: el vigilante de cambio de instancia no esta activo %(Camera6DOF%-SwitchHelper%.cmd%)$', 'Camera6DOF: the instance switch watcher is not running (Camera6DOF-SwitchHelper.cmd)' },
    { '^Camera6DOF: DCS limita el zoom a ([%d%.]+) grados %(View%.lua: ExternalViewAngleMin%)$', 'Camera6DOF: DCS limits the zoom to %1 degrees (View.lua: ExternalViewAngleMin)' },
    { '^Camera6DOF: no se encontro el comando de DCS para entrar en F11 %(mira Logs\\Camera6DOF_Commands%.log%)$', 'Camera6DOF: the DCS command to enter F11 was not found (see Logs\\Camera6DOF_Commands.log)' },
    { '^Camera6DOF: no hay aviones en la mision$', 'Camera6DOF: there are no aircraft in the mission' },
    -- velocidades y seguimiento
    { '^Velocidad de traslacion: ([%d%.]+) m/s %(x([%d%.]+)%)$', 'Translation speed: %1 m/s (x%2)' },
    { '^Velocidad de giro: ([%d%.]+) grados/s %(x([%d%.]+)%)$', 'Turn speed: %1 deg/s (x%2)' },
    { '^Velocidades: ([%d%.]+) m/s, ([%d%.]+) grados/s$', 'Speeds: %1 m/s, %2 deg/s' },
    { '^Seguimiento fijo: ACTIVADO$', 'Locked tracking: ON' },
    { '^Seguimiento fijo: desactivado$', 'Locked tracking: off' },
    -- vista de avion
    { '^Orbita libre de grupo: ', 'Group free orbit: ' },
    { '^Orbita libre: ', 'Free orbit: ' },
    { '^Orbita de grupo: ', 'Group orbit: ' },
    { '^Vista de avion: solo en la camara libre %(F11%)$', 'Aircraft view: only in the free camera (F11)' },
    { '^Vista de avion: ', 'Aircraft view: ' },
    { '^No encuentro el avion de la vista de avion$', 'Cannot find the aircraft of the aircraft view' },
    { '^No encuentro el avion que sigue la camara$', 'Cannot find the aircraft the camera follows' },
    { '^Grupo (%d+)/(%d+): ', 'Group %1/%2: ' },
    { '^No hay otro grupo de aviones$', 'There is no other aircraft group' },
    { '^Onboard: (.*) no tiene camaras guardadas; colocala con los ejes y guardala con guardar marcador$', 'Onboard: %1 has no saved cameras; place it with the axes and save it with save bookmark' },
    -- modo cabina
    { '^Camera6DOF: modo cabina apagado$', 'Camera6DOF: cockpit mode off' },
    { '^Camera6DOF: modo cabina no disponible %(faltan los comandos del head tracker%)$', 'Camera6DOF: cockpit mode not available (head tracker commands missing)' },
    { '^Camera6DOF: modo cabina %(los ejes mueven la camara%)$', 'Camera6DOF: cockpit mode (the axes move the camera)' },
    { '^Camera6DOF: modo cabina: no se encontro la cabina %(en multijugador, solo la de tu avion%)$', 'Camera6DOF: cockpit mode: cockpit not found (in multiplayer, only your own aircraft)' },
    -- marcadores
    { '^Marcador (%d+) guardado: ', 'Bookmark %1 saved: ' },
    { '^Marcador (%d+)/(%d+): ', 'Bookmark %1/%2: ' },
    { '^Marcador borrado: (.*) %(quedan (%d+)%)$', 'Bookmark deleted: %1 (%2 left)' },
    { '^No hay marcadores guardados$', 'There are no saved bookmarks' },
    { '^Ningun marcador seleccionado: ve a uno con siguiente/anterior para borrarlo$', 'No bookmark selected: go to one with next/previous to delete it' },
    { '^Marcadores: no se puede leer la camara$', 'Bookmarks: the camera cannot be read' },
    { '^Los marcadores solo funcionan en la camara libre %(F11%)$', 'Bookmarks only work in the free camera (F11)' },
    { '^Marcadores: no se puede leer o escribir el archivo %(mira el log%)$', 'Bookmarks: the file cannot be read or written (see the log)' },
    { '^No hay ningun marcador a menos de 1 m de la camara: ve a uno con siguiente/anterior para borrarlo$', 'There is no bookmark within 1 m of the camera: go to one with next/previous to delete it' },
    { '^No existe el marcador (%d+) %(hay (%d+)%)$', 'Bookmark %1 does not exist (there are %2)' },
    { '^Marcador (%d+)$', 'Bookmark %1' },
    -- recorridos
    { '^Recorridos: los keyframes se anaden en la camara libre %(F11%)$', 'Routes: keyframes are added in the free camera (F11)' },
    { '^Recorridos: apaga la vista de avion para anadir keyframes %(se guardan fijos en el mapa%)$', 'Routes: turn the aircraft view off to add keyframes (they are saved fixed on the map)' },
    { '^Recorridos: los keyframes se editan en la camara libre %(F11%), sin la vista de avion$', 'Routes: keyframes are edited in the free camera (F11), without the aircraft view' },
    { '^Recorridos: los keyframes se editan en la camara libre %(F11%)$', 'Routes: keyframes are edited in the free camera (F11)' },
    { '^Recorridos: no se puede leer la camara$', 'Routes: the camera cannot be read' },
    { '^Recorridos: no se puede escribir el archivo %(mira el log%)$', 'Routes: the file cannot be written (see the log)' },
    { '^Recorridos: no se puede leer el archivo %(mira el log%)$', 'Routes: the file cannot be read (see the log)' },
    { '^Recorridos: el recorrido elegido no tiene keyframes$', 'Routes: the chosen route has no keyframes' },
    { '^(.*): keyframe (%d+)/(%d+) elegido$', '%1: keyframe %2/%3 chosen' },
    { '^Recorrido parado$', 'Route stopped' },
    { '^No existe el recorrido (%d+) %(hay (%d+)%)$', 'Route %1 does not exist (there are %2)' },
    { '^No hay recorridos: crea uno con Anadir keyframe o Nuevo recorrido$', 'There are no routes: create one with Add keyframe or New route' },
    { '^No hay recorridos: crea uno con Anadir keyframe$', 'There are no routes: create one with Add keyframe' },
    { '^Recorrido (%d+)/(%d+): (.*), keyframe (%d+)/(%d+)$', 'Route %1/%2: %3, keyframe %4/%5' },
    { '^Recorrido (%d+)/(%d+): (.*) %(sin keyframes%)$', 'Route %1/%2: %3 (no keyframes)' },
    { '^Recorrido (%d+)/(%d+): (.*) elegido; no existe el keyframe (%d+) %(hay (%d+)%)$', 'Route %1/%2: %3 chosen; keyframe %4 does not exist (there are %5)' },
    { '^Recorrido (%d+)/(%d+): (.*) %((%d+) keyframes, bucle%)$', 'Route %1/%2: %3 (%4 keyframes, loop)' },
    { '^Recorrido (%d+)/(%d+): ', 'Route %1/%2: ' },
    { '^Recorrido (.*): no tiene keyframes %(anadelos con Anadir keyframe%)$', 'Route %1: it has no keyframes (add them with Add keyframe)' },
    { '^(.*) %((%d+)/(%d+)%): nuevo, sin keyframes$', '%1 (%2/%3): new, no keyframes' },
    { '^(.*): keyframe (%d+) anadido %(viaje inicial ([%d%.eE%+%-]+) s%)$', '%1: keyframe %2 added (initial travel %3 s)' },
    { '^(.*): keyframe (%d+) anadido %(([%d%.eE%+%-]+) m/s%)$', '%1: keyframe %2 added (%3 m/s)' },
    { '^(.*): no existe el keyframe (%d+) %(hay (%d+)%)$', '%1: keyframe %2 does not exist (there are %3)' },
    { '^(.*): keyframe (%d+)/(%d+) sustituido$', '%1: keyframe %2/%3 replaced' },
    { '^(.*): keyframe (%d+)/(%d+) insertado %(([%d%.eE%+%-]+) m/s%)$', '%1: keyframe %2/%3 inserted (%4 m/s)' },
    { '^(.*): no hay keyframe elegido %(elige uno con las flechas%)$', '%1: no keyframe chosen (choose one with the arrows)' },
    { '^(.*): el keyframe 1 es el inicio: no tiene tramo %(su tiempo es el del viaje inicial%)$', '%1: keyframe 1 is the start: it has no leg (its time is the initial travel)' },
    { '^(.*): tramo al keyframe (%d+): ([%d%.eE%+%-]+) m/s$', '%1: leg to keyframe %2: %3 m/s' },
    { '^(.*): keyframe (%d+) borrado %(quedan (%d+)%)$', '%1: keyframe %2 deleted (%3 left)' },
    { '^(.*): ultimo keyframe borrado %(quedan (%d+)%)$', '%1: last keyframe deleted (%2 left)' },
    { '^(.*): no hay keyframe actual %(ve a uno con Keyframe siguiente / anterior%)$', '%1: there is no current keyframe (go to one with Next / Previous keyframe)' },
    { '^(.*): no tiene keyframes$', '%1: it has no keyframes' },
    { '^(.*): bucle encendido$', '%1: loop on' },
    { '^(.*): bucle apagado$', '%1: loop off' },
    -- profundidad de campo
    { '^Profundidad de campo: DCS%-Depth%-of%-Field no esta instalado$', 'Depth of field: DCS-Depth-of-Field is not installed' },
    { '^Profundidad de campo: encendida$', 'Depth of field: on' },
    { '^Profundidad de campo: apagada$', 'Depth of field: off' },
    { '^Aviso en pantalla: encendido$', 'On-screen notice: on' },
    { '^Aviso en pantalla: apagado$', 'On-screen notice: off' },
    { '^Enfoque automatico: ', 'Autofocus: ' },
    { '^Diafragma elegido: ', 'Aperture chosen: ' },
    { '^Diafragma: ', 'Aperture: ' },
    { '^Lente elegida: ', 'Lens chosen: ' },
    { '^Lente: ', 'Lens: ' },
    { '^Foco elegido: Automatico', 'Focus chosen: Automatic' },
    { '^Foco elegido: ', 'Focus chosen: ' },
    { '^Foco tomado: ', 'Focus taken: ' },
    { '^Foco: automatico$', 'Focus: automatic' },
    { '^Foco: punto en (.*)$', 'Focus: point on %1' },
    { '^Foco: punto fijo', 'Focus: fixed point' },
    { '^Punto: no hay nada en el centro$', 'Point: nothing at the centre' },
    { '^Punto: no se ha podido leer la distancia$', 'Point: could not read the distance' },
    { '^Punto: hace falta DCS%-Depth%-of%-Field 0%.11%.0 o posterior$', 'Point: DCS-Depth-of-Field 0.11.0 or later is needed' },
    { '^Punto en (.*)$', 'Point on %1' },
    { '^Punto fijo$', 'Fixed point' },
    { '^Foco: (.*) %(siguiendo%)$', 'Focus: %1 (following)' },
    { '^Foco: ', 'Focus: ' },
    { '^Seguir al objetivo: si$', 'Follow the target: yes' },
    { '^Seguir al objetivo: no$', 'Follow the target: no' },
    -- nombres sueltos del estado para Touch Portal
    { '^Automatico$', 'Automatic' },
    { '^sin vistas$', 'no views' },
}

M.lang = 'en'
function M.set(lang) M.lang = (lang == 'es') and 'es' or 'en' end
-- Traduce un texto (o lo deja igual si el idioma es el espanol o no esta en la tabla)
-- El indicador de depuracion (debug.overlay) es un bloque de datos con unas pocas palabras: se cambian una a una
local DBG = {
    { 'camara libre ACTIVA', 'free camera ACTIVE' }, { '\nentrada ', '\ninput ' }, { ' | env ', ' | sent ' }, { 'motor OK', 'engine OK' },
    { 'motor parado', 'engine stopped' }, { '\nvel x', '\nspeed x' }, { ' giro x', ' turn x' }, { ' | NIVELADO', ' | LEVEL' },
    { ' | SEGUIMIENTO FIJO', ' | LOCKED TRACKING' }, { ' | SEGUIMIENTO', ' | TRACKING' }, { ' | ENCUADRE', ' | FRAMING' }, { ' | EN MANO', ' | HANDHELD' },
}
local function trDebug(text)
    for i = 1, #DBG do
        local a, b = text:find(DBG[i][1], 1, true)
        if a then text = text:sub(1, a - 1) .. DBG[i][2] .. text:sub(b + 1) end
    end
    return text
end
function M.tr(text)
    if M.lang == 'es' or type(text) ~= 'string' or text == '' then return text end
    if text:sub(1, 12) == 'Camera6DOF [' then return trDebug(text) end
    for i = 1, #T do
        local out, n = text:gsub(T[i][1], T[i][2], 1)
        if n > 0 then return out end
    end
    return text
end
M.table = T
return M
