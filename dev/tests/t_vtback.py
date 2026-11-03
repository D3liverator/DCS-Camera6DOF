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
-- v0.3.58: de la vista de objeto a F11, la camara vuelve suave a la pose de F11 de antes de entrar en la vista de objeto
-- (con "F11 Jump to free camera" DCS deja la camara libre donde estaba la de objeto)
local CFG = "return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, external_views=true, view_transition={duration=0.8, duration_long=2.5, max_distance=20000} }"
local function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
writeFile(DIR..'Config/Camera6DOF.lua',CFG)
local W=newWorld(); W.freecam(); W.obj.vel={x=100,y=0,z=0}; W.obj.dh=0
local function dist(a,b) local d={x=a.x-b.x,y=a.y-b.y,z=a.z-b.z}; return math.sqrt(dot(d,d)) end
local function setcam(p,F,U) W.cam={p=p,x=F,y=U}; W.cam.z=cross(F,U) end
local o=W.obj.pos
local P0={x=o.x-400,y=o.y+80,z=o.z+150}
setcam(P0,{x=0.94,y=0,z=-0.34},{x=0,y=1,z=0}); W.frame(30)
local n0=math.sqrt(dot(W.cam.x,W.cam.x)); local F0={x=W.cam.x.x/n0,y=W.cam.x.y/n0,z=W.cam.x.z/n0}
-- a la vista de objeto (DCS pone la camara a 30 m del avion; aviso 2 fotogramas despues)
local fr=W.objFrame()
setcam({x=fr.p.x-30,y=fr.p.y+5,z=fr.p.z},{x=1,y=0,z=0},{x=0,y=1,z=0}); W.attach()
W.frame(2); W.leave(); W.objcam(); W.frame(150)
-- de vuelta a F11: DCS deja la camara libre donde esta la de objeto (sin salto)
local Pobj={x=W.cam.p.x,y=W.cam.p.y,z=W.cam.p.z}
W.att=nil; W.leave(); W.freecam()
W.frame(20)
local mid=dist(W.cam.p,P0)
W.frame(90)
check('B1. a mitad del viaje esta entre las dos', mid>50 and dist(W.cam.p,Pobj)>1, mid)
check('B2. termina en la pose de F11 de antes de la vista de objeto', dist(W.cam.p,P0)<0.05, dist(W.cam.p,P0))
local n3=math.sqrt(dot(W.cam.x,W.cam.x)); local c3=(W.cam.x.x*F0.x+W.cam.x.y*F0.y+W.cam.x.z*F0.z)/n3
check('B3. con la misma orientacion', c3>0.99999, c3)
W.frame(60)
check('B4. y se queda ahi (F11 no se mueve sola)', dist(W.cam.p,P0)<0.05, dist(W.cam.p,P0))
local el=slurp(DIR..'Logs/Camera6DOF_Export.log')
check('B5. el log lo anota', el:find('vuelta a la camara libre de antes',1,true)~=nil, el:sub(-400))
-- B6. v0.3.60: F11 -> F2 -> F11 tambien vuelve a la pose de F11 de antes de F2
local P1={x=W.cam.p.x,y=W.cam.p.y,z=W.cam.p.z}
W.leave(); local fr2=W.objFrame(); setcam({x=fr2.p.x-25,y=fr2.p.y+5,z=fr2.p.z},{x=1,y=0,z=0},{x=0,y=1,z=0}); W.attach(); W.frame(90)
local Pf2={x=W.cam.p.x,y=W.cam.p.y,z=W.cam.p.z}
W.att=nil; W.freecam(); W.frame(15)
local mid2=dist(W.cam.p,P1)
W.frame(120)
el=slurp(DIR..'Logs/Camera6DOF_Export.log')
check('B6. de F2 a F11 vuelve suave a la pose de F11 de antes de F2', mid2>20 and dist(W.cam.p,P1)<0.05 and el:find('antes de F2',1,true)~=nil, mid2..' '..dist(W.cam.p,P1))
check('B7. sin errores', not el:find('ERROR') and not slurp(DIR..'Logs/Camera6DOF_Hook.log'):find('ERROR'), el:match('ERROR[^\n]*'))
""")
shutil.rmtree(DIR,ignore_errors=True)
