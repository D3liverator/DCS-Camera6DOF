# v0.6.2: vista comun hook / Export (mensaje vk), mapa fuera de cockpit_release y reaviso de la capa
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile
from lupa.lua51 import LuaRuntime
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
DIR = tempfile.mkdtemp(prefix='dcs_shift_') + '/'
for sub in ('Scripts/Hooks', 'Scripts/Camera6DOF', 'Logs', 'Config'): os.makedirs(DIR + sub, exist_ok=True)
for rel in ('Scripts/Hooks/Camera6DOF-hook.lua', 'Scripts/Camera6DOF/shared.lua', 'Scripts/Camera6DOF/export.lua', 'Scripts/Camera6DOF/link.lua','Scripts/Camera6DOF/vec.lua','Scripts/Camera6DOF/views.lua','Scripts/Camera6DOF/transition.lua','Scripts/Camera6DOF/freecam.lua','Scripts/Camera6DOF/director.lua','Scripts/Camera6DOF/recorder.lua','Scripts/Camera6DOF/chase.lua', 'Scripts/Camera6DOF/motion.lua','Scripts/Camera6DOF/hook_input.lua','Scripts/Camera6DOF/hook_instance.lua','Scripts/Camera6DOF/hook_zoom.lua','Scripts/Camera6DOF/hook_viewcmd.lua','Scripts/Camera6DOF/hook_remote.lua','Scripts/Camera6DOF/bm_files.lua','Scripts/Camera6DOF/bm_world.lua','Scripts/Camera6DOF/bm_nav.lua','Scripts/Camera6DOF/bm_track.lua','Scripts/Camera6DOF/bm_groups.lua',
            'Scripts/Camera6DOF/bookmarks.lua', 'Scripts/Camera6DOF/switch_instance.ps1'):
    shutil.copy(SRC + rel, DIR + rel)
lua = LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR = DIR
lua.globals().PYMK = lambda p: (os.makedirs(p, exist_ok=True), True)[1]
T = os.path.dirname(os.path.abspath(__file__))
lua.execute(open(T + '/harness_net.lua').read()); lua.execute(open(T + '/harness_bm.lua').read())
lua.execute(r"""
-- v0.6.2: el hook usa la vista que mide Export ('vk'): cabina, F2 y mapa; y comprueba que Export tiene su misma capa
local function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
cfgfile("return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, external_views=true, "..
  "external_min_distance=12, cockpit_release=true, axes={ forward={src='JOY_Y'} }, bookmarks={duration=1} }")
local W=newWorld(); W.obj.vel={x=0,y=0,z=0}; W.obj.dh=0
local o=W.obj.pos
local function cam(p,F,U) W.cam={p=p,x=F,y=U,z=cross(F,U)} end
local F0,U0={x=1,y=0,z=0},{x=0,y=1,z=0}
cam({x=o.x+1,y=o.y+0.5,z=o.z},F0,U0); W.frame(90)
local h=slurp(DIR..'Logs/Camera6DOF_Hook.log')
check('V1. en cabina: vista cockpit y capa quitada', h:find('vista: cockpit') and W.layers['Camera6DOF']==nil, h:sub(-500))
cam({x=o.x+300,y=o.y+50,z=o.z},F0,U0); W.frame(60)
h=slurp(DIR..'Logs/Camera6DOF_Hook.log')
check('V2. en F2: vista ext y capa puesta', h:find('vista: ext') and W.layers['Camera6DOF']==true, h:sub(-500))
-- mapa (F10): camara a 8 km de altura mirando hacia abajo, lejos de cualquier avion
cam({x=o.x+20000,y=8000,z=o.z+20000},{x=0.1,y=-0.995,z=0},{x=0.995,y=0.1,z=0}); W.frame(90)
h=slurp(DIR..'Logs/Camera6DOF_Hook.log')
check('V3. en el mapa: vista map (no cabina) y la capa no se quita', h:find('vista: map') and W.layers['Camera6DOF']==true, h:sub(-500))
-- F11; Export pierde la capa (como si se hubiera perdido el aviso): el hook se la vuelve a avisar
W.freecam(); W.frame(30)
W.env.Camera6DOF_BM('enter','none'); W.frame(200)
h=slurp(DIR..'Logs/Camera6DOF_Hook.log'); local e=slurp(DIR..'Logs/Camera6DOF_Export.log')
local last=nil; for v in e:gmatch('director: vista (%a+)') do last=v end
check('V4. capa distinta en Export: el hook lo detecta y se la vuelve a avisar', h:find('AVISO vista: Export tiene la capa none y el hook ve free') and last=='free', last)
check('V5. sin errores', not h:find('ERROR') and not e:find('ERROR'))
-- V6 (v0.6.4): de Ctrl der.+F2 a F2 no se anuncia "cabina" ni un instante (mundo nuevo, sin cockpit_release)
cfgfile("return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, external_views=true, "..
  "external_min_distance=12, axes={ forward={src='JOY_Y'} }, bookmarks={duration=1}, view_transition={duration=1, duration_long=1, max_distance=20000} }")
W=newWorld(); W.obj.vel={x=0,y=0,z=0}; W.obj.dh=0; o=W.obj.pos
cam({x=o.x+300,y=o.y+50,z=o.z},F0,U0); W.frame(60)
W.objcam(); cam({x=o.x+40,y=o.y+5,z=o.z},F0,U0); W.attach(); W.frame(120)
local function drop(name) for i=#W.stack,1,-1 do if W.stack[i]==name then table.remove(W.stack,i) end end end
local h0, e0 = #slurp(DIR..'Logs/Camera6DOF_Hook.log'), #slurp(DIR..'Logs/Camera6DOF_Export.log')
drop('CameraObject'); cam({x=o.x-60,y=o.y+3,z=o.z+20},F0,U0); W.attach(); W.frame(120)
h=slurp(DIR..'Logs/Camera6DOF_Hook.log'):sub(h0+1); e=slurp(DIR..'Logs/Camera6DOF_Export.log'):sub(e0+1)
check('V6. de la vista de objeto a F2: vista ext sin pasar por cockpit (hook y Export)', h:find('vista: ext') and not h:find('vista: cockpit') and e:find('director: vista ext') and not e:find('director: vista cockpit'), h..' || '..e)
""")
