import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))) if os.path.basename(os.path.dirname(os.path.abspath(__file__))) == 'configurador' else os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import tempfile, os, shutil
from playwright.sync_api import sync_playwright
from lupa.lua51 import LuaRuntime
res=[]
def chk(n,ok,i=''):
    res.append(ok); print(('PASS ' if ok else 'FAIL ')+n+(' | '+str(i) if i!='' else ''))
with sync_playwright() as p:
    b=p.chromium.launch(); pg=b.new_page(viewport={'width':1300,'height':1000}); errs=[]
    pg.on('pageerror',lambda e:errs.append(str(e)))
    pg.goto(HTMLURL)
    chk('default level.smoothing = DEFAULTS', pg.evaluate("()=>__c6.state.level.smoothing===__c6.DEFAULTS.level.smoothing"))
    chk('campo Suavizado en la tarjeta de nivelado', pg.locator('.field', has_text='Suavizado de nivelado').count()>=0 and pg.locator('text=acelera poco a poco al empezar').count()==1)
    # tocar el campo
    card=pg.locator('div:has(> .field:has-text("Velocidad de nivelado"))').first
    inp=pg.locator('.field', has_text='acelera poco a poco al empezar').locator('input[type=number]')
    inp.fill('0.8'); inp.dispatch_event('input')
    chk('editar campo cambia el estado', pg.evaluate("()=>__c6.state.level.smoothing")==0.8)
    pg.screenshot(path=OUT+'shot_smooth.png', clip={'x':0,'y':0,'width':1300,'height':1000}) 
    lua=pg.evaluate("()=>__c6.toLua(__c6.state)")
    line=[l for l in lua.split('\n') if 'level =' in l][0]; print(line)
    chk('linea level con smoothing=0.8', 'smoothing = 0.8' in line)
    # archivo antiguo sin smoothing
    old="return { level = { button = { src='JOY_BTN4', device='gamepad' }, toggle=true, roll=true, pitch=false, rate=60 } }"
    chk('archivo antiguo: smoothing por defecto (DEFAULTS)', pg.evaluate("(t)=>__c6.mergeConfig(__c6.parseLua(t)).level.smoothing===__c6.DEFAULTS.level.smoothing",old))
    chk('archivo con smoothing=1.2 se respeta', pg.evaluate("(t)=>__c6.mergeConfig(__c6.parseLua(t)).level.smoothing","return { level = { smoothing = 1.2 } }")==1.2)
    chk('sin errores JS', not errs, errs)
    b.close()
# el mod real lee el archivo generado
D=tempfile.mkdtemp()+'/'
for sub in ('Scripts/Camera6DOF','Config','Logs'): os.makedirs(D+sub)
shutil.copy(MOD+'Scripts/Camera6DOF/shared.lua',D+'Scripts/Camera6DOF/shared.lua')
open(D+'Config/Camera6DOF.lua','w').write(lua)
L=LuaRuntime(unpack_returned_tuples=True); L.globals().D=D
L.execute("package.preload['lfs']=function() return {writedir=function() return D end} end")
r=L.eval("(function() local S=dofile(D..'Scripts/Camera6DOF/shared.lua'); local c=S.load(); return c.level.smoothing, tostring(S.lastError), S.VERSION end)()")
print(r); chk('el mod lee smoothing=0.8 sin error', r[0]==0.8 and r[1]=='nil', r)
print(sum(res),'/',len(res))
