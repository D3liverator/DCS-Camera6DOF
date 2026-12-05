# Camera6DOF — instrucciones para Claude

Mod de DCS World para manejar la cámara libre (F11) con seis ejes (mando, pedales, SpaceMouse…), pensado para **cámara de airshow**
(vista de espectador; nada militar). Autor: **Deliverator**. El usuario (Arsen) habla en español: respuestas, LEEME y commits en **español**. El mod se
publica en **español e inglés en un solo paquete** (ver «Idiomas»); en el código, los textos se escriben en español. El historial de cada cambio está en `CHANGELOG.md`; aquí va solo cómo es el mod hoy.

## Arquitectura

**Todo el mod corre en el hook de DCS** (entorno GUI), en dos partes del mismo proceso: **el hook** (`Camera6DOF-hook.lua` y
`hook_*.lua`: mandos, botones, zoom, control remoto, modo cabina) y **el motor** (`engine.lua` y sus módulos: mueve la cámara; log
`Camera6DOF_Engine.log`). Se hablan por **dos colas en memoria** (`H.EN.bus`: `inbox` = órdenes del hook, `outbox` = mensajes del
motor). En nombres antiguos, «Export» es el motor (`H.toExport`, «hook → Export»). La línea antigua de `Scripts\Export.lua`
(`…/Camera6DOF/export.lua`) hay que quitarla: `Actualizar.ps1` lo hace. DCS llama al hook después de mover los aviones y antes de
dibujar: la cámara va con los aviones del mismo fotograma y **no se prevé nada**.

### `es/` — lo que se publica (el zip de cada Release es esta carpeta; `es/Saved Games/DCS/` se copia en Saved Games)

- `Scripts/Hooks/Camera6DOF-hook.lua` — hook principal: configuración, canal con el motor, envío de órdenes, `tick()`,
  `H.viewKind()`, callbacks, `H.overlay` (texto en pantalla: solo con `debug.overlay`) y `H.notice` (aviso de que la cámara no se puede
  mover —sin ejes, sin datos de los mandos, configuración mal, motor parado—: sale siempre, una vez por misión). Carga los módulos `Scripts/Camera6DOF/hook_*.lua` con `hookModule()` en orden (**NUNCA** poner módulos en
  `Scripts/Hooks`: DCS ejecuta como hook cualquier .lua de esa carpeta). Lo compartido va en la tabla `H` (`H.cfg`, `H.log`, `H.FEATS`,
  `H.curLayer`, `H.Z`…); lo de una sola parte, `local` (si pasa a usarse en otro módulo, convertirlo en `H.x` en todos los sitios).
  - `hook_input.lua` — botones (`FEATS`, `featPress`, shift), capa de entrada (`buildLayer` —una línea en el log por capa y el detalle de cada mando solo si cambia lo asignado, `H.layerSig`—, `poll`, `isFreeCam`), ejes
    (`computeTargets`), velocidad aumentada y subir / bajar (`H.BOOST`, `H.ADJ`).
  - `hook_zoom.lua` — zoom por FOV (`DCS.setCurrentFOV` solo existe en el hook; `'off'` lo apaga), eje absoluto (`axes.zoom.absolute`: la posición es el FOV, `H.zoomAbs` → `absZoomStep`, `H.ZA`; solo manda mientras se mueve y 0,5 s más; sin `axis_release` ni avisos de eje parado, `watchAbs`; `t_zoom_abs.py`), límites de View.lua `DZ` (no se
    aprenden 1,5 s tras un cambio de vista o `H.zoomViewRequested`) y zoom automático (`AZ`; el FOV que necesita el grupo lo mide el motor, `publishAutozoom` de `freecam.lua`: tras un cambio de objetivo, `TK.azHold`, lo mide como si la cámara ya lo mirase hasta que llega —si no, el zoom se abría de golpe—; `t_encuadre_cambio.py`).
  - `hook_viewcmd.lua` — `H.sendBtn(nombre, arg)`: los botones de vista, marcadores, ir a marcador N y vista de avión van al motor
    (`Camera6DOF_Btn`) con el FOV, el mapa y el comando de F11 (`vwResolve`). El hook no decide nada de las vistas.
  - `hook_remote.lua` — control remoto UDP (Touch Portal): órdenes `C6R1`, estado `C6S1` y avisos en el acto `C6E1 <puerto> <tipo>
    <datos>` (`H.remoteEvent`; hoy `tpbtn <1-8> <1|0>`: los **botones para Touch Portal**, `tp_buttons.b1..b8`, FEATS `tp1..tp8` en
    `hook_input.lua`; el plugin los pasa al evento `ev.tpbtn` y no repite el de la otra instancia en 0,5 s; `t_tp_botones.py`).
  - `hook_instance.lua` — cambio de instancia: `H.switchInstance(n)` escribe la señal `%TEMP%\Camera6DOF_switch.trigger` (sin `n`, a
    la siguiente; `instance.to1` / `to2` → ` index=<n>`), cada instancia deja dicho quién es en `%TEMP%\Camera6DOF_inst_<carpeta>.txt`
    (`port=<puerto de órdenes> inst=<carpeta>`) y `H.focusTick` lee la ventana activa (`Camera6DOF_focus.txt`, cada 0,1 s): suelta los
    ejes (`H.inputFocusLost`) si el foco pasa a otra ventana, si `seq` salta 2 (se fue y volvió entre dos lecturas) o si cambia `act`
    (el vigilante ha activado esta ventana); esta ventana = su puerto, su pid (una vez reconocida) o su carpeta. `H.axisWatch` anota
    en el log un eje desviado sin valores nuevos fuera de su zona muerta: a los 2 s `eje parado:` con sus últimos valores
    (`H.EV.hist`) y a los 10 s `eje quieto:`; DCS entrega los valores en tandas (~16 ms, todos con el mismo `time`, en ms) y a veces, detrás del centro, uno anterior de la misma
    tanda; `H.poll` descarta un `time` anterior al último usado (`EV.lastT`; casi nunca actúa) y `calTime` deduce sus unidades. Con
    `axis_release` (s) el eje se suelta a 0 (`eje soltado:`): en 0,06 s si en su última tanda llegó el centro (`w.zc`), a los 0,25 s si
    bajaba deprisa (≥ 0,1), y a `axis_release` solo si venía bajando (≥ 0,05 en el último medio segundo: un eje quieto no se suelta, hay mandos que sujetos no mandan nada en segundos; v0.37.2); el centro «en la misma tanda» se mide con la hora de DCS si los dos valores la traen; cerca del tope (`EV.gateT`: el eje pasó por 0,97, o el stick con su pareja `STICK_PAIR` por 0,95, hace < 0,5 s y sigue ≥ 0,85) solo con el centro; el arnés pone `axis_release = 0` en `cfgfile` porque sus ejes no tiemblan; `t_deriva.py`); un eje de nuestros mandos que llega a otra capa de DCS, `entrada: … va a otra capa`. Pruebas
    `t_instancia.py`, `t_focus.py`.
  - `hook_mandos.lua` + `c6input.dll` — **lectura directa de los mandos** (`H.MD`, `H.mandosTick` en `tick()` después de
    `H.poll()`). La DLL (**generada**, se versiona; fuente `dev/native/c6input.c`, `sh dev/native/build.sh` con MinGW-w64, sello
    `c6input.dll.sello`: `t_c6input.py` falla si no corresponde a la fuente) lee con DirectInput (segundo plano, no exclusivo,
    sin ganchos ni hilos) y crea la tabla global `C6Input` (`version`, `refresh()`, `device(i)`, `read(i, t)` —ejes 1-8 con la
    escala de DCS, `t.b`, `t.pov`—, `foreground()`, `messages()`, `clock()` —segundos de QueryPerformanceCounter, para `debug.timing`; la versión sigue siendo la 1: no se pierde lo comprobado—); busca la API de Lua en la lua.dll que la carga, como LensDOF.
    El módulo empareja los mandos por el GUID del nombre de DCS (sin mirar mayúsculas; solo vuelve a enumerar si cambian los
    mandos de DCS: la capa se rehace en cada entrada en F11) y compara con lo que manda DCS. `input_source = 'auto'` (v0.39.0):
    un eje **comprobado** (`MD.val`: ≥ 12 lecturas con valor reciente de DCS, 0,25 de recorrido, diferencia media < 0,04) se
    escribe cada fotograma en `H.raw` con su posición real (`MD.dir[k]`, `MD.dirList`; 0 con otra ventana delante) y
    `H.axisWatch` no lo toca (ni `eje parado` ni `axis_release`); si el mando deja de leerse, a 0 una vez y vuelve DCS. **Botones** (v0.40.0; `btnRef` = `JOY_BTNn` y `JOY_BTN_POVp_U|UR|R|DR|D|DL|L|UL`, `btnRebuild` desde `H.keyByKey`): comprobado con dos
    pulsaciones que DCS y la DLL ven a la vez; desde entonces `H.poll` pasa sus sucesos por `H.mandosButton` (la pulsación,
    por DCS o por la DLL, la que llegue antes: una de DCS a < 0,1 s de la de la DLL no cuenta; **el soltar, solo de la DLL**;
    `DCS no aviso de que se solto…`, `MD.bstuck`). **Lo comprobado se guarda** en `Config\Camera6DOF_Mandos.lua` (`{ dll,
    mandos = { ["<guid>"] = { nombre, ejes, botones } } }`, `storeLoad` / `storeSave`, como mucho cada 2 s; otra versión de la
    DLL = se empieza de cero) y `match()` lo da por comprobado al emparejar (`ya comprobados:`); un eje comprobado cuya
    diferencia media con DCS pasa de 0,2 en 40 lecturas vuelve a DCS y se borra (`YA NO coincide`). Un error en
    `H.mandosTick` lo apaga para la sesión y `H.mandosPanic` suelta ejes y botones directos. `t_mandos_botones.py`.
    `'compare'` = solo compara; `'dcs'` = no carga la DLL. Log: `entrada directa: …` (mandos, ejes
    comprobados, `DCS se quedo en…`, sueltas indebidas, foco, resumen cada 60 s y al terminar la misión). Wine no arranca en
    estas sesiones: la lógica de la DLL se prueba compilando la fuente para Linux con `dev/native/prueba/` y `C6INPUT_FAKE`
    (`t_c6input.py`) y el módulo con una `C6Input` de mentira (`t_mandos.py`); DirectInput de verdad, solo en el PC del usuario
    (confirmado con el 8BitDo: diferencia media 0,001). `Actualizar.ps1` no falla si DCS tiene la DLL abierta (avisa).
  - `hook_engine.lua` — arranca el motor: carga `engine.lua` en un entorno propio cuyas `Lo*` se buscan en la tabla `Export` del hook
    (o en `_G`: solo en pruebas), con las colas `__Camera6DOF_bus`; `onSimulationStart` → `H.engineStart`, `onSimulationStop` →
    `Camera6DOF_Stop`, cada `onSimulationFrame` después de `tick()` → `Camera6DOF_Frame`.
  - `hook_cabinas.lua` — **cabinas conocidas** (`H.CBM`): `Config\Camera6DOF_Cabinas.lua` (`return { ["<tipo>"] = { fecha, firma,
    escala, retraso, neutra, topes = { atras, delante, abajo, arriba, derecha, izquierda } (convenio limits_6DOF, respecto a la cabeza
    neutra), desfases = { {casilla, px, py, pz} }, carpeta, views = [[texto del Views.lua]] } }`). `M.views(tipo)` busca la carpeta
    del avión por `make_flyable("<tipo>")` en `entry.lua` (instalación `Mods`/`CoreMods\aircraft` y Saved Games `Mods\aircraft`);
    `M.sig(tipo)` = fecha:tamaño de `Server.lua` de Saved Games, el de la instalación y ese `Views.lua`, más `<archivo>=fecha:tamaño` de cada otro `Views*.lua` de la carpeta del avión (v0.46.1: el F-104 tiene sus vistas en `ViewsF104A.lua` / `ViewsF104Cmn.lua`; con solo `Views.lua` la firma no cambia; `t_cabinas.py` C9-C11). Lo lee el configurador.
  - `hook_dof.lua` (`dof_focus_toggle` = tomar / automático en un botón, o pasar al avión elegido si es otro; plugin v28: estado `dof_focus_on`, anterior / siguiente de cada lista
    (`dof_sel_prev|next`, `dof_f_prev|next`, `dof_profile_prev|next`), eventos `ev.dof_focus_on` y `ev.dofinfo`; plugin v31: `dof_focal`, la distancia focal del zoom actual, de `dof_mm` del estado = sensor de LensDOF / 2 / tan(FOV / 2), redondeada; la página
    `Camera6DOF-Airshow.tpz2` lo usa en sus filas 6-8) — **profundidad de campo** con el mod aparte DCS-Depth-of-Field (tabla global `LensDOF` que crea su DLL en el
    entorno de los hooks): botones remotos `dof_*` (`H.dofCmd`; los del foco van al motor), diafragma y lente elegidos (`H.DOFSEL`)
    y tomados con la transición, `dof_set <0|1> <clave> <valor>` (`H.dofSet`, lo analiza `hook_remote.lua`) y estado `dof=…`
    (`H.dofState`, con el mensaje `dof` del motor). Avisos con `LensDOF.osd`. Sin `LensDOF`, no hace nada.
  - `hook_cabina.lua` — **modo cabina** (`H.CB`; `H.cockpitTake` = «Tomar Cabina» / `take_cockpit` / `views.cockpit`;
    `H.cockpitStep` en `onSimulationFrame` después del motor). Ver «Modo cabina» abajo.
- `Scripts/Camera6DOF/engine.lua` — motor (lo carga `hook_engine.lua` o `dev/grabador/reproducir.lua`): carga los módulos con su
  entorno (`module()`, también `C.module` para que un módulo cargue sus partes), colas (`linkTick` vacía `inbox` al empezar el
  fotograma; `hookSend` deja en `outbox`) y API `Camera6DOF_*`. Contexto común `C` (`C.cfg`, `C.log`, `C.S`, `C.BM`, `C.hookSend`,
  `C.noteError`, `C.lastApplied`, `C.vec`, `C.views`, `C.free`, `C.chase`, `C.motion`, `C.camObs`, `C.route`):
  - `director.lua` — cada fotograma (`D.frame`): canal → marcadores → vista de avión → movimiento (solo en F11). Compara la cámara al
    empezar el fotograma con la que dejó el anterior (`driftBegin` / `driftEnd`): lo que cambie entre medias lo hizo DCS (sus
    asignaciones de la cámara libre) y lo anota (`la camara se mueve sola:`; `t_deriva.py`). Desde la v0.40.0 solo si dura
    (daba falsas alarmas): dos tramos seguidos de 3 s (`DW.hit`), pasados 3 s desde que la vista es libre (`DW.since`), sin
    medir casi en vertical (|F.y| > 0,94) y con 0,8 °/s de giro como mínimo.
  - `views.lua` — vista de la cámara: `V.kind()` = `'free'` / `'object'` / `'none'` (la que avisa el hook). El mod solo actúa en F11.
  - `freecam.lua` — `FC.step` (ejes, seguimiento —el giro propio, `compensate`, dura el paso de la simulación del fotograma, `sdt` de `C.modelTimeMs()`, no el del reloj: DCS da pasos de 19 / 20 / 21 ms con fotogramas de 20 y el avión bailaba en la imagen; la parte de la cámara es lo que ella se ha movido en el fotograma, `TK.camD`, exacto; `t_track_paso.py`, `W.simStep` del arnés—, nivelado, cámara en mano), `FC.set` (= `Camera6DOF_Set`), `FC.mul()` (multiplicadores
    de velocidad). **Zona de la vertical** (v0.31.2, propuesta del usuario; el «cabezal de trípode» de la v0.31.0, que mantenía el
    sentido del cabeceo al cruzar, iba errático en DCS y se quitó): desde `level.vertical_off` grados de cabeceo (88,5) hasta bajar
    de `level.vertical_on` (80) el nivelado no actúa (`TK.vz`: `levelW = 0`; al salir vuelve a empezar y endereza lo que haya, a
    `level.rate`). En onboard (`chase_pose.lua`, `CH.vz`) la cámara conserva en la zona el giro que tenía respecto a la sin nivelar
    (`CH.vzD`) y al salir lo que falta (`CH.lvOff`) se quita con `vec.settle` (`level.smoothing`); en la zona y mientras se
    endereza, el cabeceo y el giro van con los ejes de la imagen (`CH.dispL`), no con los del mundo. Con el eje empujado sin
    soltar, la cámara cruza, se endereza y vuelve a bajar hacia la vertical (abajo es abajo): es lo esperado. Prueba
    `t_nivel_vertical.py`. `step()` tiene 39 upvalues (Lua 5.1 admite 60): el estado va en tablas (`TK`, `SH`), no en variables sueltas.
  - `vec.lua` — vectores y cuaterniones. `motion.lua` — modelo de movimiento único: `travel` / `step` llevan a cero el desfase con un
    objetivo (que puede moverse) en el tiempo dado, saliendo con la velocidad de la cámara (`C.camObs`). Todos los viajes van con él.
  - `control.lua` — botones (`Camera6DOF_Btn` → `K.button`): entrar en F11 con `LoSetCommand`, lo pendiente hasta que llega la capa
    CameraFree (`K.pend`, `K.tick`), vista de avión, marcadores, salto de grupo, ir a marcador N (`bm_goto`; el mismo N dos veces en < 1 s = corte, `double`, como los botones de tomar; `viewBurst` de `hook_remote.lua` no frena la segunda; `t_bmgoto.py` G8-G10), recorridos, `cockpit_out`. **Tomar seguimiento** (`take_track`, Touch Portal; `t_tomar_seguimiento.py`): seguimiento + fijo sobre el avión elegido sin cambiar de vista; con otro elegido pasa a él, con el mismo se apaga. El motor decide y avisa al hook con `trk 1|0` (`H.takeTrack` enciende / apaga los dos interruptores; `H.TAKE`, estado `take_track`; `H.takeWatch`: si se apaga el seguimiento por otro lado, el fijo se apaga con él). `SEL.take` → `BM.setSolo`: sigue solo a ese avión, o a su formación con el **modo grupo** (`CH.orbit`, el botón de la órbita de grupo: desde la v0.34.0 es solo un interruptor, no enciende la órbita; el motor lo avisa con `grp 1|0`, `H.GRPMODE`, estado `orbit`). Seguimiento fijo
    recién encendido (`stickyApply`): objetivo = el que está en cámara (`camIds`: el seguido, el de la vista de avión o al que mira), no
    el elegido de Touch Portal; Libre lo pasa al elegido (`t_sticky.py`). Si el seguimiento se enciende con el fijo ya puesto (y no es un seguimiento tomado), `stickyOnScreen`: se fija el de la vista de avión o al que mira la cámara en ese momento; sin ninguno, `BM.forceClear` y se fija el primero que elija.
  - `chase.lua` — **vista de avión** en F11 (sustituye a la F2 y la vista de objeto de DCS): sigue a un avión por `LoGetObjectById`.
    Modos `CH.mode`: `'chase'` (persecución; órbita de grupo `CH.orbit` alrededor de `groupCenter`), `'onboard'` (cámaras fijas en el
    avión: marcadores `CameraObject\<tipo>.lua`, `CH.goLocal`) y `'ofree'` (órbita libre: `CH.step` devuelve `'carry'` y el director
    llama después a `FC.step`; `FC.carry(d)`). `CH.command('next'|'prev'|'leader'|'mode_chase'|'mode_onboard'|'out_next'|'out_prev'|
    'orbit_on'|'orbit_off'|'orbit_toggle')`; avisa al hook con `ch`. **Al entrar en una vista de avión el hook apaga el seguimiento** (v0.39.1, petición del usuario: `H.trackOffForView` al llegar un `ch` que la enciende, cambia de modo o de avión; no con el modo grupo; después se enciende con su botón; un seguimiento tomado se apaga con su fijo; `t_vista_sin_seguimiento.py`). **Entre onboard y órbita libre la velocidad de los ejes no salta** (v0.40.0): `CH.setMode` deja `CH.spd` y `CH.speedScale(now)` da los factores (movimiento, giro) que llevan de la velocidad del modo anterior a la del nuevo en `chase.speed_blend` s (interpolación geométrica); los aplican `FC.step` y `readAxes` de `chase_pose.lua`; `t_vel_vistas.py`. De onboard a la órbita libre, además (v0.40.1), la cámara **se suelta del avión poco a poco**: `CH.spd.rig` y `rigCarry` de `chase_pose.lua` (en `freeOrbit`) le aplican cada fotograma una parte, de 1 a 0 en ese tiempo, de lo que gira el avión (`CH.rigQ` → `CH.spd.q`; alrededor del avión; con el nivelado, la orientación solo el rumbo; `FC.carry(d, rotf)` gira también lo que recuerda la cámara en mano), y los ejes suavizados pasan a la cámara libre (`FC.seedAxes`, sin fotograma parado); `t_orbita_suelta.py`. **De la órbita libre a onboard** siempre hay viaje a la cámara elegida (el usuario lo quiere así: en la v0.41.0 se quedaba donde estaba y se quitó en la v0.41.1); `stepWorld` cuenta en la velocidad del destino el giro del avión × brazo (`attitudeRate`, que viniendo de la órbita libre usa `CH.att`, la actitud de sus dos últimos fotogramas): sin eso el viaje salía con un tirón si el avión viraba. Partes (cargadas con `C.module`, comparten la tabla `X`):
    `chase_avion.lua` (aviones, grupos, líder, ejes del avión, `groupCenter`, leer / poner la cámara, `onboardPick`),
    `chase_soporte.lua` (`mountShake`: soporte de la cámara en mano onboard) y `chase_pose.lua` (cada fotograma: punto que se sigue,
    ejes, poses, viajes, nivelado, órbita libre). En onboard la traslación va en los ejes de la cámara que se ve (`CH.dispL`: tras el
    nivelado y sin el soporte, en ejes del avión; lo guarda `CH.step`), a petición del usuario; el giro, en los de `CH.bm`. Una función nueva de una parte que use el núcleo: exportarla en `X` e importarla.
  - `dof.lua` — enfoque para DCS-Depth-of-Field: al final de cada fotograma (`director.lua`) manda `LensDOF.focus(d)`. Automático,
    solo con el seguimiento encendido (`FC.tracking()`): distancia del plano del avión del grupo seguido más próximo al centro (cámara
    libre y órbita libre) o del avión de la vista (órbita y onboard); si no, no manda nada y LensDOF usa su autofoco (el externo
    caduca a los 0,5 s). `M.follow` (seguir al objetivo tomado) viene encendido. Foco tomado (`M.phase` = `pull` / `hold` / `follow`): lista propia de aviones (`acList`, la entrada
    0 = Automático), `dof_ac_next|prev`, `dof_focus_take` (transición en escala logarítmica con la duración `transition` de LensDOF,
    hacia el avión aunque se mueva), `dof_follow`, `dof_auto`; las órdenes `dof_*` llegan por `Camera6DOF_Btn` (control.lua las
    pasa a `C.dof.command`). Estado al hook: mensaje `dof` (elegido, i, n, distancia, fase, seguir, tomado). Prueba `t_dof.py`.
    **Punto elegido** (v0.35.0): `dof_point_take` (o Ctrl+Mayús+F6 de LensDOF) llama a `LensDOF.pick()`; `M.frame` mira
    `LensDOF.picked()` (n.º de puntos, distancia, n.º de «soltar») y, al cambiar, `takePoint`: P = cámara + eje × distancia; si hay
    un avión a menos de `PT_RANGE` (40 m) de P, `M.pt = { id, l }` en sus ejes (`objFrame`); si no, `{ w }` fijo en el mundo.
    `pointDist` da la distancia del plano cada fotograma (sin el mínimo de 2 m); se sigue siempre; lo sueltan `dof_auto`, la tecla
    de soltar y `dof_focus_take`. Prueba `t_dof_punto.py`.
  - `route.lua` — **recorridos de cámara** (`C.route`): `Config\View\Bookmarks\Camera6DOF_Recorridos_<Mapa>.lua`
    (`Camera6DOF_Recorridos` = { name, loop, blend }, `Camera6DOF_Keyframes` = { route, pos, dir, up, fov, v, t }; v = m/s del tramo
    que llega al keyframe (en bucle, el del 1 = cierre; sin v, recorridos antiguos, sale de t); t del primero = viaje inicial, en los
    demás = lo que dura un tramo que solo gira; blend = s de la transición, si no `bookmarks.route_blend`). Botones `rt_add | rt_del |
    rt_new | rt_next | rt_prev | rt_loop | rt_play | rt_stop | rt_goto N | rt_kf_next | rt_kf_prev | rt_kf_goto N | rt_kf_set |
    rt_kf_ins | rt_kf_del | rt_kf_sel_next | rt_kf_sel_prev | rt_kf_take | rt_kf_spd_up | rt_kf_spd_down | rt_route_goto N,K` (v0.45.0: elige el recorrido N —por instancia: `RT.sel` está en memoria, el archivo se comparte— y va a su keyframe K sin reproducir; remoto `rt_route_goto N K`, acción `routego` de TP v41 / SD 1.4; velocidad por escalones,
    `SPEEDS`; dos `rt_play` en < 1 s = corte). **Curva** (v0.44.0, `RT.curve`, petición del usuario: siempre redondeada, m/s por
    tramo): forma = B-spline cúbica uniforme (sin bucle, extremos triplicados; un bucle de dos keyframes = ida y vuelta por la forma
    sin bucle, `pp`: la cerrada se quedaba en el tercio central); no pasa por los keyframes de en medio (a 1/6 de su desviación).
    Cada keyframe «pasa» en el punto de la curva más cercano (`nearest`, `Sk`); el tramo va a su v y entre dos tramos la velocidad
    cambia con smootherstep en una ventana de `blend·(Va+Vb)/2` m (≤ 45 % de cada tramo); tiempo = ∫ ds / v (Simpson, tabla por
    carrera); **paradas** (extremos sin bucle, ida y vuelta, tramo < 1 m = solo gira durante su t) parten la curva en carreras con
    arranque y frenada en tiempo virtual (`smootherI`, dura `blend`); en bucle con paradas se empieza a mitad de la carrera del
    keyframe 1. La tabla de arco (`ARC_N`) usa Simpson y Hermite con |B'| (con interpolación lineal la velocidad temblaba un 1,5 %).
    Giro y FOV: Fritsch-Butland en el tiempo por los pasos por los keyframes (`cv.T`). `curveOf(r, lazy)` guarda la curva (vale mientras no cambie el recorrido: al guardar se relee el archivo y los recorridos son
    tablas nuevas). Construirla tarda 10-25 ms en un recorrido de 20-40 keyframes: **para el estado se hace a trozos** (v0.46.0;
    `lazy`: una `coroutine` que `curveTick` —desde `RT.publish`, cada fotograma— sigue; `pace(n)` cuenta trabajo, no tiempo, y cede
    cada `SLICE` = 1000, ~0,8 ms en el arnés; el estado `rt` no sale hasta que está y entonces lleva la duración y `rt_spd`); para
    reproducir o cambiar la velocidad se hace, o se termina, de una vez. Un bucle nuevo dentro de `RT.curve` que crezca con el
    recorrido necesita su `pace()`. `RT.curveSliced` (pruebas, C20; R32-R33 de `t_recorridos.py`). En bucle, `Sk` de cada
    keyframe se mide por delante del anterior (v0.45.1: uno en el sitio del 1 caía al otro extremo de la vuelta) y con todos en el
    mismo sitio (`Sl` = 0) no se hace `% 0`. Sin resolver: un bucle de 3 o más keyframes en línea recta da la vuelta sin frenar. `t_recorridos_curva.py`; la reproducción es un viaje de
    bookmarks.lua (`BM.routeStart`); zoom por el mensaje `rf`; estado `rt` / `rt_cur`. Se relee si cambia el archivo. En el
    configurador (`ui_rt.js`) la duración es aproximada (en línea recta, `rtLen`).
  - `recorder.lua` — grabador (`debug.record` o `Camera6DOF_Rec`): envuelve las `Lo*` y escribe `Logs\Camera6DOF_Rec_*.c6r` (formato
    en su cabecera). Si el motor pasa a leer otra API de DCS, envolverla en `wrapAll()` y simularla en `dev/grabador/reproducir.lua`
    (`t_grabador.py` R7). La hora del motor es `C.now()` (suavizada con `C.frameClock`): **no usar `os.clock()`** en el motor. Tiempo de
    simulación: `C.modelTimeMs()`.
  - Las pruebas copian toda la carpeta `Scripts/Camera6DOF/`: un archivo nuevo no hay que apuntarlo en ningún sitio.
- `Scripts/Camera6DOF/bookmarks.lua` — marcadores (`M.step`, `M.command`, `M.onboardPick`); carga sus partes con `loadModule()`
  compartiendo `B` (mismas reglas que `H`): `bm_files.lua` (archivos ↔ pose), `bm_world.lua` (objetos, `objFrame`, `camNearest`,
  `groupInfo`), `bm_track.lua` (seguimiento; al cambiar el grupo seguido —un avión se separa, se une o desaparece— el punto va del centro anterior al nuevo en `track.regroup` s: `B.trk.rg` = lo que salta, que se suma al centro y baja a cero con una curva sin saltos de velocidad, antes del filtro; `t_grupo_separa.py`; cada 30 s anota `seguimiento: calidad en 30 s:` —duración de los fotogramas, tiempo de
  simulación o posición del objetivo repetidos, salto de la posición medida frente a la prevista—, para diagnosticar tirones sin grabar), `bm_groups.lua` (grupos, salto de grupo, `viewInfo`, `bmPreview`; `airClusters` con rejilla de celdas de `radius` m: con cientos de
  aviones daba tirones cada 0,5 s; para los datos de la vista se calcula repartido entre fotogramas, `clustersCached` lo empieza y
  `B.clusterTick` —desde `B.M.step`— lo sigue con `coroutine`, 40 aviones por trozo; el salto de grupo lo calcula de golpe; `t_grupos.py`). La lista de objetos (`B.eachObject`, `BM.aircraftList`) se pide una vez por fotograma para todo el
  motor (también la vista de avión): `BM.aircraftList()` devuelve **la misma tabla** a todos en un fotograma (v0.45.1: no cambiarle el orden ni quitarle entradas) y `K.acList()` de `control.lua` da la lista ordenada por nombre, una vez por fotograma y sin volver a ordenar si los aviones son los mismos (`ORD`); la usa también `dof.lua`. Medido en el arnés (Lua sin JIT, como DCS) con 360 aviones: ~0,1 ms por fotograma y picos de ~1,3 ms dos veces por segundo (lo que se publica cada 0,5 s); con 30 aviones, picos de ~0,4 ms. `dev/tests/` no tiene prueba de tiempos.
- **Medida de tiempos** (`debug.timing`, v0.46.0; `H.TM`, `tmNote` / `H.timingFlush` en `Camera6DOF-hook.lua`): `onSimulationFrame`
  lee el reloj (`C6Input.clock()`; sin la DLL, `os.clock()`, de 1 ms en Windows) antes y después de `tick()`, del motor y del modo
  cabina, y cada 30 s (y al terminar la misión) anota `tiempos en 30 s: N fotogramas | hook media … | motor media … | total media …
  | fotogramas de mas de 1 ms: …, de mas de 3 ms: … | reloj preciso|de 1 ms`. `logParse` del configurador lee esa línea
  (`cfgInfo.log.tm`, K20): **si cambia su texto, cambiar `logParse`**. Prueba `t_tiempos.py`. Aún no hay medidas de DCS de verdad.
- `Scripts/Camera6DOF/shared.lua` — configuración y saneado, logs (`M.logger`: **nunca abrir un log del mod para leerlo**: en DCS eso lo deja bloqueado para las escrituras siguientes y acababa en `.alt1.log`; el tamaño se pide con `lfs.attributes`; `t_log_lectura.py`), `M.VERSION`, `M.ASPECT` (proporción de la imagen, leída de
  `Config\options.lua` de DCS al cargarse; 16:9 si no se puede).
- `Scripts/Camera6DOF/switch_instance.ps1` + `Camera6DOF-SwitchHelper.cmd` — vigilante que cambia de ventana de DCS y publica la
  ventana activa (`%TEMP%\Camera6DOF_focus.txt`). Señal: sola = la siguiente; `index=<n>` = la n-ésima por puerto de órdenes (la 1 =
  el más bajo); `port=` / `target=` (plugin). Reconoce cada proceso por su carpeta (`-w` de su línea de comandos) + lo que dice cada
  instancia (`Camera6DOF_inst_*.txt`), sin preguntar a Windows por los puertos (lento; queda de reserva). Con una ventana que no
  responde no une las colas de entrada (se quedaría parado). **Una ventana que ya está en primer plano no se toca** (reactivarla —Alt
  simulado, colas unidas, «siempre encima»— hacía que DCS perdiera un instante el mando y un eje se quedaba puesto: v0.33.2); no
  minimizar ni restaurar nunca DCS. Archivo de ventana activa con `seq=` (cambios de ventana) y `act=` (activaciones propias); mira
  cada 50 ms. El plugin no manda la señal si esa instancia ya es la activa, lanza el vigilante sin ventana (`CreateNoWindow`) y no
  lanza otro si existe su mutex. **Va también dentro del `.tpp`** (`build.sh` lo copia): el plugin lo
  lanza oculto con `-Parent <pid>` si hay dos instancias y no está en marcha (un mutex impide que haya dos; `-Parent` lo termina
  con el plugin). Solo se puede probar en Windows: aquí, su sintaxis (pwsh) y `t_instancia.py` I6.
- `Config/Camera6DOF.lua` — configuración de partida del paquete: todos los ajustes (los del usuario) pero **sin ejes ni botones**
  (`axes = {}`, `device_patterns = {}`): cada usuario los asigna con el configurador. El mod no lleva valores por defecto. La
  configuración real de Arsen, con sus ejes y botones, es `dev/tests/fixtures/cfg_usuario.lua` (la usan las pruebas que necesitan ejes).
- `Camera6DOF-Configurador.html` — **generado** desde `dev/configurador/src/` (no editar a mano) con `build.sh`. Dos capas:
  - **Lógica y campos**: `schema_gen.js`, `logic_mod.js` (`parseLua`, `mergeConfig`,
    `toLua`), `logic_vw.js` (View.lua / Server.lua), `ui_a.js` (estado y utilidades: `h()`, `shell`, `numField`…), `ui_b.js`,
    `ui_c.js` (archivos, carpetas, perfiles), `ui_d.js`, `ui_hd.js` (cabeza en cabina: `hdBlocks` / `hdLimits` / `hdSetLimits`,
    `hdAddMeasured`, `hdCab` de `Camera6DOF_Cabinas.lua`), `ui_bm.js` (marcadores), `ui_rt.js` (recorridos) y `ui_e.js`
    (curva, vista del archivo, estado de la cabecera, conflictos `CW_BTN` / `cwList`). Solo queda lo que usa la página.
  - **Estructura por apartados** (`nx_*`): `nx_css.css`, `nx_body.html`, `nx_fields.js` (`FLD[ruta]` = campo de cada opción),
    `nx_pads.js` (Gamepad API, `Config\Camera6DOF_Dispositivos.lua`, emparejar mando del navegador ↔ nombre de DCS, asignar moviendo,
    modificador), `nx_ui.js` (pestañas `NXV`: Primeros pasos, Movimiento, Funciones `NX_FN`, Resumen, Avanzado; `nxBind`;
    `renderMain`, `renderHeader`, el arranque y `window.__c6`, lo que usan las pruebas) y `nx_data.js` (Marcadores y DCS: fichas `nxPick`,
    filas `nxBmRow` / `nxRtRoute` / `nxRtKey` que se abren con `NXO`, `nxVwFile`, `nxVwHead` / `nxHdBlock`, `nxDcs`). Una entrada de la
    lista de la izquierda es `{ k, n, tag, live, body }` (`live()` = etiqueta al día) o `{ head }`. Las ayudas de los campos se ven
    en dos líneas y se despliegan con un clic (CSS). En el configurador el `shift` se llama «botón modificador».
  - Las pruebas del configurador abren todas la página que se publica (`HTML` / `HTMLURL` de `c6dpaths.py`, en español; `nx_go(pg,
    apartado, entrada)` y `nx_hand(pg, ruta, eje o botón)` para moverse por ella): `t_nx_cfg.py`, `t_nx_datos.py` y las de cada parte
    (`t_bm_cfg.py`, `t_rt_cfg.py`, `t_hd_cfg.py`, `configurador/*.py`…; mandos y carpetas simulados). El configurador anterior ya no existe.
  - El mod escribe los mandos con `H.writeDevices` (`hook_input.lua`, en `buildLayer`; `t_dispositivos.py`).
  - **Carpeta conectada** (`ui_c.js`): `pfAttach` → `cfgResolve` acepta `Saved Games\DCS\Config`, `Saved Games\DCS` (`cfgRoot`; usa
    su `Config`) o `Saved Games` con una sola carpeta `DCS*`, y rechaza lo demás (error `C6DFolder`) sin crear nada; una carpeta con `Config` que tenga `options.lua` o archivos del mod, o con `Logs`, es Saved Games aunque tenga `bin` / `CoreMods` (algunos mods los crean ahí; v0.41.3, K9b-K9c); `cfgScan` →
    `cfgInfo` (archivos del mod y, con `cfgRoot`, versión instalada de `Scripts\Camera6DOF\shared.lua` frente a `NX_VER`, que sale
    del pie `NX_CREDIT`); al cambiar de carpeta se suelta `fileHandle` y se carga la configuración de la nueva (con cambios sin
    guardar, solo se avisa). `nxFound()` lo enseña en Primeros pasos, y debajo `nxLogInfo()` la **última sesión de DCS** según `Logs\Camera6DOF_Hook.log` (`cfgInfo.log` = `logParse()` de `ui_c.js`: versión cargada, DLL, mandos, ejes y botones en lectura directa, colgados, avisos; lee líneas literales del log: **si cambia el texto de una línea `entrada directa:` o la de carga del hook, cambiar `logParse` y K14-K18**). Prueba `t_cfg_carpeta.py` con `dev/tests/fakefs.js`
    (File System Access API de mentira: `__fs.dir`, `__fs.pick`). **Varias instancias** (v0.41.0): `Saved Games` con varias carpetas `DCS*` las conecta todas (`cfgMirrors`: la principal es `DCS`; `mirrorScan` lee el puerto de cada una y si es igual; `saveFile` → `mirrorSave` escribe en cada una el mismo `toLua` con su `udp_port`; `nxInstances()` lo enseña; K8-K8f). «Soltar ejes colgados» (`axis_release`) solo se enseña en Avanzado → El mod con `input_source` distinto de `auto` (`nxRelease`); el mod lo sigue aplicando a los ejes que van por DCS.
- `TouchPortal/Camera6DOF.tpp` — **generado** (`dev/touchportal/build.sh`). `Camera6DOF-Recorridos.tpz2` — **generada** por `dev/touchportal/pagina_recorridos.py` (8 × 4, como la Airshow: flechas que eligen y centro que toma; todo a la instancia activa; clona un botón de la página Airshow y pone acciones y eventos del plugin; eventos `rtinfo`, `rt_play`, `rt_loop` del plugin v38; estados `rt_prev_name` / `rt_next_name` (del mod, `rt_prev` / `rt_next` del estado) y `rt_kf_prev` / `rt_kf_next` (los calcula el plugin) y órdenes `rt_kf_sel_next|prev` (elegir keyframe sin mover la cámara) y `rt_kf_take` (ir al elegido) del v39; fila de velocidad (`rt_kf_spd_up|down`, estado `rt_spd`) del v40, 8 × 5; `t_pagina_tp.py` R1-R7: si cambia el plugin, volver a generarla). `Camera6DOF-Airshow.tpz2` = la página del usuario (13 × 8,
  una mitad por instancia), pasada al plugin actual con `dev/touchportal/pagina_v29.py` desde su exportación.

- `StreamDeck/com.deliverator.camera6dof.streamDeckPlugin` — **generado** (`dev/streamdeck/build.sh`): plugin de Stream Deck (v2, en
  inglés), en Node.js 20 (el que trae Stream Deck 6.4+; `manifest.json` `Nodejs`, SDK 2, solo Windows). Fuentes en
  `dev/streamdeck/`: `gen.py` (importa las tablas de `dev/touchportal/gen.py`: una orden nueva allí necesita su entrada en `AUTO`
  —rótulo, dato y luz de la tecla— o `gen.py` falla; genera `manifest.json`, `bin/tablas.js`, `ui/tablas.js` e iconos),
  `<uuid>.sdPlugin/bin/plugin.js` (a mano, ASCII: WebSocket con Stream Deck, UDP con el mod —mismo protocolo que `plugin.ps1`,
  `getGroup` = `Get-Group`—, dibuja cada tecla en SVG con `setImage` y su estado 0 / 1 con `setState`), `ui/pi.html` (inspector de
  propiedades: ajustes de la tecla, `setSettings`; ajustes del plugin, `setGlobalSettings`) y `vendor/ws` (biblioteca WebSocket,
  MIT, copiada). Escucha el estado en el **47701** (`remote.notify_port2`; el 47700 es de Touch Portal). **No cambiar los UUID de
  las acciones ni las claves de sus ajustes** (`func`, `op`, `inst`, `num`, `key`, `val`, `mode`, `label`, `show`, `light`): los
  perfiles los guardan. Al cambiarlo: subir `VERSION` en `dev/streamdeck/gen.py`. Prueba `t_streamdeck.py` (un Stream Deck de
  mentira, `sd_fake.js`, y el inspector en Chromium); se valida con `npx @elgato/cli validate`. No se ha probado con un Stream
  Deck de verdad desde aquí.

### Fuera de `es/`

- `dev/` — fuentes, pruebas y scripts (ver `dev/README.md`). `dev/PLAN.md` — plan acordado (los cuatro pasos están hechos) e ideas.
- `dev/DISENO_ENTRADA_DIRECTA.md` — **en curso**: leer los mandos directamente en vez de por la lista de cambios de DCS (los ejes
  colgados no tienen arreglo con reglas: a fondo no se sueltan nunca, a medias tardan `axis_release`). Fase 0 hecha (v0.37.2:
  `H.inputApiDump` anota lo que ofrecen `Input`, `DCS` y el entorno, líneas `diagnostico entrada:` —desde la v0.39.1 solo si `c6input.dll` no se puede cargar—;
  `t_diag_entrada.py`): DCS no tiene ninguna función que dé el estado de un eje. Fases 1 y 2 hechas (v0.38.0: comparar; v0.39.0:
  la cámara con la lectura directa, eje a eje, tras comprobarlo; ver `hook_mandos.lua`). Botones y memoria de lo comprobado, v0.40.0. Fase 3 (v0.41.0): `axis_release` ya no se enseña en el configurador con la lectura directa; en el mod sigue actuando sobre los ejes que van por DCS (un mando que la DLL no encuentra, un eje aún sin comprobar).
- `dev/en/` — traducción del configurador (`apply.js`, `es_en.json`). `dev/configurador/gen/` — su versión inglesa generada.
- `CHANGELOG.md` — una entrada por versión (es también el texto de la Release).

## Idiomas

- **Mod:** opción `language` (`en` | `es`; sin definir o no válida, inglés). Los avisos se escriben en español (ASCII) donde se
  generan y `i18n.lua` (`H.tr`; en el motor `C.tr`, que el hook deja en `bus.tr`) los traduce **al mostrarlos**: `ovShow` (todo
  `H.overlay` / `H.notice`), `H.NOTE.msg`, el aviso de LensDOF (`osd`) y los nombres sueltos del estado («Automatico», «sin vistas»).
  Es una tabla de patrones de Lua anclados (`{ patron, sustitucion }`, con capturas): **un aviso nuevo necesita su entrada**
  (`t_idioma.py` busca en el código los textos que se muestran y falla si alguno no tiene traducción). Los logs no se traducen.
  Las pruebas van en español (`language = 'es'` en `test_base.lua` y `cfg_usuario.lua`); el paquete, en inglés.
- **Configurador:** un solo HTML con el programa dos veces (español e inglés). `build.sh` monta el programa en español, lo traduce
  con `dev/en/apply.js` + `dev/en/es_en.json` (sustituye cadenas del JS: **un texto nuevo con acentos sin entrada hace fallar el
  build**; los que no llevan acentos hay que añadirlos a mano; cuidado con las cadenas que son a la vez clave de código;
  `dev/en/usadas.js` quita las traducciones que ya no se usan) y guarda la
  versión inglesa en `dev/configurador/gen/app_en.js` con su sello (`app_en.sello`). Con node + acorn (`NODE_PATH`) se regenera; sin
  ellos (GitHub Actions) se usa la guardada si el sello coincide: **hay que ejecutar `build.sh` con acorn antes de publicar**.
  `nx_boot.js` elige el idioma (`?lang=`, `localStorage c6d_lang`, navegador) y carga ese programa; `window.C6D_LANG`. Una
  configuración nueva o un archivo sin `language` toma el idioma del configurador. Las pruebas abren la página con `?lang=es`.
- **Plugin de Touch Portal:** en inglés (ver «Plugin de Touch Portal»). **`es/README.md`**: el manual completo en inglés, a mano
  (traducción del LEEME: **un cambio en el LEEME va también en el README**); su «Options reference» la genera `build.py` con los
  textos de `dev/schema/opciones_en.py` (una opción nueva necesita su texto ahí: si falta, `build.py` falla).
- **`Actualizar.ps1`:** cada mensaje con `L 'español' 'inglés'`; en español si Windows está en español (`Get-UICulture`) o con
  `-Idioma es`; `Install.cmd` = `Actualizar.cmd`. El indicador de depuración se traduce palabra a palabra (`DBG` en `i18n.lua`).

## Modo cabina (`hook_cabina.lua`)

- En F1 los ejes del mod mueven la cabeza con `iHeadTracker{PosX,PosY,PosZ,Yaw,Pitch,Roll}Normed` (los de TrackIR, los seis a la
  vez). Al empezar mide la cabeza neutra (`CB.zero`) y, si el avión no es conocido, calibra la escala por unidad (`CB.K`, la de
  `limits_6DOF`; A-10C 0,6 / 0,3 / 0,25 m y 178 / -120 / -90 °, X positivo = atrás) y el retraso (2 fotogramas en DCS). La escala NO
  cambia con los límites. Avión conocido (`H.CBM.get`): escala y retraso guardados, sin calibrar (`toPit(now, st)`); carga los
  desfases y, si la firma coincide y la cabeza neutra está a < 3 cm, los topes. Guarda (`memSave`) al entrar, al salir, al apagar y
  cada 10 s si hay topes o casillas nuevas (`CB.memDirty`).
- **Topes** (`checkStops`): DCS limita la cabeza a `limits_6DOF` DESPUÉS de sumar lo que la mueve el giro (ojos 0,12 m delante del
  cuello; mirando atrás el cuerpo se aparta: a 180°, 0,25 m a un lado y 0,15 m adelante). Por eso los topes (`CB.lim`) van en lo
  medido y lo pedido se limita a tope − desfase (+2 cm, para que un tope falso se corrija solo). El desfase (`CB.off`, medido −
  pedido) se sigue fuera de los topes a 6 mm/° girado (0,5 mm/fotograma sin girar) y por casillas de giro de 15° (`CB.otab`, `abin`).
  Tope = pedido + desfase − medido > 3 cm mientras lo pedido va hacia allí y la cabeza avanza < 30 % (3 fotogramas), y solo a su lado
  de la cabeza neutra, a 5 cm como poco.
- **Salida a onboard** (`views.cockpit_exit`): `exitCheck` sale en cuanto lo pedido llega a un tope ya medido y se sigue empujando
  (`EXIT_PUSH = 0`, a petición del usuario) → `goOut`: `iCommandViewFreeJump`, Normed a cero en el mismo fotograma y
  `Btn('cockpit_out', 'id,px,py,pz,Fx,Fy,Fz,Ux,Uy,Uz,cur×6')` (pose en ejes del avión + ejes suavizados, para la inercia) →
  `CH.fromCockpit` (onboard con esa pose, sin viaje; `CH.curIn`). Hasta que llega `ch` el hook pone la cámara (`CB.outL`).
- **Vuelta** (`outFrame`): si la cámara está en la caja (topes medidos − 6 cm; lados sin medir al mayor tope medido, ≥ 0,3 m),
  guiñada < 170, cabeceo < 85, alabeo < 80, FOV 20-140 y un giro ya visto (`otabNear`: su casilla o una vecina) → cabeza = medido −
  desfase; `backFrame`: `iCommandViewCockpit` y DESPUÉS los Normed. Fuera, `smoothAxes` sigue llevando `CB.cur` (inercia).
- **Lo que hace DCS en los cambios** (grabaciones del 12-11): al salir, ~8 fotogramas de F11 no hacen caso de `LoSetCameraPosition`
  y ponen la cámara de la cabina MÁS otra vez el desplazamiento de los Normed; al volver, el primer fotograma de la cabina igual. Con
  los Normed a cero al salir y fuera, y mandados solo tras `iCommandViewCockpit`, no hay salto (confirmado con el F/A-18C).
- **A mano** (Touch Portal): `cockpit_swap` → `H.cockpitSwap` (`CB.req` = 'out' en `pitFrame`, 'in' en `outFrame`: si no cabe, corte
  a la pose recortada a la caja). Estado `cockpit=0/1/2` (`H.cockpitState`). Si F11 no entra en 1,5 s, `CB.noExit`.
- Con el modo encendido `cockpitTick` no quita la capa del mod y `tick()` calcula los ejes fuera de F11.
- **Grabación:** líneas `H ev <suceso>` y, cada fotograma, `H c <t> <fase> | ax … | w … | c … | m … | <vel. mov.> <vel. giro> |
  <vista> | o … | lim …` (ejes, pose pedida, comandos Normed, pose medida, desfase, topes).
- **Ampliar la caja:** `limits_6DOF` en un bloque `ViewSettings["<tipo>"]` de `Config\View\Server.lua` (Saved Games o instalación),
  DCS reiniciado: probado con el F/A-18C (`FA-18C_hornet`, topes ~0,6 m).
- **Sondas (A-10C II):** en la cabina `LoSetCameraPosition` no mueve la cabeza de sitio (solo la gira); transpose,
  `iCommandViewCamera*` y `iCommandView*Abs` no sirven; `iHeadTrackerPosX/Y/Z` (sin Normed) mueven hasta 20 m pero DCS los ignora
  mientras llegan giros Normed; `iCommandViewFreeJump` pasa a F11 en 1 fotograma e `iCommandViewCockpit` vuelve en 1; en F11 se ve el
  modelo exterior. En multijugador solo vale la cabina del avión propio.

## Reglas del código

- **Lua 5.1** (DCS): nada de `goto`, `//`, operadores de bits ni `table.unpack`. Comentarios y textos de log en Lua **sin acentos ni
  ñ** (ASCII). Todo lo que toque APIs de DCS va en `pcall`; un fallo del mod nunca debe romper DCS. Sintaxis: `texluac -p` (es Lua
  5.3: para buscar globales sueltas, `texluac -l -p` y `_ENV "nombre"`) o `lupa.lua51` con `loadfile`. `luacheck` (`.luacheckrc`,
  `apt install lua-check`) no debe dar avisos: lo comprueba `t_luacheck.py` (se salta si no está instalado), junto con el ASCII.
- **Configuración** (esquema único): toda opción nueva va en (1) `dev/schema/opciones.py` (ruta, tipo, límites, valor de seguridad,
  texto; el orden es el de `toLua`), (2) su valor en `es/Saved Games/DCS/Config/Camera6DOF.lua` si el paquete la usa, (3) `python3
  dev/schema/build.py` (regenera las reglas de `sanitize()` en `shared.lua`, `DEFAULTS` / `RULES` / `ORDER` / `KNOWN_KEYS` de
  `schema_gen.js` y la «Referencia de opciones» del LEEME) y `sh dev/configurador/build.sh`, (4) el campo en `ui_*.js` y, si hace
  falta, la línea en `toLua` de `logic_mod.js` y la explicación en `es/LEEME.md` y `es/README.md` (y el texto en inglés en `dev/schema/opciones_en.py`). Lo que no cabe en una regla va a mano después de
  `applyRules()` en `sanitize()` y en `mergeConfig()`, y en el esquema como `t='custom'`. `t_schema.py` lo comprueba. **Nada de
  valores por defecto en el código**: si el usuario cambia sus ajustes, se actualizan el `Camera6DOF.lua` del paquete (sin ejes ni
  botones) y `dev/tests/fixtures/cfg_usuario.lua`, y se ejecuta `build.py` (`t_cfgdef2.py`).
- **Hook ↔ motor**, solo por las colas de `H.EN.bus`. Hook → motor (`H.toExport`): mensajes `call` con `return Camera6DOF_X(...)`
  (`Set`, `BM` —solo 'enter'—, `Btn`, `Rec`, `Reload`), que el motor analiza con un tokenizador estricto (`parseCall`; caracteres de
  texto `[%w%.,%+%-_ ]`; es también lo que guarda el grabador): al añadir una función o un argumento, revisar `BRIDGE_FN` y el límite de
  argumentos. `Camera6DOF_Set` va cada fotograma mientras hay ejes movidos (si no cambia, cada 0,3 s; el motor para la cámara tras 1 s
  sin órdenes, `WATCHDOG`). Motor → hook: `res` (también órdenes rechazadas), `bm`, `tgt`, `view`, `az`, `rec` (`1|0 <archivo>`), `ch`
  (`1 <grupo>\t<unidad>\t<modo>\t<grupo de la órbita>` o `0`), `rf`, `rt`. En el motor `hookSend(tipo, datos)`; en el hook
  `onEngineMsg` / `linkTick`. El único puerto UDP del mod es el del control remoto (`udp_port + 100`); el estado sale hacia `remote.notify_port` (47700, Touch Portal) y `remote.notify_port2` (47701, Stream Deck).
- **Orden de los argumentos:** `Camera6DOF_Set(fwd, up, right, pan, tilt, roll, modo, mmul, tmul, nivelado, banderas, fov)` (banderas:
  1 seguimiento, 2 zoom automático, 4 cámara en mano, 8 seguimiento fijo; `modo` no se usa), `Camera6DOF_BM('enter', capa, mapa, fov,
  duracion, 0)` y `Camera6DOF_Btn(nombre, arg, fov, mapa, codigoF11)`. `dev/grabador/reproducir.lua` pasa al formato actual las órdenes
  de grabaciones antiguas (`oldCall`): si cambia el formato, añadir allí la conversión.
- **Codificaciones:** `plugin.ps1` UTF-8 **con BOM** y **CRLF**; `entry.tp` UTF-8 sin BOM, sangría de 2; `switch_instance.ps1` ASCII;
  `*.cmd` CRLF (`.gitattributes`); `LEEME.md` UTF-8.
- **Plugin de Touch Portal** (v42, en inglés): **todo sale de la tabla de `dev/touchportal/gen.py`**, que genera `entry.tp` y
  `tablas.ps1` (texto de cada opción → orden del mod, en inglés y con los textos antiguos en español para las páginas viejas; textos
  de los estados; `$STATEDEFS`). `plugin.ps1` (a mano) carga `tablas.ps1`. Al cambiarlo: subir `VERSION` en `gen.py` y decir al
  usuario que lo reimporte. Estructura: subcategorías (`subCategoryId`, API 7) para acciones y eventos; `parentGroup` para los
  estados; `entry.tp` solo lleva los estados del destino (`camera6dof.cur.*`) y los de cada instancia los crea
  el plugin con `createState` (`Make-InstStates`): los de la 1 (`i1.*`) siempre, al arrancar —la página del paquete los usa y con una sola instancia no mostraba datos—, y los de la 2 (`i2.*`) cuando hay dos instancias (`Ensure-InstStates`). **No cambiar identificadores** (acciones, datos,
  estados, eventos): las páginas los guardan dentro. Un evento admite **un** solo desplegable (`$val`). Los ajustes se reconocen
  por su nombre (cambiarlo borra el valor del usuario). Se prueba con PowerShell 7 de Linux (`t_plugin.py`: un Touch Portal y un mod
  de mentira) y la página con `t_pagina_tp.py`; lo que no se puede probar aquí es Touch Portal de verdad ni PowerShell 5.1. Los estados solo se recalculan (`Update-States`) cuando algo cambia (`$dirty`: estado distinto del mod, destino, ventana activa, ajustes, cambio de página) y cada 0,5 s. **Un texto nuevo del estado del mod (codificado %XX) hay que añadirlo a `$TEXTKEYS` de `plugin.ps1` y a `TEXTKEYS` de `plugin.js`** (v42 / 1.5: faltaban `rt_prev` y `rt_next`).
- **LEEME:** describe el mod como es hoy, sin «(v0.x)» ni historial (eso va en el CHANGELOG).

## Datos conocidos de DCS

- `LoGetCameraPosition` devuelve la cámara del comienzo del fotograma aunque ya se haya llamado a `LoSetCameraPosition` (engine.lua
  guarda la pose puesta y la devuelve al resto del mod; en un jugador, en el hook, devuelve la puesta). FOV mínimo real 3°.
- Orden del fotograma: paso de la simulación → `onSimulationFrame` del hook → dibujo. El hook tiene la API de Export como tabla
  `Export` (78 funciones; faltan las de texturas compartidas y `LoCreateCoroutineActivity`).
- Texto en pantalla: `net.dostring_in('mission', 'a_do_script("trigger.action.outText(...)")')` (en multijugador como cliente no sale).
  Con `debug.overlay` apagado el mod solo muestra los avisos de `H.notice`.
- `Type.level1 == 1` = objetos aéreos: las aeronaves (`level2` = 1 avión, 2 helicóptero), pero también las **bengalas** (sin `Name`) y el piloto eyectado (`Name = 'Pilot'` / `PILOT_…`, `level2 = 3`). Para saber si algo es una aeronave, `S.isAircraft(o)` de `shared.lua` (en los `bm_*`, `B.ctx.isAircraft`; `t_bengalas.py`); no mirar `level1` a mano. Marcadores F11 en `Config\View\Bookmarks\terrains\CameraBookmarks<Mapa>.lua` (km).
- La `PositionAsMatrix` de los objetos trae mal la tercera fila (= la segunda): los ejes del avión salen de las dos primeras con la
  tercera = fila 1 × fila 2 (`objFrame`). `Heading / Pitch / Bank` NO son la actitud del avión (rumbo de la velocidad y trayectoria
  + ángulo de ataque): solo se usan si falta la matriz.
- El tiempo de simulación (`LoGetModelTime`) sigue al reloj real en ms enteros; a ~90 Hz el paso es 11 o 12 ms y tras un tirón hay
  pasos dobles.
- En multijugador solo se puede ver la cabina del avión propio.

## Pruebas (arnés)

`dev/tests/t_*.py` (con `from c6dpaths import *`, `copy_mod(SRC, DIR)` y el SRC por `sys.argv[1]`). `Export = env` (las `Lo*` de la
prueba; el motor las busca ahí y luego en `_G`; `W.gsync()` pasa a `env` las sueltas). El arnés imita la lectura atrasada
(`STALE_READ = false` la quita), `LoGetModelTime` (`W.simT`, `W.paused`), la `PositionAsMatrix` con la tercera fila mal y, con
`W.dcsClock`, el reloj de DCS; `W.gone` quita el avión, `W.texts` guarda los textos. `W.eng` = entorno del motor, `W.env` = su contexto y
funciones. Las órdenes y mensajes en `__Camera6DOF_tap` / `__Camera6DOF_tapIn` (`BUS.msgs(tipo)`); lo enviado por UDP en `BUS.log`.
Modo cabina: `t_cabina.py` (sin salida), `t_cabina_out.py`, `t_cabina_inercia.py`, `t_cabinas.py` (cabinas conocidas; `lfs.currentdir`
y `lfs.attributes` de prueba). Configurador: Playwright con carpetas simuladas (`t_nx_cfg.py`, `t_nx_datos.py`; con el arnés antiguo, `t_hd_cfg.py`, `t_hd_cab.py`, `t_rt_cfg.py`…). `t_fuzz_ordenes.py`: órdenes del
control remoto, ejes y aviones que desaparecen al azar (ni un ERROR en los logs ni una cámara no válida); otra semilla con `C6D_FUZZ_SEED=n` (una orden remota nueva se añade a su lista `CMDS`).

## Entorno del usuario (para diagnosticar logs)

- DCS Stable en `M:\Juegos\DCS World`. Dos instancias: `Saved Games\DCS` (udp_port 47613, remoto 47713) y
  `Saved Games\DCS.instancia1` (`-w DCS.instancia1`, 47614 / 47714). Comparten por *junction* `Scripts`, `Config\View\Bookmarks` y
  `Mods`; `Config` (resto) y `Logs` son de cada instancia.
- Mandos: 8BitDo (`Controller`), pedales Saitek Pro (alabeo; el zoom va en el mando), VKB (sin botones asignados: los marcadores van por Touch Portal).
  Transiciones de vista: 10 s hasta 1 km, 15 s a 20 km; marcadores 10 s (su configuración = la del paquete; botones de vista `direct`).
  Touch Portal 4.x en tablet (Windows, PowerShell 5.1); su configuración no lleva `language` (hasta que guarde con el configurador, inglés). Juega en multijugador como espectador. Va a ~90 fps.
- Logs útiles: `Logs\Camera6DOF_Hook.log` (o `.alt1.log`), `Camera6DOF_Engine.log`, `Camera6DOF_Commands.log`, `dcs.log` (UTC),
  `%TEMP%\Camera6DOF_TouchPortal.log`, `%TEMP%\Camera6DOF_SwitchHelper.log`, `%TEMP%\Camera6DOF_boot_journal.log`; grabaciones `.c6r`.

## Flujo de cada versión

1. Cambios en `es/` y `dev/`. Configurador: editar `dev/configurador/src/` y ejecutar `sh dev/configurador/build.sh`; con
   `NODE_PATH` donde esté `acorn`, para que regenere la versión inglesa (falla si queda un texto con acentos sin traducir). Plugin:
   editar `dev/touchportal/gen.py` (y `plugin.ps1`) y `sh dev/touchportal/build.sh`; el de Stream Deck, `sh dev/streamdeck/build.sh` (también tras cambiar `dev/touchportal/gen.py`).
2. Pruebas: `python3 dev/tests/run_tests.py` (todas; ~1 min) o, mientras se trabaja, `--cambios` (solo los grupos afectados). No debe
   empeorar respecto a `baseline.txt` (toda en verde: cualquier FAIL es un fallo); si un cambio de comportamiento es intencionado,
   actualizar la prueba y la línea base con `--update-baseline` (no repite las pruebas si ya pasaron con esos archivos) y decirlo.
   Añadir pruebas nuevas para lo nuevo. **Una sola pasada completa por versión basta** (`dev/release.sh` usa `--si-cambia`).
3. Si `CHANGELOG.md` tiene una sección `## Próxima versión` (cambios ya en `main` sin publicar), convertirla en la de la versión
   nueva. Subir la versión en: `shared.lua` (`M.VERSION`), cabecera de `Config/Camera6DOF.lua`, `es/LEEME.md` (título y mensaje «listo»), título de `es/README.md` (y su mensaje «ready»),
   `dev/configurador/src/nx_ui.js` (pie: «Hecho para Camera6DOF vX»; los «v0.28.0 o posterior» de los mandos no se tocan), y la
   entrada en `CHANGELOG.md`.
4. `sh dev/release.sh X.Y.Z` (comprueba lo anterior y crea `dist/Camera6DOF_vX.Y.Z_ES.zip`; `dist/` no se versiona).
5. Commit en `main` con mensaje `vX.Y.Z: resumen` y push. **Desde las sesiones de Claude no se pueden subir tags** (403): se publica
   lanzando el workflow, que crea el tag en el último commit de `main`:
   `gh api --method POST repos/D3liverator/DCS-Camera6DOF/actions/workflows/release.yml/dispatches -f ref=main -f 'inputs[tag]=vX.Y.Z'`.
6. La Release la crea **GitHub Actions** (`.github/workflows/release.yml`): genera el zip con `dev/release.sh` y usa como notas la
   sección `## vX.Y.Z` del CHANGELOG (`dev/notas_release.py`, cada párrafo y punto en una línea), así que la entrada debe decir qué
   cambia, qué reinstalar o reimportar y qué probar. Desde las sesiones de Claude no se pueden crear ni editar Releases por la API y
   `gh` solo funciona por REST. Comprobar: `gh api repos/D3liverator/DCS-Camera6DOF/releases/tags/vX.Y.Z --jq '.html_url,
   .assets[].name'` y, si no aparece, `gh api repos/D3liverator/DCS-Camera6DOF/actions/runs --jq '.workflow_runs[0] | .status,
   .conclusion, .html_url'`. Rehacer la Release de un tag: el mismo `dispatches` (se construye desde `main`); con
   `-f 'inputs[solo_notas]=true'` solo cambia el título y las notas.
7. Contestar al usuario con el enlace de la Release, un resumen de los cambios y lo que tiene que probar, y mandarle el zip por el chat.
