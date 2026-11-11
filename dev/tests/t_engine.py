# v0.14.0: motor del mod en el hook (engine = 'hook', hook_engine.lua). export.lua y sus modulos corren dentro del hook, despues de
# mover los aviones: la camara de un fotograma va con los aviones de ese mismo fotograma (sin prever nada). El entorno Export de DCS
# no hace nada. Se comprueba: arranque y parada por mision, onboard pegada al avion, persecucion, camara libre con los ejes,
# marcadores, el seguimiento y que todo siga igual al empezar otra mision.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile
from lupa.lua51 import LuaRuntime
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
T = os.path.dirname(os.path.abspath(__file__))
def chk(n, c, i=None): print(('PASS ' if c else 'FAIL ') + n + ('   [%s]' % (i,) if i is not None else ''))
DIR = tempfile.mkdtemp(prefix='dcs_engine_') + '/'
for sub in ('Scripts/Hooks', 'Scripts/Camera6DOF', 'Logs', 'Config'): os.makedirs(DIR + sub, exist_ok=True)
shutil.copy(SRC + 'Scripts/Hooks/Camera6DOF-hook.lua', DIR + 'Scripts/Hooks/Camera6DOF-hook.lua')
for f in os.listdir(SRC + 'Scripts/Camera6DOF'): shutil.copy(SRC + 'Scripts/Camera6DOF/' + f, DIR + 'Scripts/Camera6DOF/' + f)
lua = LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR = DIR
lua.globals().PYMK = lambda p: (os.makedirs(p, exist_ok=True), True)[1]
lua.execute(open(T + '/harness_net.lua').read()); lua.execute(open(T + '/harness_bm.lua').read())
lua.execute(r"""
cfgfile("return { engine='hook', smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, "..
  "axes={ forward={src='JOY_Y', invert=false}, pan={src='JOY_RX', invert=false}, tilt={src='JOY_RZ', invert=false}, roll={src='JOY_RY', invert=false}, up={src='JOY_Z', invert=false}, right={src='JOY_X', invert=false} }, "..
  "speed={move=20, turn=40}, bookmarks={duration=1}, view_transition={duration=1, duration_long=1, max_distance=20000}, views={ buttons='select' }, "..
  "track={radius=150, smoothing=0.2, rate=180, compensate=100, stabilize=0}, "..
  "chase={ toggle=true, distance=60, elevation=10, azimuth=180, frame='heading', lag=0, stabilize=0, orbit_rate=60, zoom_rate=1, min_distance=10, max_distance=3000, onboard_speed=5, onboard_turn=45 } }")
W=newWorld(); W.FPS=50
W.obj.dh=0.3
W.freecam()
function send(f, op) BUS.send(47713, string.format('C6R1 %d %s %s', os.time()*1000, f, op or 'tap')) end
function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
local function dd(a,b) return math.sqrt((a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2) end
local function ang(a,b) local d=dot(a,b); if d>1 then d=1 elseif d<-1 then d=-1 end; return math.deg(math.acos(d)) end
local function unitv(v) local n=math.sqrt(dot(v,v)); return {x=v.x/n,y=v.y/n,z=v.z/n} end
R={}
R.eng = W.eng ~= nil and W.eng.__Camera6DOF_C ~= nil and W.eng.__Camera6DOF_C.host == 'hook'
W.frame(30)
-- 1) onboard: la camara de cada fotograma en los ejes del avion de ese fotograma (el que se dibuja) no se mueve
send('take_onboard'); W.frame(200)
local mp, ma, L0 = 0, 0, nil
for k=1,150 do W.frame(1); local L=W.toLocal(W.cam); if L0 then mp=math.max(mp, dd(L.p, L0.p)); ma=math.max(ma, ang(L.x, L0.x)) end; L0=L end
R.obP, R.obA = mp, ma
-- 2) persecucion (Orbita): a 60 m del avion de ese fotograma y mirandolo
send('take_orbit'); W.frame(200)
local de, ae = 0, 0
for k=1,100 do W.frame(1); de=math.max(de, math.abs(dd(W.cam.p, W.obj.pos)-60)); ae=math.max(ae, ang(W.cam.x, unitv({x=W.obj.pos.x-W.cam.p.x,y=W.obj.pos.y-W.cam.p.y,z=W.obj.pos.z-W.cam.p.z}))) end
R.chD, R.chA = de, ae
-- 3) Libre: los ejes mueven la camara (adelante 1 s a 20 m/s)
send('take_free'); W.frame(80)
local P0={x=W.cam.p.x,y=W.cam.p.y,z=W.cam.p.z}
W.axis('JOY_Y', 1); W.frame(50); W.axis('JOY_Y', 0); W.frame(10)
R.fwd = dd(W.cam.p, P0)
-- 4) marcadores: guardar, moverse, volver
send('bm_save'); W.frame(5)
local B0={x=W.cam.p.x,y=W.cam.p.y,z=W.cam.p.z}
W.axis('JOY_X', 1); W.frame(50); W.axis('JOY_X', 0); W.frame(10)
local away = dd(W.cam.p, B0)
send('bm_goto', '1'); W.frame(100)
R.bm = { away, dd(W.cam.p, B0) }
-- 5) seguimiento: mira al avion de ese fotograma (desde 2 km, el avion girando)
do local o=W.obj.pos; W.cam={p={x=o.x+800,y=o.y+300,z=o.z+1500},x={x=0,y=0,z=-1},y={x=0,y=1,z=0},z={x=1,y=0,z=0}} end
W.frame(5); send('track','on'); W.frame(250)
local ta=0
for k=1,50 do W.frame(1); ta=math.max(ta, ang(W.cam.x, unitv({x=W.obj.pos.x-W.cam.p.x,y=W.obj.pos.y-W.cam.p.y,z=W.obj.pos.z-W.cam.p.z}))) end
R.trk = ta
send('track','off'); W.frame(10)
-- 6) otra mision: el motor se para y vuelve a arrancar; todo sigue (onboard otra vez)
W.cb.onSimulationStop(); W.frame(5); W.cb.onSimulationStart(); W.frame(30)
R.eng2 = _G.__Camera6DOF_engine ~= nil and _G.__Camera6DOF_engine ~= W.eng
send('take_onboard'); W.frame(200)
local mp2, L1 = 0, nil
for k=1,50 do W.frame(1); local L=W.toLocal(W.cam); if L1 then mp2=math.max(mp2, dd(L.p, L1.p)) end; L1=L end
R.ob2 = mp2
HL=slurp(DIR..'Logs/Camera6DOF_Hook.log'); EL=slurp(DIR..'Logs/Camera6DOF_Export.log')
""")
G = lua.globals(); R = G.R
chk('E1. con engine = hook, el motor arranca en el hook y el entorno Export no hace nada', R.eng and 'motor (hook): arrancado' in G.HL and 'el entorno Export no hace nada' in G.EL and 'cargado en el hook' in G.EL)
chk('E2. onboard: pegada al avion de cada fotograma mientras gira (< 1 mm, < 0,001 grados)', R.obP < 0.001 and R.obA < 0.001, (R.obP, R.obA))
chk('E3. Orbita: a 60 m del avion de cada fotograma y mirandolo (< 1 mm, < 0,01 grados)', R.chD < 0.001 and R.chA < 0.01, (R.chD, R.chA))
chk('E4. Libre: el eje adelante mueve la camara (1 s a 20 m/s)', abs(R.fwd - 20) < 1.5, round(R.fwd, 2))
chk('E5. marcadores: guardar, moverse e ir al marcador 1', R.bm[1] > 10 and R.bm[2] < 0.05, (round(R.bm[1], 2), round(R.bm[2], 4)))
chk('E6. seguimiento: mira al avion de ese fotograma (< 0,3 grados con el avion girando)', R.trk < 0.3, round(R.trk, 4))
chk('E7. otra mision: el motor se para y arranca de nuevo, y todo sigue (onboard pegada)', R.eng2 and 'motor (hook): parado (fin de la mision' in G.HL and R.ob2 < 0.001, (R.eng2, R.ob2))
chk('E8. sin errores', 'ERROR' not in G.HL and 'ERROR' not in G.EL, [l for l in (G.HL + G.EL).splitlines() if 'ERROR' in l][:3])
shutil.rmtree(DIR, ignore_errors=True)
