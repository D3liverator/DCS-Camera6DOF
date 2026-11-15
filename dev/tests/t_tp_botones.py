# v0.31.0: botones del mando para Touch Portal (tp_buttons.b1..b8). Al pulsar la combinacion (con o sin el boton modificador),
# el mod avisa en el acto al plugin (C6E1 <puerto> tpbtn <n> <1|0>) por el puerto de estado. Un mismo boton puede hacer otra cosa
# sin el modificador. Sin control remoto no se avisa (y no falla).
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile
from lupa.lua51 import LuaRuntime
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
T = os.path.dirname(os.path.abspath(__file__))
DIR = tempfile.mkdtemp(prefix='dcs_tpb_') + '/'
for sub in ('Scripts/Hooks', 'Scripts/Camera6DOF', 'Logs', 'Config'): os.makedirs(DIR + sub, exist_ok=True)
copy_mod(SRC, DIR)
lua = LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR = DIR
lua.globals().PYMK = lambda p: (os.makedirs(p, exist_ok=True), True)[1]
lua.execute(open(T + '/harness_net.lua').read()); lua.execute(open(T + '/harness_bm.lua').read())
lua.execute(r"""
local base = "smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, axes={ forward={src='JOY_Y'} }, "..
  "shift={ src='JOY_BTN5' }, track={ button={ src='JOY_BTN4' }, toggle=true }, "..
  "tp_buttons={ b3={ src='JOY_BTN4', shift=true }, b8={ src='JOY_BTN6' } }"
local function events() local r={} for _,m in ipairs(BUS.log) do if m.port==47700 and m.data:match('^C6E1') then r[#r+1]=m.data end end return r end
local function trackOn() local s=BUS.sent(47700); for i=#s,1,-1 do local v=s[i]:match(' track=(%d)') if v then return v=='1' end end end
R={}
cfgfile("return { "..base.." }")
local W=newWorld(); W.freecam(); W.frame(200)
-- 1) el boton sin el modificador: su funcion normal (seguimiento), sin aviso a Touch Portal
W.button(true,5004); W.frame(2); W.button(false,5004); W.frame(60)
R.plainEv, R.plainTrack = #events(), trackOn()
-- 2) modificador + el mismo boton: aviso de pulsado y de soltado del boton 3; el seguimiento no cambia
W.button(true,5005); W.frame(2); W.button(true,5004); W.frame(2)
local e=events(); R.down = e[#e] or ''
W.button(false,5004); W.frame(2); W.button(false,5005); W.frame(60)
e=events(); R.up, R.n2 = e[#e] or '', #e
R.track2 = trackOn()
-- 3) boton 8, sin modificador
W.button(true,5006); W.frame(2); W.button(false,5006); W.frame(2)
e=events(); R.b8 = table.concat({e[#e-1] or '', e[#e] or ''}, ' | ')
-- 4) sin control remoto: no se avisa y no hay errores
BUS.log={}
cfgfile("return { "..base..", remote={ enabled=false } }")
W=newWorld(); W.freecam(); W.frame(200)
W.button(true,5005); W.frame(2); W.button(true,5004); W.frame(2); W.button(false,5004); W.button(false,5005); W.frame(10)
R.noRemote = #events()
local f=io.open(DIR..'Logs/Camera6DOF_Hook.log','rb'); local h=f and f:read('*a') or ''; if f then f:close() end
R.log = h
""")
R = lua.globals().R
res = []
def chk(n, ok, i=''):
    res.append(ok); print(('PASS ' if ok else 'FAIL ') + n + (' | ' + str(i)[:300] if i != '' else ''))
chk('B1. sin el modificador el boton hace su funcion (seguimiento) y no avisa a Touch Portal', R.plainEv == 0 and R.plainTrack == True, (R.plainEv, R.plainTrack))
chk('B2. modificador + boton: aviso en el acto de pulsado y de soltado del boton 3 (C6E1 <puerto> tpbtn 3 1 / 0)',
    R.down.startswith('C6E1 47713 tpbtn 3 1') and R.up.startswith('C6E1 47713 tpbtn 3 0') and R.n2 == 2, (R.down, R.up, R.n2))
chk('B3. con el modificador, el seguimiento no cambia', R.track2 == True, R.track2)
chk('B4. un boton sin modificador (boton 8)', R.b8 == 'C6E1 47713 tpbtn 8 1 | C6E1 47713 tpbtn 8 0', R.b8)
chk('B5. sin control remoto: no se avisa, se anota una vez en el log y sin errores', R.noRemote == 0 and R.log.count('el control remoto no esta abierto') == 1 and 'ERROR' not in R.log, R.noRemote)
shutil.rmtree(DIR, ignore_errors=True)
print('%d / %d' % (sum(res), len(res)))
