# v0.37.0: cuando el grupo seguido cambia (un avion se separa o se une), la camara va del centro anterior al nuevo con una
# transicion de track.regroup segundos; antes daba un golpe (el giro pasaba de 0,9 a 6,9 grados/s en un fotograma).
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile
from lupa.lua51 import LuaRuntime
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
T = os.path.dirname(os.path.abspath(__file__))
LUA = r"""
cfgfile("return { language='es', device_patterns={'SpaceMouse'}, axes={ pan={src='JOY_RX'} }, zoom={mode='fov', fov_min=3, fov_max=140}, "..
  "track={ toggle=true, radius=150, smoothing=1, rate=180, lead=0.15, offset_max=10, offset_return=1.5, stabilize="..STAB..", approach=4, switch_margin=25, hop_hold=10, compensate=100, offset_frame=80"..EXTRA.." } }")
local W=newWorld(); W.obj.vel={x=0,y=0,z=0}; W.obj.dh=0
local o0=W.obj.pos
local SEP = (MODE=='join') and 500 or 60
local POS={ [401]={x=o0.x+1500,y=o0.y+500,z=o0.z-800}, [403]={x=o0.x+1500,y=o0.y+500,z=o0.z-800-SEP} }
local VEL={ [401]={x=0,y=0,z=80}, [403]={x=0,y=0,z=80} }
local NM={ [401]='ALFA-1', [403]='ALFA-2' }
local function world() local r={}
  for id,p in pairs(POS) do r[id]={Name='A-10A',GroupName='ALFA',UnitName=NM[id],Type={level1=1,level2=1},Position=p,Heading=0,Pitch=0,Bank=0,
    PositionAsMatrix={x={x=1,y=0,z=0},y={x=0,y=1,z=0},z={x=0,y=0,z=0},p=p}} end
  return r end
W.env.LoGetWorldObjects=world; LoGetWorldObjects=world
W.env.LoGetObjectById=function(id) return world()[id] end; LoGetObjectById=W.env.LoGetObjectById
local function step(n, f) for i=1,n do
    for id,p in pairs(POS) do local v=VEL[id]; POS[id]={x=p.x+v.x/60,y=p.y+v.y/60,z=p.z+v.z/60} end
    W.frame(1); if f then f(i) end end end
W.freecam(); W.fov=10; step(10)
W.cam={p={x=o0.x,y=o0.y+500,z=o0.z},x={x=1,y=0,z=0},y={x=0,y=1,z=0},z={x=0,y=0,z=1}}
step(60)
local function send(f, op) BUS.send(47713, string.format('C6R1 %d %s %s', os.time()*1000, f, op or 'tap')) end
local function ST() local r=BUS.sent(47700); return r[#r] or '' end
if MODE=='take' then send('chase_orbit','on'); step(20); send('take_track') else send('track','on') end
step(360)
R.n0=ST():match(' tgt_n=(%S*)')
-- ALFA-2 se separa: 100 m/s respecto a ALFA-1
if MODE=='join' then VEL[403]={x=0,y=0,z=180} else VEL[403]={x=0,y=0,z=-20} end
local joined=false
local prev, rates, errs = W.cam.x, {}, {}
step(600, function(i)
  if MODE=='join' and not joined and POS[401].z-POS[403].z < 60 then VEL[403]={x=0,y=0,z=80}; joined=true end
  local c=W.cam.x; local d=math.max(-1,math.min(1,c.x*prev.x+c.y*prev.y+c.z*prev.z)); prev=c
  rates[i]=math.deg(math.acos(d))*60
  local q=POS[401]; local e={x=q.x-W.cam.p.x,y=q.y-W.cam.p.y,z=q.z-W.cam.p.z}; local n=math.sqrt(e.x*e.x+e.y*e.y+e.z*e.z)
  errs[i]=math.deg(math.acos(math.max(-1,math.min(1,(e.x*c.x+e.y*c.y+e.z*c.z)/n))))
end)
R.rates=rates; R.errs=errs; R.n1=ST():match(' tgt_n=(%S*)')
"""
def run(mode, stab, extra=''):
    DIR = tempfile.mkdtemp(prefix='dcs_spl_') + '/'
    for sub in ('Scripts/Hooks', 'Scripts/Camera6DOF', 'Logs', 'Config'): os.makedirs(DIR + sub, exist_ok=True)
    copy_mod(SRC, DIR)
    lua = LuaRuntime(unpack_returned_tuples=True); g = lua.globals(); g.DIR = DIR; g.MODE = mode; g.STAB = str(stab); g.EXTRA = extra
    g.PYMK = lambda p: (os.makedirs(p, exist_ok=True), True)[1]
    lua.execute(open(T + '/harness_net.lua').read()); lua.execute(open(T + '/harness_bm.lua').read())
    lua.execute('R = {}'); lua.execute(LUA)
    R = dict(g.R); r = [R['rates'][i] for i in range(1, 601)]; e = [R['errs'][i] for i in range(1, 601)]
    log = open(DIR + 'Logs/Camera6DOF_Engine.log', errors='replace').read()
    shutil.rmtree(DIR, ignore_errors=True)
    return R['n0'], R['n1'], r, e, log
res = []
def chk(n, ok, i=''):
    ok = bool(ok); res.append(ok); print(('PASS ' if ok else 'FAIL ') + n + (' | ' + str(i) if i != '' else ''))
def acc(r): return max(abs(r[i] - r[i - 1]) * 60 for i in range(1, 600))
for mode, stab in (('auto', 0), ('auto', 0.2), ('take', 0)):
    n0, n1, r, e, log = run(mode, stab)
    chk('G-%s-%s. un avion se separa del grupo seguido (2 -> 1): la camara va al que queda sin golpe (aceleracion del giro < 60 grados/s2; antes 380) y acaba en el'
        % (mode, stab), n0 == '2' and n1 == '1' and acc(r) < 60 and e[-1] < 1.0 and 'transicion de 3.0 s' in log and 'ERROR' not in log, (n0, n1, round(acc(r)), round(e[-1], 2)))
n0, n1, r, e, log = run('auto', 0, ', regroup=0')
chk('G4. con track.regroup = 0, como antes: de golpe', n0 == '2' and n1 == '1' and acc(r) > 200 and 'transicion de' not in log, round(acc(r)))
n0, n1, r, e, log = run('auto', 0, ', regroup=6')
k = max(range(600), key=lambda i: r[i])
chk('G5. con track.regroup = 6 la transicion dura el doble: giro maximo mas bajo', acc(r) < 40 and max(r) < 6.0 and 'transicion de 6.0 s' in log, (round(acc(r)), round(max(r), 1)))
n0, n1, r, e, log = run('join', 0)
chk('G6. un avion se une al grupo seguido (1 -> 2): tambien con transicion', n0 == '1' and n1 == '2' and acc(r) < 60 and 'transicion de 3.0 s' in log and 'ERROR' not in log, (n0, n1, round(acc(r))))
print('%d / %d' % (sum(res), len(res)))
