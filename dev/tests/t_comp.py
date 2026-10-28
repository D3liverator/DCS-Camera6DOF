import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))) if os.path.basename(os.path.dirname(os.path.abspath(__file__))) == 'configurador' else os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
from playwright.sync_api import sync_playwright
H=HTMLURL
user=open('/mnt/user-data/attachments/cfea6f39-1481-577a-88fd-f6c67662dcf3/bb627692-Camera6DOF.lua',encoding='utf-8').read()
with sync_playwright() as p:
    b=p.chromium.launch(); pg=b.new_page(viewport={'width':1300,'height':1000}); errs=[]
    pg.on('pageerror',lambda e:errs.append(str(e)))
    pg.goto(H); pg.wait_for_timeout(300)
    pg.evaluate("(t)=>__c6.loadText(t,'Camera6DOF.lua',null)", user); pg.wait_for_timeout(300)
    print('estado compensate:', pg.evaluate("()=>__c6.state.track.compensate"))
    pg.locator('text=Botones').first.click(); pg.wait_for_timeout(300)
    loc=pg.locator('.f', has_text='Compensación del retraso')
    print('filas:', loc.count(), 'visible:', loc.first.is_visible() if loc.count() else None)
    if loc.count():
        loc.first.scroll_into_view_if_needed(); pg.screenshot(path='/tmp/w37/comp.png')
    print([l for l in pg.evaluate("()=>__c6.toLua(__c6.state)").split('\n') if 'track =' in l])
    print('errores', errs)
    b.close()
