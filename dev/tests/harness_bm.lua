package.preload['lfs']=function() return {writedir=function() return DIR end, mkdir=function(p) return PYMK(p) end, dir=function(p) local t = PYLS and PYLS(p) or nil; local i = 0; return function() i = i + 1; return t and t[i] or nil end end, attributes=function(p,k) if ALIVE_MTIME and k=='modification' then return ALIVE_MTIME end return nil end} end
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
local ev={[4096]='JOY_X',[4100]='JOY_Y',[4104]='JOY_Z',[4108]='JOY_RX',[4112]='JOY_RY',[4116]='JOY_RZ',[5004]='JOY_BTN4',[5005]='JOY_BTN5',[5006]='JOY_BTN6',[5007]='JOY_BTN7',[5008]='JOY_BTN8',[5101]='JOY_BTN_POV1_U'}
function newWorld()
  BUS.ports={}     -- DCS nuevo: ningun puerto ocupado
  local W={T=0,stack={'Unit F-16C_50'},queue={},layers={},cam=tilted(0,0),keys={},sets=0,cmds={},sends=0}
  local I={}
  function I.getDevices() return {'Keyboard','SpaceMouse Wireless Receiver {B}'} end
  function I.getDeviceId(n) return n=='Keyboard' and 1 or 3 end
  function I.getDeviceTypeName(n) return n=='Keyboard' and 'keyboard' or 'joystick' end
  function I.getDeviceAxes(n) return {4096,4100,4104,4108,4112,4116} end
  function I.getDeviceKeys(n) return {5004,5005,5006,5007,5008,5101} end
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
  I.getEnvTable=function() return {Actions={iCommandViewExternalZoomIn=100,iCommandViewExternalZoomInStop=101,iCommandViewExternalZoomOut=102,iCommandViewExternalZoomOutStop=103,iCommandViewZoomAbs=200,iCommandViewNextBookmark=1895}} end
  package.loaded['Input.Data']={}
  package.loaded['Input.Utils']={getDeviceEventName=function(e) return ev[e] or ('EV'..e) end}
  W.fov=78; W.fovSets={}
  -- reloj: W.T = hora exacta; con W.dcsClock, como DCS (os.clock y getRealTime a saltos de 1 ms; el tiempo de simulacion en ms
  -- enteros: pasos de 11 o 12 ms a 90 fps). W.simT = tiempo de simulacion (no avanza con W.paused: el juego en pausa)
  W.simT=0
  local function clk() if W.dcsClock then return math.floor(W.T*1000)/1000 end return W.T end
  W.clk=clk
  DCS={getRealTime=function() return clk() end,setUserCallbacks=function(cb) W.cb=cb end,
    getCurrentFOV=function() return W.fov end, setCurrentFOV=function(v) W.fov=v; W.fovSets[#W.fovSets+1]=v end,
    getMissionTheatre=function() return W.map or 'Caucasus' end}
  W.obj={pos={x=1000,y=2000,z=3000},h=0.7,p=0.1,b=0.35,vel={x=100,y=0,z=20},dh=0.05}
  function W.objF() local o=W.obj; return {x=math.cos(o.p)*math.cos(o.h),y=math.sin(o.p),z=math.cos(o.p)*math.sin(o.h)} end
  function W.objFrame()
    local o=W.obj; local F=W.objF()
    local d=F.y; local up={x=-F.x*d,y=1-F.y*d,z=-F.z*d}; local n=math.sqrt(dot(up,up)); up={x=up.x/n,y=up.y/n,z=up.z/n}
    local R=cross(F,up); local c,s=math.cos(o.b),math.sin(o.b)
    local U={x=up.x*c+R.x*s,y=up.y*c+R.y*s,z=up.z*c+R.z*s}
    return {p=o.pos,x=F,y=U,z=cross(F,U)}
  end
  function W.toLocal(c) local fr=W.objFrame(); local d={x=c.p.x-fr.p.x,y=c.p.y-fr.p.y,z=c.p.z-fr.p.z}
    local function L(v) return {x=dot(v,fr.x),y=dot(v,fr.y),z=dot(v,fr.z)} end
    return {p=L(d),x=L(c.x),y=L(c.y)} end
  function W.fromLocal(l) local fr=W.objFrame()
    local function Wd(v) return {x=fr.x.x*v.x+fr.y.x*v.y+fr.z.x*v.z, y=fr.x.y*v.x+fr.y.y*v.y+fr.z.y*v.z, z=fr.x.z*v.x+fr.y.z*v.y+fr.z.z*v.z} end
    local p=Wd(l.p); local F=Wd(l.x); local U=Wd(l.y)
    return {p={x=fr.p.x+p.x,y=fr.p.y+p.y,z=fr.p.z+p.z},x=F,y=U,z=cross(F,U)} end
  function W.attach() W.att=W.toLocal(W.cam) end
  local env=setmetatable({},{__index=_G})
  env.os=setmetatable({clock=function() return clk() end},{__index=os})
  -- lectura atrasada (como DCS en multijugador): devuelve la camara del comienzo del fotograma aunque ya se haya puesto otra.
  -- Desde la v0.16.2 es lo normal en el arnes (STALE_READ = false para quitarla) y la foto se toma antes del fotograma
  env.LoGetCameraPosition=function() if STALE_READ ~= false and W.snap then return W.snap end return W.cam end
  env.LoGetModelTime=function() if NO_MODELTIME then return nil end return W.simT end
  env.LoSetCameraPosition=function(c) W.cam=c; W.sets=W.sets+1; if W.att and W.f2lag then W.attT=W.toLocal(c) elseif W.att and not W.reject then W.att=W.toLocal(c) end end   -- W.reject: DCS no acepta la pose (la vuelve a poner en cada fotograma)
  env.LoGetWorldObjects=function()
    local fr=W.objFrame(); local o=W.obj
    -- (PositionAsMatrix como la da DCS: la tercera fila mal, igual a la segunda; el mod la rehace con fila 1 x fila 2)
    local r={[16777472]={Name=W.objName or 'C-101CC',UnitName=W.objUnit,GroupName=W.objGroup,Type={level1=1,level2=1,level3=6,level4=270},Position=o.pos,Heading=o.h,Pitch=o.p,Bank=o.b,
      PositionAsMatrix={x=fr.x,y=fr.y,z=fr.y,p=o.pos}},
      [16777999]={Name='Otro',Type={level1=1,level2=2},Position={x=o.pos.x+5000,y=o.pos.y,z=o.pos.z},Heading=0,Pitch=0,Bank=0}}
    if W.gone then r[16777472]=nil end     -- W.gone: el avion desaparece (derribado, desconectado, fuera del alcance en MP)
    W.worldCalls=(W.worldCalls or 0)+1
    return r end
  W.byIdCalls=0
  env.LoGetObjectById=function(id)
    W.byIdCalls=W.byIdCalls+1
    if BYID_MODE=='nilret' then return nil end
    local e=env.LoGetWorldObjects()[id]; W.worldCalls=W.worldCalls-1
    if e and BYID_MODE=='wrong' then local q={}; for k,v in pairs(e) do q[k]=v end; q.Position={x=e.Position.x+100,y=e.Position.y,z=e.Position.z}; e=q end
    return e
  end
  if BYID_MODE=='absent' then env.LoGetObjectById=nil end
  env.LoSetCommand=function(c,v) W.cmds[#W.cmds+1]={c=c,v=v,t=W.T} end
  W.env=env
  LoGetCameraPosition=env.LoGetCameraPosition; LoSetCameraPosition=env.LoSetCameraPosition; LoGetWorldObjects=env.LoGetWorldObjects; LoGetObjectById=env.LoGetObjectById
  LoGetModelTime=env.LoGetModelTime
  -- pruebas antiguas que cambian solo la funcion suelta (LoGetWorldObjects = ...): se pasa a la tabla Export, que es la que usa el
  -- motor (como en DCS). Solo si la suelta ha cambiado desde la ultima vez (las que cambian W.env.X no se pisan)
  local GS={'LoGetWorldObjects','LoGetObjectById','LoGetCameraPosition','LoSetCameraPosition','LoGetModelTime','LoSetCommand'}
  local gseen={}
  for _,k in ipairs(GS) do gseen[k]=rawget(_G,k) end
  function W.gsync() for _,k in ipairs(GS) do local g=rawget(_G,k); if g~=gseen[k] then gseen[k]=g; env[k]=g end end end
  net={}
  W.texts={}
  -- (el hook solo lo usa para el texto en pantalla: trigger.action.outText). Como DCS (v0.16.6): en el entorno 'mission' no hay
  -- trigger.action (la llamada directa devuelve el error como texto) y hay que pasar por a_do_script. W.ovDirect = true: al reves
  function net.dostring_in(state,code)
    if state~='mission' then return '', true end
    local inner=code:match('^a_do_script%((.*)%)$')
    if inner then inner=loadstring('return '..inner)() elseif not W.ovDirect then return "[string \"...\"]:1: attempt to index global 'trigger' (a nil value)", false end
    local t=(inner or code):match('outText%((".-"), ') ; if t then W.texts[#W.texts+1]=loadstring('return '..t)() end
    return '', true
  end
  function W.axis(name,v) for e,n in pairs(ev) do if n==name then table.insert(W.queue,{hasValue=true,action=e+99999,value=v,deviceId=3}) end end end
  function W.button(down,ev0) ev0=ev0 or 5004; table.insert(W.queue,{hasValue=false,action=down and (ev0+99999) or -(ev0+99999),deviceId=3}) end
  function W.leave() table.remove(W.stack,1) end
  function W.freecam(on) table.insert(W.stack,1,'CameraFree') end
  function W.frame(n) local h0=1/(W.FPS or 60); for i=1,n do     -- W.FPS: fotogramas por segundo (60 si no se dice)
      W.snap={p=W.cam.p,x=W.cam.x,y=W.cam.y,z=W.cam.z}           -- la camara al comienzo del fotograma (lectura atrasada)
      W.T=W.T+h0
      local h=h0
      if W.paused then h=0
      elseif W.simStep then h=W.simStep(h0)                     -- paso de simulacion distinto del fotograma (DCS: 19, 20, 21 ms a 50 fps)
      elseif W.dcsClock then local s1=math.floor(W.T*1000)/1000; h=s1-W.simT end    -- paso de simulacion en ms enteros
      W.simT=W.simT+h
      local o=W.obj; o.pos={x=o.pos.x+o.vel.x*h,y=o.pos.y+o.vel.y*h,z=o.pos.z+o.vel.z*h}; o.h=o.h+o.dh*h
      if W.onFrame then W.onFrame(h) end
      if W.att and W.f2lag and W.attT then   -- F2 de DCS 2.9.31 (modelo): va hacia la posicion que se le da con retraso y se la queda
        local a,b=W.att.p,W.attT.p; W.att={p={x=a.x+(b.x-a.x)*0.3,y=a.y+(b.y-a.y)*0.3,z=a.z+(b.z-a.z)*0.3},x=W.att.x,y=W.att.y}
      end
      if W.att then W.cam=W.fromLocal(W.att) elseif W.rejectFree then W.cam=W.rejectFree end
      if W.lookAt and W.att then   -- F2 de DCS 2.9.31: acepta la posicion pero apunta siempre al avion
        local o2=W.obj.pos; local d={x=o2.x-W.cam.p.x,y=o2.y-W.cam.p.y,z=o2.z-W.cam.p.z}; local n=math.sqrt(dot(d,d))
        if n>1e-6 then local F={x=d.x/n,y=d.y/n,z=d.z/n}; local R=cross(F,{x=0,y=1,z=0}); local rn=math.sqrt(dot(R,R)); R={x=R.x/rn,y=R.y/rn,z=R.z/rn}; local U=cross(R,F)
          W.cam={p=W.cam.p,x=F,y=U,z=cross(F,U)} end
      end
      W.gsync(); W.cb.onSimulationFrame() end end
  function W.objcam() table.insert(W.stack,1,'CameraObject') end
  Export=env       -- la API de Export en el hook (tabla Export de DCS); con engine='hook' el motor corre en el hook con ella
  _G.__Camera6DOF_hook_loaded=nil
  dofile(DIR..'Scripts/Hooks/Camera6DOF-hook.lua')
  W.cb.onSimulationStart()
  W.eng=_G.__Camera6DOF_engine   -- motor en el hook (engine='hook'): su entorno (W.eng.__Camera6DOF_C = contexto)
  if W.eng then      -- motor en el hook: las pruebas buscan el contexto y las funciones del motor en W.env
    env.__Camera6DOF_C=W.eng.__Camera6DOF_C
    for _,k in ipairs({'Camera6DOF_Frame','Camera6DOF_Stop','Camera6DOF_Set','Camera6DOF_BM','Camera6DOF_Btn','Camera6DOF_Rec','Camera6DOF_Reload'}) do
      env[k]=rawget(W.eng,k) end
  end
  return W
end
function cfgfile(t) if not t:find('axis_release', 1, true) then t = t:gsub('return%s*{', 'return { axis_release = 0,', 1) end writeFile(DIR..'Config/Camera6DOF.lua',t) end   -- (los ejes del arnes no tiemblan: sin soltar ejes colgados salvo que la prueba lo pida)
