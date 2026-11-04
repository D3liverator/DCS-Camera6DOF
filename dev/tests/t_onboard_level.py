# v0.11.4: nivelado en la vista onboard. Con la grabacion real del 4-11 (onboard en un avion que vira con hasta 42 grados de
# alabeo) se pide el nivelado (alabeo) a partir de los 70 s: la camara sigue en su sitio del avion, pero con el horizonte recto.
import sys, os, math, re, tempfile; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import numpy as np
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
T = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(os.path.dirname(T), 'grabador'))
import reproducir, c6r
def chk(n, c, i=None): print(('PASS ' if c else 'FAIL ') + n + ('   [%s]' % (i,) if i is not None else ''))
REC = os.path.join(T, 'fixtures', 'rec', 'real_20261104_090159_onboard.c6r.gz')
ID = '16803072'
LEVEL_T = 70.0

g = c6r.leer(REC); fr = c6r.fotogramas(g); t0 = fr[0][0]
raw = {}
for i, (t, ls) in enumerate(fr):
    for l in ls:
        if l.startswith('O ' + ID + ' '): raw[i] = [float(x) for x in l.split()[2:17]]
def body(o):
    r1 = np.array([o[6], o[9], o[12]]); r2 = np.array([o[7], o[10], o[13]]); M = np.array([r1, r2, np.cross(r1, r2)])
    return np.array(o[:3]), M[:, 0], M[:, 1], M[:, 2]
# nivelado (alabeo, codigo 2) en las ordenes Set desde LEVEL_T
L, tcur, n = [], None, 0
rx = re.compile(r'^(.*Camera6DOF_Set\((?:[^,]*,){9})([^,]*)(,.*)$')
for s in g.lineas:
    if s.startswith('F '): tcur = float(s.split()[1]) - t0
    if tcur is not None and tcur >= LEVEL_T and 'Camera6DOF_Set(' in s:
        m = rx.match(s)
        if m: s = m.group(1) + '2' + m.group(3); n += 1
    L.append(s)
g.lineas = L
p = tempfile.mktemp(suffix='.c6r'); c6r.escribir(g, p)
dump = tempfile.mktemp(suffix='.txt'); os.environ['C6R_DUMP'] = dump
reproducir.reproducir(p, SRC, camara_mod=True)
del os.environ['C6R_DUMP']
W = {}
for l in open(dump):
    x = l.split()
    if len(x) >= 11: W[int(x[0]) - 1] = np.array([float(v) for v in x[2:11]])
os.remove(dump); os.remove(p)
before, after = [], []
for i in sorted(W):
    ts = fr[i][0] - t0
    if (i + 1) not in raw: continue
    P, X, Y, Z = body(raw[i + 1]); w = W[i]; d = w[0:3] - P
    Fc, Uc = w[3:6], w[6:9]; Rc = np.cross(Fc, Uc)
    row = (np.dot(d, X), np.dot(d, Y), np.dot(d, Z), math.degrees(math.asin(max(-1, min(1, Rc[1])))),       # alabeo de la camara
           math.degrees(math.asin(max(-1, min(1, np.dot(Uc, Z))))), math.degrees(math.asin(max(-1, min(1, np.dot(Fc, Z))))))
    if 67 < ts < LEVEL_T - 0.5: before.append(row)
    elif LEVEL_T + 1.5 < ts < 83: after.append(row)
b, a = np.array(before), np.array(after)
chk('L0. ordenes con nivelado inyectadas', n > 10, n)
chk('L1. sin nivelado, la camara gira con el avion (alabeo de la camara de hasta mas de 10 grados)', len(b) > 200 and np.max(np.abs(b[:, 3])) > 10, round(float(np.max(np.abs(b[:, 3]))), 1))
chk('L2. con el nivelado, el horizonte queda recto aunque el avion alabee (alabeo de la camara < 0,5 grados)', len(a) > 800 and np.max(np.abs(a[:, 3])) < 0.5,
    (len(a), round(float(np.max(np.abs(a[:, 3]))), 3), round(float(np.max(np.abs(a[:, 4]))), 1)))
# (p99: un fotograma con un paso de simulacion de 18 ms en vez de 11 se sale, como sin nivelado: t_onboard_real.py)
P99 = lambda c, v: float(np.percentile(np.abs(a[:, c] - v), 99))
chk('L3. la camara sigue en su sitio del avion (6 m detras, 0,9 m debajo; p99 < 3 cm) y mirando adelante (< 0,5 grados)',
    P99(0, 6) < 0.03 and P99(1, -0.9) < 0.03 and P99(2, 0) < 0.03 and np.max(np.abs(a[:, 5])) < 0.5,
    tuple(round(P99(c, v), 3) for c, v in ((0, 6), (1, -0.9), (2, 0), (5, 0))))
