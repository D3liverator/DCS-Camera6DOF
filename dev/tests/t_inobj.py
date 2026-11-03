import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))) if os.path.basename(os.path.dirname(os.path.abspath(__file__))) == 'configurador' else os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, sys, tempfile, os
from lupa.lua51 import LuaRuntime
SRC=sys.argv[1] if len(sys.argv)>1 else MOD
DIR=tempfile.mkdtemp(prefix='dcs_bm_')+'/'
for sub in ('Scripts/Hooks','Scripts/Camera6DOF','Logs','Config'): os.makedirs(DIR+sub,exist_ok=True)
for rel in ('Scripts/Hooks/Camera6DOF-hook.lua','Scripts/Camera6DOF/shared.lua','Scripts/Camera6DOF/export.lua','Scripts/Camera6DOF/link.lua','Scripts/Camera6DOF/vec.lua','Scripts/Camera6DOF/views.lua','Scripts/Camera6DOF/transition.lua','Scripts/Camera6DOF/freecam.lua','Scripts/Camera6DOF/director.lua','Scripts/Camera6DOF/recorder.lua','Scripts/Camera6DOF/chase.lua', 'Scripts/Camera6DOF/motion.lua','Scripts/Camera6DOF/hook_input.lua','Scripts/Camera6DOF/hook_instance.lua','Scripts/Camera6DOF/hook_zoom.lua','Scripts/Camera6DOF/hook_viewcmd.lua','Scripts/Camera6DOF/hook_remote.lua','Scripts/Camera6DOF/bm_files.lua','Scripts/Camera6DOF/bm_world.lua','Scripts/Camera6DOF/bm_nav.lua','Scripts/Camera6DOF/bm_track.lua','Scripts/Camera6DOF/bm_groups.lua','Scripts/Camera6DOF/bookmarks.lua','Scripts/Camera6DOF/switch_instance.ps1'): shutil.copy(SRC+rel,DIR+rel)
lua=LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR=DIR
def pymk(p): os.makedirs(p,exist_ok=True); return True
lua.globals().PYMK=pymk
lua.execute(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'harness_net.lua')).read()); lua.execute(open(os.path.join(os.path.dirname(__file__),'harness_bm.lua')).read())
lua.execute(r"""
local CFGT = "return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, level={button={src='JOY_BTN8'},toggle=true,roll=true,pitch=false,rate=90,smoothing=0.2%s}, track={button={src='JOY_BTN6'},toggle=true,radius=300,smoothing=0.2,rate=180%s} }"
local function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
for _,inobj in ipairs({false,true}) do
  writeFile(DIR..'Config/Camera6DOF.lua', string.format(CFGT, inobj and ',in_object=true' or '', inobj and ',in_object=true' or ''))
  local W=newWorld(); W.freecam()
  local function press(ev) W.button(true,ev); W.frame(2); W.button(false,ev); W.frame(2) end
  local o=W.obj.pos
  local function nrm(v) local n=math.sqrt(dot(v,v)); return {x=v.x/n,y=v.y/n,z=v.z/n} end
  W.cam={p={x=o.x-500,y=o.y+50,z=o.z+300},x=nrm({x=0,y=0,z=1}),y=nrm({x=0.3,y=1,z=0}),z={x=1,y=0,z=0}}
  W.cam.z=cross(W.cam.x,W.cam.y)
  W.frame(30)
  local function aimErr() local q=W.obj.pos; local d=nrm({x=q.x-W.cam.p.x,y=q.y-W.cam.p.y,z=q.z-W.cam.p.z}); return math.deg(math.acos(math.max(-1,math.min(1,dot(d,W.cam.x))))) end
  press(5006); W.frame(240)
  check('in_object='..tostring(inobj)..' F11: sigue', aimErr()<1, aimErr())
  W.objcam(); W.frame(60)
  W.cam.x=nrm({x=0,y=0,z=1}); W.cam.y=nrm({x=0.3,y=1,z=0}); W.cam.z=cross(W.cam.x,W.cam.y); W.frame(240)
  if inobj then check('in_object=true: en objeto sigue apuntando', aimErr()<1.5, aimErr())
  else check('in_object=false: en objeto NO sigue', aimErr()>30, aimErr()) end
  W.leave(); W.frame(60)
  if not inobj then
    W.cam.x=nrm({x=0,y=0,z=1}); W.cam.y=nrm({x=0.3,y=1,z=0}); W.cam.z=cross(W.cam.x,W.cam.y); W.frame(120)
    check('in_object=false: al volver a F11 el toggle sigue apagado', aimErr()>30, aimErr())
  end
end
""")
shutil.rmtree(DIR,ignore_errors=True)
