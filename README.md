# Camera6DOF

**Mueve la cámara libre de DCS World con un SpaceMouse, un mando o un joystick.**

Camera6DOF da a la cámara libre (F11) y a las vistas externas (F2, Ctrl der.+F2, F4…) control con seis ejes
analógicos —adelante/atrás, lateral, arriba/abajo, cabeceo, alabeo y giro— más zoom, con suavizado, zonas muertas y
curvas configurables. Está pensado para cámara de airshow: marcadores, seguimiento de objetivo, zoom automático,
cámara en mano, cambio de avión, varias instancias de DCS y control remoto desde Touch Portal.

Funciona dentro de DCS, sin programas externos ni instalador.

## Descarga

La versión lista para instalar está en **[Releases](../../releases)**. El contenido de cada versión también
está en este repositorio:

| Carpeta | Idioma |
| --- | --- |
| [`es/`](es/) | Español — instrucciones completas en [`es/LEEME.md`](es/LEEME.md) |

## Instalación rápida

1. Copia `Saved Games/DCS/Scripts` en tu `Saved Games\DCS\` (y, la primera vez, también `Config\Camera6DOF.lua`).
2. Añade al final de `Saved Games\DCS\Scripts\Export.lua`:

   ```lua
   local lfs = require('lfs'); dofile(lfs.writedir() .. 'Scripts/Camera6DOF/export.lua')
   ```

3. Arranca DCS y ajusta tus ejes y botones con `Camera6DOF-Configurador.html`.

Los detalles, la configuración y la solución de problemas están en el [LEEME](es/LEEME.md).

## Licencia y autoría

Creado por **Deliverator**. Se permite redistribuirlo y modificarlo citando la autoría. **No se permite su uso
comercial sin contacto previo con el autor** (en espíritu, Creative Commons Reconocimiento-NoComercial 4.0,
CC BY-NC 4.0). Se ofrece «tal cual», sin garantía alguna.

Camera6DOF no está afiliado a Eagle Dynamics. *DCS World* es una marca de Eagle Dynamics SA.
