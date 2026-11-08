# v0.11.5: orbita de grupo. Con la grabacion real del 4-11 (multijugador: cada piloto es un grupo; el avion seguido vuela en formacion
# con otro a ~60 m) se enciende la orbita de grupo (Camera6DOF_Btn('chase_orbit', 'on')) a los 55 s, con la persecucion puesta: la
# camara deja de mirar al avion seguido y mira al centro de la formacion, a la distancia en que cabe, y orbita con los ejes como antes.
import sys, os, math, re, tempfile; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import numpy as np
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
T = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(os.path.dirname(T), 'grabador'))
import reproducir, c6r
def chk(n, c, i=None): print(('PASS ' if c else 'FAIL ') + n + ('   [%s]' % (i,) if i is not None else ''))
REC = os.path.join(T, 'fixtures', 'rec', 'real_20261104_090159_onboard.c6r.gz')
LEAD = '16803072'
ON_T, END_T = 55.0, 62.0          # a los 62,09 s se pasa a onboard

g = c6r.leer(REC); fr = c6r.fotogramas(g); t0 = fr[0][0]
pos, cur = [], {}
for t, ls in fr:
    for l in ls:
        if l.startswith('O '): p = l.split(); cur[p[1]] = np.array([float(x) for x in p[2:5]])
        elif l.startswith('X '): cur.pop(l.split()[1], None)
    pos.append(dict(cur))
# ordenes: numeros de secuencia x2 y, tras la primera orden desde ON_T, la orbita de grupo con el siguiente
L, tcur, done = [], None, False
rx = re.compile(r'^M call (\S+) (\d+)\t(.*)$')
for s in g.lineas:
    if s.startswith('F '): tcur = float(s.split()[1]) - t0
    m = rx.match(s)
    if m:
        n = int(m.group(2))
        L.append('M call %s %d\t%s' % (m.group(1), 2 * n, m.group(3)))
        if not done and tcur is not None and tcur >= ON_T:
            L.append('M call %s %d\treturn Camera6DOF_Btn("chase_orbit","on",60.000,"Caucasus",158)' % (m.group(1), 2 * n + 1)); done = True
        continue
    L.append(s)
g.lineas = L
p = tempfile.mktemp(suffix='.c6r'); c6r.escribir(g, p)
dump = tempfile.mktemp(suffix='.txt'); os.environ['C6R_DUMP'] = dump
r = reproducir.reproducir(p, SRC, camara_mod=True, conservar=True)
import shutil
LOG = open(r['carpeta'] + 'Logs/Camera6DOF_Export.log', encoding='utf-8', errors='replace').read()
shutil.rmtree(r['carpeta'], ignore_errors=True)
del os.environ['C6R_DUMP']
W = {}
for l in open(dump):
    x = l.split()
    if len(x) >= 8: W[int(x[0]) - 1] = np.array([float(v) for v in x[2:8]])
os.remove(dump); os.remove(p)
chk('O0. orden inyectada y reproduccion sin errores', done and not r['errores'] and 'ERROR' not in LOG, r['errores'])

def ang(a, b): return math.degrees(math.acos(max(-1, min(1, np.dot(a, b) / np.linalg.norm(a) / np.linalg.norm(b)))))
before, after, rads = [], [], []
for i in sorted(W):
    ts = fr[i][0] - t0
    if i + 1 >= len(pos) or LEAD not in pos[i + 1]: continue
    lp = pos[i + 1][LEAD]
    mates = [P for k, P in pos[i + 1].items() if k != LEAD and np.linalg.norm(P - lp) < 150]
    if not mates: continue
    c = (lp + sum(mates)) / (1 + len(mates))
    cam, F = W[i][0:3], W[i][3:6]
    rad = max(np.linalg.norm(P - c) for P in mates + [lp])
    row = (ang(F, lp - cam), ang(F, c - cam), np.linalg.norm(c - cam), len(mates), rad)
    if 54.0 < ts < ON_T - 0.2: before.append(row)
    elif ON_T + 6 < ts < END_T: after.append(row)
    if ON_T < ts < ON_T + 2: rads.append(rad)        # el radio cuando se enciende (la distancia se ajusta entonces)
b, a = np.array(before), np.array(after)
chk('O1. antes, la persecucion mira al avion seguido', len(b) > 50 and np.max(b[:, 0]) < 0.3, (len(b), round(float(np.max(b[:, 0])), 3) if len(b) else None))
# (la grabacion solo trae la posicion de los otros aviones cuando el mod de entonces los leia, cada medio segundo: en esos fotogramas el
# centro salta; en DCS se leen en cada fotograma. Por eso el p95 y no el maximo)
chk('O2. con la orbita de grupo mira al centro de la formacion (p95 < 0,3 grados) y no al avion', len(a) > 50 and np.percentile(a[:, 1], 95) < 0.3 and np.median(a[:, 0]) > 1,
    (len(a), round(float(np.percentile(a[:, 1], 95)), 3), round(float(np.median(a[:, 0])), 2)) if len(a) else None)
m = re.search(r'orbita de grupo: .*, (\d+) avion\(es\), radio (\d+) m, distancia (\d+) m', LOG)
nA, R, D = (int(m.group(1)), int(m.group(2)), int(m.group(3))) if m else (0, 0, 0)
allr = [x[4] for x in after] + rads
chk('O3. el grupo es la formacion (3 aviones a menos de track.radius en cadena) y la camara se pone a la distancia en que cabe '
    '(2,5 x radio + 30 m, mas que los 60 m de la persecucion); si la formacion se abre, se aleja (v0.11.9; en la grabacion los otros '
    'aviones llegan cada medio segundo y el radio da saltos)', nA == 3 and rads and min(rads) - 3 <= R <= max(rads) + 3 and abs(D - (2.5 * R + 30)) <= 2
    and D > 60 and len(a) and D - 2 < np.median(a[:, 2]) < 2.5 * max(allr) + 35, (nA, R, D, round(float(np.median(a[:, 2])), 1), round(2.5 * max(allr) + 30, 1)))
