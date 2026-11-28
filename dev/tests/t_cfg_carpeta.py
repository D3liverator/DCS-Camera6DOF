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

    # ---- Saved Games: una sola carpeta DCS = esa; varias = todas (v0.41.0: la principal se edita y las demas se actualizan al guardar)
    fresh(); put('SG1', {'DCS': tree(CFG), 'Otro juego': {'x.txt': 'x'}})
    pick('__fs.dir("Saved Games", SG1)', '#nxConnect'); a1, b1 = axes(), btn(); found()
    i1 = p.evaluate('document.querySelectorAll("#nxInst").length')
    chk('K8. Saved Games con una sola carpeta de DCS: se usa esa, como siempre (sin lista de instancias)', a1 == 7 and b1 == 'DCS\\Config conectada' and i1 == 0, (a1, b1, i1))
    inst = lambda: p.evaluate('Array.from(document.querySelectorAll("#nxInst li")).map(l => [l.className, l.innerText])')
    C2 = CFG.replace('udp_port = 47613', 'udp_port = 47614'); assert C2 != CFG
    fresh(); put('SG2', {'DCS.instancia1': tree(C2), 'DCS': tree(CFG), 'DCS.sinmod': {'Config': {'options.lua': 'options = {}'}}, 'Otro': {}})
    pick('__fs.dir("Saved Games", SG2)', '#nxConnect'); found(); L = inst()
    chk('K8b. Saved Games con varias: se conectan todas; la principal es DCS (se carga la suya) y de las demas se dice su puerto y si son iguales',
        axes() == 7 and btn() == 'DCS + DCS.instancia1 + DCS.sinmod conectada' and p.evaluate('window.__c6.state.udp_port') == 47613 and len(L) == 3 and L[0][0] == 'ok' and 'DCS: puerto 47613' in L[0][1]
        and L[1][0] == 'ok' and 'DCS.instancia1: puerto 47614' in L[1][1] and 'Misma' in L[1][1] and L[2][0] == 'na' and 'DCS.sinmod' in L[2][1] and 'puerto 47615' in L[2][1] and msg() == '', (btn(), L, msg()))
    p.evaluate('window.__c6.state.deadzone = 0.123'); p.evaluate('saveFile()'); p.wait_for_timeout(300)
    t0, t1, t2 = rd('SG2', 'DCS/Config/Camera6DOF.lua'), rd('SG2', 'DCS.instancia1/Config/Camera6DOF.lua'), rd('SG2', 'DCS.sinmod/Config/Camera6DOF.lua')
    chk('K8c. al guardar: la misma configuracion en las tres, cada una con su puerto (la que no tenia archivo, el siguiente)',
        'deadzone = 0.123' in t0 and 'udp_port = 47613' in t0 and t1 == t0.replace('udp_port = 47613', 'udp_port = 47614') and t2 == t0.replace('udp_port = 47613', 'udp_port = 47615')
        and p.evaluate('modDirty()') is False and not errs, (t0[:80], t1 == t0, errs[:2]))
    fresh(); put('SG3', {'DCS': tree(CFG), 'DCS.instancia1': tree(PKG.replace('udp_port = 47613', 'udp_port = 47650'))})
    pick('__fs.dir("Saved Games", SG3)', '#nxConnect'); found(); L = inst()
    p.evaluate('saveFile()'); p.wait_for_timeout(300); t1 = rd('SG3', 'DCS.instancia1/Config/Camera6DOF.lua'); found(); L2 = inst()
    chk('K8d. una instancia con otra configuracion: se avisa antes de guardar; al guardar se iguala y conserva su puerto',
        L[1][0] == 'no' and 'distinta' in L[1][1] and '47650' in L[1][1] and 'udp_port = 47650' in t1 and t1 == rd('SG3', 'DCS/Config/Camera6DOF.lua').replace('udp_port = 47613', 'udp_port = 47650')
        and L2[1][0] == 'ok', (L, L2))
    pick('__fs.dir("DCS", SG3.DCS)'); found()
    p.evaluate('window.__c6.state.deadzone = 0.2'); p.evaluate('saveFile()'); p.wait_for_timeout(300)
    chk('K8e. si despues se conecta una sola carpeta, se guarda solo en ella', p.evaluate('document.querySelectorAll("#nxInst").length') == 0 and 'deadzone = 0.2' in rd('SG3', 'DCS/Config/Camera6DOF.lua')
        and 'deadzone = 0.2' not in rd('SG3', 'DCS.instancia1/Config/Camera6DOF.lua'))
    # v0.45.2: un remote.port escrito a mano no puede acabar igual en dos instancias (la segunda no podria abrirlo)
    CR = CFG.replace('udp_port = 47613,', 'udp_port = 47613,\n    remote = { port = 47800 },'); assert CR != CFG
    fresh(); put('SG4', {'DCS': tree(CR), 'DCS.instancia1': tree(C2)})
    pick('__fs.dir("Saved Games", SG4)', '#nxConnect'); found()
    p.evaluate('saveFile()'); p.wait_for_timeout(300); t0, t1 = rd('SG4', 'DCS/Config/Camera6DOF.lua'), rd('SG4', 'DCS.instancia1/Config/Camera6DOF.lua'); found(); L = inst()
    chk('K8g. con remote.port escrito a mano: cada instancia lleva el suyo (a la misma distancia de su udp_port) y se dan por iguales',
        'port = 47800' in t0 and 'port = 47801' in t1 and 'udp_port = 47614' in t1 and 'port = 47800' not in t1 and L[1][0] == 'ok', (t0[-120:], t1[-120:], L))
    fresh('en'); put('SG2', {'DCS.instancia1': tree(C2), 'DCS': tree(CFG)}); pick('__fs.dir("Saved Games", SG2)', '#nxConnect'); found(); L = inst()
    chk('K8f. en ingles', len(L) == 2 and 'DCS: port 47613' in L[0][1] and 'Same configuration' in L[1][1] and 'connected' in btn(), (L, btn()))
    fresh()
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
    # ---- v0.41.3 (el usuario): Saved Games\DCS con una carpeta «bin» o «CoreMods» (de algun mod) se tomaba por la instalacion
    for extra in ({'bin': {}}, {'CoreMods': {}}, {'bin-mt': {}, 'CoreMods': {}}):
        fresh(); t = tree(CFG); t.update(extra); put('SGB', {'DCS': t}); pick('__fs.dir("DCS", SGB.DCS)', '#nxConnect')
        chk('K9b. Saved Games\\DCS con %s: se reconoce (no es la instalacion)' % '+'.join(extra), axes() == 7 and btn() == 'DCS\\Config conectada' and msg() == '', (btn(), msg()))
    fresh(); t = tree(None, devs=False); t['Config'] = {}; t['bin'] = {}; put('SGC', {'DCS': t}); pick('__fs.dir("DCS", SGC.DCS)', '#nxConnect')
    chk('K9c. una Saved Games\\DCS recien creada (Config vacia, Logs) con «bin»: tambien se acepta', btn() == 'DCS\\Config conectada' and msg() == '', (btn(), msg()))
    fresh()
    put('INST', {'bin': {}, 'Config': {'View': {'View.lua': '--'}}, 'Mods': {'aircraft': {'FA-18C': {'Views.lua': '--'}, 'Sin vistas': {}}},
                 'CoreMods': {'aircraft': {'F14': {'Views.lua': '--'}, 'ChinaAssetPack': {}}}})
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
    # ---- v0.40.0: estado del mod segun el log de la ultima sesion (Logs\Camera6DOF_Hook.log), solo con Saved Games\DCS
    LOGOLD = '10:00:00 Camera6DOF-hook v0.30.0 cargado\n10:00:01 AVISO: cosa vieja que no cuenta\n'
    LOG = LOGOLD + '\n'.join([
        '11:08:01  Camera6DOF-hook v%s cargado (hook)' % VER,
        '11:08:02 entrada directa: c6input.dll v1 cargada. Lectura directa: cada eje pasa a leerse del mando en cuanto se comprueba que da lo mismo que DCS',
        '11:09:00  onSimulationStart: configuracion recargada',
        '11:09:05 entrada directa: Controller (8BitDo) {AAAA-1} = mando 1 de la DLL (ejes JOY_X,JOY_Y,JOY_Z,JOY_RX,JOY_RY,JOY_RZ; 16 botones, 1 setas); ya comprobados: JOY_X JOY_Y',
        '11:09:05 entrada directa: Saitek Pro Flight Rudder Pedals {BBBB-2} = mando 2 de la DLL (ejes JOY_X,JOY_Y,JOY_RZ; 0 botones, 0 setas)',
        '11:09:30 entrada directa: JOY_RZ de Saitek Pro Flight Rudder Pedals: comprobado (14 lecturas iguales a las de DCS, diferencia media 0.002): desde ahora la camara lo lee directamente del mando',
        '11:10:00 entrada directa: DCS se quedo en -0.424 en JOY_RX de Controller (8BitDo) y el mando esta en +0.000 (eje colgado; ultimo valor de DCS hace 1.20 s)',
        '11:20:00 entrada directa: resumen: JOY_X (lectura directa): 900 lecturas con valor reciente de DCS, diferencia media 0.001 y maxima 0.010; DCS colgado 0 veces',
        '11:20:00 entrada directa: resumen: JOY_Z (por DCS): 3 lecturas con valor reciente de DCS, diferencia media 0.001 y maxima 0.010; DCS colgado 0 veces',
        '11:20:00 entrada directa: resumen: botones: 5 de 6 leidos del mando; DCS no aviso de soltar 0 veces', ''])
    def logst(text, ver=VER, lang='es', t=1794820000000):
        fresh(lang); tr = tree(CFG, ver=ver)
        if text is not None: tr['Logs'] = {'Camera6DOF_Hook.log': {'__file': True, 'v': text, 't': t}}
        put('TL', tr); pick('__fs.dir("DCS", TL)', '#nxConnect'); found()
        return p.evaluate('Array.from(document.querySelectorAll("#nxLog li")).map(l => [l.className, l.innerText])')
    g = logst(LOG); gt = ' | '.join(x[1] for x in g)
    chk('K14. con Saved Games\\DCS: la ultima sesion del log (version, mandos, ejes y botones leidos del mando, eje colgado sin efecto, sin avisos; la sesion anterior no cuenta)',
        [x[0] for x in g] == ['ok', 'ok', 'ok', 'ok'] and 'DCS cargó el mod v' + VER in g[0][1] and '11:08' in g[0][1] and 'en marcha (Controller (8BitDo), Saitek Pro Flight Rudder Pedals)' in g[1][1]
        and 'Ejes leídos del mando: 3; todavía por DCS (sin comprobar): 1' in g[1][1] and 'Botones leídos del mando: 5 de 6' in g[1][1] and '1 vez' in g[2][1] and 'no afectó' in g[2][1]
        and 'Sin avisos' in g[3][1] and 'cosa vieja' not in gt, g)
    g = logst(LOG + '11:30:00 AVISO: no hay ejes asignados\n11:31:00 ERROR en tick: algo\n', ver='9.9.9')
    chk('K15. otra version instalada que la que cargo DCS, y avisos en el log: lo dice y ensena el ultimo',
        g[0][0] == 'no' and 'DCS cargó la v' + VER + ' y la instalada es la v9.9.9' in g[0][1] and g[-1][0] == 'no' and 'Avisos en el log: 2' in g[-1][1] and 'ERROR en tick: algo' in g[-1][1], g)
    g1 = logst('12:00:00 Camera6DOF-hook v%s cargado\n12:00:01 entrada directa: no se pudo cargar c6input.dll (module not found): el mod sigue igual, leyendo por DCS\n' % VER)
    g2 = logst('12:00:00 Camera6DOF-hook v%s cargado\n12:00:01 entrada directa: desactivada (input_source = dcs): no se carga c6input.dll\n' % VER)
    chk('K16. DLL que no carga (aviso) o desactivada (nota); sin mision, lo dice', g1[1][0] == 'na' and 'no se llegó a entrar' in g1[1][1] and g1[2][0] == 'no' and 'no funcionó' in g1[2][1]
        and g2[2][0] == 'na' and 'desactivada' in g2[2][1], (g1, g2))
    g3 = logst(None); g4 = logst('basura sin sesiones\n'); fresh(); put('T1', tree(CFG)); pick('__fs.dir("Config", T1.Config)', '#nxConnect'); found()
    g5 = p.evaluate('document.querySelectorAll("#nxLog").length')
    chk('K17. sin log, con un log sin sesiones o con solo la carpeta Config: no se ensena nada de la sesion', g3 == [] and g4 == [] and g5 == 0, (g3, g4, g5))
    g = logst(LOG, lang='en')
    chk('K18. en ingles', len(g) == 4 and 'DCS loaded the mod v' + VER in g[0][1] and 'Axes read from the controller: 3' in g[1][1] and 'Buttons read from the controller: 5 of 6' in g[1][1]
        and '1 time ' in g[2][1] and 'No warnings in the log' in g[3][1], g)
    # v0.46.0: medida de tiempos (debug.timing): las lineas 'tiempos en' de la sesion, juntas
    TM = ('11:21:00  tiempos en 30 s: 2700 fotogramas | hook media 0.030 ms, max 0.25 | motor media 0.080 ms, max 0.60 | total media 0.110 ms, max 0.80 | fotogramas de mas de 1 ms: 0, de mas de 3 ms: 0 | reloj preciso (c6input.dll)\n'
          '11:21:30  tiempos en el ultimo tramo: 900 fotogramas | hook media 0.030 ms, max 0.25 | motor media 0.180 ms, max 4.10 | total media 0.210 ms, max 4.25 | fotogramas de mas de 1 ms: 3, de mas de 3 ms: 1 | reloj preciso (c6input.dll)\n')
    g = logst(LOG + TM); ge = logst(LOG + TM, lang='en'); gc = logst(LOG + TM.replace('reloj preciso (c6input.dll)', 'reloj de 1 ms (sin c6input.dll: las medias valen, los maximos y las cuentas no)'))
    chk('K20. con debug.timing: lo que tarda el mod en la sesion (media de todos los fotogramas, el peor y los que pasan de 1 y 3 ms); sin la DLL, solo la media; en ingles',
        len(g) == 5 and g[4][0] == 'na' and '3600 fotogramas' in g[4][1] and '0,14 ms de media' in g[4][1] and '4,25 ms el peor' in g[4][1] and 'de más de 1 ms: 3, de más de 3 ms: 1' in g[4][1]
        and '0.14 ms per frame on average' in ge[4][1] and '4.25 ms the worst' in ge[4][1] and 'over 3 ms: 1' in ge[4][1]
        and '0,14 ms de media' in gc[4][1] and 'el peor;' not in gc[4][1] and 'no se puede medir' in gc[4][1], (g[4:], ge[4:], gc[4:]))
    # ---- v0.41.0 (fase 3 de la lectura directa): «Soltar ejes colgados» solo se ensena si los mandos no se leen directamente
    fresh(); nx_go(p, 'avanzado', 'mod'); p.wait_for_timeout(100)
    h1 = p.evaluate('document.querySelector("#nxRelease").hidden')
    p.evaluate('set("input_source", "dcs")'); p.wait_for_timeout(80); h2 = p.evaluate('document.querySelector("#nxRelease").hidden')
    p.evaluate('set("input_source", "auto")'); p.wait_for_timeout(80); h3 = p.evaluate('document.querySelector("#nxRelease").hidden')
    nx_go(p, 'movimiento'); p.wait_for_timeout(100)
    chk('K19. axis_release: oculto con la lectura directa, visible bajo «Lectura de los mandos» con DCS, y ya no esta en Movimiento; se conserva al guardar',
        h1 is True and h2 is False and h3 is True and p.evaluate('document.querySelectorAll("#nxRelease").length') == 0
        and 'axis_release' in p.evaluate('toLua(window.__c6.state)'), (h1, h2, h3))
    chk('K13. sin errores de la pagina', not errs, errs[:3])
    b.close()
