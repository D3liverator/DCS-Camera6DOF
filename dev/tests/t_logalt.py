# v0.6.4: si el log esta bloqueado (abierto en otro programa) se escribe en .alt1.log, pero en la mision siguiente (reset)
# se vuelve a probar el archivo principal
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import tempfile, shutil
from lupa.lua51 import LuaRuntime
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
D = tempfile.mkdtemp() + '/'; os.makedirs(D + 'Logs'); os.makedirs(D + 'Config')
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute("package.preload['lfs']=function() return { writedir=function() return '%s' end, attributes=function() return nil end } end" % D)
S = lua.eval('dofile')(SRC + 'Scripts/Camera6DOF/shared.lua')
log, reset = S.logger('Prueba.log', 100)
os.makedirs(D + 'Logs/Prueba.log')            # un directorio con ese nombre: no se puede abrir para escribir (como si estuviera bloqueado)
log('uno')
alt = open(D + 'Logs/Prueba.alt1.log').read() if os.path.exists(D + 'Logs/Prueba.alt1.log') else ''
print(('PASS' if 'uno' in alt else 'FAIL') + ' L1. archivo bloqueado: se escribe en Prueba.alt1.log', repr(alt))
os.rmdir(D + 'Logs/Prueba.log')
log('dos')
print(('PASS' if not os.path.exists(D + 'Logs/Prueba.log') else 'FAIL') + ' L2. en la misma mision sigue en el alternativo')
reset()
log('tres')
main = open(D + 'Logs/Prueba.log').read() if os.path.exists(D + 'Logs/Prueba.log') else ''
print(('PASS' if 'tres' in main else 'FAIL') + ' L3. en la mision siguiente vuelve al archivo principal', repr(main))
shutil.rmtree(D)
