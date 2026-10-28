import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))) if os.path.basename(os.path.dirname(os.path.abspath(__file__))) == 'configurador' else os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, sys, tempfile, os
from lupa.lua51 import LuaRuntime
SRC=sys.argv[1] if len(sys.argv)>1 else MOD
DIR=tempfile.mkdtemp(prefix='dcs_bm_')+'/'
for sub in ('Scripts/Hooks','Scripts/Camera6DOF','Logs','Config'): os.makedirs(DIR+sub,exist_ok=True)
for rel in ('Scripts/Hooks/Camera6DOF-hook.lua','Scripts/Camera6DOF/shared.lua','Scripts/Camera6DOF/export.lua','Scripts/Camera6DOF/bookmarks.lua','Scripts/Camera6DOF/switch_instance.ps1'): shutil.copy(SRC+rel,DIR+rel)
lua=LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR=DIR; lua.globals().MODE_N=sys.argv[2] if len(sys.argv)>2 else '1'
def pymk(p): os.makedirs(p,exist_ok=True); return True
lua.globals().PYMK=pymk
lua.execute(open(os.path.join(os.path.dirname(__file__),'harness_bm.lua')).read())
lua.execute(r"""
local CFG = "return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, track={button={src='JOY_BTN6'},toggle=true,radius=100,smoothing=0.25,rate=180,lead=0.25} }"
writeFile(DIR..'Config/Camera6DOF.lua',CFG)
local W=newWorld(); W.freecam()
W.obj.vel={x=120,y=0,z=40}; W.obj.dh=0
local o=W.obj.pos
W.cam={p={x=o.x-100,y=o.y+30,z=o.z+400},x={x=0,y=0,z=-1},y={x=0,y=1,z=0},z={x=1,y=0,z=0}}
-- posiciones "de red": se congelan y solo se actualizan cada N fotogramas
local N=tonumber(MODE_N) or 1
local held=nil; local cnt=0
local baseW, baseB = LoGetWorldObjects, LoGetObjectById
local function snap() local r=baseW(); for k,v in pairs(r) do if k==16777472 then v.Position={x=W.obj.pos.x+(math.random()-0.5),y=W.obj.pos.y+(math.random()-0.5),z=W.obj.pos.z+(math.random()-0.5)} end end; return r end
local cur=snap()
LoGetWorldObjects=function() return cur end
LoGetObjectById=function(id) return cur[id] end
local oldFrame=W.frame
W.frame=function(n) for i=1,(n or 1) do cnt=cnt+1; if cnt%N==0 or math.random()<0.15 then cur=snap() end; oldFrame(1) end end
W.frame(30)
W.button(true,5006); W.frame(2); W.button(false,5006); W.frame(240)
local prev=W.cam.x; local rates={}
for i=1,300 do W.frame(1); local c=math.max(-1,math.min(1,dot(prev,W.cam.x))); rates[#rates+1]=math.deg(math.acos(c)); prev=W.cam.x end
local m=0 for _,r in ipairs(rates) do m=m+r end m=m/#rates
local v=0 for i=2,#rates-1 do v=v+math.abs(rates[i+1]-2*rates[i]+rates[i-1]) end v=v/(#rates-2)
-- error medio de apuntado al avion real
local t={} for i=1,24 do t[#t+1]=string.format("%.4f",rates[i]) end print("SEQ "..table.concat(t," "))
print(string.format('RESULT N=%d mean_rate=%.4f deg/frame jitter_std=%.5f ratio=%.3f', N, m, v, v/m))
""")
shutil.rmtree(DIR,ignore_errors=True)
