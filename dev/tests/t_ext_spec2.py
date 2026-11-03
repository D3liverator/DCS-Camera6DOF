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
local CFG = "return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, speed={move=20,turn=40} }"
local function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
writeFile(DIR..'Config/Camera6DOF.lua',CFG)
local W=newWorld()          -- sin capa de camara: como F1 / F2
W.obj.vel={x=0,y=0,z=0}; W.obj.dh=0
LoGetSelfData=nil; LoGetPlayerPlaneId=function() return 99999 end   -- espectador: id sin objeto
local o=W.obj.pos
local function setCam(dx) W.cam={p={x=o.x+dx,y=o.y+2,z=o.z},x={x=1,y=0,z=0},y={x=0,y=1,z=0},z={x=0,y=0,z=1}}; W.cam.z=cross(W.cam.x,W.cam.y) end
setCam(3); W.frame(30)
local x0=W.cam.p.x
W.axis('JOY_Y',-1); W.frame(60); W.axis('JOY_Y',0); W.frame(30)
check('S1. espectador, camara junto al avion (camara a 3 m) no se mueve', math.abs(W.cam.p.x-x0)<0.01, W.cam.p.x-x0)
setCam(40); W.frame(30)
local x1=W.cam.p.x
W.axis('JOY_Y',-1); W.frame(60); W.axis('JOY_Y',0); W.frame(30)
check('S2. espectador, camara a 40 m (camara a 40 m) se mueve sin capa', math.abs(W.cam.p.x-x1)>1, W.cam.p.x-x1)
setCam(3); W.frame(30)
local x2=W.cam.p.x
W.axis('JOY_Y',-1); W.frame(60); W.axis('JOY_Y',0); W.frame(30)
check('S3. al volver a cabina deja de moverse', math.abs(W.cam.p.x-x2)<0.01, W.cam.p.x-x2)
local el=slurp(DIR..'Logs/Camera6DOF_Export.log')
check('S4. el log anota la deteccion', el:find('vista externa',1,true)~=nil or el:find('external view',1,true)~=nil, el:sub(-300))
check('S5. sin errores', not el:find('ERROR') and not slurp(DIR..'Logs/Camera6DOF_Hook.log'):find('ERROR'), el:match('ERROR[^\n]*'))
""")
shutil.rmtree(DIR,ignore_errors=True)
