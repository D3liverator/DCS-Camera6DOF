import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile
from lupa.lua51 import LuaRuntime
SRC=sys.argv[1] if len(sys.argv)>1 else MOD
DIR=tempfile.mkdtemp(prefix='dcs_bm_')+'/'
for sub in ('Scripts/Hooks','Scripts/Camera6DOF','Logs','Config','Config/View/Bookmarks/terrains'): os.makedirs(DIR+sub,exist_ok=True)
copy_mod(SRC, DIR)
lua=LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR=DIR
def pymk(p): os.makedirs(p,exist_ok=True); return True
lua.globals().PYMK=pymk
lua.execute(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'harness_net.lua')).read()); lua.execute(open(os.path.join(os.path.dirname(__file__),'harness_bm.lua')).read())
lua.execute(r"""
-- v0.3.59: 'bm_goto N' (Touch Portal: Ir a marcador N) salta directamente al marcador N de la camara libre
local CFG = "return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, bookmarks={ duration=1 }, views={ free={src='JOY_BTN8'}, codes={free=158} } }"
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
-- G5. desde otra vista de DCS (v0.10.0: F2, cabina...): entra en F11 y salta al marcador 2 (sin transicion de vista)
W.leave(); local fr=W.objFrame()
W.cam={p={x=fr.p.x-30,y=fr.p.y+5,z=fr.p.z},x={x=1,y=0,z=0},y={x=0,y=1,z=0}}; W.cam.z=cross(W.cam.x,W.cam.y); W.attach(); W.frame(60)
W.cmds={}
send('bm_goto 2'); W.frame(5)
local pressedFree=(W.cmds[1] and W.cmds[1].c==158)
W.att=nil; W.freecam(); W.frame(60)
check('G5. desde otra vista: pulsa F11 y salta al marcador 2', pressedFree and dist(W.cam.p,P[2])<0.5, tostring(pressedFree)..' '..dist(W.cam.p,P[2]))
-- G8. v0.41.2: el mismo marcador dos veces seguidas (menos de 1 s) = corte: la camara salta, sin transicion
setcam({x=o.x-1000,y=o.y+300,z=o.z},{x=1,y=0,z=0},{x=0,y=1,z=0}); W.frame(30)
send('bm_goto 3'); W.frame(5); local m1=dist(W.cam.p,P[3])
send('bm_goto 3'); W.frame(2); local m2=dist(W.cam.p,P[3])
check('G8. bm_goto 3 dos veces seguidas: corte al marcador 3 a mitad de la transicion', m1>100 and m2<0.5, m1..' '..m2)
-- G9. dos marcadores distintos seguidos no son corte: la segunda transicion es suave
setcam({x=o.x-1000,y=o.y+300,z=o.z},{x=1,y=0,z=0},{x=0,y=1,z=0}); W.frame(30)
send('bm_goto 1'); W.frame(5); send('bm_goto 2'); W.frame(3); local m3=dist(W.cam.p,P[2]); W.frame(90)
check('G9. bm_goto 1 y enseguida bm_goto 2: viaje suave al 2 (sin corte)', m3>50 and dist(W.cam.p,P[2])<0.5, m3..' '..dist(W.cam.p,P[2]))
-- G10. pulsaciones separadas mas de 1 s: no es corte
setcam({x=o.x-1000,y=o.y+300,z=o.z},{x=1,y=0,z=0},{x=0,y=1,z=0}); W.frame(30)
send('bm_goto 1'); W.frame(90); setcam({x=o.x-1000,y=o.y+300,z=o.z},{x=1,y=0,z=0},{x=0,y=1,z=0}); W.frame(2)
send('bm_goto 1'); W.frame(3); local m4=dist(W.cam.p,P[1]); W.frame(90)
check('G10. el mismo marcador con mas de 1 s entre pulsaciones: viaje suave otra vez', m4>50 and dist(W.cam.p,P[1])<0.5, m4)
local hl=slurp(DIR..'Logs/Camera6DOF_Hook.log')
local el=slurp(DIR..'Logs/Camera6DOF_Engine.log')
check('G6. el log anota las ordenes (y el corte)', el:find('ir a marcador 3 [corte]',1,true)~=nil and hl:find('ir a marcador 2',1,true)~=nil and el:find('no existe el marcador 7',1,true)~=nil and el:find('Marcador 2/3',1,true)~=nil, hl:sub(-300))
hl=slurp(DIR..'Logs/Camera6DOF_Hook.log')
check('G7. sin errores', not el:find('ERROR') and not hl:find('ERROR'), (el..hl):match('ERROR[^\n]*'))
""")
shutil.rmtree(DIR,ignore_errors=True)
