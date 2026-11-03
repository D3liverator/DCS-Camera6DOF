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
-- F2 de DCS 2.9.31 (modelo del log de v0.3.53): la F2 va con retraso hacia la posicion que le da el mod y se la queda como su
-- distancia al avion. Ni la transicion desde lejos ni el cambio de avion dentro de F2 deben dejar la F2 lejos del avion.
local CFG = "return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, external_views=true, view_transition={duration=0.8, duration_long=2.5, max_distance=20000} }"
local function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
writeFile(DIR..'Config/Camera6DOF.lua',CFG)
local W=newWorld(); W.freecam(); W.obj.vel={x=120,y=0,z=0}; W.obj.dh=0
local function dist(a,b) local d={x=a.x-b.x,y=a.y-b.y,z=a.z-b.z}; return math.sqrt(dot(d,d)) end
local function setcam(p,F,U) W.cam={p=p,x=F,y=U}; W.cam.z=cross(F,U) end
local worst=0
for round=1,4 do
  W.att=nil; W.attT=nil; W.f2lag=false; W.leave(); W.freecam()
  local o=W.obj.pos
  setcam({x=o.x-1500,y=o.y+400,z=o.z+900},{x=1,y=0,z=0},{x=0,y=1,z=0})
  W.frame(90)
  -- F2: DCS pone la camara a 30 m; el aviso del cambio de vista llega 3 fotogramas despues del salto
  local o2=W.obj.pos
  setcam({x=o2.x-30,y=o2.y+5,z=o2.z},{x=1,y=0,z=0},{x=0,y=1,z=0}); W.attach(); W.f2lag=true
  W.frame(3); W.leave()
  W.frame(150)
  local d=dist(W.cam.p,W.obj.pos); if d>worst then worst=d end
end
check('L1. F11 lejos -> F2 (cuatro veces): la F2 queda a ~30 m del avion', worst<40, worst)
-- L2. dentro de F2, cambio de avion de DCS (salto sin cambio de vista): la F2 nueva no se aleja
W.attT=nil
local o3=W.obj.pos
setcam({x=o3.x+5000-25,y=o3.y+6,z=o3.z+8},{x=1,y=0,z=0},{x=0,y=1,z=0})
W.obj.pos={x=o3.x+5000,y=o3.y,z=o3.z}; W.attach()
W.frame(150)
check('L2. cambio de avion dentro de F2: la F2 sigue a ~27 m', dist(W.cam.p,W.obj.pos)<35, dist(W.cam.p,W.obj.pos))
-- L3. F11 cerca (100 m) -> F2: transicion suave y termina a 30 m
W.att=nil; W.attT=nil; W.f2lag=false; W.freecam(); W.obj.vel={x=0,y=0,z=0}
local o4=W.obj.pos
setcam({x=o4.x-80,y=o4.y+40,z=o4.z+50},{x=1,y=0,z=0},{x=0,y=1,z=0}); W.frame(90)
local o5=W.obj.pos
setcam({x=o5.x-30,y=o5.y+5,z=o5.z},{x=1,y=0,z=0},{x=0,y=1,z=0}); W.attach()
local dl5=W.att.p
W.frame(3); W.leave(); W.frame(15)
local mid=dist(W.toLocal(W.cam).p,dl5)
W.frame(90)
check('L3. F11 cerca -> F2: viaja suave y termina a ~30 m', mid>5 and dist(W.cam.p,W.obj.pos)<35, mid..' '..dist(W.cam.p,W.obj.pos))
local el=slurp(DIR..'Logs/Camera6DOF_Export.log')
check('L4. sin errores', not el:find('ERROR') and not slurp(DIR..'Logs/Camera6DOF_Hook.log'):find('ERROR'), el:match('ERROR[^\n]*'))
print((el:gsub('[^\n]*mueve:[^\n]*\n','')):sub(-1300))
""")
shutil.rmtree(DIR,ignore_errors=True)
