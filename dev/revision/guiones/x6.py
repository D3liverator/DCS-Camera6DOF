from base import *
src=make_src()
SH="track={radius=150}, shake={ toggle=true, amplitude=0.5, position=0, frequency=0.5, ramp=0.1, onboard_gain=0.6, onboard_frequency=%s, onboard_damping=%s }, "
MODEL=r"""
W.env.LoGetModelTime=function() return math.floor(MT*1000+0.5)/1000 end; LoGetModelTime=W.env.LoGetModelTime
MT=0; PAUSE=false
function fr(n) local h=1/W.FPS; for i=1,n do if not PAUSE then MT=MT+h; local o=W.obj; local s=200; o.vel={x=s*math.cos(o.h),y=0,z=s*math.sin(o.h)} end; W.frame(1) end end
"""
run((r"""
CFG("%s"); W=newWorld(); W.FPS=25; W.obj.dh=0.09; W.obj.p=0; W.obj.b=0
""" % (SH % (15,0.3))) + MODEL + r"""
W.freecam(); fr(30); send('take_onboard'); fr(100)
local CH=W.eng.__Camera6DOF_C.chase
send('shake','on'); local nanAt
for i=1,25*30 do fr(1); if not nanAt and W.cam.x.x~=W.cam.x.x then nanAt=i/25 end end
P('15 Hz a 25 fps: LoSetCameraPosition recibe NaN a los (s)', nanAt, ' x=', W.cam.x.x, ' vista de avion sigue encendida:', CH.on)
send('shake','off'); fr(50); P('tras apagar la camara en mano: camara x=', W.cam.x.x)
""", src)
# 9) llamadas a LoGetWorldObjects por segundo
run(r"""
CFG(); W=newWorld(); W.FPS=90; W.obj.dh=0; addWing(W,-60,-50); W.freecam(); W.frame(200)
local function cnt(n) local c0=W.worldCalls or 0; W.frame(n); return ((W.worldCalls or 0)-c0)/(n/90) end
P('F11 sin nada: LoGetWorldObjects por segundo', cnt(900))
send('track','on'); W.frame(100); P('F11 + seguimiento', cnt(900)); send('track','off'); W.frame(50)
send('take_orbit'); W.frame(300); P('persecucion', cnt(900))
send('chase_orbit','on'); W.frame(300); P('persecucion + orbita de grupo', cnt(900))
""", src)
# 10) orbita de grupo sin histeresis: punto que va y viene por el borde de track.radius (150 m)
run(r"""
CFG(); W=newWorld(); W.FPS=90; W.obj.dh=0; W.freecam(); W.frame(30)
local base=W.env.LoGetWorldObjects; DX=-140
local function world() local r=base(); local o=W.obj.pos; r[16777999]=nil
  r[5]={Name='C-101CC',UnitName='Dos',Type={level1=1,level2=1},Position={x=o.x+DX,y=o.y,z=o.z},Heading=W.obj.h,Pitch=0,Bank=0}; return r end
W.env.LoGetWorldObjects=world; LoGetWorldObjects=world
local byid=W.env.LoGetObjectById; W.env.LoGetObjectById=function(id) if id==5 then return world()[5] end return byid(id) end; LoGetObjectById=W.env.LoGetObjectById
send('take_orbit'); W.frame(300); send('chase_orbit','on'); W.frame(400)
local CH=W.eng.__Camera6DOF_C.chase
local function rel() return {x=W.cam.p.x-W.obj.pos.x,y=W.cam.p.y-W.obj.pos.y,z=W.cam.p.z-W.obj.pos.z} end
local r0=rel(); local mx=0; local d0=CH.dist
for i=1,900 do DX=-150+3*math.sin(i/90*2*math.pi/4); W.frame(1); mx=math.max(mx, dd(rel(), r0)) end   -- 147..153 m, periodo 4 s
P('punto entre 147 y 153 m: la camara se mueve respecto al lider hasta (m)', mx, ' distancia de la orbita', d0, '->', CH.dist)
""", src)
shutil.rmtree(src, ignore_errors=True)
