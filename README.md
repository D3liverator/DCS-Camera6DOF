# Camera6DOF

**Mueve la cámara de DCS World con un SpaceMouse, un mando o un joystick: cámara de airshow.**

Camera6DOF maneja la cámara libre (F11) de DCS World con seis ejes analógicos (adelante / atrás, lateral, arriba / abajo, giro,
cabeceo y alabeo) y un séptimo de zoom, con movimiento suave, zona muerta y curva ajustables. Encima de eso trae lo necesario para
realizar un airshow en directo:

- **Marcadores de cámara** con viaje suave y **recorridos** (la cámara pasa sola por una lista de keyframes).
- **Seguimiento** del avión o de la formación, con zoom automático y encuadre de grupo.
- **Vista de avión** dentro de F11: persecución, cámaras **onboard** y **órbita libre**.
- **Modo cabina:** la cabeza en la cabina con los seis ejes; al llegar al borde sale a la vista onboard y vuelve.
- **Cámara en mano**, nivelado con el horizonte y velocidad ajustable sobre la marcha.
- **Touch Portal:** plugin con todas las funciones y su estado, y una página lista para usar. Dos instancias de DCS a la vez.
- **Profundidad de campo** con el mod aparte DCS-Depth-of-Field (enfoque al avión, diafragma y lente desde Touch Portal).
- **Configurador HTML** para todas las opciones, los marcadores, los recorridos y `View.lua` / `Server.lua` de DCS.

Funciona **dentro de DCS** (en el hook): no necesita programas externos y no toca `Scripts\Export.lua`. La cámara se pone justo
antes de que DCS dibuje, con los aviones de ese mismo fotograma, así que va rígida con ellos también en multijugador.

## Descarga e instalación

1. Descarga el zip de la última versión en **[Releases](../../releases)**.
2. Descomprímelo y haz doble clic en **`Actualizar.cmd`** (mejor con DCS cerrado): instala o actualiza el mod en tus carpetas de DCS
   de Saved Games, guardando antes una copia de lo que había. No toca tu configuración.
3. Abre **`Camera6DOF-Configurador.html`** (Chrome o Edge) y asigna tus ejes y botones.
4. Carga una misión y pulsa **F11**.

Las instrucciones completas, la configuración y la solución de problemas están en [`es/LEEME.md`](es/LEEME.md); los cambios de cada
versión, en [`CHANGELOG.md`](CHANGELOG.md).

| Carpeta | Qué es |
| --- | --- |
| [`es/`](es/) | Lo que se publica (el zip de cada Release es esta carpeta), en español |
| [`en/`](en/) | Traducción al inglés, provisional |
| [`dev/`](dev/) | Fuentes del configurador y del plugin, pruebas y scripts de publicación |

## Licencia y autoría

Creado por **Deliverator**. Se permite redistribuirlo y modificarlo citando la autoría. **No se permite su uso
comercial sin contacto previo con el autor** (en espíritu, Creative Commons Reconocimiento-NoComercial 4.0,
CC BY-NC 4.0). Se ofrece «tal cual», sin garantía alguna.

Camera6DOF no está afiliado a Eagle Dynamics. *DCS World* es una marca de Eagle Dynamics SA.
