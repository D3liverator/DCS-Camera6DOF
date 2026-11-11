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
local CFG = "return { view_transition={duration=0}, smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, bookmarks={duration=0.5}, track={button={src='JOY_BTN6'},toggle=true,radius=100,smoothing=0.2,rate=360,lead=0,stabilize=0}, views={ next_aircraft={src='JOY_BTN4'}, prev_aircraft={src='JOY_BTN5'} } }"
local function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
writeFile(DIR..'Config/Camera6DOF.lua',CFG)
local W=newWorld(); W.freecam(); W.obj.vel={x=0,y=0,z=0}; W.obj.dh=0; W.obj.pos={x=90000,y=0,z=90000}
local AC={}
local function ac(id,grp,deg) local r=(deg==0) and 2800 or 3000; AC[id]={Name=grp,GroupName=grp,UnitName=grp..'-1',Type={level1=1,level2=1},Position={x=r*math.cos(math.rad(deg)),y=300,z=r*math.sin(math.rad(deg))},Heading=0,Pitch=0,Bank=0} end
LoGetWorldObjects=function() local r={}; for k,v in pairs(AC) do r[k]=v end; return r end
W.env.LoGetWorldObjects=LoGetWorldObjects
LoGetObjectById=function(id) return AC[id] end; W.env.LoGetObjectById=LoGetObjectById
-- nombres con orden alfabetico distinto del orden en pantalla
ac(1,'Delta',-30); ac(2,'Alfa',0); ac(3,'Charlie',30); ac(4,'Bravo',60)
W.cam={p={x=0,y=300,z=0},x={x=1,y=0,z=0},y={x=0,y=1,z=0}}; W.cam.z=cross(W.cam.x,W.cam.y)
W.frame(30)
local function press(ev) W.button(true,ev); W.frame(2); W.button(false,ev); W.frame(60) end
local function aimed() local best,bd; for id,a in pairs(AC) do local d={x=a.Position.x-W.cam.p.x,y=a.Position.y-W.cam.p.y,z=a.Position.z-W.cam.p.z}; local n=math.sqrt(dot(d,d)); local e=math.deg(math.acos(math.max(-1,math.min(1,dot(d,W.cam.x)/n)))); if not bd or e<bd then best,bd=a.GroupName,e end end; return best end
W.button(true,5006); W.frame(2); W.button(false,5006); W.frame(120)
check('L0. empieza en el del centro (Alfa)', aimed()=='Alfa', aimed())
local seq={}
for i=1,3 do press(5004); seq[#seq+1]=aimed() end
check('L1. siguiente: Charlie (30 der) -> Bravo (60 der) -> vuelta al de mas a la izquierda (Delta)', table.concat(seq,',')=='Charlie,Bravo,Delta', table.concat(seq,','))
seq={}
for i=1,3 do press(5005); seq[#seq+1]=aimed() end
check('L2. anterior desde Delta: vuelta al de mas a la derecha (Bravo) -> Charlie -> Alfa', table.concat(seq,',')=='Bravo,Charlie,Alfa', table.concat(seq,','))
local el=slurp(DIR..'Logs/Camera6DOF_Export.log')
print((el:match('saltar de grupo[^\n]*')))
check('L3. sin errores', not el:find('ERROR'), el:match('ERROR[^\n]*'))
""")
shutil.rmtree(DIR,ignore_errors=True)
