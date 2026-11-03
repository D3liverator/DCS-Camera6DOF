import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
# Contrato del canal hook <-> Export (fase 1 de la refactorizacion): lo que el usuario ve tiene que funcionar igual en un
# jugador (MP=false) y en multijugador (MP=true: net.dostring_in('export') no llega).
import shutil, tempfile
from lupa.lua51 import LuaRuntime
SRC=sys.argv[1] if len(sys.argv)>1 else MOD
for MP in (False, True):
    DIR=tempfile.mkdtemp(prefix='dcs_canal_')+'/'
    for sub in ('Scripts/Hooks','Scripts/Camera6DOF','Logs','Config'): os.makedirs(DIR+sub,exist_ok=True)
    for rel in ('Scripts/Hooks/Camera6DOF-hook.lua','Scripts/Camera6DOF/shared.lua','Scripts/Camera6DOF/export.lua','Scripts/Camera6DOF/link.lua','Scripts/Camera6DOF/vec.lua','Scripts/Camera6DOF/views.lua','Scripts/Camera6DOF/transition.lua','Scripts/Camera6DOF/freecam.lua','Scripts/Camera6DOF/director.lua','Scripts/Camera6DOF/recorder.lua','Scripts/Camera6DOF/chase.lua', 'Scripts/Camera6DOF/motion.lua','Scripts/Camera6DOF/hook_input.lua','Scripts/Camera6DOF/hook_instance.lua','Scripts/Camera6DOF/hook_zoom.lua','Scripts/Camera6DOF/hook_viewcmd.lua','Scripts/Camera6DOF/hook_remote.lua','Scripts/Camera6DOF/bm_files.lua','Scripts/Camera6DOF/bm_world.lua','Scripts/Camera6DOF/bm_nav.lua','Scripts/Camera6DOF/bm_track.lua','Scripts/Camera6DOF/bm_groups.lua','Scripts/Camera6DOF/bookmarks.lua','Scripts/Camera6DOF/switch_instance.ps1'): shutil.copy(SRC+rel,DIR+rel)
    for rel in os.listdir(SRC+'Scripts/Camera6DOF'):
        if rel.endswith('.lua') and not os.path.exists(DIR+'Scripts/Camera6DOF/'+rel): shutil.copy(SRC+'Scripts/Camera6DOF/'+rel, DIR+'Scripts/Camera6DOF/'+rel)
    lua=LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR=DIR; lua.globals().MP=MP
    lua.globals().PYMK=lambda p: (os.makedirs(p,exist_ok=True), True)[1]
    lua.execute(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'harness_net.lua')).read()); lua.execute(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'harness_bm.lua')).read())
    lua.globals().TAG='MP' if MP else 'SP'
    lua.execute(r"""
local CFG = "return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, external_views=true, axes={forward={src='JOY_Y'}}, speed={move=50,turn=40}, track={toggle=true}, bookmarks={duration=0.5}, view_transition={duration=0.8, duration_long=2.5, max_distance=20000} }"
local function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
writeFile(DIR..'Config/Camera6DOF.lua',CFG)
local W=newWorld(); W.freecam(); W.obj.vel={x=0,y=0,z=0}; W.obj.dh=0
local function dist(a,b) local d={x=a.x-b.x,y=a.y-b.y,z=a.z-b.z}; return math.sqrt(dot(d,d)) end
local function nrm(v) local n=math.sqrt(dot(v,v)); return {x=v.x/n,y=v.y/n,z=v.z/n} end
local function remote(cmd) BUS.send(47713, string.format('C6R1 %d %s', os.time()*1000, cmd)) end
local function lastState() local r=BUS.sent(47700); return r[#r] or '' end
local o=W.obj.pos
W.cam={p={x=o.x-800,y=o.y+100,z=o.z},x={x=1,y=0,z=0},y={x=0,y=1,z=0}}; W.cam.z=cross(W.cam.x,W.cam.y)
W.frame(400)                                   -- en multijugador el hook tarda en pasar al puente alternativo
-- 1. el mando mueve la camara
local p0={x=W.cam.p.x,y=W.cam.p.y,z=W.cam.p.z}
W.axis('JOY_Y',-1); W.frame(60); W.axis('JOY_Y',0); W.frame(30)
check(TAG..' 1. el mando mueve la camara', dist(W.cam.p,p0)>10, dist(W.cam.p,p0))
-- 2. estado para Touch Portal
check(TAG..' 2. estado a Touch Portal (vista libre, en mision)', lastState():find('view=free',1,true)~=nil and lastState():find('mission=1',1,true)~=nil, lastState():sub(1,120))
-- 3. marcadores por el control remoto: guardar dos, ir al 1
local A={x=W.cam.p.x,y=W.cam.p.y,z=W.cam.p.z}
remote('bm_save tap'); W.frame(30)
W.cam={p={x=A.x+300,y=A.y+50,z=A.z+200},x=W.cam.x,y=W.cam.y,z=W.cam.z}; W.frame(30)
remote('bm_save tap'); W.frame(30)
remote('bm_goto 1'); W.frame(120)
check(TAG..' 3. guardar e ir a marcador por el control remoto', dist(W.cam.p,A)<0.5, dist(W.cam.p,A))
check(TAG..' 4. el estado lleva el marcador actual (1/2)', lastState():find('bm=1/2',1,true)~=nil, lastState():match('bm=%S*'))
-- 5. seguimiento por el control remoto: la camara apunta al avion
remote('track on'); W.frame(240)
local q=W.obj.pos; local c=dot(nrm(W.cam.x), nrm({x=q.x-W.cam.p.x,y=q.y-W.cam.p.y,z=q.z-W.cam.p.z}))
check(TAG..' 5. seguimiento activado por el control remoto: apunta al avion', c>0.999, c)
check(TAG..' 6. el estado lleva el objetivo del seguimiento', lastState():find('track=1',1,true)~=nil and lastState():find('tgt_n=[1-9]')~=nil, lastState():match('tgt.*'))
remote('track off'); W.frame(30)
-- 7. transicion de vista: F11 -> objeto (aviso del cambio de vista hook -> Export)
local fr=W.objFrame(); W.leave(); W.cam={p={x=fr.p.x-30,y=fr.p.y+5,z=fr.p.z},x={x=1,y=0,z=0},y={x=0,y=1,z=0}}; W.cam.z=cross(W.cam.x,W.cam.y); W.attach(); W.objcam()
W.frame(20); local mid=dist(W.cam.p,W.obj.pos); W.frame(120)
check(TAG..' 7. transicion suave de F11 a la vista de objeto', mid>40 and dist(W.cam.p,W.obj.pos)<35, mid)
-- 8. vista externa (F2): Export la detecta y el hook la ve
W.att=nil; W.leave(); W.leave(); local fr2=W.objFrame(); W.cam={p={x=fr2.p.x-30,y=fr2.p.y+5,z=fr2.p.z},x={x=1,y=0,z=0},y={x=0,y=1,z=0}}; W.cam.z=cross(W.cam.x,W.cam.y); W.attach()
W.frame(120)
check(TAG..' 8. F2 detectada (estado view=external)', lastState():find('view=external',1,true)~=nil, lastState():match('view=%S*'))
local el, hl = slurp(DIR..'Logs/Camera6DOF_Export.log'), slurp(DIR..'Logs/Camera6DOF_Hook.log')
check(TAG..' 9. sin errores', not el:find('ERROR') and not hl:find('ERROR'), (el..hl):match('ERROR[^\n]*'))
""")
    shutil.rmtree(DIR,ignore_errors=True)
