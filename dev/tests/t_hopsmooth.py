import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))) if os.path.basename(os.path.dirname(os.path.abspath(__file__))) == 'configurador' else os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, sys, tempfile, os
from lupa.lua51 import LuaRuntime
SRC=sys.argv[1] if len(sys.argv)>1 else MOD
DIR=tempfile.mkdtemp(prefix='dcs_bm_')+'/'
for sub in ('Scripts/Hooks','Scripts/Camera6DOF','Logs','Config'): os.makedirs(DIR+sub,exist_ok=True)
for rel in ('Scripts/Hooks/Camera6DOF-hook.lua','Scripts/Camera6DOF/shared.lua','Scripts/Camera6DOF/export.lua','Scripts/Camera6DOF/bookmarks.lua','Scripts/Camera6DOF/switch_instance.ps1'): shutil.copy(SRC+rel,DIR+rel)
lua=LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR=DIR
def pymk(p): os.makedirs(p,exist_ok=True); return True
lua.globals().PYMK=pymk
lua.execute(open(os.path.join(os.path.dirname(__file__),'harness_bm.lua')).read())
lua.execute(r"""
local function run(lead, upd, label)
  local CFG = string.format("return { view_transition={duration=0}, smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, bookmarks={duration=5}, track={button={src='JOY_BTN6'},toggle=true,radius=150,smoothing=1,rate=180,lead=%g,stabilize=0.8}, views={ next_aircraft={src='JOY_BTN4'}, prev_aircraft={src='JOY_BTN5'} } }", lead)
  writeFile(DIR..'Config/Camera6DOF.lua',CFG)
  local W=newWorld(); W.freecam(); W.obj.vel={x=0,y=0,z=0}; W.obj.dh=0; W.obj.pos={x=90000,y=0,z=90000}
  local AC={}
  local function ac(id,grp,p,v) AC[id]={Name=grp,GroupName=grp,UnitName=grp..'-1',Type={level1=1,level2=1},Position=p,shown=p,v=v,Heading=0,Pitch=0,Bank=0} end
  LoGetWorldObjects=function() local r={}; for k,v in pairs(AC) do r[k]={Name=v.Name,GroupName=v.GroupName,UnitName=v.UnitName,Type=v.Type,Position=v.shown} end; return r end
  W.env.LoGetWorldObjects=LoGetWorldObjects
  LoGetObjectById=function(id) local v=AC[id]; return v and {Name=v.Name,Type=v.Type,Position=v.shown} end; W.env.LoGetObjectById=LoGetObjectById
  ac(1,'A',{x=1500,y=300,z=-800},{x=0,y=0,z=200}); ac(2,'B',{x=1800,y=300,z=900},{x=0,y=0,z=-180})
  local frame0=W.frame; local T=0; local lastU=-1
  W.frame=function(n) for i=1,n do T=T+1/60; for _,a in pairs(AC) do a.Position={x=a.Position.x+a.v.x/60,y=a.Position.y,z=a.Position.z+a.v.z/60} end
     if T-lastU>=upd-1e-9 then for _,a in pairs(AC) do a.shown=a.Position end; lastU=T end; frame0(1) end end
  W.cam={p={x=0,y=300,z=0},x={x=1,y=0,z=0},y={x=0,y=1,z=0}}; W.cam.z=cross(W.cam.x,W.cam.y)
  W.frame(10); W.button(true,5006); W.frame(2); W.button(false,5006); W.frame(300)
  local function err(id) local a=AC[id].Position; local d={x=a.x-W.cam.p.x,y=a.y-W.cam.p.y,z=a.z-W.cam.p.z}; local n=math.sqrt(dot(d,d)); return math.deg(math.acos(math.max(-1,math.min(1,dot(d,W.cam.x)/n)))) end
  local first=(err(1)<err(2)) and 1 or 2; local other=3-first
  W.button(true,5004); W.frame(2); W.button(false,5004)
  local prevF=W.cam.x; local maxAcc, prevStep = 0, nil; local errs={}
  for i=1,60*9 do W.frame(1); local s=math.deg(math.acos(math.max(-1,math.min(1,dot(prevF,W.cam.x))))); if prevStep then maxAcc=math.max(maxAcc, math.abs(s-prevStep)) end; prevStep=s; prevF=W.cam.x; if i%60==0 then errs[#errs+1]=string.format('%.1f',err(other)) end end
  print(string.format('%s: error tras el salto (cada s): %s | max cambio de velocidad angular por fotograma %.3f grados', label, table.concat(errs,' '), maxAcc))
end
run(0, 1/60, 'lead 0, posiciones cada fotograma')
run(0, 0.1, 'lead 0, posiciones cada 0.1 s')
run(1, 0.1, 'lead 1, posiciones cada 0.1 s')
""")
shutil.rmtree(DIR,ignore_errors=True)
