# v0.21.3: modo cabina con salida a onboard y vuelta, con suavizado: la camara conserva su inercia (los ejes suavizados) al salir y al volver
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile, re
from lupa.lua51 import LuaRuntime
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
T = os.path.dirname(os.path.abspath(__file__))
def chk(n, c, i=None): print(('PASS ' if c else 'FAIL ') + n + ('   [%s]' % (i,) if i is not None else ''))
DIR = tempfile.mkdtemp(prefix='dcs_cabina_') + '/'
for sub in ('Scripts/Hooks', 'Scripts/Camera6DOF', 'Logs', 'Config'): os.makedirs(DIR + sub, exist_ok=True)
shutil.copy(SRC + 'Scripts/Hooks/Camera6DOF-hook.lua', DIR + 'Scripts/Hooks/Camera6DOF-hook.lua')
for f in os.listdir(SRC + 'Scripts/Camera6DOF'): shutil.copy(SRC + 'Scripts/Camera6DOF/' + f, DIR + 'Scripts/Camera6DOF/' + f)
lua = LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR = DIR
lua.globals().PYMK = lambda p: (os.makedirs(p, exist_ok=True), True)[1]
lua.execute(open(T + '/harness_net.lua').read()); lua.execute(open(T + '/harness_bm.lua').read())
lua.execute(r"""
cfgfile("return { smoothing=0.3, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, cockpit_release=true, views={ buttons='select', cockpit_exit=true }, "..
  "axes={ forward={src='JOY_Y', invert=false}, pan={src='JOY_RX', invert=false}, tilt={src='JOY_RZ', invert=false}, roll={src='JOY_RY', invert=false}, up={src='JOY_Z', invert=false}, right={src='JOY_X', invert=false} }, "..
  "speed={move=2, turn=40}, chase={ onboard_speed=1, onboard_turn=40, distance=60 }, boost={ move={ button={src='JOY_BTN5'}, factor=0.25, toggle=true, ramp=0 } } }")
STALE_READ=false
W=newWorld(); W.FPS=60
W.obj.dh=0.1
W.ACT={iHeadTrackerPosXNormed=2601,iHeadTrackerPosYNormed=2602,iHeadTrackerPosZNormed=2603,iHeadTrackerYawNormed=2144,iHeadTrackerPitchNormed=2145,
  iHeadTrackerRollNormed=2146,iCommandViewCockpit=7,iCommandViewFreeJump=1999,iCommandPlaneRoll=2002}
package.loaded['Input'].getEnvTable=function() return {Actions=W.ACT} end
do local orig=W.env.LoGetWorldObjects; W.env.LoGetWorldObjects=function() local r=orig(); r[16777999]=nil; return r end end   -- un solo avion
function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
function send(f, op) BUS.send(47713, string.format('C6R1 %d %s %s', os.time()*1000, f, op or 'tap')) end
local function dd(a,b) return math.sqrt((a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2) end
-- cabeza simulada: comandos del fotograma anterior (retraso de 1), como DCS
HT={}; W.pit=true
local NEUTRAL={x=4.45,y=1.28,z=0}
local function headPose()
  local px=-0.6*(HT[2601] or 0); local py=0.3*(HT[2602] or 0); local pz=-0.25*(HT[2603] or 0)
  local yd=178*(HT[2144] or 0)
  local yaw=math.rad(yd); local pitch=math.rad(-19-120*(HT[2145] or 0)); local roll=math.rad(-90*(HT[2146] or 0))
  local F={x=math.cos(pitch)*math.cos(yaw), y=math.sin(pitch), z=math.cos(pitch)*math.sin(yaw)}
  local R=cross(F,{x=0,y=1,z=0}); local n=math.sqrt(dot(R,R)); R={x=R.x/n,y=R.y/n,z=R.z/n}
  local U0=cross(R,F); local U={x=U0.x*math.cos(roll)+R.x*math.sin(roll), y=U0.y*math.cos(roll)+R.y*math.sin(roll), z=U0.z*math.cos(roll)+R.z*math.sin(roll)}
  -- los ojos 0,12 m por delante del cuello: al girar la cabeza los ojos se mueven (como en DCS); mirando hacia atras (mas de 90
  -- grados) el cuerpo se aparta a un lado (hasta 0,25 m) y adelante (0,15 m), como en DCS (grabacion v0.17.3)
  local E0={x=math.cos(math.rad(-19)),y=math.sin(math.rad(-19)),z=0}
  local q=math.max(0,(math.abs(yd)-90)/90)^1.5
  local sz=(yd<0 and -1 or 1)*0.25*q; local sx=0.15*q
  -- DCS limita la cabeza (limits_6DOF) despues de sumar lo que la mueven los giros
  local ex=math.max(-0.25, math.min(1.3, px+sx+0.12*(F.x-E0.x)))
  local ey=math.max(-0.3, math.min(0.1, py+0.12*(F.y-E0.y)))
  local ez=math.max(-0.25, math.min(0.25, pz+sz+0.12*(F.z-E0.z)))
  return W.fromLocal({p={x=NEUTRAL.x+ex,y=NEUTRAL.y+ey,z=NEUTRAL.z+ez},x=F,y=U})
end
W.seen=1
W.onFrame=function()
  for i=W.seen,#W.cmds do local c=W.cmds[i]
    if c.c==7 then W.pit=true; while W.stack[1]=='CameraFree' do table.remove(W.stack,1) end
    elseif c.c==1999 then if W.stack[1]~='CameraFree' then W.pit=false; W.freecam() end
    elseif c.v then HT[c.c]=c.v end end
  W.seen=#W.cmds+1
  if W.pit then W.att=nil; W.cam=headPose() end
end
-- empieza en la cabina (el avion se mueve: la camara tiene que ir con el)
W.obj.vel={x=60,y=0,z=0}
W.att=nil; W.cam=headPose()
W.frame(40)
R={}
send('take_cockpit'); W.frame(60)

R={}
local function vy() return W.toLocal(W.cam).p.y end
-- subir hasta el tope y empujar: al salir, la camara sube en seguida a la velocidad del eje (no arranca de cero)
W.axis('JOY_Z',0.3)
local outF
for i=1,400 do W.frame(1); if W.stack[1]=='CameraFree' then outF=i; break end end
W.frame(2)
local y0=vy(); W.frame(3); R.vOut=(vy()-y0)/3
W.frame(40)
W.axis('JOY_Z',0); W.frame(90)
-- bajar deprisa: al volver a la cabina sigue bajando a la misma velocidad
W.axis('JOY_Z',-0.6)
local hist, backF = {}, nil
for i=1,400 do local a=vy(); W.frame(1); hist[#hist+1]=vy()-a
  if not backF and W.pit then backF=#hist end
  if backF and #hist>=backF+8 then break end end
W.axis('JOY_Z',0); W.frame(30)
R.outF=outF; R.backF=backF
if backF then R.vBefore=(hist[backF-3]+hist[backF-4]+hist[backF-5])/3; R.vAfter=(hist[backF+4]+hist[backF+5]+hist[backF+6])/3 end
R.full=0.3*1/60
-- v0.21.4: con el tope ya medido, sale en cuanto llega a el (sin pararse en el tope antes de salir)
W.frame(60)
W.axis('JOY_Z',0.3)
local vs, out2 = {}, nil
for i=1,400 do local a=vy(); W.frame(1); vs[#vs+1]=vy()-a; if W.stack[1]=='CameraFree' then out2=#vs; break end end
W.axis('JOY_Z',0); W.frame(30)
R.out2=out2; R.vs=table.concat((function() local t={} for i=math.max(1,(out2 or 1)-15),(out2 or 1) do t[#t+1]=string.format("%.4f",vs[i]) end return t end)()," ")
if out2 then local mn=1; for i=math.max(1,out2-12),out2-1 do if vs[i]<mn then mn=vs[i] end end; R.minV=mn end
""")
R = lua.globals().R
chk('I1. sale a onboard', R.outF is not None, R.outF)
chk('I2. al salir sigue subiendo con la velocidad del eje (no arranca de cero)', R.vOut > 0.8 * R.full, (round(R.vOut, 5), round(R.full, 5)))
chk('I3. vuelve a la cabina', R.backF is not None, R.backF)
chk('I4. al volver sigue bajando a la misma velocidad', R.vBefore is not None and R.vBefore < 0 and abs(R.vAfter / R.vBefore - 1) < 0.25, (R.vBefore and round(R.vBefore, 5), R.vAfter and round(R.vAfter, 5)))
chk('I5. con el tope medido, sale sin pararse antes en el tope', R.out2 is not None and R.minV > 0.6 * R.full, (R.out2, R.minV and round(R.minV, 5), R.vs))
