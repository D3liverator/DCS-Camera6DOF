#!/usr/bin/env python3
# Pasa una pagina de Touch Portal hecha con el plugin anterior (v28, opciones en espanol) al plugin v29 (en ingles, acciones
# fundidas): reescribe las acciones y los eventos del plugin que lleva dentro cada boton; la disposicion, los textos y los
# colores de los botones no se tocan. Los identificadores de los estados son los mismos, asi que los textos con
# ${value:camera6dof...} siguen valiendo.
# Uso: python3 dev/touchportal/pagina_v29.py <pagina.tpz2> <salida.tpz2>
import json, sys, zipfile, os, re
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen
src, out = sys.argv[1], sys.argv[2]
E = gen.build_entry()['categories'][0]
ACT = {a['id'].split('.')[-1]: a for a in E['actions']}
EVS = {e['id']: e for e in E['events']}
F = gen.fold
def es2en(L):                       # texto antiguo (espanol) o nuevo -> texto nuevo
    m = {}
    for row in L:
        m[F(row[0])] = row[0]
        if len(row) > 2 and row[2]: m[F(row[2])] = row[0]
    return m
by_cmd = lambda L: {row[1]: row[0] for row in L}
CH = {'camera.func': es2en(gen.CAM), 'camera.op': es2en(gen.CAMOP), 'speed.func': es2en(gen.SPEED), 'select.func': es2en(gen.SEL), 'bookmark.func': es2en(gen.BM),
      'route.func': es2en(gen.RT), 'dof.func': es2en(gen.DOF), 'dofset.key': es2en(gen.DOFKEY), 'dofset.mode': es2en(gen.DOFMODE), 'focusto.inst': es2en(gen.SWITCH)}
INST = es2en(gen.INST)
G = {'Instancia 1': 'Instance 1', 'Instancia 2': 'Instance 2', 'Destino actual': 'Active instance'}
V = {'En misión': 'In mission', 'Sin misión': 'No mission', 'Sin respuesta': 'Not responding', 'Desconectado': 'Disconnected', 'Objeto': 'Onboard', 'Externa': 'External',
     'Órbita libre': 'Free orbit', 'Otra': 'Other', 'Ninguna': 'None'}
stats = {'acciones': 0, 'eventos': 0}; warn = []
def vals_of(a): return {v['ID'].split('.')[-1]: v['VAL'] for v in a.get('kVals', [])}
def set_action(a, aid, vals):
    N = ACT[aid]
    a['kID'] = N['id']; a['kName'] = N['name']
    a['kmald'] = json.dumps(N['lines']['action'], ensure_ascii=False, separators=(',', ':'))
    a['kData'] = [dict(x) for x in N['data']]
    kv = []
    for x in N['data']:
        k = x['id'].split('.')[-1]; v = vals.get(k, x['default'])
        if x['type'] == 'choice' and v not in x['valueChoices']: warn.append('%s.%s: valor %r' % (aid, k, v)); v = x['default']
        kv.append({'VAL': v if x['type'] != 'number' else str(v), 'ID': x['id'], 'TYPE': x['type']})
    a['kVals'] = kv
    stats['acciones'] += 1
def conv_action(a):
    aid = a['kID'].split('.')[-1]; o = vals_of(a)
    inst = INST.get(F(o.get('inst', '')), 'Active instance')
    tr = lambda key, val: CH[key].get(F(val or ''), val)
    if aid in ('camera', 'speed', 'dof', 'dofset'):
        v = {k: (tr(aid + '.' + k, x) if aid + '.' + k in CH else x) for k, x in o.items()}; v['inst'] = inst; set_action(a, aid, v)
    elif aid == 'select': set_action(a, 'select', {'func': tr('select.func', o.get('func')), 'inst': inst})
    elif aid == 'view':
        cmd = dict((F(x), c) for x, c in gen.VIEW_OLD).get(F(o.get('func', '')))
        set_action(a, 'select', {'func': by_cmd(gen.SEL).get(cmd, o.get('func')), 'inst': inst})
    elif aid == 'bookmark': set_action(a, 'bookmark', {'func': tr('bookmark.func', o.get('func')), 'inst': inst})
    elif aid == 'bmgoto': set_action(a, 'bookmark', {'func': 'Go to number', 'num': o.get('num', 1), 'inst': inst})
    elif aid == 'route': set_action(a, 'route', {'func': tr('route.func', o.get('func')), 'inst': inst})
    elif aid == 'rtgoto': set_action(a, 'route', {'func': 'Play route number', 'num': o.get('num', 1), 'inst': inst})
    elif aid == 'rtkfgoto': set_action(a, 'route', {'func': 'Go to keyframe number', 'num': o.get('num', 1), 'inst': inst})
    elif aid == 'focusto': set_action(a, 'focusto', {'inst': tr('focusto.inst', o.get('inst'))})
    elif aid == 'target':
        c = F(o.get('choice', '')); set_action(a, 'focusto', {'inst': 'Target only: instance 1' if c == 'instancia 1' else 'Target only: instance 2' if c == 'instancia 2' else 'Target only: toggle'})
    elif aid == 'focus': set_action(a, 'focusto', {'inst': 'The other instance'})
    else: warn.append('accion desconocida: ' + a['kID'])
def conv_event(e):
    ev = EVS.get(e['kID'])
    if not ev: warn.append('evento desconocido: ' + e['kID']); return
    v = e.get('kVal', '')
    if ': ' in v: g, x = v.split(': ', 1); v = G.get(g, g) + ': ' + V.get(x, x)
    else: v = G.get(v, v)
    if v not in ev['valueChoices']: warn.append('%s: valor %r' % (e['kID'], v))
    e.update(kVal=v, kChoices=ev['valueChoices'], kVSI=ev['valueStateId'], kFormat=ev['format'], kName=ev['name'])
    stats['eventos'] += 1
DESC = {x['id']: x['desc'] for x in E['states']}
for k, g, ty, dsc, df, chs in gen.STATES:
    for i in (1, 2): DESC['camera6dof.i%d.%s' % (i, k)] = gen.SUBNAME[g] + ': ' + dsc
def walk(o):
    if isinstance(o, dict):
        k = o.get('kID')
        if isinstance(o.get('vari'), str) and o['vari'].startswith('camera6dof.') and 'varp' in o:      # condicion sobre un estado: su nombre
            if o['vari'] in DESC: o['varp'] = DESC[o['vari']]
            else: warn.append('estado desconocido en una condicion: ' + o['vari'])
        if isinstance(k, str) and k.startswith('camera6dof.act.') and 'kVals' in o: conv_action(o)
        elif isinstance(k, str) and k.startswith('camera6dof.ev.'): conv_event(o)
        for x in o.values(): walk(x)
    elif isinstance(o, list):
        for x in o: walk(x)
z = zipfile.ZipFile(src); d = json.loads(z.read('data.json').decode('utf-8'))
pages = [json.loads(p) for p in d['pages']]
for p in pages: walk(p)
d['pages'] = [json.dumps(p, ensure_ascii=False, separators=(',', ':')) for p in pages]
txt = json.dumps(d, ensure_ascii=False, separators=(',', ':'))
left = sorted(set(re.findall(r'(?:Instancia [12]|Destino actual|En misión|Sin respuesta|Desconectado)', txt)))
with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED) as w:
    for n in z.namelist():
        zi = zipfile.ZipInfo(n, date_time=(2026, 1, 1, 0, 0, 0)); zi.compress_type = zipfile.ZIP_DEFLATED
        w.writestr(zi, txt.encode('utf-8') if n == 'data.json' else z.read(n))
print('pagina: %d acciones y %d eventos del plugin pasados a la v%d' % (stats['acciones'], stats['eventos'], gen.VERSION))
if warn: print('AVISOS:', '; '.join(sorted(set(warn))[:10]))
if left: print('QUEDAN textos del plugin antiguo:', left)
sys.exit(1 if warn or left else 0)
