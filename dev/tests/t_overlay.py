import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))) if os.path.basename(os.path.dirname(os.path.abspath(__file__))) == 'configurador' else os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import os,shutil,tempfile
from lupa.lua51 import LuaRuntime
SP=TESTS
NEW=sys.argv[1] if len(sys.argv)>1 else MOD
PRE=open(SP+'harness_pre2.lua').read()
def session(sc,cfg):
    D=tempfile.mkdtemp()+'/'
    for sub in ('Scripts/Hooks','Scripts/Camera6DOF','Logs','Config'): os.makedirs(D+sub)
    copy_mod(NEW, D)
    if cfg is not None: open(D+'Config/Camera6DOF.lua','w').write(cfg)
    L=LuaRuntime(unpack_returned_tuples=True); L.globals().DIR=D; L.execute(open(SP+'harness_net.lua').read()); L.execute(PRE)
    return L.eval("function() "+sc+" end")()
SC=r'''
  local W=newWorld(); local M,txt=0,{}
  local o=net.dostring_in; net.dostring_in=function(s,c) if s=='mission' then M=M+1; txt[#txt+1]=c end return o(s,c) end
  W.freecam(); W.axis('JOY_Y',-1); W.frame(400)
  local err=0; for _,c in ipairs(txt) do if c:find('AVISO de configuracion',1,true) then err=err+1 end end
  return M,err
'''
res=[]
def chk(n,ok,i=''): res.append(ok); print(('PASS ' if ok else 'FAIL ')+n+(' | '+str(i) if i!='' else ''))
SCL=SC.replace("return M,err", "local f=io.open(DIR..'Logs/Camera6DOF_Hook.log','rb'); local h=f and f:read('*a') or ''; if f then f:close() end\n  return M,err,h")
m,e,h=session(SCL,None); chk('sin Camera6DOF.lua: el aviso sale en pantalla aunque el indicador este apagado (una vez) y va al log', m==1 and 'AVISO de configuracion' in h, (m,e))
m,e=session(SC,"return { axes = { forward = { src = 'JOY_Y' } } }"); chk('por defecto: ningun mensaje en pantalla', m==0, m)
m,e=session(SC,"return { debug = { overlay = true } }"); chk('overlay = true: se muestra', m>5, m)
m,e=session(SC,"return { axes = { forward = { src = 'JOY_Y' } }, debug = { overlay = 'yes' } }"); chk("valor no booleano -> desactivado", m==0, m)
m,e,h=session(SCL,"return { speed = ")  ; chk('config invalida: el aviso sale en pantalla aunque el indicador este apagado (una vez) y va al log', m==1 and 'AVISO de configuracion' in h, (m,e))
m,e,h=session(SCL,"return { axes = { forward = { src = 'JOY_Y' } }, debug = { overlay = false } }"); chk('produccion (debug.overlay = false): ningun texto en pantalla en toda la sesion', m==0, m)
# la plantilla creada al primer arranque
D=None
print(sum(res),'/',len(res))
# v0.29.0: primer arranque. Con la configuracion del paquete (sin ejes) o con mandos que no estan, el mod lo dice en pantalla
# aunque el indicador este apagado; con ejes y datos, nada.
SCN=SC.replace("return M,err", "return M, table.concat(txt, ' ## ')")
# (run_tests.py pone debajo de cada configuracion una base con ejes, test_base.lua: el primer arranque se prueba con el mod tal cual)
import shutil as _sh
_real = tempfile.mkdtemp() + '/'; _sh.copytree(MOD, _real, dirs_exist_ok=True)
_new = NEW; NEW = _real
m,t=session(SCN, open(MOD+'Config/Camera6DOF.lua').read()); chk('F1. configuracion del paquete (sin ejes): un aviso en pantalla que manda al configurador', m==1 and 'no axis is assigned yet' in t and 'Configurador.html' in t, (m,t[:300]))
NEW = _new
m,t=session(SCN, open(FIX+'cfg_usuario.lua').read().replace("device_patterns = { 'Controller' }", "device_patterns = { 'SpaceMouse' }")); chk('F2. configuracion con ejes y el mando conectado: nada en pantalla', m==0, (m,t[:300]))
m,t=session(SCN, open(FIX+'cfg_usuario.lua').read().replace("device_patterns = { 'Controller' }", "device_patterns = { 'MandoQueNoEsta' }").replace("device = 'Saitek Pro', ", "")); chk('F3. ejes asignados a un mando que no esta: aviso de que no llegan datos', m==1 and 'no llegan datos' in t, (m,t[:300]))
print('%d / %d' % (sum(res), len(res)))
