import sys, os, shutil, tempfile
T='/home/claude/dcs-camera6dof/dev/tests'
sys.path.insert(0,T)
from c6dpaths import *
from lupa.lua51 import LuaRuntime
def make_src():
    d = tempfile.mkdtemp(prefix='c6d_src_', dir=os.path.dirname(os.path.abspath(__file__))) + '/'
    shutil.copytree(MOD, d, dirs_exist_ok=True)
    p = d + 'Scripts/Camera6DOF/shared.lua'
    s = open(p, encoding='utf-8').read()
    base = open(FIX + 'test_base.lua', encoding='utf-8').read()
    a = "    local cfg = {}\n    M.lastError = nil\n"
    assert a in s
    s = s.replace(a, a + "    merge(cfg, (loadstring or load)(TESTBASE)())   -- SOLO PRUEBAS\n")
    s = s.replace("local M = {}", "local M = {}\nlocal TESTBASE = [=====[" + base + "]=====]", 1)
    open(p, 'w', encoding='utf-8').write(s)
    return d
SRC = make_src()
PRE = r"""
CFGBASE = "smoothing=0.15, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, speed={move=160,turn=55}, "..
  "axes={ forward={src='JOY_Y', invert=false}, pan={src='JOY_RX', invert=false}, tilt={src='JOY_RZ', invert=false}, roll={src='JOY_RY', invert=false}, up={src='JOY_Z', invert=false}, right={src='JOY_X', invert=false} }, "..
  "level={ toggle=true, roll=true, pitch=false, rate=90, smoothing=0.2 }, bookmarks={duration=10}, "..
  "track={ toggle=true, radius=150, smoothing=1, rate=180, lead=0.15, offset_max=10, offset_return=1.5, stabilize=0, approach=4, switch_margin=25, hop_hold=10, compensate=100, offset_frame=80 }, "..
  "shake={ toggle=true, amplitude=0.1, position=0, frequency=0.15, ramp=2, onboard_gain=0.6, onboard_frequency=2.5, onboard_damping=0.3 }, "..
  "view_transition={duration=10, duration_long=15, max_distance=20000}, "..
  "chase={ toggle=true, distance=60, elevation=8, azimuth=180, frame='heading', lag=0.6, orbit_rate=60, zoom_rate=1, min_distance=10, max_distance=3000, onboard_speed=5, onboard_turn=45 }"
function mk(extra) cfgfile("return { "..CFGBASE..(extra and (", "..extra) or "").." }"); local W=newWorld(); W.FPS=90; W.freecam(); return W end
function send(f, op) BUS.send(47713, string.format('C6R1 %d %s %s', os.time()*1000, f, op or 'tap')) end
function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
function nrm(v) local n=math.sqrt(dot(v,v)); return {x=v.x/n,y=v.y/n,z=v.z/n} end
function dist(a,b) local d={x=a.x-b.x,y=a.y-b.y,z=a.z-b.z}; return math.sqrt(dot(d,d)) end
function angd(a,b) return math.deg(math.acos(math.max(-1,math.min(1,dot(nrm(a),nrm(b)))))) end
function aimErr(W) local q=W.obj.pos; return angd({x=q.x-W.cam.p.x,y=q.y-W.cam.p.y,z=q.z-W.cam.p.z}, W.cam.x) end
function setcam(W,p,F,U) F=nrm(F); U=U or {x=0,y=1,z=0}; local d=dot(U,F); U=nrm({x=U.x-F.x*d,y=U.y-F.y*d,z=U.z-F.z*d}); W.cam={p=p,x=F,y=U,z=cross(F,U)} end
function errs() local el=slurp(DIR..'Logs/Camera6DOF_Engine.log'); for l in el:gmatch('[^\n]*ERROR[^\n]*') do print('  LOG '..l) end end
"""
def run(script):
    DIR = tempfile.mkdtemp(prefix='dcs_rev_', dir=os.path.dirname(os.path.abspath(__file__))) + '/'
    for sub in ('Scripts/Hooks','Scripts/Camera6DOF','Logs','Config'): os.makedirs(DIR+sub, exist_ok=True)
    copy_mod(SRC, DIR)
    lua = LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR = DIR
    lua.globals().PYMK = lambda p: (os.makedirs(p, exist_ok=True), True)[1]
    lua.execute(open(T+'/harness_net.lua').read()); lua.execute(open(T+'/harness_bm.lua').read())
    lua.execute(PRE); lua.execute(script)
    shutil.rmtree(DIR, ignore_errors=True)
if __name__ == '__main__':
    for f in sys.argv[1:]:
        print('=== '+f); run(open(f).read())
    shutil.rmtree(SRC, ignore_errors=True)
