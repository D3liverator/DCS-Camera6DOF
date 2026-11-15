# v0.20.0: configurador, limites de la cabeza en cabina (Server.lua): leer los bloques ViewSettings["..."], cambiar limits_6DOF,
# anadir un avion desde su Views.lua (nombre interno del entry.lua), guardar y que Lua lo lea igual
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import json
from playwright.sync_api import sync_playwright
from lupa.lua51 import LuaRuntime
res = []
def chk(n, ok, i=''):
    res.append(ok); print(('PASS ' if ok else 'FAIL ') + n + (' | ' + str(i) if i != '' else ''))
SRV = open(os.path.join(FIX, 'hd', 'Server.lua'), newline='').read()
VIEWS = open(os.path.join(FIX, 'hd', 'Views.lua'), newline='').read()
ENTRY = 'declare_plugin("FA-18C", {})\nmake_flyable("FA-18C_hornet", current_mod_path..\'/Cockpit/\', {nil, old = 54}, current_mod_path..\'/comm.lua\')\n'
HIND = 'local function pilot() return {} end\nViewSettings = { Cockpit = { [1] = pilot() } }\n'
MOCK = '''()=>{
 const mkDir=(name,tree)=>({kind:'directory',name,tree,
  async *entries(){ for(const k of Object.keys(tree)) yield [k, typeof tree[k]==='string'?{kind:'file',name:k}:mkDir(k,tree[k])]; },
  getDirectoryHandle:async(n,o)=>{ if(!(n in tree)){ if(o&&o.create) tree[n]={}; else throw new Error('NotFound'); } return mkDir(n,tree[n]); },
  getFileHandle:async(n,o)=>{ if(!(n in tree)||typeof tree[n]!=='string'){ if(o&&o.create) tree[n]=''; else throw new Error('NotFound'); } const t=tree; return {kind:'file',name:n,getFile:async()=>({text:async()=>t[n],name:n}),createWritable:async()=>{let b='';return {write:async x=>{b=x},close:async()=>{t[n]=b}}}}; },
  removeEntry:async n=>{ delete tree[n]; }, queryPermission:async()=>'granted', requestPermission:async()=>'granted'});
 window.__inst={Config:{View:{'Server.lua':%s,'View.lua':'mouseSpeedCoeff = 1.0\\r\\n'}}, Mods:{aircraft:{'FA-18C':{'Views.lua':%s,'entry.lua':%s},'Mi-24P':{'Views.lua':%s},'Otro':{'x.lua':''}}}};
 window.__cfg={};
 window.__mk=mkDir; return 1;
}''' % (json.dumps(SRV), json.dumps(VIEWS), json.dumps(ENTRY), json.dumps(HIND))
lua = LuaRuntime(unpack_returned_tuples=True)
def luaLimits(text, name):
    lua.globals().TXT = text; lua.globals().NAME = name
    return lua.execute('''local f, e = loadstring(TXT); if not f then return 'ERR ' .. e end; local env = {pairs = pairs}; setfenv(f, env); local ok, er = pcall(f); if not ok then return 'ERR ' .. er end
      local v = env.ViewSettings[NAME]; if not v then return 'NIL' end; local l = v.Cockpit[1].limits_6DOF
      return string.format('%g %g %g %g %g %g %g', l.x[1], l.x[2], l.y[1], l.y[2], l.z[1], l.z[2], l.roll or -1)''')
with sync_playwright() as p:
    b = p.chromium.launch()
    pg = b.new_page(viewport={'width': 1300, 'height': 1000}); errs = []
    pg.on('pageerror', lambda e: errs.append(str(e)))
    pg.goto(HTMLURL); pg.wait_for_timeout(300)
    pg.evaluate(MOCK)
    pg.evaluate("()=>{ __c6.setDirs(window.__mk('DCS World', window.__inst), window.__mk('Config', window.__cfg)); return __c6.vwLoad(true) }")
    nx_go(pg, 'dcs', 'cabeza'); pg.wait_for_timeout(500)
    det = lambda: pg.inner_text('#nxDetail')
    pk = lambda n: (pg.locator('.nxpk', has_text=n).first.click(), pg.wait_for_timeout(150))
    chk('1. DCS > Cabeza en cabina, con una ficha por avion de Server.lua', 'Espacio para mover la cabeza' in det() and pg.locator('.nxpk', has_text='A-10A').count() >= 1)
    bl = pg.evaluate("()=>__c6.hd.blocks(__c6.VW.Server.cur).map(b=>[b.name,b.editable,!!b.lim])")
    chk('2. bloques: A-10A (con limites), F-15C (sin limites), Su-33 (alias, no editable)', ['A-10A', True, True] in bl and ['F-15C', True, False] in bl and ['Su-33', False, False] in bl, bl)
    pg.locator('.nxpk.add').click(); pg.wait_for_timeout(300)
    chk('3. lista de aviones de Mods\\aircraft con Views.lua (FA-18C y Mi-24P)', pg.evaluate("()=>[...document.querySelectorAll('#hdFolder option')].map(o=>o.value).filter(Boolean)") == ['FA-18C', 'Mi-24P'])
    pg.select_option('#hdFolder', 'Mi-24P'); pg.wait_for_timeout(300)
    chk('4. Mi-24P (ViewSettings con funciones): no se puede añadir y lo explica', pg.locator('#hdAdd').count() == 0 and 'funciones' in det())
    pg.select_option('#hdFolder', 'FA-18C'); pg.wait_for_timeout(300)
    chk('5. FA-18C: nombre interno del entry.lua', pg.locator('#hdName').input_value() == 'FA-18C_hornet')
    pg.locator('#hdAdd').click(); pg.wait_for_timeout(300)
    t = pg.evaluate("()=>__c6.VW.Server.cur")
    chk('6. añadido el bloque ViewSettings["FA-18C_hornet"] con los limites de serie del Views.lua', luaLimits(t, 'FA-18C_hornet') == '-0.13 0.3 -0.3 0.065 -0.18 0.18 90', luaLimits(t, 'FA-18C_hornet'))
    vals = ['-0.6', '0.8', '-0.6', '0.5', '-0.6', '0.6']
    for k, v in enumerate(vals):
        f = pg.locator('#nxHdGrid input.bmnum').nth(k); f.fill(v); f.dispatch_event('change')
    t = pg.evaluate("()=>__c6.VW.Server.cur")
    chk('7. cambiar los seis limites uno a uno (no se pisan entre si)', luaLimits(t, 'FA-18C_hornet') == '-0.6 0.8 -0.6 0.5 -0.6 0.6 90', luaLimits(t, 'FA-18C_hornet'))
    pk('F-15C'); f15 = pg.locator('#nxHdGrid input.bmnum').nth(3); f15.fill('0.4'); f15.dispatch_event('change')
    t = pg.evaluate("()=>__c6.VW.Server.cur")
    chk('8. F-15C (default_fighter_player sin limits_6DOF): parte de los de serie y se añaden al cambiar uno', luaLimits(t, 'F-15C') == '-0.05 0.45 -0.3 0.4 -0.22 0.22 90', luaLimits(t, 'F-15C'))
    ch = pg.evaluate("()=>__c6.hd.changes('Server').map(c=>[c.name,c.added])")
    nx_go(pg, 'dcs', 'carpetas'); card = pg.inner_text('.nxfile[data-k=Server]')
    chk('9. cambios: FA-18C añadido y F-15C cambiado (en la ficha de Server.lua)', ch == [['F-15C', False], ['FA-18C_hornet', True]] and '2 cambios respecto al original' in card and 'FA-18C_hornet' in pg.locator('.nxfile[data-k=Server] .chg').all_inner_texts()[-1] + pg.locator('.nxfile[data-k=Server] .chg').all_inner_texts()[0], (ch, card[:200]))
    pg.evaluate("()=>__c6.vwSave('Server')"); pg.wait_for_timeout(400)
    sv = pg.evaluate("()=>(window.__cfg.View||{})['Server.lua']||''")
    chk('10. guardar en Saved Games: copia completa con los bloques, que Lua lee', luaLimits(sv, 'FA-18C_hornet') == '-0.6 0.8 -0.6 0.5 -0.6 0.6 90' and 'ViewSettings["A-10A"]' in sv and 'Camera6DOF' in sv, sv[:80])
    pg.evaluate("()=>__c6.vwLoad(true)"); pg.wait_for_timeout(400)
    nx_go(pg, 'dcs', 'cabeza'); pg.wait_for_timeout(300)
    chk('11. al recargar se ven los bloques guardados', pg.locator('.nxpk', has_text='FA-18C_hornet').count() == 1)
    pk('FA-18C_hornet'); pg.locator('#nxDetail button', has_text='Quitar de Server.lua').click(); pg.wait_for_timeout(300)
    t = pg.evaluate("()=>__c6.VW.Server.cur")
    chk('12. Quitar el bloque añadido', 'FA-18C_hornet' not in t and luaLimits(t, 'F-15C') != 'NIL', t[-200:])
    chk('13. sin errores de JavaScript', not errs, errs[:3])
    b.close()
print('%d / %d' % (sum(res), len(res)))
