# v0.23.0: cabinas conocidas. El modo cabina guarda lo medido de cada avion en Config\Camera6DOF_Cabinas.lua (escala, topes, desfases,
# copia del Views.lua y firma de Server.lua / Views.lua); la segunda vez no calibra y sale por un tope sin pararse; si cambia Server.lua,
# los topes se miden de nuevo.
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

INST = DIR + 'inst/'
os.makedirs(INST + 'Mods/aircraft/C-101/', exist_ok=True); os.makedirs(INST + 'Config/View/', exist_ok=True); os.makedirs(DIR + 'Config/View/', exist_ok=True)
open(INST + 'Mods/aircraft/C-101/entry.lua', 'w').write('declare_plugin("C-101")\nmake_flyable("C-101EB", nil, nil)\nmake_flyable("C-101CC", nil, nil)\n')
open(INST + 'Mods/aircraft/C-101/Views.lua', 'w').write('ViewSettings = {\n\tCockpit = {\n\t[1] = {\n\t\tlimits_6DOF = {x = {-0.25, 1.3}, y = {-0.3, 0.1}, z = {-0.25, 0.25}, roll = 90},\n\t},\n\t},\n}\n')
open(INST + 'Config/View/Server.lua', 'w').write('-- server\n')
def pyls(p):
    try: return lua.table_from(['.', '..'] + sorted(os.listdir(p)))
    except Exception: return None
def pyattr(p, k):
    try: st = os.stat(p)
    except Exception: return None
    return int(st.st_mtime) if k == 'modification' else st.st_size if k == 'size' else None
lua.globals().PYLS = pyls; lua.globals().PYATTR = pyattr; lua.globals().INST = INST
lua.execute(r"""
local L=require('lfs'); L.currentdir=function() return INST end; L.attributes=function(p,k) return PYATTR(p,k) end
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
local function vy() return W.toLocal(W.cam).p.y end
local function HL() return slurp(DIR..'Logs/Camera6DOF_Hook.log') end
-- 1) primera vez: calibra, se miden los topes de arriba y de un lado, se apaga (guarda)
send('take_cockpit'); W.frame(60)
W.axis('JOY_Z',0.3); for i=1,400 do W.frame(1); if W.stack[1]=='CameraFree' then break end end
W.axis('JOY_Z',0); W.frame(20)
R.out1 = W.stack[1]=='CameraFree'
send('take_cockpit'); W.frame(30)            -- apaga (fuera: se queda en onboard)
R.file1 = slurp(DIR..'Config/Camera6DOF_Cabinas.lua')
-- 2) segunda vez: vuelve a la cabina y lo toma otra vez: sin calibrar y sale por arriba sin pararse
W.pit=true; W.stack[1]=nil; W.frame(10)
local n0 = #HL()
local camMoves = 0
send('take_cockpit')
local p0 = W.toLocal(W.cam).p
for i=1,40 do W.frame(1); local p=W.toLocal(W.cam).p; if math.abs(p.x-p0.x)+math.abs(p.y-p0.y)+math.abs(p.z-p0.z) > 0.005 then camMoves = camMoves + 1 end; p0=p end
R.log2 = HL():sub(n0+1)
R.camMoves = camMoves
W.axis('JOY_Z',0.3)
local vs, out2 = {}, nil
for i=1,400 do local a=vy(); W.frame(1); vs[#vs+1]=vy()-a; if W.stack[1]=='CameraFree' then out2=#vs; break end end
W.axis('JOY_Z',0); W.frame(20)
R.out2=out2
if out2 then local mn=1; for i=math.max(1,out2-12),out2-1 do if vs[i]<mn then mn=vs[i] end end; R.minV=mn end
R.full=0.3*1/60
send('take_cockpit'); W.frame(30)
-- 3) cambia Server.lua: los topes se miden de nuevo
local f=io.open(DIR..'Config/View/Server.lua','w'); f:write('-- cambiado\nViewSettings = {}\n'); f:close()
W.pit=true; W.stack[1]=nil; W.frame(10)
local n1 = #HL()
send('take_cockpit'); W.frame(40)
R.log3 = HL():sub(n1+1)
send('take_cockpit'); W.frame(10)
-- 4) v0.46.1: las vistas del avion estan en otros archivos Views*.lua de su carpeta (F-104): tambien cuentan
local function retake() W.pit=true; W.stack[1]=nil; W.frame(10); local n=#HL(); send('take_cockpit'); W.frame(40); local l=HL():sub(n+1); send('take_cockpit'); W.frame(10); return l end
R.log4a = retake()                                   -- nada ha cambiado: valen los guardados
local f=io.open(INST..'Mods/aircraft/C-101/ViewsC101Cmn.lua','w'); f:write('limit_x = 0.2\n'); f:close()
R.log4b = retake()                                   -- aparece un Views*.lua: se miden de nuevo
R.log4c = retake()                                   -- igual: valen
f=io.open(INST..'Mods/aircraft/C-101/ViewsC101Cmn.lua','w'); f:write('limit_x = 0.80  -- ampliado\n'); f:close()
R.log4d = retake()                                   -- cambia ese archivo: se miden de nuevo
f=io.open(INST..'Mods/aircraft/C-101/otro.lua','w'); f:write('-- no es de vistas\n'); f:close()
R.log4e = retake()                                   -- otro archivo cualquiera no cuenta
R.file4 = slurp(DIR..'Config/Camera6DOF_Cabinas.lua')
""")
R = lua.globals().R
f1 = R.file1 or ''
chk('C1. sale por el tope la primera vez', R.out1)
chk('C2. guarda el avion en Config\\Camera6DOF_Cabinas.lua (escala, retraso, neutra, tope de arriba, desfases)', all(x in f1 for x in ('["C-101CC"]', '["escala"]', '["retraso"]', '["neutra"]', '["arriba"] = 0.1', '["desfases"]')), f1[:300])
chk('C3. guarda la carpeta y la copia de su Views.lua (de make_flyable en entry.lua)', 'Mods\\\\aircraft\\\\C-101' in f1 and 'limits_6DOF = {x = {-0.25, 1.3}' in f1)
chk('C4. el archivo lo lee el configurador (return { ... } con textos largos)', f1.startswith('--') and '\nreturn {' in f1.replace('\r', ''))
chk('C5. la segunda vez no calibra (ya es conocido) y carga los topes', 'ya es conocido' in R.log2 and 'topes guardados' in R.log2 and ' 0 topes' not in R.log2, R.log2[-300:])
chk('C6. la segunda vez la camara no se mueve al empezar (sin calibracion)', R.camMoves == 0, R.camMoves)
chk('C7. la segunda vez sale por el tope de arriba sin pararse', R.out2 is not None and R.minV > 0.6 * R.full, (R.out2, R.minV))
chk('C8. si cambia Server.lua, los topes se miden de nuevo (desfases y escala se conservan)', 'se miden de nuevo' in R.log3 and 'ya es conocido' in R.log3, R.log3[-300:])
import re as _re
fm1 = _re.search(r'\["firma"\] = "([^"]*)"', f1); fm4 = _re.search(r'\["firma"\] = "([^"]*)"', R.file4 or '')
again = lambda l: 'se miden de nuevo' in l
chk('C9. v0.46.1: con solo Views.lua la firma es la de siempre (tres partes) y sin cambios valen los topes guardados',
    fm1 is not None and len(fm1.group(1).split(' ')) == 3 and not again(R.log4a) and 'topes guardados' in R.log4a, (fm1 and fm1.group(1), R.log4a[-200:]))
chk('C10. los otros Views*.lua de la carpeta del avion cuentan: al aparecer uno o al cambiar, los topes se miden de nuevo; sin cambios, valen',
    again(R.log4b) and not again(R.log4c) and again(R.log4d) and fm4 is not None and 'ViewsC101Cmn.lua=' in fm4.group(1), (again(R.log4b), again(R.log4c), again(R.log4d), fm4 and fm4.group(1)))
chk('C11. un archivo que no es de vistas no cuenta', not again(R.log4e) and 'ERROR' not in (R.log4e or ''), R.log4e[-200:])
