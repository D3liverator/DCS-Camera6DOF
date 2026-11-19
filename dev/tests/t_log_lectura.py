# v0.39.1: el mod no abre sus propios logs para leerlos. En DCS, abrir Camera6DOF_Hook.log / _Engine.log en lectura (se hacia
# para medir su tamano, al primer uso y al empezar cada mision) lo dejaba bloqueado para las escrituras siguientes y el log
# acababa en .alt1.log. Aqui: un io.open que apunta cada apertura y que, como DCS, hace fallar las escrituras de un archivo
# que se ha abierto en lectura; dos misiones seguidas con los logs ya creados.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile
from lupa.lua51 import LuaRuntime
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
T = os.path.dirname(os.path.abspath(__file__))
DIR = tempfile.mkdtemp(prefix='dcs_logr_') + '/'
for sub in ('Scripts/Hooks', 'Scripts/Camera6DOF', 'Logs', 'Config'): os.makedirs(DIR + sub, exist_ok=True)
copy_mod(SRC, DIR)
for n in ('Camera6DOF_Hook.log', 'Camera6DOF_Engine.log', 'Camera6DOF_Commands.log'):
    open(DIR + 'Logs/' + n, 'w').write('12:00:00  linea de una sesion anterior\n')
lua = LuaRuntime(unpack_returned_tuples=True); g = lua.globals(); g.DIR = DIR
g.PYMK = lambda p: (os.makedirs(p, exist_ok=True), True)[1]
lua.execute(open(T + '/harness_net.lua').read()); lua.execute(open(T + '/harness_bm.lua').read())
lua.execute(r"""
READS, BLOCKED = {}, {}
local realOpen = io.open
io.open = function(p, mode)
    local name = tostring(p):match('(Camera6DOF_[%w_%.]*%.log)$')
    mode = mode or 'r'
    if name then
        if mode:find('r') then READS[#READS + 1] = name .. ' ' .. mode; BLOCKED[name] = true
        elseif BLOCKED[name] then return nil, 'bloqueado (se abrio en lectura)' end
    end
    return realOpen(p, mode)
end
cfgfile("return { language='es', smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, axes={ forward={src='JOY_Y'} } }")
local W=newWorld(); W.freecam(); W.frame(30); W.axis('JOY_Y', 0.5); W.frame(30)
W.cb.onSimulationStop(); W.cb.onSimulationStart(); W.frame(30)
io.open = realOpen
NREADS = #READS; READ1 = READS[1] or ''
""")
logs = sorted(os.listdir(DIR + 'Logs'))
hook = open(DIR + 'Logs/Camera6DOF_Hook.log').read(); eng = open(DIR + 'Logs/Camera6DOF_Engine.log').read()
res = []
def chk(n, ok, x=''):
    res.append(bool(ok)); print(('PASS ' if ok else 'FAIL ') + n + (('   [%s]' % (str(x)[:300],)) if x != '' else ''))
chk('L1. el mod no abre ninguno de sus logs en lectura (ni al primer uso ni al empezar otra mision)', g.NREADS == 0, g.READ1)
chk('L2. no se crea ningun log alternativo (.alt1.log)', not any('.alt' in n for n in logs), logs)
chk('L3. las dos misiones quedan en los logs de siempre, detras de lo que ya habia',
    hook.startswith('12:00:00  linea de una sesion anterior') and hook.count('onSimulationStart') >= 2 and eng.startswith('12:00:00') and 'cargado' in eng, (hook[:80], eng[:80]))
shutil.rmtree(DIR, ignore_errors=True)
print('%d / %d' % (sum(res), len(res)))
