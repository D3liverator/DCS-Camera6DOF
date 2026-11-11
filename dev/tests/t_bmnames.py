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
local CFG = "return { view_transition={duration=0}, smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, bookmarks={ duration=%s, save={src='JOY_BTN4'}, next={src='JOY_BTN5'}, prev={src='JOY_BTN6'}, delete={src='JOY_BTN7'} } }"
local BMDIR=DIR..'Config/View/Bookmarks/'
local function exists(p) local f=io.open(p,'rb'); if f then f:close() return true end return false end
local function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
local function rmall() os.execute('rm -rf '..BMDIR); for _,f in ipairs({'Camera6DOF_Hook.log','Camera6DOF_Export.log','Camera6DOF_bm.txt','Camera6DOF_bridge.txt'}) do os.remove(DIR..'Logs/'..f) end end
local function setup(dur,kind,mp)
  MP=mp or false; rmall()
  writeFile(DIR..'Config/Camera6DOF.lua',string.format(CFG,tostring(dur)))
  local W=newWorld()
  if kind=='object' then
    W.att={p={x=-0.012,y=0.004,z=0.007},x={x=0.8,y=-0.1,z=0.5},y={x=0.08,y=0.99,z=-0.05}}
    -- ortonormaliza
    local function nrm(v) local n=math.sqrt(dot(v,v)); return {x=v.x/n,y=v.y/n,z=v.z/n} end
    local F=nrm(W.att.x); local U=W.att.y; local d=dot(F,U); U=nrm({x=U.x-F.x*d,y=U.y-F.y*d,z=U.z-F.z*d})
    W.att={p={x=-12,y=4,z=7},x=F,y=U}
    W.cam=W.fromLocal(W.att); W.objcam()
  else
    W.freecam()
  end
  W.frame(30)
  return W
end
local function press(W,ev) W.button(true,ev); W.frame(2); W.button(false,ev); W.frame(2) end
local SAVE,NEXT,PREV,DEL=5004,5005,5006,5007
local function near(a,b,e) return math.abs(a-b)<=(e or 1e-4) end
local function vnear(a,b,e) return near(a.x,b.x,e) and near(a.y,b.y,e) and near(a.z,b.z,e) end
local function setLocal(W,lp,F,U) W.att={p=lp,x=F,y=U}; W.cam=W.fromLocal(W.att) end
local function nrm(v) local n=math.sqrt(dot(v,v)); return {x=v.x/n,y=v.y/n,z=v.z/n} end
local OBJF=BMDIR..'CameraObject/C-101CC.lua'
local FREEF=BMDIR..'terrains/CameraBookmarksCaucasus.lua'

print('== nombres y escritura segura')
local W=setup(0,'free')
local function tilted(a) local r=math.rad(a); return {p={x=0,y=100,z=0},x={x=math.cos(r),y=0,z=math.sin(r)},y={x=0,y=1,z=0},z={x=-math.sin(r),y=0,z=math.cos(r)}} end
for k=1,3 do W.cam=tilted(10*k); W.cam.p={x=k*10,y=100,z=0}; W.frame(2); press(W,SAVE) end
local t=slurp(FREEF)
check('U1. tres marcadores', select(2,t:gsub('%["name"%]',''))==3, t:sub(1,200))
press(W,PREV); W.frame(80)          -- actual = 2
press(W,DEL); W.frame(5)
t=slurp(FREEF)
check('U2. borrado el 2', not t:find('"Marcador 2"',1,true) and t:find('"Marcador 3"',1,true), t)
press(W,SAVE); W.frame(3)
t=slurp(FREEF)
local n3=select(2,t:gsub('"Marcador 3"',''))
check('U3. el nuevo no repite nombre (Marcador 4)', n3==1 and t:find('"Marcador 4"',1,true), t)
check('U4. no queda temporal', not exists(FREEF..'.c6d_tmp'))
''')
shutil.rmtree(DIR,ignore_errors=True)
