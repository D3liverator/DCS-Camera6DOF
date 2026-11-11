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
local function run(of)
  writeFile(DIR..'Config/Camera6DOF.lua',string.format("return { view_transition={duration=0}, smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, axes={ pan={src='JOY_RX'} }, track={button={src='JOY_BTN6'},toggle=true,radius=100,smoothing=0.1,rate=360,lead=0,stabilize=0,offset_max=10,offset_return=1.5,offset_frame=%d} }", of))
  local W=newWorld(); W.freecam(); W.obj.vel={x=0,y=0,z=0}; W.obj.dh=0; W.fov=2
  local o=W.obj.pos
  W.cam={p={x=o.x-3000,y=o.y,z=o.z},x={x=1,y=0,z=0},y={x=0,y=1,z=0}}; W.cam.z=cross(W.cam.x,W.cam.y)
  W.frame(10); W.button(true,5006); W.frame(2); W.button(false,5006); W.frame(120)
  W.axis('JOY_RX',1); W.frame(240)
  local q=W.obj.pos; local d={x=q.x-W.cam.p.x,y=q.y-W.cam.p.y,z=q.z-W.cam.p.z}; local n=math.sqrt(dot(d,d))
  local ang=math.deg(math.acos(math.max(-1,math.min(1,dot(d,W.cam.x)/n))))
  W.axis('JOY_RX',0); W.frame(10)
  return ang, (BUS.msg('tgt') or ''), W
end
local a1,t1,W=run(60)
local ep=math.deg(math.atan(0.6*math.tan(math.rad(1)))); local et=math.deg(math.atan(0.6*math.tan(math.rad(1))*9/16))
check('O1. relativo a la imagen: a fondo el avion queda al 60 % del medio encuadre (pan y tilt en el mismo eje en la prueba)', math.abs(a1-math.sqrt(ep*ep+et*et))<0.03, a1)
check('O2. archivo del objetivo con grupo, distancia y altitud', t1:match('^.-\t.-\t1\t3000\t2000\t') ~= nil, t1)
local a2; a2,_,W=run(0)
check('O3. modo antiguo (offset_frame = 0): hasta offset_max grados (pan y tilt)', math.abs(a2-14.1)<0.2, a2)
W.button(true,5006); W.frame(2); W.button(false,5006); W.frame(10)
check('O4. al apagar el seguimiento el archivo queda vacio', (BUS.msg('tgt') or '')=='-', (BUS.msg('tgt') or ''))
""")
shutil.rmtree(DIR,ignore_errors=True)
