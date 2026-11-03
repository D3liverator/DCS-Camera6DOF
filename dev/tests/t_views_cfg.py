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
    dv=[l for l in pg.evaluate("()=>__c6.toLua(__c6.DEFAULTS)").split('\n') if l.strip().startswith('views =')]
    chk('1. por defecto views = los DEFAULTS', dv and dv[0] in d, dv)
    src='return { views={ f2={src="JOY_BTN1",device="gamepad"}, next_aircraft={src="JOY_BTN5"}, aircraft_gap=0.5, codes={ free=1234, aircraft_next=7, bogus=5, f2=-1 } } }'   # v0.10.0: aircraft_gap y los codigos de F2 se quitan
    r=pg.evaluate("(s)=>{const t=__c6.toLua(__c6.mergeConfig(__c6.parseLua(s))); const c=__c6.mergeConfig(__c6.parseLua(t)); return [t.match(/views = [^\\n]*/)[0], c.views]}", src)
    v=r[1]
    chk('2. ida y vuelta', v['f2']['src']=='JOY_BTN1' and v['next_aircraft']['src']=='JOY_BTN5' and 'aircraft_gap' not in v and v['codes']=={'free':1234}, r)
    bad=pg.evaluate("()=>JSON.stringify(__c6.mergeConfig(__c6.parseLua('return { views={ f2=7, aircraft_gap=\"x\", codes=5 } }')).views)")
    chk('3. valores invalidos se descartan', '"f2"' not in bad and 'codes' not in bad and '"x"' not in bad, bad)
    txt=pg.locator('#sec-botones').inner_text()
    chk('4. la seccion muestra el grupo', ('Vistas y cambio de avión' in txt) or ('Views and aircraft change' in txt), txt[-300:])
    inputs=pg.locator('#sec-botones input[placeholder*="botón"], #sec-botones input[placeholder*="button"]')
    n=inputs.count()
    chk('5. hay 5 campos de boton mas que antes', n>=11, n)
    # editar el primer campo del grupo (f2)
    idx=pg.evaluate("()=>[...document.querySelectorAll('#sec-botones .grp')].findIndex(g=>/F2/.test(g.innerText)&&/Ctrl/.test(g.innerText))")
    grp=pg.locator('#sec-botones .grp').nth(idx)
    f=grp.locator('input[placeholder*="botón"], input[placeholder*="button"]').first
    f.fill('JOY_BTN9'); pg.wait_for_timeout(100)
    st=pg.evaluate("()=>JSON.stringify(__c6.state.views)")
    chk('6. editar actualiza el estado', 'JOY_BTN9' in st, st)
    f.fill(''); pg.wait_for_timeout(100)
    chk('7. vaciar lo quita', '"f2"' not in pg.evaluate("()=>JSON.stringify(__c6.state.views)"))
    t=pg.evaluate("()=>__c6.toLua(__c6.mergeConfig(__c6.parseLua('return { track={ button={src=\"JOY_BTN2\"}, radius=500, rate=99999, smoothing=\"x\" } }'))).match(/track = [^\\n]*/)[0]")
    chk('9. track ida y vuelta y limites', "JOY_BTN2" in t and "radius = 500" in t and "rate = 720" in t and "smoothing = 0.25" in t, t)
    txt2=pg.locator('#sec-botones').inner_text()
    chk('10. aparece el grupo de seguimiento', ('Seguimiento de objetivo' in txt2) or ('Target tracking' in txt2))
    chk('8. sin errores de consola', not errs, errs)
    b.close()
print('RESULT',sum(ok_all),'/',len(ok_all))
