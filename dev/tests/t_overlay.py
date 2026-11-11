import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))) if os.path.basename(os.path.dirname(os.path.abspath(__file__))) == 'configurador' else os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import os,shutil,tempfile
from lupa.lua51 import LuaRuntime
SP=TESTS
NEW=sys.argv[1] if len(sys.argv)>1 else MOD
PRE=open(SP+'harness_pre2.lua').read()
def session(sc,cfg):
    D=tempfile.mkdtemp()+'/'
    for sub in ('Scripts/Hooks','Scripts/Camera6DOF','Logs','Config'): os.makedirs(D+sub)
    for rel in ('Scripts/Hooks/Camera6DOF-hook.lua','Scripts/Camera6DOF/shared.lua','Scripts/Camera6DOF/export.lua','Scripts/Camera6DOF/link.lua','Scripts/Camera6DOF/vec.lua','Scripts/Camera6DOF/views.lua','Scripts/Camera6DOF/freecam.lua','Scripts/Camera6DOF/director.lua','Scripts/Camera6DOF/recorder.lua','Scripts/Camera6DOF/chase.lua', 'Scripts/Camera6DOF/control.lua', 'Scripts/Camera6DOF/motion.lua','Scripts/Camera6DOF/hook_input.lua','Scripts/Camera6DOF/hook_instance.lua','Scripts/Camera6DOF/hook_zoom.lua','Scripts/Camera6DOF/hook_viewcmd.lua','Scripts/Camera6DOF/hook_remote.lua', 'Scripts/Camera6DOF/hook_camera.lua', 'Scripts/Camera6DOF/hook_probe.lua', 'Scripts/Camera6DOF/hook_engine.lua','Scripts/Camera6DOF/bm_files.lua','Scripts/Camera6DOF/bm_world.lua','Scripts/Camera6DOF/bm_track.lua','Scripts/Camera6DOF/bm_groups.lua'): shutil.copy(NEW+rel,D+rel)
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
m,e=session(SC,None); chk('sin Camera6DOF.lua (v0.3.45+): solo el aviso de que falta', m==1 and e==1, (m,e))
m,e=session(SC,"return { }"); chk('por defecto: ningun mensaje en pantalla', m==0, m)
m,e=session(SC,"return { debug = { overlay = true } }"); chk('overlay = true: se muestra', m>5, m)
m,e=session(SC,"return { debug = { overlay = 'yes' } }"); chk("valor no booleano -> desactivado", m==0, m)
m,e=session(SC,"return { speed = ")  ; chk('config invalida: el aviso SI se muestra aunque el overlay este apagado', e>=1 and m>=1, (m,e))
# la plantilla creada al primer arranque
D=None
print(sum(res),'/',len(res))
