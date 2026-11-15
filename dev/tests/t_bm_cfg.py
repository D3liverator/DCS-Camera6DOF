import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))) if os.path.basename(os.path.dirname(os.path.abspath(__file__))) == 'configurador' else os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import sys,json
from playwright.sync_api import sync_playwright
LG='es'   # el configurador en ingles ya no se mantiene
ROOT=TESTS
U=HTMLURL
res=[]
def chk(n,ok,i=''):
    res.append(ok); print(('PASS ' if ok else 'FAIL ')+n+(' | '+str(i) if i!='' else ''))
OBJ='''--[[\r\ncomentario\r\n]]--\r\nCameraBookmarks = {\r\n    [1] = {\r\n        ["edge_pos"] = "-camera 0.006500 -0.001500 0.000000 -cameradir -1.000000 -0.040000 0.000000",\r\n        ["name"] = "Tren aterrizaje",\r\n        ["fov"] = 95,\r\n    },\r\n    [2] = {\r\n        ["edge_pos"] = "-camera -0.00125 0.000600 -0.000800 -cameradir 1.00000 0.10000 -100.0000",\r\n        ["name"] = "Ala izquierda",\r\n        ["fov"] = 85,\r\n    }\r\n}\r\n'''
FREE='''-- Marcadores Camera6DOF\r\nCameraBookmarks = {\r\n    [1] = {\r\n        ["c6d_pos"] = "100.000000 500.000000 -300.000000",\r\n        ["c6d_dir"] = "1 0 0",\r\n        ["c6d_up"] = "0 1 0",\r\n        ["name"] = "Puente \\"norte\\"",\r\n        ["fov"] = 60,\r\n    }\r\n}\r\n'''
SYR='''CameraBookmarks = {\r\n    [1] = {\r\n        ["edge_pos"] = "-camera 10.000000 1.500000 -20.000000 -cameradir 0.000000 0.000000 1.000000",\r\n        ["name"] = "Pista",\r\n        ["fov"] = 60,\r\n    },\r\n    [2] = {\r\n        ["edge_pos"] = "-camera 11.000000 0.500000 -21.000000 -cameradir 1.000000 0.000000 0.000000",\r\n        ["name"] = "Torre",\r\n        ["fov"] = 45,\r\n    }\r\n}\r\n'''
MOCK='''()=>{
 const mkDir=(name,tree)=>({kind:'directory',name,tree,
  async *entries(){ for(const k of Object.keys(tree)) yield [k, typeof tree[k]==='string'?{kind:'file',name:k}:{kind:'directory',name:k}]; },
  getDirectoryHandle:async(n,o)=>{ if(!(n in tree)){ if(o&&o.create) tree[n]={}; else throw new Error('NotFound'); } return mkDir(n,tree[n]); },
  getFileHandle:async(n,o)=>{ if(!(n in tree)){ if(o&&o.create) tree[n]=''; else throw new Error('NotFound'); } const t=tree; return {kind:'file',name:n,getFile:async()=>({text:async()=>t[n],name:n}),createWritable:async()=>{let b='';return {write:async x=>{b=x},close:async()=>{t[n]=b}}}}; },
  removeEntry:async n=>{ delete tree[n]; }});
 window.__tree={View:{Bookmarks:{CameraObject:{'C-101CC.lua':%s},terrains:{'Camera6DOF_Persian_Gulf.lua':%s,'CameraBookmarksSyria.lua':%s}}}};
 window.__mk=mkDir; return 1;
}'''%(json.dumps(OBJ),json.dumps(FREE),json.dumps(SYR))

with sync_playwright() as p:
    b=p.chromium.launch()
    pg=b.new_page(viewport={'width':1300,'height':1000}, accept_downloads=True); errs=[]
    pg.on('pageerror',lambda e:errs.append(str(e))); pg.on('console',lambda m: errs.append(m.text) if m.type in('error','warning') else None)
    pg.goto(U); pg.wait_for_timeout(300)
    nx_go(pg,'marcadores','libre'); pg.wait_for_timeout(300)
    det=lambda: pg.inner_text('#nxDetail')
    rows=lambda: pg.locator('#nxRows > .nxrow')
    edits=lambda: pg.locator('#nxRows > .nxedit')
    pick=lambda n: (pg.locator('.nxpk', has_text=n).first.click(), pg.wait_for_timeout(100))
    def openrow(i):
        t=rows().nth(i).locator('.nxtog')
        if t.get_attribute('aria-expanded')!='true': t.click(); pg.wait_for_timeout(80)
    # los ajustes de los marcadores (botones, tiempo del viaje) van con los marcadores
    chk('1. Marcadores > Camara libre: los cuatro botones y el tiempo del viaje', pg.locator('#nxDetail .nxbind').count()==4 and pg.locator('#nxDetail .field', has_text='Tiempo del viaje a un marcador').count()==1)
    chk('2. los cuatro apartados de Marcadores', pg.evaluate("()=>[...document.querySelectorAll('.nxrail button')].map(b=>b.dataset.item)")==['libre','bordo','rutas','archivos'])
    chk('3. sin archivos todavia: ni filas ni campos de marcadores', rows().count()==0 and pg.locator('#nxDetail .bmedge').count()==0)
    t=pg.evaluate("()=>__c6.toLua(__c6.state)")
    chk('4. toLua incluye bookmarks', 'bookmarks = {' in t)
    # sin carpeta: nuevo mapa, editar y guardar = descargar
    nx_go(pg,'marcadores','archivos')
    chk('5. Archivos: importar y exportar', pg.locator('#bmImport').count()==1 and pg.locator('#bmExportAll').count()==1)
    nx_go(pg,'marcadores','libre')
    chk('6. sin carpeta: aviso para conectarla y ficha para crear un mapa', 'Conecta' in det() and pg.locator('.nxpk.add').count()==1)
    pg.locator('.nxpk.add').click(); pg.locator('#nxNewName').fill('Caucasus'); pg.locator('#nxNewOk').click(); pg.wait_for_timeout(100)
    g=pg.evaluate("()=>__c6.bm.groups.map(g=>[g.kind,g.name,g.entries.length,g.dirty])")
    chk('7. nuevo archivo de mapa con un marcador', g==[['free','CameraBookmarksCaucasus.lua',1,True]], g)
    pg.click('#nxBmAdd'); pg.wait_for_timeout(100)
    chk('8. añadir marcador (queda abierto)', rows().count()==2 and edits().count()==2)
    e2=edits().nth(1)
    rows().nth(1).locator('.nxname').fill('Vista del puente')
    nums=e2.locator('input.bmnum')
    for k,v in enumerate(['-5300.61','52.25','242956.98','90','-10','30']):
        nums.nth(k).fill(v); nums.nth(k).dispatch_event('change')
    ed=e2.locator('.bmedge').input_value()
    chk('9. coordenadas a mano -> formato DCS en km', ed.startswith('-camera -5.300610 0.052250 242.956980 -cameradir 0.000000 -0.173648 0.984808'), ed)
    with pg.expect_download() as dl: pg.keyboard.press('Control+s')
    d=dl.value; txt=open(d.path(),encoding='utf-8').read()
    chk('10. sin carpeta, Ctrl+S descarga el archivo con su nombre', d.suggested_filename=='CameraBookmarksCaucasus.lua' and '"Vista del puente"' in txt and '"fov"] = 30' in txt, d.suggested_filename)
    pg.wait_for_timeout(100); chk("11. y queda sin cambios pendientes", pg.evaluate("()=>__c6.bm.groups[0].dirty")==False, pg.evaluate("()=>__c6.bm.groups.map(g=>[g.name,g.dirty])"))
    # pegar una posicion copiada de DCS
    e1=edits().nth(0)
    e1.locator('.bmedge').fill('-camera -5.300614 0.052249 242.956975 -cameradir -0.662257 0.099411 0.742653'); e1.locator('.bmedge').dispatch_event('change'); pg.wait_for_timeout(100)
    v=[edits().nth(0).locator('input.bmnum').nth(k).input_value() for k in range(5)]
    chk('12. pegar el formato DCS rellena metros y angulos', v[0]=='-5300.61' and v[1]=='52.25' and v[2]=='242956.98' and abs(float(v[3])-131.72)<0.05 and abs(float(v[4])-5.71)<0.05, v)
    # carpeta conectada
    pg.evaluate(MOCK)
    pg.evaluate("async()=>{ await pfAttach(window.__mk('Config',window.__tree)); }"); pg.wait_for_timeout(500)
    nx_go(pg,'marcadores','libre'); txt=pg.inner_text('.nxpick'); nx_go(pg,'marcadores','bordo'); txt2=pg.inner_text('.nxpick')
    chk('13. lista los archivos de la carpeta (una ficha por mapa y por avion)', 'Syria' in txt and 'Persian' in txt and 'C-101CC' in txt2, (txt, txt2))
    chk('14. conserva el mapa nuevo editado (Caucasus) como pendiente', pg.evaluate("()=>__c6.bm.groups.filter(g=>g.name==='CameraBookmarksCaucasus.lua').map(g=>[g.dirty,g.isNew])")==[[True,True]])
    nx_go(pg,'marcadores','libre'); pick('Syria'); openrow(0)
    n0=edits().first.locator('input.bmnum')
    chk('15. metros y rumbo leidos (10 km -> 10000 m; dir z -> rumbo 90)', n0.nth(0).input_value()=='10000' and n0.nth(1).input_value()=='1500' and n0.nth(3).input_value()=='90', [n0.nth(k).input_value() for k in range(6)])
    n0.nth(1).fill('1650'); n0.nth(1).dispatch_event('change')
    rows().nth(0).locator('.nxname').fill('Pista 27')
    f=pg.evaluate("()=>window.__tree.View.Bookmarks.terrains['CameraBookmarksSyria.lua']")
    chk('16. editar no escribe hasta guardar («sin guardar» en el archivo)', '"Pista"' in f and pg.locator('.nxfbar .nxtag:not([hidden])').count()==1 and 'altitud 1650 m' in rows().nth(0).inner_text())
    rows().nth(0).locator('.nxract > button', has_text='↓').click(); pg.wait_for_timeout(100)
    chk('17. bajar cambia el orden (numero de Ir a marcador N)', rows().nth(0).locator('.nxname').input_value()=='Torre')
    pg.click('#bmSaveAll'); pg.wait_for_timeout(500)
    f=pg.evaluate("()=>window.__tree.View.Bookmarks.terrains['CameraBookmarksSyria.lua']")
    chk('18. guardar escribe el archivo: orden, nombre y altitud en km', f.index('"Torre"')<f.index('"Pista 27"') and '-camera 10.000000 1.650000 -20.000000 -cameradir 0.000000 0.000000 1.000000' in f, f)
    chk('19. copia de seguridad del original', '"Pista"' in pg.evaluate("()=>window.__tree.View.Bookmarks.terrains['CameraBookmarksSyria.lua.c6d_backup']||''"))
    f=pg.evaluate("()=>window.__tree.View.Bookmarks.terrains['CameraBookmarksCaucasus.lua']||''")
    chk('23. «Guardar» guarda todos los archivos con cambios: crea el del mapa nuevo en terrains', '"Vista del puente"' in f and '-cameradir -0.662257 0.099411 0.742653' in f, f[:200])
    # quitar y deshacer (camaras a bordo)
    nx_go(pg,'marcadores','bordo'); pick('C-101CC'); openrow(0)
    ob=edits().first.locator('input.bmnum')
    chk('20. camara a bordo: delante 6.5 m y FOV 95', ob.nth(0).input_value()=='6.5' and ob.nth(5).input_value()=='95', [ob.nth(k).input_value() for k in range(6)])
    edits().first.locator('.nxeact button', has_text='Quitar').click(); pg.wait_for_timeout(100)
    chk('21. quitar deja uno (pendiente)', rows().count()==1 and 'sin guardar' in pg.inner_text('.nxrail button[data-item=bordo]'), pg.inner_text('.nxrail'))
    pg.locator('#toast button').click(); pg.wait_for_timeout(100)
    chk('22. deshacer lo devuelve', rows().count()==2 and rows().nth(0).locator('.nxname').input_value()=='Tren aterrizaje')
    pg.click('#bmSaveAll'); pg.wait_for_timeout(400)
    chk('24. sin cambios pendientes', pg.evaluate("()=>__c6.bm.groups.some(g=>g.dirty)")==False)
    # importar: se añade a un mapa que ya existe
    nx_go(pg,'marcadores','archivos')
    pg.locator('#nxBmIn').set_input_files(files=[{'name':'CameraBookmarksSyria.lua','mimeType':'text/plain','buffer':SYR.encode()}]); pg.wait_for_timeout(300)
    chk('25. importar añade los marcadores al mapa existente', pg.evaluate("()=>__c6.bm.groups.find(g=>g.name==='CameraBookmarksSyria.lua').entries.length")==4)
    nx_go(pg,'marcadores','archivos')
    pg.locator('#nxBmIn').set_input_files(files=[{'name':'CameraBookmarksKola.lua','mimeType':'text/plain','buffer':SYR.encode()}]); pg.wait_for_timeout(300)
    chk('26. importar un mapa nuevo crea su archivo pendiente', pg.evaluate("()=>__c6.bm.groups.filter(g=>g.name==='CameraBookmarksKola.lua').map(g=>[g.kind,g.entries.length,g.dirty])")==[['free',2,True]])
    # exportar
    nx_go(pg,'marcadores','libre'); pick('Kola')
    with pg.expect_download() as dl: pg.locator('.nxfbar button', has_text='Exportar').click()
    chk('27. exportar descarga el archivo', dl.value.suggested_filename=='CameraBookmarksKola.lua')
    pick('Persian')
    chk('28. formato antiguo: se muestra con aviso, sin coordenadas editables', 'formato antiguo' in det() and rows().first.locator('.nxtog').count()==0, det()[-300:])
    r=pg.evaluate("()=>{const a=__c6.bm.angles(__c6.bm.dir(213.5,-12.25)); return [+a.hd.toFixed(6),+a.pt.toFixed(6)]}")
    chk('29. rumbo/cabeceo ida y vuelta', r==[213.5,-12.25], r)
    chk('30. sin errores de consola', not errs, errs)
    pick('Syria'); pg.set_viewport_size({'width':420,'height':900}); pg.wait_for_timeout(200)
    w=pg.evaluate("()=>document.documentElement.scrollWidth")
    chk('31. en movil no hay scroll horizontal', w<=420, w)
    b.close()
print('RESULT',sum(res),'/',len(res))
