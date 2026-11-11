local W=mk(); W.frame(30)
W.obj.vel={x=100,y=0,z=0}; W.obj.dh=0
local o=W.obj.pos
setcam(W,{x=o.x,y=o.y+50,z=o.z+3000},{x=1,y=0,z=0}); W.frame(20)
send('track','on'); W.frame(2); W.axis('JOY_RY',1)
local t0=W.T
for i=1,400 do W.frame(1); if i%30==0 then io.write(string.format('t=%.2f alabeo=%.1f | ', W.T-t0, rollOf(W.cam))) end end
print(); errs()
