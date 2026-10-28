import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))) if os.path.basename(os.path.dirname(os.path.abspath(__file__))) == 'configurador' else os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, sys, tempfile, os
from lupa.lua51 import LuaRuntime
SRC=sys.argv[1] if len(sys.argv)>1 else MOD
DIR=tempfile.mkdtemp(prefix='dcs_bm_')+'/'
for sub in ('Scripts/Hooks','Scripts/Camera6DOF','Logs','Config'): os.makedirs(DIR+sub,exist_ok=True)
for rel in ('Scripts/Hooks/Camera6DOF-hook.lua','Scripts/Camera6DOF/shared.lua','Scripts/Camera6DOF/export.lua','Scripts/Camera6DOF/bookmarks.lua','Scripts/Camera6DOF/switch_instance.ps1'): shutil.copy(SRC+rel,DIR+rel)
lua=LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR=DIR
def pymk(p): os.makedirs(p,exist_ok=True); return True
lua.globals().PYMK=pymk
lua.execute(open(os.path.join(os.path.dirname(__file__),'harness_bm.lua')).read())
lua.execute(r"""
writeFile(DIR..'Config/Camera6DOF.lua',"return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, axes={ zoom={src='JOY_Z'} }, zoom={mode='fov', fov_min=0.2, fov_max=120, fov_rate=2} }")
local W=newWorld(); W.freecam(); W.fov=30; W.frame(30)
W.axis('JOY_Z',1); W.frame(60*6); W.axis('JOY_Z',0); W.frame(30)
check('Z1. el zoom llega a 0.2 grados', math.abs(W.fov-0.2)<0.01, W.fov)
W.axis('JOY_Z',-1); W.frame(30); W.axis('JOY_Z',0); W.frame(10)
check('Z2. y vuelve a abrir', W.fov>0.3, W.fov)
""")
shutil.rmtree(DIR,ignore_errors=True)
