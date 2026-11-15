# v0.11.2: Actualizar.cmd / Actualizar.ps1 (instalar o actualizar el mod). Se ejecuta con PowerShell 7 de Linux (si no esta, se
# descarga de GitHub en /tmp/c6d_pwsh) sobre una carpeta Saved Games de prueba: dos instancias que comparten Scripts por enlace,
# archivos viejos del mod, el hook de otro mod, Export.lua de otro script y una configuracion propia.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile, subprocess, glob
R = []
def chk(n, c, i=None): c = bool(c); R.append(c); print(('PASS ' if c else 'FAIL ') + n + ('   [%s]' % (i,) if i is not None and not c else ''))
ES = os.path.dirname(os.path.dirname(MOD.rstrip('/'))) + '/'          # es/
PS1, CMD = ES + 'Actualizar.ps1', ES + 'Actualizar.cmd'
raw = open(PS1, 'rb').read()
chk('A1. Actualizar.ps1 en UTF-8 con BOM y CRLF (PowerShell 5.1); Actualizar.cmd en CRLF', raw[:3] == b'\xef\xbb\xbf' and b'\r\n' in raw and b'\n' not in raw.replace(b'\r\n', b'') and b'\n' not in open(CMD, 'rb').read().replace(b'\r\n', b''))

def pwsh():
    p = shutil.which('pwsh') or ('/tmp/c6d_pwsh/pwsh' if os.path.exists('/tmp/c6d_pwsh/pwsh') else None)
    if p: return p
    try:
        os.makedirs('/tmp/c6d_pwsh', exist_ok=True)
        subprocess.run(['curl', '-sSL', '-o', '/tmp/c6d_pwsh/p.tgz', 'https://github.com/PowerShell/PowerShell/releases/download/v7.4.6/powershell-7.4.6-linux-x64.tar.gz'], check=True, timeout=300)
        subprocess.run(['tar', 'xzf', '/tmp/c6d_pwsh/p.tgz', '-C', '/tmp/c6d_pwsh'], check=True)
        os.chmod('/tmp/c6d_pwsh/pwsh', 0o755)
        return '/tmp/c6d_pwsh/pwsh'
    except Exception as e:
        print('(no se pudo conseguir PowerShell: %s)' % e)
        return None
PW = pwsh()
chk('A2. PowerShell disponible para la prueba', PW is not None)

T = tempfile.mkdtemp(prefix='c6d_upd_') + '/'
SG = T + 'Saved Games/'
PK = T + 'paquete/'
shutil.copytree(ES, PK)                       # el paquete descomprimido (con la carpeta Saved Games\DCS dentro)
for d in ('DCS/Scripts/Camera6DOF', 'DCS/Scripts/Hooks', 'DCS/Config', 'DCS.instancia1/Config', 'DCS.instancia1/Logs', 'Otra'):
    os.makedirs(SG + d, exist_ok=True)
S = SG + 'DCS/Scripts/'
open(S + 'Camera6DOF/shared.lua', 'w').write("M.VERSION = '0.9.6'\n")
open(S + 'Camera6DOF/transition.lua', 'w').write('viejo\n')
open(S + 'Hooks/Camera6DOF-hook.lua', 'w').write('viejo\n')
open(S + 'Hooks/Camera6DOF-antiguo.lua', 'w').write('viejo\n')
open(S + 'Hooks/SRS-hook.lua', 'w').write('otro mod\n')
open(S + 'Export.lua', 'w').write('dofile("tacview")\r\nlocal lfs = require(\'lfs\'); dofile(lfs.writedir() .. \'Scripts/Camera6DOF/export.lua\')\r\n')
open(SG + 'DCS/Config/Camera6DOF.lua', 'w').write('-- mi configuracion\n')
os.symlink(S.rstrip('/'), SG + 'DCS.instancia1/Scripts')     # como el junction de Windows
def run(*args, inp=None):
    env = dict(os.environ, APPDATA=T + 'appdata')
    return subprocess.run([PW, '-NoProfile', '-File', PK + 'Actualizar.ps1', '-SavedGames', SG.rstrip('/')] + (list(args) if '-Idioma' in args else ['-Idioma', 'es'] + list(args)),
                          capture_output=True, text=True, input=inp, env=env, timeout=300) if PW else None
r = run('-Si')
out = (r.stdout + r.stderr) if r else ''
pkgVer = open(MOD + 'Scripts/Camera6DOF/shared.lua').read().split("M.VERSION = '")[1].split("'")[0]
mods = sorted(os.listdir(MOD + 'Scripts/Camera6DOF'))
chk('A3. termina bien y dice la version de antes y la nueva', r is not None and r.returncode == 0 and 'v0.9.6' in out and ('v' + pkgVer) in out, out[-600:])
chk('A4. Scripts\\Camera6DOF queda igual que la del paquete (sin los archivos viejos) y el hook es el nuevo',
    sorted(os.listdir(S + 'Camera6DOF')) == mods and open(S + 'Hooks/Camera6DOF-hook.lua', 'rb').read() == open(MOD + 'Scripts/Hooks/Camera6DOF-hook.lua', 'rb').read(),
    sorted(set(os.listdir(S + 'Camera6DOF')) ^ set(mods)))
chk('A5. quita el hook viejo del mod y deja el de otro mod', not os.path.exists(S + 'Hooks/Camera6DOF-antiguo.lua') and os.path.exists(S + 'Hooks/SRS-hook.lua'))
bak = glob.glob(SG + 'Camera6DOF_copias/*/DCS/Camera6DOF/transition.lua')
chk('A6. guarda una copia de lo que habia', len(bak) == 1 and glob.glob(SG + 'Camera6DOF_copias/*/DCS/Hooks/Camera6DOF-antiguo.lua'))
exp = open(S + 'Export.lua', 'rb').read().decode()
chk('A7. Export.lua: conserva lo que habia y quita la linea del mod (v0.15.0: ya no hace falta), con copia', exp == 'dofile("tacview")\r\n' and len(glob.glob(SG + 'Camera6DOF_copias/*/DCS/Export.lua')) == 1, exp)
chk('A8. la configuracion propia no se toca; donde no habia, la del paquete', open(SG + 'DCS/Config/Camera6DOF.lua').read() == '-- mi configuracion\n'
    and open(SG + 'DCS.instancia1/Config/Camera6DOF.lua', 'rb').read() == open(MOD + 'Config/Camera6DOF.lua', 'rb').read())
chk('A9. las dos instancias comparten Scripts: se copia una vez', out.count('Scripts copiada') == 1 and 'misma carpeta' in out, out[-400:])
chk('A10. no toca carpetas que no son de DCS', os.listdir(SG + 'Otra') == [])
# v0.16.2: Export.lua en ANSI con acentos, sin BOM y con finales LF, con la linea escrita con barras invertidas: los acentos y los
# finales de linea se conservan y la linea se quita
ansi = 'dofile([[C:\\Users\\Jos\xe9\\srs.lua]])\nlocal lfs = require("lfs"); dofile(lfs.writedir() .. [[Scripts\\Camera6DOF\\export.lua]])\n'.encode('latin-1')
open(S + 'Export.lua', 'wb').write(ansi)
rA = run('-Si')
expA = open(S + 'Export.lua', 'rb').read()
chk('A7b. Export.lua en ANSI con acentos y la linea con \\: conserva los bytes y los finales LF y quita la linea', expA == 'dofile([[C:\\Users\\Jos\xe9\\srs.lua]])\n'.encode('latin-1'), expA)
# con BOM: lo conserva
open(S + 'Export.lua', 'wb').write(b'\xef\xbb\xbfdofile("tacview")\r\nlocal lfs = require(\'lfs\'); dofile(lfs.writedir() .. \'Scripts/Camera6DOF/export.lua\')\r\n')
rB = run('-Si')
chk('A7c. Export.lua con BOM: lo conserva', open(S + 'Export.lua', 'rb').read() == b'\xef\xbb\xbfdofile("tacview")\r\n', open(S + 'Export.lua', 'rb').read())
# eligiendo una a una (solo la segunda) y cancelando
open(SG + 'DCS/Config/Camera6DOF.lua', 'w').write('-- otra\n')
r2 = run(inp='N\nN\nS\n')
o2 = (r2.stdout + r2.stderr) if r2 else ''
r3 = run(inp='N\nN\nN\n')
o3 = (r3.stdout + r3.stderr) if r3 else ''
chk('A11. eligiendo carpeta a carpeta solo instala en las elegidas; sin ninguna, cancela', 'Se instala en: DCS.instancia1' in o2 and r3 is not None and r3.returncode == 1 and 'Cancelado' in o3, (o2[-300:], o3[-200:]))
# plugin de Touch Portal desactualizado
os.makedirs(T + 'appdata/TouchPortal/plugins/Camera6DOF', exist_ok=True)
open(T + 'appdata/TouchPortal/plugins/Camera6DOF/entry.tp', 'w').write('{\n  "version": 1\n}')
r4 = run('-Si')
chk('A12. avisa si el plugin de Touch Portal instalado es de otra version', r4 is not None and 'reimporta' in r4.stdout, r4.stdout[-300:] if r4 else '')
r5 = run('-Si', '-Idioma', 'en')
o5 = (r5.stdout + r5.stderr) if r5 else ''
chk('A13. en ingles (-Idioma en; sin indicar, segun el idioma de Windows) y Install.cmd en el paquete', r5 is not None and r5.returncode == 0 and 'Installing in: ' in o5 and 'Done. Start DCS' in o5 and 'Se instala' not in o5 and os.path.exists(ES + 'Install.cmd'), o5[-400:])
shutil.rmtree(T, ignore_errors=True)
print('TOTAL', sum(R), '/', len(R))
