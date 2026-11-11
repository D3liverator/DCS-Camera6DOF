-- G: nivelado de cabeceo con la camara muy alabeada / invertida
for _,roll in ipairs({0, 80, 120, 180}) do
local W=mk("level={ toggle=true, roll=false, pitch=true, rate=90, smoothing=0.2 }"); W.frame(30)
local c=tilted(20,roll); c.p={x=0,y=3000,z=0}; W.cam=c; W.frame(5)
send('level','on')
local mx=0
io.write(string.format('alabeo %d, cabeceo 20: ', roll))
for i=1,450 do W.frame(1); mx=math.max(mx,math.abs(pitchOf(W.cam))); if i%90==0 then io.write(string.format('t=%d s cabeceo=%.1f | ', i/90, pitchOf(W.cam))) end end
print(string.format(' cabeceo maximo %.1f', mx)); errs()
end
-- H: viaje a un marcador saliendo de la vista de avion de un avion rapido
do
local W=mk(); W.frame(30)
W.obj.vel={x=250,y=0,z=0}; W.obj.dh=0; W.obj.h=0; W.obj.p=0; W.obj.b=0
local o=W.obj.pos
setcam(W,{x=o.x,y=o.y-1500,z=o.z+2000},{x=0,y=0,z=-1}); W.frame(5); send('bm_save'); W.frame(10)
local dest={x=W.cam.p.x,y=W.cam.p.y,z=W.cam.p.z}
send('take_orbit'); W.frame(1800)
local p0={x=W.cam.p.x,y=W.cam.p.y,z=W.cam.p.z}
local d0=dist(p0,dest)
BUS.send(47713, string.format('C6R1 %d bm_goto 1', os.time()*1000))
local mxd, mxx = 0, 0
for i=1,1000 do W.frame(1); mxd=math.max(mxd, dist(W.cam.p,dest)); mxx=math.max(mxx, W.cam.p.x-p0.x) end
print(string.format('H: distancia inicial al marcador %.0f m; maxima durante el viaje %.0f m; avance maximo en la direccion del avion %.0f m (el marcador queda %.0f m DETRAS en x); final a %.2f m', d0, mxd, mxx, p0.x-dest.x, dist(W.cam.p,dest)))
errs()
end
-- F: reloj suavizado con fotogramas lentos sostenidos
do
local W=mk(); W.frame(30)
local C=W.eng.__Camera6DOF_C
local raw=1000
for i=1,300 do raw=raw+0.011+((i%9==0) and 0.001 or 0); C.frameClock(raw) end
local t1=C.frameClock(raw+0.011); raw=raw+0.011
local eq=0
for i=1,600 do raw=raw+0.033+((i%3==0) and 0.001 or 0); local t=C.frameClock(raw); if t==raw then eq=eq+1 end end
print(string.format('F: tras pasar de 90 a 30 fps, fotogramas en que la hora suavizada == os.clock sin suavizar: %d de 600', eq))
end
