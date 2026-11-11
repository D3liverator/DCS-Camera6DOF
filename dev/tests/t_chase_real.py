# Grabaciones reales de la vista de avion (3-11-2026, v0.8.0 y v0.8.2): el avion vibraba adelante y atras en la imagen porque la
# camara de un fotograma se dibujaba con el avion del siguiente. Desde la v0.15.0 el motor corre solo en el hook: la camara va con
# el avion del mismo fotograma, sin prever nada. Se comprueba reproduciendo las grabaciones.
import sys, os, math, statistics, tempfile, collections; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
T = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(os.path.dirname(T), 'grabador'))
import reproducir, c6r
def chk(n, c, i=None): print(('PASS ' if c else 'FAIL ') + n + ('   [%s]' % (i,) if i is not None else ''))
REC = os.path.join(T, 'fixtures', 'rec', 'real_20261103_100041_chase.c6r.gz')

g = c6r.leer(REC); fr = c6r.fotogramas(g)
pos, cur = [], {}
for t, ls in fr:
    for l in ls:
        if l.startswith('O '): p = l.split(); cur[p[1]] = [float(x) for x in p[2:5]]
        elif l.startswith('X '): cur.pop(l.split()[1], None)
    pos.append(dict(cur))
def run():
    dump = tempfile.mktemp(suffix='.txt'); os.environ['C6R_DUMP'] = dump
    r = reproducir.reproducir(REC, SRC, camara_mod=True)
    del os.environ['C6R_DUMP']
    W = {}
    for l in open(dump):
        x = l.split()
        if len(x) >= 5: W[int(x[0]) - 1] = [float(v) for v in x[2:5]]
    os.remove(dump)
    rel = {}       # camara de cada fotograma menos el avion seguido en ese fotograma (el motor corre en el hook: se dibujan juntos)
    for i in range(1, len(fr) - 1):
        if i in W and pos[i]:
            o = min(pos[i], key=lambda q: math.dist(pos[i][q], W[i]))
            if math.dist(pos[i][o], W[i]) < 400: rel[i] = (o, [W[i][c] - pos[i][o][c] for c in range(3)])
    return r, rel

def rough(rel, i):
    a, b, c = rel.get(i - 1), rel.get(i + 0), rel.get(i + 1)
    if not (a and b and c) or not (a[0] == b[0] == c[0]): return None
    return math.sqrt(sum((c[1][m] - 2 * b[1][m] + a[1][m]) ** 2 for m in range(3)))

r0, rel0 = run()
chk('CR1. se reproduce sin errores', not r0['errores'] and r0['fotogramas'] == 6659, r0['errores'][:2])
# fotogramas de vista de avion sin orbitar ni acercarse (la camara quieta respecto al avion durante 20 fotogramas)
steady = [i for i in rel0 if all(j in rel0 and rel0[j][0] == rel0[i][0] and math.dist(rel0[j][1], rel0[i][1]) < 0.5 for j in range(i - 10, i + 11, 5))]
e = sorted(x for x in (rough(rel0, i) for i in steady) if x is not None)
s0 = (len(e), round(e[int(.95 * len(e))], 4), round(100 * sum(x > 0.05 for x in e) / len(e), 1))
chk('CR4. la camara va con el avion del mismo fotograma, sin tirones (p95 < 1 cm, ninguno por encima de 5 cm)',
    s0[0] > 400 and s0[1] < 0.01 and s0[2] == 0, s0)

# v0.8.3: grabacion de la v0.8.2 (3-11, con el tiempo de simulacion grabado). Lo que queda son los fotogramas en que DCS se
# retrasa o adelanta uno (pasos de 10 / 8 fotogramas entre los de 12 ms) y los tirones de DCS (29-31 s).
import numpy as np
REC2 = os.path.join(T, 'fixtures', 'rec', 'real_20261103_104824_chase_t.c6r.gz')
g2 = c6r.leer(REC2); fr2 = c6r.fotogramas(g2)
dump = tempfile.mktemp(suffix='.txt'); os.environ['C6R_DUMP'] = dump
r3 = reproducir.reproducir(REC2, SRC, camara_mod=True)
del os.environ['C6R_DUMP']
W2 = {}
for l in open(dump):
    x = l.split()
    if len(x) >= 5: W2[int(x[0]) - 1] = np.array([float(v) for v in x[2:5]])
os.remove(dump)
cur, Os2, P2, E2 = {}, [], [], []
for t, ls in fr2:
    o_ = []
    for l in ls:
        if l.startswith('O '): p = l.split(); cur[p[1]] = np.array([float(x) for x in p[2:5]]); o_.append(p[1])
    Os2.append(o_); P2.append(dict(cur)); E2.append(next((l for l in ls if l.startswith('E ')), ''))
REL2 = {}
for i in range(1, len(fr2) - 1):
    if i not in W2 or 'avion' not in E2[i]: continue
    c_ = list(Os2[i])
    if not c_: continue
    o = min(c_, key=lambda q: np.linalg.norm(P2[i][q] - W2[i]))
    REL2[i] = (o, W2[i] - P2[i][o])
xs = np.arange(-3, 4); dev = []
t00 = fr2[0][0]
for i in sorted(REL2):
    if not (9 < fr2[i][0] - t00 < 29) or not all(j in REL2 and REL2[j][0] == REL2[i][0] for j in range(i - 3, i + 4)): continue
    Y = np.array([REL2[j][1] for j in range(i - 3, i + 4)])
    cf = np.polyfit(xs, Y, 2)
    dev.append(np.linalg.norm(Y[3] - np.array([np.polyval(cf[:, k], 0) for k in range(3)])))
dev = np.array(dev)
chk('CR5. grabacion de la v0.8.2: se reproduce sin errores', not r3['errores'] and r3['fotogramas'] == len(fr2), r3['errores'][:2])
chk('CR6. vista de avion de 9 a 29 s: la camara va con el avion del mismo fotograma (mediana < 2 mm, como mucho 10 fotogramas con mas de 5 cm)',
    len(dev) > 1500 and np.median(dev) < 0.002 and (dev > 0.05).sum() <= 10, (len(dev), round(float(np.median(dev)), 5), int((dev > 0.05).sum())))
