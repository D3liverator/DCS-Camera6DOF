# v0.46.0: medida de tiempos (debug.timing). El hook anota cada 30 s en Camera6DOF_Hook.log lo que tarda el mod en cada fotograma
# (media y peor, hook y motor por separado), con el reloj preciso de c6input.dll (C6Input.clock) o, sin la DLL, con os.clock().
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile, re
from lupa.lua51 import LuaRuntime
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
T = os.path.dirname(os.path.abspath(__file__))
def run(timing, pre='', frames=800):
    DIR = tempfile.mkdtemp(prefix='dcs_tiempos_') + '/'
    for sub in ('Scripts/Hooks', 'Scripts/Camera6DOF', 'Logs', 'Config'): os.makedirs(DIR + sub, exist_ok=True)
    copy_mod(SRC, DIR)
    lua = LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR = DIR
    lua.globals().PYMK = lambda p: (os.makedirs(p, exist_ok=True), True)[1]
    lua.execute(open(T + '/harness_net.lua').read()); lua.execute(open(T + '/harness_bm.lua').read())
    lua.execute(pre + r"""
cfgfile("return { smoothing=0, deadzone=0, expo=0, input_source='dcs', device_patterns={'SpaceMouse'}, axes={ forward={src='JOY_Y'} }, debug={ timing=%s } }")
local W=newWorld(); W.freecam(); W.frame(30)
W.axis('JOY_Y', 0.5); W.frame(%d); CAMX = W.cam.p.x
W.cb.onSimulationStop()
local hl=io.open(DIR..'Logs/Camera6DOF_Hook.log','rb'); HLOG=hl and hl:read('*a') or ''; if hl then hl:close() end
""" % ('true' if timing else 'false', frames))
    g = lua.globals(); h = g.HLOG; shutil.rmtree(DIR, ignore_errors=True)
    return h, g.CAMX
res = []
def chk(n, ok, x=''):
    res.append(bool(ok)); print(('PASS ' if ok else 'FAIL ') + n + (('   [%s]' % (str(x)[:400],)) if x != '' else ''))
# reloj de mentira: cada lectura avanza 10 ms -> cada fotograma, hook 20 ms (10 antes del motor y 10 despues) y motor 10 ms
FAKE = "CLK = 100; C6Input = { clock = function() CLK = CLK + 0.01; return CLK end }\n"
h, camx = run(True, FAKE)
L = [l for l in h.splitlines() if 'tiempos en' in l]
m = re.search(r'tiempos en 30 s: (\d+) fotogramas \| hook media ([\d.]+) ms, max ([\d.]+) \| motor media ([\d.]+) ms, max ([\d.]+) \| total media ([\d.]+) ms, max ([\d.]+) \| fotogramas de mas de 1 ms: (\d+), de mas de 3 ms: (\d+) \| reloj preciso', L[0] if L else '')
chk('M1. con debug.timing, cada 30 s (del reloj de la DLL) una linea con los fotogramas, la media y el maximo del hook, del motor y del total',
    m is not None and 740 <= int(m.group(1)) <= 760, L[:1])
chk('M2. los tiempos son los medidos: hook 20 ms, motor 10 ms, total 30 ms, y todos los fotogramas cuentan como de mas de 3 ms',
    m is not None and [round(float(m.group(i))) for i in (2, 3, 4, 5, 6, 7)] == [20, 20, 10, 10, 30, 30] and m.group(8) == m.group(1) == m.group(9), m and m.groups())
chk('M3. al terminar la mision anota el tramo que quedaba; sin errores y la camara se mueve como siempre',
    any('tiempos en el ultimo tramo: ' in l for l in L) and 'ERROR' not in h and camx is not None and abs(camx) > 1, (L[-1:], camx))
h2, camx2 = run(False, FAKE)
chk('M4. sin debug.timing no se anota nada (ni se lee el reloj)', 'tiempos en' not in h2 and 'ERROR' not in h2 and abs(camx2 - camx) < 1e-6, (camx, camx2))
h3, _ = run(True, '', 200)
L3 = [l for l in h3.splitlines() if 'tiempos en' in l]
chk('M5. sin c6input.dll mide con os.clock() y lo dice (reloj de 1 ms)', len(L3) == 1 and 'tiempos en el ultimo tramo: 2' in L3[0] and 'reloj de 1 ms' in L3[0] and 'ERROR' not in h3, L3)
h4, _ = run(True, "CLK = 100; C6Input = { clock = function() error('roto') end }\n", 200)
L4 = [l for l in h4.splitlines() if 'tiempos en' in l]
chk('M6. si el reloj de la DLL falla, sigue con os.clock() sin errores', len(L4) == 1 and 'reloj de 1 ms' in L4[0] and 'ERROR' not in h4, L4)
print('%d / %d' % (sum(res), len(res)))
