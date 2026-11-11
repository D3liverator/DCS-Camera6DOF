from base import *
src=make_src()
# 4) ejes suavizados (CH.cur) viejos al volver de la orbita libre
run(r"""
CFG(); W=newWorld(); W.FPS=90; W.obj.dh=0; W.freecam(); W.frame(30)
send('take_orbit'); W.frame(300)
local CH=W.eng.__Camera6DOF_C.chase
W.axis('JOY_RX', 1); W.frame(60)
send('take_orbit_free'); W.frame(2)          -- con el eje de giro desviado
W.axis('JOY_RX', 0); W.frame(900)            -- 10 s en orbita libre con el mando suelto
P('CH.cur.pan guardado tras 10 s de orbita libre con el mando suelto', CH.cur.pan)
send('take_orbit'); W.frame(1); local az0=CH.az; W.frame(300)
local d=CH.az-az0; if d>180 then d=d-360 elseif d<-180 then d=d+360 end
P('al volver a la orbita con el mando suelto: el azimut cambia solo (grados)', d)
""", src)
# 5) camara en mano + ir a marcador: doble vaiven al salir
run(r"""
CFG("track={radius=150}, shake={ toggle=true, amplitude=2, position=1, frequency=0.5, ramp=0.1 }, "); W=newWorld(); W.FPS=90; W.obj.dh=0; W.freecam(); W.frame(30)
send('bm_save'); W.frame(5)
W.axis('JOY_Y', 1); W.frame(90); W.axis('JOY_Y', 0); W.frame(90)
send('shake','on'); W.frame(400)
local mx=0; local mp=0
for i=1,200 do local F0=cp(W.cam.x); local p0=cp(W.cam.p); W.frame(1); mx=math.max(mx, ang(W.cam.x,F0)); mp=math.max(mp, dd(W.cam.p,p0)) end
P('camara en mano parada: giro max por fotograma (grados)', mx, ' mov. max por fotograma (m)', mp)
send('bm_next')
for i=1,4 do local F0=cp(W.cam.x); local p0=cp(W.cam.p); W.frame(1); P('  fotograma', i, 'del viaje: giro (grados)', ang(W.cam.x,F0), ' mov. (m)', dd(W.cam.p,p0)) end
""", src)
# 6) escritura de marcadores: estado tras un corte entre os.remove y os.rename
run(r"""
CFG(); W=newWorld(); W.FPS=90; W.freecam(); W.frame(30)
send('bm_save'); W.frame(5); W.axis('JOY_Y', 1); W.frame(30); W.axis('JOY_Y', 0); W.frame(30); send('bm_save'); W.frame(5); send('bm_save'); W.frame(5)
local path=DIR..'Config/View/Bookmarks/terrains/CameraBookmarksCaucasus.lua'
local _,n=slurp(path):gsub('%["name"%]',''); P('marcadores guardados', n)
PYMV(path, path..'.c6d_tmp')       -- como queda si DCS se cierra (o falla el renombrado y la escritura directa) despues de os.remove
send('bm_next'); W.frame(5); P('aviso tras el corte:', BUS.msg('bm'))
send('bm_save'); W.frame(5)
local _,n2=slurp(path):gsub('%["name"%]',''); P('marcadores tras guardar uno mas', n2, ' temporal sigue?', slurp(path..'.c6d_tmp')~='')
""", src)
shutil.rmtree(src, ignore_errors=True)
