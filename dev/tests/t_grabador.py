# v0.7.0: grabador (recorder.lua): una mision del arnes se graba y se reproduce con el mismo codigo sin diferencias; con un cambio en el codigo, la reproduccion lo detecta
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile
from lupa.lua51 import LuaRuntime
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
DIR = tempfile.mkdtemp(prefix='dcs_rec_') + '/'
for sub in ('Scripts/Hooks', 'Scripts/Camera6DOF', 'Logs', 'Config'): os.makedirs(DIR + sub, exist_ok=True)
for rel in ('Scripts/Hooks/Camera6DOF-hook.lua', 'Scripts/Camera6DOF/shared.lua', 'Scripts/Camera6DOF/export.lua', 'Scripts/Camera6DOF/link.lua','Scripts/Camera6DOF/vec.lua','Scripts/Camera6DOF/views.lua','Scripts/Camera6DOF/transition.lua','Scripts/Camera6DOF/freecam.lua','Scripts/Camera6DOF/director.lua','Scripts/Camera6DOF/recorder.lua','Scripts/Camera6DOF/chase.lua', 'Scripts/Camera6DOF/motion.lua','Scripts/Camera6DOF/hook_input.lua','Scripts/Camera6DOF/hook_instance.lua','Scripts/Camera6DOF/hook_zoom.lua','Scripts/Camera6DOF/hook_viewcmd.lua','Scripts/Camera6DOF/hook_remote.lua','Scripts/Camera6DOF/bm_files.lua','Scripts/Camera6DOF/bm_world.lua','Scripts/Camera6DOF/bm_nav.lua','Scripts/Camera6DOF/bm_track.lua','Scripts/Camera6DOF/bm_groups.lua',
            'Scripts/Camera6DOF/bookmarks.lua', 'Scripts/Camera6DOF/switch_instance.ps1'):
    shutil.copy(SRC + rel, DIR + rel)
lua = LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR = DIR
lua.globals().PYMK = lambda p: (os.makedirs(p, exist_ok=True), True)[1]
T = os.path.dirname(os.path.abspath(__file__))
lua.execute(open(T + '/harness_net.lua').read()); lua.execute(open(T + '/harness_bm.lua').read())
lua.execute(r"""
local function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
local function dist(a,b) local d={x=a.x-b.x,y=a.y-b.y,z=a.z-b.z}; return math.sqrt(dot(d,d)) end
cfgfile("return { smoothing=0.1, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, external_views=true, "..
  "external_min_distance=12, axes={ forward={src='JOY_Y'}, pan={src='JOY_RX'} }, bookmarks={duration=1}, view_transition={duration=1.5, duration_long=1.5, max_distance=20000}, "..
  "debug={record=true, record_minutes=5, record_radius=20000} }")
local W=newWorld(); W.obj.vel={x=60,y=0,z=0}; W.obj.dh=0.05
W.env.LoGetModelTime=function() return math.floor(W.T*1000+1e-6)/1000 end    -- v0.8.2: tiempo de simulacion (lineas T)
-- como en DCS, os.clock avanza dentro del fotograma (lo que tardan el mod y los demas scripts de Export): el mod usa la hora del
-- comienzo del fotograma y la reproduccion tiene que salir igual
do local nC, lastT = 0, -1
  W.env.os = setmetatable({ clock = function() if W.T ~= lastT then lastT = W.T; nC = 0 end; nC = nC + 1; return W.T + nC * 0.0004 end }, { __index = os })
end
local o=W.obj.pos
W.freecam(); W.cam={p={x=o.x-800,y=o.y+200,z=o.z},x={x=1,y=0,z=0},y={x=0,y=1,z=0},z={x=0,y=0,z=1}}
W.frame(25)
for i=1,5 do W.env.LuaExportBeforeNextFrame(); W.frame(1) end   -- v0.8.3: lineas U (antes del fotograma)
W.axis('JOY_Y',0.6); W.axis('JOY_RX',0.3); W.frame(60); W.axis('JOY_Y',0); W.axis('JOY_RX',0); W.frame(30)
BUS.send(47713, string.format('C6R1 %d bm_save tap', os.time()*1000)); W.frame(10)
W.axis('JOY_Y',-0.8); W.frame(40); W.axis('JOY_Y',0); W.frame(20)
BUS.send(47713, string.format('C6R1 %d bm_next tap', os.time()*1000)); W.frame(90)
-- vista de objeto con transicion y vuelta a F11
BUS.send(47713, string.format('C6R1 %d view_object tap', os.time()*1000)); W.frame(1)
W.leave(); W.objcam(); local P3={x=W.obj.pos.x+30,y=W.obj.pos.y+10,z=W.obj.pos.z+30}
W.cam={p=P3,x={x=-1,y=0,z=0},y={x=0,y=1,z=0},z={x=0,y=0,z=-1}}; W.attach(); W.frame(150)
BUS.send(47713, string.format('C6R1 %d view_free tap', os.time()*1000)); W.frame(1)
W.att=nil; W.leave(); W.freecam(); W.frame(150)
W.cb.onSimulationStop(); W.env.LuaExportStop()
local el=slurp(DIR..'Logs/Camera6DOF_Export.log')
local hl=slurp(DIR..'Logs/Camera6DOF_Hook.log')
REC=el:match('GRABANDO en Logs\\([^ ]+%.c6r)')
check('R1. debug.record: graba desde el inicio de la mision', REC~=nil, el:match('[^\n]*grabador[^\n]*'))
check('R2. al terminar la mision se para y lo anota', el:find('grabador: parado (fin de la mision)',1,true)~=nil, el:match('[^\n]*parado[^\n]*'))
check('R3. el hook lo sabe (aviso en el log)', hl:find('grabador: GRABANDO',1,true)~=nil, hl:match('[^\n]*grabador[^\n]*'))
check('R4. sin errores', not el:find('ERROR') and not hl:find('ERROR'), (el..hl):match('ERROR[^\n]*'))
""")
import subprocess
rec = DIR + 'Logs/' + str(lua.globals().REC)
sys.path.insert(0, os.path.join(os.path.dirname(T), 'grabador'))
import c6r, reproducir
g = c6r.leer(rec)
fr = c6r.fotogramas(g)
kinds = set(l[0] for _, ls in fr for l in ls)
def chk(n, c, i=None): print(('PASS ' if c else 'FAIL ') + n + ('   [%s]' % (i,) if i is not None else ''))
chk('R5. la grabacion se lee: cabecera, configuracion, fotogramas y fin', g.version and 'debug' in g.config and len(fr) > 500 and g.fin == 'fin de la mision', (g.version, len(fr), g.fin))
chk('R6. graba lecturas y poses de la camara, objetos, mensajes del hook, vista y tiempo de simulacion', {'R', 'W', 'N', 'O', 'M', 'E', 'T', 'U'} <= kinds, sorted(kinds))
r = reproducir.reproducir(rec, SRC)
chk('R7. reproducida con el mismo codigo: ningun fotograma distinto', r['fotogramas'] == len(fr) and r['distintos'] == 0 and r['comandos_distintos'] == 0 and not r['errores'], r)
# un cambio en el codigo (la transicion con la mezcla de antes en vez del modelo de movimiento): la reproduccion lo detecta
M = tempfile.mkdtemp(prefix='c6d_mut_') + '/'
shutil.copytree(SRC + 'Scripts', M + 'Scripts')
p = M + 'Scripts/Camera6DOF/transition.lua'
t = open(p, encoding='utf-8').read()
assert 'if st.mo then p = MO.step(' in t
open(p, 'w', encoding='utf-8').write(t.replace('if st.mo then p = MO.step(', 'if false then p = MO.step('))
r2 = reproducir.reproducir(rec, M)
chk('R8. con un cambio en las transiciones: la reproduccion dice desde que fotograma cambia', r2['distintos'] > 10 and r2['primero'] and not r2['errores'], (r2['distintos'], r2['primero']))
shutil.rmtree(M, ignore_errors=True)
r3 = subprocess.run([sys.executable, os.path.join(os.path.dirname(T), 'grabador', 'resumen.py'), rec], capture_output=True, text=True)
chk('R9. resumen.py: linea de tiempo de la grabacion', r3.returncode == 0 and 'vista object' in r3.stdout and 'transicion' in r3.stdout, (r3.stdout[-600:] + r3.stderr[-400:]))
# R10-R12: grabador desde el control remoto (Touch Portal): 'record tap' empieza y para; el estado lleva rec=1 mientras graba
lua.execute(r'''
local function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
cfgfile("return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, debug={record=false} }")
local W=newWorld(); W.freecam(); W.frame(20)
local function st() local r=BUS.sent(47700); return r[#r] or '' end
BUS.send(47713, string.format('C6R1 %d record tap', os.time()*1000)); W.frame(20)
local on=st()
BUS.send(47713, string.format('C6R1 %d record tap', os.time()*1000)); W.frame(20)
local off=st()
local el=slurp(DIR..'Logs/Camera6DOF_Export.log')
local hl=slurp(DIR..'Logs/Camera6DOF_Hook.log')
check('R10. record tap (control remoto): empieza a grabar y lo para con otro tap', el:find('GRABANDO en Logs',1,true)~=nil and el:find('grabador: parado (orden toggle)',1,true)~=nil, el:match('[^\n]*parado[^\n]*'))
check('R11. el estado para Touch Portal lleva rec=1 mientras graba y rec=0 al parar', on:find(' rec=1 ',1,true)~=nil and off:find(' rec=0 ',1,true)~=nil, on:sub(1,160))
check('R12. el hook lo anota', hl:find('boton remoto: grabador (toggle)',1,true)~=nil and hl:find('grabador: parado',1,true)~=nil, hl:match('[^\n]*grabador[^\n]*'))
''')
shutil.rmtree(DIR, ignore_errors=True) if os.environ.get("KEEP") is None else print(DIR)
