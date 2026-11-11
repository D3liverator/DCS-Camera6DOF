W.frame(60)
local BMm=W.eng.__Camera6DOF_C.BM
local function st() local on,sticky=BMm.tracking(); return tostring(on)..'/'..tostring(sticky) end
P('motor (seguimiento/fijo) al empezar:', st())
local n0=#__Camera6DOF_tap
send('sticky','on'); W.frame(100)
P('tras pulsar "seguimiento fijo" sin tocar nada mas, 2 s despues: estado remoto', state():match('sticky=%d'), ' motor:', st(), ' ordenes Set enviadas:', #__Camera6DOF_tap-n0)
W.axis('JOY_Y',0.5); W.frame(3); W.axis('JOY_Y',0); W.frame(3)
P('tras mover un eje: motor:', st())
