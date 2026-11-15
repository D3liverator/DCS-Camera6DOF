import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))) if os.path.basename(os.path.dirname(os.path.abspath(__file__))) == 'configurador' else os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import json
from playwright.sync_api import sync_playwright
U=HTMLURL
V=FIX+'vw/'; OUT=OUT
rd=lambda n: open(V+n,newline='').read()
res=[]
def chk(n,ok,i=''):
    res.append(ok); print(('PASS ' if ok else 'FAIL ')+n+(' | '+str(i) if i!='' else ''))
MOCK='''(F)=>{
 const mkDir=(name,tree)=>({kind:'directory',name,tree,
  async *entries(){ for(const k of Object.keys(tree)) yield [k, typeof tree[k]==='string'?{kind:'file',name:k}:{kind:'directory',name:k}]; },
  getDirectoryHandle:async(n,o)=>{ if(!(n in tree)){ if(o&&o.create) tree[n]={}; else throw new Error('NotFound'); } return mkDir(n,tree[n]); },
  getFileHandle:async(n,o)=>{ if(!(n in tree)){ if(o&&o.create) tree[n]=''; else throw new Error('NotFound'); } const t=tree; return {kind:'file',name:n,getFile:async()=>({text:async()=>t[n],name:n}),createWritable:async()=>{let b='';return {write:async x=>{b=x},close:async()=>{t[n]=b}}}}; },
  removeEntry:async n=>{ delete tree[n]; }});
 window.__cfg={}; window.__mk=mkDir; return window.__cfg;
}'''
with sync_playwright() as p:
    b=p.chromium.launch()
    pg=b.new_page(viewport={'width':1300,'height':900}); errs=[]
    pg.on('pageerror',lambda e:errs.append(str(e))); pg.on('console',lambda m: errs.append(m.text) if m.type in('error','warning') else None)
    pg.goto(U); pg.wait_for_timeout(300); nx_go(pg,'movimiento','tacto')
    # 1500 m/s via UI
    inp=pg.locator('.field',has_text='Velocidad de traslación').locator('input[type=number]').first
    inp.fill('1500'); chk('speed.move 1500 aceptado', pg.evaluate("()=>__c6.state.speed.move")==1500)
    chk('aviso ámbar fuera del deslizador', pg.locator('.beyond-note:visible').count()>=1)
    # roundtrip con opciones desconocidas
    r=pg.evaluate('''()=>{const canon=o=>JSON.stringify(o,(k,v)=>{if(v&&typeof v==='object'&&!Array.isArray(v)){const w=Object.assign({},v);if('src' in w&&!('invert' in w))w.invert=false;const r={};Object.keys(w).sort().forEach(x=>{r[x]=w[x]});return r}return v});const c=__c6.mergeConfig({foo:{a:1,b:'x y',c:[1,2]},bar:true,axes:{forward:{src:'JOY_Y',invert:true,mode:'unsigned',scale:2,deadzone:0.1,expo:-0.4,minus:{src:'JOY_Z',device:'pad',mode:'unsigned'}},zoom:{src:'JOY_SLIDER1'}},active_layers:['CameraFree','Otra'],device_patterns:['a b','x'],boost:{move:{button:{src:'JOY_BTN5',device:'gamepad'},factor:0.5,toggle:true,ramp:2}},level:{button:{src:'JOY_BTN1'},rate:120,smoothing:1},speed:{move:1500,turn:900},zoom:{mode:'axis',axis_mode:'rate',rate:3}});
      const t=__c6.toLua(c); const c2=__c6.mergeConfig(__c6.parseLua(t)); return {same:canon(c)===canon(c2), same2:__c6.toLua(c2)===t, t}}''')
    chk('toLua→parseLua sin pérdida (con desconocidas)', r['same'] and r['same2'], r['t'][-300:] if not r['same'] else '')
    # cargar ese texto en la UI: chips y aviso de desconocidas
    pg.evaluate("(t)=>__c6.loadText(t,'x.lua',null)", r['t'])
    nx_go(pg,'avanzado','mod'); adv=pg.inner_text('#nxDetail'); nx_go(pg,'movimiento','ejes')
    chk('desconocidas listadas en Avanzado y los ejes del archivo en Movimiento', 'foo' in adv and 'JOY_SLIDER1' in pg.inner_text('.nxbind[data-path="axes.zoom"]'))
    nx_go(pg,'movimiento','mandos')
    chk('patron de dispositivo propio como chip', 'a b' in pg.inner_text('#nxDetail'))
    chk('active_layers (quitada en la v0.10.0) no se conserva', pg.evaluate("()=>__c6.state.active_layers===undefined"))
    # editar patrones
    pg.locator('#nxDetail .chip button').first.click()
    chk('quitar chip actualiza estado', 'a b' not in pg.evaluate("()=>__c6.state.device_patterns"))
    # zoom toggle estructural + minus
    pg.evaluate("()=>{__c6.loadText('return { axes = { zoom = { src = \\'JOY_X\\' } } }','y.lua',null)}")   # el zoom del paquete trae opciones del eje (las abriria ya)
    nx_go(pg,'movimiento','ejes'); nx_hand(pg,'axes.up','JOY_RZ','pedales'); chk('asignar un eje a mano lo crea', pg.evaluate("()=>__c6.state.axes.up")=={'src':'JOY_RZ','device':'pedales'}, pg.evaluate("()=>__c6.state.axes.up"))
    nx_go(pg,'movimiento','ejes')
    pg.locator('#nxax_zoom_minus').check(); chk('minus creado', bool(pg.evaluate("()=>__c6.state.axes.zoom.minus && __c6.state.axes.zoom.minus.src")))
    chk('sin errores consola', not errs, errs)
    # perfiles con mock FS
    pg.evaluate("()=>__c6.loadText('return {}','z.lua',null)")
    cfg=pg.evaluate(MOCK, None)
    pg.evaluate("()=>{ __c6.setDirs(null, window.__mk('Config',window.__cfg)); }")
    pg.evaluate("async()=>{ const d=window.__mk('Config',window.__cfg); await __c6.setDirs(null,d); }")
    # usar pfAttach vía función global no exportada: evaluate en ámbito de página
    pg.evaluate("async()=>{ await pfAttach(window.__mk('Config',window.__cfg)); }")
    chk('carpeta perfiles creada', pg.evaluate("()=>'Camera6DOF profiles' in window.__cfg"))
    turn=lambda v: (nx_go(pg,'movimiento','tacto'), pg.locator('.field',has_text='Velocidad de giro').locator('input[type=number]').first.fill(v), nx_go(pg,'avanzado','perfiles'), pg.wait_for_timeout(100))
    turn('77')
    pg.click('#pfSaveAs'); pg.fill('#profName','Caza'); pg.click('#profNameOk'); pg.wait_for_timeout(300)
    pf=pg.evaluate("()=>window.__cfg['Camera6DOF profiles']")
    chk('perfil guardado como archivo', 'Caza.lua' in pf and 'turn = 77' in pf['Caza.lua'], list(pf))
    turn('10')
    pg.select_option('#profSel','Caza'); pg.click('#pfLoad'); pg.wait_for_timeout(200)
    chk('cargar perfil', pg.evaluate("()=>__c6.state.speed.turn")==77)
    pg.click('#toast button'); pg.wait_for_timeout(100)
    chk('deshacer carga', pg.evaluate("()=>__c6.state.speed.turn")==10)
    pg.select_option('#profSel','Caza'); pg.click('#pfRename'); pg.fill('#profName','Peli'); pg.click('#profNameOk'); pg.wait_for_timeout(200)
    chk('renombrar', list(pg.evaluate("()=>window.__cfg['Camera6DOF profiles']"))==['Peli.lua'])
    pg.click('#pfDelete'); pg.wait_for_timeout(200)
    chk('eliminar', pg.evaluate("()=>Object.keys(window.__cfg['Camera6DOF profiles'])")==[])
    pg.click('#toast button'); pg.wait_for_timeout(200)
    chk('deshacer eliminar', pg.evaluate("()=>Object.keys(window.__cfg['Camera6DOF profiles'])")==['Peli.lua'])
    # guardar archivo principal en Config
    pg.click('#btnSave'); pg.wait_for_timeout(300)
    chk('Guardar crea Camera6DOF.lua en Config', 'return {' in pg.evaluate("()=>window.__cfg['Camera6DOF.lua']||''"))
    chk('estado guardado tras guardar', pg.evaluate("()=>document.querySelector('#status .pill').textContent")=='Guardado')
    # descarga fallback
    nx_go(pg,'avanzado','archivo')
    with pg.expect_download() as d: pg.click('#btnDownload')
    chk('descarga Camera6DOF.lua', d.value.suggested_filename=='Camera6DOF.lua')
    chk('sin errores consola (2)', not errs, errs)
    b.close()
    # capturas y overflow
    b=p.chromium.launch(); 
    for scheme in ('light','dark'):
        for w,h in ((1280,800),(700,800),(390,800)):
            c=b.new_context(viewport={'width':w,'height':h},color_scheme=scheme); pg=c.new_page(); e2=[]
            pg.on('pageerror',lambda e:e2.append(str(e))); pg.on('console',lambda m: e2.append(m.text) if m.type=='error' else None)
            pg.goto(U); pg.add_style_tag(content='html{scroll-behavior:auto!important}'); pg.wait_for_timeout(300)
            pg.screenshot(path=f'{OUT}mod-{w}-{scheme}.png')
            h1=pg.evaluate('document.documentElement.scrollWidth>innerWidth')
            for v, it in (('movimiento','ejes'),('funciones','speed'),('resumen',None),('avanzado','mod')):
                nx_go(pg, v, it); pg.wait_for_timeout(100); h1 = h1 or pg.evaluate('document.documentElement.scrollWidth>innerWidth')
                if w==1280: pg.screenshot(path=f'{OUT}{v}-{w}-{scheme}.png')
            if w<1180:
                nx_go(pg,'movimiento','tacto'); pg.click('#btnSheet'); pg.wait_for_timeout(400); pg.screenshot(path=f'{OUT}sheet-{w}-{scheme}.png'); pg.keyboard.press('Escape'); pg.wait_for_timeout(300)
            # DCS con mock completo
            pg.evaluate(MOCK,None)
            pg.evaluate("""(F)=>{const inst={Config:{View:{'View.lua':F.ov,'Server.lua':F.os}}}; const d=(n,t)=>window.__mk(n,t); window.__inst=inst; __c6.setDirs(d('DCS World',inst), d('Config',window.__cfg)); return __c6.vwLoad(true)}""",{'ov':rd('orig_View.lua'),'os':rd('orig_Server.lua')})
            nx_go(pg,'dcs','carpetas')
            pg.evaluate("([m])=>{__c6.vwSet('View','mouseSpeedCoeff','0.3');__c6.vwSet('View','FreeCameraFluctus','true')}",[0])
            pg.wait_for_timeout(300); pg.screenshot(path=f'{OUT}dcs-{w}-{scheme}.png')
            pg.evaluate("()=>__c6.render()"); nx_go(pg,'dcs','zoom'); pg.wait_for_timeout(100)
            h2=pg.evaluate('document.documentElement.scrollWidth>innerWidth')
            chk(f'sin scroll horizontal {scheme} {w}', not h1 and not h2, (h1,h2))
            chk(f'sin errores consola {scheme} {w}', not e2, e2)
            c.close()
    b.close()
print(sum(res),'/',len(res))
