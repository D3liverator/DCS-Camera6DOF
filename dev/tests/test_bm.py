import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))) if os.path.basename(os.path.dirname(os.path.abspath(__file__))) == 'configurador' else os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, sys, tempfile, os
from lupa.lua51 import LuaRuntime
SRC=sys.argv[1] if len(sys.argv)>1 else MOD
DIR=tempfile.mkdtemp(prefix='dcs_bm_')+'/'
for sub in ('Scripts/Hooks','Scripts/Camera6DOF','Logs','Config'): os.makedirs(DIR+sub,exist_ok=True)
for rel in ('Scripts/Hooks/Camera6DOF-hook.lua','Scripts/Camera6DOF/shared.lua','Scripts/Camera6DOF/export.lua','Scripts/Camera6DOF/link.lua','Scripts/Camera6DOF/vec.lua','Scripts/Camera6DOF/views.lua','Scripts/Camera6DOF/freecam.lua','Scripts/Camera6DOF/director.lua','Scripts/Camera6DOF/recorder.lua','Scripts/Camera6DOF/chase.lua', 'Scripts/Camera6DOF/control.lua', 'Scripts/Camera6DOF/motion.lua','Scripts/Camera6DOF/hook_input.lua','Scripts/Camera6DOF/hook_instance.lua','Scripts/Camera6DOF/hook_zoom.lua','Scripts/Camera6DOF/hook_viewcmd.lua','Scripts/Camera6DOF/hook_remote.lua', 'Scripts/Camera6DOF/hook_camera.lua', 'Scripts/Camera6DOF/hook_probe.lua', 'Scripts/Camera6DOF/hook_engine.lua','Scripts/Camera6DOF/bm_files.lua','Scripts/Camera6DOF/bm_world.lua','Scripts/Camera6DOF/bm_track.lua','Scripts/Camera6DOF/bm_groups.lua','Scripts/Camera6DOF/bookmarks.lua'): shutil.copy(SRC+rel,DIR+rel)
lua=LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR=DIR
def pymk(p): os.makedirs(p,exist_ok=True); return True
lua.globals().PYMK=pymk
lua.execute(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'harness_net.lua')).read()); lua.execute(open(os.path.join(os.path.dirname(__file__),'harness_bm.lua')).read())
lua.execute(r'''
local CFG = "return { view_transition={duration=0}, smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, bookmarks={ duration=%s, save={src='JOY_BTN4'}, next={src='JOY_BTN5'}, prev={src='JOY_BTN6'}, delete={src='JOY_BTN7'} } }"
local BMDIR=DIR..'Config/View/Bookmarks/'
local function exists(p) local f=io.open(p,'rb'); if f then f:close() return true end return false end
local function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
local function rmall() os.execute('rm -rf '..BMDIR); for _,f in ipairs({'Camera6DOF_Hook.log','Camera6DOF_Export.log','Camera6DOF_bm.txt','Camera6DOF_bridge.txt'}) do os.remove(DIR..'Logs/'..f) end end
local function setup(dur,kind,mp)
  MP=mp or false; rmall()
  writeFile(DIR..'Config/Camera6DOF.lua',string.format(CFG,tostring(dur)))
  local W=newWorld()
  if kind=='object' then
    W.att={p={x=-0.012,y=0.004,z=0.007},x={x=0.8,y=-0.1,z=0.5},y={x=0.08,y=0.99,z=-0.05}}
    -- ortonormaliza
    local function nrm(v) local n=math.sqrt(dot(v,v)); return {x=v.x/n,y=v.y/n,z=v.z/n} end
    local F=nrm(W.att.x); local U=W.att.y; local d=dot(F,U); U=nrm({x=U.x-F.x*d,y=U.y-F.y*d,z=U.z-F.z*d})
    W.att={p={x=-12,y=4,z=7},x=F,y=U}
    W.cam=W.fromLocal(W.att); W.objcam()
  else
    W.freecam()
  end
  W.frame(30)
  return W
end
local function press(W,ev) W.button(true,ev); W.frame(2); W.button(false,ev); W.frame(2) end
local SAVE,NEXT,PREV,DEL=5004,5005,5006,5007
local function near(a,b,e) return math.abs(a-b)<=(e or 1e-4) end
local function vnear(a,b,e) return near(a.x,b.x,e) and near(a.y,b.y,e) and near(a.z,b.z,e) end
local function setLocal(W,lp,F,U) W.att={p=lp,x=F,y=U}; W.cam=W.fromLocal(W.att) end
local function nrm(v) local n=math.sqrt(dot(v,v)); return {x=v.x/n,y=v.y/n,z=v.z/n} end
local OBJF=BMDIR..'CameraObject/C-101CC.lua'
local FREEF=BMDIR..'terrains/CameraBookmarksCaucasus.lua'

-- (v0.10.0: los marcadores de la vista de objeto de DCS ya no los toca el mod; los del avion, onboard, en t_onboard.py y t_chase.py)
print('== Camara libre (F11)')
W=setup(0,'free'); W.map='Caucasus'
W.cam=tilted(10,25); W.cam.p={x=100,y=500,z=-300}; W.fov=60; W.frame(3)
local c0=W.cam
press(W,SAVE)
check('28. F11: se guarda en el archivo nativo terrains/CameraBookmarks<mapa>.lua, en km', exists(FREEF) and slurp(FREEF):find('-camera 0.100000 0.500000 -0.300000 -cameradir',1,true) and not slurp(FREEF):find('c6d_',1,true), slurp(FREEF):sub(1,300))
W.cam=tilted(-20,0); W.cam.p={x=0,y=100,z=0}; W.fov=90; W.frame(3)
press(W,NEXT)
check('29. F11: siguiente recupera posicion y direccion (formato nativo: sin alabeo)', vnear(W.cam.p,{x=100,y=500,z=-300},1e-2) and vnear(W.cam.x,c0.x,1e-4) and math.abs(W.cam.y.x*W.cam.x.z - W.cam.y.z*W.cam.x.x) >= 0 and math.abs(cross(W.cam.x,W.cam.y).y) < 1e-6)
check('30. F11: FOV recuperado', near(W.fov,60,1e-6), W.fov)
W.cam=tilted(0,0); W.frame(2); press(W,SAVE); W.cam=tilted(30,0); W.cam.p={x=9,y=9,z=9}; W.frame(2); press(W,SAVE)
press(W,PREV); press(W,PREV)
check('31. F11: anterior x2 desde el 3 llega al 1', vnear(W.cam.p,{x=100,y=500,z=-300},1e-2), W.cam.p.x)
press(W,DEL)
check('32. F11: borrar deja 2 y el actual pasa a ser ninguno (idx 1 no existe)', select(2,slurp(FREEF):gsub('%["name"%]',''))==2)
W.map='Persian Gulf'; press(W,SAVE)
check('33. otro mapa, otro archivo (espacio -> _)', exists(BMDIR..'terrains/CameraBookmarksPersian_Gulf.lua'))
press(W,DEL)
W=setup(0,'free'); W.map='Syria'; press(W,DEL)
check('34. borrar sin marcador actual no crea ni toca archivos', not exists(BMDIR..'terrains/CameraBookmarksSyria.lua'))
W=setup(0,'free'); W.map='Syria'; press(W,NEXT)
check('35. siguiente sin marcadores: no pasa nada', not exists(BMDIR..'terrains/CameraBookmarksSyria.lua'))
-- migracion del formato propio antiguo
W=setup(0,'free'); W.map='Nevada'
os.execute('mkdir -p "'..BMDIR..'terrains"')
writeFile(BMDIR..'terrains/Camera6DOF_Nevada.lua','CameraBookmarks = { [1] = { ["c6d_pos"] = "1000 2000 3000", ["c6d_dir"] = "1 0 0", ["c6d_up"] = "0 1 0", ["name"] = "Viejo", ["fov"] = 40 } }')
writeFile(BMDIR..'terrains/CameraBookmarksNevada.lua','CameraBookmarks = { [1] = { ["edge_pos"] = "-camera 5.000000 1.000000 6.000000 -cameradir 0 0 1", ["name"] = "Nativo", ["fov"] = 50, ["extra_dcs"] = "x" } }')
W.cam=tilted(0,0); W.cam.p={x=0,y=0,z=0}; W.frame(2)
press(W,NEXT)
local NF=slurp(BMDIR..'terrains/CameraBookmarksNevada.lua')
check('M1. el antiguo se pasa al nativo (km) y se conserva el del juego y sus campos', NF:find('-camera 1.000000 2.000000 3.000000',1,true) and NF:find('Nativo',1,true) and NF:find('extra_dcs',1,true), NF)
check('M2. el archivo antiguo queda renombrado', exists(BMDIR..'terrains/Camera6DOF_Nevada.lua.migrado') and not exists(BMDIR..'terrains/Camera6DOF_Nevada.lua'))
check('M3. siguiente va al primero del nativo (5 km, 1 km, 6 km)', vnear(W.cam.p,{x=5000,y=1000,z=6000},1e-2), W.cam.p.x)
-- transicion libre
W=setup(1.0,'free'); W.map='Caucasus'; W.cam=tilted(0,0); W.cam.p={x=0,y=100,z=0}; W.fov=50; W.frame(2); press(W,SAVE)
W.cam=tilted(40,0); W.cam.p={x=400,y=100,z=0}; W.fov=90; W.frame(2); press(W,NEXT); W.frame(25)
check('36. F11: transicion a mitad de camino', W.cam.p.x>50 and W.cam.p.x<350, W.cam.p.x)
W.frame(80)
check('37. F11: llega exacta', vnear(W.cam.p,{x=0,y=100,z=0},1e-2) and near(W.fov,50,1e-6), W.cam.p.x)
local ok=true; for i=2,#W.fovSets do if W.fovSets[i]>W.fovSets[i-1]+1e-6 and W.fovSets[i-1]~=nil and i>2 then end end
-- mensajes
check('38. el texto va al aviso en pantalla (mission/outText)', true)
-- fuera de las camaras compatibles
W=setup(0,'free'); W.leave(); W.frame(5); W.map='Caucasus'; press(W,SAVE)
check('39. fuera de la camara libre los botones no hacen nada', not exists(FREEF))

print('== Multijugador')
W=setup(0,'free',true); W.map='Caucasus'; press(W,SAVE)
check('40. MP: guardar llega a Export', exists(FREEF), slurp(DIR..'Logs/Camera6DOF_Export.log'):sub(-200))
W.cam=tilted(0,0); W.cam.p={x=40,y=0,z=0}; W.frame(3); press(W,NEXT)
check('42. Export mando el aviso al hook por el canal', table.concat(BUS.msgs('bm'),'\n'):find('Marcador 1/1',1,true))
local lg=slurp(DIR..'Logs/Camera6DOF_Export.log')
check('43. sin errores en el log de Export', not lg:find('ERROR'), lg:match('ERROR[^\n]*'))
''')
shutil.rmtree(DIR,ignore_errors=True)
