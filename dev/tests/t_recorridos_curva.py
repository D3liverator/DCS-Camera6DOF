# v0.44.0 (el usuario: forma siempre redondeada, velocidad por tramo en m/s y transicion suave entre tramos): curva de route.lua
# (RT.curve) sola. Forma = B-spline cubica uniforme; ritmo = velocidad del tramo, con transicion de `blend` s entre tramos, arranque
# y frenada sin bucle, paradas donde la forma da la vuelta y tramos que solo giran (sus segundos).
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
  local C = { vec = V, motion = MO, cfg = { bookmarks = { duration = 1, route_time = 5, route_speed = 30, route_blend = 3 } }, log = function() end, now = function() return 0 end }
  return loadfile(dir .. 'route.lua')()(C), V
end''')
RT, V = mk(D)
mkcurve = lua.eval('''function(RT, V, keys, loop, blend)
  local r = { name = 'p', loop = loop, blend = blend, keys = {} }
  for i = 1, #keys do
    local k = keys[i]
    local yaw = math.rad(k[5] or 0)
    local F = { x = math.cos(yaw), y = 0, z = math.sin(yaw) }
    r.keys[i] = { p = { x = k[1], y = k[2], z = k[3] }, F = F, U = { x = 0, y = 1, z = 0 }, fov = k[6], t = k[4], v = k[7] }
  end
  return RT.curve(r)
end''')
def keys(L): return lua.table_from([lua.table_from(k) for k in L])
def ev(cv, t):
    p, q, fv, j = cv.eval(t)
    return (p.x, p.y, p.z), (q.w, q.x, q.y, q.z), fv, j
def curve(L, loop=False, blend=None): return mkcurve(RT, V, keys(L), loop, blend)
def yaw_of(q):                      # direccion F del cuaternion (rumbo en el plano x-z)
    F = lua.eval('function(V, w, x, y, z) local F = V.axes({ w = w, x = x, y = y, z = z }); return F.x, F.z end')(V, *q)
    return math.degrees(math.atan2(F[1], F[0]))
dist = lambda a, b: math.sqrt(sum((a[i] - b[i]) ** 2 for i in range(3)))
STEP = 0.02
def speed(cv, t, e=1e-3): return dist(ev(cv, t + e)[0], ev(cv, t - e)[0]) / (2 * e)
def samples(cv, f, a=0, b=None):
    b = cv.total if b is None else b
    n = int((b - a) / STEP)
    return [f(a + i * STEP) for i in range(n + 1)]
N = None
# recta larga: 0 -> 1000 m a 50 m/s, transicion de 3 s
cv = curve([[0, 500, 0, 5, 0, 60], [1000, 500, 0, 5, 0, 60, 50]], blend=3)
chk('C1. sin bucle: empieza en el primero y acaba en el ultimo (posicion, rumbo y zoom)', dist(ev(cv, 0)[0], (0, 500, 0)) < 1e-6 and dist(ev(cv, cv.total)[0], (1000, 500, 0)) < 1e-6
    and abs(ev(cv, cv.total)[2] - 60) < 1e-9)
chk('C2. un tramo de 1000 m a 50 m/s con 3 s de arranque y frenada dura 1000/50 + 3 s', abs(cv.total - 23) < 0.05, round(cv.total, 3))
chk('C3. a mitad del tramo va a la velocidad del tramo; arranca y acaba parado', abs(speed(cv, cv.total / 2) - 50) < 0.2 and speed(cv, 0.002) < 0.5 and speed(cv, cv.total - 0.002) < 0.5,
    (round(speed(cv, cv.total / 2), 3), round(speed(cv, 0.002), 3)))
# dos tramos rectos (20 m/s y 80 m/s): transicion suave alrededor del keyframe
K2 = [[0, 500, 0, 5], [600, 500, 0, 5, 0, None, 20], [3000, 500, 0, 5, 0, None, 80]]
cv2 = curve(K2, blend=4)
sp = samples(cv2, lambda t: speed(cv2, t))
acc = [(sp[i + 1] - sp[i]) / STEP for i in range(len(sp) - 1)]
mid1 = [v for v in sp[int(5 / STEP):int(12 / STEP)]]
mid2 = [v for v in sp[int((cv2.total - 12) / STEP):int((cv2.total - 5) / STEP)]]
chk('C4. cada tramo va a su velocidad (20 y 80 m/s)', all(abs(v - 20) < 0.3 for v in mid1) and all(abs(v - 80) < 0.5 for v in mid2), (round(min(mid1), 2), round(max(mid2), 2)))
# transicion: tiempo entre el 5 % y el 95 % del cambio de 20 a 80
t5 = next(i * STEP for i, v in enumerate(sp) if i * STEP > 10 and v > 23)
t95 = next(i * STEP for i, v in enumerate(sp) if i * STEP > 10 and v > 77)
ja, ma = max(abs(acc[i + 1] - acc[i]) for i in range(len(acc) - 1)), max(abs(a) for a in acc)
chk('C5. el cambio de velocidad entre tramos dura unos blend s (4 s) y la aceleracion cambia sin saltos', 2 < t95 - t5 < 4.5 and ja < 0.15 * ma, (round(t95 - t5, 2), round(ja, 3), round(ma, 2)))
xs = samples(cv2, lambda t: ev(cv2, t)[0][0])
chk('C6. en recta nunca retrocede', all(xs[i + 1] >= xs[i] - 1e-6 for i in range(len(xs) - 1)))
# esquinas: cuadrado abierto. Redondeado: sin cambios bruscos de direccion ni saltos de velocidad
KQ = [[0, 0, 0, 5], [500, 0, 0, 5, 0, None, 40], [500, 0, 500, 5, 0, None, 40], [0, 0, 500, 5, 0, None, 40]]
cvq = curve(KQ)
P = samples(cvq, lambda t: ev(cvq, t)[0])
a2 = max(dist((P[i + 1][0] - 2 * P[i][0] + P[i - 1][0], P[i + 1][1] - 2 * P[i][1] + P[i - 1][1], P[i + 1][2] - 2 * P[i][2] + P[i - 1][2]), (0, 0, 0)) / STEP ** 2 for i in range(1, len(P) - 1))
spq = samples(cvq, lambda t: speed(cvq, t), 4, cvq.total - 4)
chk('C7. esquinas redondeadas: aceleracion limitada y velocidad constante (40 m/s) en todo el recorrido', a2 < 40 and all(abs(v - 40) < 0.6 for v in spq), (round(a2, 2), round(min(spq), 2), round(max(spq), 2)))
# la forma se acerca a los keyframes de en medio (B-spline: no pasa exactamente)
near = min(min(dist(p, KQ[1][:3]) for p in P), 999)
chk('C8. la curva pasa cerca de los keyframes de en medio (en una esquina de 90 grados, a 1/6 de la diagonal)', near < 500 * math.sqrt(2) / 6 + 1, round(near, 2))
# bucle: continuo al dar la vuelta, sin paradas
KL = [[0, 100, 0, 4, 0, None, 30], [400, 100, 0, 4, 0, None, 60], [400, 100, 400, 4, 0, None, 30], [0, 100, 400, 4, 0, None, 60]]
cvl = curve(KL, True, 2)
tot = cvl.total
pa, pb = ev(cvl, tot - 1e-4)[0], ev(cvl, 1e-4)[0]
va, vb = speed(cvl, tot - 3e-3), speed(cvl, 3e-3)
spl = samples(cvl, lambda t: speed(cvl, t))
chk('C9. bucle: al dar la vuelta la posicion y la velocidad siguen igual, sin parar', dist(pa, pb) < 0.1 and abs(va - vb) < 0.02 * va and min(spl) > 25, (round(dist(pa, pb), 4), round(va, 2), round(vb, 2), round(min(spl), 2)))
# tramo que solo gira (dos keyframes en el mismo sitio): para, gira en sus segundos (6) y sigue
cvh = curve([[0, 0, 0, 3, 0], [300, 0, 0, 3, 0, None, 30], [300, 0, 0, 6, 90, None, 30], [600, 0, 0, 3, 90, None, 30]], blend=2)
ts = samples(cvh, lambda t: t)
still = [t for t in ts if dist(ev(cvh, t)[0], (300, 0, 0)) < 0.2]
yw = [yaw_of(ev(cvh, t)[1]) for t in still]
chk('C10. tramo que solo gira: quieto unos 6 s mientras gira de 0 a 90', 5.5 < (still[-1] - still[0]) < 8 and min(yw) < 1 and max(yw) > 89 and abs(cvh.total - (300 / 30 * 2 + 2 * 2 + 6)) < 0.1,
    (round(still[-1] - still[0], 2), round(cvh.total, 2)))
# ida y vuelta: A, B, A (la forma da la vuelta en B): para alli y vuelve
cv3 = curve([[0, 500, 0, 4], [300, 500, 0, 4, 0, None, 30], [0, 500, 0.01, 4, 0, None, 30]], blend=2)
xs3 = samples(cv3, lambda t: ev(cv3, t)[0][0])
far = max(xs3); i3 = xs3.index(far)
chk('C11. ida y vuelta (A, B, A): va parada en la vuelta y no tiembla', speed(cv3, i3 * STEP) < 1 and all(xs3[i + 1] >= xs3[i] - 1e-6 for i in range(i3)) and all(xs3[i + 1] <= xs3[i] + 1e-6 for i in range(i3, len(xs3) - 1)),
    (round(far, 2), round(speed(cv3, i3 * STEP), 3)))
# bucle de dos keyframes: ida y vuelta para siempre
cv4 = curve([[0, 500, 0, 4, 0, None, 30], [300, 500, 0, 4, 0, None, 30]], True, 2)
sp4 = samples(cv4, lambda t: speed(cv4, t))
xs4 = samples(cv4, lambda t: ev(cv4, t)[0][0])
chk('C12. bucle de dos keyframes: va de uno a otro y vuelve (llega a los dos), parando en cada extremo', cv4.total > 20 and min(sp4) < 1.5 and max(sp4) < 31 and all(v == v for v in sp4)
    and min(xs4) < 0.5 and max(xs4) > 299.5, (round(cv4.total, 2), round(min(sp4), 2), round(max(sp4), 2), round(min(xs4), 2), round(max(xs4), 2)))
# bucle con una parada que no esta en el keyframe 1 (ida y vuelta en el 3): empieza en el keyframe 1 y es continuo
cv5 = curve([[0, 0, 0, 4, 0, None, 30], [300, 0, 0, 4, 0, None, 30], [300, 0, 300, 4, 0, None, 30], [300, 0, 0.01, 4, 0, None, 30], [0, 0, 300, 4, 0, None, 30]], True, 2)
p0 = ev(cv5, 0)[0]
k1 = cv5.posOfS(0)
sp5 = samples(cv5, lambda t: speed(cv5, t))
jumps = max(dist(ev(cv5, i * STEP)[0], ev(cv5, (i + 1) * STEP)[0]) for i in range(int(cv5.total / STEP)))
chk('C13. bucle con parada a mitad: empieza en el keyframe 1, es continuo y para en la vuelta', dist(p0, (k1.x, k1.y, k1.z)) < 0.5 and jumps < 31 * STEP * 1.2 and min(sp5) < 1.5 and dist(ev(cv5, cv5.total - 1e-4)[0], ev(cv5, 1e-4)[0]) < 0.1,
    (round(dist(p0, (k1.x, k1.y, k1.z)), 3), round(jumps, 3), round(min(sp5), 2)))
# recorrido de antes de la v0.44.0 (sin v): la velocidad sale de su tiempo
cv6 = curve([[0, 500, 0, 5], [1000, 500, 0, 10]], blend=0)
chk('C14. sin velocidad guardada: la del tiempo del tramo (1000 m en 10 s = 100 m/s)', abs(speed(cv6, 5) - 100) < 0.5 and abs(cv6.V[2] - 100) < 0.5, round(speed(cv6, 5), 2))
# zoom y giro siguen el mismo parametro: suaves y entre los valores de los keyframes
KF = [[0, 0, 0, 5, 0, 60], [500, 0, 0, 5, 30, 20, 50], [1000, 0, 0, 5, 60, 80, 50]]
cvf = curve(KF)
fv = samples(cvf, lambda t: ev(cvf, t)[2]); yv = samples(cvf, lambda t: yaw_of(ev(cvf, t)[1]))
chk('C15. zoom y rumbo: sin saltos, entre el menor y el mayor, y exactos en los extremos', all(19.9 <= v <= 80.1 for v in fv) and max(abs(fv[i + 1] - fv[i]) for i in range(len(fv) - 1)) < 1
    and abs(fv[0] - 60) < 1e-6 and abs(fv[-1] - 80) < 0.01 and max(abs(yv[i + 1] - yv[i]) for i in range(len(yv) - 1)) < 1 and abs(yv[-1] - 60) < 0.05, (round(min(fv), 2), round(max(fv), 2), round(yv[-1], 3)))
# v0.45.1: bucles con keyframes en el mismo sitio
SQ = [[0, 100, 0, 4, 0, None, 30], [400, 100, 0, 4, 0, None, 30], [400, 100, 400, 4, 0, None, 30], [0, 100, 400, 4, 0, None, 30]]
cvA = curve(SQ + [[0, 100, 0, 4, 90, None, 30]], True, 2)          # el ultimo keyframe, en el sitio del primero
ts = samples(cvA, lambda t: t)
yA = [(t, yaw_of(ev(cvA, t)[1])) for t in ts if dist(ev(cvA, t)[0], cvA.posOfS(0) and (cvA.posOfS(0).x, cvA.posOfS(0).y, cvA.posOfS(0).z)) < 0.3]
chk('C17. bucle con el ultimo keyframe en el sitio del primero: llega hasta alli, para y gira alli (no en el keyframe anterior)',
    abs(cvA.Sk[5] - cvA.Sk[6]) < 1 and cvA.Sk[5] - cvA.Sk[4] > 300 and len(yA) > 150 and max(y for _, y in yA) > 80, (round(cvA.Sk[4], 1), round(cvA.Sk[5], 1), round(cvA.Sk[6], 1), len(yA)))
cvB = curve([SQ[0], [0, 100, 0, 4, 90, None, 30]] + SQ[1:], True, 2)   # el segundo, en el sitio del primero
chk('C18. bucle con el segundo keyframe en el sitio del primero: gira al empezar y luego da la vuelta entera', cvB.Sk[2] < 1 and cvB.Sk[3] > 300 and abs(cvB.T[2] - 4) < 0.01, (round(cvB.Sk[2], 2), round(cvB.Sk[3], 1), cvB.T[2]))
cvC = curve([[0, 100, 0, 4, a] for a in (0, 90, 180)], True, 2)        # todos en el mismo sitio: solo gira, en bucle
pC = [ev(cvC, t) for t in (0.5, 3, 6, 9, 11.5)]
chk('C19. bucle con todos los keyframes en el mismo sitio (solo gira): posicion valida y el rumbo va pasando por los de los keyframes',
    abs(cvC.total - 12) < 1e-6 and all(dist(x[0], (0, 100, 0)) < 1e-6 for x in pC) and abs(yaw_of(ev(cvC, 4)[1]) - 90) < 0.5 and abs(abs(yaw_of(ev(cvC, 8)[1])) - 180) < 0.5,
    (cvC.total, [round(yaw_of(x[1]), 1) for x in pC]))
one = curve([[1, 2, 3, 5]])
chk('C16. un solo keyframe: se queda en el', dist(ev(one, 2)[0], (1, 2, 3)) < 1e-9 and one.total == 0)
# v0.46.0: la curva hecha a trozos (para el estado: un poco en cada fotograma) es la misma que hecha de una vez
sl = lua.eval('''function(RT, n, loop)
  math.randomseed(11)
  local r = { name = 'p', loop = loop, keys = {} }
  for i = 1, n do
    local a = i / n * 2 * math.pi
    r.keys[i] = { p = { x = 2000 * math.cos(a) + math.random() * 80, y = 100 + math.random() * 40, z = 2000 * math.sin(a) + math.random() * 80 },
      F = { x = math.cos(a), y = 0, z = math.sin(a) }, U = { x = 0, y = 1, z = 0 }, fov = 40 + math.random() * 40, t = 5, v = 10 + math.random() * 60 }
  end
  local a, b, k = RT.curve(r), RT.curveSliced(r)
  local worst = math.abs(a.total - b.total)
  for i = 0, 400 do
    local t = a.total * i / 400
    local pa, qa, fa = a.eval(t); local pb, qb, fb = b.eval(t)
    worst = math.max(worst, math.abs(pa.x - pb.x), math.abs(pa.y - pb.y), math.abs(pa.z - pb.z), math.abs(qa.w - qb.w), math.abs(qa.x - qb.x), math.abs(fa - fb))
  end
  return worst, k, a.total
end''')
w40, k40, t40 = sl(RT, 40, True); w25, k25, _ = sl(RT, 25, False); w3, k3, _ = sl(RT, 3, False)
chk('C20. v0.46.0: hecha a trozos sale la misma curva (bucle de 40 keyframes y abierta de 25), en muchos trozos; una de 3 keyframes, en muy pocos',
    w40 == 0 and w25 == 0 and w3 == 0 and k40 >= 12 and k25 >= 8 and k3 <= 6 and t40 > 60, (w40, w25, w3, k40, k25, k3, round(t40, 1)))
print('RESULT %d fails' % fails); sys.exit(1 if fails else 0)
