import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))) if os.path.basename(os.path.dirname(os.path.abspath(__file__))) == 'configurador' else os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, sys, tempfile, os
from lupa.lua51 import LuaRuntime
SRC=sys.argv[1] if len(sys.argv)>1 else MOD
DIR=tempfile.mkdtemp(prefix='dcs_bm_')+'/'
for sub in ('Scripts/Hooks','Scripts/Camera6DOF','Logs','Config'): os.makedirs(DIR+sub,exist_ok=True)
for rel in ('Scripts/Hooks/Camera6DOF-hook.lua','Scripts/Camera6DOF/shared.lua','Scripts/Camera6DOF/export.lua','Scripts/Camera6DOF/link.lua','Scripts/Camera6DOF/vec.lua','Scripts/Camera6DOF/views.lua','Scripts/Camera6DOF/transition.lua','Scripts/Camera6DOF/freecam.lua','Scripts/Camera6DOF/director.lua','Scripts/Camera6DOF/recorder.lua','Scripts/Camera6DOF/chase.lua','Scripts/Camera6DOF/hook_input.lua','Scripts/Camera6DOF/hook_instance.lua','Scripts/Camera6DOF/hook_zoom.lua','Scripts/Camera6DOF/hook_viewcmd.lua','Scripts/Camera6DOF/hook_remote.lua','Scripts/Camera6DOF/bm_files.lua','Scripts/Camera6DOF/bm_world.lua','Scripts/Camera6DOF/bm_nav.lua','Scripts/Camera6DOF/bm_track.lua','Scripts/Camera6DOF/bm_groups.lua','Scripts/Camera6DOF/bookmarks.lua','Scripts/Camera6DOF/switch_instance.ps1'): shutil.copy(SRC+rel,DIR+rel)
lua=LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR=DIR
def pymk(p): os.makedirs(p,exist_ok=True); return True
lua.globals().PYMK=pymk
lua.execute(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'harness_net.lua')).read()); lua.execute(open(os.path.join(os.path.dirname(__file__),'harness_bm.lua')).read())
lua.execute(r"""
local CFG = "return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, views={ f2={src='JOY_BTN6'}, object={src='JOY_BTN7'}, free={src='JOY_BTN8'}, next_aircraft={src='JOY_BTN4'}, prev_aircraft={src='JOY_BTN5'}, aircraft_gap=0.4 } }"
local function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
writeFile(DIR..'Config/Camera6DOF.lua',CFG)
local W=newWorld(); W.freecam()
package.loaded['Input.Data']={ loadDeviceProfileFromFile=function(file,name,folder)
  if folder:find('Aircrafts/Default/keyboard',1,true) then return { keyCommands={
    {name='View F2',down=11,combos={{key='F2'}}}, {name='Object local',down=12,combos={{key='F2',reqModifiers={'RCtrl'}}}},
    {name='Free',down=13,combos={{key='F11'}}}, {name='Fly F3',down=14,combos={{key='F3'}}} }, axisCommands={} } end
  return nil,'no file' end }
local I=package.loaded['Input']; local old=I.getEnvTable
I.getEnvTable=function() local t=old(); t.Actions.iCommandViewNextAircraft=300; t.Actions.iCommandViewPrevAircraft=301; t.Actions.iCommandViewNextBookmark=1895; return t end
W.frame(30)
local function press(ev) W.button(true,ev); W.frame(2); W.button(false,ev); W.frame(2) end
local function codes() local r={} for _,c in ipairs(W.cmds) do r[#r+1]=c.c end return table.concat(r,',') end
W.cmds={}; press(5006); check('V1. boton F2 -> comando 11', codes():find('11',1,true)~=nil, codes())
W.cmds={}; press(5007); check('V2. boton Ctrl der+F2 -> comando 12', codes()=='12', codes())
W.cmds={}; press(5008); check('V3. boton F11 -> comando 13', codes()=='13', codes())
local cl=slurp(DIR..'Logs/Camera6DOF_Commands.log')
check('V4. log de comandos con resolucion', cl:find('vistas resueltas: f2=11 object=12 free=13 aircraft_next=300 aircraft_prev=301',1,true)~=nil, cl:sub(-400))
W.leave(); W.frame(10); W.cmds={}; press(5004); W.frame(10)
check('V5. avion siguiente pulsa el comando 300 (o avisa)', codes():find('300',1,true)~=nil or slurp(DIR..'Logs/Camera6DOF_Export.log'):find('navegacion'), codes())
local el=slurp(DIR..'Logs/Camera6DOF_Export.log')
check('V6. sin errores en Export/hook', not el:find('ERROR') and not slurp(DIR..'Logs/Camera6DOF_Hook.log'):find('ERROR'), el:match('ERROR[^\n]*'))
print("HOOK:", slurp(DIR.."Logs/Camera6DOF_Hook.log"):sub(-1500)); print("CMD:", slurp(DIR.."Logs/Camera6DOF_Commands.log"):sub(-1500))
""")
shutil.rmtree(DIR,ignore_errors=True)
