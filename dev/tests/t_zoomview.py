import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
# v0.4.1: un zoom que cruza un cambio de vista (DCS pone el FOV de la vista nueva y no acepta otro durante un momento) no debe
# dejar aprendido un "FOV minimo" falso (log del usuario: DCS no deja bajar el FOV de 78 grados, y el zoom se quedo en 78)
import shutil, tempfile
from lupa.lua51 import LuaRuntime
SRC=sys.argv[1] if len(sys.argv)>1 else MOD
HERE=os.path.dirname(os.path.abspath(__file__))
DIR=tempfile.mkdtemp(prefix='dcs_zv_')+'/'
for sub in ('Scripts/Hooks','Scripts/Camera6DOF','Logs','Config'): os.makedirs(DIR+sub,exist_ok=True)
shutil.copy(SRC+'Scripts/Hooks/Camera6DOF-hook.lua',DIR+'Scripts/Hooks/')
for f in os.listdir(SRC+'Scripts/Camera6DOF'): shutil.copy(SRC+'Scripts/Camera6DOF/'+f, DIR+'Scripts/Camera6DOF/'+f)
lua=LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR=DIR
lua.globals().PYMK=lambda p: (os.makedirs(p,exist_ok=True), True)[1]
lua.execute(open(HERE+'/harness_net.lua').read()); lua.execute(open(HERE+'/harness_bm.lua').read())
lua.execute(r"""
writeFile(DIR..'Config/Camera6DOF.lua',"return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, axes={ zoom={src='JOY_RZ', device='spacemouse'} }, zoom={mode='fov', fov_min=3, fov_max=140, fov_rate=1} }")
local function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
local W=newWorld(); W.freecam(); W.frame(30)
-- DCS: al cambiar de vista pone FOV 78 y durante 1 s no acepta otro
local lockUntil=-1
local set0=DCS.setCurrentFOV
DCS.setCurrentFOV=function(v) if W.T<lockUntil then return end set0(v) end
W.fov=60
W.axis('JOY_RZ',1); W.frame(60)                      -- acercando en F11
local f1=W.fov
W.leave(); W.objcam(); W.fov=78; lockUntil=W.T+1.0  -- Ctrl der.+F2 con el eje aun pulsado
W.frame(120)
W.axis('JOY_RZ',0); W.frame(30)
check('Z1. en la vista de objeto, pasado el bloqueo, el zoom sigue acercando (no se queda en 78)', W.fov<40, string.format('%.2f', W.fov))
W.leave(); W.freecam(); W.fov=78; W.frame(30)
W.axis('JOY_RZ',1); W.frame(300); W.axis('JOY_RZ',0); W.frame(10)
check('Z2. de vuelta en F11 el zoom llega al minimo (3 grados)', W.fov<3.2, string.format('%.2f', W.fov))
local hl=slurp(DIR..'Logs/Camera6DOF_Hook.log')
check('Z3. no se anota un minimo falso de DCS', not hl:find('no deja bajar el FOV de 78',1,true), hl:match('[^\n]*no deja bajar[^\n]*'))
check('Z4. el log dice que el movimiento se corto por el cambio de vista', hl:find('cortado por el cambio de vista',1,true)~=nil)
-- Z5 (v0.6.3): vista pedida por boton; DCS pone el FOV 78 y lo bloquea ANTES de que el hook vea el cambio de capa (12 fotogramas)
writeFile(DIR..'Config/Camera6DOF.lua',"return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, axes={ zoom={src='JOY_RZ', device='spacemouse'} }, zoom={mode='fov', fov_min=3, fov_max=140, fov_rate=1}, views={ object={src='JOY_BTN4'} }, view_transition={duration=0} }")
W=newWorld(); W.freecam(); W.frame(150)
set0=DCS.setCurrentFOV; lockUntil=-1
DCS.setCurrentFOV=function(v) if W.T<lockUntil then return end set0(v) end
W.fov=60; W.axis('JOY_RZ',1); W.frame(40)
local h0=#slurp(DIR..'Logs/Camera6DOF_Hook.log')
W.button(true,5004); W.frame(1); W.button(false,5004)
W.fov=78; lockUntil=W.T+0.8; W.frame(12)
W.leave(); W.objcam(); W.frame(120); W.axis('JOY_RZ',0); W.frame(10)
hl=slurp(DIR..'Logs/Camera6DOF_Hook.log'):sub(h0+1)
check('Z5. vista pedida por boton: no se aprende un minimo falso aunque DCS cambie el FOV antes que la capa', not hl:find('no deja bajar el FOV',1,true) and W.fov<40, (hl:match('[^\n]*no deja bajar[^\n]*') or '')..string.format(' fov %.1f', W.fov))
""")
shutil.rmtree(DIR,ignore_errors=True)
