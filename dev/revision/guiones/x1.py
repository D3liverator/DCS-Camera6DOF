from base import *
src=make_src()
# 1) orbita de grupo (persecucion): un avion de la formacion desaparece
run(r"""
CFG(); W=newWorld(); W.FPS=90; W.obj.dh=0; addWing(W,-60,-50); W.freecam(); W.frame(30)
send('take_orbit'); W.frame(300); send('chase_orbit','on'); W.frame(300)
local function rel() return {x=W.cam.p.x-W.obj.pos.x,y=W.cam.p.y-W.obj.pos.y,z=W.cam.p.z-W.obj.pos.z} end
local r0=rel(); W.frame(1); P('orbita grupo, fotograma normal: mov. camara respecto al lider (m)', dd(rel(),r0))
r0=rel(); local F0=cp(W.cam.x); WING=false; W.frame(1)
P('desaparece el punto: salto de la camara respecto al lider en 1 fotograma (m)', dd(rel(),r0), ' giro (grados)', ang(W.cam.x,F0))
local m=0; for i=1,90 do local r1=rel(); W.frame(1); m=math.max(m,dd(rel(),r1)) end
P('max. mov. por fotograma en el segundo siguiente (m)', m)
""", src)
# 1b) lo mismo en orbita libre
run(r"""
CFG(); W=newWorld(); W.FPS=90; W.obj.dh=0; addWing(W,-60,-50); W.freecam(); W.frame(30)
send('take_orbit_free'); W.frame(300); send('chase_orbit','on'); W.frame(300)
local function rel() return {x=W.cam.p.x-W.obj.pos.x,y=W.cam.p.y-W.obj.pos.y,z=W.cam.p.z-W.obj.pos.z} end
local r0=rel(); WING=false; W.frame(1)
P('orbita libre + grupo: desaparece el punto: salto respecto al lider (m)', dd(rel(),r0))
""", src)
shutil.rmtree(src, ignore_errors=True)
