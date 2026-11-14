# Comprobacion estatica del Lua del mod con luacheck (.luacheckrc): variables y funciones sin usar, globales sueltas, valores que
# no se usan; y que todo el Lua sea ASCII (regla del mod: comentarios y textos sin acentos). Si luacheck no esta instalado (apt install lua-check), la prueba se salta.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, subprocess
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
if not shutil.which('luacheck'):
    print('PASS L1. luacheck no esta instalado: prueba omitida')
else:
    r = subprocess.run(['luacheck', '--config', os.path.join(ROOT, '.luacheckrc'), '--no-color', '--codes', SRC + 'Scripts/Camera6DOF', SRC + 'Scripts/Hooks'],
                       capture_output=True, text=True)
    bad = [l.strip() for l in r.stdout.split('\n') if '(W' in l or '(E' in l]
    print(('PASS' if not bad else 'FAIL') + ' L1. luacheck: sin avisos en el Lua del mod' + ('' if not bad else '   [%d: %s]' % (len(bad), ' | '.join(bad[:5]))))
import glob
noascii = []
for f in sorted(glob.glob(SRC + 'Scripts/Camera6DOF/*.lua') + glob.glob(SRC + 'Scripts/Hooks/*.lua')):
    for n, l in enumerate(open(f, 'rb').read().split(b'\n'), 1):
        if any(c > 127 for c in l): noascii.append('%s:%d' % (os.path.basename(f), n))
print(('PASS' if not noascii else 'FAIL') + ' L2. todo el Lua del mod es ASCII' + ('' if not noascii else '   [' + ' '.join(noascii[:8]) + ']'))
