# Camera6DOF

**Move the DCS World camera with a SpaceMouse, gamepad or joystick: airshow camera.**

Camera6DOF drives the DCS World free camera (F11) with six analog axes (forward / back, lateral, up / down, yaw,
pitch and roll) plus a seventh for zoom, with adjustable smoothing, dead zone and response curve. On top of that it
includes everything needed to run a live airshow:

- **Camera bookmarks** with smooth travel, and **routes** (the camera flies itself through a list of keyframes).
- **Tracking** of an aircraft or a formation, with automatic zoom and group framing.
- **Aircraft view** inside F11: chase, **onboard** cameras and **free orbit**.
- **Cockpit mode:** your head in the cockpit on the six axes; at the limit it slides out to the onboard view and back.
- **Hand-held camera** look, horizon-levelled, with speed adjustable on the fly.
- **Touch Portal:** plugin exposing every function and its state, plus a ready-to-use page. Two DCS instances at once.
- **Depth of field** via the separate DCS-Depth-of-Field mod (focus on the aircraft, aperture and lens from Touch Portal).
- **HTML configurator** for all options, bookmarks, routes and DCS `View.lua` / `Server.lua`.

It runs **inside DCS** (in the hook): no external programs, and it does not touch `Scripts\Export.lua`. The camera is
set just before DCS draws, together with the aircraft of that same frame, so it stays locked to them in multiplayer too.

## Download & installation

1. Download the zip of the latest version from **[Releases](../../releases)**.
2. Unzip it and double-click **`Actualizar.cmd`** (best with DCS closed): it installs or updates the mod in your DCS
   Saved Games folders, first saving a backup of what was there. It does not touch your configuration.
3. Open **`Camera6DOF-Configurador.html`** (Chrome or Edge) and map your axes and buttons.
4. Load a mission and press **F11**.

Full instructions, configuration and troubleshooting are in [`es/LEEME.md`](es/LEEME.md) (Spanish); the changes in each
version are in [`CHANGELOG.md`](CHANGELOG.md).

| Folder | What it is |
| --- | --- |
| [`es/`](es/) | What gets shipped (the zip of each Release is this folder), in Spanish |
| [`dev/`](dev/) | Configurator and plugin sources, tests and release scripts |

## License & authorship

Created by **Deliverator**. You may redistribute and modify it with attribution. **Commercial use is not allowed
without contacting the author first** (in spirit, Creative Commons Attribution-NonCommercial 4.0, CC BY-NC 4.0).

## Development note

This project has been fully developed by AI, using Claude Opus 5.5 and Fable 5.2 with the author directing
the design, testing and releases.
It is provided "as is", with no warranty of any kind
Camera6DOF is not affiliated with Eagle Dynamics. *DCS World* is a trademark of Eagle Dynamics SA.
