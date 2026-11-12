# v0.17.0 / v0.17.1: modo cabina (hook_cabina.lua). En el arnes la cabina es una cabeza simulada como la de DCS (sondas v0.16.3-v0.16.9): los
# comandos iHeadTracker*Normed mueven y giran la cabeza (escala del A-10C: 0,6 / 0,3 / 0,25 m y 178 / -120 / -90 grados por unidad,
# X positivo = atras) con un fotograma de retraso y DCS para la cabeza 1,3 m por delante; LoSetCameraPosition no hace nada en la
# cabina. iCommandViewFreeJump pasa a F11 con la camara en su sitio e iCommandViewCockpit vuelve a la cabina.
# Se comprueba: el boton de Touch Portal lo enciende y calibra la escala; los ejes mueven y giran la camara en la cabina; al llegar
# al tope la camara se queda ahi (sin pasar a F11) y vuelve en seguida; sin topes falsos al girar; otra pulsacion lo apaga.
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
cfgfile("return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, cockpit_release=true, views={ buttons='select', cockpit_exit=false }, "..
  "axes={ forward={src='JOY_Y', invert=false}, pan={src='JOY_RX', invert=false}, tilt={src='JOY_RZ', invert=false}, roll={src='JOY_RY', invert=false}, up={src='JOY_Z', invert=false}, right={src='JOY_X', invert=false} }, "..
  "speed={move=2, turn=40}, chase={ onboard_speed=1, onboard_turn=40, distance=60 } }")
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
-- empieza en la cabina
W.att=nil; W.cam=headPose()
W.frame(40)
R={}
send('record','on'); W.frame(5)
send('take_cockpit'); W.frame(60)
R.inPit = W.stack[1]~='CameraFree'
-- 1) adelante 0,5 durante 0,5 s (1 m/s): 0,25 m; derecha y arriba igual
local L0=W.toLocal(W.cam).p
W.axis('JOY_Y',0.5); W.frame(30); W.axis('JOY_Y',0); W.frame(10)
local L1=W.toLocal(W.cam).p
R.fwd={L1.x-L0.x, L1.y-L0.y, L1.z-L0.z}
-- 2) guinada a la derecha 0,5 durante 1 s (40 grados/s): 20 grados
local F0=W.toLocal(W.cam).x
W.axis('JOY_RX',0.5); W.frame(60); W.axis('JOY_RX',0); W.frame(10)
local F1=W.toLocal(W.cam).x
R.yaw=math.deg(math.atan2(F1.z,F1.x))-math.deg(math.atan2(F0.z,F0.x))
W.axis('JOY_RX',-0.5); W.frame(60); W.axis('JOY_RX',0); W.frame(10)
R.stillPit = W.stack[1]~='CameraFree'
-- 3) adelante hasta el tope (1,3 m por delante de la cabeza): la camara se queda ahi, en la cabina
R.maxX=-1e9
W.axis('JOY_Y',1)
for k=1,240 do W.frame(1); local L=W.toLocal(W.cam).p; if L.x>R.maxX then R.maxX=L.x end end
R.atStop = W.toLocal(W.cam).p.x
R.stopPit = W.stack[1]~='CameraFree'
-- 4) hacia atras: se aleja del tope en seguida (no se acumulo nada mas alla)
W.axis('JOY_Y',-1); W.frame(20); W.axis('JOY_Y',0); W.frame(10)
R.back = R.atStop - W.toLocal(W.cam).p.x
-- 4b) giro con traslacion a la vez: sin topes falsos
W.axis('JOY_X',0.5); W.axis('JOY_RX',0.7); W.axis('JOY_RZ',0.5); W.frame(90); W.axis('JOY_X',0); W.axis('JOY_RX',0); W.axis('JOY_RZ',0); W.frame(10)
-- 4c) arriba despacio (0,1: 0,5 m/s... con onboard_speed 1, 0,1 m/s) hasta el tope de arriba (0,1 m) y mas alla 3 s; luego abajo: baja en seguida
local y0=W.toLocal(W.cam).p.y
W.axis('JOY_Z',0.1); W.frame(240); W.axis('JOY_Z',0); W.frame(10)
R.upMax = W.toLocal(W.cam).p.y - y0
local y1=W.toLocal(W.cam).p.y
W.axis('JOY_Z',-0.5); W.frame(15); W.axis('JOY_Z',0); W.frame(5)
R.downNow = y1 - W.toLocal(W.cam).p.y
-- 4d) mirando hacia atras (unos 170 grados: el cuerpo se aparta a un lado): de lado a lado y arriba y abajo, sin topes falsos
HL6=slurp(DIR..'Logs/Camera6DOF_Hook.log')
W.axis('JOY_RX',-1); W.frame(320); W.axis('JOY_RX',0); W.frame(10)
R.backYaw=math.deg(math.atan2(W.toLocal(W.cam).x.z, W.toLocal(W.cam).x.x))
R.zMin, R.zMax = 1e9, -1e9
local function zs() local z=W.toLocal(W.cam).p.z; if z<R.zMin then R.zMin=z end; if z>R.zMax then R.zMax=z end end
for _,v in ipairs({{0.5,60},{-0.5,120},{0.5,120},{-0.5,120}}) do W.axis('JOY_X',v[1]); for i=1,v[2] do W.frame(1); zs() end end
W.axis('JOY_X',0); W.frame(5)
-- desde el tope de un lado, al volver se mueve en seguida
local z0=W.toLocal(W.cam).p.z
W.axis('JOY_X',0.5); W.frame(15); W.axis('JOY_X',0); W.frame(5)
R.sideBack=math.abs(W.toLocal(W.cam).p.z-z0)
W.axis('JOY_Z',0.5); W.frame(60); W.axis('JOY_Z',-0.5); W.frame(120); W.axis('JOY_Z',0); W.frame(5)
W.axis('JOY_RX',1); W.frame(320); W.axis('JOY_RX',0); W.frame(10)
-- 4e) v0.19.1: giros grandes (guinada ~120, cabeceo ~-60) moviendose en diagonal a la vez, de un lado a otro: los topes siguen a su
-- lado de la cabeza neutra y luego se puede subir y bajar
W.axis('JOY_RX',1); W.axis('JOY_RZ',-1); W.frame(150); W.axis('JOY_RX',0); W.axis('JOY_RZ',0); W.frame(5)
for _,v in ipairs({1,-1,1,-1}) do W.axis('JOY_X',0.6*v); W.axis('JOY_Z',-0.6*v); W.axis('JOY_Y',0.4*v); W.axis('JOY_RX',0.3*v); W.frame(90) end
W.axis('JOY_X',0); W.axis('JOY_Z',0); W.axis('JOY_Y',0); W.axis('JOY_RX',0); W.frame(5)
W.axis('JOY_RX',-1); W.axis('JOY_RZ',1); W.frame(150); W.axis('JOY_RX',0); W.axis('JOY_RZ',0); W.frame(10)
local yA=W.toLocal(W.cam).p.y
W.axis('JOY_Z',-0.5); W.frame(40); W.axis('JOY_Z',0); W.frame(5)
R.vertAfter=math.abs(W.toLocal(W.cam).p.y-yA)
W.axis('JOY_Z',0.5); W.frame(40); W.axis('JOY_Z',0); W.frame(5)
-- 5) otra pulsacion: se apaga y la cabeza vuelve a su sitio
send('take_cockpit'); W.frame(30)
R.offL = W.toLocal(W.cam).p
send('record','off'); W.frame(5)
HL=slurp(DIR..'Logs/Camera6DOF_Hook.log'); EL=slurp(DIR..'Logs/Camera6DOF_Engine.log')
""")
G = lua.globals(); R = G.R
HL, EL, HL6 = G.HL, G.EL, G.HL6
m = re.search(r'escala del avion \(por unidad\): adelante ([-\d.]+) m, arriba ([-\d.]+) m, derecha ([-\d.]+) m, guinada ([-\d.]+), cabeceo ([-\d.]+), alabeo ([-\d.]+)', HL)
k = m and [float(x) for x in m.groups()]
chk('K1. Tomar Cabina: se enciende y mide la escala del avion (-0,6 / 0,3 / 0,25 / 178 / -120 / -90)', k and abs(k[0] + 0.6) < 0.02 and abs(k[1] - 0.3) < 0.02 and abs(abs(k[2]) - 0.25) < 0.02 and abs(k[3] - 178) < 3 and abs(k[4] + 120) < 3 and abs(k[5] + 90) < 3 and R.inPit, k)
f = R.fwd
chk('K2. el eje adelante mueve la cabeza 0,25 m hacia donde mira (19 grados hacia abajo)', abs((f[1]**2 + f[2]**2) ** 0.5 - 0.25) < 0.03 and abs(f[2] / f[1] + 0.344) < 0.05 and abs(f[3]) < 0.03, (round(f[1], 3), round(f[2], 3), round(f[3], 3)))
chk('K3. la guinada gira la cabeza a la derecha (20 grados) sin salir de la cabina', abs(R['yaw'] - 20) < 2 and R.stillPit, round(R['yaw'], 2))
chk('K4. al llegar al tope (1,3 m delante) la camara se queda ahi, en la cabina (sin F11)', R.stopPit and abs(R.maxX - 5.75) < 0.05 and 'tope en px +' in HL, (round(R.maxX, 3), R.stopPit))
chk('K5. hacia atras se aleja del tope en seguida (0,33 s a 1 m/s: ~0,3 m)', R.back > 0.2, round(R.back, 3))
T6 = re.findall(r'tope en (p[xyz] [+-])', HL6)
chk('K6. topes solo donde los hay (delante; abajo, porque adelante con la camara inclinada baja; derecha al moverse girando; arriba)', sorted(T6) == ['px +', 'py +', 'py -', 'pz +'], T6)
TOPES = [(mm.group(1), mm.group(2), float(mm.group(3))) for mm in re.finditer(r'tope en (p[xyz]) ([+-]) a ([\d.]+) m', HL)]
chk('K12. mirando hacia atras (el cuerpo se aparta a un lado): ningun tope falso cerca de la cabeza neutra', all(d > 0.08 for _, _, d in TOPES) and abs(R.backYaw) > 150, (round(R.backYaw, 1), TOPES))
chk('K13. mirando hacia atras se llega de un lado al otro (0,5 m: de -0,25 a 0,25) y desde el tope se vuelve en seguida', R.zMax - R.zMin > 0.45 and R.sideBack > 0.1, (round(R.zMin, 3), round(R.zMax, 3), round(R.sideBack, 3)))
chk('K7. tope de arriba a poca velocidad (0,1 m/s): al bajar, la camara baja en seguida', R.downNow > 0.05, (round(R.upMax, 3), round(R.downNow, 3)))
chk('K9. otra pulsacion lo apaga: la cabeza vuelve a su sitio', 'modo cabina: apagado (boton)' in HL and abs(R.offL.x - 4.45) < 0.05, round(R.offL.x, 3))
REC = ''.join(open(DIR + 'Logs/' + f, encoding='utf-8', errors='replace').read() for f in os.listdir(DIR + 'Logs') if f.endswith('.c6r'))
open(os.environ.get("RECOUT","/dev/null"),"w").write(REC)
neu = re.search(r'cabeza neutra (\S+) (\S+) (\S+)', REC)
lims = re.findall(r'\| lim (\S+) (\S+) (\S+) (\S+) (\S+) (\S+)', REC)
bad = []
if neu and lims:
    z = [float(neu.group(i)) for i in (1, 2, 3)]
    for L in lims:
        for k in range(3):
            lo, hi = L[2 * k], L[2 * k + 1]
            if lo != '-' and float(lo) > z[k] - 0.04: bad.append(('lo', k, lo))
            if hi != '-' and float(hi) < z[k] + 0.04: bad.append(('hi', k, hi))
chk('K14. con giros grandes y movimiento a la vez, los topes quedan a su lado de la cabeza neutra (la caja no se cierra) y se sigue subiendo y bajando', bool(neu and lims) and not bad and R.vertAfter > 0.05, (bad[:3], round(R.vertAfter, 3)))
chk('K11. grabador: el modo cabina queda en la grabacion (sucesos, estado y cada fotograma)', 'H ev modo cabina: escala del avion' in REC and 'H ev estado: escala' in REC and REC.count('\nH c ') > 300 and 'H ev modo cabina: tope en px +' in REC and ' cal | paso' in REC, REC.count('\nH c '))
chk('K10. sin errores', 'ERROR' not in HL and 'ERROR' not in EL, [l for l in (HL + EL).splitlines() if 'ERROR' in l][:3])
