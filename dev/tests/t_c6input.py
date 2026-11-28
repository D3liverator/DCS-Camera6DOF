# v0.38.0: c6input.dll (lectura directa de los mandos con DirectInput). Aqui no hay Windows: se comprueba que la DLL publicada
# esta compilada con la fuente actual (sello), que es una DLL de 64 bits que exporta luaopen_c6input, y la logica de la fuente
# compilandola para Linux con unas cabeceras de mentira (dev/native/prueba) y un mando simulado (C6INPUT_FAKE): la tabla C6Input,
# la escala de los ejes (la de DCS), botones, setas y que las tablas se reutilizan. DirectInput de verdad NO se puede probar aqui.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, subprocess, tempfile, struct
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
NAT = os.path.join(ROOT, 'dev', 'native')
res = []
def chk(n, ok, x=''):
    res.append(bool(ok)); print(('PASS ' if ok else 'FAIL ') + n + (('   [%s]' % (str(x)[:420],)) if x != '' else ''))
dll = None
for base, _, fs in os.walk(SRC):
    if 'c6input.dll' in fs: dll = os.path.join(base, 'c6input.dll')
sello = subprocess.run([sys.executable, os.path.join(NAT, 'sello.py')], capture_output=True, text=True).stdout.strip()
guard = open(os.path.join(NAT, 'c6input.dll.sello')).read().strip() if os.path.exists(os.path.join(NAT, 'c6input.dll.sello')) else ''
chk('C1. la DLL va en Scripts/Camera6DOF (no en Scripts/Hooks) y esta compilada con la fuente actual (sh dev/native/build.sh)',
    dll and os.path.basename(os.path.dirname(dll)) == 'Camera6DOF' and sello and sello == guard, (dll, sello[:12], guard[:12]))
b = open(dll, 'rb').read() if dll else b''
pe = struct.unpack_from('<I', b, 0x3c)[0] if len(b) > 0x40 else 0
chk('C2. es una DLL de Windows de 64 bits que exporta luaopen_c6input y no depende de DLL de MinGW',
    b[:2] == b'MZ' and b[pe:pe + 4] == b'PE\0\0' and struct.unpack_from('<H', b, pe + 4)[0] == 0x8664 and b'luaopen_c6input' in b
    and b'DINPUT8.dll' in b and not any(x in b.lower() for x in (b'libgcc', b'libwinpthread', b'libstdc')), len(b))
src = open(os.path.join(NAT, 'c6input.c'), 'rb').read()
chk('C3. la fuente va en ASCII; no pone ganchos, ni hilos, ni toma el mando en exclusiva', all(c < 128 for c in src) and b'DISCL_BACKGROUND' in src and b'DISCL_NONEXCLUSIVE' in src
    and b'DISCL_EXCLUSIVE' not in src.replace(b'DISCL_NONEXCLUSIVE', b'') and b'CreateThread' not in src and b'SetWindowsHook' not in src)
gcc, lua = shutil.which('gcc'), shutil.which('lua5.1')
if not gcc or not lua:
    print('SKIP C4-C7: hace falta gcc y lua5.1 para probar la logica de la DLL')
else:
    D = tempfile.mkdtemp(prefix='c6in_')
    r = subprocess.run([gcc, '-shared', '-fPIC', '-O1', '-w', '-I', os.path.join(NAT, 'prueba'), '-o', os.path.join(D, 'c6input.so'),
                        os.path.join(NAT, 'c6input.c'), '-ldl'], capture_output=True, text=True)
    chk('C4. la misma fuente compila para Linux con las cabeceras de prueba', r.returncode == 0, r.stderr[-400:])
    open(os.path.join(D, 'fake.txt'), 'w').write('65535 0 32768 49152 16384 32767 0 65535 5 9000\n')
    open(os.path.join(D, 'p.lua'), 'w').write(r"""
package.cpath = arg[1] .. '/?.so;' .. package.cpath
local ok, e = pcall(require, 'c6input'); assert(ok, e)
local C = C6Input
local n = C.refresh(); local d = C.device(1) or {}
local t = {}; local good = C.read(1, t); local tb, tp = t.b, t.pov
local good2 = C.read(1, t)
local v = {}; for i = 1, 8 do v[i] = string.format('%.5f', t[i] or 99) end
local bs = {}; for i = 1, 4 do bs[i] = tostring(t.b and t.b[i]) end
print('V=' .. tostring(C.version)); print('N=' .. tostring(n)); print('D=' .. tostring(d.name) .. '|' .. tostring(d.guid) .. '|' .. tostring(d.axes) .. '|' .. tostring(d.buttons) .. '|' .. tostring(d.povs))
print('A=' .. table.concat(v, ' ')); print('B=' .. table.concat(bs, ' ')); print('P=' .. tostring(t.pov and t.pov[1]))
print('R=' .. tostring(good) .. ' ' .. tostring(good2) .. ' ' .. tostring(tb == t.b and tp == t.pov) .. ' ' .. tostring(t.ok))
print('X=' .. tostring(C.read(7, {})) .. ' ' .. tostring(C.device(7)) .. ' ' .. type(C.foreground()) .. ' ' .. type(C.messages()))
local c1 = C.clock(); local c2 = C.clock(); print('K=' .. type(c1) .. ' ' .. tostring(c2 >= c1 and c2 - c1 < 1))
""")
    env = dict(os.environ); env['C6INPUT_FAKE'] = os.path.join(D, 'fake.txt')
    r = subprocess.run([lua, os.path.join(D, 'p.lua'), D], capture_output=True, text=True, env=env, timeout=60)
    o = dict(l.split('=', 1) for l in r.stdout.splitlines() if '=' in l)
    chk('C5. crea la tabla C6Input, ve el mando simulado y dice sus ejes, botones y setas con el nombre de DCS (nombre {GUID})',
        r.returncode == 0 and o.get('V') == '1' and o.get('N') == '1' and '{' in o.get('D', '') and 'JOY_X,JOY_Y,JOY_Z,JOY_RX,JOY_RY,JOY_RZ' in o.get('D', ''), (r.stdout[-300:], r.stderr[-300:]))
    chk('C6. los ejes salen con la escala de DCS, (valor - 32768) / 32768: 65535 = +0,99997, 0 = -1, 32768 = 0',
        o.get('A') == '0.99997 -1.00000 0.00000 0.50000 -0.50000 -0.00003 -1.00000 0.99997', o.get('A'))
    chk('C7. botones (mascara 5 = el 1 y el 3), seta en grados (9000 = 90), tablas reutilizadas entre lecturas, y un mando que no existe no rompe nada',
        o.get('B') == 'true false true false' and o.get('P') == '90' and o.get('R') == 'true true true true' and o.get('X', '').startswith('false nil boolean table'), (o.get('B'), o.get('P'), o.get('R'), o.get('X')))
    chk('C8. v0.46.0: C6Input.clock() da los segundos de un reloj preciso que no retrocede (para debug.timing)', o.get('K') == 'number true', o.get('K'))
    shutil.rmtree(D, ignore_errors=True)
print('%d / %d' % (sum(res), len(res)))
