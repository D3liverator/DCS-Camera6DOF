# Cablea las filas de profundidad de campo (6-8) de la pagina de Touch Portal del usuario con las acciones y eventos del plugin.
# Uso: python3 dev/touchportal/pagina_dof.py <pagina exportada .tpz2> dev/touchportal/Camera6DOF/entry.tp es/TouchPortal/Camera6DOF-Airshow.tpz2
import json, copy, sys, zipfile
src, entry, out = sys.argv[1], sys.argv[2], sys.argv[3]
z = zipfile.ZipFile(src); d = json.loads(z.read('data.json').decode('utf-8')); ver = z.read('version.json')
E = json.load(open(entry, encoding='utf-8'))['categories'][0]
ACT = [a for a in E['actions'] if a['id'] == 'camera6dof.act.dof'][0]
EVS = {e['id']: e for e in E['events']}
pg = json.loads(d['pages'][0]); B = pg['BUTTONS']
tplA = B[5][0]['A'][0]
tplColor = [e for e in B[1][2]['E'] if e.get('KEY_TYPE') == 'CHANGE_BUTTON_VISUALS_ACTION' and e.get('KEY_IS_CHANGE_BG_COLOR')][0]
tplTitle = [e for e in B[1][2]['E'] if e.get('KEY_TYPE') == 'CHANGE_BUTTON_VISUALS_ACTION' and e.get('KEY_IS_CHANGE_TITLE')][0]
tplEv = [e for e in B[1][2]['E'] if e.get('KEY_TYPE') == 'PLUGIN_EVENT'][0]
def action(func, inst):
    a = copy.deepcopy(tplA)
    a['kID'] = ACT['id']; a['kName'] = ACT['name']
    a['kmald'] = json.dumps([{'language': 'default', 'data': [{'lineFormat': 'Camera6DOF: {$camera6dof.act.dof.func$} en {$camera6dof.act.dof.inst$}'}]}], ensure_ascii=False, separators=(',', ':'))
    a['kData'] = [dict(default=x.get('default', x['valueChoices'][0]), id=x['id'], valueChoices=x['valueChoices'], type='choice') for x in ACT['data']]
    assert func in ACT['data'][0]['valueChoices'], func
    a['kVals'] = [{'VAL': func, 'ID': 'camera6dof.act.dof.func', 'TYPE': 'choice'}, {'VAL': inst, 'ID': 'camera6dof.act.dof.inst', 'TYPE': 'choice'}]
    return a
def event(eid, val):
    e = copy.deepcopy(tplEv); ev = EVS[eid]
    e.update(kID=eid, kVal=val, kChoices=ev['valueChoices'], kVSI=ev['valueStateId'], kFormat=ev['format'], kName=ev['name'])
    assert val in ev['valueChoices']
    return e
def title(t): e = copy.deepcopy(tplTitle); e['KEY_TITLE'] = t; return e
def color(c): e = copy.deepcopy(tplColor); e['KEY_START_COLOR'] = c; e['KEY_END_COLOR'] = c; return e
ON = -13722044
SIDES = [(0, 'Instancia 2', 'i2'), (7, 'Instancia 1', 'i1')]
ROWS = [  # fila, (izquierda, centro, derecha), texto del centro
    (5, ('Foco: avión anterior', 'Foco: tomar / automático (alternar)', 'Foco: avión siguiente'), 'ENFOCAR AVIÓN\n${value:camera6dof.%s.dof_sel}', ('◀\nAVIÓN', '▶\nAVIÓN'),
     ('◀ AVIÓN\n${value:camera6dof.%s.dof_sel_prev}', 'AVIÓN ▶\n${value:camera6dof.%s.dof_sel_next}')),
    (6, ('Diafragma: abrir un paso (f menor)', 'Diafragma: tomar', 'Diafragma: cerrar un paso (f mayor)'), 'APERTURA\n${value:camera6dof.%s.dof_f_sel}', ('◀\nf/', '▶\nf/'),
     ('◀\n${value:camera6dof.%s.dof_f_prev}', '▶\n${value:camera6dof.%s.dof_f_next}')),
    (7, ('Lente: perfil anterior', 'Lente: tomar', 'Lente: perfil siguiente'), 'LENTE\n${value:camera6dof.%s.dof_profile_sel}', ('◀\nLENTE', '▶\nLENTE'),
     ('◀ LENTE\n${value:camera6dof.%s.dof_profile_prev}', 'LENTE ▶\n${value:camera6dof.%s.dof_profile_next}')),
]
for c0, inst, g in SIDES:
    for r, funcs, ctitle, arrows, atitles in ROWS:
        L, Cb, R = B[r][c0], B[r][c0 + 2], B[r][c0 + 4]
        for b, f in ((L, funcs[0]), (Cb, funcs[1]), (R, funcs[2])): b['A'] = [action(f, inst)]
        L['T'], R['T'] = arrows
        for btn, t2 in ((L, atitles[0] % g), (R, atitles[1] % g)):
            btn['E'] = [event('camera6dof.ev.dofinfo', inst + ': A'), title(t2), event('camera6dof.ev.dofinfo', inst + ': B'), title(t2)]
        t = ctitle % g
        Cb['E'] = [event('camera6dof.ev.dofinfo', inst + ': A'), title(t), event('camera6dof.ev.dofinfo', inst + ': B'), title(t)]
        if r == 5:
            Cb['E'] += [event('camera6dof.ev.dof_focus_on', inst + ': On'), color(ON), event('camera6dof.ev.dof_focus_on', inst + ': Off'), color(Cb['BG'])]
d['pages'][0] = json.dumps(pg, ensure_ascii=False, separators=(',', ':'))
with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED) as o:
    o.writestr('data.json', json.dumps(d, ensure_ascii=False, separators=(',', ':')))
    o.writestr('version.json', ver)
print('ok', out)
