import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))) if os.path.basename(os.path.dirname(os.path.abspath(__file__))) == 'configurador' else os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import json, sys
from playwright.sync_api import sync_playwright
D=FIX+'vw/'
OUT=OUT
rd=lambda n: open(D+n,newline='').read()
ov,mv,os_,ms=rd('orig_View.lua'),rd('mod_View.lua'),rd('orig_Server.lua'),rd('mod_Server.lua')
res=[]
def chk(name,ok,info=''):
    res.append(ok); print(('PASS ' if ok else 'FAIL ')+name+(' | '+str(info) if info!='' else ''))
with sync_playwright() as p:
    b=p.chromium.launch(); pg=b.new_page(viewport={'width':1300,'height':900})
    errs=[]; pg.on('pageerror',lambda e:errs.append(str(e))); pg.on('console',lambda m: errs.append(m.text) if m.type=='error' else None)
    pg.goto(HTMLURL)
    chk('carga sin errores', not errs, errs)
    r=pg.evaluate('''([ov])=>{const a=__c6.analyze(ov); const g=n=>a.vals.get(n);
      return {n:a.items.length, mouse:g('mouseSpeedCoeff'), ws:g('FreeCamera_speedWSNormal'), ad:g('FreeCamera_speedADNormal'), cm:g('CockpitMouseSpeedNormal'), fl:g('FreeCameraFluctus'), funcs:a.funcs.map(f=>f.name), step:g('ExternalAngleNormalDiscreteStep'), noJ:a.names.has('CameraJiggle'), dbg:a.names.has('debug_keys'), tab:g('QuakeParams')}}''',[ov])
    print(r)
    chk('evalua mouseSpeedCoeff y derivados', r['mouse']==0.45 and abs(r['ws']-277.7778)<1e-3 and abs(r['ad']-r['ws']*0.25)<1e-6 and abs(r['cm']-4.5)<1e-9, r)
    chk('funciones top-level (y las comentadas no cuentan)', r['funcs']==['NaturalHeadMoving','onDebugCommand'] and not r['noJ'], r['funcs'])
    chk('tablas no son editables', r['tab'] is None and r['dbg'])
    # modificado como copia guardada
    d=pg.evaluate('''([ov,mv])=>{__c6.vwApply('View',ov,mv); return {ch:__c6.vwChangeList('View').map(c=>c.name), dr:__c6.vwDrift('View')}}''',[ov,mv])
    print(d)
    exp={'mouseSpeedCoeff','ExternalViewAngleMin','ExternalViewAngleDefault','ExternalKeyboardZoomAcceleration','ExternalKeyboardAccelerationSlow','ExternalKeyboardAccelerationNormal','ExternalKeyboardAccelerationFast','ExternalMoveAcceleration','ExternalZoomBrakeTimeMax','CameraBookmarkAnimationTime','FreeCameraAngleIncrement','FreeCameraLeftRightIncrement','FreeCameraAltitudeIncrement','FreeCamera_AD_WS_coeff','ArcadeCameraFluctus','FlyByCameraFluctus','ObjectCameraFluctus','WeaponCameraFluctus','GroundCameraFluctus','NavyCameraFluctus','FreeCameraFluctus'}
    got=set(d['ch'])
    # incluir derivados que cambian por mouseSpeedCoeff etc.
    chk('cambios del usuario detectados', exp<=got, sorted(exp-got))
    chk('faltantes: mouseWheelSpeed*', set(d['dr']['missing'])=={'mouseWheelSpeedLSO','mouseWheelSpeedBOSS','mouseWheelSpeedHANGAR','mouseWheelSpeedSUPERCARRIER','mouseWheelSpeedBRIEFING_ROOM'}, d['dr']['missing'])
    chk('funciones propias', set(d['dr']['custom'])=={'CameraJiggle','CameraFloat'}, d['dr']['custom'])
    # reconstruir
    rb=pg.evaluate('''()=>{const r=__c6.vwRebuildText('View'); return r}''')
    open(D+'rebuilt_View.lua','w',newline='').write(rb['text'])
    print({k:rb[k] for k in ('kept','lost','funcs')})
    chk('reconstruccion conserva CRLF', '\r\n' in rb['text'] and '\n' not in rb['text'].replace('\r\n',''))
    # Server
    s=pg.evaluate('''([os_,ms])=>{__c6.vwApply('Server',os_,ms); return {ch:__c6.vwChangeList('Server'),dr:__c6.vwDrift('Server'),n:__c6.analyze(ms).items.length}}''',[os_,ms])
    chk('Server: solo CameraTerrainRestriction', [c['name'] for c in s['ch']]==['CameraTerrainRestriction'] and s['ch'][0]['from'] is True and s['ch'][0]['to'] is False, s['ch'])
    chk('Server: sin deriva', not s['dr']['missing'] and not s['dr']['extra'] and not s['dr']['custom'], s['dr'])
    # edicion puntual
    e=pg.evaluate('''([ov])=>{__c6.vwApply('View',ov,null); __c6.vwSet('View','mouseSpeedCoeff','0.3'); __c6.vwSet('View','FreeCameraFluctus','true'); __c6.vwSet('View','FreeCamera_speedWSNormal','500.0'); const F=__c6.VW.View; return {cur:F.cur, ch:__c6.vwChangeList('View').map(c=>c.name), out:__c6.vwOutText('View')}}''',[ov])
    open(D+'edited_View.lua','w',newline='').write(e['out'])
    print(e['ch'])
    chk('edicion puntual: 3 valores + derivados', {'mouseSpeedCoeff','FreeCameraFluctus','FreeCamera_speedWSNormal'}<=set(e['ch']), e['ch'])
    chk('marcador en 1a linea', e['out'].startswith('-- [Camera6DOF] Copia completa de View.lua'))
    chk('JS sin errores tras todo', not errs, errs)
    b.close()
print(sum(res),'/',len(res))
