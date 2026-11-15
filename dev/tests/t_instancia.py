# v0.32.0: cambio de instancia desde el mando. Ademas de «pasar a la siguiente» (instance.switch), botones para pasar a la
# instancia 1 o a la 2 (instance.to1 / to2): la senal del vigilante lleva «index=<n>». Cada instancia deja dicho quien es
# (%TEMP%\Camera6DOF_inst_<carpeta>.txt: puerto de ordenes y carpeta), con lo que el vigilante las reconoce y las ordena.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile, re
from lupa.lua51 import LuaRuntime
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
T = os.path.dirname(os.path.abspath(__file__))
DIR = tempfile.mkdtemp(prefix='dcs_inst_') + '/'
for sub in ('Scripts/Hooks', 'Scripts/Camera6DOF', 'Logs', 'Config', 'tmp'): os.makedirs(DIR + sub, exist_ok=True)
copy_mod(SRC, DIR)
os.environ['TEMP'] = DIR + 'tmp'
lua = LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR = DIR
lua.globals().PYMK = lambda p: (os.makedirs(p, exist_ok=True), True)[1]
lua.execute(open(T + '/harness_net.lua').read()); lua.execute(open(T + '/harness_bm.lua').read())
lua.execute(r"""
cfgfile("return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, axes={ forward={src='JOY_Y'} }, "..
  "instance={ switch={ src='JOY_BTN4' }, to1={ src='JOY_BTN5' }, to2={ src='JOY_BTN6' } } }")
local function trig() local f=io.open(DIR..'tmp/Camera6DOF_switch.trigger','rb'); local s=f and f:read('*a') or ''; if f then f:close() end; return s end
R={}
local W=newWorld(); W.freecam(); W.frame(400)
local function press(b) W.button(true,b); W.frame(2); W.button(false,b); W.frame(60) end
press(5004); R.next = trig()
press(5005); R.to1 = trig()
press(5006); R.to2 = trig()
press(5006); R.to2b = trig()
local f=io.open(DIR..'Logs/Camera6DOF_Hook.log','rb'); R.log = f and f:read('*a') or ''; if f then f:close() end
""")
R = lua.globals().R
res = []
def chk(n, ok, i=''):
    res.append(ok); print(('PASS ' if ok else 'FAIL ') + n + (' | ' + str(i)[:300] if i != '' else ''))
chk('I1. «pasar a la siguiente»: la senal de siempre, sin instancia', re.match(r'^\d+ \d+ \d+$', R.next) is not None, R.next)
chk('I2. «pasar a la instancia 1» y «a la 2»: la senal lleva index=1 / index=2', R.to1.endswith(' index=1') and R.to2.endswith(' index=2'), (R.to1, R.to2))
chk('I3. cada pulsacion escribe una senal distinta (el vigilante la reconoce como nueva)', len({R.next, R.to1, R.to2, R.to2b}) == 4, (R.to2, R.to2b))
reg = [f for f in os.listdir(DIR + 'tmp') if f.startswith('Camera6DOF_inst_')]
txt = open(DIR + 'tmp/' + reg[0]).read() if reg else ''
chk('I4. la instancia deja dicho su puerto de ordenes y su carpeta (Camera6DOF_inst_<carpeta>.txt)', len(reg) == 1 and re.match(r'^port=47713 inst=\S+$', txt) is not None, (reg, txt))
chk('I5. en el log, que boton se pulso; sin errores', 'pasar a la instancia 1 de DCS' in R.log and 'a la instancia 2' in R.log and 'ERROR' not in R.log)
ps = open(SRC + 'Scripts/Camera6DOF/switch_instance.ps1', 'rb').read()
chk('I6. el vigilante entiende index=<n>, lee lo que dicen las instancias y termina con el plugin que lo lanzo (ASCII)',
    b"index=(\\d+)" in ps and b'Camera6DOF_inst_*.txt' in ps and b'$Parent' in ps and all(c < 128 for c in ps))
shutil.rmtree(DIR, ignore_errors=True)
print('%d / %d' % (sum(res), len(res)))
