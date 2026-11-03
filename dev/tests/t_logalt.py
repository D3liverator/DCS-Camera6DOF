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
log, reset = S.logger('Prueba.log', 1000)
os.makedirs(D + 'Logs/Prueba.log')            # un directorio con ese nombre: no se puede abrir para escribir (como si estuviera bloqueado)
log('uno'); log('dos')
print(('PASS' if not os.path.exists(D + 'Logs/Prueba.alt1.log') else 'FAIL') + ' L0. bloqueo corto (v0.7.2): no pasa enseguida al alternativo, guarda las lineas')
os.rmdir(D + 'Logs/Prueba.log')
import time; time.sleep(1.1)                  # como mucho un intento por segundo
log('tres')
main = open(D + 'Logs/Prueba.log').read() if os.path.exists(D + 'Logs/Prueba.log') else ''
print(('PASS' if main.find('uno') < main.find('dos') < main.find('tres') and main.find('uno') >= 0 and 'estuvo bloqueado' in main else 'FAIL') + ' L0b. al desbloquearse escribe las lineas guardadas en orden, con un aviso', repr(main[:200]))
os.remove(D + 'Logs/Prueba.log')
os.makedirs(D + 'Logs/Prueba.log')
for i in range(301): log('linea %d' % i)
alt = open(D + 'Logs/Prueba.alt1.log').read() if os.path.exists(D + 'Logs/Prueba.alt1.log') else ''
print(('PASS' if 'linea 0' in alt and 'linea 300' in alt and 'durante 15 s' in alt else 'FAIL') + ' L1. bloqueo largo: pasa a Prueba.alt1.log con todas las lineas', repr(alt[:200]))
os.rmdir(D + 'Logs/Prueba.log')
log('dos')
print(('PASS' if not os.path.exists(D + 'Logs/Prueba.log') else 'FAIL') + ' L2. en la misma mision sigue en el alternativo')
reset()
log('tres')
main = open(D + 'Logs/Prueba.log').read() if os.path.exists(D + 'Logs/Prueba.log') else ''
print(('PASS' if 'tres' in main else 'FAIL') + ' L3. en la mision siguiente vuelve al archivo principal', repr(main))
shutil.rmtree(D)
