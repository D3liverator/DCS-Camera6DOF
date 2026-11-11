import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))) if os.path.basename(os.path.dirname(os.path.abspath(__file__))) == 'configurador' else os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, sys, tempfile, os
from lupa.lua51 import LuaRuntime
SRC=sys.argv[1] if len(sys.argv)>1 else MOD
DIR=tempfile.mkdtemp(prefix='dcs_bm_')+'/'
for sub in ('Scripts/Hooks','Scripts/Camera6DOF','Logs','Config'): os.makedirs(DIR+sub,exist_ok=True)
for rel in ('Scripts/Hooks/Camera6DOF-hook.lua','Scripts/Camera6DOF/shared.lua','Scripts/Camera6DOF/export.lua','Scripts/Camera6DOF/link.lua','Scripts/Camera6DOF/vec.lua','Scripts/Camera6DOF/views.lua','Scripts/Camera6DOF/freecam.lua','Scripts/Camera6DOF/director.lua','Scripts/Camera6DOF/recorder.lua','Scripts/Camera6DOF/chase.lua', 'Scripts/Camera6DOF/control.lua', 'Scripts/Camera6DOF/motion.lua','Scripts/Camera6DOF/hook_input.lua','Scripts/Camera6DOF/hook_instance.lua','Scripts/Camera6DOF/hook_zoom.lua','Scripts/Camera6DOF/hook_viewcmd.lua','Scripts/Camera6DOF/hook_remote.lua', 'Scripts/Camera6DOF/hook_camera.lua', 'Scripts/Camera6DOF/hook_probe.lua', 'Scripts/Camera6DOF/hook_engine.lua','Scripts/Camera6DOF/bm_files.lua','Scripts/Camera6DOF/bm_world.lua','Scripts/Camera6DOF/bm_track.lua','Scripts/Camera6DOF/bm_groups.lua','Scripts/Camera6DOF/bookmarks.lua','Scripts/Camera6DOF/switch_instance.ps1'): shutil.copy(SRC+rel,DIR+rel)
lua=LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR=DIR
def pymk(p): os.makedirs(p,exist_ok=True); return True
lua.globals().PYMK=pymk
lua.execute(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'harness_net.lua')).read()); lua.execute(open(os.path.join(os.path.dirname(__file__),'harness_bm.lua')).read())
lua.execute(r"""
local function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
local function run(withViewLua)
  os.remove(DIR..'Logs/Camera6DOF_Hook.log')
  writeFile(DIR..'Config/Camera6DOF.lua',"return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, axes={ zoom={src='JOY_Z'} }, zoom={mode='fov', fov_min=0.3, fov_max=140, fov_rate=1} }")
  PYMK(DIR..'Config/View')
  if withViewLua then writeFile(DIR..'Config/View/View.lua',"-- x\nExternalViewAngleMin = 3.0\nExternalViewAngleMax = 140.0\n") else os.remove(DIR..'Config/View/View.lua') end
  local W=newWorld(); W.freecam()
  local set0=DCS.setCurrentFOV
  DCS.setCurrentFOV=function(v) if v<3 then v=3 end; W.fov=v end      -- como DCS: recorta a ExternalViewAngleMin
  W.fov=30; W.frame(30)
  W.axis('JOY_Z',1); W.frame(60*6); W.axis('JOY_Z',0); W.frame(20)
  local atMin=W.fov
  W.axis('JOY_Z',-1); local t=0; repeat W.frame(1); t=t+1 until W.fov>3.05 or t>120; W.axis('JOY_Z',0); W.frame(10)
  return atMin, t, slurp(DIR..'Logs/Camera6DOF_Hook.log'), W
end
local m1,t1,log1,W=run(true)
check('C1. con View.lua: el zoom se para en 3 grados', math.abs(m1-3)<0.01, m1)
check('C2. al abrir, responde enseguida (sin recorrido en vacio)', t1<=5, t1..' fotogramas')
check('C3. el log avisa del limite de View.lua', log1:find('limita el FOV a 3',1,true)~=nil, log1:match('zoom: View.lua[^\n]*'))
check('C4. el FOV final del log es el real (3.00)', log1:find('FOV final 3.00',1,true)~=nil, log1:match('FOV final[^\n]*'))
local m2,t2,log2=run(false)
check('C5. sin View.lua: se para en 3 (minimo del motor) sin pedir menos', log2:find('FOV final 3.00 (pedido 3.00)',1,true)~=nil and log2:find('ExternalViewAngleMin',1,true)==nil, log2:match('FOV final[^\n]*'))
check('C6. y al abrir responde enseguida', t2<=5, t2..' fotogramas')
-- tras salir de la mision no se envian ordenes
W=select(4, run(true))
writeFile(DIR..'Logs/Camera6DOF_ext.txt','1\n')
W.button(true,5004)
W.cb.onSimulationStop(); W.leave()
local s0=W.sends; W.frame(120)
check('C7. fuera de mision no se envian ordenes', W.sends==s0, W.sends-s0)
""")
shutil.rmtree(DIR,ignore_errors=True)
