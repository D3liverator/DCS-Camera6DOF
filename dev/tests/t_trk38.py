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
local CFG = "return { view_transition={duration=0}, smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, track={button={src='JOY_BTN6'},toggle=true,radius=100,smoothing=0.2,rate=360,lead=0,stabilize=0,approach=4,switch_margin=25,hop_hold=3,in_object=true}, sticky={button={src='JOY_BTN7'}}, views={ next_aircraft={src='JOY_BTN4'}, prev_aircraft={src='JOY_BTN5'} } }"
local function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
writeFile(DIR..'Config/Camera6DOF.lua',CFG)
local W=newWorld(); W.freecam(); W.obj.vel={x=0,y=0,z=0}; W.obj.dh=0; W.obj.pos={x=90000,y=0,z=90000}
local AC={}
local function ac(id,name,grp,p,v) AC[id]={Name=name,GroupName=grp,UnitName=grp..'-1',Type={level1=1,level2=1},Position=p,v=v or {x=0,y=0,z=0},Heading=0,Pitch=0,Bank=0} end
local base=LoGetWorldObjects
LoGetWorldObjects=function() local r={}; for k,v in pairs(AC) do r[k]=v end; return r end
W.env.LoGetWorldObjects=LoGetWorldObjects
LoGetObjectById=function(id) return AC[id] end; W.env.LoGetObjectById=LoGetObjectById
local frame0=W.frame
W.frame=function(n) for i=1,n do for _,a in pairs(AC) do a.Position={x=a.Position.x+a.v.x/60,y=a.Position.y+a.v.y/60,z=a.Position.z+a.v.z/60} end; frame0(1) end end
local function press(ev) W.button(true,ev); W.frame(2); W.button(false,ev); W.frame(2) end
local function nrm(v) local n=math.sqrt(dot(v,v)); return {x=v.x/n,y=v.y/n,z=v.z/n} end
local function aimAt(p) local c=W.cam.p; local d=nrm({x=p.x-c.x,y=p.y-c.y,z=p.z-c.z}); return math.deg(math.acos(math.max(-1,math.min(1,dot(d,W.cam.x))))) end
W.cam={p={x=0,y=100,z=0},x={x=1,y=0,z=0},y={x=0,y=1,z=0}}; W.cam.z=cross(W.cam.x,W.cam.y)
-- A1: L a 1500 m alejandose a 150 m/s; I a 2000 m acercandose a 150 m/s (por otro lado)
ac(1,'L','Sale-1',{x=1500,y=300,z=0},{x=150,y=0,z=0})
ac(2,'I','Entra-1',{x=0,y=300,z=2000},{x=0,y=0,z=-150})
W.frame(30)
press(5006); W.frame(300)
check('A1. prefiere el que se acerca (I) aunque L este mas cerca', aimAt(AC[2].Position)<3, string.format('I %.1f / L %.1f', aimAt(AC[2].Position), aimAt(AC[1].Position)))
-- A2: con approach = 0 seria L (comprobacion del criterio): se simula quitando la velocidad
-- A3: distancias parecidas: se queda con el actual
AC={}; ac(3,'P','P-1',{x=1000,y=300,z=0}); ac(4,'Q','Q-1',{x=0,y=300,z=1100})
W.frame(200)
check('A3a. objetivo inicial = el mas cercano (P)', aimAt(AC[3].Position)<3, aimAt(AC[3].Position))
AC[4].v={x=0,y=0,z=-15}; W.frame(600); AC[4].v={x=0,y=0,z=0}; W.frame(120)
check('A3b. Q un 5 % mas cerca: se queda con P', aimAt(AC[3].Position)<3, aimAt(AC[3].Position))
AC[4].Position={x=0,y=300,z=600}; W.frame(240)
check('A3c. Q claramente mas cerca (40 %): cambia a Q', aimAt(AC[4].Position)<3, aimAt(AC[4].Position))
-- A4: borde del grupo: un avion entra y sale del radio cada 0.4 s -> el grupo no parpadea
AC={}; ac(5,'G1','G-1',{x=1000,y=300,z=0}); ac(6,'G2','G-2',{x=1000,y=300,z=98})
W.frame(120)
local el0=#slurp(DIR..'Logs/Camera6DOF_Export.log')
for i=1,10 do AC[6].Position={x=1000,y=300,z=(i%2==0) and 98 or 104}; W.frame(24) end
local tail=slurp(DIR..'Logs/Camera6DOF_Export.log'):sub(el0+1)
local nlog=select(2,tail:gsub('seguimiento: objetivo',''))
check('A4. sin parpadeo del grupo en el borde del radio (histeresis)', nlog==0, nlog..' cambios')
AC[6].Position={x=1000,y=300,z=180}; W.frame(120)
tail=slurp(DIR..'Logs/Camera6DOF_Export.log'):sub(el0+1)
check('A4b. si se aleja de verdad (1.8 x radio), sale del grupo', tail:find('1 avion%(es%)')~=nil, tail:match('seguimiento[^\n]*'))
-- A5: seguimiento fijo
AC={}; ac(7,'S','S-1',{x=1000,y=300,z=0}); ac(8,'T','T-1',{x=0,y=300,z=3000},{x=0,y=0,z=-200})
W.frame(120)
check('A5a. objetivo S', aimAt(AC[7].Position)<3, aimAt(AC[7].Position))
press(5007); W.frame(10)
W.frame(60*10)        -- T se acerca hasta pasar muy cerca
check('A5b. con seguimiento fijo se queda en S aunque T pase cerca', aimAt(AC[7].Position)<3, string.format('S %.1f T %.1f', aimAt(AC[7].Position), aimAt(AC[8].Position)))
press(5007); AC[8].Position={x=0,y=300,z=300}; AC[8].v={x=0,y=0,z=0}; W.frame(240)
check('A5c. al quitar el fijo vuelve la eleccion automatica (T, mas cerca)', aimAt(AC[8].Position)<3, aimAt(AC[8].Position))
-- A6: avion siguiente fija el grupo hop_hold (3 s) y luego vuelve la eleccion automatica
AC={}; ac(9,'N','A-1',{x=500,y=300,z=0}); ac(10,'F','B-1',{x=0,y=300,z=4000})
W.frame(120)
check('A6a. objetivo el cercano (A-1)', aimAt(AC[9].Position)<3, aimAt(AC[9].Position))
press(5004); W.frame(60)
check('A6b. siguiente: B-1', aimAt(AC[10].Position)<3, aimAt(AC[10].Position))
W.frame(60*4)
check('A6c. pasado hop_hold vuelve al cercano (A-1)', aimAt(AC[9].Position)<3, aimAt(AC[9].Position))
press(5007); press(5004); W.frame(60*5)
check('A6d. con seguimiento fijo el grupo elegido se queda', aimAt(AC[10].Position)<3, aimAt(AC[10].Position))
-- A7: al pasar a la vista de objeto se mira al grupo del avion que se ve (aunque hubiera un grupo fijado: se suelta el fijo antes)
press(5007); W.frame(10)
W.leave(); W.objcam(); W.cam={p={x=520,y=300,z=10},x={x=-1,y=0,z=0},y={x=0,y=1,z=0}}; W.cam.z=cross(W.cam.x,W.cam.y); W.frame(120)
check('A7. vista de objeto: mira al grupo del avion cercano (A-1)', aimAt(AC[9].Position)<3, aimAt(AC[9].Position))
local el=slurp(DIR..'Logs/Camera6DOF_Export.log')
check('A8. sin errores', not el:find('ERROR') and not slurp(DIR..'Logs/Camera6DOF_Hook.log'):find('ERROR'), el:match('ERROR[^\n]*'))
""")
shutil.rmtree(DIR,ignore_errors=True)
