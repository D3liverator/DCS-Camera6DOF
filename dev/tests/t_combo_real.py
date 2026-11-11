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
local CFG = "return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, bookmarks={duration=1}, zoom={mode='fov', fov_min=5, fov_max=120}, level={button={src='JOY_BTN7'},toggle=true,roll=true,pitch=false}, track={button={src='JOY_BTN6'},toggle=true,radius=100,smoothing=0.25,rate=180,lead=0.25}, autozoom={auto=true,strength=50,smoothing=0.5}, shake={button={src='JOY_BTN8'},toggle=true,amplitude=0.4,position=0.1,frequency=0.4,ramp=0.5}, views={ next_aircraft={src='JOY_BTN4'}, prev_aircraft={src='JOY_BTN5'} } }"
local function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
writeFile(DIR..'Config/Camera6DOF.lua',CFG)
local W=newWorld(); W.freecam();
do -- DCS real (hipotesis): lo que se fija con LoSetCameraPosition se ve en el fotograma siguiente; posicion en float32
  local gset, gget = LoSetCameraPosition, LoGetCameraPosition
  local committed = gget(); local pending = nil
  LoSetCameraPosition=function(c) pending = {p={x=c.p.x,y=c.p.y,z=c.p.z},x=c.x,y=c.y,z=c.z} end
  local function q(v) return {x=math.floor(v.x/0.0625+0.5)*0.0625,y=math.floor(v.y/0.0625+0.5)*0.0625,z=math.floor(v.z/0.0625+0.5)*0.0625} end
  LoGetCameraPosition=function() local c=committed; return {p=q(c.p),x=c.x,y=c.y,z=c.z} end
  local of=W.frame
  W.frame=function(n) for i=1,(n or 1) do if pending then gset(pending); pending=nil end; committed=gget(); of(1) end end
end
 W.obj.vel={x=60,y=0,z=0}; W.obj.dh=0; W.fov=60
local base=LoGetWorldObjects
local extra={
 [2]={Name='F-16C',GroupName='Viper-2',UnitName='Viper-2-1',Type={level1=1},Position={x=1000,y=2000,z=8000},Heading=0,Pitch=0,Bank=0},
 [3]={Name='F-16C',GroupName='Viper-2',UnitName='Viper-2-2',Type={level1=1},Position={x=1050,y=2000,z=8040},Heading=0,Pitch=0,Bank=0},
 [4]={Name='AH-64',GroupName='Apache-1',UnitName='Apache-1-1',Type={level1=1,level2=2},Position={x=-6000,y=500,z=3000},Heading=0,Pitch=0,Bank=0},
}
LoGetWorldObjects=function() local r=base(); r[16777999]=nil; for k,v in pairs(extra) do r[k]=v end return r end
local byid=LoGetObjectById
LoGetObjectById=function(id) return extra[id] or byid(id) end
local oldFrame=W.frame
W.frame=function(n) for i=1,(n or 1) do for _,k in ipairs({2,3}) do local p=extra[k].Position; extra[k].Position={x=p.x+1,y=p.y,z=p.z} end; local q=extra[4].Position; extra[4].Position={x=q.x,y=q.y,z=q.z+0.5}; oldFrame(1) end end
local function press(ev) W.button(true,ev); W.frame(2); W.button(false,ev); W.frame(2) end
local function nrm(v) local n=math.sqrt(dot(v,v)); return {x=v.x/n,y=v.y/n,z=v.z/n} end
local o=W.obj.pos
W.cam={p={x=o.x-300,y=o.y+30,z=o.z+200},x=nrm({x=1,y=0,z=-0.5}),y={x=0,y=1,z=0},z={x=0,y=0,z=1}}
W.cam.z=cross(W.cam.x,W.cam.y)
W.frame(20)
local function aimAt(p) local c=W.cam.p; local d=nrm({x=p.x-c.x,y=p.y-c.y,z=p.z-c.z}); return math.deg(math.acos(math.max(-1,math.min(1,dot(d,W.cam.x))))) end
local function rollErr() local F=W.cam.x; local U=W.cam.y; local Ut=nrm({x=-F.x*F.y,y=1-F.y*F.y,z=-F.z*F.y}); return math.deg(math.acos(math.max(-1,math.min(1,dot(U,Ut))))) end
local function vcen() local a,b=extra[2].Position,extra[3].Position; return {x=(a.x+b.x)/2,y=(a.y+b.y)/2,z=(a.z+b.z)/2} end
press(5006); press(5007); W.frame(120)   -- seguimiento + nivelado (zoom auto siempre con seguimiento)
local P0={x=W.cam.p.x,y=W.cam.p.y,z=W.cam.p.z}
press(5008); W.frame(120)                -- camara en mano
check('C0. sigue al C-101 con todo activo', aimAt(W.obj.pos)<2, aimAt(W.obj.pos))
local fovs={}
local function hop(ev, name, tgt)
  local maxRoll, maxJump, prevF = 0, 0, W.fov
  local ff=W.fov
  press(ev)
  for i=1,180 do W.frame(1); maxRoll=math.max(maxRoll, rollErr()); maxJump=math.max(maxJump, math.abs(W.fov-prevF)); prevF=W.fov end
  local d={x=W.cam.p.x-P0.x,y=W.cam.p.y-P0.y,z=W.cam.p.z-P0.z}
  check(name..': apunta al grupo', aimAt(tgt())<2.5, string.format('%.2f',aimAt(tgt())))
  check(name..': alabeo acotado (solo el de la camara en mano)', maxRoll<0.6, string.format('%.2f',maxRoll))
  check(name..': la camara no se desplaza (solo vaiven)', math.sqrt(dot(d,d))<1.0, string.format('%.2f m',math.sqrt(dot(d,d))))
  check(name..': el FOV no salta', maxJump<1.0, string.format('max %.3f / fov %.1f -> %.1f',maxJump,ff,W.fov))
end
hop(5004,'H1 siguiente (Viper)', vcen)
hop(5004,'H2 siguiente (Apache)', function() return extra[4].Position end)
hop(5005,'H3 anterior (Viper)', vcen)
hop(5005,'H4 anterior (C-101)', function() return W.obj.pos end)
press(5008); W.frame(200)
local d={x=W.cam.p.x-P0.x,y=W.cam.p.y-P0.y,z=W.cam.p.z-P0.z}
check('C5. sin camara en mano vuelve a la posicion inicial (con la posicion leida a saltos de 6 cm)', math.sqrt(dot(d,d))<0.1, string.format('%.4f m',math.sqrt(dot(d,d))))
check('C6. nivelado al final', rollErr()<0.2, rollErr())

-- E1: durante el salto la camara en mano se apaga y vuelve sola despues
press(5008); W.frame(120)
press(5004); local minAmp=1e9
local Pr=nil
for i=1,40 do W.frame(1) end
-- E2: DCS mueve la camara 50 m (cambio de avion externo) con la camara en mano activa
W.frame(200)
local c=W.cam; W.cam={p={x=c.p.x+50,y=c.p.y,z=c.p.z},x=c.x,y=c.y,z=c.z}
local P1={x=W.cam.p.x,y=W.cam.p.y,z=W.cam.p.z}
W.frame(2); press(5008); W.frame(200)
local dd={x=W.cam.p.x-P1.x,y=W.cam.p.y-P1.y,z=W.cam.p.z-P1.z}
check('E2. tras un salto externo de la camara, al apagar la camara en mano no queda desplazada (<0.25 m)', math.sqrt(dot(dd,dd))<0.25, string.format('%.3f m',math.sqrt(dot(dd,dd))))
local el=slurp(DIR..'Logs/Camera6DOF_Export.log')
check('C7. sin errores', not el:find('ERROR') and not slurp(DIR..'Logs/Camera6DOF_Hook.log'):find('ERROR'), el:match('ERROR[^\n]*'))
""")
shutil.rmtree(DIR,ignore_errors=True)
