# Proporcion real de la imagen (v0.27.0): shared.lua la lee de Config\options.lua de DCS (graphics.aspect o width / height) y el
# encuadre de grupo la usa para el FOV vertical. Sin el archivo, o si no vale, 16:9.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))) if os.path.basename(os.path.dirname(os.path.abspath(__file__))) == 'configurador' else os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, sys, tempfile, os
from lupa.lua51 import LuaRuntime
SRC=sys.argv[1] if len(sys.argv)>1 else MOD
DIR=tempfile.mkdtemp(prefix='dcs_asp_')+'/'
for sub in ('Scripts/Hooks','Scripts/Camera6DOF','Logs','Config'): os.makedirs(DIR+sub,exist_ok=True)
copy_mod(SRC, DIR)
lua=LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR=DIR
def pymk(p): os.makedirs(p,exist_ok=True); return True
lua.globals().PYMK=pymk
lua.execute(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'harness_net.lua')).read()); lua.execute(open(os.path.join(os.path.dirname(__file__),'harness_bm.lua')).read())
def run(az,gf,opt):
    open(DIR+'Config/options.lua','w').write(opt) if opt is not None else (os.path.exists(DIR+'Config/options.lua') and os.remove(DIR+'Config/options.lua'))
    lua.execute(r"""
local CFG = "return { view_transition={duration=0}, smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraFree'}, track={button={src='JOY_BTN6'},toggle=true,radius=800,smoothing=0.2,rate=360,stabilize=0}, autozoom={auto=%AZ%,strength=75,smoothing=1,fit=75}, group_fit={auto=%GF%}, zoom={mode='fov',fov_min=3,fov_max=140} }"
writeFile(DIR..'Config/Camera6DOF.lua',CFG)
W=newWorld(); W.freecam(); W.fov=10
AC={}
AC[1]={Name='F-16C',GroupName='G-1',UnitName='G-1-1',Type={level1=1,level2=1},Position={x=1000,y=250,z=0},Heading=0,Pitch=0,Bank=0}
AC[2]={Name='F-16C',GroupName='G-1',UnitName='G-1-2',Type={level1=1,level2=1},Position={x=1000,y=-50,z=0},Heading=0,Pitch=0,Bank=0}
LoGetWorldObjects=function() local r={}; for k,v in pairs(AC) do r[k]=v end; return r end
W.env.LoGetWorldObjects=LoGetWorldObjects
LoGetObjectById=function(id) return AC[id] end; W.env.LoGetObjectById=LoGetObjectById
W.cam={p={x=0,y=100,z=0},x={x=1,y=0,z=0},y={x=0,y=1,z=0}}; W.cam.z=cross(W.cam.x,W.cam.y)
W.frame(20); W.button(true,5006); W.frame(2); W.button(false,5006)
W.frame(60*4); FOV1=W.fov
ASP=W.env.S and W.env.S.ASPECT
W.frame(60*1); FOV2=W.fov
W.frame(60*8); FOV3=W.fov
""".replace('%AZ%',az).replace('%GF%',gf))
    g=lua.globals()
    return g.FOV1,g.FOV2,g.FOV3
import math
def need(asp): return math.degrees(2*math.atan((0.15+0.01)*asp/0.75))
OPT='options = {\n  ["graphics"] = {\n    ["aspect"] = %s,\n    ["width"] = %d,\n    ["height"] = %d,\n  },\n  ["sound"] = { ["volume"] = 100 },\n}\n'
a=run('false','true',None)
b=run('false','true',OPT%('1.7777777777778',1920,1080))
c=run('false','true',OPT%('3.5555555555556',5120,1440))
d=run('false','true','options = {\n  ["graphics"] = {\n    ["width"] = 3440,\n    ["height"] = 1440,\n  },\n}\n')
e=run('false','true','esto no es lua {{{')
print(a,b,c,d,e)
def chk(n,ok,x): print(('PASS ' if ok else 'FAIL ')+n+'   [%s]'%(x,))
chk('P1. sin options.lua: 16:9 (dos aviones uno encima de otro: abre hasta %.1f)'%need(16/9), abs(a[0]-need(16/9))<3, a[0])
chk('P2. options.lua con 16:9: igual', abs(b[0]-a[0])<0.5, b[0])
chk('P3. 32:9 (graphics.aspect): el encuadre de grupo abre mas para que quepan en vertical (%.1f)'%need(32/9), abs(c[0]-need(32/9))<4 and c[0]>a[0]+20, c[0])
chk('P4. 21:9 sin aspect (width / height): %.1f'%need(3440/1440), abs(d[0]-need(3440/1440))<3.5 and d[0]>a[0]+5, d[0])
chk('P5. options.lua que no es Lua valido: 16:9, sin errores', abs(e[0]-a[0])<0.5, e[0])
shutil.rmtree(DIR,ignore_errors=True)
