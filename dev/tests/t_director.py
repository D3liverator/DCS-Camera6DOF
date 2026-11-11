# v0.6.0 / v0.6.1 (fase 3): export.lua y el hook repartidos en modulos. La camara y el zoom tienen que hacer exactamente lo
# mismo que con el export.lua de la v0.5.1 y el hook de la v0.6.0 en un recorrido con ejes, nivelado, seguimiento, camara en mano,
# marcadores y saltos de grupo. v0.10.0: el mod solo actua en F11 (el recorrido ya no pasa por la vista de objeto ni por F2) y las
# ordenes cambian (Camera6DOF_Set sin el argumento de la vista externa): las versiones de referencia se adaptan al cargarlas.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile
from lupa.lua51 import LuaRuntime
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
T = os.path.dirname(os.path.abspath(__file__))
MODS = ('link.lua', 'bm_files.lua', 'bm_world.lua', 'bm_track.lua', 'bm_groups.lua', 'hook_input.lua', 'hook_instance.lua', 'hook_zoom.lua', 'hook_viewcmd.lua', 'hook_remote.lua', 'hook_camera.lua', 'hook_probe.lua', 'hook_engine.lua', 'vec.lua', 'views.lua', 'freecam.lua', 'director.lua', 'recorder.lua', 'chase.lua', 'control.lua', 'motion.lua', 'bookmarks.lua', 'shared.lua', 'switch_instance.ps1')
R = []
def chk(n, ok, i=''):
    R.append(ok); print(('PASS ' if ok else 'FAIL ') + n + (' | ' + str(i)[:500] if i != '' and not ok else ''))

SCEN = r"""
local CFG = "return { smoothing=0.15, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, "..
  "speed={move=40,turn=45}, zoom={mode='fov', fov_min=5, fov_max=120}, level={button={src='JOY_BTN7'},toggle=true,roll=true,pitch=false}, "..
  "track={button={src='JOY_BTN6'},toggle=true,radius=150,smoothing=0.5,rate=180,lead=0.2,stabilize=0.3,compensate=100,offset_frame=60}, "..
  "shake={button={src='JOY_BTN8'},toggle=true,amplitude=0.4,position=0.1,frequency=0.4,ramp=0.5}, "..
  "bookmarks={save={src='JOY_BTN4'}, next={src='JOY_BTN5'}, duration=1}, "..
  "view_transition={duration=0}, axes={zoom={src='JOY_Z'}} }"
writeFile(DIR..'Config/Camera6DOF.lua',CFG)
local W=newWorld(); W.freecam(); W.obj.vel={x=80,y=0,z=10}; W.obj.dh=0.02
if OLDHOOK then   -- hook de la v0.6.0: mandaba los botones como Camera6DOF_BM; desde la v0.11.0 van por Camera6DOF_Btn
  local orig=W.env.Camera6DOF_BM
  W.env.Camera6DOF_BM=function(a,k,m,f,d)
    if a=='enter' then return orig(a,k,m,f,d,0) end
    if a=='gonext' or a=='goprev' then return W.env.Camera6DOF_Btn(a=='gonext' and 'next_aircraft' or 'prev_aircraft','',f,m,0) end
    return W.env.Camera6DOF_Btn('bm_'..a,'',f,m,0)
  end
end
local out={}
local function rec(n) for i=1,n do W.frame(1)
  local c=W.cam; out[#out+1]=string.format('%.5f %.5f %.5f %.6f %.6f %.6f %.6f %.6f %.6f %.3f',c.p.x,c.p.y,c.p.z,c.x.x,c.x.y,c.x.z,c.y.x,c.y.y,c.y.z,W.fov) end end
local function press(e) W.button(true,e); rec(2); W.button(false,e); rec(2) end
local function setcam(p,F,U) W.cam={p=p,x=F,y=U}; W.cam.z=cross(F,U) end
local o=W.obj.pos
setcam({x=o.x-500,y=o.y+60,z=o.z+200},{x=0.94,y=0,z=-0.34},{x=0,y=1,z=0}); rec(20)
W.axis('JOY_Y',0.7); W.axis('JOY_RX',-0.4); W.axis('JOY_RZ',0.3); rec(60)
W.axis('JOY_Y',0); W.axis('JOY_RX',0); W.axis('JOY_RZ',0); rec(30)
press(5007); rec(60)                       -- nivelado
press(5004); rec(10)                       -- guardar marcador
press(5006); rec(120)                      -- seguimiento
W.axis('JOY_RX',0.6); rec(40); W.axis('JOY_RX',0); rec(60)   -- desplazamiento de encuadre
press(5008); rec(90)                       -- camara en mano
W.axis('JOY_X',0.5); rec(40); W.axis('JOY_X',0); rec(30)
W.axis('JOY_Z',0.6); rec(40); W.axis('JOY_Z',0); rec(20); W.axis('JOY_Z',-0.4); rec(30); W.axis('JOY_Z',0); rec(20)   -- zoom
press(5008); rec(60)
press(5005); rec(90)                       -- marcador siguiente
W.env.Camera6DOF_Btn('next_aircraft','',0,'',0); rec(120)   -- salto de grupo (F11)
W.env.Camera6DOF_Btn('prev_aircraft','',0,'',0); rec(120)
W.axis('JOY_Y',0.5); rec(30); W.axis('JOY_Y',0); rec(30)
press(5006); rec(30)
TRACE=table.concat(out,'\n')
"""

def run(export_src, hook_src=None, bm_src=None):
    DIR = tempfile.mkdtemp(prefix='dcs_dir_') + '/'
    for sub in ('Scripts/Hooks', 'Scripts/Camera6DOF', 'Logs', 'Config'): os.makedirs(DIR + sub, exist_ok=True)
    hsrc = open(hook_src or (SRC + 'Scripts/Hooks/Camera6DOF-hook.lua'), encoding='utf-8').read()
    if hook_src:   # v0.6.6: el hook mira la pila de entrada en cada fotograma (antes cada 0.05 s); lo demas igual que la v0.6.0
        hsrc = hsrc.replace('if now - lastStackCheck >= 0.05 then', 'if now - lastStackCheck >= 0 then')
        # v0.10.0: Camera6DOF_Set ya no lleva el argumento de la vista externa
        a0 = "%d,%d,%d,%.3f)',"; assert a0 in hsrc; hsrc = hsrc.replace(a0, "%d,%d,%.3f)',", 1)
        a1 = "8 * stickyFlag, freecam and 0 or 1, fov)"; assert a1 in hsrc; hsrc = hsrc.replace(a1, "8 * stickyFlag, fov)", 1)
        hsrc = hsrc.replace('cfg.bookmarks.native_gap', '0.1').replace('cfg.active_layers', "(cfg.active_layers or {'CameraFree'})")      # opciones quitadas en la v0.10.0
    open(DIR + 'Scripts/Hooks/Camera6DOF-hook.lua', 'w', encoding='utf-8').write(hsrc)
    for f in MODS: shutil.copy(SRC + 'Scripts/Camera6DOF/' + f, DIR + 'Scripts/Camera6DOF/' + f)
    esrc = open(export_src, encoding='utf-8').read()
    a2 = 'function Camera6DOF_Set(fwd, up, right, pan, tilt, roll, mode, mmul, tmul, level, track, ext, fov)'
    if a2 in esrc: esrc = esrc.replace(a2, 'function Camera6DOF_Set(fwd, up, right, pan, tilt, roll, mode, mmul, tmul, level, track, fov, ext)', 1)   # v0.10.0
    # v0.11.0: los botones de marcador llegan como Camera6DOF_Btn (las versiones de antes recibian Camera6DOF_BM)
    a3 = 'local BRIDGE_FN = { Camera6DOF_Set = true, Camera6DOF_Cmd = true, Camera6DOF_BM = true }'
    if a3 in esrc:
        esrc = esrc.replace(a3, a3.replace(' }', ', Camera6DOF_Btn = true }'), 1)
        esrc += ("\nfunction Camera6DOF_Btn(name, arg, fov, map) local a = tostring(name):match('^bm_(%a+)$'); "
                 "if a then return Camera6DOF_BM(a, 'free', map, fov, 1, 0, 0, tonumber(arg) or 0) end "
                 "if name == 'next_aircraft' or name == 'prev_aircraft' then return Camera6DOF_BM(name == 'next_aircraft' and 'gonext' or 'goprev', 'free', '', 0, 1, 0, 0, 0, 0) end return 'ok' end\n")
    open(DIR + 'Scripts/Camera6DOF/export.lua', 'w', encoding='utf-8').write(esrc)
    if bm_src: shutil.copy(bm_src, DIR + 'Scripts/Camera6DOF/bookmarks.lua')
    lua = LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR = DIR
    lua.globals().PYMK = lambda p: (os.makedirs(p, exist_ok=True), True)[1]
    lua.execute(open(T + '/harness_net.lua').read()); lua.execute(open(T + '/harness_bm.lua').read())
    lua.globals().OLDHOOK = bool(hook_src)
    lua.execute(SCEN)
    tr = lua.globals().TRACE
    log = open(DIR + 'Logs/Camera6DOF_Export.log', encoding='utf-8', errors='replace').read()
    hlog = open(DIR + 'Logs/Camera6DOF_Hook.log', encoding='utf-8', errors='replace').read()
    if hook_src is None: log = log + '\n' + hlog
    shutil.rmtree(DIR, ignore_errors=True)
    return tr, log

a, la = run(FIX + 'export_v0.5.1.lua')
b, lb = run(SRC + 'Scripts/Camera6DOF/export.lua')
A, B = a.split('\n'), b.split('\n')
# v0.9.0: el viaje al marcador siguiente y los saltos de grupo (fotogramas 1019 a 1352) usan el modelo de movimiento nuevo (otra
# curva); v0.9.2: tambien el giro al empezar el seguimiento (188 a 640). El resto tiene que salir igual
TRAVEL = set(range(747, 1085)) | set(range(188, 641))      # (v0.10.0: sin las vistas de objeto y F2, los saltos van antes)
# despues del giro al empezar el seguimiento, el seguimiento normal (amortiguacion exponencial) se acerca al mismo sitio sin llegar
# a ser identico: fuera de los viajes, como mucho 1 mm / 0.001 en los ejes. v0.13.0: el nivelado quita en el mismo fotograma el
# alabeo que meten los giros del seguimiento (antes quedaba un poco): la camara avanza con otros ejes, como mucho 5 mm de diferencia
def near(a, b):
    if a == b: return True
    x, y = a.split(), b.split()
    return len(x) == len(y) and all(abs(float(u) - float(v)) <= (5e-3 if k < 3 else 1e-3) for k, (u, v) in enumerate(zip(x, y)))
diff = next((i for i in range(min(len(A), len(B))) if i not in TRAVEL and not near(A[i], B[i])), None)
chk('D1. misma camara fotograma a fotograma que la v0.5.1 (%d fotogramas; salvo los viajes: marcador, salto de grupo y giro al empezar el seguimiento)' % len(A), len(A) == len(B) and diff is None,
    'fotograma %s: %s / %s' % (diff, A[diff] if diff is not None else '', B[diff] if diff is not None else ''))
moved = len(set(A)) > 300
h_old, _ = run(SRC + 'Scripts/Camera6DOF/export.lua', FIX + 'hook_v0.6.0.lua')
HA = h_old.split('\n')
hd = next((i for i in range(min(len(HA), len(B))) if HA[i] != B[i]), None)
chk('D1b. hook en modulos: misma camara y mismo zoom que el hook de la v0.6.0', len(HA) == len(B) and hd is None,
    'fotograma %s: %s / %s' % (hd, HA[hd] if hd is not None else '', B[hd] if hd is not None else ''))
fovs = set(l.split()[-1] for l in B)
b_old, _ = run(SRC + 'Scripts/Camera6DOF/export.lua', None, FIX + 'bookmarks_v0.6.2.lua')
BA = b_old.split('\n')
bd = next((i for i in range(min(len(BA), len(B))) if i not in TRAVEL and not near(BA[i], B[i])), None)
chk('D1d. bookmarks.lua en modulos (bm_*.lua): misma camara que el de la v0.6.2 (marcadores, seguimiento, salto de grupo; salvo los viajes)', len(BA) == len(B) and bd is None,
    'fotograma %s: %s / %s' % (bd, BA[bd] if bd is not None else '', B[bd] if bd is not None else ''))
chk('D1c. el recorrido usa el zoom', len(fovs) > 20, len(fovs))
chk('D2. el recorrido mueve de verdad la camara', moved, len(set(A)))
chk('D4. el director anota quien lleva la camara y la vista', 'director: vista free, camara: marcador' in lb and 'vista: free' in lb, lb[-1500:])
chk('D4b. el recorrido incluye un salto de grupo de verdad', 'saltar de grupo (derecha)' in lb and 'saltar de grupo (izquierda)' in lb, [l for l in lb.split('\n') if 'grupo' in l][:3])
chk('D5. sin errores', 'ERROR' not in lb, [l for l in lb.split('\n') if 'ERROR' in l][:3])

# un modulo que falta: Export avisa y no rompe a los demas scripts de Export.lua
DIR = tempfile.mkdtemp(prefix='dcs_dir_') + '/'
for sub in ('Scripts/Camera6DOF', 'Logs', 'Config'): os.makedirs(DIR + sub, exist_ok=True)
for f in MODS + ('export.lua',):
    if f != 'director.lua': shutil.copy(SRC + 'Scripts/Camera6DOF/' + f, DIR + 'Scripts/Camera6DOF/' + f)
open(DIR + 'Config/Camera6DOF.lua', 'w').write('return {}')
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute("package.preload['lfs']=function() return { writedir=function() return '%s' end, attributes=function() return nil end, currentdir=function() return '.' end } end" % DIR)
lua.execute("N=0; LuaExportAfterNextFrame=function() N=N+1 end; local ok, e = pcall(dofile, '%sScripts/Camera6DOF/export.lua'); OK=ok; E=tostring(e); pcall(LuaExportAfterNextFrame)" % DIR)
g = lua.globals()
log = open(DIR + 'Logs/Camera6DOF_Export.log', encoding='utf-8').read() if os.path.exists(DIR + 'Logs/Camera6DOF_Export.log') else ''
chk('D6. falta un modulo: export.lua no da error y lo anota en el log', g.OK and 'no se pudieron cargar los modulos' in log, (g.E, log[-300:]))
chk('D7. falta un modulo: el LuaExportAfterNextFrame de otro script sigue funcionando', g.N == 1, g.N)
shutil.rmtree(DIR, ignore_errors=True)

# un modulo del hook que falta: el hook lo anota y no da error (DCS sigue)
DIR = tempfile.mkdtemp(prefix='dcs_dir_') + '/'
for sub in ('Scripts/Camera6DOF', 'Scripts/Hooks', 'Logs', 'Config'): os.makedirs(DIR + sub, exist_ok=True)
for f in MODS:
    if f != 'hook_zoom.lua': shutil.copy(SRC + 'Scripts/Camera6DOF/' + f, DIR + 'Scripts/Camera6DOF/' + f)
shutil.copy(SRC + 'Scripts/Hooks/Camera6DOF-hook.lua', DIR + 'Scripts/Hooks/')
open(DIR + 'Config/Camera6DOF.lua', 'w').write('return {}')
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute("package.preload['lfs']=function() return { writedir=function() return '%s' end, attributes=function() return nil end, mkdir=function() return true end } end" % DIR)
lua.execute("CB=nil; DCS={ setUserCallbacks=function(t) CB=t end, getRealTime=function() return 0 end }; local ok, e = pcall(dofile, '%sScripts/Hooks/Camera6DOF-hook.lua'); OK=ok; E=tostring(e)" % DIR)
g = lua.globals()
log = open(DIR + 'Logs/Camera6DOF_Hook.log', encoding='utf-8').read() if os.path.exists(DIR + 'Logs/Camera6DOF_Hook.log') else ''
chk('D8. falta un modulo del hook: no da error, lo anota y no registra callbacks', g.OK and 'no se pudo cargar hook_zoom.lua' in log and g.CB is None, (g.E, log[-300:]))
shutil.rmtree(DIR, ignore_errors=True)
print('TOTAL', sum(R), '/', len(R))
