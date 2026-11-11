from base import *
src=make_src()
SH="track={radius=150}, shake={ toggle=true, amplitude=0.5, position=0, frequency=0.5, ramp=0.1, onboard_gain=3, onboard_frequency=2.5, onboard_damping=0.3 }, "
run((r"""
VIEWS='direct'
CFG("%s"); W=newWorld(); W.FPS=90; W.obj.dh=0.09; W.obj.p=0; W.obj.b=0
W.env.LoGetModelTime=function() return math.floor(MT*1000+0.5)/1000 end; LoGetModelTime=W.env.LoGetModelTime
MT=0
function fr(n) local h=1/W.FPS; for i=1,n do MT=MT+h; local o=W.obj; local s=200; o.vel={x=s*math.cos(o.h),y=0,z=s*math.sin(o.h)}; W.frame(1) end end
W.env.LoGetWorldObjects=(function(b) return function() local r=b(); r[16777999]=nil; return r end end)(W.env.LoGetWorldObjects); LoGetWorldObjects=W.env.LoGetWorldObjects
W.cam.p={x=W.obj.pos.x-300,y=W.obj.pos.y,z=W.obj.pos.z}; W.freecam(); fr(3); send("view_object"); fr(400); send('shake','on'); fr(400)
local CH=W.eng.__Camera6DOF_C.chase; local BM=W.eng.__Camera6DOF_C.BM
P('modo', CH.mode, 'soporte (grados)', CH.ms and CH.ms.x[1], CH.ms and CH.ms.x[2], ' camara del avion CH.bm.F', CH.bm.F.x, CH.bm.F.y, CH.bm.F.z)
send('bm_save'); fr(5); P(BUS.msg('bm'))
local l=BM.loadList(BM.objectPath("C-101CC")); P("n", #l, BM.objectPath("C-101CC")); if #l==0 then P(slurp(DIR.."Logs/Camera6DOF_Engine.log"):sub(-1500)); return end; local t=BM.poseFromObjectEntry(l[#l])
P('guardado: F', t.F.x, t.F.y, t.F.z, ' diferencia con la camara limpia (grados)', ang(t.F, CH.bm.F), ' posicion (m)', dd(t.p, CH.bm.p))
""" % SH), src)
shutil.rmtree(src, ignore_errors=True)
