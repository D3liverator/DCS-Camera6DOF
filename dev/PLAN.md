# Plan de actuación v0.7 – v0.9

Acordado con Arsen el 3-11-2026, tras la revisión completa de la v0.6.7. El mod se **modifica por partes** (no se empieza de
cero): cada paso es una versión que se prueba en DCS antes de pasar al siguiente, y las pruebas de `dev/tests` (con las
comparaciones fotograma a fotograma contra versiones anteriores) avisan si algo cambia sin querer.

Al empezar una sesión de trabajo sobre este plan: leer este archivo, mirar la tabla de estado y seguir por el primer paso que
no esté hecho. Al terminar un paso: marcarlo aquí, con la versión y lo que quede pendiente.

| Paso | Qué | Estado |
|---|---|---|
| 1 | Grabador de sesiones y reproducción en las pruebas | **Hecho** (v0.7.0–v0.7.4). Grabación real del 3-11 (v0.7.3, 7667 fotogramas) reproducida sin ninguna diferencia; queda como prueba `t_rec_real.py` |
| 2 | Vistas de avión propias dentro de F11 (persecución, junto al avión) | **Hecho** (v0.8.0–v0.9.0). v0.8.2–v0.8.3 sin vibración (predicción del fotograma siguiente). v0.9.0: el mod deja de usar la F2 y la vista de objeto de DCS (decidido con Arsen el 3-11): sus botones encienden la vista de avión |
| 3 | Modelo de movimiento único (desfase con el objetivo que se extingue en el tiempo dado, saliendo con la velocidad de la cámara) | **Hecho** (v0.9.0–v0.9.3): marcadores y saltos de grupo, vista de avión, seguimiento, transiciones entre vistas de DCS. v0.9.3: marcadores del avión en la vista de avión (la «vista junto al avión», = la vista de objeto de DCS con sus marcadores) |
| 3b | Limpieza: fuera lo de la F2 y la vista de objeto de DCS | **Hecho** (v0.10.0): el mod solo actúa en F11; sin transiciones entre vistas de DCS, sin detección de F2 / mapa, sin marcadores nativos de la vista de objeto ni navegación pulsando F2 |
| 4 | Hook como mensajero (toda la lógica de vistas en Export) | **Hecho** (v0.11.0): los botones van a Export (`Camera6DOF_Btn`, control.lua), que decide según la vista; la vista de avión es solo de Export |

## Por qué en este orden

- El **grabador** solo añade código y sirve para probar todo lo que viene después con lo que hace DCS de verdad.
- Las **vistas propias** quitan la dependencia de la F2 de DCS (que se queda con la distancia del viaje, recoloca la cámara por
  su cuenta y solo cambia de avión pulsando F2 en bucle). Resuelven de raíz el límite de 200 m de las transiciones hacia F2 y el
  «ir al líder del grupo» que se pidió el 2-11 y se dejó aparcado.
- El **modelo de movimiento único** sustituye a las tres piezas que hoy se reparten la cámara (transición, marcador / salto de
  grupo, ejes y seguimiento) por un objetivo que se persigue con la misma inercia. Es más fácil con las vistas propias hechas,
  porque ya no hay vistas de DCS que «peleen».
- El **hook como mensajero** es lo más invasivo y con los pasos 2 y 3 pierde buena parte de su sentido; se decide al llegar.

## Paso 1: grabador (v0.7.0)

Objetivo: dejar de deducir los fallos de los logs. El grabador guarda, fotograma a fotograma, lo que Export lee de DCS y lo que
hace el mod, y una prueba lo reproduce con el código actual.

- `Scripts/Camera6DOF/recorder.lua` (Export). Se enciende con `debug.record = true` (desde el inicio de cada misión) o con la
  función `record` (botón, control remoto `record tap|on|off`, Touch Portal → Cámara → «Grabador»). Escribe
  `Logs\Camera6DOF_Rec_<fecha>_<hora>.c6r` (texto, una línea por registro) y se para solo a los `debug.record_minutes` minutos.
- Qué se graba en cada fotograma (`F`): hora (`os.clock`), cámara que da DCS al empezar el fotograma, cámara con la que lo deja
  el mod, vista (`V.kind()`), capa, quién lleva la cámara (director). Aeronaves a menos de `debug.record_radius` m de la cámara
  (y el objeto de la vista de objeto / el seguido) con su posición y su matriz (`O`); cada objeto se describe una vez (`N`:
  nombre, grupo, unidad, tipo). Mensajes del hook que llegan por el canal (`M`, tal cual) y comandos de DCS que pulsa el mod (`C`).
- `dev/grabador/resumen.py <archivo.c6r>`: línea de tiempo (cambios de vista y de dueño de la cámara, saltos de DCS, peleas con
  DCS, órdenes del hook) para leer una grabación del usuario.
- `dev/grabador/reproducir.py <archivo.c6r>`: carga `export.lua` en Lua 5.1 (lupa) con `LoGetCameraPosition`,
  `LoGetWorldObjects`, `LoGetObjectById` y `os.clock` sacados de la grabación, le pasa los mensajes del hook en su fotograma y
  compara la cámara que pone el mod con la grabada (diferencias de más de 1 cm o 0,1°). Con el código de la versión grabada
  debe dar cero diferencias; con un cambio, dice desde qué fotograma y cuánto se aparta.
- Hecho así (v0.7.0): además de lo de arriba se graban `LoGetAltitude`, `LoGetSelfData`, `LoGetPlayerPlaneId` (en orden), el estado
  de las vistas al empezar (`Z`) y la última orden de movimiento (`Y`). La reproducción toma como cámara de DCS de cada fotograma la
  primera lectura grabada y, tras un `LoSetCameraPosition`, la que puso el mod (así no depende de cuántas veces lea). Envuelve
  también las funciones de `_G` (bookmarks.lua se carga con `dofile`). Prueba: `t_grabador.py` (R7: cero diferencias con el mismo
  código; R8: detecta un cambio en las transiciones).
- Comprobado con la grabación real del 3-11 (v0.7.0): coincidía exacta hasta que `os.clock` avanzaba dentro del fotograma (Tacview,
  la lista de aviones). Desde v0.7.1 todos los módulos de Export usan `C.now()` (hora del comienzo del fotograma, la que se graba):
  no usar `os.clock()` directamente en código nuevo de Export.
- Aprendido de la grabación real (v0.7.4): DCS devuelve en `LoGetCameraPosition` la cámara del comienzo del fotograma aunque el
  mod ya la haya puesto en ese fotograma. La reproducción lo imita y export.lua guarda la pose puesta en el fotograma para que la
  lean las demás partes del mod (antes, al terminar un marcador con la cámara en mano, se deshacía el último paso).
- Limitación conocida: la reproducción usa la cámara que DCS dio en la grabación; si el código nuevo mueve la cámara de otra
  forma, DCS habría reaccionado distinto (sirve para ver dónde diverge, no para simular DCS).

## Paso 2: vistas de avión propias en F11 (v0.8.x)

Idea: una vista de persecución que vive dentro de F11 y sigue a una aeronave leyendo su posición (`LoGetObjectById`), sin usar
F2 ni Ctrl der.+F2.

1. Módulo nuevo `chase.lua` (Export): pose relativa al avión (distancia, ángulos, altura) en sus ejes o en los del mundo
   (opción: con o sin alabeo del avión), con retraso suave configurable. Ejes del mando: orbitar alrededor del avión, acercar /
   alejar, subir / bajar.
2. Botones / Touch Portal: «vista de avión» (la del avión seguido o el más cercano), «avión siguiente / anterior» directos por
   la lista de grupos (sin pulsar F2 en bucle), «líder del grupo» (unidad de número más bajo, `Grupo-1`).
3. Transiciones entre la F11 libre y la vista de avión, y entre aviones, a cualquier distancia (se reutiliza transition.lua
   hasta el paso 3).
4. Al principio convive con la F2 nativa (cada una con su botón). Cuando la nueva funcione en DCS, se decide con Arsen si la F2
   nativa se queda o se retira (y qué pasa con los marcadores de la vista de objeto, que hoy son los de DCS).
- Pruebas: arnés con varias aeronaves moviéndose; grabaciones del paso 1.

- Aprendido (v0.8.2, grabaciones del 3-11): la camara que pone el mod en el fotograma N se dibuja en el N+1, con los aviones del
  N+1 (la F2 de DCS pone la suya con la posicion del mismo fotograma). El tiempo de simulacion va en ms enteros (a 90 fps: 11 ms
  ocho veces y 12 la novena). Todo lo que siga a un avion tiene que usar la posicion prevista para el fotograma siguiente
  (`C.ahead`, `C.aheadStep` en export.lua), no suavizarla. Al hacer el paso 3, el objetivo de los aviones debe salir de ahi.

## Paso 3: modelo de movimiento único (v0.9.x)

Una sola cámara con inercia (muelle críticamente amortiguado en posición y orientación) que persigue un objetivo. Transición,
marcador, salto de grupo, seguimiento y vista de avión solo fijan el objetivo (y su rigidez / duración). Se sustituye pieza a
pieza: primero los marcadores y saltos de grupo, luego las transiciones, luego el seguimiento. En cada pieza, prueba
fotograma a fotograma contra la versión anterior (diferencias esperadas y acotadas) y grabaciones reales.

Hecho así (v0.9.0): en vez de un muelle (que no respeta una duración fija y sale con un acelerón), `motion.lua` lleva a cero el
**desfase** entre la cámara y el objetivo con una curva de quinto grado en el tiempo dado: sale con la velocidad (y el giro) que
llevaba la cámara, llega sin velocidad ni aceleración y, si el objetivo se mueve, la cámara acaba yendo con él. Cambiar de objetivo a
mitad es empezar otro viaje desde la pose y la velocidad de ese momento. La velocidad de la cámara la mide `C.camObs` (director: la
pose al empezar cada fotograma); a bookmarks.lua le llega por `ctx.camVel`.
- Pieza 1 (v0.9.0): marcadores (F11) y saltos de grupo. `t_motion.py`; en `t_director.py` y `t_rec_real.py` solo cambian esos viajes.
- Pieza 2 (v0.9.1): entrada en la vista de avión y cambio de avión (chase.lua `CH.blend`), con el objetivo moviéndose: el viaje se
  arma en el primer fotograma en que se conoce la velocidad del avión (el anterior, la cámara sigue con su velocidad) y empieza un
  fotograma antes (la pose de partida es la que ya se ve), con el desfase respecto al punto de la vista en ese momento. La orientación
  viaja a mirar al avión en la cuarta parte del tiempo. `t_motion.py` M10-M11.
- Pieza 2b (v0.9.3): transiciones entre las vistas de DCS (transition.lua; ya solo cuando se entra o sale de ellas con el teclado). La
  posición viaja como desfase respecto al destino (que puede ir con su avión; su velocidad se mide en el primer fotograma) y sale con
  la velocidad de la cámara antes del salto (`VB.v`). La orientación sigue como estaba (mirar al avión de partida / de destino),
  con la curva de quinto grado.
- Vista junto al avión (v0.9.3): Arsen aclara que es la vista de objeto de DCS con los marcadores de cada avión. Con la vista de avión
  encendida, los marcadores son los del tipo de avión seguido (`CameraObject\<tipo>.lua`, kind 'chase' en bookmarks.lua y
  `CH.goLocal` en chase.lua): pose fija en los ejes del avión, con viaje.
- v0.9.4 (pedido por Arsen): dos modos separados en chase.lua (`CH.mode`): 'chase' (botón F2; los marcadores son los de F11) y
  'onboard' (botón de la vista de objeto; cámaras fijas en el avión en sus marcadores, la última usada en cada avión `CH.bmIdx`, los
  ejes la mueven en los ejes del avión, giro del avión previsto con `C.aheadRatio`). El hook sabe el modo por el mensaje `ch`.
- Aprendido (v0.9.5, grabación del 3-11 de las 14:37): la `PositionAsMatrix` de `LoGetObjectById` no vale (tercera componente =
  segunda; su eje x no sigue al vuelo). Los ejes del avión salen de `Heading / Pitch / Bank` (bm_world.lua `objFrame`), que DCS pone
  al día uno de cada dos fotogramas (chase.lua `CH.att`: giro entre cambios con el tiempo de simulación). Las líneas `U` (tiempo de
  simulación en `LuaExportBeforeNextFrame`) dan el mismo que el fotograma anterior: no hay forma de saber antes el paso que viene.
- Aprendido (v0.11.3, grabación del 4-11 de las 09:01): lo anterior era a medias. `Heading` es el rumbo de la velocidad y `Pitch` la
  trayectoria más el ángulo de ataque en vertical, así que con alabeo los ejes de HPB se apartan del morro (≈ α·sen(alabeo), 9° con 60°
  de alabeo: la cámara onboard se desplazaba al girar). Las dos primeras filas de la `PositionAsMatrix` están bien y la tercera es su
  producto vectorial: así sale la actitud de verdad (derrape < 0,3° en todas las grabaciones) y cambia en cada fotograma
  (`t_onboard_real.py`).
- `reproducir.py --camara-mod`: la cámara de DCS de cada fotograma es la que puso el mod en el anterior (para reproducir con código que
  mueve la cámara de otra forma sin que el mod vea saltos).
- Pieza 3 (v0.9.2): seguimiento. Al empezar o al cambiar de objetivo (`TK.fresh` en freecam.lua), si hay que girar más de 3°, viaje de
  orientación (`TK.mt`) de max(0,4 s; 3 × `track.smoothing`; 1,875 × ángulo / `track.rate`) hacia mirar al objetivo de cada fotograma,
  saliendo con el giro de la cámara. Después, el seguimiento de siempre (compensación + amortiguación exponencial), que ya va con la
  posición prevista. `t_motion.py` M12-M13.

## Limpieza (v0.10.0)

Decidido con Arsen el 3-11 (no hace falta que quede nada para cuando se entra con el teclado en F2 o Ctrl der.+F2): el mod solo actúa en
la cámara libre. Fuera `transition.lua` (transiciones con las vistas de DCS, vuelta a la F11 de antes, ir a marcador desde F2),
`bm_nav.lua` (avión siguiente pulsando F2 en bucle; `groupInfo` y `camNearest` pasan a bm_world.lua), la detección de F2 y del mapa en
views.lua, los marcadores nativos de la vista de objeto (bookmarks.lua kind 'object') y las opciones `active_layers`, `external_views`,
`external_min_distance`, `level/track.in_object`, `bookmarks.native_gap`, `views.aircraft_gap/max` y `view_transition.look_origin/
track_origin`. `cockpit_release` suelta la capa fuera de F11 (antes, solo en la cabina). Órdenes más cortas: `Camera6DOF_Set` sin la vista
externa y `Camera6DOF_BM(accion, tipo, mapa, fov, duracion, n)`; `reproducir.lua` convierte las de grabaciones anteriores.

## Paso 4: hook como mensajero (v0.11.0)

El hook solo lee mandos y botones y los pasa; Export decide la vista y todo lo demás.

Hecho así (v0.11.0): `control.lua` (Export) recibe los botones (`Camera6DOF_Btn(nombre, arg, fov, mapa, codigoF11)`: vistas F2 /
onboard / F11, avión siguiente / anterior, líder, vista de avión, marcadores, ir a marcador N) y decide según la vista: entra en F11
(`LoSetCommand` con el comando que resuelve el hook) y deja pendiente lo que toca al llegar (vista de avión, ir a marcador N, 3 s como
mucho); elige los marcadores de F11 o los del avión; salto de grupo o avión siguiente. La vista de avión ya no es un interruptor del
hook (bit 16 de `Camera6DOF_Set`, que se sincronizaba con los avisos de Export): la lleva Export y el hook solo guarda lo que avisa
(`ch`) para Touch Portal. En el hook quedan los mandos y botones, la pila de entrada (`enter`), el zoom y el zoom automático (FOV:
`DCS.setCurrentFOV` solo existe en el hook), el control remoto, el cambio de instancia y la capa fuera de F11 (`cockpit_release`).
`reproducir.lua` convierte las grabaciones anteriores (el bit 16 pasa a `Camera6DOF_Btn('chase', 'on' / 'off')`).

## Ideas apuntadas (sin fecha)

- Recorridos de cámara: varios marcadores encadenados en una toma (tiempo total), desde Touch Portal.
- **Pendiente (4-11): saltitos de la cámara onboard.** Con la cámara a 1–6 m del avión se ven los fotogramas en que el mod prevé
  mal el paso de simulación (unos 15 cm, 0,5–1 por segundo) y los tramos en que DCS recupera tiempo con pasos dobles. Medido con las
  grabaciones r7–r12: DCS va a ~90 Hz (89,87–90,00 Hz según el momento, no un número fijo) y el tiempo de simulación sigue al reloj
  real exactamente (relación 1,000001) pero en ms enteros, así que cada fotograma avanza 11 o 12 ms (el de 12 cada ~9). Ese paso
  depende de lo que dure el fotograma siguiente: ni el ritmo, ni una recta ajustada, ni el reloj del sistema (os.clock, también en ms)
  ni el reloj de LuaExportBeforeNextFrame lo prevén mejor que el predictor actual (~0,5 % de fallos). Ideas: (1) que la onboard la
  ponga la vista de objeto de DCS (Ctrl der.+F2), que se coloca después del paso; (2) probar con DCS limitado a un número de
  fotogramas con periodo entero en ms (100 fps = 10 ms, 50 fps = 20 ms; sin VSync a 90 Hz): todos los pasos serían iguales y no
  habría nada que prever. El usuario prefirió dejar la del mod de momento.
  **Resuelto (4-11, v0.11.8) con DCS a 50 fps:** grabación de las 15:04, todos los pasos de 20 ms (6 fallos en 145 s, solo en los
  tirones) y el usuario confirma que va todo bien. Recomendado en el LEEME (vista de avión).
- **Multijugador (10-11, grabación de las 17:01, v0.13.1).** A 50 fps en MP hay pasos de 19 / 21 ms sin ritmo (≈3 %; tras 19 suele
  venir 21) y la actitud de los aviones de otros jugadores llega con saltos de red cada 60-80 ms (el giro por fotograma cambia de golpe
  ~0,25° en alabeos rápidos). La vista de objeto de DCS va rígida a la pose del fotograma en que se dibuja. Arsen no quiere sistemas
  híbridos (nada de pasar a Ctrl der.+F2). Prueba: `hook_onboard.lua` pone la onboard desde `onSimulationFrame` con la API `Export.*`
  del hook; falta saber con una grabación si el hook corre tras el paso de simulación y antes de dibujar (en la grabación, la cámara R
  de cada fotograma debe quedar rígida respecto a la O del mismo fotograma, como la nativa). Paso previsto: marcador ritmo / último paso.
  **Resuelto (v0.13.1 / v0.13.2):** el hook corre tras el paso de simulación y antes de dibujar (grabación del 10-11, 20:26: la
  cámara puesta desde el hook queda rígida a la O del fotograma, como la nativa). v0.13.2: `hook_camera` para onboard, persecución,
  órbita y seguimiento.
- **v0.14.0 (11-11): el motor pasa al hook** (`engine = 'hook'`, `hook_engine.lua`): sondas del 11-11 (un jugador y multijugador) con
  la API de Export completa en el hook. Se mantiene `engine = 'export'` como vuelta atrás (y con él la previsión, `hook_camera` y sus
  pruebas). **Hecho (v0.15.0, 11-11):** quitado el modo Export (la previsión `C.ahead` / paso previsto, `hook_camera`, `hook_probe`, las
  opciones `engine`, `hook_camera` y `track.predict`, y la línea de `Export.lua`, que `Actualizar` quita); las pruebas comparan con el
  avión del mismo fotograma y hay una sola línea base.
- **Hecho (v0.16.0, 11-11):** quitado el canal UDP interno (`link.lua`): el hook y el motor se hablan por colas en memoria (`H.EN.bus`);
  fuera `apply_mode`, `send_hz` y `watchdog`; `export.lua` pasa a llamarse `engine.lua` (queda un `export.lua` vacío para la línea antigua
  de `Export.lua`) y el log, `Camera6DOF_Engine.log`.
- Órbita libre (v0.14.0): modo `'ofree'` de chase.lua (ver CLAUDE.md).

