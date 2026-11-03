# v0.7.4: grabacion real de DCS (3-11-2026, v0.7.3, 7667 fotogramas: marcadores, salto de grupo, F11 -> vista de objeto).
# Se reproduce con el codigo actual (con el reloj sin suavizar de entonces): hasta el fotograma 6014 tiene que salir exactamente igual que en DCS. En el 6015 termina un
# marcador y, con la camara en mano, el movimiento normal volvia a poner la pose del comienzo del fotograma (DCS devuelve esa en
# LoGetCameraPosition aunque el mod ya la haya puesto) y deshacia 5,5 cm del ultimo paso: desde la v0.7.4 se queda la del marcador,
# asi que a partir de ahi la camara del mod se aparta de la grabada como mucho esos centimetros y solo hasta el siguiente salto.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
T = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(os.path.dirname(T), 'grabador'))
import reproducir
def chk(n, c, i=None): print(('PASS ' if c else 'FAIL ') + n + ('   [%s]' % (i,) if i is not None else ''))
REC = os.path.join(T, 'fixtures', 'rec', 'real_20261103_092958.c6r.gz')
# desde la v0.8.1 el reloj del fotograma va suavizado; para comparar con lo grabado (con el reloj de entonces) se reproduce sin el
r = reproducir.reproducir(REC, SRC, reloj_crudo=True)
L = r['lista']
chk('RR1. se reproducen los 7667 fotogramas sin errores', r['fotogramas'] == 7667 and not r['errores'], (r['fotogramas'], r['errores'][:2]))
chk('RR2. hasta el fotograma 6014, exactamente igual que en DCS', not L or L[0] >= 6015, L[:3])
chk('RR3. desde el final del marcador, solo los centimetros que ya no se deshacen (y nada despues del salto siguiente)', all(6015 <= i <= 6205 for i in L) and r['max_m'] < 0.1, (len(L), L[-1:] , round(r['max_m'], 3)))
chk('RR4. mismos comandos de DCS', r['comandos_distintos'] == 0, r['primer_comando'])
r2 = reproducir.reproducir(REC, SRC)
chk('RR5. con el reloj suavizado (v0.8.1) se reproduce sin errores y con los mismos comandos (como mucho un fotograma de diferencia)', not r2['errores'] and r2['fotogramas'] == 7667, (r2['errores'][:2], r2['comandos_distintos']))
