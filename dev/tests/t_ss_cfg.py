import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))) if os.path.basename(os.path.dirname(os.path.abspath(__file__))) == 'configurador' else os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import sys, tempfile, os, shutil
from playwright.sync_api import sync_playwright
from lupa.lua51 import LuaRuntime
B=TESTS
res=[]
def chk(n,ok,i=''): res.append(ok); print(('PASS ' if ok else 'FAIL ')+n+(' | '+str(i) if i!='' else ''))
for lang,f in (('es',HTML),):
  with sync_playwright() as p:
    b=p.chromium.launch(); pg=b.new_page(viewport={'width':1280,'height':900})
    errs=[]; pg.on('pageerror',lambda e:errs.append(str(e)))
    pg.goto('file://'+f+'?lang=es')
    pg.evaluate("""()=>{const s=__c6.state; s.speed_step.move.up={src:'JOY_BTN_POV1_U',device:'gamepad'}; s.speed_step.move.down={src:'JOY_BTN_POV1_D'}; s.speed_step.turn.step=1.5; s.speed_step.turn.up={src:'JOY_BTN7'};}""")
    lua=pg.evaluate("()=>__c6.toLua(__c6.state)")
    back=pg.evaluate("(t)=>{const c=__c6.mergeConfig(__c6.parseLua(t)); return c.speed_step}",lua)
    chk(lang+' ida y vuelta speed_step', back['move']['up']['src']=='JOY_BTN_POV1_U' and back['move']['down']['src']=='JOY_BTN_POV1_D' and back['turn']['step']==1.5 and back['turn']['up']['src']=='JOY_BTN7', back)
    # UI: escribir en el campo del boton
    pg.evaluate("()=>__c6.render()"); nx_go(pg,'funciones','speed')
    inp=pg.locator('#nxDetail .nxbind')
    chk(lang+' los seis botones de velocidad, con lo asignado', inp.count()==6 and 'POV1_U' in pg.locator('.nxbind[data-path="speed_step.move.up"]').inner_text(), inp.count())
    pg.screenshot(path=OUT+f'ss_{lang}.png',full_page=False)
    # el mod lo lee
    d=tempfile.mkdtemp(); os.makedirs(d+'/Config'); open(d+'/Config/Camera6DOF.lua','w').write(lua)
    R=LuaRuntime(unpack_returned_tuples=True); R.globals().DIR=d+'/'
    R.execute("package.loaded.lfs={writedir=function() return DIR end}; log={write=function() end,INFO=1,ERROR=2,WARNING=3}")
    S=R.eval("(function() local f=loadfile('"+MOD+"Scripts/Camera6DOF/shared.lua'); return f() end)()")
    cfg=S.load()
    chk(lang+' el mod lee speed_step', cfg.speed_step.move.up.src=='JOY_BTN_POV1_U' and abs(cfg.speed_step.turn.step-1.5)<1e-9 and cfg.speed_step.move.down.src=='JOY_BTN_POV1_D', (cfg.speed_step.move.up.src,cfg.speed_step.turn.step, S.lastError))
    chk(lang+' sin errores JS', not errs, errs)
    b.close()
print(sum(res),'/',len(res))
