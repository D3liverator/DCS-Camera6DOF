import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))) if os.path.basename(os.path.dirname(os.path.abspath(__file__))) == 'configurador' else os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import sys
from playwright.sync_api import sync_playwright
LG='es'   # el configurador en ingles ya no se mantiene
ROOT=TESTS
U=HTMLURL
def chk(n,ok,i=''): print(('PASS ' if ok else 'FAIL ')+n+(' | '+str(i) if i!='' else ''))
with sync_playwright() as p:
    b=p.chromium.launch(); pg=b.new_page(viewport={'width':1300,'height':1000}); errs=[]
    pg.on('pageerror',lambda e:errs.append(str(e)))
    pg.goto(U); pg.wait_for_timeout(300)
    chk('1. defecto fov', pg.evaluate("()=>__c6.state.zoom.mode")=='fov')
    sel=pg.locator('#sec-zoom select').first
    opts=sel.locator('option').all_inner_texts()
    chk('2. opciones: fov/auto/keys/off, sin eje', len(opts)==4 and not any(('nalog' in o) for o in opts), opts)
    chk('3. campos fov visibles (3 numericos)', pg.locator('#sec-zoom input[type=number]').count()>=3, pg.locator('#sec-zoom input[type=number]').count())
    t=pg.evaluate("()=>__c6.toLua(__c6.state)")
    chk('4. toLua zoom con fov', "zoom = { mode = 'fov', fov_min = 5, fov_max = 120, fov_rate = 1" in t, [l for l in t.split('\n') if l.strip().startswith('zoom')])
    r=pg.evaluate("()=>[__c6.mergeConfig({zoom:{mode:'axis'}}).zoom.mode,__c6.mergeConfig({}).zoom.mode,__c6.mergeConfig({zoom:{mode:'keys'}}).zoom.mode,__c6.mergeConfig({zoom:{mode:'fov',fov_min:200,fov_max:3,fov_rate:-1}}).zoom]")
    chk('5. axis -> fov; keys se conserva; limites saneados', r[0]=='fov' and r[1]=='fov' and r[2]=='keys' and r[3]['fov_min']==5 and r[3]['fov_max']==120 and r[3]['fov_rate']==0.05, r)
    sel.select_option('keys'); pg.wait_for_timeout(150)
    chk('6. keys muestra periodo y no fov', pg.locator('#sec-zoom input[type=number]').count()>=2 and not pg.evaluate("()=>/fov_rate/.test(document.querySelector('#sec-zoom').innerHTML)"))
    chk('7. sin errores JS', not errs, errs)
    b.close()
