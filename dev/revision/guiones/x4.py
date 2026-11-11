from base import *
src=make_src()
run(r"""
VIEWS='direct'
CFG("track={radius=150}, shake={ toggle=true, amplitude=2, position=1, frequency=0.5, ramp=0.1 }, "); W=newWorld(); W.FPS=90; W.obj.dh=0; W.freecam(); W.frame(30)
send('bm_save'); W.frame(5)
W.axis('JOY_Y', 1); W.frame(90); W.axis('JOY_Y', 0); W.frame(90)
send('shake','on'); W.frame(400)
local mx=0; local mp=0
for i=1,200 do local F0=cp(W.cam.x); local p0=cp(W.cam.p); W.frame(1); mx=math.max(mx, ang(W.cam.x,F0)); mp=math.max(mp, dd(W.cam.p,p0)) end
P('camara en mano parada: giro max por fotograma (grados)', mx, ' mov. max por fotograma (m)', mp)
send('bm_next')
for i=1,5 do local F0=cp(W.cam.x); local p0=cp(W.cam.p); W.frame(1); P('  fotograma', i, 'del viaje: giro (grados)', ang(W.cam.x,F0), ' mov. (m)', dd(W.cam.p,p0)) end
W.frame(200)
P(BUS.msg('bm'))
""", src)
run(r"""
VIEWS='direct'
CFG(); W=newWorld(); W.FPS=90; W.freecam(); W.frame(30)
send('bm_save'); W.frame(5); W.axis('JOY_Y', 1); W.frame(30); W.axis('JOY_Y', 0); W.frame(30); send('bm_save'); W.frame(5); send('bm_save'); W.frame(5)
local path=DIR..'Config/View/Bookmarks/terrains/CameraBookmarksCaucasus.lua'
local _,n=slurp(path):gsub('%["name"%]',''); P('marcadores guardados', n)
PYMV(path, path..'.c6d_tmp')
send('bm_next'); W.frame(5); P('aviso tras el corte:', BUS.msg('bm'))
send('bm_save'); W.frame(5)
local _,n2=slurp(path):gsub('%["name"%]',''); P('marcadores tras guardar uno mas', n2, ' temporal sigue?', slurp(path..'.c6d_tmp')~='')
""", src)
shutil.rmtree(src, ignore_errors=True)
