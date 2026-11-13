# Camera6DOF v0.23.0

> **Note:** this English translation is provisional and lags behind the Spanish `LEEME.md` (rewritten in v0.23.0). It will be redone
> after the configurator's UX/UI pass.

**Move the DCS World free camera with a SpaceMouse, a gamepad or a joystick.**

Camera6DOF lets you fly the DCS World free camera (F11) with six analogue axes: forward/back, sideways, up/down, pitch, roll and yaw, plus an
optional seventh zoom axis. Movement is relative to the camera itself and can be smoothed, with adjustable dead zone and
curve, for fluid camera shots.

It works **inside DCS**: no external program or installer is needed. You install it by copying a few files
and configure it with an included HTML page (or by editing a text file).

> **About this English edition.** This is a translation of the Spanish `LEEME.md`, plus `Update.cmd` (= `Actualizar.cmd`) and
> `Camera6DOF-Configurator.html` (= `Camera6DOF-Configurador.html`). Everything else in the package is still in Spanish: the mod's
> on-screen messages and logs, `Actualizar.ps1`, the comments in `Camera6DOF.lua` and the Touch Portal plugin. Log lines quoted
> below are therefore left in Spanish, with their meaning in brackets where it helps. Put `Update.cmd` and the configurator
> next to the Spanish files of the package (same folder as `Actualizar.ps1`).

**The whole mod runs in the DCS hook** (since v0.14.0; since v0.15.0 it is the only way): it places the camera right before
DCS draws, with the aircraft of that same frame, just like the DCS object view. No stutter in any view, multiplayer included,
and without touching `Scripts\Export.lua` (see «Where the mod runs»).

Made by **Deliverator**.

## What it includes

- Camera movement with **six axes**, with configurable speed, dead zone, curve (expo, from −1 to 1) and smoothing,
  global or per axis.
- **A different device for each axis**: e.g. the SpaceMouse for movement and a gamepad for zoom.
  Works with 3D mice, gamepads, joysticks and triggers (`mode = 'unsigned'`).
- **Continuous zoom** on an axis, on the camera's real field of view (smooth and proportional).
- **Configurable buttons:**
  - **boosted** translation and rotation speed while held (or as a toggle), with a smooth ramp;
  - **raise / lower the base speed** of translation and rotation while flying (each press ×1.25 by default,
    repeating while held); the setting resets at the start of each mission;
  - **level with the horizon** (roll to 0, and pitch if wanted) with smooth fade in and out.
- **HTML configurator** (`Camera6DOF-Configurator.html`): edits every option with sliders, shows the response
  curve, saves **profiles** as files and can also edit DCS's `View.lua` and `Server.lua` without touching the
  game installation.

**Scope:** the free camera (F11), and inside it its own **aircraft view** (chase and onboard cameras), which replaces the DCS
F2 and object view. In the other DCS views (cockpit, F2, RCtrl+F2, map) the mod does not touch the camera (since
v0.10.0). Tested with DCS World Stable on Windows.

## Package contents

```
LEEME.md                          the Spanish readme (README.md is this English translation)
Actualizar.cmd                    installs or updates the mod in your DCS folders (double click; see «Installation»); Update.cmd in English
Actualizar.ps1                    what Actualizar.cmd / Update.cmd does (PowerShell)
Camera6DOF-Configurador.html      configurator (open it with Chrome or Edge); Camera6DOF-Configurator.html in English
Saved Games/DCS/Config/
    Camera6DOF.lua                full mod configuration, with every option commented
Saved Games/DCS/Scripts/
    Hooks/Camera6DOF-hook.lua     reads the device and sends the commands (GUI environment); loads the hook_*.lua
    Camera6DOF/hook_input.lua     buttons, input layer and axis reading (hook)
    Camera6DOF/hook_zoom.lua      zoom and auto zoom (hook)
    Camera6DOF/hook_viewcmd.lua   sends the view and bookmark buttons to the engine (hook)
    Camera6DOF/hook_remote.lua    remote control: Touch Portal (hook)
    Camera6DOF/hook_instance.lua  DCS instance switching (hook)
    Camera6DOF/hook_engine.lua    starts the mod engine inside the hook (engine.lua and its modules)
    Camera6DOF/shared.lua         configuration loading and common utilities
    Camera6DOF/engine.lua         engine: loads the modules below and handles the hook's commands (export.lua up to v0.15.0)
    Camera6DOF/director.lua       decides each frame who moves the camera (bookmark, aircraft view or axes)
    Camera6DOF/views.lua          which view the camera is in (F11 or other)
    Camera6DOF/motion.lua         movement model for trips (bookmarks, aircraft view, tracking)
    Camera6DOF/freecam.lua        movement with the axes, tracking, levelling and handheld camera
    Camera6DOF/vec.lua            vector and rotation maths
    Camera6DOF/chase.lua          aircraft view: the free camera follows an aircraft
    Camera6DOF/control.lua        buttons: what each one does depending on the view
    Camera6DOF/recorder.lua       session recorder to diagnose bugs (only records if you turn it on)
    Camera6DOF/switch_instance.ps1  watcher that moves the focus to another DCS instance (only if you set up the button)
    Camera6DOF/Camera6DOF-SwitchHelper.cmd  launcher for the watcher (you run it yourself, once)
    Camera6DOF/bookmarks.lua      camera bookmarks; loads the bm_*.lua
    Camera6DOF/bm_files.lua       bookmark files (DCS format)
    Camera6DOF/bm_world.lua       aircraft and world objects
    Camera6DOF/bm_track.lua       target tracking
    Camera6DOF/bm_groups.lua      group jump and data for Touch Portal
    Camera6DOF/remote_test.ps1    remote control test (commands and state over UDP, without Touch Portal)
    Camera6DOF/Camera6DOF-RemoteTest.cmd  launcher for that test
TouchPortal/Camera6DOF.tpp        Touch Portal plugin (imported from Touch Portal; see «Touch Portal plugin»)
TouchPortal/Camera6DOF-Airshow.tpz2  ready-to-use Touch Portal page (13×6, one half per instance)
```

## Installation

**The easiest way (since v0.11.2): unzip the package and double-click `Update.cmd`** (or `Actualizar.cmd`; better with DCS closed).
It works for the first installation and for every new version:

- It looks for your DCS folders in Saved Games (`DCS`, `DCS.openbeta`, `DCS.instancia1`…), shows them with the version each one
  has and asks whether to install in all of them or choose one by one.
- If several share `Scripts` through a *junction*, it copies it only once.
- Before copying it saves what was there in `Saved Games\Camera6DOF_copias\<date>\`, and removes the mod files the new
  version no longer uses (also the mod's old hooks; it does not touch other mods' hooks).
- It removes the mod's line of earlier versions from `Scripts\Export.lua`, if present (no longer needed; it does not touch the rest
  of that file, and keeps a copy).
- **It does not touch your `Config\Camera6DOF.lua`**; if you have none, it copies the package one.
- It warns you if the installed Touch Portal plugin is a different version (then it has to be reimported).
- It leaves a log in `%TEMP%\Camera6DOF_Actualizar.log`.

The script's messages are in Spanish: it asks «¿Instalar en todas? (S/n)» (install in all? Yes/no) and similar yes/no questions.

**By hand**, if you prefer:

1. **Copy the `Scripts` folder** of the package (the one inside `Saved Games\DCS`) into your
   `Saved Games\DCS\` (it merges with the one you already have). If you use DCS Open Beta, the folder is `Saved Games\DCS.openbeta`.
   **If this is the first time you install the mod**, also copy `Config\Camera6DOF.lua` to your `Saved Games\DCS\Config\`.
   **If you already have your own `Camera6DOF.lua`, do not overwrite it**: it is your configuration and it is still valid.
2. **If you come from a version before v0.15.0**, check whether the mod's line is in `Saved Games\DCS\Scripts\Export.lua`
   (`…dofile(lfs.writedir() .. 'Scripts/Camera6DOF/export.lua')`): **remove it**: since v0.16.1 that file no longer exists and, if the line is still there,
   `Export.lua` fails when loading it (and the Export scripts after it, such as SRS or Tacview, are not loaded). `Update.cmd` removes it for you.
   A new installation does not need to touch `Export.lua`.
3. **Start DCS.** The configuration is read again at the start of each mission: no need to restart DCS to change it.

Since v0.3.45 the mod **has no default values in its code**: the whole configuration is in `Config\Camera6DOF.lua`.
If that file does not exist, the mod no longer creates it: it warns in the log (and on screen with `debug.overlay`) («falta Config\Camera6DOF.lua», i.e.
Config\Camera6DOF.lua is missing) and the camera does not move, because it has no axes assigned. Just copy the package one or save one
from the configurator. If the file lacks an option, the mod uses a safe value for it (without axes or buttons, though).

The package `Camera6DOF.lua` is a real airshow camera configuration: a **gamepad** (device `Controller`, e.g. an
8BitDo) for movement and buttons, **Saitek Pro pedals** for roll and zoom (one pedal zooms in and the other out) and a
**VKB** button box (its bookmark buttons are no longer assigned in the file: bookmarks are handled from Touch Portal). It works in the free
camera (F11) and in the external views, with the button-less functions (tracking, auto zoom, handheld camera…) meant to be
handled from Touch Portal. For other devices, change `device_patterns`, the axes and the buttons (with the configurator it is
immediate).

## First test

1. To see what the mod is doing, turn on the debug overlay: `debug = { overlay = true }` in `Camera6DOF.lua`
   (or in the «Advanced and debugging» section of the configurator). It is **off** by default; without it, movement works the same
   and **the mod shows no text on screen at all** (since v0.17.5, not even warnings, so nothing appears during a production).
   Warnings go to `Camera6DOF_Hook.log` and the last one to the Touch Portal `msg` state.
2. Load a mission. After 3 s it shows: *«Camera6DOF v0.16.1 listo (entrada OK)»* (ready, input OK). If it says **SIN DATOS** (no data),
   the mod does not see any device: check `device_patterns` and look at `Saved Games\DCS\Logs\Camera6DOF_Hook.log`.
3. Press **F11**: *«camara libre ACTIVA»* (free camera ACTIVE) appears. Move the device **one movement at a time** and check:

| Movement | The camera should… | Axis (package file) |
|---|---|---|
| Forward | move forward | `forward` = gamepad JOY_Y (invert) |
| Right | move right | `right` = gamepad JOY_X |
| Up | go up (at half speed, `scale = 0.5`) | `up` = gamepad JOY_Z (invert) |
| Look up / down | pitch | `tilt` = gamepad JOY_RY (invert) |
| Turn | yaw right / left | `pan` = gamepad JOY_RX |
| Roll | tilt the image | `roll` = JOY_RZ of the Saitek Pro pedals |
| Zoom | zoom in with one pedal and out with the other | `zoom` = JOY_X − JOY_Y of the Saitek Pro pedals |

   If a direction is reversed, turn on **Invert** for that axis; if a movement responds to another axis, change its `src`.
   Then **restart the mission** (no need to restart DCS).
4. Tune `speed`, `smoothing`, `deadzone` and `expo` to your taste.

## The HTML configurator

Open **`Camera6DOF-Configurator.html`** with Chrome or Edge (any Chromium-based browser). It needs no
internet and no installation: it is a single file.

1. Press **«Connect DCS Config folder»** and choose `Saved Games\DCS\Config` (the browser remembers it).
   With that it can open and save `Camera6DOF.lua` directly and manage the **profiles** (files in
   `Config\Camera6DOF profiles`, e.g. one per controller or per type of shot).
2. Adjust the values. The response curve and the generated Lua code update instantly (right panel).
3. Press **Save** (Ctrl/Cmd+S) and restart the mission.

If you assign the same button or axis to several functions, the configurator warns you: a banner at the top lists the repeated
controls and each affected field is marked in amber with «Same control as: …». It is only a warning; it does not prevent saving
(the same control on different devices does not count as a conflict; without their own device, the «Default devices» are used).

Without a connected folder you can use **Open file…** and **Download**. Firefox and Safari do not have the folder API:
only those two options work.

> When saving, the file is rewritten in full with every value explicit: **comments you wrote by hand are lost**.
> Options the configurator does not know are kept.

### Cockpit head limits (v0.20.0)

In the *View.lua / Server.lua* tab, `Server.lua` has a *Cockpit head limits* section: how far DCS lets the head move in each
aircraft's cockpit (TrackIR and the cockpit mode). Aircraft already in `Server.lua` are listed with their `limits_6DOF`; *Add an
aircraft* copies the view block from its `Views.lua` (`Mods\aircraft`, or a community mod's `Views.lua` + `entry.lua`) with the
internal name from `entry.lua` (the F/A-18C is `FA-18C_hornet`). Restart DCS completely. Tested with the F/A-18C.

### «Bookmarks and paths» tab

Edits the camera bookmark files (the same ones DCS and the mod use, in `Config\View\Bookmarks`) and, since v0.18.0, the **camera
paths** (see «Camera paths»):

- **Free camera (F11)**, one file per map: name, **coordinates in metres** (X to the north, altitude above sea level, Z
  to the east), **heading** (degrees from north, 90 = east), **pitch** (negative = looking down) and **FOV**. The field
  *DCS format (km)* is the same position as DCS writes it (`-camera x y z -cameradir dx dy dz`): you can paste a
  position copied from the game there (*Paste* button) or copy it (*Copy*).
- **Onboard** (aircraft view cameras), one file per unit type: the same, relative to the aircraft (forward, up, right).
- **↑ / ↓** change the order. The number of each bookmark is the one used by **«Go to bookmark N»** in Touch Portal.
- **Add bookmark**, **Duplicate** and **Remove** (with *Undo*).
- **New file**: creates the bookmarks of another map (Caucasus, PersianGulf, Syria…, the name DCS uses) or another unit.
- **Import file…**: reads a `CameraBookmarks<Map>.lua` (or a unit's); if that map is already there, it adds its bookmarks at the end.
- **Export** (one) and **Export all**: download the files.
- Changes stay pending (marked in amber) until the file's **Save** or **Save all** (Ctrl/Cmd+S). With the `Config`
  folder connected they are written in place; without a folder (or in Firefox) «Save» downloads the file and you have to copy it to
  `Saved Games\DCS\Config\View\Bookmarks\terrains\` (F11) or `…\CameraObject\`.
- The mod reads the file again on every F11 jump, so what you save applies immediately. DCS reads its own bookmarks when
  loading the mission.

### «DCS View.lua / Server.lua» tab

Lets you adjust camera parameters that DCS reads from `View.lua` (mouse sensitivity, free camera speeds,
camera shake…) and from `Server.lua` (e.g. preventing the camera from going through the terrain). It reads the original file,
changes only the values you touch and saves it where you choose in **«Save to:»**:

- **Saved Games (recommended, default):** a **full copy** in `Saved Games\DCS\Config\View`, which DCS uses instead
  of the original. The game installation is not touched; to go back to the original just delete your copy.
- **DCS installation:** writes directly to `Config\View\View.lua` / `Server.lua` in the installation folder. The
  first time it saves the original as `View.lua.c6d_original` (or `Server.lua.c6d_original`) next to the file, and the
  *Restore installation original* button puts it back. The browser asks for permission to edit that folder when
  saving. Bear in mind that a DCS update or repair replaces the file (the configurator detects it and warns you:
  you have to save again), that servers with integrity check might reject the changed file and that,
  if you also have a copy in Saved Games, DCS uses the copy. If DCS is in *Program Files*, Windows does not allow
  writing there without administrator rights: use Saved Games.

You can go back to the original per parameter or restore everything. Changes apply when DCS restarts.

## Configuration (`Config\Camera6DOF.lua`)

| Option | Default | What it does |
|---|---|---|
| `speed.move` / `speed.turn` | 160 / 50 | m/s and degrees/s with the axis at full |
| `smoothing` | 0.15 | Smoothing in seconds (0 = no smoothing) |
| `deadzone` | 0.01 | Dead zone (0 to 0.95) |
| `expo` | 0.10 | Curve (−1 to 1): 0 linear; positive = finer near the centre (1 = cubic); negative = more sensitive near the centre |
| `axes.<movement>` | see table | `src` (axis), `invert`, `device`, and optional `deadzone`, `expo`, `scale`, `mode`, `minus` |
| `device_patterns` | `{'Controller'}` | Default devices (axes without `device` use these) |
| `cockpit_release` | `true` | Outside the free camera (cockpit, F2, map) leaves the mod's axes and buttons to DCS; see «Other DCS views» |
| `shift` | no button | Shift button for shift + button and shift + axis combinations; see «Shift button» |
| `zoom` | `mode = 'fov'`, 3° to 140° | Zoom (see below) |
| `boost`, `speed_step`, `level`, `sticky`, `views`, `bookmarks`, `instance` | with buttons | Buttons (see below) |
| `chase`, `view_transition` | | Aircraft view and its travel (see «Aircraft view») |
| `track`, `autozoom`, `group_fit`, `shake` | no button | Handled from Touch Portal (or assign them a button) |
| `debug.overlay` | false | On-screen debug overlay |
| `enabled` | true | Disables the mod without uninstalling it |

The «Default» column is the value in the package `Camera6DOF.lua` (and of the configurator's *Defaults* button).
If `Camera6DOF.lua` is missing or has a syntax error, the mod reports it in the log (and on screen with `debug.overlay`, 12 s after the mission starts) with the
reason and works without axes or buttons until it is fixed.

### Options reference

Every option of `Config\Camera6DOF.lua`. «Package» is the value in the file shipped with the package (the one the configurator's
*Defaults* loads); «If missing» is what the mod uses if the option is absent or not valid. A value outside
the limits is clamped to the limit, the same in the mod and in the configurator.

| Option | Type and limits | Package | If missing | What it does |
|---|---|---|---|---|
| `enabled` | `true` / `false` | `true` | `true` | Enables the mod (`false` disables it without uninstalling) |
| `device_patterns` | see text | `{ 'Controller' }` | — | Parts of the names of the devices used by axes without `device` (empty list = any controller) |
| `cockpit_release` | `true` / `false` | `true` | `false` | Outside the free camera (cockpit, F2 and other DCS views, map) the mod releases its axes and buttons for DCS to use (its buttons do nothing there; Touch Portal does) |
| `shift` | button | `JOY_BTN9` | no button | Shift button: while held, buttons and axes with `shift = true` replace the normal ones on the same control |
| `udp_port` | integer from 1024 to 65535 | 47613 | 47613 | Base number of the instance's ports: remote control (Touch Portal) listens on `udp_port` + 100; each DCS instance needs its own (since v0.16.0 the mod no longer opens `udp_port` or `udp_port` + 200) |
| `smoothing` | number from 0 to 5 | 0.15 | 0.15 | Movement smoothing in seconds (0 = no smoothing) |
| `deadzone` | number from 0 to 0.95 | 0.01 | 0.01 | Axis dead zone |
| `expo` | number from -1 to 1 | 0.1 | 0.2 | Axis curve: 0 linear; positive = finer near the centre (1 = cubic); negative = more sensitive |
| `speed.move` | number from 0 to 100000 | 160 | 20 | Translation speed with the axis at full (m/s) |
| `speed.turn` | number from 0 to 3600 | 55 | 40 | Rotation speed with the axis at full (°/s) |
| `axes` | see text | see above | — | Axes per movement (`forward`, `right`, `up`, `tilt`, `roll`, `pan`, `zoom`): `src`, `device`, `invert`, `mode`, `scale` (−100 to 100), `deadzone`, `expo`, `minus` |
| `zoom.mode` | `'fov'` / `'off'` | `'fov'` | `'fov'` | `fov` = the axis changes the real field of view; `off` = no zoom (the old modes `auto`, `keys` and `axis` were removed in v0.6.3 and become `fov`) |
| `zoom.fov_min` | number from 3 to 139 | 3 | 5 | Minimum FOV in degrees (DCS does not go below 3) |
| `zoom.fov_max` | number from 4 to 140 | 140 | 120 | Maximum FOV in degrees (if not greater than `fov_min`, 5 and 120 are used) |
| `zoom.fov_rate` | number from 0.05 to 10 | 1 | 1 | Zoom speed: at full, the FOV is divided by e every 1/`fov_rate` seconds |
| `boost.move.button` | button | `JOY_BTN5` | no button | Translation speed multiplier button |
| `boost.move.factor` | number from 0.05 to 20 | 0.25 | 3 | Multiplier (less than 1 = slow mode) |
| `boost.move.toggle` | `true` / `false` | `true` | `false` | One press turns on and another off (otherwise, only while held) |
| `boost.move.ramp` | number from 0 to 10 | 0.5 | 0.5 | Transition seconds |
| `boost.turn.button` | button | `JOY_BTN6` | no button | Rotation speed multiplier button |
| `boost.turn.factor` | number from 0.05 to 20 | 0.12 | 2 | Multiplier (less than 1 = slow mode) |
| `boost.turn.toggle` | `true` / `false` | `true` | `false` | One press turns on and another off |
| `boost.turn.ramp` | number from 0 to 10 | 0.5 | 0.5 | Transition seconds |
| `speed_step.move.up` | button | `JOY_BTN_POV1_U` | no button | Button that raises the base translation speed |
| `speed_step.move.down` | button | `JOY_BTN_POV1_D` | no button | Button that lowers it |
| `speed_step.move.step` | number from 1.01 to 4 | 1.25 | 1.25 | Each press multiplies or divides by this value |
| `speed_step.move.min` | number from 0.01 to 100000 | 0.5 | 0.5 | Minimum speed (m/s) |
| `speed_step.move.max` | number from 0.01 to 100000 | 500 | 5000 | Maximum speed (m/s) |
| `speed_step.move.repeat_delay` | number from 0.1 to 2 | 0.4 | 0.4 | Seconds holding the button until it repeats |
| `speed_step.move.repeat_rate` | number from 0 to 30 | 8 | 8 | Repeats per second (0 = no repeat) |
| `speed_step.turn.up` | button | `JOY_BTN_POV1_R` | no button | Button that raises the base rotation speed |
| `speed_step.turn.down` | button | `JOY_BTN_POV1_L` | no button | Button that lowers it |
| `speed_step.turn.step` | number from 1.01 to 4 | 1.25 | 1.25 | Each press multiplies or divides by this value |
| `speed_step.turn.min` | number from 0.01 to 100000 | 1 | 1 | Minimum speed (°/s) |
| `speed_step.turn.max` | number from 0.01 to 100000 | 120 | 360 | Maximum speed (°/s) |
| `speed_step.turn.repeat_delay` | number from 0.1 to 2 | 0.4 | 0.4 | Seconds holding the button until it repeats |
| `speed_step.turn.repeat_rate` | number from 0 to 30 | 8 | 8 | Repeats per second (0 = no repeat) |
| `level.button` | button | `JOY_BTN4` | no button | Level with the horizon button |
| `level.toggle` | `true` / `false` | `true` | `true` | One press turns on and another off |
| `level.roll` | `true` / `false` | `true` | `true` | Brings roll to 0 (if `roll` and `pitch` are false, `roll` is used) |
| `level.pitch` | `true` / `false` | `false` | `false` | Also brings pitch to 0 |
| `level.rate` | number from 5 to 720 | 90 | 90 | Maximum rotation when levelling (°/s) |
| `level.smoothing` | number from 0 to 5 | 0.2 | 0.3 | Smoothing seconds at the start and at the end |
| `track.button` | button | `JOY_BTN3` | no button | Target tracking button |
| `track.toggle` | `true` / `false` | `true` | `true` | One press turns on and another off |
| `track.radius` | number from 20 to 5000 | 150 | 100 | Metres between aircraft to count as the same group |
| `track.smoothing` | number from 0 to 3 | 1 | 0.25 | Damping seconds of the turn towards the target (0 = instantly) |
| `track.rate` | number from 5 to 720 | 180 | 180 | Maximum turn rate (°/s) |
| `track.lead` | number from 0 to 2 | 0.15 | 0 | Lead (s): aims where the target will be |
| `track.offset_max` | number from 0 to 90 | 10 | 30 | Maximum manual framing offset in degrees (with `offset_frame = 0`) |
| `track.offset_return` | number from 0 to 10 | 1.5 | 1.5 | Seconds for the manual offset to return when released (0 = it stays) |
| `track.stabilize` | number from 0 to 2 | 0 | 0.2 | Stabilization of the target position (s); 0 = no filter (raise it if in multiplayer the aircraft arrives in jumps) |
| `track.approach` | number from 0 to 15 | 4 | 4 | Look-ahead seconds when choosing a target (approaching ones are preferred) |
| `track.switch_margin` | number from 0 to 90 | 25 | 25 | % closer another group must be to switch |
| `track.hop_hold` | number from 0 to 600 | 10 | 10 | Seconds the group picked with «next aircraft» lasts (0 = until turned off) |
| `track.compensate` | number from 0 to 100 | 100 | 100 | Turn lag compensation (%) |
| `track.offset_frame` | number from 0 to 100 | 80 | 60 | Manual offset limit in % of the image (0 = use `offset_max`) |
| `sticky.button` | button | `JOY_BTN3` | no button | Sticky tracking button (keeps the current target) |
| `sticky.toggle` | `true` / `false` | `true` | `true` | One press turns on and another off |
| `autozoom.button` | button | — | no button | Auto zoom button (with tracking) |
| `autozoom.toggle` | `true` / `false` | `true` | `true` | One press turns on and another off |
| `autozoom.auto` | `true` / `false` | `false` | `false` | Active whenever tracking is on, no button |
| `autozoom.strength` | number from 0 to 100 | 75 | 50 | % of effect: 100 = the target always takes up the same on screen |
| `autozoom.smoothing` | number from 0 to 10 | 1 | 1 | Smoothing seconds |
| `autozoom.fit` | number from 0 to 100 | 75 | 75 | % of the image the group can take up with group framing (0 = no limit) |
| `group_fit.button` | button | — | no button | Group framing button (with tracking) |
| `group_fit.toggle` | `true` / `false` | `true` | `true` | One press turns on and another off |
| `group_fit.auto` | `true` / `false` | `false` | `false` | Active whenever tracking is on, no button |
| `shake.button` | button | — | no button | Handheld camera button |
| `shake.toggle` | `true` / `false` | `true` | `true` | One press turns on and another off |
| `shake.amplitude` | number from 0 to 10 | 0.1 | 0.4 | Degrees of sway |
| `shake.position` | number from 0 to 10 | 0 | 0.1 | Metres of position sway |
| `shake.frequency` | number from 0.02 to 5 | 0.15 | 0.4 | Rhythm (Hz) |
| `shake.ramp` | number from 0 to 10 | 2 | 1 | Fade in and out seconds |
| `shake.onboard_gain` | number from 0 to 10 | 0.6 | 0.5 | Onboard: degrees the mount gives per g of acceleration |
| `shake.onboard_frequency` | number from 0.2 to 15 | 2.5 | 2.5 | Onboard: natural frequency of the mount (Hz) |
| `shake.onboard_damping` | number from 0.02 to 2 | 0.3 | 0.3 | Onboard: mount damping (1 = no bounce) |
| `chase.button` | button | — | no button | Aircraft view button (the free camera follows the aircraft it is looking at or the tracked one) |
| `chase.toggle` | `true` / `false` | `true` | `true` | One press turns on and another off |
| `chase.distance` | number from 5 to 5000 | 60 | 60 | Metres from the aircraft to the camera at the start |
| `chase.elevation` | number from -80 to 80 | 8 | 8 | Degrees above the aircraft at the start if the camera position is not known (negative = below; since v0.13.0 the chase starts in the direction the camera is in) |
| `chase.azimuth` | number from -180 to 180 | 180 | 180 | Degrees around the aircraft at the start if the camera position is not known (180 = behind, 0 = in front, 90 = to the right) |
| `chase.frame` | `'heading'` / `'world'` / `'attitude'` | `'heading'` | `'heading'` | `heading`: turns with the aircraft's heading; `world`: fixed to the map; `attitude`: with the whole aircraft, roll included |
| `chase.lag` | number from 0 to 10 | 0.6 | 0.6 | Seconds of lag with which the camera follows the aircraft's turns (0 = rigid) |
| `chase.orbit_rate` | number from 1 to 360 | 60 | 60 | Degrees per second when orbiting with the yaw and pitch axes |
| `chase.zoom_rate` | number from 0.05 to 10 | 1 | 1 | How fast it gets closer / further with the forward axis (factor per second) |
| `chase.min_distance` | number from 1 to 1000 | 10 | 10 | Minimum distance to the aircraft (m) |
| `chase.max_distance` | number from 10 to 50000 | 3000 | 3000 | Maximum distance to the aircraft (m) |
| `chase.onboard_speed` | number from 0.1 to 200 | 5 | 5 | Onboard (cameras fixed on the aircraft, object view button): metres per second at full axis when moving the camera relative to the aircraft |
| `chase.onboard_turn` | number from 1 to 360 | 45 | 45 | Onboard: degrees per second at full axis when rotating the camera relative to the aircraft |
| `bookmarks.save` | button | — | no button | Save bookmark button |
| `bookmarks.next` | button | — | no button | Next bookmark button |
| `bookmarks.prev` | button | — | no button | Previous bookmark button |
| `bookmarks.delete` | button | — | no button | Delete current bookmark button |
| `bookmarks.duration` | number from 0 to 30 | 10 | 1 | Seconds of the transition between bookmarks (0 = instant) |
| `views.buttons` | `'select'` / `'direct'` | — | `'direct'` | What the view and bookmark buttons do: `select` = pick and take, like Touch Portal (next / previous aircraft and next / previous bookmark only pick; F2 = Orbit, RCtrl+F2 = Onboard and F11 = Free take the camera to the selection); `direct` = as before v0.12.0 (each button moves the camera) |
| `views.f2` | button | — | no button | Aircraft view in chase button (the F2 one) |
| `views.object` | button | — | no button | Onboard aircraft view button (the RCtrl+F2 one) |
| `views.free` | button | — | no button | Free camera button (F11; in F11 it turns the aircraft view off) |
| `views.orbit_free` | button | — | no button | Free orbit button (v0.14.0): the camera moves with the aircraft or the group and the axes move it freely |
| `views.next_aircraft` | button | `JOY_BTN2` | no button | Next aircraft button |
| `views.prev_aircraft` | button | `JOY_BTN1` | no button | Previous aircraft button |
| `views.codes` | see text | — | — | Forced DCS command code to enter F11: `{ free = n }` (if it is not found automatically) |
| `view_transition.duration` | number from 0 to 30 | 10 | 0.8 | Seconds of travel when turning on the aircraft view or changing aircraft (0 = instant jump) |
| `view_transition.duration_long` | number from 0 to 60 | 15 | = `view_transition.duration` | Seconds at `max_distance` (trips longer than 1 km take longer, up to this value) |
| `view_transition.max_distance` | number from 10 to 100000 | 20000 | 3000 | Metres beyond which there is no travel (direct jump) |
| `instance.switch` | button | `JOY_BTN10` | no button | Button that moves the focus to the next DCS instance (with Camera6DOF-SwitchHelper.cmd running) |
| `instance.autostart` | see text | — | — | `true` = DCS launches Camera6DOF-SwitchHelper.cmd at startup |
| `remote.enabled` | `true` / `false` | — | `true` | UDP remote control (Touch Portal); disabled automatically if its port clashes with another mod port |
| `remote.port` | see text | — | — | Remote control port (default `udp_port` + 100) |
| `remote.notify_port` | integer from 1024 to 65535 | — | 47700 | Port the state is sent to (Touch Portal plugin) |
| `remote.state_hz` | number from 0.2 to 20 | — | 2 | State messages per second |
| `debug.overlay` | `true` / `false` | `false` | `false` | On-screen debug overlay |
| `debug.journal` | `true` / `false` | — | `true` | Boot journal in %TEMP%\Camera6DOF_boot_journal.log |
| `debug.max_log_lines` | number from 100 to 100000 | — | 3000 | Maximum lines of each mod log |
| `debug.overlay_period` | number from 0.1 to 10 | — | 0.5 | Seconds between overlay updates |
| `debug.record` | `true` / `false` | `false` | `false` | Recorder: records every mission from the start in `Logs\Camera6DOF_Rec_*.c6r` (also turned on and off with Touch Portal or the `record` remote command) |
| `debug.record_minutes` | number from 1 to 120 | 10 | 10 | Maximum minutes of each recording (then it stops by itself) |
| `debug.record_radius` | number from 1000 to 100000 | 20000 | 20000 | Metres around the camera within which aircraft are recorded (other objects, within 3 km) |
| `debug.record_keep` | integer from 1 to 500 | 10 | 10 | Recordings kept in Logs: when a new one starts the oldest are deleted |

### Device per axis

Each entry in `axes` accepts `device`: part of the device name, case-insensitive
(`'spacemouse'`, `'gamepad'`, `'xbox'`, `'joystick'`…). Without `device`, those in `device_patterns` are used. The mod binds the
union of every device mentioned and **never touches the keyboard or mouse**.

```lua
axes = {
    forward = { src = 'JOY_Y', device = 'spacemouse' },
    zoom    = { src = 'JOY_SLIDER1', device = 'joystick' },
}
```

To find out what each axis of a device is called, look at the raw reading on the debug overlay or in
`Logs\Camera6DOF_Hook.log`. **Triggers:** many gamepads leave the trigger resting at −1; use `mode = 'unsigned'` and
`minus` to subtract a second axis (two triggers = one bidirectional axis):

```lua
zoom = { src = 'JOY_RZ', device = 'gamepad', mode = 'unsigned',
         minus = { src = 'JOY_Z', device = 'gamepad', mode = 'unsigned' } },
```

### Zoom

Zoom is controlled through the **real field of view** (`DCS.setCurrentFOV`): the axis changes the FOV continuously and
proportionally, without going through the DCS keys. It is the default mode. It stays off until you define `axes.zoom`:

```lua
axes = { zoom = { src = 'JOY_SLIDER1', device = 'joystick', invert = false } },
zoom = { mode = 'fov', fov_min = 5, fov_max = 120, fov_rate = 1.0 },
```

- `fov_rate`: speed. At full axis the FOV is divided by *e* (≈2.7) every `1/fov_rate` seconds (the change is
  logarithmic, so it feels similar at any FOV). Raise the value for faster zoom.
- `fov_min` / `fov_max`: limits in degrees (from 3 to 140). When you release the axis, the FOV stays where it is. Near 3° it is a
  strong telephoto: any shake is amplified, so raise the tracking stabilization and damping.
- **DCS does not go below 3° of FOV** in the external views or in the free camera: it is an engine limit. Lowering
  `ExternalViewAngleMin` in `View.lua` below 3 gives no extra zoom (verified with `View.lua` in Saved Games and in the
  installation, with `DCS.setCurrentFOV` and with `LoForceCamera`), so the configurator no longer allows less than 3° either in the mod or
  in `View.lua`. `ExternalViewAngleMin` can *raise* the limit: the mod reads it from `View.lua` at the start of each mission (it notes it in
  `Camera6DOF_Hook.log`: «zoom: View.lua de DCS limita el FOV a …») and, if DCS clamps what was requested, it detects it. In both cases the zoom
  stops right at the real limit (zooming out responds instantly) and the «FOV final» in the log is the one DCS actually applied
  (the requested one in brackets).
- Positive = zoom in; if it is reversed, `invert = true`. The DCS FOV is read at the start of each movement, so it
  respects changes made by DCS or by a bookmark.
- Works in the free camera (F11), also with the aircraft view.
- `mode = 'off'` disables zoom even if an axis is assigned. The old modes that emulated the DCS zoom keys or axis
  (`'auto'`, `'keys'`, `'axis'`) were removed in v0.6.3: a file that still has them uses the field of view.

### Buttons

Every button function is disabled until you set the button. The name is the DCS one: `JOY_BTN1`,
`JOY_BTN2`… (the hat: `JOY_BTN_POV1_U`, `_R`, `_D`, `_L`). `device` is part of the device name. Only the configured
button is bound: the other buttons of that controller keep working in DCS.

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

- **`boost`:** multiplies the translation / rotation speed. `factor` (3 = triple; less than 1 = slow mode),
  `toggle` (one press turns on and another off; otherwise only while held) and `ramp` (transition seconds).
- **`speed_step`:** a pair of `up` / `down` buttons that raise and lower the **base** translation (m/s) or rotation (°/s) speed
  while flying. Each press multiplies or divides by `step`; holding the button repeats after `repeat_delay`
  (0.4 s) at `repeat_rate` times per second (8; 0 = no repeat). It stays between `min` and `max`, combines with `boost`,
  is shown on screen at every press (with `debug.overlay`) and resets at the start of each mission.
- **`level`:** levels with the horizon. By default it brings roll to 0 (`roll`); `pitch = true` also forces
  pitch. `rate` is the maximum °/s and `smoothing` the smoothing seconds at the start and at the end.

### Shift button (combinations)

A button can act as **shift**: while you hold it, the buttons and axes marked with `shift = true` perform their
function instead of the normal one of the same control. That way a controller with few buttons covers twice as many functions.

```lua
shift = { src = 'JOY_BTN8', device = 'Controller' },
level = { button = { src = 'JOY_BTN7' }, toggle = true },                 -- JOY_BTN7 alone: level
track = { button = { src = 'JOY_BTN7', shift = true }, toggle = true },   -- shift + JOY_BTN7: tracking
axes = {
    pan  = { src = 'JOY_RX' },                 -- the right stick turns the camera...
    zoom = { src = 'JOY_RX', shift = true },   -- ...and with shift it zooms (the turn stays still)
},
```

- **Shift + button:** with shift held, a button that has some function with `shift = true` does that one (and not the normal one). A button
  without any shift combination works the same with or without shift.
- **Shift + axis:** an axis with `shift = true` only moves with shift held; meanwhile, the normal axis using the same physical
  control (same `src` and device) stays still. The other axes keep working.
- The shift button does nothing on its own and is «stolen» from DCS like the mod's other buttons. In the configurator: *Buttons* →
  «Shift button», the **+ shift** box next to each button and «Only with the shift button» in the *Axis options*. The conflict
  warning does not trigger for using the same control with and without shift (it does if the shift button is used for another function).
- In the log: «boton JOY_BTN8 (…): shift» and «boton shift + JOY_BTN7 (…): seguimiento de objetivo -> ACTIVADO».

### Other DCS views (cockpit, F2, RCtrl+F2, map)

- **Since v0.10.0 the mod only acts in the free camera (F11).** In the DCS cockpit, F2, object view (RCtrl+F2) or map
  (F10) it does not move the camera or the zoom, does not make transitions when entering or leaving and does not press DCS commands: those views belong to DCS
  and work as always if you enter them with their keys. The mod's aircraft view (chase and onboard, see «Aircraft view»)
  replaces them inside F11. The options for those views (`active_layers`, `external_views`, `external_min_distance`, `level.in_object`,
  `track.in_object`, `bookmarks.native_gap`, `views.aircraft_gap`, `views.aircraft_max`, `view_transition.look_origin` and
  `view_transition.track_origin`) no longer exist: if they are still in your file, the mod ignores them and the configurator removes them when saving.
- **`cockpit_release = true`: outside F11 the controllers belong to DCS.** The mod adds an input layer that «steals» the axes and buttons
  of its controllers. With `cockpit_release = true` (configurator → *Devices*; the package file has it on), half a second
  after leaving F11 (to the cockpit, F2, the map…) the mod removes its layer and DCS receives those axes and buttons as if the mod were not
  there; on returning to F11 it puts it back. Meanwhile, the mod's buttons do nothing (Touch Portal does work: its F2, onboard or
  go-to-bookmark buttons enter F11). In the log: «fuera de F11: capa del mod quitada…» and «capa construida (camara libre)».
  With `false`, the layer stays in every view and the mod's buttons (F2, onboard, next aircraft…) also work outside F11.

## Camera bookmarks

Save camera positions and return to them with a button, with smooth travel. In the free camera (F11) and in the onboard
aircraft view (the aircraft's cameras).

- Buttons (configurator → *Bookmarks*, or `bookmarks.save/next/prev/delete` in `Config\Camera6DOF.lua`): **save**
  the current bookmark, **next**, **previous** and **delete** the current one. Next/previous wrap around at the end.
- **Go to bookmark N** (only with Touch Portal or remote control, command `bm_goto N`): jumps directly to free camera bookmark N,
  without going through the others. The number is the position in the list (the one shown on screen, `2/5`, and in the
  configurator). In F11 it travels to the bookmark with the next/previous travel (`bookmarks.duration`). **From the aircraft view**
  (chase or onboard, v0.9.6) it is always **F11** bookmark N: it turns the aircraft view off and the camera travels to the bookmark from
  where it is. From the DCS views (cockpit, F2…) it enters F11 and jumps directly. If the bookmark does not exist, it warns and does not move the
  camera.
- `bookmarks.duration`: travel seconds (0 = instant jump; 5 in the package file). Moving an axis cancels it.
- **Travel (v0.9.0, new movement model):** the trip to a bookmark and the group jump **leave with the speed the camera
  had** (if you were moving it with the axes, or it was halfway through another trip, there is no stop or jerk) and arrive without speed, right when
  `bookmarks.duration` ends. Requesting another bookmark halfway starts a new trip from where the camera is, with its speed.
- The **FOV** is saved too.
- Files (native DCS ones, in `Saved Games\DCS\Config\View\Bookmarks\`):
  - Free view: one file **per map**, `terrains\CameraBookmarks<map>.lua`, the **same file and native DCS format**
    (`edge_pos = "-camera x y z -cameradir dx dy dz"` with the position in **kilometres**, `name`, `fov`). Roll is not saved: when going to
    a bookmark the camera ends up level. Bookmarks in the mod's own format from earlier versions (`terrains\Camera6DOF_<map>.lua`,
    in metres) are moved automatically to the native file the first time they are used, and the old file is renamed to `.migrado`.
  - Bookmarks are **per map**, not per mission: a bookmark saved in another mission on the same map may be very far away.
  - Onboard aircraft view: one file **per unit type**, `CameraObject\<unit>.lua`, the same files and format as
    the DCS object view (`edge_pos`, `name`, `fov`, in the aircraft's axes): **no roll**. See «Aircraft view».
- Bookmark commands run inside the engine frame, so the saved position and the one you return to match even when
  the aircraft moves fast.
- The configurator has a **Bookmarks** tab to edit them (see «Bookmark editor», above). Files are written
  with a `.c6d_backup` copy the first time.
- **Levelling with the horizon:** with levelling on, the trip to a bookmark keeps the horizon straight the whole way (v0.14.1;
  if the camera started tilted, it straightens smoothly during the first 30 % of the trip). With tracking, the turns to follow the aircraft no longer leave the camera tilted:
  the roll they introduce is removed in the same frame (whatever needs straightening when levelling is turned on is straightened smoothly).
- To read the aircraft it uses `LoGetObjectById` (much cheaper than asking for every object in the world) when it checks that it returns
  the same data; otherwise it falls back to the full list. The log says which one it uses: `LoGetObjectById VALIDO …` or `NO valido …`.
- The on-screen text («Marcador 2/5: …») only shows with `debug.overlay` and in single player; in multiplayer it goes to `Camera6DOF_Engine.log`
  (`marcadores:` lines). If the aircraft orientation does not match, the log shows `AVISO marcadores`.

## Target tracking

`track` (configurator → *Buttons* → «Target tracking», or in `Config\Camera6DOF.lua`):
`track = { button = { src = 'JOY_BTN9', device = 'gamepad' }, toggle = true, radius = 150, smoothing = 1, rate = 180 }` (the package file assigns no button: it is turned on from Touch Portal).

- With the button on, the camera **aims** at an aircraft or helicopter (never at ground units, ships or weapons). If there are aircraft within
  `radius` metres of each other (chained), it aims at the **centre of that group** (average of their positions). It does not change the camera position.
- **Which target it picks:**
  - **In F11** it prefers aircraft **approaching** the camera (those about to enter the display box) over those already
    moving away: it counts the distance each aircraft will be at within `approach` seconds according to its speed (default **4 s**; 0 = current
    distance only). So it switches earlier to the arriving group and does not stay with the leaving one.
  - **At similar distances it keeps the current target**: another group must be at least `switch_margin` % closer
    (default **25 %**) and the current target must have been chosen for at least 2 s.
  - An aircraft joins the group at `radius` m from another and only leaves beyond 1.3 × `radius`; also the change has to last 1 s. That way the
    group does not flicker (1 → 2 → 1 aircraft) when someone flies right on the edge.
- `radius`: maximum distance between aircraft to count as the same group (**150 m** in the package file, configurable from 20 to 5000 m).
- `smoothing`: damping seconds of the turn towards the target (0 = instantly). `rate`: maximum turn in degrees per second.
- **When turning tracking on or changing target (v0.9.2)**, if the camera has to turn more than 3°, the turn to the target
  is a trip with the movement model: it leaves with the rotation the camera had (no abrupt start) and arrives in about 3 times
  `smoothing` (more if `rate` cannot turn that much). Then it continues as usual.
- `stabilize` (**0** in the package file since v0.8.2): stabilization of the target position (seconds).
  0 (no filter) is the most stable; raise it only if in multiplayer the aircraft arrive in jumps (network). Higher = more stable against
  jumps, but reacts a bit later to sharp turns. When changing target it starts from the already known speed of those aircraft.
- `compensate` (0–100 %, default **100**): **lag compensation**. The camera turns by itself with the speed at which the
  target moves as seen from it, and the damping (`smoothing`) only corrects what is missing. So you can raise `smoothing` (e.g. to 1 s) for
  a very smooth movement, without jumps, and also a very smooth turn when changing group, without the camera falling behind the aircraft.
  0 = as in earlier versions (the smoother, the further behind).
- `lead` (**0.15 s** in the package file): **lead**. The camera aims where the target will be (estimated speed × `lead`), i.e. it leaves room
  ahead of the aircraft in the frame. It used to compensate for the lag; with `compensate` it is no longer needed to avoid falling behind: 0 keeps it centred.
  When changing target it comes in gradually (no framing jump).
- While tracking, the **pan / tilt axes do not turn the camera: they offset the framing** from the target and
  return by themselves when released in `offset_return` seconds (1.5 by default; 0 = the offset stays). It resets when tracking is turned off.
  Translation, roll and zoom stay free. The limit is `offset_frame` (**80 %** in the package file): the aircraft can go up to 80 % of the way
  from the centre to the edge of the image, **the same at any zoom** (with a lot of zoom it never leaves the image), and the offset speed
  is also relative to the image. `offset_frame = 0` goes back to the old mode: up to `offset_max` degrees.
- **With «Level with the horizon»:** roll is still levelled; pitch to 0 (`level.pitch`) is **suspended** while
  tracking (otherwise it would fight the aiming) and resumes when it is turned off.
- **With bookmarks in the free camera (F11):** if tracking is on, the smooth trip to the bookmark moves the camera to the saved position
  but **ignores the saved orientation**: the whole way it keeps aiming at the target (with an initial 0.5 s blend if
  tracking had just been turned on). Without tracking, the trip is the usual one (saved position and orientation).
- Only aircraft and helicopters count. The group is recalculated every 0.5 s. Trace: `seguimiento:` lines in `Logs\Camera6DOF_Engine.log`
  (`[elegido]` = group picked with «next aircraft», `[fijo]` = sticky tracking).

### Sticky tracking

`sticky = { button = { src = 'JOY_BTN3', device = 'gamepad' }, toggle = true }` (configurator → *Buttons* → «Sticky tracking»).
While active, tracking **keeps the current aircraft or group** even if another gets closer. If you turn it on and then pick another group with «next/previous aircraft» in F11, it keeps that one.
Without sticky tracking, the group picked with «next/previous aircraft» lasts `track.hop_hold` seconds (**10** by default; 0 = until
tracking is turned off) and then automatic selection returns. Turning sticky tracking off brings back automatic selection.
**Frozen group (v0.13.0):** when it is locked (when turning sticky tracking on, or when pressing Free with it on) the group keeps
the aircraft it has at that moment: if one moves away more than `track.radius` it leaves the group and, if it comes back, it joins again, but
**no new aircraft joins** even if it flies right next to the formation. In the log: «seguimiento fijo: grupo congelado con N avion(es)».
The screen shows «Seguimiento fijo: ACTIVADO / desactivado» and the Touch Portal plugin has its button and its state.

## Auto zoom

`autozoom` (configurator → *Buttons* → «Auto zoom (with tracking)»). With **tracking on**, the field of view
adjusts with the distance to the target: as it moves away, it closes; as it gets closer, it opens.

- `strength` (0–100 %, 75 in the package file): **0 %** = no effect; **100 %** = the target always takes up the same on screen; in between the
  size changes with distance, but less (with 50 %, at twice the distance it looks about 70 % of the size).
- `button` + `toggle` turn it on and off; `auto = true` keeps it on whenever tracking is on, without a button.
- When turning it on, or when you finish zooming by hand or a bookmark transition with FOV, the framing at that
  moment is taken as reference. A new reference is also taken when changing target. `smoothing` = smoothing seconds. It respects `zoom.fov_min/fov_max`.
- `fit` (0–100 %, **75** in the package file): how much of the image the group can take up with **group framing** (see below).

### Group framing

`group_fit` (configurator → *Buttons* → «Group framing (with tracking)»; in Touch Portal, action *Cámara* → «Encuadre de
grupo»). Its own switch, independent of the distance-based auto zoom, to **keep the whole group in shot**. It needs
tracking on.

- The mod measures from the camera what all the aircraft of the tracked group take up (with a margin for the size of each aircraft) and, if
  they do not fit in the central `autozoom.fit` % of the image, opens the zoom just enough. Useful when the formation opens (break), another
  aircraft joins the group, the formation is seen from the side or you offset the framing with pan / tilt.
- It opens fast (at most 0.4 s of smoothing, so nobody leaves the frame) and, when the group comes together again, it closes slowly with
  `autozoom.smoothing`.
- **With auto zoom on**, it returns to the zoom the distance asks for. **With auto zoom off**, the zoom only opens
  when the group does not fit and then returns to the framing you had when you turned it on (or when you finished zooming by hand).
- Aircraft more than about 80° from the centre of the image (or behind the camera, if they pass by the sides) do not count, because they
  cannot be framed. A 16:9 image is assumed.
- `button` + `toggle` turn it on and off; `auto = true` keeps it on whenever tracking is on. In the package file
  it has no button (it is handled from Touch Portal) and starts off.

## Handheld camera

`shake` (configurator → *Buttons* → «Handheld camera»): a toggle button that adds a smooth, organic sway, like a hand-held
camera. It adds to the movement, tracking and levelling, and when turned off the camera returns exactly to where it was.
Since v0.14.1 it also continues during trips (to a bookmark, group jumps): before, it was cut abruptly when leaving and came back
abruptly on arrival.
`amplitude` = degrees of sway (0.1 in the package file), `position` = metres of position sway (0), `frequency` = rhythm in Hz (0.15),
`ramp` = fade in and out seconds (2).

**In the onboard view (v0.11.7) the handheld camera is different:** the camera sits on a mount that gives with the aircraft's acceleration.
It only yaws and pitches (it does not move): with more g in a turn or a stick pull it pitches down and bounces; with
lateral acceleration (sideslip, turbulence) it yaws to the sides. What you notice are the changes: in a sustained turn it stays a bit
dropped and still. `onboard_gain` = degrees per g above or below 1 (0.6 in the package; 0 = no effect), `onboard_frequency` =
mount stiffness in Hz (2.5), `onboard_damping` = damping (0.3; 1 = no bounce). It fades in and out with `ramp`.
With the engine in the hook it did not move at all until v0.14.1 (fixed). If it is barely noticeable, raise `onboard_gain` (1.5–2), lower
`onboard_frequency` (~2, softer mount) and `onboard_damping` (~0.2, bounces more).

## Aircraft view (v0.8.0)

A chase view of the mod's own, **inside the free camera (F11)**: the camera follows an aircraft by reading its position, without
using F2 or RCtrl+F2 (so it does not have their limits: transitions at any distance, direct aircraft change, without going through
the others).

- **Turning it on:** Touch Portal → *Cámara* → *Vista de avión* (or a button in `chase.button`), while in F11. It follows the
  tracked aircraft if tracking is on; otherwise, the aircraft the camera is looking at (up to 20 km). The camera travels smoothly towards it and stays **where
  the line from it to the aircraft crosses the sphere of `chase.distance` metres** (v0.13.0; before, it went behind and above, with
  `chase.elevation` and `chase.azimuth`, which now only apply if the camera position is not known), in the `view_transition` time, and
  always looks at it. The same when changing aircraft and when going from onboard to chase.
- **Controls:** yaw and pitch **orbit** around the aircraft (`chase.orbit_rate`); forward / back **move closer and further**
  (`chase.zoom_rate`, between `chase.min_distance` and `chase.max_distance`). Zoom (FOV) works as usual.
- **Next / previous aircraft** (buttons, Touch Portal) go to the **leader of the next / previous group** in the natural order of the
  names (`#1`, `#2`… `#10`), with smooth travel. Touch Portal → *Vista* → *Líder del grupo (vista de avión)* goes to the leader of the group
  being followed (the unit with the lowest name: `Group-1`).
- **Travel (v0.9.1):** when turning it on and when changing aircraft, the camera leaves with the speed it had (no braking) and approaches the
  aircraft while it flies, in the `view_transition` time (depending on the distance); it turns to look at it in the first quarter of the trip.
- `chase.frame`: `heading` (the camera turns with the aircraft's heading, without banking with it), `world` (fixed to the map) or
  `attitude` (with the whole aircraft, roll included). `chase.lag`: seconds with which it follows the aircraft's turns (0 = rigid).
  The camera always moves with the aircraft of the frame being drawn (so it is rigid with it and does not jitter back and forth).
- **View buttons (v0.9.0):** the mod's «F2 view» and «RCtrl+F2» buttons (and Touch Portal's → *Vista* → F2 / Objeto)
  turn this view on; if you are not in F11, they enter F11 first and the view starts on the aircraft being looked at. The F11 button turns it off
  (the camera stays where it is).
- **Outside F11** (in the cockpit or a DCS view), «next / previous aircraft» switch to F11 with the aircraft view on the
  **leader of the group next / previous** to the aircraft on screen, with smooth travel.
- It turns off with the same button (or the F11 one), with a **group jump** and when **leaving F11** (a bookmark no longer does: see «Aircraft bookmarks»). In the logs: «vista de avion:
  ACTIVADA: <group> (<unit>)…», «grupo siguiente…», «apagada (…)», and in the director «camara: vista de avion».
- **Two modes (v0.9.4):**
  - **Chase** (the mod's or Touch Portal's «F2 view» button): behind the aircraft, orbiting with the axes. The bookmarks are the
    **F11** ones: «next / previous bookmark / go to bookmark N» take you to the F11 bookmark (and turn the aircraft view off), as in F11.
  - **Onboard** (the object view button, RCtrl+F2, of the mod or Touch Portal): **cameras fixed on the aircraft**, like GoPro
    cameras, at the **bookmarks of the aircraft type** (the same files as the DCS object view,
    `Config\View\Bookmarks\CameraObject\<type>.lua`: the ones you saved with RCtrl+F2 work as they are). It always enters **the last
    camera you used on that aircraft**. «Next / previous bookmark» switch camera (with travel; the texts of those buttons in
    Touch Portal are the names of the aircraft's cameras, v0.9.6), «save» saves the current camera
    and «delete» the one you are at. The camera moves in the aircraft's axes, with its roll and pitch, glued to the aircraft
    of the frame being drawn (it does not lag behind even when the aircraft rolls fast). **The axes move it relative to the aircraft**: forward /
    right / up in the camera's own axes (`chase.onboard_speed` m/s at full) and yaw, pitch and roll, with the speed boost and speed adjustment (since v0.21.2)
    (`chase.onboard_turn` degrees/s); save the camera to keep it. If the type has no cameras, it starts behind and above.
    When moving to another aircraft it stays in onboard, at the last camera used on that aircraft. The DCS format does not save the camera roll.
    With **level with the horizon** (v0.11.4) the camera stays at its place on the aircraft but with the horizon straight while the aircraft rolls
    (and with `level.pitch`, also without pitch); it fades in and out smoothly (`level.smoothing`). If you save a camera like that, it is saved as seen.
    **With levelling, yaw and pitch with the axes (v0.13.0) follow the world's up** (yaw, around the vertical;
    pitch, without tilting the horizon) and not the aircraft's; translation stays in the camera's axes on the aircraft.
  - **There is no need to limit the DCS fps.** The v0.11.8 advice (50 fps) and the v0.13 `hook_camera` correction were for
    when the mod ran in the Export environment and had to guess where the aircraft would be in the next frame. Since v0.15.0
    the mod runs only in the hook and the camera moves with the aircraft of the same frame: use whatever fps you like.
  - The F2 button while in onboard goes back to chase, and the RCtrl+F2 one while in chase switches to onboard; the F11 one turns
    the aircraft view off.
  - **Group orbit (v0.11.5, Touch Portal: *Cámara* → *Órbita de grupo*):** the chase orbits around the **centre of the
    formation** of the aircraft you follow instead of around the aircraft. The formation is the same as for tracking and group jump:
    the aircraft within `track.radius` metres of each other, chained (even if each pilot is their own group, as in multiplayer).
    **v0.13.0: turning it on and off is the same movement:** the camera stays on its orbit while the point it looks at moves
    from the aircraft to the centre of the formation (or the other way round) and the distance, to the new one, with a smooth curve in `bookmarks.duration` seconds.
    When turned on, the camera moves away to the distance at which the formation fits (2.5 times its radius + 30 m, at least `chase.distance`),
    which you then change with the forward axis as usual; yaw and pitch orbit the same way, in the heading axes of the aircraft you follow.
    If an aircraft joins or leaves the formation, the centre shifts smoothly. From onboard it switches to chase; without aircraft view, it
    turns it on (from outside F11 it enters first). Turning it off, you orbit the aircraft again, at the previous distance. It stays set for
    the next time you turn on chase. Next / previous / leader keep changing aircraft (and the orbit, formation).
- Since v0.9.0 the mod **no longer uses the DCS F2 or object view (RCtrl+F2)**: this view replaces them. The DCS keys
  keep working as usual if you press them yourself (and since v0.10.0 the mod does not touch those views).
- **`view_transition`** (`duration`, `duration_long`, `max_distance`): the trip when turning the aircraft view on and when changing aircraft.
  Up to 1 km it lasts `duration`; from there it grows gradually up to `duration_long` at `max_distance` metres (in the package file:
  5 s up to 1 km, growing to 10 s at 20 km); further away, it jumps without travel. `duration = 0` = always a jump.

## Free orbit (v0.14.0)

A mix of the orbit and the free camera: the camera **moves with the aircraft** (or, with group orbit on, with the **centre of the
group**), but the axes move it **freely in all six axes**, as in F11: forward / sideways / up in the camera's
direction, yaw, pitch and roll on itself. The movement reference is the aircraft's or the group's coordinates: if you do not touch
anything, the camera stays in the same place relative to it (it does not turn with it or look at it; turn on tracking if you want it to look at it).

- **Taking it:** Touch Portal → *Producción* → *Tomar Órbita libre* (on the picked aircraft), *Vista* → *Órbita libre* (on the aircraft being
  looked at) or the controller's `views.orbit_free` button. From far away it travels like the orbit (to the `chase.distance` m sphere) and, on arrival,
  it is free; from the orbit or the onboard of the same aircraft it stays where it is. Two presses in a row = cut, as in the others.
- Everything from the free camera works: speeds and their boost, levelling, tracking (it can look at that aircraft or another), auto
  zoom, handheld camera.
- **Group orbit** (Touch Portal → *Cámara* → *Órbita de grupo*): changes the reference from the aircraft to the centre of its formation (or the other
  way round) without moving the camera.
- Orbit, Onboard or Free leave it as usual; an F11 bookmark or leaving F11 turn it off.
- Touch Portal (plugin v20, v0.14.1): state and event «órbita libre activa» (free orbit active), and the *view* state reads *Órbita libre*.

## Cockpit mode

The camera of **your aircraft's cockpit (F1)** with the six axes, as in the free orbit: you move around the cockpit and turn your head.
When you reach the edge of what DCS lets the head move, the camera **switches by itself to the onboard view** of the same aircraft
(F11, attached to the aircraft) and keeps moving outside; bring it back in and it **returns to the cockpit**. No jumps, and the camera
keeps its momentum both ways.

- **On / off:** Touch Portal → *Producción* → *Tomar Cabina*, or a controller button in `views.cockpit`. Another press turns it off
  (if you were outside, it stays in the onboard view). Another view or take button, or changing view with the DCS keys, also turns it
  off. Outside F11 the controller buttons do not reach the mod (`cockpit_release`): from the cockpit, use Touch Portal.
- **When turned on** it measures for about 0.3 s how much each head command moves in that aircraft (the camera moves a little: the
  calibration). It moves the head with the same commands TrackIR uses; no need to touch `Server.lua` or `View.lua`.
- **Speeds:** those of the onboard view (`chase.onboard_speed`, `chase.onboard_turn`), with speed boost, speed adjustment and
  smoothing, the same inside and outside.
- **Stops:** DCS keeps the head inside a box (stock A-10C: about 0.1 m up, 0.3 m down, 0.25 m to each side). The first time you reach a
  side the mod notes the stop. Turning the head moves the eyes a little by themselves (and looking back the body leans aside): the mod
  accounts for it.
- **Leaving to the onboard view** (`views.cockpit_exit = true`): as soon as you reach a measured stop and keep pushing, the camera
  switches to F11 in the onboard view, from where it is and with its motion. The first time on each side there is a very short pause
  while the mod measures the stop. With `false`, the camera stays at the stop.
- **Coming back:** when the camera is back **inside the box** (6 cm margin), its turn and zoom fit the cockpit (yaw < 170°, pitch < 85°,
  roll < 80°, zoom 20°-140°) and that turn has already been made inside the cockpit (looking back the body leans 0.2 m or more and the
  mod only knows how much for turns it has seen), it returns to the cockpit with the head there.
- **By hand from Touch Portal (v0.22.0):** *Producción* → *Salir / volver a la cabina* leaves to the onboard view without pushing, or
  returns even if the camera is outside the box (a cut to the nearest point of the box). The *cockpit mode* state (*Apagado* /
  *Dentro* / *Fuera*, with its colour) lets the *Tomar Cabina* button show where the camera is.
- **Enlarging the box:** the aircraft's `limits_6DOF`, in the configurator (*View.lua / Server.lua* tab → `Server.lua` → head limits);
  restart DCS. With the F/A-18C it reached about 0.6 m to the sides.
- **Multiplayer:** only your own aircraft's cockpit.

## Camera paths (v0.18.0)

A **camera path** is a list of **keyframes** (camera positions) the camera flies through on its own along a smooth curve, like a
crane or a drone. Paths are **fixed on the map** and are **separate from the bookmarks**: building one does not touch your bookmarks.

- **Where they are saved:** one file per map, `Config\View\Bookmarks\Camera6DOF_Recorridos_<Map>.lua` (shared by both instances).
  Several paths per map.
- **Each keyframe** stores position, orientation (with roll), zoom and **the seconds to reach it from the previous one** (time per
  leg). For the **first** one it is the trip from wherever the camera is when you press *Reproducir* and, when looping, also the leg
  from the last to the first. New keyframes get `bookmarks.route_time` (5 s in the package file); change them in the configurator.
- **Building one (Touch Portal → *Recorridos de cámara*, plugin v23):** in the free camera (F11), place the camera and press *Añadir
  keyframe*; repeat. *Borrar último keyframe* removes the last one; *Nuevo recorrido* creates an empty path and selects it;
  *Recorrido siguiente / anterior* choose which one to use.
- **Playing:** *Reproducir* takes the camera to the first keyframe and on through the others; without loop it starts and stops
  smoothly at the last one. **Two presses in a row** = **cut** (starts at the first keyframe with no trip). From another view it
  enters F11 and starts at the first keyframe. *Bucle* toggles the loop of the selected path.
- **Play path N** (v0.19.0; *Recorridos: reproducir el recorrido N*): selects and plays it in one press (two presses = cut).
- **Editing keyframes in the game** (v0.19.0): the selected path has a **current keyframe**. *Keyframe siguiente / anterior* and
  *Recorridos: ir al keyframe N* take the camera to it; then *Sustituir keyframe* replaces it with the camera (keeping its seconds),
  *Insertar keyframe después* adds a new one after it and *Borrar keyframe actual* deletes it. F11 only.
- **Leaving whenever you want:** **moving any axis** releases the path and the camera stays free, keeping its speed; *Parar* stops it.
  A bookmark, a group hop, the aircraft view or leaving F11 also end it.
- **Tracking:** with target tracking on, the position follows the path and **the camera looks at the tracked aircraft**.
- **Zoom:** if every keyframe has a zoom, the path drives the zoom too; touching the zoom axis (or auto zoom) gives it back to you.
- **Configurator** (*Bookmarks and paths* tab → *Camera paths*): edit each path (name, loop, order) and each keyframe (leg seconds,
  position, heading, pitch, **roll**, zoom); add, duplicate, remove, reorder, import and export. The mod reloads the file when it changes.
- **Touch Portal states:** selected path and its position (`[1/3]`), keyframes, length, current keyframe (`2/5`), playing and loop.

## Where the mod runs (v0.14.0)

The whole mod (axes, aircraft view, bookmarks, tracking, buttons, recorder) runs in the DCS **hook**
(`Scripts\Hooks\Camera6DOF-hook.lua`), which DCS calls after moving the aircraft and before drawing. The camera is placed with the
aircraft of that same frame: there is nothing to predict and no stutter, even if simulation time advances in uneven steps or
other players' aircraft arrive in jumps over the network.

- Up to v0.13 the mod ran in the DCS Export environment (the line in `Scripts\Export.lua`), which places the camera *before* moving the
  aircraft. In v0.14 you could choose (`engine`). **Since v0.15.0 only the hook remains**: the options `engine`, `hook_camera` and
  `track.predict` no longer exist (if they are still in your file, the mod ignores them and the configurator removes them when saving) and the
  `Export.lua` line is not needed.
- `Logs\Camera6DOF_Hook.log` shows «motor (hook): arrancado» at the start of each mission. The engine log is still called
  `Camera6DOF_Engine.log` (`Camera6DOF_Export.log` up to v0.15.0; you can delete the old one).

## Pick and take (production, v0.12.0)

To direct live with Touch Portal, the buttons are split into two kinds:

- **Pick** (they do not move the camera): previous / next *aircraft* (every aircraft in the mission, in the natural order of their unit
  names: YILDIZ-1, YILDIZ-2… YILDIZ-10), previous / next *onboard view* (the cameras of the picked aircraft's type, the bookmarks
  in its `CameraObject\<type>.lua` file; *sin vistas* (no views) if the type has none) and previous / next *bookmark* (the F11 ones of the map).
  When saving, deleting or going to a bookmark or an onboard camera, the selection becomes that one. At the start, the picked aircraft is the one
  on camera.
- **Take** (they take the camera to the selection; if you are not in F11, they enter it first):
  - **Orbit**: aircraft view in chase on the picked aircraft (smooth travel; from onboard on the same aircraft, it switches to chase).
  - **Onboard**: onboard aircraft view on the picked aircraft and at the picked camera. If the type has no cameras, the default one
    (behind and above), to place and save the first ones.
  - **Free**: turns the aircraft view off and travels to the picked F11 bookmark (without bookmarks, it only enters F11 or turns the aircraft
    view off). With tracking on, the target becomes the picked aircraft (with its group) for `track.hop_hold` seconds,
    or for good with sticky tracking. With levelling, the trip keeps the horizon straight.
  - **Free orbit** (v0.14.0): see «Free orbit».
  - **Cut (v0.13.0):** pressing **twice in a row** (within 1 s) Orbit, Onboard or Free takes the camera there instantly, without
    travel (also if the first press had already started the trip).
- **Sticky tracking**: its target is **the picked aircraft and its group** (the aircraft within `track.radius` m chained, frozen
  when locked: see «Sticky tracking»). When
  turned on the target becomes the picked one; if you then pick another aircraft, the target does not change until you press **Free**
  (v0.12.2). So, if a formation splits
  into 1-2 and 3-4, each instance can follow one part.
- **On camera** (Touch Portal state, the one on each instance's big buttons): with the aircraft view, the followed aircraft (with
  group orbit, the numbers of the aircraft in its formation: `1-2-3-4`); in F11 with tracking, the tracked group (`1-2`
  or the name if it is just one); in F11 without tracking, the aircraft the camera is looking at. Empty outside F11.

With `views.buttons = 'select'` (the package value) **the controller buttons do the same**: F2 = Orbit, RCtrl+F2 = Onboard,
F11 = Free, next / previous aircraft and next / previous bookmark = pick (save and delete bookmark, as usual). With
`'direct'` they do what they did before v0.12.0, described in the next section. The Touch Portal commands under *Vista* and
*Marcadores* follow the same option; those under *Producción* are always pick and take.

## Views and aircraft change

Buttons (configurator → *Buttons* → «Views and aircraft change», or `views` in `Config\Camera6DOF.lua`; also in Touch Portal).
What follows is what they do with `views.buttons = 'direct'`; with `'select'`, see the previous section:

- `views.f2`: **aircraft view in chase**; `views.object`: **onboard aircraft view** (see «Aircraft view»); `views.orbit_free`:
  **free orbit** (v0.14.0; with `'select'`, on the picked aircraft). If you are not in F11, they enter it first. `views.free`: enters the **free camera** (F11); if you are already in it with the aircraft view, turns it off.
- **The mod's F11 = «F11 Jump to free camera»** (`iCommandViewFreeJump`): enters the free camera from the current view, like the
  F11 key («F11 Airport free camera», the F11 in the default DCS profile, takes the camera to an airport). It is the only DCS command
  the mod presses; it is logged in `Logs\Camera6DOF_Commands.log` and `views.codes = { free = n }` changes it.
- `views.next_aircraft` / `views.prev_aircraft`:
  - **In the free camera (F11)** they **jump to the next or previous group of aircraft/helicopters** (groups of aircraft within
    `track.radius` m of each other) **according to their position on screen**: *next* goes to the nearest group **to the right** of the current one and
    *previous* to the nearest **to the left** (horizontal angle as seen from the camera). If none is left on that side, it wraps
    around: from the rightmost it goes to the leftmost, and vice versa. The «Grupo i/n» message numbers them from left to right.
    The camera **does not change position**: it only turns towards the new group for `bookmarks.duration` seconds (following it while
    turning), with the horizon always level. That group becomes the **tracking target** for `track.hop_hold` seconds (10
    by default) or, with **sticky tracking** on, until you turn it off. It never goes to ground units.
  - **With the aircraft view**, the leader of the next / previous group (natural name order: `#1`, `#2`… `#10`).
  - **Outside F11**, they switch to F11 with the aircraft view on the leader of the group next / previous to the aircraft on screen.
- In multiplayer only the groups DCS sends to the client are seen.

## Known limitations

- **Shared input:** the mod adds its own input layer that takes the axes of the configured devices.
  If you used those axes (or the assigned buttons) for something else in the aircraft, they may stop responding while the mod is installed.
- **Cockpit (F1):** outside the cockpit mode the mod does not move it (DCS repositions the camera every frame); with the cockpit mode (v0.17.0) it does: see «Cockpit mode». In multiplayer DCS only lets you see the cockpit of your own aircraft.
- **Pause:** since v0.16.2 the camera also works with the game paused: the axes move it, the aircraft view (orbit,
  onboard, free orbit) stays with the stopped aircraft and tracking keeps looking at it without «guessing» that it moves.
- **Multiplayer:** see the next section (under testing: it depends on what the server allows).

## Multiplayer

The mod works the same in single player and in multiplayer. Its two parts run in the DCS hook: the one that reads the controllers
and the engine (which moves the camera). **Since v0.16.0 they talk directly, in memory**: there is no internal UDP channel any more
(the engine used to listen on `udp_port` and the hook on `udp_port` + 200), no «el motor no responde» warning and no `send_hz`,
`watchdog` and `apply_mode` options (if they are still in your file, the mod ignores them and the configurator removes them when saving).

- The only UDP port the mod opens is the **remote control** one (Touch Portal): `udp_port` + 100 (47713 by default), on
  `127.0.0.1` only. The state for the plugin goes out to 47700.
- How to check it in `Logs\`: `Camera6DOF_Hook.log` says «motor (hook): arrancado» at the start of the mission and
  `Camera6DOF_Engine.log`, «engine.lua v… cargado en el hook». If the engine does not start, the hook warns in its log (and on screen with `debug.overlay`)
  («el motor del mod no ha arrancado»).
- If the camera still does not move on a server, the server would be blocking `LoSetCameraPosition`; send the logs.

### Several DCS instances at once

Each instance uses its own Saved Games folder (`DCS`, `DCS.openbeta`, `DCS.instance2`…) and therefore its own
`Config\Camera6DOF.lua`. **Set a different `udp_port` in each one** (default `47613`; range 1024–65535), for example
`udp_port = 47613` in one and `udp_port = 47614` in another (the configurator has it in *Advanced and debugging*). `udp_port` is the
base number: each instance's remote control listens on `udp_port` + 100 (47713 and 47714), which is how Touch Portal and the
window watcher tell one instance from the other. If two instances have the same number, the second cannot open its
remote control port and logs it in `Camera6DOF_Hook.log` (the rest of the mod works the same in both).

**Switching from one instance to another with a button.** Only the DCS window with focus receives the controller (DCS ignores
devices when it does not have focus), so the mod only acts in that instance. To switch without touching the mouse:
1. In **each** instance's `Config\Camera6DOF.lua`, assign the same button:
   `instance = { switch = { src = 'JOY_BTN3', device = 'gamepad' } }` (the configurator has it in *Buttons → Several DCS instances*).
2. Run `Scripts\Camera6DOF\Camera6DOF-SwitchHelper.cmd` **once** (double click) and leave its window open or minimised.
   It is a PowerShell watcher shared by every instance; to start it with Windows, copy a shortcut to it
   into the Startup folder (Win+R, `shell:startup`). If there is an error, you will see it in that window.

The mod's button only writes a signal into a file in the Windows temp folder and the watcher brings the
next DCS window to the front (in process order, wrapping around) and leaves it **active, with keyboard focus**: keyboard and
mouse go to the chosen instance, it is not just drawn on top. If the mouse pointer is outside that window (another screen), it
moves it to its centre. If DCS runs as administrator, the watcher must also run as administrator (otherwise Windows does not
let it activate the window; it logs it). That way DCS launches no program and does not freeze. If you press the
button without the watcher running, the mod warns in the log (and on screen with `debug.overlay`). With `instance = { autostart = true, ... }` DCS
can launch it (not recommended: DCS launches it with `os.execute`, which freezes DCS for about 6 s and on some installations does not
work because another mod replaces it; on an installation with two instances it is enough for one to manage it). With a single
instance it does nothing; with a window in exclusive full screen it may fail (use «borderless window»).
**If it does not switch window**, look at `Logs\Camera6DOF_Switch.log` (what the mod did) and `%TEMP%\Camera6DOF_SwitchHelper.log`
(what the watcher did: DCS windows found, whether Windows granted the focus) and send them.

**When switching instance the axes go back to 0.** DCS stops sending axis changes to the window that loses focus, so
if the stick was deflected when you pressed the button, the last value stayed stuck and that instance's camera kept turning
by itself. Since v0.6.5, when you press the instance switch button (and, with the watcher running, every time the active window
changes) the mod sets that instance's axes to 0 until you move them again and releases held buttons. In the
log: «foco: …: ejes a 0 hasta que se vuelvan a mover».

## Remote control (Touch Portal and other programs)

Since v0.3.27 the mod accepts commands from other programs **on the same PC**: it is the channel the Touch Portal plugin uses.
It is enabled by default and needs no configuration:

- Each instance listens for commands on `127.0.0.1:` **`udp_port` + 100** (47713 with the default `udp_port`; 47714 if the
  instance has `udp_port = 47614`). It only accepts connections from the PC itself.
- It publishes its state (mission, view, tracking, levelling, boost, auto zoom, group framing, handheld camera and base speeds) on
  `127.0.0.1:47700`, twice per second and as soon as something changes. Every instance publishes on that same port and they are
  told apart by their command port.
- Commands do the same as the buttons, **also for functions that have no button assigned**. Switch functions
  (tracking, sticky tracking, levelling, boost, auto zoom, group framing, handheld camera) also accept on, off or toggle.
- Commands that arrive with DCS in the menu are discarded when the mission starts, and a «hold» command releases itself if
  the program sending it stops repeating it (for example, if it closes with the button pressed).
- View changes (F2, RCtrl+F2, F11, next / previous aircraft, go to bookmark N) arriving less than 0.35 s after another
  are ignored (v0.6.7): several in a row stepped on each other halfway through the view change. In the log: «orden … ignorada (llego … s despues de
  otro cambio de vista)». In F11, the F11 button and «go to bookmark N» do not count as a view change (v0.9.6): a Touch Portal
  button sending both in a row does both things.

Options (`Config\Camera6DOF.lua`; normally not needed):

```lua
remote = { enabled = true, port = 47713, notify_port = 47700, state_hz = 2 },
```

`enabled = false` disables it; `port` forces the command port (without it, `udp_port` + 100); `notify_port`, the port
where the state is published; `state_hz`, how many times per second it is published even if nothing changes.

**Testing it without Touch Portal.** With DCS in a mission, run `Scripts\Camera6DOF\Camera6DOF-RemoteTest.cmd`. It shows the
state of each instance and sends commands with the keyboard (`t` tracking, `l` levelling, `1`/`2`/`3` views, `k` save
bookmark, `Tab` switch instance…; the full list is shown in the window). Close Touch Portal first, because both
listen for the state on port 47700. In `Logs\Camera6DOF_Hook.log` each command appears as `boton remoto: …`, and the line
`control remoto: escuchando ordenes en 127.0.0.1:…` confirms the port.

Format, in case you want to use it from another program (ASCII text, one message per UDP datagram):

```
command: C6R1 <ms> <function> <op>
        ms       = send time in milliseconds since 1970 (UTC); older than 5 s are discarded
        function = boost_move boost_turn level track sticky autozoom group_fit shake move_up move_down turn_up turn_down
                   bm_save bm_next bm_prev bm_delete bm_goto view_f2 view_object view_free aircraft_next aircraft_prev
                   instance_switch speed_reset record chase chase_leader chase_orbit ping
                   sel_ac_next sel_ac_prev sel_view_next sel_view_prev sel_bm_next sel_bm_prev (pick; v0.12.0)
                   take_orbit take_onboard take_free (take; v0.12.0)
                   take_orbit_free view_orbit_free (free orbit: of the picked aircraft / of the one being looked at; v0.14.0)
                   (record = recorder and chase = aircraft view: tap / toggle, on, off; chase_leader = to the group leader)
        op       = tap | toggle | on | off | down | up   (down repeats every 0.5 s while held)
                   bm_goto carries the bookmark number instead of op: C6R1 <ms> bm_goto 3
state:  C6S1 <command port> inst=<folder> mission=0|1 view=free|object|external|orbit_free|other|none track=0|1 sticky=0|1 level=0|1
        boost_move=0|1 boost_turn=0|1 autozoom=0|1 group_fit=0|1 shake=0|1 speed_move=<m/s> speed_turn=<degrees/s> ver=<version>
        rec=0|1 (recorder) chase=0|1 chase_grp=<aircraft view group> bm=<i>/<n> bm_name=<text> grp=<i>/<n> grp_name=<text> msg=<last on-screen message>
        tgt=<tracked group> tgt_type=<type> tgt_n=<aircraft> tgt_dist=<m> tgt_alt=<m above sea level> tgt_agl=<m above ground>
        tgt_spd=<m/s>   (without tracking: tgt empty and -1)
        vmode=free|ext|none veh=<group in view> veh_unit=<unit> veh_type=<type> veh_n=<aircraft in the group>
        nxt=<next group> nxt_n=<aircraft> prv=<previous group> prv_n=<aircraft>
        bmv_n=<bookmarks> bmv_cur=<current> bmv_ni=<next> bmv_next=<name> bmv_pi=<previous> bmv_prev=<name>
        cam=<on camera: aircraft, or group numbers 1-2-3-4> sel_ac=<picked aircraft> sel_ac_i= sel_ac_n= sel_vw=<picked onboard
        view, «sin vistas»> sel_vw_i= sel_vw_n= sel_bm=<picked F11 bookmark> sel_bm_i= sel_bm_n=   (v0.12.0)
        sel_<ac|vw|bm>_pi=<previous> sel_<..>_prev=<name> sel_<..>_ni=<next> sel_<..>_next=<name>   (v0.12.1)
        (texts URL-encoded: %20 = space, UTF-8; i = 0 = none)
```

## Touch Portal plugin

`TouchPortal\Camera6DOF.tpp` controls the mod from Touch Portal (phone or tablet) without taking the focus away from DCS, and can send
each command to instance 1, instance 2 or both. It is Windows PowerShell: nothing else needs installing. The plugin's
texts are in Spanish; the names below are given in Spanish with their meaning.

**Installation.** In Touch Portal (PC): *Settings (cog) → Plug-ins → Import plug-in* and choose `Camera6DOF.tpp`.
Accept the trust warning and restart Touch Portal if it asks. In *Settings → Plug-ins → Camera6DOF* are the ports:
instance 1 commands (47713), instance 2 commands (47714) and state (47700). With the default configuration there is no need to
change them (they are each instance's `udp_port` + 100). The setting *Destino = ventana de DCS activa* (target = active DCS window; *Sí* by default) makes
the instance you click on with the mouse become the target of the buttons (see «Target = active window», below). Close `Camera6DOF-RemoteTest.cmd` before using the plugin.

**Actions** (category *Camera6DOF (DCS)*). All of them, except the last two, have the *instancia* field: *Destino actual* (current target),
*Instancia 1*, *Instancia 2* or *Ambas* (both).

| Action | Options | Hold (*On Hold* tab) |
|---|---|---|
| *Cámara* (camera) | *Seguimiento* (tracking), *Seguimiento fijo* (sticky tracking), *Nivelado* (levelling), *Zoom automático*, *Encuadre de grupo* (group framing), *Cámara en mano* (handheld camera), *Boost de traslación*, *Boost de giro*, *Grabador* (recorder), *Vista de avión* (aircraft view), *Órbita de grupo* (group orbit) × *Alternar / Encender / Apagar* (toggle / on / off) | active only while pressed (useful for boost) |
| *Velocidad base* (base speed) | Translation + / −, Rotation + / −, Reset | repeats while pressed |
| *Producción* (production, v0.12.0) | Next / previous aircraft, next / previous onboard view, next / previous bookmark (they pick), *Tomar Órbita*, *Tomar Onboard*, *Tomar Libre*, *Tomar Órbita libre* (take orbit / onboard / free / free orbit; v0.14.0; see «Pick and take») | — |
| *Vista* (view) | F2 (aircraft view: chase), *Objeto* (RCtrl+F2: onboard aircraft view), *Cámara libre* (F11), *Órbita libre* (v0.14.0), next aircraft, previous aircraft, *Líder del grupo* (group leader, aircraft view) | — |
| *Marcadores* (bookmarks) | Save, Next, Previous, Delete | — |
| *Ir a marcador N* (go to bookmark N, free camera F11) | bookmark number (1, 2, 3…). Enters F11 if needed | — |
| *Instancia de destino* (target instance) | Instance 1, Instance 2, Toggle | — |
| Move the focus to a DCS instance | Instance 1 / Instance 2: brings that window to the front (if it is not already) and makes it the target. Needs `Camera6DOF-SwitchHelper.cmd` running | — |
| Move the focus to the other DCS window | also change the target: Yes / No (needs `Camera6DOF-SwitchHelper.cmd` running) | — |

**States** (in three groups: *Destino actual*, *Instancia 1* and *Instancia 2*):
- state (*En misión* / in mission, *Sin misión* / no mission, *Sin respuesta* / no response, *Desconectado* / disconnected), Saved Games folder and view;
- tracking, sticky tracking, levelling, translation and rotation boost, auto zoom, group framing and handheld camera (*On*/*Off*);
- current base speeds;
- **current bookmark**: name and position (`2/5`); **aircraft group** you jumped to in F11: name and position;
  **last message** the mod showed on screen. Empty if there is none; the bookmark is emptied when the view changes;
- **tracking target** (empty with tracking off): *tracked group*, *aircraft type*, *aircraft in the group*,
  *distance* (`850 m` / `1.38 km`), *altitude* above sea level and *height* above ground (`152 m · 499 ft`) and *speed*
  (`741 km/h · 400 kt`). Updated twice per second;
- **aircraft in view and next / previous** (independent of tracking; empty in the cockpit): *group in view*, *unit
  in view*, *type*, *aircraft in the group*, and *next group* / *previous group* with their aircraft, i.e. where
  «next aircraft» / «previous aircraft» would go. In **F11** they are the groups of aircraft close to each other, in the same order as the group
  jump (next = to the right on screen); outside F11, empty. Updated twice per second.
  Also the **next / previous bookmark** (position `2/5` and name) that «next / previous bookmark» would go to: the F11 ones or,
  with the onboard aircraft view, the aircraft's cameras.
  **The names are always those of the mission editor** (group and unit name); the aircraft type only appears in
  the *type* fields;
- **on camera and selection** (v0.12.0): *aircraft on camera* (or the group numbers, `1-2-3-4`), *picked aircraft*, *picked onboard
  view* (*sin vistas* if the type has none) and *picked bookmark*, each with its position (`[2/7]`, empty if there is none), and
  the **previous and next** of each list (what the arrows would pick, v0.12.1);
- **refresh text** (events *«cuando cambian los datos de la aeronave en vista…»* and *«…del objetivo del seguimiento»* — when the
  in-view aircraft / tracking target data change — with *Instancia n: A* and *: B*): they fire every time that data changes. Put both events (A and B) on the button and, under
  each one, *Change button visuals* → *text* with the values; that way the text updates by itself;
- **colours** (subgroup *… - colores*): one for each switch and another for the state. They hold the *active* or
  *inactive* colour (and, for the state, also *no response* or *disconnected*), chosen in the plugin settings
  (`#RRGGBB`; by default green `#2E9E44`, grey `#3A3A3A`, amber `#C98A00` and red `#A62E2E`).

Also, the *target instance* state and the *active DCS window* state (*Instancia 1*, *Instancia 2*, *Otra ventana* / other window).

**Events.** There is one event per datum (*estado* / state, *vista* / view, *vista F11 activa* / F11 view active, *vista de objeto activa* / object view active, *vista externa
activa* / external view active, *órbita libre activa* / free orbit active (v0.14.1), *seguimiento*, *seguimiento fijo*, *nivelado*, *boost de traslación*, *boost de giro*, *zoom automático*, *encuadre de grupo*, *cámara en mano*, *órbita de grupo*) and the
instance is chosen in the same dropdown as the value: *«Camera6DOF: cuando seguimiento pasa a Instancia 1: On»* (when tracking becomes Instance 1: On). For
a button that turns green or grey: in *On Event*, that event with *Instancia n: On* and below it *Change button visuals* →
green background colour; and another one the same with *Instancia n: Off* and grey. For the view buttons use *vista F11 activa* (and the
others): they switch off by themselves when changing to any other view. Since v0.10.0 *vista externa activa* is the aircraft view in
chase (the F2 button) and *vista de objeto activa* the onboard aircraft view (the RCtrl+F2 button); *órbita libre activa* (v0.14.1),
the free orbit (the *vista* state then reads *Órbita libre*); *vista F11 activa*, the free camera without aircraft view. When changing page, the plugin repeats the values so that
the buttons of the new page are painted straight away.

**Button that changes colour with a single event** (alternative): event *«When plug-in state changes»* → the colour
state (e.g. *Camera6DOF (Instancia 1): color de seguimiento*) → *does not change to* → `x`; below, *«Change visuals by
plug-in state»* → *Background colour* → the same state.

**Text that changes by itself** (e.g. the bookmark name): the same, with the event on *nombre del marcador actual* (current bookmark name) and the
action *«Change button text»* inserting the value of that state (the *+* button of the text field).

Instances only publish their state during a mission: in the DCS menu the plugin shows *Sin misión* (or
*Desconectado* if it has not received anything yet). If a button does nothing, look at `%TEMP%\Camera6DOF_TouchPortal.log` (what
the plugin did) and the instance's `Logs\Camera6DOF_Hook.log` (each command appears as `boton remoto: …`).

### «Camera6DOF Airshow» page

`TouchPortal\Camera6DOF-Airshow.tpz2` is a page of 13 columns × 6 rows (landscape) for plugin v18. It is imported into
Touch Portal with *Import page* (pages menu). Columns 1–6: instance 2 (*IZQUIERDA*, left); column 7: handheld camera and boost
for both; columns 8–13: instance 1 (*CENTRO*, centre).

| Row | Each instance |
|---|---|
| 1 | instance button: moves the focus to that DCS window and makes it the target; shows what is **on camera** |
| 2 | tracking (with the tracked group and its aircraft) · sticky tracking · group framing |
| 3 | levelling · group orbit · auto zoom |
| 4 | ◀ aircraft · **ÓRBITA** (orbit) · aircraft ▶ |
| 5 | ◀ onboard view · **ONBOARD** · onboard view ▶ |
| 6 | ◀ bookmark · **LIBRE** (free) · bookmark ▶ |

The arrows **pick** and show which one they would go to, with its position (◀ `YILDIZ-2` / `[2/7]` and `YILDIZ-4` ▶ / `[4/7]`); the centre
buttons **take** (see «Pick and take»), show the selection (`ORBITA` / `YILDIZ-3` / `[3/7]`) and turn green when that is the
instance's view. The switches turn green when active.

**When updating from an earlier version** import `Camera6DOF.tpp` again (it brings the *Producción* action and the
selection states) and then the page. Buttons you already had keep the option list of the version they were
created with: to see a new option in an action, drag the action again from the list.

**Moving the focus to an instance.** The watcher (`Camera6DOF-SwitchHelper.cmd`) looks for the DCS window that has that
instance's command port open (47713 / 47714, the one the plugin uses). If that port is not open yet (DCS in the menu
before the first mission), it looks for it by the `-w <folder>` in its command line (without `-w` it is `DCS`). It brings it to the front and leaves it
**active with keyboard focus** (also if Windows says it already had it: with two DCS on the same screen, having focus and
being drawn on top do not always coincide), and moves the mouse pointer inside if it was outside. The plugin learns each instance's folder the first time it enters a mission;
until then it uses the one in its settings. If it does not work, look at `%TEMP%\Camera6DOF_SwitchHelper.log`.

**Target = active window.** The watcher (`Camera6DOF-SwitchHelper.cmd`, it has to be running) also watches which window
is in the foreground and, when it changes, writes into `%TEMP%\Camera6DOF_focus.txt` whether it is a DCS instance and which one (by the command
port it has open or, if it does not have it yet, by its `-w <folder>`). The plugin reads it five times per second: if you click
with the mouse on the other DCS instance (or switch window with Alt+Tab), that one becomes the **current target** and the states and
buttons of *Destino actual* already show that instance. When moving to a window that is not DCS (Touch Portal, the browser…) the target
does not change. With the *Destino = ventana de DCS activa* setting on *No*, the target only changes with the plugin's actions, as before.
Each window change is logged in `%TEMP%\Camera6DOF_SwitchHelper.log` («ventana activa: …») and in the plugin's log.

## If something does not work

The logs are in `Saved Games\DCS\Logs\`: **`Camera6DOF_Hook.log`**, **`Camera6DOF_Engine.log`** and
**`Camera6DOF_Commands.log`** (in Spanish). They show which devices and layers it detected, which buttons exist, whether DCS repositions the
camera on its own (`AVISO: DCS movio la camara por su cuenta…`) and which zoom commands were resolved.
Setting `debug.overlay = true` also shows the raw reading of each axis on screen.

If DCS cannot open a log because another process is using it (`dcs.log` shows «being used by another process»), the mod
keeps the lines and tries again once per second: if the lock is short (the usual case, e.g. the antivirus scanning the
file when the mission loads), it writes them in place with the note «estuvo bloqueado por otro programa unos N s» (was locked by another program for about N s). If it lasts more than
15 s, it switches to `Camera6DOF_Hook.alt1.log`, `.alt2.log`… (and the same for the other logs) and warns in the first line. A locked
log never stops the mod.

### Recorder (v0.7.0)

For bugs that are hard to explain with the logs. The recorder saves, frame by frame, what the mod reads from DCS (the camera,
the nearby aircraft) and what it does (the camera it sets, the hook's commands, the view and who has the camera), and with that the scene can be
replayed through the mod's code outside DCS to see exactly where it fails.

- **Turning it on:** Touch Portal → action *Cámara* → *Grabador* (*Alternar*, *Encender* or *Apagar*), or `debug.record = true` so that it
  records every mission from the start (best: the recording has the whole state from the beginning). The screen shows
  «Camera6DOF: grabando…» (recording) and the logs «grabador: GRABANDO en Logs\Camera6DOF_Rec_<date>_<time>.c6r».
- **File:** `Logs\Camera6DOF_Rec_<date>_<time>.c6r`, 5 to 20 MB per minute depending on how many aircraft are near. It stops by itself after
  `debug.record_minutes` minutes (10 in the package) and when the mission ends. It records aircraft within `debug.record_radius` m
  of the camera (20 km) and other objects within 3 km. Since v0.11.9 the oldest ones are deleted automatically: when a
  recording starts at most `debug.record_keep` remain (10 in the package, counting the new one).
- **What to do with it:** when something fails, stop the recording (or end the mission) and send the `.c6r` with the logs, saying roughly
  when it happened.
- It does not record the zoom (FOV) or the physical buttons as such: only what reaches the engine.

**Boot journal** (for failures when launching several instances in a row): every instance writes to the same file,
`%TEMP%\Camera6DOF_boot_journal.log`. One line per event (hook and engine loading, mission start and end, failures opening a log with
the reason and the size and age of the file), with time, instance and process clock. If something fails at startup, send that file along with
the logs of both instances. It is disabled with `debug = { journal = false }`.

## Uninstalling

Delete `Scripts\Hooks\Camera6DOF-hook.lua`, the `Scripts\Camera6DOF\` folder, `Config\Camera6DOF.lua` (and, if you want,
`Config\Camera6DOF profiles`), and, if you added it with a version before v0.15.0, remove the mod's line from `Export.lua`. To stop using your
`View.lua` / `Server.lua` settings, delete the copies in `Config\View` (the configurator has a button for that).

## Licence and authorship

Camera6DOF was created by **Deliverator**.

You may **redistribute and modify it crediting the author** (Deliverator). **Commercial use is not allowed without
contacting the author first.** (Equivalent in spirit to a Creative Commons Attribution-NonCommercial 4.0 licence,
CC BY-NC 4.0.) The software is provided «as is», without any warranty.

Camera6DOF is not affiliated with Eagle Dynamics. *DCS World* is a trademark of Eagle Dynamics SA.
