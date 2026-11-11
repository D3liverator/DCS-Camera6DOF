-- E: viaje de giro del seguimiento (TK.mt) que se queda a medias y se usa despues
for _,rolled in ipairs({0,30}) do
local W=mk(); W.frame(30)
W.obj.vel={x=100,y=0,z=0}; W.obj.dh=0
local o=W.obj.pos
local b=math.rad(rolled)
setcam(W,{x=o.x,y=o.y+50,z=o.z+800},{x=1,y=0,z=0},{x=0,y=math.cos(b),z=math.sin(b)}); W.frame(20)   -- mirando 90 grados fuera del avion
send('track','on'); W.frame(45)             -- el giro hacia el avion es un viaje de >= 3 s: a medias
send('take_orbit'); W.frame(1200)           -- vista de avion (el seguimiento sigue pedido)
local C=W.eng.__Camera6DOF_C
send('view_free')
local prevF, prevR = W.cam.x, rollOf(W.cam)
io.write(string.format('camara torcida %d grados al encender el seguimiento: ', rolled))
for i=1,4 do W.frame(1); io.write(string.format('f%d giro %.2f grados, alabeo %.2f | ', i, angd(prevF,W.cam.x), rollOf(W.cam))); prevF=W.cam.x end
print(string.format(' (alabeo antes %.2f, chase %s)', prevR, tostring(C.chase.active()))); errs()
end
