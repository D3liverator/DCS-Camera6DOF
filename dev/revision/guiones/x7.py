from base import *
src=make_src()
run(r"""
CFG(); W=newWorld(); W.FPS=90; W.obj.dh=0; addWing(W,-60,-50)
NW=0; INB=false
local w0=W.env.LoGetWorldObjects; local function w() if not INB then NW=NW+1 end return w0() end; W.env.LoGetWorldObjects=w; LoGetWorldObjects=w
local b0=W.env.LoGetObjectById; local function b(id) INB=true; local r=b0(id); INB=false; return r end; W.env.LoGetObjectById=b; LoGetObjectById=b
W.freecam(); W.frame(200)
local function cnt(n) local c0=NW; W.frame(n); return (NW-c0)/(n/90) end
P('F11 sin nada: LoGetWorldObjects por segundo', cnt(900))
send('track','on'); W.frame(100); P('F11 + seguimiento', cnt(900))
WING=false; local c0=NW; W.frame(40); P('  un miembro del grupo seguido desaparece: llamadas en los 40 fotogramas siguientes', NW-c0); WING=true; W.frame(100)
send('track','off'); W.frame(50)
send('take_orbit'); W.frame(300); P('persecucion', cnt(900))
send('chase_orbit','on'); W.frame(300); P('persecucion + orbita de grupo', cnt(900))
send('track','on'); W.frame(300); P('orbita libre/persecucion + grupo + seguimiento pedido', cnt(900))
""", src)
# 11) guardar camara onboard con la camara en mano: se guarda la direccion con el giro del soporte
SH="track={radius=150}, shake={ toggle=true, amplitude=0.5, position=0, frequency=0.5, ramp=0.1, onboard_gain=3, onboard_frequency=2.5, onboard_damping=0.3 }, "
run((r"""
VIEWS='direct'
CFG("%s"); W=newWorld(); W.FPS=90; W.obj.dh=0.09; W.obj.p=0; W.obj.b=0
W.env.LoGetModelTime=function() return math.floor(MT*1000+0.5)/1000 end; LoGetModelTime=W.env.LoGetModelTime
MT=0
function fr(n) local h=1/W.FPS; for i=1,n do MT=MT+h; local o=W.obj; local s=200; o.vel={x=s*math.cos(o.h),y=0,z=s*math.sin(o.h)}; W.frame(1) end end
W.freecam(); fr(30); send('view_object'); fr(400); send('shake','on'); fr(400)
local CH=W.eng.__Camera6DOF_C.chase; local BM=W.eng.__Camera6DOF_C.BM
P('soporte (grados)', CH.ms.x[1], CH.ms.x[2], ' camara del avion CH.bm.F', CH.bm.F.x, CH.bm.F.y, CH.bm.F.z)
send('bm_save'); fr(5)
local l=BM.loadList(BM.objectPath('C-101CC')); local t=BM.poseFromObjectEntry(l[#l])
P('guardado: F', t.F.x, t.F.y, t.F.z, ' diferencia con la camara limpia (grados)', ang(t.F, CH.bm.F), ' posicion (m)', dd(t.p, CH.bm.p))
""" % SH), src)
shutil.rmtree(src, ignore_errors=True)
