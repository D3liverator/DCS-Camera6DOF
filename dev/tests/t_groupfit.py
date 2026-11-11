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
def run(az,gf):
    lua.execute(r"""
local CFG = "return { view_transition={duration=0}, smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraFree'}, track={button={src='JOY_BTN6'},toggle=true,radius=800,smoothing=0.2,rate=360,stabilize=0}, autozoom={auto=%AZ%,strength=75,smoothing=1,fit=75}, group_fit={auto=%GF%}, zoom={mode='fov',fov_min=3,fov_max=140} }"
writeFile(DIR..'Config/Camera6DOF.lua',CFG)
W=newWorld(); W.freecam(); W.fov=10
AC={}
AC[1]={Name='F-16C',GroupName='G-1',UnitName='G-1-1',Type={level1=1,level2=1},Position={x=1000,y=100,z=-300},Heading=0,Pitch=0,Bank=0}
AC[2]={Name='F-16C',GroupName='G-1',UnitName='G-1-2',Type={level1=1,level2=1},Position={x=1000,y=100,z=300},Heading=0,Pitch=0,Bank=0}
LoGetWorldObjects=function() local r={}; for k,v in pairs(AC) do r[k]=v end; return r end
W.env.LoGetWorldObjects=LoGetWorldObjects
LoGetObjectById=function(id) return AC[id] end; W.env.LoGetObjectById=LoGetObjectById
W.cam={p={x=0,y=100,z=0},x={x=1,y=0,z=0},y={x=0,y=1,z=0}}; W.cam.z=cross(W.cam.x,W.cam.y)
W.frame(20); W.button(true,5006); W.frame(2); W.button(false,5006)
W.frame(60*4); FOV1=W.fov
AC[1].Position={x=1000,y=100,z=-20}; AC[2].Position={x=1000,y=100,z=20}
W.frame(60*1); FOV2=W.fov
W.frame(60*8); FOV3=W.fov
""".replace('%AZ%',az).replace('%GF%',gf))
    g=lua.globals()
    return g.FOV1,g.FOV2,g.FOV3
import math
need=math.degrees(2*math.atan((0.3+0.01)/0.75))
a=run('false','true'); b=run('true','false'); c=run('true','true'); d=run('false','false')
print(a,b,c,d)
print(('PASS' if abs(a[0]-need)<3 and a[2]<10.5 else 'FAIL'),'G1. solo encuadre: abre hasta que cabe (%.1f) y vuelve al encuadre de referencia (%.1f)'%(a[0],a[2]))
print(('PASS' if abs(b[0]-10)<1 else 'FAIL'),'G2. solo zoom automatico: el encuadre no actua (%.1f)'%b[0])
print(('PASS' if abs(c[0]-need)<3 and c[2]<10.5 else 'FAIL'),'G3. los dos: abre y vuelve (%.1f -> %.1f)'%(c[0],c[2]))
print(('PASS' if abs(d[0]-10)<0.01 else 'FAIL'),'G4. ninguno: sin cambios (%.1f)'%d[0])
shutil.rmtree(DIR,ignore_errors=True)
