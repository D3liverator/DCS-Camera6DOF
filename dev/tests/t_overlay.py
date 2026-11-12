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
m,e,h=session(SCL,None); chk('sin Camera6DOF.lua (v0.17.5): nada en pantalla; el aviso de que falta va al log', m==0 and 'AVISO de configuracion' in h, (m,e))
m,e=session(SC,"return { }"); chk('por defecto: ningun mensaje en pantalla', m==0, m)
m,e=session(SC,"return { debug = { overlay = true } }"); chk('overlay = true: se muestra', m>5, m)
m,e=session(SC,"return { debug = { overlay = 'yes' } }"); chk("valor no booleano -> desactivado", m==0, m)
m,e,h=session(SCL,"return { speed = ")  ; chk('config invalida (v0.17.5): con el indicador apagado no sale en pantalla, va al log', m==0 and 'AVISO de configuracion' in h, (m,e))
m,e,h=session(SCL,"return { debug = { overlay = false } }"); chk('produccion (debug.overlay = false): ningun texto en pantalla en toda la sesion', m==0, m)
# la plantilla creada al primer arranque
D=None
print(sum(res),'/',len(res))
