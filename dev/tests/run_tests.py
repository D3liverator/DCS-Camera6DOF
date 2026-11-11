#!/usr/bin/env python3
"""Ejecuta todas las pruebas de Camera6DOF y las compara con baseline.txt.

Uso:  python3 dev/tests/run_tests.py [-j N] [--update-baseline] [filtro...]

- Las pruebas del mod (t_*.py, test_*.py) reciben una copia de es/Saved Games/DCS/ en la que shared.lua carga primero
  fixtures/test_base.lua: los valores por defecto con los que se escribieron (los de la v0.3.44, antes de que el mod
  dejara de llevar valores por defecto). Asi cada prueba solo fija lo que le importa.
- Las del configurador (configurador/*.py) abren es/Camera6DOF-Configurador.html con Playwright (Chromium).
- baseline.txt guarda el resultado esperado de cada prueba (aprobadas / fallidas / errores). Algunas fallan a proposito
  (comprueban comportamientos antiguos que se cambiaron); lo importante es que nada empeore respecto a la linea base.
Requisitos: python3, lupa (pip install lupa), playwright (pip install playwright; navegador Chromium).
"""
import os, re, subprocess, sys, tempfile, shutil, concurrent.futures as cf
TESTS = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, TESTS)
from c6dpaths import MOD, FIX

def make_src(engine=None):
    d = tempfile.mkdtemp(prefix='c6d_src_') + '/'
    shutil.copytree(MOD, d, dirs_exist_ok=True)
    p = d + 'Scripts/Camera6DOF/shared.lua'
    s = open(p, encoding='utf-8').read()
    base = open(FIX + 'test_base.lua', encoding='utf-8').read()
    if engine: base = base.replace('return {', "return { engine = '%s'," % engine, 1)   # --engine hook: todo con el motor en el hook
    a = "    local cfg = {}\n    M.lastError = nil\n"
    assert a in s, 'shared.lua: no encuentro M.load'
    s = s.replace(a, a + "    merge(cfg, (loadstring or load)(TESTBASE)())   -- SOLO PRUEBAS\n")
    s = s.replace("local M = {}", "local M = {}\nlocal TESTBASE = [=====[" + base + "]=====]", 1)
    open(p, 'w', encoding='utf-8').write(s)
    return d

def run(path, src):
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
    return path, (p, f, e), fails

def main():
    argv = sys.argv[1:]
    jobs = 1; upd = False; filt = []; engine = None
    while argv:
        a = argv.pop(0)
        if a == '-j': jobs = int(argv.pop(0))
        elif a == '--update-baseline': upd = True
        elif a == '--engine': engine = argv.pop(0)   # --engine hook: todas con el motor en el hook (linea base aparte)
        else: filt.append(a)
    tests = sorted(f for f in os.listdir(TESTS) if re.match(r'(t_|test_).*\.py$', f))
    tests += sorted('configurador/' + f for f in os.listdir(TESTS + '/configurador') if f.endswith('.py'))
    if filt: tests = [t for t in tests if any(x in t for x in filt)]
    src = make_src(engine)
    res = {}
    with cf.ThreadPoolExecutor(max_workers=jobs) as ex:
        for path, r, fails in ex.map(lambda t: run(t, src), tests):
            res[path] = (r, fails)
            print('%-34s pass=%d fail=%d err=%d' % (path, *r), flush=True)
    shutil.rmtree(src, ignore_errors=True)
    bpath = os.path.join(TESTS, 'baseline.txt' if not engine else 'baseline_%s.txt' % engine)
    base = {}
    if os.path.exists(bpath):
        for l in open(bpath, encoding='utf-8'):
            m = re.match(r'(\S+) pass=(\d+) fail=(\d+) err=(\d+)', l)
            if m: base[m.group(1)] = tuple(map(int, m.group(2, 3, 4)))
    worse = []
    for t, ((p, f, e), fails) in sorted(res.items()):
        b = base.get(t)
        if b is None: print('NUEVA   %s pass=%d fail=%d err=%d' % (t, p, f, e)); continue
        if f > b[1] or e > b[2] or p < b[0]:
            worse.append(t); print('PEOR    %s: ahora pass=%d fail=%d err=%d, antes pass=%d fail=%d err=%d' % (t, p, f, e, *b))
            for l in fails: print('          ' + l)
    if upd:
        with open(bpath, 'w', encoding='utf-8') as fo:
            for t, ((p, f, e), _) in sorted({**{k: (v, []) for k, v in base.items()}, **res}.items()):
                fo.write('%s pass=%d fail=%d err=%d\n' % (t, p, f, e))
        print('baseline.txt actualizado')
    print('\n%d pruebas, %d peor que la linea base' % (len(res), len(worse)))
    sys.exit(1 if worse and not upd else 0)

if __name__ == '__main__':
    main()
