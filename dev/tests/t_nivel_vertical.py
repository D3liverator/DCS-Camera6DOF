# v0.31.2: cerca de la vertical el nivelado se suspende (level.vertical_off = 88,5 grados de cabeceo, arriba o abajo) y vuelve a
# actuar por debajo de level.vertical_on (80), por el lado que sea (propuesta del usuario; sustituye al «cabezal de tripode» de la
# v0.31.0, que mantenia el sentido del cabeceo al cruzar y en DCS iba erratico). En la zona la camara va como sin nivelar: cruza la
# vertical sin saltos y, al salir, el nivelado la endereza (media vuelta si cruzo). Camara libre (y orbita libre, mismo codigo), con
# el eje y con el seguimiento de un avion que pasa por encima, y onboard.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile
from lupa.lua51 import LuaRuntime
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
T = os.path.dirname(os.path.abspath(__file__))
LUA = r"""
cfgfile("return { level={ toggle=true, roll=true, pitch=false, rate=90, smoothing=0.3"..(LEVEL or "").." }, smoothing=0, deadzone=0, expo=0, speed={ move=10, turn=60 }, "..
  "device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, "..
  "axes={ forward={src='JOY_Y'}, pan={src='JOY_RX'}, tilt={src='JOY_RZ'}, roll={src='JOY_RY'}, up={src='JOY_Z'}, right={src='JOY_X'} }, "..
  "bookmarks={duration=1}, view_transition={duration=1, duration_long=1, max_distance=20000}, "..
  "track={ toggle=true, radius=150, smoothing=0.3, rate=120, lead=0, offset_max=10, offset_return=1, stabilize=0, approach=0, switch_margin=20, hop_hold=0, compensate=100, offset_frame=0 }, "..
  "chase={ toggle=true, distance=60, elevation=10, azimuth=180, frame='heading', lag=0, stabilize=0, predict=true, orbit_rate=60, zoom_rate=1, min_distance=10, max_distance=3000, onboard_speed=5, onboard_turn=60 } }")
local W=newWorld(); W.obj.vel={x=0,y=0,z=0}; W.obj.dh=0
local o0=W.obj.pos
local function model() return math.floor(W.T*1000+1e-6)/1000 end
W.env.LoGetModelTime=model; LoGetModelTime=model
local P={x=o0.x, y=o0.y+600, z=o0.z+200}
local V={x=0,y=0,z=0}
local function world() return {[201]={Name='A-10A',GroupName='#1 - Uno',UnitName='#1 - Uno-1',Type={level1=1,level2=1},Position=P,Heading=0,Pitch=0,Bank=0,
    PositionAsMatrix={x={x=1,y=0,z=0},y={x=0,y=1,z=1},z={x=0,y=0,z=0},p=P}}} end
W.env.LoGetWorldObjects=world; LoGetWorldObjects=world
W.env.LoGetObjectById=function(id) return world()[id] end; LoGetObjectById=W.env.LoGetObjectById
W.freecam(); W.frame(200)
W.cam={p={x=P.x-200,y=P.y+20,z=P.z},x={x=1,y=0,z=0},y={x=0,y=1,z=0},z={x=0,y=0,z=1}}
local function send(f, op) BUS.send(47713, string.format('C6R1 %d %s %s', os.time()*1000, f, op or 'tap')) end
if VIEW=='onboard' then send('view_object'); W.frame(300) end
send('level', 'on'); W.frame(60)
local function pitch() return math.deg(math.asin(math.max(-1, math.min(1, W.cam.x.y)))) end
local function roll()
  local F=W.cam.x; local d=F.y; local Ut={x=-F.x*d, y=1-F.y*d, z=-F.z*d}; local n=math.sqrt(dot(Ut,Ut))
  if n<1e-6 then return 0 end Ut={x=Ut.x/n,y=Ut.y/n,z=Ut.z/n}
  return math.deg(math.atan2(dot(cross(Ut,W.cam.y),F), dot(Ut,W.cam.y))) end
local function ang(a,b) return math.deg(math.acos(math.max(-1,math.min(1,dot(a,b))))) end
local function cp(v) return {x=v.x,y=v.y,z=v.z} end
-- giro de la imagen en un fotograma: lo que gira la camara entera (angulo del giro entre dos poses)
local prev
local function spin()
  local F,U=W.cam.x,W.cam.y; local Rr=cross(F,U); local s=0
  if prev then
    local tr = dot(F,prev.F)+dot(U,prev.U)+dot(Rr,prev.R)
    s = math.deg(math.acos(math.max(-1,math.min(1,(tr-1)/2))))
  end
  prev={F=cp(F),U=cp(U),R=cp(Rr)}; return s
end
R={}
local maxS=0
local function run(n, fn) for i=1,n do
    if V.x~=0 or V.z~=0 then P={x=P.x+V.x/60,y=P.y,z=P.z+V.z/60} end
    W.frame(1); local s=spin(); if s>maxS then maxS=s end; if fn then fn(i) end end end
spin()
local h0=W.cam.x.x
if SC=='cruzar' then
  -- empujar hacia abajo 2,5 s sin soltar (150 grados): cruza la vertical
  W.axis('JOY_RZ', -1); local minP=90
  run(PUSH, function() local p=pitch(); if p<minP then minP=p end end)
  R.minP, R.pEnd, R.hEnd, R.h0, R.rollPush = minP, pitch(), W.cam.x.x, h0, roll()
  W.axis('JOY_RZ', 0); local tl; run(300, function(i) if not tl and math.abs(roll())<1 then tl=i/60 end end)
  R.tLevel, R.rollEnd, R.maxSpin = tl or -1, roll(), maxS
  local p1=pitch(); run(60); R.still=math.abs(pitch()-p1)
  local p2=pitch(); W.axis('JOY_RZ', -1); run(15); R.down2=pitch()-p2
elseif SC=='girar' then
  W.axis('JOY_RZ', -1); for i=1,400 do run(1); if pitch()<-89.3 then break end end; W.axis('JOY_RZ', 0); run(30)
  R.p0=pitch(); maxS=0
  W.axis('JOY_RX', 1); run(8); W.axis('JOY_RX', 0); R.pPan=pitch(); R.spinPan=maxS       -- 8 grados a un lado, dentro de la zona
  run(30); maxS=0
  W.axis('JOY_RX', 1); run(60); W.axis('JOY_RX', 0); R.pOut=pitch(); run(240); R.spinOut=maxS; R.rollEnd=roll(); R.pEnd=pitch()
elseif SC=='volver' then
  W.axis('JOY_RZ', -1); for i=1,400 do run(1); if pitch()<-89 then break end end
  W.axis('JOY_RZ', 1); maxS=0; run(40); W.axis('JOY_RZ', 0); run(120)
  R.pEnd, R.rollEnd, R.maxSpin, R.hEnd, R.h0 = pitch(), roll(), maxS, W.cam.x.x, h0
elseif SC=='sobre' or SC=='cerca' then
  -- seguimiento: el avion pasa por encima de la camara (justo encima / a 4 grados de la vertical)
  local c=W.cam.p
  P={x=c.x-600, y=c.y+300, z=c.z+(SC=='cerca' and 21 or 0)}; V={x=120,y=0,z=0}
  send('track','on'); run(120); maxS=0
  local maxErr, maxP = 0, 0
  run(600, function() local d={x=P.x-W.cam.p.x,y=P.y-W.cam.p.y,z=P.z-W.cam.p.z}; local n=math.sqrt(dot(d,d)); d={x=d.x/n,y=d.y/n,z=d.z/n}
     local e=ang(d,W.cam.x); if e>maxErr then maxErr=e end; if pitch()>maxP then maxP=pitch() end end)
  R.maxSpin, R.maxErr, R.maxP, R.rollEnd, R.pEnd = maxS, maxErr, maxP, roll(), pitch()
end
"""
def run(view, sc, level='', push=150):
    DIR = tempfile.mkdtemp(prefix='dcs_vert_') + '/'
    for sub in ('Scripts/Hooks', 'Scripts/Camera6DOF', 'Logs', 'Config'): os.makedirs(DIR + sub, exist_ok=True)
    copy_mod(SRC, DIR)
    lua = LuaRuntime(unpack_returned_tuples=True); g = lua.globals(); g.DIR = DIR; g.VIEW = view; g.SC = sc; g.LEVEL = level; g.PUSH = push
    g.PYMK = lambda p: (os.makedirs(p, exist_ok=True), True)[1]
    lua.execute(open(T + '/harness_net.lua').read()); lua.execute(open(T + '/harness_bm.lua').read())
    lua.execute(LUA)
    R = g.R; shutil.rmtree(DIR, ignore_errors=True)
    return {k: (round(R[k], 2) if isinstance(R[k], float) else R[k]) for k in R}
res = []
def chk(n, ok, i=''):
    res.append(ok); print(('PASS ' if ok else 'FAIL ') + n + (' | ' + str(i) if i != '' else ''))
# (giro = lo que gira la camara entera en un fotograma, en grados; los ejes dan 1 por fotograma y el nivelado 1,5)
for view, name, push, jump, tmax in (('free', 'camara libre', 150, 3, 4), ('onboard', 'onboard', 112, 10, 1.5)):
    R = run(view, 'cruzar', push=push)
    chk('V1. %s: empujando el cabeceo hacia abajo cruza la vertical y sigue por el otro lado, sin saltos' % name,
        R['minP'] < -89.5 and R['hEnd'] * R['h0'] < 0 and R['maxSpin'] < jump, R)
    chk('V2. %s: al salir de la zona (80 grados) el nivelado la endereza: media vuelta suave y horizonte recto' % name,
        abs(R['rollEnd']) < 0.5 and 0 <= R['tLevel'] < tmax, (R['rollPush'], R['tLevel'], R['rollEnd']))
    chk('V3. %s: al soltar se queda quieta y, ya nivelada, abajo vuelve a ser abajo' % name, R['still'] < 0.5 and R['down2'] < -2, (R['still'], R['down2']))
    R = run(view, 'girar')
    chk('V4. %s: en la zona, girar a los lados mueve la vista sin hacer girar la imagen; al salir de ella queda nivelada' % name,
        R['spinPan'] < 1.1 and R['pPan'] > -85 and abs(R['rollEnd']) < 0.5 and R['spinOut'] < jump, R)
    R = run(view, 'volver')
    chk('V5. %s: entrar en la zona y volver por el mismo lado: nivelada, sin saltos' % name,
        R['hEnd'] * R['h0'] > 0 and abs(R['rollEnd']) < 0.5 and R['maxSpin'] < 1.5 and abs(R['pEnd'] + 49) < 1, R)
R = run('free', 'sobre')
chk('V6. seguimiento, el avion pasa justo por encima: lo sigue sin saltos, cruza la vertical y acaba nivelada', R['maxP'] > 88.5 and R['maxSpin'] < 3 and R['maxErr'] < 6 and abs(R['rollEnd']) < 0.5, R)
A = run('free', 'cerca'); B = run('free', 'cerca', level=', vertical_off=80, vertical_on=70')
chk('V7. seguimiento, el avion pasa a 4 grados de la vertical (fuera de la zona): la imagen gira deprisa (es lo que pide el horizonte recto); con la zona mas ancha (level.vertical_off = 80, vertical_on = 70), no',
    A['maxSpin'] > 4 and B['maxSpin'] < 3 and abs(B['rollEnd']) < 0.5 and B['maxErr'] < 6, (A, B))
C = run('free', 'cruzar', level=', vertical_off=90')
chk('V8. level.vertical_off = 90: el nivelado no se suspende nunca', C['hEnd'] * C['h0'] > 0 or abs(C['rollPush']) < 1, C)
print('%d / %d' % (sum(res), len(res)))
