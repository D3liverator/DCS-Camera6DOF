# Camera6DOF — instrucciones para Claude

Mod de DCS World para manejar la cámara libre (F11) y las vistas externas con seis ejes (mando, pedales, SpaceMouse…),
pensado para **cámara de airshow** (vista de espectador, nunca desde avión propio; nada militar). Autor: **Deliverator**.
El usuario (Arsen) habla en español: respuestas, textos del mod, LEEME, configurador y commits en **español**.

## Estructura

**Todo el mod corre en el hook de DCS** (entorno GUI; desde la v0.15.0 no hay modo Export). Tiene dos partes en el mismo proceso:
**el hook** (`Camera6DOF-hook.lua` y `hook_*.lua`: mandos, botones, zoom, control remoto) y **el motor** (`engine.lua` y sus módulos:
mueve la cámara; hasta la v0.15.0 se llamaba `export.lua` y su log `Camera6DOF_Export.log`, ahora `Camera6DOF_Engine.log`). Desde la
v0.16.0 se hablan por **dos colas en memoria** (`H.EN.bus`: `inbox` = órdenes del hook, `outbox` = mensajes del motor), sin UDP. En
este documento y en el código, «Export» en nombres antiguos (`H.toExport`, «hook → Export») es el motor. `Scripts/Camera6DOF/export.lua`
ya no existe (v0.16.1): la línea antigua de `Scripts\Export.lua` hay que quitarla (`Actualizar.ps1` la quita; si se queda, `Export.lua` da error).

- `es/` — **lo que se publica** (el zip de cada Release es esta carpeta). `es/Saved Games/DCS/` se copia en la carpeta
  Saved Games del usuario.
  - `Scripts/Hooks/Camera6DOF-hook.lua` — entorno GUI (desde v0.6.1 repartido en módulos `Scripts/Camera6DOF/hook_*.lua`, que
    carga `hookModule()` en orden; NUNCA poner módulos en `Scripts/Hooks`: DCS ejecuta como hook cualquier .lua de esa carpeta).
    El hook principal tiene la configuración, el canal con Export, los marcadores, el envío de órdenes, `tick()`, `H.viewKind()` y
    los callbacks. Lo que comparten las partes está en la tabla `H` (`H.cfg`, `H.log`, `H.FEATS`, `H.curLayer`, `H.extActive`,
    `H.Z`…); lo que usa una sola parte es `local`. Si una variable local pasa a usarse en otro módulo, convertirla en `H.x` en
    todos los sitios (definición y usos).
    - `hook_input.lua` — botones (`FEATS`, `featPress`, shift), capa de entrada (`buildLayer`, `poll`, `isFreeCam`), ejes
      (`computeTargets`), velocidad aumentada y subir / bajar.
    - `hook_zoom.lua` — zoom por campo de visión (único modo desde v0.6.3; `'off'` lo desactiva), límites de View.lua `DZ`
      (no se aprenden durante 1,5 s tras un cambio de vista o tras pedir una vista con `H.zoomViewRequested`) y zoom automático
      (`AZ`).
    - `hook_viewcmd.lua` — `H.sendBtn(nombre, arg)`: desde v0.11.0 (paso 4) los botones de vista, de marcadores, ir a marcador N y la
      vista de avión solo se mandan a Export (`Camera6DOF_Btn`), con el FOV, el mapa y el comando de F11 (`vwResolve`), que solo
      sabe el hook. El hook ya no decide nada de las vistas: lee mandos y botones, la pila de entrada (`enter`), el zoom (FOV,
      `DCS.setCurrentFOV` solo existe aquí), el zoom automático, el control remoto y el cambio de instancia.
    - `hook_remote.lua` — control remoto UDP (Touch Portal).
    - `hook_instance.lua` — cambio de instancia (`switchInstance`).
    - `hook_cabina.lua` — **modo cabina** (v0.17.0; desde v0.17.1 solo en la cabina; `H.CB`, `H.cockpitTake` = botón «Tomar Cabina» /
      `take_cockpit` / `views.cockpit`, `H.cockpitStep` en `onSimulationFrame` después del motor): en F1 los ejes del mod mueven la cabeza
      con `iHeadTracker{PosX,PosY,PosZ,Yaw,Pitch,Roll}Normed` (los de TrackIR; los seis a la vez). Calibra al empezar la escala de cada uno
      (por avión: la de `limits_6DOF`; en el A-10C 0,6/0,3/0,25 m y 178/-120/-90 grados por unidad, X positivo = atrás, sin tope al pasar
      de 1 con un solo eje; en uso real DCS limita la cabeza a `limits_6DOF`: A-10C arriba 0,1, abajo 0,3, lados 0,25 m) y el retraso (2 fotogramas
      en DCS). Topes (`checkStops`, v0.17.4): DCS limita la cabeza DESPUÉS de sumar lo que la mueve el giro (ojos 0,12 m por delante del
      cuello y, mirando atrás, el cuerpo se aparta: a 180°, 0,25 m a un lado y 0,15 m adelante), así que los topes (`CB.lim`) van en lo
      medido y lo pedido se limita a tope − desfase (+2 cm, para que un tope falso se corrija solo). El desfase (`CB.off`, medido − pedido)
      se sigue fuera de los topes a 6 mm/° girado (0,5 mm/fotograma sin girar) y por casillas de giro de 15° (`CB.otab`) para cuando
      está en el tope; tope = pedido + desfase − medido > 3 cm mientras lo pedido va hacia allí y la cabeza avanza < 30 % (3 fotogramas), y (v0.19.1) solo si queda a su lado de la cabeza neutra, a 5 cm como poco (con giros grandes salían al otro lado y cerraban la caja). Ampliar `limits_6DOF` en `Config\View\Server.lua` (bloque `ViewSettings["FA-18C_hornet"]`, DCS reiniciado) funciona: probado el 12-11 en la instalación (topes ~0,6 m); la escala por unidad Normed NO cambia con los límites. La v0.17.0 pasaba a F11 en órbita libre en el tope, pero los
      giros mueven los ojos (cuello) y saltaba sin motivo: se quitó en la v0.17.1. **v0.21.0** (`views.cockpit_exit`, a petición del usuario):
      salida a **onboard** (no órbita libre: gira con el avión): `exitCheck`: sale en cuanto lo pedido (+ desfase) llega a un tope ya medido y se sigue empujando (`EXIT_PUSH` = 0 desde la v0.21.4, a petición del usuario; antes 5 cm más allá y se notaba la parada) →
      `goOut`: `iCommandViewFreeJump` + `Btn('cockpit_out', 'id,px,py,pz,Fx,Fy,Fz,Ux,Uy,Uz')` (pose en ejes del avión) → control.lua
      `CH.fromCockpit` (onboard con `CH.bm` = esa pose, sin viaje ni marcador); hasta que llega `ch` el hook pone la cámara (`CB.outL`).
      `outFrame`: vuelve si la cámara está en la caja (topes medidos − 6 cm; lados sin medir al mayor tope medido, ≥ 0,3 m), guiñada < 170,
      cabeceo < 85, alabeo < 80, FOV 20-140 y (v0.21.1) un giro ya visto en la cabina (`otabNear`: su casilla o una vecina; mirando atrás el cuerpo se aparta 0,2 m) → cabeza = medido − desfase (`CB.otab`), `backFrame`: `iCommandViewCockpit` y DESPUÉS los Normed (v0.21.1: con los Normed antes, el primer fotograma de la cabina salía con la cabeza neutra; sin confirmar en DCS, evento `H ev vuelta: primer fotograma…`). v0.21.2: al salir, ~8 fotogramas de F11 no hacen caso de `LoSetCameraPosition` (las líneas `R` de la grabación) y DCS pone la cámara de la cabina MÁS otra vez el desplazamiento de los Normed; al volver, el primer fotograma igual: por eso los Normed van a cero con `iCommandViewFreeJump`, a cero mientras está fuera y solo se mandan tras `iCommandViewCockpit` (deducción, sin confirmar). La onboard de chase.lua usa `C.free.mul()` (velocidad aumentada y ajuste), como el modo cabina (confirmado el 12-11 con el F/A-18C: sin salto al salir ni al volver). v0.21.3: inercia: `cockpit_out` lleva 16 valores (los 6 últimos = `CB.cur`, ejes suavizados) → `CH.fromCockpit(..., cur)` / `CH.curIn` (lo aplica `CH.start` si es de < 2 s); fuera `smoothAxes` sigue llevando `CB.cur` y al volver no se pone a cero (`t_cabina_inercia.py`). v0.22.0: a mano desde Touch Portal: `cockpit_swap` → `H.cockpitSwap` (`CB.req` = 'out' en `pitFrame` / 'in' en `outFrame`: si no cabe, corte con la pose recortada a la caja, giro ±165/±80/±75 y FOV 20-140); estado `cockpit=0/1/2` (`H.cockpitState`), plugin v24 (estado `cockpit` Apagado/Dentro/Fuera y `cockpit_color`). Si F11 no entra en
      1,5 s, `CB.noExit` (se queda con topes). Pruebas: `t_cabina_out.py` (`t_cabina.py` va con `cockpit_exit=false`).
      Con el modo encendido `cockpitTick` no quita la capa del mod y `tick()` calcula los ejes fuera de F11.
      Desde v0.17.2 escribe en la grabación (si el motor graba: `__Camera6DOF_C.rec.note`) líneas `H ev <suceso>` y, cada fotograma,
      `H c <t> <fase> | ax … | w … | c … | m … | <vel. mov.> <vel. giro> | <vista> | o … | lim …` (ejes, pose pedida, comandos Normed, pose medida; desde v0.17.4 desfase y topes).
      Lo aprendido con las sondas v0.16.3-v0.16.9 (A-10C II, un jugador): en la cabina `LoSetCameraPosition` no mueve la cabeza de sitio
      (solo la gira) y transpose / `iCommandViewCamera*` / `iCommandView*Abs` no sirven; `iHeadTrackerPosX/Y/Z` (sin Normed) mueven hasta
      20 m o más pero mientras llegan giros Normed (y ~1 s después) DCS los ignora; `iCommandViewFreeJump` pasa a F11 en 1 fotograma con
      la cámara en su sitio e `iCommandViewCockpit` vuelve en 1; en F11 se ve el modelo exterior (dentro de la cabina se nota el cambio).
    - `hook_engine.lua` — **arranca el motor en el hook** (v0.14.0; desde la v0.15.0 el motor solo corre ahí): carga `engine.lua` en un
      entorno propio cuyas funciones `Lo*` se buscan en la tabla `Export` del hook (o en `_G` si hay una suelta: solo en las pruebas),
      y con las colas `__Camera6DOF_bus`; lo arranca en `onSimulationStart` (`H.engineStart`), lo para en `onSimulationStop`
      (`Camera6DOF_Stop`) y en cada `onSimulationFrame` lo llama después de `tick()` (`H.engineFrame` → `Camera6DOF_Frame`). DCS llama al hook después
      de mover los aviones y antes de dibujar: la cámara va con los aviones del mismo fotograma y **no se prevé nada** (la previsión
      `C.ahead`, `hook_camera`, `hook_probe` y las opciones `engine`, `hook_camera` y `track.predict` se quitaron en la v0.15.0).
  - `Scripts/Camera6DOF/engine.lua` — motor (lo carga `hook_engine.lua`, o `dev/grabador/reproducir.lua` en una reproducción) (solo la entrada): carga los módulos con su entorno (`module()`), colas con el hook (`linkTick` vacía `inbox` al empezar el fotograma; `hookSend` deja en `outbox`) y API `Camera6DOF_*`. Los módulos reciben el contexto
    común `C` (`C.cfg`, `C.log`, `C.S`, `C.BM`, `C.hookSend`, `C.noteError`, `C.lastApplied`, `C.vec`, `C.views`, `C.free`, `C.chase`, `C.motion`, `C.camObs`):
    - `director.lua` — cada fotograma (`D.frame`): orden fijo canal → marcadores → vista de avión → movimiento (solo en F11); anota en el log
      «director: vista …, camara: …» cuando cambia la vista o quién lleva la cámara.
    - `views.lua` — vista en la que está la cámara: `V.layer` / `V.kind()` = `'free'` / `'object'` / `'none'` (lo que avisa el hook). Desde
      v0.10.0 el mod solo actúa en F11: no detecta F2 ni mapa ni hace transiciones con las vistas de DCS (`transition.lua` y `bm_nav.lua`
      se quitaron).
    - `freecam.lua` — `FC.step` (ejes, seguimiento, nivelado, cámara en mano) y `FC.set` (= `Camera6DOF_Set`).
    - `vec.lua` — vectores y cuaterniones.
    - `motion.lua` — modelo de movimiento único (desde v0.9.0, paso 3 del plan): `travel` / `step` llevan a cero el desfase con un
      objetivo (que puede moverse) en el tiempo dado, saliendo con la velocidad de la cámara (`C.camObs`, medida por el director al
      empezar cada fotograma; en bookmarks.lua `ctx.camVel`). Todos los viajes van con él (marcadores, saltos de grupo, vista de avión, giro al empezar el seguimiento).
    - `control.lua` — botones (desde v0.11.0, paso 4 del plan): `Camera6DOF_Btn` → `K.button`; decide según la vista (entrar en F11
      con `LoSetCommand`, lo pendiente hasta que llega la capa CameraFree, vista de avión, marcadores de F11 o del avión, salto de grupo,
      ir a marcador N). `K.tick` en el director.
    - `chase.lua` — vista de avión (desde v0.8.0, paso 2 del plan; desde v0.9.0 sustituye a la F2 y la vista de objeto de DCS, que el mod
      ya no usa: los botones de esas vistas la encienden): en F11 sigue a un avión por `LoGetObjectById` (la encienden y apagan
      los botones, control.lua; `CH.command('next'|'prev'|'leader'|'mode_chase'|'mode_onboard'|'out_next'|'out_prev'|'orbit_on'|'orbit_off'|'orbit_toggle')`; órbita de grupo desde v0.11.5: `CH.orbit`, centro de la formación `groupCenter`; avisa al hook con `ch`). El director le da la cámara antes
      que a `FC.step`; un salto de grupo o salir de F11 la apagan. Desde v0.9.4 dos modos (`CH.mode`, `CH.command('mode_chase'|'mode_onboard')`):
      persecución (botón F2; marcadores de F11) y onboard (botón de la vista de objeto; cámaras fijas en el avión: los marcadores del avión,
      kind 'chase' en bookmarks.lua → `CH.goLocal`, archivos `CameraObject\<tipo>.lua`, los de la vista de objeto de DCS).
      Desde v0.14.0 un tercer modo, **órbita libre** (`'ofree'`; `take_orbit_free`, `view_orbit_free`, `views.orbit_free`): `CH.step`
      devuelve `'carry'` (lleva la cámara con lo que se movió el avión o el centro del grupo, `freeOrbit`, `CH.fprev`) y el director llama
      después a `FC.step` (los seis ejes, nivelado, seguimiento…); `FC.carry(d)` mueve lo que freecam recuerda de la posición.
    - `route.lua` — **recorridos de cámara** (v0.18.0, `C.route`): listas propias de keyframes por mapa, aparte de los marcadores
      (`Config\View\Bookmarks\Camera6DOF_Recorridos_<Mapa>.lua`: `Camera6DOF_Recorridos` = { name, loop } y `Camera6DOF_Keyframes` =
      { route, pos, dir, up, fov, t }, pos en metros, t = segundos para llegar desde el anterior; el del primero = viaje inicial y, en
      bucle, el tramo de cierre). Botones `rt_add | rt_del | rt_new | rt_next | rt_prev | rt_loop | rt_play | rt_stop` (control.lua;
      dos `rt_play` en menos de 1 s = corte; fuera de F11 entra y empieza sin viaje). Curva: Hermite por tramos con tangentes de
      Catmull-Rom según los tiempos (posición, cuaternión normalizado y FOV). La reproducción es un viaje de bookmarks.lua
      (`BM.routeStart`, `B.tr.route.pose(now)`): seguimiento, nivelado, cámara en mano y «mover un eje lo suelta» salen solos. El
      viaje inicial usa `motion.lua` con el recorrido como destino que se mueve (en bucle entra con su velocidad). Zoom: mensaje `rf
      <n> <fov>` al hook (deja de mandar si se toca el zoom o con zoom automático); estado `rt` para Touch Portal (`rt=…` en el
      estado remoto). El archivo se relee si cambia (`lfs.attributes` modification): el configurador lo edita (`ui_rt.js`).
      v0.19.0: `rt_goto N` (reproducir el recorrido N; en el control remoto `C6R1 <ms> rt_goto N`, como `bm_goto`) y edición con un
      keyframe actual por recorrido (`RT.cur`): `rt_kf_next | rt_kf_prev | rt_kf_goto N` (viaje con `BM.goPose`, la duración de los
      marcadores; dos veces = sin viaje), `rt_kf_set` (sustituye, conserva t), `rt_kf_ins` (inserta detrás), `rt_kf_del`; `rt_cur` en el estado.
    - `recorder.lua` — grabador (desde v0.7.0): con `debug.record` o `Camera6DOF_Rec('on'|'off'|'toggle')` envuelve las API
      `Lo*` y escribe `Logs\Camera6DOF_Rec_*.c6r` (formato en la cabecera del archivo). Herramientas en `dev/grabador/`
      (`resumen.py`, `reproducir.py`). Si Export pasa a leer otra API de DCS, envolverla también en `wrapAll()` y simularla en
      `dev/grabador/reproducir.lua`, o la reproducción dejará de coincidir (`t_grabador.py` R7). La hora en Export es
      `C.now()` (la del comienzo del fotograma, desde v0.7.1; desde v0.8.1 suavizada con `C.frameClock`, porque `os.clock` en DCS va a
      saltos de 1 ms y hacía vibrar lo que se mueve con la velocidad): no usar `os.clock()` en código nuevo del motor. El tiempo de
      simulación es `C.modelTimeMs()` (`LoGetModelTime`, líneas `T` del grabador; `U` al empezar `Camera6DOF_Frame`).
    Las pruebas copian toda la carpeta `Scripts/Camera6DOF/` (`copy_mod` en `dev/tests/c6dpaths.py`): un archivo nuevo no hay que apuntarlo en ningún sitio.
  - `Scripts/Camera6DOF/bookmarks.lua` — marcadores (estado, `M.step`, `M.command`, `M.onboardPick`); desde v0.6.3 carga sus partes
    con `loadModule()` y comparten la tabla `B` (`B.M`, `B.log`, `B.ctx`, `B.trk`…; mismas reglas que `H` en el hook). Usa
    `vec.lua` para vectores y cuaterniones. Partes: `bm_files.lua` (archivos y marcador ↔ pose), `bm_world.lua` (objetos del
    mundo, `objFrame`, el avión al que mira la cámara `camNearest`, `groupInfo`), `bm_track.lua` (seguimiento de objetivo),
    `bm_groups.lua` (grupos cercanos, salto de grupo, `viewInfo`, `bmPreview`).
  - `Scripts/Camera6DOF/shared.lua` — carga y saneado de la configuración, logs, `M.VERSION`.
  - `Scripts/Camera6DOF/switch_instance.ps1` + `Camera6DOF-SwitchHelper.cmd` — vigilante que cambia de ventana de DCS y
    publica la ventana activa (`%TEMP%\Camera6DOF_focus.txt`).
  - `Config/Camera6DOF.lua` — configuración COMPLETA del paquete (desde v0.3.45 el mod no lleva valores por defecto).
    Es la configuración real del usuario; el configurador tiene los mismos valores en `DEFAULTS` (generados en `schema_gen.js`).
  - `Camera6DOF-Configurador.html` — **generado** desde `dev/configurador/src/` (no editar a mano). `ui_hd.js` (v0.20.0): en la pestaña
    View.lua / Server.lua, sección «Límites de la cabeza en cabina» de `Server.lua`: bloques `ViewSettings["NOMBRE"] = …` (`hdBlocks`,
    `hdLimits`, `hdSetLimits`; si el bloque no tiene `limits_6DOF` parte de los de `default_fighter_player`), añadir un avión copiando la
    tabla `ViewSettings = {…}` de su `Views.lua` (`Mods\aircraft\<carpeta>` de la instalación, o importado) con el nombre de
    `make_flyable("…")` de su `entry.lua` (no si usa funciones, p. ej. Mi-24P); los bloques cuentan como cambios al guardar
    (`hdChanges`) y se conservan al reconstruir (`hdCarry`). Probado el 12-11: F/A-18C con el bloque en Saved Games y en la instalación.
  - `TouchPortal/Camera6DOF.tpp` — **generado** desde `dev/touchportal/Camera6DOF/`. `Camera6DOF-Airshow.tpz2` = página del
    usuario (exportada de Touch Portal; ver `dev/README.md`).
- `dev/` — fuentes, pruebas y scripts (ver `dev/README.md`).
- `en/` — traducción al inglés provisional (LEEME, `Update.cmd` y configurador; no va en el zip). El configurador en inglés se
  genera con `node dev/en/apply.js` (ver `dev/en/LEEME.md`); el `README.md` se retoca a mano cuando cambia el LEEME.
- `CHANGELOG.md` — una entrada por versión.
- `dev/PLAN.md` — **plan de actuación acordado** (grabador → vistas propias en F11 → modelo de movimiento único → hook como
  mensajero). Al retomar el trabajo, leerlo y seguir por el primer paso pendiente; al terminar un paso, marcarlo allí.

## Reglas del código

- **Lua 5.1** (DCS): nada de `goto`, `//`, operadores de bits ni `table.unpack`. Comentarios y textos de log en Lua **sin
  acentos ni ñ** (ASCII). Todo lo que toque APIs de DCS va en `pcall`; un fallo del mod nunca debe romper DCS.
- Comprobar sintaxis con Lua 5.1: `python3 -c "from lupa.lua51 import LuaRuntime; ..."` (`loadfile`) o `texluac -p`.
- Configuración (desde v0.5.0, esquema único): toda opción nueva va en (1) `dev/schema/opciones.py` (ruta, tipo, límites, valor
  de seguridad, texto; el orden de la lista es el de `toLua`), (2) su valor en `es/Saved Games/DCS/Config/Camera6DOF.lua` si el
  paquete la usa, (3) `python3 dev/schema/build.py` (regenera las reglas de `sanitize()` en `shared.lua`, `DEFAULTS` / `RULES` /
  `ORDER` / `KNOWN_KEYS` en `dev/configurador/src/schema_gen.js` y la «Referencia de opciones» del LEEME) y
  `sh dev/configurador/build.sh`, (4) el campo en `ui_*.js` (los límites del cuadro numérico salen solos del esquema) y, si hace
  falta, la línea con comentario en `toLua` de `logic_mod.js` y la explicación en `es/LEEME.md`. Lo que no cabe en una regla
  (relaciones entre opciones, ejes, listas) va a mano después de `applyRules()` en `sanitize()` y de `applyRules()` en
  `mergeConfig()`, y en el esquema como `t='custom'`. `t_schema.py` comprueba que lo generado está al día y que el mod y el
  configurador recortan igual.
- El hook y el motor se comunican SOLO por las colas de `H.EN.bus` (v0.16.0; de la v0.4.0 a la v0.15.0, un canal UDP local,
  `link.lua`, que ya no existe: el único puerto UDP del mod es el del control remoto, `udp_port + 100`). Hook → motor (`H.toExport`):
  mensajes `call` con la llamada `return Camera6DOF_X(...)` (`Set`, `BM` —solo 'enter', el aviso de la capa—, `Btn`, `Rec`, `Reload`; `Cmd` se quitó en v0.6.3 y `Chase` en v0.11.1), que el motor analiza con un tokenizador estricto (`parseCall`; el texto de la llamada es también
  lo que guarda el grabador): si se añade una función o un argumento, revisar `BRIDGE_FN` y el límite de argumentos. El motor recoge las órdenes
  al empezar su fotograma y el hook los mensajes en su `tick` siguiente (mismos tiempos que con UDP). `Camera6DOF_Set` va cada fotograma
  mientras hay ejes movidos (si no cambia, cada 0,3 s; el motor para la cámara tras 1 s sin órdenes, `WATCHDOG` en freecam.lua; las
  opciones `send_hz`, `watchdog` y `apply_mode` se quitaron en la v0.16.0; el argumento `modo` de `Set` se conserva pero no se usa).
  Motor → hook: `res`,
  `bm`, `tgt`, `view`, `az`, `rec` (grabador: `1|0 <archivo>`), `ch` (vista de avión: `1 <grupo>\t<unidad>\t<modo chase|onboard>\t<grupo si hay órbita de grupo>` o `0`) (`vk`, la vista que el motor
  devolvía para comprobarla, se quitó en la v0.16.2: la vista es la del hook, `H.viewKind()`; `res` lleva también las órdenes rechazadas) (en el motor, `hookSend(tipo, datos)` o `S.hookFile(tipo)`; en el hook, `onEngineMsg` / `linkTick` y
  `LK.last`). Las pruebas ven las órdenes y los mensajes en `__Camera6DOF_tap` / `__Camera6DOF_tapIn` (`BUS.msgs(tipo)` del arnés). Lua 5.1 admite como mucho 60 upvalues por función: `step()` de freecam.lua tiene 39 (v0.11.1: lo del objetivo para Touch
  Portal, el zoom automático y la cámara en mano van en funciones aparte; el estado va en tablas como `TK` y `SH`; no añadir variables sueltas).
- Codificaciones que hay que conservar: `plugin.ps1` UTF-8 **con BOM** y **CRLF**; `entry.tp` UTF-8 sin BOM, sangría de 2;
  `switch_instance.ps1` ASCII; `*.cmd` CRLF (ver `.gitattributes`); `LEEME.md` UTF-8.
- Plugin de Touch Portal: al cambiarlo, subir `"version"` en `entry.tp` y el `plugin vN` del log de `plugin.ps1`, y decir al
  usuario que lo reimporte. Un evento de plugin de Touch Portal solo admite **un** desplegable (`$val`).
- Orden de los argumentos: `Camera6DOF_Set(fwd, up, right, pan, tilt, roll, modo, mmul, tmul, nivelado, banderas, fov)` (banderas:
  1 seguimiento, 2 zoom automático, 4 cámara en mano, 8 seguimiento fijo; el 16, vista de avión, se quitó en v0.11.0),
  `Camera6DOF_BM('enter', capa, mapa, fov, duracion, 0)` (desde v0.11.1 solo 'enter'; las demás acciones dan error) y
  `Camera6DOF_Btn(nombre, arg, fov, mapa, codigoF11)` (v0.11.0). `dev/grabador/reproducir.lua`
  pasa al formato actual las órdenes de las grabaciones anteriores (`oldCall`): si cambia el formato, añadir allí la conversión.
- Datos conocidos de DCS: `LoGetCameraPosition` devuelve la cámara del comienzo del fotograma aunque ya se haya llamado a
  `LoSetCameraPosition` en ese fotograma (engine.lua guarda la pose puesta y la devuelve al resto del mod; el arnés lo imita con
  `STALE_READ`); FOV mínimo real 3° (no se puede bajar); en F2 no hay capa de entrada (el mod no la usa desde v0.10.0);
  texto en pantalla: `net.dostring_in('mission', 'a_do_script("trigger.action.outText(...)")')` (v0.16.6; la llamada directa a
  `trigger.action` en el entorno 'mission' devuelve el error como texto y no sale nada; en multijugador como cliente no hay textos);
  en multijugador solo se puede ver la cabina del avión propio (no la de otros);
  `Type.level1 == 1` = aeronaves; marcadores F11 en `Config\View\Bookmarks\terrains\CameraBookmarks<Mapa>.lua` (km).
  La `PositionAsMatrix` de los objetos trae mal la tercera componente (= la segunda), pero sus dos primeras filas valen: desde v0.11.3
  los ejes del avión salen de ella con la tercera fila = fila 1 × fila 2 (`objFrame` en bm_world.lua; DCS la pone al día en cada
  fotograma). `Heading / Pitch / Bank` NO son la actitud del avión (Heading = rumbo de la velocidad, Pitch = trayectoria + ángulo de
  ataque en vertical): en los virajes se apartan del morro hasta ~10° (solo se usan si falta la matriz).
  Orden del fotograma en DCS (grabaciones y sondas del 10/11-11): paso de la simulación → `onSimulationFrame` del hook → dibujo; el
  `LuaExportAfterNextFrame` del entorno Export va antes del paso siguiente (por eso hasta la v0.14 había que prever el fotograma siguiente). El hook tiene la API
  de Export como tabla `Export` (78 funciones; faltan solo las de texturas compartidas y `LoCreateCoroutineActivity`); en multijugador
  `LoGetCameraPosition` en el hook devuelve la del comienzo del fotograma aunque se acabe de poner (en un jugador, la puesta).
  Arnés de pruebas: `Export = env` (la tabla Export del hook: las funciones `Lo*` de la prueba; el motor las busca primero ahí y
  luego en `_G`; `W.gsync()` pasa a `env` las sueltas que cambie una prueba antigua); desde la v0.16.2 el arnés imita por defecto la
  lectura atrasada (`STALE_READ = false` la quita), da `LoGetModelTime` (`W.simT`; `W.paused` = juego en pausa), la `PositionAsMatrix`
  con la tercera fila mal, como DCS, y con `W.dcsClock` el reloj de DCS (saltos de 1 ms, pasos de 11/12 ms a 90 fps); `W.gone` quita el
  avión (desaparece) y `W.texts` guarda los textos en pantalla. `W.eng` es el entorno del motor
  y `W.env` recibe su contexto y sus funciones `Camera6DOF_*` / `LuaExport*`. Las pruebas comparan la cámara con el avión del mismo fotograma.
  El tiempo de simulación (`LoGetModelTime`) sigue al reloj real (1,000001) en ms enteros; el usuario va a ~90 Hz (89,9–90,0), así
  que el paso es 11 o 12 ms (12 cada ~9 fotogramas) y tras un tirón DCS recupera con pasos dobles (22/23 ms). El paso que viene no
  se puede saber antes (ver `dev/PLAN.md`, pendiente de los saltitos onboard).

## Entorno del usuario (para diagnosticar logs)

- DCS Stable en `M:\Juegos\DCS World`. Dos instancias: `Saved Games\DCS` (udp_port 47613, remoto 47713) y
  `Saved Games\DCS.instancia1` (`-w DCS.instancia1`, 47614 / 47714). Comparten por *junction* `Scripts`,
  `Config\View\Bookmarks` y `Mods`; `Config` (resto) y `Logs` son de cada instancia.
- Mandos: 8BitDo (`Controller`), pedales Saitek Pro (alabeo y zoom), VKB (desde v0.6.4 sin botones asignados: los marcadores van por
  Touch Portal). Transiciones de vista: 10 s hasta 1 km, 15 s a 20 km; marcadores 10 s (su configuración desde el 10-11 = la del paquete; botones de vista `direct`, sin `views.buttons`). Touch Portal 4.x en tablet
  (Windows, PowerShell 5.1). Juega en multijugador como espectador.
- Logs útiles: `Logs\Camera6DOF_Hook.log` (o `.alt1.log` si estaba bloqueado), `Camera6DOF_Engine.log` (hasta la v0.15.0, `Camera6DOF_Export.log`),
  `Camera6DOF_Commands.log`, `dcs.log` (en UTC), `%TEMP%\Camera6DOF_TouchPortal.log`, `%TEMP%\Camera6DOF_SwitchHelper.log`,
  `%TEMP%\Camera6DOF_boot_journal.log`.

## Flujo de cada versión

1. Cambios en `es/` y `dev/`. Configurador: editar `dev/configurador/src/` y ejecutar `sh dev/configurador/build.sh`.
   Plugin: editar `dev/touchportal/Camera6DOF/` y `sh dev/touchportal/build.sh`.
2. Pruebas: `python3 dev/tests/run_tests.py` (todas; unos 50 s) o, mientras se trabaja, `python3 dev/tests/run_tests.py --cambios`
   (solo los grupos a los que afectan los archivos cambiados: mod / configurador / Actualizar). No debe empeorar respecto a
   `baseline.txt` (toda la línea base está en verde: cualquier FAIL es un fallo); si un cambio de comportamiento es intencionado,
   actualizar la prueba y la línea base con `--update-baseline` (no repite las pruebas si ya se pasaron con esos mismos archivos) y
   decirlo. Añadir pruebas nuevas para lo nuevo (`dev/tests/t_*.py`, con `from c6dpaths import *`, `copy_mod(SRC, DIR)` y el SRC por
   `sys.argv[1]`). **Una sola pasada completa por versión basta**: `dev/release.sh` usa `--si-cambia` y no las repite si la última
   pasada completa fue buena y nada ha cambiado desde entonces.
3. Subir la versión en: `shared.lua` (`M.VERSION`), cabecera de `Config/Camera6DOF.lua`, `es/LEEME.md` (título y mensaje
   «listo»), `dev/configurador/src/ui_e.js` («Hecho para Camera6DOF vX»), y añadir la entrada en `CHANGELOG.md`.
4. `sh dev/release.sh X.Y.Z` (comprueba todo lo anterior y crea `dist/Camera6DOF_vX.Y.Z_ES.zip`; `dist/` no se versiona).
5. Commit en `main` con mensaje `vX.Y.Z: resumen` y push de la rama. **Desde las sesiones de Claude no se pueden subir tags**
   (git y la API devuelven 403): la versión se publica lanzando el workflow, que crea el tag en el último commit de `main`:
   `gh api --method POST repos/D3liverator/DCS-Camera6DOF/actions/workflows/release.yml/dispatches -f ref=main -f 'inputs[tag]=vX.Y.Z'`.
   (Si el usuario sube el tag él mismo, el workflow también se lanza solo.)
6. La Release la crea **GitHub Actions** (`.github/workflows/release.yml`) al llegar el tag (`vX.Y.Z` o `X.Y.Z`, con o sin
   `v`): genera el zip con `dev/release.sh` y usa como notas la sección `## vX.Y.Z` de `CHANGELOG.md`, con cada párrafo y
   cada punto en una sola línea (`dev/notas_release.py`) (por eso la entrada del CHANGELOG debe decir
   qué cambia, qué reinstalar o reimportar y qué probar). Desde las sesiones de Claude **no se pueden crear ni editar
   Releases** por la API (HTTP 403) y `gh` solo funciona por REST (`gh api`), no por GraphQL. Para comprobar que se publicó:
   `gh api repos/D3liverator/DCS-Camera6DOF/releases/tags/vX.Y.Z --jq '.html_url, .assets[].name'` y, si no aparece,
   `gh api repos/D3liverator/DCS-Camera6DOF/actions/runs --jq '.workflow_runs[0] | .status, .conclusion, .html_url'`.
   Para rehacer la Release de un tag ya publicado (notas o zip): `gh api --method POST
   repos/D3liverator/DCS-Camera6DOF/actions/workflows/release.yml/dispatches -f ref=main -f 'inputs[tag]=vX.Y.Z'` (se construye
   desde `main`). Con `-f 'inputs[solo_notas]=true'` solo cambia el título y las notas y deja el zip que tenga (sirve para
   versiones antiguas).
7. Contestar al usuario con el enlace de la Release y un resumen de los cambios y de lo que tiene que probar (y mandarle
   también el zip por el chat).

Nada de valores por defecto nuevos en el código: si el usuario cambia su configuración, se actualiza el `Camera6DOF.lua`
del paquete y se ejecuta `python3 dev/schema/build.py` (los `DEFAULTS` del configurador salen de ese archivo; prueba `t_cfgdef2.py`).
