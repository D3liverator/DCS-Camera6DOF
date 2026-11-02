import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); from c6dpaths import *
from playwright.sync_api import sync_playwright
res = []
def chk(n, ok, i=''):
    res.append(ok); print(('PASS ' if ok else 'FAIL ') + n + (' | ' + str(i)[:400] if i != '' and not ok else ''))
CFG = """return { device_patterns = { 'Controller' }, shift = { src = 'JOY_BTN8' }, cockpit_release = true,
  axes = { pan = { src = 'JOY_RX' }, zoom = { src = 'JOY_RX', shift = true } },
  level = { button = { src = 'JOY_BTN7' }, toggle = true }, track = { button = { src = 'JOY_BTN7', shift = true }, toggle = true } }"""
with sync_playwright() as p:
    b = p.chromium.launch(); pg = b.new_page(viewport={'width': 1300, 'height': 1000}); errs = []
    pg.on('pageerror', lambda e: errs.append(str(e)))
    pg.goto(HTMLURL)
    pg.evaluate("(t)=>__c6.loadText(t, 'Camera6DOF.lua')", CFG)
    pg.wait_for_timeout(300)
    st = pg.evaluate("()=>__c6.state")
    chk('U1. abre shift, cockpit_release y las combinaciones', st.get('shift') == {'src': 'JOY_BTN8'} and st.get('cockpit_release') is True
        and st['track']['button'].get('shift') is True and st['axes']['zoom'].get('shift') is True, st)
    lua = pg.evaluate("()=>__c6.toLua(__c6.state)")
    chk('U2. toLua escribe shift, cockpit_release y shift = true en boton y eje',
        "shift = { src = 'JOY_BTN8' }," in lua and 'cockpit_release = true' in lua and "button = { src = 'JOY_BTN7', shift = true }" in lua
        and "zoom = { src = 'JOY_RX', invert = false, shift = true }" in lua, lua)
    bar = pg.evaluate("()=>{ const b=document.querySelector('#cwBar'); return b ? (b.hidden ? '' : b.textContent) : 'sin barra' }")
    chk('U3. boton o eje con y sin shift no es un conflicto', bar == '', bar)
    pg.evaluate("()=>{ __c6.state.sticky.button = { src:'JOY_BTN8' }; }")
    pg.evaluate("(t)=>__c6.loadText(__c6.toLua(__c6.state), 'Camera6DOF.lua')", None)
    pg.wait_for_timeout(300)
    bar = pg.evaluate("()=>{ const b=document.querySelector('#cwBar'); return b ? (b.hidden ? '' : b.textContent) : '' }")
    chk('U4. el boton shift usado en otra funcion si es un conflicto', 'JOY_BTN8' in bar, bar)
    pg.evaluate("(t)=>__c6.loadText(t, 'Camera6DOF.lua')", CFG); pg.wait_for_timeout(200)
    boxes = pg.locator('label.shk input[type=checkbox]')
    chk('U5. casillas «+ shift» en los botones', boxes.count() >= 10, boxes.count())
    lv = pg.locator('input[aria-label="Botón: solo con el botón shift"]').first
    n = pg.evaluate("()=>[...document.querySelectorAll('label.shk input')].findIndex(x => x.checked)")
    chk('U6. la casilla del seguimiento sale marcada', n >= 0, n)
    pg.evaluate("()=>{ const xs=[...document.querySelectorAll('label.shk input')]; const i=xs.findIndex(x => x.checked); xs[i].checked=false; xs[i].dispatchEvent(new Event('change')); }")
    chk('U7. desmarcarla quita shift del boton', pg.evaluate("()=>__c6.state.track.button.shift") is None)
    chk('sin errores JS', not errs, errs)
    b.close()
print('TOTAL', sum(res), '/', len(res))
