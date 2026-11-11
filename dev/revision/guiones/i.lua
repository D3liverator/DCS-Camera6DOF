-- I: residuo del nivelado (TK.lres) que se queda al entrar en la vista de avion
for _,wait in ipairs({20, 400}) do
local W=mk(); W.frame(30)
W.obj.vel={x=100,y=0,z=0}; W.obj.dh=0
local o=W.obj.pos
local c=tilted(0,40); c.p={x=o.x-300,y=o.y+50,z=o.z}; W.cam=c; W.frame(10)
send('level','on'); W.frame(wait)
io.write(string.format('nivelado encendido %d fotogramas antes (alabeo %.1f al tomar orbita): ', wait, rollOf(W.cam)))
send('take_orbit'); W.frame(1500)
send('view_free')
local r0=rollOf(W.cam)
for i=1,3 do W.frame(1); io.write(string.format('f%d alabeo %.2f | ', i, rollOf(W.cam))) end
W.frame(180); print(string.format(' antes %.2f, 2 s despues %.2f', r0, rollOf(W.cam))); errs()
end
