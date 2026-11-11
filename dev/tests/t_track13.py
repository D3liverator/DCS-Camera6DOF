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
local function nrm(v) local n=math.sqrt(dot(v,v)); return {x=v.x/n,y=v.y/n,z=v.z/n} end
local function run(trackcfg, scenario)
  local CFG = "return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, axes={pan={src='JOY_RX'}}, track={button={src='JOY_BTN6'},toggle=true,radius=100,smoothing=0.3,rate=180," .. trackcfg .. "} }"
  writeFile(DIR..'Config/Camera6DOF.lua',CFG)
  local W=newWorld(); W.freecam()
  local function press(ev) W.button(true,ev); W.frame(2); W.button(false,ev); W.frame(2) end
  local o=W.obj.pos
  W.cam={p={x=o.x-100,y=o.y+20,z=o.z+600},x=nrm({x=0,y=0,z=-1}),y={x=0,y=1,z=0},z={x=1,y=0,z=0}}
  W.cam.z=cross(W.cam.x,W.cam.y)
  W.frame(30)
  local function aimErr() local q=W.obj.pos; local d=nrm({x=q.x-W.cam.p.x,y=q.y-W.cam.p.y,z=q.z-W.cam.p.z}); return math.deg(math.acos(math.max(-1,math.min(1,dot(d,W.cam.x))))) end
  return W, press, aimErr
end
-- 3. anticipacion: el error de apuntado con un objetivo en movimiento baja con lead
local W,press,aimErr = run("lead=0")
press(5006); W.frame(240); local e0=0; for i=1,60 do W.frame(1); e0=e0+aimErr() end; e0=e0/60
local W2,press2,aimErr2 = run("lead=0.3")
press2(5006); W2.frame(240); local e1=0; for i=1,60 do W2.frame(1); e1=e1+aimErr2() end; e1=e1/60
check('A1. sin lead el apuntado ya va sin retraso (compensacion del seguimiento)', e0 < 0.5, string.format('sin %.2f con %.2f', e0, e1))
-- 1. offset: pan desplaza el encuadre y vuelve solo
local W3,press3,aimErr3 = run("lead=0,offset_max=30,offset_return=1.5")
press3(5006); W3.frame(240)
check('O0. centrado antes', aimErr3()<3, aimErr3())
W3.axis('JOY_RX',1); W3.frame(45)
local eo=aimErr3()
check('O1. el eje desplaza el encuadre (error grande, <= max)', eo>3 and eo<=31.5, eo)
W3.axis('JOY_RX',0); W3.frame(600)
check('O2. al soltar vuelve al objetivo', aimErr3()<1.5, aimErr3())
W3.axis('JOY_RX',1); W3.frame(900)
check('O3. el desplazamiento esta limitado a offset_max', aimErr3()<=31.5, aimErr3())
local W4,press4,aimErr4 = run("lead=0,offset_max=30,offset_return=0")
press4(5006); W4.frame(240)
W4.axis('JOY_RX',1); W4.frame(45); W4.axis('JOY_RX',0); W4.frame(600)
check('O4. con offset_return=0 se queda desplazado', aimErr4()>3, aimErr4())
press4(5006); W4.frame(300)       -- desactivar y activar: el offset se reinicia
press4(5006); W4.frame(300)
check('O5. reactivar el seguimiento reinicia el desplazamiento', aimErr4()<1.5, aimErr4())
local el=slurp(DIR..'Logs/Camera6DOF_Export.log')
check('X. sin errores', not el:find('ERROR'), el:match('ERROR[^\n]*'))
""")
shutil.rmtree(DIR,ignore_errors=True)
