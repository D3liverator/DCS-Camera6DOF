# v0.8.1: grabacion real de la vista de avion (3-11-2026, v0.8.0). Con la posicion del avion tal cual (a saltos de 1 ms de tiempo
# de simulacion) y el reloj de os.clock (a saltos de 1 ms), la camara de la vista de avion vibraba adelante y atras. Reproducida con
# el codigo actual (reloj suavizado y posicion filtrada, chase.stabilize), el recorrido de la camara tiene que ser mucho mas suave.
import sys, os, math, statistics, tempfile; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
T = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(os.path.dirname(T), 'grabador'))
import reproducir
def chk(n, c, i=None): print(('PASS ' if c else 'FAIL ') + n + ('   [%s]' % (i,) if i is not None else ''))
REC = os.path.join(T, 'fixtures', 'rec', 'real_20261103_100041_chase.c6r.gz')
dump = tempfile.mktemp(suffix='.txt')
os.environ['C6R_DUMP'] = dump
r = reproducir.reproducir(REC, SRC)
del os.environ['C6R_DUMP']
W = {}
for l in open(dump):
    x = l.split()
    if len(x) >= 5: W[int(x[0])] = [float(v) for v in x[2:5]]
os.remove(dump)
seq = [W[i] for i in range(3000, 3200) if i in W]
e = [math.sqrt(sum((c[k] - 2 * b[k] + a[k]) ** 2 for k in range(3))) for a, b, c in zip(seq, seq[1:], seq[2:])]
chk('CR1. se reproduce sin errores', not r['errores'] and r['fotogramas'] == 6659, r['errores'][:2])
chk('CR2. vista de avion (fotogramas 3000-3200): recorrido de la camara suave (antes: aspereza media 0.037 m, picos de 0.13 m)', len(seq) == 200 and statistics.mean(e) < 0.015 and max(e) < 0.05, (round(statistics.mean(e), 4), round(max(e), 4)))
