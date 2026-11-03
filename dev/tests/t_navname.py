# v0.7.3: avion siguiente / anterior en F2 con grupos sin el patron Prefijo-N ("#1 - No1"): orden natural de los nombres, pulsando F2 hasta llegar; el avion de la vista es el que mira la camara
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile
from lupa.lua51 import LuaRuntime
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
DIR = tempfile.mkdtemp(prefix='dcs_nav_') + '/'
for sub in ('Scripts/Hooks', 'Scripts/Camera6DOF', 'Logs', 'Config'): os.makedirs(DIR + sub, exist_ok=True)
for rel in ('Scripts/Hooks/Camera6DOF-hook.lua', 'Scripts/Camera6DOF/shared.lua', 'Scripts/Camera6DOF/export.lua', 'Scripts/Camera6DOF/link.lua','Scripts/Camera6DOF/vec.lua','Scripts/Camera6DOF/views.lua','Scripts/Camera6DOF/transition.lua','Scripts/Camera6DOF/freecam.lua','Scripts/Camera6DOF/director.lua','Scripts/Camera6DOF/recorder.lua','Scripts/Camera6DOF/chase.lua', 'Scripts/Camera6DOF/motion.lua','Scripts/Camera6DOF/hook_input.lua','Scripts/Camera6DOF/hook_instance.lua','Scripts/Camera6DOF/hook_zoom.lua','Scripts/Camera6DOF/hook_viewcmd.lua','Scripts/Camera6DOF/hook_remote.lua','Scripts/Camera6DOF/bm_files.lua','Scripts/Camera6DOF/bm_world.lua','Scripts/Camera6DOF/bm_nav.lua','Scripts/Camera6DOF/bm_track.lua','Scripts/Camera6DOF/bm_groups.lua',
            'Scripts/Camera6DOF/bookmarks.lua', 'Scripts/Camera6DOF/switch_instance.ps1'):
    shutil.copy(SRC + rel, DIR + rel)
lua = LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR = DIR
lua.globals().PYMK = lambda p: (os.makedirs(p, exist_ok=True), True)[1]
T = os.path.dirname(os.path.abspath(__file__))
lua.execute(open(T + '/harness_net.lua').read()); lua.execute(open(T + '/harness_bm.lua').read())
lua.execute(r"""
local function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
cfgfile("return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, external_views=true, "..
  "views={ codes={ f2=8, object=1708, free=158 }, aircraft_gap=0.1, aircraft_max=60 }, view_transition={duration=0} }")
local W=newWorld(); W.obj.vel={x=0,y=0,z=0}; W.obj.dh=0
local o=W.obj.pos
local P={ A={x=o.x,y=o.y,z=o.z}, B={x=o.x,y=o.y,z=o.z+2000}, C={x=o.x,y=o.y,z=o.z+4000}, D={x=o.x,y=o.y,z=o.z+6000}, E={x=o.x,y=o.y,z=o.z+15} }
local G={ A='#1 - No1', B='#2 - No2umf', C='#3 - TestmeIf', D='#10 - Diez', E='#3 - TestmeIf' }
local ID={ A=101, B=102, C=103, D=104, E=105 }
local function world() local r={}
  for k,p in pairs(P) do r[ID[k]]={Name='A-10A',GroupName=G[k],UnitName=G[k]..'-'..k,Type={level1=1,level2=1},Position=p,Heading=0,Pitch=0,Bank=0,
    PositionAsMatrix={x={x=1,y=0,z=0},y={x=0,y=1,z=0},z={x=0,y=0,z=1},p=p}} end
  return r end
W.env.LoGetWorldObjects=world; LoGetWorldObjects=world
W.env.LoGetObjectById=function(id) return world()[id] end; LoGetObjectById=W.env.LoGetObjectById
-- F2 de DCS: cada pulsacion del comando 8 pasa al avion siguiente en el orden de DCS (A, C, D, B, E)
local ORDER={'A','C','D','B','E'}
local cur=1
local function camOn(k) local p=P[k]; W.cam={p={x=p.x-40,y=p.y,z=p.z},x={x=1,y=0,z=0},y={x=0,y=1,z=0},z={x=0,y=0,z=1}} end
local presses=0
W.env.LoSetCommand=function(c) W.cmds[#W.cmds+1]={c=c}; if c==8 then presses=presses+1; cur=cur%#ORDER+1; camOn(ORDER[cur]) end end
camOn('A'); W.frame(30)
-- v0.9.0: el hook ya no usa este cambio de avion pulsando F2 (la F2 de DCS se dejo de usar); se prueba la orden de Export directamente
local function send(f) W.env.Camera6DOF_BM(f=='aircraft_next' and 'acnext' or 'acprev','any','',0,0,8,0.1,0,60,0) end
presses=0; send('aircraft_next'); W.frame(120)
check('A1. siguiente desde #1 (con #3 en formacion a 15 m): llega a #2 aunque DCS pase antes por otros', ORDER[cur]=='B' and presses==3, ORDER[cur]..' '..presses)
presses=0; send('aircraft_prev'); W.frame(120)
check('A2. anterior desde #2: vuelve a #1 dando la vuelta al orden de DCS', ORDER[cur]=='A', ORDER[cur]..' '..presses)
presses=0; send('aircraft_prev'); W.frame(200)
check('A3. anterior desde #1: da la vuelta al ultimo en orden natural (#10, no #3)', ORDER[cur]=='D', ORDER[cur]..' '..presses)
presses=0; send('aircraft_next'); W.frame(200)
check('A4. siguiente desde #10: vuelve al primero (#1)', ORDER[cur]=='A', ORDER[cur]..' '..presses)
local e=slurp(DIR..'Logs/Camera6DOF_Export.log')
check('A5. el log anota la navegacion por nombres', e:find('orden de los nombres',1,true)~=nil and e:find('llegado a #2 - No2umf',1,true)~=nil, e:match('[^\n]*orden de los nombres[^\n]*'))
check('A6. sin errores', not e:find('ERROR'))
""")
shutil.rmtree(DIR, ignore_errors=True)
