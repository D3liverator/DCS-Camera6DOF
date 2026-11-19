# v0.39.1 (peticion del usuario): al entrar en una vista de avion (onboard, orbita, orbita libre) el seguimiento se apaga; despues se
# puede encender con su boton. Tan cerca del avion el seguimiento daba movimientos raros.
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
local function st(tag) R[tag]={ track=kv('track'), sticky=kv('sticky'), take=kv('take_track'), chase=kv('chase'), mode=kv('chase_mode') } end
R.keys = ST()
selTo('ALFA-1')
send('track','on'); W.frame(120); st('a0')                               -- seguimiento encendido, camara libre
send('take_onboard'); W.frame(200); st('a')                              -- entrar en onboard: el seguimiento se apaga
send('track','on'); W.frame(120); st('a2')                               -- se puede volver a encender con su boton...
W.frame(200); st('a3')                                                   -- ... y se queda encendido
send('take_orbit_free'); W.frame(250); st('b')                           -- pasar a la orbita libre (otro modo): se apaga otra vez
send('track','on'); W.frame(60)
send('chase_orbit','toggle'); W.frame(60); st('b2')                      -- el modo grupo no es entrar en una vista: sigue encendido
selTo('BRAVO-1'); send('take_orbit_free'); W.frame(250); st('c')         -- la misma vista sobre otro avion: se apaga
send('take_free'); W.frame(120)
send('take_track'); W.frame(200); st('d0')                               -- seguimiento tomado (seguimiento + fijo), camara libre
send('take_orbit'); W.frame(250); st('d')                                -- entrar en la orbita: se apagan los dos
send('take_track'); W.frame(200); st('e')                                -- y dentro de la vista se puede tomar el seguimiento
do local fh=io.open(DIR..'Logs/Camera6DOF_Engine.log','rb'); R.log=fh and fh:read('*a') or ''; if fh then fh:close() end end
do local fh=io.open(DIR..'Logs/Camera6DOF_Hook.log','rb'); R.hlog=fh and fh:read('*a') or ''; if fh then fh:close() end end
"""

def run(sc):
    DIR = tempfile.mkdtemp(prefix='dcs_vss_') + '/'
    for sub in ('Scripts/Hooks', 'Scripts/Camera6DOF', 'Logs', 'Config'): os.makedirs(DIR + sub, exist_ok=True)
    copy_mod(SRC, DIR)
    lua = LuaRuntime(unpack_returned_tuples=True); g = lua.globals(); g.DIR = DIR; g.SC = sc
    g.PYMK = lambda p: (os.makedirs(p, exist_ok=True), True)[1]
    lua.execute(open(T + '/harness_net.lua').read()); lua.execute(open(T + '/harness_bm.lua').read())
    lua.execute('R = {}'); lua.execute(LUA)
    R = {k: (dict(v) if not isinstance(v, (str, int, float)) else v) for k, v in dict(g.R).items()}
    shutil.rmtree(DIR, ignore_errors=True)
    return R
R = run('')
res = []
def chk(n, ok, x=''):
    res.append(bool(ok)); print(('PASS ' if ok else 'FAIL ') + n + (('   [%s]' % (str(x)[:420],)) if x != '' else ''))
def t(k): return (R[k].get('track'), R[k].get('sticky'), R[k].get('take'))
chk('V1. con el seguimiento encendido, entrar en onboard lo apaga (y se anota en el log del hook)',
    R['a0']['track'] == '1' and R['a']['track'] == '0' and R['a']['chase'] == '1' and 'vista de avion: seguimiento de objetivo -> desactivado (al entrar en onboard)' in R['hlog'], (R['a0'], R['a']))
chk('V2. dentro de la vista se puede volver a encender con su boton, y se queda encendido', R['a2']['track'] == '1' and R['a3']['track'] == '1', (R['a2'], R['a3']))
chk('V3. pasar a otra vista (orbita libre) lo apaga otra vez', R['b']['track'] == '0' and 'al entrar en orbita libre' in R['hlog'], R['b'])
chk('V4. encender el modo grupo no es entrar en una vista: el seguimiento sigue encendido', R['b2']['track'] == '1', R['b2'])
chk('V5. la misma vista sobre otro avion: se apaga', R['c']['track'] == '0', R['c'])
chk('V6. un seguimiento tomado (seguimiento + fijo) tambien se apaga al entrar en la orbita, con el fijo', t('d0') == ('1', '1', '1') and t('d') == ('0', '0', '0') and 'al entrar en orbita' in R['hlog'], (t('d0'), t('d')))
chk('V7. y dentro de la vista se puede tomar el seguimiento', t('e') == ('1', '1', '1'), t('e'))
chk('V8. ni un ERROR en los logs', 'ERROR' not in R['log'] and 'ERROR' not in R['hlog'])
print('%d / %d' % (sum(res), len(res)))
