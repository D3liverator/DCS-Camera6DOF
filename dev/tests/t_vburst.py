# v0.6.7: varias ordenes remotas de cambio de vista casi a la vez (acumuladas en el puerto o pulsaciones repetidas): solo se
# ejecuta la primera; separadas por mas de 0.35 s se ejecutan todas
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile
from lupa.lua51 import LuaRuntime
SRC=sys.argv[1] if len(sys.argv)>1 else MOD
DIR=tempfile.mkdtemp(prefix='dcs_vb_')+'/'
for sub in ('Scripts/Hooks','Scripts/Camera6DOF','Logs','Config','Config/View/Bookmarks/terrains'): os.makedirs(DIR+sub,exist_ok=True)
for rel in ('Scripts/Hooks/Camera6DOF-hook.lua','Scripts/Camera6DOF/shared.lua','Scripts/Camera6DOF/export.lua','Scripts/Camera6DOF/link.lua','Scripts/Camera6DOF/vec.lua','Scripts/Camera6DOF/views.lua','Scripts/Camera6DOF/freecam.lua','Scripts/Camera6DOF/director.lua','Scripts/Camera6DOF/recorder.lua','Scripts/Camera6DOF/chase.lua', 'Scripts/Camera6DOF/control.lua', 'Scripts/Camera6DOF/motion.lua','Scripts/Camera6DOF/hook_input.lua','Scripts/Camera6DOF/hook_instance.lua','Scripts/Camera6DOF/hook_zoom.lua','Scripts/Camera6DOF/hook_viewcmd.lua','Scripts/Camera6DOF/hook_remote.lua', 'Scripts/Camera6DOF/hook_camera.lua', 'Scripts/Camera6DOF/hook_probe.lua', 'Scripts/Camera6DOF/hook_engine.lua','Scripts/Camera6DOF/bm_files.lua','Scripts/Camera6DOF/bm_world.lua','Scripts/Camera6DOF/bm_track.lua','Scripts/Camera6DOF/bm_groups.lua','Scripts/Camera6DOF/bookmarks.lua','Scripts/Camera6DOF/switch_instance.ps1'): shutil.copy(SRC+rel,DIR+rel)
lua=LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR=DIR
def pymk(p): os.makedirs(p,exist_ok=True); return True
lua.globals().PYMK=pymk
lua.execute(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'harness_net.lua')).read()); lua.execute(open(os.path.join(os.path.dirname(__file__),'harness_bm.lua')).read())
lua.execute(r"""
local CFG = "return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, external_views=true, bookmarks={ duration=1 }, views={ codes={free=158, f2=8, object=1708} }, view_transition={duration=0} }"
local function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
writeFile(DIR..'Config/Camera6DOF.lua',CFG)
-- v0.9.0: fuera de F11 (la F2 y la vista de objeto de DCS ya no se usan): las ordenes de vista entran en F11 (158)
local W=newWorld(); W.frame(20)
local function send(cmd) BUS.send(47713, string.format('C6R1 %d %s', os.time()*1000, cmd)) end
local function count(c) local n=0; for _,x in ipairs(W.cmds) do if x.c==c then n=n+1 end end; return n end
W.cmds={}
send('view_free tap'); send('view_free tap'); send('view_f2 tap'); send('view_free tap'); W.frame(30)
check('B1. cuatro ordenes de vista en el mismo fotograma: solo la primera', count(158)==1, count(158))
W.cmds={}
send('view_free tap'); W.frame(30); send('view_free tap'); W.frame(30)
check('B2. separadas 0.5 s: las dos', count(158)==2, count(158))
W.cmds={}
send('view_free tap'); send('level tap'); W.frame(30)
local hl=slurp(DIR..'Logs/Camera6DOF_Hook.log')
check('B3. otras funciones no cuentan como cambio de vista', count(158)==1 and hl:find('nivelado con el horizonte %-> ACTIVADO')~=nil, hl:sub(-300))
check('B4. el log anota las ordenes ignoradas', hl:find('ignorada (llego',1,true)~=nil, hl:match('[^\n]*ignorada[^\n]*'))
""")
shutil.rmtree(DIR,ignore_errors=True)
