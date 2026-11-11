# v0.14.0: Orbita libre (take_orbit_free / view_orbit_free). La camara va con el avion (o con el centro del grupo, con la orbita de
# grupo) y los ejes la mueven en los seis ejes como en la camara libre. Con el motor en el hook y en Export.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile
from lupa.lua51 import LuaRuntime
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
T = os.path.dirname(os.path.abspath(__file__))
def chk(n, c, i=None): print(('PASS ' if c else 'FAIL ') + n + ('   [%s]' % (i,) if i is not None else ''))

def run(engine):
    DIR = tempfile.mkdtemp(prefix='dcs_ofree_') + '/'
    for sub in ('Scripts/Hooks', 'Scripts/Camera6DOF', 'Logs', 'Config'): os.makedirs(DIR + sub, exist_ok=True)
    shutil.copy(SRC + 'Scripts/Hooks/Camera6DOF-hook.lua', DIR + 'Scripts/Hooks/Camera6DOF-hook.lua')
    for f in os.listdir(SRC + 'Scripts/Camera6DOF'): shutil.copy(SRC + 'Scripts/Camera6DOF/' + f, DIR + 'Scripts/Camera6DOF/' + f)
    lua = LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR = DIR
    lua.globals().PYMK = lambda p: (os.makedirs(p, exist_ok=True), True)[1]
    lua.globals().ENGINE = engine
    lua.execute(open(T + '/harness_net.lua').read()); lua.execute(open(T + '/harness_bm.lua').read())
    lua.execute(r"""
cfgfile("return { engine='"..ENGINE.."', smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, "..
  "axes={ forward={src='JOY_Y', invert=false}, pan={src='JOY_RX', invert=false}, tilt={src='JOY_RZ', invert=false}, roll={src='JOY_RY', invert=false}, up={src='JOY_Z', invert=false}, right={src='JOY_X', invert=false} }, "..
  "speed={move=20, turn=40}, level={ toggle=true, roll=true, pitch=false, rate=90, smoothing=0.2 }, bookmarks={duration=1}, "..
  "view_transition={duration=2, duration_long=2, max_distance=20000}, views={ buttons='select' }, track={radius=150}, "..
  "shake={ toggle=true, amplitude=0.5, position=0.5, frequency=0.5, ramp=0.5 }, "..
  "chase={ toggle=true, distance=60, elevation=10, azimuth=180, frame='heading', lag=0, stabilize=0, orbit_rate=60, zoom_rate=1, min_distance=10, max_distance=3000, onboard_speed=5, onboard_turn=45 } }")
W=newWorld(); W.FPS=50
W.obj.dh=0.3
-- extremo (id 5): a 80 m del lider, con el; el lider y el se mueven igual (formacion)
local base=W.env.LoGetWorldObjects
local function world() local r=base(); local o=W.obj.pos
  r[16777999]=nil
  r[5]={Name='C-101CC',UnitName='Dos',Type={level1=1,level2=1},Position={x=o.x-60,y=o.y,z=o.z-50},Heading=W.obj.h,Pitch=0,Bank=0}
  return r end
W.env.LoGetWorldObjects=world; LoGetWorldObjects=world
local byid=W.env.LoGetObjectById
W.env.LoGetObjectById=function(id) if id==5 then return world()[5] end return byid(id) end; LoGetObjectById=W.env.LoGetObjectById
W.freecam()
function send(f, op) BUS.send(47713, string.format('C6R1 %d %s %s', os.time()*1000, f, op or 'tap')) end
function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
local function dd(a,b) return math.sqrt((a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2) end
local function ang(a,b) local d=dot(a,b); if d>1 then d=1 elseif d<-1 then d=-1 end; return math.deg(math.acos(d)) end
local function ref() local o=W.obj.pos; return {x=W.cam.p.x-o.x,y=W.cam.p.y-o.y,z=W.cam.p.z-o.z} end
local function cpx() return {x=W.cam.x.x,y=W.cam.x.y,z=W.cam.x.z} end
R={}
W.frame(30)
-- 1) desde lejos: viaje como la orbita (2 s) y queda libre a 60 m
send('take_orbit_free'); W.frame(160)
R.d60 = dd(W.cam.p, W.obj.pos)
-- 2) sin mando: la camara va con el avion (lo que se aparta de el no cambia, aunque el avion gire)
local r0=ref(); local F0=cpx(); local mx=0
for k=1,100 do W.frame(1); local r=ref(); mx=math.max(mx, dd(r, r0)) end
R.drift, R.rot0 = mx, ang(cpx(), F0)
-- 3) eje adelante 1 s: se mueve 20 m en la direccion de la camara respecto al avion
local r1=ref(); local F1=cpx()
W.axis('JOY_Y', 1); W.frame(50); W.axis('JOY_Y', 0); W.frame(10)
local r2=ref(); local mv={x=r2.x-r1.x,y=r2.y-r1.y,z=r2.z-r1.z}
R.fwd, R.fwdDir = dd(r2, r1), ang({x=mv.x/dd(r2,r1),y=mv.y/dd(r2,r1),z=mv.z/dd(r2,r1)}, F1)
-- 4) giro (pan) 1 s: gira 40 grados sin moverse respecto al avion
local r3=ref(); local F3=cpx()
W.axis('JOY_RX', 1); W.frame(50); W.axis('JOY_RX', 0); W.frame(10)
R.pan, R.panMove = ang(cpx(), F3), dd(ref(), r3)
-- 5) nivelado: con el alabeo (eje roll) torcida, el nivelado la endereza
W.axis('JOY_RY', 1); W.frame(25); W.axis('JOY_RY', 0); W.frame(5)
R.rollBefore = math.abs(rollOf(W.cam))
send('level', 'on'); W.frame(150); R.rollAfter = math.abs(rollOf(W.cam)); send('level', 'off'); W.frame(30)
-- 6) orbita de grupo: al encenderla la camara no salta; despues va con el centro del grupo
local p6={x=W.cam.p.x,y=W.cam.p.y,z=W.cam.p.z}; local o6={x=W.obj.pos.x,y=W.obj.pos.y,z=W.obj.pos.z}
send('chase_orbit', 'on'); W.frame(1)
local dj = dd(W.cam.p, p6) - dd(W.obj.pos, o6)
R.grpJump = math.abs(dj)
local g0=ref(); local mg=0; for k=1,60 do W.frame(1); mg=math.max(mg, dd(ref(), g0)) end
R.grpDrift = mg
send('chase_orbit', 'off'); W.frame(30)
-- 7) camara en mano: se mueve un poco (vaiven) pero sigue con el avion (no se va) y sin avisos de que DCS la mueva
local s0=ref()
send('shake', 'on'); W.frame(200); local sm=dd(ref(), s0); send('shake', 'off'); W.frame(100)
R.shake, R.shakeBack = sm, dd(ref(), s0)
-- 8) Orbita (take_orbit) desde la libre: vuelve a la orbita a 60 m
send('take_orbit')
local jmax, rp = 0, ref()
for k=1,200 do W.frame(1); local r=ref(); jmax=math.max(jmax, dd(r, rp)); rp=r end
R.backOrbit = dd(W.cam.p, W.obj.pos); R.backJump = jmax
-- 9) de la Orbita a la libre del mismo avion: no salta (sigue donde estaba, con el avion)
local q0=ref(); send('take_orbit_free'); W.frame(1); R.toFree = dd(ref(), q0)
-- 10) Libre y otra vez Orbita libre dos veces seguidas (corte): ya en la pose de la orbita (60 m)
send('take_free'); W.frame(60)
send('take_orbit_free'); W.frame(5); send('take_orbit_free'); W.frame(5)
R.cut = dd(W.cam.p, W.obj.pos)
HL=slurp(DIR..'Logs/Camera6DOF_Hook.log'); EL=slurp(DIR..'Logs/Camera6DOF_Export.log')
""")
    G = lua.globals()
    out = dict(R=dict(G.R.items()), HL=G.HL, EL=G.EL)
    shutil.rmtree(DIR, ignore_errors=True)
    return out

for eng in ('hook', 'export'):
    o = run(eng); R = o['R']; t = ' (motor en %s)' % eng
    tol = 0.001 if eng == 'hook' else 2.5          # en Export la camara va con la posicion prevista del avion (un fotograma)
    chk('F1. desde lejos viaja como la orbita y queda a 60 m' + t, abs(R['d60'] - 60) < tol + 0.01, round(R['d60'], 3))
    chk('F2. sin mando va con el avion (no se aparta, no gira)' + t, R['drift'] < 0.001 and R['rot0'] < 0.001, (R['drift'], R['rot0']))
    chk('F3. el eje adelante la mueve 20 m en su direccion respecto al avion' + t, abs(R['fwd'] - 20) < 1 and R['fwdDir'] < 0.5, (round(R['fwd'], 3), round(R['fwdDir'], 3)))
    chk('F4. el giro la gira 40 grados sin moverla respecto al avion' + t, abs(R['pan'] - 40) < 2 and R['panMove'] < 0.001, (round(R['pan'], 2), R['panMove']))
    chk('F5. nivelado: endereza el alabeo' + t, R['rollBefore'] > 10 and R['rollAfter'] < 0.5, (round(R['rollBefore'], 2), round(R['rollAfter'], 3)))
    chk('F6. orbita de grupo: no salta al encenderla y despues va con el centro del grupo' + t, R['grpJump'] < 0.01 + tol and R['grpDrift'] < 0.001, (R['grpJump'], R['grpDrift']))
    chk('F7. camara en mano: vaiven pequeno y vuelve a su sitio (sigue con el avion)' + t, 0.01 < R['shake'] < 5 and R['shakeBack'] < 0.05 and 'DCS movio la camara' not in o['EL'], (round(R['shake'], 3), round(R['shakeBack'], 4)))
    chk('F8. Orbita desde la orbita libre: vuelve a 60 m, sin saltos (< 3 m por fotograma respecto al avion)' + t, abs(R['backOrbit'] - 60) < tol + 0.01 and R['backJump'] < 3, (round(R['backOrbit'], 3), round(R['backJump'], 3)))
    chk('F9. de la Orbita a la orbita libre del mismo avion: no salta (< 2 cm)' + t, R['toFree'] < 0.02 + tol, R['toFree'])
    chk('F10. dos pulsaciones de Orbita libre (corte): ya a 60 m' + t, abs(R['cut'] - 60) < tol + 0.01, round(R['cut'], 3))
    chk('F11. log: orbita libre en el director y sin errores' + t, 'camara: orbita libre' in o['EL'] and 'tomar orbita libre' in o['EL'] and 'ERROR' not in o['EL'] and 'ERROR' not in o['HL'],
        [l for l in (o['HL'] + o['EL']).splitlines() if 'ERROR' in l][:3])
