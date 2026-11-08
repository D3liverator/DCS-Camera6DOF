# Grabacion real de la vista de avion (3-11-2026, v0.8.0): el avion vibraba adelante y atras en la imagen.
# v0.8.2: la camara que pone el mod en un fotograma se dibuja en el siguiente, con el avion un paso mas alla, y ese paso no es igual
# en todos los fotogramas (tiempo de simulacion en ms enteros: 11 ms ocho veces y 12 la novena). Lo que se ve es la camara del
# fotograma N frente al avion del N+1. La grabacion es de antes de que se grabara LoGetModelTime: el tiempo de simulacion se saca
# de los pasos del avion (11 o 12 ms) y se anade a una copia (lineas T). Con chase.predict la camara va con el avion del
# fotograma siguiente; sin el, cada noveno fotograma hay un tiron de 12 cm.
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
# tiempo de simulacion (ms) a partir de los pasos de los aviones que se mueven
cnt = collections.Counter(o for i in range(1, len(fr)) for o in pos[i] if o in pos[i - 1] and pos[i][o] != pos[i - 1][o])
steps = []
for i in range(len(fr)):
    s = None
    if i > 0:
        for o, _ in cnt.most_common(30):
            if o in pos[i] and o in pos[i - 1]:
                d = math.dist(pos[i][o], pos[i - 1][o])
                if d > 0.3: s = (o, d); break
    steps.append(s)
MT, M = [], 100000
for i, s in enumerate(steps):
    ms = 11
    if s:
        win = sorted(x[1] for x in steps[max(0, i - 15):i + 15] if x and x[0] == s[0])
        ms = max(1, round(s[1] / win[len(win) // 2] * 11))
    if i > 0: M += ms
    MT.append(M)

def run(predict, withT):
    g2 = c6r.leer(REC)
    if not predict: g2.config = g2.config.replace('chase = {', 'chase = { predict = false,', 1)
    L, k = [], 0
    for s in g2.lineas:
        L.append(s)
        if s.startswith('F ') and withT: L.append('T %.6f' % (MT[k] / 1000)); k += 1
    g2.lineas = L
    p = tempfile.mktemp(suffix='.c6r'); c6r.escribir(g2, p)
    dump = tempfile.mktemp(suffix='.txt'); os.environ['C6R_DUMP'] = dump
    r = reproducir.reproducir(p, SRC, camara_mod=True)
    del os.environ['C6R_DUMP']
    W = {}
    for l in open(dump):
        x = l.split()
        if len(x) >= 5: W[int(x[0]) - 1] = [float(v) for v in x[2:5]]
    os.remove(dump); os.remove(p)
    rel = {}       # camara del fotograma N menos el avion seguido en el N+1
    for i in range(1, len(fr) - 1):
        if i in W and pos[i]:
            o = min(pos[i], key=lambda q: math.dist(pos[i][q], W[i]))
            if o in pos[i + 1] and math.dist(pos[i][o], W[i]) < 400: rel[i] = (o, [W[i][c] - pos[i + 1][o][c] for c in range(3)])
    return r, rel

def rough(rel, i):
    a, b, c = rel.get(i - 1), rel.get(i + 0), rel.get(i + 1)
    if not (a and b and c) or not (a[0] == b[0] == c[0]): return None
    return math.sqrt(sum((c[1][m] - 2 * b[1][m] + a[1][m]) ** 2 for m in range(3)))

r0, rel0 = run(True, False)
chk('CR1. se reproduce sin errores', not r0['errores'] and r0['fotogramas'] == 6659, r0['errores'][:2])
r1, rel1 = run(False, True)
r2, rel2 = run(True, True)
chk('CR1b. con el tiempo de simulacion anadido tambien', not r1['errores'] and not r2['errores'], (r1['errores'][:1], r2['errores'][:1]))
# fotogramas de vista de avion sin orbitar ni acercarse (la camara quieta respecto al avion durante 20 fotogramas)
steady = [i for i in rel2 if all(j in rel2 and rel2[j][0] == rel2[i][0] and math.dist(rel2[j][1], rel2[i][1]) < 0.5 for j in range(i - 10, i + 11, 5))]
def stats(rel):
    e = sorted(x for x in (rough(rel, i) for i in steady) if x is not None)
    return len(e), round(e[int(.95 * len(e))], 4), round(100 * sum(x > 0.05 for x in e) / len(e), 1)
s0, s1, s2 = stats(rel0), stats(rel1), stats(rel2)
chk('CR2. sin el tiempo de simulacion (grabacion tal cual) no se puede prever: tiron de unos 12 cm en uno de cada nueve fotogramas (p95 > 0.2 m, mas del 25 % por encima de 5 cm)',
    s0[0] > 400 and s0[1] > 0.2 and s0[2] > 25, s0)
chk('CR3. v0.11.9: chase.predict se quito (la vista de avion preve siempre): con predict = false, igual que sin ponerlo', s1 == s2, (s1, s2))
chk('CR4. con chase.predict: la camara va con el avion del fotograma siguiente (p95 < 0.05 m, menos del 6 % por encima de 5 cm, solo en los tirones de DCS)',
    s2[0] > 400 and s2[1] < 0.05 and s2[2] < 6, s2)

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
    c_ = [o for o in Os2[i] if o in Os2[i + 1]]
    if not c_: continue
    o = min(c_, key=lambda q: np.linalg.norm(P2[i][q] - W2[i]))
    REL2[i] = (o, W2[i] - P2[i + 1][o])
xs = np.arange(-3, 4); dev = []
t00 = fr2[0][0]
for i in sorted(REL2):
    if not (9 < fr2[i][0] - t00 < 29) or not all(j in REL2 and REL2[j][0] == REL2[i][0] for j in range(i - 3, i + 4)): continue
    Y = np.array([REL2[j][1] for j in range(i - 3, i + 4)])
    cf = np.polyfit(xs, Y, 2)
    dev.append(np.linalg.norm(Y[3] - np.array([np.polyval(cf[:, k], 0) for k in range(3)])))
dev = np.array(dev)
chk('CR5. grabacion de la v0.8.2: se reproduce sin errores', not r3['errores'] and r3['fotogramas'] == len(fr2), r3['errores'][:2])
chk('CR6. vista de avion de 9 a 29 s: la camara va con el avion del fotograma siguiente (mediana < 2 mm, como mucho 10 fotogramas con mas de 5 cm)',
    len(dev) > 1500 and np.median(dev) < 0.002 and (dev > 0.05).sum() <= 10, (len(dev), round(float(np.median(dev)), 5), int((dev > 0.05).sum())))
