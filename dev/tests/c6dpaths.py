# Rutas comunes de las pruebas (relativas al repositorio). Lo importan todas las pruebas.
import os
TESTS = os.path.dirname(os.path.abspath(__file__)) + '/'
REPO = os.path.abspath(os.path.join(TESTS, '..', '..')) + '/'
ES = REPO + 'es/'
MOD = ES + 'Saved Games/DCS/'                       # mod tal cual se publica
HTML = TESTS + 'antiguo/Camera6DOF-Configurador-antiguo.html'   # el configurador anterior: arnes de las pruebas de la logica comun
NXHTML = ES + 'Camera6DOF-Configurador.html'                    # el que se publica (t_nx_*.py)
HTMLURL = 'file://' + HTML
FIX = TESTS + 'fixtures/'
OUT = os.environ.get('C6D_OUT', '/tmp/c6d_test_out/')    # capturas y salidas temporales
os.makedirs(OUT, exist_ok=True)

def copy_mod(src, dst):
    """Copia los scripts del mod (el hook y toda la carpeta Scripts/Camera6DOF) de src a dst (las carpetas ya existen)."""
    import shutil
    shutil.copy(src + 'Scripts/Hooks/Camera6DOF-hook.lua', dst + 'Scripts/Hooks/Camera6DOF-hook.lua')
    for f in os.listdir(src + 'Scripts/Camera6DOF'):
        if os.path.isfile(src + 'Scripts/Camera6DOF/' + f): shutil.copy(src + 'Scripts/Camera6DOF/' + f, dst + 'Scripts/Camera6DOF/' + f)
