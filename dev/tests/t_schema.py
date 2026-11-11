# Fase 2 (esquema unico de opciones): el saneado generado desde dev/schema/opciones.py da lo mismo que el de la v0.4.2,
# el configurador escribe lo mismo que el de la v0.4.2 y el configurador y el mod recortan igual.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import tempfile, shutil, json, random, subprocess, runpy
from lupa.lua51 import LuaRuntime

R = []
def chk(n, ok, i=''):
    R.append(ok); print(('PASS ' if ok else 'FAIL ') + n + (' | ' + str(i)[:600] if i != '' and not ok else ''))

OPS = runpy.run_path(REPO + 'dev/schema/opciones.py')['OPCIONES']
NEWOPT = ('cockpit_release', 'shift', 'chase', 'hook_camera', 'engine')          # opciones nuevas desde la v0.4.2 (se prueban en t_shift.py y t_chase.py)
OPS = [o for o in OPS if o['p'].split('.')[0] not in NEWOPT and not (o['p'].startswith('zoom.') and o['t'] == 'removed') and not o['p'].startswith('shake.onboard_') and o['p'] not in ('debug.record_keep', 'views.buttons', 'views.orbit_free', 'view_transition.duration', 'view_transition.duration_long')]   # view_transition: limites mas altos desde la v0.13.2
ZOOM_OLD = ('set', 'threshold', 'proportional', 'period', 'axis_mode', 'rate', 'axis_symbol', 'axis_action', 'dump', 'in_cmd', 'out_cmd')   # quitadas en v0.6.3
import re as _re
def _zoomline(l):
    if l.strip().startswith('track = {'): return _re.sub(r', predict = (true|false)', '', l)      # track.predict: nueva en v0.8.2
    if l.strip().startswith('views = {'): l = _re.sub(r'(buttons = \'[a-z]+\', |, buttons = \'[a-z]+\'|buttons = \'[a-z]+\')', '', l).replace('{  }', '{}')   # nueva en v0.12.0
    if l.strip().startswith('views = {'): l = _re.sub(r'(orbit_free = \{[^{}]*\}, |, orbit_free = \{[^{}]*\}|orbit_free = \{[^{}]*\})', '', l).replace('{  }', '{}')   # nueva en v0.14.0
    if l.strip().startswith('debug = {'): return _re.sub(r', record_keep = [^,}\s]+', '', l)   # nueva en v0.11.9
    l = _re.sub(r"(\{ src = '[^']*'[^{}]*?), shift = true", r"\1", l)   # shift en ejes y botones (posterior a la v0.4.2; la v0.4.2 lo hereda del de por defecto)
    if l.strip().startswith('view_transition = {'): return _re.sub(r'duration(_long)? = [^,}\s]+, ', '', l)   # limites mas altos en v0.13.2
    if l.strip().startswith('shake = {'): return _re.sub(r', onboard_(gain|frequency|damping) = [^,}\s]+', '', l)   # nuevas en v0.11.7
    if not l.strip().startswith('zoom = {'): return l
    for k in ZOOM_OLD: l = _re.sub(r', %s = (\{[^}]*\}|[^,}\s]+)' % k, '', l)
    return l
V010_TOP = ('active_layers', 'external_views', 'external_min_distance')      # quitadas en la v0.10.0
V010_SUB = ('in_object', 'native_gap', 'aircraft_gap', 'aircraft_max', 'look_origin', 'track_origin')
def _v010(l):
    for k in V010_SUB: l = _re.sub(r',? %s = [^,}\s]+' % k, '', l)
    l = l.replace('{ ,', '{').replace('{  }', '{}')
    return _re.sub(r'\s+--.*$', '', l)                                    # comentarios al final de la linea (cambian entre versiones)
def strip(t): return '\n'.join(_v010(_zoomline(l)) for l in t.splitlines() if not l.strip().startswith(NEWOPT) and not l.strip().startswith(V010_TOP) and not l.strip().startswith('--') and 'boton shift' not in l and '-- vista de avion' not in l)
LUA_ZOOM_OLD = "function(c) if type(c.zoom)=='table' then for _,k in ipairs({%s}) do c.zoom[k]=nil end; if c.zoom.mode=='keys' or c.zoom.mode=='auto' or c.zoom.mode=='axis' then c.zoom.mode='fov' end end return c end" % ','.join("'%s'" % k for k in ZOOM_OLD)
# v0.10.0: opciones de las vistas de DCS quitadas (F2, vista de objeto); de views.codes solo queda free
LUA_V010 = """function(c) c.active_layers=nil; c.external_views=nil; c.external_min_distance=nil
  if type(c.level)=='table' then c.level.in_object=nil end; if type(c.track)=='table' then c.track.in_object=nil end
  if type(c.bookmarks)=='table' then c.bookmarks.native_gap=nil end
  if type(c.views)=='table' then c.views.aircraft_gap=nil; c.views.aircraft_max=nil; if type(c.views.codes)=='table' then c.views.codes={ free=c.views.codes.free } end end
  if type(c.view_transition)=='table' then c.view_transition.look_origin=nil; c.view_transition.track_origin=nil end
  return c end"""
OLD = FIX + 'shared_v0.4.2.lua'
NEW = MOD + 'Scripts/Camera6DOF/shared.lua'
PKG = open(MOD + 'Config/Camera6DOF.lua', encoding='utf-8').read()

# ---------------------------------------------------------------- 0. generado al dia
r = subprocess.run([sys.executable, REPO + 'dev/schema/build.py', '--check'], capture_output=True, text=True)
chk('S0. shared.lua, schema_gen.js y LEEME al dia con el esquema', r.returncode == 0, r.stdout + r.stderr)

# ---------------------------------------------------------------- utilidades
def lua_src(v):
    if v is None: return 'nil'
    if isinstance(v, bool): return 'true' if v else 'false'
    if isinstance(v, (int, float)): return repr(v)
    if isinstance(v, str): return "'" + v.replace('\\', '\\\\').replace("'", "\\'") + "'"
    if isinstance(v, list): return '{ ' + ', '.join(lua_src(x) for x in v) + ' }'
    return '{ ' + ', '.join('[%s] = %s' % (lua_src(k), lua_src(x)) for k, x in v.items() if x is not None) + ' }'

class Mod:
    def __init__(self, shared):
        self.d = tempfile.mkdtemp() + '/'; os.makedirs(self.d + 'Config'); os.makedirs(self.d + 'Logs')
        self.lua = LuaRuntime(unpack_returned_tuples=True)
        self.lua.execute("package.preload['lfs']=function() return { writedir=function() return '%s' end, attributes=function() return nil end } end" % self.d)
        self.S = self.lua.eval('dofile')(shared)
        self.ser = self.lua.eval("""function(t) local function s(v) if type(v)=='number' then return string.format('%.10g', v) end
            if type(v)~='table' then return tostring(v) end local ks={} for k in pairs(v) do ks[#ks+1]=tostring(k) end table.sort(ks)
            local o={} for _,k in ipairs(ks) do local kk=k if v[k]==nil then kk=tonumber(k) end o[#o+1]=k..'='..s(v[kk]) end
            return '{'..table.concat(o,',')..'}' end return s(t) end""")
        self.tojson = self.lua.eval("""function(t) local function s(v) if type(v)=='table' then local o={} local n=0 for k,x in pairs(v) do n=n+1
            o[#o+1]=string.format('%q',tostring(k))..':'..s(x) end if n==0 then return '{}' end return '{'..table.concat(o,',')..'}'
            elseif type(v)=='string' then return string.format('%q',v) elseif type(v)=='number' then return string.format('%.12g',v)
            else return tostring(v) end end return s(t) end""")
    def load(self, text):
        open(self.d + 'Config/Camera6DOF.lua', 'w').write(text)
        return self.S.load()
    def close(self): shutil.rmtree(self.d)

old, new = Mod(OLD), Mod(NEW)

# ---------------------------------------------------------------- 1. Lua: v0.4.2 = esquema
LOOSE = {'zoom.dump', 'boost.move.toggle', 'boost.turn.toggle', 'level.pitch'}   # antes cualquier valor no falso activaba; ahora solo true
rnd = random.Random(42)
def fuzz_value(o, valid):
    t, p = o['t'], o['p']
    if t in ('num', 'int'):
        lo, hi = o['lo'], o['hi']
        x = rnd.uniform(lo, hi); x = round(x) if t == 'int' or rnd.random() < .3 else round(x, 3)
        if valid: return min(hi, max(lo, x))
        return rnd.choice([x, x, lo - 1 - abs(lo), hi * 2 + 1, str(x), 'abc', True, {}, lo, hi])
    if t == 'bool':
        if valid or p in LOOSE: return rnd.choice([True, False])
        return rnd.choice([True, False, 1, 0, 'x'])
    if t == 'enum':
        if valid: return rnd.choice(o['v'])
        return rnd.choice(o['v'] + o.get('legacy', []) + ['zzz', 3])
    if t == 'button':
        good = [{'src': 'JOY_BTN3'}, {'src': 'JOY_BTN7', 'device': 'VKB'}, {'src': 'JOY_BTN_POV1_U', 'device': 'Controller'}]
        if valid: return rnd.choice(good)
        return rnd.choice(good + [{'src': 'JOY_BTN3', 'device': ''}, {'src': ''}, 'x', {'device': 'VKB'}])
    if t == 'removed': return None if valid else rnd.choice([None, 'udp', True])
    return None

def getx(c, path):
    for k in path.split('.'):
        c = c.get(k) if isinstance(c, dict) else None
    return c

def setp(cfg, path, v):
    ks = path.split('.'); t = cfg
    for k in ks[:-1]:
        if not isinstance(t.get(k), dict): t[k] = {}
        t = t[k]
    t[ks[-1]] = v

def fuzz_cfg(valid):
    c = {}
    for o in OPS:
        if rnd.random() < 0.35: continue
        v = fuzz_value(o, valid)
        if v is not None: setp(c, o['p'], v)
    if valid:          # sin los casos que la v0.5.0 corrige a proposito (min > max, ni alabeo ni cabeceo)
        for k in ('move', 'turn'):
            st = c.get('speed_step', {}).get(k, {})
            if 'max' not in st: st.pop('min', None)
            if 'min' in st and 'max' in st and st['min'] > st['max']: st['min'], st['max'] = st['max'], st['min']
        sh, w = c.get('send_hz', 120), c.get('watchdog', 1)
        if w < 2.5 / sh: c['watchdog'] = -(-250 // sh) / 100
        lv = c.get('level', {})
        if lv.get('roll') is False: lv['pitch'] = True
    if not valid:
        for top in ['track', 'zoom', 'boost', 'level', 'remote', 'views', 'sticky']:
            if rnd.random() < 0.06: c[top] = rnd.choice([5, 'x', True])
        if rnd.random() < .3: setp(c, 'views.codes', {'f2': rnd.choice([12, 0, 'a', 7.6]), 'zz': 3})
        if rnd.random() < .3: setp(c, 'remote.port', rnd.choice([47613, 47700, 50000, 'x', 70000]))
        if rnd.random() < .3: c['axes'] = {'forward': {'src': 'joy_y', 'deadzone': rnd.choice([2, 'x', 0.1]), 'expo': rnd.choice([-3, 0.5])}, 'bad': 3, 'up': {'src': 'JOY_Z', 'minus': {'src': 'JOY_RZ', 'mode': 'unsigned'}}}
        if rnd.random() < .3: c['device_patterns'] = rnd.choice([['Controller', 3, ''], [], 'x'])
        if rnd.random() < .3: c['active_layers'] = rnd.choice([[], ['CameraObject'], [5]])
        if rnd.random() < .2: c['instance'] = {'autostart': rnd.choice([True, 1, 'x'])}
        if rnd.random() < .2: c['zoom'] = dict(c['zoom'] if isinstance(c.get('zoom'), dict) else {}, axis_symbol=rnd.choice(['', 'X', 3]), axis_action=rnd.choice(['12', 'x', 4]), in_cmd=rnd.choice([{'down': '3'}, {'up': 1}, 5]))
    return c

cases = [('paquete', PKG), ('vacio', 'return {}')]
for i in range(400):
    cases.append(('fuzz%d' % i, 'return ' + lua_src(fuzz_cfg(valid=False))))
bad = []
for name, text in cases:
    o_ = old.load(text); o_.views.orbit_free = None; o_.cockpit_release = None; o_.hook_camera = None; o_.engine = None; o_.view_transition.duration = None; o_.view_transition.duration_long = None; o_.shift = None; o_.chase = None; o_.debug.record = None; o_.debug.record_minutes = None; o_.debug.record_radius = None; o_.track.predict = None; o_.shake.onboard_gain = None; o_.shake.onboard_frequency = None; o_.shake.onboard_damping = None; o_.debug.record_keep = None; o_.views.buttons = None; a = old.ser(old.lua.eval(LUA_V010)(old.lua.eval(LUA_ZOOM_OLD)(o_))); n = new.load(text); n.cockpit_release = None; n.hook_camera = None; n.engine = None; n.view_transition.duration = None; n.view_transition.duration_long = None; n.shift = None; n.chase = None; n.debug.record = None; n.debug.record_minutes = None; n.debug.record_radius = None; n.track.predict = None; n.shake.onboard_gain = None; n.shake.onboard_frequency = None; n.shake.onboard_damping = None; n.debug.record_keep = None; n.views.buttons = None; n.views.orbit_free = None; b = new.ser(n)
    if a != b: bad.append((name, text[:400], a[:300], b[:300]))
chk('S1. saneado igual que la v0.4.2 (paquete, vacio y %d al azar con valores fuera de limites)' % (len(cases) - 2), not bad, bad[:1])
c = new.load("return { level = { pitch = 1, roll = false }, zoom = { dump = 'si' }, boost = { move = { toggle = 1 } } }")
chk('S2. si/no con valor de seguridad false: solo true activa (antes cualquier valor); zoom.dump ya no existe',
    c.level.pitch is False and c.level.roll is True and c.zoom.dump is None and c.boost.move.toggle is False)
c = new.load("return { view_transition = { duration = 3 }, remote = { port = 47613 }, udp_port = 47613 }")
chk('S3. duration_long por defecto = duration; puerto remoto repetido lo desactiva', c.view_transition.duration_long == 3 and c.remote.enabled is False)

# ---------------------------------------------------------------- 2. configurador: v0.4.2 = esquema; configurador = mod
from playwright.sync_api import sync_playwright
def merge(dst, src):          # como mergeConfig del configurador: un boton ({ src = ... }) se toma entero (v0.13.2)
    for k, v in src.items():
        if isinstance(v, dict) and isinstance(dst.get(k), dict) and not isinstance(v.get('src'), str): merge(dst[k], v)
        elif v is not None: dst[k] = json.loads(json.dumps(v))
    return dst

with sync_playwright() as pw:
    br = pw.chromium.launch()
    def page(url):
        pg = br.new_page(); errs = []; pg.on('pageerror', lambda e: errs.append(str(e))); pg.goto(url); return pg, errs
    po, eo = page('file://' + FIX + 'configurador_v0.4.2.html')
    pn, en = page(HTMLURL)
    # la v0.4.2 llevaba los valores del paquete de entonces: se le ponen los de ahora (cambiar la configuracion del paquete no es un
    # cambio del configurador)
    po.evaluate("""(d)=>{ for(const k of Object.keys(DEFAULTS)) delete DEFAULTS[k]; Object.assign(DEFAULTS, JSON.parse(JSON.stringify(d))); delete DEFAULTS.cockpit_release; delete DEFAULTS.hook_camera; delete DEFAULTS.engine; delete DEFAULTS.shift; delete DEFAULTS.chase;
        Object.assign(DEFAULTS, { active_layers:['CameraFree','CameraObject'], external_views:true, external_min_distance:12 });
        DEFAULTS.level.in_object = false; DEFAULTS.track.in_object = false; DEFAULTS.bookmarks.native_gap = 0.1;
        DEFAULTS.views.aircraft_gap = 0.4; DEFAULTS.views.aircraft_max = 60; DEFAULTS.view_transition.look_origin = false; DEFAULTS.view_transition.track_origin = false; }""", pn.evaluate("()=>__c6.DEFAULTS"))   # v0.10.0: las opciones quitadas, con sus valores de entonces
    run = "(x)=>__c6.toLua(__c6.mergeConfig(x))"
    ev = lambda pg, x: strip(pg.evaluate(run, x))
    pk_o = strip(po.evaluate("(t)=>__c6.toLua(__c6.mergeConfig(__c6.parseLua(t)))", strip(PKG)))
    pk_n = strip(pn.evaluate("(t)=>__c6.toLua(__c6.mergeConfig(__c6.parseLua(t)))", PKG))
    chk('S4. configurador: el archivo del paquete se escribe igual que en la v0.4.2', pk_o == pk_n, (pk_o, pk_n))
    chk('S5. configurador: valores por defecto iguales que en la v0.4.2', ev(po, {}) == ev(pn, {}))
    bad = []
    for i in range(150):
        x = fuzz_cfg(valid=True)
        a, b = ev(po, x), ev(pn, x)
        if a != b: bad.append([l for l in zip(a.splitlines(), b.splitlines()) if l[0] != l[1]])
    chk('S6. configurador: 150 configuraciones validas al azar se escriben igual que en la v0.4.2', not bad, bad[:1])
    # el configurador recorta igual que el mod: cada opcion del esquema que escribe tiene el valor que le daria sanitize()
    pkg = pn.evaluate("()=>__c6.DEFAULTS")
    bad = []
    for i in range(200):
        x = fuzz_cfg(valid=False)
        for k in ('device_patterns', 'active_layers', 'axes'): x.pop(k, None)
        js = pn.evaluate("(x)=>__c6.mergeConfig(x)", x)
        lua = json.loads(new.tojson(new.load('return ' + lua_src(merge(json.loads(json.dumps(pkg)), x)))))
        for o in OPS:
            if o['t'] in ('custom', 'removed') or o['p'] == 'remote.enabled': continue      # remote.enabled: lo apaga un puerto repetido (solo el mod)
            if getx(x, o['p']) in o.get('legacy', []): continue                          # zoom.mode = 'axis': el mod lo acepta, el configurador no
            ks = o['p'].split('.'); a, b = js, lua
            for k in ks:
                a = a.get(k) if isinstance(a, dict) else None
                b = b.get(k) if isinstance(b, dict) else None
            if a is None: continue                     # no lo escribe: el mod usa su valor de seguridad
            if isinstance(a, float) or isinstance(b, float):
                same = isinstance(a, (int, float)) and isinstance(b, (int, float)) and abs(a - b) < 1e-6 * max(1, abs(b))
            else: same = a == b
            if not same: bad.append((o["p"], a, b, json.dumps(getx(x, o["p"]))))
    chk('S7. configurador y mod dejan cada opcion igual (200 configuraciones con valores fuera de limites)', not bad, bad[:2])
    t = pn.evaluate("(x)=>__c6.toLua(__c6.mergeConfig(x))", {'track': {'radius': 99999, 'button': {'src': 'JOY_BTN2', 'device': ''}}, 'send_hz': 'x'})
    chk('S8. configurador: recorta (radius 5000), quita device vacio y corrige send_hz no numerico',
        'radius = 5000' in t and "button = { src = 'JOY_BTN2' }" in t and 'send_hz = 30' in t, t)
    t = pn.evaluate("(x)=>__c6.toLua(__c6.mergeConfig(x))", {'speed_step': {'move': {'min': 900, 'max': 50}}, 'level': {'roll': False, 'pitch': False}, 'track': 5})
    chk('S8b. configurador: min > max se intercambian, sin alabeo ni cabeceo se usa alabeo y una tabla no valida usa los valores de seguridad',
        'min = 50, max = 900' in t and 'roll = true' in t and 'track = {}' in t, t)
    chk('S9. sin errores JS', not eo and not en, (eo, en))
    br.close()
old.close(); new.close()
print('TOTAL', sum(R), '/', len(R))
