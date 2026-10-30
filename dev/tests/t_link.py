import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
# v0.4.0: canal UDP unico hook <-> Export (link.lua): casos de fallo y seguridad
import shutil, tempfile
from lupa.lua51 import LuaRuntime
SRC=sys.argv[1] if len(sys.argv)>1 else MOD
HERE=os.path.dirname(os.path.abspath(__file__))
def world(code, nosock=False):
    DIR=tempfile.mkdtemp(prefix='dcs_link_')+'/'
    for sub in ('Scripts/Hooks','Scripts/Camera6DOF','Logs','Config'): os.makedirs(DIR+sub,exist_ok=True)
    shutil.copy(SRC+'Scripts/Hooks/Camera6DOF-hook.lua',DIR+'Scripts/Hooks/')
    for f in os.listdir(SRC+'Scripts/Camera6DOF'): shutil.copy(SRC+'Scripts/Camera6DOF/'+f, DIR+'Scripts/Camera6DOF/'+f)
    lua=LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR=DIR; lua.globals().NOSOCK=nosock
    lua.globals().PYMK=lambda p: (os.makedirs(p,exist_ok=True), True)[1]
    lua.execute(open(HERE+'/harness_net.lua').read()); lua.execute(open(HERE+'/harness_bm.lua').read())
    lua.execute(r"""
CFG = "return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, axes={forward={src='JOY_Y'}}, speed={move=50,turn=40} }"
function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
function dist(a,b) local d={x=a.x-b.x,y=a.y-b.y,z=a.z-b.z}; return math.sqrt(dot(d,d)) end
writeFile(DIR..'Config/Camera6DOF.lua',CFG)
""")
    lua.execute(code)
    shutil.rmtree(DIR,ignore_errors=True)

# 1. Normal: el hook manda ordenes por el canal y Export publica; no hay archivos de estado en Logs\
world(r"""
local W=newWorld(); W.freecam(); W.frame(60)
local p0={x=W.cam.p.x,y=W.cam.p.y,z=W.cam.p.z}
W.axis('JOY_Y',-1); W.frame(60); W.axis('JOY_Y',0); W.frame(10)
check('L1. el mando mueve la camara por el canal', dist(W.cam.p,p0)>10, dist(W.cam.p,p0))
local calls=0 for _,m in ipairs(BUS.sent(47613)) do if m:find(' call ',1,true) then calls=calls+1 end end
check('L2. las ordenes van a Export por 127.0.0.1:47613', calls>=5, calls)
check('L3. Export avisa al hook por 47813 (hello / alive)', #BUS.msgs('hello')>=1 and #BUS.msgs('alive')>=1, #BUS.msgs('alive'))
local files={}
for _,n in ipairs({'bridge','udp_ack','ext','bm','tgt','view','az','req'}) do if slurp(DIR..'Logs/Camera6DOF_'..n..'.txt')~='' then files[#files+1]=n end end
check('L4. ya no se escriben archivos de estado en Logs', #files==0, table.concat(files,','))
check('L5. el hook anota la conexion', slurp(DIR..'Logs/Camera6DOF_Hook.log'):find('canal: Export conectado',1,true)~=nil)
""")
# 2. Seguridad: una orden que no es una llamada exacta permitida no se ejecuta
world(r"""
local W=newWorld(); W.freecam(); W.frame(30)
local key=S_KEY
EXPLOIT=nil
_G.Camera6DOF_Evil=function() EXPLOIT=true; return 'ok' end
local k=nil
for _,m in ipairs(BUS.sent(47613)) do k=k or m:match('^C6L1 (%x+) ') end
BUS.send(47613, 'C6L1 '..k..' call zz 1\treturn os.exit()')
BUS.send(47613, 'C6L1 '..k..' call zz 2\treturn Camera6DOF_Evil()')
BUS.send(47613, 'C6L1 '..k..' call zz 3\treturn Camera6DOF_Set(0,0,0,0,0,0,"export_frame",1,1,0,0,0,60) or Camera6DOF_Evil()')
BUS.send(47613, 'C6L1 0bad call zz 4\treturn Camera6DOF_Cmd(1)')
W.frame(10)
local el=slurp(DIR..'Logs/Camera6DOF_Export.log')
check('S1. una orden que no es una llamada permitida se rechaza', EXPLOIT==nil and el:find('orden rechazada',1,true)~=nil, el:match('[^\n]*rechazada[^\n]*'))
check('S2. los mensajes con otra clave de instancia se descartan', el:find('otra instancia',1,true)~=nil and #W.cmds==0, #W.cmds)
""")
# 3. Mision nueva en la que Export no puede abrir su puerto (lo ocupa otro proceso): aviso en el log y en pantalla
world(r"""
local W=newWorld(); W.freecam(); W.frame(60)
W.cb.onSimulationStop()
_G.__Camera6DOF_link:close()
local s=require('socket').udp(); s:setsockname('127.0.0.1',47613)        -- otro proceso ocupa el puerto de Export
W.T=W.T+120                                                              -- otra mision, dos minutos despues
W.cb.onSimulationStart(); W.freecam()
for i=1,60*12 do W.T=W.T+1/60; W.cb.onSimulationFrame() end              -- Export no corre
local hl=slurp(DIR..'Logs/Camera6DOF_Hook.log')
check('F1. el hook avisa de que Export no responde', hl:find('Export no responde',1,true)~=nil, hl:match('[^\n]*no responde[^\n]*'))
check('F2. sin errores de Lua', not hl:find('ERROR al') and not slurp(DIR..'Logs/Camera6DOF_Export.log'):find('ERROR step'))
""")
# 3b. DCS en pausa (briefing, menu de opciones): Export ya ha hablado y luego calla; no es un fallo, no se avisa
world(r"""
local W=newWorld(); W.freecam(); W.frame(60)
for i=1,60*20 do W.T=W.T+1/60; W.cb.onSimulationFrame() end              -- 20 s sin fotogramas de Export
W.frame(60)
local hl=slurp(DIR..'Logs/Camera6DOF_Hook.log')
check('P1. con DCS en pausa no se avisa de que Export no responde', not hl:find('no responde',1,true), hl:match('[^\n]*no responde[^\n]*'))
""")
# 4. Sin modulo socket: se anota, DCS sigue
world(r"""
local W=newWorld(); W.freecam(); W.frame(120)
local hl=slurp(DIR..'Logs/Camera6DOF_Hook.log'); local el=slurp(DIR..'Logs/Camera6DOF_Export.log')
check('N1. sin socket: los dos lo anotan y siguen', hl:find('no se pudo cargar socket',1,true)~=nil and el:find('no se pudo cargar socket',1,true)~=nil)
""", nosock=True)
# 5. El hook arranca antes que Export (Export se carga despues): al llegar 'hello' el hook manda el estado y todo funciona
world(r"""
local W=newWorld(); W.freecam(); W.frame(30)
local L=_G.__Camera6DOF_link; L:close(); _G.__Camera6DOF_link=nil      -- Export "aun no existe"
W.frame(60)
local f=assert(loadfile(DIR..'Scripts/Camera6DOF/export.lua')); setfenv(f,W.env); f()   -- Export se carga ahora
W.frame(30)
local p0={x=W.cam.p.x,y=W.cam.p.y,z=W.cam.p.z}
W.axis('JOY_Y',-1); W.frame(60); W.axis('JOY_Y',0); W.frame(10)
check('E1. Export cargado mas tarde: el mando funciona', dist(W.cam.p,p0)>10, dist(W.cam.p,p0))
""")
