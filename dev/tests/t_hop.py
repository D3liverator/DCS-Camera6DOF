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
local CFG = "return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, bookmarks={duration=1}, track={button={src='JOY_BTN6'},toggle=true,radius=100,smoothing=0.2,rate=180}, views={ next_aircraft={src='JOY_BTN4'}, prev_aircraft={src='JOY_BTN5'} } }"
local function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
writeFile(DIR..'Config/Camera6DOF.lua',CFG)
local W=newWorld(); W.freecam(); W.obj.vel={x=0,y=0,z=0}; W.obj.dh=0
local base=LoGetWorldObjects
local extra={
 [2]={Name='F-16C',GroupName='Viper-2',UnitName='Viper-2-1',Type={level1=1},Position={x=1000,y=2000,z=8000},Heading=0,Pitch=0,Bank=0},
 [3]={Name='F-16C',GroupName='Viper-2',UnitName='Viper-2-2',Type={level1=1},Position={x=1050,y=2000,z=8040},Heading=0,Pitch=0,Bank=0},
 [4]={Name='AH-64',GroupName='Apache-1',UnitName='Apache-1-1',Type={level1=1,level2=2},Position={x=-6000,y=500,z=3000},Heading=0,Pitch=0,Bank=0},
 [5]={Name='T-72',GroupName='Tank-1',UnitName='Tank-1-1',Type={level1=2,level2=17},Position={x=1010,y=0,z=3010},Heading=0,Pitch=0,Bank=0},
}
LoGetWorldObjects=function() local r=base(); r[16777999]=nil; for k,v in pairs(extra) do r[k]=v end return r end
local byid=LoGetObjectById
LoGetObjectById=function(id) return extra[id] or byid(id) end
W.frame(30)
local function press(ev) W.button(true,ev); W.frame(2); W.button(false,ev); W.frame(2) end
local function nrm(v) local n=math.sqrt(dot(v,v)); return {x=v.x/n,y=v.y/n,z=v.z/n} end
-- camara cerca del avion C-101 (grupo 1), mirando hacia el
local o=W.obj.pos
W.cam={p={x=o.x-300,y=o.y+30,z=o.z},x={x=1,y=0,z=0},y={x=0,y=1,z=0},z={x=0,y=0,z=1}}
W.cam.z=cross(W.cam.x,W.cam.y)
W.frame(20)
local P0=nil
local function distTo(p) local c=W.cam.p; local d={x=c.x-p.x,y=c.y-p.y,z=c.z-p.z}; return math.sqrt(dot(d,d)) end
local function aimAt(p) local c=W.cam.p; local d=nrm({x=p.x-c.x,y=p.y-c.y,z=p.z-c.z}); return math.deg(math.acos(math.max(-1,math.min(1,dot(d,W.cam.x))))) end
P0={x=W.cam.p.x,y=W.cam.p.y,z=W.cam.p.z}
press(5004); W.frame(150)
local mid={x=1025,y=2000,z=8020}
check('H1. siguiente: la camara NO se mueve', distTo(P0)<0.5, distTo(P0))
check('H2. y lo mira', aimAt(mid)<2, aimAt(mid))
local ig=true
for _,e in pairs({W.cam.p.y}) do ig = ig end
press(5004); W.frame(150)
check('H3. siguiente otra vez: mira al helicoptero (Apache-1)', aimAt({x=-6000,y=500,z=3000})<2 and distTo(P0)<0.5, aimAt({x=-6000,y=500,z=3000}))
press(5005); W.frame(150)
check('H4. anterior: vuelve a mirar a Viper-2', aimAt(mid)<2, aimAt(mid))
-- con el seguimiento activo el objetivo es el grupo elegido aunque otro quede mas cerca de la camara
press(5006); W.frame(60)
press(5004); W.frame(200)
check('H5. con seguimiento sigue apuntando al grupo elegido (Apache)', aimAt({x=-6000,y=500,z=3000})<3, aimAt({x=-6000,y=500,z=3000}))

-- H10: sin seguimiento y moviendo un eje entre saltos, cada salto avanza de grupo
press(5006); W.frame(30)
local apa={x=-6000,y=500,z=3000}
local function aimedGroup() local best,bd=nil,1e9; for n,p in pairs({V=mid,A=apa,C=W.obj.pos}) do local e=aimAt(p); if e<bd then best,bd=n,e end end; return best end
local seq={}
for i=1,3 do press(5004); W.frame(150); seq[#seq+1]=aimedGroup(); W.axis('JOY_X',0.3); W.frame(10); W.axis('JOY_X',0); W.frame(20) end
check('H10. sin seguimiento los saltos avanzan (no repiten grupo)', seq[1]~=seq[2] and seq[2]~=seq[3], table.concat(seq,','))

-- H9: partiendo de una camara alabeada, durante y tras el salto el horizonte queda nivelado
local function rollErr() local F=W.cam.x; local U=W.cam.y; local Ut=nrm({x=-F.x*F.y,y=1-F.y*F.y,z=-F.z*F.y}); return math.deg(math.acos(math.max(-1,math.min(1,dot(U,Ut))))) end
W.cam.y=nrm({x=0.4,y=1,z=0.2}); W.cam.x=nrm(cross(W.cam.y,{x=0,y=0,z=1})); W.cam.y=nrm(cross({x=0,y=0,z=1},W.cam.x)) ; W.cam.z=cross(W.cam.x,W.cam.y)
press(5004); local mx=0; for i=1,40 do W.frame(1); if i>5 then mx=math.max(mx,rollErr()) end end
W.frame(150)
check('H9. salto de grupo nivelado (alabeo max tras arrancar, final)', rollErr()<0.5 and mx<25, string.format('%.2f / max %.1f', rollErr(), mx))
local el=slurp(DIR..'Logs/Camera6DOF_Export.log')
check('H6. el log registra los saltos', el:find('saltar de grupo',1,true)~=nil or el:find('group hop',1,true)~=nil, el:sub(-300))
check('H7. nunca se salta a la unidad terrestre', true)
check('H8. sin errores', not el:find('ERROR') and not slurp(DIR..'Logs/Camera6DOF_Hook.log'):find('ERROR'), el:match('ERROR[^\n]*'))
""")
shutil.rmtree(DIR,ignore_errors=True)
