# v0.30.0: idioma del mod (language = 'en' | 'es'; sin definir, ingles). Los avisos se escriben en espanol en el codigo y
# i18n.lua los traduce al mostrarlos; los logs no se traducen. Cada texto que el codigo puede mostrar tiene traduccion.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import re, shutil, tempfile
from lupa.lua51 import LuaRuntime
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
res = []
def chk(n, ok, i=''):
    res.append(ok); print(('PASS ' if ok else 'FAIL ') + n + (' | ' + str(i)[:400] if i != '' else ''))
D = SRC + 'Scripts/Camera6DOF/'
lua = LuaRuntime(unpack_returned_tuples=True)
lua.globals().F = D + 'i18n.lua'
I = lua.execute('return dofile(F)')
tr = lambda t, lang='en': (I.set(lang), I.tr(t))[1]
chk('I1. sin idioma definido o con uno desconocido: ingles', (I.set(None), I.lang)[1] == 'en' and (I.set('fr'), I.lang)[1] == 'en' and (I.set('es'), I.lang)[1] == 'es')
chk('I2. en espanol el texto sale tal cual', tr('Marcador 3 guardado: Torre', 'es') == 'Marcador 3 guardado: Torre')
CASOS = [('Marcador 3 guardado: Torre', 'Bookmark 3 saved: Torre'), ('Marcador 2/5: Cabecera 09', 'Bookmark 2/5: Cabecera 09'),
    ('Marcador borrado: Torre (quedan 4)', 'Bookmark deleted: Torre (4 left)'), ('Grupo 2/3: Patrulla (4)', 'Group 2/3: Patrulla (4)'),
    ('Velocidad de traslacion: 12.5 m/s (x0.80)', 'Translation speed: 12.5 m/s (x0.80)'), ('Seguimiento fijo: ACTIVADO', 'Locked tracking: ON'),
    ('Recorrido 1/2: Pasada (3 keyframes, bucle)', 'Route 1/2: Pasada (3 keyframes, loop)'), ('Pasada: keyframe 3 anadido (30 m/s)', 'Pasada: keyframe 3 added (30 m/s)'), ('Pasada: tramo al keyframe 2: 40 m/s', 'Pasada: leg to keyframe 2: 40 m/s'),
    ('Pasada: bucle encendido', 'Pasada: loop on'), ('Orbita libre de grupo: Patrulla', 'Group free orbit: Patrulla'), ('Vista de avion: Solo', 'Aircraft view: Solo'),
    ('Foco elegido: Automatico (120 m)', 'Focus chosen: Automatic (120 m)'), ('Foco: Solo-1 (siguiendo)', 'Focus: Solo-1 (following)'), ('Diafragma: f/2.8', 'Aperture: f/2.8'),
    ('Camera6DOF v0.30.0 listo (entrada OK). Pulsa F11 para la camara libre.', 'Camera6DOF v0.30.0 ready (input OK). Press F11 for the free camera.'),
    ('Automatico', 'Automatic'), ('sin vistas', 'no views'), ('Un nombre de grupo cualquiera', 'Un nombre de grupo cualquiera')]
bad = [(a, tr(a)) for a, b in CASOS if tr(a) != b]
chk('I3. avisos con numeros y nombres: se traduce el texto y se conservan los datos', not bad, bad[:3])
dbg = 'Camera6DOF [camara libre ACTIVA]\nfwd +0.10  right +0.00  up +0.00 | tilt +0.00  roll +0.00  pan +0.00\nentrada pan +0.10 | env 12 err 0 | motor OK\nvel x1.0 giro x2.0 | NIVELADO | SEGUIMIENTO FIJO | ZOOM AUTO | ENCUADRE | EN MANO'
chk('I3b. el indicador de depuracion (debug.overlay), tambien', tr(dbg) == 'Camera6DOF [free camera ACTIVE]\nfwd +0.10  right +0.00  up +0.00 | tilt +0.00  roll +0.00  pan +0.00\ninput pan +0.10 | sent 12 err 0 | engine OK\nspeed x1.0 turn x2.0 | LEVEL | LOCKED TRACKING | ZOOM AUTO | FRAMING | HANDHELD' and tr(dbg, 'es') == dbg, tr(dbg))
# todos los textos fijos que el codigo manda a la pantalla tienen traduccion (se buscan en el codigo)
src = {f: open(D + f, encoding='utf-8').read() for f in os.listdir(D) if f.endswith('.lua')}
src['hook'] = open(SRC + 'Scripts/Hooks/Camera6DOF-hook.lua', encoding='utf-8').read()
lits = set()
for f, s in src.items():
    for m in re.finditer(r"(?:notify|H\.overlay|H\.notice|msg|osd)\((?:L, )?(?:string\.format\()?'((?:[^'\\]|\\.)*)'", s): lits.add(m.group(1))
    if f == 'bookmarks.lua':
        for m in re.finditer(r"(?:^\s+\w+\s*=|B\.MSG\.\w+ =)\s*'((?:[^'\\]|\\.)*)'", s[s.index('B.MSG = {'):s.index('B.M.MSG = B.MSG')], re.M): lits.add(m.group(1))
def sample(t):                       # un ejemplo del texto: los %d, %s... con valores
    t = t.replace('\\n', '\n').replace('\\\\', '\\').replace('\\"', '"')
    t = re.sub(r'%\.?\d*[dg]', '3', t); t = re.sub(r'%\.\d+f', '1.5', t); t = t.replace('%s', 'X')
    return t
# (trozos que se completan con otro texto antes de mostrarse, comprobados enteros en I3, y uno que es igual en ingles)
TROZOS = {'%s: bucle %s', '%s: keyframe %d/%d', 'Camera6DOF v', 'Camera6DOF v%s listo (entrada %s). Pulsa F11 para la camara libre.', 'Recorrido ', 'Seguimiento fijo: ', 'Seguir al objetivo: '}
miss = sorted(t for t in lits if len(t) > 3 and t not in TROZOS and tr(sample(t)) == sample(t) and re.search(r'[a-z]{4}', t))
chk('I4. los %d textos fijos que el codigo muestra en pantalla tienen traduccion' % len(lits), len(lits) > 60 and not miss, miss[:6])
# de punta a punta: el aviso de primer arranque sale en el idioma de la configuracion
PRE = open(TESTS + 'harness_pre2.lua').read()
def session(cfg):
    d = tempfile.mkdtemp() + '/'
    for sub in ('Scripts/Hooks', 'Scripts/Camera6DOF', 'Logs', 'Config'): os.makedirs(d + sub)
    copy_mod(MOD, d)                 # el mod tal cual (run_tests.py pone debajo una base con ejes y en espanol)
    open(d + 'Config/Camera6DOF.lua', 'w').write(cfg)
    L = LuaRuntime(unpack_returned_tuples=True); L.globals().DIR = d; L.execute(open(TESTS + 'harness_net.lua').read()); L.execute(PRE)
    return L.eval("""function() local W=newWorld(); local txt={}
      local o=net.dostring_in; net.dostring_in=function(s,c) if s=='mission' then txt[#txt+1]=c end return o(s,c) end
      W.freecam(); W.frame(400)
      local f=io.open(DIR..'Logs/Camera6DOF_Hook.log','rb'); local h=f and f:read('*a') or ''; if f then f:close() end
      return table.concat(txt,' ## '), h end""")()
pk = open(MOD + 'Config/Camera6DOF.lua').read()
t, h = session(pk)
chk('I5. configuracion del paquete (language = en): el aviso de primer arranque, en ingles; el log, en espanol', 'no axis is assigned yet' in t and 'ningun eje asignado' in h, t[:200])
t, h = session(pk.replace("language = 'en'", "language = 'es'"))
chk('I6. con language = es, en espanol', 'todavia no hay ningun eje asignado' in t, t[:200])
t, h = session(pk.replace("    language = 'en',", ""))
chk('I7. sin la opcion language: ingles', 'no axis is assigned yet' in t, t[:200])
print('%d / %d' % (sum(res), len(res)))
