import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))) if os.path.basename(os.path.dirname(os.path.abspath(__file__))) == 'configurador' else os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, sys, tempfile, os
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
local CFG = "return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, external_views=true, view_transition={duration=1.0, max_distance=3000} }"
local function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
writeFile(DIR..'Config/Camera6DOF.lua',CFG)
local W=newWorld(); W.freecam(); W.obj.vel={x=100,y=0,z=0}; W.obj.dh=0
local function nrm(v) local n=math.sqrt(dot(v,v)); return {x=v.x/n,y=v.y/n,z=v.z/n} end
local function dist(a,b) local d={x=a.x-b.x,y=a.y-b.y,z=a.z-b.z}; return math.sqrt(dot(d,d)) end
local o=W.obj.pos
W.cam={p={x=o.x-800,y=o.y+50,z=o.z},x={x=1,y=0,z=0},y={x=0,y=1,z=0}}; W.cam.z=cross(W.cam.x,W.cam.y)
W.frame(30)
-- V1: F11 -> vista de objeto (DCS: capa CameraObject y camara pegada al avion a 30 m)
local P0={x=W.cam.p.x,y=W.cam.p.y,z=W.cam.p.z}
W.leave(); W.objcam()
local fr=W.objFrame()
W.cam={p={x=fr.p.x-30,y=fr.p.y+5,z=fr.p.z},x={x=1,y=0,z=0},y={x=0,y=1,z=0}}; W.cam.z=cross(W.cam.x,W.cam.y)
W.attach()
local destLocal=W.toLocal(W.cam)
W.frame(1)
local d1=dist(W.cam.p,P0)
check('V1a. el primer fotograma sigue en la pose anterior', d1<5, d1)
local maxStep, prev=0, W.cam.p
local mid
for i=1,58 do W.frame(1); local s=dist(W.cam.p,prev); if s>maxStep then maxStep=s end; prev=W.cam.p; if i==30 then mid=W.toLocal(W.cam) end end
check('V1b. viaja suave (paso maximo por fotograma)', maxStep<40, maxStep)
check('V1c. a mitad todavia no ha llegado', math.abs(mid.p.x-destLocal.p.x)+math.abs(mid.p.z-destLocal.p.z)>50, mid.p.x)
W.frame(40)
local L=W.toLocal(W.cam)
check('V1d. al final queda exactamente en la pose de DCS respecto al avion', dist(L.p,destLocal.p)<0.05 and dot(L.x,destLocal.x)>0.99999, dist(L.p,destLocal.p))
W.frame(60); L=W.toLocal(W.cam)
check('V1e. y la vista sigue pegada al avion', dist(L.p,destLocal.p)<0.05, dist(L.p,destLocal.p))
-- V2: objeto -> F11: el origen viaja con el avion, el destino es fijo
local Pobj={x=W.cam.p.x,y=W.cam.p.y,z=W.cam.p.z}
W.att=nil; W.leave(); W.freecam()
local fr2=W.objFrame()
local dest={x=fr2.p.x+200,y=fr2.p.y+40,z=fr2.p.z+300}
W.cam={p={x=dest.x,y=dest.y,z=dest.z},x=nrm({x=-1,y=0,z=-1}),y={x=0,y=1,z=0}}; W.cam.z=cross(W.cam.x,W.cam.y)
W.frame(1)
check('V2a. empieza donde estaba (pegada al avion)', dist(W.cam.p,Pobj)<5, dist(W.cam.p,Pobj))
W.frame(70)
check('V2b. al final, en la camara libre de DCS', dist(W.cam.p,dest)<0.05, dist(W.cam.p,dest))
-- V3: salto sin cambio de vista (p.ej. otro avion en la misma vista): sin transicion, la pose nueva queda enseguida
local J={x=W.cam.p.x+1200,y=W.cam.p.y,z=W.cam.p.z}
W.cam={p=J,x=W.cam.x,y=W.cam.y,z=W.cam.z}
W.frame(20)
check('V3. salto sin cambio de vista: queda la pose nueva (en <= 0.3 s)', dist(W.cam.p,J)<0.05, dist(W.cam.p,J))

local el=slurp(DIR..'Logs/Camera6DOF_Export.log')
check('V3b. el log no anota transicion para ese salto', select(2,el:gsub('transicion de vista: [a-z]+ %-> ',''))==2, select(2,el:gsub('transicion de vista: [a-z]+ %-> ','')))
-- V4: F11 -> cabina (sin capa, camara pegada al avion a < 12 m): sin transicion
W.leave(); local fr3=W.objFrame(); W.cam={p={x=fr3.p.x+1,y=fr3.p.y+1,z=fr3.p.z},x=fr3.x,y=fr3.y,z=fr3.z}; W.attach()
local cpos=W.toLocal(W.cam)
W.frame(3)
check('V4. a cabina: sin transicion', dist(W.toLocal(W.cam).p,cpos.p)<0.05, dist(W.toLocal(W.cam).p,cpos.p))
-- V5: mas lejos que max_distance: corte directo
W.att=nil; W.freecam(); W.cam={p={x=0,y=5000,z=0},x={x=1,y=0,z=0},y={x=0,y=1,z=0}}; W.cam.z=cross(W.cam.x,W.cam.y)
W.frame(2)
check('V5. salto de > max_distance: sin transicion', dist(W.cam.p,{x=0,y=5000,z=0})<0.05, dist(W.cam.p,{x=0,y=5000,z=0}))

-- V7: F11 -> F2 (sin capa), con el aviso del cambio de vista 3 fotogramas DESPUES del salto
W.att=nil; W.cam={p={x=W.obj.pos.x-600,y=W.obj.pos.y+80,z=W.obj.pos.z+100},x={x=1,y=0,z=0},y={x=0,y=1,z=0}}; W.cam.z=cross(W.cam.x,W.cam.y)
W.frame(30)
local Q0={x=W.cam.p.x,y=W.cam.p.y,z=W.cam.p.z}
local fr4=W.objFrame(); W.cam={p={x=fr4.p.x-25,y=fr4.p.y+8,z=fr4.p.z+10},x={x=1,y=0,z=0},y={x=0,y=1,z=0}}; W.cam.z=cross(W.cam.x,W.cam.y); W.attach()
local dl=W.toLocal(W.cam)
W.frame(1); local h1=dist(W.cam.p,Q0)
W.frame(2); W.leave(); W.frame(1)
check('V7a. salto antes del aviso: se aguanta la pose anterior hasta el aviso', h1<5, h1)
W.frame(15); local m7=W.toLocal(W.cam)
check('V7b. hacia F2 desde ~600 m no hay transicion (DCS 2.9.31): ya esta en la F2', dist(m7.p,dl.p)<0.05, dist(m7.p,dl.p))
W.frame(80); local e7=W.toLocal(W.cam)
check('V7c. y termina pegada al avion en la pose de F2', dist(e7.p,dl.p)<0.05, dist(e7.p,dl.p))

-- V8: durante una transicion F11 -> objeto, el usuario vuelve a F11 (DCS salta otra vez): nueva transicion hacia la camara libre
W.att=nil; W.cam={p={x=W.obj.pos.x-700,y=W.obj.pos.y+60,z=W.obj.pos.z},x={x=1,y=0,z=0},y={x=0,y=1,z=0}}; W.cam.z=cross(W.cam.x,W.cam.y)
W.frame(30)
local F0={x=W.cam.p.x,y=W.cam.p.y,z=W.cam.p.z}
W.leave(); W.objcam(); local fr5=W.objFrame(); W.cam={p={x=fr5.p.x-30,y=fr5.p.y,z=fr5.p.z},x={x=1,y=0,z=0},y={x=0,y=1,z=0}}; W.cam.z=cross(W.cam.x,W.cam.y); W.attach()
W.frame(20)
W.att=nil; W.leave(); W.freecam(); local F2p={x=W.obj.pos.x+400,y=W.obj.pos.y+200,z=W.obj.pos.z-300}
W.cam={p=F2p,x={x=0,y=0,z=1},y={x=0,y=1,z=0}}; W.cam.z=cross(W.cam.x,W.cam.y)
W.frame(1); local mid8=W.cam.p
W.frame(80)
check('V8. cambio de vista en plena transicion: arranca otra y termina en la camara libre nueva', dist(W.cam.p,F2p)<0.05 and dist(mid8,F2p)>100, dist(W.cam.p,F2p))
el=slurp(DIR..'Logs/Camera6DOF_Export.log')
check('V6. sin errores', not el:find('ERROR') and not slurp(DIR..'Logs/Camera6DOF_Hook.log'):find('ERROR'), el:match('ERROR[^\n]*'))
print((el:gsub('[^\n]*mueve:[^\n]*\n','')):sub(-900))
""")
shutil.rmtree(DIR,ignore_errors=True)
