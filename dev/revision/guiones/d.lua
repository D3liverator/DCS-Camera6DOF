-- D: seguimiento y pausa (el avion deja de moverse; el reloj real sigue)
do
local W=mk(); W.frame(30)
W.obj.vel={x=200,y=0,z=0}; W.obj.dh=0
local o=W.obj.pos
setcam(W,{x=o.x+1500,y=o.y-100,z=o.z+1000},{x=-1,y=0,z=-1}); W.frame(20)
send('track','on'); W.frame(900)
print(string.format('antes de la pausa: error de apuntado %.2f grados', aimErr(W)))
local v=W.obj.vel; W.obj.vel={x=0,y=0,z=0}     -- PAUSA
local t0=W.T; local mx=0
for i=1,360 do W.frame(1); mx=math.max(mx,aimErr(W)); if i%30==0 then io.write(string.format('t=%.2f err=%.2f | ', W.T-t0, aimErr(W))) end end
print(); print(string.format('maximo en pausa: %.2f grados', mx))
W.obj.vel=v; t0=W.T; mx=0                         -- se quita la pausa
for i=1,360 do W.frame(1); mx=math.max(mx,aimErr(W)); if i%30==0 then io.write(string.format('t=%.2f err=%.2f | ', W.T-t0, aimErr(W))) end end
print(); print(string.format('maximo al quitar la pausa: %.2f grados', mx)); errs()
end
