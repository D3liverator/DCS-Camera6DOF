# v0.31.0: con el nivelado (alabeo), la camara cruza la vertical como un cabezal de tripode, en la camara libre (y la orbita libre,
# que usa el mismo codigo) y en onboard. Empujando el cabeceo hacia abajo: pasa la vertical, da media vuelta suave (en el tiempo del
# nivelado, level.smoothing) y sigue hacia el otro lado. Antes, en la camara libre, se quedaba clavada en la vertical (el cabeceo se
# invertia tras la media vuelta) y en onboard la media vuelta era de golpe. Ademas: con el nivelado, el giro a los lados es alrededor
# de la vertical del mundo (mirando hacia abajo gira la imagen sobre su centro).
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile
from lupa.lua51 import LuaRuntime
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
T = os.path.dirname(os.path.abspath(__file__))
def run(view):
    DIR = tempfile.mkdtemp(prefix='dcs_vert_') + '/'
    for sub in ('Scripts/Hooks', 'Scripts/Camera6DOF', 'Logs', 'Config'): os.makedirs(DIR + sub, exist_ok=True)
    copy_mod(SRC, DIR)
    lua = LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR = DIR; lua.globals().VIEW = view
    lua.globals().PYMK = lambda p: (os.makedirs(p, exist_ok=True), True)[1]
    lua.execute(open(T + '/harness_net.lua').read()); lua.execute(open(T + '/harness_bm.lua').read())
    lua.execute(r"""
cfgfile("return { level={ toggle=true, roll=true, pitch=false, rate=90, smoothing=0.3 }, smoothing=0, deadzone=0, expo=0, speed={ move=10, turn=60 }, "..
  "device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, "..
  "axes={ forward={src='JOY_Y'}, pan={src='JOY_RX'}, tilt={src='JOY_RZ'}, roll={src='JOY_RY'}, up={src='JOY_Z'}, right={src='JOY_X'} }, "..
  "bookmarks={duration=1}, view_transition={duration=1, duration_long=1, max_distance=20000}, "..
  "chase={ toggle=true, distance=60, elevation=10, azimuth=180, frame='heading', lag=0, stabilize=0, predict=true, orbit_rate=60, zoom_rate=1, min_distance=10, max_distance=3000, onboard_speed=5, onboard_turn=60 } }")
local W=newWorld(); W.obj.vel={x=0,y=0,z=0}; W.obj.dh=0
local o0=W.obj.pos
local function model() return math.floor(W.T*1000+1e-6)/1000 end
W.env.LoGetModelTime=model; LoGetModelTime=model
local P={x=o0.x, y=o0.y+600, z=o0.z+200}
local function world() local Rr={x=0,y=0,z=1}
  return {[201]={Name='A-10A',GroupName='#1 - Uno',UnitName='#1 - Uno-1',Type={level1=1,level2=1},Position=P,Heading=0,Pitch=0,Bank=0,
    PositionAsMatrix={x={x=1,y=0,z=0},y={x=0,y=1,z=1},z={x=0,y=0,z=0},p=P}}} end
W.env.LoGetWorldObjects=world; LoGetWorldObjects=world
W.env.LoGetObjectById=function(id) return world()[id] end; LoGetObjectById=W.env.LoGetObjectById
W.freecam(); W.frame(200)
W.cam={p={x=P.x-200,y=P.y+20,z=P.z},x={x=1,y=0,z=0},y={x=0,y=1,z=0},z={x=0,y=0,z=1}}
local function send(f, op) BUS.send(47713, string.format('C6R1 %d %s %s', os.time()*1000, f, op or 'tap')) end
if VIEW=='onboard' then send('view_object'); W.frame(300) end
send('level', 'on'); W.frame(60)
R0={dist=math.sqrt(dot({x=W.cam.p.x-P.x,y=W.cam.p.y-P.y,z=W.cam.p.z-P.z},{x=W.cam.p.x-P.x,y=W.cam.p.y-P.y,z=W.cam.p.z-P.z}))}
local function pitch() return math.deg(math.asin(math.max(-1, math.min(1, W.cam.x.y)))) end
local function roll()
  local F=W.cam.x; local d=F.y; local Ut={x=-F.x*d, y=1-F.y*d, z=-F.z*d}; local n=math.sqrt(dot(Ut,Ut))
  if n<1e-6 then return 0 end Ut={x=Ut.x/n,y=Ut.y/n,z=Ut.z/n}
  return math.deg(math.atan2(dot(cross(Ut,W.cam.y),F), dot(Ut,W.cam.y))) end
local function hx() return W.cam.x.x end                 -- componente hacia el morro (+x) de la direccion de la camara
local function ang(a,b) return math.deg(math.acos(math.max(-1,math.min(1,dot(a,b))))) end
R={dist=R0.dist}
R.p0, R.h0 = pitch(), hx()
-- 1) empujar hacia abajo sin soltar, 2,5 s (150 grados: pasa la vertical y acaba mirando hacia atras, 30 grados por debajo del horizonte)
W.axis('JOY_RZ', -1)
local minP, tCross, tFlat, maxJump, prevU = 90, nil, nil, 0, {x=W.cam.y.x,y=W.cam.y.y,z=W.cam.y.z}
local s0 = R.h0 >= 0 and 1 or -1
for i=1,150 do
  W.frame(1); local p=pitch()
  if p<minP then minP=p end
  if not tCross and hx()*s0<-0.01 then tCross=i end
  if tCross and not tFlat and math.abs(roll())<2 then tFlat=i end
  local U={x=W.cam.y.x,y=W.cam.y.y,z=W.cam.y.z}; local j=ang(U,prevU); if j>maxJump then maxJump=j end; prevU=U
end
R.minP, R.pEnd, R.hEnd, R.rollEnd = minP, pitch(), hx(), roll()
R.flipT = (tCross and tFlat) and (tFlat-tCross)/60 or -1
R.maxJump = maxJump
-- 2) soltar: la camara se queda donde esta (sin vaiven)
W.axis('JOY_RZ', 0); W.frame(30); local p1=pitch(); W.frame(60); R.still=math.abs(pitch()-p1); R.rollStill=roll()
-- 3) volver a empujar hacia abajo: va hacia abajo en la imagen
local p2=pitch(); W.axis('JOY_RZ', -1); W.frame(15); R.down2=pitch()-p2; W.axis('JOY_RZ', 0); W.frame(30)
-- 4) casi en la vertical (bajando hasta -88) y girar a los lados
W.axis('JOY_RZ', -1); for i=1,400 do W.frame(1); if pitch()<-88 then break end end; W.axis('JOY_RZ', 0); W.frame(30)
local p3, F3 = pitch(), {x=W.cam.x.x,y=W.cam.x.y,z=W.cam.x.z}
W.axis('JOY_RX', 1); W.frame(60); W.axis('JOY_RX', 0); W.frame(30)
local Fh0=math.atan2(F3.z,F3.x); local Fh1=math.atan2(W.cam.x.z,W.cam.x.x)
R.panP, R.panRoll = pitch()-p3, roll()
R.panHead = math.deg(math.abs(Fh1-Fh0)); if R.panHead>180 then R.panHead=360-R.panHead end
""")
    R = lua.globals().R
    shutil.rmtree(DIR, ignore_errors=True)
    return {k: R[k] for k in R}
res = []
def chk(n, ok, i=''):
    res.append(ok); print(('PASS ' if ok else 'FAIL ') + n + (' | ' + str(i) if i != '' else ''))
r = lambda x: round(x, 2)
for view, name in (('free', 'camara libre'), ('onboard', 'onboard')):
    R = run(view)
    print('== ' + name, 'distancia al avion', round(R['dist'], 1))
    chk('V1. %s: empujando hacia abajo cruza la vertical y sigue (no se queda en ella): acaba mirando hacia atras y sube' % name,
        R['minP'] < -85 and R['hEnd'] * R['h0'] < 0 and -40 < R['pEnd'] < -20, (r(R['h0']), r(R['minP']), r(R['pEnd']), r(R['hEnd'])))
    chk('V2. %s: la media vuelta es suave (el horizonte no gira mas de 10 grados en un fotograma; antes, 180 de golpe) y dura lo del nivelado (0,3-1,2 s)' % name,
        R['maxJump'] < 10 and 0.3 <= R['flipT'] < 1.2, (r(R['maxJump']), r(R['flipT'])))
    chk('V3. %s: tras la media vuelta el horizonte queda recto' % name, abs(R['rollStill']) < 0.5, r(R['rollStill']))
    chk('V4. %s: al soltar el eje la camara se queda quieta (sin vaiven) y recta' % name, R['still'] < 0.5 and abs(R['rollStill']) < 1, (r(R['still']), r(R['rollStill'])))
    chk('V5. %s: al volver a empujar hacia abajo, va hacia abajo en la imagen' % name, R['down2'] < -2, r(R['down2']))
    chk('V6. %s: casi en la vertical, girar a los lados gira la imagen sobre su centro (cabeceo y horizonte quietos)' % name,
        abs(R['panP']) < 1 and abs(R['panRoll']) < 1.5 and R['panHead'] > 20, (r(R['panP']), r(R['panRoll']), r(R['panHead'])))
print('%d / %d' % (sum(res), len(res)))
