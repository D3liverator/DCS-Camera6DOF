# v0.38.0: lectura directa de los mandos, fase 1 (solo compara). hook_mandos.lua con una tabla C6Input de mentira (la DLL de
# verdad se prueba en t_c6input.py): empareja los mandos de DCS con los de la DLL por su GUID, compara las dos lecturas, anota
# cuando DCS se queda colgado o el mod suelta un eje sujeto, y NO cambia como se mueve la camara.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile, re
from lupa.lua51 import LuaRuntime
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
T = os.path.dirname(os.path.abspath(__file__))
LUA = r"""
cfgfile("return { language='es', smoothing=0, deadzone=0.05, expo=0, axis_release="..REL..", input_source='"..SRCMODE.."', speed={ move=10, turn=40 }, device_patterns={'SpaceMouse'}, "..
  "axes={ forward={src='JOY_Y'}, pan={src='JOY_RX'} } }")
F = { 0, 0, 0, 0, 0, 0, 0, 0 }; FG = true; MSG = { 'hola desde la DLL' }; NREAD = 0
if SC ~= 'sin' then
  C6Input = { version = '1',
    refresh = function() return 2 end,
    device = function(i) if i == 1 then return { name='Otro mando {ZZ-1}', product='Otro', guid='ZZ-1', axes='JOY_X', buttons=2, povs=0 }
      elseif i == 2 then return { name='SpaceMouse Wireless Receiver {'..GUID..'}', product='SpaceMouse', guid=GUID, axes='JOY_X,JOY_Y,JOY_Z,JOY_RX,JOY_RY,JOY_RZ', buttons=5, povs=0 } end end,
    read = function(i, t) NREAD = NREAD + 1; for k = 1, 8 do t[k] = (i == 2) and F[k] or 0 end; t.b = t.b or {}; t.pov = t.pov or {}; t.ok = true; return true end,
    foreground = function() return FG end,
    messages = function() local m = MSG; MSG = {}; return m end }
end
local W=newWorld(); W.freecam(); W.frame(30)
local function both(v, n) for i=1,(n or 1) do W.axis('JOY_RX', v); F[4] = v; W.frame(1) end end
if SC=='igual' or SC=='sin' or SC=='otro' then both(0.5, 120); both(0, 30) end
if SC=='colgado' then both(0.6, 60); F[4] = 0; W.frame(90); W.axis('JOY_RX', 0); W.frame(30) end
if SC=='suelta' then for _, v in ipairs({0.60, 0.57, 0.54, 0.51}) do W.axis('JOY_RX', v); F[4] = v; W.frame(6) end; W.frame(120) end
if SC=='foco' then both(0.3, 20); FG = false; W.frame(10); FG = true; W.frame(10) end
R = { cam = W.cam.x.x .. ' ' .. W.cam.x.z, nread = NREAD }
W.cb.onSimulationStop()
local hl=io.open(DIR..'Logs/Camera6DOF_Hook.log','rb'); R.log=hl and hl:read('*a') or ''; if hl then hl:close() end
"""
def run(sc, rel=0, mode='compare', guid='b'):
    DIR = tempfile.mkdtemp(prefix='dcs_md_') + '/'
    for sub in ('Scripts/Hooks', 'Scripts/Camera6DOF', 'Logs', 'Config'): os.makedirs(DIR + sub, exist_ok=True)
    copy_mod(SRC, DIR)
    lua = LuaRuntime(unpack_returned_tuples=True); g = lua.globals(); g.DIR = DIR; g.SC = sc; g.REL = str(rel); g.SRCMODE = mode; g.GUID = guid
    g.PYMK = lambda p: (os.makedirs(p, exist_ok=True), True)[1]
    lua.execute(open(T + '/harness_net.lua').read()); lua.execute(open(T + '/harness_bm.lua').read())
    lua.execute('R = {}'); lua.execute(LUA)
    R = dict(g.R); shutil.rmtree(DIR, ignore_errors=True)
    R['ed'] = [l.split('entrada directa: ', 1)[1] for l in R['log'].splitlines() if 'entrada directa: ' in l]
    return R
res = []
def chk(n, ok, x=''):
    res.append(bool(ok)); print(('PASS ' if ok else 'FAIL ') + n + (('   [%s]' % (str(x)[:420],)) if x != '' else ''))
A = run('igual'); ed = A['ed']
chk('M1. carga la DLL, dice que solo compara, lista sus mandos y empareja el de DCS por su GUID (sin mirar mayusculas); los avisos de la DLL van al log',
    any('c6input.dll v1 cargada' in l and 'la camara sigue con la lectura de DCS' in l for l in ed) and any('la DLL ve 2 mando(s)' in l for l in ed)
    and any('SpaceMouse Wireless Receiver {B} = mando 2 de la DLL (ejes JOY_X,JOY_Y,JOY_Z,JOY_RX,JOY_RY,JOY_RZ; 5 botones' in l for l in ed) and any('DLL: hola desde la DLL' in l for l in ed), ed[:5])
rs = [l for l in ed if l.startswith('resumen: JOY_RX')]
m = rs and re.search(r'(\d+) lecturas con valor reciente de DCS, diferencia media ([\d.]+) y maxima ([\d.]+); DCS colgado (\d+) veces', rs[-1])
chk('M2. las dos lecturas coinciden: el resumen del eje al terminar la mision (lecturas, diferencia 0, ningun colgado)',
    m and int(m.group(1)) >= 100 and float(m.group(2)) == 0 and float(m.group(3)) == 0 and m.group(4) == '0' and not any('se quedo' in l or 'soltado' in l for l in ed), rs)
B = run('igual', mode='dcs')
chk('M3. no cambia nada de como se mueve la camara (igual que con input_source = dcs, que ni carga la DLL)',
    A['cam'] == B['cam'] and B['nread'] == 0 and A['nread'] > 100 and any('desactivada (input_source = dcs)' in l for l in B['ed']) and not any('la DLL ve' in l for l in B['ed']), (A['cam'], B['cam'], B['ed']))
C = run('colgado'); ed = C['ed']
st = [l for l in ed if 'se quedo' in l]
rs = [l for l in ed if l.startswith('resumen: JOY_RX')]
m = rs and re.search(r'DCS colgado (\d+) veces \(la mas larga ([\d.]+) s\)', rs[-1])
chk('M4. DCS se queda en +0,600 con el mando ya en el centro: se anota a los 0,1 s (eje colgado) y el resumen dice cuanto duro',
    len(st) == 1 and 'DCS se quedo en +0.600 en JOY_RX' in st[0] and 'el mando esta en +0.000' in st[0] and m and m.group(1) == '1' and 1.3 < float(m.group(2)) < 1.7, (st, rs))
D = run('suelta', rel=1); ed = D['ed']
ct = [l for l in ed if 'suelta indebida' in l]
chk('M5. el mod suelta un eje (axis_release) que el mando sigue sujetando en +0,510: se anota como suelta indebida',
    len(ct) == 1 and 'el mod ha soltado JOY_RX' in ct[0] and 'el mando sigue en +0.510' in ct[0] and any('sueltas del mod con el eje sujeto 1' in l for l in ed) and 'eje soltado' in D['log'], (ct, ed[-2:]))
E = run('foco'); ed = E['ed']
chk('M6. la ventana de DCS deja de estar delante y vuelve: se anota', [l for l in ed if 'ventana de DCS' in l] == ['la ventana de DCS ya no esta delante', 'la ventana de DCS vuelve a estar delante'], ed)
G = run('sin')
chk('M7. sin la DLL (no se puede cargar): se dice una vez, sin errores, y la camara se mueve igual', len([l for l in G['ed'] if 'no se pudo cargar c6input.dll' in l]) == 1
    and len(G['ed']) == 1 and 'ERROR' not in G['log'] and G['cam'] == A['cam'], G['ed'])
Hh = run('otro', guid='no-es')
chk('M8. un mando de DCS que la DLL no tiene: se dice y no se compara', any('SpaceMouse Wireless Receiver {B}: la DLL no lo encuentra' in l for l in Hh['ed']) and Hh['nread'] == 0
    and Hh['cam'] == A['cam'] and 'ERROR' not in Hh['log'], Hh['ed'])
chk('M9. ni un ERROR en los logs', all('ERROR' not in r['log'] for r in (A, B, C, D, E)))
print('%d / %d' % (sum(res), len(res)))
