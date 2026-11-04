# v0.11.7: camara en mano en la vista onboard = soporte que cede con la aceleracion del avion. Grabacion real del 4-11 (onboard, el
# avion vira y alabea: la carga pasa de 1 a casi 2 g). Se enciende la camara en mano (bandera 4 de Camera6DOF_Set) a los 66 s: la
# camara no se desplaza (solo gira), gira solo en giro / cabeceo (sin alabeo), cede con la carga y sin ella se queda como antes.
import sys, os, math, re, tempfile; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import numpy as np
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
T = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(os.path.dirname(T), 'grabador'))
import reproducir, c6r
def chk(n, c, i=None): print(('PASS ' if c else 'FAIL ') + n + ('   [%s]' % (i,) if i is not None else ''))
REC = os.path.join(T, 'fixtures', 'rec', 'real_20261104_090159_onboard.c6r.gz')
ON_T = 66.0
def run(shake):
    g = c6r.leer(REC); fr = c6r.fotogramas(g); t0 = fr[0][0]
    if shake:
        rx = re.compile(r'^(.*Camera6DOF_Set\((?:[^,]*,){10})([^,]*)(,.*)$')
        L, tc = [], None
        for s in g.lineas:
            if s.startswith('F '): tc = float(s.split()[1]) - t0
            if tc is not None and tc >= ON_T and 'Camera6DOF_Set(' in s:
                m = rx.match(s)
                if m: s = m.group(1) + str(int(float(m.group(2))) | 4) + m.group(3)
            L.append(s)
        g.lineas = L
    p = tempfile.mktemp(suffix='.c6r'); c6r.escribir(g, p)
    dump = tempfile.mktemp(suffix='.txt'); os.environ['C6R_DUMP'] = dump
    r = reproducir.reproducir(p, SRC, camara_mod=True)
    del os.environ['C6R_DUMP']
    W = {}
    for l in open(dump):
        x = l.split()
        if len(x) >= 11: W[int(x[0]) - 1] = np.array([float(v) for v in x[2:11]])
    os.remove(dump); os.remove(p)
    return W, fr, t0, r
W0, fr, t0, r0 = run(False)
W1, _, _, r1 = run(True)
idx = [i for i in sorted(W0) if ON_T + 0.5 < fr[i][0] - t0 < 83 and i in W1]
dp = max(np.linalg.norm(W1[i][:3] - W0[i][:3]) for i in idx)
ang, roll = [], []
for i in idx:
    F0, U0 = W0[i][3:6], W0[i][6:9]; R0 = np.cross(F0, U0); F1, U1 = W1[i][3:6], W1[i][6:9]
    ang.append(math.degrees(math.acos(max(-1, min(1, np.dot(F0, F1))))))
    # alabeo respecto a la camara sin soporte: el arriba nuevo, quitada la parte que viene del giro / cabeceo del adelante
    Up = U1 - F1 * np.dot(U1, F0)          # aproximado: lo que queda de U1 en el plano perpendicular a F0
    roll.append(math.degrees(math.atan2(np.dot(U1, R0) - np.dot(F1, R0) * np.dot(U1, F1), np.dot(U1, U0))))
ang = np.array(ang); roll = np.abs(np.array(roll))
chk('M1. con la camara en mano onboard la camara no se desplaza (solo gira: < 1 mm)', dp < 0.001, round(float(dp), 5))
chk('M2. el soporte cede con la carga de los virajes (hasta mas de 0,1 grados con 1,35 g, nunca mas de 3)', ang.max() > 0.1 and ang.max() < 3, (round(float(np.median(ang)), 3), round(float(ang.max()), 3)))
chk('M3. solo giro y cabeceo: sin alabeo apreciable (< 0,05 grados)', np.percentile(roll, 99) < 0.05, round(float(np.percentile(roll, 99)), 4))
idx0 = [i for i in sorted(W0) if 62.5 < fr[i][0] - t0 < ON_T - 0.1 and i in W1]
d0 = max(np.linalg.norm(W1[i] - W0[i]) for i in idx0)
chk('M4. antes de encenderla, la camara es la misma', d0 < 1e-6, d0)
chk('M5. sin errores', not r0['errores'] and not r1['errores'], (r0['errores'], r1['errores']))
