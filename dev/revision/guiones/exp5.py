import sys, os, shutil, tempfile
T='/home/claude/dcs-camera6dof/dev/tests'; sys.path.insert(0,T)
from c6dpaths import *
from lupa.lua51 import LuaRuntime
def run(cfg, script, breakEngine=False):
    DIR = tempfile.mkdtemp(prefix='rev_', dir='/tmp/claude-0/-home-claude/cfea6f39-1481-577a-88fd-f6c67662dcf3/scratchpad/rev') + '/'
    for sub in ('Scripts/Hooks', 'Scripts/Camera6DOF', 'Logs', 'Config'): os.makedirs(DIR + sub, exist_ok=True)
    copy_mod(MOD, DIR)
    if breakEngine: open(DIR + 'Scripts/Camera6DOF/engine.lua', 'w').write('esto no es lua')
    lua = LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR = DIR
    lua.globals().PYMK = lambda p: (os.makedirs(p, exist_ok=True), True)[1]
    lua.execute(open(T + '/harness_net.lua').read())
    hb = open(T + '/harness_bm.lua').read().replace('function I.addDeviceChangeCallback() end', 'function I.addDeviceChangeCallback(f) DEVCB=f end')
    assert 'DEVCB' in hb
    hb=hb.replace('function net.dostring_in(state,code)','function net.dostring_in(state,code) if TEXTS then TEXTS[#TEXTS+1]=code end')
    lua.execute(hb)
    lua.execute(r"""
function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
function send(f, op) BUS.send(47713, string.format('C6R1 %d %s %s', os.time()*1000, f, op or 'tap')) end
cfgfile([==[""" + cfg + r"""]==])
R={}
""" + script + """
HL=slurp(DIR..'Logs/Camera6DOF_Hook.log'); EL=slurp(DIR..'Logs/Camera6DOF_Engine.log')
""")
    G = lua.globals(); out = dict(R=dict(G.R.items()), HL=G.HL, EL=G.EL)
    shutil.rmtree(DIR, ignore_errors=True)
    return out
BASE="return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, speed={move=20, turn=40}, bookmarks={duration=6}, axes={ forward={src='JOY_Y', invert=false} }, udp_port=47613 %s }"

print('== E5: mensajes en pantalla con debug.overlay=false')
for be in (False, True):
    o = run(BASE % '', r"""
TEXTS={}
W=newWorld(); W.freecam(); W.frame(300)
R.n=#TEXTS; R.t=table.concat(TEXTS,' || ')
""", breakEngine=be)
    print(be, o['R'], [l for l in o['HL'].splitlines() if 'motor' in l][:4])
