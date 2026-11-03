# Refactorización de Camera6DOF

Estado y plan de la refactorización acordada con Arsen (30-10-2026). Cada fase se publica por separado y no se pasa a la
siguiente hasta que la prueba en DCS.

| Fase | Qué | Estado |
|---|---|---|
| 0 | Red de pruebas: arnés con red UDP simulada (`harness_net.lua`), `t_canal.py`, sin fallos conocidos en `baseline.txt` | Hecha |
| 1 | Canal único hook ↔ Export por UDP (`link.lua`), sin `net.dostring_in` ni archivos de estado | Hecha (v0.4.0–v0.4.2); probada en DCS, también con dos instancias |
| 2 | Opciones en un solo sitio (esquema único: `dev/schema/`) | Hecha (v0.5.0, v0.5.1 con las dos primeras opciones nuevas) |
| 3 | Director de cámara y máquina de estados de vistas (partir `export.lua`) | Hecha: Export (v0.6.0) y hook (v0.6.1); falta probarla en DCS |
| 4 | Modo diagnóstico (grabar lo que pide el mod y lo que hace DCS) | Opcional |

## Fase 2: esquema único de opciones

Hoy cada opción se toca en cuatro sitios y los límites se copian a mano: `sanitize()` de `shared.lua`,
`Config/Camera6DOF.lua` del paquete, el configurador (`DEFAULTS`, normalización, `toLua`, listas de claves y campos en
`logic_mod.js` / `ui_a.js` / `ui_*.js`) y el LEEME.

Plan:
1. `dev/schema/opciones.lua` (o JSON): cada opción con ruta, tipo, límites, valor del paquete, comentario corto y texto de
   ayuda del configurador.
2. Generador (`dev/schema/build.py`) que produce: el bloque de saneado de `shared.lua` (entre marcas), el
   `Config/Camera6DOF.lua` del paquete, `DEFAULTS` + normalización + `toLua` + listas de claves del configurador y la tabla de
   opciones del LEEME.
3. Prueba: lo generado tiene que dar exactamente la misma configuración saneada y el mismo `toLua` que la v0.4.2 para el
   archivo del paquete, uno vacío y varios con valores fuera de límites (comparar con la versión anterior).
4. Ir por bloques (globales, ejes, zoom, botones, seguimiento…) con las pruebas en verde en cada paso; el comportamiento no
   cambia.
5. Publicar como v0.5.0 y actualizar el flujo de CLAUDE.md («toda opción nueva va en el esquema»).

Después de la fase 2 (pedido el 2-11-2026), antes de la fase 3: opción para que en F1 (cabina) no se bloqueen los ejes y botones
del mod (`cockpit_release`) y botón «shift» (combinaciones botón + botón y botón + eje): hechos en la v0.5.1.

## Fase 3: director de cámara (v0.6.0)

`export.lua` (1400 líneas) se reparte en módulos que se cargan con el entorno de Export y comparten el contexto `C`:
`vec.lua`, `views.lua` (máquina de estados de las vistas), `transition.lua`, `freecam.lua` y `director.lua` (orden fijo de cada
fotograma y registro de quién lleva la cámara). Se movió el código tal cual (solo cambian las referencias al estado compartido);
`t_director.py` compara la cámara fotograma a fotograma con el `export.lua` de la v0.5.1 (`fixtures/export_v0.5.1.lua`).
v0.6.1: el hook se reparte igual (`hook_input`, `hook_zoom`, `hook_viewcmd`, `hook_remote`, `hook_instance` en
`Scripts/Camera6DOF`), con el estado compartido en la tabla `H`; la conversión se hizo con un analizador de identificadores
(variables de primer nivel usadas en más de una parte → `H.x`). `H.viewKind()` da la vista con la misma clasificación que
`views.lua` y la anota en el log. `t_director.py` compara también con el hook de la v0.6.0 (`fixtures/hook_v0.6.0.lua`).
v0.6.2: el hook usa la vista que publica Export (mensaje `vk` de `director.lua`: `<vista> <capa>`) en `H.viewKind()` (F11 y vista
de objeto salen de su pila de entrada; F2, mapa y cabina, de Export) y vuelve a avisar a Export si su capa no coincide durante
1.5 s. `cockpit_release` usa `H.viewKind() == 'cockpit'` (el mapa ya no cuenta como cabina). Prueba: `t_viewsync.py`.

## Después de la fase 3 (v0.6.3)

- Arreglado lo pendiente del FOV (no aprender límites 1,5 s tras pedir una vista: `H.zoomViewRequested`, prueba Z5 de `t_zoomview.py`).
- Quitados los modos de zoom por teclas / eje de DCS (`hook_zoom.lua` solo FOV; `Camera6DOF_Cmd` fuera de Export).
- `bookmarks.lua` repartido en `bm_*.lua` con la misma herramienta que el hook (tabla `B`); `t_director.py` D1d compara con
  `fixtures/bookmarks_v0.6.2.lua`.

## Revisión completa (v0.6.7, 2-11-2026)

Pasada de depuración, optimización y mantenimiento sobre los logs de la v0.6.6: sin globales filtradas ni locales sin usar
(comprobado con `texluac -l`), objeto de la vista de objeto que no se vuelve a elegir durante la transición (`viewBusy` en el
contexto de los marcadores; `t_objpick.py`), F2 a mitad de una transición hacia F2 (`t_f2hop.py` H8), ráfagas de órdenes remotas
de vista (`t_vburst.py`), pila de entrada y muestras de FOV sin crear tablas por fotograma, motivo en la línea de `.alt1.log`.
Pendiente de dato: por qué los logs principales estaban bloqueados (otro proceso los tenía abiertos) y si DCS acepta la cámara
del mod tras cambiar de avión en F2 (el log de la cancelación dice ahora fotogramas y distancia).

## Observaciones pendientes (revisar más adelante)

- Ninguna abierta (la del FOV de 78° se arregló en la v0.6.3).
- Plan de los siguientes pasos (grabador, vistas propias, modelo de movimiento único): `dev/PLAN.md`.
