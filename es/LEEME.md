# Camera6DOF v0.22.0

**Mueve la cámara libre de DCS World con un SpaceMouse, un mando o un joystick.**

Camera6DOF añade a DCS World la posibilidad de manejar la cámara de vista libre (F11) con seis ejes analógicos: adelante/atrás, lateral, arriba/abajo, cabeceo, alabeo y giro, más un
séptimo eje opcional de zoom. El movimiento es relativo a la propia cámara y se puede suavizar, con zona muerta y
curva ajustables, para conseguir tomas de cámara fluidas.

Funciona **dentro de DCS**: no necesita ningún programa externo ni instalador. Se instala copiando unos archivos
y se configura con una página HTML incluida (o editando un archivo de texto).

**El mod funciona entero en el hook de DCS** (desde la v0.14.0; desde la v0.15.0 es la única forma): pone la cámara justo antes de
que DCS dibuje, con los aviones de ese mismo fotograma, igual que la vista de objeto de DCS. Sin saltitos en ninguna vista, también
en multijugador, y sin tocar `Scripts\Export.lua` (ver «Dónde corre el mod»).

Hecho por **Deliverator**.

## Qué incluye

- Movimiento de la cámara con **seis ejes**, con velocidad, zona muerta, curva (expo, de −1 a 1) y suavizado
  configurables, globales o por eje.
- **Un dispositivo distinto por cada eje**: p. ej. el SpaceMouse para el movimiento y un mando para el zoom.
  Compatible con ratones 3D, gamepads, joysticks y gatillos (`mode = 'unsigned'`).
- **Zoom continuo** por eje, sobre el campo de visión real de la cámara (suave y proporcional).
- **Botones configurables:**
  - velocidad de traslación y de giro **aumentada** mientras se mantiene (o con toggle), con rampa suave;
  - **subir / bajar la velocidad base** de traslación y de giro mientras vuelas (cada pulsación ×1,25 por defecto,
    con repetición al mantener); el ajuste se restablece al empezar cada misión;
  - **nivelar con el horizonte** (alabeo a 0, y cabeceo si se quiere) con suavizado de entrada y salida.
- **Recorridos de cámara** (v0.18.0): listas propias de keyframes, aparte de los marcadores, por las que la cámara pasa sola con
  una curva suave (tiempo por tramo, bucle, seguimiento); se montan desde Touch Portal y se editan en el configurador.
- **Configurador HTML** (`Camera6DOF-Configurador.html`): edita todas las opciones con deslizadores, muestra la curva
  de respuesta, guarda **perfiles** como archivos y puede editar también `View.lua` y `Server.lua` de DCS sin tocar la
  instalación del juego.

**Alcance:** la cámara libre (F11), y dentro de ella su propia **vista de avión** (persecución y cámaras onboard), que sustituye a la
F2 y a la vista de objeto de DCS. En las demás vistas de DCS (cabina, F2, Ctrl der.+F2, mapa) el mod no toca la cámara (desde la
v0.10.0). Probado con DCS World Stable en Windows.

## Contenido del paquete

```
LEEME.md                          este archivo
Actualizar.cmd                    instala o actualiza el mod en tus carpetas de DCS (doble clic; ver «Instalación»)
Actualizar.ps1                    lo que hace Actualizar.cmd (PowerShell)
Camera6DOF-Configurador.html      configurador (ábrelo con Chrome o Edge)
Saved Games/DCS/Config/
    Camera6DOF.lua                configuración completa del mod, con todas las opciones comentadas
Saved Games/DCS/Scripts/
    Hooks/Camera6DOF-hook.lua     lee el dispositivo y envía las órdenes (entorno GUI); carga los hook_*.lua
    Camera6DOF/hook_input.lua     botones, capa de entrada y lectura de ejes (hook)
    Camera6DOF/hook_zoom.lua      zoom y zoom automático (hook)
    Camera6DOF/hook_viewcmd.lua   manda los botones de vista y de marcadores al motor (hook)
    Camera6DOF/hook_remote.lua    control remoto: Touch Portal (hook)
    Camera6DOF/hook_instance.lua  cambio de instancia de DCS (hook)
    Camera6DOF/hook_engine.lua    arranca el motor del mod dentro del hook (engine.lua y sus módulos)
    Camera6DOF/shared.lua         carga de la configuración y utilidades comunes
    Camera6DOF/engine.lua         motor: carga los módulos de abajo y atiende las órdenes del hook (hasta la v0.15.0, export.lua)
    Camera6DOF/director.lua       decide en cada fotograma quién mueve la cámara (marcador, vista de avión o ejes)
    Camera6DOF/views.lua          en qué vista está la cámara (F11 u otra)
    Camera6DOF/motion.lua         modelo de movimiento de los viajes (marcadores, vista de avión, seguimiento)
    Camera6DOF/freecam.lua        movimiento con los ejes, seguimiento, nivelado y cámara en mano
    Camera6DOF/vec.lua            cálculo de vectores y giros
    Camera6DOF/chase.lua          vista de avión: la cámara libre sigue a un avión
    Camera6DOF/control.lua        botones: qué hace cada uno según la vista
    Camera6DOF/recorder.lua       grabador de sesiones para diagnosticar fallos (solo graba si lo enciendes)
    Camera6DOF/switch_instance.ps1  vigilante que pasa el foco a otra instancia de DCS (solo si configuras el botón)
    Camera6DOF/Camera6DOF-SwitchHelper.cmd  lanzador del vigilante (lo ejecutas tú, una vez)
    Camera6DOF/bookmarks.lua      marcadores de cámara; carga los bm_*.lua
    Camera6DOF/bm_files.lua       archivos de marcadores (formato de DCS)
    Camera6DOF/bm_world.lua       aviones y objetos del mundo
    Camera6DOF/bm_track.lua       seguimiento de objetivo
    Camera6DOF/bm_groups.lua      salto de grupo y datos para Touch Portal
    Camera6DOF/remote_test.ps1    prueba del control remoto (órdenes y estado por UDP, sin Touch Portal)
    Camera6DOF/Camera6DOF-RemoteTest.cmd  lanzador de esa prueba
TouchPortal/Camera6DOF.tpp        plugin de Touch Portal (se importa desde Touch Portal; ver «Plugin de Touch Portal»)
TouchPortal/Camera6DOF-Airshow.tpz2  página de Touch Portal lista para usar (13×6, una mitad por instancia)
```

## Instalación

**Lo más fácil (desde la v0.11.2): descomprime el zip y haz doble clic en `Actualizar.cmd`** (mejor con DCS cerrado). Sirve para
instalar la primera vez y para cada versión nueva:

- Busca tus carpetas de DCS en Saved Games (`DCS`, `DCS.openbeta`, `DCS.instancia1`…), te las enseña con la versión que tiene cada
  una y te pregunta si instalar en todas o elegir una a una.
- Si varias comparten `Scripts` por *junction*, la copia una sola vez.
- Antes de copiar guarda lo que había en `Saved Games\Camera6DOF_copias\<fecha>\`, y quita los archivos del mod que la versión
  nueva ya no usa (también los hooks viejos del mod; los de otros mods no los toca).
- Quita de `Scripts\Export.lua` la línea del mod de versiones anteriores, si está (ya no hace falta; lo demás de ese archivo no lo
  toca, y guarda una copia).
- **No toca tu `Config\Camera6DOF.lua`**; si no tienes, copia el del paquete.
- Te avisa si el plugin de Touch Portal instalado es de otra versión (entonces hay que reimportarlo).
- Deja un registro en `%TEMP%\Camera6DOF_Actualizar.log`.

**A mano**, si lo prefieres:

1. **Copia la carpeta `Scripts`** del paquete (la que está dentro de `Saved Games\DCS`) dentro de tu
   `Saved Games\DCS\` (se fusiona con la que ya tengas). Si usas DCS Open Beta, la carpeta es `Saved Games\DCS.openbeta`.
   **Si es la primera vez que instalas el mod**, copia también `Config\Camera6DOF.lua` a tu `Saved Games\DCS\Config\`.
   **Si ya tienes tu propio `Camera6DOF.lua`, no lo sobrescribas**: es tu configuración y sigue valiendo.
2. **Si vienes de una versión anterior a la v0.15.0**, mira en `Saved Games\DCS\Scripts\Export.lua` si está la línea del mod
   (`…dofile(lfs.writedir() .. 'Scripts/Camera6DOF/export.lua')`): **quítala**: desde la v0.16.1 ese archivo ya no existe y, si la línea sigue ahí,
   `Export.lua` da error al cargarlo (y no se cargan los scripts de Export que vengan detrás, como SRS o Tacview). `Actualizar.cmd` la quita solo.
   En una instalación nueva no hay que tocar `Export.lua`.
3. **Arranca DCS.** La configuración se relee al iniciar cada misión: no hace falta reiniciar DCS para cambiarla.

Desde la v0.3.45 el mod **no lleva valores por defecto en su código**: toda la configuración está en `Config\Camera6DOF.lua`.
Si ese archivo no existe, el mod ya no lo crea: avisa en el log (y en pantalla con `debug.overlay`) («falta Config\Camera6DOF.lua») y la cámara no se
mueve, porque no tiene ejes asignados. Basta con copiar el del paquete o guardar uno desde el configurador. Si al archivo le falta
alguna opción, el mod usa un valor seguro para ella (sin ejes ni botones, eso sí).

El `Camera6DOF.lua` del paquete es una configuración real de cámara de airshow: un **mando** (dispositivo `Controller`, p. ej. un
8BitDo) para el movimiento y los botones, **pedales Saitek Pro** para el alabeo y el zoom (un pedal acerca y el otro aleja) y una
botonera **VKB** (sus botones de marcadores ya no están asignados en el archivo: los marcadores se manejan desde Touch Portal). Funciona en la cámara libre (F11) y en las vistas externas, con las funciones sin botón
(seguimiento, zoom automático, cámara en mano…) pensadas para manejarse desde Touch Portal. Para otros dispositivos, cambia
`device_patterns`, los ejes y los botones (con el configurador es inmediato).

## Primera prueba

1. Para ver qué hace el mod, activa el indicador de depuración: `debug = { overlay = true }` en `Camera6DOF.lua`
   (o en la sección «Avanzado y depuración» del configurador). Por defecto está **desactivado**; sin él, el movimiento funciona igual
   y **el mod no muestra ningún texto en pantalla** (desde la v0.17.5, ni siquiera los avisos: así no sale nada durante una producción).
   Los avisos quedan en `Camera6DOF_Hook.log` («texto en pantalla (no se muestra…)») y el último, en el estado `msg` de Touch Portal.
2. Carga una misión. A los 3 s sale: *«Camera6DOF v0.22.0 listo (entrada OK)»*. Si dice **SIN DATOS**, el mod no ve
   ningún dispositivo: revisa `device_patterns` y mira `Saved Games\DCS\Logs\Camera6DOF_Hook.log`.
3. Pulsa **F11**: aparece *«camara libre ACTIVA»*. Mueve el dispositivo **un movimiento cada vez** y comprueba:

| Movimiento | La cámara debería… | Eje (archivo del paquete) |
|---|---|---|
| Adelante | avanzar | `forward` = JOY_Y del mando (invert) |
| Derecha | ir a la derecha | `right` = JOY_X del mando |
| Arriba | subir (a media velocidad, `scale = 0.5`) | `up` = JOY_Z del mando (invert) |
| Mirar arriba / abajo | cabecear | `tilt` = JOY_RY del mando (invert) |
| Girar | girar a la derecha / izquierda | `pan` = JOY_RX del mando |
| Alabeo | inclinar la imagen | `roll` = JOY_RZ de los pedales Saitek Pro |
| Zoom | acercar con un pedal y alejar con el otro | `zoom` = JOY_X − JOY_Y de los pedales Saitek Pro |

   Si un sentido sale al revés, activa **Invertir** en ese eje; si un movimiento responde a otro eje, cambia su `src`.
   Después **reinicia la misión** (no hace falta reiniciar DCS).
4. Ajusta a tu gusto `speed`, `smoothing`, `deadzone` y `expo`.

## El configurador HTML

Abre **`Camera6DOF-Configurador.html`** con Chrome o Edge (cualquier navegador basado en Chromium). No necesita
internet ni instalación: es un único archivo.

1. Pulsa **«Conectar carpeta Config de DCS»** y elige `Saved Games\DCS\Config` (el navegador lo recuerda).
   Con eso puede abrir y guardar `Camera6DOF.lua` directamente y gestionar los **perfiles** (archivos en
   `Config\Camera6DOF profiles`, p. ej. uno por mando o por tipo de toma).
2. Ajusta los valores. La curva de respuesta y el código Lua generado se actualizan al instante (panel derecho).
3. Pulsa **Guardar** (Ctrl/Cmd+S) y reinicia la misión.

Si asignas el mismo botón o eje a varias funciones, el configurador lo avisa: un banner arriba lista los controles
repetidos y cada campo afectado se marca en ámbar con «Mismo control que: …». Es solo un aviso; no impide guardar
(un mismo control en dispositivos distintos no cuenta como conflicto; sin dispositivo propio se usan los «Dispositivos por defecto»).

Sin carpeta conectada puedes usar **Abrir archivo…** y **Descargar**. En Firefox y Safari no está la API de carpetas:
solo funcionan esas dos opciones.

> Al guardar, el archivo se reescribe entero con todos los valores explícitos: **se pierden los comentarios** que
> hubieras escrito a mano. Las opciones que el configurador no conoce se conservan.

### Pestaña «Marcadores y recorridos»

Edita los archivos de marcadores de cámara (los mismos que usan DCS y el mod, en `Config\View\Bookmarks`) y, desde la v0.18.0, los
**recorridos de cámara** (sección *Recorridos de cámara*; ver «Recorridos de cámara»):

- **Cámara libre (F11)**, un archivo por mapa: nombre, **coordenadas en metros** (X hacia el norte, altitud sobre el mar, Z
  hacia el este), **rumbo** (grados desde el norte, 90 = este), **cabeceo** (negativo = mirando abajo) y **FOV**. El campo
  *Formato DCS (km)* es la misma posición como la escribe DCS (`-camera x y z -cameradir dx dy dz`): puedes pegar ahí una
  posición copiada del juego (botón *Pegar*) o copiarla (*Copiar*).
- **Onboard** (cámaras de la vista de avión), un archivo por tipo de unidad: lo mismo, respecto al avión (delante, arriba, derecha).
- **↑ / ↓** cambian el orden. El número de cada marcador es el de **«Ir a marcador N»** de Touch Portal.
- **Añadir marcador**, **Duplicar** y **Quitar** (con *Deshacer*).
- **Nuevo archivo**: crea los marcadores de otro mapa (Caucasus, PersianGulf, Syria…, el nombre que usa DCS) o de otra unidad.
- **Importar archivo…**: lee un `CameraBookmarks<Mapa>.lua` (o de una unidad); si ese mapa ya está, añade sus marcadores al final.
- **Exportar** (uno) y **Exportar todos**: descargan los archivos.
- Los cambios quedan pendientes (marcados en ámbar) hasta **Guardar** del archivo o **Guardar todo** (Ctrl/Cmd+S). Con la carpeta
  `Config` conectada se escriben en su sitio; sin carpeta (o en Firefox) «Guardar» descarga el archivo y hay que copiarlo a
  `Saved Games\DCS\Config\View\Bookmarks\terrains\` (F11) o `…\CameraObject\`.
- El mod vuelve a leer el archivo en cada salto de F11, así que lo guardado vale al momento. DCS lee sus propios marcadores al
  cargar la misión.

### Pestaña «View.lua / Server.lua de DCS»

Permite ajustar parámetros de la cámara que DCS lee de `View.lua` (sensibilidad del ratón, velocidades de la cámara
libre, temblor de cámara…) y de `Server.lua` (p. ej. impedir que la cámara atraviese el terreno). Lee el archivo original,
cambia solo los valores que tocas y lo guarda donde elijas en **«Guardar en:»**:

- **Saved Games (recomendado, por defecto):** una **copia completa** en `Saved Games\DCS\Config\View`, que DCS usa en lugar
  del original. La instalación del juego no se toca; para volver al original basta con eliminar tu copia.
- **Instalación de DCS:** escribe directamente en `Config\View\View.lua` / `Server.lua` de la carpeta de instalación. La
  primera vez guarda el original como `View.lua.c6d_original` (o `Server.lua.c6d_original`) junto al archivo, y el botón
  *Restaurar original de la instalación* lo devuelve a su sitio. El navegador pide permiso para editar esa carpeta al
  guardar. Ten en cuenta que una actualización o reparación de DCS sustituye el archivo (el configurador lo detecta y avisa:
  hay que volver a guardar), que los servidores con comprobación de integridad podrían rechazar el archivo cambiado y que,
  si además tienes una copia en Saved Games, DCS usa la copia. Si DCS está en *Archivos de programa*, Windows no deja
  escribir ahí sin permisos de administrador: usa Saved Games.
- **Límites de la cabeza en cabina** (v0.20.0, solo en `Server.lua`): hasta dónde deja DCS mover la cabeza en la cabina de cada avión
  (con TrackIR y con el modo cabina del mod), en metros respecto a la posición normal (x: atrás / delante, y: abajo / arriba, z:
  derecha / izquierda) y el alabeo máximo. Muestra los aviones que ya tienen bloque en `Server.lua` (los de serie, como el A-10A o el
  F-15C, y los que añadas) con sus límites para cambiarlos. **Añadir un avión:** elígelo de `Mods\aircraft` de la instalación (o, si
  es de la comunidad, elige su `Views.lua` y su `entry.lua` de `Saved Games\DCS\Mods\aircraft\<avión>`); copia su bloque de vistas
  con el **nombre interno** del `entry.lua` (el F/A-18C es `FA-18C_hornet`). Los aviones cuyo `Views.lua` usa funciones propias
  (como el Mi-24P) no se pueden añadir. Se guarda con el resto de `Server.lua` y vale **al reiniciar DCS entero**. Probado con el
  F/A-18C en Saved Games y en la instalación.

Puedes volver al original por parámetro o restaurarlo todo. Los cambios se aplican al reiniciar DCS.

## Configuración (`Config\Camera6DOF.lua`)

| Opción | Por defecto | Qué hace |
|---|---|---|
| `speed.move` / `speed.turn` | 160 / 50 | m/s y grados/s con el eje a fondo |
| `smoothing` | 0.15 | Suavizado en segundos (0 = sin suavizado) |
| `deadzone` | 0.01 | Zona muerta (0 a 0.95) |
| `expo` | 0.10 | Curva (−1 a 1): 0 lineal; positivo = más fino cerca del centro (1 = cúbica); negativo = más sensible cerca del centro |
| `axes.<movimiento>` | ver tabla | `src` (eje), `invert`, `device`, y opcionales `deadzone`, `expo`, `scale`, `mode`, `minus` |
| `device_patterns` | `{'Controller'}` | Dispositivos por defecto (los ejes sin `device` usan estos) |
| `cockpit_release` | `true` | Fuera de la cámara libre (cabina, F2, mapa) deja los ejes y botones del mod a DCS; ver «Otras vistas de DCS» |
| `shift` | sin botón | Botón shift para combinaciones shift + botón y shift + eje; ver «Botón shift» |
| `zoom` | `mode = 'fov'`, 3° a 140° | Zoom (ver más abajo) |
| `boost`, `speed_step`, `level`, `sticky`, `views`, `bookmarks`, `instance` | con botones | Botones (ver más abajo) |
| `chase`, `view_transition` | | Vista de avión y su viaje (ver «Vista de avión») |
| `track`, `autozoom`, `group_fit`, `shake` | sin botón | Se manejan desde Touch Portal (o asígnales un botón) |
| `debug.overlay` | false | Indicador de depuración en pantalla |
| `enabled` | true | Desactiva el mod sin desinstalarlo |

La columna «Por defecto» es el valor del `Camera6DOF.lua` del paquete (y del botón *Valores por defecto* del configurador).
Si `Camera6DOF.lua` falta o tiene un error de sintaxis, el mod lo avisa en el log (y en pantalla con `debug.overlay`, 12 s tras empezar la misión) con el
motivo y funciona sin ejes ni botones hasta que se corrija.

### Referencia de opciones

Todas las opciones de `Config\Camera6DOF.lua`. «Paquete» es el valor del archivo que trae el paquete (el que carga
*Valores por defecto* en el configurador); «Si falta» es lo que usa el mod si la opción no está o no es válida. Un valor fuera
de los límites se recorta al límite, igual en el mod y en el configurador.

<!-- >>> OPCIONES (generado por dev/schema/build.py: no editar a mano) -->

| Opción | Tipo y límites | Paquete | Si falta | Qué hace |
|---|---|---|---|---|
| `enabled` | `true` / `false` | `true` | `true` | Activa el mod (`false` lo desactiva sin desinstalarlo) |
| `device_patterns` | ver texto | `{ 'Controller' }` | — | Fragmentos del nombre de los dispositivos que usan los ejes sin `device` (lista vacía = cualquier mando) |
| `cockpit_release` | `true` / `false` | `true` | `false` | Fuera de la cámara libre (cabina, F2 y demás vistas de DCS, mapa) el mod suelta sus ejes y botones para que los use DCS (sus botones no actúan allí; Touch Portal sí) |
| `shift` | botón | `JOY_BTN9` | sin botón | Botón shift: mientras se mantiene, los botones y ejes con `shift = true` sustituyen a los normales del mismo control |
| `udp_port` | entero de 1024 a 65535 | 47613 | 47613 | Número base de los puertos de la instancia: el control remoto (Touch Portal) escucha en `udp_port` + 100; cada instancia de DCS necesita el suyo (desde la v0.16.0 el mod ya no abre `udp_port` ni `udp_port` + 200) |
| `smoothing` | número de 0 a 5 | 0.15 | 0.15 | Suavizado del movimiento en segundos (0 = sin suavizado) |
| `deadzone` | número de 0 a 0.95 | 0.01 | 0.01 | Zona muerta de los ejes |
| `expo` | número de -1 a 1 | 0.1 | 0.2 | Curva de los ejes: 0 lineal; positivo = más fino cerca del centro (1 = cúbica); negativo = más sensible |
| `speed.move` | número de 0 a 100000 | 160 | 20 | Velocidad de traslación con el eje a fondo (m/s) |
| `speed.turn` | número de 0 a 3600 | 55 | 40 | Velocidad de giro con el eje a fondo (°/s) |
| `axes` | ver texto | ver arriba | — | Ejes por movimiento (`forward`, `right`, `up`, `tilt`, `roll`, `pan`, `zoom`): `src`, `device`, `invert`, `mode`, `scale` (−100 a 100), `deadzone`, `expo`, `minus` |
| `zoom.mode` | `'fov'` / `'off'` | `'fov'` | `'fov'` | `fov` = el eje cambia el campo de visión real; `off` = sin zoom (los modos antiguos `auto`, `keys` y `axis` se quitaron en la v0.6.3 y pasan a `fov`) |
| `zoom.fov_min` | número de 3 a 139 | 3 | 5 | FOV mínimo en grados (DCS no baja de 3) |
| `zoom.fov_max` | número de 4 a 140 | 140 | 120 | FOV máximo en grados (si no es mayor que `fov_min`, se usan 5 y 120) |
| `zoom.fov_rate` | número de 0.05 a 10 | 1 | 1 | Velocidad del zoom: a fondo, el FOV se divide por e cada 1/`fov_rate` segundos |
| `boost.move.button` | botón | `JOY_BTN5` | sin botón | Botón del multiplicador de velocidad de traslación |
| `boost.move.factor` | número de 0.05 a 20 | 0.25 | 3 | Multiplicador (menor que 1 = modo lento) |
| `boost.move.toggle` | `true` / `false` | `true` | `false` | Un pulso activa y otro desactiva (si no, solo mientras se mantiene) |
| `boost.move.ramp` | número de 0 a 10 | 0.5 | 0.5 | Segundos de transición |
| `boost.turn.button` | botón | `JOY_BTN6` | sin botón | Botón del multiplicador de velocidad de giro |
| `boost.turn.factor` | número de 0.05 a 20 | 0.12 | 2 | Multiplicador (menor que 1 = modo lento) |
| `boost.turn.toggle` | `true` / `false` | `true` | `false` | Un pulso activa y otro desactiva |
| `boost.turn.ramp` | número de 0 a 10 | 0.5 | 0.5 | Segundos de transición |
| `speed_step.move.up` | botón | `JOY_BTN_POV1_U` | sin botón | Botón que sube la velocidad base de traslación |
| `speed_step.move.down` | botón | `JOY_BTN_POV1_D` | sin botón | Botón que la baja |
| `speed_step.move.step` | número de 1.01 a 4 | 1.25 | 1.25 | Cada pulsación multiplica o divide por este valor |
| `speed_step.move.min` | número de 0.01 a 100000 | 0.5 | 0.5 | Velocidad mínima (m/s) |
| `speed_step.move.max` | número de 0.01 a 100000 | 500 | 5000 | Velocidad máxima (m/s) |
| `speed_step.move.repeat_delay` | número de 0.1 a 2 | 0.4 | 0.4 | Segundos manteniendo el botón hasta que se repite |
| `speed_step.move.repeat_rate` | número de 0 a 30 | 8 | 8 | Repeticiones por segundo (0 = sin repetición) |
| `speed_step.turn.up` | botón | `JOY_BTN_POV1_R` | sin botón | Botón que sube la velocidad base de giro |
| `speed_step.turn.down` | botón | `JOY_BTN_POV1_L` | sin botón | Botón que la baja |
| `speed_step.turn.step` | número de 1.01 a 4 | 1.25 | 1.25 | Cada pulsación multiplica o divide por este valor |
| `speed_step.turn.min` | número de 0.01 a 100000 | 1 | 1 | Velocidad mínima (°/s) |
| `speed_step.turn.max` | número de 0.01 a 100000 | 120 | 360 | Velocidad máxima (°/s) |
| `speed_step.turn.repeat_delay` | número de 0.1 a 2 | 0.4 | 0.4 | Segundos manteniendo el botón hasta que se repite |
| `speed_step.turn.repeat_rate` | número de 0 a 30 | 8 | 8 | Repeticiones por segundo (0 = sin repetición) |
| `level.button` | botón | `JOY_BTN4` | sin botón | Botón de nivelar con el horizonte |
| `level.toggle` | `true` / `false` | `true` | `true` | Un pulso activa y otro desactiva |
| `level.roll` | `true` / `false` | `true` | `true` | Lleva el alabeo a 0 (si `roll` y `pitch` son false, se usa `roll`) |
| `level.pitch` | `true` / `false` | `false` | `false` | Lleva también el cabeceo a 0 |
| `level.rate` | número de 5 a 720 | 90 | 90 | Giro máximo al nivelar (°/s) |
| `level.smoothing` | número de 0 a 5 | 0.2 | 0.3 | Segundos de suavizado al empezar y al terminar |
| `track.button` | botón | `JOY_BTN3` | sin botón | Botón del seguimiento de objetivo |
| `track.toggle` | `true` / `false` | `true` | `true` | Un pulso activa y otro desactiva |
| `track.radius` | número de 20 a 5000 | 150 | 100 | Metros entre aviones para contar como el mismo grupo |
| `track.smoothing` | número de 0 a 3 | 1 | 0.25 | Segundos de amortiguación del giro hacia el objetivo (0 = de golpe) |
| `track.rate` | número de 5 a 720 | 180 | 180 | Giro máximo (°/s) |
| `track.lead` | número de 0 a 2 | 0.15 | 0 | Anticipación (s): apunta a donde estará el objetivo |
| `track.offset_max` | número de 0 a 90 | 10 | 30 | Desplazamiento manual máximo del encuadre en grados (con `offset_frame = 0`) |
| `track.offset_return` | número de 0 a 10 | 1.5 | 1.5 | Segundos en que vuelve el desplazamiento manual al soltar (0 = se queda) |
| `track.stabilize` | número de 0 a 2 | 0 | 0.2 | Estabilización de la posición del objetivo (s); 0 = sin filtro (súbelo si en multijugador el avión llega a saltos) |
| `track.approach` | número de 0 a 15 | 4 | 4 | Segundos de previsión al elegir objetivo (se prefieren los que se acercan) |
| `track.switch_margin` | número de 0 a 90 | 25 | 25 | % más cerca que tiene que estar otro grupo para cambiar |
| `track.hop_hold` | número de 0 a 600 | 10 | 10 | Segundos que dura el grupo elegido con «avión siguiente» (0 = hasta apagar) |
| `track.compensate` | número de 0 a 100 | 100 | 100 | Compensación del retraso del giro (%) |
| `track.offset_frame` | número de 0 a 100 | 80 | 60 | Límite del desplazamiento manual en % de la imagen (0 = usar `offset_max`) |
| `sticky.button` | botón | `JOY_BTN3` | sin botón | Botón del seguimiento fijo (se queda con el objetivo actual) |
| `sticky.toggle` | `true` / `false` | `true` | `true` | Un pulso activa y otro desactiva |
| `autozoom.button` | botón | — | sin botón | Botón del zoom automático (con seguimiento) |
| `autozoom.toggle` | `true` / `false` | `true` | `true` | Un pulso activa y otro desactiva |
| `autozoom.auto` | `true` / `false` | `false` | `false` | Activo siempre que haya seguimiento, sin botón |
| `autozoom.strength` | número de 0 a 100 | 75 | 50 | % de efecto: 100 = el objetivo ocupa siempre lo mismo en pantalla |
| `autozoom.smoothing` | número de 0 a 10 | 1 | 1 | Segundos de suavizado |
| `autozoom.fit` | número de 0 a 100 | 75 | 75 | % de la imagen que puede ocupar el grupo con el encuadre de grupo (0 = sin límite) |
| `group_fit.button` | botón | — | sin botón | Botón del encuadre de grupo (con seguimiento) |
| `group_fit.toggle` | `true` / `false` | `true` | `true` | Un pulso activa y otro desactiva |
| `group_fit.auto` | `true` / `false` | `false` | `false` | Activo siempre que haya seguimiento, sin botón |
| `shake.button` | botón | — | sin botón | Botón de la cámara en mano |
| `shake.toggle` | `true` / `false` | `true` | `true` | Un pulso activa y otro desactiva |
| `shake.amplitude` | número de 0 a 10 | 0.1 | 0.4 | Grados de balanceo |
| `shake.position` | número de 0 a 10 | 0 | 0.1 | Metros de vaivén |
| `shake.frequency` | número de 0.02 a 5 | 0.15 | 0.4 | Ritmo (Hz) |
| `shake.ramp` | número de 0 a 10 | 2 | 1 | Segundos de entrada y salida |
| `shake.onboard_gain` | número de 0 a 10 | 0.6 | 0.5 | Onboard: grados que cede el soporte por cada g de aceleración |
| `shake.onboard_frequency` | número de 0.2 a 15 | 2.5 | 2.5 | Onboard: frecuencia propia del soporte (Hz) |
| `shake.onboard_damping` | número de 0.02 a 2 | 0.3 | 0.3 | Onboard: amortiguación del soporte (1 = sin rebote) |
| `chase.button` | botón | — | sin botón | Botón de la vista de avión (la cámara libre sigue al avión al que mira o al del seguimiento) |
| `chase.toggle` | `true` / `false` | `true` | `true` | Un pulso activa y otro desactiva |
| `chase.distance` | número de 5 a 5000 | 60 | 60 | Metros del avión a la cámara al empezar |
| `chase.elevation` | número de -80 a 80 | 8 | 8 | Grados por encima del avión al empezar si no se sabe dónde está la cámara (negativo = por debajo; desde la v0.13.0 la persecución empieza en la dirección en que está la cámara) |
| `chase.azimuth` | número de -180 a 180 | 180 | 180 | Grados alrededor del avión al empezar si no se sabe dónde está la cámara (180 = detrás, 0 = delante, 90 = a la derecha) |
| `chase.frame` | `'heading'` / `'world'` / `'attitude'` | `'heading'` | `'heading'` | `heading`: gira con el rumbo del avión; `world`: fija respecto al mapa; `attitude`: con el avión entero, también su alabeo |
| `chase.lag` | número de 0 a 10 | 0.6 | 0.6 | Segundos de retraso con que la cámara sigue los giros del avión (0 = rígida) |
| `chase.orbit_rate` | número de 1 a 360 | 60 | 60 | Grados por segundo al orbitar con los ejes de giro y cabeceo |
| `chase.zoom_rate` | número de 0.05 a 10 | 1 | 1 | Rapidez al acercarse / alejarse con el eje adelante (factor por segundo) |
| `chase.min_distance` | número de 1 a 1000 | 10 | 10 | Distancia mínima al avión (m) |
| `chase.max_distance` | número de 10 a 50000 | 3000 | 3000 | Distancia máxima al avión (m) |
| `chase.onboard_speed` | número de 0.1 a 200 | 5 | 5 | Onboard (cámaras fijas en el avión, botón de la vista de objeto): metros por segundo con el eje a fondo al mover la cámara respecto al avión |
| `chase.onboard_turn` | número de 1 a 360 | 45 | 45 | Onboard: grados por segundo con el eje a fondo al girar la cámara respecto al avión |
| `bookmarks.save` | botón | — | sin botón | Botón de guardar marcador |
| `bookmarks.next` | botón | — | sin botón | Botón de marcador siguiente |
| `bookmarks.prev` | botón | — | sin botón | Botón de marcador anterior |
| `bookmarks.delete` | botón | — | sin botón | Botón de borrar el marcador actual |
| `bookmarks.duration` | número de 0 a 30 | 10 | 1 | Segundos de la transición entre marcadores (0 = instantánea) |
| `bookmarks.route_time` | número de 0.2 a 600 | 5 | 5 | Recorridos: segundos del tramo de cada keyframe nuevo (lo que se tarda en llegar a él; se cambia en el configurador) |
| `views.buttons` | `'select'` / `'direct'` | — | `'direct'` | Qué hacen los botones de vista y de marcadores: `select` = elegir y tomar, como Touch Portal (avión siguiente / anterior y marcador siguiente / anterior solo eligen; F2 = Órbita, Ctrl der.+F2 = Onboard y F11 = Libre llevan la cámara a lo elegido); `direct` = como antes de la v0.12.0 (cada botón mueve la cámara) |
| `views.f2` | botón | — | sin botón | Botón de la vista de avión en persecución (el de la F2) |
| `views.object` | botón | — | sin botón | Botón de la vista de avión onboard (el de Ctrl der.+F2) |
| `views.free` | botón | — | sin botón | Botón de la cámara libre (F11; en F11 apaga la vista de avión) |
| `views.orbit_free` | botón | — | sin botón | Botón de la órbita libre (v0.14.0): la cámara va con el avión o el grupo y los ejes la mueven libremente |
| `views.cockpit` | botón | — | sin botón | Botón del modo cabina (v0.17.0): la cámara de la cabina (F1) del avión propio con los seis ejes (con topes donde DCS no deja mover la cabeza) |
| `views.cockpit_exit` | `true` / `false` | `true` | `true` | Modo cabina (v0.21.0): al empujar contra un tope de la cabina, pasa a la vista onboard de F11 (con la cámara donde está) y vuelve a la cabina al entrar de nuevo en la caja; `false` = la cámara se queda en el tope |
| `views.next_aircraft` | botón | `JOY_BTN2` | sin botón | Botón de avión siguiente |
| `views.prev_aircraft` | botón | `JOY_BTN1` | sin botón | Botón de avión anterior |
| `views.codes` | ver texto | — | — | Código de comando de DCS forzado para entrar en F11: `{ free = n }` (si no se encuentra solo) |
| `view_transition.duration` | número de 0 a 30 | 10 | 0.8 | Segundos del viaje al encender la vista de avión o cambiar de avión (0 = salto instantáneo) |
| `view_transition.duration_long` | número de 0 a 60 | 15 | = `view_transition.duration` | Segundos en `max_distance` (los viajes de más de 1 km tardan más, hasta este valor) |
| `view_transition.max_distance` | número de 10 a 100000 | 20000 | 3000 | Metros a partir de los cuales no hay viaje (salto directo) |
| `instance.switch` | botón | `JOY_BTN10` | sin botón | Botón que pasa el foco a la siguiente instancia de DCS (con Camera6DOF-SwitchHelper.cmd en marcha) |
| `instance.autostart` | ver texto | — | — | `true` = DCS lanza Camera6DOF-SwitchHelper.cmd al empezar |
| `remote.enabled` | `true` / `false` | — | `true` | Control remoto UDP (Touch Portal); se desactiva solo si su puerto coincide con otro del mod |
| `remote.port` | ver texto | — | — | Puerto del control remoto (por defecto `udp_port` + 100) |
| `remote.notify_port` | entero de 1024 a 65535 | — | 47700 | Puerto al que se manda el estado (plugin de Touch Portal) |
| `remote.state_hz` | número de 0.2 a 20 | — | 2 | Envíos de estado por segundo |
| `debug.overlay` | `true` / `false` | `false` | `false` | Indicador de depuración en pantalla |
| `debug.journal` | `true` / `false` | — | `true` | Diario de arranque en %TEMP%\Camera6DOF_boot_journal.log |
| `debug.max_log_lines` | número de 100 a 100000 | — | 3000 | Líneas máximas de cada log del mod |
| `debug.overlay_period` | número de 0.1 a 10 | — | 0.5 | Segundos entre actualizaciones del indicador |
| `debug.record` | `true` / `false` | `false` | `false` | Grabador: graba cada misión desde que empieza en `Logs\Camera6DOF_Rec_*.c6r` (también se enciende y apaga con Touch Portal o el control remoto `record`) |
| `debug.record_minutes` | número de 1 a 120 | 10 | 10 | Minutos máximos de cada grabación (después se para sola) |
| `debug.record_radius` | número de 1000 a 100000 | 20000 | 20000 | Metros alrededor de la cámara dentro de los que se graban las aeronaves (los demás objetos, a 3 km) |
| `debug.record_keep` | entero de 1 a 500 | 10 | 10 | Grabaciones que se guardan en Logs: al empezar una nueva se borran las más antiguas |

<!-- <<< OPCIONES -->

### Dispositivo por eje

Cada entrada de `axes` admite `device`: un fragmento del nombre del dispositivo, sin distinguir mayúsculas
(`'spacemouse'`, `'gamepad'`, `'xbox'`, `'joystick'`…). Sin `device` se usan los de `device_patterns`. El mod enlaza la
unión de todos los dispositivos citados y **nunca toca teclado ni ratón**.

```lua
axes = {
    forward = { src = 'JOY_Y', device = 'spacemouse' },
    zoom    = { src = 'JOY_SLIDER1', device = 'joystick' },
}
```

Para saber cómo se llama cada eje de un dispositivo, mira la lectura cruda del indicador de depuración o
`Logs\Camera6DOF_Hook.log`. **Gatillos:** muchos mandos dejan el gatillo en reposo en −1; usa `mode = 'unsigned'` y
`minus` para restar un segundo eje (dos gatillos = un eje bidireccional):

```lua
zoom = { src = 'JOY_RZ', device = 'gamepad', mode = 'unsigned',
         minus = { src = 'JOY_Z', device = 'gamepad', mode = 'unsigned' } },
```

### Zoom

El zoom se controla por **campo de visión real** (`DCS.setCurrentFOV`): el eje cambia el FOV de forma continua y
proporcional, sin pasar por las teclas de DCS. Es el modo por defecto. Está desactivado hasta que defines `axes.zoom`:

```lua
axes = { zoom = { src = 'JOY_SLIDER1', device = 'joystick', invert = false } },
zoom = { mode = 'fov', fov_min = 5, fov_max = 120, fov_rate = 1.0 },
```

- `fov_rate`: velocidad. A fondo de eje el FOV se divide por *e* (≈2,7) cada `1/fov_rate` segundos (el cambio es
  logarítmico, así la sensación es parecida a cualquier FOV). Sube el valor para un zoom más rápido.
- `fov_min` / `fov_max`: límites en grados (de 3 a 140). Al soltar el eje, el FOV se queda donde está. Cerca de 3° es un
  teleobjetivo fuerte: cualquier temblor se amplifica, así que conviene subir la estabilización y la amortiguación del seguimiento.
- **DCS no baja de 3° de FOV** en las vistas externas ni en la cámara libre: es un límite del motor. Bajar
  `ExternalViewAngleMin` de `View.lua` por debajo de 3 no da más zoom (comprobado con `View.lua` en Saved Games y en la
  instalación, con `DCS.setCurrentFOV` y con `LoForceCamera`), así que el configurador ya no deja poner menos de 3° ni en el mod ni
  en `View.lua`. `ExternalViewAngleMin` sí puede *subir* el límite: el mod lo lee de `View.lua` al empezar cada misión (lo anota en
  `Camera6DOF_Hook.log`: «zoom: View.lua de DCS limita el FOV a …») y, si DCS recorta lo pedido, lo detecta. En ambos casos el zoom
  se para justo en el límite real (al abrir responde al instante) y el «FOV final» del log es el que DCS ha aplicado de verdad
  (entre paréntesis, el pedido).
- Positivo = acercar; si sale al revés, `invert = true`. Se lee el FOV de DCS al empezar cada movimiento, así que
  respeta los cambios hechos por DCS o por un marcador.
- Funciona en la cámara libre (F11), también con la vista de avión.
- `mode = 'off'` desactiva el zoom aunque haya un eje asignado. Los modos antiguos que emulaban las teclas o el eje de zoom de
  DCS (`'auto'`, `'keys'`, `'axis'`) se quitaron en la v0.6.3: un archivo que todavía los tenga usa el campo de visión.

### Botones

Todas las funciones de botón están desactivadas hasta que indicas el botón. El nombre es el de DCS: `JOY_BTN1`,
`JOY_BTN2`… (la cruceta: `JOY_BTN_POV1_U`, `_R`, `_D`, `_L`). `device` es un fragmento del nombre del dispositivo. Solo
se enlaza el botón configurado: el resto de botones de ese mando siguen funcionando en DCS.

```lua
boost = {
    move = { button = { src = 'JOY_BTN6', device = 'gamepad' }, factor = 3, toggle = false, ramp = 0.5 },
    turn = { button = { src = 'JOY_BTN5', device = 'gamepad' }, factor = 2, toggle = false, ramp = 0.5 },
},
speed_step = {
    move = { up = { src = 'JOY_BTN_POV1_U', device = 'gamepad' }, down = { src = 'JOY_BTN_POV1_D', device = 'gamepad' }, step = 1.25, min = 0.5, max = 5000 },
    turn = { up = { src = 'JOY_BTN_POV1_R', device = 'gamepad' }, down = { src = 'JOY_BTN_POV1_L', device = 'gamepad' }, step = 1.25, min = 1, max = 360 },
},
level = { button = { src = 'JOY_BTN4', device = 'gamepad' }, toggle = true, roll = true, pitch = false, rate = 90, smoothing = 0.3 },
```

- **`boost`:** multiplica la velocidad de traslación / de giro. `factor` (3 = triple; menor que 1 = modo lento),
  `toggle` (un pulso activa y otro desactiva; si no, solo mientras se mantiene) y `ramp` (segundos de transición).
- **`speed_step`:** par de botones `up` / `down` que sube y baja la velocidad **base** de traslación (m/s) o de giro (°/s)
  mientras vuelas. Cada pulsación multiplica o divide por `step`; al mantener el botón se repite tras `repeat_delay`
  (0.4 s) a `repeat_rate` veces por segundo (8; 0 = sin repetición). Queda entre `min` y `max`, se combina con `boost`,
  se muestra en pantalla en cada pulsación (con `debug.overlay`) y se restablece al empezar cada misión.
- **`level`:** nivela con el horizonte. Por defecto lleva el alabeo a 0 (`roll`); `pitch = true` fuerza también el
  cabeceo. `rate` son los °/s máximos y `smoothing` los segundos de suavizado al empezar y al terminar.

### Botón shift (combinaciones)

Un botón puede hacer de **shift**: mientras lo mantienes pulsado, los botones y ejes marcados con `shift = true` hacen su
función en lugar de la normal del mismo control. Así un mando con pocos botones da para el doble de funciones.

```lua
shift = { src = 'JOY_BTN8', device = 'Controller' },
level = { button = { src = 'JOY_BTN7' }, toggle = true },                 -- JOY_BTN7 solo: nivelar
track = { button = { src = 'JOY_BTN7', shift = true }, toggle = true },   -- shift + JOY_BTN7: seguimiento
axes = {
    pan  = { src = 'JOY_RX' },                 -- el stick derecho gira la cámara...
    zoom = { src = 'JOY_RX', shift = true },   -- ...y con shift hace zoom (el giro se queda quieto)
},
```

- **Shift + botón:** con shift pulsado, un botón que tiene alguna función con `shift = true` hace esa (y no la normal). Un botón
  sin ninguna combinación con shift funciona igual con o sin shift.
- **Shift + eje:** un eje con `shift = true` solo mueve con shift pulsado; mientras tanto, el eje normal que usa el mismo control
  físico (mismo `src` y dispositivo) se queda quieto. Los demás ejes siguen funcionando.
- El botón shift no hace nada por sí solo y se «roba» a DCS como los demás botones del mod. En el configurador: *Botones* →
  «Botón shift», la casilla **+ shift** junto a cada botón y «Solo con el botón shift» en las *Opciones del eje*. El aviso de
  conflicto no salta por usar el mismo control con y sin shift (sí si el botón shift se usa para otra función).
- En el log: «boton JOY_BTN8 (…): shift» y «boton shift + JOY_BTN7 (…): seguimiento de objetivo -> ACTIVADO».

### Otras vistas de DCS (cabina, F2, Ctrl der.+F2, mapa)

- **Desde la v0.10.0 el mod solo actúa en la cámara libre (F11).** En la cabina, la F2, la vista de objeto (Ctrl der.+F2) o el mapa
  (F10) de DCS no mueve la cámara ni el zoom, no hace transiciones al entrar o salir y no pulsa comandos de DCS: esas vistas son de DCS
  y funcionan como siempre si entras con sus teclas. La vista de avión del mod (persecución y onboard, ver «Vista de avión») las
  sustituye dentro de F11. Las opciones de esas vistas (`active_layers`, `external_views`, `external_min_distance`, `level.in_object`,
  `track.in_object`, `bookmarks.native_gap`, `views.aircraft_gap`, `views.aircraft_max`, `view_transition.look_origin` y
  `view_transition.track_origin`) ya no existen: si siguen en tu archivo, el mod las ignora y el configurador las quita al guardar.
- **`cockpit_release = true`: fuera de F11 los mandos son de DCS.** El mod añade una capa de entrada que «roba» los ejes de sus mandos y
  sus botones. Con `cockpit_release = true` (configurador → *Dispositivos*; el archivo del paquete lo trae activado), medio segundo
  después de salir de F11 (a la cabina, la F2, el mapa…) el mod quita su capa y DCS recibe esos ejes y botones como si el mod no
  estuviera; al volver a F11 la vuelve a poner. Mientras tanto, los botones del mod no hacen nada (Touch Portal sí funciona: sus botones
  de F2, onboard o ir a marcador entran en F11). En el log: «fuera de F11: capa del mod quitada…» y «capa construida (camara libre)».
  Con `false`, la capa se queda en todas las vistas y los botones del mod (F2, onboard, avión siguiente…) funcionan también fuera de F11.

## Marcadores de cámara

Guarda posiciones de cámara y vuelve a ellas con un botón, con viaje suave. En la cámara libre (F11) y en la vista de avión
onboard (las cámaras del avión).

- Botones (configurador → *Marcadores*, o `bookmarks.save/next/prev/delete` en `Config\Camera6DOF.lua`): **guardar**
  el marcador actual, **siguiente**, **anterior** y **borrar** el actual. Siguiente/anterior dan la vuelta al llegar al final.
- **Ir a marcador N** (solo con Touch Portal o el control remoto, orden `bm_goto N`): salta directamente al marcador N de la
  cámara libre, sin pasar por los demás. El número es la posición en la lista (la que sale en pantalla, `2/5`, y en el
  configurador). En F11 viaja al marcador con el viaje de siguiente/anterior (`bookmarks.duration`). **Desde la vista de avión**
  (persecución u onboard, v0.9.6) es siempre el marcador N de **F11**: apaga la vista de avión y la cámara viaja al marcador desde
  donde está. Desde las vistas de DCS (cabina, F2…) entra en F11 y salta directamente. Si el marcador no existe, avisa y no mueve la
  cámara.
- `bookmarks.duration`: segundos del viaje (0 = salto instantáneo; 5 en el archivo del paquete). Mover un eje lo cancela.
- **Viaje (v0.9.0, modelo de movimiento nuevo):** el viaje a un marcador y el salto de grupo **salen con la velocidad que llevaba la
  cámara** (si la estabas moviendo con los ejes, o estaba a mitad de otro viaje, no hay parón ni tirón) y llegan sin velocidad, justo al
  terminar `bookmarks.duration`. Pedir otro marcador a mitad de viaje empieza un viaje nuevo desde donde va la cámara, con su velocidad.
- Se guarda también el **FOV**.
- Archivos (nativos de DCS, en `Saved Games\DCS\Config\View\Bookmarks\`):
  - Vista libre: un archivo **por mapa**, `terrains\CameraBookmarks<mapa>.lua`, el **mismo archivo y formato nativo de DCS**
    (`edge_pos = "-camera x y z -cameradir dx dy dz"` con la posición en **kilómetros**, `name`, `fov`). No guarda el alabeo: al ir a
    un marcador la cámara queda nivelada. Los marcadores del formato propio de versiones anteriores (`terrains\Camera6DOF_<mapa>.lua`,
    en metros) se pasan solos al archivo nativo la primera vez que se usan, y el archivo antiguo se renombra a `.migrado`.
  - Los marcadores son **por mapa**, no por misión: un marcador guardado en otra misión del mismo mapa puede estar muy lejos.
  - Vista de avión onboard: un archivo **por tipo de unidad**, `CameraObject\<unidad>.lua`, los mismos archivos y el mismo formato que
    la vista de objeto de DCS (`edge_pos`, `name`, `fov`, en los ejes del avión): **sin alabeo**. Ver «Vista de avión».
- Las órdenes de marcador se ejecutan dentro del fotograma del motor, para que la posición guardada y la de vuelta coincidan aunque
  el avión se mueva deprisa.
- El configurador tiene una pestaña **Marcadores** para editarlos (ver «Editor de marcadores», arriba). Los archivos se escriben
  con una copia `.c6d_backup` la primera vez.
- **Nivelado con el horizonte:** con el nivelado encendido, el viaje a un marcador lleva el horizonte recto todo el camino (v0.14.1;
  si la cámara salía torcida, se endereza suave en el primer 30 % del viaje). Con el seguimiento, los giros para seguir al avión ya no dejan la cámara torcida:
  el alabeo que meten se quita en el mismo fotograma (lo que hubiera que enderezar al encender el nivelado, se endereza suave).
- Para leer los aviones usa `LoGetObjectById` (mucho más barato que pedir todos los objetos del mundo) cuando comprueba que devuelve
  los mismos datos; si no, vuelve a la lista completa. El log dice cuál usa: `LoGetObjectById VALIDO …` o `NO valido …`.
- El texto en pantalla («Marcador 2/5: …») solo sale con `debug.overlay` y en un jugador; en multijugador queda en `Camera6DOF_Engine.log`
  (líneas `marcadores:`). Si la orientación del avión no cuadra, el log muestra `AVISO marcadores`.

## Seguimiento de objetivo

`track` (configurador → *Botones* → «Seguimiento de objetivo», o en `Config\Camera6DOF.lua`):
`track = { button = { src = 'JOY_BTN9', device = 'gamepad' }, toggle = true, radius = 150, smoothing = 1, rate = 180 }` (el archivo del paquete no le asigna botón: se activa desde Touch Portal).

- Con el botón activo, la cámara **apunta** a un avión o helicóptero (nunca a unidades terrestres, barcos ni armas). Si hay aviones a menos de
  `radius` metros unos de otros (en cadena), apunta al **centro de ese grupo** (media de sus posiciones). No cambia la posición de la cámara.
- **Qué objetivo elige:**
  - **En F11** prefiere a los aviones que **se acercan** a la cámara (los que van a entrar en la caja de exhibición) frente a los que ya se
    alejan: cuenta la distancia a la que estará cada avión dentro de `approach` segundos según su velocidad (por defecto **4 s**; 0 = solo la
    distancia actual). Así cambia antes al grupo que llega y no se queda con el que sale.
  - **Con distancias parecidas se queda con el objetivo actual**: otro grupo tiene que estar al menos `switch_margin` % más cerca
    (por defecto **25 %**) y el objetivo actual tiene que llevar al menos 2 s elegido.
  - Un avión entra en el grupo a `radius` m de otro y solo sale al pasar de 1,3 × `radius`; además el cambio tiene que durar 1 s. Así el
    grupo no parpadea (1 → 2 → 1 aviones) cuando alguien vuela justo en el borde.
- `radius`: distancia máxima entre aviones para contar como el mismo grupo (**150 m** en el archivo del paquete, configurable de 20 a 5000 m).
- `smoothing`: segundos de amortiguación del giro hacia el objetivo (0 = de golpe). `rate`: giro máximo en grados por segundo.
- **Al encender el seguimiento o al cambiar de objetivo (v0.9.2)**, si la cámara tiene que girar más de 3°, el giro hasta el objetivo
  es un viaje con el modelo de movimiento: sale con el giro que llevaba la cámara (sin arranque brusco) y llega en unas 3 veces
  `smoothing` (más si `rate` no da para girar tanto). Después sigue como siempre.
- `stabilize` (**0** en el archivo del paquete desde v0.8.2): estabilización de la posición del objetivo (segundos).
  0 (sin filtro) es lo más estable; súbelo solo si en multijugador los aviones llegan a saltos (por red). Más alto = más estable ante
  saltos, pero reacciona algo más tarde a giros bruscos. Al cambiar de objetivo parte de la velocidad ya conocida de esos aviones.
- `compensate` (0–100 %, por defecto **100**): **compensación del retraso**. La cámara gira por sí sola con la velocidad a la que se mueve
  el objetivo visto desde ella, y la amortiguación (`smoothing`) solo corrige lo que falta. Así puedes subir `smoothing` (p. ej. a 1 s) para
  un movimiento muy suave, sin saltos, y también un giro muy suave al cambiar de grupo, sin que la cámara se quede detrás del avión.
  0 = como en versiones anteriores (cuanto más suave, más detrás).
- `lead` (**0.15 s** en el archivo del paquete): **anticipación**. La cámara apunta a donde estará el objetivo (velocidad estimada × `lead`), es decir, deja aire
  por delante del avión en el encuadre. Antes servía para compensar el retraso; con `compensate` ya no hace falta para no ir detrás: 0 lo deja centrado.
  Al cambiar de objetivo entra poco a poco (sin salto del encuadre).
- Mientras dura, los ejes **pan / tilt no giran la cámara: desplazan el encuadre** respecto al objetivo y
  vuelven solos al soltarlos en `offset_return` segundos (1,5 por defecto; 0 = el desplazamiento se queda). Se reinicia al desactivar el seguimiento.
  Traslación, alabeo y zoom siguen libres. El límite es `offset_frame` (**80 %** en el archivo del paquete): el avión puede ir hasta el 80 % del camino
  del centro al borde de la imagen, **igual con cualquier zoom** (con mucho zoom nunca se sale de la imagen), y la velocidad del desplazamiento
  también es relativa a la imagen. `offset_frame = 0` vuelve al modo antiguo: hasta `offset_max` grados.
- **Con «Nivelar con el horizonte»:** el alabeo se sigue nivelando; el cabeceo a 0 (`level.pitch`) se **suspende** mientras hay
  seguimiento (si no, pelearía con el apuntado) y se retoma al desactivarlo.
- **Con marcadores en la cámara libre (F11):** si el seguimiento está activo, el viaje suave hacia el marcador mueve la cámara a la posición
  guardada pero **ignora la orientación guardada**: durante todo el trayecto sigue apuntando al objetivo (con una mezcla inicial de 0,5 s si
  el seguimiento acababa de activarse). Sin seguimiento, el viaje es el de siempre (posición y orientación guardadas).
- Solo cuenta aviones y helicópteros. El grupo se recalcula cada 0,5 s. Traza: líneas `seguimiento:` en `Logs\Camera6DOF_Engine.log`
  (`[elegido]` = grupo elegido con «avión siguiente», `[fijo]` = seguimiento fijo).

### Seguimiento fijo

`sticky = { button = { src = 'JOY_BTN3', device = 'gamepad' }, toggle = true }` (configurador → *Botones* → «Seguimiento fijo»).
Mientras está activo, el seguimiento **se queda con el avión o grupo actual** aunque otro quede más cerca. Si lo activas y luego eliges otro grupo con «avión siguiente/anterior» en F11, se queda con ese.
Sin seguimiento fijo, el grupo elegido con «avión siguiente/anterior» dura `track.hop_hold` segundos (**10** por defecto; 0 = hasta
apagar el seguimiento) y después vuelve la elección automática. Al apagar el seguimiento fijo vuelve la elección automática.
**Grupo congelado (v0.13.0):** al fijarlo (al encender el seguimiento fijo, o al pulsar Libre con él encendido) el grupo se queda
con los aviones que tiene en ese momento: si uno se separa más de `track.radius` sale del grupo y, si vuelve, entra otra vez, pero
**ningún avión nuevo entra** aunque pase pegado a la formación. En el log: «seguimiento fijo: grupo congelado con N avion(es)».
En pantalla sale «Seguimiento fijo: ACTIVADO / desactivado» y el plugin de Touch Portal tiene su botón y su estado.

## Zoom automático

`autozoom` (configurador → *Botones* → «Zoom automático (con seguimiento)»). Con el **seguimiento activo**, el campo de visión
se ajusta con la distancia al objetivo: si se aleja, se cierra; si se acerca, se abre.

- `strength` (0–100 %, 75 en el archivo del paquete): **0 %** = sin efecto; **100 %** = el objetivo ocupa siempre lo mismo en pantalla; entre medias el
  tamaño cambia con la distancia, pero menos (con 50 %, a doble distancia se ve aproximadamente al 70 % del tamaño).
- `button` + `toggle` lo activan y desactivan; `auto = true` lo deja activo siempre que haya seguimiento, sin botón.
- Al activarlo, o al terminar de usar el zoom a mano o una transición de marcador con FOV, se toma como referencia el encuadre de ese
  momento. Al cambiar de objetivo también se toma una referencia nueva. `smoothing` = segundos de suavizado. Respeta `zoom.fov_min/fov_max`.
- `fit` (0–100 %, **75** en el archivo del paquete): cuánto de la imagen puede ocupar el grupo con el **encuadre de grupo** (ver abajo).

### Encuadre de grupo

`group_fit` (configurador → *Botones* → «Encuadre de grupo (con seguimiento)»; en Touch Portal, acción *Cámara* → «Encuadre de
grupo»). Interruptor propio, independiente del zoom automático por distancia, para **mantener todo el grupo en cámara**. Necesita el
seguimiento activo.

- El mod mide desde la cámara lo que ocupan todos los aviones del grupo seguido (con un margen para el tamaño de cada avión) y, si
  no caben en el `autozoom.fit` % central de la imagen, abre el zoom lo justo. Sirve cuando la formación se abre (rompimiento), entra
  otro avión en el grupo, la formación se ve de lado o desplazas el encuadre con pan / tilt.
- Abre rápido (como mucho 0,4 s de suavizado, para que nadie se salga) y, cuando el grupo vuelve a juntarse, cierra despacio con
  `autozoom.smoothing`.
- **Con el zoom automático encendido**, vuelve al zoom que pide la distancia. **Con el zoom automático apagado**, el zoom solo se abre
  cuando el grupo no cabe y luego vuelve al encuadre que tenías al encenderlo (o al terminar de usar el zoom a mano).
- Los aviones a más de unos 80° del centro de la imagen (o detrás de la cámara, si pasan por los lados) no cuentan, porque no se
  pueden encuadrar. Se supone una imagen 16:9.
- `button` + `toggle` lo activan y desactivan; `auto = true` lo deja activo siempre que haya seguimiento. En el archivo del paquete
  no tiene botón (se maneja desde Touch Portal) y empieza apagado.

## Cámara en mano

`shake` (configurador → *Botones* → «Cámara en mano»): botón con toggle que añade un vaivén suave y orgánico, como una cámara
sujeta a mano. Se suma al movimiento, al seguimiento y al nivelado, y al apagarlo la cámara vuelve exactamente a donde estaba.
Desde la v0.14.1 sigue también durante los viajes (a un marcador, saltos de grupo): antes se cortaba de golpe al salir y volvía de
golpe al llegar.
`amplitude` = grados de balanceo (0.1 en el archivo del paquete), `position` = metros de vaivén (0), `frequency` = ritmo en Hz (0.15),
`ramp` = segundos de entrada y salida (2).

**En la vista onboard (v0.11.7) la cámara en mano es otra:** la cámara va en un soporte que cede con la aceleración del avión.
Solo gira y cabecea (no se desplaza): con más g en un viaje o un tirón de la palanca cabecea hacia abajo y rebota; con la
aceleración lateral (derrape, turbulencia) gira a los lados. Lo que se nota son los cambios: en un viraje mantenido se queda algo
caída y quieta. `onboard_gain` = grados por cada g de más o de menos (0.6 en el paquete; 0 = sin efecto), `onboard_frequency` =
rigidez del soporte en Hz (2.5), `onboard_damping` = amortiguación (0.3; 1 = sin rebote). Entra y sale con `ramp`.
Con el motor en el hook no se movía nada hasta la v0.14.1 (arreglado). Si se nota poco, sube `onboard_gain` (1.5–2), baja
`onboard_frequency` (~2, soporte más blando) y `onboard_damping` (~0.2, rebota más).

## Vista de avión (v0.8.0)

Una vista de persecución propia del mod, **dentro de la cámara libre (F11)**: la cámara sigue a un avión leyendo su posición, sin
usar F2 ni Ctrl der.+F2 (así no tiene sus límites: transiciones a cualquier distancia, cambio directo de avión, sin pasar por
los demás).

- **Encenderla:** Touch Portal → *Cámara* → *Vista de avión* (o un botón en `chase.button`), estando en F11. Sigue al avión del
  seguimiento si está activo; si no, al avión al que mira la cámara (hasta 20 km). La cámara viaja suave hacia él y se queda **donde
  la recta desde ella hasta el avión corta la esfera de `chase.distance` metros** (v0.13.0; antes iba detrás y por encima, con
  `chase.elevation` y `chase.azimuth`, que ahora solo valen si no se sabe dónde está la cámara), en el tiempo de `view_transition`, y
  lo mira siempre. Lo mismo al cambiar de avión y al pasar de onboard a persecución.
- **Mandos:** giro y cabeceo **orbitan** alrededor del avión (`chase.orbit_rate`); adelante / atrás **acercan y alejan**
  (`chase.zoom_rate`, entre `chase.min_distance` y `chase.max_distance`). El zoom (FOV) funciona como siempre.
- **Avión siguiente / anterior** (botones, Touch Portal) pasan al **líder del grupo siguiente / anterior** en el orden natural de los
  nombres (`#1`, `#2`… `#10`), con viaje suave. Touch Portal → *Vista* → *Líder del grupo (vista de avión)* pasa al líder del grupo
  que se sigue (la unidad de nombre más bajo: `Grupo-1`).
- **Viaje (v0.9.1):** al encenderla y al cambiar de avión, la cámara sale con la velocidad que llevaba (sin frenazo) y se acerca al
  avión mientras vuela, en el tiempo de `view_transition` (según la distancia); gira para mirarlo en la primera cuarta parte del viaje.
- `chase.frame`: `heading` (la cámara gira con el rumbo del avión, sin inclinarse con él), `world` (fija respecto al mapa) o
  `attitude` (con el avión entero, también su alabeo). `chase.lag`: segundos con que sigue los giros del avión (0 = rígida).
  La cámara va siempre con el avión del fotograma que se dibuja (así va rígida con él y no vibra adelante y atrás).
- **Botones de vista (v0.9.0):** los botones «vista F2» y «Ctrl der.+F2» del mod (y los de Touch Portal → *Vista* → F2 / Objeto)
  encienden esta vista; si no estás en F11, entran antes en F11 y la vista empieza en el avión que se mira. El botón F11 la apaga
  (la cámara se queda donde está).
- **Fuera de F11** (en la cabina o en una vista de DCS), «avión siguiente / anterior» pasan a F11 con la vista de avión sobre el
  **líder del grupo siguiente / anterior** al avión que se ve, con viaje suave.
- Se apaga con el mismo botón (o el de F11), con un **salto de grupo** y al **salir de F11** (un marcador ya no: ver «Marcadores del avión»). En los logs: «vista de avion:
  ACTIVADA: <grupo> (<unidad>)…», «grupo siguiente…», «apagada (…)», y en el director «camara: vista de avion».
- **Dos modos (v0.9.4):**
  - **Persecución** (botón «vista F2» del mod o de Touch Portal): detrás del avión, orbitando con los ejes. Los marcadores son los de
    **F11**: «marcador siguiente / anterior / ir a marcador N» llevan al marcador de F11 (y apagan la vista de avión), como en F11.
  - **Onboard** (botón de la vista de objeto, Ctrl der.+F2, del mod o de Touch Portal): **cámaras fijas en el avión**, como cámaras
    GoPro, en los **marcadores del tipo de avión** (los mismos archivos que la vista de objeto de DCS,
    `Config\View\Bookmarks\CameraObject\<tipo>.lua`: los que guardaste con Ctrl der.+F2 valen tal cual). Entra siempre en **la última
    cámara que usaste en ese avión**. «Marcador siguiente / anterior» cambian de cámara (con viaje; los textos de esos botones en
    Touch Portal son los nombres de las cámaras del avión, v0.9.6), «guardar» guarda la cámara actual
    y «borrar» la que tienes delante. La cámara va en los ejes del avión, con su alabeo y su cabeceo, pegada al avión
    del fotograma que se dibuja (no se queda atrás aunque el avión alabee deprisa). **Los ejes la mueven respecto al avión**: adelante /
    derecha / arriba en los ejes de la propia cámara (`chase.onboard_speed` m/s a fondo) y giro, cabeceo y alabeo
    (`chase.onboard_turn` grados/s), con la velocidad aumentada y el ajuste de velocidad (desde la v0.21.2, como en la cámara libre); guarda la cámara para quedártela. Si el tipo no tiene cámaras, empieza detrás y encima.
    Al pasar a otro avión sigue en onboard, en la última cámara usada en ese avión. El formato de DCS no guarda el alabeo de la cámara.
    Con **nivelar con el horizonte** (v0.11.4) la cámara sigue en su sitio del avión pero con el horizonte recto mientras el avión alabea
    (y con `level.pitch`, también sin cabeceo); entra y sale suavizado (`level.smoothing`). Si guardas una cámara así, se guarda tal como se ve.
    **Con el nivelado, el giro y el cabeceo con los ejes (v0.13.0) van con el arriba del mundo** (el giro, alrededor de la vertical;
    el cabeceo, sin torcer el horizonte) y no con el del avión; la traslación sigue en los ejes de la cámara en el avión.
  - **No hace falta limitar los fps de DCS.** El consejo de la v0.11.8 (50 fps) y la corrección `hook_camera` de la v0.13 eran para
    cuando el mod corría en el entorno Export y tenía que adivinar dónde estaría el avión en el fotograma siguiente. Desde la v0.15.0
    el mod corre solo en el hook y la cámara va con los aviones del mismo fotograma: usa los fps que quieras.
  - El botón F2 estando en onboard vuelve a la persecución, y el de Ctrl der.+F2 estando en persecución pasa a onboard; el de F11 apaga
    la vista de avión.
  - **Órbita de grupo (v0.11.5, Touch Portal: *Cámara* → *Órbita de grupo*):** la persecución orbita alrededor del **centro de la
    formación** del avión que sigues en vez de alrededor del avión. La formación es la misma que la del seguimiento y el salto de grupo:
    los aviones a menos de `track.radius` metros unos de otros, en cadena (aunque cada piloto sea su propio grupo, como en multijugador).
    **v0.13.0: al encenderla y al apagarla el movimiento es el mismo:** la cámara sigue en su órbita mientras el punto que mira pasa
    del avión al centro de la formación (o al revés) y la distancia, a la nueva, con una curva suave en `bookmarks.duration` segundos.
    Al encenderla la cámara se aleja hasta la distancia en que cabe la formación (2,5 veces su radio + 30 m, como poco `chase.distance`),
    que luego cambias con el eje de adelante como siempre; el giro y el cabeceo orbitan igual, en los ejes de rumbo del avión que sigues.
    Si un avión entra o sale de la formación, el centro se desplaza suave. Desde onboard pasa a persecución; sin vista de avión, la
    enciende (desde fuera de F11 entra antes). Al apagarla vuelves a orbitar el avión, a la distancia de antes. Se queda puesta para
    la próxima vez que enciendas la persecución. Siguiente / anterior / líder siguen cambiando de avión (y la órbita, de formación).
- Desde la v0.9.0 el mod **ya no usa la F2 ni la vista de objeto (Ctrl der.+F2) de DCS**: esta vista las sustituye. Las teclas de DCS
  siguen funcionando como siempre si las pulsas tú (y desde la v0.10.0 el mod no toca esas vistas).
- **`view_transition`** (`duration`, `duration_long`, `max_distance`): el viaje al encender la vista de avión y al cambiar de avión.
  Hasta 1 km dura `duration`; a partir de ahí crece poco a poco hasta `duration_long` a `max_distance` metros (en el archivo del paquete:
  5 s hasta 1 km, que crecen hasta 10 s a 20 km); más lejos, salta sin viaje. `duration = 0` = siempre salto.

## Órbita libre (v0.14.0)

Una mezcla de la órbita y la cámara libre: la cámara **va con el avión** (o, con la órbita de grupo encendida, con el **centro del
grupo**), pero los ejes la mueven **libremente en los seis ejes**, como en F11: adelante / lateral / arriba en la dirección de la
cámara, giro, cabeceo y alabeo sobre sí misma. La referencia del movimiento son las coordenadas del avión o del grupo: si no tocas
nada, la cámara se queda en el mismo sitio respecto a él (no gira con él ni lo mira; ponle el seguimiento si quieres que lo mire).

- **Tomarla:** Touch Portal → *Producción* → *Tomar Órbita libre* (sobre el avión elegido), *Vista* → *Órbita libre* (sobre el avión que
  se mira) o el botón `views.orbit_free` del mando. Desde lejos viaja como la órbita (a la esfera de `chase.distance` m) y, al llegar,
  queda libre; desde la órbita o el onboard del mismo avión se queda donde está. Dos pulsaciones seguidas = corte, como en las demás.
- Funciona todo lo de la cámara libre: velocidades y su boost, nivelado, seguimiento (puede mirar a ese avión o a otro), zoom
  automático, cámara en mano.
- **Órbita de grupo** (Touch Portal → *Cámara* → *Órbita de grupo*): cambia la referencia del avión al centro de su formación (o al
  revés) sin mover la cámara.
- Órbita, Onboard o Libre la dejan como siempre; un marcador de F11 o salir de F11 la apagan.

## Modo cabina

La cámara de la **cabina (F1) de tu avión** con los seis ejes, como en la órbita libre: te mueves por la cabina y giras la cabeza. Al
llegar al borde de lo que DCS deja mover la cabeza, la cámara **sale sola a la vista onboard** del mismo avión (F11, pegada al avión)
y sigue moviéndose por fuera; al volver a meterla, **regresa a la cabina**. Todo sin saltos y con la inercia de la cámara.

- **Encenderlo y apagarlo:** Touch Portal → *Producción* → *Tomar Cabina*, o un botón del mando en `views.cockpit` (configurador →
  *Botones* → «Botón Cabina»). Si no estás en la cabina, entra antes. Otra pulsación lo apaga y la cabeza vuelve a su sitio (si
  estabas fuera, se queda en la vista onboard). También se apaga con otro botón de vista o de tomar la cámara, o si cambias de vista
  con las teclas de DCS. Fuera de F11 los botones del mando no llegan al mod (`cockpit_release`): desde la cabina, usa Touch Portal.
- **Al encenderlo** el mod mide durante unos 0,3 s cuánto mueve la cabeza cada comando en ese avión (la cámara se mueve un poco: es
  la calibración). Mueve la cabeza con los mismos comandos que TrackIR (posición y giro, los seis a la vez); no hace falta tocar
  `Server.lua` ni `View.lua`.
- **Velocidades:** las de la vista onboard (`chase.onboard_speed` m/s y `chase.onboard_turn` grados/s), con la velocidad aumentada, el
  ajuste de velocidad y el suavizado de siempre, iguales dentro y fuera. El zoom funciona como siempre. Giros: guiñada hasta ±179°,
  cabeceo ±89°, alabeo ±90°.
- **Topes:** DCS no deja que la cabeza salga de una caja (en el A-10C de serie, unos 0,1 m hacia arriba, 0,3 m hacia abajo y 0,25 m a
  cada lado). La primera vez que llegas a un lado, el mod ve que la cabeza ya no avanza y apunta ahí el tope («modo cabina: tope en
  …» en el log). Al girar la cabeza la cámara se mueve un poco sola (los ojos van con el cuello y, mirando hacia atrás, el cuerpo se
  aparta hacia un lado, como con TrackIR): el mod lo tiene en cuenta.
- **Salir a la vista onboard** (`views.cockpit_exit = true`, configurador → *Botones* → «Modo cabina: salir a onboard en los topes»):
  en cuanto llegas a un tope ya medido y sigues empujando, la cámara pasa a F11 en la vista onboard del mismo avión, desde donde está y
  con su movimiento. Sigue pegada al avión y gira con él, como la cabina, y los ejes la mueven por fuera. La primera vez por cada lado
  hay una parada muy corta mientras el mod mide el tope. Con `false`, la cámara se queda en el tope.
- **Volver a la cabina:** cuando la cámara vuelve a estar **dentro de la caja** (con 6 cm de margen, para que no entre y salga en el
  borde), su giro y su zoom caben en la cabina (guiñada menos de 170°, cabeceo menos de 85°, alabeo menos de 80°, zoom de 20° a 140°)
  y ese giro ya lo has hecho dentro de la cabina, regresa a la cabina con la cabeza en ese sitio y con su movimiento. Lo del giro es
  porque mirando hacia atrás el cuerpo se aparta 0,2 m o más y el mod solo sabe cuánto en los giros que ha visto: si sales mirando
  hacia atrás sin haber mirado atrás dentro, gira la cámara hacia delante para entrar.
- **A mano desde Touch Portal:** *Producción* → *Salir / volver a la cabina* sale a la vista onboard sin empujar contra un tope, o
  vuelve a la cabina aunque la cámara esté fuera de la caja (entonces es un corte: la cabeza va al punto de la caja más cercano, con el
  giro y el zoom dentro de los límites). El estado *modo cabina* (*Apagado* / *Dentro* / *Fuera*, con su color: verde dentro, ámbar
  fuera) sirve para que el botón *Tomar Cabina* muestre dónde está la cámara.
- **Ampliar la caja:** los límites son los `limits_6DOF` de cada avión. Se cambian en el configurador (pestaña *View.lua / Server.lua*
  → `Server.lua` → *Límites de la cabeza en cabina*) y valen al **reiniciar DCS entero**. Con el F/A-18C y `x = {-0.6, 0.8},
  y = {-0.6, 0.5}, z = {-0.6, 0.6}` la cabeza llega a unos 0,6 m a los lados, 0,5 arriba, 0,6 abajo y atrás y 0,75 delante, igual con
  `Server.lua` en Saved Games que en la instalación. El mod mide los topes solo.
- **Lo que se nota:** al pasar de la cabina a la vista onboard cambia el modelo (desde fuera se ve el exterior del avión y el piloto) y
  el sonido. Si F11 no entra (un servidor sin vistas externas), la cámara se queda en la cabina con los topes.
- **Multijugador:** solo la cabina de tu propio avión (DCS no deja ver la de otros).
- **Si algo va raro:** enciende el grabador (Touch Portal → *Cámara* → *Grabador*) antes de *Tomar Cabina* y mándame el `.c6r`: guarda,
  fotograma a fotograma, los ejes, lo que pide el mod, lo que manda a DCS y dónde está de verdad la cabeza.

## Dónde corre el mod (v0.14.0)

Todo el mod (ejes, vista de avión, marcadores, seguimiento, botones, grabador) corre en el **hook** de DCS
(`Scripts\Hooks\Camera6DOF-hook.lua`), que DCS llama después de mover los aviones y antes de dibujar. La cámara se pone con los
aviones de ese mismo fotograma: no hay que prever nada y no hay saltitos, aunque el tiempo de simulación avance a pasos desiguales o
los aviones de otros jugadores lleguen a saltos por la red.

- Hasta la v0.13 el mod corría en el entorno Export de DCS (la línea de `Scripts\Export.lua`), que pone la cámara *antes* de mover los
  aviones. En las v0.14 se podía elegir (`engine`). **Desde la v0.15.0 solo queda el hook**: las opciones `engine`, `hook_camera` y
  `track.predict` ya no existen (si siguen en tu archivo, el mod las ignora y el configurador las quita al guardar) y la línea de
  `Export.lua` no hace falta.
- En `Logs\Camera6DOF_Hook.log` sale «motor (hook): arrancado» al empezar cada misión. El log del motor sigue llamándose
  `Camera6DOF_Engine.log` (hasta la v0.15.0, `Camera6DOF_Export.log`; el antiguo puedes borrarlo).

## Recorridos de cámara (v0.18.0)

Un **recorrido** es una lista de **keyframes** (posiciones de cámara) por la que la cámara pasa sola, con una curva suave, como una
grúa o un dron: una pasada sobre la pista, un barrido de la línea de exhibición… Son **fijos en el mapa** y van **aparte de los
marcadores**: montar un recorrido no toca tu lista de marcadores.

- **Dónde se guardan:** un archivo por mapa, `Config\View\Bookmarks\Camera6DOF_Recorridos_<Mapa>.lua` (en la carpeta de los
  marcadores, así que lo comparten las dos instancias). Puede haber varios recorridos por mapa.
- **Cada keyframe** guarda la posición, la orientación (con alabeo), el zoom y **los segundos que se tarda en llegar a él desde el
  anterior** (el tiempo es por tramo). El del **primero** es el viaje desde donde esté la cámara al darle a *Reproducir* y, en bucle,
  también el tramo del último al primero. Al añadirlo vale `bookmarks.route_time` (5 s en el archivo del paquete); luego se cambia
  keyframe a keyframe en el configurador.
- **Montarlo (Touch Portal → *Recorridos de cámara*, plugin v23 o posterior):** en la cámara libre (F11), coloca la cámara y pulsa
  *Añadir keyframe*; repite. *Borrar último keyframe* quita el último del recorrido elegido. *Nuevo recorrido* crea otro vacío y lo
  elige; *Recorrido siguiente / anterior* eligen cuál usar (el primer *Añadir keyframe* sin recorridos crea el 1).
- **Reproducir:** *Reproducir* lleva la cámara al primer keyframe (en el tiempo de su tramo) y sigue por los demás; sin bucle arranca
  y se para suave en el último y la cámara se queda allí. **Dos pulsaciones seguidas** (menos de 1 s) = **corte**: empieza en el
  primer keyframe sin viaje. Desde otra vista (cabina, F2…) entra en F11 y empieza ya en el primer keyframe. Volver a pulsar
  *Reproducir* lo empieza de nuevo.
- **Reproducir el recorrido N** (v0.19.0; Touch Portal → *Recorridos: reproducir el recorrido N*): lo elige y lo reproduce en una
  sola pulsación, sin pasar por siguiente / anterior (como *Ir a marcador N*). Dos pulsaciones seguidas = corte. El número es el
  orden del recorrido en el archivo (el del configurador).
- **Retocar keyframes desde el juego** (v0.19.0): el recorrido elegido tiene un **keyframe actual** (el último al que fuiste, que
  añadiste o que insertaste). *Keyframe siguiente / anterior* y *Recorridos: ir al keyframe N* llevan la cámara a ese keyframe
  (con su zoom, en lo que dura el viaje a un marcador; dos pulsaciones seguidas = sin viaje). Desde ahí, colócala con los ejes y:
  *Sustituir keyframe* lo cambia por la cámara (conserva sus segundos); *Insertar keyframe después* añade uno nuevo detrás de él;
  *Borrar keyframe actual* lo quita. Solo en F11.
- **Bucle:** *Bucle (encender / apagar)* lo cambia en el recorrido elegido (se guarda en el archivo). En bucle no se para: del
  último vuelve al primero sin tirón.
- **Salir cuando quieras:** **mover cualquier eje** suelta el recorrido y la cámara sigue libre desde donde está, con la velocidad
  que llevaba (como en el viaje a un marcador); *Parar* lo para en seco. También lo acaban ir a un marcador, un salto de grupo, la
  vista de avión o salir de F11.
- **Seguimiento:** con el seguimiento encendido la posición va por el recorrido y **la cámara mira al avión seguido** (la
  orientación guardada no cuenta). El nivelado, la cámara en mano y el zoom automático funcionan como siempre.
- **Zoom:** si todos los keyframes tienen zoom, el recorrido lo lleva también (suave, por la misma curva). Si mueves el eje de
  zoom (o con el zoom automático), el recorrido deja de mandar en el zoom hasta la próxima vez.
- **Configurador** (pestaña *Marcadores y recorridos* → *Recorridos de cámara*): ver y editar cada recorrido (nombre, bucle,
  orden) y cada keyframe (segundos del tramo, posición, rumbo, cabeceo, **alabeo** y zoom), añadir, duplicar, quitar y reordenar,
  importar y exportar. El mod relee el archivo cuando cambia, también con la misión en marcha.
- **Estados de Touch Portal:** *recorrido elegido*, su posición (`[1/3]`), *keyframes*, *duración* (sin el viaje inicial),
  *keyframe por el que va* (`2/5`, o *viaje* mientras va al primero), *keyframe actual* para editar (`3/5`), *recorrido reproduciéndose* y *bucle* (*On*/*Off*, con su
  color en el subgrupo de colores).

## Elegir y tomar (producción, v0.12.0)

Para realizar en directo con Touch Portal, los botones se reparten en dos clases:

- **Elegir** (no mueven la cámara): *avión* anterior / siguiente (todos los aviones de la misión, en orden natural de sus nombres de
  unidad: YILDIZ-1, YILDIZ-2… YILDIZ-10), *vista onboard* anterior / siguiente (las cámaras del tipo del avión elegido, los marcadores
  de su archivo `CameraObject\<tipo>.lua`; *sin vistas* si el tipo no tiene) y *marcador* anterior / siguiente (los de F11 del mapa).
  Al guardar, borrar o ir a un marcador o a una cámara onboard, lo elegido pasa a ser ese. Al empezar, el avión elegido es el que
  está en cámara.
- **Tomar** (llevan la cámara a lo elegido; si no estás en F11, entran antes):
  - **Órbita**: vista de avión en persecución sobre el avión elegido (viaje suave; desde onboard en el mismo avión, pasa a persecución).
  - **Onboard**: vista de avión onboard en el avión elegido y en la cámara elegida. Si el tipo no tiene cámaras, la de por defecto
    (detrás y encima), para colocar y guardar las primeras.
  - **Libre**: apaga la vista de avión y viaja al marcador de F11 elegido (sin marcadores, solo entra en F11 o apaga la vista de
    avión). Con el seguimiento encendido, el objetivo pasa a ser el avión elegido (con su grupo) durante `track.hop_hold` segundos,
    o siempre con el seguimiento fijo. Con el nivelado, el viaje llega ya nivelado.
  - **Órbita libre** (v0.14.0): ver «Órbita libre».
  - **Corte (v0.13.0):** pulsar **dos veces seguidas** (en menos de 1 s) Órbita, Onboard o Libre lleva la cámara al momento, sin
    viaje (también si la primera pulsación ya había empezado el viaje).
- **Seguimiento fijo**: su objetivo es **el avión elegido y su grupo** (los aviones a menos de `track.radius` m en cadena, congelado
  al fijarlo: ver «Seguimiento fijo»). Al
  encenderlo el objetivo pasa a ser el elegido; si luego eliges otro avión, el objetivo no cambia hasta que pulsas **Libre**
  (v0.12.2). Así, si una formación se separa
  en 1-2 y 3-4, cada instancia puede seguir a una parte.
- **En cámara** (estado de Touch Portal, el de los botones grandes de cada instancia): con la vista de avión, el avión seguido (con
  la órbita de grupo, los números de los aviones de su formación: `1-2-3-4`); en F11 con el seguimiento, el grupo seguido (`1-2`
  o el nombre si es uno solo); en F11 sin seguimiento, el avión al que mira la cámara. Vacío fuera de F11.

Con `views.buttons = 'select'` (el valor del paquete) **los botones del mando hacen lo mismo**: F2 = Órbita, Ctrl der.+F2 = Onboard,
F11 = Libre, avión siguiente / anterior y marcador siguiente / anterior = elegir (guardar y borrar marcador, como siempre). Con
`'direct'` hacen lo de antes de la v0.12.0, que se describe en el apartado siguiente. Las órdenes de Touch Portal de *Vista* y
*Marcadores* siguen la misma opción; las de *Producción* son siempre de elegir y tomar.

## Vistas y cambio de avión

Botones (configurador → *Botones* → «Vistas y cambio de avión», o `views` en `Config\Camera6DOF.lua`; también en Touch Portal).
Lo que sigue es lo que hacen con `views.buttons = 'direct'`; con `'select'`, ver el apartado anterior:

- `views.f2`: **vista de avión en persecución**; `views.object`: **vista de avión onboard** (ver «Vista de avión»); `views.orbit_free`:
  **órbita libre** (v0.14.0; con `'select'`, sobre el avión elegido). Si no estás en F11, entran antes. `views.free`: entra en la **cámara libre** (F11); si ya estás en ella con la vista de avión, la apaga.
- **F11 del mod = «F11 Jump to free camera»** (`iCommandViewFreeJump`): entra en la cámara libre desde la vista actual, como la
  tecla F11 («F11 Airport free camera», la F11 del perfil por defecto de DCS, lleva la cámara a un aeropuerto). Es el único comando
  de DCS que pulsa el mod; queda en `Logs\Camera6DOF_Commands.log` y `views.codes = { free = n }` lo cambia.
- `views.next_aircraft` / `views.prev_aircraft`:
  - **En la cámara libre (F11)** **saltan al grupo de aviones/helicópteros siguiente o anterior** (grupos de aviones a menos de
    `track.radius` m unos de otros) **según su posición en pantalla**: *siguiente* va al grupo más cercano **a la derecha** del actual y
    *anterior* al más cercano **a la izquierda** (ángulo horizontal visto desde la cámara). Si no queda ninguno hacia ese lado, da la
    vuelta: del de más a la derecha se pasa al de más a la izquierda, y al revés. El aviso «Grupo i/n» los numera de izquierda a derecha.
    La cámara **no cambia de posición**: solo gira hacia el nuevo grupo durante `bookmarks.duration` segundos (siguiéndolo mientras
    gira), con el horizonte siempre nivelado. Ese grupo pasa a ser el **objetivo del seguimiento** durante `track.hop_hold` segundos (10
    por defecto) o, con el **seguimiento fijo** activo, hasta que lo apagues. Nunca va a unidades terrestres.
  - **Con la vista de avión**, el líder del grupo siguiente / anterior (orden natural de los nombres: `#1`, `#2`… `#10`).
  - **Fuera de F11**, pasan a F11 con la vista de avión sobre el líder del grupo siguiente / anterior al avión que se ve.
- En multijugador solo se ven los grupos que DCS comunica al cliente.

## Limitaciones conocidas

- **Entrada compartida:** el mod añade una capa de entrada propia que toma los ejes de los dispositivos configurados.
  Si usabas esos ejes (o los botones asignados) para otra cosa en el avión, pueden dejar de responder mientras el mod esté instalado.
- **Cabina (F1):** fuera del modo cabina el mod no la mueve (DCS recoloca la cámara en cada fotograma); con el modo cabina (v0.17.0),
  sí: ver «Modo cabina». En multijugador DCS solo deja ver la cabina de tu propio avión.
- **Pausa:** desde la v0.16.2 la cámara funciona también con el juego en pausa: los ejes la mueven, la vista de avión (órbita,
  onboard, órbita libre) se queda con el avión parado y el seguimiento lo sigue mirando sin «adivinar» que se mueve.
- **Multijugador:** ver la sección siguiente (en pruebas: depende de lo que permita el servidor).

## Multijugador

El mod funciona igual en un jugador y en multijugador. Sus dos partes corren en el hook de DCS: la que lee los mandos y el motor
(que mueve la cámara). **Desde la v0.16.0 se hablan directamente, en memoria**: ya no hay canal UDP interno (antes el motor
escuchaba en `udp_port` y el hook en `udp_port` + 200), ni el aviso «el motor no responde», ni las opciones `send_hz`, `watchdog` y
`apply_mode` (si siguen en tu archivo, el mod las ignora y el configurador las quita al guardar).

- El único puerto UDP que abre el mod es el del **control remoto** (Touch Portal): `udp_port` + 100 (47713 por defecto), solo en
  `127.0.0.1`. El estado para el plugin sale hacia el 47700.
- Cómo comprobarlo en `Logs\`: `Camera6DOF_Hook.log` dice «motor (hook): arrancado» al empezar la misión y
  `Camera6DOF_Engine.log`, «engine.lua v… cargado en el hook». Si el motor no arranca, el hook lo avisa en su log (y en pantalla con `debug.overlay`)
  («el motor del mod no ha arrancado»).
- Si la cámara aun así no se mueve en un servidor, el servidor bloquearía `LoSetCameraPosition`; envía los logs.

### Varias instancias de DCS a la vez

Cada instancia usa su propia carpeta de Saved Games (`DCS`, `DCS.openbeta`, `DCS.instance2`…) y por tanto su propio
`Config\Camera6DOF.lua`. **Pon un `udp_port` distinto en cada uno** (por defecto `47613`; rango 1024–65535), por ejemplo
`udp_port = 47613` en una y `udp_port = 47614` en otra (el configurador lo tiene en *Avanzado y depuración*). `udp_port` es el
número base: el control remoto de cada instancia escucha en `udp_port` + 100 (47713 y 47714), que es por donde Touch Portal y el
vigilante de ventanas distinguen una instancia de otra. Si dos instancias tienen el mismo número, la segunda no puede abrir su
puerto de control remoto y lo anota en `Camera6DOF_Hook.log` (el resto del mod funciona igual en las dos).

**Pasar de una instancia a otra con un botón.** Solo la ventana de DCS con el foco recibe el mando (DCS ignora los
dispositivos cuando no tiene el foco), así que el mod solo actúa en esa instancia. Para cambiar sin tocar el ratón:
1. Asigna en el `Config\Camera6DOF.lua` de **cada** instancia el mismo botón:
   `instance = { switch = { src = 'JOY_BTN3', device = 'gamepad' } }` (el configurador lo tiene en *Botones → Varias instancias de DCS*).
2. Ejecuta **una vez** `Scripts\Camera6DOF\Camera6DOF-SwitchHelper.cmd` (doble clic) y deja su ventana abierta o minimizada.
   Es un vigilante de PowerShell compartido por todas las instancias; para que arranque con Windows, copia un acceso directo
   suyo a la carpeta de Inicio (Win+R, `shell:startup`). Si hay un error, lo verás en esa ventana.

El botón del mod solo escribe una señal en un archivo de la carpeta temporal de Windows y el vigilante trae al frente la
siguiente ventana de DCS (en orden de proceso, dando la vuelta) y la deja **activa, con el foco del teclado**: el teclado y el
ratón van a la instancia elegida, no solo se dibuja encima. Si el puntero del ratón está fuera de esa ventana (otra pantalla), lo
lleva a su centro. Si DCS se ejecuta como administrador, el vigilante también tiene que ir como administrador (si no, Windows no
le deja activar la ventana; lo anota en su log). Así DCS no lanza ningún programa y no se bloquea. Si pulsas el
botón sin el vigilante en marcha, el mod lo avisa en el log (y en pantalla con `debug.overlay`). Con `instance = { autostart = true, ... }` puede ser
DCS quien lo lance (no recomendado: lo lanza DCS con `os.execute`, que bloquea DCS unos 6 s y en alguna instalación no
funciona porque otro mod lo sustituye; en una instalación con dos instancias basta con que lo consiga una). Con una sola
instancia no hace nada; con una ventana en pantalla completa exclusiva puede fallar (usa «ventana sin bordes»).
**Si no cambia de ventana**, mira `Logs\Camera6DOF_Switch.log` (lo que hizo el mod) y `%TEMP%\Camera6DOF_SwitchHelper.log`
(lo que hizo el vigilante: ventanas de DCS encontradas, si Windows concedió el foco) y envíalos.

**Al cambiar de instancia los ejes vuelven a 0.** DCS deja de mandar los cambios de los ejes a la ventana que pierde el foco, así
que si el stick estaba desviado al pulsar el botón, el último valor se quedaba fijo y la cámara de esa instancia seguía girando
sola. Desde la v0.6.5, al pulsar el botón de cambio de instancia (y, con el vigilante en marcha, cada vez que la ventana activa
pasa a ser otra) el mod pone los ejes de esa instancia a 0 hasta que los vuelvas a mover y suelta los botones mantenidos. En el
log: «foco: …: ejes a 0 hasta que se vuelvan a mover».

## Control remoto (Touch Portal y otros programas)

Desde la v0.3.27 el mod acepta órdenes de otros programas **del mismo PC**: es el canal que usa el plugin de Touch Portal.
Está activado por defecto y no hace falta configurar nada:

- Cada instancia escucha órdenes en `127.0.0.1:` **`udp_port` + 100** (47713 con el `udp_port` por defecto; 47714 si la
  instancia tiene `udp_port = 47614`). Solo acepta conexiones del propio PC.
- Publica su estado (misión, vista, seguimiento, nivelado, boost, zoom automático, encuadre de grupo, cámara en mano y velocidades base) en
  `127.0.0.1:47700`, dos veces por segundo y en cuanto algo cambia. Todas las instancias publican en ese mismo puerto y se
  distinguen por su puerto de órdenes.
- Las órdenes hacen lo mismo que los botones, **también en las funciones que no tienen botón asignado**. Las funciones de
  interruptor (seguimiento, seguimiento fijo, nivelado, boost, zoom automático, encuadre de grupo, cámara en mano) admiten además encender, apagar o alternar.
- Las órdenes que llegan con DCS en el menú se descartan al empezar la misión, y una orden de «mantener» se suelta sola si
  el programa que la envía deja de repetirla (por ejemplo, si se cierra con el botón pulsado).
- Los cambios de vista (F2, Ctrl der.+F2, F11, avión siguiente / anterior, ir a marcador N) que llegan a menos de 0,35 s de otro
  se ignoran (v0.6.7): varios seguidos se pisaban a mitad del cambio de vista. En el log: «orden … ignorada (llego … s despues de
  otro cambio de vista)». En F11, el botón de F11 e «ir a marcador N» no cuentan como cambio de vista (v0.9.6): un botón
  de Touch Portal que mande los dos seguidos hace las dos cosas.

Opciones (`Config\Camera6DOF.lua`; normalmente no hacen falta):

```lua
remote = { enabled = true, port = 47713, notify_port = 47700, state_hz = 2 },
```

`enabled = false` lo desactiva; `port` fuerza el puerto de órdenes (sin él, `udp_port` + 100); `notify_port`, el puerto
donde se publica el estado (si coincide con `port`, el control remoto se desactiva y el log lo dice una vez); `state_hz`, cuántas veces por segundo se publica aunque no cambie nada.

**Probarlo sin Touch Portal.** Con DCS en una misión, ejecuta `Scripts\Camera6DOF\Camera6DOF-RemoteTest.cmd`. Muestra el
estado de cada instancia y envía órdenes con el teclado (`t` seguimiento, `l` nivelado, `1`/`2`/`3` vistas, `k` guardar
marcador, `Tab` cambiar de instancia…; la lista completa sale en la ventana). Cierra Touch Portal antes, porque los dos
escuchan el estado en el puerto 47700. En `Logs\Camera6DOF_Hook.log` cada orden aparece como `boton remoto: …`, y la línea
`control remoto: escuchando ordenes en 127.0.0.1:…` confirma el puerto.

Formato, por si quieres usarlo desde otro programa (texto ASCII, un mensaje por datagrama UDP):

```
orden:  C6R1 <ms> <funcion> <op>
        ms      = hora de envío en milisegundos desde 1970 (UTC); se descartan las de más de 5 s
        funcion = boost_move boost_turn level track sticky autozoom group_fit shake move_up move_down turn_up turn_down
                  bm_save bm_next bm_prev bm_delete bm_goto view_f2 view_object view_free aircraft_next aircraft_prev
                  instance_switch speed_reset record chase chase_leader chase_orbit ping
                  sel_ac_next sel_ac_prev sel_view_next sel_view_prev sel_bm_next sel_bm_prev (elegir; v0.12.0)
                  take_orbit take_onboard take_free (tomar; v0.12.0)
                  take_orbit_free view_orbit_free (órbita libre: del avión elegido / del que se mira; v0.14.0)
                  (record = grabador y chase = vista de avión: tap / toggle, on, off; chase_leader = al líder del grupo)
        op      = tap | toggle | on | off | down | up   (down se repite cada 0,5 s mientras se mantiene)
                  bm_goto lleva el número del marcador en lugar de op: C6R1 <ms> bm_goto 3
estado: C6S1 <puerto de órdenes> inst=<carpeta> mission=0|1 view=free|object|external|other|none track=0|1 sticky=0|1 level=0|1
        boost_move=0|1 boost_turn=0|1 autozoom=0|1 group_fit=0|1 shake=0|1 speed_move=<m/s> speed_turn=<grados/s> ver=<versión>
        rec=0|1 (grabador) chase=0|1 chase_grp=<grupo de la vista de avión> bm=<i>/<n> bm_name=<texto> grp=<i>/<n> grp_name=<texto> msg=<último aviso en pantalla>
        tgt=<grupo seguido> tgt_type=<tipo> tgt_n=<aviones> tgt_dist=<m> tgt_alt=<m sobre el mar> tgt_agl=<m sobre el suelo>
        tgt_spd=<m/s>   (sin seguimiento: tgt vacío y -1)
        vmode=free|ext|none veh=<grupo en vista> veh_unit=<unidad> veh_type=<tipo> veh_n=<aviones del grupo>
        nxt=<grupo siguiente> nxt_n=<aviones> prv=<grupo anterior> prv_n=<aviones>
        bmv_n=<marcadores> bmv_cur=<actual> bmv_ni=<siguiente> bmv_next=<nombre> bmv_pi=<anterior> bmv_prev=<nombre>
        cam=<en cámara: avión, o números del grupo 1-2-3-4> sel_ac=<avión elegido> sel_ac_i= sel_ac_n= sel_vw=<vista onboard
        elegida, «sin vistas»> sel_vw_i= sel_vw_n= sel_bm=<marcador de F11 elegido> sel_bm_i= sel_bm_n=   (v0.12.0)
        sel_<ac|vw|bm>_pi=<anterior> sel_<..>_prev=<nombre> sel_<..>_ni=<siguiente> sel_<..>_next=<nombre>   (v0.12.1)
        (textos codificados como en una URL: %20 = espacio, UTF-8; i = 0 = ninguno)
```

## Plugin de Touch Portal

`TouchPortal\Camera6DOF.tpp` maneja el mod desde Touch Portal (móvil o tablet) sin quitar el foco a DCS, y puede mandar
cada orden a la instancia 1, a la 2 o a las dos. Es PowerShell de Windows: no hay que instalar nada más.

**Instalación.** En Touch Portal (PC): *Ajustes (engranaje) → Plug-ins → Importar plug-in* y elige `Camera6DOF.tpp`.
Acepta el aviso de confianza y reinicia Touch Portal si lo pide. En *Ajustes → Plug-ins → Camera6DOF* están los puertos:
órdenes de la instancia 1 (47713), de la instancia 2 (47714) y de estado (47700). Con tu configuración actual no hay que
cambiarlos (son `udp_port` + 100 de cada instancia). El ajuste *Destino = ventana de DCS activa* (*Sí* por defecto) hace que
la instancia en la que haces clic con el ratón pase a ser el destino de los botones (ver «Destino = ventana activa», abajo). Cierra `Camera6DOF-RemoteTest.cmd` antes de usar el plugin.

**Acciones** (categoría *Camera6DOF (DCS)*). Todas, salvo las dos últimas, tienen el campo *instancia*: *Destino actual*,
*Instancia 1*, *Instancia 2* o *Ambas*.

| Acción | Opciones | Mantener pulsado (pestaña *On Hold*) |
|---|---|---|
| Cámara | Seguimiento, Seguimiento fijo, Nivelado, Zoom automático, Encuadre de grupo, Cámara en mano, Boost de traslación, Boost de giro, Grabador, Vista de avión, Órbita de grupo × Alternar / Encender / Apagar | activo solo mientras se pulsa (útil para el boost) |
| Velocidad base | Traslación + / −, Giro + / −, Restablecer | se repite mientras se pulsa |
| Producción (v0.12.0) | Avión siguiente / anterior, Vista onboard siguiente / anterior, Marcador siguiente / anterior (eligen), Tomar Órbita, Tomar Onboard, Tomar Libre, Tomar Órbita libre (v0.14.0; ver «Elegir y tomar»), Tomar Cabina (v0.17.0), Salir / volver a la cabina (v0.22.0; ver «Modo cabina») | — |
| Vista | F2 (vista de avión: persecución), Objeto (Ctrl der.+F2: vista de avión onboard), Cámara libre (F11), Órbita libre (v0.14.0), Avión siguiente, Avión anterior, Líder del grupo (vista de avión) | — |
| Marcadores | Guardar, Siguiente, Anterior, Borrar | — |
| Recorridos de cámara (v0.18.0) | Añadir keyframe, Borrar último keyframe, Nuevo recorrido, Recorrido siguiente / anterior, Reproducir (dos veces = corte), Parar, Bucle (encender / apagar); v0.19.0: Keyframe siguiente / anterior, Sustituir keyframe, Insertar keyframe después, Borrar keyframe actual (ver «Recorridos de cámara») | — |
| Recorridos: reproducir el recorrido N (v0.19.0) | número del recorrido (1, 2, 3…); dos veces seguidas = corte. Entra en F11 si hace falta | — |
| Recorridos: ir al keyframe N (v0.19.0) | número del keyframe del recorrido elegido; pasa a ser el keyframe actual | — |
| Ir a marcador N (cámara libre F11) | número del marcador (1, 2, 3…). Entra en F11 si hace falta | — |
| Instancia de destino | Instancia 1, Instancia 2, Alternar | — |
| Pasar el foco a una instancia de DCS | Instancia 1 / Instancia 2: trae al frente esa ventana (si no lo está ya) y la hace destino. Necesita `Camera6DOF-SwitchHelper.cmd` en marcha | — |
| Pasar el foco a la otra ventana de DCS | cambiar también el destino: Sí / No (necesita `Camera6DOF-SwitchHelper.cmd` en marcha) | — |

**Estados** (en tres grupos: *Destino actual*, *Instancia 1* e *Instancia 2*):
- estado (*En misión*, *Sin misión*, *Sin respuesta*, *Desconectado*), carpeta de Saved Games y vista;
- seguimiento, seguimiento fijo, nivelado, boost de traslación y de giro, zoom automático, encuadre de grupo y cámara en mano (*On*/*Off*);
- velocidades base actuales;
- **marcador actual**: nombre y posición (`2/5`); **grupo de aviones** al que saltaste en F11: nombre y posición;
  **último aviso** que el mod mostró en pantalla. Vacíos si no hay ninguno; el marcador se vacía al cambiar de vista;
- **objetivo del seguimiento** (vacíos con el seguimiento apagado): *grupo seguido*, *tipo de avión*, *aviones del grupo*,
  *distancia* (`850 m` / `1.38 km`), *altitud* sobre el mar y *altura* sobre el suelo (`152 m · 499 ft`) y *velocidad*
  (`741 km/h · 400 kt`). Se actualizan dos veces por segundo;
- **aeronave en vista y siguiente / anterior** (independientes del seguimiento; vacíos en cabina): *grupo en vista*, *unidad
  en vista*, *tipo*, *aviones del grupo*, y *grupo siguiente* / *grupo anterior* con sus aviones, es decir, a dónde irían
  «avión siguiente» / «avión anterior». En **F11** son los grupos de aviones cercanos entre sí, en el mismo orden que el salto
  de grupo (siguiente = a la derecha en pantalla); fuera de F11, vacíos. Se actualizan dos veces por segundo.
  También el **marcador siguiente / anterior** (posición `2/5` y nombre) al que irían «marcador siguiente / anterior»: los de F11 o,
  con la vista de avión onboard, las cámaras del avión.
  **Los nombres son siempre los del editor de misiones** (nombre de grupo y de unidad); el tipo de aeronave solo aparece en
  los campos de *tipo*;
- **en cámara y lo elegido** (v0.12.0): *avión en cámara* (o los números del grupo, `1-2-3-4`), *avión elegido*, *vista onboard
  elegida* (*sin vistas* si el tipo no tiene) y *marcador elegido*, cada uno con su posición (`[2/7]`, vacía si no hay ninguno), y
  el **anterior y el siguiente** de cada lista (lo que elegirían las flechas, v0.12.1);
- **recorridos** (v0.18.0): *recorrido elegido* y su posición (`[1/3]`), *keyframes*, *duración*, *keyframe por el que va*, *keyframe
  actual para editar* (`3/5`, v0.19.0) y
  *recorrido reproduciéndose* / *bucle* (*On*/*Off*, con su color);
- **modo cabina** (v0.22.0): *Apagado* / *Dentro* / *Fuera*, con su color (verde dentro, ámbar fuera, gris apagado);
- **refrescar texto** (eventos *«cuando cambian los datos de la aeronave en vista…»* y *«…del objetivo del seguimiento»*,
  con *Instancia n: A* y *: B*): saltan cada vez que cambian esos datos. Pon en el botón los dos eventos (A y B) y, debajo de
  cada uno, *Cambiar aspecto del botón* → *texto* con los valores; así el texto se actualiza solo;
- **colores** (subgrupo *… - colores*): uno por cada interruptor y otro para el estado. Valen el color *activo* o
  *inactivo* (y, el del estado, también *sin respuesta* o *desconectado*), que se eligen en los ajustes del plugin
  (`#RRGGBB`; por defecto verde `#2E9E44`, gris `#3A3A3A`, ámbar `#C98A00` y rojo `#A62E2E`).

Además, el estado *instancia de destino* y el estado *ventana de DCS activa* (*Instancia 1*, *Instancia 2*, *Otra ventana*).

**Eventos.** Hay un evento por dato (*estado*, *vista*, *vista F11 activa*, *vista de objeto activa*, *vista externa
activa*, *órbita libre activa* (v0.14.1), *seguimiento*, *seguimiento fijo*, *nivelado*, *boost de traslación*, *boost de giro*, *zoom automático*, *encuadre de grupo*, *cámara en mano*, *órbita de grupo*) y la
instancia se elige en el mismo desplegable que el valor: *«Camera6DOF: cuando seguimiento pasa a Instancia 1: On»*. Para
un botón que se ponga verde o gris: en *On Event*, ese evento con *Instancia n: On* y debajo *Cambiar aspecto del botón* →
color de fondo verde; y otro igual con *Instancia n: Off* y gris. Para los botones de vista usa *vista F11 activa* (y las
otras dos): se apagan solos al cambiar a cualquier otra vista. Desde la v0.10.0 *vista externa activa* es la vista de avión en
persecución (el botón F2) y *vista de objeto activa* la vista de avión onboard (el botón Ctrl der.+F2); *órbita libre activa* (v0.14.1),
la órbita libre (la *vista* vale entonces *Órbita libre*); *vista F11 activa*, la cámara libre sin vista de avión. Al cambiar de página, el plugin repite los valores para que
los botones de la página nueva se pinten en seguida.

**Botón que cambia de color con un solo evento** (alternativa): evento *«Cuando el estado del plug-in cambia»* → el estado
de color (p. ej. *Camera6DOF (Instancia 1): color de seguimiento*) → *no cambia a* → `x`; debajo, *«Cambiar aspecto según
estado del plug-in»* → *Color de fondo* → el mismo estado.

**Texto que cambia solo** (p. ej. el nombre del marcador): igual, con el evento sobre *nombre del marcador actual* y la
acción *«Cambiar texto del botón»* insertando el valor de ese estado (botón *+* del campo de texto).

Las instancias solo publican su estado durante una misión: en el menú de DCS el plugin muestra *Sin misión* (o
*Desconectado* si aún no ha recibido nada). Si un botón no hace nada, mira `%TEMP%\Camera6DOF_TouchPortal.log` (lo que hizo
el plugin) y `Logs\Camera6DOF_Hook.log` de la instancia (cada orden aparece como `boton remoto: …`).

### Página «Camera6DOF Airshow»

`TouchPortal\Camera6DOF-Airshow.tpz2` es una página de 13 columnas × 6 filas (horizontal) para el plugin v18. Se importa en
Touch Portal con *Importar página* (menú de páginas). Columnas 1–6: instancia 2 (*IZQUIERDA*); columna 7: cámara en mano y boost
de las dos; columnas 8–13: instancia 1 (*CENTRO*).

| Fila | Cada instancia |
|---|---|
| 1 | botón de instancia: pasa el foco a esa ventana de DCS y la hace destino; muestra lo que está **en cámara** |
| 2 | seguimiento (con el grupo seguido y sus aviones) · seguimiento fijo · encuadre de grupo |
| 3 | nivelado · órbita de grupo · zoom automático |
| 4 | ◀ avión · **ÓRBITA** · avión ▶ |
| 5 | ◀ vista onboard · **ONBOARD** · vista onboard ▶ |
| 6 | ◀ marcador · **LIBRE** · marcador ▶ |

Las flechas **eligen** y muestran a cuál pasarían, con su posición (◀ `YILDIZ-2` / `[2/7]` y `YILDIZ-4` ▶ / `[4/7]`); los botones del
centro **toman** (ver «Elegir y tomar»), muestran lo elegido (`ORBITA` / `YILDIZ-3` / `[3/7]`) y se ponen verdes cuando esa es la
vista de la instancia. Los interruptores se ponen verdes cuando están activos.

**Al actualizar desde una versión anterior** vuelve a importar `Camera6DOF.tpp` (plugin v18: trae la acción *Producción* y los
estados de lo elegido) y después la página. Los botones que ya tenías guardan la lista de opciones de la versión con la que se
crearon: para ver una opción nueva en una acción, arrastra la acción otra vez desde la lista.

**Pasar el foco a una instancia.** El vigilante (`Camera6DOF-SwitchHelper.cmd`) busca la ventana de DCS que tiene abierto el
puerto de órdenes de esa instancia (47713 / 47714, el que usa el plugin). Si ese puerto aún no está abierto (DCS en el menú
antes de la primera misión), la busca por el `-w <carpeta>` de su línea de comandos (sin `-w` es `DCS`). La trae al frente y la
deja **activa con el foco del teclado** (también si Windows dice que ya lo tenía: con dos DCS en la misma pantalla, tener el foco y
estar dibujada encima no siempre coinciden), y lleva el puntero del ratón dentro si estaba fuera. El plugin aprende la carpeta de cada instancia la primera vez que entra en misión;
hasta entonces usa la de sus ajustes. Si no funciona, mira `%TEMP%\Camera6DOF_SwitchHelper.log`.

**Destino = ventana activa.** El vigilante (`Camera6DOF-SwitchHelper.cmd`, tiene que estar en marcha) vigila también qué ventana
está en primer plano y, cuando cambia, anota en `%TEMP%\Camera6DOF_focus.txt` si es una instancia de DCS y cuál (por el puerto de
órdenes que tiene abierto o, si aún no lo tiene, por su `-w <carpeta>`). El plugin lo lee cinco veces por segundo: si haces clic
con el ratón en la otra instancia de DCS (o cambias de ventana con Alt+Tab), esa pasa a ser el **destino actual** y los estados y
botones de *Destino actual* muestran ya esa instancia. Al pasar a una ventana que no es DCS (Touch Portal, el navegador…) el destino
no cambia. Con el ajuste *Destino = ventana de DCS activa* en *No*, el destino solo cambia con las acciones del plugin, como antes.
Cada cambio de ventana queda en `%TEMP%\Camera6DOF_SwitchHelper.log` («ventana activa: …») y en el registro del plugin.

## Si algo no funciona

Los logs están en `Saved Games\DCS\Logs\`: **`Camera6DOF_Hook.log`**, **`Camera6DOF_Engine.log`** y
**`Camera6DOF_Commands.log`**. Ahí se ve qué dispositivos y capas ha detectado, qué botones existen, si DCS recoloca la
cámara por su cuenta (`AVISO: DCS movio la camara por su cuenta…`) y qué comandos de zoom se han resuelto.
Activar `debug.overlay = true` muestra además la lectura cruda de cada eje y los avisos en pantalla (apagado, no sale ningún texto).

Si DCS no puede abrir un log porque otro proceso lo tiene en uso (el `dcs.log` muestra «being used by another process»), el mod
guarda las líneas y vuelve a probar una vez por segundo: si el bloqueo dura poco (lo normal, por ejemplo el antivirus revisando el
archivo al cargar la misión), las escribe en su sitio con el aviso «estuvo bloqueado por otro programa unos N s». Si dura más de
15 s, pasa a `Camera6DOF_Hook.alt1.log`, `.alt2.log`… (y lo mismo para los otros logs) y avisa en la primera línea. Un log
bloqueado nunca detiene el mod.

### Grabador (v0.7.0)

Para fallos difíciles de explicar con los logs. El grabador guarda, fotograma a fotograma, lo que el mod lee de DCS (la cámara,
los aviones cercanos) y lo que hace (la cámara que pone, las órdenes del hook, la vista y quién lleva la cámara), y con eso se puede
volver a pasar la escena por el código del mod fuera de DCS para ver exactamente dónde falla.

- **Encenderlo:** Touch Portal → acción *Cámara* → *Grabador* (*Alternar*, *Encender* o *Apagar*), o `debug.record = true` para que
  grabe cada misión desde que empieza (es lo mejor: la grabación tiene todo el estado desde el principio). En pantalla sale
  «Camera6DOF: grabando…» y en los logs «grabador: GRABANDO en Logs\Camera6DOF_Rec_<fecha>_<hora>.c6r».
- **Archivo:** `Logs\Camera6DOF_Rec_<fecha>_<hora>.c6r`, de 5 a 20 MB por minuto según los aviones que haya cerca. Se para solo a los
  `debug.record_minutes` minutos (10 en el paquete) y al terminar la misión. Graba las aeronaves a menos de `debug.record_radius` m
  de la cámara (20 km) y los demás objetos a menos de 3 km. Desde la v0.11.9 se borran solas las más antiguas: al empezar una
  grabación quedan como mucho `debug.record_keep` (10 en el paquete, contando la nueva).
- **Qué hacer con él:** cuando algo falle, para la grabación (o termina la misión) y mándame el `.c6r` con los logs, diciendo más o
  menos en qué momento pasó.
- No graba el zoom (FOV) ni los botones físicos tal cual: solo lo que llega al motor.

**Diario de arranque** (para fallos al lanzar varias instancias seguidas): todas las instancias escriben en un mismo archivo,
`%TEMP%\Camera6DOF_boot_journal.log`. Una línea por suceso (carga del hook y del motor, inicio y fin de misión, fallos al abrir un log con
el motivo y el tamaño y la antigüedad del archivo), con hora, instancia y reloj del proceso. Si algo falla al arrancar, envía ese archivo junto con
los logs de las dos instancias. Se desactiva con `debug = { journal = false }`.

## Desinstalar

Borra `Scripts\Hooks\Camera6DOF-hook.lua`, la carpeta `Scripts\Camera6DOF\`, `Config\Camera6DOF.lua` (y, si quieres,
`Config\Camera6DOF profiles`), y, si la añadiste con una versión anterior a la v0.15.0, quita la línea del mod de `Export.lua`. Para dejar de usar tus ajustes de
`View.lua` / `Server.lua`, borra las copias de `Config\View` (el configurador tiene un botón para ello).

## Licencia y autoría

Camera6DOF ha sido creado por **Deliverator**.

Se permite **redistribuirlo y modificarlo citando la autoría** (Deliverator). **No se permite su uso comercial sin
contacto previo con el autor.** (Equivale en espíritu a una licencia Creative Commons Reconocimiento-NoComercial 4.0,
CC BY-NC 4.0.) El software se ofrece «tal cual», sin garantía alguna.

Camera6DOF no está afiliado a Eagle Dynamics. *DCS World* es una marca de Eagle Dynamics SA.
