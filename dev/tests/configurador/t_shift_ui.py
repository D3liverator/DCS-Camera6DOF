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
    pg.wait_for_timeout(300); nx_go(pg, 'movimiento', 'ejes')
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
    box = lambda path: pg.locator('.nxbind[data-path="%s"] label.nxopt' % path, has_text='Con modificador').locator('input')
    ax = (box('axes.zoom').is_checked(), box('axes.pan').is_checked())
    nx_go(pg, 'funciones', 'level'); lv = box('level.button').is_checked()
    chk('U5. casilla «Con modificador» en ejes y botones: marcada solo donde toca', ax == (True, False) and lv is False, (ax, lv))
    nx_go(pg, 'funciones', 'track')
    chk('U6. la casilla del seguimiento sale marcada', box('track.button').is_checked())
    box('track.button').uncheck(); pg.wait_for_timeout(100)
    chk('U7. desmarcarla quita shift del boton', pg.evaluate("()=>__c6.state.track.button.shift") is None)
    chk('sin errores JS', not errs, errs)
    b.close()
print('TOTAL', sum(res), '/', len(res))
