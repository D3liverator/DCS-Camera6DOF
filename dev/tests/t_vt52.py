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
-- v0.3.54: en el mapa (F10) el mod no actua; hacia F2 desde lejos no hay transicion (DCS 2.9.31); viajes largos mas lentos
local CFG = "return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, external_views=true, speed={move=20,turn=40}, axes={ forward={src='JOY_Y',invert=true} }, view_transition={duration=0.8, duration_long=2.5, max_distance=20000} }"
local function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
writeFile(DIR..'Config/Camera6DOF.lua',CFG)
local W=newWorld(); W.obj.vel={x=0,y=0,z=0}; W.obj.dh=0
LoGetAltitude=function(x,z) return 0 end; W.env.LoGetAltitude=LoGetAltitude
local function dist(a,b) local d={x=a.x-b.x,y=a.y-b.y,z=a.z-b.z}; return math.sqrt(dot(d,d)) end
local function setcam(p,F,U) W.cam={p=p,x=F,y=U}; W.cam.z=cross(F,U) end
local o=W.obj.pos
-- A. mapa abriendose: DCS baja la camara 1500 m por fotograma durante 0.5 s mientras el eje esta movido
setcam({x=o.x+20000,y=60000,z=o.z},{x=0.02,y=-0.9998,z=0},{x=0.9998,y=0.02,z=0}); W.frame(30)
W.axis('JOY_Y',-0.3); W.frame(5)
local s0=W.sets
local h=60000
local wrong=0
for i=1,30 do h=h-1500; setcam({x=o.x+20000,y=h,z=o.z},{x=0.02,y=-0.9998,z=0},{x=0.9998,y=0.02,z=0}); local want=h; W.frame(1); if math.abs(W.cam.p.y-want)>0.01 or math.abs(W.cam.p.x-(o.x+20000))>0.01 then wrong=wrong+1 end end
check('A1. mientras DCS anima el mapa, el mod no toca la camara', wrong==0, wrong)
local s1=W.sets
W.frame(60)
check('A2. en el mapa el mando no mueve la camara', W.sets==s1 and math.abs(W.cam.p.y-h)<0.01, (W.sets-s1)..' '..(W.cam.p.y-h))
W.axis('JOY_Y',0); W.frame(30)
local el=slurp(DIR..'Logs/Camera6DOF_Export.log')
check('A3. el log anota el mapa', el:find('mapa (F10): SI: el mod no actua',1,true)~=nil, el:sub(-300))
-- B. F11 -> F2 con la camara de F2 a 1000 m del avion: hay transicion (antes se tomaba por la cabina)
W.freecam(); setcam({x=o.x-2000,y=o.y+300,z=o.z+500},{x=1,y=0,z=0},{x=0,y=1,z=0}); W.frame(30)
local P0={x=W.cam.p.x,y=W.cam.p.y,z=W.cam.p.z}
W.leave(); setcam({x=o.x-1000,y=o.y+50,z=o.z},{x=1,y=0,z=0},{x=0,y=1,z=0}); W.attach(); local dl=W.att
W.frame(20)
local mid=dist(W.toLocal(W.cam).p,dl.p)
W.frame(120)
check('B1. F11 -> F2 desde ~1 km: sin transicion, queda la F2 de DCS', dist(W.toLocal(W.cam).p,dl.p)<0.05, mid..' '..dist(W.toLocal(W.cam).p,dl.p))
el=slurp(DIR..'Logs/Camera6DOF_Export.log')
check('B2. el log explica por que (y no lo toma por la cabina)', el:find('a F2 desde',1,true)~=nil and not el:find('la vista nueva es la cabina',1,true), '')
-- C. F2 -> F11 a 10 km: transicion mas larga (~1.7 s)
W.att=nil; W.freecam()
local far={x=o.x+9000,y=o.y+2000,z=o.z+3000}
setcam(far,{x=-1,y=0,z=0},{x=0,y=1,z=0})
W.frame(60)   -- 1 s: con 0.8 s ya habria llegado
local d1=dist(W.cam.p,far)
W.frame(60)
check('C1. viaje de ~10 km: a 1 s aun no ha llegado y a 2 s si', d1>100 and dist(W.cam.p,far)<0.05, d1..' '..dist(W.cam.p,far))
el=slurp(DIR..'Logs/Camera6DOF_Export.log')
local secs=el:match('transicion de vista: none %-> free, %d+ m, ([%d%.]+) s')
check('C2. el log anota la duracion alargada', secs and tonumber(secs)>1.5 and tonumber(secs)<2.5, secs)
check('C3. sin errores', not el:find('ERROR') and not slurp(DIR..'Logs/Camera6DOF_Hook.log'):find('ERROR'), el:match('ERROR[^\n]*'))
print((el:gsub('[^\n]*mueve:[^\n]*\n','')):sub(-1200))
""")
shutil.rmtree(DIR,ignore_errors=True)
