# v0.35.1: el seguimiento (y las listas de aviones) no cuentan las bengalas (objetos sin nombre de tipo aereo) ni el piloto eyectado.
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
-- ALFA-1 a 2 km delante. Mas cerca de la camara: una rafaga de bengalas (objetos sin nombre, de tipo aereo) y un piloto eyectado
local OBJ={ [401]={ n='A-10A', u='ALFA-1', t={level1=1,level2=1,level3=6,level4=17}, p={x=o0.x+2000,y=o0.y+500,z=o0.z} } }
local FL={level1=1,level2=(SC.fl2 ~= 0) and SC.fl2 or nil,level3=43,level4=9}
for i=1,12 do OBJ[900+i]={ n='', u='', t=FL, p={x=o0.x+300+i*15,y=o0.y+480-i*4,z=o0.z+100} } end
OBJ[950]={ n='Pilot', u='', t={level1=1,level2=3,level3=43,level4=19}, p={x=o0.x+200,y=o0.y+450,z=o0.z-80} }
local function world() local r={}
  for id,e in pairs(OBJ) do r[id]={Name=e.n,GroupName=e.u,UnitName=e.u,Type=e.t,Position=e.p,Heading=0,Pitch=0,Bank=0,
    PositionAsMatrix={x={x=1,y=0,z=0},y={x=0,y=1,z=0},z={x=0,y=0,z=0},p=e.p}} end
  return r end
W.env.LoGetWorldObjects=world; LoGetWorldObjects=world
W.env.LoGetObjectById=function(id) return world()[id] end; LoGetObjectById=W.env.LoGetObjectById
W.freecam(); W.frame(10)
W.cam={p={x=o0.x,y=o0.y+500,z=o0.z},x={x=1,y=0,z=0},y={x=0,y=1,z=0},z={x=0,y=0,z=1}}
W.frame(60)
local function send(f, op) BUS.send(47713, string.format('C6R1 %d %s %s', os.time()*1000, f, op or 'tap')) end
local function ST() local r=BUS.sent(47700); return r[#r] or '' end
local function kv(k) return ST():match(' '..k..'=(%S*)') end
send('track','on'); W.frame(300)
R.tgt=kv('tgt'); R.n=kv('tgt_n'); R.sel=kv('sel_ac'); R.seln=kv('sel_ac_n') or (ST():match(' sel_ac=%S* (%S*)'))
R.st=ST()
local q=OBJ[401].p; local d={x=q.x-W.cam.p.x,y=q.y-W.cam.p.y,z=q.z-W.cam.p.z}; local n=math.sqrt(d.x*d.x+d.y*d.y+d.z*d.z)
R.ang=math.deg(math.acos(math.max(-1,math.min(1,(d.x*W.cam.x.x+d.y*W.cam.x.y+d.z*W.cam.x.z)/n))))
local names={}
for _=1,6 do send('sel_ac_next'); W.frame(30); names[#names+1]=kv('sel_ac') or '?' end
R.names=table.concat(names,',')
do local fh=io.open(DIR..'Logs/Camera6DOF_Engine.log','rb'); R.log=fh and fh:read('*a') or ''; if fh then fh:close() end end
do local fh=io.open(DIR..'Logs/Camera6DOF_Hook.log','rb'); R.hlog=fh and fh:read('*a') or ''; if fh then fh:close() end end
"""


def run(sc):
    DIR = tempfile.mkdtemp(prefix='dcs_fla_') + '/'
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
for nombre, sc in (('caida libre (level2 = 3)', {'fl2': 3}), ('tipo de avion (level2 = 1)', {'fl2': 1}), ('sin level2', {'fl2': 0})):
    R = run(sc)
    info = {k: v for k, v in R.items() if k not in ('log', 'hlog', 'st')}
    lines = [l for l in (R.get('log') or '').splitlines() if 'seguimiento: objetivo' in l]
    chk('B1. bengalas de ' + nombre + ': el seguimiento automatico va al avion (un solo avion en el grupo), no a las bengalas ni al piloto',
        R.get('tgt') == 'ALFA-1' and R.get('n') == '1' and R.get('ang', 99) < 1.5 and all('A-10A' in l for l in lines), (info, lines[-2:]))
    chk('B2. ... y la lista de aviones de Touch Portal solo tiene el avion', set((R.get('names') or '').split(',')) == {'ALFA-1'}, R.get('names'))
    chk('B3. ... sin errores', 'ERROR' not in (R.get('log') or '') and 'ERROR' not in (R.get('hlog') or ''))
print('%d / %d' % (sum(res), len(res)))
