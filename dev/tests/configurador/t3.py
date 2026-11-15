import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))) if os.path.basename(os.path.dirname(os.path.abspath(__file__))) == 'configurador' else os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
from playwright.sync_api import sync_playwright
D=FIX+'vw/'
OUT=OUT
rd=lambda n: open(D+n,newline='').read()
files={'ov':rd('orig_View.lua'),'os':rd('orig_Server.lua'),'mv':rd('mod_View.lua')}
res=[]
def chk(n,ok,i=''):
    res.append(ok); print(('PASS ' if ok else 'FAIL ')+n+(' | '+str(i) if i!='' else ''))
MOCK='''
(F)=>{
 const mkFile=(name,txt)=>({kind:'file',name,getFile:async()=>({text:async()=>txt[name]}),createWritable:async()=>{let b='';return {write:async t=>{b=t},close:async()=>{txt[name]=b}}}});
 const mkDir=(name,tree)=>({kind:'directory',name,tree,
   getDirectoryHandle:async(n,o)=>{ if(!(n in tree)){ if(o&&o.create) tree[n]={}; else throw new Error('NotFound'); } return mkDir(n,tree[n]); },
   getFileHandle:async(n,o)=>{ if(!(n in tree)){ if(o&&o.create) tree[n]=''; else throw new Error('NotFound'); } const t=tree; return {kind:'file',name:n,getFile:async()=>({text:async()=>t[n]}),createWritable:async()=>{let b='';return {write:async x=>{b=x},close:async()=>{t[n]=b}}}}; },
   removeEntry:async n=>{ delete tree[n]; }, queryPermission:async()=>'granted', requestPermission:async()=>'granted'});
 window.__inst={Config:{View:{'View.lua':F.ov,'Server.lua':F.os}}};
 window.__cfg={};
 __c6.setDirs(mkDir('DCS World',window.__inst), mkDir('Config',window.__cfg));
}'''
with sync_playwright() as p:
    b=p.chromium.launch(); pg=b.new_page(viewport={'width':1400,'height':1000})
    errs=[]; pg.on('pageerror',lambda e:errs.append(str(e))); pg.on('dialog',lambda d:d.accept())
    pg.goto(HTMLURL)
    pg.evaluate(MOCK,files)
    pg.evaluate("()=>__c6.vwLoad(true)")
    nx_go(pg,'dcs'); pg.wait_for_timeout(300)
    def find(kind, text):                 # el grupo de View.lua / Server.lua (lista de la izquierda) que tiene ese parametro
        for k in pg.evaluate("(k)=>[...document.querySelectorAll('.nxrail button[data-item^=\"'+k+'.\"]')].map(b=>b.dataset.item)", kind):
            pg.click('.nxrail button[data-item="%s"]' % k); pg.wait_for_timeout(50)
            if text in pg.inner_text('#nxDetail'): return k
        return None
    chk('original leido, sin copia', pg.evaluate("()=>[!!__c6.VW.View.base, __c6.VW.View.savedText===null, __c6.VW.Server.base!==null]")==[True,True,True])
    ng=pg.locator('.nxrail button[data-item^="View."]').count(); g=find('View','mouseSpeedCoeff')
    chk('los grupos de View.lua en la lista, con sus campos', ng>=5 and g is not None and pg.locator('#nxDetail .f').count()>2, (ng,g))
    # editar via UI: sensibilidad del raton
    inp=pg.locator('#nxDetail .f', has_text='mouseSpeedCoeff').locator('input[type=number]').first
    inp.fill('0.3'); inp.dispatch_event('change'); pg.wait_for_timeout(100)
    chk('UI edita valor', pg.evaluate("()=>__c6.vwChangeList('View').some(c=>c.name==='mouseSpeedCoeff'&&c.to===0.3)"))
    # boolean via UI
    find('View','FreeCameraFluctus'); pg.locator('#nxDetail .f', has_text='FreeCameraFluctus').locator('input[type=checkbox]').first.check()
    chk('UI edita booleano', pg.evaluate("()=>__c6.vwChangeList('View').some(c=>c.name==='FreeCameraFluctus'&&c.to===true)"))
    pg.evaluate('()=>window.scrollTo(0,0)'); pg.screenshot(path=OUT+'shot_view.png')
    pg.click('#vwSave'); pg.wait_for_timeout(300)
    saved=pg.evaluate("()=>window.__cfg.View&&window.__cfg.View['View.lua']")
    chk('guardado en Config\\View\\View.lua', bool(saved) and saved.startswith('-- [Camera6DOF] Copia completa') and 'mouseSpeedCoeff = 0.3' in saved and 'mouseWheelSpeedLSO' in saved)
    chk('instalacion intacta', pg.evaluate("()=>window.__inst.Config.View['View.lua']")==files['ov'])
    # recargar: reconoce copia, sin deriva
    pg.evaluate("()=>__c6.vwLoad(true)"); pg.wait_for_timeout(200)
    chk('recarga: copia guardada y sin deriva', pg.evaluate("()=>{const d=__c6.vwDrift('View');return [__c6.VW.View.savedText!==null,d.stale,d.missing.length,__c6.VW.View.dirty]}")==[True,False,0,False])
    # simular actualizacion de DCS: cambia el original
    pg.evaluate("()=>{window.__inst.Config.View['View.lua']=window.__inst.Config.View['View.lua'].replace('CameraAnimationTime = 0.5','CameraAnimationTime = 0.5\\nNuevoParametro = 7.0'); return __c6.vwLoad(true)}"); pg.wait_for_timeout(200)
    d=pg.evaluate("()=>__c6.vwDrift('View')")
    chk('deteccion de actualizacion de DCS', d['stale'] is True and 'NuevoParametro' in d['missing'], d)
    pg.evaluate('()=>window.scrollTo(0,0)'); pg.screenshot(path=OUT+'shot_drift.png')
    nx_go(pg,'dcs','carpetas'); pg.locator('.nxfile[data-k=View] button', has_text='Reconstruir desde el original').click(); pg.wait_for_timeout(200)
    out=pg.evaluate("()=>__c6.VW.View.cur")
    chk('reconstruir: nuevo parametro + mis valores', 'NuevoParametro = 7.0' in out and 'mouseSpeedCoeff = 0.3' in out and 'FreeCameraFluctus = true' in out)
    # Server
    find('Server','CameraTerrainRestriction'); pg.locator('#nxDetail .f', has_text='CameraTerrainRestriction').locator('input[type=checkbox]').first.uncheck()
    pg.click('#vwSave'); pg.wait_for_timeout(300)
    s=pg.evaluate("()=>window.__cfg.View['Server.lua']")
    chk('Server guardado con CameraTerrainRestriction=false', 'CameraTerrainRestriction 		= false' in s.replace('\r',''), s[:200])
    # eliminar copia
    nx_go(pg,'dcs','carpetas'); pg.locator('.nxfile[data-k=Server] button[data-a=delcopy]').click(); pg.wait_for_timeout(200)
    chk('eliminar copia', pg.evaluate("()=>!('Server.lua' in window.__cfg.View)"))
    chk('sin errores JS', not errs, errs)
    b.close()
print(sum(res),'/',len(res))
