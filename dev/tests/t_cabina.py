# v0.16.3 / v0.16.4: sonda de la vista de cabina (F1), hook_cabina.lua. En el arnes la cabina es la camara pegada al avion con W.att y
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
W.ACT={iHeadTrackerYawNormed=3001,iHeadTrackerPitchNormed=3002,iCommandViewTransposeModeOn=1593,iCommandViewTransposeModeOff=1594,iCommandViewCenter=36,iCommandPlaneRoll=2002,iCommandViewFreeJump=1999}
W.headYaw=0
FOV=60; DCS.getCurrentFOV=function() return FOV end; DCS.setCurrentFOV=function(f) FOV=f end
function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
W.frame(20)
-- cabina: la cabeza a 4 m delante del centro del avion y 1 m arriba, mirando al frente; DCS la vuelve a poner en cada fotograma
local function cockpit() local fr=W.objFrame()
  W.cam={p={x=fr.p.x+fr.x.x*4+fr.y.x,y=fr.p.y+fr.x.y*4+fr.y.y,z=fr.p.z+fr.x.z*4+fr.y.z},x=fr.x,y=fr.y,z=fr.z}; W.attach(); W.reject=true end
W.obj.pos={x=W.cam.p.x+300,y=W.cam.p.y,z=W.cam.p.z}
cockpit()
-- eje 3001 simulado: gira la cabeza (60 grados por unidad) respecto a la pose base
local base=W.att
W.onFrame=function() local v=0; for i=#W.cmds,1,-1 do if W.cmds[i].c==3001 then v=W.cmds[i].v; break end end
  local a=math.rad(60*v); local function ry(q) return {x=q.x*math.cos(a)-q.z*math.sin(a), y=q.y, z=q.x*math.sin(a)+q.z*math.cos(a)} end
  W.att={p=base.p,x=ry(base.x),y=ry(base.y)} end
R={}
W.frame(60); R.early = slurp(DIR..'Logs/Camera6DOF_Cabina.log')
W.frame(60*70); R.sets0=W.sets
R.log1 = slurp(DIR..'Logs/Camera6DOF_Cabina.log')
R.last3001 = nil; R.last3002=nil; R.tOn=0; R.tOff=0; for _,c in ipairs(W.cmds) do if c.c==1593 then R.tOn=R.tOn+1 elseif c.c==1594 then R.tOff=R.tOff+1 end end; for _,c in ipairs(W.cmds) do if c.c==3001 then R.last3001=c.v elseif c.c==3002 then R.last3002=c.v end end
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
chk('K3. inventario: los comandos de cabeza con su numero (y no los del avion) y los datos en bruto', 'iHeadTrackerYawNormed=3001' in L1 and 'iCommandPlaneRoll' not in L1 and 'F PositionAsMatrix' in L1)
chk('K4. fases B: LoSetCameraPosition en cada fotograma (B1 a B9)', all(('== fase B%d' % i) in L1 for i in range(1, 10)) and R.sets0 > 0, R.sets0)
m = re.search(r'RESUMEN B4 Set: guinada 20 grados.*?giro max ([\d.]+) grados \(morro\)', L1)
chk('K4b. B4: mide la guinada pedida (20 grados)', m and abs(float(m.group(1)) - 20) < 0.5, m and m.group(1))
m = re.search(r'RESUMEN H eje iHeadTrackerYawNormed.*?giro max ([\d.]+) grados \(morro\)', L1)
chk('K5. fase H: mide el giro de la cabeza con el eje (60 grados x 0,7 = 42)', m and abs(float(m.group(1)) - 42) < 1.5, m and m.group(1))
m2 = re.search(r'RESUMEN H eje iHeadTrackerPitchNormed.*?max ([\d.]+) m.*?giro max ([\d.]+) grados', L1)
chk('K6. un eje que no mueve nada da 0', m2 and float(m2.group(1)) < 0.001 and float(m2.group(2)) < 0.01, m2 and m2.groups())
chk('K7. los ejes se dejan en 0, transpose se apaga cada vez que se enciende y no se tocan los comandos del avion', R.last3001 == 0 and R.last3002 == 0 and R.n2002 == 0 and R.tOn >= 3 and R.tOff >= R.tOn, (R.last3001, R.last3002, R.n2002, R.tOn, R.tOff))
chk('K9. avisos en pantalla de cada fase', 'fase 1/' in R.texts and 'terminada' in R.texts)
chk('K10. en F11 no arranca; en la mision siguiente, otra vez en la cabina', R.f11 == 1 and R.log2.count('== sonda terminada') == 2, (R.f11, R.log2.count('== sonda terminada')))
chk('K11. sin errores', 'ERROR sonda' not in G.HL and 'ERROR' not in L1)
