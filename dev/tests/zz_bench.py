# Profundidad de campo con DCS-Depth-of-Field (dof.lua y hook_dof.lua): enfoque al avion de la vista de avion y del seguimiento
# (distancia del plano de enfoque), botones remotos dof_* y estado dof=... Sin LensDOF: no hace nada y el estado dice dof=-1.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile
from lupa.lua51 import LuaRuntime
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
DIR = tempfile.mkdtemp(prefix='dcs_dof_') + '/'
for sub in ('Scripts/Hooks', 'Scripts/Camera6DOF', 'Logs', 'Config'): os.makedirs(DIR + sub, exist_ok=True)
copy_mod(SRC, DIR)
lua = LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR = DIR
lua.globals().PYMK = lambda p: (os.makedirs(p, exist_ok=True), True)[1]
T = os.path.dirname(os.path.abspath(__file__))
lua.execute(open(T + '/harness_net.lua').read()); lua.execute(open(T + '/harness_bm.lua').read())
lua.execute(r"""
local function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
cfgfile("return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, "..
  "axes={ forward={src='JOY_Y', invert=false}, pan={src='JOY_RX', invert=false}, tilt={src='JOY_RZ'}, roll={src='JOY_RY'}, up={src='JOY_Z'}, right={src='JOY_X'} }, bookmarks={duration=0.5}, view_transition={duration=1, duration_long=1, max_distance=20000}, "..
  "views={ codes={ f2=8, object=1708, free=158 } }, track={button={src='JOY_BTN6'},toggle=true,radius=300,smoothing=0.2,rate=180}, "..
  "chase={ toggle=true, distance=60, elevation=10, azimuth=180, frame='heading', lag=0, stabilize=0, orbit_rate=60, zoom_rate=1, min_distance=10, max_distance=3000, from_f2=true } }")
local W=newWorld(); W.obj.vel={x=0,y=0,z=0}; W.obj.dh=0
local o0=W.obj.pos
local U={ {id=201,g='#1 - Uno',u='#1 - Uno-1',p={x=o0.x,y=o0.y+500,z=o0.z}}, {id=202,g='#1 - Uno',u='#1 - Uno-2',p={x=o0.x-20,y=o0.y+500,z=o0.z+20}} }
local function pos(e) return {x=e.p.x+100*W.T,y=e.p.y,z=e.p.z} end
local function world() local r={}
  for _,e in ipairs(U) do local p=pos(e); r[e.id]={Name='A-10A',GroupName=e.g,UnitName=e.u,Type={level1=1,level2=1},Position=p,Heading=0,Pitch=0,Bank=0,
    PositionAsMatrix={x={x=1,y=0,z=0},y={x=0,y=1,z=0},z={x=0,y=0,z=1},p=p}} end
  return r end
W.env.LoGetWorldObjects=world; LoGetWorldObjects=world
W.env.LoGetObjectById=function(id) return world()[id] end; LoGetObjectById=W.env.LoGetObjectById
local function send(f, op) BUS.send(47713, string.format('C6R1 %d %s %s', os.time()*1000, f, op or 'tap')) end
local function state() local st=BUS.sent(47700); return st[#st] or '' end
local function planeTo(e) local q=pos(e); local d={x=q.x-W.cam.p.x,y=q.y-W.cam.p.y,z=q.z-W.cam.p.z}; return dot(d,W.cam.x) end


-- 40 aviones mas
local world0=world
local EX={}
for k=1,40 do EX[#EX+1]={id=300+k,g='#'..(2+math.floor(k/4))..' - G',u='G-'..k,p={x=o0.x+k*900,y=o0.y+800,z=o0.z+k*300}} end
local function world2() local r=world0(); for _,e in ipairs(EX) do local p={x=e.p.x+100*W.T,y=e.p.y,z=e.p.z}; r[e.id]={Name='A-10A',GroupName=e.g,UnitName=e.u,Type={level1=1,level2=1},Position=p,Heading=0,Pitch=0,Bank=0,
    PositionAsMatrix={x={x=1,y=0,z=0},y={x=0,y=1,z=0},z={x=0,y=0,z=1},p=p}} end return r end
local cache,ct=nil,-1
local function wc() if ct~=W.T then cache=world2(); ct=W.T end return cache end
W.env.LoGetWorldObjects=wc; LoGetWorldObjects=wc
W.env.LoGetObjectById=function(id) return wc()[id] end; LoGetObjectById=W.env.LoGetObjectById
-- LensDOF de prueba (la DLL real crea esta tabla global)
local LD={ calls={}, enabled=true, ext=true, prof={'Moderno','Helios 44-2','Jupiter-9'}, pi=1, f=2, mode=1, osd=true, osdT={}, sets={} }
LensDOF={ version='0.7.0',
  focus=function(d) LD.calls[#LD.calls+1]={t=W.T,d=d} end,
  set=function(k,v,secs) LD.sets[k]={v=v,secs=secs or 0}
    if k=='enabled' then LD.enabled=v and v~=0 elseif k=='focus_external' then LD.ext=v and v~=0 elseif k=='focus_mode' then LD.mode=v
    elseif k=='osd' then LD.osd=v and v~=0 elseif k=='fnumber' then LD.f=v
    elseif k=='profile' then for i,n in ipairs(LD.prof) do if n==v then LD.pi=i end end end return true end,
  profile=function(a,secs) LD.psecs=secs or 0
    if a=='+1' then LD.pi=LD.pi%#LD.prof+1 elseif a=='-1' then LD.pi=(LD.pi-2)%#LD.prof+1
    else for i,n in ipairs(LD.prof) do if n==a then LD.pi=i end end end return LD.prof[LD.pi] end,
  profiles=function() return LD.prof end,
  osd=function(t) LD.osdT[#LD.osdT+1]=t; return LD.osd end,
  aperture=function(s) return LD.f end,
  info=function() return {version='0.7.0',enabled=LD.enabled,profile=LD.prof[LD.pi],fnumber=LD.f,fopen=1.4,focus=123,source='externo',
    focus_external=LD.ext,focus_mode=LD.mode,osd=LD.osd,transition=2} end }


local function bench(tag,n) n=n or 3000; collectgarbage(); local m0=collectgarbage('count'); local t=os.clock(); W.frame(n); local dt=os.clock()-t
  print(string.format('BENCH %-28s %.1f us/fotograma  %.1f KB/fotograma', tag, dt/n*1e6, (collectgarbage('count')-m0)/n)) end
W.freecam(); W.frame(60)
bench('arnes solo (fuera F11)?',1) 
bench('libre en reposo')
W.axis('JOY_Y',0.5); W.axis('JOY_RX',0.3); bench('libre moviendo')
send('track'); W.frame(100); bench('libre + seguimiento')
send('autozoom'); send('group_fit'); send('shake'); W.frame(50); bench('+ zoom auto, encuadre, mano')
send('take_orbit'); W.frame(400); bench('orbita')
send('take_onboard'); W.frame(900); bench('onboard')
send('take_orbit_free'); W.frame(900); bench('orbita libre')
W.leave(); W.frame(60); bench('fuera de F11')
""")
shutil.rmtree(DIR, ignore_errors=True)
