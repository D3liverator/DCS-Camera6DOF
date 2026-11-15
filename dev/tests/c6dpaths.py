# Rutas comunes de las pruebas (relativas al repositorio). Lo importan todas las pruebas.
import os
TESTS = os.path.dirname(os.path.abspath(__file__)) + '/'
REPO = os.path.abspath(os.path.join(TESTS, '..', '..')) + '/'
ES = REPO + 'es/'
MOD = ES + 'Saved Games/DCS/'                       # mod tal cual se publica
HTML = ES + 'Camera6DOF-Configurador.html'          # el configurador que se publica
NXHTML = HTML
HTMLURL = 'file://' + HTML + '?lang=es'            # las pruebas, en espanol
HTMLURL_EN = 'file://' + HTML + '?lang=en'         # (valores por defecto: el idioma de una configuracion nueva es el de la pagina)
FIX = TESTS + 'fixtures/'
OUT = os.environ.get('C6D_OUT', '/tmp/c6d_test_out/')    # capturas y salidas temporales
os.makedirs(OUT, exist_ok=True)

def copy_mod(src, dst):
    """Copia los scripts del mod (el hook y toda la carpeta Scripts/Camera6DOF) de src a dst (las carpetas ya existen)."""
    import shutil
    shutil.copy(src + 'Scripts/Hooks/Camera6DOF-hook.lua', dst + 'Scripts/Hooks/Camera6DOF-hook.lua')
    for f in os.listdir(src + 'Scripts/Camera6DOF'):
        if os.path.isfile(src + 'Scripts/Camera6DOF/' + f): shutil.copy(src + 'Scripts/Camera6DOF/' + f, dst + 'Scripts/Camera6DOF/' + f)

def nx_go(pg, view, item=None):
    """Configurador: abre un apartado (y una entrada de su lista) y despliega sus «Mas opciones»."""
    pg.click('#tab-' + view); pg.wait_for_timeout(60)
    if item: pg.click('.nxrail button[data-item="%s"]' % item); pg.wait_for_timeout(60)
    pg.evaluate("() => document.querySelectorAll('details.nxmore').forEach(d => { d.open = true; })")

def nx_hand(pg, path, src, dev=None):
    """Configurador: escribe a mano el eje o boton de una asignacion (ya a la vista); src = '' lo quita."""
    row = '.nxbind[data-path="%s"]' % path
    if pg.locator(row + ' .nxman').count() == 0: pg.locator(row + ' .nxact .btn', has_text='A mano').click(); pg.wait_for_timeout(60)
    for i, v in ((0, src), (1, dev)):
        if v is None or pg.locator(row + ' .nxman input').count() <= i: continue
        f = pg.locator(row + ' .nxman input').nth(i); f.fill(v); f.dispatch_event('change'); pg.wait_for_timeout(100)
