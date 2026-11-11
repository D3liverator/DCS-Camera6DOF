# v0.13.4: sonda del hook (hook_probe.lua). Escribe Logs\Camera6DOF_HookProbe.log con la API de Export que ve el hook (A), los
# fotogramas y el coste de LoGetWorldObjects (B), que devuelve LoGetCameraPosition antes y despues de que el hook ponga la camara
# (C) y una repeticion corta (D). No mueve la camara ni manda ordenes.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile
from lupa.lua51 import LuaRuntime
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
T = os.path.dirname(os.path.abspath(__file__))
def chk(n, c, i=None): print(('PASS ' if c else 'FAIL ') + n + ('   [%s]' % (i,) if i is not None else ''))
DIR = tempfile.mkdtemp(prefix='dcs_probe_') + '/'
for sub in ('Scripts/Hooks', 'Scripts/Camera6DOF', 'Logs', 'Config'): os.makedirs(DIR + sub, exist_ok=True)
shutil.copy(SRC + 'Scripts/Hooks/Camera6DOF-hook.lua', DIR + 'Scripts/Hooks/Camera6DOF-hook.lua')
for f in os.listdir(SRC + 'Scripts/Camera6DOF'): shutil.copy(SRC + 'Scripts/Camera6DOF/' + f, DIR + 'Scripts/Camera6DOF/' + f)
lua = LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR = DIR
lua.globals().PYMK = lambda p: (os.makedirs(p, exist_ok=True), True)[1]
lua.execute(open(T + '/harness_net.lua').read()); lua.execute(open(T + '/harness_bm.lua').read())
lua.execute(r"""
cfgfile("return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, hook_camera=true, "..
  "axes={ forward={src='JOY_Y'}, pan={src='JOY_RX'}, tilt={src='JOY_RZ'}, roll={src='JOY_RY'}, up={src='JOY_Z'}, right={src='JOY_X'} }, "..
  "bookmarks={duration=2}, views={ buttons='select' }, "..
  "chase={ toggle=true, distance=60, elevation=10, azimuth=180, frame='heading', lag=0, stabilize=0, orbit_rate=60, zoom_rate=1, min_distance=10, max_distance=3000, onboard_speed=5, onboard_turn=45 } }")
W=newWorld(); W.FPS=50
W.MT=0; W.env.LoGetModelTime=function() return W.MT end; LoGetModelTime=W.env.LoGetModelTime
DCS.getModelTime=function() return W.MT end
DCS.isMultiplayer=function() return true end
NCMD=0
-- como en DCS: lo que pone el hook es lo que lee despues (y lo que lee Export al empezar el fotograma siguiente)
Export={ LoGetObjectById=W.env.LoGetObjectById, LoGetModelTime=W.env.LoGetModelTime, LoGetWorldObjects=W.env.LoGetWorldObjects,
         LoGetCameraPosition=function() return W.cam end, LoSetCameraPosition=function(c) W.cam=c end,
         LoSetCommand=function() NCMD=NCMD+1 end, LoIsObjectExportAllowed=function() return true end }
W.freecam()
function step(n) for k=1,n do W.MT=W.MT+0.02; W.frame(1) end end
function send(f, op) BUS.send(47713, string.format('C6R1 %d %s %s', os.time()*1000, f, op or 'tap')) end
function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
step(100)
send('take_onboard')
step(1200)
PR=slurp(DIR..'Logs/Camera6DOF_HookProbe.log'); EL=slurp(DIR..'Logs/Camera6DOF_Export.log'); HL=slurp(DIR..'Logs/Camera6DOF_Hook.log')
""")
G = lua.globals(); PR = G.PR
chk('P1. fase A: lista las funciones de la tabla Export, multijugador y los permisos', 'funciones en la tabla Export: 7' in PR and 'multijugador=true' in PR and 'LoIsObjectExportAllowed -> true' in PR and 'LoIsSensorExportAllowed -> NO EXISTE' in PR, PR[:300])
chk('P2. fase A: cuenta los objetos de LoGetWorldObjects y lee uno con LoGetObjectById', 'aeronaves' in PR and 'LoGetObjectById(' in PR)
chk('P3. fase B: fotogramas por segundo, pasos de 20 ms y coste de LoGetWorldObjects', 'por segundo' in PR and '20ms x' in PR and 'LoGetWorldObjects en el hook:' in PR)
chk('P4. fase C: la camara leida justo despues de ponerla es la puesta, (en el arnes Export la pone despues: el siguiente empieza con la de Export)',
    'C resumen: 400 fotogramas' in PR and 'la puesta: 400.' in PR, [l for l in PR.splitlines() if 'C resumen' in l])
chk('P5. la sonda no manda ordenes a DCS (LoSetCommand)', G.NCMD == 0, G.NCMD)
chk('P6. Export anota sus funciones Lo* para compararlas', 'sonda: ' in G.EL and 'funciones Lo* en Export' in G.EL)
chk('P7. sin errores', 'ERROR' not in PR and 'ERROR' not in G.EL and 'ERROR' not in G.HL)
shutil.rmtree(DIR, ignore_errors=True)
