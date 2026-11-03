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
-- DCS 2.9.31: la F2 acepta la posicion que fija el mod (la guarda como su distancia al avion) pero apunta siempre al avion.
-- Antes la transicion lo tomaba por "DCS no acepta la camara", se cancelaba a medias y la F2 se quedaba lejos del avion
-- (en el log del usuario: 30 m -> 2307 -> 2590 -> 3124 -> 3287 m al repetir F11 -> F2).
local CFG = "return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, external_views=true, view_transition={duration=0.8, duration_long=2.5, max_distance=20000} }"
local function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
writeFile(DIR..'Config/Camera6DOF.lua',CFG)
local W=newWorld(); W.freecam(); W.obj.vel={x=120,y=0,z=0}; W.obj.dh=0
local function dist(a,b) local d={x=a.x-b.x,y=a.y-b.y,z=a.z-b.z}; return math.sqrt(dot(d,d)) end
local function setcam(p,F,U) W.cam={p=p,x=F,y=U}; W.cam.z=cross(F,U) end
local maxF2=0
for round=1,4 do
  -- F11 a ~600 m del avion
  W.att=nil; W.lookAt=false; W.leave(); W.freecam()
  local o=W.obj.pos
  setcam({x=o.x-500,y=o.y+200,z=o.z+300},{x=1,y=0,z=0},{x=0,y=1,z=0})
  W.frame(90)
  -- F2: DCS pone la camara a 30 m del avion, apuntando al avion
  W.leave()
  local o2=W.obj.pos
  setcam({x=o2.x-30,y=o2.y+5,z=o2.z},{x=1,y=0,z=0},{x=0,y=1,z=0}); W.attach(); W.lookAt=true
  W.frame(150)
  local d=dist(W.cam.p,W.obj.pos)
  if d>maxF2 then maxF2=d end
end
check('A1. tras cuatro F11 -> F2 la F2 sigue a ~30 m del avion', maxF2<35, maxF2)
local el=slurp(DIR..'Logs/Camera6DOF_Export.log')
check('A2. la transicion no se cancela', not el:find('transicion cancelada',1,true), el:match('transicion cancelada[^\n]*'))
check('A3. el log explica el caso', el:find('DCS orienta la camara',1,true)~=nil or el:find('a F2 desde',1,true)~=nil, '')
-- A4. a mitad de la transicion la camara esta entre las dos posiciones (hay viaje)
W.att=nil; W.lookAt=false; W.leave(); W.freecam()
local o=W.obj.pos
setcam({x=o.x-500,y=o.y+200,z=o.z+300},{x=1,y=0,z=0},{x=0,y=1,z=0}); W.frame(90)
W.leave(); local o3=W.obj.pos
setcam({x=o3.x-30,y=o3.y+5,z=o3.z},{x=1,y=0,z=0},{x=0,y=1,z=0}); W.attach(); W.lookAt=true
W.frame(25); local dm=dist(W.cam.p,W.obj.pos)
W.frame(90); local de=dist(W.cam.p,W.obj.pos)
check('A4. desde ~500 m: sin transicion hacia F2 y la F2 queda a 30 m', de<35, dm..' '..de)
-- B. vista que no acepta nada: al cancelar, la camara queda donde la puso DCS (no lejos)
W.att=nil; W.lookAt=false; W.leave(); W.freecam()
o=W.obj.pos
setcam({x=o.x-500,y=o.y+200,z=o.z+300},{x=1,y=0,z=0},{x=0,y=1,z=0}); W.frame(90)
W.leave(); local o4=W.obj.pos
setcam({x=o4.x-30,y=o4.y+5,z=o4.z},{x=1,y=0,z=0},{x=0,y=1,z=0}); W.attach(); W.reject=true
W.frame(90)
check('B1. vista que no acepta la camara: queda la F2 de DCS a 30 m', dist(W.cam.p,W.obj.pos)<35, dist(W.cam.p,W.obj.pos))
W.reject=false
-- A5. desde cerca (~80 m): transicion solo de posicion, apuntando DCS al avion
W.att=nil; W.lookAt=false; W.leave(); W.freecam(); W.obj.vel={x=0,y=0,z=0}
o=W.obj.pos
setcam({x=o.x-60,y=o.y+30,z=o.z+40},{x=1,y=0,z=0},{x=0,y=1,z=0}); W.frame(60)
W.leave(); setcam({x=o.x-30,y=o.y+5,z=o.z},{x=1,y=0,z=0},{x=0,y=1,z=0}); W.attach(); W.lookAt=true
W.frame(20); local m5=dist(W.cam.p,W.obj.pos)
W.frame(90); local e5=dist(W.cam.p,W.obj.pos)
local el5=slurp(DIR..'Logs/Camera6DOF_Export.log')
check('A5. desde cerca: viaja (posicion) y termina a 30 m; DCS orienta', m5>32 and e5<31 and el5:find('DCS orienta la camara',1,true)~=nil, m5..' '..e5)
el=slurp(DIR..'Logs/Camera6DOF_Export.log')
check('B2. sin errores', not el:find('ERROR') and not slurp(DIR..'Logs/Camera6DOF_Hook.log'):find('ERROR'), el:match('ERROR[^\n]*'))
print((el:gsub('[^\n]*mueve:[^\n]*\n','')):sub(-1200))
""")
shutil.rmtree(DIR,ignore_errors=True)
