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
    b=p.chromium.launch(); pg=b.new_page(viewport={'width':1300,'height':1000}); errs=[]
    pg.on('pageerror',lambda e:errs.append(str(e)))
    pg.goto(U); pg.wait_for_timeout(300)
    pg.evaluate(MOCK,None)
    ov=rd('orig_View.lua')
    pg.evaluate("""(F)=>{const inst={Config:{View:{'View.lua':F.ov,'Server.lua':F.os}}}; const d=(n,t)=>{const x=window.__mk(n,t); return x}; 
      const wrap=(h)=>{ h.queryPermission=async()=>window.__perm||'granted'; h.requestPermission=async()=>window.__perm||'granted'; return h };
      window.__inst=inst; __c6.setDirs(wrap(d('DCS World',inst)), d('Config',window.__cfg)); return __c6.vwLoad(true)}""",{'ov':ov,'os':rd('orig_Server.lua')})
    nx_go(pg,'dcs','carpetas')
    pg.evaluate("()=>__c6.vwSetDest('inst')"); pg.wait_for_timeout(200)
    chk('selector «Guardar en» visible y en instalación', pg.locator('#vwDest button[aria-pressed=true]').inner_text()=='Instalación de DCS')
    chk('el boton de guardar dice «en instalación» y hay aviso', 'en instalación' in pg.locator('#vwSave').inner_text() and 'Se escribe en el archivo de la instalación' in pg.inner_text('#nxDetail'))
    pg.evaluate("()=>__c6.vwSet('View','ExternalViewAngleMax','130')")
    pg.evaluate("()=>__c6.vwSave('View')"); pg.wait_for_timeout(300)
    t=pg.evaluate("()=>window.__inst.Config.View")
    chk('escribe View.lua de la instalación con el cambio', 'ExternalViewAngleMax' in t['View.lua'] and '130' in t['View.lua'].split('ExternalViewAngleMax')[1][:20], t['View.lua'][:120])
    chk('guarda el original como View.lua.c6d_original', t.get('View.lua.c6d_original')==ov)
    chk('no crea copia en Saved Games', 'View' not in pg.evaluate("()=>window.__cfg"))
    pg.evaluate("()=>__c6.vwLoad(true)"); pg.wait_for_timeout(200)
    chk('al recargar: 1 cambio respecto al original (el respaldo)', pg.evaluate("()=>__c6.vwChangeList('View').length")==1)
    chk('la ficha del archivo dice que esta modificado y ofrece restaurarlo', 'modificado por ti' in pg.inner_text('.nxfile[data-k=View]') and pg.locator('.nxfile[data-k=View] button[data-a=restinst]').count()==1)
    pg.evaluate("()=>__c6.vwSet('View','ExternalViewAngleMax','135')"); pg.evaluate("()=>__c6.vwSave('View')"); pg.wait_for_timeout(300)
    t=pg.evaluate("()=>window.__inst.Config.View")
    chk('segunda escritura: respaldo intacto', t.get('View.lua.c6d_original')==ov and '135' in t['View.lua'].split('ExternalViewAngleMax')[1][:20])
    pg.evaluate("()=>__c6.vwRestoreInst('View')"); pg.wait_for_timeout(300)
    t=pg.evaluate("()=>window.__inst.Config.View")
    chk('restaurar: original de vuelta y sin respaldo', t['View.lua']==ov and 'View.lua.c6d_original' not in t)
    chk('tras restaurar: 0 cambios', pg.evaluate("()=>__c6.vwChangeList('View').length")==0)
    # copia en Saved Games + guardar en instalacion: aviso
    pg.evaluate("()=>__c6.vwSetDest('saved')"); pg.evaluate("()=>__c6.vwSet('View','ExternalViewAngleMax','120')"); pg.evaluate("()=>__c6.vwSave('View')"); pg.wait_for_timeout(300)
    chk('Saved Games sigue funcionando', 'View.lua' in pg.evaluate("()=>window.__cfg.View||{}"))
    pg.evaluate("()=>__c6.vwSetDest('inst')"); pg.evaluate("()=>__c6.vwSet('View','ExternalViewAngleMax','125')"); pg.evaluate("()=>__c6.vwSave('View')"); pg.wait_for_timeout(300)
    chk('aviso: la copia de Saved Games manda', 'mientras exista' in pg.locator('#vwMsg').inner_text(), pg.locator('#vwMsg').inner_text())
    pg.evaluate("()=>__c6.vwRestoreInst('View')"); pg.wait_for_timeout(200)
    # sin permiso
    pg.evaluate("()=>{window.__perm='denied'}"); pg.evaluate("()=>__c6.vwSet('View','ExternalViewAngleMax','111')"); pg.evaluate("()=>__c6.vwSave('View')"); pg.wait_for_timeout(300)
    t=pg.evaluate("()=>window.__inst.Config.View")
    chk('sin permiso: no escribe y avisa', t['View.lua']==ov and 'permiso' in pg.locator('#vwMsg').inner_text())
    # DCS sustituye el archivo (actualizacion) dejando el respaldo viejo
    pg.evaluate("()=>{window.__perm='granted'; delete window.__cfg.View['View.lua']}")
    pg.evaluate("()=>__c6.vwSet('View','ExternalViewAngleMax','133')"); pg.evaluate("()=>__c6.vwSave('View')"); pg.wait_for_timeout(300)
    nv=ov.replace('ExternalViewAngleMin = 3.0','ExternalViewAngleMin = 2.0')
    pg.evaluate("(nv)=>{ window.__inst.Config.View['View.lua']=nv; }", nv)
    pg.evaluate("()=>__c6.vwLoad(true)"); pg.wait_for_timeout(300)
    chk('archivo sustituido por DCS: aviso', 'sustituido' in pg.locator('#vwMsg').inner_text(), pg.locator('#vwMsg').inner_text())
    chk('y la base es el original nuevo (0 cambios)', pg.evaluate("()=>__c6.vwChangeList('View').length")==0)
    pg.evaluate("()=>__c6.vwSet('View','ExternalViewAngleMax','131')"); pg.evaluate("()=>__c6.vwSave('View')"); pg.wait_for_timeout(300)
    t=pg.evaluate("()=>window.__inst.Config.View")
    chk('al guardar, el respaldo pasa a ser el original nuevo', t.get('View.lua.c6d_original')==nv, (t.get('View.lua.c6d_original') or '')[:60])
    chk('sin errores JS', not errs, errs)
    b.close()
