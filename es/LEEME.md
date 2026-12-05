# Camera6DOF v0.46.1

**Mueve la cámara de DCS World con un SpaceMouse, un mando o un joystick: cámara de airshow.**

Camera6DOF maneja la cámara libre (F11) de DCS World con seis ejes analógicos (adelante / atrás, lateral, arriba / abajo, giro,
cabeceo y alabeo) y un séptimo de zoom, con movimiento suave, zona muerta y curva ajustables. Encima de eso trae lo necesario para
realizar un airshow en directo: marcadores con viaje suave, seguimiento del avión, vista de avión (persecución, cámaras onboard y
órbita libre), modo cabina, recorridos de cámara y control desde Touch Portal.

Funciona **dentro de DCS** (en el hook, el entorno de la interfaz): no necesita programas externos y no toca `Scripts\Export.lua`. La
cámara se pone justo antes de que DCS dibuje, con los aviones de ese mismo fotograma, así que va rígida con ellos también en
multijugador. Se instala con un doble clic y se configura con una página HTML incluida.

Hecho por **Deliverator**. Probado con DCS World Stable en Windows.

## Qué incluye

- **Seis ejes y zoom**, cada uno de cualquier dispositivo (p. ej. el SpaceMouse para moverse y unos pedales para el zoom), con
  velocidad, zona muerta, curva y suavizado. Compatible con ratones 3D, mandos, joysticks y gatillos.
- **Botones:** velocidad aumentada, subir / bajar la velocidad base, nivelar con el horizonte y un botón *shift* para combinaciones.
- **Marcadores de cámara** con viaje suave, e **ir a marcador N** desde Touch Portal.
- **Seguimiento de objetivo:** la cámara mira al avión o a la formación, con zoom automático y encuadre de grupo.
- **Cámara en mano:** vaivén orgánico, y en onboard un soporte que cede con las g del avión.
- **Vista de avión** dentro de F11: persecución (órbita alrededor del avión o de su formación), cámaras **onboard** fijas en el avión y
  **órbita libre** (la cámara va con el avión y se mueve con los seis ejes).
- **Modo cabina:** la cabeza en la cabina (F1) con los seis ejes; al llegar al borde, la cámara sale a la vista onboard y vuelve.
- **Recorridos de cámara:** listas de keyframes por las que la cámara pasa sola, con curva redondeada y la velocidad de cada tramo.
- **Elegir y tomar:** para realizar en directo, se elige el avión, la cámara onboard o el marcador y se toma con un botón.
- **Touch Portal:** plugin con todas las funciones y su estado, y una página lista para usar. Dos instancias de DCS a la vez.
- **Stream Deck:** plugin con las mismas funciones; cada tecla enseña su dato y se enciende con su estado.
- **Configurador HTML:** todas las opciones, perfiles, marcadores, recorridos, `View.lua` y `Server.lua` de DCS (incluida la caja de la
  cabeza en cabina de cada avión).
- **Grabador** de sesiones para diagnosticar fallos.

Fuera de F11 y del modo cabina el mod no toca la cámara: la cabina, la F2, la vista de objeto (Ctrl der.+F2) y el mapa de DCS
funcionan como siempre (ver «Otras vistas de DCS»).

## Contenido del paquete

```
LEEME.md                          este archivo
README.md                         el mismo manual en inglés
Actualizar.cmd / Install.cmd      instalan o actualizan el mod (doble clic; hacen lo mismo; ver «Instalación»)
Actualizar.ps1                    el script que ejecutan
Camera6DOF-Configurador.html      configurador (ábrelo con Chrome o Edge)
Saved Games/DCS/Config/Camera6DOF.lua   configuración de partida del mod (sin ejes ni botones: se asignan con el configurador)
Saved Games/DCS/Scripts/Hooks/Camera6DOF-hook.lua   el mod (lo carga DCS)
Saved Games/DCS/Scripts/Camera6DOF/      sus módulos, el vigilante de instancias (Camera6DOF-SwitchHelper.cmd),
                                         la prueba del control remoto (Camera6DOF-RemoteTest.cmd)
                                         y c6input.dll (lectura directa de los mandos)
TouchPortal/Camera6DOF.tpp        plugin de Touch Portal
TouchPortal/Camera6DOF-Airshow.tpz2  página de Touch Portal lista para usar (13×8, una mitad por instancia)
TouchPortal/Camera6DOF-Recorridos.tpz2  página de Touch Portal para crear, editar y previsualizar recorridos (8×5)
StreamDeck/com.deliverator.camera6dof.streamDeckPlugin   plugin de Stream Deck (doble clic para instalarlo)
```

## Instalación

**Descomprime el zip y haz doble clic en `Actualizar.cmd`** (mejor con DCS cerrado). Sirve para instalar la primera vez y para cada
versión nueva. Sus mensajes salen en español si Windows está en español y en inglés si no:

- Busca tus carpetas de DCS en Saved Games (`DCS`, `DCS.openbeta`, `DCS.instancia1`…), te enseña la versión que tiene cada una y te
  pregunta dónde instalar. Si varias comparten `Scripts` por *junction*, la copia una sola vez.
- Antes de copiar guarda lo que había en `Saved Games\Camera6DOF_copias\<fecha>\` y quita los archivos del mod que ya no se usan.
- Quita de `Scripts\Export.lua` la línea del mod de versiones antiguas, si está (guarda una copia; lo demás no lo toca).
- **No toca tu `Config\Camera6DOF.lua`**; si no tienes, copia el del paquete.
- Te avisa si el plugin de Touch Portal instalado es de otra versión (entonces hay que reimportarlo).
- Deja un registro en `%TEMP%\Camera6DOF_Actualizar.log`.

**A mano:** copia la carpeta `Scripts` del paquete dentro de tu `Saved Games\DCS\` (se fusiona con la tuya) y, la primera vez,
también `Config\Camera6DOF.lua`. Si vienes de una versión antigua y en `Scripts\Export.lua` hay una línea con
`Scripts/Camera6DOF/export.lua`, quítala (ese archivo ya no existe y `Export.lua` daría error).

La configuración se relee al empezar cada misión: no hace falta reiniciar DCS para cambiarla. El mod **no lleva valores por defecto
en su código**: si falta `Config\Camera6DOF.lua`, lo avisa en el log y la cámara no se mueve (no tiene ejes); si le falta una opción,
usa un valor seguro (sin ejes ni botones).

El `Camera6DOF.lua` del paquete trae los ajustes de una cámara de airshow (velocidades, suavizado, seguimiento, tiempos de los
viajes…) pero **ningún eje ni botón asignado**: cada uno tiene sus mandos. Se asignan con el configurador (*Primeros pasos*), moviendo
cada eje. Las funciones sin botón (seguimiento, zoom automático, cámara en mano…) se manejan desde Touch Portal.

## Primera prueba

1. Carga una misión. Recién instalado, el mod avisa en pantalla: *«Camera6DOF instalado: todavía no hay ningún eje asignado…»*.
   (Con DCS abierto ya ha apuntado tus mandos en `Config\Camera6DOF_Dispositivos.lua`, que es lo que necesita el configurador.)
2. Abre **`Camera6DOF-Configurador.html`** con Chrome o Edge y sigue **Primeros pasos**: conectar la carpeta `Saved Games\DCS`,
   comprobar que salen tus mandos, asignar cada movimiento moviendo su eje y guardar.
3. Vuelve a cargar la misión, pulsa **F11** y mueve los ejes: adelante / atrás, izquierda / derecha, subir / bajar, girar, mirar
   arriba / abajo, alabeo y zoom. Si un sentido sale al revés, marca **Invertir** en ese eje (Movimiento → Ejes), guarda y vuelve a
   cargar la misión.
4. Ajusta a tu gusto la velocidad y el suavizado (Movimiento → Tacto).

**Avisos en pantalla.** El mod solo escribe en pantalla cuando no puede mover la cámara: no hay ejes asignados, no llegan datos de
ningún mando de la configuración, `Camera6DOF.lua` tiene un error o el motor no arranca. Sale una vez por misión. Todo lo demás
(«listo», estado, cambios de velocidad…) solo sale con el **indicador de depuración** encendido (`debug = { overlay = true }`,
configurador → Avanzado → El mod); sin él no sale nada durante una producción y los avisos quedan en `Camera6DOF_Hook.log` y en el
estado *último aviso* de Touch Portal. Con el indicador, a los 3 s de cargar la misión sale *«Camera6DOF v0.46.1 listo (entrada
OK)»*; **SIN DATOS** = el mod no ve ningún dispositivo (mira `Saved Games\DCS\Logs\Camera6DOF_Hook.log`). En multijugador como
cliente DCS no deja escribir en pantalla: ahí solo queda el log.

## El configurador

Abre **`Camera6DOF-Configurador.html`** con Chrome o Edge (no necesita internet ni instalación). Está en español y en inglés: el
selector **ES / EN** de arriba cambia el idioma (por defecto, el del navegador). Todas las pestañas tienen la misma forma: una lista
a la izquierda y lo elegido a la derecha.

**Idioma del mod.** Los avisos en pantalla y los textos que el mod manda a Touch Portal salen en el idioma de la opción `language`
(`en` o `es`; Avanzado → El mod). Una configuración nueva, o un archivo que no la traiga, toma el idioma del configurador. Sin
definir, el mod usa el inglés. Los logs están siempre en español.

1. Pulsa **«Conectar carpeta de DCS»** y elige `Saved Games\DCS` (el navegador lo recuerda). Así abre y guarda
   `Camera6DOF.lua` directamente, lee tus mandos y gestiona los perfiles y los marcadores. También vale elegir su carpeta `Config`
   o `Saved Games` (con una sola carpeta de DCS usa esa; con varias, todas: ver «Con dos instancias»); cualquier otra (la de instalación de DCS, por ejemplo) se rechaza con su
   explicación. En *Primeros pasos* dice lo que ha reconocido: tu `Camera6DOF.lua`, los mandos que ha anotado el mod y —si
   conectaste `Saved Games\DCS`, no solo `Config`— la versión del mod instalado, con un aviso si no es la de este configurador o
   si el mod no está— y **cómo fue la última sesión de DCS con el mod** (lo lee de `Logs\Camera6DOF_Hook.log`): la versión que
   cargó DCS, si la lectura directa de los mandos está en marcha y con qué mandos, cuántos ejes y botones se leen del mando,
   si DCS dejó colgado alguno y el último aviso o error del log, si lo hay. **Con dos instancias**, conecta `Saved Games` (la carpeta que
   contiene `DCS` y `DCS.instancia1`): el configurador las reconoce todas, enseña y edita la de `DCS` y, **al guardar, escribe
   la misma configuración en todas, cada una con su puerto** (`udp_port`, lo único que es de cada instancia; a una que aún no
   tenga `Camera6DOF.lua` se le crea con el puerto siguiente). En *Primeros pasos* salen las instancias, su puerto y si alguna
   tiene una configuración distinta (al guardar se iguala). Los perfiles, los mandos anotados y los archivos de vistas
   (`View.lua` / `Server.lua`) son los de `DCS`. Si prefieres llevarlas por separado, conecta la carpeta de una sola: al cambiar
   de carpeta con el mismo botón se carga la configuración de esa instancia y lo que guardes va solo a ella (si tenías cambios
   sin guardar no se pisan: se avisa).
2. Cambia lo que quieras y pulsa **Guardar** (Ctrl/Cmd+S). La configuración del mod vale al volver a cargar la misión.

Sin carpeta conectada, o en Firefox y Safari, se puede abrir un archivo y descargarlo (Avanzado → Archivo). Al guardar, el archivo
se reescribe entero: **se pierden los comentarios** escritos a mano (las opciones que el configurador no conoce se conservan). Las
ayudas largas se ven enteras con un clic en su texto.

- **Primeros pasos:** cuatro pasos (carpeta, mandos, ejes, guardar) para mover la cámara.
- **Movimiento:** los ejes, su tacto (velocidad, suavizado, curva, zoom) y los mandos.
- **Funciones:** el **botón modificador** y cada función (seguimiento, zoom automático, cámara en mano, vista de avión, cabina…) con
  sus botones y sus ajustes en la misma pantalla; lo poco usado, en «Más opciones».
- **Resumen:** todo lo asignado, por mando, con los repetidos marcados. Si el mismo botón o eje está en varias funciones, lo avisa.
- **Avanzado:** perfiles (`Config\Camera6DOF profiles`), opciones del mod, grabador y el archivo tal como se guardará.

**Asignar moviendo.** Pulsa *Asignar* y mueve el eje o pulsa el botón; si mantienes el modificador mientras tanto, queda «con
modificador». El navegador no ve un mando hasta que pulsas uno de sus botones con la ventana activa. *A mano* deja escribir el
nombre (`JOY_X`, `JOY_BTN3`…) y *Quitar* lo desasigna.

**Nombres de los mandos.** El navegador no llama a los mandos como DCS. El mod apunta los que ve DCS, con sus ejes y botones, en
`Config\Camera6DOF_Dispositivos.lua` cada vez que arranca; el configurador lo lee al conectar la carpeta y empareja cada mando (si
no puede saberlo, pregunta una vez y lo recuerda). Hace falta haber abierto DCS una vez con el mod instalado.

### Pestaña «Marcadores»

Edita los marcadores de cámara (los mismos archivos que usan DCS y el mod, en `Config\View\Bookmarks`) y los recorridos. El mapa o
el tipo de avión se elige con una ficha; cada marcador, recorrido y keyframe es una fila corta (nombre y resumen) y sus campos se
abren con *Editar*.

- **Cámara libre**, un archivo por mapa: los botones de los marcadores, el tiempo del viaje y, de cada marcador, nombre, posición
  en metros (X al norte, altitud, Z al este), rumbo, cabeceo y zoom. *Formato de DCS (km)* es la posición tal como la escribe DCS:
  se puede copiar y pegar. El número de cada marcador es el de **«Ir a marcador N»**.
- **Cámaras a bordo** (las de la vista de avión), un archivo por tipo de avión, respecto al avión (delante, arriba, derecha).
- **Recorridos:** nombre, bucle, transición y orden de cada recorrido y, de cada keyframe, la velocidad del tramo (m/s), sus
  segundos (viaje inicial o tramo que solo gira), la posición, rumbo, cabeceo, alabeo y zoom (ver «Recorridos de cámara»).
- **Archivos:** todos los archivos, importar, exportar y volver a leer la carpeta.
- Subir, bajar, añadir, duplicar y quitar (con *Deshacer*). Los cambios quedan «sin guardar» hasta **Guardar** (arriba), que guarda
  todos los archivos con cambios; la primera vez se deja una copia `.c6d_backup`. El mod relee los archivos en cada salto, así que
  lo guardado vale al momento.

### Pestaña «DCS»

Ajusta lo que DCS lee de `View.lua` (sensibilidad, velocidades de la cámara libre, temblor…) y de `Server.lua`. Cambia solo los
valores que tocas. Vale **al reiniciar DCS entero**.

- **Carpetas y guardado:** conectar la instalación de DCS (para leer los originales) y elegir dónde se guarda:
  - **Saved Games (recomendado):** una copia completa en `Saved Games\DCS\Config\View`, que DCS usa en lugar del original. La
    instalación no se toca; para volver al original basta con eliminar la copia.
  - **Instalación de DCS:** escribe en la carpeta del juego y guarda antes el original (`.c6d_original`) para poder restaurarlo. Una
    actualización de DCS lo sustituye (el configurador lo avisa), algunos servidores con comprobación de integridad podrían
    rechazarlo y, si hay copia en Saved Games, DCS usa la copia. En *Archivos de programa* hace falta ser administrador.
  - Cada archivo tiene su ficha: cuánto difiere del original (con *Volver al original* en cada cambio), descargar, **eliminar tu
    copia de Saved Games** y **restaurar el original de la instalación**. **Guardar copia** (arriba) guarda los dos archivos.
- **Límites del zoom:** el zoom más cerrado y más abierto que deja DCS (`ExternalViewAngleMin` / `Max`).
- **Cabeza en cabina** (en `Server.lua`): la caja en la que DCS deja mover la cabeza en la cabina de cada avión (con TrackIR y con el
  modo cabina), en metros respecto a la posición normal, y el alabeo máximo. Una ficha por avión:
  - Los que **ha medido el modo cabina** salen con lo medido en cada lado; si no tienen caja propia, *Cambiar su caja* la añade con
    la copia de su `Views.lua` que guardó el mod (ver «Modo cabina»).
  - **Añadir un avión** a mano: elígelo de `Mods\aircraft` de la instalación o, si es de la comunidad, elige su `Views.lua` y su
    `entry.lua` (el nombre interno sale de ahí: el F/A-18C es `FA-18C_hornet`). Los aviones cuyo `Views.lua` usa funciones propias
    (como el Mi-24P) no se pueden añadir.
  - Con límites grandes la cabeza puede atravesar el asiento o el fuselaje: ajústalos a ojo.
- **View.lua** y **Server.lua:** el resto de parámetros, por grupos.

## Configuración (`Config\Camera6DOF.lua`)

| Opción | Paquete | Qué hace |
|---|---|---|
| `speed.move` / `speed.turn` | 160 / 55 | m/s y grados/s con el eje a fondo |
| `smoothing` | 0.15 | Suavizado en segundos (0 = sin suavizado) |
| `deadzone` | 0.01 | Zona muerta (0 a 0.95) |
| `expo` | 0.10 | Curva (−1 a 1): 0 lineal; positivo = más fino cerca del centro; negativo = más sensible cerca del centro |
| `axes.<movimiento>` | ver tabla | `src` (eje), `invert`, `device` y opcionales `deadzone`, `expo`, `scale`, `mode`, `minus`, `shift` |
| `device_patterns` | `{}` | Dispositivos por defecto (los ejes sin `device` usan estos) |
| `cockpit_release` | `true` | Fuera de F11 deja los ejes y botones del mod a DCS (ver «Otras vistas de DCS») |
| `shift` | sin botón | Botón shift para combinaciones (ver «Botón shift») |
| `zoom` | campo de visión, 3° a 140° | Zoom (ver «Zoom») |
| `boost`, `speed_step`, `level`, `sticky`, `views`, `bookmarks`, `instance` | con botones | Botones (ver «Botones») |
| `chase`, `view_transition` | | Vista de avión y su viaje |
| `track`, `autozoom`, `group_fit`, `shake` | sin botón | Se manejan desde Touch Portal (o asígnales un botón) |
| `debug.overlay` | false | Indicador de depuración y avisos en pantalla |
| `enabled` | true | Desactiva el mod sin desinstalarlo |

Si `Camera6DOF.lua` falta o tiene un error de sintaxis, el mod lo avisa en el log y en pantalla, y funciona sin ejes ni botones
hasta que se corrija.

### Referencia de opciones

Todas las opciones de `Config\Camera6DOF.lua`. «Paquete» es el valor del archivo que trae el paquete (el que carga
*Valores por defecto* en el configurador); «Si falta» es lo que usa el mod si la opción no está o no es válida. Un valor fuera
de los límites se recorta al límite, igual en el mod y en el configurador.

<!-- >>> OPCIONES (generado por dev/schema/build.py: no editar a mano) -->

| Opción | Tipo y límites | Paquete | Si falta | Qué hace |
|---|---|---|---|---|
| `enabled` | `true` / `false` | `true` | `true` | Activa el mod (`false` lo desactiva sin desinstalarlo) |
| `language` | `'en'` / `'es'` | `'en'` | `'en'` | Idioma de los avisos en pantalla y de los textos que el mod manda a Touch Portal: `en` (inglés) o `es` (español). Sin definir, inglés |
| `device_patterns` | ver texto | `{  }` | — | Fragmentos del nombre de los dispositivos que usan los ejes sin `device` (lista vacía = cualquier mando) |
| `cockpit_release` | `true` / `false` | `true` | `false` | Fuera de la cámara libre (cabina, F2 y demás vistas de DCS, mapa) el mod suelta sus ejes y botones para que los use DCS (sus botones no actúan allí; Touch Portal sí) |
| `shift` | botón | — | sin botón | Botón shift: mientras se mantiene, los botones y ejes con `shift = true` sustituyen a los normales del mismo control |
| `udp_port` | entero de 1024 a 65535 | 47613 | 47613 | Número base de los puertos de la instancia: el control remoto (Touch Portal) escucha en `udp_port` + 100; cada instancia de DCS necesita el suyo |
| `smoothing` | número de 0 a 5 | 0.15 | 0.15 | Suavizado del movimiento en segundos (0 = sin suavizado) |
| `deadzone` | número de 0 a 0.95 | 0.01 | 0.01 | Zona muerta de los ejes |
| `axis_release` | número de 0 a 10 | 1 | 1 | Ejes que DCS deja colgados: un eje que venía bajando hacia el centro y deja de recibir valores se suelta a estos segundos (vuelve a 0 hasta que se mueva); si venía deprisa, a los 0,25 s. Un eje quieto no se suelta. 0 = nunca |
| `input_source` | `'auto'` / `'compare'` / `'dcs'` | `'auto'` | `'auto'` | Lectura de los mandos: `auto` = cada eje y cada botón se lee directamente del mando (c6input.dll) en cuanto se comprueba que da lo mismo que DCS, y no se queda colgado; `compare` = la cámara va con lo que entrega DCS y la lectura directa solo se compara en el log; `dcs` = solo DCS, sin cargar la DLL |
| `expo` | número de -1 a 1 | 0.1 | 0.2 | Curva de los ejes: 0 lineal; positivo = más fino cerca del centro (1 = cúbica); negativo = más sensible |
| `speed.move` | número de 0 a 100000 | 160 | 20 | Velocidad de traslación con el eje a fondo (m/s) |
| `speed.turn` | número de 0 a 3600 | 55 | 40 | Velocidad de giro con el eje a fondo (°/s) |
| `axes` | ver texto | ver arriba | — | Ejes por movimiento (`forward`, `right`, `up`, `tilt`, `roll`, `pan`, `zoom`): `src`, `device`, `invert`, `mode`, `scale` (−100 a 100), `deadzone`, `expo`, `minus`; en `zoom`, `absolute = true` = la posición del eje es el zoom (palanca de gases, deslizador) |
| `zoom.mode` | `'fov'` / `'off'` | `'fov'` | `'fov'` | `fov` = el eje cambia el campo de visión real; `off` = sin zoom (los modos antiguos `auto`, `keys` y `axis` pasan a `fov`) |
| `zoom.fov_min` | número de 3 a 139 | 3 | 5 | FOV mínimo en grados (DCS no baja de 3) |
| `zoom.fov_max` | número de 4 a 140 | 140 | 120 | FOV máximo en grados (si no es mayor que `fov_min`, se usan 5 y 120) |
| `zoom.fov_rate` | número de 0.05 a 10 | 1 | 1 | Velocidad del zoom: a fondo, el FOV se divide por e cada 1/`fov_rate` segundos |
| `boost.move.button` | botón | — | sin botón | Botón del multiplicador de velocidad de traslación |
| `boost.move.factor` | número de 0.05 a 20 | 0.25 | 3 | Multiplicador (menor que 1 = modo lento) |
| `boost.move.toggle` | `true` / `false` | `true` | `false` | Un pulso activa y otro desactiva (si no, solo mientras se mantiene) |
| `boost.move.ramp` | número de 0 a 10 | 0.5 | 0.5 | Segundos de transición |
| `boost.turn.button` | botón | — | sin botón | Botón del multiplicador de velocidad de giro |
| `boost.turn.factor` | número de 0.05 a 20 | 0.12 | 2 | Multiplicador (menor que 1 = modo lento) |
| `boost.turn.toggle` | `true` / `false` | `true` | `false` | Un pulso activa y otro desactiva |
| `boost.turn.ramp` | número de 0 a 10 | 0.5 | 0.5 | Segundos de transición |
| `speed_step.move.up` | botón | — | sin botón | Botón que sube la velocidad base de traslación |
| `speed_step.move.down` | botón | — | sin botón | Botón que la baja |
| `speed_step.move.step` | número de 1.01 a 4 | 1.25 | 1.25 | Cada pulsación multiplica o divide por este valor |
| `speed_step.move.min` | número de 0.01 a 100000 | 0.5 | 0.5 | Velocidad mínima (m/s) |
| `speed_step.move.max` | número de 0.01 a 100000 | 500 | 5000 | Velocidad máxima (m/s) |
| `speed_step.move.repeat_delay` | número de 0.1 a 2 | 0.4 | 0.4 | Segundos manteniendo el botón hasta que se repite |
| `speed_step.move.repeat_rate` | número de 0 a 30 | 8 | 8 | Repeticiones por segundo (0 = sin repetición) |
| `speed_step.turn.up` | botón | — | sin botón | Botón que sube la velocidad base de giro |
| `speed_step.turn.down` | botón | — | sin botón | Botón que la baja |
| `speed_step.turn.step` | número de 1.01 a 4 | 1.25 | 1.25 | Cada pulsación multiplica o divide por este valor |
| `speed_step.turn.min` | número de 0.01 a 100000 | 1 | 1 | Velocidad mínima (°/s) |
| `speed_step.turn.max` | número de 0.01 a 100000 | 120 | 360 | Velocidad máxima (°/s) |
| `speed_step.turn.repeat_delay` | número de 0.1 a 2 | 0.4 | 0.4 | Segundos manteniendo el botón hasta que se repite |
| `speed_step.turn.repeat_rate` | número de 0 a 30 | 8 | 8 | Repeticiones por segundo (0 = sin repetición) |
| `level.button` | botón | — | sin botón | Botón de nivelar con el horizonte |
| `level.toggle` | `true` / `false` | `true` | `true` | Un pulso activa y otro desactiva |
| `level.roll` | `true` / `false` | `true` | `true` | Lleva el alabeo a 0 (si `roll` y `pitch` son false, se usa `roll`) |
| `level.pitch` | `true` / `false` | `false` | `false` | Lleva también el cabeceo a 0 |
| `level.rate` | número de 5 a 720 | 90 | 90 | Giro máximo al nivelar (°/s) |
| `level.smoothing` | número de 0 a 5 | 0.2 | 0.3 | Segundos de suavizado al empezar y al terminar |
| `level.vertical_off` | número de 70 a 90 | 88.5 | 88.5 | Cerca de la vertical el nivelado se suspende: grados de cabeceo (hacia arriba o hacia abajo) a partir de los que deja de actuar (90 = nunca) |
| `level.vertical_on` | número de 45 a 89 | 80 | 80 | Grados de cabeceo por debajo de los que el nivelado vuelve a actuar tras suspenderse (como mucho, `vertical_off` − 1) |
| `track.button` | botón | — | sin botón | Botón del seguimiento de objetivo |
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
| `track.regroup` | número de 0 a 15 | 3 | 3 | Segundos de la transición cuando cambia el grupo seguido (un avión se separa o se une); 0 = de golpe |
| `track.compensate` | número de 0 a 100 | 100 | 100 | Compensación del retraso del giro (%) |
| `track.offset_frame` | número de 0 a 100 | 80 | 60 | Límite del desplazamiento manual en % de la imagen (0 = usar `offset_max`) |
| `sticky.button` | botón | — | sin botón | Botón del seguimiento fijo (se queda con el objetivo actual) |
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
| `chase.elevation` | número de -80 a 80 | 8 | 8 | Grados por encima del avión al empezar si no se sabe dónde está la cámara (negativo = por debajo; normalmente la persecución empieza en la dirección en que está la cámara) |
| `chase.azimuth` | número de -180 a 180 | 180 | 180 | Grados alrededor del avión al empezar si no se sabe dónde está la cámara (180 = detrás, 0 = delante, 90 = a la derecha) |
| `chase.frame` | `'heading'` / `'world'` / `'attitude'` | `'heading'` | `'heading'` | `heading`: gira con el rumbo del avión; `world`: fija respecto al mapa; `attitude`: con el avión entero, también su alabeo |
| `chase.lag` | número de 0 a 10 | 0.6 | 0.6 | Segundos de retraso con que la cámara sigue los giros del avión (0 = rígida) |
| `chase.orbit_rate` | número de 1 a 360 | 60 | 60 | Grados por segundo al orbitar con los ejes de giro y cabeceo |
| `chase.zoom_rate` | número de 0.05 a 10 | 1 | 1 | Rapidez al acercarse / alejarse con el eje adelante (factor por segundo) |
| `chase.min_distance` | número de 1 a 1000 | 10 | 10 | Distancia mínima al avión (m) |
| `chase.max_distance` | número de 10 a 50000 | 3000 | 3000 | Distancia máxima al avión (m) |
| `chase.onboard_speed` | número de 0.1 a 200 | 5 | 5 | Onboard (cámaras fijas en el avión, botón de la vista de objeto): metros por segundo con el eje a fondo al mover la cámara (en los ejes de la cámara, con el avión) |
| `chase.onboard_turn` | número de 1 a 360 | 45 | 45 | Onboard: grados por segundo con el eje a fondo al girar la cámara |
| `chase.speed_blend` | número de 0 a 30 | 3 | 3 | Segundos que tarda la velocidad de los ejes en pasar de la de onboard a la de la órbita libre (y al revés) al cambiar entre esas dos vistas; 0 = de golpe |
| `bookmarks.save` | botón | — | sin botón | Botón de guardar marcador |
| `bookmarks.next` | botón | — | sin botón | Botón de marcador siguiente |
| `bookmarks.prev` | botón | — | sin botón | Botón de marcador anterior |
| `bookmarks.delete` | botón | — | sin botón | Botón de borrar el marcador actual |
| `bookmarks.duration` | número de 0 a 30 | 10 | 1 | Segundos de la transición entre marcadores (0 = instantánea) |
| `bookmarks.route_time` | número de 0.2 a 600 | 5 | 5 | Recorridos: segundos de cada keyframe nuevo (el del primero es el viaje inicial; en los demás, lo que dura un tramo que solo gira; se cambia en el configurador) |
| `bookmarks.route_speed` | número de 0.5 a 2000 | 30 | 30 | Recorridos: velocidad (m/s) del tramo de cada keyframe nuevo (se cambia en el configurador o con Touch Portal) |
| `bookmarks.route_blend` | número de 0 a 60 | 3 | 3 | Recorridos: segundos de la transición de velocidad entre tramos, del arranque y de la frenada (cada recorrido puede llevar la suya) |
| `views.buttons` | `'select'` / `'direct'` | — | `'direct'` | Qué hacen los botones de vista y de marcadores: `select` = elegir y tomar, como Touch Portal (avión siguiente / anterior y marcador siguiente / anterior solo eligen; F2 = Órbita, Ctrl der.+F2 = Onboard y F11 = Libre llevan la cámara a lo elegido); `direct` = cada botón mueve la cámara directamente |
| `views.f2` | botón | — | sin botón | Botón de la vista de avión en persecución (el de la F2) |
| `views.object` | botón | — | sin botón | Botón de la vista de avión onboard (el de Ctrl der.+F2) |
| `views.free` | botón | — | sin botón | Botón de la cámara libre (F11; en F11 apaga la vista de avión) |
| `views.orbit_free` | botón | — | sin botón | Botón de la órbita libre: la cámara va con el avión o el grupo y los ejes la mueven libremente |
| `views.cockpit` | botón | — | sin botón | Botón del modo cabina: la cámara de la cabina (F1) del avión propio con los seis ejes (con topes donde DCS no deja mover la cabeza) |
| `views.cockpit_exit` | `true` / `false` | `true` | `true` | Modo cabina: al empujar contra un tope de la cabina, pasa a la vista onboard de F11 (con la cámara donde está) y vuelve a la cabina al entrar de nuevo en la caja; `false` = la cámara se queda en el tope |
| `views.next_aircraft` | botón | — | sin botón | Botón de avión siguiente |
| `views.prev_aircraft` | botón | — | sin botón | Botón de avión anterior |
| `views.codes` | ver texto | — | — | Código de comando de DCS forzado para entrar en F11: `{ free = n }` (si no se encuentra solo) |
| `view_transition.duration` | número de 0 a 30 | 10 | 0.8 | Segundos del viaje al encender la vista de avión o cambiar de avión (0 = salto instantáneo) |
| `view_transition.duration_long` | número de 0 a 60 | 15 | = `view_transition.duration` | Segundos en `max_distance` (los viajes de más de 1 km tardan más, hasta este valor) |
| `view_transition.max_distance` | número de 10 a 100000 | 20000 | 3000 | Metros a partir de los cuales no hay viaje (salto directo) |
| `instance.switch` | botón | — | sin botón | Botón que pasa el foco a la siguiente instancia de DCS (con Camera6DOF-SwitchHelper.cmd en marcha) |
| `instance.to1` | botón | — | sin botón | Botón que pasa el foco a la instancia 1 de DCS (la de `udp_port` más bajo), sea cual sea la activa |
| `instance.to2` | botón | — | sin botón | Botón que pasa el foco a la instancia 2 de DCS |
| `instance.autostart` | ver texto | — | — | `true` = DCS lanza Camera6DOF-SwitchHelper.cmd al empezar |
| `tp_buttons.b1` | botón | — | sin botón | Botón 1 para Touch Portal: al pulsarlo (y al soltarlo) el plugin dispara su evento *Controller button* (para acciones de Touch Portal, OBS…) |
| `tp_buttons.b2` | botón | — | sin botón | Botón 2 para Touch Portal: al pulsarlo (y al soltarlo) el plugin dispara su evento *Controller button* (para acciones de Touch Portal, OBS…) |
| `tp_buttons.b3` | botón | — | sin botón | Botón 3 para Touch Portal: al pulsarlo (y al soltarlo) el plugin dispara su evento *Controller button* (para acciones de Touch Portal, OBS…) |
| `tp_buttons.b4` | botón | — | sin botón | Botón 4 para Touch Portal: al pulsarlo (y al soltarlo) el plugin dispara su evento *Controller button* (para acciones de Touch Portal, OBS…) |
| `tp_buttons.b5` | botón | — | sin botón | Botón 5 para Touch Portal: al pulsarlo (y al soltarlo) el plugin dispara su evento *Controller button* (para acciones de Touch Portal, OBS…) |
| `tp_buttons.b6` | botón | — | sin botón | Botón 6 para Touch Portal: al pulsarlo (y al soltarlo) el plugin dispara su evento *Controller button* (para acciones de Touch Portal, OBS…) |
| `tp_buttons.b7` | botón | — | sin botón | Botón 7 para Touch Portal: al pulsarlo (y al soltarlo) el plugin dispara su evento *Controller button* (para acciones de Touch Portal, OBS…) |
| `tp_buttons.b8` | botón | — | sin botón | Botón 8 para Touch Portal: al pulsarlo (y al soltarlo) el plugin dispara su evento *Controller button* (para acciones de Touch Portal, OBS…) |
| `remote.enabled` | `true` / `false` | — | `true` | Control remoto UDP (Touch Portal); se desactiva solo si su puerto coincide con otro del mod |
| `remote.port` | ver texto | — | — | Puerto del control remoto (por defecto `udp_port` + 100) |
| `remote.notify_port` | entero de 1024 a 65535 | — | 47700 | Puerto al que se manda el estado (plugin de Touch Portal) |
| `remote.notify_port2` | entero de 1024 a 65535 | — | 47701 | Segundo puerto al que se manda el estado (plugin de Stream Deck) |
| `remote.state_hz` | número de 0.2 a 20 | — | 2 | Envíos de estado por segundo |
| `debug.overlay` | `true` / `false` | `false` | `false` | Indicador de depuración en pantalla |
| `debug.journal` | `true` / `false` | — | `true` | Diario de arranque en %TEMP%\Camera6DOF_boot_journal.log |
| `debug.max_log_lines` | número de 100 a 100000 | — | 3000 | Líneas máximas de cada log del mod |
| `debug.overlay_period` | número de 0.1 a 10 | — | 0.5 | Segundos entre actualizaciones del indicador |
| `debug.timing` | `true` / `false` | `false` | `false` | Medir lo que tarda el mod en cada fotograma: cada 30 s anota en `Logs\Camera6DOF_Hook.log` una línea `tiempos en 30 s:` con la media y el peor fotograma del hook y del motor |
| `debug.record` | `true` / `false` | `false` | `false` | Grabador: graba cada misión desde que empieza en `Logs\Camera6DOF_Rec_*.c6r` (también se enciende y apaga con Touch Portal o el control remoto `record`) |
| `debug.record_minutes` | número de 1 a 120 | 10 | 10 | Minutos máximos de cada grabación (después se para sola) |
| `debug.record_radius` | número de 1000 a 100000 | 20000 | 20000 | Metros alrededor de la cámara dentro de los que se graban las aeronaves (los demás objetos, a 3 km) |
| `debug.record_keep` | entero de 1 a 500 | 10 | 10 | Grabaciones que se guardan en Logs: al empezar una nueva se borran las más antiguas |

<!-- <<< OPCIONES -->

### Dispositivo por eje

Cada entrada de `axes` admite `device`: un fragmento del nombre del dispositivo, sin distinguir mayúsculas (`'spacemouse'`,
`'gamepad'`, `'joystick'`…). Sin `device` se usan los de `device_patterns`. El mod **nunca toca teclado ni ratón**.

```lua
axes = {
    forward = { src = 'JOY_Y', device = 'spacemouse' },
    zoom    = { src = 'JOY_SLIDER1', device = 'joystick' },
}
```

El nombre de cada eje sale en la lectura cruda del indicador de depuración y en `Logs\Camera6DOF_Hook.log`. **Gatillos:** muchos
mandos dejan el gatillo en reposo en −1; usa `mode = 'unsigned'` y `minus` para restar un segundo eje (dos gatillos = un eje
bidireccional):

```lua
zoom = { src = 'JOY_RZ', device = 'gamepad', mode = 'unsigned',
         minus = { src = 'JOY_Z', device = 'gamepad', mode = 'unsigned' } },
```

### Zoom

El zoom cambia el **campo de visión** de la cámara de forma continua y proporcional. Está apagado hasta que defines `axes.zoom`:

```lua
axes = { zoom = { src = 'JOY_SLIDER1', device = 'joystick', invert = false } },
zoom = { mode = 'fov', fov_min = 5, fov_max = 120, fov_rate = 1.0 },
```

- `fov_rate`: velocidad. A fondo, el FOV se divide por *e* (≈2,7) cada `1/fov_rate` segundos (logarítmico: se siente igual a
  cualquier FOV).
- `fov_min` / `fov_max`: límites en grados. **DCS no baja de 3°** (es un límite del motor; bajar `ExternalViewAngleMin` de
  `View.lua` no da más zoom). Si `View.lua` pone un mínimo más alto, el mod lo lee al empezar cada misión y el zoom se para justo ahí.
  Cerca de 3° cualquier temblor se amplifica: sube la amortiguación del seguimiento.
- Positivo = acercar; si sale al revés, `invert = true`. Respeta los cambios de FOV hechos por DCS o por un marcador.
- `mode = 'off'` desactiva el zoom aunque haya un eje asignado.
- **Eje absoluto** (`axes.zoom.absolute = true`; configurador → Movimiento → Más opciones de «Zoom»): para una palanca de gases o
  un deslizador, ejes sin muelle que se quedan donde los dejas. La posición del eje **es** el zoom: un extremo es `fov_max` (lo más
  abierto) y el otro `fov_min` (lo más cerrado), en escala logarítmica; `invert` les da la vuelta. `fov_rate`, la zona muerta, la
  curva y la escala no se usan; la suavidad general sí. El eje solo manda mientras lo mueves: quieto, los marcadores, los
  recorridos, el zoom automático y los cambios de vista ponen su zoom, y al moverlo otra vez el zoom va a donde está la palanca.
  A un eje absoluto no se le aplica `axis_release` (no se suelta nunca).

### Botones

Las funciones de botón están desactivadas hasta que indicas el botón. El nombre es el de DCS: `JOY_BTN1`, `JOY_BTN2`… (la cruceta:
`JOY_BTN_POV1_U`, `_R`, `_D`, `_L`). Solo se enlaza el botón configurado: el resto de botones del mando siguen siendo de DCS.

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

- **`boost`** multiplica la velocidad de traslación o de giro: `factor` (3 = triple; menos de 1 = modo lento), `toggle` (un pulso
  enciende y otro apaga; si no, mientras se mantiene) y `ramp` (segundos de transición).
- **`speed_step`** sube y baja la velocidad **base** mientras vuelas: cada pulsación multiplica o divide por `step` y al mantener se
  repite. Queda entre `min` y `max`, se combina con `boost` y se restablece al empezar cada misión.
- **`level`** nivela con el horizonte: el alabeo a 0 (`roll`) y, con `pitch = true`, también el cabeceo; `rate` = °/s máximos,
  `smoothing` = segundos de entrada y salida. **Cerca de la vertical el nivelado se suspende** (en la cámara libre, la órbita libre
  y onboard): mirando casi recto hacia arriba o hacia abajo, «horizonte recto» deja de tener sentido y un movimiento mínimo haría
  girar la imagen entera. Desde `vertical_off` grados de cabeceo (88,5) la cámara se mueve como sin nivelar, así que puede **cruzar
  la vertical**; cuando baja de `vertical_on` (80), por el lado que sea, el nivelado vuelve a actuar y la endereza (media vuelta si
  la cruzó). Si te paras entre los dos valores después de haber entrado en la zona, sigue sin nivelar hasta que bajes de
  `vertical_on`. Lo mismo cuando la lleva a la vertical el seguimiento (un avión que pasa justo por encima) o el avión en onboard
  (un looping). Con el seguimiento, un avión que pasa cerca de la vertical pero fuera de la zona hace girar la imagen deprisa (es
  lo que exige el horizonte recto): si te pasa, baja los dos valores (por ejemplo 80 y 70). `vertical_off = 90` no lo suspende nunca.
- **`tp_buttons`** (`b1` … `b8`): **botones para Touch Portal**. Al pulsarlos (y al soltarlos) el plugin dispara su evento
  *Controller button* con el número; en Touch Portal pones en ese evento lo que quieras (OBS, otros plugins…). Admiten `shift`:
  `tp_buttons = { b1 = { src = 'JOY_BTN4', shift = true } }` y el `JOY_BTN4` solo sigue haciendo lo suyo. Como los demás botones
  del mod, funcionan en la cámara libre (F11) y necesitan el control remoto (`remote.enabled`, encendido por defecto).
- `views`, `bookmarks`, `chase`, `track`, `sticky`, `autozoom`, `group_fit`, `shake` e `instance` tienen sus botones en sus apartados.

### Botón shift

Mientras mantienes el botón **shift**, los botones y ejes marcados con `shift = true` hacen su función en lugar de la normal del
mismo control: un mando con pocos botones da para el doble.

```lua
shift = { src = 'JOY_BTN8', device = 'Controller' },
level = { button = { src = 'JOY_BTN7' }, toggle = true },                 -- JOY_BTN7 solo: nivelar
track = { button = { src = 'JOY_BTN7', shift = true }, toggle = true },   -- shift + JOY_BTN7: seguimiento
axes = {
    pan  = { src = 'JOY_RX' },                 -- el stick derecho gira la cámara...
    zoom = { src = 'JOY_RX', shift = true },   -- ...y con shift hace zoom (el giro se queda quieto)
},
```

Un botón sin combinación con shift funciona igual con o sin él. Un eje con `shift = true` solo mueve con shift pulsado y, mientras
tanto, el eje normal del mismo control se queda quieto. En el configurador se llama **botón modificador**: Funciones → Botón
modificador, y la casilla «Con modificador» de cada eje y cada botón (o mantenerlo pulsado mientras se asigna).

### Otras vistas de DCS

- **El mod actúa en la cámara libre (F11) y en el modo cabina.** En la cabina (sin el modo cabina), la F2, la vista de objeto
  (Ctrl der.+F2) y el mapa de DCS no mueve la cámara ni pulsa comandos: esas vistas funcionan como siempre con sus teclas. La vista de
  avión del mod las sustituye dentro de F11.
- **`cockpit_release = true`:** fuera de F11 los mandos son de DCS. Medio segundo después de salir de F11 el mod quita su capa de
  entrada y DCS recibe sus ejes y botones como si el mod no estuviera; al volver a F11 la pone otra vez. Mientras tanto los botones del
  mod no hacen nada, pero Touch Portal sí (sus botones de vista entran en F11). Con `false`, los botones del mod funcionan en todas las
  vistas.

## Marcadores de cámara

Guarda posiciones de cámara y vuelve a ellas con viaje suave, en la cámara libre (F11) y en la vista onboard (las cámaras del avión).

- **Botones** (`bookmarks.save / next / prev / delete`): guardar, siguiente, anterior (dan la vuelta al final) y borrar el actual.
- **Ir a marcador N** (Touch Portal): salta al marcador N de F11 sin pasar por los demás. Desde la vista de avión la apaga y viaja;
  desde otras vistas de DCS entra en F11 y salta. **Dos pulsaciones seguidas** (menos de 1 s) del mismo marcador = **corte**: la
  cámara salta al marcador sin transición, también a mitad de un viaje.
- **Viaje:** dura `bookmarks.duration` segundos (0 = salto), **sale con la velocidad que llevaba la cámara** y llega parada. Mover un
  eje lo cancela; pedir otro marcador a mitad de viaje empieza otro desde donde va. Con el nivelado, el viaje lleva el horizonte recto;
  con el seguimiento, la cámara va a la posición guardada mirando al objetivo.
- Se guarda también el **FOV**. Los marcadores son **por mapa**, no por misión.
- **Archivos** (los nativos de DCS, en `Saved Games\DCS\Config\View\Bookmarks\`): F11, `terrains\CameraBookmarks<mapa>.lua` (en
  kilómetros); onboard, `CameraObject\<tipo>.lua` (los de la vista de objeto de DCS, en los ejes del avión). El formato de DCS no
  guarda el alabeo: al ir a un marcador la cámara queda nivelada.

## Seguimiento de objetivo

`track` (configurador → Funciones → Seguimiento; el paquete no le pone botón: se activa desde Touch Portal).

- La cámara **apunta** a un avión o helicóptero (nunca a unidades de tierra, barcos ni armas) sin moverse de sitio. Si hay aviones a
  menos de `radius` metros unos de otros (en cadena), apunta al **centro del grupo**.
- **Qué objetivo elige:** en F11 prefiere a los que **se acercan** (cuenta dónde estará cada uno dentro de `approach` segundos). Con
  distancias parecidas se queda con el actual: otro tiene que estar `switch_margin` % más cerca y el actual llevar 2 s elegido. Un
  avión entra en el grupo a `radius` m y sale a 1,3 × `radius`, así el grupo no parpadea.
- **Cuando el grupo cambia** (un avión se separa o se une), el centro al que apunta la cámara cambia de sitio: la cámara va del
  centro anterior al nuevo en `regroup` segundos (3), sin golpe. Con 0, de golpe.
- **Suavidad:** `smoothing` (segundos de amortiguación) y `rate` (giro máximo, °/s). `compensate` (100 %) hace que la cámara gire
  sola con el movimiento del objetivo, así que puedes subir mucho `smoothing` sin que se quede detrás. `lead` deja aire delante del
  avión en el encuadre. `stabilize` filtra la posición del objetivo (súbelo solo si en multijugador los aviones llegan a saltos).
  Al encenderlo o cambiar de objetivo, el giro hasta él es un viaje suave.
- Mientras dura, **giro y cabeceo desplazan el encuadre** respecto al objetivo (hasta `offset_frame` % del camino al borde de la
  imagen, igual con cualquier zoom) y vuelve solo al soltarlos en `offset_return` segundos. Traslación, alabeo y zoom siguen libres.
- Con el nivelado, el cabeceo a 0 (`level.pitch`) se suspende mientras hay seguimiento.
- Traza: líneas `seguimiento:` en `Logs\Camera6DOF_Engine.log`.

### Seguimiento fijo

`sticky` (configurador → Funciones → Seguimiento): el seguimiento **se queda con el avión o grupo que está en cámara** al
encenderlo (el que ya se sigue o, sin seguimiento, el que mira la cámara) aunque otro quede más cerca, y el grupo se **congela** con los aviones que tiene en ese momento (si uno se separa sale, si vuelve entra, pero no entra
ninguno nuevo). Sin él, el grupo elegido con «avión siguiente / anterior» dura `track.hop_hold` segundos y vuelve la elección
automática.

El seguimiento fijo puede dejarse siempre puesto: cada vez que **enciendes el seguimiento** con él puesto, se fija el avión o grupo
que está en pantalla en ese momento (el de la vista de avión o el más cercano al centro de la imagen). Si no hay ninguno delante
de la cámara, se fija el primero que elija el seguimiento. Así, apuntar a un avión y pulsar el seguimiento es seguirlo a él.

## Zoom automático

`autozoom`: con el **seguimiento activo**, el campo de visión se ajusta con la distancia al objetivo (se aleja, cierra; se acerca,
abre). `strength` = cuánto (0 % nada; 100 % el objetivo ocupa siempre lo mismo). Toma como referencia el encuadre al encenderlo, al
terminar de usar el zoom a mano y al cambiar de objetivo. `auto = true` lo deja siempre activo con el seguimiento.

### Encuadre de grupo

`group_fit`: con el seguimiento activo, **mantiene toda la formación en cámara**. Si los aviones del grupo no caben en el
`autozoom.fit` % central de la imagen, abre el zoom lo justo (rápido) y, cuando se juntan, cierra despacio (`autozoom.smoothing`).
Con el zoom automático vuelve al zoom de la distancia; sin él, al encuadre que tenías. Usa la
proporción de la imagen de tus opciones de DCS (16:9, ultrapanorámica, tres pantallas…); el log del motor dice cuál ha leído.

## Cámara en mano

`shake`: un vaivén suave y orgánico, como una cámara sujeta a mano. Se suma a todo lo demás (también a los viajes) y al apagarlo la
cámara vuelve exactamente a donde estaba. `amplitude` = grados de balanceo, `position` = metros de vaivén, `frequency` = ritmo (Hz),
`ramp` = segundos de entrada y salida.

**En la vista onboard** la cámara va en un soporte que cede con la aceleración del avión: con más g cabecea hacia abajo y rebota;
con la aceleración lateral gira a los lados. `onboard_gain` = grados por g, `onboard_frequency` = rigidez del soporte (Hz),
`onboard_damping` = amortiguación (1 = sin rebote). Si se nota poco, sube `onboard_gain` (1,5–2) y baja la frecuencia (~2) y la
amortiguación (~0,2).

## Vista de avión

Una vista de avión propia del mod, **dentro de la cámara libre (F11)**: la cámara sigue a un avión leyendo su posición, sin los
límites de la F2 y la vista de objeto de DCS (viaje a cualquier distancia, cambio directo de avión). Tiene tres modos.

- **Al entrar se apaga el seguimiento.** Cada vez que entras en onboard, órbita u órbita libre (al encender la vista, al cambiar
  de modo o al pasar a otro avión) el seguimiento de objetivo se apaga: tan cerca del avión, seguirlo da movimientos raros. Si lo
  quieres dentro de la vista, enciéndelo después con su botón (o con *Tomar seguimiento*); se queda encendido hasta la próxima
  vez que entres en una vista. Sin seguimiento, el enfoque de DCS-Depth-of-Field lo lleva su autofoco.
- **Encenderla:** con los botones de vista del mod o de Touch Portal (*Aircraft view* → *View*: F2 = persecución, onboard, free orbit),
  o con *Tomar* (ver «Elegir y tomar»). Desde fuera de F11 entran antes en F11. Sigue al avión del seguimiento o, si no hay, al que
  mira la cámara (hasta 20 km). El botón F11 la apaga y deja la cámara donde está; también se apaga con un salto de grupo, un
  marcador de F11 o al salir de F11.
- **Viaje:** al encenderla o cambiar de avión, la cámara sale con su velocidad y llega en el tiempo de `view_transition` (en el
  paquete, 10 s hasta 1 km y hasta 15 s a 20 km; más lejos, corte).
- **Avión siguiente / anterior** pasan al **líder del grupo siguiente / anterior** (orden natural de los nombres: `#1`, `#2`…
  `#10`); *Líder del grupo* pasa al líder del grupo que se sigue.

**Persecución (órbita).** La cámara queda a `chase.distance` metros del avión, donde la recta desde ella hasta el avión corta esa
esfera, y lo mira siempre. Giro y cabeceo **orbitan** (`chase.orbit_rate`); adelante / atrás **acercan y alejan** (`chase.zoom_rate`,
entre `min_distance` y `max_distance`). `chase.frame`: `heading` (gira con el rumbo del avión, sin inclinarse), `world` (fija respecto
al mapa) o `attitude` (con todo el avión); `chase.lag` = segundos con que sigue sus giros. Los marcadores son los de F11.
- **Modo grupo** (Touch Portal → *Camera* → *Group orbit*): es un interruptor. Encendido, la órbita y la órbita libre van con el
  **centro de la formación** (los aviones a menos de `track.radius` m en cadena), alejándose hasta que cabe, y el **seguimiento
  tomado** sigue a la formación; apagado, al avión solo. Vale si ya estás en la órbita (el paso entre avión y formación es suave) y
  para la próxima vez que la tomes; por sí solo no cambia de vista.

**Onboard.** **Cámaras fijas en el avión**, como cámaras GoPro, en los marcadores del tipo de avión (`CameraObject\<tipo>.lua`, los
de la vista de objeto de DCS: los que guardaste con Ctrl der.+F2 valen tal cual). Entra en la última cámara que usaste en ese avión;
«marcador siguiente / anterior» cambian de cámara, «guardar» guarda la actual y «borrar» la quita. La cámara va con el avión entero
(alabeo y cabeceo incluidos), y los ejes la mueven por el avión **en los ejes de la propia cámara, tal como se ve**: adelante = hacia
donde mira, derecha y arriba = los de la imagen (con el nivelado, arriba es la vertical). Va a `chase.onboard_speed` m/s y
`chase.onboard_turn` °/s, con la velocidad aumentada y el ajuste de velocidad. Si el tipo no tiene cámaras, empieza detrás y encima.
Con el nivelado, la cámara sigue en su sitio pero con el horizonte recto, y el giro y el cabeceo van con la vertical del mundo.

## Órbita libre

Una mezcla de la órbita y la cámara libre: la cámara **va con el avión** (o, con la órbita de grupo, con el **centro de la
formación**) pero los ejes la mueven **libremente en los seis ejes**, como en F11. Si no tocas nada, se queda en el mismo sitio
respecto al avión (no gira con él ni lo mira; ponle el seguimiento si quieres que lo mire).

- **Tomarla:** Touch Portal → *Aircraft view* → *Take: free orbit* (sobre el avión elegido), *View: free orbit* (sobre el que
  se mira) o `views.orbit_free`. Desde lejos viaja como la órbita; desde la órbita o el onboard del mismo avión se queda donde está.
- Funciona todo lo de la cámara libre: velocidades, nivelado, seguimiento, zoom automático, cámara en mano. La *Órbita de grupo*
  cambia la referencia entre el avión y su formación sin mover la cámara.
- **Velocidad al venir de onboard (o al ir a él):** la órbita libre se mueve a la velocidad de la cámara libre (`speed.move`,
  `speed.turn`) y onboard a la suya, mucho más lenta (`chase.onboard_speed`, `chase.onboard_turn`), pensada para moverse a
  centímetros del avión. Al pasar de una a otra en el mismo avión la velocidad no salta: va de una a otra en
  `chase.speed_blend` segundos (3; configurador → Vista de avión → más ajustes; 0 = de golpe). En ese mismo tiempo, al pasar
  de onboard a la órbita libre, **la cámara se suelta del avión poco a poco**: en onboard gira con él y en la órbita libre no,
  así que en vez de dejar de girar de golpe va acompañando cada vez menos sus giros hasta quedarse libre.
- **De la órbita libre a onboard:** viaje suave a la cámara elegida del avión (el marcador onboard), en `bookmarks.duration`
  segundos, saliendo con la velocidad que llevaba la cámara y contando lo que gira el avión (sin tirón aunque esté virando).

## Modo cabina

La cámara de la **cabina (F1) de tu avión** con los seis ejes: te mueves por la cabina y giras la cabeza. Al llegar al borde de lo
que DCS deja mover la cabeza, la cámara **sale sola a la vista onboard** del mismo avión (F11, pegada al avión) y sigue moviéndose
por fuera; al volver a meterla, **regresa a la cabina**. Todo sin saltos y con la inercia de la cámara.

- **Encenderlo y apagarlo:** Touch Portal → *Aircraft view* → *Take: cockpit*, o `views.cockpit` (configurador → Funciones → Modo
  cabina). Si no estás en la cabina, entra antes. Otra pulsación lo apaga (si estabas fuera, la cámara se queda en la vista
  onboard). También se apaga con otro botón de vista o de tomar, o al cambiar de vista con las teclas de DCS. Desde la cabina los
  botones del mando no llegan al mod (`cockpit_release`): usa Touch Portal.
- **Cómo mueve la cabeza:** con los mismos comandos que TrackIR (posición y giro, los seis a la vez). La primera vez en cada avión
  mide durante unos 0,3 s cuánto mueve cada comando (la cámara se mueve un poco: es la calibración).
- **Velocidades:** las de la vista onboard (`chase.onboard_speed` m/s y `chase.onboard_turn` °/s), con la velocidad aumentada, el
  ajuste de velocidad y el suavizado, iguales dentro y fuera. El zoom funciona como siempre.
- **Topes:** DCS no deja que la cabeza salga de una caja (en el A-10C de serie, unos 0,1 m hacia arriba, 0,3 m hacia abajo y 0,25 m
  a cada lado). La primera vez que llegas a un lado, el mod ve que la cabeza ya no avanza y apunta ahí el tope. Al girar la cabeza la
  cámara se mueve un poco sola (los ojos van con el cuello y, mirando atrás, el cuerpo se aparta a un lado, como con TrackIR): el
  mod lo tiene en cuenta.
- **Salir a la vista onboard** (`views.cockpit_exit = true`): en cuanto llegas a un tope ya medido y sigues empujando, la cámara
  pasa a F11 en la vista onboard del mismo avión, desde donde está y con su movimiento. Gira con el avión, como la cabina, y los ejes
  la mueven por fuera. Con `false`, la cámara se queda en el tope.
- **Volver a la cabina:** cuando la cámara vuelve a estar **dentro de la caja** (con 6 cm de margen), su giro y su zoom caben en la
  cabina (guiñada menos de 170°, cabeceo menos de 85°, alabeo menos de 80°, zoom de 20° a 140°) y ese giro ya lo has hecho dentro de
  la cabina, regresa con la cabeza en ese sitio. Lo del giro es porque mirando atrás el cuerpo se aparta 0,2 m o más y el mod solo
  sabe cuánto en los giros que ha visto: si no, gira la cámara hacia delante para entrar.
- **A mano desde Touch Portal:** *Aircraft view* → *Cockpit: leave / return* sale sin empujar contra un tope, o vuelve aunque la
  cámara esté fuera de la caja (entonces es un corte: la cabeza va al punto de la caja más cercano). El estado *modo cabina*
  (*Off* / *Inside* / *Outside*) sirve para que el botón *Take: cockpit* muestre dónde está la cámara.
- **Cabinas conocidas:** lo que mide de cada avión (la escala de los comandos, los topes, cuánto se aparta el cuerpo al girar y una
  copia de su `Views.lua`) se guarda en `Config\Camera6DOF_Cabinas.lua`. La siguiente vez en ese avión no calibra, sale por cada lado
  sin parada y puede volver mirando hacia atrás. Si cambias `Server.lua` o el `Views.lua` del avión, el mod lo nota y mide los topes
  de nuevo. El archivo se puede borrar: se vuelve a medir.
- **Ampliar la caja:** en el configurador (DCS → Cabeza en cabina) cada
  cabina medida aparece con lo medido de cada lado; *Cambiar su caja* añade su bloque a `Server.lua` y desde ahí cambias los límites.
  Vale al **reiniciar DCS entero**. Con el F/A-18C y `x = {-0.6, 0.8}, y = {-0.6, 0.5}, z = {-0.6, 0.6}` la cabeza llega a unos
  0,6 m a los lados, 0,5 arriba y 0,75 delante.
- **Lo que se nota:** al pasar a la vista onboard cambia el modelo (desde fuera se ve el exterior del avión y el piloto) y el sonido.
  Si F11 no entra (un servidor sin vistas externas), la cámara se queda en la cabina con los topes.
- **Multijugador:** solo la cabina de tu propio avión (DCS no deja ver la de otros).

## Recorridos de cámara

Un **recorrido** es una lista de **keyframes** (posiciones de cámara) por la que la cámara pasa sola, con una curva redondeada,
como una grúa o un dron. Son **fijos en el mapa** y van **aparte de los marcadores**.

- **Dónde se guardan:** un archivo por mapa, `Config\View\Bookmarks\Camera6DOF_Recorridos_<Mapa>.lua` (lo comparten las instancias
  que comparten los marcadores). Puede haber varios recorridos por mapa.
- **Cada keyframe** guarda la posición, la orientación (con alabeo), el zoom y **la velocidad del tramo que llega a él** (m/s). El
  primero no tiene tramo (salvo en bucle: el del último al primero); sus segundos son los del **viaje** desde donde esté la cámara.
  Al añadir un keyframe valen `bookmarks.route_speed` (m/s) y `bookmarks.route_time` (s); luego se cambian en el configurador o, la
  velocidad, con Touch Portal.
- **Montarlo** (Touch Portal → *Routes*, en F11): coloca la cámara y *Add keyframe*; repite. *Delete last keyframe*, *New route*
  y *Next / Previous route* para elegir cuál.
- **Retocarlo desde el juego:** el recorrido elegido tiene un **keyframe actual**. *Next / Previous keyframe* y *Go to keyframe
  number* llevan la cámara a él (dos pulsaciones = sin viaje); colócala con los ejes y *Replace keyframe* (conserva su
  velocidad), *Insert keyframe after* o *Delete current keyframe*. *Speed: faster / slower* cambia la velocidad del tramo que
  llega al keyframe elegido, por escalones (…, 20, 25, 30, 40, 50, 60, 70, 80, 100, 120, 150… m/s).
- **Reproducir:** *Play* lleva la cámara al primer keyframe y sigue; sin bucle arranca y se para suave en el último. **Dos
  pulsaciones seguidas** = **corte** (empieza en el primero sin viaje). *Play route number* lo elige y lo reproduce de una vez.
  Desde otra vista de DCS entra en F11 y empieza ya en el primer keyframe.
- **Dejarlo preparado:** *Route: go to route number* (acción propia de Touch Portal y de Stream Deck, con el número de recorrido
  y el de keyframe) **elige el recorrido para esa instancia** y lleva la cámara a ese keyframe (dos pulsaciones = sin viaje), sin
  reproducirlo; luego *Play* lo reproduce. Los recorridos son los mismos en las dos instancias (comparten el archivo), pero cada
  instancia tiene **su recorrido elegido**: puedes dejar uno preparado en cada una y lanzarlos con *Play* en cada instancia.
- **Bucle:** *Loop (on / off)*; del último vuelve al primero sin tirón.
- **La forma:** una curva **siempre redondeada** (B-spline) que empieza en el primer keyframe y acaba en el último; por los de en
  medio **no pasa exactamente**: se acerca a ellos sin picos ni lazos (en una esquina de 90°, corta un sexto de la diagonal).
  Cuanto más juntos los keyframes, más se ciñe a ellos.
- **El ritmo:** cada tramo va a **su velocidad constante** (de donde la cámara pasa más cerca de un keyframe a donde pasa más
  cerca del siguiente). Entre dos tramos la velocidad cambia **poco a poco**, en los segundos de la **transición** del recorrido
  (`bookmarks.route_blend` o la suya, en el configurador); sin bucle, también tarda eso en arrancar y en frenar. Si la trayectoria
  da la vuelta en un keyframe (ir y volver, un bucle de dos keyframes), la cámara frena hasta parar ahí y vuelve a arrancar. Dos
  keyframes en el mismo sitio = la cámara para, gira (y hace zoom) sin moverse durante los segundos del segundo, y sigue.
- **Giro y zoom:** llegan a la orientación y al zoom de cada keyframe cuando la cámara pasa por su sitio, sin pasarse.
- **Salir cuando quieras:** **mover cualquier eje** suelta el recorrido con la velocidad que llevaba; *Stop* lo para en seco. También
  lo acaban un marcador, un salto de grupo, la vista de avión o salir de F11.
- **Seguimiento:** con el seguimiento, la posición va por el recorrido y la cámara mira al avión seguido. Nivelado, cámara en mano y
  zoom automático funcionan como siempre. **Zoom:** si todos los keyframes lo tienen, el recorrido lo lleva; si mueves el zoom, deja
  de mandar en él hasta la próxima vez.
- **Configurador:** Marcadores → Recorridos. El mod relee el archivo cuando cambia, también con la misión en marcha.

## Elegir y tomar

Para realizar en directo, los botones de la acción *Aircraft view* (Touch Portal) se reparten en dos clases:

- **Elegir** (no mueven la cámara): *avión* anterior / siguiente (todos los aviones de la misión, en orden natural de sus nombres),
  *vista onboard* anterior / siguiente (las cámaras del tipo del avión elegido) y *marcador* anterior / siguiente (los de F11). Al
  guardar, borrar o ir a un marcador o una cámara, lo elegido pasa a ser ese.
- **Tomar** (llevan la cámara a lo elegido; desde fuera de F11 entran antes): **Órbita** (persecución sobre el avión elegido),
  **Onboard** (en la cámara elegida), **Libre** (al marcador de F11 elegido, y con el seguimiento encendido el objetivo pasa a ser el
  avión elegido), **Órbita libre** y **Cabina**. **Dos pulsaciones seguidas** = **corte**, sin viaje.
- **Tomar seguimiento** (*Take: tracking*): enciende a la vez el seguimiento y el seguimiento fijo sobre el **avión elegido**, sin
  cambiar de vista ni mover la cámara de sitio (en F11 y en la órbita libre). Con otro avión elegido, pasa a él; con el mismo,
  apaga los dos. Sigue solo a ese avión o, con el **modo grupo**, a su formación. El botón *Tracking* de siempre queda como
  **seguimiento automático**: sigue al grupo más cercano al centro y cambia solo. Estado *Taken tracking* (`take_track`) y su evento.
- **Seguimiento fijo:** al encenderlo, su objetivo es el avión que está en cámara (no el elegido) y su grupo; si eliges otro avión, no cambia hasta que pulsas **Libre** (*Take: free camera*), que lo pasa al elegido. Así,
  si una formación se separa, cada instancia puede seguir a una parte.
- **En cámara** (estado de Touch Portal): el avión seguido (con la órbita de grupo, los números de su formación: `1-2-3-4`), el grupo
  seguido en F11 o el avión al que mira la cámara.

Con `views.buttons = 'select'` (el paquete) **los botones del mando hacen lo mismo**: F2 = Órbita, Ctrl der.+F2 = Onboard, F11 = Libre,
avión y marcador siguiente / anterior = elegir. Con `'direct'` hacen lo del apartado siguiente.

## Vistas y cambio de avión

Con `views.buttons = 'direct'`, los botones de `views` (configurador → Funciones → Vista de avión):

- `views.f2`: vista de avión en **persecución**; `views.object`: **onboard**; `views.orbit_free`: **órbita libre**; `views.free`: entra
  en F11 o, si ya estás en ella con la vista de avión, la apaga. El F11 del mod es «F11 Jump to free camera» (`iCommandViewFreeJump`):
  entra en la cámara libre desde la vista actual (la F11 de serie de DCS lleva la cámara a un aeropuerto).
- `views.next_aircraft` / `views.prev_aircraft`: **en F11**, giran la cámara (sin moverla) hacia el **grupo de aviones siguiente o
  anterior en pantalla** (siguiente = el más cercano a la derecha; da la vuelta), que pasa a ser el objetivo del seguimiento durante
  `track.hop_hold` segundos; **con la vista de avión**, el líder del grupo siguiente / anterior; **fuera de F11**, entran en F11 con
  la vista de avión sobre él.

## Profundidad de campo (DCS-Depth-of-Field)

Si tienes instalado el mod aparte **DCS-Depth-of-Field** (v0.7.0 o posterior: profundidad de campo de cámara de verdad, también en
F11, con perfiles de lente), Camera6DOF lo maneja sin configurar nada.

**Enfoque automático.** Solo con el **seguimiento** encendido: en la cámara libre y en la órbita libre enfoca el avión del grupo
seguido más próximo al centro de la imagen; en la órbita y en onboard, el avión de la vista. Se manda cada fotograma la distancia de
su plano de enfoque (a lo largo del eje de la cámara). Sin seguimiento y sin foco tomado (o fuera de F11), DCS-Depth-of-Field usa su
propio enfoque automático.

**Cambio de foco de cine (Touch Portal, acción *Depth of field*).** Elegir no cambia nada; *tomar* lo aplica con la transición
de DCS-Depth-of-Field (`transition` en su `LensDOF.cfg`, 2 s):

- **Foco:** *avión anterior / siguiente* recorre una lista propia de los aviones de la misión (independiente de la cámara: puedes
  enfocar un avión mientras la cámara sigue a otro; la primera entrada es *Automático*). *Tomar* lleva el foco a ese avión, aunque se
  mueva durante la transición, y luego lo **sigue** (el foco va con el avión); con *seguir al objetivo* apagado lo deja **fijo** a esa
  distancia. *Tomar* con
  *Automático* elegido, o *Foco: automático*, devuelve el enfoque automático. *Foco: tomar / automático (alternar)* hace las dos
  cosas en un solo botón: toma el elegido o, si el foco ya está tomado, vuelve al automático (estado *foco tomado* On / Off, con su
  color, para que el botón se ponga verde).
- **Punto elegido:** *Foco: tomar el punto del centro* (o **Ctrl+Mayús+F6**, la tecla de DCS-Depth-of-Field) enfoca lo que hay en
  el centro de la imagen y lo **sigue**: se apunta al casco del piloto, a la cola de otro avión o a un edificio y se pulsa. Si el
  punto está en un avión (a menos de 40 m de su centro) va con ese avión, maniobre lo que maniobre y se mueva la cámara lo que se
  mueva; si no, queda fijo en el mundo. El enfoque va hasta él con la transición. Se suelta con *Foco: automático*, con
  **Ctrl+Mayús+F5** o tomando el foco de un avión. Es un punto rígido, no sigue la imagen (si el piloto mueve la cabeza, el punto no
  va con ella), y hace falta DCS-Depth-of-Field v0.11.0 o posterior.
- **Diafragma:** *abrir / cerrar un paso* elige el número f; *tomar* pasa a él poco a poco.
- **Lente:** *perfil anterior / siguiente* elige perfil; *tomar* pasa de una lente a otra mezclando sus características. El estado
  *Focal length for the current zoom* da la distancia focal que corresponde al zoom de la cámara en ese momento (la equivalente
  en formato completo, o en el sensor que tenga puesto DCS-Depth-of-Field), para verla en el botón de tomar la lente.
- *Encender / apagar*, *modo de enfoque automático* y *aviso en pantalla* (el de DCS-Depth-of-Field, que se ve también en multijugador).

Cada elección sale en el aviso en pantalla de DCS-Depth-of-Field («Foco elegido: …», «Lente elegida: …», «Diafragma elegido: …»).

**Ajustes (acción *Depth of field: set a value*).** Cualquier ajuste de `LensDOF.cfg` (número f, fuerza, radio, muestras, sensor,
efectos, autofoco, transición, aviso…) y el perfil por su nombre, con su valor y *Instant* o *With transition*. Varias acciones en
el mismo botón componen ajustes rápidos. No se guardan en `LensDOF.cfg`.

**Estados** para Touch Portal: profundidad de campo (*Sin instalar*, *Apagado*, *Encendido*), perfil y perfil elegido, número f y
número f elegido, distancia enfocada, de dónde sale el enfoque (*Camera6DOF*, *modelo*, *centro*, *fijo*), avión elegido y su distancia,
avión tomado, estado del foco (*Automático*, *Transición*, *Fijo*, *Siguiendo*), seguir al objetivo y aviso en pantalla (*On*/*Off*) y
duración de la transición.

Sin DCS-Depth-of-Field todo esto no hace nada. En `Logs\Camera6DOF_Engine.log` las líneas `profundidad de campo:` dicen de dónde
sale el enfoque (y cada foco tomado).

## Touch Portal

### Plugin

`TouchPortal\Camera6DOF.tpp` maneja el mod desde Touch Portal (móvil o tablet) sin quitar el foco a DCS. Es PowerShell de Windows:
no hay que instalar nada más. **El plugin está en inglés** (Touch Portal no traduce las opciones); los textos que manda el mod
(avisos, «Automatic»…) van en el idioma del mod.

**Instalación.** En Touch Portal (PC): *Settings → Plug-ins → Import plug-in* → `Camera6DOF.tpp`, acepta el aviso y reinicia Touch
Portal si lo pide. **Al actualizar** a una versión con plugin nuevo hay que reimportarlo (`Actualizar.cmd` lo avisa).

**Ajustes** (*Settings → Plug-ins → Camera6DOF*): puerto de órdenes de la instancia 1 (47713) y de la 2 (47714) —son `udp_port` + 100
de cada instancia—, puerto de estado (47700), carpeta de Saved Games de cada instancia (la de la 2, vacía si solo usas una), si el
destino sigue a la ventana de DCS activa y si el plugin arranca el vigilante de cambio de ventana (ver «Varias instancias de DCS»).

**Acciones**, en seis grupos. Todas terminan con la instancia: *Active instance* (la de destino; es la que viene puesta), *Instance
1*, *Instance 2* o *Both*. Con una sola instancia de DCS no hay que tocarla.

| Grupo | Acción | Opciones | Mantener pulsado |
|---|---|---|---|
| Camera | Camera function | Tracking, Locked tracking, Level horizon, Auto zoom, Group framing, Handheld camera, Alternative translation / turn speed, Recorder, Aircraft view, Group orbit × Toggle / Turn on / Turn off | activo mientras se pulsa |
| Camera | Base speed | Translation + / −, Turn + / −, Reset | se repite |
| Aircraft view | Choose, take, go now | *Choose* (elige sin mover la cámara): avión, cámara a bordo y marcador siguiente / anterior. *Take* (lleva la cámara a lo elegido): orbit, onboard, free camera, free orbit, cockpit. *Cockpit: leave / return*. *Go now*: avión siguiente / anterior, líder del grupo. *View*: F2, onboard, F11, free orbit | — |
| Bookmarks | Bookmark | Save, Next, Previous, Delete, Go to number (con el número) | — |
| Routes | Route | Add / delete last keyframe, New route, Next / previous route, Play, Stop, Loop, Next / previous keyframe, Replace, Insert after, Delete current keyframe, Play route number, Go to keyframe number, Choose: next / previous keyframe, Take: chosen keyframe, Speed: faster / slower | — |
| Depth of field | Focus, aperture, lens | On / off; Focus: previous / next aircraft, take, follow the target, automatic, take / automatic (toggle); Aperture: open / close one stop, take; Lens: previous / next profile, take; Autofocus mode; On-screen notice | — |
| Depth of field | Set a value | ajuste de `LensDOF.cfg` (o perfil), valor, *Instant* / *With transition* | — |
| Instances | Switch DCS window and target | Instance 1, Instance 2, The other instance (trae al frente esa ventana y la hace destino; necesita el vigilante, ver «Varias instancias de DCS»); Target only: instance 1 / 2 / toggle | — |

**Estados**, agrupados igual (*Camera6DOF · Camera*, *· Aircraft view*, *· Bookmarks*, *· Routes*, *· Depth of field*, *· Status*,
*· Instances*): estado de la instancia (*In mission*, *No mission*, *Not responding*, *Disconnected*), vista, interruptores (*On* /
*Off*), velocidades base, último aviso, objetivo del seguimiento (grupo, tipo, aviones, distancia, altitud, altura y velocidad),
aeronave en vista y grupos siguiente / anterior, lo elegido y lo que está en cámara (con el anterior y el siguiente de cada lista),
marcadores, recorridos, modo cabina y profundidad de campo; y, en *· Instances*, la ventana de DCS activa y si el vigilante de
cambio de ventana está en marcha (*Window switcher*, con su evento *Window switcher changes*). Los nombres son los del editor de misiones.

- Son los de la **instancia de destino** (`camera6dof.cur.…`) y, además, los de la **instancia 1** en el grupo *Camera6DOF ·
  Instance 1* (`camera6dof.i1.…`), que el plugin crea al arrancar: son los que usa la página del paquete en su mitad izquierda.
- Con **dos instancias** (la carpeta de la segunda en los ajustes, o en cuanto la segunda responde una vez) el plugin crea también
  los de la segunda, en *Camera6DOF · Instance 2* (`camera6dof.i2.…`). Con una sola, la mitad derecha de la página queda sin datos.

**Botones que cambian solos.** Hay un evento por dato, con la instancia en el mismo desplegable que el valor (*«When tracking becomes
Instance 1: On»*). Para los botones de vista usa *Free camera (F11) active*, *Onboard view active*, *External view active* y *Free
orbit active*: se apagan solos al cambiar de vista. Para el texto: el evento sobre el dato (o los eventos *Refresh text*, A y B) y
debajo *Change button text* con el valor del estado.

**Botones del mando para Touch Portal.** El evento *Controller button* (grupo *Controller buttons*) salta con *«1: Pressed»* al
pulsar el botón 1 de `tp_buttons` (configurador → Funciones → Botones para Touch Portal) y con *«1: Released»* al soltarlo. Pon en
él las acciones que quieras; si son las mismas que las de un botón de la página, mételas en un *Flow* y llámalo desde los dos sitios.
Con dos instancias de DCS las dos leen el mismo mando: el plugin no repite el aviso de la segunda.

Las instancias solo publican su estado durante una misión. Si un botón no hace nada, mira `%TEMP%\Camera6DOF_TouchPortal.log` y
`Logs\Camera6DOF_Hook.log` de la instancia (cada orden aparece como `boton remoto: …`).

**Páginas hechas con el plugin anterior (en español).** Sus botones siguen mandando las órdenes, pero sus eventos (los colores y
textos que cambian solos) ya no saltan, porque los valores son otros (*Instance 1: On* en vez de *Instancia 1: On*). La página del
paquete ya está pasada. Para pasar una tuya: `python3 dev/touchportal/pagina_v29.py pagina.tpz2 salida.tpz2` (del repositorio), o
rehacer sus eventos a mano.

### Página «Camera6DOF Airshow»

`TouchPortal\Camera6DOF-Airshow.tpz2` es una página de 13 × 8 (horizontal): columnas 1–6, instancia 2 (*IZQUIERDA*); columna 7,
cámara en mano y boost de traslación y de giro de las dos y, arriba, *SWITCHER* (el vigilante de cambio de ventana: verde
si está en marcha, rojo si no); columnas 8–13, instancia 1 (*CENTRO*). Se importa con *Importar página*
después del plugin.

| Fila | Cada instancia |
|---|---|
| 1 | profundidad de campo: ◀ avión · **ENFOCAR AVIÓN** · avión ▶ |
| 2 | profundidad de campo: ◀ abrir un paso · **APERTURA** · cerrar un paso ▶ |
| 3 | profundidad de campo: ◀ perfil de lente · **LENTE** · perfil de lente ▶ |
| 4 | nivelado · modo grupo · botón de instancia (pasa el foco a esa ventana de DCS, la hace destino y muestra lo que está **en cámara**) · seguimiento automático · seguimiento fijo |
| 5 | **ÓRBITA** · **SEGUIMIENTO** (tomar seguimiento, con el grupo seguido) · encuadre de grupo |
| 6 | ◀ avión · **ÓRBITA LIBRE** · avión ▶ |
| 7 | ◀ vista onboard · **ONBOARD** · vista onboard ▶ |
| 8 | ◀ marcador · **LIBRE** · marcador ▶ |

Las flechas **eligen** y muestran a qué pasarían (avión, vista, marcador, avión del foco, número f o lente); los botones del centro **toman**: los de vista se ponen verdes
cuando esa es la vista de la instancia. En la profundidad de campo (con DCS-Depth-of-Field), el centro muestra lo elegido:
*ENFOCAR AVIÓN* lleva el foco al avión elegido (se pone verde); pulsado otra vez vuelve al enfoque automático, salvo si entretanto
has elegido otro avión: entonces pasa el foco a ese. *APERTURA* y
*LENTE* pasan al número f y al perfil elegidos con la transición.

### Página «Camera6DOF Recorridos»

`TouchPortal\Camera6DOF-Recorridos.tpz2` (8 × 5, necesita el plugin v40 o posterior) es para **crear, editar y previsualizar los
recorridos de cámara** desde la tableta. Funciona como la página Airshow: **las flechas eligen** (y dicen qué elegirían) y **el
botón del centro toma** lo elegido; pulsado dos veces seguidas, **sin viaje** (corte). Todo va a la **instancia activa**: vale con
una o con dos instancias de DCS. Los keyframes se guardan con la cámara libre (F11) tal como esté (posición, orientación y zoom),
a `bookmarks.route_speed` m/s; los nombres, las velocidades y la transición se cambian en el configurador (Marcadores y DCS →
Recorridos), y la velocidad de cada tramo también aquí.

| Fila | Botones |
|---|---|
| 1 | ◀ recorrido · **RECORRIDO** (el elegido: nombre, posición, keyframes y duración; pulsado lo **reproduce**, verde mientras va y dice por qué keyframe pasa) · recorrido ▶ |
| 2 | ◀ keyframe · **KEYFRAME** (el elegido; pulsado **lleva la cámara** a él) · keyframe ▶ |
| 3 | más despacio · **VELOCIDAD** del tramo que llega al keyframe elegido (m/s) · más deprisa |
| 4 | añadir al final · insertar detrás del elegido · sustituir el elegido (por la cámara) · borrar el elegido |
| 5 | nuevo recorrido · borrar el último · parar · bucle (verde si está puesto) · cámara libre F11 |

Para revisar un recorrido: elige un keyframe con las flechas (la cámara no se mueve), tómalo con el centro, corrígelo con los ejes y
*SUSTITUIR*. Mover un eje durante la reproducción la suelta.

### Control remoto desde otros programas

El plugin usa un canal UDP local que también puede usar otro programa **del mismo PC** (activado por defecto):

- Cada instancia escucha órdenes en `127.0.0.1:` **`udp_port` + 100** y publica su estado en `127.0.0.1:47700` (lo escucha el plugin de
  Touch Portal) y en `127.0.0.1:47701` (el de Stream Deck) dos veces por segundo y en cuanto algo cambia (todas las instancias en los
  mismos puertos; se distinguen por su puerto de órdenes).
- Las órdenes hacen lo mismo que los botones, también en las funciones sin botón. Las que llegan con DCS en el menú se descartan, una
  orden de «mantener» se suelta sola si deja de repetirse, y los cambios de vista a menos de 0,35 s de otro se ignoran.
- `remote = { enabled = true, port = 47713, notify_port = 47700, notify_port2 = 47701, state_hz = 2 }` (normalmente no hace falta
  tocarlo).
- **Probarlo sin Touch Portal:** con DCS en una misión, `Scripts\Camera6DOF\Camera6DOF-RemoteTest.cmd` muestra el estado de cada
  instancia y manda órdenes con el teclado (cierra antes Touch Portal: los dos escuchan en el 47700).

```
orden:  C6R1 <ms> <funcion> <op>
        ms      = hora de envío en milisegundos desde 1970 (UTC); se descartan las de más de 5 s
        funcion = boost_move boost_turn level track sticky autozoom group_fit shake move_up move_down turn_up turn_down
                  bm_save bm_next bm_prev bm_delete bm_goto view_f2 view_object view_free aircraft_next aircraft_prev
                  instance_switch speed_reset record chase chase_leader chase_orbit ping
                  sel_ac_next sel_ac_prev sel_view_next sel_view_prev sel_bm_next sel_bm_prev (elegir)
                  take_orbit take_onboard take_free take_orbit_free take_track view_orbit_free take_cockpit cockpit_swap (tomar)
                  rt_add rt_del rt_new rt_next rt_prev rt_loop rt_play rt_stop rt_kf_next rt_kf_prev rt_kf_set rt_kf_ins
                  rt_kf_del rt_kf_sel_next rt_kf_sel_prev rt_kf_take rt_kf_spd_up rt_kf_spd_down (recorridos)
                  dof_toggle dof_mode dof_osd dof_ac_next dof_ac_prev dof_focus_take dof_follow dof_auto dof_focus_toggle
                  dof_point_take
                  dof_f_open dof_f_close dof_f_take dof_profile_next dof_profile_prev dof_profile_take
                  (profundidad de campo, si está DCS-Depth-of-Field)
        op      = tap | toggle | on | off | down | up   (down se repite cada 0,5 s mientras se mantiene)
                  bm_goto, rt_goto y rt_kf_goto llevan un número en lugar de op: C6R1 <ms> bm_goto 3;
                  rt_route_goto, recorrido y keyframe: C6R1 <ms> rt_route_goto 2 1
                  ajuste de DCS-Depth-of-Field: C6R1 <ms> dof_set <0|1> <clave> <valor>   (1 = con transición)
estado: C6S1 <puerto de órdenes> inst=<carpeta> mission=0|1 view=free|object|external|other|none track=0|1 sticky=0|1 level=0|1
        boost_move=0|1 boost_turn=0|1 autozoom=0|1 group_fit=0|1 shake=0|1 speed_move=<m/s> speed_turn=<grados/s> ver=<versión>
        rec=0|1 chase=0|1 chase_grp=<grupo> bm=<i>/<n> bm_name= grp=<i>/<n> grp_name= msg=<último aviso>
        tgt=<grupo seguido> tgt_type= tgt_n= tgt_dist=<m> tgt_alt=<m> tgt_agl=<m> tgt_spd=<m/s>   (sin seguimiento: vacío y -1)
        vmode=free|ext|none veh=<grupo en vista> veh_unit= veh_type= veh_n= nxt= nxt_n= prv= prv_n=
        bmv_n= bmv_cur= bmv_ni= bmv_next= bmv_pi= bmv_prev=   cam=<en cámara>
        sel_<ac|vw|bm>=<elegido> sel_<..>_i= sel_<..>_n= sel_<..>_pi= sel_<..>_prev= sel_<..>_ni= sel_<..>_next=
        rt=<recorridos> rt_cur=<keyframe actual> cockpit=0|1|2 (modo cabina: apagado, dentro, fuera)
        dof=-1|0|1 (profundidad de campo: -1 sin DCS-Depth-of-Field) dof_prof=<perfil> dof_prof_sel=<elegido> dof_f=<número f>
        dof_f_sel=<elegido> dof_focus=<m> dof_src=centro|modelo|externo|fijo dof_mode=0|1|2 dof_osd=0|1 dof_trans=<s>
        dof_mm=<distancia focal del zoom actual, mm; 0 sin dato>
        dof_sel=<avión elegido> dof_sel_i= dof_sel_n= dof_sel_dist=<m> dof_phase=auto|transicion|fijo|siguiendo
        dof_follow=0|1 (seguir al objetivo) dof_tgt=<avión tomado>
        dof_sel_prev= dof_sel_next= dof_f_prev= dof_f_next= dof_prof_prev= dof_prof_next= (lo que elegirían las flechas)
        (textos codificados como en una URL: %20 = espacio, UTF-8; i = 0 = ninguno)
aviso:  C6E1 <puerto de órdenes> tpbtn <1-8> <1|0>   (botón del mando para Touch Portal pulsado / soltado; se manda en el acto)
```

## Stream Deck

`StreamDeck\com.deliverator.camera6dof.streamDeckPlugin` maneja el mod desde un Stream Deck de Elgato con las **mismas funciones que
el plugin de Touch Portal** y las dos instancias de DCS. Puede estar en marcha a la vez que Touch Portal (cada plugin escucha el
estado del mod en su puerto). **El plugin está en inglés**; los textos que manda el mod van en el idioma del mod.

**Requisitos.** Windows, la aplicación Stream Deck **6.4 o posterior** (trae el Node.js con el que funciona el plugin: no hay que
instalar nada más) y Camera6DOF v0.36.0 o posterior.

**Instalación.** Doble clic en `com.deliverator.camera6dof.streamDeckPlugin` y acepta en Stream Deck. Las acciones salen en la lista
de la derecha, en la categoría **Camera6DOF**. **Al actualizar** a una versión con plugin nuevo, doble clic otra vez en el archivo
nuevo; si Stream Deck dice que ya está instalado, desinstálalo antes (*Preferencias → Plugins*) y repite.

**Acciones.** Se arrastra una a una tecla y se elige qué hace en el panel de abajo:

| Acción | Opciones | Mantener pulsada |
|---|---|---|
| Camera function | Tracking, Locked tracking, Level horizon, Auto zoom, Group framing, Handheld camera, Alternative translation / turn speed, Recorder, Aircraft view, Group orbit × Toggle / Turn on / Turn off / On while held | con *On while held*, activa mientras se pulsa |
| Base speed | Translation + / −, Turn + / −, Reset | se repite |
| Aircraft view | *Choose* (avión, cámara onboard, marcador: siguiente / anterior), *Take* (orbit, onboard, free camera, free orbit, tracking, cockpit), *Cockpit: leave / return*, *Go now*, *View* | — |
| Bookmark | Save, Next, Previous, Delete, Go to number | — |
| Route | keyframes, Play, Stop, Loop, Play route number, Go to keyframe number | — |
| Route: go to route number | número de recorrido y de keyframe: lo elige y lleva la cámara a ese keyframe, sin reproducirlo | — |
| Depth of field | foco, diafragma y lente (elegir y tomar), encender / apagar | — |
| Depth of field: set a value | un ajuste de DCS-Depth-of-Field con su valor, al momento o con transición | — |
| Instances | Instance 1 / 2 / The other instance (cambian la ventana de DCS y el destino), Target only | — |
| Status display | no manda nada: enseña un dato de la misión | — |

Todas (menos *Instances*) terminan con **DCS instance**: *Active instance* (la de destino; es la que viene puesta), *Instance 1*,
*Instance 2* o *Both*. Con una sola instancia de DCS no hay que tocarla. Una tecla con instancia fija lleva su número abajo a la
izquierda.

**Lo que enseña cada tecla.** El plugin dibuja la tecla: arriba el rótulo de la función, en el centro su dato (el avión que elegiría
la flecha, el grupo seguido, el número f, el recorrido…) y abajo su posición en la lista (`[3/6]`). El fondo dice el estado: **verde**
con una franja blanca = encendido (seguimiento, vista activa, recorrido en marcha, instancia de destino…), **ámbar** = a medias
(modo cabina con la cámara fuera de la cabina), azul = apagado y **gris** = sin datos de esa instancia (DCS cerrado o en el menú).
Los nombres largos se parten en líneas y bajan de tamaño. En *Key display* se cambia todo eso tecla a tecla: **Label** (el rótulo;
vacío = el automático), **Shows** (el dato: *Automatic*, *Nothing* o cualquiera de los estados del mod —los mismos que en Touch
Portal—) y **Lights up with** (el estado que la enciende). Con *Status display* y *Shows* se hace una tecla que solo enseña un
dato: distancia al objetivo, velocidad, marcador actual, enfoque, último aviso…

Si le pones un icono o un título propio a la tecla en Stream Deck, mandan los tuyos.

**Ajustes del plugin** (en el panel de cualquier tecla, *Plugin settings*; valen para todas): puerto de órdenes de la instancia 1
(47713) y de la 2 (47714) —son `udp_port` + 100 de cada instancia—, puerto de estado (47701, `remote.notify_port2` del mod), carpeta
de Saved Games de cada instancia (la de la 2, vacía si solo usas una), si el destino sigue a la ventana de DCS activa y si el plugin
arranca el vigilante de cambio de ventana (ver «Varias instancias de DCS»). Debajo sale la versión del plugin y el estado de cada
instancia, para comprobar de un vistazo que el mod responde.

**Lo que no tiene** respecto a Touch Portal: los eventos (en Stream Deck la tecla ya enseña el estado), los botones del mando para
Touch Portal y una página hecha: las teclas se colocan a mano. El modelo de 15 teclas da para una página por tema (vistas y aviones,
seguimiento y zoom, marcadores y recorridos, profundidad de campo) con las carpetas o páginas de Stream Deck.

**Si no funciona:** el registro del plugin es `%TEMP%\Camera6DOF_StreamDeck.log` (dice a qué puertos manda, cada orden y cuántos
estados recibe de cada instancia). Teclas en gris con DCS en una misión = no llega el estado: comprueba que el mod es v0.36.0 o
posterior (en `Logs\Camera6DOF_Hook.log` debe salir «estado a 127.0.0.1:47700 y 47701») y los puertos de los ajustes.

## Multijugador

El mod funciona igual en un jugador y en multijugador (también como espectador). En multijugador solo se ven los aviones que DCS
comunica al cliente, solo se puede ver la cabina del avión propio y los textos en pantalla no salen (quedan en el log). Si la cámara
no se mueve en un servidor, el servidor bloquearía `LoSetCameraPosition`: envía los logs.

### Varias instancias de DCS

Cada instancia usa su carpeta de Saved Games (`DCS`, `DCS.instancia1`…) y su `Config\Camera6DOF.lua`. **Pon un `udp_port` distinto en
cada una** (p. ej. 47613 y 47614; configurador → Avanzado → El mod): el control remoto de cada una escucha en `udp_port` + 100,
que es como Touch Portal y el vigilante las distinguen.

**Pasar de una instancia a otra con un botón.** Solo la ventana con el foco recibe el mando, así que el mod solo actúa en esa.
Asigna los mismos botones en el `Camera6DOF.lua` de **cada** instancia (configurador → Funciones → Dos instancias de DCS):

- `instance.switch`: pasa a la **otra** instancia (a la siguiente, si hay más de dos).
- `instance.to1` e `instance.to2`: pasan a la **instancia 1** o a la **2**, sea cual sea la activa. La 1 es la de `udp_port` más
  bajo (con los puertos del plugin tal como vienen, la misma que su *Instance 1*).

```lua
instance = { switch = { src = 'JOY_BTN3' }, to1 = { src = 'JOY_BTN7' }, to2 = { src = 'JOY_BTN8' } },
```

**El vigilante.** El cambio de ventana lo hace un pequeño programa aparte (PowerShell), el *vigilante*, porque DCS no puede
ponerse a sí mismo en primer plano. Hay dos formas de tenerlo en marcha, y nunca hay dos a la vez:

- **Con Touch Portal, no hay que hacer nada:** el plugin lo arranca solo (oculto) cuando hay dos instancias y lo vuelve a arrancar
  si se cierra; termina con Touch Portal. Su estado *Window switcher* (*Running* / *Not running*) dice si está en marcha, y el
  ajuste *Start the window switcher automatically* lo desactiva.
- **Sin Touch Portal:** ejecuta `Scripts\Camera6DOF\Camera6DOF-SwitchHelper.cmd` y déjalo abierto o minimizado (para que arranque
  con Windows, pon un acceso directo en `shell:startup`).

Si DCS va como administrador, el vigilante también tiene que ir como administrador (entonces, con `Camera6DOF-SwitchHelper.cmd`).

Una ventana que ya está delante no se toca: pulsar el botón de la instancia que ya tienes activa no hace nada (antes la volvía a
activar, y eso le quitaba un instante el mando a DCS). El vigilante trae al frente la ventana de DCS pedida y la deja **activa con el foco del teclado** (y lleva el puntero dentro si
estaba fuera). Con una ventana en pantalla completa exclusiva puede fallar: usa «ventana sin bordes». Al cambiar de instancia, los
ejes de la que pierde el foco vuelven a 0 hasta que los muevas (si no, un stick desviado la dejaría girando sola).

El vigilante también publica qué ventana está activa: con el ajuste del plugin *Target follows the active DCS window* (*Yes* por defecto),
la instancia en la que haces clic (o a la que pasas con Alt+Tab) pasa a ser el **destino actual** de Touch Portal. Si no cambia de
ventana, mira `Logs\Camera6DOF_Switch.log` y `%TEMP%\Camera6DOF_SwitchHelper.log` (cada cambio queda apuntado, con lo que
Windows contestó), y `%TEMP%\Camera6DOF_TouchPortal.log`.

## Limitaciones conocidas

- **Entrada compartida:** el mod añade una capa de entrada que toma los ejes y botones de los dispositivos configurados. Si los
  usabas para otra cosa en el avión, pueden dejar de responder en F11 (con `cockpit_release`, fuera de F11 vuelven a ser de DCS).
- **Cabina (F1):** el mod solo la mueve con el modo cabina. **Pausa:** la cámara funciona también con el juego en pausa.

## Si algo no funciona

**La cámara se mueve sola.** Hay dos causas posibles, y los logs dicen cuál es:

- **La mueve DCS, no el mod.** `Camera6DOF_Engine.log` compara la cámara al empezar cada fotograma con la que dejó el anterior y,
  si DCS la ha girado o desplazado por su cuenta, anota `la camara se mueve sola: DCS la gira … grados/s` (solo si dura: más
  de 0,8 °/s durante dos tramos seguidos de 3 s, pasados 3 s desde que entraste en F11 y sin mirar casi en vertical). Suele ser una
  asignación de DCS en la cámara libre (Opciones → Controles, categoría de las vistas) de otro mando, del ratón o de un
  dispositivo virtual (p. ej. el emulador de 3Dconnexion): DCS la aplica sin zona muerta, así que un eje que no vuelve del todo
  al centro basta para que gire despacio. Quita esa asignación en DCS.
- **Un eje del mod se ha quedado puesto.** Cuando un eje lleva 10 s desviado sin cambiar y fuera de su zona muerta,
  `Camera6DOF_Hook.log` anota `eje quieto: <eje> de <mando> lleva 10 s en <valor>`. Suele ser que DCS dejó de mandar el cambio
  del eje porque su ventana perdió el foco un momento: el mod suelta los ejes cuando el vigilante de cambio de ventana ve que
  la ventana pierde el foco o que él mismo la activa; sin el vigilante en marcha no se entera. Basta con mover el eje para
  recuperarlo. (Un valor quieto dentro de la zona muerta no mueve nada y no se anota.)
  Antes, a los 2 s, anota `eje parado: …` con los últimos valores que llegaron de ese eje: si iban hacia el centro y se
  cortaron (p. ej. 0,9, 0,7, 0,41 y nada más), DCS no mandó la vuelta al centro.

  DCS entrega a veces los valores de un eje desordenados: los manda en tandas (unos 16 ms, todos con la misma hora) y, detrás del
  centro, llega uno de antes de la misma tanda. Por eso el mod **suelta los ejes colgados** (`axis_release`, 1 s; solo actúa en los ejes
  que se leen por DCS, así que en el configurador solo aparece —Avanzado → El mod, bajo «Lectura de los mandos»— cuando esta no
  es «Directa»):
  - si en la última tanda llegó el centro y ya no llega nada, el stick está quieto en el centro: lo pone a 0 en 0,06 s;
  - si venía deprisa hacia el centro, a los 0,25 s;
  - si venía bajando despacio hacia el centro (0,05 como poco en el último medio segundo) y se quedó a medias, a los
    `axis_release` segundos sin ningún valor nuevo.

  Un stick **sujeto quieto no se suelta**, lleve el tiempo que lleve sin mandar valores (hay mandos que al sujetarlos no mandan
  nada durante segundos), y uno sujeto contra el borde tampoco. Por eso queda un caso sin cubrir: un stick a fondo que se suelta
  y del que DCS no manda la vuelta se queda puesto hasta que lo mueves.

  Cada vez, `Camera6DOF_Hook.log` anota `eje soltado: …`. Si al sujetar un stick quieto la cámara se para, pon `axis_release` a 0
  (no soltar nunca) y manda el log. Un zoom en un eje sin muelle (palanca de gases): ponlo como eje absoluto (ver «Zoom»).

  **Lectura directa de los mandos.** El arreglo de fondo es no depender de lo que DCS entrega: el mod trae una DLL propia,
  `Scripts\Camera6DOF\c6input.dll`, que lee la posición real de cada mando con DirectInput (lo mismo que usa DCS; no toca
  DCS, no instala nada y no se conecta a nada). Con `input_source = "auto"` (configurador → Avanzado → El mod → «Lectura de
  los mandos») **cada eje pasa a leerse directamente del mando en cuanto, al moverlo, se comprueba que la DLL da lo mismo que
  DCS**; hasta ese momento (el primer movimiento de cada eje tras arrancar DCS) va por DCS. Un eje leído así no se puede
  quedar colgado ni se suelta mientras lo sujetas: `axis_release` y los avisos `eje parado` ya no le afectan. Con otra
  ventana delante vale 0. **Los botones, igual:** cada botón (y cada dirección de la seta) pasa a leerse del mando cuando, al
  pulsarlo dos veces, la DLL lo ve pulsado a la vez que DCS; desde entonces la pulsación sigue llegando por DCS (o por el mando,
  lo que llegue antes) pero **cuándo se suelta lo dice el mando**, así que un botón mantenido (el modificador, la velocidad
  aumentada, subir / bajar) no se puede quedar puesto si DCS no avisa de que se soltó. **Lo comprobado se recuerda** en
  `Config\Camera6DOF_Mandos.lua` (por mando y versión de la DLL): en las sesiones siguientes ejes y botones van por la lectura
  directa desde el primer momento. Si un eje ya comprobado deja de coincidir con DCS (otro mando en ese puerto, por ejemplo),
  vuelve a DCS y se olvida; borrar ese archivo hace que se compruebe todo otra vez. Si un eje no coincide con DCS, o un mando
  no lo encuentra la DLL, ese sigue por DCS como siempre; si la DLL no se puede cargar (un antivirus, por ejemplo), el log lo
  dice una vez y todo va por DCS; y si la lectura directa da un error en marcha, se apaga sola, suelta lo que tenía y todo
  vuelve a DCS. En `Camera6DOF_Hook.log`, líneas `entrada directa: …`: los mandos que ve la DLL (y lo `ya comprobado` de cada
  uno), cada eje o botón `comprobado`, cada vez que DCS se queda con un valor que no es el del mando (`DCS se quedo en … (eje
  colgado…)`, `DCS no aviso de que se solto … (boton colgado…)`) y un resumen por eje y de los botones cada minuto y al terminar
  la misión. `input_source = "compare"` solo compara y anota (la cámara va por DCS) y `"dcs"` no carga la DLL. Para actualizar
  la DLL hay que tener DCS cerrado (`Actualizar` avisa si no puede).

Los logs están en `Saved Games\DCS\Logs\`: **`Camera6DOF_Hook.log`**, **`Camera6DOF_Engine.log`** y **`Camera6DOF_Commands.log`**.
Ahí se ve qué dispositivos ha detectado, qué botones existen y qué hace el mod. Con `debug.overlay = true` salen además en pantalla
la lectura cruda de cada eje y los avisos. Si otro programa tiene un log bloqueado, el mod reintenta y, si dura, escribe en
`Camera6DOF_Hook.alt1.log`…; un log bloqueado nunca detiene el mod.

### Grabador

Para fallos difíciles de explicar con los logs: guarda, fotograma a fotograma, lo que el mod lee de DCS y lo que hace, y con eso se
puede volver a pasar la escena por el código fuera de DCS.

- **Encenderlo:** Touch Portal → *Camera* → *Recorder*, o `debug.record = true` para que grabe cada misión desde el principio.
- **Archivo:** `Logs\Camera6DOF_Rec_<fecha>_<hora>.c6r` (5 a 20 MB por minuto). Se para solo a los `debug.record_minutes` minutos y
  al terminar la misión; se guardan como mucho las `debug.record_keep` más recientes.
- **Qué hacer con él:** cuando algo falle, para la grabación y mándala con los logs, diciendo más o menos en qué momento pasó.

### Cuánto tarda el mod

Para saber si el mod quita fotogramas: con `debug.timing = true` (configurador → *Avanzado* → *Grabador* → *Medir lo que tarda el
mod*) el mod mide lo que tarda en cada fotograma y cada 30 s anota en `Logs\Camera6DOF_Hook.log` una línea como esta:

```
tiempos en 30 s: 2700 fotogramas | hook media 0.031 ms, max 0.25 | motor media 0.082 ms, max 0.61 | total media 0.113 ms, max 0.80 | fotogramas de mas de 1 ms: 0, de mas de 3 ms: 0 | reloj preciso (c6input.dll)
```

*hook* = leer los mandos, el control remoto y el modo cabina; *motor* = mover la cámara. A 90 fps cada fotograma dura 11 ms. El
configurador enseña el resumen de la última sesión en *Primeros pasos* («Lo que tarda el mod»). El reloj preciso es el de
`c6input.dll`; con `input_source = 'dcs'` (sin la DLL) solo vale la media. Medir no cuesta nada apreciable; apagado, no se mide.

**Diario de arranque** (para fallos al lanzar varias instancias): `%TEMP%\Camera6DOF_boot_journal.log`, común a todas las instancias.
Se desactiva con `debug = { journal = false }`.

## Desinstalar

Borra `Scripts\Hooks\Camera6DOF-hook.lua`, la carpeta `Scripts\Camera6DOF\`, `Config\Camera6DOF.lua` y, si quieres,
`Config\Camera6DOF profiles`, `Config\Camera6DOF_Cabinas.lua` y `Config\Camera6DOF_Mandos.lua`. Para dejar de usar tus ajustes de `View.lua` / `Server.lua`, borra
las copias de `Config\View` (el configurador tiene un botón para ello).

## Licencia y autoría

Camera6DOF ha sido creado por **Deliverator**.

Se permite **redistribuirlo y modificarlo citando la autoría** (Deliverator). **No se permite su uso comercial sin
contacto previo con el autor.** (Equivale en espíritu a una licencia Creative Commons Reconocimiento-NoComercial 4.0,
CC BY-NC 4.0.) El software se ofrece «tal cual», sin garantía alguna.

Camera6DOF no está afiliado a Eagle Dynamics. *DCS World* es una marca de Eagle Dynamics SA.
