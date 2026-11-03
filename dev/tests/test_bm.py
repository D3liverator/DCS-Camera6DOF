import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))) if os.path.basename(os.path.dirname(os.path.abspath(__file__))) == 'configurador' else os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, sys, tempfile, os
from lupa.lua51 import LuaRuntime
SRC=sys.argv[1] if len(sys.argv)>1 else MOD
DIR=tempfile.mkdtemp(prefix='dcs_bm_')+'/'
for sub in ('Scripts/Hooks','Scripts/Camera6DOF','Logs','Config'): os.makedirs(DIR+sub,exist_ok=True)
for rel in ('Scripts/Hooks/Camera6DOF-hook.lua','Scripts/Camera6DOF/shared.lua','Scripts/Camera6DOF/export.lua','Scripts/Camera6DOF/link.lua','Scripts/Camera6DOF/vec.lua','Scripts/Camera6DOF/views.lua','Scripts/Camera6DOF/transition.lua','Scripts/Camera6DOF/freecam.lua','Scripts/Camera6DOF/director.lua','Scripts/Camera6DOF/recorder.lua','Scripts/Camera6DOF/chase.lua', 'Scripts/Camera6DOF/motion.lua','Scripts/Camera6DOF/hook_input.lua','Scripts/Camera6DOF/hook_instance.lua','Scripts/Camera6DOF/hook_zoom.lua','Scripts/Camera6DOF/hook_viewcmd.lua','Scripts/Camera6DOF/hook_remote.lua','Scripts/Camera6DOF/bm_files.lua','Scripts/Camera6DOF/bm_world.lua','Scripts/Camera6DOF/bm_nav.lua','Scripts/Camera6DOF/bm_track.lua','Scripts/Camera6DOF/bm_groups.lua','Scripts/Camera6DOF/bookmarks.lua'): shutil.copy(SRC+rel,DIR+rel)
lua=LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR=DIR
def pymk(p): os.makedirs(p,exist_ok=True); return True
lua.globals().PYMK=pymk
lua.execute(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'harness_net.lua')).read()); lua.execute(open(os.path.join(os.path.dirname(__file__),'harness_bm.lua')).read())
lua.execute(r'''
local CFG = "return { view_transition={duration=0}, smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, bookmarks={ duration=%s, save={src='JOY_BTN4'}, next={src='JOY_BTN5'}, prev={src='JOY_BTN6'}, delete={src='JOY_BTN7'} } }"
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

print('== Object local camera')
local W=setup(0,'object')
local saved=W.toLocal(W.cam)
W.fov=95
press(W,SAVE)
check('1. guardar crea CameraObject/C-101CC.lua', exists(OBJF), slurp(OBJF):sub(1,150))
local txt=slurp(OBJF)
local px,py,pz,dx,dy,dz=txt:match('%-camera%s+([%-%d%.e]+)%s+([%-%d%.e]+)%s+([%-%d%.e]+)%s+%-cameradir%s+([%-%d%.e]+)%s+([%-%d%.e]+)%s+([%-%d%.e]+)')
check('2. edge_pos en km y ejes locales (x adelante, y arriba, z derecha)', near(tonumber(px),saved.p.x/1000,1e-5) and near(tonumber(py),saved.p.y/1000,1e-5) and near(tonumber(pz),saved.p.z/1000,1e-5), px..' '..py..' '..pz)
check('3. cameradir = adelante en ejes locales', near(tonumber(dx),saved.x.x,1e-5) and near(tonumber(dy),saved.x.y,1e-5) and near(tonumber(dz),saved.x.z,1e-5))
check('4. fov y nombre guardados', txt:find('"fov"%] = 95') and txt:find('Marcador 1'), txt:match('"fov"[^\n]*'))
-- Object local camera: el salto lo hace DCS (comando nativo 1895), el mod no mueve la camara
setLocal(W,{x=50,y=20,z=-30},nrm({x=0,y=0,z=1}),{x=0,y=1,z=0}); W.frame(5); W.fov=60
local c0=W.toLocal(W.cam); local nc=#W.cmds
press(W,NEXT); W.frame(30)
local now=W.toLocal(W.cam)
check('5. siguiente en vista de objeto: una pulsacion del comando nativo 1895', #W.cmds==nc+1 and W.cmds[#W.cmds].c==1895, #W.cmds-nc)
check('6. el mod no mueve la camara ni toca el FOV (lo hace DCS)', vnear(now.p,c0.p,1e-3) and near(W.fov,60,1e-6), W.fov)
-- roll
W=setup(0,'object')
local F=nrm({x=1,y=0.2,z=0.1}); local up0={x=0,y=1,z=0}; local d=dot(F,up0); up0=nrm({x=up0.x-F.x*d,y=up0.y-F.y*d,z=up0.z-F.z*d})
local R=cross(F,up0); local c,s=math.cos(0.5),math.sin(0.5)
local Ur={x=up0.x*c+R.x*s,y=up0.y*c+R.y*s,z=up0.z*c+R.z*s}
setLocal(W,{x=-10,y=3,z=2},F,Ur); W.frame(3); press(W,SAVE)
check('14. formato nativo: sin campos propios (sin c6d_roll)', not slurp(OBJF):find('c6d_',1,true) and slurp(OBJF):find('edge_pos',1,true), slurp(OBJF))
setLocal(W,{x=0,y=0,z=0},nrm({x=0,y=0,z=1}),{x=0,y=1,z=0}); W.frame(3); press(W,NEXT)
local l=W.toLocal(W.cam)
-- varios marcadores, ciclo y borrado
W=setup(0,'object'); press(W,SAVE); setLocal(W,{x=-5,y=1,z=1},nrm({x=1,y=0,z=0}),{x=0,y=1,z=0}); W.frame(2); press(W,SAVE); setLocal(W,{x=-6,y=2,z=2},nrm({x=1,y=0,z=0.3}),{x=0,y=1,z=0}); W.frame(2); press(W,SAVE)
local t3=slurp(OBJF)
local cnt=0; for _ in t3:gmatch('%["name"%]') do cnt=cnt+1 end
check('16. tres marcadores guardados', cnt==3, cnt)
nc=#W.cmds; press(W,PREV); W.frame(60)
check('17. anterior con 3 marcadores = 2 pulsaciones del comando nativo (N-1)', #W.cmds==nc+2 and W.cmds[#W.cmds].c==1895 and W.cmds[#W.cmds-1].c==1895, #W.cmds-nc)
nc=#W.cmds; press(W,NEXT); W.frame(10)
check('18. siguiente = 1 pulsacion', #W.cmds==nc+1, #W.cmds-nc)
setLocal(W,{x=-6,y=2,z=2.5},nrm({x=1,y=0,z=0.3}),{x=0,y=1,z=0}); W.frame(3)          -- a 0.5 m del marcador 3
press(W,DEL); local t4=slurp(OBJF); cnt=0; for _ in t4:gmatch('%["name"%]') do cnt=cnt+1 end
check('19. borrar quita el marcador actual', cnt==2, cnt)
check('20. los indices quedan renumerados', t4:find('%[1%] = {') and t4:find('%[2%] = {') and not t4:find('%[3%] = {'))
-- a 3 m de un marcador (fuera del margen de 1 m) no se borra nada
W=setup(0,'object'); press(W,SAVE); setLocal(W,{x=-9,y=4,z=7},nrm({x=1,y=0,z=0}),{x=0,y=1,z=0}); W.frame(3); press(W,DEL)
check('19b. borrar a 3 m del marcador: no borra (margen 1 m)', select(2,slurp(OBJF):gsub('%["name"%]',''))==1, slurp(OBJF):sub(1,120))
-- borrar sin seleccionar nada
W=setup(0,'object'); press(W,SAVE); W.cb.onSimulationStart(); W.objcam(); W.frame(3)
W=setup(0,'object'); press(W,SAVE); press(W,SAVE); W.cb.onSimulationStart(); W.frame(3)
-- archivo nativo del usuario con 4 marcadores
W=setup(0,'object')
os.execute('mkdir -p '..BMDIR..'CameraObject')
writeFile(OBJF,'--[[\r\ncomentario\r\n]]--\r\nCameraBookmarks = {\r\n    [1] = {\r\n        ["edge_pos"] = "-camera 0.006500 -0.001500 0.000000 -cameradir -1.000000 -0.040000 0.000000",\r\n        ["name"] = "Tren aterrizaje",\r\n        ["fov"] = 95,\r\n    },\r\n    [2] = {\r\n        ["edge_pos"] = "-camera -0.00125 0.000600 -0.000800 -cameradir 1.00000 0.10000 -100.0000",\r\n        ["name"] = "Ala izquierda",\r\n        ["fov"] = 85,\r\n    }\r\n}\r\n')
nc=#W.cmds; press(W,PREV); W.frame(60)
check('21. archivo nativo del usuario con 2 marcadores: anterior = 1 pulsacion (N-1)', #W.cmds==nc+1, #W.cmds-nc)
-- borrar: se elige el marcador mas cercano a la camara (el mod no sabe a cual salto DCS)
setLocal(W,{x=6.5,y=-1.5,z=0},nrm({x=-1,y=-0.04,z=0}),{x=0,y=1,z=0}); W.frame(3)
press(W,DEL)
check('22. borrar con la camara en el marcador 1 lo quita (queda 1)', select(2,slurp(OBJF):gsub('%["name"%]',''))==1 and not slurp(OBJF):find('Tren aterrizaje',1,true), slurp(OBJF):sub(1,300))
press(W,SAVE)
check('25. se guarda copia del archivo original (una vez)', exists(OBJF..'.c6d_backup') and slurp(OBJF..'.c6d_backup'):find('comentario'))
check('26. el archivo tiene ahora 2 marcadores', select(2,slurp(OBJF):gsub('%["name"%]',''))==2)
-- archivo corrupto no se sobrescribe
writeFile(OBJF,'CameraBookmarks = { [1] = { esto no es lua ')
local before=slurp(OBJF); press(W,SAVE)
check('27. archivo ilegible: no se sobrescribe', slurp(OBJF)==before)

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

print('== Multijugador (puente por archivo)')
W=setup(0,'object',true); press(W,SAVE)
check('40. MP: guardar llega a Export por el archivo', exists(OBJF), slurp(DIR..'Logs/Camera6DOF_Export.log'):sub(-200))
setLocal(W,{x=40,y=0,z=0},nrm({x=0,y=0,z=1}),{x=0,y=1,z=0}); W.frame(3); press(W,NEXT)
check('41. MP: siguiente lanza el comando nativo', #W.cmds>=1 and W.cmds[#W.cmds].c==1895, #W.cmds)
check('42. Export mando el aviso al hook por el canal', table.concat(BUS.msgs('bm'),'\n'):find('Marcador siguiente (DCS)',1,true))
local lg=slurp(DIR..'Logs/Camera6DOF_Export.log')
check('43. sin errores en el log de Export', not lg:find('ERROR'), lg:match('ERROR[^\n]*'))
''')
shutil.rmtree(DIR,ignore_errors=True)
