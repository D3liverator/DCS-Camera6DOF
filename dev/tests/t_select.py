# v0.12.0: elegir y tomar (modelo de produccion de Touch Portal). Los botones anterior / siguiente solo ELIGEN (avion, camara onboard
# de su tipo, marcador de F11) y no mueven la camara; Orbita / Onboard / Libre la llevan a lo elegido. El estado para Touch Portal
# trae lo elegido ([i/n]) y lo que esta en camara (un avion: su nombre; un grupo: los numeros, 1-2). Con views.buttons = 'select'
# los botones de siempre (F2, vista de objeto, F11, avion y marcador siguiente / anterior) hacen lo mismo.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile
from urllib.parse import unquote
from lupa.lua51 import LuaRuntime
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
T = os.path.dirname(os.path.abspath(__file__))
DIR = tempfile.mkdtemp(prefix='dcs_sel_') + '/'
for sub in ('Scripts/Hooks', 'Scripts/Camera6DOF', 'Logs', 'Config'): os.makedirs(DIR + sub, exist_ok=True)
shutil.copy(SRC + 'Scripts/Hooks/Camera6DOF-hook.lua', DIR + 'Scripts/Hooks/Camera6DOF-hook.lua')
for f in os.listdir(SRC + 'Scripts/Camera6DOF'): shutil.copy(SRC + 'Scripts/Camera6DOF/' + f, DIR + 'Scripts/Camera6DOF/' + f)
lua = LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR = DIR
lua.globals().PYMK = lambda p: (os.makedirs(p, exist_ok=True), True)[1]
lua.execute(open(T + '/harness_net.lua').read()); lua.execute(open(T + '/harness_bm.lua').read())
lua.execute(r"""
local function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
cfgfile("return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, "..
  "axes={ forward={src='JOY_Y', invert=false}, pan={src='JOY_RX', invert=false}, tilt={src='JOY_RZ'}, roll={src='JOY_RY'}, up={src='JOY_Z'}, right={src='JOY_X'} }, "..
  "bookmarks={duration=1}, view_transition={duration=1, duration_long=1, max_distance=20000}, track={radius=150}, views={ buttons='select' }, "..
  "chase={ toggle=true, distance=60, elevation=10, azimuth=180, frame='heading', lag=0, stabilize=0, orbit_rate=60, zoom_rate=1, min_distance=10, max_distance=3000, onboard_speed=5, onboard_turn=45 } }")
local W=newWorld()
local o0={x=1000,y=2000,z=3000}
local function model() return math.floor(W.T*1000+1e-6)/1000 end
W.env.LoGetModelTime=model; LoGetModelTime=model
-- YILDIZ-1 y -2 en formacion (50 m), YILDIZ-3 a 3 km; los tres en linea recta a 100 m/s (los nombres, desordenados)
local OFF={ [303]={x=0,y=0,z=0}, [301]={x=-40,y=0,z=-30}, [302]={x=200,y=0,z=3000} }
local NM={ [303]='YILDIZ-1', [301]='YILDIZ-2', [302]='YILDIZ-3' }
local function world() local r={}
  for id,d in pairs(OFF) do
    local p={x=o0.x+100*W.T+d.x, y=o0.y+d.y, z=o0.z+d.z}
    r[id]={Name='A-10A',GroupName=NM[id],UnitName=NM[id],Type={level1=1,level2=1},Position=p,Heading=0,Pitch=0,Bank=0,
      PositionAsMatrix={x={x=1,y=0,z=0},y={x=0,y=1,z=0},z={x=0,y=0,z=0},p=p}}
  end
  return r end
W.env.LoGetWorldObjects=world; LoGetWorldObjects=world
W.env.LoGetObjectById=function(id) return world()[id] end; LoGetObjectById=W.env.LoGetObjectById
W.freecam(); W.frame(10)
local function pos(id) return world()[id].Position end
do local p=pos(303); W.cam={p={x=p.x-200,y=p.y+5,z=p.z},x={x=1,y=0,z=0},y={x=0,y=1,z=0},z={x=0,y=0,z=1}} end
W.frame(60)
local function send(f, op) BUS.send(47713, string.format('C6R1 %d %s %s', os.time()*1000, f, op or 'tap')) end
function ST() local r=BUS.sent(47700); return r[#r] or '' end
local function campos() return {x=W.cam.p.x, y=W.cam.p.y, z=W.cam.p.z} end
local function dd(a,b) return math.sqrt((a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2) end
local function rel(id) local p=world()[id].Position;
  return {x=W.cam.p.x-p.x, y=W.cam.p.y-p.y, z=W.cam.p.z-p.z} end
S = {}
S[1] = ST()
-- dos marcadores de F11 (la camara quieta en dos sitios: delante del avion para que no lo mire)
W.cam={p={x=o0.x+5000,y=o0.y+500,z=o0.z-2000},x={x=0,y=0,z=1},y={x=0,y=1,z=0},z={x=-1,y=0,z=0}}; W.frame(5)
BM1 = campos(); send('bm_save'); W.frame(10)
W.cam={p={x=o0.x+9000,y=o0.y+800,z=o0.z-2500},x={x=0,y=0,z=1},y={x=0,y=1,z=0},z={x=-1,y=0,z=0}}; W.frame(5)
BM2 = campos(); send('bm_save'); W.frame(40)
S[2] = ST()
-- elegir avion: no mueve la camara
local c0=campos(); send('sel_ac_next'); W.frame(40)
S[3] = ST(); MV3 = dd(campos(), c0)
-- Orbita: persecucion del elegido (YILDIZ-2)
send('take_orbit'); W.frame(200)
S[4] = ST(); local r=rel(301); D4 = math.sqrt(r.x^2+r.y^2+r.z^2)
-- Onboard sin camaras del tipo: la de por defecto (detras y encima); se guardan dos camaras
send('take_onboard'); W.frame(120)
local r5=rel(301); R5 = r5
send('bm_save'); W.frame(10)
W.axis('JOY_Y', 1); W.frame(60); W.axis('JOY_Y', 0); W.frame(5)
send('bm_save'); W.frame(40)
S[5] = ST()
-- elegir camara onboard (la 1): no mueve la camara; Onboard la toma
W.frame(60); local r6=rel(301); send('sel_view_prev'); W.frame(40)
S[6] = ST(); local r6b=rel(301); MV6 = dd(r6, r6b)
send('take_onboard'); W.frame(120)
R7 = rel(301)
-- otro avion (YILDIZ-1) en onboard: la camara elegida del tipo (la 1)
send('sel_ac_prev'); W.frame(5); send('take_onboard'); W.frame(150)
S[8] = ST(); R8 = rel(303)
-- Orbita en el mismo avion: pasa a persecucion; con la orbita de grupo, en camara el grupo (1-2)
send('take_orbit'); W.frame(150)
S[9] = ST()
send('chase_orbit', 'on'); W.frame(200)
S[10] = ST()
-- marcador elegido (el 1: el elegido era el ultimo guardado) y Libre: apaga la vista de avion y viaja a el
send('sel_bm_next'); W.frame(10); local c11=campos(); W.frame(30); MV11 = dd(campos(), c11)
S[11] = ST()
send('take_free'); W.frame(150)
S[12] = ST(); D12 = dd(campos(), BM1)
-- seguimiento fijo: el objetivo es el avion que esta en camara (la camara, en el marcador 1, mira a YILDIZ-3); elegir no lo cambia, Libre si
send('track', 'on'); send('sticky', 'on'); W.frame(90)
S[13] = ST()
send('sel_ac_next'); send('sel_ac_next'); W.frame(120)
S[14] = ST()
send('take_free'); W.frame(120)
S[14.5] = ST()
-- botones de siempre con views.buttons = 'select': avion siguiente elige; el de F11 = Libre (al marcador elegido)
send('aircraft_next'); W.frame(40)
S[15] = ST()
W.cam={p={x=o0.x,y=o0.y+3000,z=o0.z},x={x=1,y=0,z=0},y={x=0,y=1,z=0},z={x=0,y=0,z=1}}; W.frame(5)
send('view_free'); W.frame(150)
D16 = dd(campos(), BM1)
EL = slurp(DIR..'Logs/Camera6DOF_Engine.log'); HL = slurp(DIR..'Logs/Camera6DOF_Hook.log')
""")
G = lua.globals()
def st(i):
    s = G.S[i] or ''
    return {k: unquote(v) for k, v in (x.split('=', 1) for x in s.split() if '=' in x)}
def chk(n, c, i=None): print(('PASS ' if c else 'FAIL ') + n + ('   [%s]' % (i,) if i is not None else ''))
def sel(s, k): return '%s [%s/%s]' % (s.get('sel_' + k), s.get('sel_' + k + '_i'), s.get('sel_' + k + '_n'))
s1 = st(1)
chk('E1. al empezar, el avion elegido es el que mira la camara (orden natural de nombres: YILDIZ-1 de 3) y en camara esta el', sel(s1, 'ac') == 'YILDIZ-1 [1/3]' and s1.get('cam') == 'YILDIZ-1', (sel(s1, 'ac'), s1.get('cam')))
s2 = st(2)
chk('E2. marcadores de F11: 2, el elegido el ultimo guardado; el tipo no tiene camaras onboard (sin vistas)', sel(s2, 'bm') == 'Marcador 2 [2/2]' and sel(s2, 'vw') == 'sin vistas [0/0]', (sel(s2, 'bm'), sel(s2, 'vw')))
s3 = st(3)
chk('E3. avion siguiente solo elige (YILDIZ-2 [2/3]); la camara no se mueve', sel(s3, 'ac') == 'YILDIZ-2 [2/3]' and G.MV3 < 0.01 and s3.get('chase') == '0', (sel(s3, 'ac'), G.MV3, s3.get('chase')))
s4 = st(4)
chk('E4. Orbita: persecucion de YILDIZ-2 a 60 m; en camara YILDIZ-2', s4.get('chase') == '1' and s4.get('view') == 'external' and abs(G.D4 - 60) < 2 and s4.get('cam') == 'YILDIZ-2', (s4.get('chase'), s4.get('view'), round(G.D4, 1), s4.get('cam')))
chk('E5. Onboard sin camaras: la de por defecto (15 m detras, 3 m encima)', abs(G.R5.x + 15) < 0.3 and abs(G.R5.y - 3) < 0.3, (round(G.R5.x, 2), round(G.R5.y, 2)))
s5, s6 = st(5), st(6)
chk('E6. con dos camaras guardadas (la elegida, la ultima guardada), elegir la anterior (la 1) no mueve la camara', sel(s5, 'vw') == 'Marcador 2 [2/2]' and s6.get('sel_vw_i') == '1' and G.MV6 < 0.15, (sel(s5, 'vw'), sel(s6, 'vw'), G.MV6))
chk('E7. Onboard la toma: la camara 1 (15 m detras)', abs(G.R7.x + 15) < 0.3 and abs(G.R7.y - 3) < 0.3, (round(G.R7.x, 2), round(G.R7.y, 2)))
s8 = st(8)
chk('E8. otro avion elegido (YILDIZ-1) y Onboard: en el, en la camara elegida del tipo', sel(s8, 'ac') == 'YILDIZ-1 [1/3]' and s8.get('view') == 'object' and abs(G.R8.x + 15) < 0.3 and s8.get('cam') == 'YILDIZ-1', (sel(s8, 'ac'), s8.get('view'), round(G.R8.x, 2), s8.get('cam')))
s9, s10 = st(9), st(10)
chk('E9. Orbita en el mismo avion: persecucion; con la orbita de grupo, en camara «1-2»', s9.get('view') == 'external' and s10.get('orbit') == '1' and s10.get('cam') == '1-2', (s9.get('view'), s10.get('orbit'), s10.get('cam')))
s11, s12 = st(11), st(12)
chk('E10. marcador siguiente solo elige (del 2, el ultimo guardado, al 1); Libre apaga la vista de avion y viaja a el', s2.get('sel_bm_i') == '2' and s11.get('sel_bm_i') == '1' and s12.get('chase') == '0' and s12.get('view') == 'free' and G.D12 < 0.5, (sel(s11, 'bm'), s12.get('chase'), round(G.D12, 2)))
s13, s14 = st(13), st(14)
s14b = st(14.5)
chk('E11. seguimiento fijo: el objetivo es el que esta en camara (YILDIZ-3, no el elegido YILDIZ-1: v0.33.10); elegir otro no lo cambia; Libre lleva al elegido', sel(s12, 'ac') == 'YILDIZ-1 [1/3]' and s13.get('tgt') == 'YILDIZ-3' and s14.get('tgt') == 'YILDIZ-3'
    and s14b.get('tgt') == 'YILDIZ-3' and s14b.get('cam') == 'YILDIZ-3' and 'seguimiento: objetivo YILDIZ-3 (libre)' in G.EL,
    (s13.get('tgt'), s14.get('tgt'), s14b.get('tgt'), s14b.get('cam')))
s15 = st(15)
chk('E12. con views.buttons = select, «avion siguiente» elige (de YILDIZ-3 a YILDIZ-1) y el boton de F11 va al marcador elegido', sel(s15, 'ac') == 'YILDIZ-1 [1/3]' and G.D16 < 0.5, (sel(s15, 'ac'), round(G.D16, 2)))
nb = lambda s, k: '%s [%s] / %s [%s]' % (s.get('sel_%s_prev' % k), s.get('sel_%s_pi' % k), s.get('sel_%s_next' % k), s.get('sel_%s_ni' % k))
chk('E3b. v0.12.1: el estado trae el anterior y el siguiente de cada lista (lo que elegirian las flechas)',
    nb(s3, 'ac') == 'YILDIZ-1 [1] / YILDIZ-3 [3]' and nb(s2, 'bm') == 'Marcador 1 [1] / Marcador 1 [1]' and nb(s6, 'vw') == 'Marcador 2 [2] / Marcador 2 [2]',
    (nb(s3, 'ac'), nb(s2, 'bm'), nb(s6, 'vw')))
chk('E13. sin errores', 'ERROR' not in G.EL and 'ERROR' not in G.HL)
shutil.rmtree(DIR, ignore_errors=True)
