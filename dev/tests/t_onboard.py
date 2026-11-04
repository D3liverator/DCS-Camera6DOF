# v0.9.4: la vista de avion tiene dos modos. Boton F2 = persecucion (los marcadores son los de F11 y la apagan); boton de la vista de
# objeto = onboard: "camaras GoPro" fijas en el avion (sus marcadores, CameraObject\<tipo>.lua), con su posicion y su giro previstos
# para el fotograma siguiente, que los ejes mueven respecto al avion; al volver a un avion, la ultima camara usada en el.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile
from lupa.lua51 import LuaRuntime
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
T = os.path.dirname(os.path.abspath(__file__))
DIR = tempfile.mkdtemp(prefix='dcs_onb_') + '/'
for sub in ('Scripts/Hooks', 'Scripts/Camera6DOF', 'Logs', 'Config'): os.makedirs(DIR + sub, exist_ok=True)
shutil.copy(SRC + 'Scripts/Hooks/Camera6DOF-hook.lua', DIR + 'Scripts/Hooks/Camera6DOF-hook.lua')
for f in os.listdir(SRC + 'Scripts/Camera6DOF'): shutil.copy(SRC + 'Scripts/Camera6DOF/' + f, DIR + 'Scripts/Camera6DOF/' + f)
lua = LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR = DIR
lua.globals().PYMK = lambda p: (os.makedirs(p, exist_ok=True), True)[1]
lua.execute(open(T + '/harness_net.lua').read()); lua.execute(open(T + '/harness_bm.lua').read())
lua.execute(r"""
local function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
cfgfile("return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, "..
  "axes={ forward={src='JOY_Y', invert=false}, pan={src='JOY_RX', invert=false}, tilt={src='JOY_RZ'}, roll={src='JOY_RY'}, up={src='JOY_Z'}, right={src='JOY_X'} }, "..
  "bookmarks={duration=1}, view_transition={duration=1, duration_long=1, max_distance=20000}, "..
  "chase={ toggle=true, distance=60, elevation=10, azimuth=180, frame='heading', lag=0, stabilize=0, predict=true, orbit_rate=60, zoom_rate=1, min_distance=10, max_distance=3000, onboard_speed=5, onboard_turn=45 } }")
local W=newWorld(); W.obj.vel={x=0,y=0,z=0}; W.obj.dh=0
local o0=W.obj.pos
local function model() return math.floor(W.T*1000+1e-6)/1000 end
W.env.LoGetModelTime=model; LoGetModelTime=model
local function rotv(v,a,th) local c,s=math.cos(th),math.sin(th); local k=dot(a,v)*(1-c); local w=cross(a,v)
  return {x=v.x*c+w.x*s+a.x*k, y=v.y*c+w.y*s+a.y*k, z=v.z*c+w.z*s+a.z*k} end
-- dos aviones: #1 vuela en circulo (gira 10 grados/s) y alabea +-60 grados; #2 recto a 3 km
local function state(id, t)
  if id==201 then
    local h=math.rad(10)*t; local R=1200
    local p={x=o0.x+R*math.sin(h), y=o0.y+600+20*math.sin(t), z=o0.z-R*math.cos(h)+R}
    local F={x=math.cos(h), y=0, z=math.sin(h)}
    local b=math.rad(60)*math.sin(1.3*t)
    local Uu=rotv({x=0,y=1,z=0}, F, b)
    return p, F, Uu, h, b
  else
    local p={x=o0.x+120*t, y=o0.y+600, z=o0.z+3000}
    return p, {x=1,y=0,z=0}, {x=0,y=1,z=0}, 0, 0
  end
end
local NAMES={[201]={'#1 - Uno','#1 - Uno-1'}, [202]={'#2 - Dos','#2 - Dos-1'}}
-- como DCS (grabacion del 3-11): Heading / Pitch / Bank se ponen al dia uno de cada dos fotogramas; la posicion, en todos
local function attT() local k=math.floor(W.T*60+0.5); k=k-k%2; return math.floor(k/60*1000+1e-6)/1000 end
local function world() local r={}
  for id,nm in pairs(NAMES) do local p=state(id, model()); local _,F,Uu,h,b=state(id, attT())
    -- como la de DCS (grabaciones del 3-11): la PositionAsMatrix no vale (la tercera componente repite la segunda); Heading / Pitch / Bank si
    local Rr=cross(F,Uu)
    r[id]={Name='A-10A',GroupName=nm[1],UnitName=nm[2],Type={level1=1,level2=1},Position=p,Heading=h,Pitch=0,Bank=b,
      PositionAsMatrix={x={x=F.x,y=F.y,z=F.y},y={x=Uu.x,y=Uu.y,z=Uu.y},z={x=Rr.x,y=Rr.y,z=Rr.y},p=p}} end
  return r end
W.env.LoGetWorldObjects=world; LoGetWorldObjects=world
W.env.LoGetObjectById=function(id) return world()[id] end; LoGetObjectById=W.env.LoGetObjectById
W.freecam(); W.frame(400)
do local p=state(201, model()); W.cam={p={x=p.x-200,y=p.y+20,z=p.z},x={x=1,y=0,z=0},y={x=0,y=1,z=0},z={x=0,y=0,z=1}} end
local function send(f, op) BUS.send(47713, string.format('C6R1 %d %s %s', os.time()*1000, f, op or 'tap')) end
-- camara del fotograma N en los ejes del avion del N+1 (con el que se dibuja)
local function loc(id)
  local c0=W.cam; local c={p={x=c0.p.x,y=c0.p.y,z=c0.p.z},x={x=c0.x.x,y=c0.x.y,z=c0.x.z},y={x=c0.y.x,y=c0.y.y,z=c0.y.z}}
  W.frame(1)
  local p,F,Uu=state(id, model()); local Rr=cross(F,Uu); local d={x=c.p.x-p.x,y=c.p.y-p.y,z=c.p.z-p.z}
  return {p={x=dot(d,F),y=dot(d,Uu),z=dot(d,Rr)}, F={x=dot(c.x,F),y=dot(c.x,Uu),z=dot(c.x,Rr)}, U={x=dot(c.y,F),y=dot(c.y,Uu),z=dot(c.y,Rr)}}
end
local function dd(a,b) return math.sqrt((a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2) end
local function ang(a,b) local d=dot(a,b); if d>1 then d=1 end; return math.deg(math.acos(d)) end
W.frame(60)
F11P = {x=W.cam.p.x, y=W.cam.p.y, z=W.cam.p.z}
-- 1) persecucion (boton F2) y un marcador de F11: va al marcador de F11 y apaga la vista de avion
send('bm_save'); W.frame(10)
send('view_f2'); W.frame(150)
local el=slurp(DIR..'Logs/Camera6DOF_Export.log')
local okOn = el:find('ACTIVADA: #1 - Uno',1,true)~=nil
send('bm_next'); W.frame(120)
el=slurp(DIR..'Logs/Camera6DOF_Export.log')
R1 = okOn and el:find('apagada (marcador o salto de grupo)',1,true)~=nil
-- 2) onboard sin camaras guardadas: detras y encima, fija en el avion mientras gira y alabea. La camara no mira a ningun avion (esta
-- en el marcador de F11): el boton onboard va al ultimo avion elegido
do W.cam={p={x=o0.x,y=o0.y+3000,z=o0.z-9000},x={x=0,y=0,z=-1},y={x=0,y=1,z=0},z={x=1,y=0,z=0}} end
W.frame(60)
send('view_object'); W.frame(400)
el=slurp(DIR..'Logs/Camera6DOF_Export.log')
R7 = select(2, el:gsub('ACTIVADA: #1 %- Uno', '')) >= 2
el=slurp(DIR..'Logs/Camera6DOF_Export.log')
R2a = el:find('modo onboard',1,true)~=nil or el:find('ACTIVADA',1,true)~=nil
local L0=loc(201); local mp, ma = 0, 0
for i=1,240 do local L=loc(201); mp=math.max(mp, dd(L.p, L0.p)); ma=math.max(ma, ang(L.F, L0.F), ang(L.U, L0.U)) end
R2p, R2a2, R2loc = mp, ma, L0.p
-- 3) los ejes la mueven en los ejes del avion: adelante 1 s = 5 m en su eje x (aunque el avion gire y alabee)
local A=loc(201)
W.axis('JOY_Y', 1); W.frame(60); W.axis('JOY_Y', 0); W.frame(5)
local B=loc(201)
R3 = {B.p.x-A.p.x, math.abs(B.p.y-A.p.y)+math.abs(B.p.z-A.p.z)}
-- 4) guardar dos camaras y cambiar entre ellas
send('bm_save'); W.frame(10)
W.axis('JOY_RX', 0.5); W.frame(60); W.axis('JOY_RX', 0); W.axis('JOY_Z', 1); W.frame(30); W.axis('JOY_Z', 0); W.frame(5)
send('bm_save'); W.frame(10)
local C2=loc(201)
send('bm_prev'); W.frame(120)
local C1=loc(201)
R4 = {dd(C1.p, B.p), ang(C1.F, B.F), dd(C2.p, B.p)}
-- 5) avion siguiente (#2, en onboard) y anterior: al volver a #1, la ultima camara usada en el (la 1)
send('aircraft_next'); W.frame(200)
el=slurp(DIR..'Logs/Camera6DOF_Export.log')
local on2 = el:find('grupo siguiente: #2 - Dos',1,true)~=nil
send('bm_next'); W.frame(120)                        -- en #2: camara 2
send('aircraft_prev'); W.frame(200)
local Cb=loc(201)
R5 = {on2, dd(Cb.p, B.p)}
-- 8) v0.9.6: en onboard, los textos de los botones de marcador (Touch Portal: siguiente / anterior) son las camaras del avion
W.frame(90)
local function lastState() local r=BUS.sent(47700); return r[#r] or '' end
R8 = lastState():match('bmv_n=(%d+)') .. ' ' .. (lastState():match('bmv_next=(%S*)') or '?')
local bmMsg = BUS.msg('bm') or ''
R8b = bmMsg; R8c = BUS.msg("view") or "nil"
-- 11) v0.11.8: mover el giro (pan) a mitad del viaje al avion siguiente (3 km) no lo corta: la camara llega a #2 (en la v0.11.7 se
-- quedaba clavada donde iba el viaje)
send('aircraft_next'); W.frame(40)
W.axis('JOY_RX', 0.5); W.frame(20); W.axis('JOY_RX', 0); W.frame(500)
do local p2=state(202, model()); R11 = dd(W.cam.p, p2) end
send('aircraft_prev'); W.frame(500)
-- 9) v0.9.6: «Centro Airshow» (boton de Touch Portal con F11 + ir a marcador 1, seguidos) desde onboard: apaga la vista de avion y
-- viaja al marcador 1 de F11 (el guardado en el paso 1)
send('view_free'); BUS.send(47713, string.format('C6R1 %d bm_goto 1', os.time()*1000)); W.frame(200)
el=slurp(DIR..'Logs/Camera6DOF_Export.log')
local hl9=slurp(DIR..'Logs/Camera6DOF_Hook.log')
R9 = { el:find('Marcador 1/1',1,true)~=nil, el:find('vista de avion: apagada',1,true)~=nil, hl9:find('ignorada',1,true)==nil, dd(W.cam.p, F11P) }
-- 10) lo mismo desde persecucion (boton F2), solo con ir a marcador 1
send('view_f2'); W.frame(200)
W.cam.p = {x=W.cam.p.x, y=W.cam.p.y, z=W.cam.p.z}
local pon = dd(W.cam.p, F11P)
BUS.send(47713, string.format('C6R1 %d bm_goto 1', os.time()*1000)); W.frame(200)
R10 = { pon, dd(W.cam.p, F11P) }
local hl=slurp(DIR..'Logs/Camera6DOF_Hook.log')
R6 = not el:find('ERROR') and not hl:find('ERROR')
""")
G = lua.globals()
def chk(n, c, i=None): print(('PASS ' if c else 'FAIL ') + n + ('   [%s]' % (i,) if i is not None else ''))
chk('O1. persecucion (boton F2): marcador siguiente va a los de F11 y apaga la vista de avion', G.R1)
chk('O2. onboard: fija en el avion mientras gira y alabea (camara del fotograma N en los ejes del avion del N+1: < 3 cm, < 0.2 grados; DCS da el giro uno de cada dos fotogramas)', G.R2p < 0.03 and G.R2a2 < 0.2, (round(G.R2p, 4), round(G.R2a2, 4), dict(G.R2loc.items())))
chk('O3. onboard: el eje adelante la mueve 5 m en 1 s en el eje del avion (sin desviarse aunque el avion gire y alabee)', abs(G.R3[1] - 5) < 0.3 and G.R3[2] < 0.05, (round(G.R3[1], 3), round(G.R3[2], 4)))
chk('O4. onboard: guardar dos camaras y volver a la primera con marcador anterior', G.R4[1] < 0.05 and G.R4[2] < 0.2 and G.R4[3] > 1, tuple(round(x, 3) for x in G.R4.values()))
chk('O5. avion siguiente sigue en onboard; al volver al avion anterior, la ultima camara usada en el', G.R5[1] and G.R5[2] < 0.05, (G.R5[1], round(G.R5[2], 3)))
chk('O6. sin errores', G.R6)
chk('O11. mover el giro a mitad del viaje al avion siguiente no lo corta (la camara llega al avion)', G.R11 < 40, round(G.R11, 2))
chk('O8. onboard: los textos de marcador siguiente / anterior (Touch Portal) son las camaras del avion (2) y el aviso llega al hook', G.R8.startswith('2 ') and 'Marcador' in G.R8b, (G.R8, G.R8b, G.R8c))
chk('O9. desde onboard, F11 + ir a marcador 1 seguidos («Centro Airshow»): apaga la vista de avion y viaja al marcador 1 de F11', G.R9[1] and G.R9[2] and G.R9[3] and G.R9[4] < 0.5, tuple(G.R9.values()))
chk('O10. desde persecucion, ir a marcador 1: apaga la vista de avion y viaja al marcador', G.R10[1] > 50 and G.R10[2] < 0.5, tuple(round(x, 3) for x in G.R10.values()))
chk('O7. boton onboard sin mirar a ningun avion: va al ultimo avion elegido', G.R7)
print(open(DIR+"Logs/Camera6DOF_Export.log").read()[-2500:]) if os.environ.get("DBGO") else None
shutil.rmtree(DIR, ignore_errors=True)
