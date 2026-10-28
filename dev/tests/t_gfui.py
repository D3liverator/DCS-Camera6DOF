import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))) if os.path.basename(os.path.dirname(os.path.abspath(__file__))) == 'configurador' else os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
from playwright.sync_api import sync_playwright
with sync_playwright() as p:
    b=p.chromium.launch(); pg=b.new_page(viewport={'width':1280,'height':1000}); errs=[]
    pg.on('pageerror',lambda e:errs.append(str(e)))
    pg.goto(HTMLURL)
    pg.locator('text=Botones').first.click(); pg.wait_for_timeout(300)
    el=pg.locator('text=Encuadre de grupo (con seguimiento)').first
    el.scroll_into_view_if_needed(); pg.wait_for_timeout(200)
    print('grupo visible', el.count())
    inp=pg.locator('.field', has_text='Tamaño máximo del grupo').locator('input[type=number]').first
    print('valor fit', inp.input_value())
    inp.fill('60'); inp.dispatch_event('input')
    pg.locator('.field', has_text='Siempre con el seguimiento').nth(1).locator('input').first.check()
    lua=pg.evaluate("()=>__c6.toLua(__c6.state)")
    print([l for l in lua.split('\n') if 'group_fit' in l or 'autozoom =' in l])
    box=el.bounding_box(); pg.screenshot(path='gf.png', clip={'x':0,'y':max(0,box['y']-40),'width':1280,'height':520})
    print('errores', errs)
    b.close()
