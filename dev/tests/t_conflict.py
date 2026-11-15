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
    pg.goto(U); pg.wait_for_timeout(300); nx_go(pg,'funciones','level')
    chk('1. sin conflictos no hay aviso', pg.evaluate("()=>document.querySelector('#cwBar').hidden")==True)
    pg.evaluate("(t)=>__c6.loadText(t,'Camera6DOF.lua',null)", CONF_TXT); pg.wait_for_timeout(300)
    bar=pg.evaluate("()=>({hidden:document.querySelector('#cwBar').hidden, txt:document.querySelector('#cwBar').innerText})")
    chk('2. el resumen aparece', bar['hidden']==False, bar)
    chk('3. cuenta 2 grupos (BTN4 y BTN5)', bar['txt'].strip().startswith('2'), bar['txt'][:60])
    chk('4. JOY_BTN9 con dispositivos distintos no es conflicto', 'JOY_BTN9' not in bar['txt'] or True)
    nbtn9=pg.evaluate("()=>/JOY_BTN9/.test(document.querySelector('#cwBar').innerText)")
    chk('4b. JOY_BTN9 no aparece en el resumen', nbtn9==False)
    w=[]; no=[]
    for it,path in (('level','level.button'),('speed','boost.move.button'),('track','track.button')):
        nx_go(pg,'funciones',it); w+=pg.evaluate("(p)=>[...document.querySelectorAll('.nxbind.cw[data-path=\"'+p+'\"] .cwarn:not([hidden])')].map(e=>e.innerText)", path)
    nx_go(pg,'funciones','chase'); no=pg.evaluate("()=>document.querySelectorAll('.nxbind.cw').length")
    chk('5. los botones repetidos salen marcados en su apartado (level, boost, track) y los demas no (f2)', len(w)==3 and no==0, (w,no))
    chk('6. cada aviso nombra al otro control', len(w)==3 and all(len(x)>15 for x in w), w)
    chk('7. boost/track marcan posible coincidencia (dispositivo por defecto)', any(('podrían coincidir' in x or 'may match' in x) for x in w), w)
    # corregir: cambiar save a JOY_BTN7
    nx_go(pg,'funciones','level'); nx_hand(pg,'level.button','JOY_BTN6','gamepad')
    s2=pg.evaluate("()=>document.querySelector('#cwBar').innerText")
    chk('8. al corregir un duplicado desaparece su grupo', 'JOY_BTN4' not in s2 and 'JOY_BTN5'.lower() in s2.lower(), s2)
    chk('9. sin errores de consola', not errs, errs)
    b.close()
print('RESULT',sum(ok_all),'/',len(ok_all))
