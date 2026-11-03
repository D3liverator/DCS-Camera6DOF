import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile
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
-- DCS 2.9.31: en algunas vistas DCS vuelve a poner su propia camara en cada fotograma y no acepta la que fija el mod.
-- La transicion suave no debe reiniciarse en bucle (temblor): se cancela y queda la camara de DCS.
local CFG = "return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, external_views=true, view_transition={duration=0.8, max_distance=3000} }"
local function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
writeFile(DIR..'Config/Camera6DOF.lua',CFG)
local W=newWorld(); W.freecam(); W.obj.vel={x=100,y=0,z=0}; W.obj.dh=0
local function dist(a,b) local d={x=a.x-b.x,y=a.y-b.y,z=a.z-b.z}; return math.sqrt(dot(d,d)) end
local function count(s,pat) return select(2,s:gsub(pat,'')) end
local o=W.obj.pos
W.cam={p={x=o.x-300,y=o.y+50,z=o.z+60},x={x=1,y=0,z=0},y={x=0,y=1,z=0}}; W.cam.z=cross(W.cam.x,W.cam.y)
W.frame(30)
-- R1: F11 -> F2 y DCS no acepta la pose del mod en F2
W.leave()
local fr=W.objFrame(); W.cam={p={x=fr.p.x-25,y=fr.p.y+8,z=fr.p.z+10},x={x=1,y=0,z=0},y={x=0,y=1,z=0}}; W.cam.z=cross(W.cam.x,W.cam.y)
W.attach(); W.reject=true
local dl=W.att
W.frame(40)
local s0=W.sets
local maxOff=0
for i=1,120 do W.frame(1); local d=dist(W.toLocal(W.cam).p,dl.p); if d>maxOff then maxOff=d end end
check('R1a. tras 0.5 s el mod ya no escribe la camara (no pelea con DCS)', W.sets==s0, W.sets-s0)
check('R1b. la camara queda en la pose de DCS', maxOff<0.05, maxOff)
local el=slurp(DIR..'Logs/Camera6DOF_Export.log')
check('R1c. la transicion no se reinicia en bucle', count(el,'transicion de vista: free %-> none')<=2, count(el,'transicion de vista: free %-> none'))
check('R1d. el log explica por que no hay transicion', el:find('no acepta',1,true)~=nil or el:find('a F2 desde',1,true)~=nil, el:sub(-500))
-- R2: de vuelta a F11 (DCS si acepta): la transicion vuelve a funcionar
W.reject=false; W.att=nil; W.freecam()
local F2p={x=W.obj.pos.x+400,y=W.obj.pos.y+200,z=W.obj.pos.z-300}
W.cam={p=F2p,x={x=0,y=0,z=1},y={x=0,y=1,z=0}}; W.cam.z=cross(W.cam.x,W.cam.y)
W.frame(1); local mid=W.cam.p
W.frame(15); local mid2=W.cam.p
W.frame(80)
check('R2. en F11 la transicion sigue funcionando', dist(mid2,F2p)>20 and dist(W.cam.p,F2p)<0.05, dist(mid2,F2p)..' '..dist(W.cam.p,F2p))
-- R3: F11 en el que DCS tampoco acepta la camara (pose propia fija): sin temblor
W.freecam(); W.leave()   -- (sigue en F11)
local base={p={x=W.cam.p.x,y=W.cam.p.y,z=W.cam.p.z},x=W.cam.x,y=W.cam.y,z=W.cam.z}
W.frame(30)
W.leave(); local fr3=W.objFrame(); W.cam={p={x=fr3.p.x-30,y=fr3.p.y+5,z=fr3.p.z},x={x=1,y=0,z=0},y={x=0,y=1,z=0}}; W.cam.z=cross(W.cam.x,W.cam.y)
W.attach(); W.reject=true; W.objcam()
W.frame(30); local s3=W.sets
for i=1,120 do W.frame(1) end
check('R3. vista de objeto que no acepta la camara: el mod deja de escribirla', W.sets==s3, W.sets-s3)
el=slurp(DIR..'Logs/Camera6DOF_Export.log')
check('R4. sin errores', not el:find('ERROR') and not slurp(DIR..'Logs/Camera6DOF_Hook.log'):find('ERROR'), el:match('ERROR[^\n]*'))
print((el:gsub('[^\n]*mueve:[^\n]*\n','')):sub(-1500))
""")
shutil.rmtree(DIR,ignore_errors=True)
