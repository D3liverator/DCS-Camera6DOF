import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
# v0.4.2: transiciones entre vistas con FOV suave, y de F11 a Ctrl der.+F2 mirando al avion de destino durante el viaje
import shutil, tempfile
from lupa.lua51 import LuaRuntime
SRC=sys.argv[1] if len(sys.argv)>1 else MOD
HERE=os.path.dirname(os.path.abspath(__file__))
DIR=tempfile.mkdtemp(prefix='dcs_vtfov_')+'/'
for sub in ('Scripts/Hooks','Scripts/Camera6DOF','Logs','Config'): os.makedirs(DIR+sub,exist_ok=True)
shutil.copy(SRC+'Scripts/Hooks/Camera6DOF-hook.lua',DIR+'Scripts/Hooks/')
for f in os.listdir(SRC+'Scripts/Camera6DOF'): shutil.copy(SRC+'Scripts/Camera6DOF/'+f, DIR+'Scripts/Camera6DOF/'+f)
lua=LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR=DIR
lua.globals().PYMK=lambda p: (os.makedirs(p,exist_ok=True), True)[1]
lua.execute(open(HERE+'/harness_net.lua').read()); lua.execute(open(HERE+'/harness_bm.lua').read())
lua.execute(r"""
writeFile(DIR..'Config/Camera6DOF.lua',"return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, external_views=true, view_transition={duration=2, duration_long=2, max_distance=20000, look_origin=true} }")
local function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
local function dist(a,b) local d={x=a.x-b.x,y=a.y-b.y,z=a.z-b.z}; return math.sqrt(dot(d,d)) end
local function nrm(v) local n=math.sqrt(dot(v,v)); return {x=v.x/n,y=v.y/n,z=v.z/n} end
local function setcam(p,F,U) W.cam={p=p,x=F,y=U}; W.cam.z=cross(F,U) end
W=newWorld(); W.freecam(); W.obj.vel={x=0,y=0,z=0}; W.obj.dh=0
local o=W.obj.pos
local P0={x=o.x-1500,y=o.y+300,z=o.z+600}; local F0=nrm({x=0,y=0,z=1})
setcam(P0,F0,{x=0,y=1,z=0}); W.fov=20; W.frame(60)
local function look() return dot(nrm(W.cam.x), nrm({x=W.obj.pos.x-W.cam.p.x,y=W.obj.pos.y-W.cam.p.y,z=W.obj.pos.z-W.cam.p.z})) end
-- F11 (FOV 20) -> Ctrl der.+F2: DCS pone la camara de objeto junto al avion y su FOV (78)
local fr=W.objFrame(); local Fd=nrm({x=fr.x.x+0.3,y=fr.x.y-0.2,z=fr.x.z+0.4})
setcam({x=fr.p.x-30,y=fr.p.y+5,z=fr.p.z},Fd,{x=0,y=1,z=0}); W.cam.y=nrm(cross(cross(Fd,{x=0,y=1,z=0}),Fd)); W.cam.z=cross(W.cam.x,W.cam.y); W.attach()
local dLocal=W.toLocal(W.cam)
W.leave(); W.objcam(); W.fov=78
local fovs, minLook, n = {}, 1, 0
for i=1,150 do
  W.frame(1); fovs[i]=W.fov
  if i>=50 and i<=90 then n=n+1; local c=look(); if c<minLook then minLook=c end end
end
W.frame(60)
check('F1. el FOV va suave de 20 a 78 (a mitad, entre los dos)', fovs[60]>25 and fovs[60]<73, string.format('%.1f %.1f %.1f', fovs[10], fovs[60], fovs[150]))
check('F2. al final, el FOV de la vista de objeto (78)', math.abs(W.fov-78)<0.5, W.fov)
check('L1. durante el viaje (de 0.8 a 1.5 s) mira al avion de destino', n>0 and minLook>0.995, minLook)
local L=W.toLocal(W.cam)
check('L2. termina en el encuadre de la vista de objeto', dist(L.p,dLocal.p)<0.05 and dot(nrm(L.x),nrm(dLocal.x))>0.9999, dot(nrm(L.x),nrm(dLocal.x)))
-- vuelta a F11: DCS pone FOV 78 en la camara libre; el mod vuelve al FOV de la F11 de antes (20)
W.att=nil; W.leave(); W.freecam(); W.fov=78
for i=1,60 do W.frame(1); if i==60 then fovs.mid=W.fov end end
W.frame(150)
check('F3. de vuelta en F11 el FOV vuelve suave al de la F11 de antes (20)', fovs.mid<75 and fovs.mid>22 and math.abs(W.fov-20)<0.5, string.format('%.1f -> %.1f', fovs.mid, W.fov))
check('F4. y la posicion es la de la F11 de antes', dist(W.cam.p,P0)<0.5, dist(W.cam.p,P0))
local hl=slurp(DIR..'Logs/Camera6DOF_Hook.log'); local el=slurp(DIR..'Logs/Camera6DOF_Export.log')
check('F5. los logs lo anotan', hl:find('transicion de vista: FOV 20.0 -> 78.0',1,true)~=nil and el:find('mirando al objeto de destino',1,true)~=nil, hl:match('[^\n]*FOV [%d%.]+ %->[^\n]*'))
check('F6. sin errores', not hl:find('ERROR') and not el:find('ERROR'), (hl..el):match('ERROR[^\n]*'))
""")
shutil.rmtree(DIR,ignore_errors=True)
