import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))) if os.path.basename(os.path.dirname(os.path.abspath(__file__))) == 'configurador' else os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, sys, tempfile, os
from lupa.lua51 import LuaRuntime
SRC=sys.argv[1] if len(sys.argv)>1 else MOD
DIR=tempfile.mkdtemp(prefix='dcs_bm_')+'/'
for sub in ('Scripts/Hooks','Scripts/Camera6DOF','Logs','Config'): os.makedirs(DIR+sub,exist_ok=True)
for rel in ('Scripts/Hooks/Camera6DOF-hook.lua','Scripts/Camera6DOF/shared.lua','Scripts/Camera6DOF/export.lua','Scripts/Camera6DOF/link.lua','Scripts/Camera6DOF/vec.lua','Scripts/Camera6DOF/views.lua','Scripts/Camera6DOF/freecam.lua','Scripts/Camera6DOF/director.lua','Scripts/Camera6DOF/recorder.lua','Scripts/Camera6DOF/chase.lua', 'Scripts/Camera6DOF/control.lua', 'Scripts/Camera6DOF/motion.lua','Scripts/Camera6DOF/hook_input.lua','Scripts/Camera6DOF/hook_instance.lua','Scripts/Camera6DOF/hook_zoom.lua','Scripts/Camera6DOF/hook_viewcmd.lua','Scripts/Camera6DOF/hook_remote.lua', 'Scripts/Camera6DOF/hook_camera.lua', 'Scripts/Camera6DOF/hook_probe.lua', 'Scripts/Camera6DOF/hook_engine.lua','Scripts/Camera6DOF/bm_files.lua','Scripts/Camera6DOF/bm_world.lua','Scripts/Camera6DOF/bm_track.lua','Scripts/Camera6DOF/bm_groups.lua','Scripts/Camera6DOF/bookmarks.lua'): shutil.copy(SRC+rel,DIR+rel)
lua=LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR=DIR
def pymk(p): os.makedirs(p,exist_ok=True); return True
lua.globals().PYMK=pymk
lua.execute(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'harness_net.lua')).read()); lua.execute(open(os.path.join(os.path.dirname(__file__),'harness_bm.lua')).read())
lua.execute(r'''
local function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
local function setup(zoomcfg)
  MP=false
  for _,f in ipairs({'Camera6DOF_Hook.log','Camera6DOF_Export.log'}) do os.remove(DIR..'Logs/'..f) end
  writeFile(DIR..'Config/Camera6DOF.lua',"return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, axes={ zoom={src='JOY_RZ', device='spacemouse'} }, zoom="..zoomcfg.." }")
  local W=newWorld(); W.freecam(); W.fov=78; W.frame(30); return W
end
local function lastset(W) return W.fovSets[#W.fovSets] end
local W=setup("{mode='fov', fov_min=10, fov_max=120, fov_rate=1.0}")
W.axis('JOY_RZ',1); W.frame(60)
local f1=lastset(W)
check('1. eje a fondo acerca: FOV baja', f1 and f1<78, f1)
check('2. ~ e^-1 en 1 s (78 -> ~28.7)', f1 and math.abs(f1-78*math.exp(-1))<2, f1)
W.axis('JOY_RZ',0); W.frame(30)
local n=#W.fovSets; W.frame(30)
check('3. al soltar el eje no hay mas ajustes', #W.fovSets==n)
check('4. el FOV se queda donde esta', math.abs(W.fov-f1)<0.5, W.fov)
W.axis('JOY_RZ',-1); W.frame(300)
check('5. alejar respeta fov_max=120', math.abs(W.fov-120)<1e-6, W.fov)
W.axis('JOY_RZ',1); W.frame(600)
check('6. acercar respeta fov_min=10', math.abs(W.fov-10)<1e-6, W.fov)
W.axis('JOY_RZ',0); W.frame(10)
-- cambio externo: DCS cambia el FOV entre movimientos
W.fov=60; local nb=#W.fovSets; W.axis('JOY_RZ',0.5); W.frame(30)
check('7. relee el FOV de DCS al empezar (60 -> menor, continuo)', W.fov<60 and W.fov>30, W.fov)
-- suavidad: pasos pequenos
local mx=0; for i=nb+2,#W.fovSets do local d=math.abs(W.fovSets[i]-W.fovSets[i-1]); if d>mx then mx=d end end
check('8. pasos finos (<1 grado por fotograma)', mx<1, mx)
local hl=slurp(DIR..'Logs/Camera6DOF_Hook.log')
check('9. log: modo=fov y fin del movimiento', hl:find('modo=fov',1,true) and hl:find('fin del movimiento',1,true), hl:match('zoom fov[^\n]*'))
check('10. sin errores', not hl:find('ERROR') and not hl:find('setCurrentFOV fallo',1,true), hl:match('[^\n]*ERROR[^\n]*'))
-- modo off no toca el FOV (v0.6.3: los modos de teclas se quitaron)
W=setup("{mode='off'}")
W.axis('JOY_RZ',1); W.frame(60)
check('11. modo off no llama a setCurrentFOV', #W.fovSets==0, #W.fovSets)
-- config invalida
W=setup("{mode='fov', fov_min=200, fov_max=3, fov_rate=-5}")
W.axis('JOY_RZ',1); W.frame(60)
check('12. limites invalidos -> valores por defecto, funciona', W.fov<78 and W.fov>=5, W.fov)
''')
shutil.rmtree(DIR,ignore_errors=True)
