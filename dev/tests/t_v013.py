# v0.13.0: seguimiento fijo con el grupo congelado, doble pulsacion = corte, entrada en persecucion sin tiron (posicion prevista
# la primera vez), viajes a marcadores nivelados, nivelado con el seguimiento sin quedar torcido y giro onboard con el arriba del mundo.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile
from lupa.lua51 import LuaRuntime
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
T = os.path.dirname(os.path.abspath(__file__))
DIR = tempfile.mkdtemp(prefix='dcs_v013_') + '/'
for sub in ('Scripts/Hooks', 'Scripts/Camera6DOF', 'Logs', 'Config'): os.makedirs(DIR + sub, exist_ok=True)
shutil.copy(SRC + 'Scripts/Hooks/Camera6DOF-hook.lua', DIR + 'Scripts/Hooks/Camera6DOF-hook.lua')
for f in os.listdir(SRC + 'Scripts/Camera6DOF'): shutil.copy(SRC + 'Scripts/Camera6DOF/' + f, DIR + 'Scripts/Camera6DOF/' + f)
lua = LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR = DIR
lua.globals().PYMK = lambda p: (os.makedirs(p, exist_ok=True), True)[1]
lua.execute(open(T + '/harness_net.lua').read()); lua.execute(open(T + '/harness_bm.lua').read())
lua.execute(r"""
local function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
cfgfile("return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, "..
  "axes={ forward={src='JOY_Y'}, pan={src='JOY_RX'}, tilt={src='JOY_RZ'}, roll={src='JOY_RY'}, up={src='JOY_Z'}, right={src='JOY_X'} }, "..
  "level={ toggle=true, roll=true, pitch=false, rate=90, smoothing=0.2 }, "..
  "bookmarks={duration=2}, view_transition={duration=2, duration_long=3, max_distance=20000}, track={radius=150, smoothing=0.3, rate=120, compensate=100}, views={ buttons='select' }, "..
  "chase={ toggle=true, distance=60, elevation=10, azimuth=180, frame='heading', lag=0, stabilize=0, orbit_rate=60, zoom_rate=1, min_distance=10, max_distance=3000, onboard_speed=5, onboard_turn=45 } }")
local W=newWorld(); W.FPS=50
local o0={x=1000,y=2000,z=3000}
W.env.LoGetModelTime=function() return W.T end; LoGetModelTime=W.env.LoGetModelTime
-- 301, 302 en formacion (50 m); 303 lejos (cruza luego por la formacion); 304 lejos, otro rumbo
local AC={ [301]={off={x=0,y=0,z=0}, v={x=100,y=0,z=0}, n='YILDIZ-1', b=0}, [302]={off={x=-40,y=0,z=-30}, v={x=100,y=0,z=0}, n='YILDIZ-2', b=0},
           [303]={off={x=-3000,y=0,z=60}, v={x=100,y=0,z=0}, n='YILDIZ-3', b=0}, [304]={off={x=500,y=300,z=4000}, v={x=0,y=0,z=90}, n='YILDIZ-4', b=0} }
POS = function(id, t) local a=AC[id]; t=t or W.T; return {x=o0.x+a.off.x+a.v.x*t, y=o0.y+a.off.y+a.v.y*t, z=o0.z+a.off.z+a.v.z*t} end
local function world() local r={}
  for id,a in pairs(AC) do
    local p=POS(id)
    r[id]={Name='A-10A',GroupName=a.n,UnitName=a.n,Type={level1=1,level2=1},Position=p,Heading=math.atan2(a.v.z,a.v.x),Pitch=0,Bank=a.b}
  end
  return r end
W.env.LoGetWorldObjects=world; LoGetWorldObjects=world
W.env.LoGetObjectById=function(id) return world()[id] end; LoGetObjectById=W.env.LoGetObjectById
W.freecam(); W.frame(10)
local C=W.env.__Camera6DOF_C
local function send(f, op) BUS.send(47713, string.format('C6R1 %d %s %s', os.time()*1000, f, op or 'tap')) end
local function dd(a,b) return math.sqrt((a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2) end
local function cp() return {x=W.cam.p.x,y=W.cam.p.y,z=W.cam.p.z} end
R = {}
-- marcador de F11 torcido (alabeo 25 grados), lejos y quieto
do local b=math.rad(25); W.cam={p={x=o0.x+6000,y=o0.y+400,z=o0.z-2000},x={x=0,y=0,z=1},y={x=-math.sin(b),y=math.cos(b),z=0},z={x=-math.cos(b),y=-math.sin(b),z=0}} end
W.frame(5); BMP=cp(); send('bm_save'); W.frame(10)
-- 1) entrada en persecucion desde la camara quieta: sale sin ir hacia atras (la posicion prevista del avion la primera vez)
W.cam={p={x=o0.x-500+100*W.T,y=o0.y+50,z=o0.z-300},x={x=1,y=0,z=0},y={x=0,y=1,z=0},z={x=0,y=0,z=1}}; W.frame(3)
local P0=cp(); send('take_orbit')
local vmin=1e9
for k=1,25 do local a=cp(); W.frame(1); local b=cp(); vmin=math.min(vmin, (b.x-a.x)*50) end
R.vmin=vmin
W.frame(150)
-- 2) doble pulsacion: Orbita en otro avion (304), dos veces seguidas: al momento en su esfera de 60 m
send('sel_ac_next'); send('sel_ac_next'); send('sel_ac_next'); W.frame(3)
send('take_orbit'); W.frame(5); send('take_orbit'); W.frame(4)
R.cutD = dd(cp(), POS(304, W.T+1/50))
-- y Libre dos veces seguidas: al momento en el marcador (llega nivelado: nivelado encendido)
send('level','on'); W.frame(30)
send('take_free'); W.frame(5); send('take_free'); W.frame(4)
R.cutF = dd(cp(), BMP)
R.rollF = rollOf(W.cam)
-- 3) viaje (sin corte) a un marcador torcido con el nivelado: llega nivelado
W.cam={p={x=o0.x,y=o0.y+3000,z=o0.z},x={x=1,y=0,z=0},y={x=0,y=1,z=0},z={x=0,y=0,z=1}}; W.frame(60)
send('take_free'); W.frame(104)                                  -- el viaje dura 2 s: recien llegada
R.rollT, R.distT = rollOf(W.cam), dd(cp(), BMP)
W.frame(40)
-- 4) seguimiento de un avion que pasa cerca con el nivelado: el horizonte no se tuerce
send('sel_ac_prev'); send('sel_ac_prev'); send('sel_ac_prev'); W.frame(3)   -- YILDIZ-1
do local p=POS(301, W.T+3); W.cam={p={x=p.x,y=p.y+120,z=p.z+250},x={x=-1,y=0,z=0},y={x=0,y=1,z=0},z={x=0,y=0,z=-1}} end
send('track','on'); W.frame(100); local rm=0
for k=1,250 do W.frame(1); rm=math.max(rm, math.abs(rollOf(W.cam))) end
R.rollTrack=rm
-- 5) seguimiento fijo: el grupo se congela (301 + 302); 303 alcanza la formacion y no entra; 302 se separa y vuelve
send('sticky','on'); W.frame(60)
local function ids() local t={}; for _,id in ipairs(C.BM.tracking and select(3, C.BM.tracking()) or {}) do t[#t+1]=id end; table.sort(t); return table.concat(t,',') end
R.g0 = ids()
AC[303].off={x=-400,y=0,z=60}; W.frame(100); R.g1 = ids()                      -- 303 se acerca (a 400 m)
AC[303].off={x=-20,y=0,z=60}; W.frame(150); R.g2 = ids()                        -- y se pone en la formacion (a 60 m)
AC[302].off={x=-40,y=0,z=-1500}; W.frame(150); R.g3 = ids()                     -- 302 se separa
AC[302].off={x=-40,y=0,z=-30}; W.frame(150); R.g4 = ids()                       -- y vuelve
send('sticky','off'); send('track','off'); send('level','off'); W.frame(30)
-- 6) onboard con el nivelado en un avion alabeado 40 grados: el pan gira con la vertical del mundo (no cambia el cabeceo)
AC[301].b=math.rad(40)
send('take_onboard'); W.frame(200)
send('level','on'); W.frame(60)
local p0=math.deg(math.asin(W.cam.x.y))
W.axis('JOY_RX', 1); W.frame(40); W.axis('JOY_RX', 0); W.frame(30)
R.pitchOn = math.abs(math.deg(math.asin(W.cam.x.y)) - p0)
R.rollOn = math.abs(rollOf(W.cam))
EL = slurp(DIR..'Logs/Camera6DOF_Export.log'); HL = slurp(DIR..'Logs/Camera6DOF_Hook.log')
""")
G = lua.globals(); R = G.R
def chk(n, c, i=None): print(('PASS ' if c else 'FAIL ') + n + ('   [%s]' % (i,) if i is not None else ''))
chk('V1. al entrar en persecucion desde la camara quieta no sale hacia atras (velocidad en x >= -1 m/s; antes, -100 la primera vez)', R.vmin > -1, round(R.vmin, 2))
chk('V2. dos pulsaciones seguidas de Orbita: la camara esta ya en la esfera de 60 m del avion nuevo (corte)', abs(R.cutD - 60) < 1.5 and '[corte]' in G.EL, round(R.cutD, 2))
chk('V3. dos pulsaciones seguidas de Libre: ya en el marcador, nivelado', R.cutF < 0.5 and abs(R.rollF) < 0.5, (round(R.cutF, 2), round(R.rollF, 2)))
chk('V4. viaje a un marcador guardado con 25 grados de alabeo, con el nivelado: llega nivelado (no se endereza despues)', R.distT < 0.5 and abs(R.rollT) < 0.5, (round(R.distT, 2), round(R.rollT, 2)))
chk('V5. con el nivelado, siguiendo a un avion que pasa cerca, el horizonte no se tuerce (< 0,3 grados)', R.rollTrack < 0.3, round(R.rollTrack, 3))
chk('V6. seguimiento fijo: grupo congelado (301+302); 303 llega a la formacion y no entra; 302 se separa y sale, vuelve y entra',
    R.g0 == '301,302' and R.g1 == '301,302' and R.g2 == '301,302' and R.g3 == '301' and R.g4 == '301,302' and 'grupo congelado' in G.EL, (R.g0, R.g1, R.g2, R.g3, R.g4))
chk('V7. onboard con el nivelado en un avion alabeado: el pan no cambia el cabeceo de la camara ni la tuerce', R.pitchOn < 0.5 and R.rollOn < 0.5, (round(R.pitchOn, 3), round(R.rollOn, 3)))
chk('V8. sin errores', 'ERROR' not in G.EL and 'ERROR' not in G.HL)
shutil.rmtree(DIR, ignore_errors=True)
