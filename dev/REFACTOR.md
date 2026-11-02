# Refactorización de Camera6DOF

Estado y plan de la refactorización acordada con Arsen (30-10-2026). Cada fase se publica por separado y no se pasa a la
siguiente hasta que la prueba en DCS.

| Fase | Qué | Estado |
|---|---|---|
| 0 | Red de pruebas: arnés con red UDP simulada (`harness_net.lua`), `t_canal.py`, sin fallos conocidos en `baseline.txt` | Hecha |
| 1 | Canal único hook ↔ Export por UDP (`link.lua`), sin `net.dostring_in` ni archivos de estado | Hecha (v0.4.0–v0.4.2); probada en DCS, también con dos instancias |
| 2 | Opciones en un solo sitio (esquema único: `dev/schema/`) | Hecha (v0.5.0); falta probarla en DCS |
| 3 | Director de cámara y máquina de estados de vistas (partir `export.lua`) | Pendiente |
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

## Observaciones pendientes (revisar más adelante)

- 30-10 (v0.4.2): «Funciona casi bien». En el log de las 17:06:07 vuelve a salir «DCS no deja bajar el FOV de 78 grados»: el
  zoom estaba en marcha al pulsar Ctrl der.+F2 y el bloqueo se aprendió en el mismo fotograma, antes de que el hook viera el
  cambio de capa (llega cada 0.05 s). Ya no se queda pegado (el cambio de vista lo borra), pero conviene no aprender límites
  hasta 1.5 s después de pedir una vista por botón.
