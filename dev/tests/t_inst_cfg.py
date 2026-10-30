import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))) if os.path.basename(os.path.dirname(os.path.abspath(__file__))) == 'configurador' else os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import sys
from playwright.sync_api import sync_playwright
LG='es'   # el configurador en ingles ya no se mantiene
ROOT=TESTS
U=HTMLURL
ok_all=[]
def chk(n,ok,i=''):
    ok_all.append(ok); print(('PASS ' if ok else 'FAIL ')+n+(' | '+str(i) if i!='' else ''))
with sync_playwright() as p:
    b=p.chromium.launch(); pg=b.new_page(viewport={'width':1300,'height':1000}); errs=[]
    pg.on('pageerror',lambda e:errs.append(str(e))); pg.on('console',lambda m: errs.append(m.text) if m.type=='error' else None)
    pg.goto(U); pg.wait_for_timeout(300)
    d=pg.evaluate("()=>__c6.toLua(__c6.mergeConfig(__c6.parseLua('return {}')))")
    di=[l for l in pg.evaluate("()=>__c6.toLua(__c6.DEFAULTS)").split('\n') if l.strip().startswith('instance =')]
    chk('1. por defecto: instance = los DEFAULTS', di and di[0] in d, [l for l in d.split('\n') if 'instance' in l])
    rt=pg.evaluate("""()=>{const t=__c6.toLua(__c6.mergeConfig(__c6.parseLua('return { instance={ switch={src="JOY_BTN3",device="gamepad"} } }'))); const c=__c6.mergeConfig(__c6.parseLua(t)); return [t, c.instance.switch]}""")
    chk('2. ida y vuelta conserva el boton', rt[1]=={'src':'JOY_BTN3','device':'gamepad'} and 'JOY_BTN3' in rt[0], rt[1])
    bad=pg.evaluate("""()=>{const c=__c6.mergeConfig(__c6.parseLua('return { instance={ switch=7 } }')); return JSON.stringify(c.instance)}""")
    chk('3. instance.switch invalido se descarta', bad=='{}', bad)
    inp=pg.locator('input[aria-label*="instance"], input[aria-label*="instancia"]')
    txt=pg.locator('#sec-botones').inner_text() if pg.locator('#sec-botones').count() else ''
    chk('4. la seccion de botones muestra el grupo nuevo', ('Varias instancias' in txt) or ('Several DCS instances' in txt), txt[-200:])
    inputs=pg.locator('#sec-botones input[placeholder*="botón"], #sec-botones input[placeholder*="button"]')
    n=inputs.count(); last=inputs.nth(n-1)
    last.fill('JOY_BTN9'); pg.wait_for_timeout(100)
    chk('5. editar el campo actualiza el estado', pg.evaluate("()=>JSON.stringify(__c6.state.instance)").find('JOY_BTN9')>0, pg.evaluate("()=>JSON.stringify(__c6.state.instance)"))
    last.fill(''); pg.wait_for_timeout(100)
    chk('6. vaciarlo lo quita', pg.evaluate("()=>JSON.stringify(__c6.state.instance)")=='{}', pg.evaluate("()=>JSON.stringify(__c6.state.instance)"))
    r=pg.evaluate("""()=>{const m=__c6.mergeConfig; const p=__c6.parseLua; const a=m(p('return { instance={ autostart=true } }')).instance.autostart; const b=m(p('return { instance={ autostart="si" } }')).instance.autostart; const t=__c6.toLua(m(p('return { instance={ switch={src="JOY_BTN3"}, autostart=true } }'))).match(/instance = [^\\n]*/)[0]; return [a,b,t]}""")
    chk('8. autostart: true se conserva, otro valor se descarta, se escribe', r[0]==True and r[1] is None and 'autostart = true' in r[2], r)
    cb=pg.locator('#sec-botones [role=switch], #sec-botones input[type=checkbox]')
    chk('9. hay un interruptor en la seccion (autostart)', pg.evaluate("()=>JSON.stringify(__c6.state.instance)")!='' and cb.count()>=1, cb.count())
    chk('7. sin errores de consola', not errs, errs)
    b.close()
print('RESULT',sum(ok_all),'/',len(ok_all))
