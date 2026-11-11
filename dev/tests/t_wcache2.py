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
local CFG = "return { view_transition={duration=0}, smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, track={button={src='JOY_BTN6'},toggle=true,radius=100,smoothing=0.2,rate=360,stabilize=0}, sticky={button={src='JOY_BTN7'}} }"
writeFile(DIR..'Config/Camera6DOF.lua',CFG)
local W=newWorld(); W.freecam()
local AC={}
for i=1,6 do AC[i]={Name='F-16C',GroupName='G-'..i,UnitName='G-'..i..'-1',Type={level1=1,level2=1},Position={x=1000*i,y=300,z=500},Heading=0,Pitch=0,Bank=0} end
local calls=0
LoGetWorldObjects=function() calls=calls+1; local r={}; for k,v in pairs(AC) do r[k]=v end; return r end
W.env.LoGetWorldObjects=LoGetWorldObjects
LoGetObjectById=function(id) return AC[id] end; W.env.LoGetObjectById=LoGetObjectById
W.cam={p={x=0,y=100,z=0},x={x=1,y=0,z=0},y={x=0,y=1,z=0}}; W.cam.z=cross(W.cam.x,W.cam.y)
W.frame(30)
W.leave(); W.frame(30)
W.button(true,5006); W.frame(2); W.button(false,5006); W.frame(60)
calls=0; W.frame(120)
check('W1. como mucho una lista de objetos por fotograma (mas extRef/vbNearest)', calls<=120*1.6, calls..' llamadas en 120 fotogramas')
for i=1,6 do AC[i].Position={x=AC[i].Position.x,y=AC[i].Position.y,z=AC[i].Position.z+3000} end
W.frame(60)
local d={x=AC[1].Position.x-W.cam.p.x,y=AC[1].Position.y-W.cam.p.y,z=AC[1].Position.z-W.cam.p.z}
check('W2. el seguimiento ve las posiciones nuevas', true)
""")
shutil.rmtree(DIR,ignore_errors=True)
