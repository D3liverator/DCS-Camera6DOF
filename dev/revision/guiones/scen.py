import sys, os, shutil, tempfile
REPO = os.environ.get('REPO', '/home/claude/dcs-camera6dof') + '/'
T = REPO + 'dev/tests/'
sys.path.insert(0, T); os.environ.setdefault('C6D_OUT', '/tmp/claude-0/-home-claude/cfea6f39-1481-577a-88fd-f6c67662dcf3/scratchpad/rev/out/')
import run_tests as rt
from lupa.lua51 import LuaRuntime
SRC = rt.make_src()
def run(body, pre=''):
    DIR = tempfile.mkdtemp(prefix='c6d_scen_') + '/'
    for sub in ('Scripts/Hooks', 'Scripts/Camera6DOF', 'Logs', 'Config'): os.makedirs(DIR + sub, exist_ok=True)
    shutil.copy(SRC + 'Scripts/Hooks/Camera6DOF-hook.lua', DIR + 'Scripts/Hooks/Camera6DOF-hook.lua')
    for f in os.listdir(SRC + 'Scripts/Camera6DOF'): shutil.copy(SRC + 'Scripts/Camera6DOF/' + f, DIR + 'Scripts/Camera6DOF/' + f)
    lua = LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR = DIR
    lua.globals().PYMK = lambda p: (os.makedirs(p, exist_ok=True), True)[1]
    lua.execute(open(T + 'harness_net.lua').read()); lua.execute(open(T + 'harness_bm.lua').read())
    lua.execute(pre + r"""
cfgfile("return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, "..
  "axes={ forward={src='JOY_Y', invert=false}, pan={src='JOY_RX', invert=false}, tilt={src='JOY_RZ', invert=false}, roll={src='JOY_RY', invert=false}, up={src='JOY_Z', invert=false}, right={src='JOY_X', invert=false} }, "..
  "speed={move=20, turn=40}, bookmarks={duration=2}, view_transition={duration=1, duration_long=1, max_distance=20000}, views={ buttons='select' }, "..
  "track={radius=150, smoothing=0.2, rate=180, compensate=100, stabilize=0, toggle=true}, level={toggle=true, pitch=true, roll=true}, "..
  "shake={ toggle=true, amplitude=0.5, position=0.5, frequency=0.5, ramp=0.5 }, "..
  "chase={ toggle=true, distance=60, elevation=10, azimuth=180, frame='heading', lag=0, stabilize=0, orbit_rate=60, zoom_rate=1, min_distance=10, max_distance=3000, onboard_speed=5, onboard_turn=45 } }")
W=newWorld(); W.FPS=50
W.obj.dh=0.3
W.freecam()
function send(f, op) BUS.send(47713, string.format('C6R1 %d %s %s', os.time()*1000, f, op or 'tap')) end
function state() local r=BUS.sent(47700); return r[#r] or '' end
function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
function dd(a,b) return math.sqrt((a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2) end
function ang(a,b) local d=dot(a,b); if d>1 then d=1 elseif d<-1 then d=-1 end; return math.deg(math.acos(d)) end
function unitv(v) local n=math.sqrt(dot(v,v)); return {x=v.x/n,y=v.y/n,z=v.z/n} end
function toObj() return unitv({x=W.obj.pos.x-W.cam.p.x,y=W.obj.pos.y-W.cam.p.y,z=W.obj.pos.z-W.cam.p.z}) end
function logs() return slurp(DIR..'Logs/Camera6DOF_Hook.log'), slurp(DIR..'Logs/Camera6DOF_Engine.log') end
function errs() local h,e=logs(); local t={} for l in (h..e):gmatch('[^\n]+') do if l:find('ERROR') or l:find('AVISO') then t[#t+1]=l:sub(1,200) end end return table.concat(t,'\n') end
function P(...) print(...) end
""" + body)
    shutil.rmtree(DIR, ignore_errors=True)
if __name__ == '__main__':
    run(open(sys.argv[1]).read())
