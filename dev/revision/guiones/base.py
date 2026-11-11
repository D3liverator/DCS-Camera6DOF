import sys, os, shutil, tempfile
from lupa.lua51 import LuaRuntime
REPO='/home/claude/dcs-camera6dof/'
MOD=REPO+'es/Saved Games/DCS/'; T=REPO+'dev/tests/'; FIX=T+'fixtures/'
HERE=os.path.dirname(os.path.abspath(__file__))
def make_src():
    d = tempfile.mkdtemp(prefix='c6d_src_', dir=HERE) + '/'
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
PRE = r"""
function CFG(extra) cfgfile("return { smoothing=0.15, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, "..
  "axes={ forward={src='JOY_Y', invert=false}, pan={src='JOY_RX', invert=false}, tilt={src='JOY_RZ', invert=false}, roll={src='JOY_RY', invert=false}, up={src='JOY_Z', invert=false}, right={src='JOY_X', invert=false} }, "..
  "speed={move=20, turn=40}, level={ toggle=true, roll=true, pitch=false, rate=90, smoothing=0.2 }, bookmarks={duration=1}, "..
  "view_transition={duration=2, duration_long=2, max_distance=20000}, views={ buttons='"..(VIEWS or 'select').."' }, "..
  (extra or "track={radius=150}, shake={ toggle=true, amplitude=0.5, position=0.5, frequency=0.5, ramp=0.5 }, ")..
  "chase={ toggle=true, distance=60, elevation=10, azimuth=180, frame='heading', lag=0, orbit_rate=60, zoom_rate=1, min_distance=10, max_distance=3000, onboard_speed=5, onboard_turn=45 } }") end
function send(f, op) BUS.send(47713, string.format('C6R1 %d %s %s', os.time()*1000, f, op or 'tap')) end
function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
function dd(a,b) return math.sqrt((a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2) end
function ang(a,b) local d=dot(a,b); if d>1 then d=1 elseif d<-1 then d=-1 end; return math.deg(math.acos(d)) end
function cp(v) return {x=v.x,y=v.y,z=v.z} end
function dirTo(p) local c=W.cam.p; local d={x=p.x-c.x,y=p.y-c.y,z=p.z-c.z}; local n=math.sqrt(dot(d,d)); return {x=d.x/n,y=d.y/n,z=d.z/n} end
-- segundo avion (id 5) en formacion; WING=false lo quita del mundo
WING=true
function addWing(W, dx, dz)
  local base=W.env.LoGetWorldObjects
  local function world() local r=base(); local o=W.obj.pos
    r[16777999]=nil
    if WING then r[5]={Name='C-101CC',UnitName='Dos',Type={level1=1,level2=1},Position={x=o.x+dx,y=o.y,z=o.z+dz},Heading=W.obj.h,Pitch=0,Bank=0} end
    return r end
  W.env.LoGetWorldObjects=world; LoGetWorldObjects=world
  local byid=W.env.LoGetObjectById
  W.env.LoGetObjectById=function(id) if id==5 then return world()[5] end return byid(id) end; LoGetObjectById=W.env.LoGetObjectById
end
OUT={}
function P(...) local t={} for i=1,select('#',...) do t[#t+1]=tostring(select(i,...)) end OUT[#OUT+1]=table.concat(t,' ') end
"""
def run(code, src):
    DIR = tempfile.mkdtemp(prefix='dcs_x_', dir=HERE) + '/'
    for sub in ('Scripts/Hooks', 'Scripts/Camera6DOF', 'Logs', 'Config'): os.makedirs(DIR + sub, exist_ok=True)
    shutil.copy(src + 'Scripts/Hooks/Camera6DOF-hook.lua', DIR + 'Scripts/Hooks/Camera6DOF-hook.lua')
    for f in os.listdir(src + 'Scripts/Camera6DOF'): shutil.copy(src + 'Scripts/Camera6DOF/' + f, DIR + 'Scripts/Camera6DOF/' + f)
    lua = LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR = DIR
    lua.globals().PYMK = lambda p: (os.makedirs(p, exist_ok=True), True)[1]
    lua.globals().PYMV = lambda a,b: (os.replace(a,b), True)[1]
    lua.globals().ENGINE = 'hook'
    lua.execute(open(T + 'harness_net.lua').read()); lua.execute(open(T + 'harness_bm.lua').read())
    lua.execute(PRE)
    lua.execute(code)
    lua.execute("EL=slurp(DIR..'Logs/Camera6DOF_Engine.log'); HL=slurp(DIR..'Logs/Camera6DOF_Hook.log')")
    G = lua.globals()
    print('\n'.join(G.OUT.values()))
    errs=[l for l in (G.EL+G.HL).splitlines() if 'ERROR' in l]
    if errs: print('ERRORES:', errs[:5])
    if os.environ.get('SHOWLOG'): print(G.EL[-3000:])
    shutil.rmtree(DIR, ignore_errors=True)
