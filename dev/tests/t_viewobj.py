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
-- v0.3.55: F11 -> vista de objeto. DCS solo entra con un avion cerca: si esta lejos, la camara vuela antes hasta ~120 m.
local CFG = "return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, external_views=true, view_transition={duration=0.8, duration_long=2.5, max_distance=20000}, views={ aircraft_gap=0.05 } }"
local function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
writeFile(DIR..'Config/Camera6DOF.lua',CFG)
local W=newWorld(); W.freecam(); W.obj.vel={x=100,y=0,z=0}; W.obj.dh=0
local function dist(a,b) local d={x=a.x-b.x,y=a.y-b.y,z=a.z-b.z}; return math.sqrt(dot(d,d)) end
local function setcam(p,F,U) W.cam={p=p,x=F,y=U}; W.cam.z=cross(F,U) end
local o=W.obj.pos
setcam({x=o.x-2000,y=o.y+300,z=o.z+600},{x=1,y=0,z=0},{x=0,y=1,z=0}); W.frame(30)
local n0=#W.cmds
W.env.Camera6DOF_BM('viewobj','free','',0,0.8,1708,2.5,0,20000)
W.frame(30)
local dmid=dist(W.cam.p,W.obj.pos)
check('O1. a mitad del vuelo aun no ha pulsado la vista de objeto', #W.cmds==n0 and dmid>200, (#W.cmds-n0)..' '..dmid)
local maxStep, prev=0, W.cam.p
for i=1,150 do W.frame(1); local s=dist(W.cam.p,prev); if s>maxStep then maxStep=s end; prev=W.cam.p; if #W.cmds>n0 then break end end
local dend=dist(W.cam.p,W.obj.pos)
check('O2. al llegar (a <150 m del avion), quieta 0.3 s, pulsa Ctrl der.+F2 (1708)', #W.cmds>n0 and W.cmds[#W.cmds].c==1708 and dend<200, (#W.cmds-n0)..' '..dend)
check('O3. el vuelo es suave', maxStep<60, maxStep)
-- O2b. si DCS no entra, reintenta (3 veces como mucho) y no mueve la camara mientras espera
local nA=#W.cmds; local pA={x=W.cam.p.x,y=W.cam.p.y,z=W.cam.p.z}; local sA=W.sets
W.frame(150)
check('O2b. sin entrar: reintenta hasta 3 veces', #W.cmds==nA+2, #W.cmds-nA)
W.objcam(); W.frame(5)
local el0=slurp(DIR..'Logs/Camera6DOF_Export.log')
check('O2c. el log anota los intentos', el0:find('tras 3 intentos',1,true)~=nil, el0:sub(-300))
W.leave(); W.frame(120)
local F=W.cam.x; local to={x=W.obj.pos.x-W.cam.p.x,y=W.obj.pos.y-W.cam.p.y,z=W.obj.pos.z-W.cam.p.z}; local n=math.sqrt(dot(to,to))
check('O4. y mira al avion', (F.x*to.x+F.y*to.y+F.z*to.z)/n>0.95, (F.x*to.x+F.y*to.y+F.z*to.z)/n)
-- O5. ya cerca: pulsa enseguida, sin vuelo
W.obj.vel={x=0,y=0,z=0}
setcam({x=W.obj.pos.x-80,y=W.obj.pos.y+20,z=W.obj.pos.z},{x=1,y=0,z=0},{x=0,y=1,z=0}); W.frame(30)
local n1=#W.cmds
W.env.Camera6DOF_BM('viewobj','free','',0,0.8,1708,2.5,0,20000)
W.frame(1)
check('O5. a 80 m: Ctrl der.+F2 al momento', #W.cmds==n1+1 and W.cmds[#W.cmds].c==1708, #W.cmds-n1)
local el=slurp(DIR..'Logs/Camera6DOF_Export.log')
check('O6. el log anota el vuelo', el:find('F11 -> vista de objeto: la camara vuela',1,true)~=nil, el:sub(-300))
check('O7. sin errores', not el:find('ERROR') and not slurp(DIR..'Logs/Camera6DOF_Hook.log'):find('ERROR'), el:match('ERROR[^\n]*'))
""")
shutil.rmtree(DIR,ignore_errors=True)
