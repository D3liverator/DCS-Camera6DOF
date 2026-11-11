-- S2: pausa. El tiempo real sigue, los aviones no se mueven, LoGetModelTime parado
local MT=0
local realFrame=W.frame
local paused=false
W.env.LoGetModelTime=function() return MT end
local saved
function fr(n) for i=1,n do
  if paused then local v,dh=W.obj.vel,W.obj.dh; W.obj.vel={x=0,y=0,z=0}; W.obj.dh=0; realFrame(1); W.obj.vel=v; W.obj.dh=dh
  else MT=MT+1/W.FPS; realFrame(1) end end end
W.cb.onSimulationStop(); W.cb.onSimulationStart()   -- para que el motor vea LoGetModelTime
fr(30)
local function measure(tag, n)
  local mp, ma, L0, tmax = 0, 0, nil, 0
  for k=1,n do fr(1); local L=W.toLocal(W.cam); if L0 then mp=math.max(mp, dd(L.p, L0.p)); ma=math.max(ma, ang(L.x, L0.x)) end; L0=L; tmax=math.max(tmax, ang(W.cam.x,toObj())) end
  P(string.format('  %-34s salto local max %.4f m / %.4f grados; error de punteria max %.3f grados', tag, mp, ma, tmax))
end
for _,mode in ipairs({'take_onboard','take_orbit','take_orbit_free'}) do
  send(mode); fr(200); P(mode)
  send('shake','on'); fr(100)
  measure('antes de la pausa', 50)
  paused=true; measure('en pausa (5 s)', 250)
  paused=false; measure('al reanudar', 50)
  send('shake','off'); fr(60)
end
send('take_free'); fr(120)
do local o=W.obj.pos; W.cam={p={x=o.x+800,y=o.y+300,z=o.z+1500},x={x=0,y=0,z=-1},y={x=0,y=1,z=0},z={x=1,y=0,z=0}} end
fr(5); send('track','on'); fr(250); P('seguimiento')
measure('antes de la pausa', 50); paused=true; measure('en pausa (5 s)', 250); paused=false; measure('al reanudar', 60)
-- marcador durante la pausa: el viaje sigue con el tiempo real?
send('track','off'); fr(20); send('bm_save'); fr(10); local B0={x=W.cam.p.x,y=W.cam.p.y,z=W.cam.p.z}
W.axis('JOY_X', 1); fr(100); W.axis('JOY_X', 0); fr(10)
paused=true; send('bm_goto','1'); fr(150); P('marcador en pausa: distancia al marcador tras 3 s de pausa (viaje de 2 s):', dd(W.cam.p,B0)); paused=false
P(errs())
