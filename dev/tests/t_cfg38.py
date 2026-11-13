import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))) if os.path.basename(os.path.dirname(os.path.abspath(__file__))) == 'configurador' else os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import tempfile, os, shutil
from playwright.sync_api import sync_playwright
from lupa.lua51 import LuaRuntime
H=HTMLURL
_adj='/mnt/user-data/attachments/cfea6f39-1481-577a-88fd-f6c67662dcf3/ee654e47-Camera6DOF.lua'
# la configuracion del usuario de entonces; si no esta (otra sesion), la del paquete con stabilize = 0.9 (dev/tests/fixtures)
user=open(_adj if os.path.exists(_adj) else os.path.join(os.path.dirname(os.path.abspath(__file__)),'fixtures','cfg38_usuario.lua'),encoding='utf-8').read()
def chk(n,ok,i=''): print(('PASS ' if ok else 'FAIL ')+n+(' | '+str(i) if i!='' else ''))
with sync_playwright() as p:
    b=p.chromium.launch(); pg=b.new_page(viewport={'width':1300,'height':1000}); errs=[]
    pg.on('pageerror',lambda e:errs.append(str(e)))
    pg.goto(H)
    chk('defaults sticky / view_transition', pg.evaluate("()=>JSON.stringify([__c6.state.sticky,__c6.state.view_transition,__c6.state.track.approach])"))
    lua=pg.evaluate("(t)=>__c6.toLua(__c6.mergeConfig(__c6.parseLua(t)))",user)
    for k in ('sticky =','view_transition =','approach = 4','switch_margin = 25','hop_hold = 10'):
        chk('generado contiene '+k, k in lua)
    ln=[l for l in lua.split('\n') if 'track =' in l or 'level =' in l]; print('\n'.join(ln))
    chk('conserva stabilize 0.9 del usuario', 'stabilize = 0.9' in lua)
    lua2=pg.evaluate("(t)=>__c6.toLua(__c6.mergeConfig(__c6.parseLua(t)))","return { sticky = { button = { src = 'JOY_BTN3', device = 'vkb' } }, view_transition = { duration = 0 }, track = { approach = 0 } }")
    chk('boton sticky y duration 0 se respetan', "sticky = { button = { src = 'JOY_BTN3', device = 'vkb' }" in lua2 and 'duration = 0,' in lua2 and 'approach = 0,' in lua2, [l for l in lua2.split('\n') if 'sticky' in l or 'view_tr' in l])
    pg.locator('text=Botones').first.click(); pg.wait_for_timeout(300)
    chk('tarjeta Seguimiento fijo visible', pg.locator('text=Seguimiento fijo').count()>=1)
    chk('campo del viaje de la vista de avion visible', pg.locator('text=Viaje de la vista de avión').count()>=1)
    el=pg.locator('text=Previsión (aviones que se acercan)').first; el.scroll_into_view_if_needed()
    pg.screenshot(path='/tmp/w37/cfg_track.png')
    el=pg.locator('text=Viaje de la vista de avión').first; el.scroll_into_view_if_needed()
    pg.screenshot(path='/tmp/w37/cfg_vt.png')
    chk('sin errores JS', not errs, errs)
    b.close()
open('/tmp/w37/gen.lua','w').write(lua)
# el mod lee el archivo generado
D=tempfile.mkdtemp()+'/'
for sub in ('Scripts/Camera6DOF','Config','Logs'): os.makedirs(D+sub)
shutil.copy(MOD+'Scripts/Camera6DOF/shared.lua',D+'Scripts/Camera6DOF/shared.lua')
open(D+'Config/Camera6DOF.lua','w').write(lua2)
L=LuaRuntime(); L.globals().D=D
r=L.execute("package.preload['lfs']=function() return {writedir=function() return D end, attributes=function() return nil end, mkdir=function() end} end; local S=dofile(D..'Scripts/Camera6DOF/shared.lua'); local c=S.load(); return tostring(S.lastError)..' '..tostring(c.sticky.button and c.sticky.button.src)..' '..c.view_transition.duration..' '..c.track.approach..' '..c.track.hop_hold")
chk('el mod lee el archivo: '+str(r), 'JOY_BTN3 0 0 10' in str(r))
