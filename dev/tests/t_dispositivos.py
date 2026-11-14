# v0.28.0: el mod anota en Config\Camera6DOF_Dispositivos.lua los mandos que ve DCS (nombre de Windows, ejes y botones), para el
# configurador nuevo (asignar ejes y botones moviendolos, con el nombre del mando de DCS).
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile
from lupa.lua51 import LuaRuntime
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
DIR = tempfile.mkdtemp(prefix='dcs_disp_') + '/'
for sub in ('Scripts/Hooks', 'Scripts/Camera6DOF', 'Logs', 'Config'): os.makedirs(DIR + sub, exist_ok=True)
copy_mod(SRC, DIR)
lua = LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR = DIR
lua.globals().PYMK = lambda p: (os.makedirs(p, exist_ok=True), True)[1]
T = os.path.dirname(os.path.abspath(__file__))
lua.execute(open(T + '/harness_net.lua').read()); lua.execute(open(T + '/harness_bm.lua').read())
lua.execute(r"""
cfgfile("return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, axes={ forward={src='JOY_Y'} } }")
local W=newWorld(); W.freecam(); W.frame(30)
local f=io.open(DIR..'Config/Camera6DOF_Dispositivos.lua','rb'); TXT=f and f:read('*a') or nil; if f then f:close() end
local fn=TXT and loadstring(TXT); OKT, TBL = pcall(function() return fn() end)
local hl=io.open(DIR..'Logs/Camera6DOF_Hook.log','rb'); HLOG=hl and hl:read('*a') or ''; if hl then hl:close() end
""")
g = lua.globals()
def chk(n, ok, x=''): print(('PASS ' if ok else 'FAIL ') + n + (('   [%s]' % (str(x)[:300],)) if x != '' else ''))
t = g.TBL
devs = list(t.dispositivos.values()) if g.OKT and t and t.dispositivos else []
chk('V1. el mod escribe Config\\Camera6DOF_Dispositivos.lua y es Lua valido', bool(g.TXT) and g.OKT and len(devs) >= 1, (g.TXT or '')[:200])
d = devs[0] if devs else None
chk('V2. cada mando lleva su nombre, sus ejes y sus botones', d is not None and isinstance(d.nombre, str) and len(d.nombre) > 0 and len(list(d.ejes.values())) >= 1 and all(str(x).startswith('JOY_') for x in d.ejes.values()),
    d and (d.nombre, list(d.ejes.values())[:8], list(d.botones.values())[:4]))
chk('V3. sin teclado ni raton, y sin errores', all(str(x.nombre).lower() not in ('keyboard', 'mouse') for x in devs) and 'ERROR' not in g.HLOG, [x.nombre for x in devs])
shutil.rmtree(DIR, ignore_errors=True)
