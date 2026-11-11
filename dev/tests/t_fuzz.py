import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))) if os.path.basename(os.path.dirname(os.path.abspath(__file__))) == 'configurador' else os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, sys, tempfile, os
from lupa.lua51 import LuaRuntime
SRC=sys.argv[1] if len(sys.argv)>1 else MOD
DIR=tempfile.mkdtemp(prefix='dcs_bm_')+'/'
for sub in ('Scripts/Hooks','Scripts/Camera6DOF','Logs','Config'): os.makedirs(DIR+sub,exist_ok=True)
for rel in ('Scripts/Hooks/Camera6DOF-hook.lua','Scripts/Camera6DOF/shared.lua','Scripts/Camera6DOF/export.lua','Scripts/Camera6DOF/link.lua','Scripts/Camera6DOF/vec.lua','Scripts/Camera6DOF/views.lua','Scripts/Camera6DOF/freecam.lua','Scripts/Camera6DOF/director.lua','Scripts/Camera6DOF/recorder.lua','Scripts/Camera6DOF/chase.lua', 'Scripts/Camera6DOF/control.lua', 'Scripts/Camera6DOF/motion.lua','Scripts/Camera6DOF/hook_input.lua','Scripts/Camera6DOF/hook_instance.lua','Scripts/Camera6DOF/hook_zoom.lua','Scripts/Camera6DOF/hook_viewcmd.lua','Scripts/Camera6DOF/hook_remote.lua', 'Scripts/Camera6DOF/hook_camera.lua', 'Scripts/Camera6DOF/hook_probe.lua', 'Scripts/Camera6DOF/hook_engine.lua','Scripts/Camera6DOF/bm_files.lua','Scripts/Camera6DOF/bm_world.lua','Scripts/Camera6DOF/bm_track.lua','Scripts/Camera6DOF/bm_groups.lua','Scripts/Camera6DOF/bookmarks.lua','Scripts/Camera6DOF/switch_instance.ps1'): shutil.copy(SRC+rel,DIR+rel)
lua=LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR=DIR
def pymk(p): os.makedirs(p,exist_ok=True); return True
lua.globals().PYMK=pymk
lua.execute(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'harness_net.lua')).read()); lua.execute(open(os.path.join(os.path.dirname(__file__),'harness_bm.lua')).read())
import random
random.seed(7)
base=open(MOD+'Config/Camera6DOF.lua').read().replace("'Controller'","'SpaceMouse'").replace("'Saitek Pro'","'SpaceMouse'").replace("'VKB'","'SpaceMouse'")
lua.execute("function loadUser(t) local f=loadstring(t); return f() end")
user=lua.eval("loadUser")(base)
def keys(t,prefix=''):
    out=[]
    for k,v in t.items():
        p=prefix+'.'+str(k) if prefix else str(k)
        out.append(p)
        if lua.eval('type')(v)=='table': out+=keys(v,p)
    return out
paths=keys(user)
WEIRD=['nil','true','false','0','-1','1e9','-1e9','0/0','"x"','""','{}','{1,2}','"JOY_BTN99"','{src=5}','{src="JOY_BTN1",device=7}']
lua.execute(r"""
function setPath(t,path,valsrc)
  local v=loadstring('return '..valsrc)()
  local parts={} for p in path:gmatch('[^.]+') do parts[#parts+1]=tonumber(p) or p end
  local cur=t
  for i=1,#parts-1 do if type(cur[parts[i]])~='table' then return end cur=cur[parts[i]] end
  cur[parts[#parts]]=v
end
function ser(v,ind)
  ind=ind or ''
  if type(v)=='table' then local o={'{'} for k,x in pairs(v) do o[#o+1]=ind..'  ['..(type(k)=='string' and string.format('%q',k) or tostring(k))..']='..ser(x,ind..'  ')..',' end o[#o+1]=ind..'}' return table.concat(o,'\n') end
  if type(v)=='string' then return string.format('%q',v) end
  if v~=v then return '0/0' end
  if v==math.huge then return '1/0' end if v==-math.huge then return '-1/0' end
  return tostring(v)
end
""")
errs=0; runs=0
for it in range(60):
    u=lua.eval("loadUser")(base)
    for _ in range(12):
        lua.eval("setPath")(u,random.choice(paths),random.choice(WEIRD))
    txt='return '+lua.eval("ser")(u)
    open(DIR+'Config/Camera6DOF.lua','w').write(txt)
    try: os.remove(DIR+'Logs/Camera6DOF_Hook.log')
    except: pass
    try: os.remove(DIR+'Logs/Camera6DOF_Export.log')
    except: pass
    lua.execute(r"""
    local W=newWorld(); W.freecam(); W.frame(20)
    W.axis('JOY_X',0.7); W.axis('JOY_Y',-0.5); W.axis('JOY_Z',0.6); W.frame(40)
    for _,b in ipairs({5001,5002,5003,5004,5005,5006,5010}) do W.button(true,b); W.frame(2); W.button(false,b); W.frame(2) end
    W.objcam(); W.frame(20); W.leave(); W.leave(); W.frame(30)
    """)
    runs+=1
    for lg in ('Camera6DOF_Hook.log','Camera6DOF_Export.log'):
        try: t=open(DIR+'Logs/'+lg).read()
        except: t=''
        bad=[l for l in t.split('\n') if 'ERROR' in l and 'ERROR cargando' not in l]
        if bad:
            errs+=1; print('FAIL run',it,lg,bad[:3]); print(txt[:3000]) if errs==1 else None
print('PASS' if errs==0 else 'FAIL','fuzz de configuracion: %d ejecuciones, %d con errores'%(runs,errs))
shutil.rmtree(DIR,ignore_errors=True)
