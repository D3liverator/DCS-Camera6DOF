# v0.33.10: al encender el seguimiento fijo, el objetivo es el avion que esta en camara: el que ya se sigue o, sin seguimiento, el que
# mira la camara; no el elegido en Touch Portal (antes se quedaba con el elegido, que solia ser otro).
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
-- ALFA a 2 km delante de la camara; BRAVO a 400 m detras (el mas cercano)
local POS={ [401]={x=o0.x+2000,y=o0.y+500,z=o0.z}, [402]={x=o0.x-400,y=o0.y+500,z=o0.z+50} }
local NM={ [401]='ALFA-1', [402]='BRAVO-1' }
local function world() local r={}
  for id,p in pairs(POS) do r[id]={Name='A-10A',GroupName=NM[id],UnitName=NM[id],Type={level1=1,level2=1},Position=p,Heading=0,Pitch=0,Bank=0,
    PositionAsMatrix={x={x=1,y=0,z=0},y={x=0,y=1,z=0},z={x=0,y=0,z=0},p=p}} end
  return r end
W.env.LoGetWorldObjects=world; LoGetWorldObjects=world
W.env.LoGetObjectById=function(id) return world()[id] end; LoGetObjectById=W.env.LoGetObjectById
W.freecam(); W.frame(10)
W.cam={p={x=o0.x,y=o0.y+500,z=o0.z},x={x=1,y=0,z=0},y={x=0,y=1,z=0},z={x=0,y=0,z=1}}
W.frame(60)
local function send(f, op) BUS.send(47713, string.format('C6R1 %d %s %s', os.time()*1000, f, op or 'tap')) end
local function ST() local r=BUS.sent(47700); return r[#r] or '' end
-- el elegido en Touch Portal: el que no esta en camara
local function selTo(name) for _=1,3 do if ST():find('sel_ac='..name, 1, true) then return end; send('sel_ac_next'); W.frame(40) end end
if SC=='re' or SC=='nada' then
  -- el fijo se queda puesto de una vez anterior (fijado BRAVO); con el seguimiento apagado la camara se lleva a mirar a ALFA
  -- ('re') o al cielo ('nada'), y se enciende el seguimiento
  send('track','on'); W.frame(150); send('sticky','on'); W.frame(120); R.tgt0=ST():match('tgt=(%S+)')
  send('track','off'); W.frame(30); R.st0=ST():match(' sticky=(%d)')
  if SC=='re' then W.cam={p=W.cam.p,x={x=1,y=0,z=0},y={x=0,y=1,z=0},z={x=0,y=0,z=1}}
  else W.cam={p=W.cam.p,x={x=0,y=1,z=0},y={x=-1,y=0,z=0},z={x=0,y=0,z=1}} end
  W.frame(30); R.sel=ST():match('sel_ac=(%S+)')
  send('track','on'); W.frame(200)
elseif SC=='sin' then
  selTo('BRAVO-1'); R.sel=ST():match('sel_ac=(%S+)')
  send('sticky','on'); W.frame(10); send('track','on'); W.frame(120)
else
  send('track','on'); W.frame(150)                 -- el seguimiento elige el mas cercano: BRAVO (la camara se vuelve hacia el)
  selTo('ALFA-1'); R.sel=ST():match('sel_ac=(%S+)')
  send('sticky','on'); W.frame(120)
end
R.tgt=ST():match('tgt=(%S+)')
W.frame(300); R.tgt2=ST():match('tgt=(%S+)')
if SC=='con' then W.frame(2200) end
do local fh=io.open(DIR..'Logs/Camera6DOF_Engine.log','rb'); R.log=fh and fh:read('*a') or ''; if fh then fh:close() end end
"""
def run(sc):
    DIR = tempfile.mkdtemp(prefix='dcs_stk_') + '/'
    for sub in ('Scripts/Hooks', 'Scripts/Camera6DOF', 'Logs', 'Config'): os.makedirs(DIR + sub, exist_ok=True)
    copy_mod(SRC, DIR)
    lua = LuaRuntime(unpack_returned_tuples=True); g = lua.globals(); g.DIR = DIR; g.SC = sc
    g.PYMK = lambda p: (os.makedirs(p, exist_ok=True), True)[1]
    lua.execute(open(T + '/harness_net.lua').read()); lua.execute(open(T + '/harness_bm.lua').read())
    lua.execute('R = {}'); lua.execute(LUA)
    R = {k: (unquote(v) if isinstance(v, str) else v) for k, v in dict(g.R).items()}
    shutil.rmtree(DIR, ignore_errors=True)
    return R
res = []
def chk(n, ok, i=''):
    ok = bool(ok); res.append(ok); print(('PASS ' if ok else 'FAIL ') + n + (' | ' + str(i) if i != '' else ''))
R = run('con')
chk('K1. con el seguimiento siguiendo a BRAVO y ALFA elegido en Touch Portal: el seguimiento fijo se queda con BRAVO (el que esta en camara)',
    R.get('sel') == 'ALFA-1' and R.get('tgt') == 'BRAVO-1' and R.get('tgt2') == 'BRAVO-1', {k: v for k, v in R.items() if k != 'log'})
R = run('sin')
chk('K2. sin seguimiento, la camara mirando a ALFA (BRAVO, el elegido, mas cerca pero detras): el seguimiento fijo se queda con ALFA',
    R.get('sel') == 'BRAVO-1' and R.get('tgt') == 'ALFA-1' and R.get('tgt2') == 'ALFA-1', {k: v for k, v in R.items() if k != 'log'})
R = run('con')
Qs = [l for l in (R.get('log') or '').splitlines() if 'seguimiento: calidad en 30 s' in l]
chk('K3. v0.33.11: con el seguimiento, cada 30 s el log del motor dice la calidad de los datos (fotogramas, repetidos, saltos de la posicion)',
    len(Qs) >= 1 and 'fotogramas de' in Qs[0] and 'maximo' in Qs[0], Qs[:1] or (R.get('log') or '')[-300:])
R = run('re')
chk('K4. v0.37.1: con el seguimiento fijo ya puesto (fijado BRAVO de antes) y la camara mirando a ALFA, encender el seguimiento fija a ALFA, el que esta en pantalla',
    R.get('tgt0') == 'BRAVO-1' and R.get('st0') == '1' and R.get('tgt') == 'ALFA-1' and R.get('tgt2') == 'ALFA-1' and 'el que esta en pantalla' in R.get('log', ''), {k: v for k, v in R.items() if k != 'log'})
R = run('nada')
chk('K5. ... y sin ningun avion en pantalla, suelta el anterior y fija el primero que elige el seguimiento',
    R.get('tgt0') == 'BRAVO-1' and R.get('tgt') in ('ALFA-1', 'BRAVO-1') and R.get('tgt2') == R.get('tgt') and 'ningun avion en pantalla' in R.get('log', '') and 'ERROR' not in R.get('log', ''), {k: v for k, v in R.items() if k != 'log'})
print('%d / %d' % (sum(res), len(res)))
