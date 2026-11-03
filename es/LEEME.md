# Camera6DOF v0.9.6

**Mueve la cámara libre de DCS World con un SpaceMouse, un mando o un joystick.**

Camera6DOF añade a DCS World la posibilidad de manejar la cámara de vista libre (F11, y también las vistas
externas como F4) con seis ejes analógicos: adelante/atrás, lateral, arriba/abajo, cabeceo, alabeo y giro, más un
séptimo eje opcional de zoom. El movimiento es relativo a la propia cámara y se puede suavizar, con zona muerta y
curva ajustables, para conseguir tomas de cámara fluidas.

Funciona **dentro de DCS**: no necesita ningún programa externo ni instalador. Se instala copiando unos archivos
y se configura con una página HTML incluida (o editando un archivo de texto).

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
- **Configurador HTML** (`Camera6DOF-Configurador.html`): edita todas las opciones con deslizadores, muestra la curva
  de respuesta, guarda **perfiles** como archivos y puede editar también `View.lua` y `Server.lua` de DCS sin tocar la
  instalación del juego.

**Alcance:** cámara libre (F11) y vistas externas (F4, activando la capa `CameraObject`; ver más abajo). En la
cabina (F1) DCS recoloca la cámara en cada fotograma, así que el mod no puede moverla. Probado con DCS World
Stable en Windows.

## Contenido del paquete

```
LEEME.md                          este archivo
Camera6DOF-Configurador.html      configurador (ábrelo con Chrome o Edge)
Saved Games/DCS/Config/
    Camera6DOF.lua                configuración completa del mod, con todas las opciones comentadas
Saved Games/DCS/Scripts/
    Hooks/Camera6DOF-hook.lua     lee el dispositivo y envía las órdenes (entorno GUI); carga los hook_*.lua
    Camera6DOF/hook_input.lua     botones, capa de entrada y lectura de ejes (hook)
    Camera6DOF/hook_zoom.lua      zoom y zoom automático (hook)
    Camera6DOF/hook_viewcmd.lua   botones de vista (F2, Ctrl der.+F2, F11) y cambio de avión (hook)
    Camera6DOF/hook_remote.lua    control remoto: Touch Portal (hook)
    Camera6DOF/hook_instance.lua  cambio de instancia de DCS (hook)
    Camera6DOF/shared.lua         carga de la configuración y utilidades comunes
    Camera6DOF/export.lua         entrada de Export: carga los módulos de abajo y atiende las órdenes del hook
    Camera6DOF/director.lua       decide en cada fotograma quién mueve la cámara (transición, marcador o ejes)
    Camera6DOF/views.lua          en qué vista está la cámara (F11, vista de objeto, F2, cabina, mapa)
    Camera6DOF/transition.lua     transiciones suaves entre vistas
    Camera6DOF/freecam.lua        movimiento con los ejes, seguimiento, nivelado y cámara en mano
    Camera6DOF/vec.lua            cálculo de vectores y giros
    Camera6DOF/link.lua           canal UDP local entre el hook y Export
    Camera6DOF/chase.lua          vista de avión: la cámara libre sigue a un avión
    Camera6DOF/recorder.lua       grabador de sesiones para diagnosticar fallos (solo graba si lo enciendes)
    Camera6DOF/switch_instance.ps1  vigilante que pasa el foco a otra instancia de DCS (solo si configuras el botón)
    Camera6DOF/Camera6DOF-SwitchHelper.cmd  lanzador del vigilante (lo ejecutas tú, una vez)
    Camera6DOF/bookmarks.lua      marcadores de cámara (entorno Export); carga los bm_*.lua
    Camera6DOF/bm_files.lua       archivos de marcadores (formato de DCS)
    Camera6DOF/bm_world.lua       aviones y objetos del mundo
    Camera6DOF/bm_track.lua       seguimiento de objetivo
    Camera6DOF/bm_groups.lua      salto de grupo y datos para Touch Portal
    Camera6DOF/bm_nav.lua         avión siguiente / anterior en F2
    Camera6DOF/remote_test.ps1    prueba del control remoto (órdenes y estado por UDP, sin Touch Portal)
    Camera6DOF/Camera6DOF-RemoteTest.cmd  lanzador de esa prueba
TouchPortal/Camera6DOF.tpp        plugin de Touch Portal (se importa desde Touch Portal; ver «Plugin de Touch Portal»)
TouchPortal/Camera6DOF-Airshow.tpz2  página de Touch Portal lista para usar (7×6, una mitad por instancia)
```

## Instalación

1. **Copia la carpeta `Scripts`** del paquete (la que está dentro de `Saved Games\DCS`) dentro de tu
   `Saved Games\DCS\` (se fusiona con la que ya tengas). Si usas DCS Open Beta, la carpeta es `Saved Games\DCS.openbeta`.
   **Si es la primera vez que instalas el mod**, copia también `Config\Camera6DOF.lua` a tu `Saved Games\DCS\Config\`.
   **Si ya tienes tu propio `Camera6DOF.lua`, no lo sobrescribas**: es tu configuración y sigue valiendo.
2. **Enlaza el script de Export.** Abre (o crea, si no existe) `Saved Games\DCS\Scripts\Export.lua` y añade
   **al final** esta línea, sin quitar lo que ya hubiera:

   ```lua
   local lfs = require('lfs'); dofile(lfs.writedir() .. 'Scripts/Camera6DOF/export.lua')
   ```

3. **Arranca DCS.** La configuración se relee al iniciar cada misión: no hace falta reiniciar DCS para cambiarla.

Desde la v0.3.45 el mod **no lleva valores por defecto en su código**: toda la configuración está en `Config\Camera6DOF.lua`.
Si ese archivo no existe, el mod ya no lo crea: avisa en pantalla y en el log («falta Config\Camera6DOF.lua») y la cámara no se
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
   y solo se avisa en pantalla si la configuración no es válida. El resto queda en los logs.
2. Carga una misión. A los 3 s sale: *«Camera6DOF v0.9.6 listo (entrada OK)»*. Si dice **SIN DATOS**, el mod no ve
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

### Pestaña «Marcadores» (editor de marcadores)

Edita los archivos de marcadores de cámara (los mismos que usan DCS y el mod, en `Config\View\Bookmarks`):

- **Cámara libre (F11)**, un archivo por mapa: nombre, **coordenadas en metros** (X hacia el norte, altitud sobre el mar, Z
  hacia el este), **rumbo** (grados desde el norte, 90 = este), **cabeceo** (negativo = mirando abajo) y **FOV**. El campo
  *Formato DCS (km)* es la misma posición como la escribe DCS (`-camera x y z -cameradir dx dy dz`): puedes pegar ahí una
  posición copiada del juego (botón *Pegar*) o copiarla (*Copiar*).
- **Object local camera**, un archivo por tipo de unidad: lo mismo, respecto al objeto (delante, arriba, derecha).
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
| `active_layers` | `{'CameraFree', 'CameraObject'}` | Capas de entrada en las que se mueve la cámara |
| `external_views`, `external_min_distance` | `true`, 12 | También mueve la cámara en las vistas externas del avión propio (F2, F3…); ver «Otras vistas» |
| `cockpit_release` | `true` | En la cabina (F1) deja los ejes y botones del mod a DCS; ver «Otras vistas» |
| `shift` | sin botón | Botón shift para combinaciones shift + botón y shift + eje; ver «Botón shift» |
| `zoom` | `mode = 'fov'`, 3° a 140° | Zoom (ver más abajo) |
| `boost`, `speed_step`, `level`, `sticky`, `views`, `bookmarks`, `instance` | con botones | Botones (ver más abajo) |
| `track`, `autozoom`, `group_fit`, `shake` | sin botón | Se manejan desde Touch Portal (o asígnales un botón) |
| `debug.overlay` | false | Indicador de depuración en pantalla |
| `apply_mode` | `'export_frame'` | `'direct'` aplica el movimiento en cuanto llega cada orden |
| `send_hz` / `watchdog` | 120 / 1 | Órdenes por segundo y tiempo sin órdenes tras el que la cámara se detiene sola |
| `enabled` | true | Desactiva el mod sin desinstalarlo |

La columna «Por defecto» es el valor del `Camera6DOF.lua` del paquete (y del botón *Valores por defecto* del configurador).
Si `Camera6DOF.lua` falta o tiene un error de sintaxis, el mod lo avisa en pantalla (12 s tras empezar la misión) con el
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
| `active_layers` | ver texto | `{ 'CameraFree', 'CameraObject' }` | — | Capas de entrada de DCS en las que se mueve la cámara (lista vacía = solo `CameraFree`) |
| `external_views` | `true` / `false` | `true` | `true` | Mueve la cámara también en las vistas externas del avión propio (F2, F3…) |
| `external_min_distance` | número de 3 a 500 | 12 | 12 | Metros de la cámara al avión propio a partir de los cuales cuenta como vista externa (por debajo, cabina F1) |
| `cockpit_release` | `true` / `false` | `true` | `false` | En la cabina (F1) el mod suelta sus ejes y botones para que los use DCS (sus botones no actúan allí; Touch Portal sí) |
| `shift` | botón | — | sin botón | Botón shift: mientras se mantiene, los botones y ejes con `shift = true` sustituyen a los normales del mismo control |
| `apply_mode` | `'export_frame'` / `'direct'` | `'export_frame'` | `'export_frame'` | `direct` aplica el movimiento en cuanto llega cada orden; `export_frame`, una vez por fotograma |
| `udp_port` | entero de 1024 a 65535 | 47613 | 47613 | Puerto UDP local de Export (el hook usa +200 y el control remoto +100); cada instancia de DCS necesita el suyo |
| `send_hz` | número de 1 a 120 | 120 | 30 | Órdenes por segundo del hook a Export |
| `watchdog` | número de 0.1 a 5 | 1 | 0.35 | Segundos sin órdenes tras los que la cámara se detiene sola (nunca menos de 2,5 / `send_hz`) |
| `smoothing` | número de 0 a 5 | 0.15 | 0.15 | Suavizado del movimiento en segundos (0 = sin suavizado) |
| `deadzone` | número de 0 a 0.95 | 0.01 | 0.01 | Zona muerta de los ejes |
| `expo` | número de -1 a 1 | 0.1 | 0.2 | Curva de los ejes: 0 lineal; positivo = más fino cerca del centro (1 = cúbica); negativo = más sensible |
| `speed.move` | número de 0 a 100000 | 160 | 20 | Velocidad de traslación con el eje a fondo (m/s) |
| `speed.turn` | número de 0 a 3600 | 50 | 40 | Velocidad de giro con el eje a fondo (°/s) |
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
| `level.in_object` | `true` / `false` | `true` | `false` | También en la vista de objeto (F4 / Ctrl der.+F2) |
| `track.button` | botón | — | sin botón | Botón del seguimiento de objetivo |
| `track.toggle` | `true` / `false` | `true` | `true` | Un pulso activa y otro desactiva |
| `track.radius` | número de 20 a 5000 | 150 | 100 | Metros entre aviones para contar como el mismo grupo |
| `track.smoothing` | número de 0 a 3 | 1 | 0.25 | Segundos de amortiguación del giro hacia el objetivo (0 = de golpe) |
| `track.rate` | número de 5 a 720 | 180 | 180 | Giro máximo (°/s) |
| `track.lead` | número de 0 a 2 | 0.15 | 0 | Anticipación (s): apunta a donde estará el objetivo |
| `track.offset_max` | número de 0 a 90 | 10 | 30 | Desplazamiento manual máximo del encuadre en grados (con `offset_frame = 0`) |
| `track.offset_return` | número de 0 a 10 | 1.5 | 1.5 | Segundos en que vuelve el desplazamiento manual al soltar (0 = se queda) |
| `track.in_object` | `true` / `false` | `false` | `false` | También en la vista de objeto (F4 / Ctrl der.+F2) |
| `track.stabilize` | número de 0 a 2 | 0 | 0.2 | Estabilización de la posición del objetivo (s); con `predict` va mejor en 0 (súbelo si en multijugador el avión llega a saltos) |
| `track.predict` | `true` / `false` | `true` | `true` | Apunta a la posición que tendrá el avión en el fotograma siguiente, que es con el que se dibuja la cámara (quita la vibración adelante / atrás) |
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
| `chase.button` | botón | — | sin botón | Botón de la vista de avión (la cámara libre sigue al avión al que mira o al del seguimiento) |
| `chase.toggle` | `true` / `false` | `true` | `true` | Un pulso activa y otro desactiva |
| `chase.distance` | número de 5 a 5000 | 60 | 60 | Metros del avión a la cámara al empezar |
| `chase.elevation` | número de -80 a 80 | 8 | 8 | Grados por encima del avión al empezar (negativo = por debajo) |
| `chase.azimuth` | número de -180 a 180 | 180 | 180 | Grados alrededor del avión al empezar (180 = detrás, 0 = delante, 90 = a la derecha) |
| `chase.frame` | `'heading'` / `'world'` / `'attitude'` | `'heading'` | `'heading'` | `heading`: gira con el rumbo del avión; `world`: fija respecto al mapa; `attitude`: con el avión entero, también su alabeo |
| `chase.lag` | número de 0 a 10 | 0.6 | 0.6 | Segundos de retraso con que la cámara sigue los giros del avión (0 = rígida) |
| `chase.stabilize` | número de 0 a 1 | 0 | 0 | Suavizado de la posición del avión (0 = rígida con el avión, lo normal con `predict`; 1 = muy suave, con algo más de retraso al acelerar) |
| `chase.predict` | `true` / `false` | `true` | `true` | La cámara va con la posición que tendrá el avión en el fotograma siguiente, que es con el que se dibuja (quita la vibración adelante / atrás) |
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
| `bookmarks.duration` | número de 0 a 30 | 5 | 1 | Segundos de la transición entre marcadores (0 = instantánea) |
| `bookmarks.native_gap` | número de 0.02 a 1 | 0.2 | 0.1 | Pausa entre pulsaciones de los marcadores nativos de la vista de objeto (s) |
| `views.f2` | botón | — | sin botón | Botón de la vista F2 |
| `views.object` | botón | — | sin botón | Botón de la vista de objeto (Ctrl der.+F2) |
| `views.free` | botón | — | sin botón | Botón de la cámara libre (F11) |
| `views.next_aircraft` | botón | `JOY_BTN2` | sin botón | Botón de avión siguiente |
| `views.prev_aircraft` | botón | `JOY_BTN1` | sin botón | Botón de avión anterior |
| `views.aircraft_gap` | número de 0.05 a 3 | 0.1 | 0.4 | Pausa entre pulsaciones de «avión siguiente» de DCS (s) |
| `views.aircraft_max` | entero de 1 a 500 | — | 60 | Pulsaciones máximas de «avión siguiente» para llegar al grupo que toca |
| `views.codes` | ver texto | — | — | Códigos de comando de DCS forzados: `{ f2 = n, object = n, free = n, aircraft_next = n, aircraft_prev = n }` |
| `view_transition.duration` | número de 0 a 5 | 5 | 0.8 | Segundos de la transición suave entre F2, Ctrl der.+F2 y F11 (0 = cambio instantáneo) |
| `view_transition.duration_long` | número de 0 a 10 | 10 | = `view_transition.duration` | Segundos en `max_distance` (los viajes de más de 1 km tardan más, hasta este valor) |
| `view_transition.max_distance` | número de 10 a 100000 | 20000 | 3000 | Metros a partir de los cuales no hay transición |
| `view_transition.look_origin` | `true` / `false` | `true` | `false` | De F2 o Ctrl der.+F2 a F11, viaja y llega mirando al avión de partida (y de F11 a Ctrl der.+F2, mirando al de destino) |
| `view_transition.track_origin` | `true` / `false` | `true` | `false` | Y al llegar a F11 activa el seguimiento de ese grupo |
| `instance.switch` | botón | `JOY_BTN10` | sin botón | Botón que pasa el foco a la siguiente instancia de DCS (con Camera6DOF-SwitchHelper.cmd en marcha) |
| `instance.autostart` | ver texto | — | — | `true` = DCS lanza Camera6DOF-SwitchHelper.cmd al empezar |
| `remote.enabled` | `true` / `false` | — | `true` | Control remoto UDP (Touch Portal); se desactiva solo si su puerto coincide con otro del mod |
| `remote.port` | ver texto | — | — | Puerto del control remoto (por defecto `udp_port` + 100) |
| `remote.notify_port` | entero de 1024 a 65535 | — | 47700 | Puerto al que se manda el estado (plugin de Touch Portal) |
| `remote.state_hz` | número de 0.2 a 20 | — | 2 | Envíos de estado por segundo |
| `debug.overlay` | `true` / `false` | `true` | `false` | Indicador de depuración en pantalla |
| `debug.journal` | `true` / `false` | — | `true` | Diario de arranque en %TEMP%\Camera6DOF_boot_journal.log |
| `debug.max_log_lines` | número de 100 a 100000 | — | 3000 | Líneas máximas de cada log del mod |
| `debug.overlay_period` | número de 0.1 a 10 | — | 0.5 | Segundos entre actualizaciones del indicador |
| `debug.record` | `true` / `false` | `true` | `false` | Grabador: graba cada misión desde que empieza en `Logs\Camera6DOF_Rec_*.c6r` (también se enciende y apaga con Touch Portal o el control remoto `record`) |
| `debug.record_minutes` | número de 1 a 120 | 10 | 10 | Minutos máximos de cada grabación (después se para sola) |
| `debug.record_radius` | número de 1000 a 100000 | 20000 | 20000 | Metros alrededor de la cámara dentro de los que se graban las aeronaves (los demás objetos, a 3 km) |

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
- Funciona en las capas de `active_layers` (F11 y Object local camera).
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
  se muestra en pantalla en cada pulsación y se restablece al empezar cada misión.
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

### Otras vistas (F2, F3, F4…)

- **Vistas externas del avión propio (F2, F3…):** funcionan por defecto (`external_views = true`). Estas vistas no activan ninguna capa de
  entrada propia, así que el mod las detecta por la **distancia entre la cámara y el avión propio**: si es mayor que
  `external_min_distance` (12 m por defecto) se considera vista externa; en cabina (F1) no actúa. Sin avión propio (espectador,
  observador) se mide respecto a la aeronave más cercana a la cámara. Si en la cabina de un avión
  grande se mueve la cámara, sube la distancia; si en F2 muy cerca del avión no responde, bájala. `external_views = false` lo desactiva.
  El cambio queda anotado en `Logs\Camera6DOF_Export.log` («vista externa del avión propio: ACTIVA…»). Si DCS recoloca la cámara F2 en
  cada fotograma y el movimiento no se nota, mira ese log y envíalo.
- **Cabina (F1): `cockpit_release = true` deja los mandos a DCS.** En la cabina el mod no mueve la cámara, pero normalmente sigue
  «robando» los ejes de sus mandos y sus botones. Con `cockpit_release = true` (configurador → *Dispositivos y vistas*; el archivo del
  paquete lo trae activado), medio segundo después de entrar en la cabina el mod quita su capa de entrada y DCS recibe esos ejes y
  botones como si el mod no estuviera; al salir (F2, F11, Ctrl der.+F2…) la vuelve a poner. En el mapa (F10) no se quita: el mapa
  no cuenta como cabina. Mientras estás en F1, los botones del
  mod no hacen nada (Touch Portal sí funciona). En el log: «cabina (F1): capa del mod quitada…» y «capa construida (fuera de cabina)».
- **Mapa (F10):** el mod **no hace nada** en el mapa: ni mueve la cámara, ni cambia el zoom, ni hace transiciones al entrar o
  salir. Como F2, el mapa no activa ninguna capa de entrada; el mod lo reconoce porque su cámara mira casi en vertical hacia
  abajo (más de ~70°) desde más de 1000 m sobre el suelo y a más de 1500 m de cualquier avión. Queda anotado en
  `Logs\Camera6DOF_Export.log` («mapa (F10): SI…», con la altura, el ángulo y la distancia).
- **Vista de objeto (Object local camera, Ctrl der.+F2 / F4):** añade la capa `CameraObject` **dentro** de la tabla que devuelve el archivo:

```lua
return {
  active_layers = { 'CameraFree', 'CameraObject' },
  -- ...resto de opciones...
}
```

(en el configurador: sección «Dispositivos y vistas»). Reinicia la misión y cambia a la vista.

## Marcadores de cámara

Guarda posiciones de cámara y vuelve a ellas con un botón, con transición suave.

- Botones (configurador → *Marcadores*, o `bookmarks.save/next/prev/delete` en `Config\Camera6DOF.lua`): **guardar**
  el marcador actual, **siguiente**, **anterior** y **borrar** el actual. Siguiente/anterior dan la vuelta al llegar al final.
- **Ir a marcador N** (solo con Touch Portal o el control remoto, orden `bm_goto N`): salta directamente al marcador N de la
  cámara libre, sin pasar por los demás. El número es la posición en la lista (la que sale en pantalla, `2/5`, y en el
  configurador). En F11 viaja al marcador con la transición de siguiente/anterior (`bookmarks.duration`). **Desde F2 o Ctrl
  der.+F2** entra en F11 y viaja al marcador con las reglas de las transiciones hacia F11: duración de `view_transition`, mirando
  al avión de partida (`look_origin`), FOV suave hasta el del marcador y, al llegar, seguimiento de ese grupo (`track_origin`).
  **Desde la vista de avión** (persecución u onboard, v0.9.6) es siempre el marcador N de **F11**: apaga la vista de avión y la cámara
  viaja al marcador desde donde está.
  Si esa transición no se puede hacer (desde la cabina, a más de `max_distance`…), salta al marcador como en F11. Desde otras
  vistas entra en F11 y salta directamente. Si el marcador no existe, avisa y no mueve la cámara. Los marcadores de la vista de
  objeto no se pueden elegir por número (allí los saltos los hace DCS y solo sabe ir al siguiente).
- `bookmarks.duration`: segundos de la transición en la cámara libre (0 = salto instantáneo; 5 en el archivo del paquete). Mover un eje la cancela.
- **Viaje (v0.9.0, modelo de movimiento nuevo):** el viaje a un marcador y el salto de grupo **salen con la velocidad que llevaba la
  cámara** (si la estabas moviendo con los ejes, o estaba a mitad de otro viaje, no hay parón ni tirón) y llegan sin velocidad, justo al
  terminar `bookmarks.duration`. Pedir otro marcador a mitad de viaje empieza un viaje nuevo desde donde va la cámara, con su velocidad.
- Se guarda también el **FOV**. Funcionan en la vista libre (F11) y en la *Object local camera* (RCtrl+F2); los botones
  funcionan en ambas aunque `active_layers` no incluya `CameraObject` (para *mover* en esa vista sí debe incluirla).
- Archivos (nativos de DCS, en `Saved Games\DCS\Config\View\Bookmarks\`):
  - Vista libre: un archivo **por mapa**, `terrains\CameraBookmarks<mapa>.lua`, el **mismo archivo y formato nativo de DCS**
    (`edge_pos = "-camera x y z -cameradir dx dy dz"` con la posición en **kilómetros**, `name`, `fov`). No guarda el alabeo: al ir a
    un marcador la cámara queda nivelada. Los marcadores del formato propio de versiones anteriores (`terrains\Camera6DOF_<mapa>.lua`,
    en metros) se pasan solos al archivo nativo la primera vez que se usan, y el archivo antiguo se renombra a `.migrado`.
  - Los marcadores son **por mapa**, no por misión: un marcador guardado en otra misión del mismo mapa puede estar muy lejos.
  - Object local camera: un archivo **por tipo de unidad**, `CameraObject\<unidad>.lua`, en el formato nativo
    (`edge_pos`, `name`, `fov`), idéntico al de los marcadores propios de DCS: **sin alabeo**; al volver, la cámara queda
    sin inclinar respecto al objeto.
  - **En Object local camera el salto lo hace siempre DCS**, con su comando nativo «Next camera bookmark» (Ctrl der. + F4),
    su propia transición (`CameraBookmarkAnimationTime` de View.lua) y sus propios archivos. «Siguiente» pulsa ese comando
    una vez; como DCS solo sabe ir hacia delante, «anterior» lo pulsa N−1 veces seguidas (`bookmarks.native_gap`: pausa
    entre pulsaciones, 0.2 s en el archivo del paquete). Si pulsas varias veces seguidas, las pulsaciones pendientes se suman (nunca se pierden) y un ciclo completo de N equivale a no pulsar nada. Guardar y borrar los hace el mod sobre el archivo; «borrar» solo actúa si hay un marcador
    a menos de 1 m de la cámara (el más cercano); si no, avisa y no borra nada. `bookmarks.duration` solo afecta a la cámara libre. `native_next` ya no existe (se ignora).
- Las órdenes de marcador se ejecutan dentro del fotograma de Export (misma sincronización que las transiciones), para
  que la posición guardada y la de vuelta coincidan aunque el objeto se mueva deprisa.
- El configurador tiene una pestaña **Marcadores** para editarlos (ver «Editor de marcadores», arriba). Los archivos se escriben
  con una copia `.c6d_backup` la primera vez.
- **Nivelado con el horizonte:** mientras un marcador mueve la cámara el nivelado se suspende y se retoma suavemente al llegar.
- En *Object local camera* el mod vigila qué objeto sigue la cámara (si DCS cambia de objeto, lo detecta) y anota en el log
  `bookmarks: guardado en …` con el objeto, la distancia y la posición local de cada marcador guardado. Para vigilarlo usa
  `LoGetObjectById` (mucho más barato que pedir todos los objetos del mundo) cuando comprueba que devuelve los mismos datos;
  si no, vuelve a la lista completa. El log dice cuál usa: `LoGetObjectById VALIDO …` o `NO valido …`, con los campos y el coste.
- El texto en pantalla («Marcador 2/5: …») solo sale en un jugador; en multijugador queda en `Camera6DOF_Export.log`
  (líneas `bookmarks:`). Si la orientación del objeto no cuadra, el log muestra `AVISO marcadores`.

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
  - **En F2 y en la vista de objeto (Ctrl der.+F2)** el objetivo es **el grupo entero del avión que se está viendo** (todos los que
    vuelan con él), salvo que haya un objetivo fijado con el seguimiento fijo.
  - Un avión entra en el grupo a `radius` m de otro y solo sale al pasar de 1,3 × `radius`; además el cambio tiene que durar 1 s. Así el
    grupo no parpadea (1 → 2 → 1 aviones) cuando alguien vuela justo en el borde.
- `radius`: distancia máxima entre aviones para contar como el mismo grupo (**150 m** en el archivo del paquete, configurable de 20 a 5000 m).
- `smoothing`: segundos de amortiguación del giro hacia el objetivo (0 = de golpe). `rate`: giro máximo en grados por segundo.
- **Al encender el seguimiento o al cambiar de objetivo (v0.9.2)**, si la cámara tiene que girar más de 3°, el giro hasta el objetivo
  es un viaje con el modelo de movimiento: sale con el giro que llevaba la cámara (sin arranque brusco) y llega en unas 3 veces
  `smoothing` (más si `rate` no da para girar tanto). Después sigue como siempre.
- `predict` (**true**, v0.8.2): **apunta al fotograma siguiente**. La cámara que pone el mod en un fotograma se dibuja en el
  siguiente, con los aviones ya un paso más allá, y ese paso no es igual en todos los fotogramas (el tiempo de simulación va en
  milisegundos enteros: a 90 fps, 11 ms en ocho fotogramas y 12 en el noveno). Apuntando a la posición de su fotograma, el avión
  vibraba adelante y atrás en la imagen; con `predict` se apunta a la que tendrá en el siguiente.
- `stabilize` (**0** en el archivo del paquete desde v0.8.2): estabilización de la posición del objetivo (segundos). Con `predict`,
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
- **Vista de objeto (F4 / Object local camera):** con `in_object = false`, al entrar en ella el **nivelado o el seguimiento se desactivan** y no actúan allí (si estaban activos con toggle, se apagan). En el archivo del paquete el seguimiento se desactiva y el nivelado sigue funcionando (`level.in_object = true`). Con `level.in_object = true` y/o `track.in_object = true` (configurador: «También en la vista de objeto (F4)») siguen funcionando en esa vista.
- **Con «Nivelar con el horizonte»:** el alabeo se sigue nivelando; el cabeceo a 0 (`level.pitch`) se **suspende** mientras hay
  seguimiento (si no, pelearía con el apuntado) y se retoma al desactivarlo.
- **Con marcadores en la cámara libre (F11):** si el seguimiento está activo, la transición suave hacia el marcador mueve la cámara a la posición
  guardada pero **ignora la orientación guardada**: durante todo el trayecto sigue apuntando al objetivo (con una mezcla inicial de 0,5 s si
  el seguimiento acababa de activarse). Sin seguimiento, la transición es la de siempre (posición y orientación guardadas). En Object local camera
  el salto lo hace DCS y no se ve afectado.
- Solo cuenta aviones y helicópteros. El grupo se recalcula cada 0,5 s. Traza: líneas `seguimiento:` en `Logs\Camera6DOF_Export.log`
  (`[elegido]` = grupo elegido con «avión siguiente», `[fijo]` = seguimiento fijo).

### Seguimiento fijo

`sticky = { button = { src = 'JOY_BTN3', device = 'gamepad' }, toggle = true }` (configurador → *Botones* → «Seguimiento fijo»).
Mientras está activo, el seguimiento **se queda con el avión o grupo actual** aunque otro quede más cerca, también al cambiar de vista
(F11, F2, vista de objeto). Si lo activas y luego eliges otro grupo con «avión siguiente/anterior» en F11, se queda con ese.
Sin seguimiento fijo, el grupo elegido con «avión siguiente/anterior» dura `track.hop_hold` segundos (**10** por defecto; 0 = hasta
apagar el seguimiento) y después vuelve la elección automática. Al apagar el seguimiento fijo vuelve la elección automática.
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
Mientras se cambia de avión o de grupo (avión siguiente / anterior, transición a un marcador) se corta de golpe y vuelve de
golpe al terminar, para que el vaivén no se mezcle con el salto.
`amplitude` = grados de balanceo (0.1 en el archivo del paquete), `position` = metros de vaivén (0), `frequency` = ritmo en Hz (0.15),
`ramp` = segundos de entrada y salida (2).

## Vista de avión (v0.8.0)

Una vista de persecución propia del mod, **dentro de la cámara libre (F11)**: la cámara sigue a un avión leyendo su posición, sin
usar F2 ni Ctrl der.+F2 (así no tiene sus límites: transiciones a cualquier distancia, cambio directo de avión, sin pasar por
los demás).

- **Encenderla:** Touch Portal → *Cámara* → *Vista de avión* (o un botón en `chase.button`), estando en F11. Sigue al avión del
  seguimiento si está activo; si no, al avión al que mira la cámara (hasta 20 km). La cámara viaja suave hasta detrás y por encima
  de él (`chase.distance`, `chase.elevation`, `chase.azimuth`) con la duración de las transiciones entre vistas, y lo mira siempre.
- **Mandos:** giro y cabeceo **orbitan** alrededor del avión (`chase.orbit_rate`); adelante / atrás **acercan y alejan**
  (`chase.zoom_rate`, entre `chase.min_distance` y `chase.max_distance`). El zoom (FOV) funciona como siempre.
- **Avión siguiente / anterior** (botones, Touch Portal) pasan al **líder del grupo siguiente / anterior** en el orden natural de los
  nombres (`#1`, `#2`… `#10`), con viaje suave. Touch Portal → *Vista* → *Líder del grupo (vista de avión)* pasa al líder del grupo
  que se sigue (la unidad de nombre más bajo: `Grupo-1`).
- **Viaje (v0.9.1):** al encenderla y al cambiar de avión, la cámara sale con la velocidad que llevaba (sin frenazo) y se acerca al
  avión mientras vuela, en el tiempo de `view_transition` (según la distancia); gira para mirarlo en la primera cuarta parte del viaje.
- `chase.frame`: `heading` (la cámara gira con el rumbo del avión, sin inclinarse con él), `world` (fija respecto al mapa) o
  `attitude` (con el avión entero, también su alabeo). `chase.lag`: segundos con que sigue los giros del avión (0 = rígida).
  `chase.predict` (**true**, v0.8.2): la cámara va con la posición que tendrá el avión en el fotograma siguiente, que es con el que
  se dibuja; así va rígida con el avión y no vibra adelante y atrás. `chase.stabilize` (0 a 1, **0** desde v0.8.2): el suavizado
  de la v0.8.1, que cambiaba la vibración por un diente de sierra; déjalo en 0 salvo para probar.
- **Botones de vista (v0.9.0):** los botones «vista F2» y «Ctrl der.+F2» del mod (y los de Touch Portal → *Vista* → F2 / Objeto)
  encienden esta vista; si no estás en F11, entran antes en F11 y la vista empieza en el avión que se mira. El botón F11 la apaga
  (la cámara se queda donde está).
- **Fuera de F11** (si entras en la F2 de DCS con el teclado, o desde la cabina), «avión siguiente / anterior» pasan a F11 con la vista
  de avión sobre el **líder del grupo siguiente / anterior**, con viaje suave y sin pasar por los aviones de en medio (en la v0.8.1 era
  la opción `chase.from_f2`; desde la v0.9.0 es siempre así).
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
    y «borrar» la que tienes delante. La cámara va en los ejes del avión, con su alabeo y su cabeceo, con la posición y el giro previstos
    para el fotograma siguiente (no se queda atrás aunque el avión alabee deprisa). **Los ejes la mueven respecto al avión**: adelante /
    derecha / arriba en los ejes de la propia cámara (`chase.onboard_speed` m/s a fondo) y giro, cabeceo y alabeo
    (`chase.onboard_turn` grados/s); guarda la cámara para quedártela. Si el tipo no tiene cámaras, empieza detrás y encima.
    Al pasar a otro avión sigue en onboard, en la última cámara usada en ese avión. El formato de DCS no guarda el alabeo de la cámara.
  - El botón F2 estando en onboard vuelve a la persecución, y el de Ctrl der.+F2 estando en persecución pasa a onboard; el de F11 apaga
    la vista de avión.
- Desde la v0.9.0 el mod **ya no usa la F2 ni la vista de objeto (Ctrl der.+F2) de DCS**: esta vista las sustituye. Las teclas de DCS
  siguen funcionando como siempre si las pulsas tú.

## Vistas y cambio de avión

**Desde la v0.9.0 el mod ya no usa la F2 ni la vista de objeto (Ctrl der.+F2) de DCS**: sus botones encienden la **vista de avión**
dentro de F11 (ver «Vista de avión») y el botón F11 la apaga. Lo que sigue sobre F2 y la vista de objeto vale para cuando entras en
ellas con las teclas de DCS (transiciones, ir a marcador desde F2).

Botones (configurador → *Botones* → «Vistas y cambio de avión», o `views` en `Config\Camera6DOF.lua`):

- `views.f2`, `views.object`: encienden la vista de avión (si no estás en F11, entran antes). `views.free`: entra en la **cámara
  libre** (F11); si ya estás en ella con la vista de avión, la apaga.
- **F11 del mod = «F11 Jump to free camera»** (`iCommandViewFreeJump`): entra en la cámara libre desde la vista actual, como la
  tecla F11. «F11 Airport free camera» (la F11 del perfil por defecto de DCS) lleva la cámara a un aeropuerto, pierde el objeto
  de F2 y después Ctrl der.+F2 no entra. `views.codes.free` lo cambia.
- **Ctrl der.+F2 va siempre al último objeto elegido en F2** (también desde F11).
- **De vuelta de Ctrl der.+F2 o de F2 a F11** la cámara viaja suave hasta la posición de F11 que tenías antes de salir de F11
  (DCS la dejaría donde estaba la otra vista). No vuelve si DCS lleva la cámara libre a otro sitio al entrar en F11, ni al
  volver desde la cabina.
- `views.next_aircraft` / `views.prev_aircraft`: con la **vista de avión**, el líder del grupo siguiente / anterior; **fuera de F11**
  pasan a F11 con la vista de avión sobre el líder del grupo siguiente / anterior (v0.9.0). Lo que sigue en este punto (pulsar el comando
  de DCS hasta llegar) es como funcionaba hasta la v0.8.3, y ya no lo usan los botones: en las vistas F2, Ctrl der.+F2 y Ctrl izq.+F3. Se
  basa en el nombre del **grupo** con patrón `Prefijo-N` (`VTS-1`, `VTS-2`, `Piloto-5`…): se sigue el orden **numérico de N dentro
  del mismo prefijo** (VTS-1 → VTS-2 → VTS-3 → VTS-10 → vuelta a VTS-1), no el orden de DCS. El mod pulsa el comando nativo de DCS
  «avión siguiente» hasta que la cámara sigue al grupo que toca (pausa `views.aircraft_gap`, 0,1 s en el archivo del paquete, mínimo 0,05; tope `views.aircraft_max`, 60 pulsaciones).
  Si el grupo actual no sigue el patrón (`#1 - No1`, `Solo`…), se usa el **orden natural de los nombres de todos los grupos de
  aeronaves** (`#1`, `#2`, … `#10`, con los números comparados como números) y da la vuelta al llegar al final (v0.7.3; antes era una
  pulsación en el orden de DCS y «anterior» no hacía nada). Si no hay otro grupo con el mismo prefijo, avisa.
- El avión de la vista es **el que mira la cámara** (el más cercano a la línea de vista a menos de 400 m), no el más cercano: con
  aviones de grupos distintos en formación, el más cercano a la cámara puede ser otro. Mientras busca el avión, se ven pasar los que
  DCS pone entre medias.
- Si DCS no tiene un comando propio de «avión siguiente» (lo habitual), el mod **repite F2**, que en DCS pasa al siguiente
  avión; «anterior» da la vuelta completa hasta llegar al grupo que toca.
- **En la vista de objeto (Ctrl der.+F2)** volver a pulsar Ctrl der.+F2 recorre los marcadores del avión actual, no cambia de
  avión. Por eso el mod pasa un momento a F2, navega hasta el avión que toca y vuelve a la vista de objeto en ese avión.
- **En la cámara libre (F11)** estos mismos botones **saltan al grupo de aviones/helicópteros siguiente o anterior** (grupos de aviones a menos de
  `track.radius` m unos de otros) **según su posición en pantalla**: *siguiente* va al grupo más cercano **a la derecha** del actual y
  *anterior* al más cercano **a la izquierda** (ángulo horizontal visto desde la cámara). Si no queda ninguno hacia ese lado, da la vuelta:
  del de más a la derecha se pasa al de más a la izquierda, y al revés. El aviso «Grupo i/n» los numera de izquierda a derecha.
  La cámara **no cambia de posición**: solo gira hacia el nuevo grupo durante `bookmarks.duration` segundos (siguiéndolo mientras gira),
  con el horizonte siempre nivelado. Ese grupo pasa a ser el **objetivo del
  seguimiento** durante `track.hop_hold` segundos (10 por defecto) o, con el **seguimiento fijo** activo, hasta que lo apagues. Nunca va a
  unidades terrestres.
- Los códigos de los comandos de DCS se buscan solos (por la tecla en los perfiles de DCS y por nombre en `iCommandView*`) y quedan en
  `Logs\Camera6DOF_Commands.log`. Si algo no se encuentra, el log lista los comandos disponibles: puedes forzar el número con
  `views.codes = { f2 = n, object = n, free = n, aircraft_next = n, aircraft_prev = n }`.
- El avión actual se toma como el objeto más cercano a la cámara; en multijugador solo se ven los grupos que DCS comunica al cliente.
- Traza del cambio de avión: líneas `navegacion:` en `Logs\Camera6DOF_Export.log`.

### Transición suave entre vistas

Al cambiar entre **F2, Ctrl der.+F2 y F11** (con la tecla de DCS o con los botones del mod), DCS corta de golpe. Con
`view_transition = { duration = 5, duration_long = 10, max_distance = 20000, look_origin = true, track_origin = true }` la cámara **viaja suavemente** de la vista anterior a la nueva durante
`duration` segundos (configurador → *Botones* → «Vistas y cambio de avión»). Las vistas pegadas a un avión (F2, vista de objeto) se
miden respecto a ese avión, para que el viaje no se quede atrás aunque vuele a 800 km/h; al terminar la cámara queda exactamente
donde la puso DCS. Mientras dura no se toca nada más (ejes, seguimiento, nivelado, cámara en mano).

- Viajes largos: hasta 1 km dura `duration`; a partir de ahí la duración crece poco a poco hasta `duration_long` segundos a
  `max_distance` metros (en el archivo del paquete: 5 s hasta 1 km, que crecen hasta 10 s a 20 km). Si subes `duration`, deja `duration_long` igual o
  mayor (si es menor, todas las transiciones duran `duration`).
- **`look_origin = true`: de F2 o Ctrl der.+F2 a F11, mirando al avión de partida.** La cámara viaja a la posición de F11 mirando
  al avión que estabas viendo (al centro de su grupo, si el grupo tiene varios aviones), como si la recolocaras sin perderlo de
  vista, y llega mirándolo: no recupera la orientación de F11 de antes. `false` = giro directo a la orientación de F11. En el log:
  «(mirando al grupo …)». No se aplica al salir de la cabina. **De F11 a Ctrl der.+F2** es lo mismo al revés: la cámara gira
  hacia el avión de destino en el primer cuarto del viaje, lo sigue mirando y en el último 20 % gira al encuadre de la vista de
  objeto («(mirando al objeto de destino)» en el log).
- **El FOV también va suave.** DCS pone el FOV de la vista nueva de golpe; durante la transición el mod lo lleva del FOV de la
  vista anterior al de la nueva en el mismo tiempo. Al volver a tu F11 de antes, vuelve también al FOV que tenías en ella. En el
  log del hook: «transicion de vista: FOV 20.0 -> 78.0 grados…». Mover el eje de zoom durante la transición la corta.
- **`track_origin = true`: y al llegar, seguimiento de ese grupo.** Al terminar el viaje se activa el seguimiento de objetivo
  con el grupo de partida, como si pulsaras el botón de seguimiento (se apaga con el mismo botón). Ese grupo se mantiene
  `track.hop_hold` segundos y después vuelve la elección automática, salvo con seguimiento fijo. En los logs: «al llegar se activa
  el seguimiento…» (Export) y «seguimiento ACTIVADO (grupo de partida)» (Hook).
- **F2 de otro avión (v0.6.6).** Si estás en F2 y pulsas el botón de F2 del mod (o el de Touch Portal), DCS pasa al F2 del avión
  siguiente y la cámara viaja suave hasta él, mirándolo (en el log: «transicion de vista: none -> none, … (F2 de otro avion)»).
  Como cualquier transición hacia F2, solo si el otro avión está a 200 m como mucho (ver abajo); si no, DCS corta como siempre.
  Con la tecla F2 del teclado no hay transición: el mod solo sabe que es un cambio de avión cuando lo pide él.
- **F2 otra vez a mitad de una transición (v0.6.7).** Si pulsas F2 (botón del mod o Touch Portal) mientras la cámara viaja hacia
  F2, DCS pasa al avión siguiente y la transición se deja: la F2 se queda con el avión nuevo (antes acababa el viaje hacia el
  anterior y la F2 nueva quedaba lejos de su avión).
- **Sin fotogramas de la vista nueva (v0.6.6).** Cuando la vista la pide el mod (botón o Touch Portal), la cámara vuelve a la pose
  anterior en el mismo fotograma en que DCS cambia de vista, sin esperar a que el hook vea la capa nueva. Puede quedar un único
  fotograma, el que DCS ya ha dibujado cuando Export se entera del cambio.
- Sin transición: si las dos vistas están a más de `max_distance` metros, al ir a la cabina, y en los saltos que no son un cambio
  de vista (cambiar de avión dentro de F2 con el teclado, marcadores nativos de DCS).
- **Hacia F2 solo desde cerca (200 m como mucho).** En DCS 2.9.31 la F2 se queda con la posición que le da el mod como su
  distancia al avión, y la sigue con retraso: un viaje largo hacia F2 la dejaría lejos del avión. Desde más lejos, DCS corta como
  siempre y el mod vuelve a fijar la F2 de DCS medio segundo. Desde F2 hacia F11 o la vista de objeto sí hay transición a cualquier
  distancia (hasta `max_distance`).
- `duration = 0` lo desactiva. Traza: líneas `transicion de vista:` en `Logs\Camera6DOF_Export.log`.
- El mod detecta el cambio de vista un instante después de que DCS mueva la cámara: si un salto de cámara no va acompañado de
  un cambio de vista en 0,25 s, se deja la vista nueva tal cual.
- Si DCS no acepta la cámara del mod en una vista (la vuelve a poner en cada fotograma; pasa en algunas vistas desde DCS 2.9.31),
  la transición se cancela a los 0,2 s y la cámara vuelve a la pose que eligió DCS, sin temblar. Queda en el log («DCS no acepta la
  camara del mod…»).
- Si DCS acepta la posición pero orienta él la cámara (F2 que siempre mira al avión), la transición mueve solo la posición y DCS
  la apunta al avión durante el viaje («DCS orienta la camara en esta vista…» en el log).
- En F2, si DCS mueve la cámara a saltos por su cuenta (un cambio de objeto),
  el mod no la toca hasta medio segundo después del último salto («DCS mueve la camara por su cuenta; el mod espera…» en el log).

## Limitaciones conocidas

- **Entrada compartida:** el mod añade una capa de entrada propia que toma los ejes de los dispositivos configurados.
  Si usabas esos ejes (o los botones asignados) para otra cosa en el avión, pueden dejar de responder mientras el mod esté instalado.
- **Cabina (F1):** no se puede mover; DCS recoloca la cámara en cada fotograma.
- **Pausa:** el mod está pensado para la simulación en marcha; con el juego en pausa no se garantiza el movimiento
  (si lo necesitas, prueba `apply_mode = 'direct'`).
- **Multijugador:** ver la sección siguiente (en pruebas: depende de lo que permita el servidor).

## Multijugador

El hook (que lee los mandos) y el script de Export (que mueve la cámara) se hablan siempre por **UDP local** (`127.0.0.1`,
sin salir de tu PC), en un jugador y en multijugador por igual. Desde la v0.4.0 es el único camino: ya no se usa
`net.dostring_in` (que en multijugador no llega) ni los archivos de `Logs\` que hacían de puente.

- Export escucha en `udp_port` (47613 por defecto) y el hook en `udp_port` + 200 (47813). El control remoto de Touch Portal
  usa `udp_port` + 100 (47713).
- Export solo ejecuta una lista cerrada de órdenes propias del mod, y solo si llevan la clave de **esta** instancia de DCS.
  No ejecuta las órdenes como código Lua: las analiza (solo números y textos simples), llama directamente a la función y acota
  los valores. Un proceso ajeno que escriba en el puerto no puede ejecutar nada más.
- Lo que Export publica para el hook (vista externa, avisos de marcadores, objetivo del seguimiento, aeronave en vista, zoom
  automático) va por el mismo canal.
- Cómo comprobarlo en `Logs\`: `Camera6DOF_Export.log` dice `canal: escuchando al hook en 127.0.0.1:47613 …` y
  `Camera6DOF_Hook.log`, `canal: Export conectado (v…)`. Si Export no dice nada en los 10 primeros segundos de una misión, el
  hook lo anota (`AVISO canal: Export no responde …`) y lo muestra en pantalla (un silencio después, con DCS en pausa o en el
  briefing, es normal y no se avisa): suele ser que falta la línea de Camera6DOF en
  `Scripts\Export.lua` o que otra instancia de DCS usa el mismo `udp_port`.
- Si la cámara aun así no se mueve en un servidor, el servidor bloquearía `LoSetCameraPosition`; envía los logs.

### Varias instancias de DCS a la vez

Cada instancia usa su propia carpeta de Saved Games (`DCS`, `DCS.openbeta`, `DCS.instance2`…) y por tanto su propio
`Config\Camera6DOF.lua`. **Pon un `udp_port` distinto en cada uno** (por defecto `47613`; rango 1024–65535), por ejemplo
`udp_port = 47613` en una y `udp_port = 47614` en otra (el configurador lo tiene en *Avanzado y depuración*). Cada instancia
usa tres puertos: `udp_port`, `udp_port` + 100 y `udp_port` + 200 (47613/47713/47813 y 47614/47714/47814). Si dos instancias
comparten puerto, la segunda no puede abrirlo, lo anota en `Camera6DOF_Export.log` y el hook avisa; los mensajes de una
instancia nunca los ejecuta la otra.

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
botón sin el vigilante en marcha, el mod lo avisa en pantalla y en el log. Con `instance = { autostart = true, ... }` puede ser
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
donde se publica el estado; `state_hz`, cuántas veces por segundo se publica aunque no cambie nada.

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
                  instance_switch speed_reset record chase chase_leader ping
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
| Cámara | Seguimiento, Seguimiento fijo, Nivelado, Zoom automático, Encuadre de grupo, Cámara en mano, Boost de traslación, Boost de giro, Grabador, Vista de avión × Alternar / Encender / Apagar | activo solo mientras se pulsa (útil para el boost) |
| Velocidad base | Traslación + / −, Giro + / −, Restablecer | se repite mientras se pulsa |
| Vista | F2, Objeto (Ctrl der.+F2), Cámara libre (F11), Avión siguiente, Avión anterior, Líder del grupo (vista de avión) | — |
| Marcadores | Guardar, Siguiente, Anterior, Borrar | — |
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
  de grupo (siguiente = a la derecha en pantalla); en **F2** y **Ctrl der.+F2**, el avión que mira la cámara y los grupos
  siguiente / anterior (`Prefijo-N` o, si no siguen ese patrón, el orden natural de los nombres). Se actualizan dos veces por segundo.
  También el **marcador siguiente / anterior** (posición `2/5` y nombre) al que irían «marcador siguiente / anterior», en F11
  y en la vista de objeto. En la vista de objeto el salto lo hace DCS, así que el marcador actual es aquel en el que está la
  cámara (a menos de 2 m) o, si la has movido, el último en el que estuvo.
  **Los nombres son siempre los del editor de misiones** (nombre de grupo y de unidad); el tipo de aeronave solo aparece en
  los campos de *tipo*;
- **refrescar texto** (eventos *«cuando cambian los datos de la aeronave en vista…»* y *«…del objetivo del seguimiento»*,
  con *Instancia n: A* y *: B*): saltan cada vez que cambian esos datos. Pon en el botón los dos eventos (A y B) y, debajo de
  cada uno, *Cambiar aspecto del botón* → *texto* con los valores; así el texto se actualiza solo;
- **colores** (subgrupo *… - colores*): uno por cada interruptor y otro para el estado. Valen el color *activo* o
  *inactivo* (y, el del estado, también *sin respuesta* o *desconectado*), que se eligen en los ajustes del plugin
  (`#RRGGBB`; por defecto verde `#2E9E44`, gris `#3A3A3A`, ámbar `#C98A00` y rojo `#A62E2E`).

Además, el estado *instancia de destino* y el estado *ventana de DCS activa* (*Instancia 1*, *Instancia 2*, *Otra ventana*).

**Eventos.** Hay un evento por dato (*estado*, *vista*, *vista F11 activa*, *vista de objeto activa*, *vista externa
activa*, *seguimiento*, *seguimiento fijo*, *nivelado*, *boost de traslación*, *boost de giro*, *zoom automático*, *encuadre de grupo*, *cámara en mano*) y la
instancia se elige en el mismo desplegable que el valor: *«Camera6DOF: cuando seguimiento pasa a Instancia 1: On»*. Para
un botón que se ponga verde o gris: en *On Event*, ese evento con *Instancia n: On* y debajo *Cambiar aspecto del botón* →
color de fondo verde; y otro igual con *Instancia n: Off* y gris. Para los botones de vista usa *vista F11 activa* (y las
otras dos): se apagan solos al cambiar a cualquier otra vista. Al cambiar de página, el plugin repite los valores para que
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

`TouchPortal\Camera6DOF-Airshow.tpz2` es una página de 7 columnas × 6 filas (horizontal) para el plugin v12. Se importa en
Touch Portal con *Importar página* (menú de páginas). Columnas 1–3: instancia 2; columna 4: aeronave en vista del destino
actual y guardar / borrar marcador del destino actual; columnas 5–7: instancia 1.

| Fila | Instancia 2 (columnas 1–3) | Centro | Instancia 1 (columnas 5–7) |
|---|---|---|---|
| 1 | botón de instancia (*IZQUIERDA*) | *EN VISTA* | botón de instancia (*CENTRO*) |
| 2 | seguimiento · seguimiento fijo · encuadre de grupo | — | igual |
| 3 | zoom automático · nivelado · cámara en mano | — | igual |
| 4 | avión anterior / siguiente · boost de traslación | guardar marcador | boost de traslación · avión anterior / siguiente |
| 5 | marcador anterior / siguiente · boost de giro | borrar marcador | boost de giro · marcador anterior / siguiente |
| 6 | F2 · *onboard* (Ctrl der.+F2) · F11 | — | igual |

El botón de instancia pasa el foco a esa ventana de DCS y la hace destino: verde = destino, gris = no; ámbar / rojo / gris
oscuro si está sin respuesta, desconectada o sin misión. Con *Destino = ventana de DCS activa* (plugin v12) se pone verde
también al hacer clic con el ratón en esa ventana de DCS. Los interruptores se ponen verdes cuando están activos.

**Al actualizar desde una versión anterior** vuelve a importar `Camera6DOF.tpp` (plugin v12): trae las opciones nuevas de la acción
*Cámara* (*Seguimiento fijo*, *Encuadre de grupo*), sus estados y eventos, y el ajuste *Destino = ventana de DCS activa*. Los botones que ya tenías guardan la lista de opciones de la versión con la que se crearon: para
ver la opción nueva en la acción *Cámara*, arrastra la acción otra vez desde la lista.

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

Los logs están en `Saved Games\DCS\Logs\`: **`Camera6DOF_Hook.log`**, **`Camera6DOF_Export.log`** y
**`Camera6DOF_Commands.log`**. Ahí se ve qué dispositivos y capas ha detectado, qué botones existen, si DCS recoloca la
cámara por su cuenta (`AVISO: DCS movio la camara por su cuenta…`) y qué comandos de zoom se han resuelto.
Activar `debug.overlay = true` muestra además la lectura cruda de cada eje en pantalla.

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
  de la cámara (20 km) y los demás objetos a menos de 3 km.
- **Qué hacer con él:** cuando algo falle, para la grabación (o termina la misión) y mándame el `.c6r` con los logs, diciendo más o
  menos en qué momento pasó.
- No graba el zoom (FOV) ni los botones físicos tal cual: solo lo que llega a Export.

**Diario de arranque** (para fallos al lanzar varias instancias seguidas): todas las instancias escriben en un mismo archivo,
`%TEMP%\Camera6DOF_boot_journal.log`. Una línea por suceso (carga del hook y de Export, inicio y fin de misión, fallos al abrir un log con
el motivo y el tamaño y la antigüedad del archivo), con hora, instancia y reloj del proceso. Si algo falla al arrancar, envía ese archivo junto con
los logs de las dos instancias. Se desactiva con `debug = { journal = false }`.

## Desinstalar

Borra `Scripts\Hooks\Camera6DOF-hook.lua`, la carpeta `Scripts\Camera6DOF\`, `Config\Camera6DOF.lua` (y, si quieres,
`Config\Camera6DOF profiles`), y quita la línea que añadiste a `Export.lua`. Para dejar de usar tus ajustes de
`View.lua` / `Server.lua`, borra las copias de `Config\View` (el configurador tiene un botón para ello).

## Licencia y autoría

Camera6DOF ha sido creado por **Deliverator**.

Se permite **redistribuirlo y modificarlo citando la autoría** (Deliverator). **No se permite su uso comercial sin
contacto previo con el autor.** (Equivale en espíritu a una licencia Creative Commons Reconocimiento-NoComercial 4.0,
CC BY-NC 4.0.) El software se ofrece «tal cual», sin garantía alguna.

Camera6DOF no está afiliado a Eagle Dynamics. *DCS World* es una marca de Eagle Dynamics SA.
