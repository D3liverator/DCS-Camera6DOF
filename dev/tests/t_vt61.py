import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile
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
-- v0.3.61: de F2 / Ctrl der.+F2 a F11, la camara viaja mirando al avion de partida (view_transition.look_origin)
local CFG = "return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, external_views=true, view_transition={duration=1.5, duration_long=2.5, max_distance=20000, look_origin=true} }"
local function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
writeFile(DIR..'Config/Camera6DOF.lua',CFG)
local W=newWorld(); W.freecam(); W.obj.vel={x=0,y=0,z=0}; W.obj.dh=0
local function dist(a,b) local d={x=a.x-b.x,y=a.y-b.y,z=a.z-b.z}; return math.sqrt(dot(d,d)) end
local function nrm(v) local n=math.sqrt(dot(v,v)); return {x=v.x/n,y=v.y/n,z=v.z/n} end
local function setcam(p,F,U) W.cam={p=p,x=F,y=U}; W.cam.z=cross(F,U) end
local function run(label, toView)
  W.att=nil; W.leave(); W.freecam()
  local o=W.obj.pos
  local P0={x=o.x-1500,y=o.y+300,z=o.z+600}; local F0=nrm({x=0,y=0,z=1})
  setcam(P0,F0,{x=0,y=1,z=0}); W.frame(60)
  W.leave(); local fr=W.objFrame(); setcam({x=fr.p.x-30,y=fr.p.y+5,z=fr.p.z},{x=1,y=0,z=0},{x=0,y=1,z=0}); W.attach()
  if toView=='object' then W.objcam() end
  W.frame(120)
  W.att=nil; W.leave(); W.freecam()
  local minLook, n, mid = 1, 0, nil
  for i=1,100 do
    W.frame(1)
    local toA=nrm({x=W.obj.pos.x-W.cam.p.x,y=W.obj.pos.y-W.cam.p.y,z=W.obj.pos.z-W.cam.p.z})
    if i>=30 and i<=60 then n=n+1; local c=dot(nrm(W.cam.x),toA); if c<minLook then minLook=c end end
    if i==45 then mid=dist(W.cam.p,P0) end
  end
  W.frame(60)
  check(label..'a. a mitad del viaje (lejos de la F11) mira al avion de partida', n>0 and mid>200 and minLook>0.995, minLook..' '..tostring(mid))
  check(label..'b. termina en la pose de F11 de antes, con su orientacion', dist(W.cam.p,P0)<0.05 and dot(nrm(W.cam.x),F0)>0.9999, dist(W.cam.p,P0))
end
run('N1', 'f2')
run('N2', 'object')
local el=slurp(DIR..'Logs/Camera6DOF_Export.log')
check('N3. el log lo anota (mirando a ...)', el:find('mirando a',1,true)~=nil, el:match('[^\n]*mirando a[^\n]*'))
check('N4. sin errores', not el:find('ERROR') and not slurp(DIR..'Logs/Camera6DOF_Hook.log'):find('ERROR'), el:match('ERROR[^\n]*'))
""")
shutil.rmtree(DIR,ignore_errors=True)
