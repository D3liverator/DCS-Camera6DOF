# v0.5.1: boton shift (combinaciones shift + boton y shift + eje) y cockpit_release (en F1 la capa del mod se quita)
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile
from lupa.lua51 import LuaRuntime
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
DIR = tempfile.mkdtemp(prefix='dcs_shift_') + '/'
for sub in ('Scripts/Hooks', 'Scripts/Camera6DOF', 'Logs', 'Config'): os.makedirs(DIR + sub, exist_ok=True)
for rel in ('Scripts/Hooks/Camera6DOF-hook.lua', 'Scripts/Camera6DOF/shared.lua', 'Scripts/Camera6DOF/export.lua', 'Scripts/Camera6DOF/link.lua','Scripts/Camera6DOF/vec.lua','Scripts/Camera6DOF/views.lua','Scripts/Camera6DOF/freecam.lua','Scripts/Camera6DOF/director.lua','Scripts/Camera6DOF/recorder.lua','Scripts/Camera6DOF/chase.lua', 'Scripts/Camera6DOF/control.lua', 'Scripts/Camera6DOF/motion.lua','Scripts/Camera6DOF/hook_input.lua','Scripts/Camera6DOF/hook_instance.lua','Scripts/Camera6DOF/hook_zoom.lua','Scripts/Camera6DOF/hook_viewcmd.lua','Scripts/Camera6DOF/hook_remote.lua', 'Scripts/Camera6DOF/hook_camera.lua', 'Scripts/Camera6DOF/hook_probe.lua', 'Scripts/Camera6DOF/hook_engine.lua','Scripts/Camera6DOF/bm_files.lua','Scripts/Camera6DOF/bm_world.lua','Scripts/Camera6DOF/bm_track.lua','Scripts/Camera6DOF/bm_groups.lua',
            'Scripts/Camera6DOF/bookmarks.lua', 'Scripts/Camera6DOF/switch_instance.ps1'):
    shutil.copy(SRC + rel, DIR + rel)
lua = LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR = DIR
lua.globals().PYMK = lambda p: (os.makedirs(p, exist_ok=True), True)[1]
T = os.path.dirname(os.path.abspath(__file__))
lua.execute(open(T + '/harness_net.lua').read()); lua.execute(open(T + '/harness_bm.lua').read())
lua.execute(r"""
local function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
local function ang(a,b) return math.deg(math.acos(math.max(-1,math.min(1,dot(a,b))))) end
cfgfile("return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, speed={move=50,turn=60}, "..
  "zoom={mode='fov', fov_min=5, fov_max=120, fov_rate=1}, shift={src='JOY_BTN8'}, "..
  "axes={ forward={src='JOY_Y'}, pan={src='JOY_RX'}, zoom={src='JOY_RX', shift=true} }, "..
  "level={button={src='JOY_BTN7'},toggle=true,roll=true}, track={button={src='JOY_BTN7', shift=true},toggle=true}, "..
  "shake={button={src='JOY_BTN6'},toggle=true}, bookmarks={duration=1} }")
local W=newWorld(); W.obj.vel={x=0,y=0,z=0}; W.obj.dh=0; W.freecam(); W.fov=60; W.frame(30)
local function press(e) W.button(true,e); W.frame(2); W.button(false,e); W.frame(2) end
-- ejes
local x0, f0 = W.cam.x, W.fov
W.axis('JOY_RX', 0.8); W.frame(30); W.axis('JOY_RX', 0); W.frame(10)
check('E1. sin shift, JOY_RX gira (pan) y no hace zoom', ang(x0, W.cam.x) > 5 and math.abs(W.fov - f0) < 0.5, string.format('giro %.1f, fov %.1f -> %.1f', ang(x0, W.cam.x), f0, W.fov))
local x1, f1 = W.cam.x, W.fov
W.button(true, 5008); W.frame(2)
W.axis('JOY_RX', 0.8); W.frame(30); W.axis('JOY_RX', 0); W.frame(10)
check('E2. con shift, JOY_RX hace zoom y no gira', ang(x1, W.cam.x) < 0.5 and W.fov < f1 - 5, string.format('giro %.2f, fov %.1f -> %.1f', ang(x1, W.cam.x), f1, W.fov))
local p1 = W.cam.p
W.axis('JOY_Y', 0.8); W.frame(30); W.axis('JOY_Y', 0); W.frame(10)
local d = {x=W.cam.p.x-p1.x, y=W.cam.p.y-p1.y, z=W.cam.p.z-p1.z}
check('E3. con shift, un eje sin combinacion (JOY_Y) sigue moviendo', math.sqrt(dot(d,d)) > 5, math.sqrt(dot(d,d)))
W.button(false, 5008); W.frame(2)
-- botones
local hook = slurp(DIR..'Logs/Camera6DOF_Hook.log')
press(5007)
local L = slurp(DIR..'Logs/Camera6DOF_Hook.log'):sub(#hook + 1)
check('B1. sin shift, JOY_BTN7 = nivelado (no seguimiento)', L:find('nivelado con el horizonte %-> ACTIVADO') and not L:find('seguimiento de objetivo'), L)
hook = slurp(DIR..'Logs/Camera6DOF_Hook.log')
W.button(true, 5008); W.frame(2); press(5007)
L = slurp(DIR..'Logs/Camera6DOF_Hook.log'):sub(#hook + 1)
check('B2. shift + JOY_BTN7 = seguimiento (el nivelado no cambia)', L:find('shift %+ JOY_BTN7.-seguimiento de objetivo %-> ACTIVADO') and not L:find('nivelado'), L)
hook = slurp(DIR..'Logs/Camera6DOF_Hook.log')
press(5006)
L = slurp(DIR..'Logs/Camera6DOF_Hook.log'):sub(#hook + 1)
check('B3. shift + JOY_BTN6 (sin combinacion con shift) = su funcion normal', L:find('camara en mano %-> ACTIVADO'), L)
W.button(false, 5008); W.frame(2)
hook = slurp(DIR..'Logs/Camera6DOF_Hook.log')
press(5008)
L = slurp(DIR..'Logs/Camera6DOF_Hook.log'):sub(#hook + 1)
check('B4. el boton shift solo no activa nada', not L:find('ACTIVADO') and not L:find('desactivado'), L)
local keys = {}; for _, e in ipairs(W.keys) do keys[e] = true end
check('B5. el boton shift se enlaza en la capa', keys[5008] == true)

-- cockpit_release (v0.10.0: fuera de F11, en cualquier vista de DCS: cabina, F2, mapa)
cfgfile("return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, "..
  "cockpit_release=true, axes={ forward={src='JOY_Y'} }, level={button={src='JOY_BTN7'},toggle=true}, bookmarks={duration=1} }")
W=newWorld(); W.obj.vel={x=0,y=0,z=0}; W.obj.dh=0
local o=W.obj.pos; W.cam={p={x=o.x+1,y=o.y+0.5,z=o.z},x=W.cam.x,y=W.cam.y,z=W.cam.z}
W.frame(20)
check('K1. recien empezada la mision la capa esta', W.layers['Camera6DOF'] == true)
W.frame(60)
local log = slurp(DIR..'Logs/Camera6DOF_Hook.log')
check('K2. fuera de F11 (cabina) se quita la capa del mod', W.layers['Camera6DOF'] == nil and log:find('fuera de F11: capa del mod quitada'), log:sub(-400))
W.frame(120)
check('K3. no se vuelve a crear (la comprobacion de cada segundo la respeta)', W.layers['Camera6DOF'] == nil)
W.cam={p={x=o.x+300,y=o.y+50,z=o.z},x=W.cam.x,y=W.cam.y,z=W.cam.z}; W.frame(60)
check('K4. en una vista externa de DCS (F2) tampoco esta (el mod no actua alli)', W.layers['Camera6DOF'] == nil)
W.freecam(); W.frame(10)
log = slurp(DIR..'Logs/Camera6DOF_Hook.log')
check('K6. al pasar a F11 la capa vuelve enseguida', W.layers['Camera6DOF'] == true and log:find('capa construida %(camara libre%)'))
for i = #W.stack, 1, -1 do if W.stack[i] == 'CameraFree' then table.remove(W.stack, i) end end; W.frame(60)
check('K5. al salir de F11 se quita otra vez', W.layers['Camera6DOF'] == nil)

cfgfile("return { device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, axes={ forward={src='JOY_Y'} }, bookmarks={duration=1} }")
W=newWorld(); W.obj.vel={x=0,y=0,z=0}; W.obj.dh=0
W.cam={p={x=o.x+1,y=o.y+0.5,z=o.z},x=W.cam.x,y=W.cam.y,z=W.cam.z}; W.frame(120)
check('K7. sin cockpit_release la capa se queda en cabina', W.layers['Camera6DOF'] == true)
""")
