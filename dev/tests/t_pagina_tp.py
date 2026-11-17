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
print('%d / %d' % (sum(res), len(res)))
