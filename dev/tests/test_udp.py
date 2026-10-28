import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))) if os.path.basename(os.path.dirname(os.path.abspath(__file__))) == 'configurador' else os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, sys, tempfile, os
from lupa.lua51 import LuaRuntime
SRC=sys.argv[1] if len(sys.argv)>1 else MOD
MSG=sys.argv[2] if len(sys.argv)>2 else 'es'
DIR=tempfile.mkdtemp(prefix='dcs_udp_')+'/'
for sub in ('Scripts/Hooks','Scripts/Camera6DOF','Logs','Config'): os.makedirs(DIR+sub,exist_ok=True)
for rel in ('Scripts/Hooks/Camera6DOF-hook.lua','Scripts/Camera6DOF/shared.lua','Scripts/Camera6DOF/export.lua'): shutil.copy(SRC+rel,DIR+rel)
lua=LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR=DIR
lua.globals().EN=(MSG=='en')
lua.execute(open('harness_mp.lua').read())
lua.execute(r'''
REG={}; NOSOCK=false
local function mksock()
  local s={q={}}
  function s:setsockname(ip,port) if REG[port] then return nil,'address already in use' end REG[port]=self; self.port=port; return 1 end
  function s:settimeout() end
  function s:sendto(d,ip,port) local r=REG[port]; if r then r.q[#r.q+1]=d end return #d end
  function s:receive() if #self.q>0 then return table.remove(self.q,1) end return nil,'timeout' end
  function s:close() if self.port and REG[self.port]==self then REG[self.port]=nil end end
  return s
end
package.preload['socket']=function() if NOSOCK then error('module socket not found') end return {udp=mksock} end
local function setup(c,mp)
  MP=mp; package.loaded['socket']=nil
  for _,f in ipairs{'Camera6DOF_bridge.txt','Camera6DOF_udp_ack.txt','Camera6DOF_Hook.log','Camera6DOF_Export.log'} do os.remove(DIR..'Logs/'..f) end
  writeFile(DIR..'Config/Camera6DOF.lua',c or 'return { smoothing=0, deadzone=0, expo=0 }')
  local W=newWorld(); W.freecam(); return W end
local function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
local function has(f,t) return slurp(DIR..'Logs/'..f):find(t,1,true)~=nil end
local BR=DIR..'Logs/Camera6DOF_bridge.txt'
local function moved(W,n) local p0=W.cam.p.x; W.axis('JOY_Y',1); W.frame(n or 30); return math.abs(W.cam.p.x-p0)+math.abs(W.cam.p.z)+math.abs(W.cam.p.y-100) end
local OKW = EN and 'confirmed by Export' or 'confirmado por Export'
local CF = EN and 'UDP: confirmed' or 'UDP: confirmado'
print('\n== puente UDP')
REG={}; NOSOCK=false
local W=setup(nil,true); local d=moved(W,30)
check('1. MP: la camara se mueve (UDP + archivo en la comprobacion)', d>1, d)
W.frame(60)
check('2. el hook recibe la confirmacion de Export (puente UDP activo)', has('Camera6DOF_Hook.log',CF))
local before=slurp(BR); moved(W,30); local after=slurp(BR)
check('3. con UDP activo ya no se reescribe el archivo', before==after)
check('4. Export escucha en el puerto por defecto 47613', REG[47613]~=nil)
local d2=moved(W,30)
check('5. sigue moviendose solo por UDP', d2>1, d2)
W.axis('JOY_Y',0); W.frame(30); local x=W.cam.p.x; W.frame(30)
check('6. se detiene al soltar el eje', math.abs(W.cam.p.x-x)<1e-6)
-- nueva mision: se vuelve a confirmar
W.cb.onSimulationStart(); W.freecam(); W.frame(90)
check('7. segunda mision: sigue activo y se mueve', moved(W,30)>1)
-- puerto configurable
REG={}; W=setup("return { udp_port=47700, smoothing=0, deadzone=0, expo=0 }",true); local d3=moved(W,60)
check('8. udp_port=47700: Export escucha ahi (no en 47613)', REG[47700]~=nil and REG[47613]==nil)
check('9. y se mueve por ese puerto', d3>1 and has('Camera6DOF_Hook.log','127.0.0.1:47700'), d3)
-- dos instancias con el mismo puerto
REG={}; REG[47613]={q={},close=function() end}      -- otra instancia ya lo tiene
W=setup(nil,true); local d4=moved(W,400)
check('10. puerto ocupado: Export lo registra y el hook cae al archivo', has('Camera6DOF_Export.log', EN and 'could not open' or 'no se pudo abrir') and has('Camera6DOF_Hook.log', EN and 'did not confirm' or 'no ha confirmado'))
check('11. con puerto ocupado la camara se mueve igualmente (archivo)', d4>10, d4)
check('12. los mensajes llevan la clave de instancia', (function() local d=REG[47613].q[1]; return d~=nil and d:match('^%x+\t')~=nil end)(), REG[47613].q[1])
-- sin modulo socket
REG={}; NOSOCK=true; W=setup(nil,true); local d5=moved(W,60)
check('13. sin modulo socket: usa el archivo y se mueve', d5>1 and has('Camera6DOF_Hook.log','socket'), d5)
NOSOCK=false
-- Export deja de recibir (socket cerrado tras empezar)
REG={}; W=setup(nil,true); W.frame(10); REG[47613]=nil
local d6=moved(W,1300)
check('14. si UDP deja de llegar, vuelve al archivo y la camara se mueve', d6>10 and has('Camera6DOF_Hook.log', EN and 'stopped confirming' or 'dejo de confirmar'), d6)
-- bridge=udp forzado
REG={}; W=setup("return { bridge='udp', smoothing=0, deadzone=0, expo=0 }",true); local d7=moved(W,60)
check("15. bridge='udp' en MP funciona", d7>1)
-- bridge=dostring o file: Export no abre UDP
REG={}; W=setup("return { bridge='file', smoothing=0, deadzone=0, expo=0 }",true); moved(W,30)
check("16. bridge='file': Export no abre UDP", REG[47613]==nil)
REG={}; W=setup(nil,false); local d8=moved(W,30)
check('17. SP: dostring_in funciona y no se crea archivo', d8>1 and slurp(BR)=='')
-- mensajes de otra instancia (otra clave) se ignoran
REG={}; W=setup(nil,true); W.frame(60); local nc=#W.cmds
local rr=REG[47613]; rr.q[#rr.q+1]='deadbeef\t99999000\treturn Camera6DOF_Cmd(334)'; W.frame(5)
check('22. mensaje con la clave de otra instancia: no se ejecuta', #W.cmds==nc and has('Camera6DOF_Export.log', EN and 'another DCS instance' or 'otra instancia'))
local S0=dofile(DIR..'Scripts/Camera6DOF/shared.lua'); local k1=S0.instanceKey()
check('23. la clave es estable y hexadecimal', k1:match('^%x+$')~=nil and k1==S0.instanceKey(), k1)
-- seguridad
package.preload['Camera6DOF_k']=function() return dofile(DIR..'Scripts/Camera6DOF/shared.lua').instanceKey() end
REG={}; W=setup(nil,true); W.frame(60)
WORKED=false
local K=require('Camera6DOF_k') local r=REG[47613]; r.q[#r.q+1]=K..'\t99999990\tWORKED=true'; r.q[#r.q+1]=K..'\t99999991\treturn os.execute("echo x")'; r.q[#r.q+1]='basura'; r.q[#r.q+1]=K..'\t#hello\t"; os.execute("x")'
W.frame(5)
check('18. ordenes ajenas por UDP rechazadas', WORKED==false and has('Camera6DOF_Export.log', EN and 'rejected' or 'rechazada'))
-- saneado
local S=dofile(DIR..'Scripts/Camera6DOF/shared.lua')
for _,t in ipairs{{"'x'",47613},{"80",1024},{"99999",65535},{"47123.7",47123},{"nil",47613}} do
  writeFile(DIR..'Config/Camera6DOF.lua','return { udp_port='..t[1]..' }'); local c=S.load()
  check('19. udp_port '..t[1]..' -> '..t[2], c.udp_port==t[2], c.udp_port)
end
writeFile(DIR..'Config/Camera6DOF.lua','return { bridge=5 }'); check("20. bridge invalido -> auto", S.load().bridge=='auto')
-- zoom: misma cantidad de ordenes que en SP (sin duplicados por la doble via)
local zc="return { smoothing=0, deadzone=0, expo=0, zoom={mode='auto', period=0.1}, axes={ zoom={src='JOY_RZ', device='spacemouse'} } }"
REG={}; W=setup(zc,false); W.axis('JOY_RZ',1); W.frame(180); local nsp=#W.cmds
REG={}; W=setup(zc,true); W.axis('JOY_RZ',1); W.frame(180); local nmp=#W.cmds
check('21. zoom por UDP: sin ordenes duplicadas (SP='..nsp..' MP='..nmp..')', nmp>0 and math.abs(nmp-nsp)<=10, nmp)
''')
shutil.rmtree(DIR,ignore_errors=True)
