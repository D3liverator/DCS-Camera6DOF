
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
local ev={[4096]='JOY_X',[4100]='JOY_Y',[4104]='JOY_Z',[4108]='JOY_RX',[4112]='JOY_RY',[4116]='JOY_RZ',[5004]='JOY_BTN4',[5005]='JOY_BTN5',[5006]='JOY_BTN6',[5007]='JOY_BTN7'}
function newWorld()
  local W={T=0,stack={'Unit F-16C_50'},queue={},layers={},cam=tilted(0,0),keys={}}
  local I={}
  function I.getDevices() return {'Keyboard','SpaceMouse Wireless Receiver {B}'} end
  function I.getDeviceId(n) return n=='Keyboard' and 1 or 3 end
  function I.getDeviceTypeName(n) return n=='Keyboard' and 'keyboard' or 'joystick' end
  function I.getDeviceAxes(n) return {4096,4100,4104,4108,4112,4116} end
  function I.getDeviceKeys(n) return {5004,5005,5006,5007} end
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
  net={}
  function net.dostring_in(state,code)
    if state=='mission' then W.msgs=W.msgs or {}; W.msgs[#W.msgs+1]=code; return '' end
    if state=='export' then
      local m,t=code:match('Camera6DOF_Set%(.-,"[%w_]+",([%d%.%-]+),([%d%.%-]+),')
      if m then W.mm,W.tm=tonumber(m),tonumber(t) end
      local g=assert(loadstring(code)); setfenv(g,env); local ok,r=pcall(g); return ok and tostring(r) or ('err:'..tostring(r))
    end
    return ''
  end
  function W.axis(name,v) for e,n in pairs(ev) do if n==name then table.insert(W.queue,{hasValue=true,action=e+99999,value=v,deviceId=3}) end end end
  function W.button(down,e) e=e or 5004; table.insert(W.queue,{hasValue=false,action=down and (e+99999) or -(e+99999),deviceId=3}) end
  function W.freecam(on) table.insert(W.stack,1,'CameraFree') end
  local seen=#__Camera6DOF_tap
  local function spy()   -- multiplicadores de velocidad de la ultima orden Camera6DOF_Set que el hook mando por el canal
    for i=seen+1,#__Camera6DOF_tap do local m,t=__Camera6DOF_tap[i]:match('Camera6DOF_Set%(.-,"[%w_]+",([%d%.%-]+),([%d%.%-]+),'); if m then W.mm,W.tm=tonumber(m),tonumber(t) end end
    seen=#__Camera6DOF_tap
  end
  function W.frame(n) for i=1,n do W.T=W.T+1/60; W.cb.onSimulationFrame(); spy() end end
  Export=env       -- la API de Export en el hook (tabla Export de DCS): el motor corre en el hook con ella
  _G.__Camera6DOF_hook_loaded=nil
  dofile(DIR..'Scripts/Hooks/Camera6DOF-hook.lua')
  W.cb.onSimulationStart()
  W.eng=_G.__Camera6DOF_engine
  if W.eng then
    env.__Camera6DOF_C=W.eng.__Camera6DOF_C
    for _,k in ipairs({'Camera6DOF_Frame','Camera6DOF_Stop','Camera6DOF_Set','Camera6DOF_BM','Camera6DOF_Btn','Camera6DOF_Rec','Camera6DOF_Reload'}) do env[k]=rawget(W.eng,k) end
  end
  return W
end
function cfgfile(t) if not t:find('axis_release', 1, true) then t = t:gsub('return%s*{', 'return { axis_release = 0,', 1) end writeFile(DIR..'Config/Camera6DOF.lua',t) end   -- (los ejes del arnes no tiemblan: sin soltar ejes colgados salvo que la prueba lo pida)
