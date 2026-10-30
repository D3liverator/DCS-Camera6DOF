import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))) if os.path.basename(os.path.dirname(os.path.abspath(__file__))) == 'configurador' else os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
from playwright.sync_api import sync_playwright
R=[]
def chk(n,ok,i=''): R.append(ok); print(('PASS ' if ok else 'FAIL ')+n+(' | '+str(i) if i!='' else ''))
with sync_playwright() as p:
    b=p.chromium.launch(); pg=b.new_page(viewport={'width':1300,'height':1000}); errs=[]
    pg.on('pageerror',lambda e:errs.append(str(e)))
    pg.goto(HTMLURL)
    m=lambda t: pg.evaluate("(t)=>__c6.mergeConfig(__c6.parseLua(t)).zoom",t)
    chk('fov_min 1 -> 3', m("return { zoom = { fov_min = 1 } }")['fov_min']==3)
    chk('fov_min 0.1 -> 3', m("return { zoom = { fov_min = 0.1 } }")['fov_min']==3)
    chk('fov_min 4.5 se respeta', m("return { zoom = { fov_min = 4.5 } }")['fov_min']==4.5)
    chk('defecto = DEFAULTS (>= 3)', pg.evaluate("()=>__c6.state.zoom.fov_min===__c6.DEFAULTS.zoom.fov_min && __c6.DEFAULTS.zoom.fov_min>=3"))
    pg.locator('text=Zoom').first.click()
    inp=pg.locator('.field', has_text='FOV mínimo').locator('input[type=number]').first
    chk('campo FOV min con min=3', inp.get_attribute('min')=='3', inp.get_attribute('min'))
    chk('texto nuevo', pg.locator('text=3° es el mínimo que permite DCS').count()>=1)
    chk('sin errores JS', not errs, errs)
    b.close()
print('TOTAL', sum(R), '/', len(R))
