# v0.6.6: transicion F2 -> F2 de otro avion (boton de F2 estando en F2) y sin fotogramas de la vista nueva cuando la pide el mod
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile
from lupa.lua51 import LuaRuntime
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
DIR = tempfile.mkdtemp(prefix='dcs_shift_') + '/'
for sub in ('Scripts/Hooks', 'Scripts/Camera6DOF', 'Logs', 'Config'): os.makedirs(DIR + sub, exist_ok=True)
for rel in ('Scripts/Hooks/Camera6DOF-hook.lua', 'Scripts/Camera6DOF/shared.lua', 'Scripts/Camera6DOF/export.lua', 'Scripts/Camera6DOF/link.lua','Scripts/Camera6DOF/vec.lua','Scripts/Camera6DOF/views.lua','Scripts/Camera6DOF/transition.lua','Scripts/Camera6DOF/freecam.lua','Scripts/Camera6DOF/director.lua','Scripts/Camera6DOF/recorder.lua','Scripts/Camera6DOF/chase.lua', 'Scripts/Camera6DOF/motion.lua','Scripts/Camera6DOF/hook_input.lua','Scripts/Camera6DOF/hook_instance.lua','Scripts/Camera6DOF/hook_zoom.lua','Scripts/Camera6DOF/hook_viewcmd.lua','Scripts/Camera6DOF/hook_remote.lua','Scripts/Camera6DOF/bm_files.lua','Scripts/Camera6DOF/bm_world.lua','Scripts/Camera6DOF/bm_nav.lua','Scripts/Camera6DOF/bm_track.lua','Scripts/Camera6DOF/bm_groups.lua',
            'Scripts/Camera6DOF/bookmarks.lua', 'Scripts/Camera6DOF/switch_instance.ps1'):
    shutil.copy(SRC + rel, DIR + rel)
lua = LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR = DIR
lua.globals().PYMK = lambda p: (os.makedirs(p, exist_ok=True), True)[1]
T = os.path.dirname(os.path.abspath(__file__))
lua.execute(open(T + '/harness_net.lua').read()); lua.execute(open(T + '/harness_bm.lua').read())
lua.execute(r"""
local function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
local function dist(a,b) local d={x=a.x-b.x,y=a.y-b.y,z=a.z-b.z}; return math.sqrt(dot(d,d)) end
cfgfile("return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, external_views=true, "..
  "external_min_distance=12, axes={ forward={src='JOY_Y'} }, bookmarks={duration=1}, view_transition={duration=1, duration_long=1, max_distance=20000} }")
local W=newWorld(); W.obj.vel={x=0,y=0,z=0}; W.obj.dh=0; W.obj.b=0; W.obj.p=0; W.obj.h=0
local o=W.obj.pos
local B={x=o.x+120,y=o.y,z=o.z}
local base=W.env.LoGetWorldObjects
local function world() local r=base(); r[16777999]=nil; r[16778000]={Name='F-16C',GroupName='Viper-2',UnitName='Viper-2-1',Type={level1=1},Position=B,Heading=0,Pitch=0,Bank=0}; return r end
W.env.LoGetWorldObjects=world; LoGetWorldObjects=world
local byid=W.env.LoGetObjectById
W.env.LoGetObjectById=function(id) if id==16778000 then return world()[id] end return byid(id) end; LoGetObjectById=W.env.LoGetObjectById
local F0,U0={x=1,y=0,z=0},{x=0,y=1,z=0}
local function setcam(p) W.cam={p=p,x=F0,y=U0,z=cross(F0,U0)} end
-- F2 del avion A
setcam({x=o.x-40,y=o.y+5,z=o.z}); W.frame(60)
local P0={x=W.cam.p.x,y=W.cam.p.y,z=W.cam.p.z}
-- 1) F2 estando en F2 (boton del mod): DCS pasa al F2 del avion B
W.env.Camera6DOF_BM('view','f2','',0,0,8); W.frame(1)
local P1={x=B.x-40,y=B.y+5,z=B.z}
setcam(P1); W.frame(1)
check('H1. el fotograma siguiente al salto vuelve a la pose anterior (no se ve el F2 nuevo)', dist(W.cam.p,P0)<1, dist(W.cam.p,P0))
W.frame(30)
local mid=dist(W.cam.p,P0)
W.frame(150)
local e=slurp(DIR..'Logs/Camera6DOF_Export.log')
check('H2. viaja suave hasta el F2 del otro avion', mid>20 and mid<100 and dist(W.cam.p,P1)<0.5, string.format('%.1f %.2f',mid,dist(W.cam.p,P1)))
check('H3. el log lo anota', e:find('none -> none, 120 m',1,true) and e:find('F2 de otro avion',1,true), e:sub(-500))
-- 2) F2 -> Ctrl der.+F2 pedido por el mod, con el aviso de capa tarde (3 fotogramas despues del salto)
local P2={x=W.cam.p.x,y=W.cam.p.y,z=W.cam.p.z}
W.env.Camera6DOF_BM('view','object','',0,0,1708); W.frame(1)
local P3={x=B.x+30,y=B.y+10,z=B.z+30}
setcam(P3); W.frame(1)
check('H4. F2 -> vista de objeto pedida por el mod: sin fotogramas de la vista nueva antes del aviso', dist(W.cam.p,P2)<1, dist(W.cam.p,P2))
W.frame(2); W.objcam(); W.frame(150)
check('H5. y termina en la vista de objeto', dist(W.cam.p,P3)<0.5, dist(W.cam.p,P3))
-- 3) F2 estando en F2 hacia un avion a mas de 200 m: sin transicion (DCS se quedaria con la distancia del viaje)
W.leave(); setcam({x=B.x-40,y=B.y+5,z=B.z}); W.frame(60)
local far={x=o.x+3000,y=o.y,z=o.z}; B.x=far.x
W.env.Camera6DOF_BM('view','f2','',0,0,8); W.frame(1)
local P4={x=far.x-40,y=far.y+5,z=far.z}; setcam(P4); W.frame(60)
e=slurp(DIR..'Logs/Camera6DOF_Export.log')
check('H6. F2 de un avion lejano: sin transicion, se queda el F2 de DCS', dist(W.cam.p,P4)<0.5, dist(W.cam.p,P4))
-- 4) v0.6.7: F2 otra vez (boton del mod) en mitad de la transicion hacia F2: DCS pasa a otro avion y la F2 se queda con el (antes
-- se seguia la transicion hacia el F2 anterior y la F2 nueva quedaba lejos de su avion)
B.x=o.x+120
W.objcam(); setcam({x=o.x+30,y=o.y+10,z=o.z+30}); W.attach(); W.frame(60)
W.env.Camera6DOF_BM('view','f2','',0,0,8); W.frame(1)
W.leave(); setcam({x=o.x-40,y=o.y+5,z=o.z}); W.attach(); W.frame(40)
W.env.Camera6DOF_BM('view','f2','',0,0,8); W.frame(1)
local P5={x=B.x-40,y=B.y+5,z=B.z}; setcam(P5); W.attach(); W.frame(400)
local A5={x=o.x-40,y=o.y+5,z=o.z}
check('H8. F2 en mitad de la transicion hacia F2: termina en el F2 del avion nuevo', dist(W.cam.p,P5)<1 and dist(W.cam.p,A5)>50, string.format('%.1f %.1f',dist(W.cam.p,P5),dist(W.cam.p,A5)))
e=slurp(DIR..'Logs/Camera6DOF_Export.log')
check('H7. sin errores', not e:find('ERROR'))
""")
