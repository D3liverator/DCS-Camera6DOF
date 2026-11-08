# v0.11.6: la transicion entre la persecucion y la orbita de grupo es suave (grabacion del 4-11 de las 11:34: al encenderla o apagarla
# la camara salia disparada a miles de m/s, porque la velocidad del punto de la vista se medía entre el avion y el centro del grupo).
# Formacion de 3 aviones en linea recta a 120 m/s; persecucion; orbita de grupo encendida y apagada: la velocidad y el giro de la
# camara cambian poco de un fotograma a otro, y al final la camara mira al centro de la formacion (o al avion, al apagarla).
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile
from lupa.lua51 import LuaRuntime
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
T = os.path.dirname(os.path.abspath(__file__))
DIR = tempfile.mkdtemp(prefix='dcs_orbs_') + '/'
for sub in ('Scripts/Hooks', 'Scripts/Camera6DOF', 'Logs', 'Config'): os.makedirs(DIR + sub, exist_ok=True)
shutil.copy(SRC + 'Scripts/Hooks/Camera6DOF-hook.lua', DIR + 'Scripts/Hooks/Camera6DOF-hook.lua')
for f in os.listdir(SRC + 'Scripts/Camera6DOF'): shutil.copy(SRC + 'Scripts/Camera6DOF/' + f, DIR + 'Scripts/Camera6DOF/' + f)
lua = LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR = DIR
lua.globals().PYMK = lambda p: (os.makedirs(p, exist_ok=True), True)[1]
lua.execute(open(T + '/harness_net.lua').read()); lua.execute(open(T + '/harness_bm.lua').read())
lua.execute(r"""
local function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
cfgfile("return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, axes={ forward={src='JOY_Y'} }, bookmarks={duration=5}, "..
  "track={radius=150}, views={ codes={free=158} }, view_transition={duration=5, duration_long=5, max_distance=20000}, "..
  "chase={ toggle=true, distance=60, elevation=8, azimuth=180, frame='heading', lag=0.6, stabilize=0, predict=false, min_distance=10, max_distance=3000 } }")
local W=newWorld(); W.obj.vel={x=120,y=0,z=0}; W.obj.dh=0; W.obj.h=0; W.obj.p=0; W.obj.b=0
local env=W.env
local base=env.LoGetWorldObjects
local OFF={ [16777501]={x=-40,y=0,z=-50}, [16777502]={x=-80,y=0,z=-100} }
env.LoGetWorldObjects=function()
  local r=base(); local o=r[16777472]
  for id,d in pairs(OFF) do
    r[id]={Name='C-101CC',Type=o.Type,Position={x=o.Position.x+d.x,y=o.Position.y+d.y,z=o.Position.z+d.z},Heading=o.Heading,Pitch=o.Pitch,Bank=o.Bank,
      PositionAsMatrix=o.PositionAsMatrix,GroupName='Piloto'..id,UnitName='Piloto'..id}
  end
  return r
end
env.LoGetObjectById=function(id) return env.LoGetWorldObjects()[id] end
LoGetWorldObjects=env.LoGetWorldObjects; LoGetObjectById=env.LoGetObjectById
local o=W.obj.pos
W.freecam(); W.cam={p={x=o.x-300,y=o.y+20,z=o.z},x={x=1,y=0,z=0},y={x=0,y=1,z=0},z={x=0,y=0,z=1}}; W.frame(10)
W.env.Camera6DOF_Btn('view_f2','',78,'Caucasus',158); W.frame(600)
local CH=W.env.__Camera6DOF_C.chase
local function sample(n)
  local P,Fs={},{}
  for i=1,n do W.frame(1); P[#P+1]={x=W.cam.p.x,y=W.cam.p.y,z=W.cam.p.z}; Fs[#Fs+1]={x=W.cam.x.x,y=W.cam.x.y,z=W.cam.x.z} end
  local dv, dw = 0, 0
  for i=3,#P do
    local a={x=P[i].x-2*P[i-1].x+P[i-2].x,y=P[i].y-2*P[i-1].y+P[i-2].y,z=P[i].z-2*P[i-1].z+P[i-2].z}
    dv=math.max(dv, math.sqrt(dot(a,a)))
    local r1=math.deg(math.acos(math.min(1,dot(Fs[i],Fs[i-1])))); local r2=math.deg(math.acos(math.min(1,dot(Fs[i-1],Fs[i-2]))))
    dw=math.max(dw, math.abs(r1-r2))
  end
  return dv, dw
end
local function lookErr(pt) local d={x=pt.x-W.cam.p.x,y=pt.y-W.cam.p.y,z=pt.z-W.cam.p.z}; local n=math.sqrt(dot(d,d)); return math.deg(math.acos(math.min(1,dot(W.cam.x,{x=d.x/n,y=d.y/n,z=d.z/n})))), n end
local function center() local o=W.obj.pos; return {x=o.x-40, y=o.y, z=o.z-50} end
local dv0, dw0 = sample(30)
W.env.Camera6DOF_Btn('chase_orbit','on',78,'Caucasus',158)
local dv1, dw1 = sample(500)
W.frame(100)
local e1, d1 = lookErr(center())
-- v0.11.9: la formacion se abre (un avion se aleja, sin salir de los 150 m en cadena): la camara se aleja suave hasta que cabe; al cerrarse no se acerca sola
local function cen3() local o=W.obj.pos; return {x=o.x-220/3, y=o.y, z=o.z-100/3} end
local dvw, dww = 0, 0
do
  local P,Fs={},{}
  for k=1,400 do
    local u=math.min(1,k/180); local f=u*u*(3-2*u); OFF[16777502]={x=-80-100*f,y=0,z=-100+50*f}
    W.frame(1); P[#P+1]={x=W.cam.p.x,y=W.cam.p.y,z=W.cam.p.z}; Fs[#Fs+1]={x=W.cam.x.x,y=W.cam.x.y,z=W.cam.x.z}
  end
  for i=3,#P do
    local q={x=P[i].x-2*P[i-1].x+P[i-2].x,y=P[i].y-2*P[i-1].y+P[i-2].y,z=P[i].z-2*P[i-1].z+P[i-2].z}
    dvw=math.max(dvw, math.sqrt(dot(q,q)))
    local r1=math.deg(math.acos(math.min(1,dot(Fs[i],Fs[i-1])))); local r2=math.deg(math.acos(math.min(1,dot(Fs[i-1],Fs[i-2]))))
    dww=math.max(dww, math.abs(r1-r2))
  end
end
local _, dW = lookErr(cen3())
OFF[16777502]={x=-80,y=0,z=-100}
W.frame(300)
local _, dC = lookErr(center())
RW = { dW, dC, dvw, dww }
W.env.Camera6DOF_Btn('chase_orbit','off',78,'Caucasus',158)
local dv2, dw2 = sample(500)
W.frame(100)
local e2, d2 = lookErr(W.obj.pos)
R = { dv0, dw0, dv1, dw1, e1, d1, dv2, dw2, e2, d2, CH.active() }
local el=slurp(DIR..'Logs/Camera6DOF_Export.log')
R.err = el:find('ERROR') ~= nil
R.w = RW
""")
G = lua.globals(); R = G.R
def chk(n, c, i=None): print(('PASS ' if c else 'FAIL ') + n + ('   [%s]' % (i,) if i is not None else ''))
r = [R[i] for i in range(1, 12)]
print('persecucion: cambio de velocidad %.3f m/fot^2, de giro %.3f grados' % (r[0], r[1]))
chk('S1. al encender la orbita de grupo la camara no da tirones (cambio de velocidad < 0,15 m por fotograma, de giro < 0,15 grados)', r[2] < 0.15 and r[3] < 0.15, (round(r[2], 3), round(r[3], 3)))
chk('S2. con la orbita mira al centro de la formacion, a la distancia en que cabe', r[4] < 0.5 and 2.5 * 64 + 30 - 5 < r[5] < 2.5 * 64 + 30 + 5, (round(r[4], 2), round(r[5], 1)))
fit3 = 2.5 * ((180 - 220/3) ** 2 + (50 - 100/3) ** 2) ** 0.5 + 30
w = [R.w[i] for i in range(1, 5)]
chk('S2b. si la formacion se abre, la camara se aleja suave hasta que cabe (y no se acerca sola al cerrarse)', abs(w[0] - fit3) < 8 and abs(w[1] - w[0]) < 8 and w[2] < 0.15 and w[3] < 0.15, (round(w[0], 1), round(fit3, 1), round(w[1], 1), round(w[2], 3), round(w[3], 3)))
chk('S3. al apagarla tampoco hay tirones', r[6] < 0.15 and r[7] < 0.15, (round(r[6], 3), round(r[7], 3)))
chk('S4. al apagarla vuelve a mirar al avion a la distancia de antes', r[8] < 0.5 and abs(r[9] - 60) < 3 and r[10], (round(r[8], 2), round(r[9], 1)))
chk('S5. sin errores', not R.err)
shutil.rmtree(DIR, ignore_errors=True)
