# v0.40.0: botones por la lectura directa (c6input.dll) y lo comprobado guardado entre sesiones (Config\Camera6DOF_Mandos.lua).
# Con una C6Input de mentira: un boton se comprueba con dos pulsaciones que coinciden con DCS; despues se pulsa con el aviso de
# DCS o con la DLL (lo que llegue antes, sin repetir) y se suelta con la DLL (DCS a veces no avisa: boton colgado).
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile, re
from lupa.lua51 import LuaRuntime
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
T = os.path.dirname(os.path.abspath(__file__))
LUA = r"""
cfgfile("return { language='es', smoothing=0, deadzone=0.05, expo=0, axis_release=0, input_source='"..SRCMODE.."', speed={ move=10, turn=40 }, device_patterns={'SpaceMouse'}, "..
  "axes={ forward={src='JOY_Y'}, pan={src='JOY_RX'} }, track={button={src='JOY_BTN6'},toggle=true,radius=300,smoothing=0.2,rate=180}, "..
  "boost={ turn={ button={src='JOY_BTN5'}, toggle=false, factor=3 } }, shake={ button={src='JOY_BTN_POV1_U'}, toggle=true } }")
F = { 0, 0, 0, 0, 0, 0, 0, 0 }; FG = true; BT = {}; POVA = -1; BAD = false; INV = false; BOOM = false
C6Input = { version = '1',
  refresh = function() return 1 end,
  device = function(i) if i == 1 then return { name='SpaceMouse Wireless Receiver {b}', product='SpaceMouse', guid='b', axes='JOY_X,JOY_Y,JOY_Z,JOY_RX,JOY_RY,JOY_RZ', buttons=8, povs=1 } end end,
  read = function(i, t) if BAD then t.ok = false; return false end
    for k = 1, 8 do t[k] = F[k] * (INV and -1 or 1) end
    t.b = t.b or {}; for k = 1, 8 do t.b[k] = BT[k] == true end
    t.pov = t.pov or {}; t.pov[1] = POVA; t.ok = true; return true end,
  foreground = function() return FG end,
  messages = function() if BOOM then BOOM = false; return { setmetatable({}, { __tostring = function() error('fallo de prueba') end }) } end; return {} end }
local W=newWorld(); W.freecam(); W.frame(30)
local EVN = { [4]=5004, [5]=5005, [6]=5006, [7]=5007, [8]=5008 }
local function ST() local r=BUS.sent(47700); return r[#r] or '' end
local function kv(k) return ST():match(' '..k..'=(%S*)') end
local function dir() return W.cam.x.x .. ' ' .. W.cam.x.z end
-- pulsacion normal: DCS avisa y la DLL lo ve; se suelta igual
local function tap(n) W.button(true, EVN[n]); BT[n] = true; W.frame(6); W.button(false, EVN[n]); BT[n] = nil; W.frame(6) end
local function snap(tag) W.frame(8); R[tag] = { track=kv('track'), boost=kv('boost_turn'), shake=kv('shake') } end
R.st0 = ST()
if SC == 'uno' then
  snap('a0'); tap(6); snap('a1'); tap(6); snap('a2')            -- dos pulsaciones por DCS: enciende, apaga, y queda comprobado
  tap(5); tap(5)                                                  -- el boton mantenido, comprobado
  tap(6); snap('a3')                                              -- ya por la DLL (DCS tambien avisa): una sola pulsacion
  BT[6] = true; W.frame(6); BT[6] = nil; snap('b')               -- DCS pierde la pulsacion entera: la DLL la ve
  W.button(true, 5006); W.button(false, 5006); snap('c')         -- un toque mas corto que un fotograma: solo lo ve DCS
  BT[6] = true; W.frame(1); BT[6] = nil; W.frame(1); W.button(true, 5006); W.button(false, 5006); snap('d')   -- el aviso de DCS llega tarde: no se repite
  W.button(true, 5005); BT[5] = true; snap('e0')                 -- mantenido...
  BT[5] = nil; snap('e1'); W.frame(40)                           -- ... se suelta y DCS no avisa: se suelta igual
  W.button(true, 5005); BT[5] = true; snap('f0'); FG = false; snap('f1')    -- mantenido y otra ventana delante: se suelta
  BT[5] = nil; BT[6] = true; FG = true; snap('f2'); BT[6] = nil; snap('f3') -- al volver con otro boton ya pulsado: no cuenta
  -- la seta: dos pulsaciones para comprobarla y luego solo con la DLL
  for _ = 1, 2 do W.button(true, 5101); POVA = 0; W.frame(6); W.button(false, 5101); POVA = -1; W.frame(6) end
  snap('p0'); POVA = 0; W.frame(4); POVA = -1; snap('p1'); POVA = 90; W.frame(4); POVA = -1; snap('p2')
  -- un eje, para guardarlo tambien
  for i = 0, 40 do W.axis('JOY_RX', 0.6 * i / 40); F[4] = 0.6 * i / 40; W.frame(1) end
  W.axis('JOY_RX', 0); F[4] = 0; W.frame(160)
end
if SC == 'dos' then                                               -- otra sesion, con lo guardado
  R.c0 = dir(); F[4] = 0.5; W.frame(30); R.c1 = dir(); F[4] = 0; W.frame(5)   -- el eje, sin que DCS mande nada
  snap('a0'); BT[6] = true; W.frame(6); BT[6] = nil; snap('a1')              -- el boton, igual
  if INV0 then INV = true; for i = 0, 60 do W.axis('JOY_RX', 0.6 * i / 60); F[4] = 0.6 * i / 60; W.frame(1) end; W.axis('JOY_RX', 0); F[4] = 0; W.frame(160) end
  if PANIC then BT[6] = true; W.frame(6); BT[6] = nil; W.frame(30); W.button(true, 5005); BT[5] = true; F[4] = 0.5; snap('p0'); R.pc0 = dir(); W.frame(10); R.pc1 = dir(); BOOM = true; W.frame(3); R.pc2 = dir(); W.frame(20); R.pc3 = dir(); snap('p1') end
end
W.cb.onSimulationStop()
local hl=io.open(DIR..'Logs/Camera6DOF_Hook.log','rb'); R.log=hl and hl:read('*a') or ''; if hl then hl:close() end
local sf=io.open(DIR..'Config/Camera6DOF_Mandos.lua','rb'); R.store=sf and sf:read('*a') or ''; if sf then sf:close() end
"""
def run(sc, DIR=None, mode='auto', keep=False, **kw):
    if DIR is None:
        DIR = tempfile.mkdtemp(prefix='dcs_mdb_') + '/'
        for sub in ('Scripts/Hooks', 'Scripts/Camera6DOF', 'Logs', 'Config'): os.makedirs(DIR + sub, exist_ok=True)
        copy_mod(SRC, DIR)
    else:
        for n in os.listdir(DIR + 'Logs'): os.remove(DIR + 'Logs/' + n)
    lua = LuaRuntime(unpack_returned_tuples=True); g = lua.globals(); g.DIR = DIR; g.SC = sc; g.SRCMODE = mode
    for k, v in kw.items(): g[k] = v
    g.PYMK = lambda p: (os.makedirs(p, exist_ok=True), True)[1]
    lua.execute(open(T + '/harness_net.lua').read()); lua.execute(open(T + '/harness_bm.lua').read())
    lua.execute('R = {}'); lua.execute(LUA)
    R = {k: (dict(v) if not isinstance(v, (str, int, float)) else v) for k, v in dict(g.R).items()}
    R['ed'] = [l.split('entrada directa: ', 1)[1] for l in R['log'].splitlines() if 'entrada directa: ' in l]
    R['DIR'] = DIR
    if not keep: shutil.rmtree(DIR, ignore_errors=True)
    return R
res = []
def chk(n, ok, x=''):
    res.append(bool(ok)); print(('PASS ' if ok else 'FAIL ') + n + (('   [%s]' % (str(x)[:460],)) if x != '' else ''))
A = run('uno', keep=True); ed = A['ed']
t = lambda k: A[k]['track']
chk('B1. las dos primeras pulsaciones van por DCS (encienden y apagan) y el boton queda comprobado',
    (t('a0'), t('a1'), t('a2')) == ('0', '1', '0') and any('JOY_BTN6 de SpaceMouse Wireless Receiver {B}: boton comprobado: desde ahora se lee directamente del mando' in l for l in ed), (t('a0'), t('a1'), t('a2'), ed[:6]))
chk('B2. ya comprobado, una pulsacion que ven DCS y la DLL cuenta una sola vez', t('a3') == '1', t('a3'))
chk('B3. DCS pierde la pulsacion entera: la DLL la ve y cuenta', t('b') == '0', t('b'))
chk('B4. un toque mas corto que un fotograma (solo lo avisa DCS) tambien cuenta', t('c') == '1', t('c'))
chk('B5. un aviso de DCS que llega despues de que la DLL ya contase la pulsacion no la repite', t('d') == '0', t('d'))
chk('B6. boton mantenido: se suelta con la DLL aunque DCS no avise, y se anota el boton colgado',
    A['e0']['boost'] == '1' and A['e1']['boost'] == '0' and any('DCS no aviso de que se solto JOY_BTN5' in l and 'no le afecta' in l for l in ed), (A['e0'], A['e1']))
chk('B7. con otra ventana delante el boton mantenido se suelta; al volver, un boton que ya viene pulsado no cuenta como pulsacion',
    A['f0']['boost'] == '1' and A['f1']['boost'] == '0' and A['f2']['track'] == A['f1']['track'] and A['f3']['track'] == A['f1']['track'], (A['f0'], A['f1'], A['f2'], A['f3']))
chk('B8. la seta: JOY_BTN_POV1_U se comprueba y se lee de la DLL (0 grados = arriba); a la derecha (90) no es ese boton',
    any('JOY_BTN_POV1_U de' in l and 'boton comprobado' in l for l in ed) and A['p0']['shake'] != A['p1']['shake'] and A['p1']['shake'] == A['p2']['shake'], (A['p0'], A['p1'], A['p2']))
st = A['store']
chk('B9. lo comprobado se guarda por el GUID del mando en Config\\Camera6DOF_Mandos.lua (ejes y botones), y el resumen cuenta los botones',
    '["b"]' in st and '"JOY_RX"' in st and all(('"%s"' % x) in st for x in ('JOY_BTN5', 'JOY_BTN6', 'JOY_BTN_POV1_U')) and '["dll"] = "1"' in st
    and any(re.search(r'resumen: botones: 3 de 3 leidos del mando; DCS no aviso de soltar [1-9]', l) for l in ed), (st[-260:], ed[-1:]))
B = run('dos', DIR=A['DIR'], keep=True); ed = B['ed']
chk('B10. otra sesion: lo guardado vale desde el primer fotograma (el eje mueve la camara y el boton cuenta sin que DCS avise de nada)',
    any('ya comprobados en sesiones anteriores' in l for l in ed) and any('ya comprobados: JOY_RX' in l for l in ed) and B['c0'] != B['c1']
    and B['a0']['track'] != B['a1']['track'] and not any('comprobado (' in l for l in ed), (ed[:4], B['c0'], B['c1'], B['a0'], B['a1']))
C = run('dos', DIR=A['DIR'], keep=True, INV0=True); ed = C['ed']
st2 = open(C['DIR'] + 'Config/Camera6DOF_Mandos.lua').read()
chk('B11. un eje guardado que deja de coincidir con DCS vuelve a DCS, se dice y se borra de lo guardado (los botones siguen)',
    len([l for l in ed if 'JOY_RX de SpaceMouse Wireless Receiver {B}: YA NO coincide con DCS' in l]) == 1 and '"JOY_RX"' not in st2 and '"JOY_BTN6"' in st2, (ed[-4:], st2[-200:]))
open(A['DIR'] + 'Config/Camera6DOF_Mandos.lua', 'w').write(st)
D = run('dos', DIR=A['DIR'], keep=True, PANIC=True)
chk('B12. si el modulo falla se apaga sin dejar nada puesto: el eje a 0 (la camara se para), el boton mantenido se suelta, y se anota',
    D['p0']['boost'] == '1' and D['pc0'] != D['pc1'] and D['pc2'] == D['pc3'] and D['p1']['boost'] == '0'
    and 'entrada directa: ERROR (se apaga' in D['log'], (D['p0'], D['p1'], D['pc0'], D['pc1'], D['pc2'], D['pc3']))
open(A['DIR'] + 'Config/Camera6DOF_Mandos.lua', 'w').write('esto no es lua {{{')
E = run('dos', DIR=A['DIR'], keep=True)
chk('B13. un Camera6DOF_Mandos.lua estropeado no rompe nada: se empieza de cero (todo por DCS hasta comprobarlo)',
    E['c0'] == E['c1'] and E['a0']['track'] == E['a1']['track'] and 'ERROR' not in E['log'], (E['c0'], E['c1'], E['ed'][:3]))
F = run('uno', mode='compare')
chk('B14. con input_source = compare los botones se comprueban pero siguen por DCS (una pulsacion que DCS pierde no cuenta)',
    any('boton comprobado (input_source = compare: sigue por DCS)' in l for l in F['ed']) and F['b']['track'] == F['a3']['track'], (F['a3'], F['b']))
chk('B15. ni un ERROR en los logs (salvo el de la prueba del fallo)', all('ERROR' not in r['log'] for r in (A, B, C, E, F)))
shutil.rmtree(A['DIR'], ignore_errors=True)
print('%d / %d' % (sum(res), len(res)))
