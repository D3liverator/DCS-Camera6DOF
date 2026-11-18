# v0.37.2: diagnostico de la entrada. Al arrancar, el hook anota una vez en Camera6DOF_Hook.log lo que ofrece DCS para leer los
# mandos (funciones de Input, de DCS y del entorno de los hooks) y como se cargan las DLL (para el sistema que leera los mandos
# directamente). No llama a nada nuevo de DCS y no da errores aunque falte algo.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile, re
from lupa.lua51 import LuaRuntime
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
T = os.path.dirname(os.path.abspath(__file__))
def run(pre=''):
    DIR = tempfile.mkdtemp(prefix='dcs_diag_') + '/'
    for sub in ('Scripts/Hooks', 'Scripts/Camera6DOF', 'Logs', 'Config'): os.makedirs(DIR + sub, exist_ok=True)
    copy_mod(SRC, DIR)
    lua = LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR = DIR
    lua.globals().PYMK = lambda p: (os.makedirs(p, exist_ok=True), True)[1]
    lua.execute(open(T + '/harness_net.lua').read()); lua.execute(open(T + '/harness_bm.lua').read())
    lua.execute(r"""
cfgfile("return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, axes={ forward={src='JOY_Y'} } }")
""" + pre + r"""
local W=newWorld(); W.freecam(); W.frame(30)
W.axis('JOY_Y', 0.5); W.frame(30); CAMX = W.cam.p.x
local hl=io.open(DIR..'Logs/Camera6DOF_Hook.log','rb'); HLOG=hl and hl:read('*a') or ''; if hl then hl:close() end
""")
    g = lua.globals(); h = g.HLOG; shutil.rmtree(DIR, ignore_errors=True)
    return h, g.CAMX
res = []
def chk(n, ok, x=''):
    res.append(bool(ok)); print(('PASS ' if ok else 'FAIL ') + n + (('   [%s]' % (str(x)[:300],)) if x != '' else ''))
h, camx = run()
L = [l for l in h.splitlines() if 'diagnostico entrada:' in l]
txt = '\n'.join(L)
chk('Q1. el log lleva la lista de lo que ofrece Input, con las funciones que ya usa el mod', re.search(r'diagnostico entrada: Input: \d+ entradas', txt) and 'getInputActions()' in txt and 'getDeviceAxes()' in txt, L[:3])
chk('Q2. y la de DCS, la del entorno de los hooks y los modulos cargados', all(re.search(r'diagnostico entrada: %s: \d+ entradas' % re.escape(k), txt) for k in ('DCS', 'entorno de los hooks (_G)', 'package.loaded')) and 'getRealTime()' in txt, [l for l in L if 'entradas' in l])
chk('Q3. como se cargan las DLL: version de Lua, loadlib, ffi, package.cpath', 'Lua 5.1' in txt and 'package.loadlib' in txt and 'ffi ' in txt and 'package.cpath = ' in txt, [l for l in L if 'cpath' in l or 'loadlib' in l])
chk('Q4. una sola vez, en lineas cortas, y sin errores; la camara se mueve como siempre', txt.count('diagnostico entrada: Input: ') == 1 and all(len(l) < 260 for l in L) and 'ERROR' not in h and camx is not None, max(len(l) for l in L))
h2, camx2 = run("package.loaded['Input.Utils'] = nil; package.preload['Input.Utils'] = nil; lfs = nil\n")
chk('Q5. si falta algo (Input.Utils, lfs), se anota y sigue', 'ERROR' not in h2 and 'diagnostico entrada: package.cpath' in h2, [l for l in h2.splitlines() if 'diagnostico' in l][-3:])
print('%d / %d' % (sum(res), len(res)))
