# La pagina de Touch Portal del paquete (Camera6DOF-Airshow.tpz2) esta hecha para el plugin del paquete: cada accion del plugin
# que lleva dentro usa opciones que existen, cada evento un valor de los suyos, y cada estado que lee existe (fijo o por instancia).
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import json, re, zipfile
res = []
def chk(n, ok, i=''):
    res.append(ok); print(('PASS ' if ok else 'FAIL ') + n + (' | ' + str(i)[:300] if i != '' else ''))
z = zipfile.ZipFile(ES + 'TouchPortal/Camera6DOF.tpp')
E = json.loads(z.read('Camera6DOF/entry.tp').decode('utf-8'))['categories'][0]
tab = z.read('Camera6DOF/tablas.ps1').decode('utf-8-sig')
ACT = {a['id']: a for a in E['actions']}; EVS = {e['id']: e for e in E['events']}
per = [s['id'].split('.cur.')[1] for s in E['states'] if '.cur.' in s['id']]
ids = set(s['id'] for s in E['states']) | set('camera6dof.i%d.%s' % (i, k) for i in (1, 2) for k in per)
chk('T1. el plugin del paquete lleva entry.tp, plugin.ps1 y tablas.ps1, y las tablas tienen los mismos estados por instancia', {'Camera6DOF/entry.tp', 'Camera6DOF/plugin.ps1', 'Camera6DOF/tablas.ps1'} <= set(z.namelist())
    and sorted(re.findall(r"^\s*,@\('([a-z_0-9]+)'", tab, re.M)) == sorted(per), len(per))
d = json.loads(zipfile.ZipFile(ES + 'TouchPortal/Camera6DOF-Airshow.tpz2').read('data.json').decode('utf-8'))
bad, n = [], {'a': 0, 'e': 0}
def walk(o):
    if isinstance(o, dict):
        k = o.get('kID')
        if isinstance(k, str) and k.startswith('camera6dof.act.'):
            n['a'] += 1; a = ACT.get(k)
            if not a: bad.append('accion ' + k)
            else:
                dd = {x['id']: x for x in a['data']}
                for v in o.get('kVals', []):
                    x = dd.get(v['ID'])
                    if not x or (x['type'] == 'choice' and v['VAL'] not in x['valueChoices']): bad.append('%s = %r' % (v['ID'], v['VAL']))
        elif isinstance(k, str) and k.startswith('camera6dof.ev.'):
            n['e'] += 1; e = EVS.get(k)
            if not e or o.get('kVal') not in e['valueChoices'] or o.get('kVSI') != e['valueStateId']: bad.append('evento %s = %r' % (k, o.get('kVal')))
        for x in o.values(): walk(x)
    elif isinstance(o, list):
        for x in o: walk(x)
for p in d['pages']: walk(json.loads(p))
chk('T2. las %d acciones y los %d eventos de la pagina son del plugin del paquete, con opciones que existen' % (n['a'], n['e']), n['a'] > 40 and n['e'] > 100 and not bad, bad[:5])
s = json.dumps(d, ensure_ascii=False)
used = set(re.findall(r'camera6dof\.(?:cur|i1|i2)\.[a-z_0-9]+|camera6dof\.(?:target|focus)\b(?!to)', s))
chk('T3. los %d estados que lee la pagina existen' % len(used), len(used) > 30 and not (used - ids), sorted(used - ids)[:5])
chk('T4. no queda ningun texto del plugin anterior', not re.search(r'Instancia [12]|Destino actual|En misión', s))
sw = [b for col in json.loads(d['pages'][0])['BUTTONS'] for b in col if any(e.get('kID') == 'camera6dof.ev.switcher' for e in (b.get('E') or []))]
vals = [e.get('kVal') for b in sw for e in b['E'] if e.get('kID') == 'camera6dof.ev.switcher']
chk('T5. el boton SWITCHER: cambia de color con el evento del vigilante de cambio de ventana', len(sw) == 1 and vals == ['Running', 'Not running'], vals)
# ---- pagina de recorridos (Camera6DOF-Recorridos.tpz2, generada por dev/touchportal/pagina_recorridos.py)
dr = json.loads(zipfile.ZipFile(ES + 'TouchPortal/Camera6DOF-Recorridos.tpz2').read('data.json').decode('utf-8'))
pg = json.loads(dr['pages'][0]); bad, n = [], {'a': 0, 'e': 0}
walk(pg)
B = [b for r in pg['BUTTONS'] for b in r if b]
chk('R1. pagina de recorridos: %d acciones y %d eventos del plugin del paquete, con opciones que existen' % (n['a'], n['e']), n['a'] >= 15 and n['e'] >= 8 and not bad, bad[:5])
sr = json.dumps(dr, ensure_ascii=False)
usedr = set(re.findall(r'camera6dof\.(?:cur|i1|i2)\.[a-z_0-9]+', sr))
chk('R2. lee solo estados que existen, todos de la instancia activa', usedr and not (usedr - ids) and all('.cur.' in u for u in usedr), sorted(usedr))
insts = set(re.findall(r'"VAL": "([^"]*)", "ID": "camera6dof\.act\.\w+\.inst"', json.dumps(pg, ensure_ascii=False)))
evv = set(e.get('kVal', '').split(':')[0] for b in B for e in b['E'] if e.get('KEY_TYPE') == 'PLUGIN_EVENT')
chk('R3. todas las ordenes y eventos van a la instancia activa (vale con una o con dos instancias)', insts == {'Active instance'} and evv == {'Active instance'}, (insts, evv))
funcs = set(v['VAL'] for b in B for a in b['A'] for v in a.get('kVals', []) if v['ID'] == 'camera6dof.act.route.func')
allrt = set(dict((x['id'], x) for x in ACT['camera6dof.act.route']['data'])['camera6dof.act.route.func']['valueChoices'])
want = {'Previous route', 'Next route', 'Play', 'Choose: previous keyframe', 'Choose: next keyframe', 'Take: chosen keyframe', 'Add keyframe', 'Insert keyframe after',
        'Replace keyframe', 'Delete current keyframe', 'New route', 'Delete last keyframe', 'Stop', 'Loop (on / off)',
        'Speed: faster (leg to the chosen keyframe)', 'Speed: slower (leg to the chosen keyframe)'}   # v40: velocidad del tramo
chk('R4. como la pagina Airshow: flechas que eligen y centro que toma (recorrido y keyframe); sin los botones de recorrido N / keyframe N', funcs == want, (sorted(want - funcs), sorted(funcs - want)))
emp = [x for r in pg['BUTTONS'] for x in r if not x]
chk('R5b. las casillas vacias son {} como en las paginas de Touch Portal (con null deja de dibujar la pagina)', len(pg['BUTTONS']) == 15 and all(len(r) == 15 for r in pg['BUTTONS']) and all(x == {} for x in emp), set(map(repr, emp)))
cells = sum(b['COLS'] * b['ROWS'] for b in B)
chk('R5. la rejilla (%dx%d) esta entera, sin botones que se pisen' % (pg['KEY_COLUMNS'], pg['KEY_ROWS']), cells == pg['KEY_COLUMNS'] * pg['KEY_ROWS'], cells)
ev = lambda k: [e.get('kVal') for b in B for e in b['E'] if e.get('kID') == 'camera6dof.ev.' + k]
chk('R6. reproduciendo y bucle cambian de color; el recorrido, el keyframe actual y por donde va se refrescan (eventos A y B)',
    ev('rt_play') == ['Active instance: On', 'Active instance: Off'] and ev('rt_loop') == ['Active instance: On', 'Active instance: Off']
    and len(ev('rtinfo')) == 14 and all(x in sr for x in ('camera6dof.cur.rt_spd', 'camera6dof.cur.rt_name', 'camera6dof.cur.rt_cur', 'camera6dof.cur.rt_kf', 'camera6dof.cur.rt_prev_name', 'camera6dof.cur.rt_next_name', 'camera6dof.cur.rt_kf_prev', 'camera6dof.cur.rt_kf_next')), (ev('rt_play'), ev('rt_loop'), len(ev('rtinfo'))))
import subprocess, tempfile
tmp = tempfile.mktemp(suffix='.tpz2')
subprocess.run([__import__('sys').executable, REPO + 'dev/touchportal/pagina_recorridos.py', tmp], check=True, capture_output=True)
same = json.loads(zipfile.ZipFile(tmp).read('data.json').decode('utf-8')) == dr; os.remove(tmp)
chk('R7. la pagina del paquete es la que genera pagina_recorridos.py con el plugin actual', same)
print('%d / %d' % (sum(res), len(res)))
