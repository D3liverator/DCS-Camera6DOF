# Revisión del mod — Camera6DOF v0.26.3 (14-11-2026)

Revisión hecha para decidir **si hace falta algún cambio grande antes de publicar el mod**. Sustituye como referencia a la de la
v0.16.1 (`REVISION-v0.16.1.md`), cuyos hallazgos se arreglaron en la v0.16.2.

## Conclusión

**No hace falta ningún cambio grande en el motor ni en el hook.** El código es robusto (ver «Qué se ha comprobado») y las partes
frágiles están acotadas y con pruebas. Los cambios grandes posibles (tabla de abajo) mejorarían el mantenimiento, no lo que ve el
usuario, y todos tienen riesgo de romper algo que hoy funciona y está probado en DCS.

Lo que sí separa al mod de una publicación no es arquitectura sino **lo que encuentra un usuario nuevo** (sección A): el primer
arranque, el idioma y la proporción de la pantalla. De esas tres, solo el idioma puede pedir un cambio de estructura (A2), y es una
decisión de producto.

## Qué se ha comprobado

- **Leído entero:** el hook y todos sus módulos (`Camera6DOF-hook.lua`, `hook_input`, `hook_remote`, `hook_zoom`, `hook_viewcmd`,
  `hook_engine`, `hook_instance`, `hook_cabina`, `hook_cabinas`, `hook_dof`), y del motor `engine`, `director`, `control`, `freecam`,
  `bookmarks`, `route` y `dof`; el bucle y las acciones de `plugin.ps1`.
- **Solo por diferencias desde la v0.16.2** (revisados entonces con reproducciones y sin cambios de lógica desde entonces):
  `bm_files`, `bm_world`, `bm_track`, `bm_groups`, `recorder`, `shared`, `motion`, `vec`, `views`, y las partes de `chase` (partidas
  en la v0.23.0 sin cambiar la lógica, más los ejes de la cámara de la v0.25.0).
- **No revisado:** el configurador (se rehace en la pasada de UX/UI), `switch_instance.ps1`, `Actualizar.ps1` (este tiene su prueba).
- **Análisis estático:** `luacheck` sin avisos en todo el Lua; todo ASCII (`t_luacheck.py`).
- **Órdenes al azar** (`t_fuzz_ordenes.py`): 1550 órdenes del control remoto, ejes y aviones que desaparecen, con y sin
  DCS-Depth-of-Field y con uno que falla, con 9 semillas: ni un error ni una cámara no válida. No cubre el modo cabina ni el cambio
  de instancia.
- **Plugin de Touch Portal ejecutado por primera vez fuera de Windows** (`t_plugin.py`, PowerShell 7, con un Touch Portal y un mod
  de mentira): las 94 opciones de las 11 acciones mandan una orden que el mod conoce; el estado del mod se convierte en 192 estados,
  todos declarados en `entry.tp`; los botones mantenidos repiten y sueltan; sin errores en su registro. Lo que sigue sin poder
  probarse aquí es Touch Portal de verdad y PowerShell 5.1.
- **Coste por fotograma** (banco de pruebas, 42 aviones, Lua 5.1 sin JIT como el de DCS; incluye el propio banco):

  | Situación | µs por fotograma |
  |---|---|
  | Fuera de F11 | ~75 |
  | Cámara libre en reposo / moviendo | ~90 / ~140 |
  | Cámara libre con seguimiento | ~300 |
  | Con zoom automático, encuadre y cámara en mano | ~400 |
  | Órbita / onboard / órbita libre | ~300 / ~400 / ~450 |

  A 90 fps un fotograma son 11 100 µs: el mod se lleva como mucho un 4 %. No hay nada que optimizar que se vaya a notar. (Las cifras
  son ya con la mejora de abajo; antes eran un 15-25 % más altas.)

## A. Lo que encuentra un usuario nuevo (antes de publicar)

| Id | Qué pasa | Qué haría |
|---|---|---|
| **A1** | **Primer arranque mudo.** El `Camera6DOF.lua` del paquete es el de Arsen (mando `Controller` y pedales `Saitek Pro`). Quien no tenga esos mandos instala, pulsa F11 y no pasa nada; y como `debug.overlay` viene apagado, tampoco sale el aviso «SIN DATOS». Solo queda mirar el log. | Configuración de partida neutra y un aviso en pantalla la primera vez (o mientras no haya ningún eje con datos), aunque el indicador esté apagado. Es parte de la pasada de UX/UI. |
| **A2** | **Todo está solo en español:** avisos en pantalla, textos y opciones del plugin de Touch Portal (las opciones se reconocen por su texto), la página, el LEEME y el configurador. Los textos van escritos dentro del código, repartidos por unos 15 archivos (solo los de los marcadores están en una tabla, `B.MSG`). | Decidir si la publicación es también en inglés. Si lo es, **este es el único cambio de estructura que recomiendo**: sacar los textos que ve el usuario (avisos y plugin; los logs pueden seguir en español) a una tabla por idioma. Unas 80-100 cadenas en Lua y las opciones del plugin. Mejor hacerlo junto con la pasada de UX/UI, que va a cambiar muchos textos. |
| **A3** | **Se supone pantalla 16:9** (`S.ASPECT` y un `9 / 16` suelto en `freecam.lua:242`). En ultrapanorámicas o triple pantalla, el encuadre de grupo deja menos margen vertical del que cree (el grupo se puede cortar arriba y abajo) y el desplazamiento vertical del encuadre del seguimiento va más lejos de lo pedido. | Leer la proporción real (resolución de `options.lua` de DCS, o una opción `aspect`). Cambio pequeño, con su prueba. |
| **A4** | **Plugin para dos instancias fijas** (`$Ports`, estados `i1` / `i2` / `cur` triplicados: 345 estados). No es un fallo; para quien use una sola instancia sobra la mitad de lo que ve en Touch Portal. | Dejarlo. Si se rehace el plugin por el idioma (A2), valorar generar `entry.tp` desde una tabla. |
| **A5** | **Para abrir el repositorio:** no hay archivo `LICENSE` (el texto dice «en espíritu CC BY-NC 4.0»); `CLAUDE.md`, `dev/PLAN.md` y `dev/REFACTOR.md` llevan el nombre de Arsen y su equipo; `dev/tests/fixtures/hd` y `fixtures/vw` son copias de archivos de DCS (`Views.lua`, `View.lua`, `Server.lua`, de Eagle Dynamics); `dev/PLAN.md`, `dev/REFACTOR.md` y la revisión antigua son historia. | Decidir licencia; repasar qué de `dev/` se publica; sustituir las copias de archivos de DCS por otras recortadas o hechas a mano. |

## B. Cambios grandes posibles (ninguno recomendado ahora)

| Cambio | Qué arreglaría | Por qué no ahora |
|---|---|---|
| **La cámara la lleva el mod** (una pose propia y modificadores en fila: viaje → seguimiento → nivelado → cámara en mano → una sola escritura), en vez de leerla de DCS cada fotograma. | Es la raíz de lo más enrevesado: `freecam.step()` (335 líneas, 39 de 60 upvalues), la pose «limpia» de la cámara en mano que se recupera con un margen de 25 cm, los avisos entre módulos (`takeWrote`, `setShakeOffset`, `carry`). | Es reescribir la cámara libre, los marcadores y parte de la vista de avión. Todo eso funciona, está probado en DCS y tiene pruebas fotograma a fotograma que habría que rehacer. Riesgo alto, beneficio solo interno. |
| **Modo cabina en el motor** (hoy es un controlador de cámara de 680 líneas en el hook). | Es la mayor incongruencia: el hook es «mensajero» salvo aquí. Duplica las matemáticas de vectores y los ejes del avión, tiene su propio suavizado de ejes y su grabación aparte (no se puede reproducir como el resto), y el paso a onboard va por una orden de 16 números. | Las transiciones de cabina dependen del orden exacto dentro del fotograma y costó varias versiones dejarlas sin salto. Solo merece la pena si se va a seguir ampliando el modo cabina. |
| **El zoom en el motor.** El FOV lo escriben cinco sitios (eje, viaje de marcador, recorrido, zoom automático, vuelta a cabina) repartidos entre motor y hook porque `DCS.setCurrentFOV` «solo existía en el hook». Desde la v0.14 el motor corre en el hook y podría llevarlo entero. | Quita los mensajes `bm` (FOV), `rf` y `az` y las prioridades entre ellos. | Funciona y tiene pruebas. Habría que grabar el FOV en el grabador. Hacerlo solo si se toca el zoom. |
| **Estado para Touch Portal como tablas.** Hoy cada dato viaja motor → texto con tabuladores → patrón en el hook → `clave=valor` → plugin → `entry.tp`: un dato nuevo se toca en cinco sitios. | Añadir datos sería más corto y con menos errores (lo de las flechas de la v0.26.1 fue eso). | Ahora `t_plugin.py` vigila la cadena entera. Hacerlo si se rehace el plugin (A2 / A4). |
| **Limpieza de herencias:** dos modelos de botones (`direct` y elegir / tomar) con nombres antiguos (`view_f2`, `view_object`); `Camera6DOF_BM` que solo admite `enter`; `Reload` (la configuración se carga dos veces); `hookFile` (imita archivos que ya no existen); el argumento `modo` sin uso; `bookmarks.lua` con su propia copia de `vec` y `motion` y su convenio `B` / `ctx` distinto del `C` del resto; tres listas de aviones ordenadas (control, foco, vista). | Coherencia. | Nada de esto falla ni se nota. Cambiar los nombres de las órdenes rompe la página de Touch Portal del usuario y las grabaciones antiguas. |
| **Órdenes hook → motor como texto** (`return Camera6DOF_Set(...)` analizado con un tokenizador). | Parece sobrar, estando en el mismo proceso. | No sobra: es lo que guarda y reproduce el grabador, y cuesta ~10 µs. Se queda. |

## C. Hallazgos menores

| Id | Qué | Dónde |
|---|---|---|
| C1 | Un error en un callback del hook solo se anota la primera vez en toda la sesión de DCS (`reportedError` no se reinicia por misión): un segundo fallo distinto no deja rastro. | hook `safe()` |
| C2 | `if now - H.lastStackCheck >= 0` es siempre cierto (resto de cuando se miraba cada 0,05 s). | hook `tick()` |
| C3 | El estado del control remoto (≈3 KB de texto) se compone cada fotograma para ver si cambió. Medido: irrelevante (< 0,5 % del fotograma). | `hook_remote.lua` `remoteState` |
| C4 | El avión del foco y el avión elegido para la vista son dos listas y dos elecciones distintas con los mismos nombres en pantalla («AVIÓN»). Es a propósito (enfocar uno mientras se sigue a otro), pero se presta a confusión; el «avión seleccionado» del último fallo era este equívoco. | `dof.lua`, `control.lua`, página |
| C5 | `CLAUDE.md` decía que el plugin no se podía ejecutar aquí; sí se puede (PowerShell 7, como ya hacía `t_actualizar.py`). Corregido. | `CLAUDE.md` |

## Hecho en esta revisión (en `main`, sin publicar)

- `t_plugin.py` (plugin de verdad contra un Touch Portal y un mod de mentira) y `t_fuzz_ordenes.py`, `t_luacheck.py`.
- El entorno del motor lleva directamente las funciones de Lua que usa a cada paso (antes cada acceso pasaba por una función):
  un 15-25 % menos de tiempo por fotograma en el banco.
- Código sin usar fuera, `Camera6DOF_Cabinas.lua` con guardado seguro, número f como en una lente, `README.md` al día, tabla de la
  «Primera prueba» del LEEME corregida (detalle en el CHANGELOG, «Próxima versión»).

## Después de la revisión (v0.27.0)

Hechos A3 (proporción real de la imagen, `t_aspecto.py`), C1 y C2. Decidido por Arsen: el mod se publicará también en inglés, después
de la pasada de UX/UI (A2); el primer arranque (A1) se arregla en esa pasada.

## Orden propuesto

1. Probar en DCS lo pendiente (enfoque, recorridos) y publicar la v0.27.0 con lo de `main`.
2. Decidir A2 (¿inglés?) y A5 (licencia, qué se abre).
3. Pasada de UX/UI del configurador, con A1 (primer arranque) y, si procede, la tabla de textos de A2.
4. A3 (proporción de la pantalla), C1 y C2: cambios pequeños, en cualquier versión.
5. Los cambios de la sección B, solo cuando se vaya a tocar esa zona.
