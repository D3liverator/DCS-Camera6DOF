-- B: alabeo muerto tras apagar el nivelado
do
local W=mk(); W.frame(30)
send('level','on'); W.frame(180)
send('level','off'); W.frame(1)
W.axis('JOY_RY',1)
local t0=W.T
for i=1,200 do W.frame(1); if i%15==0 then io.write(string.format('t=%.2f alabeo=%.2f | ', W.T-t0, rollOf(W.cam))) end end
print(); errs()
local W=mk(); W.frame(30)
W.axis('JOY_RY',1)
local t0=W.T
for i=1,45 do W.frame(1); if i%15==0 then io.write(string.format('(sin nivelado antes) t=%.2f alabeo=%.2f | ', W.T-t0, rollOf(W.cam))) end end
print()
end
-- C: mover un eje despacio no cancela el marcador
for _,secs in ipairs({0.3, 0.6, 1.0, 2.0}) do
local W=mk(); W.frame(30)
local o=W.obj.pos
setcam(W,{x=o.x+500,y=o.y+200,z=o.z+800},{x=0,y=0,z=1}); W.frame(5); send('bm_save'); W.frame(10)
setcam(W,{x=o.x-3000,y=o.y+500,z=o.z},{x=1,y=0,z=0}); W.frame(20)
send('bm_goto 1'); 
BUS.send(47713, string.format('C6R1 %d bm_goto 1', os.time()*1000)); W.frame(90)
local BM=W.eng.__Camera6DOF_C.BM
local was=BM.active()
local n=math.floor(secs*90)
for i=1,n do W.axis('JOY_Y', i/n); W.frame(1) end
W.frame(45)
print(string.format('eje de 0 a 1 en %.1f s (%.3f por fotograma): marcador activo antes=%s, despues=%s', secs, 1/n, tostring(was), tostring(BM.active())))
end
