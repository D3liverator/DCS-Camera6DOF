#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Genera, a partir de dev/schema/opciones.py y del Config/Camera6DOF.lua del paquete:

  - el bloque ESQUEMA de shared.lua (reglas de saneado que aplica sanitize()),
  - dev/configurador/src/schema_gen.js (DEFAULTS, RULES, ORDER, KNOWN_KEYS del configurador),
  - la tabla «Referencia de opciones» del LEEME (entre marcas).

Uso:  python3 dev/schema/build.py           (escribe)
      python3 dev/schema/build.py --check   (solo comprueba que todo esta al dia; sale con 1 si no)
Necesita node (para leer el Camera6DOF.lua del paquete con el mismo lector que el configurador, que conserva el orden).
Despues de generar, reconstruye el configurador: sh dev/configurador/build.sh
"""
import json, os, re, runpy, subprocess, sys

DEV = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
REPO = os.path.dirname(DEV)
MOD = os.path.join(REPO, 'es', 'Saved Games', 'DCS')
SHARED = os.path.join(MOD, 'Scripts', 'Camera6DOF', 'shared.lua')
PKGCFG = os.path.join(MOD, 'Config', 'Camera6DOF.lua')
SRC = os.path.join(DEV, 'configurador', 'src')
LOGIC = os.path.join(SRC, 'logic_mod.js')
GENJS = os.path.join(SRC, 'schema_gen.js')
LEEME = os.path.join(REPO, 'es', 'LEEME.md')

TYPES = {'num', 'int', 'bool', 'enum', 'button', 'custom', 'removed'}
LUA_BEGIN = '-- >>> ESQUEMA (generado por dev/schema/build.py desde dev/schema/opciones.py: no editar a mano)'
LUA_END = '-- <<< ESQUEMA'
MD_BEGIN = '<!-- >>> OPCIONES (generado por dev/schema/build.py: no editar a mano) -->'
MD_END = '<!-- <<< OPCIONES -->'


def load_schema():
    ops = runpy.run_path(os.path.join(DEV, 'schema', 'opciones.py'))['OPCIONES']
    seen, errs = set(), []
    for o in ops:
        p, t = o.get('p'), o.get('t')
        if not p or t not in TYPES: errs.append('opcion sin ruta o con tipo desconocido: %r' % (o,))
        if p in seen: errs.append('opcion repetida: ' + p)
        seen.add(p)
        if not o.get('txt'): errs.append(p + ': falta txt')
        if t in ('num', 'int'):
            lo, hi, d = o.get('lo'), o.get('hi'), o.get('d')
            if lo is None or hi is None or lo > hi: errs.append(p + ': limites lo/hi')
            if o.get('dref'):
                if o['dref'] not in seen: errs.append(p + ': dref tiene que ir antes en la lista')
            elif not isinstance(d, (int, float)) or isinstance(d, bool) or not (lo <= d <= hi):
                errs.append(p + ': d fuera de limites')
        if t == 'bool' and not isinstance(o.get('d'), bool): errs.append(p + ': d tiene que ser true / false')
        if t == 'enum' and o.get('d') not in (o.get('v') or []): errs.append(p + ': d no esta en v')
    if errs:
        sys.exit('opciones.py:\n  ' + '\n  '.join(errs))
    return ops


def package_defaults():
    """Config/Camera6DOF.lua del paquete leido con parseLua del configurador (conserva el orden de las claves)."""
    js = open(LOGIC, encoding='utf-8').read()
    a = js.index('function parseLua(src){')
    b = js.index('\n}\n', a) + 3
    prog = js[a:b] + '\nconst fs=require("fs");process.stdout.write(JSON.stringify(parseLua(fs.readFileSync(process.argv[1],"utf8"))));\n'
    r = subprocess.run(['node', '-e', prog, PKGCFG], capture_output=True, text=True)
    if r.returncode != 0:
        sys.exit('no se puede leer ' + PKGCFG + ':\n' + r.stderr)
    return json.loads(r.stdout, object_pairs_hook=lambda kv: dict(kv))


def getp(o, path):
    for k in path.split('.'):
        if not isinstance(o, dict) or k not in o: return None
        o = o[k]
    return o


# ---------------------------------------------------------------- Lua
def lua_val(v):
    if v is None: return 'nil'
    if isinstance(v, bool): return 'true' if v else 'false'
    if isinstance(v, (int, float)): return num_str(v)
    if isinstance(v, str): return "'" + v.replace('\\', '\\\\').replace("'", "\\'") + "'"
    if isinstance(v, list): return '{ ' + ', '.join(lua_val(x) for x in v) + ' }'
    raise ValueError(v)


def num_str(v):
    if isinstance(v, float) and v.is_integer(): v = int(v)
    s = repr(v)
    return s


def lua_rules(ops):
    L = [LUA_BEGIN,
         '-- { ruta, tipo, valor de seguridad, lo / valores, hi, ruta del valor de seguridad }: ver applyRules()',
         'local RULES = {']
    for o in ops:
        t = o['t']
        if t == 'custom': continue
        f = [lua_val(o['p']), lua_val(t)]
        if t in ('num', 'int'):
            f += [lua_val(o.get('d')), lua_val(o['lo']), lua_val(o['hi'])]
            if o.get('dref'): f.append(lua_val(o['dref']))
        elif t == 'bool':
            f.append(lua_val(o['d']))
        elif t == 'enum':
            f += [lua_val(o['d']), lua_val(list(o['v']) + list(o.get('legacy', [])))]
        L.append('    { ' + ', '.join(f) + ' },')
    L.append('}')
    L.append(LUA_END)
    return '\n'.join(L)


# ---------------------------------------------------------------- JS
def js_key(k):
    return k if re.match(r'^[A-Za-z_$][A-Za-z0-9_$]*$', k) else json.dumps(k)


def js_val(v, ind=''):
    if isinstance(v, dict):
        if not v: return '{}'
        return '{ ' + ', '.join(js_key(k) + ': ' + js_val(x) for k, x in v.items()) + ' }'
    if isinstance(v, list):
        return '[' + ', '.join(js_val(x) for x in v) + ']'
    if isinstance(v, bool): return 'true' if v else 'false'
    if v is None: return 'null'
    if isinstance(v, (int, float)): return num_str(v)
    return "'" + v.replace('\\', '\\\\').replace("'", "\\'") + "'"


def js_gen(ops, defaults):
    L = ['/* ===== GENERADO por dev/schema/build.py desde dev/schema/opciones.py y Config/Camera6DOF.lua del paquete: no editar a mano ===== */',
         '/* Valores por defecto = Config\\Camera6DOF.lua del paquete */',
         'const DEFAULTS = {']
    keys = list(defaults.keys())
    for i, k in enumerate(keys):
        v = defaults[k]
        if isinstance(v, dict) and v and any(isinstance(x, dict) for x in v.values()) and k in ('axes', 'boost', 'speed_step'):
            L.append('  ' + js_key(k) + ': {')
            sub = list(v.keys())
            for j, sk in enumerate(sub):
                L.append('    ' + js_key(sk) + ': ' + js_val(v[sk]) + (',' if j < len(sub) - 1 else ''))
            L.append('  }' + (',' if i < len(keys) - 1 else ''))
        else:
            L.append('  ' + js_key(k) + ': ' + js_val(v) + (',' if i < len(keys) - 1 else ''))
    L.append('};')
    L.append('/* Reglas de normalización (los mismos límites que sanitize() de shared.lua): [ruta, tipo, valor de seguridad, lo | valores, hi, ruta del valor de seguridad] */')
    L.append('const RULES = [')
    for o in ops:
        t = o['t']
        if t == 'custom': continue
        f = [o['p'], t]
        if t in ('num', 'int'):
            f += [o.get('d'), o['lo'], o['hi']]
            if o.get('dref'): f.append(o['dref'])
        elif t == 'bool':
            f.append(o['d'])
        elif t == 'enum':
            f += [o['d'], list(o['v'])]          # los valores 'legacy' los acepta el mod, pero el configurador no los ofrece
        L.append('  ' + js_val(f) + ',')
    L.append('];')
    order = {}
    for o in ops:
        if o['t'] == 'removed': continue
        parts = o['p'].split('.')
        for n in range(1, len(parts)):
            parent, child = '.'.join(parts[:n]), parts[n]
            lst = order.setdefault(parent, [])
            if child not in lst: lst.append(child)
    L.append('/* Orden de las claves de cada tabla en el Camera6DOF.lua que escribe toLua */')
    L.append('const ORDER = {')
    for i, (k, v) in enumerate(order.items()):
        L.append('  ' + json.dumps(k) + ': ' + js_val(v) + (',' if i < len(order) - 1 else ''))
    L.append('};')
    known = []
    for o in ops:
        if o['t'] == 'removed' or o.get('extra'): continue
        top = o['p'].split('.')[0]
        if top not in known: known.append(top)
    L.append('/* Claves de primer nivel que el configurador conoce (las demás se conservan tal cual) */')
    L.append('const KNOWN_KEYS = ' + js_val(known) + ';')
    return '\n'.join(L) + '\n'


# ---------------------------------------------------------------- LEEME
def md_val(v):
    if v is None: return '—'
    if isinstance(v, bool): return '`true`' if v else '`false`'
    if isinstance(v, (int, float)): return num_str(v)
    if isinstance(v, str): return "`'" + v + "'`"
    if isinstance(v, dict) and 'src' in v:
        return '`' + v['src'] + '`' + (' (' + v['device'] + ')' if v.get('device') else '')
    if isinstance(v, list): return '`{ ' + ', '.join("'%s'" % x if isinstance(x, str) else str(x) for x in v) + ' }`'
    return 'ver texto'


def md_table(ops, defaults):
    L = [MD_BEGIN,
         '',
         '| Opción | Tipo y límites | Paquete | Si falta | Qué hace |',
         '|---|---|---|---|---|']
    for o in ops:
        t, p = o['t'], o['p']
        if t == 'removed': continue
        if t in ('num', 'int'):
            tl = ('número' if t == 'num' else 'entero') + ' de %s a %s' % (num_str(o['lo']), num_str(o['hi']))
            dflt = ('= `%s`' % o['dref']) if o.get('dref') else num_str(o['d'])
        elif t == 'bool':
            tl, dflt = '`true` / `false`', md_val(o['d'])
        elif t == 'enum':
            tl, dflt = ' / '.join("`'%s'`" % x for x in o['v']), md_val(o['d'])
        elif t == 'button':
            tl, dflt = 'botón', 'sin botón'
        else:
            tl, dflt = 'ver texto', '—'
        pv = getp(defaults, p)
        if t == 'custom' and isinstance(pv, (dict, list)) and p in ('axes', 'views.codes', 'zoom.in_cmd', 'zoom.out_cmd'): pv = 'ver texto'
        cell = md_val(pv) if pv != 'ver texto' else 'ver arriba'
        L.append('| `%s` | %s | %s | %s | %s |' % (p, tl, cell, dflt, o['txt'].replace('|', '\\|')))
    L.append('')
    L.append(MD_END)
    return '\n'.join(L)


def splice(text, begin, end, block, name):
    a, b = text.find(begin), text.find(end)
    if a < 0 or b < 0 or b < a:
        sys.exit('%s: no encuentro las marcas %r ... %r' % (name, begin, end))
    return text[:a] + block + text[b + len(end):]


def main():
    check = '--check' in sys.argv[1:]
    ops = load_schema()
    defaults = package_defaults()
    known = {o['p'] for o in ops}
    # una tabla vacia de Lua se lee como lista: si es un grupo del esquema (axes, instance...), es un grupo vacio
    def groups(o, pre):
        for k, v in list(o.items()):
            if v == [] and (pre + k == 'axes' or any(x['p'].startswith(pre + k + '.') for x in ops)): o[k] = {}
            elif isinstance(v, dict): groups(v, pre + k + '.')
    groups(defaults, '')
    unknown = []
    def walk(o, pre):
        for k, v in o.items():
            p = pre + k
            if p in known: continue
            if isinstance(v, dict) and (p == 'axes' or any(x['p'].startswith(p + '.') for x in ops)): walk(v, p + '.')
            else: unknown.append(p)
    walk(defaults, '')
    if unknown:
        sys.exit('Config/Camera6DOF.lua del paquete tiene opciones que no estan en dev/schema/opciones.py: ' + ', '.join(unknown))
    out = {}
    s = open(SHARED, encoding='utf-8').read()
    out[SHARED] = splice(s, '-- >>> ESQUEMA', LUA_END, lua_rules(ops), 'shared.lua')
    out[GENJS] = js_gen(ops, defaults)
    m = open(LEEME, encoding='utf-8').read()
    out[LEEME] = splice(m, '<!-- >>> OPCIONES', MD_END, md_table(ops, defaults), 'LEEME.md')
    stale = []
    for path, text in out.items():
        cur = open(path, encoding='utf-8').read() if os.path.exists(path) else None
        if cur != text:
            stale.append(os.path.relpath(path, REPO))
            if not check:
                with open(path, 'w', encoding='utf-8', newline='\n') as f: f.write(text)
    if check:
        if stale:
            print('FAIL esquema: sin regenerar: ' + ', '.join(stale) + ' (python3 dev/schema/build.py)')
            sys.exit(1)
        print('PASS esquema: todo al dia')
    else:
        print('esquema: ' + (('regenerado: ' + ', '.join(stale)) if stale else 'nada que cambiar'))


if __name__ == '__main__':
    main()
