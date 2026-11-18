#!/usr/bin/env python3
"""Ejecuta las pruebas de Camera6DOF y las compara con baseline.txt.

Uso:  python3 dev/tests/run_tests.py [-j N] [--cambios] [--si-cambia] [--update-baseline] [--tiempos] [filtro...]

- Las pruebas del mod (t_*.py, test_*.py) reciben una copia de es/Saved Games/DCS/ en la que shared.lua carga primero
  fixtures/test_base.lua: los valores por defecto con los que se escribieron (los de la v0.3.44, antes de que el mod
  dejara de llevar valores por defecto). Asi cada prueba solo fija lo que le importa.
- Las del configurador (configurador/*.py y las t_*.py que abren el HTML) usan Playwright (Chromium).
- baseline.txt guarda el resultado esperado de cada prueba (aprobadas / fallidas / errores): nada debe empeorar.
- Desde la v0.15.0 (para no repetir trabajo en cada version):
    --cambios          solo los grupos de pruebas a los que afectan los archivos cambiados respecto al ultimo commit (y los no
                       versionados): scripts del mod -> pruebas del mod; configurador o esquema -> las del configurador;
                       Actualizar -> t_actualizar. Si cambia algo comun (este archivo, el arnes, las rutas), todas.
    --si-cambia        no hace nada si la ultima pasada COMPLETA fue buena y los archivos de es/ y dev/ no han cambiado desde
                       entonces (lo usa dev/release.sh: las pruebas no se repiten al montar la version).
    --update-baseline  actualiza baseline.txt; si la ultima pasada completa es de estos mismos archivos, no las repite.
    --tiempos          lista de las pruebas mas lentas.
Requisitos: python3, lupa (pip install lupa), playwright (pip install playwright; navegador Chromium).
"""
import hashlib, json, os, re, subprocess, sys, tempfile, shutil, time, concurrent.futures as cf
TESTS = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, TESTS)
from c6dpaths import MOD, FIX, REPO
STAMP = os.path.join(TESTS, '.ultima_pasada.json')      # no se versiona (.gitignore)
TIMES = {}

def make_src():
    d = tempfile.mkdtemp(prefix='c6d_src_') + '/'
    shutil.copytree(MOD, d, dirs_exist_ok=True)
    p = d + 'Scripts/Camera6DOF/shared.lua'
    s = open(p, encoding='utf-8').read()
    base = open(FIX + 'test_base.lua', encoding='utf-8').read()
    a = "    local cfg = {}\n    M.lastError = nil\n"
    assert a in s, 'shared.lua: no encuentro M.load'
    s = s.replace(a, a + "    merge(cfg, (loadstring or load)(TESTBASE)())   -- SOLO PRUEBAS\n")
    s = s.replace("local M = {}", "local M = {}\nlocal TESTBASE = [=====[" + base + "]=====]", 1)
    open(p, 'w', encoding='utf-8').write(s)
    return d

def run(path, src):
    t0 = time.time()
    args = [sys.executable, path] + ([src] if not path.startswith('configurador/') else [])
    try:
        r = subprocess.run(args, cwd=TESTS, capture_output=True, text=True, timeout=900)
        out = r.stdout + r.stderr
    except subprocess.TimeoutExpired:
        out = 'Traceback: TIMEOUT'
    p = len(re.findall(r'^\s*PASS|PASS ', out, re.M))
    f = out.count('FAIL')
    e = len(re.findall(r'Traceback|Error', out))
    fails = [l.strip() for l in out.splitlines() if 'FAIL' in l or 'Traceback' in l][:6]
    TIMES[path] = time.time() - t0
    return path, (p, f, e), fails

def tree_hash():
    """Huella de lo que se prueba: todos los archivos de es/ y dev/ (sin cachés ni la marca)."""
    h = hashlib.sha1()
    for top in ('es', 'dev'):
        for root, dirs, files in os.walk(os.path.join(REPO, top)):
            dirs[:] = sorted(d for d in dirs if d not in ('__pycache__', 'node_modules'))
            for f in sorted(files):
                p = os.path.join(root, f)
                if p == STAMP or f.endswith('.pyc'): continue
                h.update(os.path.relpath(p, REPO).encode()); h.update(b'\0')
                with open(p, 'rb') as fh: h.update(fh.read())
    return h.hexdigest()

def group_of(t):
    """mod / cfg / ps1: a que grupo pertenece una prueba (por lo que abre)."""
    if t.startswith('configurador/'): return 'cfg'
    if t == 't_actualizar.py': return 'ps1'
    s = open(os.path.join(TESTS, t), encoding='utf-8').read()
    return 'cfg' if re.search(r'playwright|HTMLURL|\bHTML\b', s) else 'mod'

def changed_groups(tests):
    """Grupos (y pruebas sueltas) a los que afectan los archivos cambiados; None = todas."""
    try:
        a = subprocess.run(['git', 'status', '--porcelain', '-uall'], cwd=REPO, capture_output=True, text=True, check=True).stdout
    except Exception:
        return None
    files = [l[3:].split(' -> ')[-1].strip().strip('"') for l in a.splitlines() if l.strip()]
    groups, single = set(), set()
    for f in files:
        b = os.path.basename(f)
        if f.startswith('dev/tests/'):
            rel = f[len('dev/tests/'):]
            if rel in tests: single.add(rel)
            elif rel.startswith('fixtures/') or b in ('baseline.txt',) or b.startswith('.'): pass
            elif b.startswith('harness') or b.endswith('_pre.lua'): groups.add('mod')
            else: return None                                   # run_tests.py, c6dpaths.py...: todas
        elif f.startswith('es/Saved Games/DCS/Scripts/Camera6DOF/shared.lua') or f.startswith('dev/schema/') or f.startswith('es/Saved Games/DCS/Config/'):
            groups.update(('mod', 'cfg'))                       # el esquema y la configuracion del paquete: el mod y el configurador
        elif f.startswith('es/Saved Games/DCS/Scripts/') or f.startswith('dev/grabador/'): groups.add('mod')
        elif f.startswith('dev/configurador/') or f == 'es/Camera6DOF-Configurador.html': groups.add('cfg')
        elif f.startswith('es/Actualizar'): groups.add('ps1')
        elif f.startswith('es/TouchPortal/') or f.startswith('dev/touchportal/'): groups.add('ps1'); single.add('t_streamdeck.py')   # t_actualizar mira la version del plugin; el de Stream Deck usa sus tablas
        elif f.startswith('es/StreamDeck/') or f.startswith('dev/streamdeck/'): single.add('t_streamdeck.py')
    return groups, single

def main():
    argv = sys.argv[1:]
    jobs = max(2, (os.cpu_count() or 2)); upd = False; filt = []; only_changed = False; if_changed = False; show_times = bool(os.environ.get('C6D_TIMES'))
    while argv:
        a = argv.pop(0)
        if a == '-j': jobs = int(argv.pop(0))
        elif a == '--update-baseline': upd = True
        elif a == '--cambios': only_changed = True
        elif a == '--si-cambia': if_changed = True
        elif a == '--tiempos': show_times = True
        else: filt.append(a)
    tests = sorted(f for f in os.listdir(TESTS) if re.match(r'(t_|test_).*\.py$', f))
    tests += sorted('configurador/' + f for f in os.listdir(TESTS + '/configurador') if f.endswith('.py'))
    every = list(tests)
    if filt: tests = [t for t in tests if any(x in t for x in filt)]
    if only_changed:
        ch = changed_groups(set(tests))
        if ch is not None:
            groups, single = ch
            tests = [t for t in tests if t in single or group_of(t) in groups]
            print('--cambios: grupos %s%s -> %d de %d pruebas' % (sorted(groups) or '-', (' + ' + ', '.join(sorted(single))) if single else '', len(tests), len(every)))
    full = tests == every
    bpath = os.path.join(TESTS, 'baseline.txt')
    base = {}
    if os.path.exists(bpath):
        for l in open(bpath, encoding='utf-8'):
            m = re.match(r'(\S+) pass=(\d+) fail=(\d+) err=(\d+)', l)
            if m: base[m.group(1)] = tuple(map(int, m.group(2, 3, 4)))
    stamp = None
    try: stamp = json.load(open(STAMP, encoding='utf-8'))
    except Exception: pass
    th = tree_hash()
    res = None
    if full and stamp and stamp.get('hash') == th and (if_changed and stamp.get('ok') or upd):
        if if_changed and not upd:
            print('pruebas: sin cambios desde la ultima pasada completa (%d pruebas, buena): no se repiten' % len(stamp['res']))
            sys.exit(0)
        res = {t: (tuple(r), []) for t, r in stamp['res'].items()}           # --update-baseline con los resultados de la ultima pasada
        print('pruebas: se usan los resultados de la ultima pasada completa (mismos archivos)')
    if res is None:
        if not tests: print('ninguna prueba que pasar'); sys.exit(0)
        src = make_src()
        res = {}
        with cf.ThreadPoolExecutor(max_workers=jobs) as ex:
            for path, r, fails in ex.map(lambda t: run(t, src), tests):
                res[path] = (r, fails)
                print('%-34s pass=%d fail=%d err=%d' % (path, *r), flush=True)
        shutil.rmtree(src, ignore_errors=True)
    worse = []
    for t, ((p, f, e), fails) in sorted(res.items()):
        b = base.get(t)
        if b is None: print('NUEVA   %s pass=%d fail=%d err=%d' % (t, p, f, e)); continue
        if f > b[1] or e > b[2] or p < b[0]:
            worse.append(t); print('PEOR    %s: ahora pass=%d fail=%d err=%d, antes pass=%d fail=%d err=%d' % (t, p, f, e, *b))
            for l in fails: print('          ' + l)
    gone = [t for t in base if t not in every]
    if upd:
        with open(bpath, 'w', encoding='utf-8') as fo:
            for t, ((p, f, e), _) in sorted({**{k: (v, []) for k, v in base.items() if k in every}, **res}.items()):
                fo.write('%s pass=%d fail=%d err=%d\n' % (t, p, f, e))
        print('baseline.txt actualizado' + (' (fuera: %s)' % ', '.join(gone) if gone else ''))
        th = tree_hash()                                                     # baseline.txt ha cambiado
    if full:
        bad = [t for t, ((p, f, e), _) in res.items() if f or e]
        ok = (not worse or upd)
        try: json.dump({'hash': th, 'ok': ok, 'res': {t: list(r) for t, (r, _) in res.items()}}, open(STAMP, 'w', encoding='utf-8'))
        except Exception: pass
        if bad: print('con fallos (en la linea base): ' + ', '.join(sorted(bad)))
    if show_times and TIMES:
        for t, d in sorted(TIMES.items(), key=lambda x: -x[1])[:15]: print('  %6.1f s  %s' % (d, t))
        print('  total %.0f s de CPU' % sum(TIMES.values()))
    print('\n%d pruebas, %d peor que la linea base' % (len(res), len(worse)))
    sys.exit(1 if worse and not upd else 0)

if __name__ == '__main__':
    # las pruebas dejan sus carpetas temporales: cada pasada en una carpeta propia, que se borra al acabar (antes se acumulaban
    # decenas de miles en /tmp y llenaban el disco)
    _tmp = tempfile.mkdtemp(prefix='c6d_pasada_')
    os.environ['TMPDIR'] = _tmp
    try:
        main()
    finally:
        shutil.rmtree(_tmp, ignore_errors=True)
