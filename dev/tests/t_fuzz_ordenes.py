# Ordenes al azar (v0.27.0): botones del control remoto, ejes y aviones que desaparecen y vuelven, con y sin DCS-Depth-of-Field.
# No tiene que salir ningun ERROR en los logs ni una camara no valida, pase lo que pase.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile
from lupa.lua51 import LuaRuntime
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
DIR = tempfile.mkdtemp(prefix='dcs_fuzzo_') + '/'
for sub in ('Scripts/Hooks', 'Scripts/Camera6DOF', 'Logs', 'Config'): os.makedirs(DIR + sub, exist_ok=True)
copy_mod(SRC, DIR)
lua = LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR = DIR
lua.globals().PYMK = lambda p: (os.makedirs(p, exist_ok=True), True)[1]
lua.globals().SEED = os.environ.get('C6D_FUZZ_SEED')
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


local CMDS={ 'boost_move','boost_turn','level','track','sticky','autozoom','group_fit','shake','move_up','move_down','turn_up','turn_down',
  'bm_save','bm_next','bm_prev','bm_delete','view_f2','view_object','view_free','view_orbit_free','chase','aircraft_next','aircraft_prev',
  'chase_leader','chase_orbit','speed_reset','take_orbit','take_onboard','take_free','take_orbit_free','take_track','take_cockpit','cockpit_swap',
  'sel_ac_next','sel_ac_prev','sel_view_next','sel_view_prev','sel_bm_next','sel_bm_prev',
  'rt_add','rt_del','rt_new','rt_next','rt_prev','rt_loop','rt_play','rt_stop','rt_kf_next','rt_kf_prev','rt_kf_set','rt_kf_ins','rt_kf_del',
  'rt_kf_sel_next','rt_kf_sel_prev','rt_kf_take','rt_kf_spd_up','rt_kf_spd_down','dof_point_take',
  'dof_toggle','dof_mode','dof_osd','dof_ac_next','dof_ac_prev','dof_focus_take','dof_follow','dof_auto','dof_focus_toggle',
  'dof_f_open','dof_f_close','dof_f_take','dof_profile_next','dof_profile_prev','dof_profile_take','ping','no_existe' }
local OPS={ 'tap','tap','tap','on','off','down','up','toggle' }
local AXES={ 'JOY_X','JOY_Y','JOY_Z','JOY_RX','JOY_RY','JOY_RZ' }
local seed=tonumber(SEED) or 12345                -- (otra semilla: C6D_FUZZ_SEED=n python3 t_fuzz_ordenes.py)
local function rnd(n) seed=(seed*1103515245+12345)%2147483648; return math.floor(seed/65536)%n+1 end
local gone={}
local world0=world
local function world2() local r=world0(); for id in pairs(gone) do r[id]=nil end; return r end
W.env.LoGetWorldObjects=world2; LoGetWorldObjects=world2
W.env.LoGetObjectById=function(id) return world2()[id] end; LoGetObjectById=W.env.LoGetObjectById
local function camBad() local c=W.cam
  for _,k in ipairs({'p','x','y','z'}) do local v=c[k]; if type(v)~='table' then return k end
    for _,a in ipairs({'x','y','z'}) do local n=v[a]; if type(n)~='number' or n~=n or math.abs(n)>1e9 then return k..'.'..a end end end
  local n=math.sqrt(dot(c.x,c.x)); if math.abs(n-1)>0.01 then return 'x no unitario '..n end
  return nil end
local bad, nbad = nil, 0
local function run(tag, steps)
  W.freecam(); W.frame(30)
  for i=1,steps do
    local r=rnd(100)
    if r<=62 then
      local c=CMDS[rnd(#CMDS)]
      if c=='bm_goto' then BUS.send(47713, string.format('C6R1 %d bm_goto %d', os.time()*1000, rnd(6)-1))
      else send(c, OPS[rnd(#OPS)]) end
    elseif r<=68 then BUS.send(47713, string.format('C6R1 %d %s %d', os.time()*1000, ({'bm_goto','rt_goto','rt_kf_goto'})[rnd(3)], rnd(7)-2))
    elseif r<=70 then BUS.send(47713, string.format('C6R1 %d rt_route_goto %d %d', os.time()*1000, rnd(5)-1, rnd(6)-1))
    elseif r<=74 then BUS.send(47713, string.format('C6R1 %d dof_set %d %s %s', os.time()*1000, rnd(2)-1, ({'strength','fnumber','profile','no_existe','focus_mode'})[rnd(5)], ({'3.5','-1','Helios 44-2','on','x;y','1e99'})[rnd(6)]))
    elseif r<=77 then BUS.send(47713, ({'C6R1','C6R1 x y','basura','C6R1 '..(os.time()*1000)..' dof_set','C6R1 '..(os.time()*1000)..' bm_goto x', string.rep('A',3000)})[rnd(6)])
    elseif r<=90 then W.axis(AXES[rnd(#AXES)], (rnd(21)-11)/10)
    elseif r<=94 then local id=({201,202})[rnd(2)]; if gone[id] then gone[id]=nil else gone[id]=true end
    elseif r<=96 then W.button(true,5006); W.frame(2); W.button(false,5006)
    elseif r<=98 then W.leave(); W.frame(rnd(20)); W.freecam()
    else W.objcam(); W.frame(rnd(20)); W.leave() end
    local nf=rnd(40)
    for _=1,nf do W.frame(1); local b=camBad(); if b and not bad then bad=string.format('%s paso %d: camara no valida (%s)', tag, i, b) end; if b then nbad=nbad+1 end end
  end
  for _,a in ipairs(AXES) do W.axis(a,0) end
  gone={}
  W.frame(60); W.leave(); W.frame(30)
end
run('sin LensDOF', 500)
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


run('con LensDOF', 900)
LensDOF.focus=function() error('fallo de prueba') end; LensDOF.info=function() error('fallo de prueba') end
run('LensDOF que falla', 150)
LensDOF=nil
local el=slurp(DIR..'Logs/Camera6DOF_Engine.log'); local hl=slurp(DIR..'Logs/Camera6DOF_Hook.log')
local errs={}
for l in (el..'\n'..hl):gmatch('[^\n]+') do if l:find('ERROR',1,true) and not l:find('fallo de prueba',1,true) and not l:find('LensDOF',1,true) then errs[#errs+1]=l end end
check('Z1. 1550 ordenes, ejes y aviones al azar: la camara es siempre valida', bad==nil, bad and (bad..' ('..nbad..' fotogramas)'))
check('Z2. ... y no hay ningun ERROR en los logs', #errs==0, (errs[1] or '')..' | '..(errs[2] or '')..' ('..#errs..')')
""")
shutil.rmtree(DIR, ignore_errors=True)
