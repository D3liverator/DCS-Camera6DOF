# Enfoque a un punto elegido (dof.lua, v0.35.0): LensDOF da la distancia de lo que hay en el centro de la imagen (pick / picked) y
# el punto se sigue: en los ejes del avion mas proximo (va con el aunque gire y se desplace) o fijo en el mundo. Se suelta con
# dof_auto o con la tecla de LensDOF.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile
from lupa.lua51 import LuaRuntime
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
DIR = tempfile.mkdtemp(prefix='dcs_dofpt_') + '/'
for sub in ('Scripts/Hooks', 'Scripts/Camera6DOF', 'Logs', 'Config'): os.makedirs(DIR + sub, exist_ok=True)
copy_mod(SRC, DIR)
lua = LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR = DIR
lua.globals().PYMK = lambda p: (os.makedirs(p, exist_ok=True), True)[1]
T = os.path.dirname(os.path.abspath(__file__))
lua.execute(open(T + '/harness_net.lua').read()); lua.execute(open(T + '/harness_bm.lua').read())
lua.execute(r"""
local function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
cfgfile("return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, "..
  "axes={ forward={src='JOY_Y', invert=false}, pan={src='JOY_RX', invert=false}, tilt={src='JOY_RZ'}, roll={src='JOY_RY'}, up={src='JOY_Z'}, right={src='JOY_X'} }, bookmarks={duration=0.5}, view_transition={duration=1, duration_long=1, max_distance=20000}, "..
  "views={ codes={ f2=8, object=1708, free=158 } }, track={button={src='JOY_BTN6'},toggle=true,radius=300,smoothing=0.2,rate=180}, "..
  "chase={ toggle=true, distance=60, elevation=10, azimuth=180, frame='heading', lag=0, stabilize=0, orbit_rate=60, zoom_rate=1, min_distance=10, max_distance=3000, from_f2=true } }")
local W=newWorld(); W.obj.vel={x=0,y=0,z=0}; W.obj.dh=0
local o0=W.obj.pos
-- dos aviones que avanzan a 60 m/s y giran (guinada) a 0,3 rad/s: un punto suyo se mueve con ellos
local U={ {id=201,g='#1 - Uno',u='#1 - Uno-1',p={x=o0.x,y=o0.y+500,z=o0.z}}, {id=202,g='#1 - Uno',u='#1 - Uno-2',p={x=o0.x-300,y=o0.y+500,z=o0.z+300}} }
local function pos(e,t) t=t or W.T; return {x=e.p.x+60*t,y=e.p.y,z=e.p.z} end
local function axes(t) local a=0.3*(t or W.T); local X={x=math.cos(a),y=0,z=math.sin(a)}; local Y={x=0,y=1,z=0}; return X,Y,cross(X,Y) end
local function world() local r={}
  local X,Y,Z=axes()
  for _,e in ipairs(U) do local p=pos(e); r[e.id]={Name='A-10A',GroupName=e.g,UnitName=e.u,Type={level1=1,level2=1},Position=p,Heading=0,Pitch=0,Bank=0,
    PositionAsMatrix={x=X,y=Y,z=Z,p=p}} end
  return r end
W.env.LoGetWorldObjects=world; LoGetWorldObjects=world
W.env.LoGetObjectById=function(id) return world()[id] end; LoGetObjectById=W.env.LoGetObjectById
local function send(f, op) BUS.send(47713, string.format('C6R1 %d %s %s', os.time()*1000, f, op or 'tap')) end
local function state() send('ping'); W.frame(20); local st=BUS.sent(47700); return st[#st] or '' end

-- LensDOF de prueba con el punto del centro
local LD={ calls={}, osdT={}, seq=0, rel=0, dist=0, picks=0, run=true }
LensDOF={ version='0.11.0',
  focus=function(d) LD.calls[#LD.calls+1]={t=W.T,d=d} end,
  set=function() return true end, profile=function() return 'Moderno' end, profiles=function() return {'Moderno'} end,
  osd=function(t) LD.osdT[#LD.osdT+1]=t; return true end, aperture=function() return 2 end,
  pick=function() LD.picks=LD.picks+1; return LD.run end,
  picked=function() return LD.seq, LD.dist, LD.rel end,
  info=function() return {version='0.11.0',enabled=true,profile='Moderno',fnumber=2,fopen=1.4,focus=123,source='externo',
    focus_external=true,focus_mode=1,osd=true,transition=1,fov=20,sensor_mm=36} end }
local function lastOsd() return LD.osdT[#LD.osdT] or '' end
local function lastD() local c=LD.calls[#LD.calls]; return c and c.d or nil end

-- camara libre quieta que mira a un punto a 6 m del centro del avion #1-1 (su punta de ala), desde 250 m
W.freecam(); W.frame(30)
local function aim(cp, Q) local d={x=Q.x-cp.x,y=Q.y-cp.y,z=Q.z-cp.z}; local n=math.sqrt(dot(d,d)); local F={x=d.x/n,y=d.y/n,z=d.z/n}
  local R=cross(F,{x=0,y=1,z=0}); local rn=math.sqrt(dot(R,R)); R={x=R.x/rn,y=R.y/rn,z=R.z/rn}; local Up=cross(R,F)
  W.cam={p=cp,x=F,y=Up,z=cross(F,Up)}; return n end
local L0={x=2,y=1,z=15}                                  -- el punto, en ejes del avion
local function ptWorld(e,t) local X,Y,Z=axes(t); local p=pos(e,t)
  return {x=p.x+X.x*L0.x+Y.x*L0.y+Z.x*L0.z, y=p.y+X.y*L0.x+Y.y*L0.y+Z.y*L0.z, z=p.z+X.z*L0.x+Y.z*L0.y+Z.z*L0.z} end
local cp={x=pos(U[1]).x-200,y=pos(U[1]).y+30,z=pos(U[1]).z-150}
local d0=aim(cp, ptWorld(U[1]))
W.frame(20)
check('P1. sin pedir nada: ni enfoque ni peticiones a LensDOF', #LD.calls==0 and LD.picks==0, #LD.calls)

send('dof_point_take'); W.frame(5)
check('P2. el boton pide a LensDOF la distancia del centro', LD.picks==1 and #LD.calls==0, LD.picks)
-- LensDOF contesta unos fotogramas despues: lo que hay en el centro esta a d0 m. La camara no se ha movido
aim(cp, ptWorld(U[1])); local dNow=dot({x=ptWorld(U[1]).x-cp.x,y=ptWorld(U[1]).y-cp.y,z=ptWorld(U[1]).z-cp.z}, W.cam.x)
LD.dist=dNow; LD.seq=LD.seq+1
W.frame(2)
check('P3. al llegar el punto empieza a mandar enfoque y lo avisa', #LD.calls>0 and lastOsd():find('Foco: punto en #1 - Uno-1',1,true)~=nil, lastOsd())
local st=state()
check('P4. estado: el objetivo es el punto en ese avion', (st:match('dof_tgt=[^ ]*') or ''):find('Punto%20en%20',1,true)~=nil, st:match('dof_tgt=[^ ]*'))
-- 3 s despues (transicion de 1 s ya hecha): el avion ha avanzado 180 m y ha girado; el enfoque va con SU punto
-- (margen de 1,5 m: la distancia de LensDOF llega 2 fotogramas despues de medirse y el avion ha avanzado 2 m entre tanto)
W.frame(180)
local tC=LD.calls[#LD.calls].t          -- la hora del fotograma en que se mando (el arnes avanza el reloj despues)
local Q=ptWorld(U[1],tC); local exp=dot({x=Q.x-cp.x,y=Q.y-cp.y,z=Q.z-cp.z}, W.cam.x)
local ctr=pos(U[1],tC); local expC=dot({x=ctr.x-cp.x,y=ctr.y-cp.y,z=ctr.z-cp.z}, W.cam.x)
check('P5. sigue el punto en los ejes del avion (no el centro del avion ni la distancia de antes)', lastD() and math.abs(lastD()-exp)<1.5 and math.abs(lastD()-expC)>4 and math.abs(exp-dNow)>20,
  string.format('manda %.2f; el punto %.2f; el centro %.2f; al tomar %.2f', lastD() or -1, exp, expC, dNow))
st=state()
check('P6. estado: siguiendo', st:find('dof_phase=siguiendo',1,true)~=nil, st:match('dof_phase=[^ ]*'))

-- soltar con la tecla de LensDOF (Ctrl+Mayus+F5): vuelve el automatico y deja de mandar enfoque
LD.rel=LD.rel+1; W.frame(3); local n0=#LD.calls; W.frame(60)
st=state()
check('P7. la tecla de soltar vuelve al enfoque automatico', #LD.calls==n0 and st:find('dof_phase=auto',1,true)~=nil, st:match('dof_phase=[^ ]*'))

-- punto lejos de cualquier avion (el suelo, a 3 km): queda fijo en el mundo; con la tecla de LensDOF (sin boton)
local G={x=cp.x+3000,y=cp.y-400,z=cp.z+500}
local dg=aim(cp, G); LD.dist=dg; LD.seq=LD.seq+1; W.frame(3)
check('P8. punto fijo: sin avion cerca, lo dice', lastOsd():find('Foco: punto fijo',1,true)~=nil, lastOsd())
W.frame(150)
check('P9. punto fijo: con la camara quieta la distancia no cambia aunque los aviones se muevan', lastD() and math.abs(lastD()-dg)<0.01, lastD())
-- la camara retrocede 500 m: el punto sigue donde estaba, 500 m mas lejos
W.cam.p={x=cp.x-500*W.cam.x.x,y=cp.y-500*W.cam.x.y,z=cp.z-500*W.cam.x.z}; W.frame(10)
check('P10. punto fijo: al alejarse la camara 500 m, el enfoque va 500 m mas lejos', lastD() and math.abs(lastD()-(dg+500))<0.5, lastD())
send('dof_auto'); W.frame(5)
W.cam.p=cp

-- cielo: no hay nada en el centro
local nO=#LD.osdT; local nC=#LD.calls
LD.dist=1.0e6; LD.seq=LD.seq+1; W.frame(30)
check('P11. cielo en el centro: no toma ningun punto y lo avisa', #LD.calls==nC and lastOsd()=='Punto: no hay nada en el centro', lastOsd())

-- LensDOF no contesta (efecto que no dibuja): aviso a los 1,5 s
send('dof_point_take'); W.frame(60); local o1=lastOsd(); W.frame(60)
check('P12. sin respuesta de LensDOF: aviso a los 1,5 s, no antes', o1~='Punto: no se ha podido leer la distancia' and lastOsd()=='Punto: no se ha podido leer la distancia', o1..' / '..lastOsd())

-- punto muy cerca de la camara (el casco del piloto, a 0,8 m): tambien vale (el minimo de 2 m es solo para los aviones)
do local a=pos(U[2]); local cq={x=a.x+1,y=a.y+1,z=a.z-3}; aim(cq, {x=cq.x+0.8,y=cq.y,z=cq.z}); W.cam.p=cq end
LD.dist=0.8; LD.seq=LD.seq+1; W.frame(2)
check('P13. punto a 0,8 m de la camara, en el avion de al lado', lastOsd():find('Foco: punto en #1 - Uno-2',1,true)~=nil and lastD() and lastD()>0, lastOsd())
send('dof_auto'); W.frame(5)

-- tomar el foco de un avion suelta el punto
LD.dist=dNow; W.cam.p=cp; aim(cp, ptWorld(U[1])); LD.seq=LD.seq+1; W.frame(3)
send('dof_ac_next'); W.frame(3); send('dof_focus_take'); W.frame(120)
st=state()
check('P14. tomar el foco de un avion sustituye al punto', (st:match('dof_tgt=[^ ]*') or ''):find('Punto',1,true)==nil and st:find('dof_tgt=%231',1,true)~=nil, st:match('dof_tgt=[^ ]*'))
send('dof_auto'); W.frame(5)

-- un LensDOF anterior (sin pick): el boton lo dice y no rompe nada
LensDOF.pick=nil; LensDOF.picked=nil
send('dof_point_take'); W.frame(10)
check('P15. LensDOF anterior a la 0.11.0: aviso', lastOsd():find('hace falta DCS-Depth-of-Field 0.11.0',1,true)~=nil, lastOsd())

local el=slurp(DIR..'Logs/Camera6DOF_Engine.log'); local hl=slurp(DIR..'Logs/Camera6DOF_Hook.log')
check('P16. sin errores', not el:find('ERROR') and not hl:find('ERROR'), (el..hl):match('ERROR[^\n]*'))
""")
shutil.rmtree(DIR, ignore_errors=True)
