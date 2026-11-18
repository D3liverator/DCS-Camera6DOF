# Configurador: reconocer la carpeta que se conecta y lo que hay instalado en ella (carpetas de mentira, fakefs.js).
#   - vale Saved Games\DCS\Config, Saved Games\DCS (usa su Config) y Saved Games con una sola carpeta DCS*; lo demas se rechaza
#     sin crear nada (antes se aceptaba cualquier carpeta: no encontraba nada y guardaba en mal sitio);
#   - al cambiar a otra carpeta (la otra instancia) se carga SU configuracion y se guarda en ELLA (antes seguia con la anterior);
#   - lo reconocido: Camera6DOF.lua, los mandos anotados y, con Saved Games\DCS, la version del mod instalado;
#   - los aviones de la instalacion se buscan en Mods\aircraft y en CoreMods\aircraft.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import re
from playwright.sync_api import sync_playwright
fails = 0
def chk(n, ok, i=''):
    global fails
    if not ok: fails += 1
    print(('PASS ' if ok else 'FAIL ') + n + (('   [' + str(i)[:400] + ']') if i != '' else ''))
HERE = os.path.dirname(os.path.abspath(__file__))
CFG = open(FIX + 'cfg_usuario.lua', encoding='utf-8').read()                              # con ejes
PKG = open(ES + 'Saved Games/DCS/Config/Camera6DOF.lua', encoding='utf-8').read()         # sin ejes
VER = re.search(r"M\.VERSION = '([\d.]+)'", open(MOD + 'Scripts/Camera6DOF/shared.lua', encoding='utf-8').read()).group(1)
DEVS = 'return { fecha = "2026-11-18 19:00", dispositivos = { { nombre = "Controller (8BitDo)", ejes = { "JOY_X", "JOY_Y" }, botones = { "JOY_BTN1" } } } }'
def tree(cfg, ver=VER, hook=True, devs=True):
    c = {'options.lua': 'options = {}', 'View': {'Bookmarks': {}}}
    if cfg: c['Camera6DOF.lua'] = cfg
    if devs: c['Camera6DOF_Dispositivos.lua'] = DEVS
    t = {'Config': c, 'Logs': {}}
    if ver is not None:
        t['Scripts'] = {'Hooks': {'Camera6DOF-hook.lua': '--'} if hook else {}, 'Camera6DOF': {'shared.lua': "local M = {}\nM.VERSION = '%s'\n" % ver}}
    return t
with sync_playwright() as pw:
    b = pw.chromium.launch(); p = b.new_page(viewport={'width': 1320, 'height': 900}); errs = []
    p.on('pageerror', lambda e: errs.append(str(e))); p.on('console', lambda m: errs.append(m.text) if m.type == 'error' else None)
    p.add_init_script(open(HERE + '/fakefs.js', encoding='utf-8').read())
    def fresh(lang='es'):
        p.goto('file://' + HTML + '?lang=' + lang); p.wait_for_timeout(400)
    def put(name, t): p.evaluate('([n, t]) => { window[n] = t; }', [name, t])
    def pick(expr, btn='#btnCfg'):
        p.evaluate('window.__fs.pick = [%s]' % expr); p.click(btn); p.wait_for_timeout(350)
    axes = lambda: p.evaluate('Object.keys(window.__c6.state.axes).length')
    msg = lambda: p.evaluate('(document.querySelector("#msgLoad") || {}).innerText || ""').strip()
    btn = lambda: p.inner_text('#btnCfg').strip()
    def found():
        p.click('#tab-inicio'); p.wait_for_timeout(80)
        return p.evaluate('Array.from(document.querySelectorAll("#nxFound li")).map(l => [l.className, l.innerText])')
    rd = lambda name, path: p.evaluate('([n, q]) => __fs.read(window[n], q)', [name, path])

    # ---- la carpeta Config, como hasta ahora
    fresh(); put('T1', tree(CFG)); put('T2', tree(PKG))
    pick('__fs.dir("Config", T1.Config)', '#nxConnect')
    f = found()
    chk('K1. Saved Games\\DCS\\Config: carga su Camera6DOF.lua y dice lo que ha reconocido (archivo, mandos; el mod no se puede comprobar desde Config)',
        axes() == 7 and btn() == 'Config conectada' and [x[0] for x in f] == ['ok', 'ok', 'na'] and 'cargado' in f[0][1] and 'Mandos anotados por el mod: 1 (2026-11-18 19:00)' in f[1][1]
        and 'no se puede comprobar' in f[2][1] and rd('T1', 'Config/Camera6DOF profiles') == '<dir>' and not errs, (axes(), btn(), f, errs[:2]))
    # ---- cambiar a la Config de la otra instancia: se carga la suya y se guarda en ella
    pick('__fs.dir("Config", T2.Config)')
    a2 = axes()
    p.evaluate('window.__c6.state.deadzone = 0.123'); p.evaluate('saveFile()'); p.wait_for_timeout(200)
    chk('K2. cambio a la Config de la otra instancia: se carga SU configuracion (sin ejes) y lo que se guarda va a ELLA, no a la anterior',
        a2 == 0 and 'deadzone = 0.123' in rd('T2', 'Config/Camera6DOF.lua') and rd('T1', 'Config/Camera6DOF.lua') == CFG and msg() == '', (a2, msg(), 'deadzone = 0.123' in rd('T1', 'Config/Camera6DOF.lua')))
    # ---- con cambios sin guardar: no se pisa lo que hay en pantalla, se avisa y se guarda en la carpeta nueva
    p.evaluate('window.__c6.state.deadzone = 0.077; renderMain()')
    pick('__fs.dir("Config", T1.Config)')
    m3 = msg(); f3 = found(); a3 = axes()
    p.evaluate('saveFile()'); p.wait_for_timeout(200)
    chk('K3. cambio de carpeta con cambios sin guardar: no se carga la otra, se avisa y al guardar se escribe en la carpeta nueva',
        a3 == 0 and 'cambios sin guardar' in m3 and 'no se ha cargado' in f3[0][1] and f3[0][0] == 'no' and 'deadzone = 0.077' in rd('T1', 'Config/Camera6DOF.lua') and 'deadzone = 0.123' in rd('T2', 'Config/Camera6DOF.lua'), (a3, m3, f3[:1]))
    # ---- una carpeta sin Camera6DOF.lua: se mantiene lo de pantalla y se crea ahi al guardar
    put('T3', tree(None, devs=False))
    pick('__fs.dir("Config", T3.Config)')
    m4 = msg(); f4 = found(); st4 = p.inner_text('#top')
    p.evaluate('saveFile()'); p.wait_for_timeout(200)
    chk('K4. cambio a una carpeta sin Camera6DOF.lua: se dice, queda como «sin guardar» y al guardar se crea en ella',
        'no hay Camera6DOF.lua' in m4 and [x[0] for x in f4[:2]] == ['no', 'no'] and 'se creará al guardar' in f4[0][1] and 'Cambios sin guardar' in st4
        and 'deadzone = 0.077' in (rd('T3', 'Config/Camera6DOF.lua') or ''), (m4, f4, 'Cambios sin guardar' in st4))

    # ---- Saved Games\DCS: usa su Config y comprueba el mod instalado
    fresh(); put('T1', tree(CFG))
    pick('__fs.dir("DCS", T1)', '#nxConnect')
    f = found()
    chk('K5. Saved Games\\DCS: usa la Config de dentro (ahi van los perfiles, no en DCS), carga la configuracion y reconoce el mod instalado (v%s, la de este configurador)' % VER,
        axes() == 7 and btn() == 'DCS\\Config conectada' and [x[0] for x in f] == ['ok', 'ok', 'ok'] and ('v' + VER + ', la misma versión') in f[2][1]
        and rd('T1', 'Config/Camera6DOF profiles') == '<dir>' and rd('T1', 'Camera6DOF profiles') is None and msg() == '', (axes(), btn(), f, msg()))
    put('T4', tree(CFG, ver='0.30.1'))
    pick('__fs.dir("DCS.instancia1", T4)')
    m6 = msg(); f = found()
    chk('K6. un mod instalado de otra version: lo dice, con las dos versiones', f[2][0] == 'no' and 'v0.30.1' in f[2][1] and ('v' + VER) in f[2][1] and 'es la v0.30.1 y este configurador es de la v' + VER in m6 and btn() == 'DCS.instancia1\\Config conectada', f[2:])
    put('T5', tree(CFG, ver=None)); put('T6', tree(CFG, hook=False))
    pick('__fs.dir("DCS", T5)'); m = msg(); f = found()
    pick('__fs.dir("DCS", T6)'); f6 = found()
    chk('K7. sin el mod en Scripts: aviso de que no esta instalado; sin el hook en Scripts\\Hooks: aviso de que DCS no lo cargara',
        'no encuentro el mod' in m and f[2][0] == 'no' and 'no lo encuentro' in f[2][1] and f6[2][0] == 'no' and 'Camera6DOF-hook.lua' in f6[2][1], (m, f[2:], f6[2:]))

    # ---- Saved Games: una sola carpeta DCS = esa; varias = que se elija
    fresh(); put('SG1', {'DCS': tree(CFG), 'Otro juego': {'x.txt': 'x'}}); put('SG2', {'DCS': tree(CFG), 'DCS.instancia1': tree(PKG), 'Otro': {}})
    pick('__fs.dir("Saved Games", SG1)', '#nxConnect'); a1, b1 = axes(), btn()
    fresh(); put('SG2', {'DCS': tree(CFG), 'DCS.instancia1': tree(PKG), 'Otro': {}})
    pick('__fs.dir("Saved Games", SG2)', '#nxConnect'); m = msg()
    chk('K8. Saved Games: con una sola carpeta de DCS se usa esa; con varias no se conecta ninguna, se dice cuales hay y no se crea nada',
        a1 == 7 and b1 == 'DCS\\Config conectada' and 'varias carpetas de DCS (DCS, DCS.instancia1)' in m and axes() == 0 and 'Conectar' in btn()
        and p.evaluate('Object.keys(SG2).join()') == 'DCS,DCS.instancia1,Otro' and p.locator('#nxConnect').count() == 1, (a1, b1, m, btn()))
    # ---- la instalacion de DCS u otra carpeta cualquiera: no se aceptan y no se toca nada
    put('INST', {'bin': {}, 'Config': {'View': {'View.lua': '--'}}, 'Mods': {'aircraft': {'FA-18C': {'Views.lua': '--'}, 'Sin vistas': {}}},
                 'CoreMods': {'aircraft': {'F14': {'Views.lua': '--'}, 'ChinaAssetPack': {}}}})
    put('RND', {'fotos': {}, 'a.txt': 'a'})
    pick('__fs.dir("DCS World", INST)', '#nxConnect'); mi = msg()
    pick('__fs.dir("Documentos", RND)', '#nxConnect'); mr = msg()
    chk('K9. la carpeta de instalacion de DCS y una carpeta cualquiera se rechazan con su explicacion, sin crear nada en ellas',
        'instalación de DCS' in mi and 'Saved Games\\DCS' in mi and 'no parece la carpeta de DCS' in mr and p.evaluate('Object.keys(INST).join() + "|" + Object.keys(INST.Config).join() + "|" + Object.keys(RND).join()')
        == 'bin,Config,Mods,CoreMods|View|fotos,a.txt' and 'Conectar' in btn(), (mi, mr, btn()))
    # ---- una carpeta rechazada no desconecta la que ya habia
    pick('__fs.dir("Config", T1.Config)') if p.evaluate('typeof T1') != 'undefined' else None
    put('T1', tree(CFG)); pick('__fs.dir("Config", T1.Config)'); pick('__fs.dir("Documentos", RND)')
    chk('K10. una carpeta rechazada no desconecta la que ya estaba', btn() == 'Config conectada' and axes() == 7 and 'no parece' in msg(), (btn(), msg()))
    # ---- aviones de la instalacion: Mods\aircraft y CoreMods\aircraft
    p.evaluate('window.__c6.setDirs(__fs.dir("DCS World", INST), null)'); p.evaluate('hdScan()'); p.wait_for_timeout(300)
    ac = p.evaluate('hdMods.map(x => x.folder)')
    chk('K11. los aviones con Views.lua se buscan en Mods\\aircraft y en CoreMods\\aircraft', ac == ['F14', 'FA-18C'] and p.evaluate('hdModsErr') == '', ac)
    # ---- en ingles
    fresh('en'); put('T1', tree(CFG)); put('T4', tree(CFG, ver='0.30.1')); put('RND', {'a.txt': 'a'})
    pick('__fs.dir("Documents", RND)', '#nxConnect'); me = msg()
    pick('__fs.dir("DCS", T4)', '#nxConnect'); fe = found()
    chk('K12. en ingles: el rechazo y lo reconocido, traducidos', 'does not look like the DCS folder' in me and btn() == 'DCS\\Config connected' and 'loaded' in fe[0][1]
        and 'Controllers noted by the mod: 1' in fe[1][1] and 'Installed mod: v0.30.1; this configurator is for v' + VER in fe[2][1], (me, btn(), fe))
    chk('K13. sin errores de la pagina', not errs, errs[:3])
    b.close()
