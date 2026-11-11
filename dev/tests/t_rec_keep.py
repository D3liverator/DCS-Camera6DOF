# v0.11.9: grabador: se borran solas las grabaciones antiguas (debug.record_keep) y las aeronaves grabadas se graban en cada fotograma
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile
from lupa.lua51 import LuaRuntime
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
DIR = tempfile.mkdtemp(prefix='dcs_reck_') + '/'
for sub in ('Scripts/Hooks', 'Scripts/Camera6DOF', 'Logs', 'Config'): os.makedirs(DIR + sub, exist_ok=True)
for rel in ('Scripts/Hooks/Camera6DOF-hook.lua', 'Scripts/Camera6DOF/shared.lua', 'Scripts/Camera6DOF/export.lua', 'Scripts/Camera6DOF/link.lua','Scripts/Camera6DOF/vec.lua','Scripts/Camera6DOF/views.lua','Scripts/Camera6DOF/freecam.lua','Scripts/Camera6DOF/director.lua','Scripts/Camera6DOF/recorder.lua','Scripts/Camera6DOF/chase.lua', 'Scripts/Camera6DOF/control.lua', 'Scripts/Camera6DOF/motion.lua','Scripts/Camera6DOF/hook_input.lua','Scripts/Camera6DOF/hook_instance.lua','Scripts/Camera6DOF/hook_zoom.lua','Scripts/Camera6DOF/hook_viewcmd.lua','Scripts/Camera6DOF/hook_remote.lua', 'Scripts/Camera6DOF/hook_camera.lua', 'Scripts/Camera6DOF/hook_probe.lua', 'Scripts/Camera6DOF/hook_engine.lua','Scripts/Camera6DOF/bm_files.lua','Scripts/Camera6DOF/bm_world.lua','Scripts/Camera6DOF/bm_track.lua','Scripts/Camera6DOF/bm_groups.lua',
            'Scripts/Camera6DOF/bookmarks.lua', 'Scripts/Camera6DOF/switch_instance.ps1'):
    shutil.copy(SRC + rel, DIR + rel)
lua = LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR = DIR
lua.globals().PYMK = lambda p: (os.makedirs(p, exist_ok=True), True)[1]
lua.globals().PYLS = lambda p: lua.table_from(sorted(os.listdir(p))) if os.path.isdir(p) else None
T = os.path.dirname(os.path.abspath(__file__))
lua.execute(open(T + '/harness_net.lua').read()); lua.execute(open(T + '/harness_bm.lua').read())
for k in range(12): open(DIR + 'Logs/Camera6DOF_Rec_20260101_0000%02d.c6r' % k, 'w').write('C6REC1 viejo\n')
open(DIR + 'Logs/otra_cosa.c6r', 'w').write('no es del grabador')
lua.execute(r"""
cfgfile("return { smoothing=0.1, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, axes={ forward={src='JOY_Y'} }, "..
  "debug={record=true, record_minutes=5, record_radius=20000, record_keep=5} }")
local W=newWorld(); W.obj.vel={x=60,y=0,z=0}; W.obj.dh=0.05
W.env.LoGetModelTime=function() return math.floor(W.T*1000+1e-6)/1000 end
local o=W.obj.pos
W.freecam(); W.cam={p={x=o.x-800,y=o.y+200,z=o.z},x={x=1,y=0,z=0},y={x=0,y=1,z=0},z={x=0,y=0,z=1}}
W.frame(200)
W.cb.onSimulationStop(); W.env.LuaExportStop()
""")
import glob
recs = sorted(os.path.basename(p) for p in glob.glob(DIR + 'Logs/Camera6DOF_Rec_*.c6r'))
def chk(n, c, i=None): print(('PASS ' if c else 'FAIL ') + n + ('   [%s]' % (i,) if i is not None else ''))
chk('K1. al empezar a grabar se borran las grabaciones mas antiguas: quedan debug.record_keep (5, con la nueva)', len(recs) == 5
    and recs[:4] == ['Camera6DOF_Rec_20260101_0000%02d.c6r' % k for k in range(8, 12)] and not recs[4].startswith('Camera6DOF_Rec_2026010'), recs)
chk('K2. no toca otros archivos de Logs', os.path.exists(DIR + 'Logs/otra_cosa.c6r'))
new = DIR + 'Logs/' + recs[-1]
L = open(new, encoding='utf-8', errors='replace').read().split('\n')
fr = oc = 0; cur = False; seen = False
for l in L:
    if l.startswith('O 16777472 '): seen = True
    if l.startswith('F ') and seen: fr += 1; cur = False
    elif l.startswith('O 16777472 ') and not cur: oc += 1; cur = True
chk('K3. las aeronaves grabadas se graban en cada fotograma aunque el mod no las lea (desde que aparece, > 98 % de los fotogramas)', fr > 100 and oc > 0.98 * fr, (oc, fr))
el = open(DIR + 'Logs/Camera6DOF_Export.log', encoding='utf-8', errors='replace').read()
chk('K4. lo anota en el log y sin errores', 'borradas 8 grabaciones antiguas' in el and 'ERROR' not in el)
shutil.rmtree(DIR, ignore_errors=True)
