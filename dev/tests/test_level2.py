import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))) if os.path.basename(os.path.dirname(os.path.abspath(__file__))) == 'configurador' else os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import os, shutil, sys, tempfile
from lupa.lua51 import LuaRuntime
SRC=sys.argv[1] if len(sys.argv)>1 else MOD
DIR=tempfile.mkdtemp(prefix='dcs_lv_')+'/'
for sub in ('Scripts/Hooks','Scripts/Camera6DOF','Logs','Config'): os.makedirs(DIR+sub,exist_ok=True)
for rel in ('Scripts/Hooks/Camera6DOF-hook.lua','Scripts/Camera6DOF/shared.lua','Scripts/Camera6DOF/export.lua','Scripts/Camera6DOF/link.lua','Scripts/Camera6DOF/vec.lua','Scripts/Camera6DOF/views.lua','Scripts/Camera6DOF/freecam.lua','Scripts/Camera6DOF/director.lua','Scripts/Camera6DOF/recorder.lua','Scripts/Camera6DOF/chase.lua', 'Scripts/Camera6DOF/control.lua', 'Scripts/Camera6DOF/motion.lua','Scripts/Camera6DOF/hook_input.lua','Scripts/Camera6DOF/hook_instance.lua','Scripts/Camera6DOF/hook_zoom.lua','Scripts/Camera6DOF/hook_viewcmd.lua','Scripts/Camera6DOF/hook_remote.lua', 'Scripts/Camera6DOF/hook_camera.lua', 'Scripts/Camera6DOF/hook_probe.lua', 'Scripts/Camera6DOF/hook_engine.lua','Scripts/Camera6DOF/bm_files.lua','Scripts/Camera6DOF/bm_world.lua','Scripts/Camera6DOF/bm_track.lua','Scripts/Camera6DOF/bm_groups.lua'): shutil.copy(SRC+rel,DIR+rel)
lua=LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR=DIR
lua.execute(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'harness_net.lua')).read())
PRE=r'''
package.preload['lfs']=function() return {writedir=function() return DIR end} end
function check(n,c,i) print((c and 'PASS ' or 'FAIL ')..n..(i~=nil and ('   ['..tostring(i)..']') or '')) end
deg=180/math.pi
function writeFile(p,s) local f=assert(io.open(p,'w')); f:write(s); f:close() end
function cross(a,b) return {x=a.y*b.z-a.z*b.y,y=a.z*b.x-a.x*b.z,z=a.x*b.y-a.y*b.x} end
function dot(a,b) return a.x*b.x+a.y*b.y+a.z*b.z end
function tilted(pitchDeg,rollDeg)
  local p,r=pitchDeg/deg,rollDeg/deg
  local F={x=math.cos(p),y=math.sin(p),z=0}
  local U0={x=-math.sin(p),y=math.cos(p),z=0}
  local R=cross(F,U0)
  local U={x=U0.x*math.cos(r)+R.x*math.sin(r),y=U0.y*math.cos(r)+R.y*math.sin(r),z=U0.z*math.cos(r)+R.z*math.sin(r)}
  return {p={x=0,y=100,z=0},x=F,y=U,z=cross(F,U)}
end
-- angulos de la camara: cabeceo = asin(F.y); alabeo = angulo de U respecto al "arriba" del horizonte
function pitchOf(c) return math.asin(c.x.y)*deg end
function rollOf(c)
  local F=c.x; local up={x=0,y=1,z=0}
  local Ut=(function() local d=dot(up,F); local v={x=up.x-F.x*d,y=up.y-F.y*d,z=up.z-F.z*d}; local n=math.sqrt(dot(v,v)); return {x=v.x/n,y=v.y/n,z=v.z/n} end)()
  return math.atan2(dot(cross(Ut,c.y),F),dot(Ut,c.y))*deg
end
local ev={[4096]='JOY_X',[4100]='JOY_Y',[4104]='JOY_Z',[4108]='JOY_RX',[4112]='JOY_RY',[4116]='JOY_RZ',[5004]='JOY_BTN4'}
function newWorld()
  local W={T=0,stack={'Unit F-16C_50'},queue={},layers={},cam=tilted(0,0),keys={}}
  local I={}
  function I.getDevices() return {'Keyboard','SpaceMouse Wireless Receiver {B}'} end
  function I.getDeviceId(n) return n=='Keyboard' and 1 or 3 end
  function I.getDeviceTypeName(n) return n=='Keyboard' and 'keyboard' or 'joystick' end
  function I.getDeviceAxes(n) return {4096,4100,4104,4108,4112,4116} end
  function I.getDeviceKeys(n) return {5004} end
  function I.createLayer(n) W.layers[n]=true end
  function I.deleteLayer(n) W.layers[n]=nil end
  function I.addAxisCombo() end
  function I.addKeyCombo(l,e,d,r,down,pressed,up) W.keys[#W.keys+1]=e end
  function I.setTopLayer(n) table.insert(W.stack,1,n) end
  function I.getLayerStack() return W.stack end
  function I.getLayerExists(n) return W.layers[n]==true end
  function I.addDeviceChangeCallback() end
  function I.getInputActions() local q=W.queue; W.queue={}; return q end
  package.loaded['Input']=I
  package.loaded['Input.Data']={}
  package.loaded['Input.Utils']={getDeviceEventName=function(e) return ev[e] or ('EV'..e) end}
  DCS={getRealTime=function() return W.T end,setUserCallbacks=function(cb) W.cb=cb end}
  local env=setmetatable({},{__index=_G})
  env.os=setmetatable({clock=function() return W.T end},{__index=os})
  env.LoGetCameraPosition=function() return W.cam end
  env.LoSetCameraPosition=function(c) W.cam=c end
  env.LoSetCommand=function() end
  W.env=env
  local f=assert(loadfile(DIR..'Scripts/Camera6DOF/export.lua','Scripts/Camera6DOF/link.lua','Scripts/Camera6DOF/vec.lua','Scripts/Camera6DOF/views.lua','Scripts/Camera6DOF/freecam.lua','Scripts/Camera6DOF/director.lua','Scripts/Camera6DOF/recorder.lua','Scripts/Camera6DOF/chase.lua', 'Scripts/Camera6DOF/control.lua', 'Scripts/Camera6DOF/motion.lua','Scripts/Camera6DOF/hook_input.lua','Scripts/Camera6DOF/hook_instance.lua','Scripts/Camera6DOF/hook_zoom.lua','Scripts/Camera6DOF/hook_viewcmd.lua','Scripts/Camera6DOF/hook_remote.lua', 'Scripts/Camera6DOF/hook_camera.lua', 'Scripts/Camera6DOF/hook_probe.lua', 'Scripts/Camera6DOF/hook_engine.lua','Scripts/Camera6DOF/bm_files.lua','Scripts/Camera6DOF/bm_world.lua','Scripts/Camera6DOF/bm_track.lua','Scripts/Camera6DOF/bm_groups.lua')); setfenv(f,env); f()
  net={}
  function net.dostring_in(state,code)
    if state=='export' then
      local g=assert(loadstring(code)); setfenv(g,env); local ok,r=pcall(g); return ok and tostring(r) or ('err:'..tostring(r))
    end
    return ''
  end
  function W.axis(name,v) for e,n in pairs(ev) do if n==name then table.insert(W.queue,{hasValue=true,action=e+99999,value=v,deviceId=3}) end end end
  function W.button(down) table.insert(W.queue,{hasValue=false,action=down and (5004+99999) or -(5004+99999),deviceId=3}) end
  function W.freecam(on) table.insert(W.stack,1,'CameraFree') end
  function W.frame(n) for i=1,n do W.T=W.T+1/60; W.cb.onSimulationFrame(); env.LuaExportAfterNextFrame() end end
  _G.__Camera6DOF_hook_loaded=nil
  dofile(DIR..'Scripts/Hooks/Camera6DOF-hook.lua')
  W.cb.onSimulationStart()
  return W
end
function cfgfile(t) writeFile(DIR..'Config/Camera6DOF.lua',t) end
'''
SC=[
('1. valores por defecto: el nivelado actua sobre el alabeo (roll)', r"""
  os.remove(DIR..'Config/Camera6DOF.lua')
  local S=dofile(DIR..'Scripts/Camera6DOF/shared.lua')
  local c=S.load()
  check('defaults: roll = true y pitch = false', c.level.roll==true and c.level.pitch==false, tostring(c.level.roll)..'/'..tostring(c.level.pitch))
  check('default level.smoothing = 0.3', c.level.smoothing==0.3, c.level.smoothing)
  check('sin archivo (el mod no lleva valores por defecto): sin boton de nivelado', c.level.button==nil)
  cfgfile("return { level = { button = { src = 'JOY_BTN4' } } }")
  c=S.load(); check('solo con el boton configurado: roll por defecto', c.level.roll and not c.level.pitch)
  cfgfile("return { level = { button = { src = 'JOY_BTN4' }, roll = false, pitch = false } }")
  c=S.load(); check('ni roll ni pitch: se corrige a roll', c.level.roll and not c.level.pitch)
  cfgfile("return { level = { button = { src = 'JOY_BTN4' }, pitch = true, roll = false } }")
  c=S.load(); check('config explicita antigua (pitch=true, roll=false) se respeta', c.level.pitch and not c.level.roll)
"""),
('2. el boton nivela el alabeo y deja el cabeceo y el giro intactos', r"""
  cfgfile("return { smoothing = 0, deadzone = 0, expo = 0, axes = { tilt = { src = 'JOY_RX' }, roll = { src = 'JOY_RY' }, pan = { src = 'JOY_RZ' } }, level = { smoothing = 0, button = { src = 'JOY_BTN4', device = 'spacemouse' }, rate = 90 } }")
  local W=newWorld(); W.freecam(); W.cam=tilted(35,25); W.frame(5)
  check('sin pulsar nada no se toca la camara', math.abs(rollOf(W.cam)-25)<0.5 and math.abs(pitchOf(W.cam)-35)<0.5, string.format('roll %.2f pitch %.2f',rollOf(W.cam),pitchOf(W.cam)))
  W.button(true); W.button(false); W.frame(12)
  local r=rollOf(W.cam)
  check('nivela de forma gradual (90 grados/s)', r>1 and r<22, string.format('roll %.2f',r))
  W.frame(60)
  check('alabeo a 0', math.abs(rollOf(W.cam))<0.01, rollOf(W.cam))
  check('el cabeceo NO se modifica (35 grados)', math.abs(pitchOf(W.cam)-35)<0.01, pitchOf(W.cam))
  check('base ortonormal', math.abs(dot(W.cam.x,W.cam.y))<1e-9 and math.abs(dot(W.cam.x,W.cam.x)-1)<1e-9 and math.abs(dot(W.cam.y,W.cam.y)-1)<1e-9)
  W.axis('JOY_RY',1.0); W.frame(60)
  check('con el nivelado activo el eje de alabeo se ignora', math.abs(rollOf(W.cam))<0.01, rollOf(W.cam))
  W.axis('JOY_RY',0); W.axis('JOY_RX',1.0); local p0=pitchOf(W.cam); W.frame(30)
  check('el eje de cabeceo sigue respondiendo con el nivelado activo', math.abs(pitchOf(W.cam)-p0)>3, pitchOf(W.cam)-p0)
  check('y el alabeo sigue en 0 mientras se cabecea', math.abs(rollOf(W.cam))<0.05, rollOf(W.cam))
  W.axis('JOY_RX',0); W.axis('JOY_RZ',1.0); W.frame(30)
  check('el giro (pan) sigue libre y el alabeo sigue en 0', math.abs(rollOf(W.cam))<0.05, rollOf(W.cam))
  W.axis('JOY_RZ',0); W.button(true); W.button(false); W.axis('JOY_RY',1.0); W.frame(30)
  check('al desactivar (toggle) el alabeo vuelve a responder', math.abs(rollOf(W.cam))>3, rollOf(W.cam))
"""),
('3. sin toggle: solo mientras se mantiene, y alabeo extremo/invertido', r"""
  cfgfile("return { smoothing = 0, deadzone = 0, expo = 0, level = { smoothing = 0, button = { src = 'JOY_BTN4', device = 'spacemouse' }, toggle = false, rate = 180 } }")
  local W=newWorld(); W.freecam(); W.cam=tilted(-20,-150); W.button(true); W.frame(120)
  check('alabeo -150 grados tambien llega a 0 (por el camino corto)', math.abs(rollOf(W.cam))<0.01, rollOf(W.cam))
  W.button(false); W.cam=tilted(10,40); W.frame(30)
  check('al soltar el boton deja de nivelar', math.abs(rollOf(W.cam)-40)<0.5, rollOf(W.cam))
"""),
('4. config antigua explicita (pitch=true, roll=false): sigue funcionando', r"""
  cfgfile("return { smoothing = 0, deadzone = 0, expo = 0, level = { smoothing = 0, button = { src = 'JOY_BTN4', device = 'spacemouse' }, pitch = true, roll = false, rate = 180 } }")
  local W=newWorld(); W.freecam(); W.cam=tilted(35,25); W.button(true); W.button(false); W.frame(60)
  check('el cabeceo llega a 0 (el eje de alabeo no se ha forzado)', math.abs(pitchOf(W.cam))<0.01 and math.abs(rollOf(W.cam))>1, string.format('pitch %.2f roll %.2f',pitchOf(W.cam),rollOf(W.cam)))
"""),
('5. pitch y roll a la vez', r"""
  cfgfile("return { smoothing = 0, deadzone = 0, expo = 0, level = { smoothing = 0, button = { src = 'JOY_BTN4', device = 'spacemouse' }, pitch = true, roll = true, rate = 180 } }")
  local W=newWorld(); W.freecam(); W.cam=tilted(35,25); W.button(true); W.button(false); W.frame(90)
  check('ambos a 0', math.abs(pitchOf(W.cam))<0.01 and math.abs(rollOf(W.cam))<0.01, string.format('pitch %.3f roll %.3f',pitchOf(W.cam),rollOf(W.cam)))
"""),
('6. suavizado del nivelado (level.smoothing)', r'''
  cfgfile("return { smoothing = 0, deadzone = 0, expo = 0, level = { button = { src = 'JOY_BTN4', device = 'spacemouse' }, rate = 90, smoothing = 0.3 } }")
  local W=newWorld(); W.freecam(); W.cam=tilted(20,40); W.frame(3)
  W.button(true); W.button(false)
  local hist={}; local prev=rollOf(W.cam)
  for i=1,240 do W.frame(1); local r=rollOf(W.cam); hist[i]=prev-r; prev=r end   -- velocidad (grados/fotograma, positivo = hacia 0)
  local per=90/60
  check('arranque suave: en los 3 primeros fotogramas avanza poco', (hist[1]+hist[2]+hist[3])<0.4*(3*per), string.format('%.3f deg (sin suavizado serian %.2f)',hist[1]+hist[2]+hist[3],3*per))
  local peak,pi=0,0; for i,v in ipairs(hist) do if v>peak then peak=v; pi=i end end
  check('alcanza una velocidad notable (>50% de rate)', peak>0.5*per, string.format('pico %.3f de %.3f',peak,per))
  local mono=true; for i=1,#hist do if hist[i]<-1e-9 then mono=false end end
  check('sin rebasar el horizonte (nunca cambia de signo)', mono and rollOf(W.cam)>=-1e-6, rollOf(W.cam))
  check('llega a 0', math.abs(rollOf(W.cam))<0.05, rollOf(W.cam))
  local last=0; for i=#hist,1,-1 do if hist[i]>0.02 then last=i; break end end
  check('frenada suave: tarda mas de 0.4 s desde el pico en llegar', (last-pi)/60>0.4, string.format('%.2f s',(last-pi)/60))
  local dec=true; for i=pi+10,last-1 do if hist[i+1]>hist[i]+1e-6 then dec=false end end
  check('la velocidad solo baja tras el pico (sin tirones)', dec)
  check('el cabeceo no se toca', math.abs(pitchOf(W.cam)-20)<0.01, pitchOf(W.cam))
  -- soltar el boton a mitad (sin toggle): sigue un poco y se para suave
  cfgfile("return { smoothing = 0, deadzone = 0, expo = 0, level = { button = { src = 'JOY_BTN4', device = 'spacemouse' }, toggle = false, rate = 90, smoothing = 0.3 } }")
  W=newWorld(); W.freecam(); W.cam=tilted(0,120); W.button(true); W.frame(40)
  local rel=rollOf(W.cam); W.button(false); W.frame(1)
  local r1=rollOf(W.cam); W.frame(120); local r2=rollOf(W.cam)
  check('al soltar sigue moviendose un poco (frenada)', (rel-r2)>1.0, string.format('%.2f deg tras soltar',rel-r2))
  W.frame(60); local r3=rollOf(W.cam)
  check('y se detiene del todo sin llegar a 0', math.abs(r2-r3)<1e-3 and r3>5, string.format('%.3f -> %.3f',r2,r3))
  -- pitch + roll con suavizado
  cfgfile("return { smoothing = 0, deadzone = 0, expo = 0, level = { button = { src = 'JOY_BTN4', device = 'spacemouse' }, pitch = true, roll = true, rate = 90, smoothing = 0.3 } }")
  W=newWorld(); W.freecam(); W.cam=tilted(35,25); W.button(true); W.button(false); W.frame(300)
  check('pitch+roll suaves llegan a 0 sin pasarse', math.abs(pitchOf(W.cam))<0.05 and math.abs(rollOf(W.cam))<0.05, string.format('pitch %.3f roll %.3f',pitchOf(W.cam),rollOf(W.cam)))
  -- smoothing = 0 conserva el comportamiento anterior
  cfgfile("return { smoothing = 0, deadzone = 0, expo = 0, level = { button = { src = 'JOY_BTN4', device = 'spacemouse' }, rate = 90, smoothing = 0 } }")
  W=newWorld(); W.freecam(); W.cam=tilted(0,40); W.button(true); W.button(false); W.frame(12)
  check('smoothing=0: igual que la v0.2.12 (16.5 grados en 12 fotogramas, 1 de latencia del boton)', math.abs((40-rollOf(W.cam))-16.5)<0.1, 40-rollOf(W.cam))
''')
]
lua.execute(PRE)
for t,c in SC:
    print('\n== '+t); sys.stdout.flush(); lua.execute(c); sys.stdout.flush()
shutil.rmtree(DIR,ignore_errors=True)
