# v0.42.0 (el usuario: los recorridos se pasaban de los keyframes y volvian, "elasticos"): curva de route.lua (RT.curve) sola.
# Forma = Catmull-Rom centripeta con tangentes recortadas; ritmo = distancia monotona en el tiempo; giro y zoom monotonos.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import math
from lupa.lua51 import LuaRuntime
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
D = os.path.join(SRC, 'Scripts', 'Camera6DOF') + '/'
fails = 0
def chk(n, ok, i=''):
    global fails
    if not ok: fails += 1
    print(('PASS ' if ok else 'FAIL ') + n + (('   [' + str(i)[:300] + ']') if i != '' else ''))
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute("package.preload['lfs'] = function() return { writedir = function() return '/tmp/' end, attributes = function() return nil end } end")
mk = lua.eval('''function(dir)
  local V = dofile(dir .. 'vec.lua')
  local MO = loadfile(dir .. 'motion.lua')(V)
  local C = { vec = V, motion = MO, cfg = { bookmarks = { duration = 1, route_time = 5 } }, log = function() end, now = function() return 0 end }
  return loadfile(dir .. 'route.lua')()(C), V
end''')
RT, V = mk(D)
mkcurve = lua.eval('''function(RT, V, keys, loop)
  local r = { name = 'p', loop = loop, keys = {} }
  for i = 1, #keys do
    local k = keys[i]
    local yaw = math.rad(k[5] or 0)
    local F = { x = math.cos(yaw), y = 0, z = math.sin(yaw) }
    r.keys[i] = { p = { x = k[1], y = k[2], z = k[3] }, F = F, U = { x = 0, y = 1, z = 0 }, fov = k[6], t = k[4] }
  end
  return RT.curve(r)
end''')
def keys(L): return lua.table_from([lua.table_from(k) for k in L])
def ev(cv, t):
    p, q, fv, j = cv.eval(t)
    return (p.x, p.y, p.z), (q.w, q.x, q.y, q.z), fv, j
def curve(L, loop=False): return mkcurve(RT, V, keys(L), loop)
def yaw_of(q):                      # direccion F del cuaternion (rumbo en el plano x-z)
    F = lua.eval('function(V, w, x, y, z) local F = V.axes({ w = w, x = x, y = y, z = z }); return F.x, F.z end')(V, *q)
    return math.degrees(math.atan2(F[1], F[0]))
dist = lambda a, b: math.sqrt(sum((a[i] - b[i]) ** 2 for i in range(3)))
STEP = 0.01
# keyframes mal repartidos: dos juntos y uno lejos (la curva de antes se pasaba del de en medio y volvia)
K1 = [[0, 1000, 0, 5, 0, 60], [10, 1000, 0, 5, 10, 20], [1000, 1000, 0, 5, 12, 22], [1010, 1000, 40, 5, 90, 90]]
cv = curve(K1)
T = [0, 5, 10, 15]
chk('C1. pasa por cada keyframe en su tiempo (posicion, rumbo y zoom)', all(dist(ev(cv, T[i])[0], K1[i][:3]) < 1e-6 and abs(yaw_of(ev(cv, T[i])[1]) - K1[i][4]) < 1e-3
    and abs(ev(cv, T[i])[2] - K1[i][5]) < 1e-9 for i in range(4)), [round(dist(ev(cv, T[i])[0], K1[i][:3]), 6) for i in range(4)])
xs = [ev(cv, i * STEP)[0][0] for i in range(int(15 / STEP) + 1)]
chk('C2. keyframes mal repartidos: la x avanza siempre (nunca se pasa ni vuelve) y no sale de 0..1010', all(xs[i + 1] >= xs[i] - 1e-9 for i in range(len(xs) - 1)) and min(xs) >= -1e-9 and max(xs) <= 1010 + 1e-9,
    (min(xs), max(xs), min(xs[i + 1] - xs[i] for i in range(len(xs) - 1))))
def speed(cv, t, e=1e-3): return dist(ev(cv, t + e)[0], ev(cv, t - e)[0]) / (2 * e)
sp = [speed(cv, i * STEP) for i in range(1, int(15 / STEP))]
jump = max(abs(speed(cv, t - 2e-3) - speed(cv, t + 2e-3)) for t in (5, 10))
chk('C3. la velocidad no salta al pasar por un keyframe', jump < 0.02 * max(sp), (round(jump, 3), round(max(sp), 1)))
chk('C4. sin bucle arranca y acaba parado', speed(cv, 0.002, 1e-3) < 0.05 * max(sp) and speed(cv, 15 - 0.002, 1e-3) < 0.05 * max(sp), (speed(cv, 0.002), speed(cv, 14.998)))
yaws = [yaw_of(ev(cv, i * STEP)[1]) for i in range(int(15 / STEP) + 1)]
fovs = [ev(cv, i * STEP)[2] for i in range(int(15 / STEP) + 1)]
seg_ok = lambda vals, a, b, va, vb: all(min(va, vb) - 1e-6 <= v <= max(va, vb) + 1e-6 for v in vals[int(a / STEP):int(b / STEP) + 1])
chk('C5. rumbo (0, 10, 12, 90 grados): en cada tramo entre los dos keyframes, sin pasarse', all(seg_ok(yaws, T[i], T[i + 1], K1[i][4], K1[i + 1][4]) for i in range(3)),
    [(round(min(yaws[int(T[i] / STEP):int(T[i + 1] / STEP)]), 2), round(max(yaws[int(T[i] / STEP):int(T[i + 1] / STEP)]), 2)) for i in range(3)])
chk('C6. zoom (60, 20, 22, 90): en cada tramo entre los dos keyframes, sin pasarse', all(seg_ok(fovs, T[i], T[i + 1], K1[i][5], K1[i + 1][5]) for i in range(3)),
    [(round(min(fovs[int(T[i] / STEP):int(T[i + 1] / STEP)]), 2), round(max(fovs[int(T[i] / STEP):int(T[i + 1] / STEP)]), 2)) for i in range(3)])
# ida y vuelta: A, B, A (la forma da la vuelta en B): llega a B parada y no la pasa
cv2 = curve([[0, 500, 0, 4], [300, 500, 0, 4], [0, 500, 0.01, 4]])
far = max(ev(cv2, i * STEP)[0][0] for i in range(int(8 / STEP) + 1))
chk('C7. ida y vuelta (A, B, A): no pasa de B y en B va parada', far <= 300 + 1e-6 and speed(cv2, 4, 1e-3) < 1, (round(far, 4), round(speed(cv2, 4, 1e-3), 3)))
# zigzag en el plano: en cada tramo avanza siempre hacia el keyframe siguiente (proyeccion sobre la cuerda creciente)
KZ = [[0, 0, 0, 3], [100, 0, 0, 3], [100, 0, 10, 3], [400, 0, 10, 3], [400, 0, 200, 3], [420, 0, 200, 3]]
cvz = curve(KZ); okz = True
for i in range(len(KZ) - 1):
    a, b = KZ[i][:3], KZ[i + 1][:3]; c = [b[m] - a[m] for m in range(3)]
    pr = [sum((ev(cvz, i * 3 + s * 0.01)[0][m] - a[m]) * c[m] for m in range(3)) for s in range(301)]
    okz = okz and all(pr[s + 1] >= pr[s] - 1e-6 for s in range(300))
chk('C8. zigzag con tramos de 10 m y de 300 m: en ningun tramo retrocede', okz)
# bucle: continuo en posicion y velocidad al dar la vuelta
KL = [[0, 100, 0, 4], [200, 100, 0, 4], [200, 100, 200, 4], [0, 100, 200, 4]]
cvl = curve(KL, True); tot = cvl.total
pa, pb = ev(cvl, tot - 1e-4)[0], ev(cvl, 1e-4)[0]
va, vb = speed(cvl, tot - 3e-3, 1e-3), speed(cvl, 3e-3, 1e-3)
chk('C9. bucle: al dar la vuelta la posicion y la velocidad siguen igual (sin parar)', dist(pa, pb) < 0.1 and abs(va - vb) < 0.02 * va and va > 10, (round(dist(pa, pb), 4), round(va, 2), round(vb, 2)))
# dos keyframes en el mismo sitio (girar sin moverse): la posicion no se mueve en ese tramo
cvh = curve([[0, 0, 0, 3, 0], [50, 0, 0, 3, 0], [50, 0, 0, 3, 90], [100, 0, 0, 3, 90]])
still = max(dist(ev(cvh, 3 + s * 0.01)[0], (50, 0, 0)) for s in range(301))
chk('C10. dos keyframes en el mismo sitio: la camara gira sin moverse en ese tramo', still < 1e-6, still)
one = curve([[1, 2, 3, 5]])
chk('C11. un solo keyframe: se queda en el', dist(ev(one, 2)[0], (1, 2, 3)) < 1e-9 and one.total == 0)
print('RESULT %d fails' % fails); sys.exit(1 if fails else 0)
