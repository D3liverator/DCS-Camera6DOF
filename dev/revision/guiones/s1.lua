-- S1: mensaje 'res' del motor -> log del hook
W.frame(30)
local bus=_G.__Camera6DOF_engine.__Camera6DOF_bus
bus.outbox[#bus.outbox+1]={'res','0\terr:prueba_res'}
W.frame(3)
local h=logs()
P('S1 res llega al log del hook:', h:find('prueba_res',1,true)~=nil)
-- orden rechazada por parseCall: boton con caracter raro
bus.inbox[#bus.inbox+1]={'call','return Camera6DOF_Btn("bm_goto","3:x",78.000,"Caucasus",0)'}
W.frame(3)
local h2,e2=logs()
P('S1 orden rechazada: en Engine.log:', e2:find('orden rechazada',1,true)~=nil, ' en Hook.log:', h2:find('rechazad',1,true)~=nil)
