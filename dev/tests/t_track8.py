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
local CFG = "return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, level={button={src='JOY_BTN8'},toggle=true,roll=true,pitch=true,rate=90,smoothing=0.2}, track={button={src='JOY_BTN6'},toggle=true,radius=100,smoothing=0.2,rate=180}, bookmarks={duration=2, save={src='JOY_BTN4'}, next={src='JOY_BTN5'}} }"
local function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
writeFile(DIR..'Config/Camera6DOF.lua',CFG)
local W=newWorld(); W.freecam()
local function press(ev) W.button(true,ev); W.frame(2); W.button(false,ev); W.frame(2) end
local function nrm(v) local n=math.sqrt(dot(v,v)); return {x=v.x/n,y=v.y/n,z=v.z/n} end
local function setFree(p,F,U) W.cam={p=p,x=F,y=U,z=cross(F,U)} end
local function aimErr() local q=W.obj.pos; local d=nrm({x=q.x-W.cam.p.x,y=q.y-W.cam.p.y,z=q.z-W.cam.p.z}); return math.deg(math.acos(math.max(-1,math.min(1,dot(d,W.cam.x))))) end
W.frame(30)
-- dos marcadores: A al oeste mirando al norte, B al este mirando al sur
local o=W.obj.pos
setFree({x=o.x-2000,y=o.y+100,z=o.z},nrm({x=0,y=0,z=1}),{x=0,y=1,z=0}); W.frame(3); press(5004)
setFree({x=o.x+1500,y=o.y+300,z=o.z+1200},nrm({x=0,y=0,z=-1}),{x=0,y=1,z=0}); W.frame(3); press(5004)
-- sin seguimiento: llega con la orientacion guardada (no apunta al avion)
press(5005); W.frame(200)
local e_free=aimErr()
check('B1. sin seguimiento la orientacion es la del marcador (no apunta)', e_free>10, e_free)
-- con seguimiento: durante el trayecto apunta al avion
press(5006); W.frame(240)
check('B2. el seguimiento ya apunta antes del salto', aimErr()<1.5, aimErr())
local p0=W.cam.p
press(5005)             -- siguiente marcador (vuelve al otro)
local worst=0; local moved=0
for i=1,150 do W.frame(1); if i>40 then worst=math.max(worst,aimErr()) end end
moved=math.sqrt((W.cam.p.x-p0.x)^2+(W.cam.p.z-p0.z)^2)
check('B3. se mueve a la posicion del marcador', moved>500, moved)
check('B4. apunta al avion durante y al final de la transicion (<3 grados)', worst<3, worst)
W.frame(240)
check('B5. tras la transicion sigue apuntando', aimErr()<1.5, aimErr())
local el=slurp(DIR..'Logs/Camera6DOF_Export.log')
check('B6. sin errores', not el:find('ERROR'), el:match('ERROR[^\n]*'))
""")
shutil.rmtree(DIR,ignore_errors=True)
