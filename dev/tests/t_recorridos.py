# v0.18.0: recorridos de camara (route.lua): lista propia de keyframes por mapa (aparte de los marcadores), anadir / borrar /
# nuevo / elegir / bucle desde Touch Portal, reproduccion por una curva suave con tiempo por tramo, zoom, salir con los ejes o Parar.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile, re
from lupa.lua51 import LuaRuntime
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
T = os.path.dirname(os.path.abspath(__file__))
def chk(n, c, i=None): print(('PASS ' if c else 'FAIL ') + n + ('   [%s]' % (i,) if i is not None else ''))

DIR = tempfile.mkdtemp(prefix='dcs_rt_') + '/'
for sub in ('Scripts/Hooks', 'Scripts/Camera6DOF', 'Logs', 'Config', 'Config/View/Bookmarks/terrains'): os.makedirs(DIR + sub, exist_ok=True)
copy_mod(SRC, DIR)
lua = LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR = DIR
lua.globals().PYMK = lambda p: (os.makedirs(p, exist_ok=True), True)[1]
lua.execute(open(T + '/harness_net.lua').read()); lua.execute(open(T + '/harness_bm.lua').read())
lua.execute(r"""
cfgfile("return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, "..
  "axes={ forward={src='JOY_Y', invert=false}, pan={src='JOY_RX', invert=false}, tilt={src='JOY_RZ', invert=false}, roll={src='JOY_RY', invert=false}, up={src='JOY_Z', invert=false}, right={src='JOY_X', invert=false} }, "..
  "speed={move=20, turn=40}, bookmarks={duration=1, route_time=2, route_speed=400, route_blend=0.5}, views={ codes={free=158} } }")
W=newWorld(); W.FPS=50; W.obj.vel={x=0,y=0,z=0}; W.obj.dh=0
W.freecam()
R={}
function send(f, op) BUS.send(47713, string.format('C6R1 %d %s %s', os.time()*1000, f, op or 'tap')) end
function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
local function dd(a,b) return math.sqrt((a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2) end
local function setcam(p,F,U) W.cam={p=p,x=F,y=U}; W.cam.z=cross(F,U) end
W.frame(20)
local o=W.obj.pos
-- tres keyframes: el segundo con alabeo de 30 grados y otro zoom
local s30, c30 = math.sin(math.rad(30)), math.cos(math.rad(30))
P={ {x=o.x+500,y=o.y+200,z=o.z}, {x=o.x+1000,y=o.y+300,z=o.z+500}, {x=o.x+1500,y=o.y+200,z=o.z} }
local UP={ {x=0,y=1,z=0}, {x=0,y=c30,z=s30}, {x=0,y=1,z=0} }
local FOVS={ 70, 40, 60 }
for i=1,3 do setcam(P[i],{x=1,y=0,z=0},UP[i]); W.fov=FOVS[i]; W.frame(10); send('rt_add'); W.frame(10) end
R.file=slurp(DIR..'Config/View/Bookmarks/Camera6DOF_Recorridos_Caucasus.lua')
R.bmfile=slurp(DIR..'Config/View/Bookmarks/terrains/CameraBookmarksCaucasus.lua')
-- reproducir desde lejos: viaje de 2 s (el tiempo del primer keyframe) y luego 2 s + 2 s por la curva
setcam({x=o.x-500,y=o.y+500,z=o.z-500},{x=0,y=0,z=1},{x=0,y=1,z=0}); W.fov=90; W.frame(20)
send('rt_play'); W.frame(1)
R.path={}
local minD={1e9,1e9,1e9}; local tAt={}
for f=1,400 do
  W.frame(1)
  local p=W.cam.p
  R.path[#R.path+1]={x=p.x,y=p.y,z=p.z}
  for i=1,3 do local d=dd(p,P[i]); if d<minD[i] then minD[i]=d; tAt[i]=f end end
  if f==tAt[2] then R.upAt2={x=W.cam.y.x,y=W.cam.y.y,z=W.cam.y.z}; R.fovAt2=W.fov end
end
R.minD=minD; R.tAt=tAt
R.endD=dd(W.cam.p,P[3]); R.fovEnd=W.fov
R.st=BUS.sent(47700)[#BUS.sent(47700)] or ''
-- tirones: cambio de velocidad entre fotogramas (m/s) durante la curva (despues del viaje inicial)
local maxDv=0
for i=tAt[1]-5,tAt[3]+5 do local a,b,c=R.path[i-1],R.path[i],R.path[i+1]
  if a and b and c then local dv=dd({x=c.x-2*b.x+a.x,y=c.y-2*b.y+a.y,z=c.z-2*b.z+a.z},{x=0,y=0,z=0})*50; if dv>maxDv then maxDv=dv end end end
R.maxDv=maxDv
-- bucle: encendido, reproduce y no para; mover un eje lo suelta
send('rt_loop'); W.frame(5)
send('rt_play'); W.frame(1)
local nearP1=0; local was=false
W.frame(100); local L1={x=W.cam.p.x,y=W.cam.p.y,z=W.cam.p.z}          -- v0.44.0: la curva pasa cerca del keyframe 1 (no por el)
for f=1,700 do W.frame(1); local d=dd(W.cam.p,L1); if d<6 and not was then nearP1=nearP1+1 end; was=d<6 end
R.loopPasses=nearP1
R.loopActive=W.env.__Camera6DOF_C.BM.active()
R.stLoop=BUS.sent(47700)[#BUS.sent(47700)] or ''
local p0={x=W.cam.p.x,y=W.cam.p.y,z=W.cam.p.z}
W.axis('JOY_Y',1); W.frame(10); W.axis('JOY_Y',0); W.frame(30)
R.axisExit=not W.env.__Camera6DOF_C.BM.active()
R.stExit=BUS.sent(47700)[#BUS.sent(47700)] or ''
-- Parar
send('rt_play'); W.frame(30); R.playing2=W.env.__Camera6DOF_C.BM.active()
send('rt_stop'); W.frame(5); R.stopped=not W.env.__Camera6DOF_C.BM.active()
local ps={x=W.cam.p.x,y=W.cam.p.y,z=W.cam.p.z}; W.frame(30); R.stillAfterStop=dd(ps,W.cam.p)
-- nuevo recorrido, anadir, elegir, borrar el ultimo
send('rt_new'); W.frame(5)
setcam({x=o.x,y=o.y+800,z=o.z},{x=1,y=0,z=0},{x=0,y=1,z=0}); W.frame(5); send('rt_add'); W.frame(20)
R.file2=slurp(DIR..'Config/View/Bookmarks/Camera6DOF_Recorridos_Caucasus.lua')
R.st2=BUS.sent(47700)[#BUS.sent(47700)] or ''
send('rt_next'); W.frame(20); R.st3=BUS.sent(47700)[#BUS.sent(47700)] or ''
send('rt_del'); W.frame(5)
R.file3=slurp(DIR..'Config/View/Bookmarks/Camera6DOF_Recorridos_Caucasus.lua')
-- desde otra vista: Reproducir entra en F11 y empieza en el primer keyframe (sin viaje)
W.leave(); W.frame(10); W.cmds={}
send('rt_play'); W.frame(3)
R.pressedFree=(W.cmds[1] and W.cmds[1].c==158)
W.freecam(); W.frame(3)
R.cutD=dd(W.cam.p,P[1])
W.frame(200)
-- con el seguimiento: la posicion va por el recorrido y la camara mira al avion
send('rt_stop'); W.frame(5); send('track','on'); W.frame(30)
send('rt_play'); W.frame(1); send('rt_play'); W.frame(100)
local d={x=W.obj.pos.x-W.cam.p.x,y=W.obj.pos.y-W.cam.p.y,z=W.obj.pos.z-W.cam.p.z}; local n=math.sqrt(dot(d,d))
R.trkDot=dot(W.cam.x,{x=d.x/n,y=d.y/n,z=d.z/n}); R.trkOn=W.env.__Camera6DOF_C.BM.active()
-- v0.44.0: la camara va por la curva del recorrido (la que calcula route.lua)
local RTm=W.env.__Camera6DOF_C.route; local cvT=RTm.curve(RTm.routesOf('Caucasus')[1])
local best=1e9; for i=0,2000 do local q=dd(W.cam.p,(cvT.eval(cvT.total*i/2000))); if q<best then best=q end end
R.trkPath=best
send('track','off'); W.frame(5)
-- v0.19.0: editar keyframes desde el juego (el recorrido 1 tiene ahora P1 y P2) y reproducir el recorrido N
send('rt_stop'); W.frame(5)
local function sendN(f, n) BUS.send(47713, string.format('C6R1 %d %s %d', os.time()*1000, f, n)) end
local function kfile() local t=slurp(DIR..'Config/View/Bookmarks/Camera6DOF_Recorridos_Caucasus.lua'); local r={}
  for blk in t:gmatch('%[%d+%] = {([^{}]-)}') do local ro=blk:match('"route"%] = (%d+)'); local px,py,pz=blk:match('"pos"%] = "(%S+) (%S+) (%S+)"')
    if ro=='1' then r[#r+1]={x=tonumber(px),y=tonumber(py),z=tonumber(pz)} end end; return r end
sendN('rt_kf_goto',2); W.frame(1); sendN('rt_kf_goto',2); W.frame(5)
R.kfGo=dd(W.cam.p,P[2])
local PN={x=o.x+900,y=o.y+350,z=o.z+600}
setcam(PN,{x=0,y=0,z=1},{x=0,y=1,z=0}); W.frame(5); send('rt_kf_set'); W.frame(10)
local k=kfile(); R.kfSet=#k==2 and dd(k[2],PN)<0.01 and dd(k[1],P[1])<0.01
send('rt_kf_prev'); W.frame(80); R.kfPrev=dd(W.cam.p,P[1])
local PI={x=o.x+700,y=o.y+250,z=o.z+250}
setcam(PI,{x=1,y=0,z=0},{x=0,y=1,z=0}); W.frame(5); send('rt_kf_ins'); W.frame(25)
k=kfile(); R.kfIns=#k==3 and dd(k[2],PI)<0.01 and dd(k[3],PN)<0.01
R.stCur=BUS.sent(47700)[#BUS.sent(47700)] or ''
send('rt_kf_del'); W.frame(10)
k=kfile(); R.kfDel=#k==2 and dd(k[1],P[1])<0.01 and dd(k[2],PN)<0.01
sendN('rt_goto',2); W.frame(1); sendN('rt_goto',2); W.frame(30)
R.goto2=dd(W.cam.p,{x=o.x,y=o.y+800,z=o.z}); W.frame(20)
R.stGoto=BUS.sent(47700)[#BUS.sent(47700)] or ''
local before={x=W.cam.p.x,y=W.cam.p.y,z=W.cam.p.z}
sendN('rt_goto',9); W.frame(30); R.goto9=dd(W.cam.p,before)
-- v0.43.0: elegir keyframe sin mover la camara y tomar el elegido; nombres de los recorridos anterior y siguiente
send('rt_stop'); W.frame(5); send('rt_prev'); W.frame(10)                    -- recorrido 1 (P1, PN)
local here={x=o.x-500,y=o.y+400,z=o.z-500}; setcam(here,{x=1,y=0,z=0},{x=0,y=1,z=0}); W.frame(5)
send('rt_kf_sel_next'); W.frame(15); R.selA=BUS.sent(47700)[#BUS.sent(47700)] or ''
send('rt_kf_sel_next'); W.frame(15); R.selB=BUS.sent(47700)[#BUS.sent(47700)] or ''
R.selStill=dd(W.cam.p,here)
send('rt_kf_take'); W.frame(80); R.take=dd(W.cam.p,kfile()[1])
send('rt_kf_sel_prev'); W.frame(5); send('rt_kf_take'); W.frame(1); send('rt_kf_take'); W.frame(4); R.takeCut=dd(W.cam.p,kfile()[2])
R.stNames=BUS.sent(47700)[#BUS.sent(47700)] or ''
-- v0.44.0: velocidad del tramo al keyframe elegido (el 2), por escalones: 400 -> 500, y dos veces mas despacio -> 300
local function kv() local t=slurp(DIR..'Config/View/Bookmarks/Camera6DOF_Recorridos_Caucasus.lua'); local r={}
  for blk in t:gmatch('%[%d+%] = {([^{}]-)}') do if blk:match('"route"%] = 1') then r[#r+1]=tonumber(blk:match('"v"%] = ([%d%.]+)')) end end; return r end
send('rt_kf_spd_up'); W.frame(15); R.spdA=kv()[2]; R.stSpdA=BUS.sent(47700)[#BUS.sent(47700)] or ''
send('rt_kf_spd_down'); W.frame(5); send('rt_kf_spd_down'); W.frame(15); R.spdB=kv()[2]; R.spd1=kv()[1]; R.stSpdB=BUS.sent(47700)[#BUS.sent(47700)] or ''
-- v0.45.0: ir al recorrido N y su keyframe K (lo elige para esta instancia, sin reproducirlo); despues, Play reproduce ese
local function sendNK(n, k) BUS.send(47713, string.format('C6R1 %d rt_route_goto %d %d', os.time()*1000, n, k)) end
local function st() return BUS.sent(47700)[#BUS.sent(47700)] or '' end
sendNK(2,1); W.frame(1); sendNK(2,1); W.frame(15); R.rgCam=dd(W.cam.p,{x=o.x,y=o.y+800,z=o.z}); R.rgSt=st()
W.frame(30); R.rgStill=dd(W.cam.p,{x=o.x,y=o.y+800,z=o.z})
send('rt_play'); W.frame(20); R.rgPlay=st()
send('rt_stop'); W.frame(5); sendNK(1,5); W.frame(15); R.rgBadK=st()
sendNK(9,1); W.frame(15); R.rgBadR=st()
-- v0.46.0: la curva de un recorrido largo se hace a trozos (un poco en cada fotograma) para el estado; al reproducir, de una vez
send('rt_stop'); W.frame(5); send('rt_new'); W.frame(10)
for i=1,30 do local a=i/30*2*math.pi
  setcam({x=o.x+3000*math.cos(a),y=o.y+300+(i%3)*40,z=o.z+3000*math.sin(a)},{x=1,y=0,z=0},{x=0,y=1,z=0}); W.frame(3); send('rt_add'); W.frame(6) end
local RTl=W.env.__Camera6DOF_C.route
W.frame(80); R.lzIdle=not RTl.curvePending(); R.lzSt0=st()
setcam({x=o.x+3200,y=o.y+500,z=o.z+200},{x=1,y=0,z=0},{x=0,y=1,z=0}); W.frame(3); send('rt_add')
R.lzFrames=0; for _=1,150 do W.frame(1); if RTl.curvePending() then R.lzFrames=R.lzFrames+1 end end
R.lzSt1=st(); R.lzIdle1=not RTl.curvePending()
setcam({x=o.x+3300,y=o.y+500,z=o.z+600},{x=1,y=0,z=0},{x=0,y=1,z=0}); W.frame(3); send('rt_add'); W.frame(4); R.lzPend=RTl.curvePending()
send('rt_play'); W.frame(4); R.lzPlay=W.env.__Camera6DOF_C.BM.active(); W.frame(40); R.lzSt2=st(); R.lzIdle2=not RTl.curvePending()
send('rt_stop'); W.frame(5)
R.hl=slurp(DIR..'Logs/Camera6DOF_Hook.log'); R.el=slurp(DIR..'Logs/Camera6DOF_Engine.log')
""")
R = lua.globals().R
f = R.file
chk('R1. Anadir keyframe x3: archivo propio del mapa con un recorrido y 3 keyframes (los marcadores no se tocan)',
    f.count('["route"] = 1') == 3 and '"Recorrido 1"' in f and R.bmfile == '', f.count('["route"] = 1'))
chk('R2. cada keyframe guarda zoom, velocidad (route_speed = 400 m/s) y segundos (route_time = 2 s)', f.count('["t"] = 2,') == 3 and f.count('["v"] = 400,') == 3 and '["fov"] = 40,' in f, re.findall(r'"fov"\] = [\d.]+', f))
ta = [R.tAt[i] for i in (1, 2, 3)]
path = [(R.path[i].x, R.path[i].y, R.path[i].z) for i in range(1, len(R.path) + 1)]
def segd(P):
    best = 1e9
    for a, b in zip(path, path[1:]):
        d = [b[k] - a[k] for k in range(3)]; w = [P[k] - a[k] for k in range(3)]
        dd = sum(x * x for x in d); t = 0 if dd < 1e-12 else max(0, min(1, sum(d[k] * w[k] for k in range(3)) / dd))
        best = min(best, sum((a[k] + d[k] * t - P[k]) ** 2 for k in range(3)) ** 0.5)
    return best
md = [round(segd((lua.globals().P[i].x, lua.globals().P[i].y, lua.globals().P[i].z)), 3) for i in (1, 2, 3)]
# B-spline: pasa a 1/6 de lo que se desvia el de en medio de la media de sus vecinos (|P1 + P3 - 2 P2| / 6 = 170 m)
chk('R3. la curva empieza en el primer keyframe, acaba en el ultimo y redondea el de en medio', md[0] < 0.5 and md[2] < 0.5 and 160 < md[1] < 175, md)
# 50 fps: viaje 2 s (100 fotogramas); luego unos 1540 m a 400 m/s con 0,5 s de arranque y frenada (~4,3 s = ~215 fotogramas)
chk('R4. tiempos: llega al primero a los 2 s (viaje) y al ultimo a la velocidad del tramo', abs(ta[0] - 100) <= 3 and ta[0] < ta[1] < ta[2] and 170 < ta[2] - ta[0] < 230, ta)
chk('R5. sin bucle se para en el ultimo keyframe (y se queda)', R.endD < 0.5, R.endD)
up = R.upAt2
chk('R6. alabeo del keyframe 2 (30 grados) y su zoom (40)', abs(up.z - 0.5) < 0.03 and abs(R.fovAt2 - 40) < 1.5, (round(up.z, 3), R.fovAt2))
chk('R7. zoom al acabar = el del ultimo keyframe', abs(R.fovEnd - 60) < 0.5, R.fovEnd)
chk('R8. sin tirones en los keyframes (cambio de velocidad pequeno entre fotogramas)', R.maxDv < 40, round(R.maxDv, 1))
chk('R9. bucle: vuelve a pasar por el primero y sigue', R.loopPasses >= 2 and R.loopActive, (R.loopPasses, R.loopActive))
chk('R10. estado para Touch Portal: rt=Recorrido 1, 3 keyframes, reproduciendo, bucle', 'rt=Recorrido%201 ' in R.stLoop and 'rt_keys=3 ' in R.stLoop and 'rt_play=1' in R.stLoop and 'rt_loop=1' in R.stLoop, R.stLoop[-140:])
chk('R11. mover un eje suelta el recorrido (libertad de movimiento)', R.axisExit and 'rt_play=0' in R.stExit, R.axisExit)
chk('R12. Parar: se acaba y la camara se queda donde esta', R.playing2 and R.stopped and R.stillAfterStop < 0.01, (R.playing2, R.stopped, R.stillAfterStop))
f2 = R.file2
chk('R13. Nuevo recorrido + anadir: el keyframe va al recorrido nuevo (elegido)', '"Recorrido 2"' in f2 and f2.count('["route"] = 2') == 1 and f2.count('["route"] = 1') == 3, R.st2[-120:])
chk('R14. Recorrido siguiente da la vuelta (2 -> 1)', 'rt=Recorrido%201 ' in R.st3 and 'rt_i=1 ' in R.st3 and 'rt_n=2 ' in R.st3, R.st3[-120:])
chk('R15. Borrar ultimo keyframe (del recorrido elegido)', R.file3.count('["route"] = 1') == 2 and R.file3.count('["route"] = 2') == 1, R.file3.count('["route"] = 1'))
chk('R16. desde otra vista: entra en F11 y empieza en el primer keyframe sin viaje', R.pressedFree and R.cutD < 1, (R.pressedFree, R.cutD))
chk('R18. con el seguimiento la camara mira al avion mientras recorre (y va por la curva del recorrido)', R.trkOn and R.trkDot > 0.995 and R.trkPath < 3, (round(R.trkDot, 4), R.trkOn, round(R.trkPath, 2)))
chk('R19. ir al keyframe N (dos veces = sin viaje)', R.kfGo < 0.5, R.kfGo)
chk('R20. Sustituir keyframe: el actual (2) pasa a la camara, el 1 no cambia', R.kfSet)
chk('R21. Keyframe anterior: viaja al 1 (en la duracion de los marcadores)', R.kfPrev < 0.5, R.kfPrev)
chk('R22. Insertar keyframe: detras del actual (1) y pasa a ser el actual', R.kfIns and 'rt_cur=2' in R.stCur, R.stCur[-40:])
chk('R23. Borrar keyframe actual', R.kfDel)
chk('R24. Reproducir recorrido N: elige el 2 y lo reproduce (corte)', R.goto2 < 0.5 and 'rt=Recorrido%202 ' in R.stGoto and 'rt_i=2 ' in R.stGoto, (R.goto2, R.stGoto[-120:]))
chk('R25. recorrido N que no existe: no hace nada', R.goto9 < 0.01, R.goto9)
el, hl = R.el, R.hl
chk('R26. v0.43.0: elegir keyframe siguiente cambia el elegido (2, luego da la vuelta al 1) sin mover la camara', 'rt_cur=2' in R.selA and 'rt_cur=1' in R.selB and R.selStill < 0.01, (R.selA[-60:], R.selB[-60:], R.selStill))
chk('R27. tomar el keyframe elegido lleva la camara a el; dos veces seguidas, sin viaje', R.take < 0.5 and R.takeCut < 0.5, (R.take, R.takeCut))
chk('R28. el estado lleva los recorridos anterior y siguiente (lo que elegirian las flechas)', 'rt_prev=Recorrido%202' in R.stNames and 'rt_next=Recorrido%202' in R.stNames, R.stNames[-120:])
chk('R29. v0.44.0: mas deprisa / mas despacio cambia la velocidad del tramo al keyframe elegido (400 -> 500 -> 300) y el estado la dice', R.spdA == 500 and R.spdB == 300 and R.spd1 == 400
    and 'rt_spd=500' in R.stSpdA and 'rt_spd=300' in R.stSpdB, (R.spdA, R.spdB, R.spd1, R.stSpdB[-40:]))
chk('R30. v0.45.0: ir al recorrido 2, keyframe 1 (dos veces = corte): lo elige, deja la camara en su keyframe 1 sin reproducirlo y Play lo reproduce',
    R.rgCam < 0.5 and R.rgStill < 0.5 and 'rt_i=2' in R.rgSt and 'rt_cur=1' in R.rgSt and 'rt_play=0' in R.rgSt and 'rt_i=2' in R.rgPlay and 'rt_play=1' in R.rgPlay,
    (R.rgCam, R.rgStill, R.rgSt[-200:], R.rgPlay[-200:]))
chk('R31. ir a un keyframe que no existe elige el recorrido igual; a un recorrido que no existe no cambia nada', 'rt_i=1' in R.rgBadK and 'rt_i=1' in R.rgBadR,
    (R.rgBadK[-120:], R.rgBadR[-120:]))
def sv(t, k):
    m = re.search(r'(?:^| )%s=(\S*)' % k, t); return m.group(1) if m else None
chk('R32. v0.46.0: la curva de un recorrido largo (31 keyframes) se hace a trozos, en varios fotogramas, y el estado sale con su duracion al terminar',
    R.lzIdle and sv(R.lzSt0, 'rt_keys') == '30' and 5 <= R.lzFrames <= 80 and R.lzIdle1 and sv(R.lzSt1, 'rt_keys') == '31' and float(sv(R.lzSt1, 'rt_len') or 0) > 10,
    (R.lzIdle, R.lzFrames, R.lzIdle1, sv(R.lzSt0, 'rt_keys'), sv(R.lzSt1, 'rt_keys'), sv(R.lzSt1, 'rt_len')))
chk('R33. si se pulsa Play con la curva a medias, se termina en el acto y el recorrido se reproduce',
    R.lzPend and R.lzPlay and R.lzIdle2 and sv(R.lzSt2, 'rt_play') == '1' and sv(R.lzSt2, 'rt_keys') == '32', (R.lzPend, R.lzPlay, R.lzIdle2, sv(R.lzSt2, 'rt_play'), sv(R.lzSt2, 'rt_keys')))
chk('R17. sin errores', 'ERROR' not in el and 'ERROR' not in hl, (re.findall(r'ERROR[^\n]*', el + hl) or [''])[0])
shutil.rmtree(DIR, ignore_errors=True)
