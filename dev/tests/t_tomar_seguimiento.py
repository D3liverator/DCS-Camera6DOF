# v0.34.0: tomar seguimiento (Touch Portal): seguimiento + seguimiento fijo sobre el avion elegido, sin cambiar de vista; con otro
# elegido pasa a el; con el mismo, se apaga. Con el modo grupo (boton de la orbita de grupo) sigue a la formacion.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile
from urllib.parse import unquote
from lupa.lua51 import LuaRuntime
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
T = os.path.dirname(os.path.abspath(__file__))
LUA = r"""
cfgfile("return { language='es', device_patterns={'SpaceMouse'}, axes={ pan={src='JOY_RX'} }, "..
  "track={ toggle=true, radius=150, smoothing=0.3, rate=120, lead=0, offset_max=10, offset_return=1, stabilize=0, approach=0, switch_margin=20, hop_hold=0, compensate=100, offset_frame=0 } }")
local W=newWorld(); W.obj.vel={x=0,y=0,z=0}; W.obj.dh=0
local o0=W.obj.pos
-- ALFA-1 y ALFA-2 en formacion (a 60 m) a 2 km delante; BRAVO a 400 m detras (el mas cercano)
local POS={ [401]={x=o0.x+2000,y=o0.y+500,z=o0.z}, [403]={x=o0.x+2000,y=o0.y+500,z=o0.z+60}, [402]={x=o0.x-400,y=o0.y+500,z=o0.z+50} }
local NM={ [401]='ALFA-1', [403]='ALFA-2', [402]='BRAVO-1' }
local function world() local r={}
  for id,p in pairs(POS) do r[id]={Name='A-10A',GroupName=NM[id]:sub(1,-3),UnitName=NM[id],Type={level1=1,level2=1},Position=p,Heading=0,Pitch=0,Bank=0,
    PositionAsMatrix={x={x=1,y=0,z=0},y={x=0,y=1,z=0},z={x=0,y=0,z=0},p=p}} end
  return r end
W.env.LoGetWorldObjects=world; LoGetWorldObjects=world
W.env.LoGetObjectById=function(id) return world()[id] end; LoGetObjectById=W.env.LoGetObjectById
W.freecam(); W.frame(10)
W.cam={p={x=o0.x,y=o0.y+500,z=o0.z},x={x=0,y=0,z=-1},y={x=0,y=1,z=0},z={x=1,y=0,z=0}}
W.frame(60)
local function send(f, op) BUS.send(47713, string.format('C6R1 %d %s %s', os.time()*1000, f, op or 'tap')) end
local function ST() local r=BUS.sent(47700); return r[#r] or '' end
local function kv(k) return ST():match(' '..k..'=(%S*)') end
local function selTo(name) for _=1,4 do if ST():find('sel_ac='..name, 1, true) then return end; send('sel_ac_next'); W.frame(40) end end
local function snap(tag) R[tag]={ track=kv('track'), sticky=kv('sticky'), take=kv('take_track'), tgt=kv('tgt'), n=kv('tgt_n'), orbit=kv('orbit'), view=kv('view'), sel=kv('sel_ac') } end
local p0={x=W.cam.p.x,y=W.cam.p.y,z=W.cam.p.z}
selTo('ALFA-1'); send('take_track'); W.frame(200); snap('a')            -- tomar: seguimiento + fijo sobre el elegido, solo ese avion
R.moved=math.abs(W.cam.p.x-p0.x)+math.abs(W.cam.p.y-p0.y)+math.abs(W.cam.p.z-p0.z)
W.frame(400); snap('a2')
selTo('BRAVO-1'); send('take_track'); W.frame(250); snap('b')            -- otro elegido: pasa a el
send('take_track'); W.frame(120); snap('c')                               -- el mismo: se apaga todo
send('chase_orbit','on'); W.frame(30); snap('g0')                         -- modo grupo, sin vista de avion
selTo('ALFA-1'); send('take_track'); W.frame(250); snap('g')              -- con el modo grupo: la formacion
send('chase_orbit','off'); W.frame(250); snap('g2')                       -- se apaga el modo grupo: solo el avion
send('track','off'); W.frame(60); snap('d')                               -- apagar el seguimiento (automatico): el fijo se apaga con el
send('track','on'); W.frame(200); snap('e')                               -- el seguimiento automatico sigue como siempre (el mas cercano, con su grupo)
send('track','off'); W.frame(60)
selTo('ALFA-1'); send('take_track'); W.frame(200); snap('h')              -- tomado otra vez...
send('track','toggle'); W.frame(90); snap('h2')                           -- ... y el boton del seguimiento automatico (alternar) lo apaga todo
send('track','toggle'); W.frame(200); snap('h3')                          -- y otra vez: seguimiento automatico normal, sin el fijo
-- v0.45.2: otra mision sin que DCS avisara del final de la anterior: ni el seguimiento tomado ni el modo grupo pasan a la nueva
send('track','off'); W.frame(60)
send('chase_orbit','on'); W.frame(30); selTo('ALFA-1'); send('take_track'); W.frame(200); snap('r0')
W.cb.onSimulationStart(); W.frame(150); snap('r1')
do local fh=io.open(DIR..'Logs/Camera6DOF_Engine.log','rb'); R.log=fh and fh:read('*a') or ''; if fh then fh:close() end end
do local fh=io.open(DIR..'Logs/Camera6DOF_Hook.log','rb'); R.hlog=fh and fh:read('*a') or ''; if fh then fh:close() end end
"""

def run(sc):
    DIR = tempfile.mkdtemp(prefix='dcs_tkt_') + '/'
    for sub in ('Scripts/Hooks', 'Scripts/Camera6DOF', 'Logs', 'Config'): os.makedirs(DIR + sub, exist_ok=True)
    copy_mod(SRC, DIR)
    lua = LuaRuntime(unpack_returned_tuples=True); g = lua.globals(); g.DIR = DIR; g.SC = sc
    g.PYMK = lambda p: (os.makedirs(p, exist_ok=True), True)[1]
    lua.execute(open(T + '/harness_net.lua').read()); lua.execute(open(T + '/harness_bm.lua').read())
    lua.execute('R = {}'); lua.execute(LUA)
    R = {k: (dict(v) if not isinstance(v, (str, int, float)) else v) for k, v in dict(g.R).items()}
    R = {k: ({a: unquote(b) if isinstance(b, str) else b for a, b in v.items()} if isinstance(v, dict) else v) for k, v in R.items()}
    shutil.rmtree(DIR, ignore_errors=True)
    return R
res = []
def chk(n, ok, i=''):
    ok = bool(ok); res.append(ok); print(('PASS ' if ok else 'FAIL ') + n + (' | ' + str(i) if i != '' else ''))
R = run('x')
S = lambda t: R.get(t) or {}
chk('T1. tomar seguimiento: enciende el seguimiento y el fijo sobre el avion elegido (solo ese avion), sin mover la camara de sitio ni cambiar de vista',
    S('a').get('track') == '1' and S('a').get('sticky') == '1' and S('a').get('take') == '1' and S('a').get('tgt') == 'ALFA' and S('a').get('n') == '1' and S('a').get('view') == 'free' and R.get('moved', 9) < 0.01, (S('a'), R.get('moved')))
chk('T2. y se queda con el (no cambia solo al mas cercano)', S('a2').get('tgt') == 'ALFA' and S('a2').get('n') == '1' and S('a2').get('take') == '1', S('a2'))
chk('T3. con otro avion elegido: pasa a el', S('b').get('tgt') == 'BRAVO' and S('b').get('take') == '1' and S('b').get('track') == '1', S('b'))
chk('T4. con el mismo elegido: apaga el seguimiento y el fijo', S('c').get('track') == '0' and S('c').get('sticky') == '0' and S('c').get('take') == '0', S('c'))
chk('T5. el modo grupo se enciende sin la vista de avion (estado orbit)', S('g0').get('orbit') == '1', S('g0'))
chk('T6. con el modo grupo: sigue a la formacion del avion elegido', S('g').get('tgt') == 'ALFA' and S('g').get('n') == '2' and S('g').get('take') == '1', S('g'))
chk('T7. al apagar el modo grupo: solo el avion', S('g2').get('n') == '1' and S('g2').get('orbit') == '0', S('g2'))
chk('T8. al apagar el seguimiento por otro lado, el fijo se apaga con el', S('d').get('track') == '0' and S('d').get('sticky') == '0' and S('d').get('take') == '0', S('d'))
chk('T9. el seguimiento automatico sigue como siempre', S('e').get('track') == '1' and S('e').get('sticky') == '0' and S('e').get('take') == '0' and S('e').get('tgt') in ('BRAVO', 'ALFA'), S('e'))
chk('T10. sin errores', 'ERROR' not in (R.get('log') or '') and 'ERROR' not in (R.get('hlog') or ''), [l for l in ((R.get('log') or '') + (R.get('hlog') or '')).splitlines() if 'ERROR' in l][:3])
chk('T11. con el seguimiento tomado, el boton del seguimiento automatico (alternar) apaga el seguimiento, el fijo y el tomado; pulsado otra vez, seguimiento automatico normal',
    S('h').get('take') == '1' and S('h2').get('track') == '0' and S('h2').get('sticky') == '0' and S('h2').get('take') == '0' and S('h2').get('tgt') in ('', None)
    and S('h3').get('track') == '1' and S('h3').get('sticky') == '0' and S('h3').get('take') == '0', (S('h'), S('h2'), S('h3')))
chk('T20. v0.45.2: una mision nueva sin aviso del final de la anterior empieza sin seguimiento tomado y sin modo grupo', S('r0').get('take') == '1' and S('r0').get('orbit') == '1' and S('r1').get('take') == '0' and S('r1').get('orbit') == '0' and S('r1').get('track') == '0', (S('r0'), S('r1')))
print('%d / %d' % (sum(res), len(res)))
