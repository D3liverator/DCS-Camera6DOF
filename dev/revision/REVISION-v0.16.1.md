# Revisión del código — Camera6DOF v0.16.1 (11-11-2026)

Revisión **sin tocar el código**, hecha por cuatro revisores independientes (núcleo del motor; vista de avión y marcadores; hook,
Touch Portal, instancias e instalador; arquitectura y pruebas). Cada hallazgo lleva si está **reproducido** con el banco de pruebas
(R) o solo **leído en el código** (L). Los guiones de las reproducciones están en `dev/revision/guiones/` (escritos para una carpeta
temporal: hay que ajustar las rutas para volver a pasarlos). Los tres más graves (A1, A2, B1) los he vuelto a reproducir yo.

**Resumen:** el paso al hook y la retirada del UDP no han roto nada de fondo: sin fugas, sin órdenes perdidas, sin carreras entre las dos
instancias, y los modelos de movimiento y las matemáticas están bien. Los fallos están en los bordes: lo que pasa al **volver a la
cámara libre**, cuando **un avión desaparece**, **fuera de F11** y **cuando algo va mal y no se avisa**. La batería de pruebas es más
débil de lo que sugiere el verde.

## A. Fallos que se ven en uso normal

| Id | Qué pasa | Dónde | |
|---|---|---|---|
| **A1** | **Salto de cámara al volver a Libre desde la vista de avión.** La cámara libre conserva su estado de antes (velocidad de los ejes, nivelado a medias, giro inicial del seguimiento) y lo aplica de golpe. Con la palanca a fondo al pulsar Órbita: salto de 8,2 m en un fotograma y deriva de 20 m con la palanca suelta. Con el nivelado a medias: el alabeo salta a 25°. Con el giro del seguimiento a medias: corte seco. | `freecam.lua:113-132, 328-337, 405-409` | R |
| **A2** | **El seguimiento fijo pulsado en reposo no llega al motor** hasta que se mueve un eje: Touch Portal dice «fijo» y el motor no lo tiene. «Libre» y el objetivo fijo no actúan hasta entonces. | `hook_input.lua:452`, hook `:452-461` | R |
| **A3** | **Los errores del motor no se anotan en `Camera6DOF_Hook.log`** (línea duplicada que metí en la v0.16.0). Un botón que no hace nada no deja rastro. | hook `:281` | R |
| **A4** | **El zoom de un marcador sigue fuera de F11**: si sales a F2 o cabina a mitad de un viaje, el mod sigue cambiando el zoom de esa vista hasta que acaba (y en el menú si termina la misión). | hook `:186-196` | R |
| **A5** | **El pedal de alabeo se queda muerto**: 1,2 s tras apagar el nivelado y 3 s durante el giro inicial del seguimiento; luego arranca de golpe. | `freecam.lua:143-146, 262-264, 395-411` | R |
| **A6** | **Un marcador no se cancela si empujas la palanca despacio** (0→1 en 0,6 s o más): el umbral compara con la orden anterior, que ahora va una por fotograma. Y cuando sí cancela, frena en seco. | `freecam.lua:493-497` | R |
| **A7** | **Guardar una cámara onboard en un viraje, un tonel o con la cámara en mano la guarda girada** (5,6° en la prueba). | `bookmarks.lua:209-247` | R |
| **A8** | **De Órbita a Órbita libre y vuelta, el destino se desplaza solo** (8° sin tocar el mando): los ejes suavizados no se ponen a cero. | `chase.lua:511, 746` | R |
| **A9** | **Si el motor no arranca no se ve en pantalla** (el aviso solo sale con `debug.overlay`). Y el instalador promete un «listo» en pantalla que tampoco sale sin esa opción. | hook `:528-531`, `Actualizar.ps1:160` | R |

## B. Fallos cuando un avión desaparece o se desconecta (multijugador)

| Id | Qué pasa | Dónde | |
|---|---|---|---|
| **B1** | **Órbita de grupo (y órbita libre de grupo): la cámara salta 39 m en un fotograma** cuando un avión de la formación desaparece (punto a 78 m). | `chase.lua:197-204` | R |
| **B2** | **Seguimiento de una pareja:** el giro va de más ~1 s y cada fotograma se pide la lista completa de objetos (posible tirón en misiones grandes). | `bm_track.lua:122-186`, `bm_world.lua:73` | R |
| **B3** | **Seguimiento fijo:** si el avión fijado reaparece con otro identificador, la cámara se queda pegada sin aviso al más cercano. La vista de avión se apaga sin aviso en pantalla. | `bm_track.lua:76-93`, `chase.lua:740` | L |
| **B4** | **Órbita de grupo con un punto al borde del radio (150 m):** la cámara va y viene (no tiene el margen que sí tiene el seguimiento) y la distancia solo crece. | `chase.lua:165-175` | R |

## C. Riesgos (no pasan hoy con tu uso, pero pueden pasar)

| Id | Qué pasa | Dónde | |
|---|---|---|---|
| **C1** | **Pérdida de marcadores:** al guardar se borra el archivo antes de renombrar el temporal, y nadie lee el temporal. Si DCS se cierra ahí, o escriben las dos instancias a la vez (comparten la carpeta), se pierden. | `bm_files.lua:144-151` | R |
| **C2** | **El instalador puede estropear un `Export.lua` ajeno** en ANSI con acentos (p. ej. una ruta `C:\Users\José\…` de SRS o Tacview) al quitar la línea del mod. Hay copia, pero no avisa. Tampoco reconoce la línea escrita con `\`. | `Actualizar.ps1:117-126` | R |
| **C3** | **Seguimiento en pausa:** la cámara se adelanta al avión parado (hasta 9°) y vuelve sola. Solo en un jugador. La vista de avión en pausa va bien. | `bm_track.lua:179-205`, `freecam.lua:338-355` | R |
| **C4** | **Mando que se reconecta fuera de F11:** el mod vuelve a capturar sus ejes y botones hasta la siguiente entrada y salida de F11. | hook `:502-504`, `hook_input.lua:179` | R |
| **C5** | **Alt+Tab con la palanca desviada y sin el vigilante:** la cámara sigue sola (único caso). | `hook_instance.lua:98-104` | L |
| **C6** | **Vigilante tras 25 días sin reiniciar Windows:** cambia de ventana pero el mod cree que no está en marcha. | `switch_instance.ps1:246-254` | R (aritmética) |
| **C7** | **Cámara en mano onboard con `onboard_frequency` alto (8–15 Hz) y pocos fps:** diverge y llega a mandar valores no válidos a DCS. Con 2–2,5 Hz es estable. | `chase.lua:443-450, 53-58` | R |
| **C8** | **Dos `onSimulationStart` sin `Stop`** (¿reconexión?): el estado de Touch Portal queda con la vista de avión encendida. No sé si DCS llega a hacerlo. | hook `:509-552` | R (arnés) |
| **C9** | Menores: nivelado de solo cabeceo con la cámara boca abajo (`freecam.lua:387`); reloj suavizado que deja de adaptarse si los fps caen por debajo de 36 de forma sostenida (`engine.lua:58-69`); la vista de avión no respeta la parada de 1 s (`director.lua:98`); pequeño tirón al ir a un marcador con la cámara en mano (`bookmarks.lua:335`); contadores de avisos que no se reinician entre misiones (hook `:61, 109`); `remote.port == udp_port` desactiva el control remoto sin motivo (`shared.lua:289`); funciones mantenidas desde Touch Portal que se apagan al cambiar de instancia; una instancia nueva recibe el mismo `udp_port`; el plugin deja «Sin misión» una instancia cerrada. | varios | L / R |

## D. Arquitectura: lo que sobra

- **El texto de las órdenes no cuesta nada** (10 µs por fotograma): no es motivo para cambiarlo. La frontera hook / motor con cola es
  lo que hace reproducible el grabador: **no conviene fundirlos**.
- **Lo que sí sobra:** (1) la resincronización de la vista (`vk` cada segundo y su vigilancia), que con colas en memoria ya no puede
  hacer falta; (2) la orden `Reload` al empezar (la configuración se carga dos veces); (3) el viaje motor → texto → hook → texto de
  los datos de Touch Portal (~110 líneas que serían ~40); (4) el zoom automático y el FOV de los marcadores, partidos entre motor y
  hook con lógica heredada de cuando eran archivos; (5) tres definiciones distintas de «formación», dos listas de aviones y cuatro
  lectores de cámara; (6) código muerto y ~80 comentarios y mensajes de log que hablan de «Export» o «canal».
- `freecam.lua` `step()` (335 líneas, 39 de 60 upvalues) es el punto frágil: nivelado, seguimiento y cámara en mano entrelazados.
  Partirlo es la mejora más clara y la más arriesgada.

## E. Pruebas

- **10 cambios de comportamiento importante pasan sin que falle ninguna prueba** (comprobado rompiendo cada cosa en una copia): la
  parada de 1 s, el reloj suavizado, la cancelación de marcador por eje, el apagado al desaparecer el avión, la lista cerrada de
  órdenes, la transición de zoom de los marcadores, la caducidad del zoom automático, el límite de paso, la guarda de cámara no
  válida y la resincronización de vista.
- **El banco no imita a DCS donde más importa:** el reloj (el real va a saltos de 1 ms con pasos de 11 / 12 ms) y la lectura atrasada
  de la cámara en multijugador, que está apagada por defecto y mal modelada. El mod funciona con las dos cosas (comprobado a mano);
  lo que no hay es prueba que lo vigile.
- **Pruebas que no prueban lo que dicen:** `t_fovclamp` C7; las pasadas «multijugador» de `t_canal`, `test_bm`, `test_bm2` y
  `t_bmnames` (idénticas a las de un jugador); una cláusula de `t_engine` E1. Varias tolerancias no verían una regresión del 5–10 %.
- **Sin prueba:** pausa, avión que desaparece, viajes cancelados a medias, errores del motor, la parada de 1 s, órbita libre +
  nivelado + cámara en mano a la vez, archivos de marcadores corruptos, y ninguna grabación real hecha con el motor en el hook.

## Plan propuesto

1. **v0.16.2 — fallos que se ven (A1–A9) + B1.** Cambios pequeños y localizados, cada uno con su prueba nueva. El principal es un
   reinicio único de la cámara libre cuando recupera la cámara (A1).
2. **v0.16.3 — aviones que desaparecen (B2–B4) y riesgos baratos (C1, C2, C4, C7, C8, C9).**
3. **v0.17.0 — limpieza sin cambio de comportamiento:** código muerto, nombres y mensajes «Export» / «canal», resincronización de
   vista, `Reload`; una sola definición de formación.
4. **Pruebas:** arreglar el banco (reloj real, lectura atrasada fiel y por defecto, tiempo de simulación, matriz como la de DCS) y
   añadir las 8 pruebas que faltan. Mejor **antes** del paso 3.
5. **Más adelante, al tocar esas zonas:** datos de Touch Portal como tablas, zoom automático dentro del motor, partir `step()`.
6. **Pendiente de ti:** C3 (pausa) solo si usas un jugador; C5 / C6 dependen del vigilante.
