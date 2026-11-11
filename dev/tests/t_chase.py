# v0.8.0: vista de avion propia en F11 (chase.lua): seguir al avion, orbitar con los ejes, grupo siguiente / anterior y lider, y se apaga con un marcador o al salir de F11
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile
from lupa.lua51 import LuaRuntime
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
DIR = tempfile.mkdtemp(prefix='dcs_chase_') + '/'
for sub in ('Scripts/Hooks', 'Scripts/Camera6DOF', 'Logs', 'Config'): os.makedirs(DIR + sub, exist_ok=True)
for rel in ('Scripts/Hooks/Camera6DOF-hook.lua', 'Scripts/Camera6DOF/shared.lua', 'Scripts/Camera6DOF/export.lua', 'Scripts/Camera6DOF/link.lua','Scripts/Camera6DOF/vec.lua','Scripts/Camera6DOF/views.lua','Scripts/Camera6DOF/freecam.lua','Scripts/Camera6DOF/director.lua','Scripts/Camera6DOF/recorder.lua','Scripts/Camera6DOF/chase.lua', 'Scripts/Camera6DOF/control.lua', 'Scripts/Camera6DOF/motion.lua','Scripts/Camera6DOF/hook_input.lua','Scripts/Camera6DOF/hook_instance.lua','Scripts/Camera6DOF/hook_zoom.lua','Scripts/Camera6DOF/hook_viewcmd.lua','Scripts/Camera6DOF/hook_remote.lua', 'Scripts/Camera6DOF/hook_camera.lua', 'Scripts/Camera6DOF/hook_probe.lua', 'Scripts/Camera6DOF/hook_engine.lua','Scripts/Camera6DOF/bm_files.lua','Scripts/Camera6DOF/bm_world.lua','Scripts/Camera6DOF/bm_track.lua','Scripts/Camera6DOF/bm_groups.lua',
            'Scripts/Camera6DOF/bookmarks.lua', 'Scripts/Camera6DOF/switch_instance.ps1'):
    shutil.copy(SRC + rel, DIR + rel)
lua = LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR = DIR
lua.globals().PYMK = lambda p: (os.makedirs(p, exist_ok=True), True)[1]
T = os.path.dirname(os.path.abspath(__file__))
lua.execute(open(T + '/harness_net.lua').read()); lua.execute(open(T + '/harness_bm.lua').read())
lua.execute(r"""
local function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
local function dist(a,b) local d={x=a.x-b.x,y=a.y-b.y,z=a.z-b.z}; return math.sqrt(dot(d,d)) end
cfgfile("return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, "..
  "axes={ forward={src='JOY_Y', invert=false}, pan={src='JOY_RX', invert=false}, tilt={src='JOY_RZ'}, roll={src='JOY_RY'}, up={src='JOY_Z'}, right={src='JOY_X'} }, bookmarks={duration=0.5}, view_transition={duration=1, duration_long=1, max_distance=20000}, "..
  "views={ codes={ f2=8, object=1708, free=158 } }, chase={ toggle=true, distance=60, elevation=10, azimuth=180, frame='heading', lag=0, stabilize=0, orbit_rate=60, zoom_rate=1, min_distance=10, max_distance=3000, from_f2=true } }")
local W=newWorld(); W.obj.vel={x=0,y=0,z=0}; W.obj.dh=0
local o0=W.obj.pos
-- aviones volando hacia +x a 100 m/s: #1 (lider #1-1 y punto #1-2) y #2
local U={ {id=201,g='#1 - Uno',u='#1 - Uno-1',p={x=o0.x,y=o0.y+500,z=o0.z}}, {id=202,g='#1 - Uno',u='#1 - Uno-2',p={x=o0.x-20,y=o0.y+500,z=o0.z+20}},
          {id=203,g='#2 - Dos',u='#2 - Dos-1',p={x=o0.x,y=o0.y+500,z=o0.z+3000}} }
local function pos(e) return {x=e.p.x+100*W.T,y=e.p.y,z=e.p.z} end
local function world() local r={}
  for _,e in ipairs(U) do local p=pos(e); r[e.id]={Name='A-10A',GroupName=e.g,UnitName=e.u,Type={level1=1,level2=1},Position=p,Heading=0,Pitch=0,Bank=0,
    PositionAsMatrix={x={x=1,y=0,z=0},y={x=0,y=1,z=0},z={x=0,y=0,z=1},p=p}} end
  return r end
W.env.LoGetWorldObjects=world; LoGetWorldObjects=world
W.env.LoGetObjectById=function(id) return world()[id] end; LoGetObjectById=W.env.LoGetObjectById
W.freecam(); W.frame(30); local p1=pos(U[1])
do local cp={x=p1.x-800,y=p1.y+50,z=p1.z-300}; local d={x=p1.x-cp.x,y=p1.y-cp.y,z=p1.z-cp.z}; local n=math.sqrt(dot(d,d)); local F={x=d.x/n,y=d.y/n,z=d.z/n}
  local R=cross(F,{x=0,y=1,z=0}); local rn=math.sqrt(dot(R,R)); R={x=R.x/rn,y=R.y/rn,z=R.z/rn}; local Up=cross(R,F)
  W.cam={p=cp,x=F,y=Up,z=cross(F,Up)} end
local function send(f, op) BUS.send(47713, string.format('C6R1 %d %s %s', os.time()*1000, f, op or 'tap')) end
local function looks(id) local e; for _,x in ipairs(U) do if x.id==id then e=x end end; local q=pos(e); local d={x=q.x-W.cam.p.x,y=q.y-W.cam.p.y,z=q.z-W.cam.p.z}; local n=math.sqrt(dot(d,d)); return dot(d,W.cam.x)/n, n end
send('chase'); W.frame(20)
local c0, d0 = looks(201)
W.frame(120)
local c1, d1 = looks(201)
local rel={x=W.cam.p.x-pos(U[1]).x, y=W.cam.p.y-pos(U[1]).y, z=W.cam.p.z-pos(U[1]).z}
local k0=60/math.sqrt(800*800+50*50+300*300)   -- v0.13.0: donde la recta de la camara al avion corta la esfera de 60 m (no detras)
check('C1. vista de avion: viaja suave hasta la esfera de 60 m del lider de #1, en la direccion de la camara (v0.13.0), y lo mira', d0>100 and math.abs(d1-60)<1 and c1>0.999 and math.abs(rel.x+800*k0)<1 and math.abs(rel.y-50*k0)<1 and math.abs(rel.z+300*k0)<1, string.format('%.0f %.1f %.4f (%.1f %.1f %.1f)', d0, d1, c1, rel.x, rel.y, rel.z))
W.frame(60)
local c2, d2 = looks(201)
check('C2. lo sigue mientras vuela (100 m/s)', math.abs(d2-60)<1 and c2>0.999, string.format('%.1f %.4f', d2, c2))
W.axis('JOY_RX', 1); W.frame(90); W.axis('JOY_RX', 0); W.frame(10)
local c3, d3 = looks(201)
local rel3={x=W.cam.p.x-pos(U[1]).x, z=W.cam.p.z-pos(U[1]).z}
check('C3. el eje de giro orbita alrededor del avion (sigue mirandolo y a la misma distancia)', math.abs(d3-60)<1.5 and c3>0.999 and math.abs(rel3.z)>20, string.format('%.1f %.4f z=%.1f', d3, c3, rel3.z))
W.axis('JOY_Y', 1); W.frame(60); W.axis('JOY_Y', 0); W.frame(10)
local c4, d4 = looks(201)
check('C4. el eje adelante acerca la camara', d4 < 40 and d4 >= 10 and c4>0.999, string.format('%.1f', d4))
send('aircraft_next'); W.frame(150)
local c5, d5 = looks(203)
check('C5. avion siguiente: pasa al lider del grupo siguiente (#2) con un viaje suave', c5>0.999 and d5 < 80, string.format('%.4f %.1f', c5, d5))
send('aircraft_prev'); W.frame(150)
local c6 = looks(201)
check('C6. avion anterior: vuelve al lider de #1', c6>0.999, c6)
local st=BUS.sent(47700); st=st[#st] or ''
check('C7. el estado para Touch Portal lleva chase=1 y el grupo', st:find(' chase=1 ',1,true)~=nil and st:find('chase_grp=%231%20-%20Uno',1,true)~=nil, st:match('chase=[^ ]* chase_grp=[^ ]*'))
-- v0.9.4: el boton de la vista de objeto pasa a onboard (camaras fijas en el avion); sus marcadores son los del avion seguido
-- (CameraObject\<tipo>.lua, como la vista de objeto de DCS) y los ejes mueven la camara respecto al avion
local function relA() local q=pos(U[1]); return {x=W.cam.p.x-q.x, y=W.cam.p.y-q.y, z=W.cam.p.z-q.z} end
send('view_object'); W.frame(400)
local r0=relA()
send('bm_save'); W.frame(10)
local bf=slurp(DIR..'Config/View/Bookmarks/CameraObject/A-10A.lua')
W.axis('JOY_Y', 1); W.frame(60); W.axis('JOY_Y', 0); W.frame(30)
local r1=relA()
send('bm_next'); W.frame(200)
local r2=relA()
local el=slurp(DIR..'Logs/Camera6DOF_Export.log'); local hl=slurp(DIR..'Logs/Camera6DOF_Hook.log')
local function d3(a,b) return math.sqrt((a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2) end
check('C8. onboard: guardar marcador lo guarda en los del avion (CameraObject\\A-10A.lua) y la vista sigue encendida', bf:find('edge_pos',1,true)~=nil and not el:find('apagada (marcador',1,true) and el:find('modo onboard',1,true)~=nil, bf:sub(1,200))
check('C8b. onboard: tras mover la camara con el eje, marcador siguiente vuelve a esa camara respecto al avion (que sigue volando)', d3(r1,r0)>3 and d3(r2,r0)<0.05, string.format('%.1f %.3f', d3(r1,r0), d3(r2,r0)))
send('view_f2'); W.frame(200)
W.frame(60)
send('view_free'); W.frame(5)
do local q=pos(U[3]); local cp={x=q.x-300,y=q.y,z=q.z}; W.cam={p=cp,x={x=1,y=0,z=0},y={x=0,y=1,z=0},z={x=0,y=0,z=1}} end; W.frame(10)
local function nAct() local n=0; for _ in slurp(DIR..'Logs/Camera6DOF_Export.log'):gmatch('ACTIVADA:') do n=n+1 end; return n end
local n0=nAct()
send('chase'); W.frame(60)
local okOn = nAct() > n0
W.leave(); W.frame(30)
el=slurp(DIR..'Logs/Camera6DOF_Export.log')
check('C9. salir de F11 la apaga', okOn and el:find('apagada (',1,true)~=nil and el:sub(-2000):find('apagada',1,true)~=nil, el:sub(-600))
check('C10. el director anota quien lleva la camara', el:find('camara: vista de avion',1,true)~=nil)
-- C12 (v0.8.1, chase.from_f2): en F2, avion siguiente pasa a F11 con la vista de avion sobre el lider del grupo siguiente
do local q=pos(U[1]); W.cam={p={x=q.x-40,y=q.y+5,z=q.z},x={x=1,y=0,z=0},y={x=0,y=1,z=0},z={x=0,y=0,z=1}} end
W.frame(90)
W.cmds={}
send('aircraft_next'); W.frame(3)
local pressedF11=false; for _,c in ipairs(W.cmds) do if c.c==158 then pressedF11=true end end
W.freecam(); W.frame(150)
local c12, d12 = looks(203)
el=slurp(DIR..'Logs/Camera6DOF_Export.log')
check('C12. fuera de F11: pulsa F11 y la vista de avion sigue al lider de #2 (sin pulsar F2 en bucle)', pressedF11 and c12>0.999 and math.abs(d12-60)<2 and el:find('desde fuera de F11 (siguiente)',1,true)~=nil, string.format('%s %.4f %.1f', tostring(pressedF11), c12, d12))
hl=slurp(DIR..'Logs/Camera6DOF_Hook.log'); el=slurp(DIR..'Logs/Camera6DOF_Export.log')
check('C11. sin errores', not el:find('ERROR') and not hl:find('ERROR'), (el..hl):match('ERROR[^\n]*'))
""")
shutil.rmtree(DIR, ignore_errors=True)
