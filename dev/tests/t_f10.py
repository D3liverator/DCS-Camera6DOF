import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))) if os.path.basename(os.path.dirname(os.path.abspath(__file__))) == 'configurador' else os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, sys, tempfile, os
from lupa.lua51 import LuaRuntime
SRC=sys.argv[1] if len(sys.argv)>1 else MOD
DIR=tempfile.mkdtemp(prefix='dcs_bm_')+'/'
for sub in ('Scripts/Hooks','Scripts/Camera6DOF','Logs','Config'): os.makedirs(DIR+sub,exist_ok=True)
for rel in ('Scripts/Hooks/Camera6DOF-hook.lua','Scripts/Camera6DOF/shared.lua','Scripts/Camera6DOF/export.lua','Scripts/Camera6DOF/link.lua','Scripts/Camera6DOF/vec.lua','Scripts/Camera6DOF/views.lua','Scripts/Camera6DOF/transition.lua','Scripts/Camera6DOF/freecam.lua','Scripts/Camera6DOF/director.lua','Scripts/Camera6DOF/recorder.lua','Scripts/Camera6DOF/chase.lua', 'Scripts/Camera6DOF/motion.lua','Scripts/Camera6DOF/hook_input.lua','Scripts/Camera6DOF/hook_instance.lua','Scripts/Camera6DOF/hook_zoom.lua','Scripts/Camera6DOF/hook_viewcmd.lua','Scripts/Camera6DOF/hook_remote.lua','Scripts/Camera6DOF/bm_files.lua','Scripts/Camera6DOF/bm_world.lua','Scripts/Camera6DOF/bm_nav.lua','Scripts/Camera6DOF/bm_track.lua','Scripts/Camera6DOF/bm_groups.lua','Scripts/Camera6DOF/bookmarks.lua','Scripts/Camera6DOF/switch_instance.ps1'): shutil.copy(SRC+rel,DIR+rel)
lua=LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR=DIR
def pymk(p): os.makedirs(p,exist_ok=True); return True
lua.globals().PYMK=pymk
lua.execute(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'harness_net.lua')).read()); lua.execute(open(os.path.join(os.path.dirname(__file__),'harness_bm.lua')).read())
lua.execute(r"""
-- Mapa F10: sin capa de entrada (como F2), camara muy alta mirando hacia abajo y lejos de los aviones -> el mod no actua
local CFG = "return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, speed={move=20,turn=40}, axes={ forward={src='JOY_Y',invert=true}, zoom={src='JOY_Z'} }, zoom={mode='fov',fov_min=3,fov_max=140,fov_rate=1}, view_transition={duration=0.8, max_distance=100000} }"
local function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
writeFile(DIR..'Config/Camera6DOF.lua',CFG)
local W=newWorld()
W.obj.vel={x=0,y=0,z=0}; W.obj.dh=0
LoGetAltitude=function(x,z) return 0 end; W.env.LoGetAltitude=LoGetAltitude
local o=W.obj.pos
local function level(dx) W.cam={p={x=o.x+dx,y=o.y+2,z=o.z},x={x=1,y=0,z=0},y={x=0,y=1,z=0}}; W.cam.z=cross(W.cam.x,W.cam.y) end
local function mapcam() W.cam={p={x=o.x+20000,y=60000,z=o.z},x={x=0.02,y=-0.9998,z=0},y={x=0.9998,y=0.02,z=0}}; W.cam.z=cross(W.cam.x,W.cam.y) end
-- F2 normal
level(40); W.frame(30)
local x1=W.cam.p.x
W.axis('JOY_Y',-1); W.frame(60); W.axis('JOY_Y',0); W.frame(30)
check('M1. F2 (camara a 40 m): se mueve', math.abs(W.cam.p.x-x1)>1, W.cam.p.x-x1)
-- mapa
mapcam(); W.frame(30)
local p0={x=W.cam.p.x,y=W.cam.p.y,z=W.cam.p.z}; local f0=W.fov; local sets=#W.fovSets
W.axis('JOY_Y',-1); W.axis('JOY_Z',1); W.frame(90); W.axis('JOY_Y',0); W.axis('JOY_Z',0); W.frame(30)
local dp=math.abs(W.cam.p.x-p0.x)+math.abs(W.cam.p.y-p0.y)+math.abs(W.cam.p.z-p0.z)
check('M2. mapa F10: la camara no se mueve', dp<0.01, dp)
check('M3. mapa F10: el zoom no cambia', #W.fovSets==sets and W.fov==f0, (#W.fovSets-sets)..' '..W.fov)
-- volver a F2: sin transicion desde la camara del mapa
level(40); W.frame(2)
check('M4. al salir del mapa no hay transicion (la camara queda donde la pone DCS)', math.abs(W.cam.p.y-(o.y+2))<0.01, W.cam.p.y)
W.frame(30)
local x2=W.cam.p.x
W.axis('JOY_Y',-1); W.frame(60); W.axis('JOY_Y',0); W.frame(30)
check('M5. de vuelta en F2 se mueve otra vez', math.abs(W.cam.p.x-x2)>1, W.cam.p.x-x2)
local el=slurp(DIR..'Logs/Camera6DOF_Export.log')
check('M6. el log anota el mapa', el:find('mapa (F10): SI',1,true)~=nil, el:sub(-400))
check('M7. sin errores', not el:find('ERROR') and not slurp(DIR..'Logs/Camera6DOF_Hook.log'):find('ERROR'), el:match('ERROR[^\n]*'))
""")
shutil.rmtree(DIR,ignore_errors=True)
