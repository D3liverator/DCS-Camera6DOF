# v0.14.1: (1) viaje a un marcador de F11 con el nivelado: el horizonte va recto en todo el viaje (desde onboard, orbita, orbita
# libre o entre marcadores); (2) la camara en mano sigue durante el viaje (antes se cortaba al salir y volvia de golpe al llegar);
# (3) con el motor en el hook la camara en mano onboard se mueve (antes no hacia nada: le faltaba el tiempo de simulacion).
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile, math
from lupa.lua51 import LuaRuntime
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
T = os.path.dirname(os.path.abspath(__file__))
def chk(n, c, i=None): print(('PASS ' if c else 'FAIL ') + n + ('   [%s]' % (i,) if i is not None else ''))

def run(script, shake='true'):
    DIR = tempfile.mkdtemp(prefix='dcs_v0141_') + '/'
    for sub in ('Scripts/Hooks', 'Scripts/Camera6DOF', 'Logs', 'Config'): os.makedirs(DIR + sub, exist_ok=True)
    shutil.copy(SRC + 'Scripts/Hooks/Camera6DOF-hook.lua', DIR + 'Scripts/Hooks/Camera6DOF-hook.lua')
    for f in os.listdir(SRC + 'Scripts/Camera6DOF'): shutil.copy(SRC + 'Scripts/Camera6DOF/' + f, DIR + 'Scripts/Camera6DOF/' + f)
    lua = LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR = DIR
    lua.globals().PYMK = lambda p: (os.makedirs(p, exist_ok=True), True)[1]
    lua.execute(open(T + '/harness_net.lua').read()); lua.execute(open(T + '/harness_bm.lua').read())
    lua.execute(r"""
cfgfile("return { engine='hook', smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, "..
  "axes={ forward={src='JOY_Y', invert=false}, pan={src='JOY_RX', invert=false}, tilt={src='JOY_RZ', invert=false}, roll={src='JOY_RY', invert=false}, up={src='JOY_Z', invert=false}, right={src='JOY_X', invert=false} }, "..
  "level={ toggle=true, roll=true, pitch=false, rate=90, smoothing=0.2 }, bookmarks={duration=3}, "..
  "shake={ toggle=true, amplitude=0.5, position=0.3, frequency=0.3, ramp=1, onboard_gain=2, onboard_frequency=2, onboard_damping=0.2 }, "..
  "view_transition={duration=2, duration_long=2, max_distance=20000}, views={ buttons='select' }, "..
  "chase={ toggle=true, distance=60, elevation=10, azimuth=180, frame='heading', lag=0, stabilize=0, orbit_rate=60, zoom_rate=1, min_distance=10, max_distance=3000, onboard_speed=5, onboard_turn=45 } }")
W=newWorld(); W.FPS=50
W.obj.dh=0.3
W.freecam()
function send(f, op) BUS.send(47713, string.format('C6R1 %d %s %s', os.time()*1000, f, op or 'tap')) end
function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
function cpy(c) return {p={x=c.p.x,y=c.p.y,z=c.p.z},x={x=c.x.x,y=c.x.y,z=c.x.z},y={x=c.y.x,y=c.y.y,z=c.y.z}} end
W.frame(30)
-- marcador 1 torcido 30 grados, lejos
do local b=math.rad(30); W.cam={p={x=W.obj.pos.x+500,y=W.obj.pos.y+200,z=W.obj.pos.z+800},x={x=0,y=0,z=1},y={x=-math.sin(b),y=math.cos(b),z=0},z={x=-math.cos(b),y=-math.sin(b),z=0}} end
W.frame(5); send('bm_save'); W.frame(10)
SHAKE=""" + shake + """
""" + script + """
HL=slurp(DIR..'Logs/Camera6DOF_Hook.log'); EL=slurp(DIR..'Logs/Camera6DOF_Export.log')
""")
    G = lua.globals()
    out = {'R': G.R, 'HL': G.HL, 'EL': G.EL}
    return out, DIR

# 1) nivelado en el viaje al marcador, desde onboard, orbita y orbita libre
LV = r"""
send('level','on'); W.frame(10)
send(FROM); W.frame(300)
local mx=0
send('take_free')
for k=1,220 do W.frame(1); mx=math.max(mx, math.abs(rollOf(W.cam))) end
R=mx
"""
for frm in ('take_onboard', 'take_orbit', 'take_orbit_free'):
    o, d = run("FROM='%s'\n" % frm + LV, 'false')
    chk('L. con el nivelado, de %s a Libre (marcador torcido 30 grados): horizonte recto en todo el viaje (< 0,05 grados)' % frm, o['R'] < 0.05, round(o['R'], 4))
    shutil.rmtree(d, ignore_errors=True)

# 2) camara en mano durante el viaje: sigue (la camara se aparta del viaje limpio) y sin saltos al salir ni al llegar
SH = r"""
do local p=W.obj.pos; W.cam={p={x=p.x-3000,y=p.y+500,z=p.z},x={x=1,y=0,z=0},y={x=0,y=1,z=0},z={x=0,y=0,z=1}} end
W.frame(5)
if SHAKE then send('shake','on') end
W.frame(150)
SEQ={}
send('take_free')
for k=1,260 do W.frame(1); SEQ[#SEQ+1]=cpy(W.cam) end
R=SEQ
"""
on, d1 = run(SH, 'true'); off, d2 = run(SH, 'false')
def lst(t): return [t[i] for i in range(1, len(t) + 1)]
A, B = lst(on['R']), lst(off['R'])
def v(c, k): return (c[k].x, c[k].y, c[k].z)
def ang(a, b): d = sum(x * y for x, y in zip(a, b)); return math.degrees(math.acos(max(-1, min(1, d))))
dev = [ang(v(a, 'x'), v(b, 'x')) for a, b in zip(A, B)]          # vaiven respecto al viaje limpio
jump = max(abs(dev[i + 1] - dev[i]) for i in range(len(dev) - 1))
mid = dev[60:120]
chk('S1. camara en mano durante el viaje al marcador: sigue el vaiven (no se corta)', max(mid) > 0.05, round(max(mid), 3))
chk('S2. y sin saltos al empezar ni al llegar (cambio del vaiven entre fotogramas < 0,05 grados)', jump < 0.05, round(jump, 4))
shutil.rmtree(d1, ignore_errors=True); shutil.rmtree(d2, ignore_errors=True)

# 3) camara en mano onboard con el motor en el hook: el avion vira (aceleracion) y la camara se mueve respecto a el
OB = r"""
W.env.LoGetModelTime=function() return W.T end; LoGetModelTime=W.env.LoGetModelTime
send('take_onboard'); W.frame(200)
if SHAKE then send('shake','on') end
W.frame(150)
local mx=0; local L0=W.toLocal(W.cam)
for k=1,100 do if k<=40 then W.obj.vel={x=W.obj.vel.x, y=W.obj.vel.y+0.6, z=W.obj.vel.z} end   -- tira hacia arriba (~3 g)
  W.frame(1); local L=W.toLocal(W.cam); local d=L.x.x*L0.x.x+L.x.y*L0.x.y+L.x.z*L0.x.z; mx=math.max(mx, math.deg(math.acos(math.min(1,d)))) end
R=mx
"""
on, d1 = run(OB, 'true'); off, d2 = run(OB, 'false')
chk('O1. camara en mano onboard (motor en el hook): el soporte se mueve al tirar (~3 g) (y sin ella, no)', on['R'] > 0.2 and off['R'] < 0.01, (round(on['R'], 3), round(off['R'], 4)))
chk('O2. sin errores', 'ERROR' not in on['EL'] and 'ERROR' not in on['HL'])
shutil.rmtree(d1, ignore_errors=True); shutil.rmtree(d2, ignore_errors=True)
