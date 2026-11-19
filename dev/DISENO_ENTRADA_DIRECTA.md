# Lectura directa de los mandos — diseño

Estado: **propuesta** (v0.37.2 lleva solo el diagnóstico de la fase 0). Nada de esto está hecho todavía.

## El problema

El mod no lee los mandos: lee la **lista de cambios** de los ejes que le entrega DCS (`Input.getInputActions`, por una capa de
entrada propia). DCS a veces no entrega la vuelta al centro de un eje, o la entrega detrás de un valor anterior. El último valor
leído se queda puesto y la cámara sigue moviéndose sola.

Desde la v0.33.2 se ha ido tapando con reglas (`hook_input.lua`): descartar valores fuera de orden por su `time`, soltar el eje
(`axis_release`) si lleva un tiempo desviado sin valores nuevos, antes si en la última tanda llegó el centro o si venía bajando
deprisa, y no soltarlo si está contra el tope. Esas reglas adivinan por el silencio del eje si el stick está suelto o sujeto, y
con solo ese dato hay dos casos que no se pueden distinguir:

| Lo que pasa | Lo que hace hoy el mod | Lo que nota el usuario |
|---|---|---|
| Stick a fondo, se suelta y DCS pierde la vuelta | no lo suelta nunca (un stick sujeto contra el tope tampoco manda valores; pruebas D13, D20, D21 de `t_deriva.py`) | eje pillado a tope hasta que lo vuelve a mover |
| Stick a medias, se suelta y DCS pierde la vuelta | lo suelta al cabo de `axis_release` (1 s; 0,25 s si bajaba deprisa) | la cámara sigue sola hasta 1 s |
| Stick sujeto a medias en un mando que no tiembla | hasta la v0.37.1 lo soltaba a 1 s; desde la v0.37.2 no (solo se suelta si venía bajando) | la cámara se paraba en los paneos |
| Stick a medias que deja de mandar sin venir bajando, y DCS pierde la vuelta | desde la v0.37.2 no se suelta | eje pillado hasta que lo vuelve a mover |

Bajar o subir los tiempos solo cambia un fallo por otro. Las reglas se afinaron con los logs de un mando (8BitDo); otros mandos
se portan de otra forma.

**Log de un usuario con un mando XBOX 360 (v0.37.1, 18-11):** 63 sueltas en unos 20 minutos, y 58 eran el plazo de 1 s cortando
un stick sujeto: ese mando, sujeto, manda un cambio de 0,003 cada medio segundo o cada dos, así que cada paneo de más de un
segundo se paraba. Otras 5 eran un fallo de la regla del centro (un cruce rápido del centro hasta el tope, +0,000 y +1,000 a
31 ms, tomado por un valor fuera de orden). La v0.37.2 corrige las dos cosas, a costa de dejar sin soltar un eje a medias que no
venía bajando. Es la mejor muestra de que con reglas no se llega.

## El objetivo

Leer en cada fotograma **la posición real** de cada eje y de cada botón. Con eso no hay nada que adivinar: un eje vale lo que
vale el stick en ese momento, se haya perdido lo que se haya perdido antes.

Condiciones:

- La configuración del usuario no cambia: mismos nombres de mando (`device`, `device_patterns`) y de eje y botón (`JOY_X`,
  `JOY_BTN3`, `JOY_BTN_POV1_U`…). El configurador no cambia.
- Si la lectura directa no está o falla, el mod sigue como hoy (lectura por DCS con sus reglas). Nunca debe romper DCS.
- Con dos instancias de DCS, solo mueve la cámara la que tiene la ventana delante (hoy lo garantiza DCS, que solo entrega los
  mandos a la ventana activa; con lectura directa lo tiene que garantizar el mod).

## Fase 0 — diagnóstico (v0.37.2, hecha)

Al arrancar, el hook anota una vez en `Camera6DOF_Hook.log` (líneas `diagnostico entrada:`):

- todo lo que ofrece la tabla `Input` de DCS, `Input.Utils`, `DCS`, el entorno de los hooks y los módulos cargados (solo los
  nombres; no llama a nada nuevo);
- la versión de Lua, si hay `ffi`, `package.loadlib`, `package.cpath` y la carpeta de escritura.

Con ese log se elige el camino:

| Lo que diga el log | Camino |
|---|---|
| `Input` (u otra tabla) tiene una función que da el estado de un eje | **A. Solo Lua**: sondear esa función en una versión de prueba y, si da la posición real, usarla. Sin DLL. |
| No la hay | **B. DLL propia** (el resto de este documento) |

**Resultado (log del usuario con la v0.37.2, DCS Stable):** `Input` tiene 83 funciones y ninguna da el estado de un eje (lo más
parecido: `getAxesValueMax`, `setFullSync` / `getFullSync`, `process`, `clearInputActions`, `enableJoystickLog`; `DCS` tiene
`dispatchAnalogAction`, que manda, no lee). Lua 5.1 sin `jit` ni `ffi`; `package.loadlib` existe; `io.popen` no. `package.cpath` =
`.\lua-?.dll;.\?.dll;<instalación>\bin\…` (el mod añade su carpeta). `lensdof.dll` se carga en ese mismo entorno. **Camino B.**
El valor de DCS para un eje es (crudo − 32768) / 32768 y el nombre del mando es `<nombre de la instancia> {GUID de la instancia}`
(con minúsculas en algún grupo del GUID: se compara sin mirar mayúsculas).

`ffi` no cambia la elección: con `ffi` se podría llamar a XInput sin DLL, pero XInput solo ve mandos de tipo Xbox (ni pedales, ni
VKB, ni SpaceMouse), y DirectInput por `ffi` es más frágil que una DLL pequeña.

## Camino B — la DLL

### Qué es

`Scripts\Camera6DOF\c6input.dll`: una DLL pequeña que lee los mandos con **DirectInput 8** (la misma API de Windows con la que
los ve DCS: de ahí que los nombres coincidan) y deja en el entorno de los hooks una tabla `C6Input`. La carga el hook con
`require`, como `lensdof.dll` en DCS-Depth-of-Field, y se enlaza con el Lua de DCS de la misma forma (las funciones de Lua 5.1
se buscan en el `lua.dll` que la llama).

A diferencia de LensDOF **no engancha nada de DCS** (ni Direct3D ni la entrada), no crea hilos y no bloquea: cada llamada lee el
estado y vuelve. Es mucho menos delicada.

- Fuente: `dev/native/c6input.c` (C, sin dependencias en tiempo de ejecución). `dev/native/build.sh` la compila con MinGW-w64
  (`-ldinput8 -ldxguid -luser32`), la deja en `es/…/Scripts/Camera6DOF/` y guarda el sello de la fuente; una prueba falla si la
  DLL publicada no corresponde a la fuente (como en DCS-Depth-of-Field).
- Va en Saved Games: no toca la instalación ni el Integrity Check.
- Registro propio: `Logs\Camera6DOF_Input.log`.

### API de Lua (`C6Input`)

| Función | Qué hace |
|---|---|
| `C6Input.version` | versión de la DLL |
| `C6Input.refresh()` | vuelve a enumerar los mandos; devuelve cuántos hay. Se llama al cargar, cuando DCS avisa de un cambio de dispositivos (`Input.addDeviceChangeCallback`, que el mod ya usa) y si una lectura falla |
| `C6Input.device(i)` | datos del mando *i*: `name` (como lo nombra DCS: `<nombre de instancia> {<GUID de instancia>}`), `product`, `guid`, qué ejes tiene, n.º de botones y de setas |
| `C6Input.read(i, t)` | rellena la tabla `t` (la misma en cada fotograma: sin basura para Lua) con el estado actual: `t.ok`, ejes `t[1..8]` en −1..1, `t.b[n]` (botón *n* pulsado) y `t.pov[k]` (ángulo de la seta o −1) |
| `C6Input.foreground()` | `true` si la ventana que está delante es de este proceso de DCS |

Correspondencia con los nombres de DCS (hay que **comprobarla** en la fase 1, no darla por buena):

| DirectInput (`DIJOYSTATE2`) | Nombre en DCS |
|---|---|
| `lX`, `lY`, `lZ` | `JOY_X`, `JOY_Y`, `JOY_Z` |
| `lRx`, `lRy`, `lRz` | `JOY_RX`, `JOY_RY`, `JOY_RZ` |
| `rglSlider[0]`, `[1]` | `JOY_SLIDER1`, `JOY_SLIDER2` |
| `rgbButtons[n-1]` | `JOY_BTN<n>` |
| `rgdwPOV[k-1]` | `JOY_BTN_POV<k>_U`, `_D`, `_L`, `_R` y las diagonales |

Detalles de la lectura:

- Cada mando se abre con `DISCL_BACKGROUND | DISCL_NONEXCLUSIVE` sobre la ventana de DCS: no le quita el mando a DCS ni a nadie.
- Formato `c_dfDIJoystick2`, rango de cada eje fijado a 0..65535 y sin zona muerta ni saturación de DirectInput; la DLL lo pasa a
  −1..1. La zona muerta, la curva y el resto siguen siendo los del mod.
- `Poll()` + `GetDeviceState()` en cada lectura. Si el mando se ha perdido (`DIERR_INPUTLOST`, `DIERR_NOTACQUIRED`) se vuelve a
  adquirir; si no está, `t.ok = false` y sus ejes valen 0.
- Los gatillos de un mando de tipo Xbox salen juntos en un eje (`JOY_Z`), igual que los ve DCS por DirectInput.

### Cómo entra en el mod

Hoy todo pasa por dos sitios de `hook_input.lua`: los ejes se leen de `H.raw[mando][eje]` (`readSpec`) y los botones llegan por
`onButton(mando, botón, pulsado)`. La lectura directa rellena lo mismo desde otra fuente; de ahí para abajo (zona muerta, curva,
modificador, funciones, zoom, modo cabina, control remoto) no cambia nada.

- Módulo nuevo `hook_mandos.lua`: carga la DLL (`pcall`), empareja cada mando de DCS (`Input.getDevices`) con el de la DLL por
  su nombre y, en cada fotograma, antes de `computeTargets`, lee los mandos que usa la configuración y escribe `H.raw`. Los
  botones salen de comparar con el fotograma anterior (flancos) y llaman a `onButton`.
- Con la lectura directa en marcha, para esos mandos se ignoran los valores de eje que llegan por DCS, y no se aplican
  `axis_release`, el descarte por `time` ni la regla del tope: no hacen falta. Los avisos `eje parado` / `eje soltado` dejan de
  salir.
- **Foco:** si `C6Input.foreground()` es falso, los ejes valen 0 y los botones se sueltan. Así una instancia en segundo plano no
  se mueve, y al volver no hay ningún valor viejo (hoy `H.inputFocusLost` depende del vigilante de ventanas, que seguirá
  haciendo falta solo para cambiar de ventana).
- La capa de entrada del mod en DCS se mantiene: sirve para saber en qué vista se está (`getLayerStack`), es la reserva si la
  DLL falla y, en la fase 1, la referencia con la que comparar.
- Opción nueva `input_source`: `auto` (directa si se puede; si no, DCS), `dcs` (como hoy) o `direct`. En el esquema, el
  configurador (Avanzado) y el LEEME.
- Un mando de la configuración que la DLL no encuentre sigue leyéndose por DCS, y se dice en el log y en el aviso en pantalla.

### Fases

1. **Comparar (sin cambiar nada de cómo se mueve la cámara). Hecha en la v0.38.0** (`dev/native/c6input.c`, `hook_mandos.lua`,
   `input_source = 'compare'` | `'dcs'`; líneas `entrada directa:`; pruebas `t_c6input.py` y `t_mandos.py`). La DLL se carga y lee, pero la cámara sigue con la lectura de DCS.
   El log dice: qué mando de DCS casa con cuál de la DLL; por cada eje usado, la mayor diferencia entre las dos lecturas mientras
   se mueve (valida nombres, signo y escala); y cada vez que DCS se queda con un valor desviado más de 50 ms mientras la lectura
   directa ya está en el centro (`entrada: DCS se quedo en +0.412, el mando esta en +0.003`). Esa línea es a la vez la prueba de
   que la lectura directa arregla el problema.
2. **Usar. Hecha en la v0.39.0** (ejes; los botones siguen por DCS). En vez de fiarse de la DLL de entrada, cada eje se pasa a
   la lectura directa cuando, al moverlo, se ve que da lo mismo que DCS (12 lecturas; 25 hasta la v0.39.0, 0,25 de recorrido, diferencia media
   < 0,04): así un mando con otro reparto de ejes no puede mover mal la cámara. Log del usuario con la v0.38.0 (8BitDo): 3
   mandos vistos, diferencia media 0,001 en los cinco ejes. Plan original: `input_source = 'auto'`: la cámara va con la lectura directa. Probado con los mandos del usuario (8BitDo, pedales
   Saitek, VKB) y con las dos instancias.
   **Botones y memoria (v0.40.0, a petición del usuario tras confirmar que funciona):** cada botón o dirección de seta se da
   por comprobado con dos pulsaciones vistas a la vez por DCS y por la DLL; desde entonces el soltar lo dice la DLL (lo que
   DCS pierde es justo eso) y la pulsación llega por el primero de los dos. Lo comprobado (ejes y botones) se guarda por GUID
   en `Config\Camera6DOF_Mandos.lua` y vale desde el primer momento en las sesiones siguientes; un eje guardado que deja de
   coincidir vuelve a DCS. Un error en marcha apaga la lectura directa y suelta todo. Prueba `t_mandos_botones.py`.
3. **Recoger. Hecha en la v0.41.0** (a petición del usuario): `axis_release` desaparece del configurador con `input_source = auto` (se enseña bajo «Lectura de los mandos» con `compare` / `dcs`). En el mod no se quita: es lo que cubre a un eje que sigue por DCS (mando que la DLL no encuentra, eje sin comprobar). Plan original: Cuando lleve un tiempo sin fallos: `axis_release` y compañía quedan solo para el modo `dcs`, y se quitan del
   configurador los ajustes que ya no hacen nada en `auto`.

### Qué se puede probar aquí y qué no

- **En la práctica (v0.38.0):** Wine no arranca en el contenedor de las sesiones, así que la DLL de Windows no se ha ejecutado
  aquí. Lo que se prueba: que compila con MinGW y que la publicada corresponde a la fuente (sello); la misma fuente compilada
  para Linux con unas cabeceras de mentira (`dev/native/prueba/`) y el mando simulado (`C6INPUT_FAKE`), con `lua5.1` y valgrind
  (API, escala, botones, setas, tablas reutilizadas); y la parte de Lua con una `C6Input` de mentira. **Las llamadas a
  DirectInput (enumerar, adquirir, leer) solo se han ejecutado en el PC del usuario.**
- Aquí: que compila; en Wine, que se carga con un Lua 5.1 de Windows, que la API responde y que sin mandos no falla (como las
  pruebas de `lensdof.dll`); con un mando de mentira dentro de la DLL (variable de entorno, solo pruebas), la conversión de
  valores y los nombres; y en el arnés, con una tabla `C6Input` de mentira, toda la parte de Lua: emparejar mandos, ejes,
  flancos de botones, foco, reserva por DCS, la comparación de la fase 1.
- Solo en el PC del usuario: mandos de verdad, DCS de verdad, dos instancias. Por eso la fase 1 no mueve la cámara.

### Riesgos y dudas

- **Nombres que no casen.** Si DCS nombra algún mando de otra forma, o ve alguno por otra vía que no sea DirectInput (habría que
  verlo con el SpaceMouse y su emulador de 3Dconnexion), ese mando no casará. La fase 1 lo dice, y ese mando sigue por DCS.
- **Ejes con otro nombre o signo.** Lo mismo: la fase 1 lo mide antes de usar nada.
- **Antivirus.** Una DLL sin firmar puede dar un falso positivo (ya pasa con otros mods de DCS). No hay más remedio que decirlo
  en el LEEME; el mod funciona sin ella.
- **Mando desenchufado y vuelto a enchufar.** `refresh()` con el aviso de DCS y al fallar una lectura; hay que probarlo.
- **Dos mandos iguales.** Los distingue el GUID de instancia, que va en el nombre, como en DCS.
- **Coste.** Una lectura de DirectInput por mando y fotograma: microsegundos.

## Camino A — si DCS tuviera la función

Mismo punto de entrada (`H.raw` y `onButton`), misma opción `input_source` y mismas fases (comparar, usar), sin DLL. Solo se sabrá
con el log de la fase 0; hasta entonces no se diseña más.
