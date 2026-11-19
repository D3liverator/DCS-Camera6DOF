# v0.40.1 (el usuario: "el paso de onboard a orbita libre no suaviza el movimiento; la posicion de la camara da un salto brusco").
# En onboard la camara va rigida con el avion (gira con el); en la orbita libre solo se lleva su desplazamiento. Al cambiar, la
# camara dejaba de golpe de girar alrededor del avion (a 15 m de un avion que vira, 4,5 m/s que se paraban en un fotograma) y, con
# el eje empujado, se paraba un instante. Ahora se suelta del avion poco a poco, en chase.speed_blend s, y los ejes siguen como iban.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile
from lupa.lua51 import LuaRuntime
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
T = os.path.dirname(os.path.abspath(__file__))
fails = 0
def chk(n, ok, i=''):
    global fails
    if not ok: fails += 1
    print(('PASS ' if ok else 'FAIL ') + n + (('   [' + str(i)[:300] + ']') if i != '' else ''))
LUA = r"""
cfgfile("return { language='es', smoothing=0.15, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, axes={ forward={src='JOY_Y', invert=false} }, "..
  "speed={move=160, turn=55}, bookmarks={duration=1}, view_transition={duration=1, duration_long=1, max_distance=20000}, views={ buttons='select' }, track={radius=150}, "..
  "level={ roll="..LEVEL..", pitch=false, rate=90, smoothing=0.2, vertical_off=88.5, vertical_on=80 }, "..
  "chase={ toggle=true, distance=60, elevation=10, azimuth=180, frame='heading', lag=0, stabilize=0, orbit_rate=60, zoom_rate=1, min_distance=10, max_distance=3000, onboard_speed=5, onboard_turn=45, speed_blend="..BLEND.." } }")
local W=newWorld(); W.FPS=50; W.obj.vel={x=150,y=10,z=40}; W.obj.dh=0.3
W.freecam(); W.frame(30)
local function send(f, op) BUS.send(47713, string.format('C6R1 %d %s %s', os.time()*1000, f, op or 'tap')) end
local function rel() local o=W.obj.pos; return {x=W.cam.p.x-o.x,y=W.cam.p.y-o.y,z=W.cam.p.z-o.z} end
local function fwd() local F=W.cam.F or W.cam.x; return F end
send('take_onboard'); send('take_onboard'); W.frame(150)
if AXIS then W.axis('JOY_Y', 1); W.frame(60) end
local prev, pF = rel(), nil
R.d, R.len, R.yaw = {}, {}, {}
for i=1,260 do
  if i==11 then send('take_orbit_free') end
  W.frame(1); local r=rel()
  R.d[i]=math.sqrt((r.x-prev.x)^2+(r.y-prev.y)^2+(r.z-prev.z)^2); R.len[i]=math.sqrt(r.x^2+r.y^2+r.z^2); prev=r
end
do local fh=io.open(DIR..'Logs/Camera6DOF_Engine.log','rb'); R.log=fh and fh:read('*a') or ''; if fh then fh:close() end end
"""
def run(blend, axis=False, level='false'):
    DIR = tempfile.mkdtemp(prefix='dcs_suelta_') + '/'
    for sub in ('Scripts/Hooks', 'Scripts/Camera6DOF', 'Logs', 'Config'): os.makedirs(DIR + sub, exist_ok=True)
    copy_mod(SRC, DIR)
    lua = LuaRuntime(unpack_returned_tuples=True); g = lua.globals(); g.DIR = DIR; g.BLEND = str(blend); g.AXIS = axis; g.LEVEL = level
    g.PYMK = lambda p: (os.makedirs(p, exist_ok=True), True)[1]
    lua.execute(open(T + '/harness_net.lua').read()); lua.execute(open(T + '/harness_bm.lua').read())
    lua.execute('R = {}'); lua.execute(LUA)
    R = {'d': [g.R.d[i] for i in range(1, 261)], 'len': [g.R.len[i] for i in range(1, 261)], 'log': str(g.R.log)}
    shutil.rmtree(DIR, ignore_errors=True)
    return R
r = run(3); d = r['d']; v0 = d[5]
jump = max(abs(d[i] - d[i - 1]) for i in range(1, 260))
chk('S1. avion virando, sin tocar los ejes: en onboard la camara gira con el avion (se mueve respecto a el)', v0 > 0.05, v0)
chk('S2. al pasar a la orbita libre ese movimiento NO se para de golpe: sigue igual en el fotograma del cambio y los siguientes',
    all(abs(d[i] - v0) < 0.05 * v0 for i in range(10, 16)), d[8:16])
chk('S3. se va soltando sin saltos: ningun fotograma cambia mas de un 3 % de la velocidad inicial respecto al anterior', jump < 0.03 * v0, (jump, v0))
chk('S4. a mitad (1,5 s) va a la mitad mas o menos, y a los 3 s la camara ya no gira con el avion', 0.35 * v0 < d[85] < 0.65 * v0 and max(d[165:]) < 0.002 * v0 + 1e-6, (d[85], max(d[165:])))
chk('S5. la distancia al avion no cambia (gira alrededor de el, no se acerca ni se aleja)', max(r['len']) - min(r['len']) < 0.01, (min(r['len']), max(r['len'])))
r0 = run(0); d0 = r0['d']
chk('S6. con chase.speed_blend = 0, como antes: se suelta de golpe', d0[5] > 0.05 and max(d0[12:]) < 1e-6, d0[8:14])
ra = run(3, axis=True); da = ra['d']
chk('S7. con el eje empujado: la camara no se para al cambiar (antes, un fotograma parada y vuelta a arrancar)', min(da[9:20]) > 0.6 * da[5], da[5:20])
rl = run(3, level='true'); dl = rl['d']
chk('S8. con el nivelado: igual de suave', max(abs(dl[i] - dl[i - 1]) for i in range(1, 260)) < 0.05 * dl[5] and dl[5] > 0.05, dl[8:14])
chk('S9. sin errores en el log del motor', 'ERROR' not in r['log'] + ra['log'] + rl['log'])

# ---- v0.41.0: de la orbita libre a onboard, la camara se queda donde esta y se engancha al avion poco a poco (sin viaje)
LUA2 = LUA.replace("send('take_onboard'); send('take_onboard'); W.frame(150)", "send('take_orbit_free'); W.frame(250); PRE").replace(
    "if i==11 then send('take_orbit_free') end", "if i==11 then send('take_onboard') end; if i==AGAIN then send('take_onboard') end")
assert LUA2 != LUA
def run2(blend, axis=False, pre='', again=0):
    global LUA
    keep = LUA; LUA = LUA2.replace('PRE', pre).replace('AGAIN', str(again))
    try: return run(blend, axis)
    finally: LUA = keep
e = run2(3); d = e['d']
chk('E1. orbita libre con el avion virando: la camara no gira con el (quieta respecto a el)', max(d[:10]) < 1e-6, d[:10])
chk('E2. al tomar onboard no hay viaje ni salto: la camara sigue donde estaba y empieza a girar con el avion desde cero',
    max(d[10:14]) < 0.002 and 'se queda donde esta y se engancha' in e['log'], (d[8:16], e['log'][-300:]))
vf = sum(d[200:250]) / 50
chk('E3. se engancha sin saltos, a mitad va a la mitad y a los 3 s gira rigida con el avion (velocidad constante)',
    vf > 0.05 and max(abs(d[i] - d[i - 1]) for i in range(1, 260)) < 0.03 * vf and 0.35 * vf < d[85] < 0.65 * vf and max(abs(x - vf) for x in d[170:]) < 0.01 * vf, (vf, d[85], d[170]))
chk('E4. la distancia al avion no cambia', max(e['len']) - min(e['len']) < 0.01, (min(e['len']), max(e['len'])))
e0 = run2(0); d0 = e0['d']
chk('E5. con chase.speed_blend = 0 se engancha de golpe (rigida desde el primer fotograma), tambien sin viaje', min(d0[12:]) > 0.9 * vf and max(e0['len']) - min(e0['len']) < 0.01, d0[8:14])
ea = run2(3, axis=True); da = ea['d']
chk('E6. con el eje empujado: la camara no se para al cambiar', min(da[9:16]) > 0.5 * da[5] and da[5] > 0.05, da[5:16])
far = run2(3, pre="W.cam.p={x=W.obj.pos.x+800,y=W.obj.pos.y,z=W.obj.pos.z}; W.frame(5)")
chk('E7. a mas de 300 m del avion: el viaje de siempre a la camara onboard', 'se queda donde esta' not in far['log'] and far['len'][-1] < 100 and far['len'][9] > 300, (far['len'][9], far['len'][-1]))
g = run2(3, again=120)
chk('E8. Tomar onboard otra vez (ya enganchada): va a la camara elegida del avion', abs(g['len'][-1] - g['len'][100]) > 1, (g['len'][100], g['len'][-1]))
chk('E9. sin errores en el log del motor', 'ERROR' not in e['log'] + ea['log'] + far['log'] + g['log'])
print('RESULT %d fails' % fails); sys.exit(1 if fails else 0)
