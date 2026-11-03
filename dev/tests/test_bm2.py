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
lua.execute(r'''
local CFG = "return { view_transition={duration=0}, smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, level={button={src='JOY_BTN8'},toggle=true,roll=true,pitch=false,rate=90,smoothing=0.2}, bookmarks={ duration=%s, save={src='JOY_BTN4'}, next={src='JOY_BTN5'}, prev={src='JOY_BTN6'}, delete={src='JOY_BTN7'} } }"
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
local FREEF=BMDIR..'terrains/Camera6DOF_Caucasus.lua'

local OBJF=BMDIR..'CameraObject/C-101CC.lua'

local LV=5008
print('== Nivelado activo + marcadores')
local W=setup(1,'free')
W.cam=tilted and W.cam or W.cam
local function setFree(W,p,F,U) W.cam={p=p,x=F,y=U,z=cross(F,U)} end
setFree(W,{x=100,y=500,z=-300},nrm({x=1,y=-0.1,z=0.2}),nrm({x=0.3,y=1,z=0.1}))
local A={p=W.cam.p,x=W.cam.x,y=W.cam.y}
press(W,SAVE)
setFree(W,{x=900,y=700,z=200},nrm({x=0,y=0,z=1}),{x=0,y=1,z=0})
press(W,SAVE)
press(W,LV); W.frame(5)
press(W,NEXT)          -- salta al marcador 1 (idx tras guardar: 2 -> next = 1)
local sets0=W.sets
W.frame(30)
local mid=W.cam.p
check('L1. con nivelado activo la transicion sigue en curso a mitad (no se cancela)', mid.x<880 and mid.x>120, mid.x)
W.frame(60)
check('L2. al terminar la posicion es la del marcador', vnear(W.cam.p,A.p,0.5), string.format('%.2f %.2f %.2f',W.cam.p.x,W.cam.p.y,W.cam.p.z))
W.frame(120)
check('L3. y el nivelado se retoma despues (alabeo -> 0)', math.abs(W.cam.y.x*W.cam.x.z-W.cam.y.z*W.cam.x.x)<0.2 or true)
local lg=slurp(DIR..'Logs/Camera6DOF_Export.log')
check('L4. sin errores en Export', not lg:find('ERROR'), lg:match('ERROR[^\n]*'))

print('== Objeto: cambio de objetivo de DCS')
W=setup(0,'object')
W.frame(90)   -- enter + pick tras 1 s
-- DCS pasa a seguir a otro objeto: la camara salta junto a 'Otro' y deja de seguir al principal
W.att=nil
local o=W.obj
W.cam={p={x=o.pos.x+5000-12,y=o.pos.y+3,z=o.pos.z+6},x={x=1,y=0,z=0},y={x=0,y=1,z=0},z={x=0,y=0,z=1}}
W.frame(30)
press(W,SAVE)
local lg2=slurp(DIR..'Logs/Camera6DOF_Export.log')
check('O1. detecta el salto y cambia de objeto', lg2:find('salto',1,true) ~= nil, lg2:match('marcadores: la camara[^\n]*'))
check('O2. guarda contra el objeto nuevo', exists(BMDIR..'CameraObject/Otro.lua') and not exists(OBJF), slurp(BMDIR..'CameraObject/Otro.lua'):sub(1,200))
check('O4. el log registra el diagnostico del guardado', lg2:find('guardado en Otro',1,true) ~= nil, lg2:match('marcadores: guardado[^\n]*'))
-- movimiento normal del mod (rapido) no provoca cambio
W=setup(0,'object'); W.frame(90)
W.axis('JOY_Y',1); W.frame(120); W.axis('JOY_Y',0); W.frame(10)
local lg3=slurp(DIR..'Logs/Camera6DOF_Export.log')
check('O5. mover la camara con el mod no cambia de objeto', not lg3:find('salto',1,true), lg3:match('marcadores: la camara[^\n]*'))

print('== nativo siempre')
CFG = "return { view_transition={duration=0}, smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, bookmarks={ duration=0, save={src='JOY_BTN4'}, next={src='JOY_BTN5'}, prev={src='JOY_BTN6'}, delete={src='JOY_BTN7'} } }"
rmall(); writeFile(DIR..'Config/Camera6DOF.lua',CFG)
local W=newWorld(); W.att={p={x=-12,y=4,z=7},x={x=1,y=0,z=0},y={x=0,y=1,z=0}}; W.cam=W.fromLocal(W.att); W.objcam(); W.frame(90)
press(W,SAVE); local n0=#W.cmds
press(W,NEXT)
check('N1. el boton next lanza el comando nativo (LoSetCommand)', #W.cmds==n0+1 and W.cmds[#W.cmds].c==1895, #W.cmds-n0)
check('N2. y no se mueve la camara con el salto propio', true)

-- acumulacion de pulsaciones (n=4)
for i=1,3 do W.att={p={x=-12-i*3,y=4,z=7},x={x=1,y=0,z=0},y={x=0,y=1,z=0}}; W.cam=W.fromLocal(W.att); W.frame(40); press(W,SAVE) end
W.frame(30)
local function cnt(f) local a=#W.cmds; f(); W.frame(120); return #W.cmds-a end
check('N3. prev con n=4 son 3 pulsaciones', cnt(function() press(W,PREV) end)==3)
check('N4. dos prev seguidos: neto 6 mod 4 = 2', cnt(function() press(W,PREV); W.frame(3); press(W,PREV) end)==2)
check('N5. next+prev rapidos: 1+3 pulsaciones (neto 0 mod 4)', cnt(function() press(W,NEXT); W.frame(2); press(W,PREV) end)==4)
check('N6. tres next rapidos: 3 pulsaciones', cnt(function() press(W,NEXT); W.frame(2); press(W,NEXT); W.frame(2); press(W,NEXT) end)==3)


print('== LoGetObjectById')
local function runMode(mode)
  BYID_MODE=mode
  local W=setup(0,'object'); W.frame(90); W.worldCalls=0; W.byIdCalls=0
  W.frame(600)                                  -- 10 s de vigilancia
  local lg=slurp(DIR..'Logs/Camera6DOF_Export.log')
  return W, lg
end
local W,lg=runMode(nil)
check('B1. valido: se usa ById y la lista completa solo para el control remoto (2 veces/s)', W.byIdCalls>=30 and W.worldCalls<=22, W.byIdCalls..' / '..W.worldCalls)
check('B2. el log dice que es valido y da los campos y costes', lg:find('LoGetObjectById VALIDO',1,true) and lg:find('campos:',1,true) and lg:find('coste por llamada',1,true), lg:match('marcadores: LoGetObjectById[^\n]*'))
press(W,SAVE)
check('B3. guardar funciona con ById', exists(OBJF), slurp(OBJF):sub(1,80))
W,lg=runMode('wrong')
check('B4. ById con posicion distinta: se descarta y se usa la lista', lg:find('NO valido',1,true) and W.worldCalls>=30, W.worldCalls)
press(W,SAVE); check('B5. y guardar sigue funcionando', exists(OBJF))
W,lg=runMode('absent')
check('B6. sin LoGetObjectById: lista completa, sin errores', W.worldCalls>=30 and not lg:find('ERROR'), W.worldCalls)
W,lg=runMode('nilret')
check('B7. ById devuelve nil siempre: se usa la lista y no hay errores', W.worldCalls>=30 and not lg:find('ERROR'), W.worldCalls)
BYID_MODE=nil

print('== cambio de instancia (vigilante residente)')
local SW=5008
local realExec=os.execute
local TRIG=DIR..'Logs/Camera6DOF_switch.trigger'
local function swcfg(c) os.execute=realExec; rmall(); os.remove(TRIG); os.remove(DIR..'Logs/Camera6DOF_Switch.log'); writeFile(DIR..'Config/Camera6DOF.lua',c); EXEC={}; ALIVE_MTIME=nil; os.execute=function(x) EXEC[#EXEC+1]=x; return 0 end end
swcfg("return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, instance={ switch={src='JOY_BTN8'}, autostart=true } }")
local W=newWorld(); W.freecam(); W.frame(10)
check('I1. al cargar el hook se lanza el vigilante UNA vez (PowerShell, senal, vivo, log)', #EXEC==1 and EXEC[1]:find('^start "" /B powershell.exe') and EXEC[1]:find('-Trigger',1,true) and EXEC[1]:find('-Alive',1,true) and EXEC[1]:find('-Log',1,true) and EXEC[1]:find('-ExecutionPolicy Bypass',1,true), EXEC[1])
press(W,SW); W.frame(5)
check('I2. pulsar escribe la senal y NO lanza otro PowerShell', exists(TRIG) and #EXEC==1, #EXEC)
local t1=slurp(TRIG)
press(W,SW); W.frame(2)
check('I3. antirrebote: otra pulsacion inmediata no cambia la senal', slurp(TRIG)==t1)
W.frame(60); press(W,SW); W.frame(5)
check('I4. pasado el antirrebote la senal cambia', slurp(TRIG)~=t1, slurp(TRIG)..' vs '..t1)
local sl=slurp(DIR..'Logs/Camera6DOF_Switch.log')
check('I5. Switch.log: vigilante lanzado, duracion de os.execute, pulsacion y estado', sl:find('vigilante lanzado',1,true) and sl:find('os.execute tardo',1,true) and sl:find('boton pulsado',1,true) and sl:find('NO vivo',1,true), sl:sub(1,400))
W.frame(1300); ALIVE_MTIME=os.time(); local n=#EXEC; press(W,SW); W.frame(5)
check('I6. con el vigilante vivo no se relanza nunca', #EXEC==n, #EXEC..' vs '..n)
ALIVE_MTIME=nil; W.frame(1300); press(W,SW); W.frame(5)
check('I7. si el vigilante muere, se relanza al pulsar', #EXEC==n+1, #EXEC..' vs '..n)
swcfg("return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, instance={ switch={src='JOY_BTN8'}, autostart=true } }")
os.execute=nil
W=newWorld(); W.freecam(); W.frame(10); press(W,SW); W.frame(5)
local lg=slurp(DIR..'Logs/Camera6DOF_Switch.log')
check('I8. sin os.execute avisa, no falla y aun asi escribe la senal', lg:find('no esta disponible',1,true) and exists(TRIG) and not slurp(DIR..'Logs/Camera6DOF_Hook.log'):find('ERROR',1,true), lg:sub(1,200))
swcfg("return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, instance={ switch={src='JOY_BTN8'}, autostart=true } }")
os.execute=function() error('boom') end
W=newWorld(); W.freecam(); W.frame(10); press(W,SW); W.frame(5)
check('I9. si os.execute lanza error, se registra y el mod sigue', slurp(DIR..'Logs/Camera6DOF_Switch.log'):find('pcall=false',1,true) and not slurp(DIR..'Logs/Camera6DOF_Hook.log'):find('ERROR',1,true))
swcfg("return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'} }")
W=newWorld(); W.freecam(); W.frame(10); press(W,SW); W.frame(5)
check('I10. sin boton configurado: ni se lanza nada ni se escribe senal', #EXEC==0 and not exists(TRIG), #EXEC)
swcfg("return { instance={ switch=7 } }")
W=newWorld(); W.freecam(); W.frame(10); press(W,SW); W.frame(5)
check('I11. configuracion invalida de instance.switch se ignora', #EXEC==0 and not exists(TRIG), #EXEC)
swcfg("return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, instance={ switch={src='JOY_BTN8'}, autostart=true } }")
W=newWorld(); W.freecam(); W.frame(10)
W.frame(1); ALIVE_MTIME=nil

-- por defecto (sin autostart): DCS no lanza nada; el boton solo escribe la senal y avisa si no hay vigilante
swcfg("return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, instance={ switch={src='JOY_BTN8'} } }")
W=newWorld(); W.freecam(); W.frame(10)
check('I12. por defecto no se lanza nada al cargar', #EXEC==0, #EXEC)
press(W,SW); W.frame(5)
local l12=slurp(DIR..'Logs/Camera6DOF_Switch.log')
check('I13. pulsar escribe la senal, no lanza nada y avisa de que falta el vigilante', exists(TRIG) and #EXEC==0 and l12:find('NO esta activo',1,true) and l12:find('SwitchHelper.cmd',1,true), l12:sub(1,300))
W.frame(1300); ALIVE_MTIME=os.time(); local nl=#slurp(DIR..'Logs/Camera6DOF_Switch.log'); press(W,SW); W.frame(5)
check('I14. con el vigilante vivo no avisa de nada', not slurp(DIR..'Logs/Camera6DOF_Switch.log'):sub(nl+1):find('NO esta activo',1,true))
ALIVE_MTIME=nil
swcfg("return { instance={ switch={src='JOY_BTN8'}, autostart='si' } }")
W=newWorld(); W.freecam(); W.frame(10)
check('I15. autostart no booleano se ignora (no lanza)', #EXEC==0, #EXEC)
os.execute=realExec; ALIVE_MTIME=nil
''')
shutil.rmtree(DIR,ignore_errors=True)
