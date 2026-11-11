# v0.16.2: arreglos de la revision. Reloj como el de DCS (90 fps, pasos de 11/12 ms), juego en pausa, avion que desaparece,
# vuelta a la camara libre tras un hueco (A1), viaje de marcador cortado con los ejes (A6), ordenes no validas que llegan al
# Hook.log (A3) y el motor que para la camara si el hook deja de mandar (vigilante).
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile
from lupa.lua51 import LuaRuntime
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
T = os.path.dirname(os.path.abspath(__file__))
def chk(n, c, i=None): print(('PASS ' if c else 'FAIL ') + n + ('   [%s]' % (i,) if i is not None else ''))
DIR = tempfile.mkdtemp(prefix='dcs_v0162_') + '/'
for sub in ('Scripts/Hooks', 'Scripts/Camera6DOF', 'Logs', 'Config'): os.makedirs(DIR + sub, exist_ok=True)
shutil.copy(SRC + 'Scripts/Hooks/Camera6DOF-hook.lua', DIR + 'Scripts/Hooks/Camera6DOF-hook.lua')
for f in os.listdir(SRC + 'Scripts/Camera6DOF'): shutil.copy(SRC + 'Scripts/Camera6DOF/' + f, DIR + 'Scripts/Camera6DOF/' + f)
lua = LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR = DIR
lua.globals().PYMK = lambda p: (os.makedirs(p, exist_ok=True), True)[1]
lua.execute(open(T + '/harness_net.lua').read()); lua.execute(open(T + '/harness_bm.lua').read())
lua.execute(r"""
cfgfile("return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, "..
  "axes={ forward={src='JOY_Y', invert=false}, pan={src='JOY_RX', invert=false}, tilt={src='JOY_RZ', invert=false}, roll={src='JOY_RY', invert=false}, up={src='JOY_Z', invert=false}, right={src='JOY_X', invert=false} }, "..
  "speed={move=20, turn=40}, bookmarks={duration=3}, view_transition={duration=1, duration_long=1, max_distance=20000}, views={ buttons='select' }, "..
  "track={radius=150, smoothing=0.2, rate=180, compensate=100, stabilize=0}, "..
  "chase={ toggle=true, distance=60, elevation=10, azimuth=180, frame='heading', lag=0, stabilize=0, orbit_rate=60, zoom_rate=1, min_distance=10, max_distance=3000, onboard_speed=5, onboard_turn=45 } }")
W=newWorld(); W.FPS=90; W.dcsClock=true
W.obj.dh=0.3
W.freecam()
do local orig=W.env.LoGetWorldObjects; W.env.LoGetWorldObjects=function() local r=orig(); r[16777999]=nil; return r end end   -- un solo avion
function send(f, op) BUS.send(47713, string.format('C6R1 %d %s %s', os.time()*1000, f, op or 'tap')) end
function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
local function dd(a,b) return math.sqrt((a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2) end
local function ang(a,b) local d=dot(a,b); if d>1 then d=1 elseif d<-1 then d=-1 end; return math.deg(math.acos(d)) end
local function unitv(v) local n=math.sqrt(dot(v,v)); return {x=v.x/n,y=v.y/n,z=v.z/n} end
local function fin(c) for _,v in ipairs({c.p,c.x,c.y,c.z}) do for _,k in ipairs({'x','y','z'}) do local n=v[k]; if n~=n or n==math.huge or n==-math.huge then return false end end end return true end
local function glued(n) local mp, L0 = 0, nil
  for k=1,n do W.frame(1); local L=W.toLocal(W.cam); if L0 then mp=math.max(mp, dd(L.p, L0.p)) end; L0=L end; return mp end
local function look() return ang(W.cam.x, unitv({x=W.obj.pos.x-W.cam.p.x,y=W.obj.pos.y-W.cam.p.y,z=W.obj.pos.z-W.cam.p.z})) end
R={}
W.frame(30)
-- 1) reloj de DCS (90 fps, os.clock a saltos de 1 ms, tiempo de simulacion en ms enteros): onboard y orbita pegadas al avion
send('take_onboard'); W.frame(300); R.ob = glued(200)
send('take_orbit'); W.frame(300)
local de=0; for k=1,150 do W.frame(1); de=math.max(de, math.abs(dd(W.cam.p, W.obj.pos)-60)) end; R.orb = de
-- 2) pausa: el avion no avanza; onboard sigue pegada y la camara no se va
W.paused=true; send('take_onboard'); W.frame(300); R.pob = glued(100); W.paused=false
-- 3) el avion desaparece en onboard / orbita / seguimiento: nada de NaN ni errores, y la camara se queda donde estaba
W.frame(30); W.gone=true; local c0=W.cam; W.frame(90); R.g1 = { fin(W.cam), dd(W.cam.p, c0.p) }
W.gone=false; W.frame(60)
send('take_orbit'); W.frame(300); W.gone=true; c0=W.cam; W.frame(90); R.g2 = { fin(W.cam), dd(W.cam.p, c0.p) }
W.gone=false; send('take_free'); W.frame(200)
do local o=W.obj.pos; W.cam={p={x=o.x+800,y=o.y+300,z=o.z+1500},x={x=0,y=0,z=-1},y={x=0,y=1,z=0},z={x=1,y=0,z=0}} end
W.frame(5); send('track','on'); W.frame(300); R.trk0 = look()
W.paused=true; W.frame(200); R.trkP = look(); W.paused=false
W.gone=true; W.frame(120); R.g3 = fin(W.cam); W.gone=false; W.frame(60)
send('track','off'); W.frame(30)
-- 4) A1: vuelta a la camara libre tras un hueco (otra vista, menu): sin salto aunque el eje siga pulsado
W.axis('JOY_Y', 1); W.frame(30)
local p0={x=W.cam.p.x,y=W.cam.p.y,z=W.cam.p.z}; W.T=W.T+3; W.frame(1); R.gap = dd(W.cam.p, p0)
W.axis('JOY_Y', 0); W.frame(60)
-- 5) A6: un viaje de marcador se corta al mover un eje despacio (y el eje manda desde ese momento)
send('bm_save'); W.frame(5)
local B0={x=W.cam.p.x,y=W.cam.p.y,z=W.cam.p.z}
W.axis('JOY_X', 1); W.frame(90); W.axis('JOY_X', 0); W.frame(10)
send('bm_goto', '1'); W.frame(60)
W.axis('JOY_Z', 0.3); W.frame(45); W.axis('JOY_Z', 0); W.frame(400)
R.cut = dd(W.cam.p, B0)
send('bm_goto', '1'); W.frame(400); R.nocut = dd(W.cam.p, B0)
-- 6) A3: una orden que el motor no acepta queda en Camera6DOF_Hook.log
local bus = W.eng and W.eng.__Camera6DOF_bus
if bus then bus.inbox[#bus.inbox+1] = { 'call', 'return Camera6DOF_Nada(1)' }; bus.inbox[#bus.inbox+1] = { 'call', 'return Camera6DOF_Set(0/0)' } end
W.frame(20)
-- 7) vigilante: el hook deja de mandar con el eje movido (DCS sin foco, hook colgado): la camara se para en 1 s
W.axis('JOY_X', 1); W.frame(30)
local H=__C6D_H
local realSend = W.cb.onSimulationFrame
W.cb.onSimulationFrame = function() local e=_G.__Camera6DOF_engine; if e and e.Camera6DOF_Frame then pcall(e.Camera6DOF_Frame) end end
W.frame(135); local p1={x=W.cam.p.x,y=W.cam.p.y,z=W.cam.p.z}; W.frame(45); R.wd = dd(W.cam.p, p1)
W.cb.onSimulationFrame = realSend; W.axis('JOY_X', 0); W.frame(30)
HL=slurp(DIR..'Logs/Camera6DOF_Hook.log'); EL=slurp(DIR..'Logs/Camera6DOF_Engine.log')
""")
G = lua.globals(); R = G.R
chk('N1. reloj de DCS a 90 fps: onboard pegada al avion (< 1 mm)', R.ob < 0.001, R.ob)
chk('N2. reloj de DCS a 90 fps: orbita a 60 m del avion (< 1 mm)', R.orb < 0.001, R.orb)
chk('N3. pausa: onboard pegada al avion (< 1 mm)', R.pob < 0.001, R.pob)
chk('N4. el avion desaparece en onboard: la camara se queda (sin NaN)', R.g1[1] and R.g1[2] < 0.5, (R.g1[1], R.g1[2]))
chk('N5. el avion desaparece en la orbita: la camara se queda (sin NaN)', R.g2[1] and R.g2[2] < 0.5, (R.g2[1], R.g2[2]))
chk('N6. seguimiento: mira al avion, tambien en pausa (< 0,5 grados)', R.trk0 < 0.5 and R.trkP < 0.5, (R.trk0, R.trkP))
chk('N7. seguimiento: el avion desaparece sin NaN', R.g3)
chk('N8. A1: vuelta tras un hueco de 3 s con el eje pulsado: sin salto (< 0,5 m en el primer fotograma)', R.gap < 0.5, R.gap)
chk('N9. A6: mover un eje despacio corta el viaje de marcador (y sin cortarlo llega)', R.cut > 5 and R.nocut < 0.05, (R.cut, R.nocut))
chk('N10. A3: las ordenes que el motor no acepta quedan en Hook.log', 'respuesta/fallo del motor' in G.HL, G.HL[-300:])
chk('N11. vigilante: si el hook deja de mandar, la camara se para (< 0,05 m en 0,5 s)', R.wd < 0.05, R.wd)
chk('N12. sin errores de Lua en el motor', all('orden rechazada' in l for l in G.EL.splitlines() if 'ERROR' in l) and 'stack traceback' not in G.EL, [l for l in G.EL.splitlines() if 'ERROR' in l][:3])
