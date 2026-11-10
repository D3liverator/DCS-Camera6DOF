# v0.13.2: camara colocada por el hook en todas las vistas que siguen aviones (hook_camera). Export manda como ha calculado la
# camara (mensaje 'ob': l / w onboard, t persecucion y orbita, a seguimiento) y el hook la corrige con los aviones de ese fotograma.
# Hay pasos de tiempo de 19 / 21 ms que Export no puede prever (como en multijugador): con el hook, el avion queda quieto en el encuadre.
# Ademas, Export no ve la correccion (lee la camara que puso el): con y sin hook calcula exactamente las mismas camaras.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile
from lupa.lua51 import LuaRuntime
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
T = os.path.dirname(os.path.abspath(__file__))
def chk(n, c, i=None): print(('PASS ' if c else 'FAIL ') + n + ('   [%s]' % (i,) if i is not None else ''))

def run(on):
    DIR = tempfile.mkdtemp(prefix='dcs_v0132_') + '/'
    for sub in ('Scripts/Hooks', 'Scripts/Camera6DOF', 'Logs', 'Config'): os.makedirs(DIR + sub, exist_ok=True)
    shutil.copy(SRC + 'Scripts/Hooks/Camera6DOF-hook.lua', DIR + 'Scripts/Hooks/Camera6DOF-hook.lua')
    for f in os.listdir(SRC + 'Scripts/Camera6DOF'): shutil.copy(SRC + 'Scripts/Camera6DOF/' + f, DIR + 'Scripts/Camera6DOF/' + f)
    lua = LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR = DIR
    lua.globals().PYMK = lambda p: (os.makedirs(p, exist_ok=True), True)[1]
    lua.globals().HOOKON = on
    lua.execute(open(T + '/harness_net.lua').read()); lua.execute(open(T + '/harness_bm.lua').read())
    lua.execute(r"""
cfgfile("return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, hook_camera="..tostring(HOOKON)..", "..
  "axes={ forward={src='JOY_Y'}, pan={src='JOY_RX'}, tilt={src='JOY_RZ'}, roll={src='JOY_RY'}, up={src='JOY_Z'}, right={src='JOY_X'} }, "..
  "bookmarks={duration=2}, views={ buttons='select' }, track={radius=3000, smoothing=0.3, rate=120, compensate=0, stabilize=0.2}, "..
  "chase={ toggle=true, distance=60, elevation=10, azimuth=180, frame='heading', lag=0, stabilize=0, orbit_rate=60, zoom_rate=1, min_distance=10, max_distance=3000, onboard_speed=5, onboard_turn=45 } }")
W=newWorld(); W.FPS=50
W.MT=0; W.env.LoGetModelTime=function() return W.MT end; LoGetModelTime=W.env.LoGetModelTime
W.obj.dh=0.3
-- API de Export en el hook: como en DCS, la camara que pone el hook es la que se dibuja y la que lee Export al empezar el fotograma
HS={}
Export={ LoGetObjectById=W.env.LoGetObjectById, LoGetModelTime=W.env.LoGetModelTime,
         LoSetCameraPosition=function(c) W.cam=c; HS[#HS+1]={c=c, fr=W.objFrame(), n=NF} end }
RS=12345
function rnd() RS=(RS*1103515245+12345)%2147483648; return RS/2147483648 end
NF=0
EX={}          -- camara que pone Export en cada fotograma (W.cam al acabar: Export va despues del hook)
function step(n) for k=1,n do
  NF=NF+1
  -- pasos de tiempo raros (como en multijugador): uno de cada cinco avanza 19 o 21 ms y Export no lo puede saber
  local r=rnd(); local dl=(r<0.1) and -0.001 or (r<0.2 and 0.001 or 0); local v=W.obj.vel
  W.obj.pos={x=W.obj.pos.x+v.x*dl, y=W.obj.pos.y+v.y*dl, z=W.obj.pos.z+v.z*dl}
  W.MT=W.MT+0.02+dl; W.frame(1)
  local c=W.cam; EX[NF]={p={x=c.p.x,y=c.p.y,z=c.p.z}, x={x=c.x.x,y=c.x.y,z=c.x.z}, A={x=W.obj.pos.x,y=W.obj.pos.y,z=W.obj.pos.z}}
end end
function send(f, op) BUS.send(47713, string.format('C6R1 %d %s %s', os.time()*1000, f, op or 'tap')) end
function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
W.freecam(); step(10)
-- 1) seguimiento desde una camara quieta a 600 m de la trayectoria
do local p=W.obj.pos; W.cam={p={x=p.x+300,y=p.y+100,z=p.z+600},x={x=0,y=0,z=-1},y={x=0,y=1,z=0},z={x=1,y=0,z=0}} end
step(3); send('track','on'); step(150); M1=NF; step(100); M2=NF
send('track','off'); step(20)
-- 2) orbita
send('take_orbit'); step(400); M3=NF; step(100); M4=NF
-- 3) onboard
send('take_onboard'); step(400); M5=NF; step(100); M6=NF
send('take_free'); step(30); M7=NF; N7=#HS; step(20); N8=#HS
HL=slurp(DIR..'Logs/Camera6DOF_Hook.log'); EL=slurp(DIR..'Logs/Camera6DOF_Export.log'); PR=slurp(DIR..'Logs/Camera6DOF_HookCamera.log')
""")
    G = lua.globals()
    # lo que se dibuja: la camara del hook si la puso en ese fotograma; si no, la de Export del fotograma anterior
    hs = {}
    for k in range(1, len(G.HS) + 1):
        e = G.HS[k]; hs[e.n] = e
    ex = {k: G.EX[k] for k in range(1, int(G.NF) + 1)}
    out = dict(M=[G.M1, G.M2, G.M3, G.M4, G.M5, G.M6], N7=G.N7, N8=G.N8, HL=G.HL, EL=G.EL, PR=G.PR)
    out['hs'] = {n: ((e.c.p.x, e.c.p.y, e.c.p.z), (e.c.x.x, e.c.x.y, e.c.x.z), (e.c.y.x, e.c.y.y, e.c.y.z), (e.fr.p.x, e.fr.p.y, e.fr.p.z),
                     [(e.fr[a].x, e.fr[a].y, e.fr[a].z) for a in 'xyz']) for n, e in hs.items()}
    out['ex'] = {n: ((c.p.x, c.p.y, c.p.z), (c.x.x, c.x.y, c.x.z), (c.A.x, c.A.y, c.A.z)) for n, c in ex.items()}
    shutil.rmtree(DIR, ignore_errors=True)
    return out

import math
def sub(a, b): return tuple(x - y for x, y in zip(a, b))
def dot(a, b): return sum(x * y for x, y in zip(a, b))
def norm(a): return math.sqrt(dot(a, a))
def screen(cp, cx, A):         # angulo (grados) entre el eje de la camara y el avion
    d = sub(A, cp); return math.degrees(math.acos(max(-1, min(1, dot(d, cx) / norm(d)))))

ON, OFF = run('true'), run('false')
M = ON['M']
# 1) seguimiento: donde queda el avion en el encuadre, de un fotograma al siguiente
def jumpsTrack(o, rng, hook):
    r = []
    for n in rng:
        if hook:
            if any(m not in o['hs'] for m in (n - 2, n - 1, n)): continue
            v = [screen(o['hs'][m][0], o['hs'][m][1], o['hs'][m][3]) for m in (n - 2, n - 1, n)]
        else:
            # sin hook se dibuja la camara de Export del fotograma anterior con el avion de este
            v = [screen(o['ex'][m - 1][0], o['ex'][m - 1][1], o['ex'][m][2]) for m in (n - 2, n - 1, n)]
        r.append(abs(v[2] - 2 * v[1] + v[0]))
    return max(r) if r else 99, len(r)
jh, nh = jumpsTrack(ON, range(int(M[0]) + 1, int(M[1]) + 1), True)
jo, no = jumpsTrack(OFF, range(int(M[0]) + 1, int(M[1]) + 1), False)
# en el seguimiento la camara apunta a un punto filtrado (no va pegada al avion): el paso raro se ve igual con y sin el hook (es el
# avion que de verdad avanza mas en ese fotograma, como en la F11 de DCS); el hook solo quita el error de prevision y no empeora nada
chk('A1. seguimiento: con el hook el avion no salta mas en el encuadre que sin el', nh > 90 and jh <= jo * 1.1, (round(jh, 4), round(jo, 4), nh))
# 2) orbita: posicion de la camara respecto al avion que se dibuja
def jumpsRel(o, rng, hook, body=False):
    r = []
    for n in rng:
        if hook:
            if any(m not in o['hs'] for m in (n - 2, n - 1, n)): continue
            v = [sub(o['hs'][m][0], o['hs'][m][3]) for m in (n - 2, n - 1, n)]
            if body: v = [tuple(dot(x, o['hs'][m][4][i]) for i in range(3)) for x, m in zip(v, (n - 2, n - 1, n))]
        else:
            v = [sub(o['ex'][m - 1][0], o['ex'][m][2]) for m in (n - 2, n - 1, n)]
        r.append(norm(tuple(c - 2 * b + a for a, b, c in zip(*v))))
    return max(r) if r else 99, len(r)
jh, nh = jumpsRel(ON, range(int(M[2]) + 1, int(M[3]) + 1), True)
jo, no = jumpsRel(OFF, range(int(M[2]) + 1, int(M[3]) + 1), False)
chk('O1. orbita: con el hook la camara va con el avion (segunda diferencia de la posicion relativa mucho menor que sin el)', nh > 90 and jh < jo / 4, (round(jh, 4), round(jo, 4), nh))
jh, nh = jumpsRel(ON, range(int(M[4]) + 1, int(M[5]) + 1), True, True)
chk('B1. onboard: pegada al avion (segunda diferencia de la posicion en ejes del avion < 1 mm)', nh > 90 and jh < 0.001, (round(jh, 4), nh))
chk('F1. en Libre sin seguimiento el hook deja de ponerla', ON['N8'] == ON['N7'], (ON['N7'], ON['N8']))
# 3) Export no ve la correccion: con y sin hook pone las mismas camaras
dmax = 0
for n in [n for a, b in ((M[0], M[1]), (M[2], M[3]), (M[4], M[5])) for n in range(int(a), int(b) + 1)]:
    a, b = ON['ex'][n], OFF['ex'][n]
    dmax = max(dmax, norm(sub(a[0], b[0])), norm(sub(a[1], b[1])) * 100)
chk('E1. Export calcula las mismas camaras con y sin el hook (no se le suma la correccion; < 1 cm)', dmax < 0.01, dmax)
chk('L1. el log del hook dice los modos (seguimiento, persecucion, onboard)', all(s in ON['HL'] for s in ('empieza: seguimiento', 'empieza: persecucion', 'empieza: onboard')))
chk('L2. sin errores', 'ERROR' not in ON['HL'] and 'ERROR' not in ON['EL'] and 'ERROR' not in OFF['EL'])
