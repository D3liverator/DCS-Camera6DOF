from base import *
src=make_src()
SH="track={radius=150}, shake={ toggle=true, amplitude=0.5, position=0, frequency=0.5, ramp=0.1, onboard_gain=0.6, onboard_frequency=%s, onboard_damping=%s }, "
MODEL=r"""
W.env.LoGetModelTime=function() return math.floor(MT*1000+0.5)/1000 end; LoGetModelTime=W.env.LoGetModelTime
MT=0; PAUSE=false
-- viraje: la velocidad gira con el rumbo (unos 2 g)
function fr(n) local h=1/W.FPS; for i=1,n do if not PAUSE then MT=MT+h; local o=W.obj; local s=200; o.vel={x=s*math.cos(o.h),y=0,z=s*math.sin(o.h)} end; W.frame(1) end end
"""
# 7) soporte onboard: estabilidad del muelle con frecuencias altas y pocos fotogramas por segundo
for fps,f,z in ((90,2.5,0.3),(30,2.5,0.3),(25,8,0.3),(25,15,0.3),(40,15,0.05),(60,15,0.05)):
    run((r"""
CFG("%s"); W=newWorld(); W.FPS=%d; W.obj.dh=0.09; W.obj.p=0; W.obj.b=0
""" % (SH % (f,z), fps)) + MODEL + (r"""
W.freecam(); fr(30); send('take_onboard'); fr(%d*4)
local CH=W.eng.__Camera6DOF_C.chase
send('shake','on'); local mx=0; local bad=false
for i=1,%d*8 do fr(1); local S=CH.ms; if S then for k=1,2 do local v=math.abs(S.x[k]); if v~=v or v==math.huge then bad=true elseif v>mx then mx=v end end end end
P('fps %d, frecuencia %s Hz, amortiguacion %s: giro max del soporte (grados)', mx, bad and 'NaN / inf' or '', 'camara finita:', W.cam.x.x==W.cam.x.x)
""" % (fps,fps,fps,f,z)), src)
# 8) pausa en onboard con camara en mano y en persecucion / orbita libre
run((r"""
CFG("%s"); W=newWorld(); W.FPS=90; W.obj.dh=0.09; W.obj.p=0; W.obj.b=0
""" % (SH % (2.5,0.3))) + MODEL + r"""
W.freecam(); fr(30); send('take_onboard'); fr(400); send('shake','on'); fr(400)
local CH=W.eng.__Camera6DOF_C.chase
local function rel() return {x=W.cam.p.x-W.obj.pos.x,y=W.cam.p.y-W.obj.pos.y,z=W.cam.p.z-W.obj.pos.z} end
P('onboard en marcha: soporte (grados)', CH.ms.x[1], CH.ms.x[2])
PAUSE=true; local v=W.obj.vel; W.obj.vel={x=0,y=0,z=0}; local dh=W.obj.dh; W.obj.dh=0
local r0=rel(); local F0=cp(W.cam.x); local mr, ma = 0, 0
for i=1,270 do fr(1); mr=math.max(mr, dd(rel(), r0)); ma=math.max(ma, ang(W.cam.x, F0)) end
P('onboard en pausa 3 s: mov. max respecto al avion (m)', mr, ' giro max (grados)', ma, ' soporte', CH.ms.x[1], CH.ms.x[2])
PAUSE=false; W.obj.dh=dh; mr=0; for i=1,90 do local F1=cp(W.cam.x); fr(1); mr=math.max(mr, ang(W.cam.x,F1)) end
P('al quitar la pausa: giro max por fotograma (grados; el avion gira 0.057 por fotograma)', mr)
-- persecucion: viaje empezado en pausa
send('take_orbit'); fr(300)
PAUSE=true; W.obj.vel={x=0,y=0,z=0}; W.obj.dh=0; fr(30)
send('take_onboard'); fr(45); PAUSE=false; W.obj.dh=dh
local mj=0; for i=1,200 do local r1=rel(); fr(1); mj=math.max(mj, dd(rel(), r1)) end
P('viaje a onboard empezado en pausa y acabado en marcha: mov. max por fotograma respecto al avion (m)', mj, ' distancia final al avion', dd(W.cam.p, W.obj.pos))
send('take_orbit_free'); fr(200); PAUSE=true; W.obj.vel={x=0,y=0,z=0}; W.obj.dh=0; r0=rel(); fr(200); P('orbita libre en pausa: deriva (m)', dd(rel(), r0))
PAUSE=false; W.obj.dh=dh; r0=rel(); fr(200); P('orbita libre al quitar la pausa: deriva (m)', dd(rel(), r0))
""", src)
shutil.rmtree(src, ignore_errors=True)
