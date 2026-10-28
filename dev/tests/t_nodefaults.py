import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))) if os.path.basename(os.path.dirname(os.path.abspath(__file__))) == 'configurador' else os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import tempfile, os, shutil, json
from lupa.lua51 import LuaRuntime
def load(shared, cfgtext):
    d=tempfile.mkdtemp()+'/'; os.makedirs(d+'Config'); os.makedirs(d+'Logs')
    if cfgtext is not None: open(d+'Config/Camera6DOF.lua','w').write(cfgtext)
    lua=LuaRuntime(unpack_returned_tuples=True)
    lua.execute("package.preload['lfs']=function() return { writedir=function() return '%s' end, attributes=function() return nil end } end" % d)
    S=lua.eval("dofile")(shared)
    cfg=S.load()
    ser=lua.eval("""function(t) local function s(v) if type(v)~='table' then return v end local ks={} for k in pairs(v) do ks[#ks+1]=tostring(k) end table.sort(ks) local o={} for _,k in ipairs(ks) do local kk=tonumber(k) or k o[#o+1]=k..'='..tostring(s(v[kk])) end return '{'..table.concat(o,',')..'}' end return s(t) end""")
    r=ser(cfg), S.lastError, os.path.exists(d+'Config/Camera6DOF.lua')
    shutil.rmtree(d); return r
old=FIX+'shared_v0.3.44.lua'
new=MOD+'Scripts/Camera6DOF/shared.lua'
shipped=open(MOD+'Config/Camera6DOF.lua').read()
R=[]
def chk(n,ok,i=''): R.append(ok); print(('PASS ' if ok else 'FAIL ')+n+(' | '+str(i)[:300] if i!='' and not ok else ''))
a,_,_=load(old,None); b,e,_=load(new,shipped)
chk('N1. Camera6DOF.lua del paquete = valores por defecto de v0.3.44', a==b, (a,b))
chk('N2. sin aviso al cargarlo', e is None, e)
c,e,ex=load(new,None)
chk('N3. sin archivo: avisa que falta', e and 'falta' in e, e)
chk('N4. sin archivo: no crea plantilla', not ex)
chk('N5. sin archivo: sin ejes', 'axes={}' in c, c[:200])
c,e,_=load(new,"return { zoom = { fov_min = 0.5, fov_max = 2 } }")
chk('N6. fov_min < 3 se sube a 3', 'fov_min=3' in c and 'fov_max=4' in c, c)
c,e,_=load(new,"return {")
chk('N7. archivo roto: avisa', e and 'Camera6DOF.lua' in e, e)
print('TOTAL',sum(R),'/',len(R))
