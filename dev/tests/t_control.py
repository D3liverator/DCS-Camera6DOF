# v0.11.0 (paso 4 del plan): el hook solo dice que boton se ha pulsado (Camera6DOF_Btn) y Export (control.lua) decide segun la
# vista: entrar en F11 y lo que queda pendiente hasta llegar (vista de avion, ir a marcador N), marcadores de F11 o del avion, salto
# de grupo o avion siguiente, y la vista de avion por su boton (con y sin toggle).
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile
from lupa.lua51 import LuaRuntime
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
T = os.path.dirname(os.path.abspath(__file__))
DIR = tempfile.mkdtemp(prefix='dcs_ctl_') + '/'
for sub in ('Scripts/Hooks', 'Scripts/Camera6DOF', 'Logs', 'Config'): os.makedirs(DIR + sub, exist_ok=True)
shutil.copy(SRC + 'Scripts/Hooks/Camera6DOF-hook.lua', DIR + 'Scripts/Hooks/Camera6DOF-hook.lua')
for f in os.listdir(SRC + 'Scripts/Camera6DOF'): shutil.copy(SRC + 'Scripts/Camera6DOF/' + f, DIR + 'Scripts/Camera6DOF/' + f)
lua = LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR = DIR
lua.globals().PYMK = lambda p: (os.makedirs(p, exist_ok=True), True)[1]
lua.execute(open(T + '/harness_net.lua').read()); lua.execute(open(T + '/harness_bm.lua').read())
lua.execute(r"""
local function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
local function dist(a,b) local d={x=a.x-b.x,y=a.y-b.y,z=a.z-b.z}; return math.sqrt(dot(d,d)) end
local function noFree(W) for i = #W.stack, 1, -1 do if W.stack[i] == 'CameraFree' then table.remove(W.stack, i) end end end
local function f11(W) local n=0; for _,k in ipairs(W.cmds) do if k.c==158 then n=n+1 end end; return n end
local function bmMsgs() return table.concat(BUS.msgs('bm'),'\n') end
cfgfile("return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, axes={ forward={src='JOY_Y'} }, bookmarks={duration=0.5}, "..
  "views={ codes={free=158} }, view_transition={duration=0.5, duration_long=0.5, max_distance=20000}, "..
  "chase={ button={src='JOY_BTN8'}, toggle=false, distance=60, elevation=10, azimuth=180, frame='heading', lag=0, stabilize=0, predict=false } }")
local W=newWorld(); W.obj.vel={x=0,y=0,z=0}; W.obj.dh=0
local o=W.obj.pos
local function lookPlane() W.cam={p={x=o.x-300,y=o.y+20,z=o.z},x={x=1,y=0,z=0},y={x=0,y=1,z=0},z={x=0,y=0,z=1}} end
-- un marcador de F11 lejos del avion
W.freecam(); W.cam={p={x=o.x-3000,y=o.y+500,z=o.z+2000},x={x=1,y=0,z=0},y={x=0,y=1,z=0},z={x=0,y=0,z=1}}; W.frame(30)
local P1={x=W.cam.p.x,y=W.cam.p.y,z=W.cam.p.z}
W.env.Camera6DOF_Btn('bm_save','',78,'Caucasus',158); W.frame(10)
-- 1) fuera de F11, boton F2: Export pulsa F11 (158) y, al llegar la capa, enciende la vista de avion (persecucion)
noFree(W); W.frame(30); lookPlane(); W.frame(5); W.cmds={}
W.env.Camera6DOF_Btn('view_f2','',78,'Caucasus',158); W.frame(5)
local n1=f11(W); local on0=W.env.__Camera6DOF_C.chase.active()
W.freecam(); W.frame(60)
local el=slurp(DIR..'Logs/Camera6DOF_Engine.log')
C1 = { n1, on0, W.env.__Camera6DOF_C.chase.active(), W.env.__Camera6DOF_C.chase.mode_() }
-- 2) en F11 con la vista de avion: marcador siguiente es el de F11 (la apaga y viaja al marcador)
W.env.Camera6DOF_Btn('bm_next','',78,'Caucasus',158); W.frame(90)
C2 = { W.env.__Camera6DOF_C.chase.active(), dist(W.cam.p,P1) }
-- 3) boton onboard en F11: vista de avion onboard; marcador siguiente = camaras del avion (sin ninguna guardada: lo avisa)
lookPlane(); W.frame(5)
W.env.Camera6DOF_Btn('view_object','',78,'Caucasus',158); W.frame(60)
local m0=#BUS.msgs('bm')
W.env.Camera6DOF_Btn('bm_next','',78,'Caucasus',158); W.frame(10)
C3 = { W.env.__Camera6DOF_C.chase.mode_(), W.env.__Camera6DOF_C.chase.active(), #BUS.msgs('bm')>m0 and BUS.msg('bm') or '' }
-- 4) ir a marcador N desde fuera de F11: pulsa F11 y salta (sin viaje) al marcador al llegar
noFree(W); W.frame(30); lookPlane(); W.frame(5); W.cmds={}
W.env.Camera6DOF_Btn('bm_goto','1',78,'Caucasus',158); W.frame(5)
local n4=f11(W)
W.freecam(); W.frame(3)
C4 = { n4, dist(W.cam.p,P1) }
-- 5) lo pendiente se cancela si no se entra en F11 en 3 s
noFree(W); W.frame(30); W.cmds={}
W.env.Camera6DOF_Btn('view_f2','',78,'Caucasus',158); W.frame(240)
W.freecam(); W.frame(60)
el=slurp(DIR..'Logs/Camera6DOF_Engine.log')
C5 = { el:find('no se entro en F11 en 3 s',1,true)~=nil, W.env.__Camera6DOF_C.chase.active() }
-- 6) vista de avion por su boton propio fuera de F11: no se enciende y lo avisa
noFree(W); W.frame(30)
local m6=#BUS.msgs('bm')
W.env.Camera6DOF_Btn('chase','on',78,'Caucasus',158); W.frame(5)
C6 = { W.env.__Camera6DOF_C.chase.active(), (#BUS.msgs('bm')>m6) and BUS.msg('bm'):find('solo en la camara libre',1,true)~=nil }
-- 7) boton fisico de la vista de avion sin toggle: encendida mientras se mantiene (el hook manda on / off)
W.freecam(); W.frame(30); lookPlane(); W.frame(5)
W.button(true,5008); W.frame(60)
local on7=W.env.__Camera6DOF_C.chase.active()
W.button(false,5008); W.frame(10)
C7 = { on7, W.env.__Camera6DOF_C.chase.active() }
-- 8) avion siguiente en F11 sin vista de avion: salto de grupo; boton desconocido: error sin romper nada
local r8=W.env.Camera6DOF_Btn('nada','',0,'',0)
W.env.Camera6DOF_Btn('next_aircraft','',78,'Caucasus',158); W.frame(5)
el=slurp(DIR..'Logs/Camera6DOF_Engine.log')
C8 = { tostring(r8), el:find('saltar de grupo',1,true)~=nil or el:find('No hay otro grupo',1,true)~=nil or bmMsgs():find('otro grupo',1,true)~=nil }
-- 10) modo grupo (v0.34.0): es solo un interruptor; sin vista de avion no la enciende. Al tomar la orbita, orbita el grupo
local CHm=W.env.__Camera6DOF_C.chase
if CHm.active() then CHm.stop('prueba') end
W.freecam(); W.frame(30); lookPlane(); W.frame(5)
W.env.Camera6DOF_Btn('chase_orbit','on',78,'Caucasus',158); W.frame(60)
local a10={ CHm.active(), CHm.orbit, BUS.msg('grp') or '' }
W.env.Camera6DOF_Btn('take_orbit',nil,78,'Caucasus',158); W.frame(60)
local b10={ CHm.active(), CHm.mode_(), BUS.msg('ch') or '' }
W.env.Camera6DOF_Btn('chase_orbit','toggle',78,'Caucasus',158); W.frame(10)
C10 = { a10[1], a10[2], a10[3], b10[1], b10[2], b10[3], CHm.active(), CHm.orbit }
-- 11) la orbita de grupo desde Touch Portal (control remoto: chase_orbit on / off) y su estado (orbit=1)
BUS.send(47713, string.format('C6R1 %d chase_orbit on', os.time()*1000)); W.frame(30)
local o11=CHm.orbit
W.frame(40)
C11 = { o11, CHm.active(), slurp(DIR..'Logs/Camera6DOF_Hook.log'):find('orbita de grupo (on)',1,true)~=nil }
local hl=slurp(DIR..'Logs/Camera6DOF_Hook.log')
C9 = not el:find('ERROR') and not hl:find('ERROR')
""")
G = lua.globals()
def chk(n, c, i=None): print(('PASS ' if c else 'FAIL ') + n + ('   [%s]' % (i,) if i is not None else ''))
chk('C1. boton F2 fuera de F11: Export pulsa F11 una vez y al llegar enciende la vista de avion en persecucion', G.C1[1] == 1 and not G.C1[2] and G.C1[3] and G.C1[4] == 'chase', tuple(G.C1.values()))
chk('C2. en persecucion, marcador siguiente = el de F11: apaga la vista de avion y llega al marcador', not G.C2[1] and G.C2[2] < 0.5, tuple(G.C2.values()))
chk('C3. boton onboard: vista de avion onboard; marcador siguiente va a las camaras del avion (sin ninguna: lo avisa)', G.C3[1] == 'onboard' and G.C3[2] and 'No hay marcadores' in G.C3[3], tuple(G.C3.values()))
chk('C4. ir a marcador desde fuera de F11: pulsa F11 y salta al marcador al llegar', G.C4[1] == 1 and G.C4[2] < 0.5, tuple(G.C4.values()))
chk('C5. lo pendiente se cancela a los 3 s sin F11 (y no se enciende despues)', G.C5[1] and not G.C5[2], tuple(G.C5.values()))
chk('C6. vista de avion por su boton fuera de F11: no se enciende y lo avisa', not G.C6[1] and G.C6[2], tuple(G.C6.values()))
chk('C7. boton de la vista de avion sin toggle: encendida mientras se mantiene', G.C7[1] and not G.C7[2], tuple(G.C7.values()))
chk('C8. boton desconocido: error devuelto; avion siguiente en F11 = salto de grupo', G.C8[1].startswith('err:') and G.C8[2], tuple(G.C8.values()))
chk('C10. modo grupo: sin vista de avion solo enciende el interruptor (y lo avisa al hook); al tomar la orbita, orbita el grupo; al apagarlo sigue la orbita',
    not G.C10[1] and G.C10[2] and G.C10[3] == '1' and G.C10[4] and G.C10[5] == 'chase' and G.C10[6].endswith('\tgrupo') and G.C10[7] and not G.C10[8], tuple(G.C10.values()))
chk('C11. modo grupo desde Touch Portal', G.C11[1] and G.C11[2] and G.C11[3], tuple(G.C11.values()))
chk('C9. sin errores', G.C9)
shutil.rmtree(DIR, ignore_errors=True)
