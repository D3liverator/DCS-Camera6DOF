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

print('== E1: respuestas res del motor')
o = run(BASE % '', r"""
W=newWorld(); W.freecam(); W.frame(30)
local bus=W.eng.__Camera6DOF_bus
bus.inbox[#bus.inbox+1]={'call','return Camera6DOF_BM("save","free","Caucasus",60.000,1.000,0)'}
bus.inbox[#bus.inbox+1]={'call','return os.exit()'}
W.frame(10)
R.res=#BUS.msgs('res'); R.first=BUS.msgs('res')[1]
""")
print(o['R'], [l for l in o['HL'].splitlines() if 'respuesta' in l or 'fallo' in l], [l for l in o['EL'].splitlines() if 'ERROR' in l])

print('== E2: transicion de FOV de marcador fuera de F11')
o = run(BASE % '', r"""
W=newWorld(); W.freecam(); W.frame(30)
W.fov=30; send('bm_save'); W.frame(10)
W.axis('JOY_Y',1); W.frame(30); W.axis('JOY_Y',0); W.frame(5)
W.fov=90; W.frame(5)
send('bm_goto','1'); W.frame(60)          -- 1 s de un viaje de 6 s
R.fovAtLeave=W.fov; local n0=#W.fovSets
W.leave(); W.frame(5); W.fov=70; W.frame(120)   -- sale de F11; DCS pone el FOV de la otra vista (70)
R.setsOutside=#W.fovSets-n0; R.fovOutside=W.fov; R.stack=table.concat(W.stack,'>')
local n1=#W.fovSets
W.cb.onSimulationStop(); W.fov=55; W.frame(60); R.setsMenu=#W.fovSets-n1; R.fovMenu=W.fov
""")
print(o['R'])

print('== E3: cambio de dispositivo con la capa quitada (cockpit_release)')
o = run(BASE % ', cockpit_release=true', r"""
W=newWorld(); W.frame(90)
R.layerAfterRelease=tostring(W.layers.Camera6DOF)
DEVCB(); W.frame(180)
R.layerAfterDevChange=tostring(W.layers.Camera6DOF); R.stack=table.concat(W.stack,'>')
""")
print(o['R']); print([l for l in o['HL'].splitlines() if 'capa' in l])

print('== E5: mensajes en pantalla con debug.overlay=false')
for be in (False, True):
    o = run(BASE % '', r"""
TEXTS={}
local od=net.dostring_in
net.dostring_in=function(st,code) TEXTS[#TEXTS+1]=code; return od(st,code) end
W=newWorld(); W.freecam(); W.frame(300)
R.n=#TEXTS; R.t=table.concat(TEXTS,' || ')
""", breakEngine=be)
    print(be, o['R'], [l for l in o['HL'].splitlines() if 'motor' in l][:4])
