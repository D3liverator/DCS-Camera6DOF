# Configurador: Marcadores (camara libre, a bordo, recorridos, archivos) y DCS (carpetas, limites del zoom, cabeza en cabina,
# grupos de View.lua y Server.lua, cambios) con el esquema nuevo: fichas de archivo, filas cortas y campos que se abren con «Editar».
# Carpetas simuladas; lo que se guarda lo lee Lua como lo leeria el mod.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import json, re
from playwright.sync_api import sync_playwright
from lupa.lua51 import LuaRuntime
PAGE = NXHTML
res = []
def chk(n, ok, i=''):
    res.append(ok); print(('PASS ' if ok else 'FAIL ') + n + (' | ' + str(i)[:400] if i != '' else ''))
rd = lambda *a: open(os.path.join(FIX, *a), newline='').read()
SRV, VIEWS, VIEW = rd('hd', 'Server.lua'), rd('hd', 'Views.lua'), rd('vw', 'orig_View.lua')
ns = {}; exec(next(l for l in open(TESTS + 't_rt_cfg.py', encoding='utf-8') if l.startswith('RT = ')), ns); RT = ns['RT']
BMK = '''-- Marcadores de camara. Escrito por Camera6DOF (Deliverator).\r\nCameraBookmarks = {\r\n    [1] = {\r\n        ["edge_pos"] = "-camera -5.5 0.25 12.5 -cameradir 1 0 0",\r\n        ["name"] = "Torre",\r\n        ["fov"] = 60,\r\n    },\r\n    [2] = {\r\n        ["edge_pos"] = "-camera -6 1.2 13 -cameradir 0 0 1",\r\n        ["name"] = "Cabecera",\r\n        ["fov"] = 30,\r\n    },\r\n}\r\n'''
CAB = 'return {\r\n  ["FA-18C_hornet"] = { ["fecha"] = "2026-11-13 01:30", ["topes"] = { ["atras"] = -0.13, ["delante"] = 0.28, ["arriba"] = 0.065 }, ["carpeta"] = "Mods\\\\aircraft\\\\FA-18C", ["views"] = %s },\r\n}\r\n' % ('[==[' + VIEWS + ']==]')
MOCK = '''()=>{
 const mkDir=(name,tree)=>({kind:'directory',name,tree,
  async *entries(){ for(const k of Object.keys(tree)) yield [k, typeof tree[k]==='string'?{kind:'file',name:k}:mkDir(k,tree[k])]; },
  getDirectoryHandle:async(n,o)=>{ if(!(n in tree)){ if(o&&o.create) tree[n]={}; else throw new Error('NotFound'); } return mkDir(n,tree[n]); },
  getFileHandle:async(n,o)=>{ if(!(n in tree)||typeof tree[n]!=='string'){ if(o&&o.create) tree[n]=''; else { const e=new Error('NotFound'); e.name='NotFoundError'; throw e; } } const t=tree; return {kind:'file',name:n,getFile:async()=>({text:async()=>t[n],name:n}),createWritable:async()=>{let b='';return {write:async x=>{b=x},close:async()=>{t[n]=b}}}}; },
  removeEntry:async n=>{ delete tree[n]; }, queryPermission:async()=>'granted', requestPermission:async()=>'granted'});
 window.__inst={Config:{View:{'Server.lua':%s,'View.lua':%s}}, Mods:{aircraft:{}}};
 window.__cfg={'Camera6DOF_Cabinas.lua':%s, View:{Bookmarks:{'Camera6DOF_Recorridos_Caucasus.lua':%s, terrains:{'CameraBookmarksCaucasus.lua':%s}, CameraObject:{}}}};
 window.__mk=mkDir; return 1;
}''' % (json.dumps(SRV), json.dumps(VIEW), json.dumps(CAB), json.dumps(RT), json.dumps(BMK))
lua = LuaRuntime(unpack_returned_tuples=True)
def luaRead(text, expr):
    lua.globals().TXT = text
    return lua.execute("local f, e = loadstring(TXT); if not f then return 'ERR ' .. e end; local env = {}; setfenv(f, env); f(); local CameraBookmarks, R, K = env.CameraBookmarks, env.Camera6DOF_Recorridos, env.Camera6DOF_Keyframes; return " + expr)
with sync_playwright() as pw:
    b = pw.chromium.launch(); p = b.new_page(viewport={'width': 1320, 'height': 950})
    errs = []
    p.on('pageerror', lambda e: errs.append(str(e))); p.on('console', lambda m: errs.append(m.text) if m.type == 'error' else None)
    p.goto('file://' + PAGE + '?lang=es'); p.wait_for_timeout(400)
    p.evaluate(MOCK)
    p.evaluate("()=>{ __c6.setDirs(window.__mk('DCS World', window.__inst), window.__mk('Config', window.__cfg)); return __c6.vwLoad(true) }")
    item = lambda k: (p.click('.nxrail button[data-item="%s"]' % k), p.wait_for_timeout(120))
    det = lambda: p.inner_text('#nxDetail')
    tree = lambda path: p.evaluate('()=>window.__cfg.' + path)
    shot = lambda n: p.screenshot(path=OUT + 'nx_' + n + '.png', full_page=True) if os.environ.get('C6D_SHOTS') else None

    # ---------- Marcadores ----------
    p.click('#tab-marcadores'); p.wait_for_timeout(500)
    rail = p.inner_text('.nxrail')
    chk('D1. Marcadores: cuatro apartados con su cuenta (2 marcadores, 2 recorridos, 2 archivos)', [x.strip() for x in rail.split('\n') if x.strip()] == ['Cámara libre', '2', 'Cámaras a bordo', '0', 'Recorridos', '2', 'Archivos', '2'], rail)
    chk('D2. cámara libre: botones, ajuste del viaje, ficha del mapa y una fila corta por marcador (sin campos a la vista)',
        p.locator('#nxDetail .nxbind').count() == 4 and p.locator('.nxpk[aria-pressed=true]').inner_text().split() == ['Caucasus', '2'] and p.locator('#nxRows .nxrow').count() == 2
        and p.locator('#nxRows .nxedit').count() == 0 and 'altitud 250 m · rumbo 0° · zoom 60°' in p.locator('#nxRows .nxrow').first.inner_text(), p.locator('#nxRows').inner_text())
    chk('D3. no queda nada del editor antiguo (secciones, tarjetas)', p.locator('#nxDetail .sec, #nxDetail .bmgrp, #nxDetail .bme').count() == 0)
    shot('bm1')
    p.locator('#nxRows .nxrow').nth(1).locator('.nxtog').click(); p.wait_for_timeout(80)
    ed = p.locator('#nxRows .nxedit')
    chk('D4. «Editar» abre los campos de ese marcador (6 campos y el formato de DCS)', ed.count() == 1 and ed.locator('input.bmnum').count() == 6 and [float(x) for x in re.findall(r'-?\d+\.?\d*', ed.locator('.bmedge').input_value())] == [-6, 1.2, 13, 0, 0, 1], ed.inner_text())
    f = ed.locator('input.bmnum').nth(1); f.fill('1500'); f.dispatch_event('change'); p.wait_for_timeout(80)
    chk('D5. cambiar la altitud: la fila, el formato de DCS, «sin guardar» en el archivo y en la lista de la izquierda',
        'altitud 1500 m' in p.locator('#nxRows .nxrow').nth(1).inner_text() and [float(x) for x in re.findall(r'-?\d+\.?\d*', p.locator('#nxRows .bmedge').input_value())][:3] == [-6, 1.5, 13]
        and p.locator('.nxfbar .nxtag').is_visible() and 'sin guardar' in p.locator('.nxrail button[data-item=libre]').inner_text() and p.locator('#nxRows .nxedit').count() == 1)
    shot('bm2')
    n = p.locator('#nxRows .nxname').nth(1); n.fill('Cabecera 09'); p.wait_for_timeout(50)
    p.locator('#nxRows .nxrow').nth(1).locator('button', has_text='↑').click(); p.wait_for_timeout(80)
    chk('D6. renombrar y subir: sigue abierto el mismo marcador, ahora el primero', p.locator('#nxRows .nxname').first.input_value() == 'Cabecera 09' and 'open' in p.locator('#nxRows .nxrow').first.get_attribute('class'))
    p.click('#nxBmAdd'); p.wait_for_timeout(80)
    chk('D7. «Añadir marcador»: fila nueva abierta, copia de la posición del último', p.locator('#nxRows .nxrow').count() == 3 and p.locator('#nxRows .nxedit').count() == 2 and p.locator('#nxRows .nxname').nth(2).input_value() == 'Marcador 3')
    p.locator('#nxRows .nxedit').nth(1).locator('button', has_text='Quitar').click(); p.wait_for_timeout(80)
    p.click('#bmSaveAll'); p.wait_for_timeout(400)
    out = tree("View.Bookmarks.terrains['CameraBookmarksCaucasus.lua']")
    r = luaRead(out, "#CameraBookmarks .. '|' .. CameraBookmarks[1].name .. '|' .. CameraBookmarks[1].edge_pos .. '|' .. CameraBookmarks[2].name")
    chk('D8. «Guardar» escribe el archivo de DCS y Lua lo lee: orden, nombre y altitud nuevos', r.startswith('2|Cabecera 09|-camera -6.000000 1.500000 13.000000 ') and r.endswith('|Torre') and not p.locator('.nxfbar .nxtag').is_visible(), r)
    # archivo nuevo de otro mapa
    p.locator('.nxpk.add').click(); p.wait_for_timeout(60)
    p.fill('#nxNewName', 'Syria'); p.click('#nxNewOk'); p.wait_for_timeout(100)
    chk('D9. «Otro mapa»: ficha nueva elegida, con un marcador abierto para rellenar', p.locator('.nxpk[aria-pressed=true]').inner_text().split()[0] == 'Syria' and p.locator('#nxRows .nxedit').count() == 1 and p.locator('.nxpk .nxdot').count() == 1)
    p.locator('.nxfbar button', has_text='Descartar').click(); p.wait_for_timeout(100)
    chk('D10. «Descartar cambios» de un archivo nuevo lo quita', p.locator('.nxpk').count() == 2 and p.locator('.nxpk[aria-pressed=true]').inner_text().split()[0] == 'Caucasus')
    # a bordo
    item('bordo')
    chk('D11. cámaras a bordo: sin archivos, lo explica y deja crear el de un avión', 'No hay cámaras a bordo' in det() and p.locator('.nxpk.add').inner_text() == '＋ Otro avión')
    p.locator('.nxpk.add').click(); p.fill('#nxNewName', 'F-16C_50'); p.click('#nxNewOk'); p.wait_for_timeout(100)
    labs = p.locator('#nxRows .nxedit .bmfld label').all_inner_texts()
    chk('D12. avión nuevo: campos respecto al avión (delante, arriba, derecha)', [l.split()[0] for l in labs[:3]] == ['Delante', 'Arriba', 'Derecha'], labs)
    p.click('#bmSaveAll'); p.wait_for_timeout(300)
    chk('D13. se guarda en CameraObject\\F-16C_50.lua', 'CameraBookmarks' in tree("View.Bookmarks.CameraObject['F-16C_50.lua']"))
    # recorridos
    item('rutas')
    rows = p.locator('#nxRows > .nxrow')
    chk('D14. recorridos: una fila por recorrido con su resumen y «Bucle»; keyframes cerrados', rows.count() == 2 and '2 keyframes · unos 11 s' in rows.first.inner_text() and rows.nth(1).locator('input[type=checkbox]').is_checked()
        and p.locator('#nxRows .nxedit').count() == 0, p.locator('#nxRows').inner_text())
    rows.first.locator('.nxtog').click(); p.wait_for_timeout(80)
    keys = p.locator('#nxRows .nxrow.key')
    # v0.44.0: el keyframe 2 no tiene velocidad (archivo de antes): la que da su tiempo, 500 m en 8 s
    chk('D15. abrir un recorrido: sus keyframes en filas cortas (viaje o velocidad, altitud, rumbo, zoom)', keys.count() == 2 and 'viaje inicial 5 s' in keys.first.inner_text() and '62.5 m/s' in keys.nth(1).inner_text(), [k.inner_text() for k in keys.all()])
    shot('rt1')
    keys.nth(1).locator('.nxtog').click(); p.wait_for_timeout(80)
    kf = p.locator('#nxRows .nxedit .nxedit')
    t = kf.locator('input.bmnum').first; t.fill('100'); t.dispatch_event('change'); p.wait_for_timeout(80)
    chk('D16. editar la velocidad de un keyframe (9 campos): cambian su fila y el resumen del recorrido (500 m a 100 m/s + 3 s)', kf.locator('input.bmnum').count() == 9 and '100 m/s' in p.locator('#nxRows .nxrow.key').nth(1).inner_text() and 'unos 8 s' in p.locator('#nxRows > .nxrow').first.inner_text(),
        (p.locator('#nxRows .nxrow.key').nth(1).inner_text(), p.locator('#nxRows > .nxrow').first.inner_text()))
    bl = p.locator('#nxRows .nxedit.route > .nxgrid input.bmnum').first; bl.fill('1'); bl.dispatch_event('change'); p.wait_for_timeout(80)
    chk('D16b. la transicion del recorrido (1 s) cambia el resumen', 'unos 6 s' in p.locator('#nxRows > .nxrow').first.inner_text(), p.locator('#nxRows > .nxrow').first.inner_text())
    kf = p.locator('#nxRows .nxedit .nxedit')
    shot('rt2')
    p.locator('#nxRows .nxedit.route > .nxeact button', has_text='Añadir keyframe').click(); p.wait_for_timeout(100)
    chk('D17. «Añadir keyframe»: tercero, abierto', p.locator('#nxRows .nxrow.key').count() == 3 and p.locator('#nxRows .nxedit .nxedit').count() == 2)
    p.click('#bmSaveAll'); p.wait_for_timeout(300)
    r = luaRead(tree("View.Bookmarks['Camera6DOF_Recorridos_Caucasus.lua']"), "#R .. '|' .. #K .. '|' .. K[2].v .. '|' .. K[2].t .. '|' .. K[3].route .. '|' .. R[1].blend .. '|' .. K[3].v")
    chk('D18. guardado: Lua lee 2 recorridos, 4 keyframes, la velocidad de 100 m/s (con sus 8 s), la transicion de 1 s y el keyframe nuevo a route_speed', r == '2|4|100|8|1|1|30', r)
    item('archivos')
    L = p.locator('#nxDetail .nxlist > div')
    chk('D19. archivos: los tres tipos en una lista, con «Abrir» que lleva a su apartado', L.count() == 3 and 'Cámaras a bordo' in L.nth(1).inner_text() and 'Recorridos' in L.nth(2).inner_text(), p.inner_text('#nxDetail .nxlist'))
    L.nth(2).locator('button', has_text='Abrir').click(); p.wait_for_timeout(100)
    chk('D20. «Abrir» un archivo de recorridos lleva a Recorridos', p.locator('.nxrail button[aria-current=true]').get_attribute('data-item') == 'rutas')

    # ---------- DCS ----------
    p.click('#tab-dcs'); p.wait_for_timeout(300)
    heads = p.locator('.nxrail .nxrh').all_inner_texts()
    chk('D21. DCS: lo habitual arriba y los grupos de cada archivo debajo de su nombre', [h for h in heads if h] == ['VIEW.LUA', 'SERVER.LUA'] or [h for h in heads if h] == ['View.lua', 'Server.lua'], heads)
    chk('D22. carpetas y guardado: las dos conectadas, dónde se guarda y una ficha por archivo (sin copia: no hay «Eliminar mi copia»)', 'conectadas' in p.inner_text('.nxrail button[data-item=carpetas]') and p.locator('#nxDetail .nxfile').count() == 2 and 'igual que el original' in p.inner_text('.nxfile[data-k=View]') and 'sin copia' in det() and p.locator('.nxfile button.danger').count() == 0 and p.locator('#vwDest button[aria-pressed=true]').inner_text().startswith('Saved Games'))
    shot('dcs1')
    item('zoom')
    chk('D23. límites del zoom: los dos parámetros de View.lua y nada más', p.locator('#nxDetail .f').count() == 2 and 'ExternalViewAngleMin' in det() and p.locator('#nxDetail .sec').count() == 0, det()[:300])
    f = p.locator('#nxDetail .f').nth(1).locator('input[type=number]').first; f.fill('120'); f.dispatch_event('change'); p.wait_for_timeout(100)
    chk('D24. cambiar el máximo: «1 cambiado» en su apartado y «sin guardar» en Carpetas y guardado (ya no hay «Cambios y archivos»)', 'cambiado' in p.inner_text('.nxrail button[data-item=zoom]') and 'sin guardar' in p.inner_text('.nxrail button[data-item=carpetas]') and p.locator('.nxrail button[data-item=cambios]').count() == 0, p.inner_text('.nxrail'))
    item('View.ext')
    n_ext = p.locator('#nxDetail .f').count()
    chk('D25. grupo «Vistas externas» de View.lua: sus parámetros, sin acordeones', n_ext > 3 and p.locator('#nxDetail .acc, #nxDetail details.grp').count() == 0 and '1 cambiado' in p.inner_text('.nxrail button[data-item="View.ext"]'), n_ext)
    item('cabeza')
    chk('D26. cabeza en cabina: una ficha por avión (los de Server.lua y los medidos) y solo el elegido a la vista',
        p.locator('.nxpk:not(.add)').count() >= 2 and p.locator('#nxHdGrid').count() == 1 and p.locator('#nxDetail .bme, #nxDetail .nxold').count() == 0 and 'FA-18C_hornet' in p.inner_text('.nxpick'), p.inner_text('.nxpick'))
    shot('hd1')
    p.locator('.nxpk', has_text='FA-18C_hornet').click(); p.wait_for_timeout(100)
    chk('D27. avión medido sin bloque: lo medido y «Cambiar su caja»', 'arriba 0.065' in det() and p.locator('#nxDetail button', has_text='Cambiar su caja').count() == 1, det()[:500])
    p.locator('#nxDetail button', has_text='Cambiar su caja').click(); p.wait_for_timeout(200)
    chk('D28. «Cambiar su caja»: bloque en Server.lua, el avión sigue elegido, con sus 7 campos', 'ViewSettings["FA-18C_hornet"]' in p.evaluate('()=>__c6.VW.Server.cur') and p.locator('.nxpk[aria-pressed=true]').inner_text().startswith('FA-18C_hornet') and p.locator('#nxHdGrid input.bmnum').count() == 7 and 'medido 0.065' in p.inner_text('#nxHdGrid'))
    f = p.locator('#nxHdGrid input.bmnum').nth(3); f.fill('0.5'); f.dispatch_event('change'); p.wait_for_timeout(100)
    chk('D29. ampliar «arriba» a 0,5 m (y sigue el foco en la ficha, sin repintar)', 'y = {-0.3, 0.5}' in p.evaluate('()=>__c6.VW.Server.cur') and p.locator('.nxhdh .nxtag').inner_text() == 'añadido')
    shot('hd2')
    p.locator('.nxpk.add').click(); p.wait_for_timeout(150)
    chk('D30. «Añadir un avión»: el formulario en el sitio del avión', 'Avión de la comunidad' in det() and p.locator('#nxHdGrid').count() == 0)
    item('carpetas')
    fv, fs = p.locator('.nxfile[data-k=View]'), p.locator('.nxfile[data-k=Server]')
    chk('D31. cada archivo dice lo suyo: View.lua 1 cambio, Server.lua 1 cambio, los dos sin guardar', '1 cambio respecto al original' in fv.inner_text() and 'sin guardar' in fv.inner_text() and '1 cambio respecto al original' in fs.inner_text(), fv.inner_text() + ' / ' + fs.inner_text())
    fs.locator('details.nxmore summary').first.click(); p.wait_for_timeout(80)
    chk('D31b. «Ver el cambio» de Server.lua: el bloque añadido, con «Quitar»', 'FA-18C_hornet' in fs.locator('.chg').inner_text() and fs.locator('.chg button', has_text='Quitar').count() == 1)
    shot('dcs2')
    p.click('#vwSave'); p.wait_for_timeout(500)
    v, s = tree("View['View.lua']"), tree("View['Server.lua']")
    chk('D32. «Guardar copia» de la cabecera guarda los DOS archivos en Saved Games (y no toca la instalación)',
        bool(v) and bool(s) and re.search(r'ExternalViewAngleMax\s*=\s*120\b', v) is not None and 'y = {-0.3, 0.5}' in s and p.evaluate("()=>window.__inst.Config.View['Server.lua']") == SRV, (v or '')[:200])
    chk('D33. tras guardar: nada «sin guardar» y cada archivo ofrece «Eliminar mi copia de Saved Games»', 'sin guardar' not in p.inner_text('.nxrail') and p.locator('.nxfile button[data-a=delcopy]').count() == 2 and 'hay copia tuya' in fv.inner_text(), p.inner_text('.nxrail'))
    fv.locator('button[data-a=delcopy]').click(); p.wait_for_timeout(300)
    chk('D33b. «Eliminar mi copia» de View.lua: se borra solo esa y vuelve a «igual que el original»', tree("View['View.lua']") is None and bool(tree("View['Server.lua']")) and 'igual que el original' in p.inner_text('.nxfile[data-k=View]'), p.inner_text('.nxfile[data-k=View]'))
    chk('D34. sin errores de JavaScript', not errs, errs[:3])
    b.close()
print('%d / %d' % (sum(res), len(res)))
