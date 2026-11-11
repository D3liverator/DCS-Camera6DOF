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
local function run(sm, comp, label)
  local CFG = string.format("return { view_transition={duration=0}, smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, track={button={src='JOY_BTN6'},toggle=true,radius=100,smoothing=%g,rate=180,lead=0,stabilize=0.9%s} }", sm, comp and (',compensate='..comp) or '')
  writeFile(DIR..'Config/Camera6DOF.lua',CFG)
  local W=newWorld(); W.freecam(); W.obj.vel={x=150,y=0,z=0}; W.obj.dh=0
  local o=W.obj.pos
  W.cam={p={x=o.x+600,y=o.y,z=o.z-500},x={x=0,y=0,z=1},y={x=0,y=1,z=0}}; W.cam.z=cross(W.cam.x,W.cam.y)
  W.frame(10); W.button(true,5006); W.frame(2); W.button(false,5006)
  local function err() local q=W.obj.pos; local d={x=q.x-W.cam.p.x,y=q.y-W.cam.p.y,z=q.z-W.cam.p.z}; local n=math.sqrt(dot(d,d)); return math.deg(math.acos(math.max(-1,math.min(1,dot(d,W.cam.x)/n)))) end
  W.frame(360)
  local mx, prevF, maxJerk = 0, nil, 0
  for i=1,120 do W.frame(1); mx=math.max(mx,err()) end
  print(string.format('%s: error maximo de seguimiento (2 s, tras 6 s): %.2f grados', label, mx))
  return mx
end
local a=run(1, 0, 'suavizado 1 s, sin compensacion')
local b=run(1, nil, 'suavizado 1 s, con compensacion (defecto)')
local c=run(0.25, 0, 'suavizado 0.25 s, sin compensacion')
check('F1. con compensacion el retraso baja mucho (< 1/5)', b < a/5, string.format('%.2f -> %.2f', a, b))
check('F2. con compensacion y suavizado 1 s va mejor que 0.25 s sin compensacion', b < c, string.format('%.2f vs %.2f', b, c))
""")
shutil.rmtree(DIR,ignore_errors=True)
