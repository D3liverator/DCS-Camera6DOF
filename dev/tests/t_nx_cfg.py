# v0.28.0: configurador por apartados (es/Camera6DOF-Configurador.html): estructura por apartados, asignar ejes y botones moviendolos
# (mandos del navegador simulados; el nombre del mando sale de la lista de DCS), boton modificador, resumen, y que al cargar un
# archivo no reaparezcan ejes ni botones que no tiene.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import json
from playwright.sync_api import sync_playwright
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
PAGE = NXHTML
res = []
def chk(n, ok, i=''):
    res.append(ok); print(('PASS ' if ok else 'FAIL ') + n + (' | ' + str(i)[:300] if i != '' else ''))
CFG = open(FIX + 'cfg_usuario.lua', encoding='utf-8').read()      # una configuracion con ejes, modificador y botones (la del paquete va sin ellos)
INIT = '''
window.__pads = [];
navigator.getGamepads = () => window.__pads;
window.__mkpad = (id, mapping, na, nb) => ({ id, mapping, axes: Array(na).fill(0), buttons: Array.from({ length: nb }, () => ({ pressed: false, value: 0 })) });
'''
DEVS = [{'name': 'Controller (8BitDo Ultimate 3C+ Wireless Controller)', 'axes': ['JOY_X', 'JOY_Y', 'JOY_Z', 'JOY_RX', 'JOY_RY'], 'btns': ['JOY_BTN1']},
        {'name': 'Saitek Pro Flight Rudder Pedals', 'axes': ['JOY_X', 'JOY_Y', 'JOY_RZ'], 'btns': []},
        {'name': '3Dconnexion KMJ Emulator', 'axes': ['JOY_X', 'JOY_Y', 'JOY_Z', 'JOY_RX', 'JOY_RY', 'JOY_RZ'], 'btns': ['JOY_BTN1']}]
with sync_playwright() as pw:
    b = pw.chromium.launch(); p = b.new_page(viewport={'width': 1320, 'height': 900})
    errs = []
    p.on('pageerror', lambda e: errs.append(str(e))); p.on('console', lambda m: errs.append(m.text) if m.type == 'error' else None)
    p.add_init_script(INIT)
    p.goto('file://' + PAGE + '?lang=es'); p.wait_for_timeout(400)
    st = lambda: p.evaluate('JSON.parse(JSON.stringify(window.__c6.state))')
    s0 = st()
    chk('N1. arranca en «Primeros pasos», sin ejes ni botones de ejemplo', p.locator('.nxsteps li').count() == 4 and s0['axes'] == {} and s0['device_patterns'] == [] and 'button' not in s0['track'] and 'shift' not in s0, (s0['axes'], s0['device_patterns']))
    # todos los apartados y todas sus entradas se pintan sin errores
    n = 0
    for v in ['movimiento', 'funciones', 'marcadores', 'dcs', 'resumen', 'avanzado', 'inicio']:
        p.click('#tab-' + v); p.wait_for_timeout(60)
        for i in range(p.locator('.nxrail button').count()):
            p.locator('.nxrail button').nth(i).click(); p.wait_for_timeout(30); n += 1
            for d in p.locator('details.nxmore > summary').all(): d.click()
    chk('N2. los 7 apartados y sus %d entradas se pintan sin errores' % n, not errs and n >= 25, errs[:3])
    # cargar la configuracion del paquete: los ejes y botones del archivo, y nada mas
    p.evaluate('t => window.__c6.loadText(t, "Camera6DOF.lua", null)', CFG); p.wait_for_timeout(100)
    s1 = st()
    chk('N3. carga un Camera6DOF.lua con todo asignado: sus ejes, su modificador y sus botones', s1['axes']['forward']['src'] == 'JOY_Y' and s1['axes']['up'].get('shift') is True and s1['shift']['src'] == 'JOY_BTN9' and s1['track']['button']['src'] == 'JOY_BTN3', s1['axes'])
    p.evaluate('window.__c6.loadText("return { axes = { forward = { src = \\"JOY_Y\\" } }, track = { radius = 200 } }", "x.lua", null)'); p.wait_for_timeout(100)
    s2 = st()
    chk('N4. un archivo sin un eje o sin un boton no los recupera de ningun valor por defecto', list(s2['axes'].keys()) == ['forward'] and 'button' not in s2['track'] and s2['track']['radius'] == 200 and 'shift' not in s2, (s2['axes'], s2['track'].get('button')))
    p.evaluate('t => window.__c6.loadText(t, "Camera6DOF.lua", null)', CFG); p.wait_for_timeout(100)
    # mandos: uno tipo Xbox, unos pedales (por su nombre) y uno sin nombre (por eliminacion)
    p.evaluate('d => window.__c6.setDevs(d)', DEVS)
    p.evaluate('''() => { window.__pads = [ __mkpad('Unknown Gamepad (Vendor: 256f Product: c635)', '', 10, 16), __mkpad('Saitek Pro Flight Rudder Pedals (Vendor: 06a3 Product: 0763)', '', 6, 0),
        __mkpad('Controlador de Xbox 360 para Windows (STANDARD GAMEPAD)', 'standard', 4, 17) ]; }''')
    p.wait_for_timeout(150)
    bar = p.inner_text('#padBar')
    chk('N5. empareja los mandos del navegador con los de DCS (tipo Xbox, por nombre y por eliminacion)', '3Dconnexion KMJ Emulator' in bar and 'Saitek Pro Flight Rudder Pedals' in bar and 'Controller (8BitDo' in bar and 'sin emparejar' not in bar, bar)
    def assign(view, item, path, move):
        p.click('#tab-' + view); p.wait_for_timeout(40)
        p.click('.nxrail button[data-item="%s"]' % item); p.wait_for_timeout(40)
        p.click('.nxbind[data-path="%s"] .nxact .btn >> nth=0' % path); p.wait_for_timeout(60)
        p.evaluate(move); p.wait_for_timeout(120)
        p.evaluate('() => { for (const g of window.__pads) { g.axes.fill(0); g.buttons.forEach(b => { b.pressed = false; b.value = 0; }); } }'); p.wait_for_timeout(60)
    assign('movimiento', 'ejes', 'axes.roll', '() => { window.__pads[1].axes[5] = 0.9; }')
    r = st()['axes']['roll']
    chk('N6. asignar moviendo los pedales: JOY_RZ con el nombre del mando de DCS', r['src'] == 'JOY_RZ' and r.get('device') == 'Saitek Pro Flight Rudder Pedals' and r.get('invert') is False, r)
    assign('movimiento', 'ejes', 'axes.forward', '() => { window.__pads[2].axes[1] = -1; }')
    f = st()['axes']['forward']
    chk('N7. palanca del mando tipo Xbox hacia delante: JOY_Y invertido, sin mando propio (es el de por defecto)', f['src'] == 'JOY_Y' and f.get('invert') is True and 'device' not in f and 'shift' not in f, f)
    assign('movimiento', 'ejes', 'axes.up', '() => { const g = window.__pads[2]; g.buttons[10].pressed = true; g.buttons[10].value = 1; g.buttons[6].value = 1; g.buttons[6].pressed = true; }')
    u = st()['axes']['up']
    chk('N8. con el modificador pulsado al mover (gatillo = JOY_Z): queda «con modificador»', u['src'] == 'JOY_Z' and u.get('shift') is True, u)
    assign('movimiento', 'ejes', 'axes.right', '() => { window.__pads[0].axes[0] = 0.8; }')
    k = st()['axes']['right']
    chk('N9. el mando sin nombre en el navegador toma el nombre que le queda en DCS', k['src'] == 'JOY_X' and k.get('device') == '3Dconnexion KMJ Emulator', k)
    assign('funciones', 'shake', 'shake.button', '() => { const g = window.__pads[2]; g.buttons[3].pressed = true; g.buttons[3].value = 1; }')
    sb = st()['shake'].get('button')
    chk('N10. asignar un boton pulsandolo (boton 3 del mando tipo Xbox = JOY_BTN4)', sb == {'src': 'JOY_BTN4'}, sb)
    assign('marcadores', 'libre', 'bookmarks.save', '() => { const g = window.__pads[2]; g.buttons[12].pressed = true; g.buttons[12].value = 1; }')
    chk('N11. los botones de los marcadores se asignan en Marcadores (cruceta arriba = JOY_BTN_POV1_U)', st()['bookmarks'].get('save') == {'src': 'JOY_BTN_POV1_U'}, st()['bookmarks'].get('save'))
    # quitar e invertir
    p.click('#tab-movimiento'); p.click('.nxrail button[data-item="ejes"]'); p.wait_for_timeout(40)
    p.click('.nxbind[data-path="axes.roll"] .nxopt >> nth=0'); p.wait_for_timeout(60)
    p.click('.nxbind[data-path="axes.pan"] >> text=Quitar'); p.wait_for_timeout(60)
    s3 = st()
    chk('N12. «Invertir» y «Quitar» en la fila del eje', s3['axes']['roll']['invert'] is True and 'pan' not in s3['axes'], s3['axes'].get('roll'))
    # a mano
    p.click('.nxbind[data-path="axes.pan"] >> text=A mano'); p.wait_for_timeout(60)
    p.fill('.nxbind[data-path="axes.pan"] .nxman input >> nth=0', 'JOY_RX'); p.wait_for_timeout(60)
    chk('N13. asignar a mano (sin mando que el navegador vea)', st()['axes'].get('pan', {}).get('src') == 'JOY_RX', st()['axes'].get('pan'))
    # resumen
    p.click('#tab-resumen'); p.wait_for_timeout(80); p.locator('.nxrail button').first.click(); p.wait_for_timeout(60)
    rail = p.inner_text('.nxrail'); txt = p.inner_text('#nxDetail')
    chk('N14. resumen: una entrada por mando y la tabla normal / con modificador', 'Mando por defecto' in rail and 'Saitek Pro Flight Rudder Pedals' in rail and '3Dconnexion KMJ Emulator' in rail and 'Sin botón' in rail
        and 'JOY_Z' in txt and 'Subir / bajar' in txt and 'Con modificador' in txt and 'Seguimiento fijo' in txt, rail.replace('\n', ' | '))
    p.click('#nxDetail a >> text=Seguimiento fijo'); p.wait_for_timeout(80)
    chk('N15. cada funcion del resumen lleva a donde se configura', p.inner_text('#nxDetail h3.nxt') == 'Seguimiento' and p.get_attribute('#tab-funciones', 'aria-selected') == 'true', p.inner_text('#nxDetail h3.nxt'))
    # v0.31.0: botones para Touch Portal (Funciones), con el modificador
    p.click('.nxrail button[data-item="tp"]'); p.wait_for_timeout(60)
    nb = p.locator('#nxDetail .nxbind').count()
    p.click('.nxbind[data-path="tp_buttons.b3"] >> text=A mano'); p.wait_for_timeout(60)
    p.fill('.nxbind[data-path="tp_buttons.b3"] .nxman input >> nth=0', 'JOY_BTN7'); p.keyboard.press('Tab'); p.wait_for_timeout(100)
    p.locator('.nxbind[data-path="tp_buttons.b3"] label.nxopt:has-text("Con modificador")').click(); p.wait_for_timeout(60)
    chk('N15b. Funciones: «Botones para Touch Portal» con 8 casillas; el 3 con el modificador', nb == 8 and st()['tp_buttons'].get('b3') == {'src': 'JOY_BTN7', 'shift': True}
        and "tp_buttons = { b3 = { src = 'JOY_BTN7', shift = true } }" in p.evaluate('window.__c6.toLua(window.__c6.state)'), (nb, st()['tp_buttons']))
    # el Lua que se guardaria: lo lee el propio analizador y coincide
    lua = p.evaluate('window.__c6.toLua(window.__c6.state)')
    back = p.evaluate('t => JSON.parse(JSON.stringify(window.__c6.mergeConfig(window.__c6.parseLua(t))))', lua)
    lua2 = p.evaluate('t => window.__c6.toLua(window.__c6.mergeConfig(window.__c6.parseLua(t)))', lua)
    chk('N16. lo que se guarda se vuelve a leer igual (y lleva el mando de los pedales por su nombre de DCS)', lua2 == lua and back['axes']['roll'] == st()['axes']['roll'] and back['shake'] == st()['shake'] and back.get('shift') == st().get('shift')
        and "device = 'Saitek Pro Flight Rudder Pedals'" in lua and 'pan = { src = ' in lua, [l for l in lua.split('\n') if 'roll' in l or 'pan =' in l])
    # primeros pasos: elegir el mando principal
    p.click('#tab-inicio'); p.wait_for_timeout(40); p.click('.nxsteps li >> nth=1'); p.wait_for_timeout(60)
    p.click('.nxdev >> text=3Dconnexion KMJ Emulator'); p.wait_for_timeout(80)
    chk('N17. primeros pasos: el mando principal pasa a ser el de por defecto', st()['device_patterns'] == ['3Dconnexion KMJ Emulator'], st()['device_patterns'])
    p.click('.nxsteps li >> nth=2'); p.wait_for_timeout(60)
    chk('N18. ... y el paso de los ejes tiene las siete filas con su indicacion', p.locator('.nxcard .nxbind').count() == 7 and 'empuja hacia delante' in p.inner_text('.nxcard'), p.locator('.nxcard .nxbind').count())
    chk('N19. sin errores en la consola en toda la prueba', not errs, errs[:3])
    b.close()
sys.exit(0 if all(res) else 1)
