# Grabacion real de la vista onboard (4-11-2026, v0.11.2): al girar el avion la camara se desplazaba respecto a su sitio.
# v0.11.3: Heading / Pitch / Bank de LoGetObjectById no son la actitud del avion: Heading es el rumbo de la velocidad y Pitch le suma
# en vertical el angulo de ataque, asi que con alabeo sus ejes se apartan del morro (unos 10 grados con 60 de alabeo). La
# PositionAsMatrix trae mal la tercera componente (repite la segunda), pero sus dos primeras filas estan bien y la tercera es su
# producto vectorial: esa es la actitud de verdad (el avion vuela sin derrape) y DCS la pone al dia en cada fotograma.
import sys, os, math, tempfile; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import numpy as np
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
T = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(os.path.dirname(T), 'grabador'))
import reproducir, c6r
def chk(n, c, i=None): print(('PASS ' if c else 'FAIL ') + n + ('   [%s]' % (i,) if i is not None else ''))
REC = os.path.join(T, 'fixtures', 'rec', 'real_20261104_090159_onboard.c6r.gz')
ID = '16803072'

g = c6r.leer(REC); fr = c6r.fotogramas(g); t0 = fr[0][0]
raw, MT = {}, {}
m = None
for i, (t, ls) in enumerate(fr):
    for l in ls:
        if l.startswith('O ' + ID + ' '): raw[i] = [float(x) for x in l.split()[2:17]]
        elif l.startswith('T '): m = float(l.split()[1])
    MT[i] = m
def body(o):
    r1 = np.array([o[6], o[9], o[12]]); r2 = np.array([o[7], o[10], o[13]]); M = np.array([r1, r2, np.cross(r1, r2)])
    return np.array(o[:3]), M[:, 0], M[:, 1], M[:, 2]
def hpb(o):
    h, p, b = o[3:6]
    F = np.array([math.cos(p) * math.cos(h), math.sin(p), math.cos(p) * math.sin(h)])
    up = np.array([0, 1, 0]) - F * F[1]; up /= np.linalg.norm(up); R0 = np.cross(F, up)
    U = up * math.cos(b) + R0 * math.sin(b)
    return np.array(o[:3]), F, U, np.cross(F, U)
# 1) derrape (velocidad respecto a los ejes) con los dos sistemas, con mucho alabeo (56-66 s)
bh, bm = [], []
for i in range(5, len(fr) - 5):
    ts = fr[i][0] - t0
    if not (56 < ts < 66) or (i - 5) not in raw or (i + 5) not in raw: continue
    v = (np.array(raw[i + 5][:3]) - np.array(raw[i - 5][:3])) / (MT[i + 5] - MT[i - 5]); v /= np.linalg.norm(v)
    for lst, f in ((bh, hpb), (bm, body)):
        _, X, Y, Z = f(raw[i]); lst.append(abs(math.degrees(math.atan2(np.dot(v, Z), np.dot(v, X)))))
chk('O1. con 60 grados de alabeo, Heading / Pitch / Bank dan un derrape de mas de 5 grados; la matriz reparada, menos de 0,3',
    len(bh) > 300 and np.median(bh) > 5 and max(bm) < 0.3, (len(bh), round(float(np.median(bh)), 2), round(max(bm), 3)))

# 2) la camara onboard (marcador del avion a 6 m detras) en los ejes de verdad del avion con el que se dibuja (fotograma siguiente)
dump = tempfile.mktemp(suffix='.txt'); os.environ['C6R_DUMP'] = dump
r = reproducir.reproducir(REC, SRC, camara_mod=True)
del os.environ['C6R_DUMP']
W = {}
for l in open(dump):
    x = l.split()
    if len(x) >= 11: W[int(x[0]) - 1] = np.array([float(v) for v in x[2:11]])
os.remove(dump)
rows = []
for i in sorted(W):
    ts = fr[i][0] - t0
    if not (67 < ts < 83) or (i + 1) not in raw: continue
    P, X, Y, Z = body(raw[i + 1]); w = W[i]; d = w[0:3] - P
    rows.append((np.dot(d, X), np.dot(d, Y), np.dot(d, Z), math.degrees(math.asin(max(-1, min(1, np.dot(w[3:6], Z))))),
                 math.degrees(math.asin(max(-1, min(1, np.dot(w[6:9], Z)))))))
a = np.array(rows)
q = lambda c: float(np.percentile(np.abs(a[:, c] - np.median(a[:, c])), 99))
chk('O2. en los virajes (hasta 42 grados de alabeo) la camara no se aparta de su sitio en el avion: p99 < 2 cm adelante / arriba, '
    '< 3 cm a los lados, giros < 0,3 grados', len(rows) > 1300 and q(0) < 0.02 and q(1) < 0.02 and q(2) < 0.03 and q(3) < 0.3 and q(4) < 0.3,
    (len(rows),) + tuple(round(q(c), 3) for c in range(5)))
chk('O3. la camara esta donde dice el marcador del avion (6 m detras, 0,9 m por debajo)', abs(np.median(a[:, 0]) - 6) < 0.02 and abs(np.median(a[:, 1]) + 0.9) < 0.02,
    (round(float(np.median(a[:, 0])), 3), round(float(np.median(a[:, 1])), 3)))

# 4) v0.11.6: la camara no tiembla. La actitud que da DCS avanza a saltos desiguales; prever el giro con el ultimo salto (v0.11.5)
# multiplicaba el temblor. Temblor = cambio del giro de la camara de un fotograma al siguiente (en el mundo: lo que se ve en el fondo).
def rq(F, U):
    R = np.array([F, U, np.cross(F, U)]).T
    w = math.sqrt(max(0.0, 1 + R[0, 0] + R[1, 1] + R[2, 2])) / 2
    return R, w
def rotang(Ra, Rb):
    c = (np.trace(Rb @ Ra.T) - 1) / 2
    return math.degrees(math.acos(max(-1.0, min(1.0, c))))
def rotvec(Ra, Rb):
    Rr = Rb @ Ra.T
    th = math.acos(max(-1.0, min(1.0, (np.trace(Rr) - 1) / 2)))
    if th < 1e-9: return np.zeros(3)
    return np.array([Rr[2, 1] - Rr[1, 2], Rr[0, 2] - Rr[2, 0], Rr[1, 0] - Rr[0, 1]]) / (2 * math.sin(th)) * th
idx = [i for i in sorted(W) if 67 < fr[i][0] - t0 < 83 and (i + 1) in raw]
Cs = [rq(W[i][3:6], W[i][6:9])[0] for i in idx]
inc = [rotvec(Cs[k], Cs[k + 1]) for k in range(len(Cs) - 1)]
acc = np.degrees([np.linalg.norm(inc[k + 1] - inc[k]) for k in range(len(inc) - 1)])
rms = math.sqrt(float((acc ** 2).mean()))
chk('O4. la camara onboard no tiembla: cambio del giro de un fotograma al siguiente rms < 0,04 grados, p99 < 0,1 (v0.11.5: 0,13 y 0,33)',
    rms < 0.04 and np.percentile(acc, 99) < 0.1, (round(rms, 4), round(float(np.percentile(acc, 99)), 4)))
