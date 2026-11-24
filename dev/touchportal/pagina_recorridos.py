#!/usr/bin/env python3
# Pagina de Touch Portal para crear, editar y previsualizar los recorridos de camara (Camera6DOF-Recorridos.tpz2).
# Va siempre a la instancia activa (estados camera6dof.cur.*): vale con una o con dos instancias de DCS.
# Los botones salen de la pagina del paquete (Camera6DOF-Airshow.tpz2): se toma uno como plantilla (forma, letra, margenes) y se
# le ponen las acciones y los eventos del plugin actual (gen.build_entry), como hace pagina_v29.py.
# Necesita el plugin v38 o posterior (eventos rtinfo, rt_play y rt_loop).
# Uso: python3 dev/touchportal/pagina_recorridos.py [salida.tpz2]
import copy, json, os, random, sys, zipfile
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import gen
ROOT = os.path.normpath(os.path.join(HERE, '..', '..'))
SRC = os.path.join(ROOT, 'es', 'TouchPortal', 'Camera6DOF-Airshow.tpz2')
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, 'es', 'TouchPortal', 'Camera6DOF-Recorridos.tpz2')
COLS, ROWS = 8, 5
GRP = 'Active instance'                       # todo a la instancia activa
random.seed(38)                               # ids estables: el archivo no cambia si no cambia el generador

E = gen.build_entry()['categories'][0]
ACT = {a['id'].split('.')[-1]: a for a in E['actions']}
EVS = {e['id'].split('.')[-1]: e for e in E['events']}

z = zipfile.ZipFile(SRC)
page0 = json.loads(json.loads(z.read('data.json').decode('utf-8'))['pages'][0])
btns = [b for r in page0['BUTTONS'] for b in r if b]
TPL = next(b for b in btns if any(a.get('kID') == 'camera6dof.act.route' for a in b['A']))
def find_ev(kind):
    for b in btns:
        for x in b['E']:
            if x.get('KEY_TYPE') == 'CHANGE_BUTTON_VISUALS_ACTION' and x.get(kind): return x
    raise SystemExit('la pagina del paquete no tiene un boton con ' + kind)
VIS_BG, VIS_TITLE = find_ev('KEY_IS_CHANGE_BG_COLOR'), find_ev('KEY_IS_CHANGE_TITLE')

def col(h):                                   # 'RRGGBB' -> entero ARGB con signo, como lo guarda Touch Portal
    v = int('FF' + h, 16)
    return v - (1 << 32)
C = {'nav': col('3A4250'), 'info': col('1E2733'), 'add': col('2E6B3F'), 'edit': col('3D5A80'), 'del': col('8A2E2E'),
     'play': col('2E6B3F'), 'on': col('1F9D55'), 'off': col('3A4250'), 'stop': col('6B2E2E'), 'go': col('4A3D6B'), 'kf': col('2F4F5F')}

def action(aid, **vals):
    N = ACT[aid]
    kv = []
    for x in N['data']:
        k = x['id'].split('.')[-1]
        v = vals.get(k, x['default'])
        if k == 'inst': v = GRP
        if x['type'] == 'choice' and v not in x['valueChoices']: raise SystemExit('%s.%s: %r no es una opcion' % (aid, k, v))
        kv.append({'VAL': str(v), 'ID': x['id'], 'TYPE': x['type']})
    a = copy.deepcopy(TPL['A'][0])
    a.update({'kID': N['id'], 'kName': N['name'], 'kData': [dict(x) for x in N['data']], 'kVals': kv,
              'kmald': json.dumps(N['lines']['action'], ensure_ascii=False, separators=(',', ':'))})
    return a
def event(eid, val):
    N = EVS[eid]
    v = GRP + ': ' + val
    if v not in N['valueChoices']: raise SystemExit('%s: %r no es un valor del evento' % (eid, v))
    return {'kChoices': list(N['valueChoices']), 'kCSO': -1, 'kID': N['id'], 'kVal': v, 'kVT': 'choice', 'kVSI': N['valueStateId'],
            'kLS': [], 'kIEn': True, 'kCO': 'none', 'KEY_TYPE': 'PLUGIN_EVENT', 'kFormat': N['format'], 'kName': N['name'], 'kpip': ''}
def bg(c):
    x = copy.deepcopy(VIS_BG); x['KEY_START_COLOR'] = x['KEY_END_COLOR'] = c; return x
def title(t):
    x = copy.deepcopy(VIS_TITLE); x['KEY_TITLE'] = t; return x
def live(t):                                  # texto que se rehace cada vez que cambian los datos del recorrido (eventos A y B)
    return [event('rtinfo', 'A'), title(t), event('rtinfo', 'B'), title(t)]
def onoff(eid, con, coff):
    return [event(eid, 'On'), bg(con), event(eid, 'Off'), bg(coff)]
S = lambda k: '${value:camera6dof.cur.%s}' % k

def uid():
    a = 'abcdefghijklmnopqrstuvwxyz0123456789'
    return 'u' + ''.join(random.choice(a) for _ in range(12))
# las casillas vacias son {} (como en las paginas que exporta Touch Portal): con null, Touch Portal deja de dibujar la pagina ahi
grid = [[{} for _ in range(15)] for _ in range(15)]
placed = []
def put(r, c, text, color, acts=(), evs=(), w=1, h=1, size=-1):
    if c + w > COLS or r + h > ROWS: raise SystemExit('boton fuera de la pagina: %r' % text)
    for rr in range(r, r + h):
        for cc in range(c, c + w):
            if (rr, cc) in placed: raise SystemExit('dos botones en %d,%d' % (rr, cc))
            placed.append((rr, cc))
    b = copy.deepcopy(TPL)
    b.update({'id': uid(), 'T': text, 'COLS': w, 'ROWS': h, 'BG': color, 'BE': color, 'TC': -1, 'TS': size, 'A': list(acts), 'E': list(evs)})
    grid[r][c] = b
RT = lambda f, n=1: action('route', func=f, num=n)

# fila 0: el recorrido elegido
put(0, 0, '◀\nRECORRIDO', C['nav'], [RT('Previous route')])
info = 'RECORRIDO ' + S('rt_pos') + '\n' + S('rt_name') + '\n' + S('rt_keys') + ' keyframes · ' + S('rt_len')
put(0, 1, 'RECORRIDO\n(sin datos: entra en una misión)', C['info'], [], live(info), w=4, size=22)
put(0, 5, 'RECORRIDO\n▶', C['nav'], [RT('Next route')])
put(0, 6, 'NUEVO\nRECORRIDO', C['add'], [RT('New route')])
put(0, 7, 'CÁMARA\nLIBRE F11', C['go'], [action('select', func='View: free camera (F11)')])
# fila 1: editar keyframes (el actual = el ultimo al que se fue, se anadio o se inserto)
put(1, 0, '◀\nKEYFRAME', C['nav'], [RT('Previous keyframe')])
put(1, 1, 'KEYFRAME ACTUAL\n—', C['info'], [], live('KEYFRAME ACTUAL\n' + S('rt_cur')), w=2, size=24)
put(1, 3, 'KEYFRAME\n▶', C['nav'], [RT('Next keyframe')])
put(1, 4, 'AÑADIR\nal final', C['add'], [RT('Add keyframe')])
put(1, 5, 'INSERTAR\ndetrás del actual', C['add'], [RT('Insert keyframe after')])
put(1, 6, 'SUSTITUIR\nel actual', C['edit'], [RT('Replace keyframe')])
put(1, 7, 'BORRAR\nel actual', C['del'], [RT('Delete current keyframe')])
# fila 2: previsualizar
put(2, 0, '▶ REPRODUCIR\n(dos veces: corte)', C['play'], [RT('Play')],
    onoff('rt_play', C['on'], C['play']) + live('▶ REPRODUCIR\n' + S('rt_kf')), w=2)
put(2, 2, '■\nPARAR', C['stop'], [RT('Stop')])
put(2, 3, 'BUCLE', C['off'], [RT('Loop (on / off)')], onoff('rt_loop', C['on'], C['off']))
put(2, 4, 'BORRAR\nel último', C['del'], [RT('Delete last keyframe')])
put(2, 5, '▶ REPRODUCIR, ▶ RECORRIDO N y KEYFRAME N:\ndos pulsaciones rápidas = corte', C['info'], [], [], w=3, size=20)
# fila 3: reproducir el recorrido N (dos veces seguidas = corte)
for n in range(1, 9): put(3, n - 1, '▶ RECORRIDO\n%d' % n, C['go'], [RT('Play route number', n)])
# fila 4: ir al keyframe N del recorrido elegido (para revisar uno a uno)
for n in range(1, 9): put(4, n - 1, 'KEYFRAME\n%d' % n, C['kf'], [RT('Go to keyframe number', n)])

page = copy.deepcopy(page0)
page.update({'BUTTONS': grid, 'KEY_COLUMNS': COLS, 'KEY_ROWS': ROWS, 'KEY_TITLE': 'Camera6DOF Recorridos', 'KEY_ID': '1795480000038'})
data = {'pages': [json.dumps(page, ensure_ascii=False, separators=(',', ':'))], 'flows': [], 'values': []}
with zipfile.ZipFile(OUT, 'w', zipfile.ZIP_DEFLATED) as zo:
    for name, txt in (('data.json', json.dumps(data, ensure_ascii=False, separators=(',', ':'))), ('version.json', z.read('version.json').decode('utf-8'))):
        info_ = zipfile.ZipInfo(name, (2026, 1, 1, 0, 0, 0)); info_.compress_type = zipfile.ZIP_DEFLATED
        zo.writestr(info_, txt.encode('utf-8'))
print('pagina: %d botones -> %s' % (sum(1 for r in grid for b in r if b), OUT))
