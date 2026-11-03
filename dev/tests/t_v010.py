# v0.10.0: limpieza. El mod solo actua en la camara libre (F11): en la cabina, la F2 o la vista de objeto de DCS no mueve la camara
# ni el zoom; los botones F2 / Ctrl der.+F2 / avion siguiente entran en F11 con la vista de avion; cockpit_release suelta la capa
# fuera de F11; las opciones quitadas se ignoran sin error; el estado para Touch Portal da la vista de avion como la de su boton.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile
from lupa.lua51 import LuaRuntime
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
T = os.path.dirname(os.path.abspath(__file__))
DIR = tempfile.mkdtemp(prefix='dcs_v010_') + '/'
for sub in ('Scripts/Hooks', 'Scripts/Camera6DOF', 'Logs', 'Config'): os.makedirs(DIR + sub, exist_ok=True)
shutil.copy(SRC + 'Scripts/Hooks/Camera6DOF-hook.lua', DIR + 'Scripts/Hooks/Camera6DOF-hook.lua')
for f in os.listdir(SRC + 'Scripts/Camera6DOF'): shutil.copy(SRC + 'Scripts/Camera6DOF/' + f, DIR + 'Scripts/Camera6DOF/' + f)
lua = LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR = DIR
lua.globals().PYMK = lambda p: (os.makedirs(p, exist_ok=True), True)[1]
lua.execute(open(T + '/harness_net.lua').read()); lua.execute(open(T + '/harness_bm.lua').read())
lua.execute(r"""
local function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
local function dist(a,b) local d={x=a.x-b.x,y=a.y-b.y,z=a.z-b.z}; return math.sqrt(dot(d,d)) end
local function copy(p) return {x=p.x,y=p.y,z=p.z} end
local function send(c) BUS.send(47713, string.format('C6R1 %d %s', os.time()*1000, c)) end
local function lastState() local r=BUS.sent(47700); return r[#r] or '' end
local function noFree(W) for i = #W.stack, 1, -1 do if W.stack[i] == 'CameraFree' then table.remove(W.stack, i) end end end
-- opciones quitadas en la v0.10.0 (active_layers con la vista de objeto, external_views...): se ignoran
cfgfile("return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraObject'}, external_views=true, "..
  "external_min_distance=12, axes={ forward={src='JOY_Y'}, zoom={src='JOY_RZ'} }, zoom={mode='fov', fov_min=5, fov_max=120, fov_rate=1}, "..
  "level={button={src='JOY_BTN7'}, in_object=true}, bookmarks={duration=1, native_gap=0.2}, views={codes={free=158, f2=8}, aircraft_gap=0.2}, "..
  "view_transition={duration=1, duration_long=1, max_distance=20000, look_origin=true, track_origin=true}, "..
  "chase={toggle=true, distance=60, elevation=10, azimuth=180, frame='heading', lag=0, stabilize=0, predict=false} }")
local S=dofile(DIR..'Scripts/Camera6DOF/shared.lua'); local c=S.load()
V1 = c.active_layers==nil and c.external_views==nil and c.level.in_object==nil and c.bookmarks.native_gap==nil and c.views.aircraft_gap==nil
  and c.view_transition.look_origin==nil and c.views.codes.free==158 and c.views.codes.f2==nil and S.lastError==nil
local W=newWorld(); W.obj.vel={x=0,y=0,z=0}; W.obj.dh=0
-- 1) cabina / F2 de DCS (sin capa de camara): el eje no mueve la camara ni el zoom
W.cam={p={x=W.obj.pos.x-300,y=W.obj.pos.y+20,z=W.obj.pos.z},x={x=1,y=0,z=0},y={x=0,y=1,z=0},z={x=0,y=0,z=1}}
W.frame(30)
local p0=copy(W.cam.p); local f0=W.fov
W.axis('JOY_Y',1); W.axis('JOY_RZ',1); W.frame(60); W.axis('JOY_Y',0); W.axis('JOY_RZ',0); W.frame(10)
V2 = { dist(W.cam.p,p0), W.fov-f0 }
-- 2) vista de objeto de DCS (Ctrl der.+F2 con el teclado): tampoco
W.objcam(); W.frame(30); p0=copy(W.cam.p); f0=W.fov
W.axis('JOY_Y',1); W.axis('JOY_RZ',1); W.frame(60); W.axis('JOY_Y',0); W.axis('JOY_RZ',0); W.frame(10)
V3 = { dist(W.cam.p,p0), W.fov-f0 }
for i = #W.stack, 1, -1 do if W.stack[i] == 'CameraObject' then table.remove(W.stack, i) end end
W.frame(30)
-- 3) en F11 si (aunque active_layers diga otra cosa)
W.freecam(); W.frame(30); p0=copy(W.cam.p)
W.axis('JOY_Y',1); W.frame(60); W.axis('JOY_Y',0); W.frame(10)
V4 = dist(W.cam.p,p0)
-- 4) boton onboard (Ctrl der.+F2) fuera de F11: pulsa F11 (158) y enciende la vista de avion en modo onboard
noFree(W); W.frame(60)
W.cam={p={x=W.obj.pos.x-300,y=W.obj.pos.y+20,z=W.obj.pos.z},x={x=1,y=0,z=0},y={x=0,y=1,z=0},z={x=0,y=0,z=1}}; W.frame(10)
W.cmds={}
send('view_object tap'); W.frame(3)
local pressed=false; for _,k in ipairs(W.cmds) do if k.c==158 then pressed=true end end
W.freecam(); W.frame(120)
local el=slurp(DIR..'Logs/Camera6DOF_Export.log')
V5 = { pressed, el:find('ACTIVADA',1,true)~=nil, lastState():match('view=%S*') or '' }
-- 5) boton F2 en F11: persecucion (estado view=external, para el boton F2 de Touch Portal); F11 la apaga (view=free)
send('view_f2 tap'); W.frame(60)
local s1=lastState():match('view=%S*') or ''
send('view_free tap'); W.frame(60)
V6 = { s1, lastState():match('view=%S*') or '' }
-- 6) los comandos de DCS que pulsa el mod son solo el de F11 (nunca F2 = 8 ni Ctrl der.+F2 = 1708)
local other=false; for _,k in ipairs(W.cmds) do if k.c~=158 then other=true end end
V7 = not other
local hl=slurp(DIR..'Logs/Camera6DOF_Hook.log'); el=slurp(DIR..'Logs/Camera6DOF_Export.log')
V8 = not el:find('ERROR') and not hl:find('ERROR')
""")
G = lua.globals()
def chk(n, c, i=None): print(('PASS ' if c else 'FAIL ') + n + ('   [%s]' % (i,) if i is not None else ''))
chk('V1. las opciones quitadas en la v0.10.0 se ignoran sin aviso (de views.codes queda solo free)', G.V1)
chk('V2. cabina / F2 de DCS: el mod no mueve la camara ni el zoom', G.V2[1] < 0.01 and abs(G.V2[2]) < 1e-6, tuple(G.V2.values()))
chk('V3. vista de objeto de DCS: tampoco', G.V3[1] < 0.01 and abs(G.V3[2]) < 1e-6, tuple(G.V3.values()))
chk('V4. en F11 si (active_layers ya no cuenta)', G.V4 > 10, G.V4)
chk('V5. boton onboard fuera de F11: entra en F11 (158) con la vista de avion onboard (estado view=object)', G.V5[1] and G.V5[2] and G.V5[3] == 'view=object', tuple(G.V5.values()))
chk('V6. boton F2 en F11: persecucion (view=external); boton F11: la apaga (view=free)', G.V6[1] == 'view=external' and G.V6[2] == 'view=free', tuple(G.V6.values()))
chk('V7. el mod no pulsa ningun comando de vista de DCS salvo F11', G.V7)
chk('V8. sin errores', G.V8)
shutil.rmtree(DIR, ignore_errors=True)
