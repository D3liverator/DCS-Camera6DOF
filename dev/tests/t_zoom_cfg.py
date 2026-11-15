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
    nx_go(pg,'movimiento','tacto')
    sel=pg.locator('#nxDetail .field', has_text='El eje cambia el FOV real').locator('select').first
    opts=sel.locator('option').all_inner_texts()
    chk('2. opciones (v0.6.3): solo campo de vision y desactivado', len(opts)==2, opts)
    chk('3. campos fov visibles (3 numericos)', pg.locator('#nxDetail .field', has_text='Zoom').locator('input[type=number]').count()==3, pg.locator('#nxDetail .field', has_text='Zoom').locator('input[type=number]').count())
    t=pg.evaluate("()=>__c6.toLua(__c6.state)")
    chk('4. toLua zoom con fov', "zoom = { mode = 'fov', fov_min = " in t, [l for l in t.split('\n') if l.strip().startswith('zoom')])
    r=pg.evaluate("()=>[__c6.mergeConfig({zoom:{mode:'axis'}}).zoom.mode,__c6.mergeConfig({}).zoom.mode,__c6.mergeConfig({zoom:{mode:'keys'}}).zoom.mode,__c6.mergeConfig({zoom:{mode:'fov',fov_min:200,fov_max:3,fov_rate:-1}}).zoom]")
    chk('5. axis y keys (quitados en v0.6.3) -> fov; limites saneados', r[0]=='fov' and r[1]=='fov' and r[2]=='fov' and r[3]['fov_min']==5 and r[3]['fov_max']==120 and r[3]['fov_rate']==0.05, r)
    old=pg.evaluate("()=>__c6.toLua(__c6.mergeConfig({zoom:{mode:'keys',set:'cockpit',threshold:0.3,period:0.2,in_cmd:{down:5}}}))")
    chk('6. un archivo antiguo con opciones de teclas se guarda sin ellas', "zoom = { mode = 'fov'" in old and 'threshold' not in old and 'in_cmd' not in old, [l for l in old.split('\n') if 'zoom =' in l])
    chk('7. sin errores JS', not errs, errs)
    b.close()
