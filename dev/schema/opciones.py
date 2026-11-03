# -*- coding: utf-8 -*-
# Esquema unico de las opciones de Config\Camera6DOF.lua (fase 2 de la refactorizacion).
#
# De aqui salen (con `python3 dev/schema/build.py`):
#   - las reglas de saneado de shared.lua (bloque entre marcas ESQUEMA; las aplica sanitize() con applyRules),
#   - dev/configurador/src/schema_gen.js: DEFAULTS (= Config/Camera6DOF.lua del paquete), RULES (los mismos limites para la
#     normalizacion del configurador), ORDER (orden de las claves en toLua) y KNOWN_KEYS,
#   - la tabla «Referencia de opciones» del LEEME (entre marcas).
# Los VALORES no estan aqui: son los del Config/Camera6DOF.lua del paquete (la configuracion real del usuario). 'd' es solo el
# valor de seguridad que usa el mod si falta la opcion o no es valida.
#
# Cada opcion: p = ruta, t = tipo, d = valor de seguridad, lo / hi = limites, v = valores admitidos (enum), legacy = valores
# que el mod sigue aceptando pero el configurador ya no ofrece, dref = ruta cuyo valor (ya saneado) es el de seguridad,
# txt = que hace (LEEME).
# Tipos:
#   num     numero entre lo y hi (si no es numero: d)
#   int     igual, redondeado hacia abajo
#   bool    d = true: solo false lo desactiva; d = false: solo true lo activa
#   enum    uno de v (si no: d)
#   button  { src = 'JOY_BTNn', device = 'fragmento', shift = true }; sin src valido se quita (funcion desactivada);
#           shift = true: solo con el boton shift pulsado
#   custom  lo trata codigo escrito a mano en sanitize() / mergeConfig() (listas, ejes, puertos derivados...); aqui solo
#           figura para el orden, la lista de claves y el LEEME
#   removed opcion antigua: se borra
# extra = True: el configurador no la edita (la conserva tal cual en «opciones que el configurador no conoce»).

OPCIONES = [
    # --- generales ---
    dict(p='enabled', t='bool', d=True, txt='Activa el mod (`false` lo desactiva sin desinstalarlo)'),
    dict(p='device_patterns', t='custom', txt='Fragmentos del nombre de los dispositivos que usan los ejes sin `device` (lista vacía = cualquier mando)'),
    dict(p='active_layers', t='custom', txt='Capas de entrada de DCS en las que se mueve la cámara (lista vacía = solo `CameraFree`)'),
    dict(p='external_views', t='bool', d=True, txt='Mueve la cámara también en las vistas externas del avión propio (F2, F3…)'),
    dict(p='external_min_distance', t='num', d=12, lo=3, hi=500, txt='Metros de la cámara al avión propio a partir de los cuales cuenta como vista externa (por debajo, cabina F1)'),
    dict(p='cockpit_release', t='bool', d=False, txt='En la cabina (F1) el mod suelta sus ejes y botones para que los use DCS (sus botones no actúan allí; Touch Portal sí)'),
    dict(p='shift', t='button', txt='Botón shift: mientras se mantiene, los botones y ejes con `shift = true` sustituyen a los normales del mismo control'),
    dict(p='apply_mode', t='enum', d='export_frame', v=['export_frame', 'direct'], txt='`direct` aplica el movimiento en cuanto llega cada orden; `export_frame`, una vez por fotograma'),
    dict(p='bridge', t='removed', txt='Opción antigua (v0.3.x): desde v0.4.0 el canal entre hook y Export es siempre UDP local'),
    dict(p='udp_port', t='int', d=47613, lo=1024, hi=65535, txt='Puerto UDP local de Export (el hook usa +200 y el control remoto +100); cada instancia de DCS necesita el suyo'),
    dict(p='send_hz', t='num', d=30, lo=1, hi=120, txt='Órdenes por segundo del hook a Export'),
    dict(p='watchdog', t='num', d=0.35, lo=0.1, hi=5, txt='Segundos sin órdenes tras los que la cámara se detiene sola (nunca menos de 2,5 / `send_hz`)'),
    # --- movimiento ---
    dict(p='smoothing', t='num', d=0.15, lo=0, hi=5, txt='Suavizado del movimiento en segundos (0 = sin suavizado)'),
    dict(p='deadzone', t='num', d=0.01, lo=0, hi=0.95, txt='Zona muerta de los ejes'),
    dict(p='expo', t='num', d=0.2, lo=-1, hi=1, txt='Curva de los ejes: 0 lineal; positivo = más fino cerca del centro (1 = cúbica); negativo = más sensible'),
    dict(p='speed.move', t='num', d=20, lo=0, hi=100000, txt='Velocidad de traslación con el eje a fondo (m/s)'),
    dict(p='speed.turn', t='num', d=40, lo=0, hi=3600, txt='Velocidad de giro con el eje a fondo (°/s)'),
    dict(p='axes', t='custom', txt='Ejes por movimiento (`forward`, `right`, `up`, `tilt`, `roll`, `pan`, `zoom`): `src`, `device`, `invert`, `mode`, `scale` (−100 a 100), `deadzone`, `expo`, `minus`'),
    # --- zoom ---
    dict(p='zoom.mode', t='enum', d='fov', v=['fov', 'off'], txt='`fov` = el eje cambia el campo de visión real; `off` = sin zoom (los modos antiguos `auto`, `keys` y `axis` se quitaron en la v0.6.3 y pasan a `fov`)'),
    dict(p='zoom.fov_min', t='num', d=5, lo=3, hi=139, txt='FOV mínimo en grados (DCS no baja de 3)'),
    dict(p='zoom.fov_max', t='num', d=120, lo=4, hi=140, txt='FOV máximo en grados (si no es mayor que `fov_min`, se usan 5 y 120)'),
    dict(p='zoom.fov_rate', t='num', d=1, lo=0.05, hi=10, txt='Velocidad del zoom: a fondo, el FOV se divide por e cada 1/`fov_rate` segundos'),
    dict(p='zoom.set', t='removed', txt='Opción de los modos de zoom por teclas / eje de DCS (quitados en la v0.6.3)'),
    dict(p='zoom.threshold', t='removed', txt='Opción de los modos de zoom por teclas / eje de DCS (quitados en la v0.6.3)'),
    dict(p='zoom.proportional', t='removed', txt='Opción de los modos de zoom por teclas / eje de DCS (quitados en la v0.6.3)'),
    dict(p='zoom.period', t='removed', txt='Opción de los modos de zoom por teclas / eje de DCS (quitados en la v0.6.3)'),
    dict(p='zoom.axis_mode', t='removed', txt='Opción de los modos de zoom por teclas / eje de DCS (quitados en la v0.6.3)'),
    dict(p='zoom.rate', t='removed', txt='Opción de los modos de zoom por teclas / eje de DCS (quitados en la v0.6.3)'),
    dict(p='zoom.axis_symbol', t='removed', txt='Opción de los modos de zoom por teclas / eje de DCS (quitados en la v0.6.3)'),
    dict(p='zoom.axis_action', t='removed', txt='Opción de los modos de zoom por teclas / eje de DCS (quitados en la v0.6.3)'),
    dict(p='zoom.dump', t='removed', txt='Opción de los modos de zoom por teclas / eje de DCS (quitados en la v0.6.3)'),
    dict(p='zoom.in_cmd', t='removed', txt='Opción de los modos de zoom por teclas / eje de DCS (quitados en la v0.6.3)'),
    dict(p='zoom.out_cmd', t='removed', txt='Opción de los modos de zoom por teclas / eje de DCS (quitados en la v0.6.3)'),
    # --- botones ---
    dict(p='boost.move.button', t='button', txt='Botón del multiplicador de velocidad de traslación'),
    dict(p='boost.move.factor', t='num', d=3, lo=0.05, hi=20, txt='Multiplicador (menor que 1 = modo lento)'),
    dict(p='boost.move.toggle', t='bool', d=False, txt='Un pulso activa y otro desactiva (si no, solo mientras se mantiene)'),
    dict(p='boost.move.ramp', t='num', d=0.5, lo=0, hi=10, txt='Segundos de transición'),
    dict(p='boost.turn.button', t='button', txt='Botón del multiplicador de velocidad de giro'),
    dict(p='boost.turn.factor', t='num', d=2, lo=0.05, hi=20, txt='Multiplicador (menor que 1 = modo lento)'),
    dict(p='boost.turn.toggle', t='bool', d=False, txt='Un pulso activa y otro desactiva'),
    dict(p='boost.turn.ramp', t='num', d=0.5, lo=0, hi=10, txt='Segundos de transición'),
    dict(p='speed_step.move.up', t='button', txt='Botón que sube la velocidad base de traslación'),
    dict(p='speed_step.move.down', t='button', txt='Botón que la baja'),
    dict(p='speed_step.move.step', t='num', d=1.25, lo=1.01, hi=4, txt='Cada pulsación multiplica o divide por este valor'),
    dict(p='speed_step.move.min', t='num', d=0.5, lo=0.01, hi=100000, txt='Velocidad mínima (m/s)'),
    dict(p='speed_step.move.max', t='num', d=5000, lo=0.01, hi=100000, txt='Velocidad máxima (m/s)'),
    dict(p='speed_step.move.repeat_delay', t='num', d=0.4, lo=0.1, hi=2, txt='Segundos manteniendo el botón hasta que se repite'),
    dict(p='speed_step.move.repeat_rate', t='num', d=8, lo=0, hi=30, txt='Repeticiones por segundo (0 = sin repetición)'),
    dict(p='speed_step.turn.up', t='button', txt='Botón que sube la velocidad base de giro'),
    dict(p='speed_step.turn.down', t='button', txt='Botón que la baja'),
    dict(p='speed_step.turn.step', t='num', d=1.25, lo=1.01, hi=4, txt='Cada pulsación multiplica o divide por este valor'),
    dict(p='speed_step.turn.min', t='num', d=1, lo=0.01, hi=100000, txt='Velocidad mínima (°/s)'),
    dict(p='speed_step.turn.max', t='num', d=360, lo=0.01, hi=100000, txt='Velocidad máxima (°/s)'),
    dict(p='speed_step.turn.repeat_delay', t='num', d=0.4, lo=0.1, hi=2, txt='Segundos manteniendo el botón hasta que se repite'),
    dict(p='speed_step.turn.repeat_rate', t='num', d=8, lo=0, hi=30, txt='Repeticiones por segundo (0 = sin repetición)'),
    dict(p='level.button', t='button', txt='Botón de nivelar con el horizonte'),
    dict(p='level.toggle', t='bool', d=True, txt='Un pulso activa y otro desactiva'),
    dict(p='level.roll', t='bool', d=True, txt='Lleva el alabeo a 0 (si `roll` y `pitch` son false, se usa `roll`)'),
    dict(p='level.pitch', t='bool', d=False, txt='Lleva también el cabeceo a 0'),
    dict(p='level.rate', t='num', d=90, lo=5, hi=720, txt='Giro máximo al nivelar (°/s)'),
    dict(p='level.smoothing', t='num', d=0.3, lo=0, hi=5, txt='Segundos de suavizado al empezar y al terminar'),
    dict(p='level.in_object', t='bool', d=False, txt='También en la vista de objeto (F4 / Ctrl der.+F2)'),
    # --- seguimiento ---
    dict(p='track.button', t='button', txt='Botón del seguimiento de objetivo'),
    dict(p='track.toggle', t='bool', d=True, txt='Un pulso activa y otro desactiva'),
    dict(p='track.radius', t='num', d=100, lo=20, hi=5000, txt='Metros entre aviones para contar como el mismo grupo'),
    dict(p='track.smoothing', t='num', d=0.25, lo=0, hi=3, txt='Segundos de amortiguación del giro hacia el objetivo (0 = de golpe)'),
    dict(p='track.rate', t='num', d=180, lo=5, hi=720, txt='Giro máximo (°/s)'),
    dict(p='track.lead', t='num', d=0, lo=0, hi=2, txt='Anticipación (s): apunta a donde estará el objetivo'),
    dict(p='track.offset_max', t='num', d=30, lo=0, hi=90, txt='Desplazamiento manual máximo del encuadre en grados (con `offset_frame = 0`)'),
    dict(p='track.offset_return', t='num', d=1.5, lo=0, hi=10, txt='Segundos en que vuelve el desplazamiento manual al soltar (0 = se queda)'),
    dict(p='track.in_object', t='bool', d=False, txt='También en la vista de objeto (F4 / Ctrl der.+F2)'),
    dict(p='track.stabilize', t='num', d=0.2, lo=0, hi=2, txt='Estabilización de la posición del objetivo (s)'),
    dict(p='track.approach', t='num', d=4, lo=0, hi=15, txt='Segundos de previsión al elegir objetivo (se prefieren los que se acercan)'),
    dict(p='track.switch_margin', t='num', d=25, lo=0, hi=90, txt='% más cerca que tiene que estar otro grupo para cambiar'),
    dict(p='track.hop_hold', t='num', d=10, lo=0, hi=600, txt='Segundos que dura el grupo elegido con «avión siguiente» (0 = hasta apagar)'),
    dict(p='track.compensate', t='num', d=100, lo=0, hi=100, txt='Compensación del retraso del giro (%)'),
    dict(p='track.offset_frame', t='num', d=60, lo=0, hi=100, txt='Límite del desplazamiento manual en % de la imagen (0 = usar `offset_max`)'),
    dict(p='sticky.button', t='button', txt='Botón del seguimiento fijo (se queda con el objetivo actual)'),
    dict(p='sticky.toggle', t='bool', d=True, txt='Un pulso activa y otro desactiva'),
    dict(p='autozoom.button', t='button', txt='Botón del zoom automático (con seguimiento)'),
    dict(p='autozoom.toggle', t='bool', d=True, txt='Un pulso activa y otro desactiva'),
    dict(p='autozoom.auto', t='bool', d=False, txt='Activo siempre que haya seguimiento, sin botón'),
    dict(p='autozoom.strength', t='num', d=50, lo=0, hi=100, txt='% de efecto: 100 = el objetivo ocupa siempre lo mismo en pantalla'),
    dict(p='autozoom.smoothing', t='num', d=1, lo=0, hi=10, txt='Segundos de suavizado'),
    dict(p='autozoom.fit', t='num', d=75, lo=0, hi=100, txt='% de la imagen que puede ocupar el grupo con el encuadre de grupo (0 = sin límite)'),
    dict(p='group_fit.button', t='button', txt='Botón del encuadre de grupo (con seguimiento)'),
    dict(p='group_fit.toggle', t='bool', d=True, txt='Un pulso activa y otro desactiva'),
    dict(p='group_fit.auto', t='bool', d=False, txt='Activo siempre que haya seguimiento, sin botón'),
    dict(p='shake.button', t='button', txt='Botón de la cámara en mano'),
    dict(p='shake.toggle', t='bool', d=True, txt='Un pulso activa y otro desactiva'),
    dict(p='shake.amplitude', t='num', d=0.4, lo=0, hi=10, txt='Grados de balanceo'),
    dict(p='shake.position', t='num', d=0.1, lo=0, hi=10, txt='Metros de vaivén'),
    dict(p='shake.frequency', t='num', d=0.4, lo=0.02, hi=5, txt='Ritmo (Hz)'),
    dict(p='shake.ramp', t='num', d=1, lo=0, hi=10, txt='Segundos de entrada y salida'),
    # --- marcadores y vistas ---
    dict(p='bookmarks.save', t='button', txt='Botón de guardar marcador'),
    dict(p='bookmarks.next', t='button', txt='Botón de marcador siguiente'),
    dict(p='bookmarks.prev', t='button', txt='Botón de marcador anterior'),
    dict(p='bookmarks.delete', t='button', txt='Botón de borrar el marcador actual'),
    dict(p='bookmarks.duration', t='num', d=1, lo=0, hi=30, txt='Segundos de la transición entre marcadores (0 = instantánea)'),
    dict(p='bookmarks.native_gap', t='num', d=0.1, lo=0.02, hi=1, txt='Pausa entre pulsaciones de los marcadores nativos de la vista de objeto (s)'),
    dict(p='bookmarks.native_next', t='removed', txt='Opción antigua: la vista de objeto usa siempre los marcadores nativos'),
    dict(p='views.f2', t='button', txt='Botón de la vista F2'),
    dict(p='views.object', t='button', txt='Botón de la vista de objeto (Ctrl der.+F2)'),
    dict(p='views.free', t='button', txt='Botón de la cámara libre (F11)'),
    dict(p='views.next_aircraft', t='button', txt='Botón de avión siguiente'),
    dict(p='views.prev_aircraft', t='button', txt='Botón de avión anterior'),
    dict(p='views.aircraft_gap', t='num', d=0.4, lo=0.05, hi=3, txt='Pausa entre pulsaciones de «avión siguiente» de DCS (s)'),
    dict(p='views.aircraft_max', t='int', d=60, lo=1, hi=500, txt='Pulsaciones máximas de «avión siguiente» para llegar al grupo que toca'),
    dict(p='views.codes', t='custom', txt='Códigos de comando de DCS forzados: `{ f2 = n, object = n, free = n, aircraft_next = n, aircraft_prev = n }`'),
    dict(p='view_transition.duration', t='num', d=0.8, lo=0, hi=5, txt='Segundos de la transición suave entre F2, Ctrl der.+F2 y F11 (0 = cambio instantáneo)'),
    dict(p='view_transition.duration_long', t='num', dref='view_transition.duration', lo=0, hi=10, txt='Segundos en `max_distance` (los viajes de más de 1 km tardan más, hasta este valor)'),
    dict(p='view_transition.max_distance', t='num', d=3000, lo=10, hi=100000, txt='Metros a partir de los cuales no hay transición'),
    dict(p='view_transition.look_origin', t='bool', d=False, txt='De F2 o Ctrl der.+F2 a F11, viaja y llega mirando al avión de partida (y de F11 a Ctrl der.+F2, mirando al de destino)'),
    dict(p='view_transition.track_origin', t='bool', d=False, txt='Y al llegar a F11 activa el seguimiento de ese grupo'),
    dict(p='instance.switch', t='button', txt='Botón que pasa el foco a la siguiente instancia de DCS (con Camera6DOF-SwitchHelper.cmd en marcha)'),
    dict(p='instance.autostart', t='custom', txt='`true` = DCS lanza Camera6DOF-SwitchHelper.cmd al empezar'),
    # --- control remoto (el configurador no lo edita) ---
    dict(p='remote.enabled', t='bool', d=True, extra=True, txt='Control remoto UDP (Touch Portal); se desactiva solo si su puerto coincide con otro del mod'),
    dict(p='remote.port', t='custom', extra=True, txt='Puerto del control remoto (por defecto `udp_port` + 100)'),
    dict(p='remote.notify_port', t='int', d=47700, lo=1024, hi=65535, extra=True, txt='Puerto al que se manda el estado (plugin de Touch Portal)'),
    dict(p='remote.state_hz', t='num', d=2, lo=0.2, hi=20, extra=True, txt='Envíos de estado por segundo'),
    # --- diagnostico ---
    dict(p='debug.overlay', t='bool', d=False, txt='Indicador de depuración en pantalla'),
    dict(p='debug.journal', t='bool', d=True, txt='Diario de arranque en %TEMP%\\Camera6DOF_boot_journal.log'),
    dict(p='debug.max_log_lines', t='num', d=3000, lo=100, hi=100000, txt='Líneas máximas de cada log del mod'),
    dict(p='debug.overlay_period', t='num', d=0.5, lo=0.1, hi=10, txt='Segundos entre actualizaciones del indicador'),
    dict(p='debug.record', t='bool', d=False, txt='Grabador: graba cada misión desde que empieza en `Logs\\Camera6DOF_Rec_*.c6r` (también se enciende y apaga con Touch Portal o el control remoto `record`)'),
    dict(p='debug.record_minutes', t='num', d=10, lo=1, hi=120, txt='Minutos máximos de cada grabación (después se para sola)'),
    dict(p='debug.record_radius', t='num', d=20000, lo=1000, hi=100000, txt='Metros alrededor de la cámara dentro de los que se graban las aeronaves (los demás objetos, a 3 km)'),
]
