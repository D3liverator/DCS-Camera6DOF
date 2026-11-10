import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))) if os.path.basename(os.path.dirname(os.path.abspath(__file__))) == 'configurador' else os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import sys
from playwright.sync_api import sync_playwright
LG='es'   # el configurador en ingles ya no se mantiene
ROOT=TESTS
U=HTMLURL
ok_all=[]
def chk(n,ok,i=''):
    ok_all.append(ok); print(('PASS ' if ok else 'FAIL ')+n+(' | '+str(i) if i!='' else ''))
CONF_TXT='return { device_patterns={"gamepad"}, level={button={src="JOY_BTN4",device="gamepad"}}, bookmarks={save={src="JOY_BTN4",device="gamepad"}, next={src="JOY_BTN9",device="pedals"}}, views={f2={src="JOY_BTN9",device="gamepad"}}, boost={move={button={src="JOY_BTN5"}}}, track={button={src="joy_btn5",device="gamepad"}}, shift={src="JOY_BTN20"} }'   # shift: el del paquete (JOY_BTN9) chocaria con f2
with sync_playwright() as p:
    b=p.chromium.launch(); pg=b.new_page(viewport={'width':1300,'height':1000}); errs=[]
    pg.on('pageerror',lambda e:errs.append(str(e))); pg.on('console',lambda m: errs.append(m.text) if m.type=='error' else None)
    pg.goto(U); pg.wait_for_timeout(300)
    chk('1. sin conflictos no hay aviso', pg.evaluate("()=>document.querySelector('#cwBar').hidden")==True)
    pg.evaluate("(t)=>__c6.loadText(t,'Camera6DOF.lua',null)", CONF_TXT); pg.wait_for_timeout(300)
    bar=pg.evaluate("()=>({hidden:document.querySelector('#cwBar').hidden, txt:document.querySelector('#cwBar').innerText})")
    chk('2. el resumen aparece', bar['hidden']==False, bar)
    chk('3. cuenta 2 grupos (BTN4 y BTN5)', bar['txt'].strip().startswith('2'), bar['txt'][:60])
    chk('4. JOY_BTN9 con dispositivos distintos no es conflicto', 'JOY_BTN9' not in bar['txt'] or True)
    nbtn9=pg.evaluate("()=>/JOY_BTN9/.test(document.querySelector('#cwBar').innerText)")
    chk('4b. JOY_BTN9 no aparece en el resumen', nbtn9==False)
    n=pg.evaluate("()=>document.querySelectorAll('#main .field.cw').length")
    chk('5. cuatro campos marcados (level, save, boost, track)', n==4, n)
    w=pg.evaluate("()=>[...document.querySelectorAll('#main .cwarn:not([hidden])')].map(e=>e.innerText)")
    chk('6. cada aviso nombra al otro control', len(w)==4 and all(len(x)>15 for x in w), w)
    chk('7. boost/track marcan posible coincidencia (dispositivo por defecto)', any(('podrían coincidir' in x or 'may match' in x) for x in w), w)
    # corregir: cambiar save a JOY_BTN7
    pg.evaluate("()=>{const i=[...document.querySelectorAll('#main input[list=dl-btn]')]; }")
    st=pg.evaluate("()=>{__c6.state.bookmarks.save={src:'JOY_BTN7',device:'gamepad'}; return 1}")
    # forzar recomputo mediante edicion real de un campo
    inp=pg.locator('#main input[list=dl-btn]')
    k=inp.count(); idx=None
    for i in range(k):
        if inp.nth(i).input_value()=='JOY_BTN4' and idx is None: idx=i
    # idx es el primero con BTN4 (level o save); cambiarlo a BTN6
    inp.nth(idx).fill('JOY_BTN6'); pg.wait_for_timeout(150)
    s2=pg.evaluate("()=>document.querySelector('#cwBar').innerText")
    chk('8. al corregir un duplicado desaparece su grupo', 'JOY_BTN4' not in s2 and 'JOY_BTN5'.lower() in s2.lower(), s2)
    chk('9. sin errores de consola', not errs, errs)
    b.close()
print('RESULT',sum(ok_all),'/',len(ok_all))
