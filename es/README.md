# Camera6DOF v0.46.0

**Move the DCS World camera with a SpaceMouse, a gamepad or a joystick: an airshow camera.**

Camera6DOF drives the free camera (F11) of DCS World with six analogue axes (forward / back, sideways, up / down, turn, tilt and
roll) and a seventh one for zoom, with smooth movement and adjustable dead zone and curve. On top of that it brings what you need
to direct a live airshow: bookmarks with smooth travel, aircraft tracking, an aircraft view (chase, onboard cameras and free
orbit), cockpit mode, camera routes and control from Touch Portal.

It runs **inside DCS** (in the hook, the environment of the interface): it needs no external programs and does not touch
`Scripts\Export.lua`. The camera is placed just before DCS draws, with the aircraft of that same frame, so it stays rigid with them
in multiplayer too. It installs with a double click and is configured with an HTML page that comes with it.

By **Deliverator**. Tested with DCS World Stable on Windows. This manual is also available in Spanish (`LEEME.md`).

## What it includes

- **Six axes and zoom**, each from any device (e.g. the SpaceMouse to move and pedals for the zoom), with speed, dead zone, curve
  and smoothing. Works with 3D mice, gamepads, joysticks and triggers.
- **Buttons:** alternative speed, raise / lower the base speed, level with the horizon and a *shift* button for combinations.
- **Camera bookmarks** with smooth travel, and **go to bookmark N** from Touch Portal.
- **Target tracking:** the camera looks at the aircraft or the formation, with auto zoom and group framing.
- **Handheld camera:** an organic sway, and in onboard a mount that yields with the g of the aircraft.
- **Aircraft view** inside F11: chase (orbit around the aircraft or its formation), **onboard** cameras fixed to the aircraft and
  **free orbit** (the camera goes with the aircraft and moves with the six axes).
- **Cockpit mode:** the head in the cockpit (F1) with the six axes; at the edge, the camera leaves to the onboard view and returns.
- **Camera routes:** lists of keyframes the camera flies through by itself, on a rounded curve and at the speed of each leg.
- **Choose and take:** to direct live, you choose the aircraft, the onboard camera or the bookmark and take it with a button.
- **Touch Portal:** a plugin with every function and its state, and a ready-made page. Two DCS instances at once.
- **Stream Deck:** plugin with the same functions; each key shows its data and lights up with its state.
- **HTML configurator:** every option, profiles, bookmarks, routes, and the `View.lua` and `Server.lua` of DCS (including the box
  of the head in the cockpit of each aircraft).
- **Recorder** of sessions to diagnose problems.

Outside F11 and the cockpit mode the mod does not touch the camera: the cockpit, F2, the object view (RCtrl+F2) and the DCS map
work as always (see «Other DCS views»).

## Contents of the package

```
README.md                         this file
LEEME.md                          the same manual in Spanish
Install.cmd / Actualizar.cmd      install or update the mod (double click; both do the same; see «Installation»)
Actualizar.ps1                    the script they run
Camera6DOF-Configurador.html      configurator (open it with Chrome or Edge)
Saved Games/DCS/Config/Camera6DOF.lua   starting configuration of the mod (no axes or buttons: you assign them in the configurator)
Saved Games/DCS/Scripts/Hooks/Camera6DOF-hook.lua   the mod (DCS loads it)
Saved Games/DCS/Scripts/Camera6DOF/      its modules, the instance watcher (Camera6DOF-SwitchHelper.cmd),
                                         the remote control test (Camera6DOF-RemoteTest.cmd)
                                         and c6input.dll (direct reading of the controllers)
TouchPortal/Camera6DOF.tpp        Touch Portal plugin
TouchPortal/Camera6DOF-Airshow.tpz2  ready-made Touch Portal page (13×8, one half per instance)
TouchPortal/Camera6DOF-Recorridos.tpz2  Touch Portal page to create, edit and preview routes (8×5)
StreamDeck/com.deliverator.camera6dof.streamDeckPlugin   Stream Deck plugin (double-click to install it)
```

## Installation

**Unzip the package and double-click `Install.cmd`** (better with DCS closed). It is used the first time and for every new version.
Its messages are in English, or in Spanish if Windows is in Spanish.

- It looks for your DCS folders in Saved Games (`DCS`, `DCS.openbeta`, `DCS.instancia1`…), shows the version each one has and asks
  where to install. If several share `Scripts` through a *junction*, it copies it only once.
- Before copying, it saves what was there in `Saved Games\Camera6DOF_copias\<date>\` and removes the files of the mod that are no
  longer used.
- It removes from `Scripts\Export.lua` the line of the mod of old versions, if present (it keeps a copy; nothing else is touched).
- **It does not touch your `Config\Camera6DOF.lua`**; if you have none, it copies the one in the package.
- It tells you if the installed Touch Portal plugin is another version (then you have to import it again).
- It leaves a log in `%TEMP%\Camera6DOF_Actualizar.log`.

**By hand:** copy the `Scripts` folder of the package into your `Saved Games\DCS\` (it merges with yours) and, the first time,
`Config\Camera6DOF.lua` too. If you come from an old version and `Scripts\Export.lua` has a line with
`Scripts/Camera6DOF/export.lua`, remove it (that file no longer exists and `Export.lua` would fail).

The configuration is read again when each mission starts: there is no need to restart DCS to change it. The mod **has no default
values in its code**: if `Config\Camera6DOF.lua` is missing, it says so in the log and the camera does not move (it has no axes);
if an option is missing, it uses a safe value (no axes or buttons).

The `Camera6DOF.lua` of the package has the settings of an airshow camera (speeds, smoothing, tracking, travel times…) but **no
axis or button assigned**: everyone has their own controllers. You assign them in the configurator (*First steps*) by moving each
axis. The functions without a button (tracking, auto zoom, handheld camera…) are run from Touch Portal.

## First test

1. Load a mission. Freshly installed, the mod says on screen: *«Camera6DOF installed: no axis is assigned yet…»*.
   (With DCS open it has already listed your controllers in `Config\Camera6DOF_Dispositivos.lua`, which the configurator needs.)
2. Open **`Camera6DOF-Configurador.html`** with Chrome or Edge and follow **First steps**: connect the `Saved Games\DCS`
   folder, check that your controllers appear, assign each movement by moving its axis, and save.
3. Load the mission again, press **F11** and move the axes: forward / back, left / right, up / down, turn, look up / down, roll
   and zoom. If a direction is reversed, tick **Invert** on that axis (Movement → Axes), save and load the mission again.
4. Adjust speed and smoothing to taste (Movement → Feel).

**On-screen notices.** The mod only writes on screen when it cannot move the camera: no axes assigned, no data from any
controller in the configuration, an error in `Camera6DOF.lua`, or the engine does not start. It appears once per mission.
Everything else («ready», state, speed changes…) only appears with the **debug indicator** on (`debug = { overlay = true }`,
configurator → Advanced → The mod); without it nothing appears during a production and the notices stay in
`Camera6DOF_Hook.log` and in the *last notice* state of Touch Portal. With the indicator, 3 s after the mission loads you get
*«Camera6DOF v0.46.0 ready (input OK)»*; **NO DATA** = the mod sees no device (look at
`Saved Games\DCS\Logs\Camera6DOF_Hook.log`). In multiplayer as a client DCS does not let the mod write on screen: only the log
remains.

## The configurator

Open **`Camera6DOF-Configurador.html`** with Chrome or Edge (it needs no internet and no installation). It is in English and
Spanish: the **ES / EN** selector at the top changes the language (by default, the browser's). Every tab has the same layout: a
list on the left and the chosen item on the right.

**Language of the mod.** The on-screen notices and the texts the mod sends to Touch Portal use the language of the option
`language` (`en` or `es`; Advanced → The mod). A new configuration, or a file without it, takes the language of the configurator.
If it is not set, the mod uses English. The log files are always in Spanish.

1. Press **«Connect DCS folder»** and choose `Saved Games\DCS` (the browser remembers it). It then opens and saves
   `Camera6DOF.lua` directly, reads your controllers and manages profiles and bookmarks. Choosing its `Config` folder works too, and
   so does `Saved Games` (with a single DCS folder it uses that one; with several, all of them: see «With two instances»); any other folder (the DCS installation, for example) is rejected with an
   explanation. *First steps* says what it has recognised: your `Camera6DOF.lua`, the controllers noted by the mod and —if you
   connected `Saved Games\DCS`, not just `Config`— the version of the installed mod, with a warning if it is not the one of this
   configurator or if the mod is not there— and **how the last DCS session with the mod went** (read from
   `Logs\Camera6DOF_Hook.log`): the version DCS loaded, whether direct reading of the controllers is running and with which
   controllers, how many axes and buttons are read from the controller, whether DCS left any of them stuck and the last
   warning or error in the log, if there is one. **With two instances**, connect `Saved Games` (the folder that contains
   `DCS` and `DCS.instancia1`): the configurator recognises all of them, shows and edits the one in `DCS` and, **on saving,
   writes the same configuration to all of them, each with its own port** (`udp_port`, the only thing that belongs to each
   instance; one that has no `Camera6DOF.lua` yet gets it created with the next port). *First steps* lists the instances,
   their port and whether any has a different configuration (saving makes it the same). The profiles, the noted controllers
   and the view files (`View.lua` / `Server.lua`) are those of `DCS`. If you prefer to handle them separately, connect the
   folder of just one: changing the folder with the same button loads the configuration of that instance and what you save
   goes only to it (unsaved changes are not overwritten: you are told).
2. Change what you want and press **Save** (Ctrl/Cmd+S). The mod's configuration applies when the mission is loaded again.

Without a connected folder, or in Firefox and Safari, you can open a file and download it (Advanced → File). When saving, the
file is rewritten whole: **hand-written comments are lost** (options the configurator does not know are kept). Long help texts
show in full with a click on them.

- **First steps:** four steps (folder, controllers, axes, save) to get the camera moving.
- **Movement:** the axes, their feel (speed, smoothing, curve, zoom) and the controllers.
- **Functions:** the **modifier button** and each function (tracking, auto zoom, handheld camera, aircraft view, cockpit…) with
  its buttons and settings on the same screen; rarely used ones under «More options».
- **Summary:** everything assigned, per controller, with duplicates marked. If the same button or axis is in several functions,
  it says so.
- **Advanced:** profiles (`Config\Camera6DOF profiles`), mod options, recorder and the file as it will be saved.

**Assign by moving.** Press *Assign* and move the axis or press the button; if you hold the modifier meanwhile, it is assigned
«with modifier». The browser does not see a controller until you press one of its buttons with the window active. *By hand* lets
you type the name (`JOY_X`, `JOY_BTN3`…) and *Remove* unassigns it.

**Controller names.** The browser does not name controllers the way DCS does. Every time it starts, the mod lists the ones DCS
sees, with their axes and buttons, in `Config\Camera6DOF_Dispositivos.lua`; the configurator reads it when the folder is connected
and pairs each controller (if it cannot tell, it asks once and remembers). DCS must have been opened once with the mod installed.

### «Bookmarks» tab

Edits the camera bookmarks (the same files DCS and the mod use, in `Config\View\Bookmarks`) and the routes. The map or the
aircraft type is chosen with a chip; each bookmark, route and keyframe is a short row (name and summary) and its fields open with
*Edit*.

- **Free camera**, one file per map: the bookmark buttons, the travel time and, for each bookmark, name, position in metres (X
  north, altitude, Z east), heading, pitch and zoom. *DCS format (km)* is the position as DCS writes it: it can be copied and
  pasted. The number of each bookmark is the one used by **«Go to number»**.
- **Onboard cameras** (those of the aircraft view), one file per aircraft type, relative to the aircraft (forward, up, right).
- **Routes:** name, loop, transition and order of each route and, for each keyframe, the speed of its leg (m/s), its seconds
  (initial travel or rotate-only leg), the position, heading, pitch, roll and zoom (see «Camera routes»).
- **Files:** all the files, import, export and read the folder again.
- Move up, move down, add, duplicate and remove (with *Undo*). Changes stay «unsaved» until **Save** (top), which saves every
  changed file; the first time it leaves a `.c6d_backup` copy. The mod reads the files again on every jump, so what you save
  applies at once.

### «DCS» tab

Adjusts what DCS reads from `View.lua` (sensitivity, free camera speeds, shake…) and from `Server.lua`. It changes only the values
you touch. It applies **when DCS is fully restarted**.

- **Folders and saving:** connect the DCS installation (to read the originals) and choose where to save:
  - **Saved Games (recommended):** a full copy in `Saved Games\DCS\Config\View`, which DCS uses instead of the original. The
    installation is not touched; to go back to the original, just delete the copy.
  - **DCS installation:** writes in the game folder and first keeps the original (`.c6d_original`) so it can be restored. A DCS
    update replaces it (the configurator warns you), some servers with integrity check could reject it and, if there is a copy
    in Saved Games, DCS uses the copy. In *Program Files* you need to be an administrator.
  - Each file has its card: how much it differs from the original (with *Back to the original* on each change), download,
    **delete your Saved Games copy** and **restore the original of the installation**. **Save copy** (top) saves both files.
- **Zoom limits:** the tightest and widest zoom DCS allows (`ExternalViewAngleMin` / `Max`).
- **Head in the cockpit** (in `Server.lua`): the box within which DCS lets the head move in the cockpit of each aircraft (with
  TrackIR and with the cockpit mode), in metres from the normal position, and the maximum roll. One card per aircraft:
  - Those **measured by the cockpit mode** show what was measured on each side; if they have no box of their own, *Change its
    box* adds it with the copy of their `Views.lua` the mod saved (see «Cockpit mode»).
  - **Add an aircraft** by hand: pick it from `Mods\aircraft` of the installation or, for a community aircraft, choose its
    `Views.lua` and its `entry.lua` (the internal name comes from there: the F/A-18C is `FA-18C_hornet`). Aircraft whose
    `Views.lua` uses functions of its own (like the Mi-24P) cannot be added.
  - With large limits the head can go through the seat or the fuselage: adjust them by eye.
- **View.lua** and **Server.lua:** the rest of the parameters, in groups.

## Configuration (`Config\Camera6DOF.lua`)

| Option | Package | What it does |
|---|---|---|
| `speed.move` / `speed.turn` | 160 / 55 | m/s and degrees/s at full deflection |
| `smoothing` | 0.15 | Smoothing in seconds (0 = none) |
| `deadzone` | 0.01 | Dead zone (0 to 0.95) |
| `expo` | 0.10 | Curve (−1 to 1): 0 linear; positive = finer near the centre; negative = more sensitive near the centre |
| `axes.<movement>` | see table | `src` (axis), `invert`, `device` and optional `deadzone`, `expo`, `scale`, `mode`, `minus`, `shift` |
| `device_patterns` | `{}` | Default devices (axes without `device` use these) |
| `cockpit_release` | `true` | Outside F11 leaves the axes and buttons of the mod to DCS (see «Other DCS views») |
| `shift` | no button | Shift button for combinations (see «Shift button») |
| `zoom` | field of view, 3° to 140° | Zoom (see «Zoom») |
| `boost`, `speed_step`, `level`, `sticky`, `views`, `bookmarks`, `instance` | with buttons | Buttons (see «Buttons») |
| `chase`, `view_transition` | | Aircraft view and its travel |
| `track`, `autozoom`, `group_fit`, `shake` | no button | Run from Touch Portal (or give them a button) |
| `debug.overlay` | false | Debug indicator and notices on screen |
| `enabled` | true | Turns the mod off without uninstalling it |

If `Camera6DOF.lua` is missing or has a syntax error, the mod says so in the log and on screen, and works without axes or buttons
until it is fixed.

### Options reference

Every option of `Config\Camera6DOF.lua`. «Package» is the value in the file that comes with the package (the one *Defaults* loads
in the configurator); «If missing» is what the mod uses if the option is absent or not valid. A value outside the limits is
clipped to the limit, both in the mod and in the configurator.

<!-- >>> OPCIONES (generated by dev/schema/build.py: do not edit by hand) -->

| Option | Type and limits | Package | If missing | What it does |
|---|---|---|---|---|
| `enabled` | `true` / `false` | `true` | `true` | Turns the mod on (`false` turns it off without uninstalling it) |
| `language` | `'en'` / `'es'` | `'en'` | `'en'` | Language of the on-screen notices and of the texts the mod sends to Touch Portal: `en` (English) or `es` (Spanish). Not set: English |
| `device_patterns` | see text | `{  }` | — | Fragments of the names of the devices used by the axes without `device` (empty list = any controller) |
| `cockpit_release` | `true` / `false` | `true` | `false` | Outside the free camera (cockpit, F2 and the other DCS views, map) the mod releases its axes and buttons so DCS can use them (its buttons do nothing there; Touch Portal does) |
| `shift` | button | — | no button | Shift button: while held, the buttons and axes with `shift = true` replace the normal ones of the same control |
| `udp_port` | integer from 1024 to 65535 | 47613 | 47613 | Base number of the ports of the instance: the remote control (Touch Portal) listens on `udp_port` + 100; each DCS instance needs its own |
| `smoothing` | number from 0 to 5 | 0.15 | 0.15 | Smoothing of the movement in seconds (0 = none) |
| `deadzone` | number from 0 to 0.95 | 0.01 | 0.01 | Dead zone of the axes |
| `axis_release` | number from 0 to 10 | 1 | 1 | Axes that DCS leaves hanging: an axis that was coming down towards the centre and stops receiving values is released after these seconds (back to 0 until it moves); if it was coming quickly, after 0.25 s. An axis held still is not released. 0 = never |
| `input_source` | `'auto'` / `'compare'` / `'dcs'` | `'auto'` | `'auto'` | How the controllers are read: `auto` = each axis and each button is read directly from the controller (c6input.dll) as soon as it is checked to give the same as DCS, and it cannot get stuck; `compare` = the camera uses what DCS delivers and the direct reading is only compared in the log; `dcs` = DCS only, without loading the DLL |
| `expo` | number from -1 to 1 | 0.1 | 0.2 | Curve of the axes: 0 linear; positive = finer near the centre (1 = cubic); negative = more sensitive |
| `speed.move` | number from 0 to 100000 | 160 | 20 | Translation speed at full deflection (m/s) |
| `speed.turn` | number from 0 to 3600 | 55 | 40 | Turn speed at full deflection (°/s) |
| `axes` | see text | see above | — | Axes per movement (`forward`, `right`, `up`, `tilt`, `roll`, `pan`, `zoom`): `src`, `device`, `invert`, `mode`, `scale` (−100 to 100), `deadzone`, `expo`, `minus`; on `zoom`, `absolute = true` = the axis position is the zoom (throttle lever, slider) |
| `zoom.mode` | `'fov'` / `'off'` | `'fov'` | `'fov'` | `fov` = the axis changes the real field of view; `off` = no zoom (the old modes `auto`, `keys` and `axis` become `fov`) |
| `zoom.fov_min` | number from 3 to 139 | 3 | 5 | Minimum FOV in degrees (DCS does not go below 3) |
| `zoom.fov_max` | number from 4 to 140 | 140 | 120 | Maximum FOV in degrees (if it is not greater than `fov_min`, 5 and 120 are used) |
| `zoom.fov_rate` | number from 0.05 to 10 | 1 | 1 | Zoom speed: at full deflection the FOV is divided by e every 1/`fov_rate` seconds |
| `boost.move.button` | button | — | no button | Button of the translation speed multiplier |
| `boost.move.factor` | number from 0.05 to 20 | 0.25 | 3 | Multiplier (less than 1 = slow mode) |
| `boost.move.toggle` | `true` / `false` | `true` | `false` | One press turns it on and another off (otherwise, only while held) |
| `boost.move.ramp` | number from 0 to 10 | 0.5 | 0.5 | Seconds of transition |
| `boost.turn.button` | button | — | no button | Button of the turn speed multiplier |
| `boost.turn.factor` | number from 0.05 to 20 | 0.12 | 2 | Multiplier (less than 1 = slow mode) |
| `boost.turn.toggle` | `true` / `false` | `true` | `false` | One press turns it on and another off |
| `boost.turn.ramp` | number from 0 to 10 | 0.5 | 0.5 | Seconds of transition |
| `speed_step.move.up` | button | — | no button | Button that raises the base translation speed |
| `speed_step.move.down` | button | — | no button | Button that lowers it |
| `speed_step.move.step` | number from 1.01 to 4 | 1.25 | 1.25 | Each press multiplies or divides by this value |
| `speed_step.move.min` | number from 0.01 to 100000 | 0.5 | 0.5 | Minimum speed (m/s) |
| `speed_step.move.max` | number from 0.01 to 100000 | 500 | 5000 | Maximum speed (m/s) |
| `speed_step.move.repeat_delay` | number from 0.1 to 2 | 0.4 | 0.4 | Seconds holding the button until it repeats |
| `speed_step.move.repeat_rate` | number from 0 to 30 | 8 | 8 | Repeats per second (0 = no repeat) |
| `speed_step.turn.up` | button | — | no button | Button that raises the base turn speed |
| `speed_step.turn.down` | button | — | no button | Button that lowers it |
| `speed_step.turn.step` | number from 1.01 to 4 | 1.25 | 1.25 | Each press multiplies or divides by this value |
| `speed_step.turn.min` | number from 0.01 to 100000 | 1 | 1 | Minimum speed (°/s) |
| `speed_step.turn.max` | number from 0.01 to 100000 | 120 | 360 | Maximum speed (°/s) |
| `speed_step.turn.repeat_delay` | number from 0.1 to 2 | 0.4 | 0.4 | Seconds holding the button until it repeats |
| `speed_step.turn.repeat_rate` | number from 0 to 30 | 8 | 8 | Repeats per second (0 = no repeat) |
| `level.button` | button | — | no button | Button to level with the horizon |
| `level.toggle` | `true` / `false` | `true` | `true` | One press turns it on and another off |
| `level.roll` | `true` / `false` | `true` | `true` | Takes the roll to 0 (if `roll` and `pitch` are both false, `roll` is used) |
| `level.pitch` | `true` / `false` | `false` | `false` | Also takes the pitch to 0 |
| `level.rate` | number from 5 to 720 | 90 | 90 | Maximum turn rate while levelling (°/s) |
| `level.smoothing` | number from 0 to 5 | 0.2 | 0.3 | Seconds of smoothing at the start and at the end |
| `level.vertical_off` | number from 70 to 90 | 88.5 | 88.5 | Near the vertical the levelling is suspended: degrees of pitch (up or down) from which it stops acting (90 = never) |
| `level.vertical_on` | number from 45 to 89 | 80 | 80 | Degrees of pitch below which the levelling acts again after being suspended (at most `vertical_off` − 1) |
| `track.button` | button | — | no button | Button of the target tracking |
| `track.toggle` | `true` / `false` | `true` | `true` | One press turns it on and another off |
| `track.radius` | number from 20 to 5000 | 150 | 100 | Metres between aircraft to count as the same group |
| `track.smoothing` | number from 0 to 3 | 1 | 0.25 | Seconds of damping of the turn towards the target (0 = at once) |
| `track.rate` | number from 5 to 720 | 180 | 180 | Maximum turn rate (°/s) |
| `track.lead` | number from 0 to 2 | 0.15 | 0 | Lead (s): aims at where the target will be |
| `track.offset_max` | number from 0 to 90 | 10 | 30 | Maximum manual offset of the framing in degrees (with `offset_frame = 0`) |
| `track.offset_return` | number from 0 to 10 | 1.5 | 1.5 | Seconds for the manual offset to return when released (0 = it stays) |
| `track.stabilize` | number from 0 to 2 | 0 | 0.2 | Stabilisation of the target position (s); 0 = no filter (raise it if aircraft arrive in jumps in multiplayer) |
| `track.approach` | number from 0 to 15 | 4 | 4 | Seconds of look-ahead when choosing a target (approaching ones are preferred) |
| `track.switch_margin` | number from 0 to 90 | 25 | 25 | % closer another group has to be to switch to it |
| `track.hop_hold` | number from 0 to 600 | 10 | 10 | Seconds the group chosen with «next aircraft» lasts (0 = until turned off) |
| `track.regroup` | number from 0 to 15 | 3 | 3 | Seconds of the transition when the tracked group changes (an aircraft splits off or joins); 0 = at once |
| `track.compensate` | number from 0 to 100 | 100 | 100 | Compensation of the turn lag (%) |
| `track.offset_frame` | number from 0 to 100 | 80 | 60 | Limit of the manual offset in % of the image (0 = use `offset_max`) |
| `sticky.button` | button | — | no button | Button of the locked tracking (stays with the current target) |
| `sticky.toggle` | `true` / `false` | `true` | `true` | One press turns it on and another off |
| `autozoom.button` | button | — | no button | Button of the auto zoom (with tracking) |
| `autozoom.toggle` | `true` / `false` | `true` | `true` | One press turns it on and another off |
| `autozoom.auto` | `true` / `false` | `false` | `false` | Always on while tracking, without a button |
| `autozoom.strength` | number from 0 to 100 | 75 | 50 | % of effect: 100 = the target always takes the same size on screen |
| `autozoom.smoothing` | number from 0 to 10 | 1 | 1 | Seconds of smoothing |
| `autozoom.fit` | number from 0 to 100 | 75 | 75 | % of the image the group may take with group framing (0 = no limit) |
| `group_fit.button` | button | — | no button | Button of the group framing (with tracking) |
| `group_fit.toggle` | `true` / `false` | `true` | `true` | One press turns it on and another off |
| `group_fit.auto` | `true` / `false` | `false` | `false` | Always on while tracking, without a button |
| `shake.button` | button | — | no button | Button of the handheld camera |
| `shake.toggle` | `true` / `false` | `true` | `true` | One press turns it on and another off |
| `shake.amplitude` | number from 0 to 10 | 0.1 | 0.4 | Degrees of sway |
| `shake.position` | number from 0 to 10 | 0 | 0.1 | Metres of drift |
| `shake.frequency` | number from 0.02 to 5 | 0.15 | 0.4 | Pace (Hz) |
| `shake.ramp` | number from 0 to 10 | 2 | 1 | Seconds to fade in and out |
| `shake.onboard_gain` | number from 0 to 10 | 0.6 | 0.5 | Onboard: degrees the mount yields per g of acceleration |
| `shake.onboard_frequency` | number from 0.2 to 15 | 2.5 | 2.5 | Onboard: natural frequency of the mount (Hz) |
| `shake.onboard_damping` | number from 0.02 to 2 | 0.3 | 0.3 | Onboard: damping of the mount (1 = no bounce) |
| `chase.button` | button | — | no button | Button of the aircraft view (the free camera follows the aircraft it looks at, or the tracked one) |
| `chase.toggle` | `true` / `false` | `true` | `true` | One press turns it on and another off |
| `chase.distance` | number from 5 to 5000 | 60 | 60 | Metres from the aircraft to the camera at the start |
| `chase.elevation` | number from -80 to 80 | 8 | 8 | Degrees above the aircraft at the start if the camera position is unknown (negative = below; normally the chase starts in the direction the camera is in) |
| `chase.azimuth` | number from -180 to 180 | 180 | 180 | Degrees around the aircraft at the start if the camera position is unknown (180 = behind, 0 = in front, 90 = to the right) |
| `chase.frame` | `'heading'` / `'world'` / `'attitude'` | `'heading'` | `'heading'` | `heading`: turns with the heading of the aircraft; `world`: fixed relative to the map; `attitude`: with the whole aircraft, its roll too |
| `chase.lag` | number from 0 to 10 | 0.6 | 0.6 | Seconds of lag with which the camera follows the turns of the aircraft (0 = rigid) |
| `chase.orbit_rate` | number from 1 to 360 | 60 | 60 | Degrees per second when orbiting with the turn and tilt axes |
| `chase.zoom_rate` | number from 0.05 to 10 | 1 | 1 | How fast it gets closer / farther with the forward axis (factor per second) |
| `chase.min_distance` | number from 1 to 1000 | 10 | 10 | Minimum distance to the aircraft (m) |
| `chase.max_distance` | number from 10 to 50000 | 3000 | 3000 | Maximum distance to the aircraft (m) |
| `chase.onboard_speed` | number from 0.1 to 200 | 5 | 5 | Onboard (cameras fixed to the aircraft, object view button): metres per second at full deflection when moving the camera (in the axes of the camera, with the aircraft) |
| `chase.onboard_turn` | number from 1 to 360 | 45 | 45 | Onboard: degrees per second at full deflection when turning the camera |
| `chase.speed_blend` | number from 0 to 30 | 3 | 3 | Seconds the axis speed takes to go from the onboard one to the free orbit one (and back) when switching between those two views; 0 = at once |
| `bookmarks.save` | button | — | no button | Button to save a bookmark |
| `bookmarks.next` | button | — | no button | Button for the next bookmark |
| `bookmarks.prev` | button | — | no button | Button for the previous bookmark |
| `bookmarks.delete` | button | — | no button | Button to delete the current bookmark |
| `bookmarks.duration` | number from 0 to 30 | 10 | 1 | Seconds of the transition between bookmarks (0 = instant) |
| `bookmarks.route_time` | number from 0.2 to 600 | 5 | 5 | Routes: seconds of each new keyframe (for the first one, the initial travel; for the others, how long a rotate-only leg lasts; changed in the configurator) |
| `bookmarks.route_speed` | number from 0.5 to 2000 | 30 | 30 | Routes: speed (m/s) of the leg of each new keyframe (changed in the configurator or from Touch Portal) |
| `bookmarks.route_blend` | number from 0 to 60 | 3 | 3 | Routes: seconds of the speed transition between legs, of the start and of the stop (each route can have its own) |
| `views.buttons` | `'select'` / `'direct'` | — | `'direct'` | What the view and bookmark buttons do: `select` = choose and take, like Touch Portal (next / previous aircraft and next / previous bookmark only choose; F2 = Orbit, RCtrl+F2 = Onboard and F11 = Free take the camera to what is chosen); `direct` = each button moves the camera directly |
| `views.f2` | button | — | no button | Button of the aircraft view in chase (the F2 one) |
| `views.object` | button | — | no button | Button of the onboard aircraft view (the RCtrl+F2 one) |
| `views.free` | button | — | no button | Button of the free camera (F11; in F11 it turns the aircraft view off) |
| `views.orbit_free` | button | — | no button | Button of the free orbit: the camera goes with the aircraft or the group and the axes move it freely |
| `views.cockpit` | button | — | no button | Button of the cockpit mode: the cockpit camera (F1) of your own aircraft with the six axes (with stops where DCS does not let the head move) |
| `views.cockpit_exit` | `true` / `false` | `true` | `true` | Cockpit mode: pushing against a stop of the cockpit switches to the onboard view of F11 (with the camera where it is) and returns to the cockpit when it enters the box again; `false` = the camera stays at the stop |
| `views.next_aircraft` | button | — | no button | Button for the next aircraft |
| `views.prev_aircraft` | button | — | no button | Button for the previous aircraft |
| `views.codes` | see text | — | — | Forced DCS command code to enter F11: `{ free = n }` (if it is not found by itself) |
| `view_transition.duration` | number from 0 to 30 | 10 | 0.8 | Seconds of the trip when turning the aircraft view on or changing aircraft (0 = instant jump) |
| `view_transition.duration_long` | number from 0 to 60 | 15 | = `view_transition.duration` | Seconds at `max_distance` (trips longer than 1 km take longer, up to this value) |
| `view_transition.max_distance` | number from 10 to 100000 | 20000 | 3000 | Metres beyond which there is no trip (direct jump) |
| `instance.switch` | button | — | no button | Button that gives the focus to the next DCS instance (with Camera6DOF-SwitchHelper.cmd running) |
| `instance.to1` | button | — | no button | Button that gives the focus to DCS instance 1 (the one with the lowest `udp_port`), whichever is active |
| `instance.to2` | button | — | no button | Button that gives the focus to DCS instance 2 |
| `instance.autostart` | see text | — | — | `true` = DCS starts Camera6DOF-SwitchHelper.cmd when it starts |
| `tp_buttons.b1` | button | — | no button | Button 1 for Touch Portal: when pressed (and when released) the plugin fires its *Controller button* event (for Touch Portal actions, OBS…) |
| `tp_buttons.b2` | button | — | no button | Button 2 for Touch Portal: when pressed (and when released) the plugin fires its *Controller button* event (for Touch Portal actions, OBS…) |
| `tp_buttons.b3` | button | — | no button | Button 3 for Touch Portal: when pressed (and when released) the plugin fires its *Controller button* event (for Touch Portal actions, OBS…) |
| `tp_buttons.b4` | button | — | no button | Button 4 for Touch Portal: when pressed (and when released) the plugin fires its *Controller button* event (for Touch Portal actions, OBS…) |
| `tp_buttons.b5` | button | — | no button | Button 5 for Touch Portal: when pressed (and when released) the plugin fires its *Controller button* event (for Touch Portal actions, OBS…) |
| `tp_buttons.b6` | button | — | no button | Button 6 for Touch Portal: when pressed (and when released) the plugin fires its *Controller button* event (for Touch Portal actions, OBS…) |
| `tp_buttons.b7` | button | — | no button | Button 7 for Touch Portal: when pressed (and when released) the plugin fires its *Controller button* event (for Touch Portal actions, OBS…) |
| `tp_buttons.b8` | button | — | no button | Button 8 for Touch Portal: when pressed (and when released) the plugin fires its *Controller button* event (for Touch Portal actions, OBS…) |
| `remote.enabled` | `true` / `false` | — | `true` | UDP remote control (Touch Portal); it turns itself off if its port is the same as another port of the mod |
| `remote.port` | see text | — | — | Port of the remote control (by default `udp_port` + 100) |
| `remote.notify_port` | integer from 1024 to 65535 | — | 47700 | Port the state is sent to (Touch Portal plugin) |
| `remote.notify_port2` | integer from 1024 to 65535 | — | 47701 | Second port the state is sent to (Stream Deck plugin) |
| `remote.state_hz` | number from 0.2 to 20 | — | 2 | State messages per second |
| `debug.overlay` | `true` / `false` | `false` | `false` | Debug indicator on screen |
| `debug.journal` | `true` / `false` | — | `true` | Boot journal in %TEMP%\Camera6DOF_boot_journal.log |
| `debug.max_log_lines` | number from 100 to 100000 | — | 3000 | Maximum lines of each log of the mod |
| `debug.overlay_period` | number from 0.1 to 10 | — | 0.5 | Seconds between updates of the indicator |
| `debug.timing` | `true` / `false` | `false` | `false` | Measure how long the mod takes in each frame: every 30 s it writes in `Logs\Camera6DOF_Hook.log` a line `tiempos en 30 s:` with the mean and the worst frame of the hook and of the engine |
| `debug.record` | `true` / `false` | `false` | `false` | Recorder: records each mission from its start in `Logs\Camera6DOF_Rec_*.c6r` (also turned on and off from Touch Portal or with the remote order `record`) |
| `debug.record_minutes` | number from 1 to 120 | 10 | 10 | Maximum minutes of each recording (then it stops by itself) |
| `debug.record_radius` | number from 1000 to 100000 | 20000 | 20000 | Metres around the camera within which aircraft are recorded (other objects, 3 km) |
| `debug.record_keep` | integer from 1 to 500 | 10 | 10 | Recordings kept in Logs: when a new one starts the oldest are deleted |

<!-- <<< OPCIONES -->

### Device per axis

Each entry of `axes` accepts `device`: a fragment of the device name, case-insensitive (`'spacemouse'`, `'gamepad'`,
`'joystick'`…). Without `device`, those in `device_patterns` are used. The mod **never touches keyboard or mouse**.

```lua
axes = {
    forward = { src = 'JOY_Y', device = 'spacemouse' },
    zoom    = { src = 'JOY_SLIDER1', device = 'joystick' },
}
```

The name of each axis appears in the raw reading of the debug indicator and in `Logs\Camera6DOF_Hook.log`. **Triggers:** many
gamepads leave the trigger at −1 at rest; use `mode = 'unsigned'` and `minus` to subtract a second axis (two triggers = one
two-way axis):

```lua
zoom = { src = 'JOY_RZ', device = 'gamepad', mode = 'unsigned',
         minus = { src = 'JOY_Z', device = 'gamepad', mode = 'unsigned' } },
```

### Zoom

The zoom changes the **field of view** of the camera continuously and proportionally. It is off until you define `axes.zoom`:

```lua
axes = { zoom = { src = 'JOY_SLIDER1', device = 'joystick', invert = false } },
zoom = { mode = 'fov', fov_min = 5, fov_max = 120, fov_rate = 1.0 },
```

- `fov_rate`: speed. At full deflection the FOV is divided by *e* (≈2.7) every `1/fov_rate` seconds (logarithmic: it feels the
  same at any FOV).
- `fov_min` / `fov_max`: limits in degrees. **DCS does not go below 3°** (an engine limit; lowering `ExternalViewAngleMin` in
  `View.lua` gives no more zoom). If `View.lua` sets a higher minimum, the mod reads it when each mission starts and the zoom
  stops right there. Near 3° any shake is amplified: raise the tracking damping.
- Positive = zoom in; if it is reversed, `invert = true`. It respects FOV changes made by DCS or by a bookmark.
- `mode = 'off'` turns the zoom off even if an axis is assigned.
- **Absolute axis** (`axes.zoom.absolute = true`; configurator → Movement → More options of "Zoom"): for a throttle lever or a
  slider, springless axes that stay where you leave them. The axis position **is** the zoom: one end is `fov_max` (widest) and the
  other `fov_min` (tightest), on a logarithmic scale; `invert` swaps them. `fov_rate`, the dead zone, the curve and the scale are
  not used; the general smoothing is. The axis only rules while you move it: at rest, bookmarks, routes, the automatic zoom and
  view changes set their own zoom, and when you move it again the zoom goes to where the lever is. `axis_release` is not applied
  to an absolute axis (it is never released).

### Buttons

Button functions are off until you give them a button. The name is the DCS one: `JOY_BTN1`, `JOY_BTN2`… (the hat: `JOY_BTN_POV1_U`,
`_R`, `_D`, `_L`). Only the configured button is bound: the other buttons of the controller still belong to DCS.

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

- **`boost`** multiplies the translation or turn speed: `factor` (3 = triple; less than 1 = slow mode), `toggle` (one press turns
  it on and another off; otherwise, while held) and `ramp` (seconds of transition).
- **`speed_step`** raises and lowers the **base** speed while you fly: each press multiplies or divides by `step`, and holding
  repeats. It stays between `min` and `max`, combines with `boost` and resets when each mission starts.
- **`level`** levels with the horizon: the roll to 0 (`roll`) and, with `pitch = true`, the pitch too; `rate` = maximum °/s,
  `smoothing` = seconds to ease in and out. **Near the vertical the levelling is suspended** (in the free camera, the free orbit
  and onboard): looking almost straight up or down, «level horizon» stops making sense and the slightest movement would spin the
  whole image. From `vertical_off` degrees of pitch (88.5) the camera moves as if not levelled, so it can **cross the vertical**;
  when it drops below `vertical_on` (80), on either side, the levelling acts again and straightens it (a half turn if it crossed).
  If you stop between the two values after entering the zone, it stays unlevelled until you go below `vertical_on`. The same
  happens when tracking takes it to the vertical (an aircraft passing right overhead) or the aircraft in onboard (a loop). With
  tracking, an aircraft passing near the vertical but outside the zone spins the image fast (that is what a level horizon
  demands): if that happens, lower both values (for example 80 and 70). `vertical_off = 90` never suspends it.
- **`tp_buttons`** (`b1` … `b8`): **buttons for Touch Portal**. When pressed (and when released) the plugin fires its *Controller
  button* event with the number; in Touch Portal you put whatever you want in that event (OBS, other plugins…). They accept
  `shift`: `tp_buttons = { b1 = { src = 'JOY_BTN4', shift = true } }`, and `JOY_BTN4` alone keeps doing its own thing. Like the
  other buttons of the mod, they work in the free camera (F11) and need the remote control (`remote.enabled`, on by default).
- `views`, `bookmarks`, `chase`, `track`, `sticky`, `autozoom`, `group_fit`, `shake` and `instance` have their buttons in their
  own sections.

### Shift button

While you hold the **shift** button, the buttons and axes marked `shift = true` do their function instead of the normal one of
the same control: a controller with few buttons does twice as much.

```lua
shift = { src = 'JOY_BTN8', device = 'Controller' },
level = { button = { src = 'JOY_BTN7' }, toggle = true },                 -- JOY_BTN7 alone: level
track = { button = { src = 'JOY_BTN7', shift = true }, toggle = true },   -- shift + JOY_BTN7: tracking
axes = {
    pan  = { src = 'JOY_RX' },                 -- the right stick turns the camera...
    zoom = { src = 'JOY_RX', shift = true },   -- ...and with shift it zooms (the turn stays still)
},
```

A button with no shift combination works the same with or without it. An axis with `shift = true` only moves with shift held
and, meanwhile, the normal axis of the same control stays still. In the configurator it is called the **modifier button**:
Functions → Modifier button, and the «With modifier» box of each axis and button (or hold it while assigning).

### Other DCS views

- **The mod acts in the free camera (F11) and in the cockpit mode.** In the cockpit (without the cockpit mode), F2, the object
  view (RCtrl+F2) and the DCS map it neither moves the camera nor presses commands: those views work as always with their keys.
  The aircraft view of the mod replaces them inside F11.
- **`cockpit_release = true`:** outside F11 the controllers belong to DCS. Half a second after leaving F11 the mod removes its
  input layer and DCS gets its axes and buttons as if the mod were not there; back in F11 it puts it again. Meanwhile the buttons
  of the mod do nothing, but Touch Portal does (its view buttons enter F11). With `false`, the buttons of the mod work in every
  view.

## Camera bookmarks

Save camera positions and return to them with smooth travel, in the free camera (F11) and in the onboard view (the cameras of the
aircraft).

- **Buttons** (`bookmarks.save / next / prev / delete`): save, next, previous (they wrap around) and delete the current one.
- **Go to number** (Touch Portal): jumps to bookmark N of F11 without going through the others. From the aircraft view it turns
  it off and travels; from other DCS views it enters F11 and jumps. **Two presses in a row** (less than 1 s) of the same bookmark =
  **cut**: the camera jumps to the bookmark without a transition, also halfway through a travel.
- **Travel:** it lasts `bookmarks.duration` seconds (0 = jump), **starts with the speed the camera had** and arrives stopped.
  Moving an axis cancels it; asking for another bookmark mid-travel starts a new one from where it is. With levelling, the travel
  keeps the horizon straight; with tracking, the camera goes to the saved position looking at the target.
- The **FOV** is saved too. Bookmarks are **per map**, not per mission.
- **Files** (the native DCS ones, in `Saved Games\DCS\Config\View\Bookmarks\`): F11, `terrains\CameraBookmarks<map>.lua` (in
  kilometres); onboard, `CameraObject\<type>.lua` (those of the DCS object view, in the axes of the aircraft). The DCS format
  does not store roll: going to a bookmark leaves the camera level.

## Target tracking

`track` (configurator → Functions → Tracking; the package gives it no button: it is turned on from Touch Portal).

- The camera **aims** at an aeroplane or helicopter (never at ground units, ships or weapons) without moving from its place. If
  there are aircraft less than `radius` metres from each other (chained), it aims at the **centre of the group**.
- **Which target it picks:** in F11 it prefers those that **approach** (it considers where each will be in `approach` seconds).
  At similar distances it keeps the current one: another has to be `switch_margin` % closer and the current one must have been
  chosen for 2 s. An aircraft joins the group at `radius` m and leaves at 1.3 × `radius`, so the group does not flicker.
- **When the group changes** (an aircraft splits off or joins), the centre the camera points at moves: the camera goes from the
  previous centre to the new one in `regroup` seconds (3), without a jolt. With 0, at once.
- **Smoothness:** `smoothing` (seconds of damping) and `rate` (maximum turn, °/s). `compensate` (100 %) makes the camera turn by
  itself with the movement of the target, so you can raise `smoothing` a lot without it falling behind. `lead` leaves room ahead
  of the aircraft in the frame. `stabilize` filters the target position (raise it only if aircraft arrive in jumps in
  multiplayer). When turned on or when the target changes, the turn to it is a smooth travel.
- While it lasts, **turn and tilt shift the framing** relative to the target (up to `offset_frame` % of the way to the edge of
  the image, the same at any zoom) and it returns by itself in `offset_return` seconds when released. Translation, roll and zoom
  remain free.
- With levelling, the pitch to 0 (`level.pitch`) is suspended while tracking.
- Trace: lines `seguimiento:` in `Logs\Camera6DOF_Engine.log`.

### Locked tracking

`sticky` (configurator → Functions → Tracking): tracking **stays with the aircraft or group on camera** when you turn it on (the
one already followed or, without tracking, the one the camera looks at) even if another one gets closer, and the group is **frozen** with the aircraft it has at that moment (if one splits off it leaves, if it returns it joins,
but no new one joins). Without it, the group chosen with «next / previous aircraft» lasts `track.hop_hold` seconds and then the
automatic choice returns.

Locked tracking can be left always on: every time you **turn tracking on** with it on, it locks onto the aircraft or group that is
on screen at that moment (the one of the aircraft view or the one closest to the centre of the image). If there is none in front
of the camera, it locks onto the first one tracking chooses. So pointing at an aircraft and pressing tracking follows that one.

## Auto zoom

`autozoom`: with **tracking on**, the field of view follows the distance to the target (farther, tighter; closer, wider).
`strength` = how much (0 % nothing; 100 % the target always takes the same size). It takes as reference the framing when it is
turned on, when you finish using the zoom by hand and when the target changes. `auto = true` leaves it always on with tracking.

### Group framing

`group_fit`: with tracking on, it **keeps the whole formation in frame**. If the aircraft of the group do not fit in the central
`autozoom.fit` % of the image, it opens the zoom just enough (fast) and, when they close up, tightens slowly
(`autozoom.smoothing`). With auto zoom it returns to the zoom of the distance; without it, to the framing you had. It uses the
aspect ratio of your DCS options (16:9, ultrawide, three screens…); the engine log says which one it read.

## Handheld camera

`shake`: a soft, organic sway, like a camera held by hand. It adds to everything else (travels too) and when turned off the
camera returns exactly to where it was. `amplitude` = degrees of sway, `position` = metres of drift, `frequency` = pace (Hz),
`ramp` = seconds to fade in and out.

**In the onboard view** the camera sits on a mount that yields with the acceleration of the aircraft: with more g it pitches
down and bounces; with lateral acceleration it turns sideways. `onboard_gain` = degrees per g, `onboard_frequency` = stiffness of
the mount (Hz), `onboard_damping` = damping (1 = no bounce). If it is hardly noticeable, raise `onboard_gain` (1.5–2) and lower
the frequency (~2) and the damping (~0.2).

## Aircraft view

An aircraft view of the mod's own, **inside the free camera (F11)**: the camera follows an aircraft by reading its position,
without the limits of the F2 and object views of DCS (travel from any distance, direct change of aircraft). It has three modes.

- **Entering turns tracking off.** Every time you enter onboard, orbit or free orbit (turning the view on, changing mode or
  moving to another aircraft) target tracking is turned off: that close to the aircraft, tracking it gives odd movements. If
  you want it inside the view, turn it on afterwards with its button (or with *Take tracking*); it stays on until the next
  time you enter a view. Without tracking, DCS-Depth-of-Field focuses with its own autofocus.
- **Turning it on:** with the view buttons of the mod or of Touch Portal (*Aircraft view* → *View: aircraft view (F2)* = chase,
  *View: onboard*, *View: free orbit*), or with *Take* (see «Choose and take»). From outside F11 they enter F11 first. It follows
  the tracked aircraft or, if there is none, the one the camera looks at (up to 20 km). The F11 button turns it off and leaves the
  camera where it is; it also turns off with a group jump, an F11 bookmark or on leaving F11.
- **Travel:** when it is turned on or the aircraft changes, the camera leaves with its speed and arrives in the
  `view_transition` time (in the package, 10 s up to 1 km and up to 15 s at 20 km; farther, a cut).
- **Next / previous aircraft** go to the **leader of the next / previous group** (natural order of the names: `#1`, `#2`…
  `#10`); *Group leader* goes to the leader of the followed group.

**Chase (orbit).** The camera stays `chase.distance` metres from the aircraft, where the line from it to the aircraft crosses
that sphere, and always looks at it. Turn and tilt **orbit** (`chase.orbit_rate`); forward / back **move closer and farther**
(`chase.zoom_rate`, between `min_distance` and `max_distance`). `chase.frame`: `heading` (turns with the heading of the aircraft,
without banking), `world` (fixed relative to the map) or `attitude` (with the whole aircraft); `chase.lag` = seconds with which it
follows its turns. The bookmarks are those of F11.
- **Group mode** (Touch Portal → *Camera* → *Group orbit*): it is a switch. On, the orbit and the free orbit go with the **centre
  of the formation** (aircraft less than `track.radius` m apart, chained), moving away until it fits, and the **taken tracking**
  follows the formation; off, the aircraft alone. It applies if you are already in the orbit (the change between aircraft and
  formation is smooth) and the next time you take it; by itself it does not change the view.

**Onboard.** **Cameras fixed to the aircraft**, like GoPro cameras, at the bookmarks of the aircraft type
(`CameraObject\<type>.lua`, those of the DCS object view: the ones you saved with RCtrl+F2 work as they are). It enters at the
last camera you used on that aircraft; «next / previous bookmark» change camera, «save» saves the current one and «delete»
removes it. The camera goes with the whole aircraft (roll and pitch included), and the axes move it around the aircraft **in the
axes of the camera itself, as seen**: forward = where it looks, right and up = those of the image (with levelling, up is the
vertical). It moves at `chase.onboard_speed` m/s and `chase.onboard_turn` °/s, with the alternative speed and the speed
adjustment. If the type has no cameras, it starts behind and above. With levelling, the camera stays in place but with the
horizon straight, and turn and tilt go with the vertical of the world.

## Free orbit

A mix of the orbit and the free camera: the camera **goes with the aircraft** (or, with the group orbit, with the **centre of the
formation**) but the axes move it **freely in all six axes**, as in F11. If you touch nothing, it stays in the same place
relative to the aircraft (it does not turn with it or look at it; turn tracking on if you want it to look at it).

- **Taking it:** Touch Portal → *Aircraft view* → *Take: free orbit* (on the chosen aircraft), *View: free orbit* (on the one
  being looked at) or `views.orbit_free`. From far away it travels like the orbit; from the orbit or the onboard of the same
  aircraft it stays where it is.
- Everything of the free camera works: speeds, levelling, tracking, auto zoom, handheld camera. *Group orbit* changes the
  reference between the aircraft and its formation without moving the camera.
- **Speed when coming from onboard (or going to it):** the free orbit moves at the free camera speed (`speed.move`,
  `speed.turn`) and onboard at its own, much slower one (`chase.onboard_speed`, `chase.onboard_turn`), meant for moving
  centimetres away from the aircraft. When switching between them on the same aircraft the speed does not jump: it goes
  from one to the other in `chase.speed_blend` seconds (3; configurator → Aircraft view → more settings; 0 = at once). Over
  that same time, going from onboard to the free orbit, **the camera lets go of the aircraft little by little**: in onboard
  it turns with the aircraft and in the free orbit it does not, so instead of stopping at once it follows the aircraft's
  turns less and less until it is free.
- **From the free orbit to onboard:** a smooth travel to the chosen camera of the aircraft (the onboard bookmark), in
  `bookmarks.duration` seconds, leaving with the speed the camera had and taking the aircraft's turning into account (no jerk
  even while it is turning).

## Cockpit mode

The camera of the **cockpit (F1) of your aircraft** with the six axes: you move around the cockpit and turn your head. At the
edge of where DCS lets the head move, the camera **leaves by itself to the onboard view** of the same aircraft (F11, attached to
the aircraft) and keeps moving outside; when you bring it back in, it **returns to the cockpit**. All without jumps and with the
inertia of the camera.

- **Turning it on and off:** Touch Portal → *Aircraft view* → *Take: cockpit*, or `views.cockpit` (configurator → Functions →
  Cockpit mode). If you are not in the cockpit, it enters first. Another press turns it off (if you were outside, the camera
  stays in the onboard view). It also turns off with another view or take button, or when the view changes with the DCS keys.
  From the cockpit the controller buttons do not reach the mod (`cockpit_release`): use Touch Portal.
- **How it moves the head:** with the same commands as TrackIR (position and rotation, all six at once). The first time on each
  aircraft it measures for about 0.3 s how much each command moves (the camera moves a little: that is the calibration).
- **Speeds:** those of the onboard view (`chase.onboard_speed` m/s and `chase.onboard_turn` °/s), with the alternative speed,
  the speed adjustment and the smoothing, the same inside and outside. The zoom works as always.
- **Stops:** DCS does not let the head leave a box (in the stock A-10C, about 0.1 m up, 0.3 m down and 0.25 m to each side). The
  first time you reach a side, the mod sees the head no longer advances and notes the stop there. When the head turns, the camera
  moves a little by itself (the eyes go with the neck and, looking back, the body moves aside, as with TrackIR): the mod takes it
  into account.
- **Leaving to the onboard view** (`views.cockpit_exit = true`): as soon as you reach a stop already measured and keep pushing,
  the camera switches to F11 in the onboard view of the same aircraft, from where it is and with its movement. It turns with the
  aircraft, like the cockpit, and the axes move it outside. With `false`, the camera stays at the stop.
- **Returning to the cockpit:** when the camera is again **inside the box** (with a 6 cm margin), its rotation and zoom fit in
  the cockpit (yaw under 170°, pitch under 85°, roll under 80°, zoom from 20° to 140°) and you have already made that turn inside
  the cockpit, it returns with the head in that place. The turn matters because, looking back, the body moves 0.2 m or more aside
  and the mod only knows how much for the turns it has seen: otherwise, turn the camera forward to get in.
- **By hand from Touch Portal:** *Aircraft view* → *Cockpit: leave / return* leaves without pushing against a stop, or returns
  even if the camera is outside the box (then it is a cut: the head goes to the nearest point of the box). The *cockpit mode*
  state (*Off* / *Inside* / *Outside*) lets the *Take: cockpit* button show where the camera is.
- **Known cockpits:** what it measures of each aircraft (the scale of the commands, the stops, how much the body moves aside
  when turning, and a copy of its `Views.lua`) is saved in `Config\Camera6DOF_Cabinas.lua`. The next time on that aircraft it
  does not calibrate, it leaves through each side without stopping and can return looking backwards. If you change `Server.lua`
  or the `Views.lua` of the aircraft, the mod notices and measures the stops again. The file can be deleted: it measures again.
- **Enlarging the box:** in the configurator (DCS → Head in the cockpit) each measured cockpit shows what was measured on each
  side; *Change its box* adds its block to `Server.lua` and from there you change the limits. It applies **when DCS is fully
  restarted**. With the F/A-18C and `x = {-0.6, 0.8}, y = {-0.6, 0.5}, z = {-0.6, 0.6}` the head reaches about 0.6 m to the
  sides, 0.5 up and 0.75 forward.
- **What you notice:** on switching to the onboard view the model changes (from outside you see the exterior of the aircraft and
  the pilot) and so does the sound. If F11 cannot be entered (a server without external views), the camera stays in the cockpit
  with the stops.
- **Multiplayer:** only the cockpit of your own aircraft (DCS does not let you see others').

## Camera routes

A **route** is a list of **keyframes** (camera positions) the camera flies through by itself, on a rounded curve, like a crane or
a drone. They are **fixed on the map** and **separate from the bookmarks**.

- **Where they are saved:** one file per map, `Config\View\Bookmarks\Camera6DOF_Recorridos_<Map>.lua` (shared by the instances
  that share the bookmarks). There can be several routes per map.
- **Each keyframe** stores the position, the orientation (with roll), the zoom and **the speed of the leg that reaches it** (m/s).
  The first one has no leg (except in a loop: the one from the last to the first); its seconds are those of the **travel** from
  wherever the camera is. When a keyframe is added it gets `bookmarks.route_speed` (m/s) and `bookmarks.route_time` (s); you change
  them later in the configurator or, the speed, from Touch Portal.
- **Building it** (Touch Portal → *Routes*, in F11): place the camera and *Add keyframe*; repeat. *Delete last keyframe*, *New
  route* and *Next / Previous route* to choose which.
- **Touching it up from the game:** the chosen route has a **current keyframe**. *Next / Previous keyframe* and *Go to keyframe
  number* take the camera to it (two presses = no travel); place it with the axes and *Replace keyframe* (keeps its speed),
  *Insert keyframe after* or *Delete current keyframe*. *Speed: faster / slower* changes the speed of the leg that reaches the
  chosen keyframe, in steps (…, 20, 25, 30, 40, 50, 60, 70, 80, 100, 120, 150… m/s).
- **Playing:** *Play* takes the camera to the first keyframe and carries on; without loop it starts and stops gently at the last
  one. **Two presses in a row** = **cut** (starts at the first without travel). *Play route number* chooses it and plays it in one
  go. From another DCS view it enters F11 and starts at the first keyframe.
- **Getting it ready:** *Route: go to route number* (its own action in Touch Portal and Stream Deck, with the route number and
  the keyframe number) **chooses the route for that instance** and takes the camera to that keyframe (two presses = no travel),
  without playing it; then *Play* plays it. The routes are the same in both instances (they share the file), but each instance
  has **its own chosen route**: you can get one ready in each and start them with *Play* on each instance.
- **Loop:** *Loop (on / off)*; from the last it returns to the first without a jerk.
- **The shape:** an **always rounded** curve (B-spline) that starts at the first keyframe and ends at the last one; it does **not
  go exactly** through the middle ones: it gets close to them without spikes or loops (at a 90° corner it cuts a sixth of the
  diagonal). The closer together the keyframes, the tighter it follows them.
- **The pace:** each leg runs at **its constant speed** (from where the camera passes closest to a keyframe to where it passes
  closest to the next one). Between two legs the speed changes **gradually**, over the route's **transition** seconds
  (`bookmarks.route_blend` or its own, in the configurator); without loop, that is also how long it takes to start and to stop.
  If the path turns back at a keyframe (there and back, a two-keyframe loop), the camera slows down to a stop there and starts
  again. Two keyframes in the same place = the camera stops, turns (and zooms) without moving for the seconds of the second one,
  and carries on.
- **Rotation and zoom:** they reach each keyframe's orientation and zoom when the camera passes its place, without overshooting.
- **Leave whenever you want:** **moving any axis** releases the route with the speed it had; *Stop* stops it dead. A bookmark, a
  group jump, the aircraft view or leaving F11 also end it.
- **Tracking:** with tracking, the position follows the route and the camera looks at the tracked aircraft. Levelling, handheld
  camera and auto zoom work as always. **Zoom:** if every keyframe has it, the route drives it; if you move the zoom, it stops
  driving it until the next time.
- **Configurator:** Bookmarks → Routes. The mod reads the file again when it changes, also with the mission running.

## Choose and take

To direct live, the buttons of the *Aircraft view* action (Touch Portal) are of two kinds:

- **Choose** (they do not move the camera): previous / next *aircraft* (all the aircraft of the mission, in natural order of
  their names), previous / next *onboard camera* (the cameras of the type of the chosen aircraft) and previous / next *bookmark*
  (those of F11). When you save, delete or go to a bookmark or a camera, that one becomes the chosen one.
- **Take** (they take the camera to what is chosen; from outside F11 they enter first): **Orbit** (chase on the chosen aircraft),
  **Onboard** (at the chosen camera), **Free camera** (to the chosen F11 bookmark and, with tracking on, the target becomes the
  chosen aircraft), **Free orbit** and **Cockpit**. **Two presses in a row** = **cut**, without travel.
- **Take tracking** (*Take: tracking*): turns on tracking and locked tracking together on the **chosen aircraft**, without changing
  the view or moving the camera (in F11 and in the free orbit). With another aircraft chosen, it moves to it; with the same one, it
  turns both off. It follows only that aircraft or, with the **group mode**, its formation. The usual *Tracking* button stays as
  **automatic tracking**: it follows the group nearest the centre and changes by itself. State *Taken tracking* (`take_track`) and its event.
- **Locked tracking:** when turned on, its target is the aircraft on camera (not the chosen one) and its group; if you choose another
  aircraft, it does not change until you press **Take: free camera**, which moves it to the chosen one. So, if a formation splits, each instance can follow one part.
- **On camera** (Touch Portal state): the followed aircraft (with the group orbit, the numbers of its formation: `1-2-3-4`), the
  group tracked in F11 or the aircraft the camera looks at.

With `views.buttons = 'select'` **the controller buttons do the same**: F2 = Orbit, RCtrl+F2 = Onboard, F11 = Free camera, next /
previous aircraft and bookmark = choose. With `'direct'` they do what the next section says.

## Views and change of aircraft

With `views.buttons = 'direct'`, the buttons of `views` (configurator → Functions → Aircraft view):

- `views.f2`: aircraft view in **chase**; `views.object`: **onboard**; `views.orbit_free`: **free orbit**; `views.free`: enters
  F11 or, if you are already in it with the aircraft view, turns it off. The F11 of the mod is «F11 Jump to free camera»
  (`iCommandViewFreeJump`): it enters the free camera from the current view (the stock F11 of DCS takes the camera to an airfield).
- `views.next_aircraft` / `views.prev_aircraft`: **in F11**, they turn the camera (without moving it) towards the **next or
  previous group of aircraft on screen** (next = the nearest to the right; it wraps around), which becomes the tracking target
  for `track.hop_hold` seconds; **with the aircraft view**, the leader of the next / previous group; **outside F11**, they enter
  F11 with the aircraft view on it.

## Depth of field (DCS-Depth-of-Field)

If you have the separate mod **DCS-Depth-of-Field** installed (v0.7.0 or later: real camera depth of field, in F11 too, with lens
profiles), Camera6DOF drives it without any configuration.

**Automatic focus.** Only with **tracking** on: in the free camera and in the free orbit it focuses the aircraft of the tracked
group nearest the centre of the image; in the orbit and onboard, the aircraft of the view. The distance of its focus plane (along
the camera axis) is sent every frame. Without tracking and without a taken focus (or outside F11), DCS-Depth-of-Field uses its
own autofocus.

**Cinema focus pull (Touch Portal, action *Depth of field*).** Choosing changes nothing; *take* applies it with the transition
of DCS-Depth-of-Field (`transition` in its `LensDOF.cfg`, 2 s):

- **Focus:** *previous / next aircraft* goes through a list of its own of the aircraft of the mission (independent of the camera:
  you can focus one aircraft while the camera follows another; the first entry is *Automatic*). *Take* moves the focus to that
  aircraft, even if it moves during the transition, and then **follows** it (the focus goes with the aircraft); with *follow the
  target* off it leaves it **fixed** at that distance. *Take* with *Automatic* chosen, or *Focus: automatic*, returns to the
  automatic focus. *Focus: take / automatic (toggle)* does both with one button: it takes the chosen one or, if the focus is
  already taken, returns to automatic (state *focus taken* On / Off, so the button can turn green).
- **Chosen point:** *Focus: take the point at the centre of the image* (or **Ctrl+Shift+F6**, the DCS-Depth-of-Field key) focuses
  whatever is at the centre of the image and **follows** it: aim at the pilot's helmet, the tail of another aircraft or a building
  and press. If the point is on an aircraft (less than 40 m from its centre) it goes with that aircraft, however it manoeuvres and
  however the camera moves; otherwise it stays fixed in the world. The focus moves to it with the transition. Release it with
  *Focus: automatic*, with **Ctrl+Shift+F5** or by taking the focus of an aircraft. It is a rigid point, it does not track the
  image (if the pilot moves his head, the point does not follow), and it needs DCS-Depth-of-Field v0.11.0 or later.
- **Aperture:** *open / close one stop* chooses the f-number; *take* moves to it gradually.
- **Lens:** *previous / next profile* chooses a profile; *take* moves from one lens to the other blending their characteristics. The state
  *Focal length for the current zoom* gives the focal length that matches the camera zoom at that moment (the full-frame
  equivalent, or for the sensor set in DCS-Depth-of-Field), to show it on the take-lens button.
- *On / off*, *Autofocus mode* and *On-screen notice* (that of DCS-Depth-of-Field, which is also visible in multiplayer).

Each choice appears in the on-screen notice of DCS-Depth-of-Field («Focus chosen: …», «Lens chosen: …», «Aperture chosen: …»).

**Settings (action *Depth of field: set a value*).** Any setting of `LensDOF.cfg` (f-number, strength, radius, samples, sensor,
effects, autofocus, transition, notice…) and the profile by its name, with its value and *Instant* or *With transition*. Several
actions on the same button make quick presets. They are not saved in `LensDOF.cfg`.

**States** for Touch Portal: depth of field (*Not installed*, *Off*, *On*), profile and chosen profile, f-number and chosen
f-number, focused distance, where the focus comes from (*Camera6DOF*, *model*, *centre*, *fixed*), chosen aircraft and its
distance, taken aircraft, focus state (*Automatic*, *Transition*, *Fixed*, *Following*), follow the target and on-screen notice
(*On* / *Off*) and transition time.

Without DCS-Depth-of-Field none of this does anything. In `Logs\Camera6DOF_Engine.log` the lines `profundidad de campo:` say
where the focus comes from (and each taken focus).

## Touch Portal

### Plugin

`TouchPortal\Camera6DOF.tpp` runs the mod from Touch Portal (phone or tablet) without taking the focus away from DCS. It is
Windows PowerShell: nothing else needs installing. **The plugin is in English**; the texts sent by the mod (notices,
«Automatic»…) use the language of the mod.

**Installation.** In Touch Portal (PC): *Settings → Plug-ins → Import plug-in* → `Camera6DOF.tpp`, accept the warning and restart
Touch Portal if it asks. **When updating** to a version with a new plugin you have to import it again (`Install.cmd` tells you).

**Settings** (*Settings → Plug-ins → Camera6DOF*): command port of instance 1 (47713) and 2 (47714) — they are `udp_port` + 100
of each instance —, state port (47700), Saved Games folder of each instance (that of the second, empty if you only use one),
whether the target follows the active DCS window and whether the plugin starts the window switcher (see «Several DCS instances»).

**Actions**, in six groups. All end with the instance: *Active instance* (the target one; the default), *Instance 1*, *Instance
2* or *Both*. With a single DCS instance you do not need to touch it.

| Group | Action | Options | Hold |
|---|---|---|---|
| Camera | Camera function | Tracking, Locked tracking, Level horizon, Auto zoom, Group framing, Handheld camera, Alternative translation / turn speed, Recorder, Aircraft view, Group orbit × Toggle / Turn on / Turn off | on while pressed |
| Camera | Base speed | Translation + / −, Turn + / −, Reset | repeats |
| Aircraft view | Choose, take, go now | *Choose* (picks without moving the camera): next / previous aircraft, onboard camera and bookmark. *Take* (takes the camera to what is chosen): orbit, onboard, free camera, free orbit, cockpit. *Cockpit: leave / return*. *Go now*: next / previous aircraft, group leader. *View*: F2, onboard, F11, free orbit | — |
| Bookmarks | Bookmark | Save, Next, Previous, Delete, Go to number (with the number) | — |
| Routes | Route | Add / delete last keyframe, New route, Next / previous route, Play, Stop, Loop, Next / previous keyframe, Replace, Insert after, Delete current keyframe, Play route number, Go to keyframe number, Choose: next / previous keyframe, Take: chosen keyframe, Speed: faster / slower | — |
| Depth of field | Focus, aperture, lens | On / off; Focus: previous / next aircraft, take, follow the target, automatic, take / automatic (toggle); Aperture: open / close one stop, take; Lens: previous / next profile, take; Autofocus mode; On-screen notice | — |
| Depth of field | Set a value | setting of `LensDOF.cfg` (or profile), value, *Instant* / *With transition* | — |
| Instances | Switch DCS window and target | Instance 1, Instance 2, The other instance (brings that window to the front and makes it the target; needs the watcher, see «Several DCS instances»); Target only: instance 1 / 2 / toggle | — |

**States**, grouped the same way (*Camera6DOF · Camera*, *· Aircraft view*, *· Bookmarks*, *· Routes*, *· Depth of field*, *·
Status*, *· Instances*): state of the instance (*In mission*, *No mission*, *Not responding*, *Disconnected*), view, switches
(*On* / *Off*), base speeds, last notice, tracking target (group, type, aircraft, distance, altitude, height and speed), aircraft
in view and next / previous groups, what is chosen and what is on camera (with the previous and next of each list), bookmarks,
routes, cockpit mode and depth of field; and, in *· Instances*, the active DCS window and whether the window switcher is
running (*Window switcher*, with its event *Window switcher changes*). The names are those of the mission editor.

- They belong to the **target instance** (`camera6dof.cur.…`) and, in addition, to **instance 1** in the group *Camera6DOF ·
  Instance 1* (`camera6dof.i1.…`), which the plugin creates when it starts: they are the ones the packaged page uses in its left half.
- With **two instances** (the folder of the second in the settings, or as soon as the second answers once) the plugin also creates
  those of the second, in *Camera6DOF · Instance 2* (`camera6dof.i2.…`). With a single one, the right half of the page stays empty.

**Buttons that change by themselves.** There is one event per value, with the instance in the same drop-down as the value
(*«When tracking becomes Instance 1: On»*). For the view buttons use *Free camera (F11) active*, *Onboard view active*, *External
view active* and *Free orbit active*: they turn off by themselves when the view changes. For the text: the event on the value
(or the events *Refresh text*, A and B) and under it *Change button text* with the value of the state.

**Controller buttons for Touch Portal.** The event *Controller button* (group *Controller buttons*) fires with *«1: Pressed»*
when button 1 of `tp_buttons` is pressed (configurator → Functions → Buttons for Touch Portal) and with *«1: Released»* when it is
released. Put the actions you want in it; if they are the same as those of a page button, put them in a *Flow* and call it from
both places. With two DCS instances both read the same controller: the plugin does not repeat the notice of the second.

Instances only publish their state during a mission. If a button does nothing, look at `%TEMP%\Camera6DOF_TouchPortal.log` and
`Logs\Camera6DOF_Hook.log` of the instance (each order appears as `boton remoto: …`).

**Pages made with the previous plugin (in Spanish).** Their buttons still send the orders, but their events (the colours and
texts that change by themselves) no longer fire, because the values are different (*Instance 1: On* instead of *Instancia 1:
On*). The page in the package is already converted. To convert one of yours: `python3 dev/touchportal/pagina_v29.py page.tpz2
out.tpz2` (from the repository), or redo its events by hand.

### «Camera6DOF Airshow» page

`TouchPortal\Camera6DOF-Airshow.tpz2` is a 13 × 8 page (landscape): columns 1–6, instance 2 (*IZQUIERDA*, left); column 7,
handheld camera and translation and turn boost of both and, at the top, *SWITCHER* (the window switcher: green
if it is running, red if not); columns 8–13, instance 1 (*CENTRO*, centre). Import it with *Import page*
after the plugin. Its button labels are in Spanish.

| Row | Each instance |
|---|---|
| 1 | depth of field: ◀ aircraft · **FOCUS AIRCRAFT** · aircraft ▶ |
| 2 | depth of field: ◀ open one stop · **APERTURE** · close one stop ▶ |
| 3 | depth of field: ◀ lens profile · **LENS** · lens profile ▶ |
| 4 | levelling · group mode · instance button (gives the focus to that DCS window, makes it the target and shows what is **on camera**) · automatic tracking · locked tracking |
| 5 | **ORBIT** · **TRACKING** (take tracking, with the tracked group) · group framing |
| 6 | ◀ aircraft · **FREE ORBIT** · aircraft ▶ |
| 7 | ◀ onboard camera · **ONBOARD** · onboard camera ▶ |
| 8 | ◀ bookmark · **FREE** · bookmark ▶ |

The arrows **choose** and show what they would move to (aircraft, camera, bookmark, focus aircraft, f-number or lens); the centre
buttons **take**: the view ones turn green when that is the view of the instance. In the depth of field rows (with
DCS-Depth-of-Field), the centre shows what is chosen: *FOCUS AIRCRAFT* moves the focus to the chosen aircraft (it turns green);
pressed again it returns to the automatic focus, unless you have chosen another aircraft meanwhile: then it moves the focus to
that one. *APERTURE* and *LENS* move to the chosen f-number and profile with the transition.

### «Camera6DOF Recorridos» page

`TouchPortal\Camera6DOF-Recorridos.tpz2` (8 × 5, needs plugin v40 or later) is for **creating, editing and previewing camera
routes** from the tablet. It works like the Airshow page: **the arrows choose** (and show what they would choose) and **the centre
button takes** what is chosen; pressed twice in a row, **without travel** (cut). Everything goes to the **active instance**: it works
with one or two DCS instances. Keyframes are saved from the free camera (F11) as it is (position, orientation and zoom), at
`bookmarks.route_speed` m/s; the names, the speeds and the transition are changed in the configurator (Bookmarks and DCS →
Routes), and the speed of each leg here too. Its button labels are in Spanish.

| Row | Buttons |
|---|---|
| 1 | ◀ route · **ROUTE** (the chosen one: name, position, keyframes and duration; pressing it **plays** it, green while playing and showing which keyframe it is at) · route ▶ |
| 2 | ◀ keyframe · **KEYFRAME** (the chosen one; pressing it **takes the camera** there) · keyframe ▶ |
| 3 | slower · **SPEED** of the leg that reaches the chosen keyframe (m/s) · faster |
| 4 | add at the end · insert after the chosen one · replace the chosen one (with the camera) · delete the chosen one |
| 5 | new route · delete the last one · stop · loop (green when on) · free camera F11 |

To review a route: choose a keyframe with the arrows (the camera does not move), take it with the centre, fix it with the axes and
*REPLACE*. Moving an axis during playback releases it.

### Remote control from other programs

The plugin uses a local UDP channel that another program **on the same PC** can use too (on by default):

- Each instance listens for orders on `127.0.0.1:` **`udp_port` + 100** and publishes its state on `127.0.0.1:47700` (the Touch Portal plugin listens there) and on `127.0.0.1:47701` (the Stream Deck one) twice per
  second and as soon as something changes (all on the same port; they are told apart by their command port).
- The orders do the same as the buttons, also for the functions without a button. Those that arrive with DCS in the menu are
  discarded, a «hold» order releases itself if it stops being repeated, and view changes less than 0.35 s after another are
  ignored.
- `remote = { enabled = true, port = 47713, notify_port = 47700, notify_port2 = 47701, state_hz = 2 }` (normally there is no need to
  touch it).
- **Testing it without Touch Portal:** with DCS in a mission, `Scripts\Camera6DOF\Camera6DOF-RemoteTest.cmd` shows the state of
  each instance and sends orders from the keyboard (close Touch Portal first: both listen on 47700).

```
order:  C6R1 <ms> <function> <op>
        ms       = send time in milliseconds since 1970 (UTC); those older than 5 s are discarded
        function = boost_move boost_turn level track sticky autozoom group_fit shake move_up move_down turn_up turn_down
                   bm_save bm_next bm_prev bm_delete bm_goto view_f2 view_object view_free aircraft_next aircraft_prev
                   instance_switch speed_reset record chase chase_leader chase_orbit ping
                   sel_ac_next sel_ac_prev sel_view_next sel_view_prev sel_bm_next sel_bm_prev (choose)
                   take_orbit take_onboard take_free take_orbit_free take_track view_orbit_free take_cockpit cockpit_swap (take)
                   rt_add rt_del rt_new rt_next rt_prev rt_loop rt_play rt_stop rt_kf_next rt_kf_prev rt_kf_set rt_kf_ins
                   rt_kf_del rt_kf_sel_next rt_kf_sel_prev rt_kf_take rt_kf_spd_up rt_kf_spd_down (routes)
                   dof_toggle dof_mode dof_osd dof_ac_next dof_ac_prev dof_focus_take dof_follow dof_auto dof_focus_toggle
                   dof_point_take
                   dof_f_open dof_f_close dof_f_take dof_profile_next dof_profile_prev dof_profile_take
                   (depth of field, if DCS-Depth-of-Field is installed)
        op       = tap | toggle | on | off | down | up   (down is repeated every 0.5 s while held)
                   bm_goto, rt_goto and rt_kf_goto take a number instead of op: C6R1 <ms> bm_goto 3;
                   rt_route_goto, route and keyframe: C6R1 <ms> rt_route_goto 2 1
                   DCS-Depth-of-Field setting: C6R1 <ms> dof_set <0|1> <key> <value>   (1 = with transition)
state:  C6S1 <command port> inst=<folder> mission=0|1 view=free|object|external|other|none track=0|1 sticky=0|1 level=0|1
        boost_move=0|1 boost_turn=0|1 autozoom=0|1 group_fit=0|1 shake=0|1 speed_move=<m/s> speed_turn=<deg/s> ver=<version>
        rec=0|1 chase=0|1 chase_grp=<group> bm=<i>/<n> bm_name= grp=<i>/<n> grp_name= msg=<last notice>
        tgt=<tracked group> tgt_type= tgt_n= tgt_dist=<m> tgt_alt=<m> tgt_agl=<m> tgt_spd=<m/s>   (no tracking: empty and -1)
        vmode=free|ext|none veh=<group in view> veh_unit= veh_type= veh_n= nxt= nxt_n= prv= prv_n=
        bmv_n= bmv_cur= bmv_ni= bmv_next= bmv_pi= bmv_prev=   cam=<on camera>
        sel_<ac|vw|bm>=<chosen> sel_<..>_i= sel_<..>_n= sel_<..>_pi= sel_<..>_prev= sel_<..>_ni= sel_<..>_next=
        rt=<routes> rt_cur=<current keyframe> cockpit=0|1|2 (cockpit mode: off, inside, outside)
        dof=-1|0|1 (depth of field: -1 without DCS-Depth-of-Field) dof_prof=<profile> dof_prof_sel=<chosen> dof_f=<f-number>
        dof_f_sel=<chosen> dof_focus=<m> dof_src=centro|modelo|externo|fijo dof_mode=0|1|2 dof_osd=0|1 dof_trans=<s>
        dof_mm=<focal length for the current zoom, mm; 0 = unknown>
        dof_sel=<chosen aircraft> dof_sel_i= dof_sel_n= dof_sel_dist=<m> dof_phase=auto|transicion|fijo|siguiendo
        dof_follow=0|1 (follow the target) dof_tgt=<taken aircraft>
        dof_sel_prev= dof_sel_next= dof_f_prev= dof_f_next= dof_prof_prev= dof_prof_next= (what the arrows would choose)
        (texts encoded as in a URL: %20 = space, UTF-8; i = 0 = none)
event:  C6E1 <command port> tpbtn <1-8> <1|0>   (controller button for Touch Portal pressed / released; sent at once)
```

## Stream Deck

`StreamDeck\com.deliverator.camera6dof.streamDeckPlugin` drives the mod from an Elgato Stream Deck with the **same functions as the
Touch Portal plugin** and both DCS instances. It can run at the same time as Touch Portal (each plugin listens to the state of the
mod on its own port). **The plugin is in English**; the texts sent by the mod are in the language of the mod.

**Requirements.** Windows, the Stream Deck application **6.4 or later** (it brings the Node.js the plugin runs on: nothing else to
install) and Camera6DOF v0.36.0 or later.

**Installation.** Double-click `com.deliverator.camera6dof.streamDeckPlugin` and accept in Stream Deck. The actions appear in the
list on the right, in the **Camera6DOF** category. **When updating** to a version with a new plugin, double-click the new file again;
if Stream Deck says it is already installed, uninstall it first (*Preferences → Plugins*) and repeat.

**Actions.** Drag one onto a key and choose what it does in the panel below:

| Action | Options | Hold |
|---|---|---|
| Camera function | Tracking, Locked tracking, Level horizon, Auto zoom, Group framing, Handheld camera, Alternative translation / turn speed, Recorder, Aircraft view, Group orbit × Toggle / Turn on / Turn off / On while held | with *On while held*, active while pressed |
| Base speed | Translation + / −, Turn + / −, Reset | repeats |
| Aircraft view | *Choose* (aircraft, onboard camera, bookmark: next / previous), *Take* (orbit, onboard, free camera, free orbit, tracking, cockpit), *Cockpit: leave / return*, *Go now*, *View* | — |
| Bookmark | Save, Next, Previous, Delete, Go to number | — |
| Route | keyframes, Play, Stop, Loop, Play route number, Go to keyframe number | — |
| Route: go to route number | route number and keyframe number: chooses it and takes the camera to that keyframe, without playing it | — |
| Depth of field | focus, aperture and lens (choose and take), on / off | — |
| Depth of field: set a value | one DCS-Depth-of-Field setting with its value, instantly or with transition | — |
| Instances | Instance 1 / 2 / The other instance (they switch the DCS window and the target), Target only | — |
| Status display | sends nothing: shows a piece of data of the mission | — |

All of them (except *Instances*) end with **DCS instance**: *Active instance* (the target one; it is the default), *Instance 1*,
*Instance 2* or *Both*. With a single DCS instance there is no need to touch it. A key with a fixed instance carries its number at
the bottom left.

**What each key shows.** The plugin draws the key: the label of the function at the top, its data in the middle (the aircraft the
arrow would choose, the tracked group, the f-number, the route…) and its position in the list at the bottom (`[3/6]`). The background
tells the state: **green** with a white stripe = on (tracking, active view, route playing, target instance…), **amber** = halfway
(cockpit mode with the camera outside the cockpit), blue = off and **grey** = no data from that instance (DCS closed or in the menu).
Long names are split into lines and shrink. All that can be changed key by key in *Key display*: **Label** (empty = the automatic
one), **Shows** (the data: *Automatic*, *Nothing* or any of the states of the mod —the same ones as in Touch Portal—) and **Lights
up with** (the state that lights it). With *Status display* and *Shows* you get a key that only shows a piece of data: distance to
the target, speed, current bookmark, focus, last notice…

If you give the key your own icon or title in Stream Deck, yours win.

**Plugin settings** (in the panel of any key, *Plugin settings*; they apply to all keys): command port of instance 1 (47713) and 2
(47714) —`udp_port` + 100 of each instance—, state port (47701, `remote.notify_port2` of the mod), Saved Games folder of each
instance (the one of instance 2, empty if you only use one), whether the target follows the active DCS window and whether the plugin
starts the window switcher (see "Several DCS instances"). Below them you get the version of the plugin and the status of each
instance, to check at a glance that the mod answers.

**What it lacks** compared with Touch Portal: the events (on Stream Deck the key already shows the state), the controller buttons
for Touch Portal and a ready-made page: the keys are placed by hand. The 15-key model fits one page per subject (views and aircraft,
tracking and zoom, bookmarks and routes, depth of field) using Stream Deck folders or pages.

**If it does not work:** the log of the plugin is `%TEMP%\Camera6DOF_StreamDeck.log` (it says which ports it sends to, every
command and how many states it receives from each instance). Grey keys with DCS in a mission = the state does not arrive: check that
the mod is v0.36.0 or later (`Logs\Camera6DOF_Hook.log` must say "estado a 127.0.0.1:47700 y 47701") and the ports in the settings.

## Multiplayer

The mod works the same in single player and in multiplayer (as a spectator too). In multiplayer you only see the aircraft DCS
sends to the client, you can only see the cockpit of your own aircraft and on-screen texts do not appear (they stay in the log).
If the camera does not move on a server, the server may be blocking `LoSetCameraPosition`: send the logs.

### Several DCS instances

Each instance uses its Saved Games folder (`DCS`, `DCS.instancia1`…) and its `Config\Camera6DOF.lua`. **Set a different
`udp_port` in each one** (e.g. 47613 and 47614; configurator → Advanced → The mod): the remote control of each listens on
`udp_port` + 100, which is how Touch Portal and the watcher tell them apart.

**Switching from one instance to another with a button.** Only the window with the focus gets the controller, so the mod only
acts in that one. Assign the same buttons in the `Camera6DOF.lua` of **each** instance (configurator → Functions → Two DCS
instances):

- `instance.switch`: switches to the **other** instance (the next one, if there are more than two).
- `instance.to1` and `instance.to2`: switch to **instance 1** or **2**, whichever is active. Instance 1 is the one with the lowest
  `udp_port` (with the plugin ports as shipped, the same as its *Instance 1*).

```lua
instance = { switch = { src = 'JOY_BTN3' }, to1 = { src = 'JOY_BTN7' }, to2 = { src = 'JOY_BTN8' } },
```

**The watcher.** The window switch is done by a small separate program (PowerShell), the *watcher*, because DCS cannot bring
itself to the front. There are two ways to have it running, and there are never two at once:

- **With Touch Portal, nothing to do:** the plugin starts it by itself (hidden) when there are two instances and starts it again
  if it closes; it ends with Touch Portal. Its state *Window switcher* (*Running* / *Not running*) says whether it is running,
  and the setting *Start the window switcher automatically* turns this off.
- **Without Touch Portal:** run `Scripts\Camera6DOF\Camera6DOF-SwitchHelper.cmd` and leave it open or minimised (to start it with
  Windows, put a shortcut in `shell:startup`).

If DCS runs as administrator, the watcher must run as administrator too (then, with `Camera6DOF-SwitchHelper.cmd`).

A window that is already in front is not touched: pressing the button of the instance that is already active does nothing (it
used to activate it again, and that made DCS lose the controller for an instant). The watcher brings the requested DCS window to
the front and leaves it **active with the keyboard focus** (and moves the pointer
inside if it was outside). With a window in exclusive full screen it may fail: use «borderless window». When the instance
changes, the axes of the one losing the focus return to 0 until you move them (otherwise a deflected stick would leave it turning
by itself).

The watcher also publishes which window is active: with the plugin setting *Target follows the active DCS window* (*Yes* by
default), the instance you click on (or switch to with Alt+Tab) becomes the **current target** of Touch Portal. If it does not
change window, look at `Logs\Camera6DOF_Switch.log` and `%TEMP%\Camera6DOF_SwitchHelper.log` (every switch is noted there, with
what Windows answered), and `%TEMP%\Camera6DOF_TouchPortal.log`.

## Known limitations

- **Shared input:** the mod adds an input layer that takes the axes and buttons of the configured devices. If you used them for
  something else in the aircraft, they may stop responding in F11 (with `cockpit_release`, outside F11 they belong to DCS again).
- **Cockpit (F1):** the mod only moves it with the cockpit mode. **Pause:** the camera also works with the game paused.

## If something does not work

**The camera moves by itself.** There are two possible causes, and the logs say which:

- **DCS moves it, not the mod.** `Camera6DOF_Engine.log` compares the camera at the start of each frame with the one the
  previous frame left and, if DCS has turned or moved it on its own, writes `la camara se mueve sola: DCS la gira … grados/s` (only if
  it lasts: more than 0.8 °/s for two 3 s stretches in a row, 3 s after entering F11 and not looking almost straight up or down).
  It is usually a DCS assignment in the free camera (Options → Controls, the views category) of another controller, the mouse
  or a virtual device (e.g. the 3Dconnexion emulator): DCS applies it with no dead zone, so an axis that does not return fully
  to the centre is enough to make it turn slowly. Remove that assignment in DCS.
- **A mod axis has stayed on.** When an axis has been deflected for 10 s without changing and outside its dead zone,
  `Camera6DOF_Hook.log` writes `eje quieto: <axis> de <controller> lleva 10 s en <value>`. Usually DCS stopped sending the axis
  changes because its window lost the focus for a moment: the mod releases the axes when the window switcher sees the window
  lose the focus or activates it itself; without the switcher running it cannot know. Moving the axis is enough to recover it.
  (A still value inside the dead zone moves nothing and is not logged.)
  Before that, after 2 s, it writes `eje parado: …` with the last values that arrived from that axis: if they were heading to
  the centre and stopped (e.g. 0.9, 0.7, 0.41 and nothing more), DCS did not send the return to the centre.

  DCS sometimes delivers the values of an axis out of order: it sends them in batches (about 16 ms, all with the same time) and,
  after the centre, an earlier one of the same batch arrives. That is why the mod **releases hanging axes** (`axis_release`, 1 s;
  it only acts on axes read through DCS, so the configurator only shows it —Advanced → The mod, under «Controller reading»—
  when that is not «Direct»):
  - if the centre arrived in the last batch and nothing else arrives, the stick is resting at the centre: it sets it to 0 in 0.06 s;
  - if it was heading quickly to the centre, after 0.25 s;
  - if it was coming down slowly towards the centre (at least 0.05 in the last half second) and stopped halfway, after
    `axis_release` seconds without any new value.

  A stick **held still is not released**, however long it goes without sending values (some controllers send nothing for seconds
  while held), and neither is one held against the rim. That leaves one case uncovered: a stick at full deflection that is let go
  and whose return DCS does not send stays on until you move it.

  Each time, `Camera6DOF_Hook.log` writes `eje soltado: …`. If the camera stops while you hold a stick still, set `axis_release`
  to 0 (never release) and send the log. A zoom on a springless axis (throttle lever): make it an absolute axis (see "Zoom").

  **Direct reading of the controllers.** The real fix is not to depend on what DCS delivers: the mod ships its own DLL,
  `Scripts\Camera6DOF\c6input.dll`, which reads the real position of each controller with DirectInput (the same thing DCS
  uses; it does not touch DCS, installs nothing and connects to nothing). With `input_source = "auto"` (configurator →
  Advanced → The mod → "Controller reading") **each axis is read directly from the controller as soon as, on
  moving it, the DLL is checked to give the same as DCS**; until then (the first movement of each axis after starting DCS) it
  goes through DCS. An axis read this way cannot get stuck and is not released while you hold it: `axis_release` and the
  `eje parado` notes no longer apply to it. With another window in front it is 0. **Buttons work the same way:** each button (and each
  hat direction) is read from the controller once, on pressing it twice, the DLL sees it pressed at the same time as DCS;
  from then on the press still arrives through DCS (or the controller, whichever comes first) but **the controller says when
  it is released**, so a held button (the modifier, the alternative speed, up / down) cannot stay on if DCS does not report
  the release. **What has been checked is remembered** in `Config\Camera6DOF_Mandos.lua` (per controller and DLL version): in
  later sessions axes and buttons use direct reading from the first moment. If a checked axis stops matching DCS (another
  controller on that port, for instance), it goes back to DCS and is forgotten; deleting that file makes everything be
  checked again. If an axis does not match DCS, or the DLL does not find a controller, that one stays on DCS as before; if
  the DLL cannot be loaded (an antivirus, for instance), the log says so once and everything goes through DCS; and if direct
  reading gives an error while running, it turns itself off, releases what it held and everything goes back to DCS. In
  `Camera6DOF_Hook.log`, lines `entrada directa: …`: the controllers the DLL sees (and what is `ya comprobado`, already
  checked, on each), each axis or button `comprobado` (checked), every time DCS keeps a value that is not the controller's
  (`DCS se quedo en … (eje colgado…)`, `DCS no aviso de que se solto … (boton colgado…)`) and a summary per axis and of the
  buttons every minute and when the mission ends. `input_source = "compare"` only compares and notes (the camera uses DCS) and `"dcs"` does not load the DLL. To
  update the DLL DCS must be closed (`Install` warns if it cannot).

The logs are in `Saved Games\DCS\Logs\`: **`Camera6DOF_Hook.log`**, **`Camera6DOF_Engine.log`** and
**`Camera6DOF_Commands.log`** (written in Spanish). They show which devices were detected, which buttons exist and what the mod
does. With `debug.overlay = true` the raw reading of each axis and the notices also appear on screen. If another program has a
log locked, the mod retries and, if it lasts, writes to `Camera6DOF_Hook.alt1.log`…; a locked log never stops the mod.

### Recorder

For problems that are hard to explain with the logs: it stores, frame by frame, what the mod reads from DCS and what it does, and
with that the scene can be run through the code again outside DCS.

- **Turning it on:** Touch Portal → *Camera* → *Recorder*, or `debug.record = true` to record each mission from the start.
- **File:** `Logs\Camera6DOF_Rec_<date>_<time>.c6r` (5 to 20 MB per minute). It stops by itself after `debug.record_minutes`
  minutes and when the mission ends; at most the `debug.record_keep` most recent are kept.
- **What to do with it:** when something fails, stop the recording and send it with the logs, saying roughly when it happened.

### How long the mod takes

To know whether the mod costs frames: with `debug.timing = true` (configurator → *Advanced* → *Recorder* → *Measure how long the
mod takes*) the mod measures how long it takes in each frame and every 30 s writes in `Logs\Camera6DOF_Hook.log` a line like this
(the log is in Spanish):

```
tiempos en 30 s: 2700 fotogramas | hook media 0.031 ms, max 0.25 | motor media 0.082 ms, max 0.61 | total media 0.113 ms, max 0.80 | fotogramas de mas de 1 ms: 0, de mas de 3 ms: 0 | reloj preciso (c6input.dll)
```

*hook* = reading the devices, the remote control and cockpit mode; *motor* = moving the camera; *media* = mean, *max* = worst
frame. At 90 fps each frame lasts 11 ms. The configurator shows the summary of the last session in *First steps* («Time the mod
takes»). The precise clock is that of `c6input.dll`; with `input_source = 'dcs'` (no DLL) only the mean is valid. Measuring has no
appreciable cost; when off, nothing is measured.

**Boot journal** (for problems when launching several instances): `%TEMP%\Camera6DOF_boot_journal.log`, common to all the
instances. Turn it off with `debug = { journal = false }`.

## Uninstall

Delete `Scripts\Hooks\Camera6DOF-hook.lua`, the `Scripts\Camera6DOF\` folder, `Config\Camera6DOF.lua` and, if you want,
`Config\Camera6DOF profiles`, `Config\Camera6DOF_Cabinas.lua` and `Config\Camera6DOF_Mandos.lua`. To stop using your `View.lua` / `Server.lua` settings, delete
the copies in `Config\View` (the configurator has a button for it).

## Licence and authorship

Camera6DOF was created by **Deliverator**.

**Redistributing and modifying it is allowed with attribution** (Deliverator). **Commercial use is not allowed without
contacting the author first.** (In spirit, equivalent to a Creative Commons Attribution-NonCommercial 4.0 licence, CC BY-NC 4.0.)
The software is provided «as is», without any warranty.

Camera6DOF is not affiliated with Eagle Dynamics. *DCS World* is a trademark of Eagle Dynamics SA.
