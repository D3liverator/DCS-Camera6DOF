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
MOCK='''()=>{
 const mkDir=(name,tree)=>({kind:'directory',name,tree,
  async *entries(){ for(const k of Object.keys(tree)) yield [k, typeof tree[k]==='string'?{kind:'file',name:k}:{kind:'directory',name:k}]; },
  getDirectoryHandle:async(n,o)=>{ if(!(n in tree)){ if(o&&o.create) tree[n]={}; else throw new Error('NotFound'); } return mkDir(n,tree[n]); },
  getFileHandle:async(n,o)=>{ if(!(n in tree)){ if(o&&o.create) tree[n]=''; else throw new Error('NotFound'); } const t=tree; return {kind:'file',name:n,getFile:async()=>({text:async()=>t[n],name:n}),createWritable:async()=>{let b='';return {write:async x=>{b=x},close:async()=>{t[n]=b}}}}; },
  removeEntry:async n=>{ delete tree[n]; }});
 window.__tree={View:{Bookmarks:{CameraObject:{'C-101CC.lua':%s},terrains:{'Camera6DOF_Persian_Gulf.lua':%s,'CameraBookmarksSyria.lua':'CameraBookmarks = {\\n}'}}}};
 window.__mk=mkDir; return 1;
}'''%(json.dumps(OBJ),json.dumps(FREE))
with sync_playwright() as p:
    b=p.chromium.launch() if False else p.chromium.launch()
    pg=b.new_page(viewport={'width':1300,'height':1000}); errs=[]
    pg.on('pageerror',lambda e:errs.append(str(e))); pg.on('console',lambda m: errs.append(m.text) if m.type in('error','warning') else None)
    pg.goto(U); pg.wait_for_timeout(300)
    chk('1. seccion Marcadores/Bookmarks existe', pg.locator('#sec-marcadores').count()==1)
    chk('2. aparece en el raíl', pg.locator('a[href="#sec-marcadores"], [data-sec="marcadores"]').count()>=1 or 'arcadores' in pg.locator('nav, aside').first.inner_text() or 'ookmarks' in pg.locator('nav, aside').first.inner_text())
    chk('3. por defecto duracion 1', pg.evaluate("()=>__c6.state.bookmarks.duration")==1)
    # botones y duracion por UI
    pg.locator('#sec-marcadores .f').filter(has=pg.locator('input[type=number]')).locator('input[type=number]').first.fill('2.5')
    chk('4. duracion editable', pg.evaluate("()=>__c6.state.bookmarks.duration")==2.5)
    ins=pg.locator('#sec-marcadores input[list=dl-btn]')
    chk('5. cuatro botones asignables', ins.count()==4, ins.count())
    for i,n in enumerate(['JOY_BTN1','JOY_BTN2','JOY_BTN3','JOY_BTN4']): ins.nth(i).fill(n)
    st=pg.evaluate("()=>__c6.state.bookmarks")
    chk('6. estado con save/next/prev/delete', st['save']['src']=='JOY_BTN1' and st['next']['src']=='JOY_BTN2' and st['prev']['src']=='JOY_BTN3' and st['delete']['src']=='JOY_BTN4', st)
    t=pg.evaluate("()=>__c6.toLua(__c6.state)")
    chk('7. toLua incluye bookmarks', 'bookmarks = { save = { src = \'JOY_BTN1\' }' in t, [l for l in t.split('\n') if 'bookmarks' in l])
    r=pg.evaluate("(t)=>{const c=__c6.mergeConfig(__c6.parseLua(t)); return c.bookmarks}",t)
    chk('8. ida y vuelta sin perdida', r['duration']==2.5 and r['next']['src']=='JOY_BTN2', r)
    r=pg.evaluate("()=>[__c6.mergeConfig({bookmarks:{duration:-4}}).bookmarks.duration,__c6.mergeConfig({bookmarks:{duration:99}}).bookmarks.duration,__c6.mergeConfig({bookmarks:'x'}).bookmarks.duration,__c6.mergeConfig({bookmarks:{duration:'a'}}).bookmarks.duration]")
    chk('9. duracion saneada (0..30, defecto 1)', r==[0,30,1,1], r)
    # gestor con mock FS
    pg.evaluate(MOCK)
    chk('10. sin carpeta: aviso de conectar', 'Config' in pg.locator('#bmBody').inner_text(), pg.locator('#bmBody').inner_text()[:80])
    pg.evaluate("async()=>{ await pfAttach(window.__mk('Config',window.__tree)); }")
    pg.wait_for_timeout(400)
    txt=pg.locator('#bmBody').inner_text()
    chk('11. lista las 2 unidades/mapas', 'C-101CC' in txt and 'Persian Gulf' in txt, txt[:200])
    chk('12. muestra el CameraBookmarks<Mapa>.lua nativo (F11)', 'Syria' in txt)
    rows=pg.locator('#bmBody .bmrow'); chk('13. tres filas', rows.count()==3, rows.count())
    chk('14. resumen en metros (6.5 m delante)', '6.5' in rows.nth(0).inner_text() or '6.5' in pg.locator('#bmBody .bmsum').nth(0).inner_text(), pg.locator('#bmBody .bmsum').nth(0).inner_text())
    chk('15. FOV mostrado', '95' in pg.locator('#bmBody .bmsum').nth(0).inner_text())
    chk('16. nombre con comillas bien leido', pg.locator('#bmBody .bmname').nth(2).input_value()=='Puente "norte"', pg.locator('#bmBody .bmname').nth(2).input_value())
    # renombrar
    pg.locator('#bmBody .bmname').nth(1).fill('Ala izq'); pg.locator('#bmBody .bmname').nth(1).blur(); pg.wait_for_timeout(500)
    f=pg.evaluate("()=>window.__tree.View.Bookmarks.CameraObject['C-101CC.lua']")
    chk('17. renombrar reescribe el archivo', '"name"] = "Ala izq"' in f and '"name"] = "Tren aterrizaje"' in f, f[:200])
    chk('18. copia de seguridad del original (con el comentario)', 'comentario' in pg.evaluate("()=>window.__tree.View.Bookmarks.CameraObject['C-101CC.lua.c6d_backup']||''"))
    chk('19. se conservan edge_pos y fov', 'edge_pos' in f and '"fov"] = 85' in f)
    # borrar
    pg.locator('#bmBody .bmdel').nth(0).click(); pg.wait_for_timeout(500)
    f=pg.evaluate("()=>window.__tree.View.Bookmarks.CameraObject['C-101CC.lua']")
    chk('20. borrar quita el marcador y renumera', f.count('"name"')==1 and '[1] = {' in f and '[2] = {' not in f and 'Ala izq' in f, f)
    chk('21. la lista se actualiza', pg.locator('#bmBody .bmrow').count()==2)
    # deshacer
    pg.locator('#toast button').click(); pg.wait_for_timeout(500)
    f=pg.evaluate("()=>window.__tree.View.Bookmarks.CameraObject['C-101CC.lua']")
    chk('22. deshacer restaura el archivo anterior', f.count('"name"')==2, f.count('"name"'))
    # borrar el ultimo marcador de un mapa: archivo con lista vacia
    pg.locator('#bmBody .bmdel').nth(2).click(); pg.wait_for_timeout(500)
    f=pg.evaluate("()=>window.__tree.View.Bookmarks.terrains['Camera6DOF_Persian_Gulf.lua']")
    chk('23. borrar el unico deja CameraBookmarks vacio', 'CameraBookmarks = {' in f and '"name"' not in f, f)
    chk('24. sin errores de consola', not errs, errs)
    pg.screenshot(path='/tmp/bm_%s.png'%LG, full_page=False)
    pg.locator('#sec-marcadores').scroll_into_view_if_needed(); pg.locator('#sec-marcadores').screenshot(path='/tmp/bm_sec_%s.png'%LG)
    b.close()
print('RESULT',sum(res),'/',len(res))
