# v0.21.0: modo cabina con salida a onboard (views.cockpit_exit): empujando contra un tope pasa a F11 en la vista onboard del mismo
# avion con la camara donde esta (sin salto, y sigue con el avion); al volver a la caja de la cabina regresa a la cabina con la cabeza ahi.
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
cfgfile("return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, cockpit_release=true, views={ buttons='select', cockpit_exit=true }, "..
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
local CB=function() return W.eng and W.env.__Camera6DOF_C end
-- girar mucho la cabeza (sin empujar contra un tope) y moverse dentro de la caja: no sale
W.axis('JOY_RX',1); W.axis('JOY_RZ',-0.5); W.frame(200); W.axis('JOY_RX',-1); W.axis('JOY_RZ',0.5); W.frame(200); W.axis('JOY_RX',0); W.axis('JOY_RZ',0); W.frame(10)
W.axis('JOY_X',0.3); W.frame(20); W.axis('JOY_X',-0.3); W.frame(20); W.axis('JOY_X',0); W.frame(10)
R.noFalse=W.stack[1]~='CameraFree'
-- subir despacio hasta el tope (0,1 m) y seguir empujando: sale a onboard
local maxJump, prevL, outF, n = 0, nil, nil, 0
W.axis('JOY_Z',0.3)
for i=1,240 do W.frame(1); n=n+1
  local L=W.toLocal(W.cam).p
  if prevL then local j=dd(L,prevL); if j>maxJump then maxJump=j end end
  prevL=L
  if not outF and W.stack[1]=='CameraFree' then outF=i end
end
W.axis('JOY_Z',0); W.frame(30)
R.outF=outF; R.maxJumpOut=maxJump
local ch=W.env.__Camera6DOF_C.chase
R.onboard=ch.active() and ch.mode_()=='onboard'
R.inFree=W.stack[1]=='CameraFree'
-- fuera, la camara va con el avion (se mueve a 60 m/s): en los ejes del avion no se mueve sin tocar nada
local A=W.toLocal(W.cam).p; W.frame(60); local B=W.toLocal(W.cam).p
R.carry=dd(A,B)
-- y sube mas con los ejes (fuera de la caja de la cabina)
W.axis('JOY_Z',0.5); W.frame(60); W.axis('JOY_Z',0); W.frame(10)
R.upOut=W.toLocal(W.cam).p.y-B.y
-- v0.21.2: fuera, la velocidad aumentada / reducida tambien cuenta (como en la cabina y en la camara libre)
W.button(true,5005); W.frame(2); W.button(false,5005); W.frame(10)
local B2=W.toLocal(W.cam).p
W.axis('JOY_Z',0.5); W.frame(60); W.axis('JOY_Z',0); W.frame(10)
R.upSlow=W.toLocal(W.cam).p.y-B2.y
W.button(true,5005); W.frame(2); W.button(false,5005); W.frame(10)
W.axis('JOY_Z',-0.5); W.frame(60); W.axis('JOY_Z',0); W.frame(10)
-- y fuera la cabeza esta a cero (DCS la suma a la camara de F11 al salir y al volver)
R.htZero=(HT[2601] or 0)==0 and (HT[2602] or 0)==0 and (HT[2603] or 0)==0 and (HT[2144] or 0)==0
-- bajar: al entrar de nuevo en la caja vuelve a la cabina, sin salto
maxJump, prevL = 0, nil
local backF
W.axis('JOY_Z',-0.4)
for i=1,300 do W.frame(1)
  local L=W.toLocal(W.cam).p
  if prevL then local j=dd(L,prevL); if j>maxJump then maxJump=j end end
  prevL=L
  if not backF and W.pit then backF=i end
  if backF and i>backF+30 then break end
end
W.axis('JOY_Z',0); W.frame(30)
R.backF=backF; R.maxJumpBack=maxJump
R.pit=W.pit and W.stack[1]~='CameraFree'
R.stillOn=W.eng and true
-- en la cabina los ejes siguen moviendo la cabeza
local P0=W.toLocal(W.cam).p; W.axis('JOY_X',0.5); W.frame(20); W.axis('JOY_X',0); W.frame(10)
R.moveAfter=dd(W.toLocal(W.cam).p,P0)
-- v0.21.1: fuera, mirando hacia atras (un giro que no se ha visto en la cabina: no se sabe cuanto se aparta el cuerpo) no vuelve;
-- al girar hacia delante, vuelve sin salto
W.axis('JOY_Z',0.3)
for i=1,300 do W.frame(1); if W.stack[1]=='CameraFree' then break end end
W.axis('JOY_Z',0); W.frame(30)
local function yawL() local F=W.toLocal(W.cam).x; return math.deg(math.atan2(F.z,F.x)) end
W.axis('JOY_RX',1)
for i=1,600 do W.frame(1); if math.abs(yawL())>160 then break end end
W.axis('JOY_RX',0); W.frame(5)
R.backYaw=yawL()
W.axis('JOY_Z',-0.4); W.frame(30); W.axis('JOY_Z',0); W.frame(60)
R.noBackRear=W.stack[1]=='CameraFree' and not W.pit
maxJump, prevL, backF = 0, nil, nil
W.axis('JOY_RX',-1)
for i=1,600 do W.frame(1)
  local L=W.toLocal(W.cam).p
  if prevL then local j=dd(L,prevL); if j>maxJump then maxJump=j end end
  prevL=L
  if not backF and W.pit then backF=i; W.axis('JOY_RX',0) end
  if backF and i>backF+30 then break end
end
W.axis('JOY_RX',0); W.frame(10)
R.backF2=backF; R.maxJumpBack2=maxJump
-- v0.22.0: control remoto. cockpit_swap sale a onboard sin empujar y vuelve aunque la camara este fuera de la caja (corte); estado cockpit=
local function cstate() local v; for _,m in ipairs(BUS.log) do local x=tostring(m.data):match('^C6S1 .* cockpit=(%d)') if x then v=x end end return v end
W.frame(30); R.cs1=cstate()
send('cockpit_swap'); W.frame(30)
R.swOut=W.stack[1]=='CameraFree' and not W.pit; R.cs2=cstate()
W.axis('JOY_Z',0.5); W.frame(90); W.axis('JOY_Z',0); W.frame(10)
R.farUp=W.toLocal(W.cam).p.y
send('cockpit_swap'); W.frame(30)
R.swIn=W.pit and W.stack[1]~='CameraFree'; R.cs3=cstate()
R.inUp=W.toLocal(W.cam).p.y
-- v0.45.2: el modo cabina se apaga estando fuera y se vuelve a tomar: en la salida siguiente tambien se pone el FOV de la cabina
send('cockpit_swap'); W.frame(30); R.z1=cstate()
send('take_cockpit'); W.frame(30); R.z2=cstate()
send('take_cockpit'); W.frame(120); R.z3=cstate()
W.fov=55; local nF=#W.fovSets
send('cockpit_swap'); W.frame(30); R.z4=cstate()
R.zN=#W.fovSets-nF; R.zF=W.fovSets[#W.fovSets]
R.HL=slurp(DIR..'Logs/Camera6DOF_Hook.log'); R.EL=slurp(DIR..'Logs/Camera6DOF_Engine.log')
""")
R = lua.globals().R
HL, EL = R.HL, R.EL
chk('O16. v0.45.2: tras apagar el modo cabina estando fuera y volver a tomarlo, la salida siguiente tambien pone el FOV de la cabina', R.z1 == '2' and R.z2 == '0' and R.z3 == '1' and R.z4 == '2' and R.zN >= 1 and R.zF == 55, (R.z1, R.z2, R.z3, R.z4, R.zN, R.zF))
chk('O0. girando la cabeza y moviendose dentro de la caja no sale', R.noFalse)
chk('O1. empujando contra el tope de arriba pasa a F11 en onboard', R.outF is not None and R.inFree and R.onboard, (R.outF, R.inFree, R.onboard))
chk('O2. sin salto al salir (la camara se mueve poco de un fotograma a otro, en los ejes del avion)', R.maxJumpOut < 0.05, round(R.maxJumpOut, 4))
chk('O3. fuera, la camara va pegada al avion (en vuelo a 60 m/s)', R.carry < 0.01, round(R.carry, 4))
chk('O4. fuera, los ejes la mueven mas alla de la caja', R.upOut > 0.2, round(R.upOut, 3))
chk('O5. al volver a la caja regresa a la cabina, sin salto', R.backF is not None and R.pit and R.maxJumpBack < 0.08, (R.backF, R.pit, round(R.maxJumpBack, 4)))
chk('O6. en la cabina otra vez los ejes mueven la cabeza', R.moveAfter > 0.05, round(R.moveAfter, 3))
chk('O7. el log lo cuenta', 'a F11 en onboard' in HL and 'vuelve a la caja' in HL and 'modo cabina: sale a onboard' in EL, '')
chk('O8. sin errores', 'ERROR' not in HL and 'ERROR' not in EL, (re.findall(r'ERROR[^\n]*', HL + EL) or [''])[0])
shutil.rmtree(DIR, ignore_errors=True)
chk('O9. fuera y mirando hacia atras (giro no visto en la cabina) no vuelve a la cabina', R.noBackRear, round(R.backYaw, 1))
chk('O10. al girar hacia delante vuelve, sin salto', R.backF2 is not None and R.maxJumpBack2 < 0.08, (R.backF2, round(R.maxJumpBack2, 4)))
chk('O11. fuera, con la velocidad reducida (x0,25) se mueve a un cuarto', abs(R.upSlow / R.upOut - 0.25) < 0.05, (round(R.upSlow, 3), round(R.upOut, 3)))
chk('O12. fuera, los comandos de la cabeza estan a cero', R.htZero)

chk('O13. control remoto: estado cockpit=1 en la cabina', R.cs1 == '1', R.cs1)
chk('O14. control remoto: cockpit_swap sale a onboard sin empujar (cockpit=2)', R.swOut and R.cs2 == '2', (R.swOut, R.cs2))
chk('O15. control remoto: cockpit_swap vuelve aunque la camara este fuera de la caja (corte a la caja, cockpit=1)', R.swIn and R.cs3 == '1' and R.inUp < R.farUp - 0.2, (R.swIn, R.cs3, round(R.farUp, 3), round(R.inUp, 3)))
