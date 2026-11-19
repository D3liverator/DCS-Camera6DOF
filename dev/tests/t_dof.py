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

-- sin LensDOF
W.freecam(); W.frame(30)
send('ping'); W.frame(10)
check('D0. sin DCS-Depth-of-Field: estado dof=-1 y los botones dof_* no rompen nada', state():find(' dof=-1 ',1,true)~=nil, state():match('dof=[^ ]*'))
send('dof_profile_next'); W.frame(5)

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
    focus_external=LD.ext,focus_mode=LD.mode,osd=LD.osd,transition=2,fov=LD.fov,sensor_mm=36} end }

-- camara libre mirando al avion #1-1 desde 800 m
local p1=pos(U[1])
do local cp={x=p1.x-800,y=p1.y+50,z=p1.z-300}; local d={x=p1.x-cp.x,y=p1.y-cp.y,z=p1.z-cp.z}; local n=math.sqrt(dot(d,d)); local F={x=d.x/n,y=d.y/n,z=d.z/n}
  local R=cross(F,{x=0,y=1,z=0}); local rn=math.sqrt(dot(R,R)); R={x=R.x/rn,y=R.y/rn,z=R.z/rn}; local Up=cross(R,F)
  W.cam={p=cp,x=F,y=Up,z=cross(F,Up)} end
W.frame(30)
check('D1. camara libre sin seguimiento ni vista de avion: no manda enfoque (LensDOF usa el suyo)', #LD.calls==0, #LD.calls)

-- vista de avion sin seguimiento: enfoque de LensDOF (v0.26.2)
send('chase'); W.frame(200)
local n0=#LD.calls; W.frame(30)
check('D2. vista de avion sin seguimiento: no manda enfoque (LensDOF usa el suyo)', #LD.calls==n0, #LD.calls-n0)
-- vista de avion con seguimiento: el avion del grupo seguido
W.button(true,5006); W.frame(2); W.button(false,5006); W.frame(300)
n0=#LD.calls; W.frame(30)
local last=LD.calls[#LD.calls]
local e3=last and math.min(math.abs(last.d-planeTo(U[1])), math.abs(last.d-planeTo(U[2])))
check("D3. vista de avion con seguimiento: enfoca cada fotograma al plano del avion seguido (~60 m)", #LD.calls-n0>=29 and e3 and e3<2.5 and math.abs(last.d-60)<3, last and string.format("%d %.2f (error %.2f)", #LD.calls-n0, last.d, e3))
send('take_orbit_free'); W.frame(900)
-- (v0.39.1: entrar en una vista de avion apaga el seguimiento; se vuelve a encender con su boton)
W.button(true,5006); W.frame(2); W.button(false,5006); W.frame(300)
n0=#LD.calls; W.frame(30); last=LD.calls[#LD.calls]
check('D35. orbita libre con seguimiento: enfoca al avion del grupo seguido', #LD.calls-n0>=29 and last and math.min(math.abs(last.d-planeTo(U[1])), math.abs(last.d-planeTo(U[2])))<2.5, string.format('%d %s %.1f %.1f', #LD.calls-n0, last and last.d, planeTo(U[1]), planeTo(U[2])))
send('take_orbit'); W.frame(400)                 -- (y esta lo apaga otra vez: ya no hace falta el boton)

-- salir de la vista de avion y seguimiento: el avion del grupo mas proximo al centro
send('chase', 'off'); W.frame(30)
local n1=#LD.calls; W.frame(30)
check('D4. camara libre sin seguimiento: deja de mandar enfoque', #LD.calls==n1, #LD.calls-n1)
W.button(true,5006); W.frame(2); W.button(false,5006); W.frame(300)
local n2=#LD.calls; W.frame(30); last=LD.calls[#LD.calls]
local d1, d2 = planeTo(U[1]), planeTo(U[2])
check('D5. seguimiento: enfoca a un avion del grupo seguido (distancia de su plano)', #LD.calls-n2>=29 and last and (math.abs(last.d-d1)<2 or math.abs(last.d-d2)<2), string.format('%s %.1f %.1f', last and last.d, d1, d2))

-- diafragma y lente: se eligen y despues se toman con la transicion de LensDOF
send('dof_profile_next'); W.frame(5)
check('D6. dof_profile_next: elige el perfil siguiente sin cambiarlo aun', LD.pi==1 and LD.osdT[#LD.osdT]=='Lente elegida: Helios 44-2', LD.pi..' '..tostring(LD.osdT[#LD.osdT]))
send('dof_profile_take'); W.frame(5)
check('D7. dof_profile_take: toma el perfil elegido con la transicion (2 s)', LD.pi==2 and LD.psecs==2, LD.pi..' '..tostring(LD.psecs))
send('dof_f_close'); W.frame(5)
check('D8. dof_f_close: elige un paso cerrado (f/2.8) sin cambiarlo aun', LD.f==2 and LD.osdT[#LD.osdT]=='Diafragma elegido: f/2.8', LD.f..' '..tostring(LD.osdT[#LD.osdT]))
send('dof_f_take'); W.frame(5)
check('D9. dof_f_take: toma f/2.8 con la transicion', math.abs(LD.f-2.8)<1e-6 and LD.sets.fnumber.secs==2, LD.f)
send('dof_toggle'); W.frame(5)
check('D10. dof_toggle: apaga el efecto', LD.enabled==false)
send('dof_toggle', 'on'); W.frame(5)
check('D11. dof_toggle on: lo enciende', LD.enabled==true)
send('dof_osd', 'off'); W.frame(5)
check('D12. dof_osd off: apaga el aviso en pantalla de LensDOF', LD.osd==false)
send('dof_osd', 'on'); W.frame(5)
send('dof_mode'); W.frame(5)
check('D13. dof_mode: siguiente modo de enfoque automatico', LD.mode==2, LD.mode)
-- ajustes
BUS.send(47713, string.format('C6R1 %d dof_set 1 strength 3.5', os.time()*1000)); W.frame(5)
check('D14. dof_set con transicion: strength = 3.5 en 2 s', LD.sets.strength and LD.sets.strength.v==3.5 and LD.sets.strength.secs==2, LD.sets.strength and LD.sets.strength.v)
BUS.send(47713, string.format('C6R1 %d dof_set 0 profile Jupiter-9', os.time()*1000)); W.frame(5)
check('D15. dof_set profile con el nombre (con espacios y guiones)', LD.pi==3 and LD.sets.profile.secs==0, LD.pi)

-- foco: lista propia, tomar con transicion, fijo, seguir y automatico (sin seguimiento: solo lo tomado)
send('ping'); W.frame(20)
check('D34. seguir al objetivo viene encendido', state():find('dof_follow=1',1,true)~=nil, state():match('dof_follow=[^ ]*'))
send('dof_follow', 'off'); W.frame(5)
W.button(true,5006); W.frame(2); W.button(false,5006); W.frame(30)
local nA=#LD.calls; W.frame(30)
check('D16. sin seguimiento y sin foco tomado: no manda enfoque', #LD.calls==nA, #LD.calls-nA)
send('dof_ac_next'); W.frame(20)
local st=state()
check('D17. dof_ac_next: elige el primer avion de la lista (no cambia el enfoque)', st:find('dof_sel=%231%20-%20Uno-1 dof_sel_i=1 dof_sel_n=2',1,true)~=nil and #LD.calls==nA
  and tostring(LD.osdT[#LD.osdT]):find('Foco elegido: #1 - Uno-1',1,true)~=nil, st:match('dof_sel=[^ ]*'))
local T0=W.T
send('dof_focus_take'); W.frame(2)
while W.T-T0<1.0 do W.frame(1) end
local mid=LD.calls[#LD.calls]
local tgt=planeTo(U[1])
check('D18. tomar foco: a mitad de la transicion esta entre el enfoque de antes (123 m) y el avion', mid and mid.d>123*1.3 and mid.d<tgt*0.9,
  mid and string.format('%.0f (avion %.0f)', mid.d, tgt))
while W.T-T0<2.3 do W.frame(1) end
local fin=LD.calls[#LD.calls]
check('D19. ... al acabar (2 s) enfoca al avion', fin and math.abs(fin.d-planeTo(U[1]))<0.03*planeTo(U[1]), fin and string.format('%.0f %.0f', fin.d, planeTo(U[1])))
send('ping'); W.frame(20)
st=state()
check('D20. estado: fase fijo y el avion tomado', st:find('dof_phase=fijo dof_follow=0 dof_tgt=%231%20-%20Uno-1',1,true)~=nil, st:match('dof_phase.*$'))
local dHold=fin.d; W.frame(60)
local h=LD.calls[#LD.calls]
check('D21. sin seguir: el enfoque queda fijo aunque el avion se mueva', h and math.abs(h.d-dHold)<1e-6 and math.abs(planeTo(U[1])-dHold)>5,
  string.format('%.1f %.1f avion %.1f', h.d, dHold, planeTo(U[1])))
send('dof_follow', 'on'); T0=W.T; W.frame(2)
while W.T-T0<2.5 do W.frame(1) end
h=LD.calls[#LD.calls]
check('D22. seguir al objetivo: tras la transicion sigue al avion', h and math.abs(h.d-planeTo(U[1]))<1 and state():find('dof_phase=siguiendo dof_follow=1',1,true)~=nil,
  string.format('%.1f avion %.1f', h.d, planeTo(U[1])))
send('dof_auto'); W.frame(10)
local nB=#LD.calls; W.frame(30)
check('D23. dof_auto: deja de mandar (vuelve el enfoque automatico de LensDOF)', #LD.calls==nB and state():find('dof_phase=auto',1,true)~=nil, #LD.calls-nB)
send('dof_ac_prev'); W.frame(5); send('dof_ac_prev'); W.frame(20)
check('D24. dof_ac_prev desde el primero: Automatico (y otra vez: el ultimo de la lista)', state():find('dof_sel=%231%20-%20Uno-2 dof_sel_i=2',1,true)~=nil, state():match('dof_sel=[^ ]*'))
st=state()
check('D25. estado: dof=1, perfil, elegidos, numero f, modo, aviso y transicion', st:find(' dof=1 dof_prof=Jupiter-9 dof_prof_sel=Jupiter-9 dof_f=2.8 dof_f_sel=2.8 dof_focus=123 dof_src=externo dof_mode=2 dof_osd=1 dof_trans=2.0',1,true)~=nil, st:match(' dof=.*$'))
-- v0.26.0: un solo boton para tomar el foco y volver al automatico
send('dof_ac_next'); W.frame(5); send('dof_ac_next'); W.frame(5)          -- (desde #1-2: Automatico, y luego #1-1)
send('dof_focus_toggle'); W.frame(20); send('ping'); W.frame(10)
local stT=state()
send('dof_focus_toggle'); W.frame(10); send('ping'); W.frame(10)
local stA=state()
check('D28. dof_focus_toggle: sin foco tomado, toma el elegido (transicion)', stT:find('dof_phase=transicion',1,true)~=nil and stT:find('dof_tgt=%231%20-%20Uno-1',1,true)~=nil, stT:match('dof_sel=.*$'))
check('D29. dof_focus_toggle otra vez: vuelve al enfoque automatico', stA:find('dof_phase=auto',1,true)~=nil, stA:match('dof_phase=[^ ]*'))
-- v0.26.3: con el foco tomado, si se elige otro avion el boton pasa a ese (no vuelve al automatico)
send('dof_focus_toggle'); W.frame(20)
send('dof_ac_next'); W.frame(5)
send('dof_focus_toggle'); W.frame(10); send('ping'); W.frame(10)
local stS=state()
check('D32. dof_focus_toggle con otro avion elegido: pasa a ese avion', stS:find('dof_phase=transicion',1,true)~=nil and stS:find('dof_tgt=%231%20-%20Uno-2',1,true)~=nil, stS:match('dof_phase=.*$'))
send('dof_focus_toggle'); W.frame(10); send('ping'); W.frame(10)
local stS2=state()
check('D33. ... y pulsado otra vez sin cambiar de avion: vuelve al automatico', stS2:find('dof_phase=auto',1,true)~=nil, stS2:match('dof_phase=[^ ]*'))
send('dof_ac_prev'); W.frame(5)
-- v0.26.1: lo que elegirian las flechas (para el texto de los botones)
send('ping'); W.frame(30)
local stP=state()
check('D30. estado: avion del foco anterior / siguiente (con Automatico en la lista)', stP:find('dof_sel=%231%20-%20Uno-1 ',1,true)~=nil and stP:find('dof_sel_prev=Automatico dof_sel_next=%231%20-%20Uno-2',1,true)~=nil, stP:match('dof_sel_prev=[^ ]* dof_sel_next=[^ ]*'))
check('D31. estado: diafragma un paso mas abierto / cerrado y perfil anterior / siguiente', stP:find('dof_f_prev=2.0 dof_f_next=4.0 dof_prof_prev=Helios%2044-2 dof_prof_next=Moderno',1,true)~=nil, stP:match('dof_f_prev.*$'))
local el=slurp(DIR..'Logs/Camera6DOF_Engine.log'); local hl=slurp(DIR..'Logs/Camera6DOF_Hook.log')
-- v0.32.0: distancia focal equivalente al zoom (36 mm de sensor): 3 grados = 687,4 -> 685 (de 5 en 5); 40 grados = 49,5 -> 49; sin dato, 0
check('D34. estado: sin campo de vision de LensDOF, dof_mm=0', st:find(' dof_mm=0 ',1,true)~=nil, st:match('dof_mm=[^ ]*'))
LD.fov=3; W.frame(30); send('ping'); W.frame(10); local stF=state()
check('D35. estado: distancia focal del zoom actual, 3 grados = 685 mm', stF:find(' dof_mm=685 ',1,true)~=nil, stF:match('dof_mm=[^ ]*'))
LD.fov=40; W.frame(30); send('ping'); W.frame(10); stF=state()
check('D36. ... y 40 grados = 49 mm', stF:find(' dof_mm=49 ',1,true)~=nil, stF:match('dof_mm=[^ ]*'))
check('D26. el log del motor dice de donde sale el enfoque', el:find('enfoque: vista de avion',1,true)~=nil and el:find('enfoque: seguimiento',1,true)~=nil and el:find('tomar foco: #1 - Uno-1',1,true)~=nil, el:match('profundidad de campo[^\n]*'))
check('D27. sin errores', not el:find('ERROR') and not hl:find('ERROR'), (el..hl):match('ERROR[^\n]*'))
""")
shutil.rmtree(DIR, ignore_errors=True)
