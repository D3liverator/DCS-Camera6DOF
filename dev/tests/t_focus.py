# v0.6.5: ejes a 0 al perder el foco y marcadores que no se cancelan por un eje fijo
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile
from lupa.lua51 import LuaRuntime
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
DIR = tempfile.mkdtemp(prefix='dcs_shift_') + '/'
for sub in ('Scripts/Hooks', 'Scripts/Camera6DOF', 'Logs', 'Config'): os.makedirs(DIR + sub, exist_ok=True)
copy_mod(SRC, DIR)
lua = LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR = DIR
lua.globals().PYMK = lambda p: (os.makedirs(p, exist_ok=True), True)[1]
T = os.path.dirname(os.path.abspath(__file__))
lua.execute(open(T + '/harness_net.lua').read()); lua.execute(open(T + '/harness_bm.lua').read())
os.environ['TEMP'] = DIR + 'Logs'
lua.execute(r"""
-- v0.6.5: al perder el foco (boton de cambio de instancia o archivo de foco del vigilante) los ejes vuelven a 0; un eje que se
-- queda fijo desviado ya no cancela los marcadores
local function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
local function ang(a,b) return math.deg(math.acos(math.max(-1,math.min(1,dot(a,b))))) end
local function dist(a,b) local d={x=a.x-b.x,y=a.y-b.y,z=a.z-b.z}; return math.sqrt(dot(d,d)) end
cfgfile("return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, speed={move=50,turn=40}, "..
  "axes={ forward={src='JOY_Y'}, pan={src='JOY_RX'} }, instance={switch={src='JOY_BTN8'}}, bookmarks={save={src='JOY_BTN4'}, next={src='JOY_BTN5'}, duration=1} }")
local W=newWorld(); W.obj.vel={x=0,y=0,z=0}; W.obj.dh=0; W.freecam(); W.frame(30)
local function press(e) W.button(true,e); W.frame(2); W.button(false,e); W.frame(2) end
-- A: boton de cambio de instancia con el stick desviado (DCS ya no manda mas cambios del eje)
W.axis('JOY_RX', 0.6); W.frame(20)
press(5008); W.frame(10)
local x0 = W.cam.x; W.frame(60)
check('F1. tras pulsar cambio de instancia la camara deja de girar (eje a 0)', ang(x0, W.cam.x) < 0.01, ang(x0, W.cam.x))
local h=slurp(DIR..'Logs/Camera6DOF_Hook.log')
check('F2. el log lo anota', h:find('foco: cambio de instancia: ejes a 0') ~= nil, h:sub(-300))
-- B: archivo de foco del vigilante: esta ventana -> otra
local function focus(line) local f=io.open(DIR..'Logs/Camera6DOF_focus.txt','wb'); f:write(line); f:close() end
focus('1 dcs=1 pid=10 inst=DCS ports=47713'); W.frame(40)
W.axis('JOY_Y', 0.8); W.frame(20)
focus('2 dcs=1 pid=11 inst=DCS.instancia1 ports=47714'); W.frame(40)
local p0 = {x=W.cam.p.x,y=W.cam.p.y,z=W.cam.p.z}; W.frame(60)
check('F3. el foco pasa a otra instancia: la camara deja de avanzar', dist(p0, W.cam.p) < 0.01, dist(p0, W.cam.p))
h=slurp(DIR..'Logs/Camera6DOF_Hook.log')
check('F4. el log lo anota', h:find('foco: el foco esta en otra ventana') and h:find('ya no tiene el foco: ejes a 0'), h:sub(-400))
focus('3 dcs=1 pid=10 inst=DCS ports=47713'); W.frame(40)
W.axis('JOY_Y', 0.5); W.frame(30)
check('F5. de vuelta con el foco, el eje responde al moverlo', dist(p0, W.cam.p) > 5, dist(p0, W.cam.p))
W.axis('JOY_Y', 0); W.frame(10)
-- C: marcador con un eje fijo desviado: no se cancela
press(5004); W.frame(10)
local o=W.obj.pos; W.cam={p={x=o.x+800,y=o.y+300,z=o.z},x={x=1,y=0,z=0},y={x=0,y=1,z=0},z={x=0,y=0,z=1}}; W.frame(10)
W.axis('JOY_RX', 0.3); W.frame(20)
press(5005); W.frame(90)
local e=slurp(DIR..'Logs/Camera6DOF_Engine.log')
check('F6. con un eje fijo desviado el marcador llega (no se cancela)', e:find('director: vista free, camara: marcador') and dist(W.cam.p, {x=o.x+800,y=o.y+300,z=o.z}) > 300, dist(W.cam.p, {x=o.x+800,y=o.y+300,z=o.z}))
W.axis('JOY_RX', 0); W.frame(20)
-- D (v0.33.2): perdida del foco tan corta que el mod no la ve (otra ventana y vuelta entre dos lecturas): seq salta 2
focus('4 dcs=1 pid=10 inst=DCS ports=47713 seq=5 act=0'); W.frame(30)
W.axis('JOY_Y', 0.7); W.frame(20)
focus('5 dcs=1 pid=10 inst=DCS ports=47713 seq=7 act=0'); W.frame(20)
local q0 = {x=W.cam.p.x,y=W.cam.p.y,z=W.cam.p.z}; W.frame(60)
check('F7. el foco se fue y volvio entre dos lecturas (seq salta 2): ejes a 0', dist(q0, W.cam.p) < 0.01, dist(q0, W.cam.p))
-- E: el vigilante ha activado esta ventana (act cambia, misma ventana): ejes a 0
W.axis('JOY_Y', 0.4); W.frame(20)
focus('6 dcs=1 pid=10 inst=DCS ports=47713 seq=7 act=1'); W.frame(20)
q0 = {x=W.cam.p.x,y=W.cam.p.y,z=W.cam.p.z}; W.frame(60)
check('F8. el vigilante activa esta ventana (act cambia): ejes a 0', dist(q0, W.cam.p) < 0.01, dist(q0, W.cam.p))
-- F: sin puertos en la linea (aun no se saben), la ventana se reconoce por su proceso
W.axis('JOY_Y', 0.6); W.frame(20)
focus('7 dcs=1 pid=11 inst=DCS.instancia1 ports= seq=8 act=1'); W.frame(20)
q0 = {x=W.cam.p.x,y=W.cam.p.y,z=W.cam.p.z}; W.frame(60)
check('F9. otra ventana de DCS sin puertos conocidos (otro proceso): ejes a 0', dist(q0, W.cam.p) < 0.01, dist(q0, W.cam.p))
focus('8 dcs=1 pid=10 inst=DCS ports= seq=9 act=1'); W.frame(20)
W.axis('JOY_Y', 0.5); W.frame(30)
check('F10. de vuelta en esta (reconocida por su proceso), el eje responde', dist(q0, W.cam.p) > 5, dist(q0, W.cam.p))
W.axis('JOY_Y', 0); W.frame(10)
-- G: diagnostico de un eje que se queda desviado sin cambiar
W.axis('JOY_RX', 0.02); W.frame(60 * 11)
h=slurp(DIR..'Logs/Camera6DOF_Hook.log')
check('F11. un eje desviado 10 s sin cambiar se anota en el log (valor pequeno: zona muerta)', h:find('eje quieto: JOY_RX de [^\n]* lleva 10 s en %+0%.020') and h:find('sube su zona muerta'), h:sub(-400))
""")
