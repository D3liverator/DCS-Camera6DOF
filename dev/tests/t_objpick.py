# v0.6.7: durante la transicion hacia la vista de objeto no se vuelve a elegir el objeto de la camara (antes cogia objetos del camino)
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile
from lupa.lua51 import LuaRuntime
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
DIR = tempfile.mkdtemp(prefix='dcs_shift_') + '/'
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
local function dist(a,b) local d={x=a.x-b.x,y=a.y-b.y,z=a.z-b.z}; return math.sqrt(dot(d,d)) end
cfgfile("return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, external_views=true, "..
  "external_min_distance=12, bookmarks={duration=1}, view_transition={duration=3, duration_long=3, max_distance=20000} }")
local W=newWorld(); W.obj.vel={x=0,y=0,z=0}; W.obj.dh=0; W.obj.b=0; W.obj.p=0; W.obj.h=0
local o=W.obj.pos
local base=W.env.LoGetWorldObjects
-- un vehiculo a mitad de camino entre la camara libre y el avion
local M={x=o.x+1000,y=o.y+60,z=o.z}
local function world() local r=base(); r[16777999]=nil; r[16779264]={Name='Camino',Type={level1=2},Position=M,Heading=0,Pitch=0,Bank=0}; return r end
W.env.LoGetWorldObjects=world; LoGetWorldObjects=world
local byid=W.env.LoGetObjectById
W.env.LoGetObjectById=function(id) if id==16779264 then return world()[id] end return byid(id) end; LoGetObjectById=W.env.LoGetObjectById
local F0,U0={x=-1,y=0,z=0},{x=0,y=1,z=0}
W.freecam(); W.cam={p={x=o.x+2000,y=o.y+100,z=o.z},x=F0,y=U0,z=cross(F0,U0)}; W.frame(60)
W.env.Camera6DOF_BM('view','object','',0,0,1708)
W.leave(); W.objcam()
W.cam={p={x=o.x+30,y=o.y+10,z=o.z},x=F0,y=U0,z=cross(F0,U0)}; W.attach()
local passed=false
for i=1,400 do W.frame(1); if dist(W.cam.p,M)<200 then passed=true end end
local e=slurp(DIR..'Logs/Camera6DOF_Export.log')
local last
for id in e:gmatch('objeto de la camara = [^\n]-%(id (%d+)%)') do last=id end
check('O1. la transicion pasa junto al otro objeto', passed and e:find('free -> object',1,true)~=nil, tostring(passed))
check('O2. no se elige el objeto del camino', not e:find('Camino',1,true), e:match('[^\n]*Camino[^\n]*'))
check('O3. al llegar el objeto de la camara es el avion', last=='16777472', tostring(last))
check('O4. sin errores', not e:find('ERROR'))
""")
shutil.rmtree(DIR, ignore_errors=True)
