# v0.16.0: el hook y el motor se hablan por colas en memoria (sin UDP): el mod solo abre el puerto del control remoto (udp_port + 100);
# dos instancias con el mismo udp_port ya no se estorban en el canal interno; el export.lua que cargue una instalacion antigua desde
# Scripts\Export.lua no hace nada ni da error; las opciones apply_mode, send_hz y watchdog ya no existen; si el motor no arranca,
# el hook lo avisa.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile
from lupa.lua51 import LuaRuntime
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
T = os.path.dirname(os.path.abspath(__file__))
def chk(n, c, i=None): print(('PASS ' if c else 'FAIL ') + n + ('   [%s]' % (i,) if i is not None else ''))

def run(script, breakEngine=False):
    DIR = tempfile.mkdtemp(prefix='dcs_v016_') + '/'
    for sub in ('Scripts/Hooks', 'Scripts/Camera6DOF', 'Logs', 'Config'): os.makedirs(DIR + sub, exist_ok=True)
    copy_mod(SRC, DIR)
    if breakEngine: open(DIR + 'Scripts/Camera6DOF/engine.lua', 'w').write('esto no es lua')
    lua = LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR = DIR
    lua.globals().PYMK = lambda p: (os.makedirs(p, exist_ok=True), True)[1]
    lua.execute(open(T + '/harness_net.lua').read()); lua.execute(open(T + '/harness_bm.lua').read())
    lua.execute(r"""
function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
function send(f, op) BUS.send(47713, string.format('C6R1 %d %s %s', os.time()*1000, f, op or 'tap')) end
cfgfile("return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, speed={move=20, turn=40}, bookmarks={duration=1}, "..
  "axes={ forward={src='JOY_Y', invert=false} }, apply_mode='direct', send_hz=5, watchdog=0.2, udp_port=47613 }")
R={}
""" + script + """
HL=slurp(DIR..'Logs/Camera6DOF_Hook.log'); EL=slurp(DIR..'Logs/Camera6DOF_Engine.log')
""")
    G = lua.globals(); out = dict(R=dict(G.R.items()), HL=G.HL, EL=G.EL, DIR=DIR)
    return out

o = run(r"""
W=newWorld(); W.FPS=50; W.freecam(); W.frame(30)
local ports={} for p in pairs(BUS.ports) do ports[#ports+1]=p end table.sort(ports); R.ports=table.concat(ports,',')
-- el eje mueve la camara cada fotograma (send_hz = 5 del archivo ya no cuenta): 1 s a 20 m/s
local x0=W.cam.p.x; W.axis('JOY_Y',1); W.frame(50); R.fwd=math.abs(W.cam.p.x-x0)
-- se suelta el eje: para en el acto (smoothing 0)
W.axis('JOY_Y',0); W.frame(5); local x1=W.cam.p.x; W.frame(30); R.stop=math.abs(W.cam.p.x-x1)
-- ordenes y avisos por las colas: guardar un marcador y volver
send('bm_save'); W.frame(5); local A={x=W.cam.p.x,y=W.cam.p.y,z=W.cam.p.z}
W.axis('JOY_Y',1); W.frame(50); W.axis('JOY_Y',0); W.frame(5)
send('bm_goto','1'); W.frame(100); R.back=math.abs(W.cam.p.x-A.x)
R.msg=#BUS.msgs('bm')
R.udp=0; for _,m in ipairs(BUS.log) do if m.port==47613 or m.port==47813 then R.udp=R.udp+1 end end
-- el export.lua de una instalacion antigua, cargado como lo cargaba Scripts\Export.lua: ni error ni funciones
local e=setmetatable({}, {__index=_G}); local f=assert(loadfile(DIR..'Scripts/Camera6DOF/export.lua')); setfenv(f,e)
R.stubOk=pcall(f); R.stubFn=rawget(e,'LuaExportAfterNextFrame')==nil and rawget(e,'Camera6DOF_Set')==nil
R.cfg=W.eng.__Camera6DOF_C.cfg.apply_mode==nil and W.eng.__Camera6DOF_C.cfg.send_hz==nil and W.eng.__Camera6DOF_C.cfg.watchdog==nil
W.cb.onSimulationStop()
""")
R = o['R']
chk('U1. el mod solo abre el puerto del control remoto (udp_port + 100): ni udp_port ni udp_port + 200', R['ports'] == '47713', R['ports'])
chk('U2. el eje mueve la camara cada fotograma (1 s a 20 m/s) y al soltarlo para', abs(R['fwd'] - 20) < 1 and R['stop'] < 0.01, (round(R['fwd'], 2), R['stop']))
chk('U3. ordenes y avisos por las colas: guardar un marcador, moverse y volver; el aviso llega al hook', R['back'] < 0.05 and R['msg'] >= 2, (R['back'], R['msg']))
chk('U4. nada sale por UDP hacia udp_port ni udp_port + 200', R['udp'] == 0, R['udp'])
chk('U5. export.lua (instalacion antigua con la linea en Export.lua): no da error ni define nada', R['stubOk'] and R['stubFn'])
chk('U6. apply_mode, send_hz y watchdog ya no existen (el mod los ignora)', R['cfg'])
chk('U7. logs: motor arrancado, ordenes contadas al acabar y sin errores',
    'motor (hook): arrancado' in o['HL'] and 'motor: motor OK (ordenes=' in o['HL'] and 'ordenes del hook ejecutadas=' in o['EL'] and 'ERROR' not in o['HL'] and 'ERROR' not in o['EL'],
    [l for l in (o['HL'] + o['EL']).splitlines() if 'ERROR' in l][:3])
shutil.rmtree(o['DIR'], ignore_errors=True)

# si el motor no arranca (engine.lua roto), el hook lo avisa y no falla
o = run(r"""
W=newWorld(); W.FPS=50; W.freecam(); W.axis('JOY_Y',1); R.ok=pcall(W.frame, 30); R.eng=W.eng==nil
""", breakEngine=True)
chk('U8. si el motor no arranca, el hook lo avisa (log y pantalla) y sigue sin errores de Lua',
    o['R']['ok'] and o['R']['eng'] and 'el motor del mod no ha arrancado' in o['HL'], [l for l in o['HL'].splitlines() if 'motor' in l][:3])
shutil.rmtree(o['DIR'], ignore_errors=True)
