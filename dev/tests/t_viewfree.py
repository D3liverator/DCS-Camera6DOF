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
-- v0.3.57: F11 del mod = "F11 Jump to free camera" (iCommandViewFreeJump), no "Airport free camera"; modificadores 'reformers'
local CFG = "return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, views={ f2={src='JOY_BTN6'}, object={src='JOY_BTN7'}, free={src='JOY_BTN8'} } }"
local function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
writeFile(DIR..'Config/Camera6DOF.lua',CFG)
local W=newWorld(); W.freecam()
package.loaded['Input.Data']={ loadDeviceProfileFromFile=function(file,name,folder)
  if folder:find('Aircrafts/Default/keyboard',1,true) then return { keyCommands={
    {name='F2 View own aircraft',down=21,combos={{key='F2',reformers={'LCtrl'}}}},
    {name='F2 Aircraft view',down=8,combos={{key='F2'}}},
    {name='Object local camera',down=1708,combos={{key='F2',reformers={'RCtrl'}}}},
    {name='F11 Airport free camera',down=16,combos={{key='F11'}}},
    {name='F11 Jump to free camera',down=158,combos={{key='F11',reformers={'LCtrl'}}}} }, axisCommands={} } end
  return nil,'no file' end }
local I=package.loaded['Input']; local old=I.getEnvTable
I.getEnvTable=function() local t=old(); t.Actions.iCommandViewFreeJump=158; t.Actions.iCommandViewFree=16; return t end
W.frame(30)
local function press(ev) W.button(true,ev); W.frame(2); W.button(false,ev); W.frame(2) end
local function codes() local r={} for _,c in ipairs(W.cmds) do r[#r+1]=c.c end return table.concat(r,',') end
-- v0.9.0: fuera de F11, los botones de F2 y de la vista de objeto entran en F11 (con la vista de avion), no usan las vistas de DCS
W.leave(); W.frame(5)
W.cmds={}; press(5006); check('J1. fuera de F11, boton F2 -> 158 (entra en F11 para la vista de avion)', codes()=='158', codes())
W.frame(200)
W.cmds={}; press(5007); check('J2. boton Ctrl der+F2 -> 158 igual', codes()=='158', codes())
W.frame(200)
W.cmds={}; press(5008); check('J3. boton F11 -> 158 (Jump to free camera), no 16 (aeropuerto)', codes()=='158', codes())
local cl=slurp(DIR..'Logs/Camera6DOF_Commands.log')
check('J1b. la busqueda de comandos sigue leyendo los reformers (F2 = 8, no Ctrl+F2 = 21)', cl:find('f2=8 object=1708',1,true)~=nil, cl:match('vistas resueltas[^\n]*'))
check('J4. el log lo explica', cl:find('iCommandViewFreeJump = 158',1,true)~=nil and cl:find('free=158',1,true)~=nil, cl:sub(-500))
check('J5. sin errores', not slurp(DIR..'Logs/Camera6DOF_Export.log'):find('ERROR') and not slurp(DIR..'Logs/Camera6DOF_Hook.log'):find('ERROR'), '')
""")
shutil.rmtree(DIR,ignore_errors=True)
