import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))) if os.path.basename(os.path.dirname(os.path.abspath(__file__))) == 'configurador' else os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import sys
from lupa.lua51 import LuaRuntime
SRC=sys.argv[1]
L=LuaRuntime(unpack_returned_tuples=True)
L.execute("package.preload['lfs']=function() return {writedir=function() return '/tmp/' end, mkdir=function() end, attributes=function() end} end")
r=L.execute(r'''
local T=0
local pos={x=0,y=1000,z=0}; local shown=pos
local UPD=%s
local lastU=-1
LoGetWorldObjects=function() return {[1]={Name='A',Type={level1=1},Position=shown}} end
LoGetObjectById=function(id) return {Name='A',Type={level1=1},Position=shown} end
LoGetCameraPosition=function() return nil end
local f=assert(loadfile('%s'))
local M=f()({log=function() end, now=function() return T end})
M.setTrack(true,100,0,0.8)
local out={}
for i=1,600 do
  T=i/60
  pos={x=200*T,y=1000,z=0}
  if T-lastU>=UPD-1e-9 then shown=pos; lastU=T end
  local P=M.trackPoint({x=0,y=0,z=0},T,100,0,0.8)
  if i%%30==0 and P then out[#out+1]=string.format('t=%%.1f lag=%%.1f m', T, pos.x-P.x) end
end
return table.concat(out,' | ')
''' % (sys.argv[2], SRC+'Scripts/Camera6DOF/bookmarks.lua'))
print(r)
