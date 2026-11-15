# Camera6DOF v0.31.0

Six-axis control of the DCS World free camera (F11) with a gamepad, pedals, a SpaceMouse or any joystick, made for **airshow camera
work** (spectator view). By **Deliverator**.

This file is the English quick guide. The full manual, with every option, is `LEEME.md` (Spanish); the configurator, the mod's
on-screen notices and the Touch Portal plugin are available in English.

## What it does

- Moves the F11 camera smoothly with six axes: forward / back, left / right, up / down, turn, look up / down, roll, plus zoom.
- **Tracking**: the camera looks at the nearest aircraft or formation by itself; auto zoom, group framing, locked tracking.
- **Aircraft view**: orbit around an aircraft, fixed onboard cameras, free orbit and **cockpit mode** (six axes inside the cockpit).
- **Bookmarks** and **routes** (keyframes with a smooth curve), handheld camera, level horizon (like a tripod head: the camera can
  go past straight down or up and turns around smoothly), speed changes on the fly.
- **Touch Portal** plugin and page to run everything from a tablet, with two DCS instances if you use them.
- Depth of field with the separate mod DCS-Depth-of-Field (focus, aperture and lens from Touch Portal).

## Install

1. Run **`Actualizar.cmd`** (double click; its messages are in Spanish). It copies the mod to every `Saved Games\DCS*` folder. It
   never touches your `Config\Camera6DOF.lua`; if you have none, it copies the starting one.
   By hand: copy the package's `Saved Games\DCS\Scripts` folder into your `Saved Games\DCS\` and, the first time, `Config\Camera6DOF.lua`.
2. Open DCS once (the menu is enough): the mod lists your controllers in `Config\Camera6DOF_Dispositivos.lua`.
3. Open **`Camera6DOF-Configurador.html`** with Chrome or Edge, pick **EN** at the top and follow **First steps**: connect the
   `Saved Games\DCS\Config` folder, check your controllers, assign each movement by moving its axis, and save.
4. Load a mission and press **F11**.

The package's `Camera6DOF.lua` has the settings of an airshow camera but **no axes or buttons assigned**: everyone has their own
controllers. Until you assign them, the mod says so on screen when a mission loads.

## Language

- **Configurator:** ES / EN selector at the top (by default, the browser's language).
- **Mod** (on-screen notices and the texts it sends to Touch Portal): option `language = 'en'` or `'es'` in `Camera6DOF.lua`
  (configurator → Advanced → The mod). If it is not set, English. The log files are always in Spanish.
- **Touch Portal plugin:** English.

## The configurator

Every tab has the same layout: a list on the left, the chosen item on the right.

- **First steps:** four steps to get the camera moving.
- **Movement:** axes, feel (speed, smoothing, curve, zoom) and controllers. Press *Assign* and move the axis or press the button;
  hold the modifier while doing it to assign it «with modifier».
- **Functions:** the modifier button and each function (tracking, auto zoom, handheld camera, aircraft view, cockpit mode…) with
  its buttons and settings together.
- **Bookmarks:** free camera bookmarks, onboard cameras, routes and files. Each item is a short row; *Edit* opens its fields.
- **DCS:** folders and saving, zoom limits, head room in the cockpit, and the `View.lua` / `Server.lua` parameters. Changes are
  saved as a copy in Saved Games (the installation is not touched) and apply when DCS is restarted.
- **Summary:** everything assigned, per controller. **Advanced:** profiles, mod options, recorder.

The mod only writes on screen when it cannot move the camera (no axes, no data from the controllers, an error in `Camera6DOF.lua`).
Everything else appears only with the debug indicator on (Advanced → The mod).

## Touch Portal

1. Import `TouchPortal\Camera6DOF.tpp` (*Settings → Plug-ins → Import plug-in*) and, after it, the page
   `TouchPortal\Camera6DOF-Airshow.tpz2` (13 × 8; one half per DCS instance).
2. Plugin settings: command port of instance 1 (47713) and 2 (47714) — `udp_port` + 100 of each instance —, state port (47700),
   Saved Games folder of each instance (leave the second empty with a single instance).

Actions are in six groups: **Camera**, **Aircraft view** (*Choose* picks without moving the camera, *Take* goes to what is chosen,
*Go now* jumps directly), **Bookmarks**, **Routes**, **Depth of field** and **Instances**. Every action ends with the instance:
*Active instance* (the default), *Instance 1*, *Instance 2* or *Both*.

**Controller buttons for Touch Portal:** assign up to 8 controller buttons (with the modifier if you want) in the configurator
(Functions → Buttons for Touch Portal). Pressing one fires the plugin event *Controller button* («1: Pressed», «1: Released»), so
a controller button can run any Touch Portal action (OBS, other plugins…). Put the actions in a *Flow* to share them with a page button.

States are grouped the same way and belong to the active (target) instance. With two instances the plugin also creates the states
of each one (*Camera6DOF · Instance 1* / *· Instance 2*). There is one event per value («When tracking becomes Instance 1: On») to
make buttons change colour or text by themselves.

## If something does not work

- On-screen notice «no axis is assigned yet»: assign the axes in the configurator, save and load the mission again.
- «No data from any controller»: check Movement → Controllers in the configurator.
- Logs: `Saved Games\DCS\Logs\Camera6DOF_Hook.log` and `Camera6DOF_Engine.log`; for Touch Portal, `%TEMP%\Camera6DOF_TouchPortal.log`.
- In multiplayer as a client DCS does not let the mod write on screen: only the logs remain.

## Licence

Camera6DOF by Deliverator. It may be redistributed crediting the author; commercial use is not allowed without contacting the
author first (CC BY-NC 4.0).
