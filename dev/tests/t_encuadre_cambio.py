# v0.34.1: con el encuadre de grupo, al cambiar de objetivo el zoom no se abre de golpe mientras la camara gira hacia el nuevo.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile
from urllib.parse import unquote
from lupa.lua51 import LuaRuntime
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
T = os.path.dirname(os.path.abspath(__file__))
LUA = r"""
cfgfile("return { language='es', device_patterns={'SpaceMouse'}, axes={ pan={src='JOY_RX'} }, zoom={mode='fov', fov_min=3, fov_max=140}, "..
  "autozoom={ toggle=true, strength=75, smoothing=1, fit=75 }, group_fit={ toggle=true }, "..
  "track={ toggle=true, radius=150, smoothing=1, rate=180, lead=0, offset_max=10, offset_return=1, stabilize=0, approach=0, switch_margin=20, hop_hold=0, compensate=100, offset_frame=0 } }")
local W=newWorld(); W.obj.vel={x=0,y=0,z=0}; W.obj.dh=0
local o0=W.obj.pos
-- ALFA (dos aviones a 60 m) a 2 km delante; CHARLIE (dos aviones) a 2 km, 50 grados a un lado
local c50, s50 = math.cos(math.rad(50)), math.sin(math.rad(50))
local POS={ [401]={x=o0.x+2000,y=o0.y+500,z=o0.z}, [403]={x=o0.x+2000,y=o0.y+500,z=o0.z+60},
            [501]={x=o0.x+2000*c50,y=o0.y+500,z=o0.z+2000*s50}, [503]={x=o0.x+2000*c50,y=o0.y+500,z=o0.z+2000*s50+60} }
local NM={ [401]='ALFA-1', [403]='ALFA-2', [501]='CHARLIE-1', [503]='CHARLIE-2' }
local function world() local r={}
  for id,p in pairs(POS) do r[id]={Name='A-10A',GroupName=NM[id]:sub(1,-3),UnitName=NM[id],Type={level1=1,level2=1},Position=p,Heading=0,Pitch=0,Bank=0,
    PositionAsMatrix={x={x=1,y=0,z=0},y={x=0,y=1,z=0},z={x=0,y=0,z=0},p=p}} end
  return r end
W.env.LoGetWorldObjects=world; LoGetWorldObjects=world
W.env.LoGetObjectById=function(id) return world()[id] end; LoGetObjectById=W.env.LoGetObjectById
W.freecam(); W.fov=10; W.frame(10)
W.cam={p={x=o0.x,y=o0.y+500,z=o0.z},x={x=1,y=0,z=0},y={x=0,y=1,z=0},z={x=0,y=0,z=1}}
W.frame(60)
local function send(f, op) BUS.send(47713, string.format('C6R1 %d %s %s', os.time()*1000, f, op or 'tap')) end
local function ST() local r=BUS.sent(47700); return r[#r] or '' end
local function kv(k) return ST():match(' '..k..'=(%S*)') end
local function selTo(name) for _=1,5 do if ST():find('sel_ac='..name, 1, true) then return end; send('sel_ac_next'); W.frame(40) end end
send('chase_orbit','on'); send('group_fit','on'); W.frame(20)
selTo('ALFA-1'); send('take_track'); W.frame(500)
R.f0=W.fov; R.t0=kv('tgt'); R.n0=kv('tgt_n')
selTo('CHARLIE-1'); send('take_track')
local mx=0; for i=1,500 do W.frame(1); if W.fov>mx then mx=W.fov end end
R.fmax=mx; R.f1=W.fov; R.t1=kv('tgt'); R.n1=kv('tgt_n')
local q=POS[501]; local d={x=q.x-W.cam.p.x,y=q.y-W.cam.p.y,z=q.z+30-W.cam.p.z}; local n=math.sqrt(d.x*d.x+d.y*d.y+d.z*d.z)
R.ang=math.deg(math.acos(math.max(-1,math.min(1,(d.x*W.cam.x.x+d.y*W.cam.x.y+d.z*W.cam.x.z)/n))))
do local fh=io.open(DIR..'Logs/Camera6DOF_Engine.log','rb'); R.log=fh and fh:read('*a') or ''; if fh then fh:close() end end
do local fh=io.open(DIR..'Logs/Camera6DOF_Hook.log','rb'); R.hlog=fh and fh:read('*a') or ''; if fh then fh:close() end end
"""


def run(sc):
    DIR = tempfile.mkdtemp(prefix='dcs_enc_') + '/'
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
info = {k: v for k, v in R.items() if k not in ('log', 'hlog')}
chk('E1. encuadre de grupo sobre ALFA: sigue a la formacion con el zoom que tenia', R.get('t0') == 'ALFA' and R.get('n0') == '2' and abs(R.get('f0', 0) - 10) < 0.5, info)
chk('E2. al tomar CHARLIE (a 50 grados): la camara llega a el', R.get('t1') == 'CHARLIE' and R.get('n1') == '2' and R.get('ang', 99) < 1.5, info)
chk('E3. ... y el zoom no se abre de golpe por el camino (antes se abria de 10 a 98 grados)', R.get('fmax', 999) < R.get('f0', 0) * 1.3, info)
chk('E4. ... ni se queda en un zoom distinto', abs(R.get('f1', 0) - R.get('f0', 1)) < 0.5, info)
chk('E5. sin errores', 'ERROR' not in (R.get('log') or '') and 'ERROR' not in (R.get('hlog') or ''))
print('%d / %d' % (sum(res), len(res)))
