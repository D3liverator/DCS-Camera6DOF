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
local CFG = "return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, axes={tilt={src='JOY_RX'},roll={src='JOY_RY'},pan={src='JOY_RZ'}}, level={button={src='JOY_BTN8'},toggle=true,roll=true,pitch=true,rate=90,smoothing=0.2}, track={button={src='JOY_BTN6'},toggle=true,radius=300,smoothing=0.2,rate=180} }"
local function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
writeFile(DIR..'Config/Camera6DOF.lua',CFG)
local W=newWorld(); W.freecam()
local function press(ev) W.button(true,ev); W.frame(2); W.button(false,ev); W.frame(2) end
local o=W.obj.pos
local function nrm(v) local n=math.sqrt(dot(v,v)); return {x=v.x/n,y=v.y/n,z=v.z/n} end
W.cam={p={x=o.x-500,y=o.y+50,z=o.z+300},x=nrm({x=0,y=0,z=1}),y=nrm({x=0.3,y=1,z=0}),z={x=1,y=0,z=0}}
W.cam.z=cross(W.cam.x,W.cam.y)
W.frame(30)
local function aimErr() local q=W.obj.pos; local d=nrm({x=q.x-W.cam.p.x,y=q.y-W.cam.p.y,z=q.z-W.cam.p.z}); return math.deg(math.acos(math.max(-1,math.min(1,dot(d,W.cam.x))))) end
local e0=aimErr()
check('T0. antes de activar no apunta', e0>30, e0)
press(5006); W.frame(240)

check('T1. con seguimiento apunta al avion', aimErr()<1, aimErr())
local p0=W.cam.p
check('T2. no mueve la posicion', math.abs(W.cam.p.x-p0.x)<0.01)
W.axis('JOY_RX',1); W.frame(60); W.axis('JOY_RX',0); W.frame(480)   -- con seguimiento el eje desplaza el encuadre y vuelve solo (offset_return)
check('T3. con seguimiento, tras mover el eje el encuadre vuelve al objetivo', aimErr()<1.5, aimErr())
press(5008); W.frame(300)       -- nivelado (roll + pitch) a la vez
check('T4. con nivelado (roll+pitch) sigue apuntando (cabeceo suspendido)', aimErr()<2, aimErr())
local F=W.cam.x; local U=W.cam.y
local Ut=nrm({x=-F.x*F.y,y=1-F.y*F.y,z=-F.z*F.y})
check('T5. y el alabeo se nivela', dot(U,Ut)>0.999, dot(U,Ut))
press(5006); press(5008); W.frame(30)   -- sin seguimiento y sin nivelado (con el nivelado de cabeceo el eje de cabeceo no actua)
local ang1=W.cam.x
W.axis('JOY_RX',1); W.axis('JOY_RY',1); W.axis('JOY_RZ',1); W.frame(30); W.axis('JOY_RX',0); W.axis('JOY_RY',0); W.axis('JOY_RZ',0)
check('T6. sin seguimiento los ejes vuelven a girar', math.abs(W.cam.x.x-ang1.x)+math.abs(W.cam.x.y-ang1.y)+math.abs(W.cam.x.z-ang1.z)>0.001, slurp(DIR..'Logs/Camera6DOF_Hook.log'):sub(-400))
local el=slurp(DIR..'Logs/Camera6DOF_Export.log')
check('T7. sin errores', not el:find('ERROR'), el:match('ERROR[^\n]*'))
""")
shutil.rmtree(DIR,ignore_errors=True)
