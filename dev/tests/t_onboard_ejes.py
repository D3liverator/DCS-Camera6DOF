# v0.25.0: en la vista onboard, la traslacion va en los ejes de la camara tal como se ve (con el nivelado): adelante = hacia donde mira
# la camara, arriba = el arriba de la imagen. Avion quieto, alabeado 60 grados y con el morro 20 grados arriba; la camara se gira de lado
# y se nivela: mover adelante / arriba / derecha va por los ejes de la imagen, no por los del avion.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile
from lupa.lua51 import LuaRuntime
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
T = os.path.dirname(os.path.abspath(__file__))
DIR = tempfile.mkdtemp(prefix='dcs_onb_') + '/'
for sub in ('Scripts/Hooks', 'Scripts/Camera6DOF', 'Logs', 'Config'): os.makedirs(DIR + sub, exist_ok=True)
shutil.copy(SRC + 'Scripts/Hooks/Camera6DOF-hook.lua', DIR + 'Scripts/Hooks/Camera6DOF-hook.lua')
for f in os.listdir(SRC + 'Scripts/Camera6DOF'): shutil.copy(SRC + 'Scripts/Camera6DOF/' + f, DIR + 'Scripts/Camera6DOF/' + f)
lua = LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR = DIR
lua.globals().PYMK = lambda p: (os.makedirs(p, exist_ok=True), True)[1]
lua.execute(open(T + '/harness_net.lua').read()); lua.execute(open(T + '/harness_bm.lua').read())
lua.execute(r"""
local function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
cfgfile("return { level={ toggle=true, roll=true, pitch=false, rate=360, smoothing=0 }, smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, "..
  "axes={ forward={src='JOY_Y', invert=false}, pan={src='JOY_RX', invert=false}, tilt={src='JOY_RZ'}, roll={src='JOY_RY'}, up={src='JOY_Z'}, right={src='JOY_X'} }, "..
  "bookmarks={duration=1}, view_transition={duration=1, duration_long=1, max_distance=20000}, "..
  "chase={ toggle=true, distance=60, elevation=10, azimuth=180, frame='heading', lag=0, stabilize=0, predict=true, orbit_rate=60, zoom_rate=1, min_distance=10, max_distance=3000, onboard_speed=5, onboard_turn=45 } }")
local W=newWorld(); W.obj.vel={x=0,y=0,z=0}; W.obj.dh=0
local o0=W.obj.pos
local function model() return math.floor(W.T*1000+1e-6)/1000 end
W.env.LoGetModelTime=model; LoGetModelTime=model
local function rotv(v,a,th) local c,s=math.cos(th),math.sin(th); local k=dot(a,v)*(1-c); local w=cross(a,v)
  return {x=v.x*c+w.x*s+a.x*k, y=v.y*c+w.y*s+a.y*k, z=v.z*c+w.z*s+a.z*k} end
local function sub(a,b) return {x=a.x-b.x,y=a.y-b.y,z=a.z-b.z} end
local function scale(a,k) return {x=a.x*k,y=a.y*k,z=a.z*k} end
local function unit(a) local n=math.sqrt(dot(a,a)); return scale(a,1/n) end
local function state(id, t)
  if id==201 then
    local F=unit({x=math.cos(math.rad(20)), y=math.sin(math.rad(20)), z=0})
    local Uu=rotv(unit(sub({x=0,y=1,z=0}, scale(F, dot(F,{x=0,y=1,z=0})))), F, math.rad(60))
    return {x=o0.x, y=o0.y+600, z=o0.z+200}, F, Uu, 0, math.rad(60)
  end
  return {x=o0.x+5000, y=o0.y+600, z=o0.z+3000}, {x=1,y=0,z=0}, {x=0,y=1,z=0}, 0, 0
end
local function stateOld(id, t)
  if id==201 then
    local h=math.rad(10)*t; local R=1200
    local p={x=o0.x+R*math.sin(h), y=o0.y+600+20*math.sin(t), z=o0.z-R*math.cos(h)+R}
    local F={x=math.cos(h), y=0, z=math.sin(h)}
    local b=math.rad(60)*math.sin(1.3*t)
    local Uu=rotv({x=0,y=1,z=0}, F, b)
    return p, F, Uu, h, b
  else
    local p={x=o0.x+120*t, y=o0.y+600, z=o0.z+3000}
    return p, {x=1,y=0,z=0}, {x=0,y=1,z=0}, 0, 0
  end
end
local NAMES={[201]={'#1 - Uno','#1 - Uno-1'}, [202]={'#2 - Dos','#2 - Dos-1'}}
local function world() local r={}
  for id,nm in pairs(NAMES) do local p,F,Uu,h,b=state(id, model()); local Rr=cross(F,Uu)
    r[id]={Name='A-10A',GroupName=nm[1],UnitName=nm[2],Type={level1=1,level2=1},Position=p,Heading=h,Pitch=0,Bank=b,
      PositionAsMatrix={x={x=F.x,y=F.y,z=F.y},y={x=Uu.x,y=Uu.y,z=Uu.y},z={x=Rr.x,y=Rr.y,z=Rr.y},p=p}} end
  return r end
W.env.LoGetWorldObjects=world; LoGetWorldObjects=world
W.env.LoGetObjectById=function(id) return world()[id] end; LoGetObjectById=W.env.LoGetObjectById
W.freecam(); W.frame(200)
do local p=state(201, model()); W.cam={p={x=p.x-200,y=p.y+20,z=p.z},x={x=1,y=0,z=0},y={x=0,y=1,z=0},z={x=0,y=0,z=1}} end
local function send(f, op) BUS.send(47713, string.format('C6R1 %d %s %s', os.time()*1000, f, op or 'tap')) end
R={}
send('view_object'); W.frame(300)
-- la camara mira de lado (90 grados a la derecha) y un poco abajo, y se nivela
W.axis('JOY_RX', 1); W.frame(120); W.axis('JOY_RX', 0)
W.axis('JOY_RZ', -0.5); W.frame(20); W.axis('JOY_RZ', 0); W.frame(10)
send('level', 'on'); W.frame(60)
R.roll = math.deg(math.asin(math.max(-1, math.min(1, cross(W.cam.x, W.cam.y).y))))
local function move(axis)
  local c=W.cam; local F, U = {x=c.x.x,y=c.x.y,z=c.x.z}, {x=c.y.x,y=c.y.y,z=c.y.z}; local p0={x=c.p.x,y=c.p.y,z=c.p.z}
  W.axis(axis, 1); W.frame(30); W.axis(axis, 0); W.frame(5)
  local d=sub(W.cam.p, p0); local n=math.sqrt(dot(d,d))
  local u=scale(d, 1/n)
  return n, dot(u, F), dot(u, U), dot(u, cross(F, U))
end
R.fn, R.ff, R.fu, R.fr = move('JOY_Y')
R.un, R.uf, R.uu, R.ur = move('JOY_Z')
R.rn, R.rf, R.ru, R.rr = move('JOY_X')
""")
R = lua.globals().R
def chk(n, ok, i=''): print(('PASS ' if ok else 'FAIL ') + n + (' | ' + str(i) if i != '' else ''))
chk('A1. con el nivelado, el horizonte de la camara queda recto aunque el avion alabee 60 grados', abs(R.roll) < 1, round(R.roll, 2))
chk('A2. adelante va hacia donde mira la camara', R.fn > 0.5 and R.ff > 0.999, (round(R.fn, 2), round(R.ff, 4), round(R.fu, 4)))
chk('A3. arriba va hacia el arriba de la imagen (vertical, no el arriba del avion)', R.un > 0.5 and abs(R.uu) > 0.999, (round(R.un, 2), round(R.uu, 4), round(R.uf, 4)))
chk('A4. derecha va hacia la derecha de la imagen', R.rn > 0.5 and abs(R.rr) > 0.999, (round(R.rn, 2), round(R.rr, 4)))
