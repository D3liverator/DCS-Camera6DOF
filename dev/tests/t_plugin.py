# Plugin de Touch Portal de verdad (plugin.ps1) con PowerShell 7 (pwsh), un Touch Portal de mentira (TCP) y el mod de mentira (UDP):
#   - cada opcion de cada accion de entry.tp manda una orden que el mod conoce (hook_remote.lua / hook_dof.lua);
#   - un estado como el que publica el mod se convierte en estados que existen en entry.tp, con los valores esperados.
# Si no hay pwsh (variable C6D_PWSH, 'pwsh' en el PATH o /tmp/c6d_pwsh, donde lo deja t_actualizar.py), la prueba se salta. PowerShell 7 no es el 5.1 de Windows, pero el plugin
# solo usa .NET comun; lo que no se puede probar aqui es Touch Portal de verdad.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import json, re, shutil, socket, subprocess, tempfile, time, urllib.parse
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PW = os.environ.get('C6D_PWSH') or shutil.which('pwsh') or '/tmp/c6d_pwsh/pwsh'     # (t_actualizar.py lo descarga ahi si no esta)
if not PW or not os.path.exists(PW):
    print('PASS P0. pwsh (PowerShell 7) no esta instalado: prueba omitida'); sys.exit(0)
TPD = ROOT + '/dev/touchportal/Camera6DOF/'
entry = json.load(open(TPD + 'entry.tp', encoding='utf-8'))
cat = entry['categories'][0]
fails = 0
def chk(name, ok, extra=''):
    global fails
    if not ok: fails += 1
    print(('PASS ' if ok else 'FAIL ') + name + (('   [' + str(extra)[:300] + ']') if extra != '' else ''))

# ordenes que conoce el mod
lua = open(SRC + 'Scripts/Camera6DOF/hook_remote.lua', encoding='utf-8').read() + open(SRC + 'Scripts/Camera6DOF/hook_dof.lua', encoding='utf-8').read()
known = set(['bm_goto', 'rt_goto', 'rt_kf_goto', 'dof_set', 'rt_route_goto'])
for blk in re.findall(r'(?:REMOTE_FEAT|VIEWCMD|SELCMD|RTCMD|H\.DOF_CMDS) = \{(.*?)\}', lua, re.S): known |= set(re.findall(r'([a-z_0-9]+) = ', blk))
known |= set(re.findall(r"name == '([a-z_]+)'", lua))

def free_udp():
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); s.bind(('127.0.0.1', 0)); s.settimeout(0.05); return s
u1, u2 = free_udp(), free_udp()
P1, P2 = u1.getsockname()[1], u2.getsockname()[1]
tmp = free_udp(); PS = tmp.getsockname()[1]; tmp.close()
srv = socket.socket(); srv.bind(('127.0.0.1', 0)); srv.listen(1); TP = srv.getsockname()[1]
D = tempfile.mkdtemp(prefix='c6d_plugin_')
env = dict(os.environ, TEMP=D)
proc = subprocess.Popen([PW, '-NoProfile', '-NonInteractive', '-File', TPD + 'plugin.ps1', '-TpPort', str(TP), '-LogPath', D + '/plugin.log'], env=env,
                        stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
srv.settimeout(40)
try:
    conn, _ = srv.accept()
except Exception as e:
    chk('P1. el plugin arranca y se conecta', False, repr(e) + ' ' + open(D + '/plugin.log', errors='replace').read()[-300:] if os.path.exists(D + '/plugin.log') else repr(e)); proc.kill(); sys.exit(0)
conn.settimeout(0.05)
buf = b''
msgs = []
def pump(sec):
    global buf
    t = time.time() + sec
    while time.time() < t:
        try:
            d = conn.recv(65536)
            if not d: break
            buf += d
        except socket.timeout: pass
        while b'\n' in buf:
            line, buf = buf.split(b'\n', 1)
            if line.strip(): msgs.append(json.loads(line.decode('utf-8')))
def tp(obj): conn.sendall((json.dumps(obj) + '\n').encode('utf-8'))
def drain(sock):
    out = []
    while True:
        try: out.append(sock.recvfrom(65536)[0].decode('ascii', 'replace'))
        except socket.timeout: return out
pump(3)
chk('P1. el plugin arranca, se conecta y se empareja', any(m.get('type') == 'pair' and m.get('id') == 'camera6dof' for m in msgs), msgs[:2])
SETTINGS = [{'Instance 1: command port': str(P1)}, {'Instance 2: command port': str(P2)}, {'State port': str(PS)},
    {'Instance 1: Saved Games folder': 'DCS'}, {'Instance 2: Saved Games folder (empty = one instance only)': ''}, {'Target follows the active DCS window (Yes / No)': 'No'}, {'Start the window switcher automatically (Yes / No)': 'Yes'}]
chk('P0. los ajustes de la prueba son los de entry.tp', [list(x)[0] for x in SETTINGS] == [x['name'] for x in entry['settings']], [x['name'] for x in entry['settings']])
tp({'type': 'info', 'tpVersionString': 'prueba', 'settings': SETTINGS})
pump(1.5); drain(u1); drain(u2)

# cada opcion de cada accion
bad, sent, total = [], set(), 0
for a in cat['actions']:
    aid = a['id'].split('.')[-1]
    if aid == 'focusto': continue                     # (instancias: no manda nada al mod)
    data = a['data']
    main = next((d for d in data if d['type'] == 'choice' and d['id'].split('.')[-1] in ('func', 'key')), None)
    for choice in (main['valueChoices'] if main else [None]):
        vals = []
        for d in data:
            k = d['id'].split('.')[-1]
            v = choice if (main and d is main) else ('Instance 1' if k == 'inst' else ('3' if k == 'num' else d.get('default')))
            vals.append({'id': d['id'], 'value': str(v)})
        tp({'type': 'action', 'pluginId': 'camera6dof', 'actionId': a['id'], 'data': vals})
        total += 1
        got = []
        t = time.time() + 2
        while time.time() < t and not got:
            pump(0.02); got = [x for x in drain(u1) if ' ping ' not in x]
        m = got and re.match(r'^C6R1 (\d+) ([a-z_0-9]+) (.*)$', got[0])
        if not m: bad.append('%s / %s: sin orden (%s)' % (aid, choice, got)); continue
        sent.add(m.group(2))
        if m.group(2) not in known: bad.append('%s / %s: el mod no conoce %s' % (aid, choice, m.group(2)))
        if abs(int(m.group(1)) / 1000 - time.time()) > 5: bad.append('%s: hora de envio %s' % (aid, m.group(1)))
        if aid == 'dofset' and not re.match(r'^[01] [a-z_]+ \S', m.group(3)): bad.append('dofset / %s: %s' % (choice, m.group(3)))
        if m.group(2) in ('bm_goto', 'rt_goto', 'rt_kf_goto') and m.group(3) != '3': bad.append('%s: numero %s' % (aid, m.group(3)))
        if aid == 'routego' and m.group(3) != '3 1': bad.append('routego: %s (debe ser recorrido 3, keyframe 1)' % m.group(3))   # v41
chk('P2. las %d opciones de las acciones de entry.tp mandan una orden que el mod conoce' % total, not bad and total > 80, ' | '.join(bad[:6]) or len(sent))
# mantener (down / up) y las dos instancias
tp({'type': 'down', 'actionId': 'camera6dof.act.speed', 'data': [{'id': 'camera6dof.act.speed.func', 'value': 'Translation +'}, {'id': 'camera6dof.act.speed.inst', 'value': 'Both'}]})
pump(1.3)
d1, d2 = [x for x in drain(u1) if 'move_up' in x], [x for x in drain(u2) if 'move_up' in x]
tp({'type': 'up', 'actionId': 'camera6dof.act.speed', 'data': [{'id': 'camera6dof.act.speed.func', 'value': 'Translation +'}, {'id': 'camera6dof.act.speed.inst', 'value': 'Both'}]})
pump(0.5)
e1 = [x for x in drain(u1) if 'move_up' in x]
chk('P3. mantener: down repetido cada 0,5 s en las dos instancias y up al soltar', len(d1) >= 2 and len(d2) >= 2 and all(x.endswith(' down') for x in d1) and e1 and e1[-1].endswith(' up'), (d1, d2, e1))

# una pagina hecha con el plugin anterior (opciones en espanol, acciones que ya no estan en entry.tp) sigue mandando sus ordenes
OLD = [('camera', {'func': 'Cámara en mano', 'op': 'Encender', 'inst': 'Instancia 1'}, 'shake on'), ('select', {'func': 'Tomar Órbita', 'inst': 'Destino actual'}, 'take_orbit tap'),
       ('dof', {'func': 'Foco: tomar / automático (alternar)', 'inst': 'Instancia 1'}, 'dof_focus_toggle tap'), ('view', {'func': 'Avión siguiente', 'inst': 'Instancia 1'}, 'aircraft_next tap'),
       ('bmgoto', {'num': '4', 'inst': 'Instancia 1'}, 'bm_goto 4'), ('route', {'func': 'Reproducir', 'inst': 'Instancia 1'}, 'rt_play tap')]
oldbad = []
for aid, dd, expect in OLD:
    drain(u1)
    tp({'type': 'action', 'pluginId': 'camera6dof', 'actionId': 'camera6dof.act.' + aid, 'data': [{'id': 'camera6dof.act.%s.%s' % (aid, k), 'value': v} for k, v in dd.items()]})
    got = []; t = time.time() + 2
    while time.time() < t and not got: pump(0.02); got = [x for x in drain(u1) if ' ping ' not in x]
    if not got or not got[0].endswith(' ' + expect): oldbad.append('%s: %s (esperaba %s)' % (aid, got, expect))
chk('P2b. las opciones en espanol de las paginas antiguas siguen funcionando', not oldbad, oldbad[:3])

# estado del mod -> estados de Touch Portal
def enc(s): return urllib.parse.quote(s, safe='-._~')
st = ('inst=DCS mission=1 view=object track=1 sticky=0 level=1 boost_move=0 boost_turn=0 autozoom=0 group_fit=0 shake=1 speed_move=160.0 speed_turn=55.0 ver=9.9.9 rec=0 chase=1 orbit=0 '
      'chase_grp=%s bm=2/5 bm_name=%s grp=1/3 grp_name=%s msg=%s tgt=%s tgt_type=F-16C tgt_n=4 tgt_dist=812 tgt_alt=1500 tgt_agl=1200 tgt_spd=210.5 '
      'vmode=free veh=%s veh_unit=%s veh_type=F-16C veh_n=4 nxt=%s nxt_n=2 prv=%s prv_n=1 bmv_n=5 bmv_cur=2 bmv_ni=3 bmv_next=%s bmv_pi=1 bmv_prev=%s '
      'cam=%s sel_ac=%s sel_ac_i=2 sel_ac_n=6 sel_vw=%s sel_vw_i=1 sel_vw_n=3 sel_bm=%s sel_bm_i=2 sel_bm_n=5 sel_ac_pi=1 sel_ac_prev=%s sel_ac_ni=3 sel_ac_next=%s sel_vw_pi=3 sel_vw_prev=%s sel_vw_ni=2 sel_vw_next=%s sel_bm_pi=1 sel_bm_prev=%s sel_bm_ni=3 sel_bm_next=%s '
      'rt=%s rt_i=1 rt_n=2 rt_keys=4 rt_play=1 rt_loop=0 rt_kf=2 rt_len=20.0 rt_cur=3 rt_prev=%s rt_next=%s rt_spd=25 cockpit=2 '
      'dof=1 dof_prof=%s dof_prof_sel=%s dof_f=2.8 dof_f_sel=4.0 dof_focus=812 dof_src=externo dof_mode=1 dof_osd=1 dof_trans=2.0 dof_mm=690 dof_sel=%s dof_sel_i=2 dof_sel_n=6 dof_sel_dist=812 dof_phase=siguiendo dof_follow=1 dof_tgt=%s '
      'dof_sel_prev=%s dof_sel_next=%s dof_f_prev=2.8 dof_f_next=5.6 dof_prof_prev=%s dof_prof_next=%s') % tuple(enc(x) for x in (
      'YILDIZ', 'Torre norte', 'YILDIZ', 'Marcador 2/5: Torre norte', 'YILDIZ', 'YILDIZ', 'YILDIZ-2', 'ÁGUILA', 'PATRULLA', 'Pista 27', 'Torre sur',
      '1-2-3-4', 'YILDIZ-2', 'Ala izquierda', 'Torre norte', 'YILDIZ-1', 'YILDIZ-3', 'Cola', 'Morro', 'Torre sur', 'Pista 27', 'Pasada baja', 'Vuelta sur', 'Pasada baja 2',
      'Helios 44-2', 'Jupiter-9', 'YILDIZ-2', 'YILDIZ-2', 'YILDIZ-1', 'YILDIZ-3', 'Moderno', 'Jupiter-9'))
tx = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
n0 = len(msgs)
for _ in range(4):
    tx.sendto(('C6S1 %d %s' % (P1, st)).encode('ascii'), ('127.0.0.1', PS)); pump(0.25)
made1 = [m['id'] for m in msgs if m.get('type') == 'createState']
upd1 = sum(1 for m in msgs if m.get('type') == 'stateUpdate' and m['id'].startswith('camera6dof.i1.'))
two1 = [m for m in msgs if (m.get('type') in ('createState', 'stateUpdate')) and m['id'].startswith('camera6dof.i2.')]
cur1 = sum(1 for m in msgs if m.get('type') == 'stateUpdate' and m['id'].startswith('camera6dof.cur.'))
chk('P3b. con una sola instancia: los estados del destino y los de la instancia 1 (la pagina del paquete los usa); los de la 2, no',
    made1 and all(i.startswith('camera6dof.i1.') for i in made1) and upd1 > 60 and not two1 and cur1 > 60, (len(made1), upd1, len(two1), cur1))
# aparece la segunda instancia (su carpeta en los ajustes): el plugin crea los estados de cada una
tp({'type': 'settings', 'values': SETTINGS[:4] + [{'Instance 2: Saved Games folder (empty = one instance only)': 'DCS.instancia1'}] + SETTINGS[5:]})
for _ in range(6):
    tx.sendto(('C6S1 %d %s' % (P1, st)).encode('ascii'), ('127.0.0.1', PS)); pump(0.25)
created = {m['id']: m for m in msgs if m.get('type') == 'createState'}
per = [s['id'].split('.cur.')[1] for s in cat['states'] if '.cur.' in s['id']]
chk('P3c. con dos instancias: crea los %d estados de cada una, en su grupo' % len(per), sorted(created) == sorted('camera6dof.i%d.%s' % (i, k) for i in (1, 2) for k in per)
    and all(m.get('parentGroup') == 'Camera6DOF \u00b7 Instance ' + m['id'].split('.')[1][1] and m.get('desc') for m in created.values()), (len(created), len(per)))
S = {}
for m in msgs:
    if m.get('type') == 'stateUpdate': S[m['id']] = m['value']
ids = set(s['id'] for s in cat['states']) | set(created)
unknown = sorted(k for k in S if k not in ids)
chk('P4. el plugin recibe el estado del mod y publica estados (%d)' % len(S), len(S) > 150, len(S))
chk('P5. todos los estados que publica existen en entry.tp', not unknown, unknown[:8])
want = { 'i1.status': 'In mission', 'i1.track': 'On', 'i1.cockpit': None, 'i1.dof_sel': 'YILDIZ-2', 'i1.dof_sel_prev': 'YILDIZ-1', 'i1.dof_sel_next': 'YILDIZ-3',
         'i1.dof_f_prev': 'f/2.8', 'i1.dof_f_next': 'f/5.6', 'i1.dof_profile_prev': 'Moderno', 'i1.dof_profile_next': 'Jupiter-9', 'i1.dof_focus_on': 'On', 'i1.dof_focal': '690 mm', 'cur.dof_focal': '690 mm',
         'cur.dof_sel_next': 'YILDIZ-3', 'i1.sel_ac_name': 'YILDIZ-2', 'i1.sel_bm_name': 'Torre norte', 'i1.sel_ac_next_name': 'YILDIZ-3', 'i2.status': 'Disconnected', 'cur.cockpit': 'Outside', 'cur.dof': 'On', 'cur.dof_phase': 'Following', 'cur.view': 'Onboard', 'cur.rt_kf': '2/4', 'target': 'Instance 1' }
wrong = ['%s=%r' % (k, S.get('camera6dof.' + k)) for k, v in want.items() if ('camera6dof.' + k) not in S or (v is not None and S['camera6dof.' + k] != v)]
chk('P6. valores: estado, seguimiento, cabina, foco y flechas de la profundidad de campo, eleccion (acentos incluidos)', not wrong, wrong[:8])
ev = [m['value'] for m in msgs[n0:] if m.get('type') == 'stateUpdate' and m['id'] == 'camera6dof.ev_dofinfo']
chk('P7. evento de refresco de los textos de la profundidad de campo (A / B)', any(v.startswith('Instance 1: ') for v in ev) and any(v.startswith('Active instance: ') for v in ev), ev[:4])
ev = [m['value'] for m in msgs[n0:] if m.get('type') == 'stateUpdate' and m['id'] == 'camera6dof.ev_rtinfo']
evp = [m['value'] for m in msgs[n0:] if m.get('type') == 'stateUpdate' and m['id'] in ('camera6dof.ev_rt_play', 'camera6dof.ev_rt_loop')]
chk('P7a2. v42: los nombres del recorrido anterior y siguiente llegan descodificados (salian con %20) y la velocidad del tramo',
    S.get('camera6dof.cur.rt_prev_name') == 'Vuelta sur' and S.get('camera6dof.cur.rt_next_name') == 'Pasada baja 2' and S.get('camera6dof.i1.rt_spd') == '25 m/s',
    (S.get('camera6dof.cur.rt_prev_name'), S.get('camera6dof.cur.rt_next_name'), S.get('camera6dof.i1.rt_spd')))
chk('P7a. v38-39: recorridos (keyframe que elegirian las flechas: 2/4 y 4/4): evento de refresco de sus textos (A / B) y eventos de reproduciendo y bucle (On / Off), por instancia y de la activa',
    any(v.startswith('Instance 1: ') for v in ev) and any(v.startswith('Active instance: ') for v in ev) and 'Active instance: On' in evp and S.get('camera6dof.cur.rt_loop') == 'Off'
    and S.get('camera6dof.cur.rt_cur') == '3/4' and S.get('camera6dof.cur.rt_pos') == '[1/2]' and S.get('camera6dof.cur.rt_kf_next') == '4/4' and S.get('camera6dof.cur.rt_kf_prev') == '2/4', (ev[:3], evp[:4]))
# v30: boton del mando para Touch Portal: el aviso C6E1 del mod pasa al estado del evento (Pressed / Released); el mismo aviso de la
# otra instancia en menos de 0,5 s (las dos leen el mismo mando) no se repite
n1 = len(msgs)
for port, n, d in ((P1, 3, 1), (P2, 3, 1), (P1, 3, 0), (P2, 3, 0), (P1, 3, 1)):
    tx.sendto(('C6E1 %d tpbtn %d %d' % (port, n, d)).encode('ascii'), ('127.0.0.1', PS)); pump(0.15)
tb = [m['value'] for m in msgs[n1:] if m.get('type') == 'stateUpdate' and m['id'] == 'camera6dof.ev_tpbtn']
evt = [e for e in cat['events'] if e['id'] == 'camera6dof.ev.tpbtn']
chk('P7b. boton del mando para Touch Portal: Pressed / Released / Pressed, sin repetir el de la otra instancia, y el evento existe con esos valores',
    tb == ['3: Pressed', '3: Released', '3: Pressed'] and evt and set(tb) <= set(evt[0]['valueChoices']) and evt[0]['subCategoryId'] == 'camera6dof.sub.pad', tb)
silent = sorted(i for i in ids if i.startswith('camera6dof.i1.') and i not in S)
chk('P8. todos los estados de la instancia 1 reciben valor', not silent and len([i for i in ids if i.startswith('camera6dof.i1.')]) > 80, silent[:10])
evs = {e['valueStateId']: e['valueChoices'] for e in cat['events']}
offv = sorted(set('%s=%s' % (k, v) for m in msgs if m.get('type') == 'stateUpdate' for k, v in [(m['id'], m['value'])] if k in evs and v != '' and v not in evs[k]))
chk('P8b. lo que el plugin manda a los estados de los eventos es una de las opciones de ese evento', not offv, offv[:6])
subs = set(x['id'] for x in cat['subCategories'])
chk('P8c. entry.tp: acciones y eventos en una subcategoria que existe; estados con su grupo; textos sin acentos del espanol',
    all(x.get('subCategoryId') in subs for x in cat['actions'] + cat['events']) and all(x.get('parentGroup') for x in cat['states'])
    and not re.search('[áéíóúñ¿¡]', json.dumps(entry, ensure_ascii=False)), [x['id'] for x in cat['actions'] + cat['events'] if x.get('subCategoryId') not in subs][:3])
# v31: el vigilante de cambio de ventana va con el plugin. Con dos instancias y sin vigilante en marcha, el plugin intenta lanzarlo
# (aqui no esta junto a plugin.ps1: lo dice) y el estado «Window switcher» dice si esta en marcha (por su archivo "vivo")
pump(4.0)
sw0 = [m['value'] for m in msgs if m.get('type') == 'stateUpdate' and m['id'] == 'camera6dof.switcher']
plog = open(D + '/plugin.log', encoding='utf-8', errors='replace').read()
n2 = len(msgs)
t_end = time.time() + 5
while time.time() < t_end:
    open(D + '/Camera6DOF_switch.alive', 'w').write(str(time.time())); pump(0.5)
sw1 = [m['value'] for m in msgs[n2:] if m.get('type') == 'stateUpdate' and m['id'] == 'camera6dof.switcher']
import zipfile
names = zipfile.ZipFile(ES + 'TouchPortal/Camera6DOF.tpp').namelist()
chk('P8d. vigilante de cambio de ventana: sin el, el plugin intenta arrancarlo y el estado dice «Not running»; con el, «Running»; va dentro del .tpp',
    'Running' not in sw0 and 'vigilante de cambio de ventana: falta' in plog and sw1[-1:] == ['Running'] and 'Camera6DOF/switch_instance.ps1' in names
    and any(x['id'] == 'camera6dof.switcher' for x in cat['states']) and any('window switcher' in x['name'].lower() for x in entry['settings']), (sw0, sw1, plog[-300:]))
tp({'type': 'closePlugin', 'pluginId': 'camera6dof'}); pump(0.5)
try: proc.wait(timeout=10)
except Exception: proc.kill()
log = open(D + '/plugin.log', encoding='utf-8', errors='replace').read()
errs = [l for l in log.split('\n') if 'ERROR' in l]
chk('P9. el plugin se cierra al pedirlo y no deja ningun ERROR en su registro', proc.returncode is not None and not errs, errs[:3])
shutil.rmtree(D, ignore_errors=True)
