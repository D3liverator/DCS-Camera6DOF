# v0.18.0: configurador, recorridos de camara (pestaña Marcadores y recorridos): leer el archivo que escribe el mod, editar
# (tiempos, nombre, bucle, orden, alabeo) y guardarlo en el mismo formato; el mod lo vuelve a leer igual.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import json
from playwright.sync_api import sync_playwright
from lupa.lua51 import LuaRuntime
res = []
def chk(n, ok, i=''):
    res.append(ok); print(('PASS ' if ok else 'FAIL ') + n + (' | ' + str(i) if i != '' else ''))
RT = '''-- Recorridos de camara (Caucasus). Escrito por Camera6DOF (Deliverator).\r\nCamera6DOF_Recorridos = {\r\n    [1] = {\r\n        ["name"] = "Pasada \\"pista\\"",\r\n        ["loop"] = false,\r\n    },\r\n    [2] = {\r\n        ["name"] = "Vuelta",\r\n        ["loop"] = true,\r\n    }\r\n}\r\nCamera6DOF_Keyframes = {\r\n    [1] = {\r\n        ["route"] = 1,\r\n        ["pos"] = "100.000000 500.000000 -300.000000",\r\n        ["dir"] = "1.000000 0.000000 0.000000",\r\n        ["up"] = "0.000000 0.866025 0.500000",\r\n        ["fov"] = 60,\r\n        ["t"] = 5,\r\n    },\r\n    [2] = {\r\n        ["route"] = 2,\r\n        ["pos"] = "0 0 0",\r\n        ["dir"] = "0 0 1",\r\n        ["up"] = "0 1 0",\r\n        ["t"] = 3,\r\n    },\r\n    [3] = {\r\n        ["route"] = 1,\r\n        ["pos"] = "600.000000 520.000000 -300.000000",\r\n        ["dir"] = "1 0 0",\r\n        ["up"] = "0 1 0",\r\n        ["fov"] = 45,\r\n        ["t"] = 8,\r\n    },\r\n    [4] = {\r\n        ["route"] = 9,\r\n        ["pos"] = "0 0 0",\r\n        ["dir"] = "0 0 1",\r\n        ["up"] = "0 1 0",\r\n        ["t"] = 3,\r\n    }\r\n}\r\n'''
MOCK = '''()=>{
 const mkDir=(name,tree)=>({kind:'directory',name,tree,
  async *entries(){ for(const k of Object.keys(tree)) yield [k, typeof tree[k]==='string'?{kind:'file',name:k}:{kind:'directory',name:k}]; },
  getDirectoryHandle:async(n,o)=>{ if(!(n in tree)){ if(o&&o.create) tree[n]={}; else throw new Error('NotFound'); } return mkDir(n,tree[n]); },
  getFileHandle:async(n,o)=>{ if(!(n in tree)){ if(o&&o.create) tree[n]=''; else throw new Error('NotFound'); } const t=tree; return {kind:'file',name:n,getFile:async()=>({text:async()=>t[n],name:n}),createWritable:async()=>{let b='';return {write:async x=>{b=x},close:async()=>{t[n]=b}}}}; },
  removeEntry:async n=>{ delete tree[n]; }});
 window.__tree={View:{Bookmarks:{'Camera6DOF_Recorridos_Caucasus.lua':%s, terrains:{}, CameraObject:{}}}};
 window.__mk=mkDir; return 1;
}''' % json.dumps(RT)
# el mod lee lo que escribe el configurador (mismo formato)
lua = LuaRuntime(unpack_returned_tuples=True)
def modRead(text):
    lua.globals().TXT = text
    return lua.execute('''local f, e = loadstring(TXT); if not f then return 'ERR ' .. e end; local env = {}; setfenv(f, env); f()
      local R, K = env.Camera6DOF_Recorridos, env.Camera6DOF_Keyframes; local out = {}
      for i = 1, #R do out[#out + 1] = R[i].name .. '|' .. tostring(R[i].loop) end
      for i = 1, #K do out[#out + 1] = K[i].route .. ':' .. K[i].t .. ':' .. tostring(K[i].fov) .. ':' .. tostring(K[i].v) end
      return table.concat(out, ';')''')
with sync_playwright() as p:
    b = p.chromium.launch()
    pg = b.new_page(viewport={'width': 1300, 'height': 1000}, accept_downloads=True); errs = []
    pg.on('pageerror', lambda e: errs.append(str(e)))
    pg.goto(HTMLURL); pg.wait_for_timeout(300)
    pg.evaluate(MOCK)
    pg.evaluate("()=>{ __c6.setDirs(null, window.__mk('Config', window.__tree)); }")
    nx_go(pg, 'marcadores', 'rutas'); pg.wait_for_timeout(500)
    routes = pg.locator('#nxRows > .nxrow')
    chk('1. Marcadores > Recorridos, con los dos del archivo', routes.count() == 2 and '2' in pg.inner_text('.nxrail button[data-item=rutas]'))
    f = pg.evaluate("()=>__c6.rt.files.map(f=>[f.name,f.map,f.routes.map(r=>[r.name,r.loop,r.keys.length]),f.bad])")
    chk('2. lee el archivo: 2 recorridos (3 keyframes en orden por recorrido) y 1 keyframe no valido', f == [['Camera6DOF_Recorridos_Caucasus.lua', 'Caucasus', [['Pasada "pista"', False, 2], ['Vuelta', True, 1]], 1]], f)
    a = pg.evaluate("()=>__c6.rt.angles(__c6.rt.files[0].routes[0].keys[0])")
    chk('3. alabeo del primer keyframe: 30 grados', abs(a['rl'] - 30) < 0.01 and abs(a['pt']) < 0.01, a)
    routes.first.locator('.nxtog').click(); pg.wait_for_timeout(100)
    s = routes.first.inner_text() + ' / ' + pg.locator('#nxRows .nxrow.key').first.inner_text()
    # v0.44.0: sin velocidad guardada, la del tiempo (500 m en 8 s); el resumen suma la transicion (3 s)
    chk('4. resumen: 2 keyframes, recorrido unos 11 s, viaje 5 s', '2 keyframes · unos 11 s' in s and 'viaje inicial 5 s' in s, s)
    pg.locator('#nxRows .nxrow.key').nth(1).locator('.nxtog').click(); pg.wait_for_timeout(100)
    k2 = pg.locator('#nxRows .nxedit .nxedit')
    t = k2.locator('input.bmnum').first
    t.fill('100'); t.dispatch_event('change'); pg.wait_for_timeout(100)
    chk('5. cambiar la velocidad del keyframe 2 (100 m/s) actualiza el resumen', 'unos 8 s' in routes.first.inner_text(), routes.first.inner_text())
    rl = k2.locator('input.bmnum').nth(7)
    rl.fill('-20'); rl.dispatch_event('change'); pg.wait_for_timeout(100)
    a2 = pg.evaluate("()=>__c6.rt.angles(__c6.rt.files[0].routes[0].keys[1])")
    chk('6. alabeo a mano (-20) sin tocar rumbo ni cabeceo', abs(a2['rl'] + 20) < 0.01 and abs(a2['hd']) < 0.01 and abs(a2['pt']) < 0.01, a2)
    routes.nth(1).locator('.nxract > button', has_text='↑').click(); pg.wait_for_timeout(100)
    routes.first.locator('label.nxopt input').uncheck(); pg.wait_for_timeout(100)
    pg.click('#bmSaveAll'); pg.wait_for_timeout(300)
    out = pg.evaluate("()=>window.__tree.View.Bookmarks['Camera6DOF_Recorridos_Caucasus.lua']")
    m = modRead(out)
    chk('7. guardado: orden de recorridos cambiado, bucle quitado, velocidad 100 m/s; el mod lo lee igual', m == 'Vuelta|false;Pasada "pista"|false;1:3:nil:nil;2:5:60:nil;2:8:45:100', m)
    chk('8. formato con CRLF y cabecera de Camera6DOF', '\r\n' in out and 'Escrito por Camera6DOF' in out and out.count('["route"]') == 3)
    routes.first.locator('.nxtog').click(); pg.wait_for_timeout(100)
    pg.locator('#nxRows .nxedit.route > .nxeact button', has_text='Añadir keyframe').first.click(); pg.wait_for_timeout(100)
    chk('9. añadir keyframe: copia del ultimo, 100 m mas adelante, con el tiempo de route_time', pg.evaluate("()=>{const k=__c6.rt.files[0].routes[0].keys; return [k.length, Math.round(k[1].pos[2]-k[0].pos[2]), k[1].t]}") == [2, 100, 5])
    pg.locator('.nxpk.add').click(); pg.locator('#nxNewName').fill('Syria'); pg.locator('#nxNewName').press('Enter'); pg.wait_for_timeout(100)
    pg.evaluate("()=>__c6.bm.saveAll()"); pg.wait_for_timeout(400)
    tr = pg.evaluate("()=>Object.keys(window.__tree.View.Bookmarks).sort()")
    chk('10. Guardar todo: tambien los recorridos (archivo nuevo de Syria)', 'Camera6DOF_Recorridos_Syria.lua' in tr and modRead(pg.evaluate("()=>window.__tree.View.Bookmarks['Camera6DOF_Recorridos_Syria.lua']")) == 'Recorrido 1|false', tr)
    pg.set_viewport_size({'width': 400, 'height': 900}); pg.wait_for_timeout(200)
    over = pg.evaluate("()=>document.documentElement.scrollWidth - document.documentElement.clientWidth")
    chk('11. sin scroll horizontal en el movil', over <= 0, over)
    chk('12. sin errores de JavaScript', not errs, errs[:3])
    b.close()
print('%d / %d' % (sum(res), len(res)))
