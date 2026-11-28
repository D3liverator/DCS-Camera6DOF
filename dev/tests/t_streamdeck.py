# Plugin de Stream Deck de verdad (el paquete es/StreamDeck/*.streamDeckPlugin, con Node.js), un Stream Deck de mentira (WebSocket,
# sd_fake.js) y el mod de mentira (UDP):
#   - el paquete esta al dia con sus fuentes (dev/streamdeck/) y su manifest es coherente;
#   - cada opcion de cada accion manda una orden que el mod conoce (las mismas tablas que el plugin de Touch Portal);
#   - un estado como el que publica el mod se convierte en la imagen de cada tecla (rotulo, dato, color) y su estado 0 / 1;
#   - mantener, las dos instancias, el destino, el cambio de ventana y los ajustes;
#   - el inspector de propiedades (ui/pi.html) en Chromium con un Stream Deck de mentira.
# Si no hay node, la prueba se salta. Lo que no se puede probar aqui es Stream Deck de verdad.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import base64, json, re, shutil, socket, subprocess, tempfile, threading, time, urllib.parse, zipfile, queue
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
NODE = shutil.which('node')
if not NODE:
    print('PASS S0. node no esta instalado: prueba omitida'); sys.exit(0)
N = 'com.deliverator.camera6dof'
DEV = ROOT + '/dev/streamdeck/'
PKG = ES + 'StreamDeck/' + N + '.streamDeckPlugin'
fails = 0
def chk(name, ok, extra=''):
    global fails
    if not ok: fails += 1
    print(('PASS ' if ok else 'FAIL ') + name + (('   [' + str(extra)[:300] + ']') if extra != '' else ''))

# ---------------------------------------------------------------- el paquete
z = zipfile.ZipFile(PKG)
names = z.namelist()
stale = []
for root, dirs, files in os.walk(DEV + N + '.sdPlugin'):
    for f in files:
        p = os.path.join(root, f); rel = N + '.sdPlugin/' + os.path.relpath(p, DEV + N + '.sdPlugin').replace(os.sep, '/')
        if rel not in names or z.read(rel) != open(p, 'rb').read(): stale.append(rel)
sw = N + '.sdPlugin/switch_instance.ps1'
if sw not in names or z.read(sw) != open(SRC + 'Scripts/Camera6DOF/switch_instance.ps1', 'rb').read(): stale.append(sw)
chk('S1. el paquete de es/StreamDeck esta al dia con dev/streamdeck (sh dev/streamdeck/build.sh) y lleva ws y el vigilante',
    not stale and all(n.startswith(N + '.sdPlugin/') for n in names) and N + '.sdPlugin/bin/node_modules/ws/index.js' in names, stale[:5])
man = json.loads(z.read(N + '.sdPlugin/manifest.json').decode('utf-8'))
T = json.loads(z.read(N + '.sdPlugin/bin/tablas.js').decode('ascii').split('module.exports = ', 1)[1].rstrip().rstrip(';'))
def has(p): return any(N + '.sdPlugin/' + p + e in names for e in ('', '.svg', '.png'))
imgs = [man['Icon'], man['CategoryIcon']] + [a['Icon'] for a in man['Actions']] + [s['Image'] for a in man['Actions'] for s in a['States']]
uu = [a['UUID'] for a in man['Actions']]
chk('S2. manifest: Node.js 20, SDK 2, Windows, %d acciones con UUID propio, dos estados, inspector e imagenes que existen' % len(uu),
    man['UUID'] == N and man['SDKVersion'] == 2 and man['Nodejs'] == {'Version': '20'} and man['OS'][0]['Platform'] == 'windows' and has(man['CodePath'])
    and len(set(uu)) == len(uu) == len(T['actions']) and all(u.startswith(N + '.') and re.match(r'^[a-z0-9.\-]+$', u) for u in uu)
    and all(len(a['States']) == 2 and has(a['PropertyInspectorPath']) and a['DisableAutomaticStates'] for a in man['Actions']) and all(has(i) for i in imgs)
    and has('imgs/plugin@2x.png') and man['Version'] == '1.%d.0.0' % T['version'], [i for i in imgs if not has(i)])
sys.path.insert(0, ROOT + '/dev/touchportal'); import gen as TPG
tpcmds = set(x[1] for L in (TPG.CAM, TPG.SPEED, TPG.SEL, TPG.BM, TPG.RT, TPG.DOF, TPG.SWITCH) for x in L)
sdcmds = set(o[1] for a in T['actions'].values() for f in a['fields'] if f['id'] == 'func' for o in f['options'])
chk('S3. las mismas ordenes que el plugin de Touch Portal (%d) y sus %d estados' % (len(tpcmds), len(TPG.STATES)), tpcmds == sdcmds and T['statekeys'] == [s[0] for s in TPG.STATES]
    and set(o[1] for o in T['actions']['dofset']['fields'][0]['options']) == set(x[1] for x in TPG.DOFKEY), sorted(tpcmds ^ sdcmds)[:6])

# ---------------------------------------------------------------- arranque
lua = open(SRC + 'Scripts/Camera6DOF/hook_remote.lua', encoding='utf-8').read() + open(SRC + 'Scripts/Camera6DOF/hook_dof.lua', encoding='utf-8').read()
known = set(['bm_goto', 'rt_goto', 'rt_kf_goto', 'dof_set', 'rt_route_goto'])
for blk in re.findall(r'(?:REMOTE_FEAT|VIEWCMD|SELCMD|RTCMD|H\.DOF_CMDS) = \{(.*?)\}', lua, re.S): known |= set(re.findall(r'([a-z_0-9]+) = ', blk))
known |= set(re.findall(r"name == '([a-z_]+)'", lua))
def free_udp():
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); s.bind(('127.0.0.1', 0)); s.settimeout(0.05); return s
u1, u2 = free_udp(), free_udp()
P1, P2 = u1.getsockname()[1], u2.getsockname()[1]
tmp = free_udp(); PS = tmp.getsockname()[1]; tmp.close()
D = tempfile.mkdtemp(prefix='c6d_sd_')
z.extractall(D)
PD = D + '/' + N + '.sdPlugin'
fake = subprocess.Popen([NODE, ROOT + '/dev/tests/sd_fake.js', PD], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
Q = queue.Queue()
def reader():
    for line in fake.stdout:
        try: Q.put(json.loads(line.decode('utf-8')))
        except Exception: pass
threading.Thread(target=reader, daemon=True).start()
msgs = []
opened = [False]
def pump(sec):
    t = time.time() + sec
    while True:
        try:
            m = Q.get(timeout=max(0.01, min(0.05, t - time.time())))
            if 'rx' in m: msgs.append(m['rx'])
            if 'open' in m: opened[0] = True
        except queue.Empty: pass
        if time.time() >= t: return
def sd(obj): fake.stdin.write((json.dumps(obj) + '\n').encode('utf-8')); fake.stdin.flush()
def drain(sock):
    out = []
    while True:
        try: out.append(sock.recvfrom(65536)[0].decode('ascii', 'replace'))
        except socket.timeout: return out
port = Q.get(timeout=20)['listen']
env = dict(os.environ, TEMP=D, C6D_SD_LOG=D + '/plugin.log')
proc = subprocess.Popen([NODE, PD + '/bin/plugin.js', '-port', str(port), '-pluginUUID', 'UUIDPRUEBA', '-registerEvent', 'registerPlugin', '-info', '{}'], env=env,
                        stdout=subprocess.DEVNULL, stderr=subprocess.PIPE)
pump(1.5)
def plog():
    try: return open(D + '/plugin.log', encoding='utf-8', errors='replace').read()
    except Exception: return ''
chk('S4. el plugin arranca, se conecta, se registra y pide sus ajustes', opened[0] and msgs[:2] == [{'event': 'registerPlugin', 'uuid': 'UUIDPRUEBA'},
    {'event': 'getGlobalSettings', 'context': 'UUIDPRUEBA'}], (msgs[:2], plog()[-200:]))
if not opened[0]:
    proc.kill(); fake.kill(); print(proc.stderr.read().decode()[-500:]); sys.exit(0)
GLOB = {'port1': str(P1), 'port2': str(P2), 'statePort': str(PS), 'folder1': 'DCS', 'folder2': '', 'followFocus': False, 'autoSwitcher': True}
sd({'event': 'didReceiveGlobalSettings', 'payload': {'settings': GLOB}})
pump(0.6); drain(u1); drain(u2)
def appear(ctx, kind, settings): sd({'event': 'willAppear', 'action': N + '.' + kind, 'context': ctx, 'device': 'D', 'payload': {'controller': 'Keypad', 'coordinates': {'column': 0, 'row': 0}, 'isInMultiAction': False, 'settings': settings}})
def key(ctx, kind, settings, ev, multi=False): sd({'event': ev, 'action': N + '.' + kind, 'context': ctx, 'device': 'D', 'payload': {'controller': 'Keypad', 'isInMultiAction': multi, 'settings': settings, 'state': 0}})
def press(ctx, kind, settings): key(ctx, kind, settings, 'keyDown'); key(ctx, kind, settings, 'keyUp')
def orders(sock, sec=2):
    got = []; t = time.time() + sec
    while time.time() < t and not got: pump(0.02); got = [x for x in drain(sock) if ' ping ' not in x]
    return got

# ---------------------------------------------------------------- cada opcion de cada accion
bad, sent, total = [], set(), 0
for kind, a in T['actions'].items():
    if kind in ('focusto', 'info', 'routego'): continue
    main = next(f for f in a['fields'] if f['id'] in ('func', 'key'))
    for text, cmd in main['options']:
        s = {main['id']: cmd, 'inst': 'i1', 'num': '3'}
        if kind == 'dofset': s['val'] = 'Helios 44-2' if cmd == 'profile' else '2,8'
        press('k', kind, s); total += 1
        got = orders(u1)
        m = got and re.match(r'^C6R1 (\d+) ([a-z_0-9]+) (.*)$', got[0])
        if not m: bad.append('%s / %s: sin orden (%s)' % (kind, cmd, got)); continue
        sent.add(m.group(2))
        if m.group(2) not in known: bad.append('%s / %s: el mod no conoce %s' % (kind, cmd, m.group(2)))
        if kind != 'dofset' and m.group(2) != cmd: bad.append('%s: manda %s' % (cmd, m.group(2)))
        if abs(int(m.group(1)) / 1000 - time.time()) > 5: bad.append('%s: hora de envio %s' % (kind, m.group(1)))
        if kind == 'dofset' and not re.match(r'^0 %s 2\.8$' % cmd, m.group(3)) and cmd != 'profile': bad.append('dofset / %s: %s' % (cmd, m.group(3)))
        if m.group(2) in ('bm_goto', 'rt_goto', 'rt_kf_goto') and m.group(3) != '3': bad.append('%s: numero %s' % (kind, m.group(3)))
        drain(u1)
chk('S5. las %d opciones de las acciones mandan una orden que el mod conoce' % total, not bad and total > 80, ' | '.join(bad[:6]) or len(sent))
# v1.4: ir al recorrido N, keyframe K (sin keyframe: el 1)
press('k', 'routego', {'num': '4', 'kf': '2', 'inst': 'i1'}); r1 = orders(u1); drain(u1)
press('k', 'routego', {'num': '5', 'inst': 'i1'}); r2 = orders(u1); drain(u1)
chk('S5c. Go to route: manda el recorrido y el keyframe (sin keyframe, el 1)', r1 and r1[0].endswith(' rt_route_goto 4 2') and r2 and r2[0].endswith(' rt_route_goto 5 1'), (r1, r2))
# sin configurar (ajustes vacios): la primera opcion de cada accion
press('k', 'camera', {}); g0 = orders(u1)
press('k', 'route', {}); g1 = orders(u1)
chk('S5b. una tecla recien puesta (sin ajustes) usa las opciones de partida: seguimiento (alternar) y reproducir recorrido, a la instancia de destino',
    g0 and g0[0].endswith(' track toggle') and g1 and g1[0].endswith(' rt_play tap'), (g0, g1))
# mantener y las dos instancias
s = {'func': 'move_up', 'inst': 'both'}
key('k', 'speed', s, 'keyDown'); pump(1.3)
d1, d2 = [x for x in drain(u1) if 'move_up' in x], [x for x in drain(u2) if 'move_up' in x]
key('k', 'speed', s, 'keyUp'); pump(0.4)
e1 = [x for x in drain(u1) if 'move_up' in x]
chk('S6. mantener: down repetido cada 0,5 s en las dos instancias y up al soltar', len(d1) >= 2 and len(d2) >= 2 and all(x.endswith(' down') for x in d1) and e1 and e1[-1].endswith(' up'), (d1, d2, e1))
drain(u2)
s = {'func': 'boost_move', 'op': 'hold', 'inst': 'i2'}
key('k', 'camera', s, 'keyDown'); a = orders(u2); key('k', 'camera', s, 'keyUp'); b = orders(u2)
key('k', 'camera', s, 'keyDown', True); c = orders(u2)
key('k', 'speed', {'func': 'turn_up', 'inst': 'i2'}, 'keyDown', True); d = orders(u2)
chk('S6b. «On while held»: on al pulsar y off al soltar; dentro de una multiaccion, alternar y un toque', a and a[0].endswith(' boost_move on') and b and b[0].endswith(' boost_move off')
    and c and c[0].endswith(' boost_move toggle') and d and d[0].endswith(' turn_up tap'), (a, b, c, d))
n0 = len(msgs)
press('k', 'dofset', {'key': 'fnumber', 'val': '2.8; x', 'inst': 'i1'}); pump(0.3); g = [x for x in drain(u1) if 'ping' not in x]
press('k', 'bookmark', {'func': 'bm_goto', 'num': 'abc', 'inst': 'i1'}); pump(0.3); g += [x for x in drain(u1) if 'ping' not in x]
al = [m for m in msgs[n0:] if m.get('event') == 'showAlert']
chk('S6c. un valor o un numero no valido no manda nada y la tecla ensena el aviso', not g and len(al) == 2, (g, len(al)))

# ---------------------------------------------------------------- estado del mod -> teclas
def enc(s): return urllib.parse.quote(s, safe='-._~')
def state(track=1, mission=1, cockpit=2):
    return ('inst=DCS mission=%d view=object track=%d sticky=0 level=1 boost_move=0 boost_turn=0 autozoom=0 group_fit=0 shake=1 speed_move=160.0 speed_turn=55.0 ver=9.9.9 rec=1 chase=1 orbit=0 '
      'chase_grp=%s bm=2/5 bm_name=%s grp=1/3 grp_name=%s take_track=0 msg=%s tgt=%s tgt_type=F-16C tgt_n=4 tgt_dist=812 tgt_alt=1500 tgt_agl=1200 tgt_spd=210.5 '
      'vmode=free veh=%s veh_unit=%s veh_type=F-16C veh_n=4 nxt=%s nxt_n=2 prv=%s prv_n=1 bmv_n=5 bmv_cur=2 bmv_ni=3 bmv_next=%s bmv_pi=1 bmv_prev=%s '
      'cam=%s sel_ac=%s sel_ac_i=2 sel_ac_n=6 sel_vw=%s sel_vw_i=1 sel_vw_n=3 sel_bm=%s sel_bm_i=2 sel_bm_n=5 sel_ac_pi=1 sel_ac_prev=%s sel_ac_ni=3 sel_ac_next=%s sel_vw_pi=3 sel_vw_prev=%s sel_vw_ni=2 sel_vw_next=%s sel_bm_pi=1 sel_bm_prev=%s sel_bm_ni=3 sel_bm_next=%s '
      'rt=%s rt_i=1 rt_n=2 rt_keys=4 rt_play=1 rt_loop=0 rt_kf=2 rt_len=20.0 rt_cur=3 rt_prev=%s rt_next=%s rt_spd=25 cockpit=%d '
      'dof=1 dof_prof=%s dof_prof_sel=%s dof_f=2.8 dof_f_sel=4.0 dof_focus=812 dof_src=externo dof_mode=1 dof_osd=1 dof_trans=2.0 dof_mm=690 dof_sel=%s dof_sel_i=2 dof_sel_n=6 dof_sel_dist=812 dof_phase=siguiendo dof_follow=1 dof_tgt=%s '
      'dof_sel_prev=%s dof_sel_next=%s dof_f_prev=2.8 dof_f_next=5.6 dof_prof_prev=%s dof_prof_next=%s') % ((mission, track) + tuple(enc(x) for x in (
      'YILDIZ', 'Torre norte', 'YILDIZ', 'Marcador 2/5: Torre norte', 'YILDIZ', 'YILDIZ', 'YILDIZ-2', 'ÁGUILA', 'PATRULLA', 'Pista 27', 'Torre sur',
      '1-2-3-4', 'YILDIZ-2', 'Ala izquierda', 'Torre norte', 'YILDIZ-1', 'YILDIZ-3', 'Cola', 'Morro', 'Torre sur', 'Pista 27', 'Pasada baja', 'Vuelta sur', 'Pasada baja 2')) + (cockpit,) + tuple(enc(x) for x in (
      'Helios 44-2', 'Jupiter-9', 'YILDIZ-2', 'YILDIZ-2', 'YILDIZ-1', 'YILDIZ-3', 'Moderno', 'Jupiter-9')))
tx = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
def feed(st, port=None, n=3):
    for _ in range(n): tx.sendto(('C6S1 %d %s' % (port or P1, st)).encode('ascii'), ('127.0.0.1', PS)); pump(0.2)
KEYS = {'kt': ('camera', {'func': 'track', 'inst': 'i1'}), 'kl': ('camera', {'func': 'sticky', 'inst': 'i1'}), 'kn': ('select', {'func': 'sel_ac_next', 'inst': 'i1'}),
        'ko': ('select', {'func': 'take_onboard', 'inst': 'cur'}), 'kc': ('select', {'func': 'take_cockpit', 'inst': 'cur'}), 'kb': ('bookmark', {'func': 'bm_goto', 'num': '7', 'inst': 'i1'}),
        'kr': ('route', {'func': 'rt_play', 'inst': 'both'}), 'kd': ('dof', {'func': 'dof_f_close', 'inst': 'i1'}), 'ks': ('dofset', {'key': 'fnumber', 'val': '5.6', 'inst': 'i1'}),
        'ki': ('info', {'show': 'tgt_spd', 'inst': 'i1'}), 'kj': ('info', {'inst': 'i2'}), 'kx': ('camera', {'func': 'level', 'inst': 'i1', 'label': 'Horizonte <1>', 'show': 'tgt_dist', 'light': 'none'}),
        'kp': ('info', {'show': 'rt_next_name', 'inst': 'i1'}), 'k1': ('focusto', {'func': 'focus1'}), 'k2': ('focusto', {'func': 'focus2'}), 'km': ('select', {'func': 'aircraft_next', 'inst': 'i1'}), 'k9': ('select', {'func': 'sel_ac_prev', 'inst': 'i2'})}
n0 = len(msgs)
for ctx, (kind, s) in KEYS.items(): appear(ctx, kind, s)
feed(state())
IMG, STT, counts = {}, {}, {}
def collect(frm):
    for m in msgs[frm:]:
        if m.get('event') == 'setImage':
            IMG[m['context']] = base64.b64decode(m['payload']['image'].split('base64,', 1)[1]).decode('utf-8'); counts[m['context']] = counts.get(m['context'], 0) + 1
        if m.get('event') == 'setState': STT[m['context']] = m['payload']['state']
collect(n0)
if os.environ.get('C6D_SD_DUMP'): json.dump(IMG, open(os.environ['C6D_SD_DUMP'], 'w'))
import html
def texts(ctx): return [html.unescape(x) for x in re.findall(r'<text[^>]*>([^<]*)</text>', IMG.get(ctx, ''))]
def bg(ctx): m = re.search(r'<rect width="144" height="144" fill="(#[0-9A-F]+)"', IMG.get(ctx, '')); return m and m.group(1)
ON, OFF, AMBER, DEAD = '#2E7D32', '#1F3A4D', '#B26A00', '#2B2F33'
import xml.dom.minidom
okxml = []
for k, v in IMG.items():
    try: xml.dom.minidom.parseString(v.encode('utf-8'))
    except Exception as e: okxml.append('%s: %s' % (k, e))
chk('S7. cada tecla recibe su imagen (SVG valido de 144 x 144, en base64) y su estado', sorted(IMG) == sorted(KEYS) and not okxml and all('width="144"' in v for v in IMG.values())
    and all(m['payload']['image'].startswith('data:image/svg+xml;base64,') and m['payload'].get('target') == 0 for m in msgs[n0:] if m.get('event') == 'setImage'), (sorted(set(KEYS) - set(IMG)), okxml[:2]))
chk('S7b. v1.5: el nombre del recorrido siguiente sale descodificado (salia con %20)', 'Pasada baja 2' in ' '.join(texts('kp')) and '%' not in ''.join(texts('kp')), texts('kp'))
chk('S8. interruptores: seguimiento encendido = verde, estado 1 y el grupo seguido; seguimiento fijo apagado = azul, estado 0',
    bg('kt') == ON and STT.get('kt') == 1 and texts('kt') == ['AUTO TRACK', 'YILDIZ', '1'] and bg('kl') == OFF and STT.get('kl') == 0 and texts('kl') == ['LOCK', '1'], (bg('kt'), STT.get('kt'), texts('kt'), bg('kl'), texts('kl')))
chk('S9. elegir: lo que elegiria la flecha y su posicion; con numero: «BOOKMARK 7»; instancia fija = su numero en la esquina',
    texts('kn') == ['AIRCRAFT >', 'YILDIZ-3', '[3/6]', '1'] and ' '.join(texts('kb')) == 'BOOKMARK 7 1' and texts('kr')[-1] == '1+2' and 'Pasada' in ' '.join(texts('kr')) and bg('kr') == ON
    and texts('ko')[:1] == ['ONBOARD'] and bg('ko') == ON and 'Ala' in ' '.join(texts('ko')), (texts('kn'), texts('kb'), texts('kr'), texts('ko')))
chk('S10. cabina fuera = ambar; profundidad de campo: el diafragma siguiente; ajuste: clave y valor; dato suelto: velocidad del objetivo',
    bg('kc') == AMBER and STT.get('kc') == 0 and texts('kd')[:2] == ['APERTURE +', 'f/5.6'] and texts('ks')[:2] == ['F-NUMBER', '5.6'] and 'km/h' in ' '.join(texts('ki')) and '758' in ' '.join(texts('ki'))
    and texts('ki')[0].startswith('TARGET'), (bg('kc'), texts('kd'), texts('ks'), texts('ki')))
chk('S11. rotulo, dato y luz elegidos en la tecla (con caracteres de XML); instancia sin datos = gris y «Disconnected»',
    texts('kx')[:2] == ['Horizonte <1>', '812 m'] and '&lt;1&gt;' in IMG['kx'] and bg('kx') == OFF and bg('kj') == DEAD and 'Disconnected' in texts('kj') and bg('k9') == DEAD, (texts('kx'), bg('kx'), bg('kj'), texts('kj')))
chk('S12. instancias: la tecla de la instancia de destino, encendida, con su carpeta', bg('k1') == ON and 'DCS' in texts('k1') and texts('k1')[0] == 'DCS 1' and bg('k2') == OFF and STT.get('k1') == 1, (bg('k1'), texts('k1'), bg('k2')))
# nombres largos: caben (se parten en lineas y la letra baja)
st2 = state().replace('nxt=%s' % enc('ÁGUILA'), 'nxt=%s' % enc('Patrulla Acrobática Águila Líder de la Formación'))
feed(st2); collect(n0)
tm = texts('km')[:-1]; sizes = [int(x) for x in re.findall(r'font-size="(\d+)"', IMG['km'])]
ys = [float(x) for x in re.findall(r'<text x="72" y="([\d.]+)"', IMG['km'])]
chk('S13. un nombre largo (con acentos) se parte en lineas que caben en la tecla', len(tm) >= 4 and 'Águila' in ' '.join(tm) and all(len(l) * 0.5 * s <= 140 for l, s in zip(tm, sizes)) and max(ys) < 144 and min(ys) > 10, (tm, sizes, ys))
# sin cambios no se vuelve a mandar la imagen; con un cambio, solo la tecla que cambia
c0 = dict(counts); n1 = len(msgs)
feed(st2, n=4); collect(n1)
same = counts == c0
n1 = len(msgs)
feed(st2.replace(' track=1 ', ' track=0 ')); collect(n1)
ch = sorted(k for k in counts if counts[k] != c0.get(k))
chk('S14. sin cambios no se repiten las imagenes; al apagar el seguimiento solo cambia su tecla (azul, estado 0)', same and ch == ['kt'] and bg('kt') == OFF and STT.get('kt') == 0, (same, ch))
# al soltar una tecla se vuelve a poner el estado y la imagen del mod (Stream Deck la puede haber cambiado)
n1 = len(msgs); press('kl', 'camera', KEYS['kl'][1]); pump(0.5)
re1 = [m['event'] for m in msgs[n1:] if m.get('context') == 'kl']
chk('S14b. al soltar la tecla se repone su estado y su imagen', 'setState' in re1 and 'setImage' in re1, re1)
# ajustes de la tecla cambiados en el inspector
n1 = len(msgs)
sd({'event': 'didReceiveSettings', 'action': N + '.camera', 'context': 'kl', 'device': 'D', 'payload': {'settings': {'func': 'shake', 'inst': 'i1'}}}); pump(0.5); collect(n1)
chk('S15. al cambiar los ajustes de una tecla se repinta: camara en mano, encendida', ' '.join(texts('kl')) == 'HAND HELD 1' and bg('kl') == ON and STT.get('kl') == 1, (texts('kl'), bg('kl')))
# en el menu (sin mision) y sin respuesta
n1 = len(msgs); feed(state(mission=0)); collect(n1)
chk('S16. fuera de mision: teclas en gris y sin datos; el dato de estado dice «No mission»', bg('kt') == DEAD and ' '.join(texts('kt')) == 'AUTO TRACK 1' and bg('kn') == DEAD, (bg('kt'), texts('kt')))
feed(state()); n1 = len(msgs); pump(3.8); collect(n1)
chk('S16b. una instancia que deja de responder 3 s: sus teclas se apagan solas', bg('kt') == DEAD and bg('kl') == DEAD, (bg('kt'), bg('kl')))

# ---------------------------------------------------------------- dos instancias, destino y cambio de ventana
feed(state()); feed(state(track=0, cockpit=1).replace('inst=DCS ', 'inst=DCS.instancia1 '), port=P2)
n1 = len(msgs); collect(n1); drain(u1); drain(u2)
appear('kq', 'select', {'func': 'take_cockpit', 'inst': 'cur'}); appear('kw', 'focusto', {'func': 'focus_other'}); pump(0.4); collect(n1)
press('kq', 'select', {'func': 'take_cockpit', 'inst': 'cur'}); a1, a2 = orders(u1, 1), [x for x in drain(u2) if 'ping' not in x]
c1 = bg('kq')
press('k2', 'focusto', {'func': 'focus2'}); pump(0.5); collect(n1)
trig = open(D + '/Camera6DOF_switch.trigger').read() if os.path.exists(D + '/Camera6DOF_switch.trigger') else ''
press('kq', 'select', {'func': 'take_cockpit', 'inst': 'cur'}); b2, b1 = orders(u2, 1), [x for x in drain(u1) if 'ping' not in x]
chk('S17. destino: las teclas de «Active instance» van a la 1; «Instance 2» escribe la senal del vigilante (puerto y carpeta) y cambia el destino: van a la 2 y ensenan sus datos',
    a1 and not a2 and b2 and not b1 and ('port=%d target=DCS.instancia1' % P2) in trig and c1 == AMBER and bg('kq') == ON and bg('k2') == ON and bg('k1') == OFF
    and 'Instance 2' in ' '.join(texts('kw')), (a1, a2, b2, b1, trig, c1, bg('kq'), texts('kw')))
press('kw', 'focusto', {'func': 'focus_other'}); pump(0.4); collect(n1)
t2 = open(D + '/Camera6DOF_switch.trigger').read()
press('kw', 'focusto', {'func': 'target_toggle'}); pump(0.4)
t3 = open(D + '/Camera6DOF_switch.trigger').read()
chk('S17b. «The other instance» vuelve a la 1 con su senal; «Target only» cambia el destino sin tocar la ventana', ('port=%d target=DCS' % P1) in t2 and t3 == t2 and bg('k1') == ON, (t2, t3))
# el destino sigue a la ventana activa de DCS (archivo del vigilante), si el ajuste lo dice
open(D + '/Camera6DOF_focus.txt', 'w').write('dcs=1 ports=%d inst=DCS seq=1 act=0' % P1); pump(0.6)
press('kq', 'select', {'func': 'take_cockpit', 'inst': 'cur'}); f0 = orders(u2, 1); drain(u1)
sd({'event': 'didReceiveGlobalSettings', 'payload': {'settings': dict(GLOB, followFocus=True, folder2='DCS.instancia1')}}); pump(0.8)
feed(state(), n=2); feed(state(track=0).replace('inst=DCS ', 'inst=DCS.instancia1 '), port=P2, n=2)
open(D + '/Camera6DOF_focus.txt', 'w').write('dcs=1 ports=%d inst=DCS seq=2 act=0' % P1); pump(0.6); drain(u1); drain(u2)
press('kq', 'select', {'func': 'take_cockpit', 'inst': 'cur'}); f1 = orders(u1, 1)
chk('S18. «Follow window»: apagado, el destino no cambia con la ventana activa; encendido, pasa a la instancia de la ventana activa', f0 and f1, (f0, f1))
# vigilante: con dos instancias y sin el en marcha el plugin lo arranca (solo en Windows: aqui no lo intenta) y sabe si esta vivo
appear('kv', 'info', {'show': 'switcher'}); pump(3.5); n1 = len(msgs); collect(0)
v0 = texts('kv')
t_end = time.time() + 4.5
while time.time() < t_end: open(D + '/Camera6DOF_switch.alive', 'w').write(str(time.time())); pump(0.5)
collect(n1)
chk('S19. el dato «Window switcher»: «Not running» sin el archivo "vivo" del vigilante y «Running» (verde) con el', 'Not running' in ' '.join(v0) and 'Running' in texts('kv') and bg('kv') == ON
    and 'dos instancias' in plog(), (v0, texts('kv'), bg('kv')))
# inspector: pide el estado
feed(state(), n=2); n1 = len(msgs); sd({'event': 'propertyInspectorDidAppear', 'action': N + '.camera', 'context': 'kt', 'device': 'D'}); pump(0.4)
pi = [m for m in msgs[n1:] if m.get('event') == 'sendToPropertyInspector']
chk('S20. el inspector recibe la version del plugin y el estado de las instancias', pi and pi[0]['context'] == 'kt' and pi[0]['payload']['version'] == T['version'] and 'Instance 1: In mission (DCS, mod v9.9.9)' in pi[0]['payload']['text'], pi[:1])
# una tecla dentro de una multiaccion no se pinta; una que desaparece deja de recibir imagenes
n1 = len(msgs)
sd({'event': 'willAppear', 'action': N + '.camera', 'context': 'kz', 'device': 'D', 'payload': {'isInMultiAction': True, 'settings': {'func': 'track'}}})
sd({'event': 'willDisappear', 'action': N + '.camera', 'context': 'kt', 'device': 'D', 'payload': {'settings': {}}})
feed(state(track=0)); feed(state(track=1))
late = [m['context'] for m in msgs[n1:] if m.get('event') in ('setImage', 'setState') and m.get('context') in ('kz', 'kt')]
chk('S21. no se pintan las teclas de una multiaccion ni las que ya no estan a la vista', not late, late)
lg = plog()
errs = [l for l in lg.splitlines() if 'ERROR' in l]
chk('S22. el registro: version, conexion, ajustes, ordenes; ni un ERROR', ('plugin de Stream Deck v%d iniciado' % T['version']) in lg and 'conectado con Stream Deck' in lg and '-> DCS 127.0.0.1:%d  track toggle' % P1 in lg
    and ('estado en %d' % PS) in lg and not errs, errs[:3] or lg[:200])
fake.stdin.write(b'quit\n'); fake.stdin.flush()
try: proc.wait(timeout=10); closed = True
except Exception: proc.kill(); closed = False
chk('S23. al cerrar Stream Deck la conexion el plugin termina solo', closed and 'plugin detenido' in plog(), plog()[-200:])
try: fake.wait(timeout=5)
except Exception: fake.kill()

# ---------------------------------------------------------------- inspector de propiedades (Chromium)
try:
    from playwright.sync_api import sync_playwright
except Exception:
    print('PASS S30. playwright no esta instalado: inspector no probado'); sys.exit(0)
FAKE_WS = """
window.__sent = []; window.__socks = [];
window.WebSocket = function (url) { var s = this; s.url = url; s.readyState = 0; window.__socks.push(s);
  s.send = function (d) { window.__sent.push(JSON.parse(d)); };
  setTimeout(function () { s.readyState = 1; if (s.onopen) s.onopen({}); }, 10); };
"""
with sync_playwright() as pw:
    br = pw.chromium.launch(); pg = br.new_page(); perr = []
    pg.on('pageerror', lambda e: perr.append(str(e)))
    pg.add_init_script(FAKE_WS)
    def open_pi(kind, settings):
        pg.goto('file://' + PD + '/ui/pi.html')
        pg.evaluate("([k, s]) => { window.__sent = []; connectElgatoStreamDeckSocket(1234, 'CTX', 'registerPropertyInspector', '{}', JSON.stringify({ action: '%s.' + k, context: 'CTX', payload: { settings: s } })); }" % N, [kind, settings])
        pg.wait_for_timeout(80)
    open_pi('camera', {})
    reg = pg.evaluate('window.__sent')
    f = pg.evaluate("Array.from(document.querySelectorAll('#fields .row')).map(r => [r.querySelector('label').textContent, r.querySelector('select,input').id, r.querySelector('select') ? r.querySelector('select').options.length : 0])")
    chk('S30. inspector: se registra, pide los ajustes globales y el estado, y ensena los campos de la accion (funcion, al pulsar, instancia)',
        reg[0] == {'event': 'registerPropertyInspector', 'uuid': 'CTX'} and reg[1]['event'] == 'getGlobalSettings' and reg[2]['event'] == 'sendToPlugin'
        and f == [['Function', 'f_func', len(TPG.CAM)], ['When pressed', 'f_op', 4], ['DCS instance', 'f_inst', 4]] and not perr, (reg, f, perr))
    pg.select_option('#f_func', 'shake'); pg.select_option('#f_inst', 'i2'); pg.fill('#d_label', 'MANO'); pg.select_option('#d_show', 'tgt_dist'); pg.select_option('#d_light', 'none')
    last = [m for m in pg.evaluate('window.__sent') if m['event'] == 'setSettings'][-1]
    chk('S31. inspector: cada cambio guarda los ajustes de la tecla (orden del mod, instancia, rotulo, dato y luz)',
        last == {'event': 'setSettings', 'context': 'CTX', 'payload': {'func': 'shake', 'inst': 'i2', 'label': 'MANO', 'show': 'tgt_dist', 'light': 'none'}}, last)
    nstates = pg.evaluate("document.querySelectorAll('#d_show optgroup option').length")
    open_pi('route', {'func': 'rt_goto', 'num': '4', 'inst': 'both', 'show': 'rt_name'})
    v = pg.evaluate("[document.getElementById('f_func').value, document.getElementById('f_num').value, document.getElementById('f_inst').value, document.getElementById('d_show').value, document.getElementById('row_num').style.display]")
    pg.select_option('#f_func', 'rt_play'); hid = pg.evaluate("document.getElementById('row_num').style.display")
    chk('S32. inspector: abre con los ajustes guardados; el numero solo se ve en las opciones «numero»; la lista de datos lleva los %d estados' % len(T['states']),
        v == ['rt_goto', '4', 'both', 'rt_name', ''] and hid == 'none' and nstates == len(T['states']), (v, hid, nstates))
    pg.evaluate("window.__socks[window.__socks.length - 1].onmessage({ data: JSON.stringify({ event: 'didReceiveGlobalSettings', payload: { settings: { port1: '50001', followFocus: false } } }) })")
    pg.evaluate("window.__socks[window.__socks.length - 1].onmessage({ data: JSON.stringify({ event: 'sendToPropertyInspector', payload: { c6d: 'status', version: 1, text: 'Instance 1: In mission' } }) })")
    pg.evaluate("document.querySelector('details').open = true")
    g0 = pg.evaluate("[document.getElementById('g_port1').value, document.getElementById('g_followFocus').checked, document.getElementById('g_autoSwitcher').checked, document.getElementById('status').textContent]")
    pg.fill('#g_folder2', 'DCS.instancia1'); pg.dispatch_event('#g_folder2', 'change'); pg.check('#g_followFocus')
    gs = [m for m in pg.evaluate('window.__sent') if m['event'] == 'setGlobalSettings'][-1]
    chk('S33. inspector: ajustes del plugin (puertos, carpetas, seguir la ventana) y linea de estado',
        g0[:3] == ['50001', False, True] and 'plugin v1' in g0[3] and 'In mission' in g0[3]
        and gs == {'event': 'setGlobalSettings', 'context': 'CTX', 'payload': {'port1': '50001', 'followFocus': True, 'folder2': 'DCS.instancia1'}} and not perr, (g0, gs, perr))
    every = []
    for kind in T['actions']:
        open_pi(kind, {})
        n = pg.evaluate("document.querySelectorAll('#fields .row').length")
        if n != len(T['actions'][kind]['fields']): every.append(kind)
    chk('S34. inspector: las %d acciones tienen su formulario, sin errores de la pagina' % len(T['actions']), not every and not perr, (every, perr))
    br.close()
