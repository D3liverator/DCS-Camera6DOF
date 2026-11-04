# v0.11.7: viajes entre las camaras del avion (onboard). Grabacion real del 4-11 de las 12:00: (1) el viaje a la camara siguiente se
# cortaba nada mas empezar si el mando acababa de moverse (la cola del suavizado contaba como "el usuario la mueve") y la camara
# saltaba; (2) el viaje iba en los ejes del mundo y, con el avion girando, hacia una curva respecto al avion; (3) salia con la
# velocidad de la camara medida en otro fotograma que la del avion (16 m/s de mas en los pasos de 12 ms). Ahora va en los ejes del
# avion, en linea recta, y sale con la velocidad que llevaba respecto a el (cero).
import sys, os, math, tempfile; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import numpy as np
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
T = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(os.path.dirname(T), 'grabador'))
import reproducir, c6r
def chk(n, c, i=None): print(('PASS ' if c else 'FAIL ') + n + ('   [%s]' % (i,) if i is not None else ''))
REC = os.path.join(T, 'fixtures', 'rec', 'real_20261104_120005_onboard_bm.c6r.gz')
ID = '16802560'
g = c6r.leer(REC); fr = c6r.fotogramas(g); t0 = fr[0][0]
raw, cur = {}, None
for i, (t, ls) in enumerate(fr):
    for l in ls:
        if l.startswith('O ' + ID + ' '): cur = [float(x) for x in l.split()[2:17]]
    raw[i] = cur
def body(o):
    r1 = np.array([o[6], o[9], o[12]]); r2 = np.array([o[7], o[10], o[13]]); M = np.array([r1, r2, np.cross(r1, r2)])
    return np.array(o[:3]), M[:, 0], M[:, 1], M[:, 2]
dump = tempfile.mktemp(suffix='.txt'); os.environ['C6R_DUMP'] = dump
r = reproducir.reproducir(REC, SRC, camara_mod=True)
del os.environ['C6R_DUMP']
W = {}
for l in open(dump):
    x = l.split()
    if len(x) >= 11: W[int(x[0]) - 1] = np.array([float(v) for v in x[2:11]])
os.remove(dump)
def path(a, b):
    out = []
    for i in sorted(W):
        ts = fr[i][0] - t0
        if a <= ts <= b and raw.get(i + 1):
            P, X, Y, Z = body(raw[i + 1]); d = W[i][:3] - P
            out.append((ts, np.array([np.dot(d, X), np.dot(d, Y), np.dot(d, Z)])))
    return out
# viaje de Ala izquierda a Cola (orden a los 29,05 s, justo despues de mover el mando)
p = path(29.0, 35.0)
L = np.array([x[1] for x in p]); A, B = L[0], L[-1]
steps = np.linalg.norm(np.diff(L, axis=0), axis=1)
u = (B - A) / np.linalg.norm(B - A)
off = np.linalg.norm((L - A) - np.outer((L - A) @ u, u), axis=1)
chk('V1. el viaje a la camara siguiente no se corta al empezar (llega a la Cola sin saltos: < 4 cm por fotograma)', np.linalg.norm(B - np.array([-3.5, 1.5, 0])) < 0.02 and steps.max() < 0.04,
    (np.round(A, 2).tolist(), np.round(B, 2).tolist(), round(float(steps.max()), 3)))
chk('V2. en linea recta respecto al avion (< 2 cm de la recta)', off.max() < 0.02, round(float(off.max()), 4))
# salida de cada viaje: sin salto de velocidad (la camara estaba quieta en el avion)
starts = []
for a in (9.74, 29.05, 36.00, 66.02):
    q = path(a - 0.05, a + 0.25)
    Lq = np.array([x[1] for x in q]); st = np.linalg.norm(np.diff(Lq, axis=0), axis=1)
    starts.append(round(float(st.max()), 4))
chk('V3. cada viaje sale despacio respecto al avion (< 2 cm por fotograma en los primeros 0,25 s; v0.11.6: 17 cm y 2,5 m)', max(starts) < 0.02, starts)
chk('V4. reproduccion sin errores', not r['errores'], r['errores'])
