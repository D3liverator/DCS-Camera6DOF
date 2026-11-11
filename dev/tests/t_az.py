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
local CFG = "return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, zoom={mode='fov', fov_min=5, fov_max=120}, track={button={src='JOY_BTN6'},toggle=true,radius=100,smoothing=0.1,rate=360,lead=0}, autozoom={button={src='JOY_BTN7'},toggle=true,strength=%d,smoothing=0.2}, shake={button={src='JOY_BTN8'},toggle=true,amplitude=1.0,position=0.5,frequency=0.5,ramp=0.5} }"
local function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
local function nrm(v) local n=math.sqrt(dot(v,v)); return {x=v.x/n,y=v.y/n,z=v.z/n} end
for _,strength in ipairs({100,50,0}) do
  writeFile(DIR..'Config/Camera6DOF.lua',string.format(CFG,strength))
  local W=newWorld(); W.freecam(); W.obj.vel={x=0,y=0,z=0}; W.obj.dh=0; W.fov=60
  local function press(ev) W.button(true,ev); W.frame(2); W.button(false,ev); W.frame(2) end
  local o=W.obj.pos
  W.cam={p={x=o.x-200,y=o.y,z=o.z},x={x=1,y=0,z=0},y={x=0,y=1,z=0},z={x=0,y=0,z=1}}
  W.frame(20)
  press(5006); W.frame(60)      -- seguimiento
  press(5007); W.frame(60)      -- zoom automatico
  local f0=W.fov
  W.obj.pos={x=o.x+200,y=o.y,z=o.z}   -- el objetivo se aleja al doble de distancia (400 m)
  W.frame(240)
  local f1=W.fov
  local ratio=math.tan(math.rad(f1)/2)/math.tan(math.rad(f0)/2)
  local exp_=(0.5)^(strength/100)
  check(string.format('Z%d. FOV sigue la distancia (fuerza %d%%%%): tan ratio %.3f ~ %.3f', strength, strength, ratio, exp_), math.abs(ratio-exp_)<0.03, f0..' -> '..f1)
  if strength==100 then
    press(5007); W.frame(10); local f2=W.fov; W.obj.pos={x=o.x+600,y=o.y,z=o.z}; W.frame(120)
    check('Z4. apagado: el FOV no cambia', math.abs(W.fov-f2)<0.01, f2..' -> '..W.fov)
    -- camara en mano
    press(5006); W.frame(30)    -- sin seguimiento
    W.frame(30); local base={x=W.cam.p.x,y=W.cam.p.y,z=W.cam.p.z}; local bF=W.cam.x
    press(5008); local mxp, mxa = 0, 0
    for i=1,300 do W.frame(1); local d={x=W.cam.p.x-base.x,y=W.cam.p.y-base.y,z=W.cam.p.z-base.z}; mxp=math.max(mxp, math.sqrt(dot(d,d))); mxa=math.max(mxa, math.deg(math.acos(math.max(-1,math.min(1,dot(W.cam.x,bF)))))) end
    check(string.format('S1. en mano: se mueve (pos %.2f m, giro %.2f grados) pero acotado', mxp, mxa), mxp>0.05 and mxp<1.2 and mxa>0.1 and mxa<2.5)
    press(5008); W.frame(200)
    local d={x=W.cam.p.x-base.x,y=W.cam.p.y-base.y,z=W.cam.p.z-base.z}
    local ae=math.deg(math.acos(math.max(-1,math.min(1,dot(W.cam.x,bF)))))
    check(string.format('S2. al apagar vuelve a la posicion y orientacion base (%.4f m, %.4f grados)', math.sqrt(dot(d,d)), ae), math.sqrt(dot(d,d))<0.01 and ae<0.01)
    -- en mano con seguimiento: sigue apuntando de media al objetivo
    press(5006); press(5008); local sum, n = 0, 0
    for i=1,300 do W.frame(1); if i>120 then local q=W.obj.pos; local dd=nrm({x=q.x-W.cam.p.x,y=q.y-W.cam.p.y,z=q.z-W.cam.p.z}); sum=sum+math.deg(math.acos(math.max(-1,math.min(1,dot(dd,W.cam.x))))); n=n+1 end end
    check(string.format('S3. en mano + seguimiento: error medio %.2f grados (<2.5)', sum/n), sum/n<2.5)
  end
  local el=slurp(DIR..'Logs/Camera6DOF_Export.log')
  check('X'..strength..'. sin errores', not el:find('ERROR') and not slurp(DIR..'Logs/Camera6DOF_Hook.log'):find('ERROR'), el:match('ERROR[^\n]*'))
end
""")
shutil.rmtree(DIR,ignore_errors=True)
