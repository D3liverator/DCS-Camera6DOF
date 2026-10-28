# Rutas comunes de las pruebas (relativas al repositorio). Lo importan todas las pruebas.
import os
TESTS = os.path.dirname(os.path.abspath(__file__)) + '/'
REPO = os.path.abspath(os.path.join(TESTS, '..', '..')) + '/'
ES = REPO + 'es/'
MOD = ES + 'Saved Games/DCS/'                       # mod tal cual se publica
HTML = ES + 'Camera6DOF-Configurador.html'
HTMLURL = 'file://' + HTML
FIX = TESTS + 'fixtures/'
OUT = os.environ.get('C6D_OUT', '/tmp/c6d_test_out/')    # capturas y salidas temporales
os.makedirs(OUT, exist_ok=True)
