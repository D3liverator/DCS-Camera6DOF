# v0.40.0 (peticion del usuario): entre onboard y la orbita libre la velocidad de los ejes no salta. Onboard va a
# chase.onboard_speed (5 m/s) y la orbita libre a speed.move (20 m/s aqui; 100 en la configuracion del usuario): al cambiar de
# una vista a la otra con el eje empujado, la velocidad pasa de una a otra en chase.speed_blend segundos.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile
from lupa.lua51 import LuaRuntime
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
T = os.path.dirname(os.path.abspath(__file__))
LUA = r"""
cfgfile("return { language='es', smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, axes={ forward={src='JOY_Y', invert=false} }, "..
  "speed={move=20, turn=40}, bookmarks={duration=1}, view_transition={duration=1, duration_long=1, max_distance=20000}, views={ buttons='select' }, track={radius=150}, "..
  "chase={ toggle=true, distance=60, elevation=10, azimuth=180, frame='heading', lag=0, stabilize=0, orbit_rate=60, zoom_rate=1, min_distance=10, max_distance=3000, onboard_speed=5, onboard_turn=45, speed_blend="..BLEND.." } }")
local W=newWorld(); W.FPS=50; W.obj.vel={x=0,y=0,z=0}; W.obj.dh=0
W.freecam(); W.frame(30)
local function send(f, op) BUS.send(47713, string.format('C6R1 %d %s %s', os.time()*1000, f, op or 'tap')) end
-- velocidad de la camara (m/s) medida en n fotogramas
local function speed(n) local a={x=W.cam.p.x,y=W.cam.p.y,z=W.cam.p.z}; W.frame(n); local b=W.cam.p
  return math.sqrt((a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2) / (n / 50) end
send('take_onboard'); send('take_onboard'); W.frame(100)       -- (dos seguidas = corte, sin viaje)
W.axis('JOY_Y', 1); W.frame(10)
R.onb = speed(25)
send('take_orbit_free'); W.frame(2)
R.of0 = speed(5)            -- recien cambiada
W.frame(60); R.of1 = speed(5)   -- a 1,4 s
W.frame(115); R.of2 = speed(10)  -- a 3,8 s
send('take_onboard'); W.frame(70)       -- vuelta a onboard (viaje de 1 s a la camara del avion)
R.ob1 = speed(5)            -- a 1,4 s
W.frame(120); R.ob2 = speed(10)
do local fh=io.open(DIR..'Logs/Camera6DOF_Engine.log','rb'); R.log=fh and fh:read('*a') or ''; if fh then fh:close() end end
"""
def run(blend):
    DIR = tempfile.mkdtemp(prefix='dcs_velv_') + '/'
    for sub in ('Scripts/Hooks', 'Scripts/Camera6DOF', 'Logs', 'Config'): os.makedirs(DIR + sub, exist_ok=True)
    copy_mod(SRC, DIR)
    lua = LuaRuntime(unpack_returned_tuples=True); g = lua.globals(); g.DIR = DIR; g.BLEND = str(blend)
    g.PYMK = lambda p: (os.makedirs(p, exist_ok=True), True)[1]
    lua.execute(open(T + '/harness_net.lua').read()); lua.execute(open(T + '/harness_bm.lua').read())
    lua.execute('R = {}'); lua.execute(LUA)
    R = dict(g.R); shutil.rmtree(DIR, ignore_errors=True)
    return R
res = []
def chk(n, ok, x=''):
    res.append(bool(ok)); print(('PASS ' if ok else 'FAIL ') + n + (('   [%s]' % (str(x)[:300],)) if x != '' else ''))
A = run(3); f = lambda k: round(A[k], 2)
chk('S1. en onboard el eje a fondo mueve la camara a chase.onboard_speed (5 m/s)', 4.7 < A['onb'] < 5.3, f('onb'))
chk('S2. al pasar a la orbita libre con el eje empujado la velocidad no salta: empieza en la de onboard', 4.7 < A['of0'] < 6.5, f('of0'))
chk('S3. a mitad del cambio va entre las dos, y al acabar (3 s) es la de la camara libre (20 m/s)', A['of0'] < A['of1'] < 19 and 19.5 < A['of2'] < 20.5, (f('of0'), f('of1'), f('of2')))
chk('S4. de vuelta a onboard baja igual: a mitad va entre las dos y al acabar es la de onboard', 5.5 < A['ob1'] < 19 and 4.7 < A['ob2'] < 5.3, (f('ob1'), f('ob2')))
B = run(0)
chk('S5. con chase.speed_blend = 0 cambia de golpe, como antes', 19.5 < B['of0'] < 20.5 and 4.7 < B['ob2'] < 5.3, (round(B['of0'], 2), round(B['ob1'], 2), round(B['ob2'], 2)))
chk('S6. ni un ERROR en el log', 'ERROR' not in A['log'] and 'ERROR' not in B['log'])
print('%d / %d' % (sum(res), len(res)))
