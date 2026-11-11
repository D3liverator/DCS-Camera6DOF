from base import *
src=make_src()
TR="track={radius=150, smoothing=1, rate=180, lead=%s, offset_max=10, offset_return=1.5, stabilize=%s, approach=4, switch_margin=25, hop_hold=10, compensate=100, offset_frame=80}, shake={ toggle=true, amplitude=0.5, position=0.5, frequency=0.5, ramp=0.5 }, "
# 2) seguimiento: un miembro del grupo desaparece
run(r"""
CFG("%s"); W=newWorld(); W.FPS=90; W.obj.dh=0; W.obj.vel={x=200,y=0,z=0}; addWing(W,-60,-50)
W.cam.p={x=W.obj.pos.x+300,y=W.obj.pos.y-300,z=W.obj.pos.z+800}
W.freecam(); W.frame(30); send('track','on'); W.frame(500)
local C=W.eng.__Camera6DOF_C
local ti=C.BM.trackInfo(); P('antes: n', ti.n, 'vel filtrada', ti.v.x, ti.v.y, ti.v.z)
local function ctr() local o=W.obj.pos; if WING then return {x=o.x-30,y=o.y,z=o.z-25} end return o end
P('error de punteria antes (grados)', ang(W.cam.x, dirTo(ctr())))
WING=false
local mxv, mxa, mxstep = 0, 0, 0
for i=1,120 do local F0=cp(W.cam.x); W.frame(1); local t=C.BM.trackInfo(); if t and t.v then mxv=math.max(mxv, math.sqrt(dot(t.v,t.v))) end
  mxa=math.max(mxa, ang(W.cam.x, dirTo(W.obj.pos))); mxstep=math.max(mxstep, ang(W.cam.x,F0)*90)
  if i==1 or i==2 or i==10 or i==45 then P('  fotograma', i, 'vel filtrada', t and t.v and math.sqrt(dot(t.v,t.v)), 'punto filtrado - lider (m)', t and dd(t.p, W.obj.pos)) end end
P('tras desaparecer el punto: vel. filtrada max (m/s; real 200)', mxv, ' giro max de camara (grados/s)', mxstep)
""" % (TR % ('0','0')), src)
# 3) pausa: el avion se para (tiempo de simulacion parado), el mod sigue
for lead,stab in (('0','0'),('0.15','0'),('0','0.2')):
    run(r"""
CFG("%s"); W=newWorld(); W.FPS=90; W.obj.dh=0; W.obj.vel={x=250,y=0,z=0}
W.env.LoGetWorldObjects=(function(b) return function() local r=b(); r[16777999]=nil; return r end end)(W.env.LoGetWorldObjects); LoGetWorldObjects=W.env.LoGetWorldObjects
W.cam.p={x=W.obj.pos.x+300,y=W.obj.pos.y-300,z=W.obj.pos.z+800}
W.freecam(); W.frame(30); send('track','on'); W.frame(600)
local C=W.eng.__Camera6DOF_C
P('lead/stab %s: error de punteria en marcha (grados)', ang(W.cam.x, dirTo(W.obj.pos)))
local v=W.obj.vel; W.obj.vel={x=0,y=0,z=0}     -- PAUSA
local mx, at, mxp = 0, 0, 0
for i=1,360 do W.frame(1); local a=ang(W.cam.x, dirTo(W.obj.pos)); if a>mx then mx, at = a, i end
  local t=C.BM.trackInfo(); if t and t.p then mxp=math.max(mxp, dd(t.p, W.obj.pos)) end end
P('  en pausa: error max de punteria (grados)', mx, 'a los (s)', at/90, ' punto de mira - avion max (m)', mxp, ' error tras 4 s', ang(W.cam.x, dirTo(W.obj.pos)))
W.obj.vel=v; mx=0; local tback
for i=1,360 do W.frame(1); local a=ang(W.cam.x, dirTo(W.obj.pos)); mx=math.max(mx,a) end
P('  al quitar la pausa: error max (grados)', mx, 'al final', ang(W.cam.x, dirTo(W.obj.pos)))
""" % (TR % (lead,stab), lead+'/'+stab), src)
shutil.rmtree(src, ignore_errors=True)
