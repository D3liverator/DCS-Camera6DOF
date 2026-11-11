-- S5: viaje a marcador cancelado a medias (eje), marcador nuevo a medias, salir de F11 a medias
W.obj.vel={x=0,y=0,z=0}; W.obj.dh=0
W.frame(30); send('bm_save'); W.frame(10); local A={x=W.cam.p.x,y=W.cam.p.y,z=W.cam.p.z}
W.axis('JOY_X',1); W.frame(250); W.axis('JOY_X',0); W.frame(20); send('bm_save'); W.frame(10); local Bp={x=W.cam.p.x,y=W.cam.p.y,z=W.cam.p.z}
P('A-B', dd(A,Bp))
send('bm_goto','1'); W.frame(50)        -- 1 s de 2
local mid=dd(W.cam.p,A); W.axis('JOY_Y',1); W.frame(3); local v1=W.cam.p; W.frame(1); local step=dd(v1,W.cam.p); W.axis('JOY_Y',0); W.frame(100)
P('cancelado por eje: a mitad', mid, 'al final (no debe ser 0):', dd(W.cam.p,A), 'paso tras cancelar (m/fotograma)', step)
send('bm_goto','2'); W.frame(50); local p0=W.cam.p; W.frame(1); local vbefore=dd(p0,W.cam.p)
send('bm_goto','1'); W.frame(1); local p1=W.cam.p; W.frame(1); local vafter=dd(p1,W.cam.p); W.frame(150)
P('marcador nuevo a medias: paso antes', vbefore, 'despues', vafter, 'llega a A:', dd(W.cam.p,A))
send('bm_goto','2'); W.frame(50)
for i=#W.stack,1,-1 do if W.stack[i]=='CameraFree' then table.remove(W.stack,i) end end
local s0=W.sets; W.frame(100); P('salir de F11 a mitad de viaje: LoSetCameraPosition despues:', W.sets-s0)
W.freecam(); local s1=W.sets; W.frame(100); P('volver a F11: el viaje NO debe seguir; sets:', W.sets-s1, 'dist a B', dd(W.cam.p,Bp))
P(errs())
