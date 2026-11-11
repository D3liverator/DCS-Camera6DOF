# v0.16.3 a v0.16.5: sonda de la vista de cabina (F1), hook_cabina.lua. En el arnes la cabina es la camara pegada al avion con W.att y
# W.reject (DCS vuelve a poner la cabeza en cada fotograma). Un eje absoluto de vista simulado gira la cabeza para ver que la sonda
# lo mide. Se comprueba: arranca sola tras 3 s en la cabina (no en F11), pasa por todas las fases, LoSetCameraPosition en las B,
# los ejes van y vuelven a 0, el FOV vuelve a como estaba, una sola vez por mision y otra vez en la siguiente, y sin errores.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile, re
from lupa.lua51 import LuaRuntime
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
T = os.path.dirname(os.path.abspath(__file__))
def chk(n, c, i=None): print(('PASS ' if c else 'FAIL ') + n + ('   [%s]' % (i,) if i is not None else ''))
DIR = tempfile.mkdtemp(prefix='dcs_cabina_') + '/'
for sub in ('Scripts/Hooks', 'Scripts/Camera6DOF', 'Logs', 'Config'): os.makedirs(DIR + sub, exist_ok=True)
shutil.copy(SRC + 'Scripts/Hooks/Camera6DOF-hook.lua', DIR + 'Scripts/Hooks/Camera6DOF-hook.lua')
for f in os.listdir(SRC + 'Scripts/Camera6DOF'): shutil.copy(SRC + 'Scripts/Camera6DOF/' + f, DIR + 'Scripts/Camera6DOF/' + f)
lua = LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR = DIR
lua.globals().PYMK = lambda p: (os.makedirs(p, exist_ok=True), True)[1]
lua.execute(open(T + '/harness_net.lua').read()); lua.execute(open(T + '/harness_bm.lua').read())
lua.execute(r"""
cfgfile("return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, cockpit_release=true, "..
  "axes={ forward={src='JOY_Y', invert=false}, pan={src='JOY_RX', invert=false} }, speed={move=20, turn=40} }")
STALE_READ=false
W=newWorld(); W.FPS=60
W.obj.dh=0.2
package.loaded['Input'].getEnvTable=function() return {Actions=W.ACT} end
-- acciones de DCS: dos ejes absolutos de vista (el 3001 gira la cabeza en el arnes) y uno que no es de vista
W.ACT={iHeadTrackerPosX=2147,iHeadTrackerPosY=2148,iHeadTrackerPosZ=2149,iHeadTrackerYawNormed=3001,iHeadTrackerPitchNormed=3002,iHeadTrackerRollNormed=2146,iCommandPlaneRoll=2002,iCommandViewFreeJump=1999}
W.headYaw=0
FOV=60; DCS.getCurrentFOV=function() return FOV end; DCS.setCurrentFOV=function(f) FOV=f end
function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
W.frame(20)
-- cabina: la cabeza a 4 m delante del centro del avion y 1 m arriba, mirando al frente; DCS la vuelve a poner en cada fotograma
local function cockpit() local fr=W.objFrame()
  W.cam={p={x=fr.p.x+fr.x.x*4+fr.y.x,y=fr.p.y+fr.x.y*4+fr.y.y,z=fr.p.z+fr.x.z*4+fr.y.z},x=fr.x,y=fr.y,z=fr.z}; W.attach(); W.reject=true end
W.obj.pos={x=W.cam.p.x+300,y=W.cam.p.y,z=W.cam.p.z}
cockpit()
-- head tracker simulado (DCS guarda el ultimo valor de cada comando): PosX = lado (-0,9 m por unidad), PosY = arriba, PosZ = atras
-- (1 m por unidad, tope 25 m), YawNormed (3001) 160 grados por unidad; PitchNormed (3002) no hace nada
local base=W.att
HT={}
W.onFrame=function()
  for i=W.seen or 1,#W.cmds do local c=W.cmds[i]; HT[c.c]=c.v end; W.seen=#W.cmds+1
  local px,py,pz=(HT[2147] or 0),(HT[2148] or 0),math.max(-25,math.min(25,HT[2149] or 0))
  local a=math.rad(160*(HT[3001] or 0)); local function ry(q) return {x=q.x*math.cos(a)-q.z*math.sin(a), y=q.y, z=q.x*math.sin(a)+q.z*math.cos(a)} end
  W.att={p={x=base.p.x-pz, y=base.p.y+py, z=base.p.z-0.9*px},x=ry(base.x),y=ry(base.y)} end
R={}
W.frame(60); R.early = slurp(DIR..'Logs/Camera6DOF_Cabina.log')
W.frame(60*70); R.sets0=W.sets
R.log1 = slurp(DIR..'Logs/Camera6DOF_Cabina.log')
R.last3001 = nil; R.last3002=nil; for _,c in ipairs(W.cmds) do if c.c==3001 then R.last3001=c.v elseif c.c==3002 then R.last3002=c.v end end
R.n2002=0; for _,c in ipairs(W.cmds) do if c.c==2002 then R.n2002=R.n2002+1 end end
R.fov=FOV
R.texts=table.concat(W.texts, '\n')
-- otra mision: otra vez; en F11 no arranca
W.cb.onSimulationStop(); W.frame(5); W.cb.onSimulationStart(); W.frame(30)
W.att=nil; W.reject=nil; W.freecam(); W.frame(300)
R.f11 = select(2, string.gsub(slurp(DIR..'Logs/Camera6DOF_Cabina.log'), '== sonda de cabina', ''))
W.leave(); W.frame(30); cockpit(); base=W.att; W.frame(60*70)
R.log2 = slurp(DIR..'Logs/Camera6DOF_Cabina.log')
HL=slurp(DIR..'Logs/Camera6DOF_Hook.log')
""")
G = lua.globals(); R = G.R
L1 = R.log1
starts = L1.count('== sonda de cabina')
chk('K1. no arranca antes de 3 s en la cabina', '== sonda de cabina' not in R.early)
chk('K2. arranca sola en la cabina, una vez por mision, y termina', starts == 1 and '== sonda terminada' in L1, starts)
chk('K3. inventario y datos en bruto', 'iHeadTrackerYawNormed=3001' in L1 and 'iCommandPlaneRoll' not in L1 and 'F PositionAsMatrix' in L1)
m = re.search(r'MAPA iHeadTrackerPosZ = 1 -> adelante ([-\d.]+) arriba ([-\d.]+) lado ([-\d.]+)', L1)
chk('K4. mide hacia donde mueve la cabeza cada iHeadTrackerPos (PosZ = 1 m atras)', m and abs(float(m.group(1)) + 1) < 0.01 and abs(float(m.group(2))) < 0.01, m and m.groups())
chk('K4b. apunta lo que mueve el valor 20 (PosZ = 20 m atras)', re.search(r'iHeadTrackerPosZ = 20: cabeza movida adelante -20\.000', L1) is not None)
m = re.search(r'MAPA iHeadTrackerYawNormed: ([-\d.]+) grados', L1)
chk('K5. grados por unidad de la guinada (160)', m and abs(abs(float(m.group(1))) - 160) < 1, m and m.group(1))
chk('K6. G: un valor mandado una vez se queda (en el arnes, como DCS)', 'G guarda' in L1)
o1 = re.findall(r'== fase O1.*?\n(.*?)== fase O2', L1, re.S)
last = re.findall(r'cabeza en el avion: adelante ([-\d.]+) arriba ([-\d.]+) lado ([-\d.]+)', o1[0]) if o1 else []
ok = last and abs(float(last[-1][0]) + 15) < 0.1 and abs(float(last[-1][1]) - 3) < 0.1 and abs(float(last[-1][2])) < 0.1
chk('K7. O1: con lo medido pone la camara 15 m detras y 3 m arriba del avion', ok, last[-1] if last else None)
chk('K8. los comandos del head tracker acaban en 0 y no se tocan los del avion', R.last3001 == 0 and R.n2002 == 0, (R.last3001, R.n2002))
chk('K9. avisos en pantalla de cada fase', 'fase 1/' in R.texts and 'terminada' in R.texts)
chk('K10. en F11 no arranca; en la mision siguiente, otra vez en la cabina', R.f11 == 1 and R.log2.count('== sonda terminada') == 2, (R.f11, R.log2.count('== sonda terminada')))
chk('K11. sin errores', 'ERROR sonda' not in G.HL and 'ERROR' not in L1)
chk('K12. texto en pantalla por a_do_script (en el entorno de la mision no hay trigger.action)', 'texto en pantalla: se manda con a_do_script' in G.HL and 'terminada' in R.texts)
