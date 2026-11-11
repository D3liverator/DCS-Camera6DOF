for _,push in ipairs({1,0}) do
local W=mk(); W.frame(30)
W.obj.vel={x=0,y=0,z=0}; W.obj.dh=0     -- avion quieto: lo que se mueva la camara es cosa de freecam
local o=W.obj.pos
setcam(W,{x=o.x-300,y=o.y+50,z=o.z},{x=1,y=0,z=0}); W.frame(20)
W.axis('JOY_Y',push); W.frame(90)
send('take_orbit'); W.frame(3)
W.axis('JOY_Y',0); W.frame(1800)
local C=W.eng.__Camera6DOF_C
local p0={x=W.cam.p.x,y=W.cam.p.y,z=W.cam.p.z}
send('view_free'); 
local prev=p0
io.write(string.format('palanca a fondo al encender la vista de avion=%d: ', push))
for i=1,4 do W.frame(1); io.write(string.format('f%d %.2f m  ', i, dist(W.cam.p,prev))); prev={x=W.cam.p.x,y=W.cam.p.y,z=W.cam.p.z} end
W.frame(180); print(string.format('| total en 2 s: %.2f m (chase %s)', dist(W.cam.p,p0), tostring(C.chase.active())))
errs()
end
