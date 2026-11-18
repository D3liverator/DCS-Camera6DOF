import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))) if os.path.basename(os.path.dirname(os.path.abspath(__file__))) == 'configurador' else os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, sys, tempfile, os
from lupa.lua51 import LuaRuntime
SRC=sys.argv[1] if len(sys.argv)>1 else MOD
DIR=tempfile.mkdtemp(prefix='dcs_bm_')+'/'
for sub in ('Scripts/Hooks','Scripts/Camera6DOF','Logs','Config'): os.makedirs(DIR+sub,exist_ok=True)
copy_mod(SRC, DIR)
lua=LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR=DIR
def pymk(p): os.makedirs(p,exist_ok=True); return True
lua.globals().PYMK=pymk
lua.execute(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'harness_net.lua')).read()); lua.execute(open(os.path.join(os.path.dirname(__file__),'harness_bm.lua')).read())
lua.execute(r'''
local function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
local function setup(axis, extra)
  MP=false
  for _,f in ipairs({'Camera6DOF_Hook.log','Camera6DOF_Engine.log'}) do os.remove(DIR..'Logs/'..f) end
  writeFile(DIR..'Config/Camera6DOF.lua',"return { smoothing=0, deadzone=0, expo=0, "..(extra or '').." device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, axes={ zoom="..axis.." }, zoom={mode='fov', fov_min=10, fov_max=120, fov_rate=1.0} }")
  local W=newWorld(); W.freecam(); W.fov=78; W.frame(30); return W
end
local function fovAt(p) return 120*(10/120)^p end
local W=setup("{src='JOY_Z', device='spacemouse', absolute=true}")
local n0=#W.fovSets
W.axis('JOY_Z',0.2); W.frame(5)
check('A1. la primera posicion del eje no mueve el zoom', #W.fovSets==n0 and W.fov==78, W.fov)
W.axis('JOY_Z',0.5); W.frame(20)
check('A2. al mover el eje el FOV va a su posicion (0,5 -> p 0,75)', math.abs(W.fov-fovAt(0.75))<1e-6, W.fov)
local n=#W.fovSets; W.frame(200)
check('A3. quieto no hay mas ajustes y el zoom se queda', #W.fovSets==n and math.abs(W.fov-fovAt(0.75))<1e-6, W.fov)
W.axis('JOY_Z',1); W.frame(20)
check('A4. un extremo = fov_min', math.abs(W.fov-10)<1e-6, W.fov)
W.axis('JOY_Z',-1); W.frame(20)
check('A5. el otro extremo = fov_max', math.abs(W.fov-120)<1e-6, W.fov)
-- quieto, otro pone el FOV (marcador, DCS): el eje no lo pisa; al moverlo vuelve a su posicion
W.frame(60); W.fov=40; n=#W.fovSets; W.frame(120)
check('A6. quieto no pisa un FOV puesto por otro', #W.fovSets==n and W.fov==40, W.fov)
W.axis('JOY_Z',-0.9); W.frame(20)
check('A7. al moverlo el zoom va a donde esta la palanca', math.abs(W.fov-fovAt(0.05))<1e-6, W.fov)
-- un temblor pequeno del eje no cuenta
W.frame(60); W.fov=40; n=#W.fovSets; W.axis('JOY_Z',-0.895); W.frame(60)
check('A8. un temblor del eje (0,005) no mueve el zoom', #W.fovSets==n and W.fov==40, W.fov)
-- sin axis_release ni avisos: 5 s quieto fuera del centro
W.axis('JOY_Z',0.3); W.frame(600)
local log=slurp(DIR..'Logs/Camera6DOF_Hook.log')
check('A9. un eje absoluto no se suelta ni se avisa', not log:find('eje soltado',1,true) and not log:find('eje parado',1,true), log:match('eje [sp][^\n]*'))
check('A10. y sigue en su posicion', math.abs(W.fov-fovAt(0.65))<1e-6, W.fov)

-- invertido, con suavizado y axis_release = 1
W=setup("{src='JOY_Z', device='spacemouse', absolute=true, invert=true}", "axis_release=1,")
W.axis('JOY_Z',0.2); W.frame(5); W.axis('JOY_Z',1); W.frame(30)
check('B1. invertido: el extremo positivo = fov_max', math.abs(W.fov-120)<1e-6, W.fov)
W.frame(300)
log=slurp(DIR..'Logs/Camera6DOF_Hook.log')
check('B2. con axis_release = 1 tampoco se suelta', not log:find('eje soltado',1,true), log:match('eje soltado[^\n]*'))

-- sin absolute, el mismo eje sigue siendo de velocidad. v0.37.2: quieto no se suelta (un eje quieto no es un eje colgado);
-- si venia bajando hacia el centro y se queda a medias, si
W=setup("{src='JOY_Z', device='spacemouse'}", "axis_release=1,")
W.axis('JOY_Z',0.5); W.frame(300)
log=slurp(DIR..'Logs/Camera6DOF_Hook.log')
check('C1. sin absolute, el eje de velocidad quieto no se suelta (v0.37.2) y se avisa en el log (eje parado)', not log:find('eje soltado',1,true) and log:find('eje parado',1,true)~=nil)
for _, v in ipairs({0.44, 0.40, 0.36}) do W.axis('JOY_Z', v); W.frame(6) end
W.frame(120)
log=slurp(DIR..'Logs/Camera6DOF_Hook.log')
check('C1b. si venia bajando hacia el centro y deja de llegar, se suelta al segundo', log:find('eje soltado',1,true)~=nil)
''')
shutil.rmtree(DIR,ignore_errors=True)
