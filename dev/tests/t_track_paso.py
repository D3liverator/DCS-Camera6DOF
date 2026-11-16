import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))) if os.path.basename(os.path.dirname(os.path.abspath(__file__))) == 'configurador' else os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, sys, tempfile, os
from lupa.lua51 import LuaRuntime
SRC=sys.argv[1] if len(sys.argv)>1 else MOD
DIR=tempfile.mkdtemp(prefix='dcs_bm_')+'/'
for sub in ('Scripts/Hooks','Scripts/Camera6DOF','Logs','Config'): os.makedirs(DIR+sub,exist_ok=True)
copy_mod(SRC, DIR)
lua=LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR=DIR
def pymk(p): os.makedirs(p,exist_ok=True); return True
lua.globals().PYMK=pymk
lua.execute(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'harness_net.lua')).read()); lua.execute(open(os.path.join(os.path.dirname(__file__),'harness_bm.lua')).read())
lua.execute(r"""local function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end

-- v0.33.13: el giro propio del seguimiento dura lo que avanza la simulacion en el fotograma (lo que se mueve el avion), no lo que
-- dura el fotograma. DCS da pasos de 19, 20 y 21 ms con fotogramas de 20 ms: el avion no debe bailar en la imagen.
local function nrm(v) local n=math.sqrt(dot(v,v)); return {x=v.x/n,y=v.y/n,z=v.z/n} end
local function run(steps, move)
  writeFile(DIR..'Config/Camera6DOF.lua',"return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, speed={move=400,turn=40}, axes={pan={src='JOY_RX'},right={src='JOY_X'}}, track={button={src='JOY_BTN6'},toggle=true,radius=100,smoothing=1,rate=180,lead=0.15,stabilize=0,compensate=100,offset_frame=80} }")
  local W=newWorld(); W.FPS=50; W.freecam()
  W.obj.vel={x=340,y=0,z=0}; W.obj.dh=0
  local o=W.obj.pos
  W.cam={p={x=o.x-2000,y=o.y-300,z=o.z+3000},x=nrm({x=0,y=0,z=-1}),y={x=0,y=1,z=0},z={x=1,y=0,z=0}}
  W.cam.z=cross(W.cam.x,W.cam.y)
  W.frame(30)
  W.button(true,5006); W.frame(2); W.button(false,5006); W.frame(300)       -- seguimiento encendido y asentado
  if move then W.axis('JOY_X',1); W.frame(150) end                           -- la camara se mueve de lado a 400 m/s
  local k=0
  if steps then W.simStep=function(h0) k=k+1; return steps[(k-1)%#steps+1] end end
  local function err() local q=W.obj.pos; local d=nrm({x=q.x-W.cam.p.x,y=q.y-W.cam.p.y,z=q.z-W.cam.p.z})
    return math.deg(math.atan2(dot(d,W.cam.z),dot(d,W.cam.x))) end
  local e={}
  for i=1,400 do W.frame(1); e[i]=err() end
  local mx=0
  for i=103,400 do local dd=math.abs(e[i]-2*e[i-1]+e[i-2]); if dd>mx then mx=dd end end     -- temblor: 2a diferencia del error
  return mx, W
end
local reg=run(nil)
local irr,W=run({0.020,0.021,0.019,0.020,0.020,0.019,0.021,0.020,0.021,0.019})
check('P1. con pasos de simulacion regulares el avion no tiembla en la imagen', reg<0.0005, reg)
check('P2. con pasos de 19 / 20 / 21 ms tampoco (antes ~0,01 grados por fotograma)', irr<0.001, irr)
-- v0.33.14: lo mismo moviendo la camara deprisa (su parte del giro es lo que se ha movido ella en el fotograma, exacto)
local mreg=run(nil,true)
local mirr=run({0.020,0.021,0.019,0.020,0.020,0.019,0.021,0.020,0.021,0.019},true)
check('P4. moviendo la camara a 400 m/s, pasos regulares: sin temblor', mreg<0.001, mreg)
check('P5. moviendo la camara a 400 m/s, pasos de 19 / 20 / 21 ms: sin temblor (antes ~0,01 grados)', mirr<0.002, mirr)
local hl=slurp(DIR..'Logs/Camera6DOF_Hook.log')..slurp(DIR..'Logs/Camera6DOF_Engine.log')
check('P3. sin errores', not hl:find('ERROR'), hl:match('[^\n]*ERROR[^\n]*'))
""")
shutil.rmtree(DIR,ignore_errors=True)
