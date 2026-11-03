import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile
from lupa.lua51 import LuaRuntime
SRC=sys.argv[1] if len(sys.argv)>1 else MOD
DIR=tempfile.mkdtemp(prefix='dcs_bm_')+'/'
for sub in ('Scripts/Hooks','Scripts/Camera6DOF','Logs','Config','Config/View/Bookmarks/terrains'): os.makedirs(DIR+sub,exist_ok=True)
for rel in ('Scripts/Hooks/Camera6DOF-hook.lua','Scripts/Camera6DOF/shared.lua','Scripts/Camera6DOF/export.lua','Scripts/Camera6DOF/link.lua','Scripts/Camera6DOF/vec.lua','Scripts/Camera6DOF/views.lua','Scripts/Camera6DOF/transition.lua','Scripts/Camera6DOF/freecam.lua','Scripts/Camera6DOF/director.lua','Scripts/Camera6DOF/recorder.lua','Scripts/Camera6DOF/chase.lua', 'Scripts/Camera6DOF/motion.lua','Scripts/Camera6DOF/hook_input.lua','Scripts/Camera6DOF/hook_instance.lua','Scripts/Camera6DOF/hook_zoom.lua','Scripts/Camera6DOF/hook_viewcmd.lua','Scripts/Camera6DOF/hook_remote.lua','Scripts/Camera6DOF/bm_files.lua','Scripts/Camera6DOF/bm_world.lua','Scripts/Camera6DOF/bm_nav.lua','Scripts/Camera6DOF/bm_track.lua','Scripts/Camera6DOF/bm_groups.lua','Scripts/Camera6DOF/bookmarks.lua','Scripts/Camera6DOF/switch_instance.ps1'): shutil.copy(SRC+rel,DIR+rel)
lua=LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR=DIR
def pymk(p): os.makedirs(p,exist_ok=True); return True
lua.globals().PYMK=pymk
lua.execute(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'harness_net.lua')).read()); lua.execute(open(os.path.join(os.path.dirname(__file__),'harness_bm.lua')).read())
lua.execute(r"""
-- v0.3.59: 'bm_goto N' (Touch Portal: Ir a marcador N) salta directamente al marcador N de la camara libre
local CFG = "return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, external_views=true, bookmarks={ duration=1 }, views={ free={src='JOY_BTN8'}, codes={free=158} }, view_transition={duration=0.8, duration_long=2.5, max_distance=20000, look_origin=true, track_origin=true} }"
local function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
writeFile(DIR..'Config/Camera6DOF.lua',CFG)
local W=newWorld(); W.freecam(); W.obj.vel={x=0,y=0,z=0}; W.obj.dh=0
local function dist(a,b) local d={x=a.x-b.x,y=a.y-b.y,z=a.z-b.z}; return math.sqrt(dot(d,d)) end
local function setcam(p,F,U) W.cam={p=p,x=F,y=U}; W.cam.z=cross(F,U) end
local function send(cmd) BUS.send(47713, string.format('C6R1 %d %s', os.time()*1000, cmd)) end
W.frame(20)
-- tres marcadores guardados con el boton remoto de guardar
local P={}
local o=W.obj.pos
for i=1,3 do
  P[i]={x=o.x+500*i,y=o.y+100+20*i,z=o.z-300*i}
  setcam(P[i],{x=1,y=0,z=0},{x=0,y=1,z=0}); W.frame(30)
  send('bm_save tap'); W.frame(10)
end
setcam({x=o.x-1000,y=o.y+300,z=o.z},{x=1,y=0,z=0},{x=0,y=1,z=0}); W.frame(30)
send('bm_goto 2'); W.frame(30)
local mid=dist(W.cam.p,P[2])
W.frame(60)
check('G1. bm_goto 2: viaja (suave) al marcador 2', mid>50 and dist(W.cam.p,P[2])<0.5, mid..' '..dist(W.cam.p,P[2]))
send('bm_goto 3'); W.frame(90)
check('G2. bm_goto 3: al marcador 3', dist(W.cam.p,P[3])<0.5, dist(W.cam.p,P[3]))
send('bm_goto 1'); W.frame(90)
check('G3. bm_goto 1: al marcador 1 (sin pasar por los demas en orden)', dist(W.cam.p,P[1])<0.5, dist(W.cam.p,P[1]))
local before={x=W.cam.p.x,y=W.cam.p.y,z=W.cam.p.z}
send('bm_goto 7'); W.frame(60)
check('G4. bm_goto 7 (no existe): la camara no se mueve', dist(W.cam.p,before)<0.01, dist(W.cam.p,before))
-- G5. desde F2 (camara junto al avion): ir a marcador = transicion de vista hacia F11 con sus reglas (mirando al avion de
-- partida, al llegar seguimiento de su grupo)
W.leave(); local fr=W.objFrame()
W.cam={p={x=fr.p.x-30,y=fr.p.y+5,z=fr.p.z},x={x=1,y=0,z=0},y={x=0,y=1,z=0}}; W.cam.z=cross(W.cam.x,W.cam.y); W.attach(); W.frame(60)
W.cmds={}
send('bm_goto 2'); W.frame(5)
local pressedFree=(W.cmds[1] and W.cmds[1].c==158)
W.att=nil; W.freecam()
local function look() local q=W.obj.pos; local d={x=q.x-W.cam.p.x,y=q.y-W.cam.p.y,z=q.z-W.cam.p.z}; local n=math.sqrt(dot(d,d)); local m=math.sqrt(dot(W.cam.x,W.cam.x)); return dot(d,W.cam.x)/(n*m) end
W.frame(30)
local mid, lookMid = dist(W.cam.p,P[2]), look()
W.frame(150)
check('G5. desde F2: pulsa F11 y viaja (suave) hasta el marcador 2', pressedFree and mid>50 and dist(W.cam.p,P[2])<0.5, tostring(pressedFree)..' '..mid..' '..dist(W.cam.p,P[2]))
check('G8. durante el viaje mira al avion de partida y al llegar lo sigue (seguimiento activado)', lookMid>0.99 and look()>0.999, lookMid..' '..look())
local hl=slurp(DIR..'Logs/Camera6DOF_Hook.log')
local el=slurp(DIR..'Logs/Camera6DOF_Export.log')
check('G6. el log anota las ordenes', hl:find('ir a marcador 2',1,true)~=nil and el:find('no existe el marcador 7',1,true)~=nil, hl:sub(-300))
check('G9. el log anota la transicion hacia el marcador y el seguimiento', el:find('hacia el marcador elegido',1,true)~=nil and hl:find('seguimiento ACTIVADO (grupo de partida)',1,true)~=nil and el:find('Marcador 2/3',1,true)~=nil, el:match('[^\n]*hacia el marcador[^\n]*'))
-- G10. desde Ctrl der.+F2: lo mismo, hasta el marcador 3
W.leave(); local fr3=W.objFrame()
W.cam={p={x=fr3.p.x-25,y=fr3.p.y+4,z=fr3.p.z},x={x=1,y=0,z=0},y={x=0,y=1,z=0}}; W.cam.z=cross(W.cam.x,W.cam.y); W.attach(); W.objcam(); W.frame(60)
send('bm_goto 3'); W.frame(5)
W.att=nil; W.leave(); W.freecam(); W.frame(30)
local mid3=dist(W.cam.p,P[3]); W.frame(150)
el=slurp(DIR..'Logs/Camera6DOF_Export.log')
check('G10. desde la vista de objeto: viaja hasta el marcador 3', mid3>50 and dist(W.cam.p,P[3])<0.5 and el:find('Marcador 3/3',1,true)~=nil, mid3..' '..dist(W.cam.p,P[3]))
hl=slurp(DIR..'Logs/Camera6DOF_Hook.log')
check('G7. sin errores', not el:find('ERROR') and not hl:find('ERROR'), (el..hl):match('ERROR[^\n]*'))
""")
shutil.rmtree(DIR,ignore_errors=True)
