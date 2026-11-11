-- S6: reloj como en DCS: 90 Hz reales, os.clock a saltos de 1 ms, tiempo de simulacion en ms enteros (pasos de 11/12 ms), un tiron con paso doble
local REAL, MT = 0, 0
W.env.os.clock=function() return math.floor(REAL*1000)/1000 end
W.env.LoGetModelTime=function() return MT/1000 end
local rf=W.frame
function fr(n, hitch) for i=1,n do
  local d=1/90; if hitch and i==hitch then d=0.045 end
  REAL=REAL+d; local m=math.floor(REAL*1000+0.5); local step=m-MT; MT=m
  W.FPS=1000/step; rf(1) end end
W.cb.onSimulationStop(); W.cb.onSimulationStart(); W.freecam(); fr(60)
W.obj.vel={x=180,y=0,z=40}; W.obj.dh=0.25
send('take_onboard'); fr(300)
local mp,ma,L0=0,0,nil
for k=1,300 do fr(1); local L=W.toLocal(W.cam); if L0 then mp=math.max(mp,dd(L.p,L0.p)); ma=math.max(ma,ang(L.x,L0.x)) end; L0=L end
P(string.format('onboard 90 Hz con pasos 11/12 ms: salto local max %.5f m, %.5f grados', mp, ma))
send('take_orbit'); fr(300); local de,ae=0,0
for k=1,300 do fr(1); de=math.max(de, math.abs(dd(W.cam.p,W.obj.pos)-60)); ae=math.max(ae, ang(W.cam.x,toObj())) end
P(string.format('orbita: error de distancia max %.5f m, punteria %.5f grados', de, ae))
send('take_free'); fr(120)
do local o=W.obj.pos; W.cam={p={x=o.x+300,y=o.y+100,z=o.z+500},x={x=0,y=0,z=-1},y={x=0,y=1,z=0},z={x=1,y=0,z=0}} end
fr(5); send('track','on'); fr(400)
local ta, jit, prev = 0, 0, nil
for k=1,400 do fr(1); local a=ang(W.cam.x,toObj()); ta=math.max(ta,a); if prev then jit=math.max(jit, math.abs(a-prev)) end; prev=a end
P(string.format('seguimiento (avion a ~600 m, 184 m/s): error max %.4f grados, cambio de error entre fotogramas max %.4f grados', ta, jit))
local ta2=0; fr(60, 30); for k=1,90 do fr(1); ta2=math.max(ta2, ang(W.cam.x,toObj())) end
P(string.format('tras un tiron de 45 ms: error max %.4f grados', ta2))
-- ejes: velocidad constante? paso por fotograma
send('track','off'); fr(30); W.axis('JOY_Y',-1); fr(60); local smin,smax=1e9,0
for k=1,180 do local p=W.cam.p; fr(1); local s=dd(p,W.cam.p); smin=math.min(smin,s); smax=math.max(smax,s) end
P(string.format('eje adelante a 20 m/s: paso por fotograma %.4f..%.4f m (ideal 0.2222)', smin, smax))
