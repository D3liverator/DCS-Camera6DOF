# v0.23.0: configurador, cabinas medidas por el modo cabina (Config\Camera6DOF_Cabinas.lua, lo escribe el mod con hook_cabinas.lua):
# las lista en «Límites de la cabeza en cabina», con lo medido en cada lado; un avion sin bloque en Server.lua se añade con la copia
# de su Views.lua que guardo el mod y su caja se cambia como la de los demas
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import json, tempfile
from playwright.sync_api import sync_playwright
from lupa.lua51 import LuaRuntime
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
res = []
def chk(n, ok, i=''):
    res.append(ok); print(('PASS ' if ok else 'FAIL ') + n + (' | ' + str(i) if i != '' else ''))
SRV = open(os.path.join(FIX, 'hd', 'Server.lua'), newline='').read()
VIEWS = open(os.path.join(FIX, 'hd', 'Views.lua'), newline='').read()
# el archivo de cabinas, escrito por el propio mod
D = tempfile.mkdtemp(prefix='c6d_cab_') + '/'; os.makedirs(D + 'Config')
lua = LuaRuntime(unpack_returned_tuples=True)
lua.globals().D = D; lua.globals().VIEWS = VIEWS; lua.globals().MODF = SRC + 'Scripts/Camera6DOF/hook_cabinas.lua'
lua.execute('''
local H = { lfs = { writedir = function() return D end }, log = function() end }
assert(loadfile(MODF))()(H)
H.CBM.put('FA-18C_hornet', { fecha = '2026-11-13 01:30', firma = '1:2 - 3:4', escala = { px = -0.6, py = 0.3, pz = -0.25, yaw = 178, pitch = -120, roll = -90 }, retraso = 2,
  neutra = { px = 4.15, py = 0.7, pz = 0, yaw = 0, pitch = -15, roll = 0 }, topes = { atras = -0.13, delante = 0.28, abajo = -0.3, arriba = 0.065, derecha = -0.18 },
  desfases = { { 1211, 0.01, -0.02, 0.03 } }, carpeta = 'Mods\\\\aircraft\\\\FA-18C', views = VIEWS })
H.CBM.put('Nuevo', { fecha = '2026-11-13 01:31', topes = { arriba = 0.1 } })
''')
CAB = open(D + 'Config/Camera6DOF_Cabinas.lua', newline='').read()
lua.globals().TXT = CAB
back = lua.execute('local f = loadstring(TXT); setfenv(f, {}); local t = f(); return t["FA-18C_hornet"].topes.arriba .. " " .. tostring(t["FA-18C_hornet"].topes.izquierda) .. " " .. #t["FA-18C_hornet"].views')
chk('1. el mod escribe un archivo que Lua lee igual (topes y copia del Views.lua)', back == '0.065 nil %d' % len(VIEWS) or back.startswith('0.065 nil'), back)
MOCK = '''()=>{
 const mkDir=(name,tree)=>({kind:'directory',name,tree,
  async *entries(){ for(const k of Object.keys(tree)) yield [k, typeof tree[k]==='string'?{kind:'file',name:k}:mkDir(k,tree[k])]; },
  getDirectoryHandle:async(n,o)=>{ if(!(n in tree)){ if(o&&o.create) tree[n]={}; else throw new Error('NotFound'); } return mkDir(n,tree[n]); },
  getFileHandle:async(n,o)=>{ if(!(n in tree)||typeof tree[n]!=='string'){ if(o&&o.create) tree[n]=''; else { const e=new Error('NotFound'); e.name='NotFoundError'; throw e; } } const t=tree; return {kind:'file',name:n,getFile:async()=>({text:async()=>t[n],name:n}),createWritable:async()=>{let b='';return {write:async x=>{b=x},close:async()=>{t[n]=b}}}}; },
  removeEntry:async n=>{ delete tree[n]; }, queryPermission:async()=>'granted', requestPermission:async()=>'granted'});
 window.__inst={Config:{View:{'Server.lua':%s,'View.lua':'mouseSpeedCoeff = 1.0\\\\r\\\\n'}}, Mods:{aircraft:{}}};
 window.__cfg={'Camera6DOF_Cabinas.lua':%s};
 window.__mk=mkDir; return 1;
}''' % (json.dumps(SRV), json.dumps(CAB))
with sync_playwright() as p:
    b = p.chromium.launch()
    pg = b.new_page(viewport={'width': 1300, 'height': 1000}); errs = []
    pg.on('pageerror', lambda e: errs.append(str(e)))
    pg.goto(HTMLURL); pg.wait_for_timeout(300)
    pg.evaluate(MOCK)
    pg.evaluate("()=>{ __c6.setDirs(window.__mk('DCS World', window.__inst), window.__mk('Config', window.__cfg)); return __c6.vwLoad(true) }")
    nx_go(pg, 'dcs', 'cabeza'); pg.wait_for_timeout(600)
    det = lambda: pg.inner_text('#nxDetail')
    pk = lambda n: (pg.locator('.nxpk', has_text=n).first.click(), pg.wait_for_timeout(150))
    sec = pg.inner_text('.nxpick')
    chk('2. las cabinas medidas por el modo cabina, entre los aviones (marcadas «medido»)', 'FA-18C_hornet' in sec and 'Nuevo' in sec and 'medido' in sec, sec[-600:])
    pk('FA-18C_hornet'); card = pg.locator('#nxDetail')
    chk('3. lo medido de cada lado (y «—» en el que no se ha medido) y los límites de serie de su Views.lua', 'arriba 0.065' in card.inner_text() and 'izquierda —' in card.inner_text() and 'Límites de serie' in card.inner_text(), card.inner_text())
    pk('Nuevo')
    chk('4. avión sin copia de su Views.lua: lo explica y no deja añadirlo', 'no encontró el Views.lua' in det() and pg.locator('#nxDetail button', has_text='Cambiar su caja').count() == 0, det()[:300])
    pk('FA-18C_hornet'); card.locator('button:has-text("Cambiar su caja")').click(); pg.wait_for_timeout(400)
    t = pg.evaluate("()=>__c6.VW.Server.cur")
    chk('5. «Cambiar su caja» añade su bloque a Server.lua (copiado de la copia de su Views.lua)', 'ViewSettings["FA-18C_hornet"]' in t)
    blk = pg.locator('#nxHdGrid')
    labels = blk.locator('.bmfld').all_inner_texts()
    chk('6. en su caja, cada lado con lo medido al lado («medido 0.065» en arriba)', any('Arriba' in l and 'medido 0.065' in l for l in labels) and 'modo cabina (2026-11-13 01:30)' in det(), labels)
    f = blk.locator('input.bmnum').nth(3); f.fill('0.5'); f.dispatch_event('change')
    t = pg.evaluate("()=>__c6.VW.Server.cur")
    chk('7. se cambia la caja como la de cualquier bloque (arriba 0.5)', 'y = {-0.3, 0.5}' in t, t[-300:])
    chk('8. sin errores de JavaScript', not errs, errs[:3])
    b.close()
print('%d / %d' % (sum(res), len(res)))
