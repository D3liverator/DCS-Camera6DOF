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
    pg.evaluate("()=>{__c6.vwTab('view'); return __c6.vwLoad(true)}")
    pg.wait_for_timeout(300)
    chk('original leido, sin copia', pg.evaluate("()=>[!!__c6.VW.View.base, __c6.VW.View.savedText===null, __c6.VW.Server.base!==null]")==[True,True,True])
    chk('campos renderizados', pg.locator('#vwGroups .field').count()>40, pg.locator('#vwGroups .field').count())
    # editar via UI: sensibilidad del raton
    inp=pg.locator('#vwGroups .field', has_text='mouseSpeedCoeff').locator('input[type=number]').first
    inp.fill('0.3'); pg.wait_for_timeout(100)
    chk('UI edita valor', pg.evaluate("()=>__c6.vwChangeList('View').some(c=>c.name==='mouseSpeedCoeff'&&c.to===0.3)"))
    # boolean via UI
    pg.locator('#vwGroups .field', has_text='Cámara libre (F11)').locator('input[type=checkbox]').first.check()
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
    pg.click('#vwDrift button'); pg.wait_for_timeout(200)
    out=pg.evaluate("()=>__c6.VW.View.cur")
    chk('reconstruir: nuevo parametro + mis valores', 'NuevoParametro = 7.0' in out and 'mouseSpeedCoeff = 0.3' in out and 'FreeCameraFluctus = true' in out)
    # Server
    pg.click('#vwSeg button[data-k=Server]'); pg.wait_for_timeout(100)
    pg.locator('#vwGroups .field', has_text='Impedir que la cámara atraviese').locator('input[type=checkbox]').first.uncheck()
    pg.click('#vwSave'); pg.wait_for_timeout(300)
    s=pg.evaluate("()=>window.__cfg.View['Server.lua']")
    chk('Server guardado con CameraTerrainRestriction=false', 'CameraTerrainRestriction 		= false' in s.replace('\r',''), s[:200])
    # eliminar copia
    pg.click('#vwDelCopy'); pg.wait_for_timeout(200)
    chk('eliminar copia', pg.evaluate("()=>!('Server.lua' in window.__cfg.View)"))
    chk('sin errores JS', not errs, errs)
    b.close()
print(sum(res),'/',len(res))
