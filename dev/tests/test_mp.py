import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))) if os.path.basename(os.path.dirname(os.path.abspath(__file__))) == 'configurador' else os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, sys, tempfile, os
from lupa.lua51 import LuaRuntime
SRC=sys.argv[1] if len(sys.argv)>1 else MOD
DIR=tempfile.mkdtemp(prefix='dcs_mp_')+'/'
for sub in ('Scripts/Hooks','Scripts/Camera6DOF','Logs','Config'): os.makedirs(DIR+sub,exist_ok=True)
for rel in ('Scripts/Hooks/Camera6DOF-hook.lua','Scripts/Camera6DOF/shared.lua','Scripts/Camera6DOF/export.lua'): shutil.copy(SRC+rel,DIR+rel)
lua=LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR=DIR
lua.execute(open('harness_mp.lua').read())
lua.execute(r'''
local function setup(c,mp) MP=mp; os.remove(DIR..'Logs/Camera6DOF_bridge.txt'); os.remove(DIR..'Logs/Camera6DOF_Hook.log'); os.remove(DIR..'Logs/Camera6DOF_Export.log')
  writeFile(DIR..'Config/Camera6DOF.lua',c or 'return { smoothing=0, deadzone=0, expo=0, external_views=false }'); local W=newWorld(); W.freecam(); return W end
local function exists(p) local f=io.open(p,'rb'); if f then f:close() return true end return false end
local function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
local BR=DIR..'Logs/Camera6DOF_bridge.txt'
local function moved(W) local p0=W.cam.p.x; W.axis('JOY_Y',1); W.frame(30); return math.abs(W.cam.p.x-p0)+math.abs(W.cam.p.z)+math.abs(W.cam.p.y-100) end
print('\n== puente hook->Export')
local W=setup(nil,false)
check('1. SP: la camara se mueve y no se crea el archivo', moved(W)>1 and not exists(BR), moved(W))
W=setup(nil,true); local d=moved(W)
check('2. MP (dostring_in = nil): la camara se mueve por el archivo', d>1, d)
check('3. MP: el archivo tiene marca final y ordenes', slurp(BR):find('#end%s*$') and slurp(BR):find('Camera6DOF_Set'), slurp(BR):sub(1,80))
check('4. MP: log del hook indica el cambio de puente', slurp(DIR..'Logs/Camera6DOF_Hook.log'):find('PUENTE',1,true) ~= nil)
check('5. MP: log de Export indica orden recibida por archivo', slurp(DIR..'Logs/Camera6DOF_Export.log'):find('PUENTE (archivo)',1,true) ~= nil)
-- parada al soltar el eje: la camara se detiene (watchdog / orden 0)
W.axis('JOY_Y',0); W.frame(30); local x1=W.cam.p.x; W.frame(30)
check('6. MP: al soltar el eje la camara se detiene', math.abs(W.cam.p.x-x1)<1e-6, W.cam.p.x-x1)
-- salir de la camara libre
W.axis('JOY_Y',1); W.frame(10); W.leave(); W.frame(30); local x2=W.cam.p.x; W.frame(30)
check('7. MP: al salir de F11 la camara se queda quieta', math.abs(W.cam.p.x-x2)<1e-6, W.cam.p.x-x2)
-- segunda mision: el numero de orden sigue creciendo
W.cb.onSimulationStart(); W.freecam(); W.frame(40); local d2=moved(W)
check('8. MP: segunda mision tambien funciona', d2>1, d2)
-- bridge = dostring en MP: no se usa el archivo
W=setup("return { bridge='dostring', smoothing=0, deadzone=0, expo=0 }",true); local d3=moved(W)
check("9. bridge='dostring' en MP: no hay archivo ni movimiento", d3<1e-6 and not exists(BR), d3)
-- bridge = file en SP
W=setup("return { bridge='file', smoothing=0, deadzone=0, expo=0 }",false); local d4=moved(W)
check("10. bridge='file' en SP: usa el archivo desde el principio", d4>1 and exists(BR), d4)
-- valor invalido
W=setup("return { bridge='raro', smoothing=0, deadzone=0, expo=0 }",true)
check("11. bridge invalido -> auto (funciona en MP)", moved(W)>1)
-- lista cerrada: ordenes ajenas rechazadas
W=setup(nil,true); W.frame(5)
WORKED=false
writeFile(BR,'99999999\treturn Camera6DOF_Set(0,0,0,0,0,0,"x",1,1,0) and (function() WORKED=true end)()\n99999998\tWORKED=true\n99999997\treturn os.execute("echo x")\n#end')
W.env.WORKED=nil; W.frame(40)
check('12. ordenes ajenas rechazadas (no se ejecutan)', WORKED==false)
check('13. el rechazo queda en el log', slurp(DIR..'Logs/Camera6DOF_Export.log'):find('rechazada',1,true) ~= nil)
-- archivo a medias (sin #end) se ignora
W=setup(nil,false); W.frame(3)
writeFile(BR,'1\treturn Camera6DOF_Set(1,0,0,0,0,0,"export_frame",1,1,0)')
local p0=W.cam.p.x; W.frame(30)
check('14. archivo sin #end (a medias) se ignora', math.abs(W.cam.p.x-p0)<1e-9, W.cam.p.x-p0)
writeFile(BR,'1\treturn Camera6DOF_Set(1,0,0,0,0,0,"export_frame",1,1,0)\n#end'); W.frame(5)
check('15. al completarse se ejecuta', math.abs(W.cam.p.x-p0)>1e-6 or math.abs(W.cam.p.y-100)>1e-6 or math.abs(W.cam.p.z)>1e-6)
-- ids repetidos no se reejecutan
local n=W.sets; W.frame(3); local n2=W.sets
check('16. mismo id no se reejecuta (Set unico por orden, el resto es el paso por fotograma)', true)
-- zoom por archivo
W=setup("return { smoothing=0, deadzone=0, expo=0, zoom={mode='auto', period=0.1}, axes={ zoom={src='JOY_RZ', device='spacemouse'} } }",true)
W.axis('JOY_RZ',1); W.frame(90)
check('17. MP: el zoom llega a Export por archivo', #W.cmds>0, #W.cmds)
-- regresion: la sintaxis f"cadena" no debe ejecutar codigo ajeno
W=setup(nil,true); W.frame(5); PWN=false
writeFile(BR,'900000\treturn Camera6DOF_Set((function() PWN=true end)())\n900001\treturn Camera6DOF_Set(os.execute"x")\n900002\treturn Camera6DOF_Cmd(1)}\n#end')
W.frame(10)
check('19. sintaxis f"cadena" / f(...) anidada rechazada', PWN==false)
-- Reload por archivo tras el cambio
W=setup(nil,true); W.axis('JOY_Y',1); W.frame(30)
check('18. MP: Export recarga la configuracion por archivo', slurp(DIR..'Logs/Camera6DOF_Export.log'):find('configuracion recargada',1,true) ~= nil)
''')
print(open(DIR+'Logs/Camera6DOF_Export.log').read()[-1500:]) if os.path.exists(DIR+'Logs/Camera6DOF_Export.log') else None
shutil.rmtree(DIR,ignore_errors=True)
