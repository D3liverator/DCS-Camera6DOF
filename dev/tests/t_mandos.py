# v0.38.0 / v0.39.0: lectura directa de los mandos (fase 1: comparar; fase 2: la camara con la lectura directa). hook_mandos.lua con una tabla C6Input de mentira (la DLL de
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
    read = function(i, t) NREAD = NREAD + 1; if BAD then t.ok = false; return false end; for k = 1, 8 do t[k] = (i == 2) and F[k] * (INV and -1 or 1) or 0 end; t.b = t.b or {}; t.pov = t.pov or {}; t.ok = true; return true end,
    foreground = function() return FG end,
    messages = function() local m = MSG; MSG = {}; return m end }
end
local W=newWorld(); W.freecam(); W.frame(30)
local function both(v, n) for i=1,(n or 1) do W.axis('JOY_RX', v); F[4] = v; W.frame(1) end end
if SC=='igual' or SC=='sin' or SC=='otro' then both(0.5, 120); both(0, 30) end
if SC=='colgado' then both(0.6, 60); F[4] = 0; W.frame(90); W.axis('JOY_RX', 0); W.frame(30) end
if SC=='suelta' then for _, v in ipairs({0.60, 0.57, 0.54, 0.51}) do W.axis('JOY_RX', v); F[4] = v; W.frame(6) end; W.frame(120) end
if SC=='foco' then both(0.3, 20); FG = false; W.frame(10); FG = true; W.frame(10) end
local function dir() return W.cam.x.x .. ' ' .. W.cam.x.z end
-- fase 2: el eje se comprueba moviendolo (las dos lecturas iguales) y despues DCS deja de mandar valores
local function ramp() for i = 0, 40 do both(0.6 * i / 40) end end
if SC=='d_colgado' then ramp(); R.ca = dir(); both(0.6, 30); R.c0 = dir(); F[4] = 0; W.frame(2); R.c1 = dir(); W.frame(120); R.c2 = dir() end
if SC=='d_sujeto' then ramp(); for _, v in ipairs({0.60, 0.57, 0.54, 0.51}) do W.axis('JOY_RX', v); F[4] = v; W.frame(6) end; R.c0 = dir(); W.frame(120); R.c1 = dir() end
if SC=='d_foco' then ramp(); both(0.6, 10); FG = false; W.frame(30); R.c0 = dir(); W.frame(30); R.c1 = dir(); FG = true; W.frame(30); R.c2 = dir() end
if SC=='d_falla' then ramp(); both(0.6, 10); BAD = true; W.frame(30); R.c0 = dir(); W.frame(30); R.c1 = dir(); W.axis('JOY_RX', 0.5); W.frame(30); R.c2 = dir() end
if SC=='d_inv' then INV = true; for i = 0, 40 do W.axis('JOY_RX', 0.6 * i / 40); F[4] = 0.6 * i / 40; W.frame(1) end; W.frame(20); R.c0 = dir(); F[4] = 0; W.frame(30); R.c1 = dir() end
if SC=='d_centro' then both(0.02, 60); both(0, 30) end
R.cam = dir(); R.nread = NREAD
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
    any('c6input.dll v1 cargada' in l and 'Solo compara' in l and 'la camara sigue con la lectura de DCS' in l for l in ed) and any('la DLL ve 2 mando(s)' in l for l in ed)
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
N = run('d_colgado', mode='auto'); ed = N['ed']
chk('N1. lectura directa: al mover el eje se comprueba que la DLL da lo mismo que DCS y la camara pasa a leerlo del mando',
    any('lectura directa: cada eje pasa a leerse del mando' in l.lower() or 'Lectura directa: cada eje' in l for l in ed)
    and len([l for l in ed if 'JOY_RX de SpaceMouse Wireless Receiver {B}: comprobado' in l and 'desde ahora la camara lo lee directamente del mando' in l]) == 1, ed[:6])
chk('N2. DCS se queda en +0,600 (no manda la vuelta al centro) y el mando esta en el centro: la camara se para (antes seguia girando) y se anota',
    N['ca'] != N['c0'] and N['c1'] == N['c2'] and any('DCS se quedo en +0.600' in l and 'la camara usa la lectura directa: no le afecta' in l for l in ed)
    and any('resumen: JOY_RX (lectura directa)' in l for l in ed) and 'eje parado' not in N['log'] and C['cam'] != N['cam'], (N['c0'], N['c1'], N['c2'], ed[-2:]))
P = run('d_sujeto', rel=1, mode='auto')
chk('N3. un eje sujeto sin valores nuevos de DCS no se suelta (axis_release no actua sobre un eje leido del mando): la camara sigue girando',
    P['c0'] != P['c1'] and 'eje soltado' not in P['log'] and 'eje parado' not in P['log'] and not any('suelta indebida' in l for l in P['ed']), (P['c0'], P['c1']))
Q = run('d_foco', mode='auto')
chk('N4. con otra ventana delante el eje vale 0 (la camara se para) y al volver sigue con la posicion del mando',
    Q['c0'] == Q['c1'] and Q['c1'] != Q['c2'], (Q['c0'], Q['c1'], Q['c2']))
S2 = run('d_falla', mode='auto')
chk('N5. el mando deja de leerse: el eje a 0 una vez, se dice, y vuelve a leerse por DCS',
    S2['c0'] == S2['c1'] and S2['c1'] != S2['c2'] and len([l for l in S2['ed'] if 'se deja la lectura directa (el mando no se puede leer)' in l]) == 1, (S2['c0'], S2['c1'], S2['c2'], S2['ed'][-3:]))
I2 = run('d_inv', mode='auto')
chk('N6. un eje que la DLL da distinto que DCS (sentido contrario) no se usa: se dice una vez y sigue por DCS',
    len([l for l in I2['ed'] if 'JOY_RX de SpaceMouse Wireless Receiver {B}: NO coincide con DCS' in l]) == 1 and not any('comprobado' in l for l in I2['ed']) and I2['c0'] != I2['c1'], I2['ed'][3:6])
Z = run('d_centro', mode='auto')
chk('N7. un eje que no se ha movido no se da por comprobado (en el centro cualquier eje coincide)', not any('comprobado' in l or 'NO coincide' in l for l in Z['ed']), Z['ed'])
Y = run('d_colgado', mode='compare')
chk('N8. con input_source = compare el eje se comprueba pero la camara sigue por DCS (sigue girando con el eje colgado)',
    any('comprobado' in l and 'se sigue leyendo por DCS' in l for l in Y['ed']) and Y['c1'] != Y['c2'], (Y['c1'], Y['c2']))
chk('M9. ni un ERROR en los logs', all('ERROR' not in r['log'] for r in (A, B, C, D, E, N, P, Q, S2, I2, Z, Y)))
print('%d / %d' % (sum(res), len(res)))
