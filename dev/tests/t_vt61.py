import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile
from lupa.lua51 import LuaRuntime
SRC=sys.argv[1] if len(sys.argv)>1 else MOD
DIR=tempfile.mkdtemp(prefix='dcs_bm_')+'/'
for sub in ('Scripts/Hooks','Scripts/Camera6DOF','Logs','Config'): os.makedirs(DIR+sub,exist_ok=True)
for rel in ('Scripts/Hooks/Camera6DOF-hook.lua','Scripts/Camera6DOF/shared.lua','Scripts/Camera6DOF/export.lua','Scripts/Camera6DOF/link.lua','Scripts/Camera6DOF/vec.lua','Scripts/Camera6DOF/views.lua','Scripts/Camera6DOF/transition.lua','Scripts/Camera6DOF/freecam.lua','Scripts/Camera6DOF/director.lua','Scripts/Camera6DOF/recorder.lua','Scripts/Camera6DOF/chase.lua', 'Scripts/Camera6DOF/motion.lua','Scripts/Camera6DOF/hook_input.lua','Scripts/Camera6DOF/hook_instance.lua','Scripts/Camera6DOF/hook_zoom.lua','Scripts/Camera6DOF/hook_viewcmd.lua','Scripts/Camera6DOF/hook_remote.lua','Scripts/Camera6DOF/bm_files.lua','Scripts/Camera6DOF/bm_world.lua','Scripts/Camera6DOF/bm_nav.lua','Scripts/Camera6DOF/bm_track.lua','Scripts/Camera6DOF/bm_groups.lua','Scripts/Camera6DOF/bookmarks.lua','Scripts/Camera6DOF/switch_instance.ps1'): shutil.copy(SRC+rel,DIR+rel)
lua=LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR=DIR
def pymk(p): os.makedirs(p,exist_ok=True); return True
lua.globals().PYMK=pymk
lua.execute(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'harness_net.lua')).read()); lua.execute(open(os.path.join(os.path.dirname(__file__),'harness_bm.lua')).read())
lua.execute(r"""
-- v0.3.62: de F2 / Ctrl der.+F2 a F11, la camara viaja y llega mirando al avion de partida (look_origin) y al llegar se activa el
-- seguimiento de ese grupo (track_origin)
local CFG = "return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, external_views=true, track={toggle=true}, view_transition={duration=1.5, duration_long=2.5, max_distance=20000, look_origin=true, track_origin=true} }"
local function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
writeFile(DIR..'Config/Camera6DOF.lua',CFG)
local W=newWorld(); W.freecam(); W.obj.vel={x=0,y=0,z=0}; W.obj.dh=0
local function dist(a,b) local d={x=a.x-b.x,y=a.y-b.y,z=a.z-b.z}; return math.sqrt(dot(d,d)) end
local function nrm(v) local n=math.sqrt(dot(v,v)); return {x=v.x/n,y=v.y/n,z=v.z/n} end
local function setcam(p,F,U) W.cam={p=p,x=F,y=U}; W.cam.z=cross(F,U) end
local function look() return dot(nrm(W.cam.x), nrm({x=W.obj.pos.x-W.cam.p.x,y=W.obj.pos.y-W.cam.p.y,z=W.obj.pos.z-W.cam.p.z})) end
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
    if i>=30 and i<=100 then n=n+1; local c=look(); if c<minLook then minLook=c end end
    if i==45 then mid=dist(W.cam.p,P0) end
  end
  W.frame(30)
  check(label..'a. durante el viaje (desde el primer cuarto) mira al avion de partida', n>0 and mid>200 and minLook>0.995, minLook..' '..tostring(mid))
  check(label..'b. llega a la posicion de F11 de antes, mirando al avion (no a la orientacion de antes)', dist(W.cam.p,P0)<1 and look()>0.999 and dot(nrm(W.cam.x),F0)<0.9, dist(W.cam.p,P0)..' '..look())
  -- con el seguimiento activado, si el avion se mueve la camara lo sigue
  W.obj.vel={x=300,y=0,z=0}; W.frame(240)
  check(label..'c. seguimiento activo: el avion se mueve y la camara lo sigue mirando', look()>0.9995, look())
  W.obj.vel={x=0,y=0,z=0}
end
run('N1', 'f2')
local hl=slurp(DIR..'Logs/Camera6DOF_Hook.log')
check('N1d. el hook activa el seguimiento', hl:find('seguimiento ACTIVADO (grupo de partida)',1,true)~=nil, hl:sub(-300))
send=nil
run('N2', 'object')
local el=slurp(DIR..'Logs/Camera6DOF_Export.log')
check('N3. el log de Export lo anota', el:find('mirando al',1,true)~=nil and el:find('se activa el seguimiento',1,true)~=nil, el:match('[^\n]*mirando al[^\n]*'))
check('N4. sin errores', not el:find('ERROR') and not slurp(DIR..'Logs/Camera6DOF_Hook.log'):find('ERROR'), el:match('ERROR[^\n]*'))
""")
shutil.rmtree(DIR,ignore_errors=True)
