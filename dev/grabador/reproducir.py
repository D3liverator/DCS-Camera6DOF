# -*- coding: utf-8 -*-
# Reproduce una grabacion del grabador de Camera6DOF con el codigo de Export actual (o el de --src) y compara la camara que pone
# el mod, fotograma a fotograma, con la grabada.
#   python3 dev/grabador/reproducir.py Logs/Camera6DOF_Rec_20261103_201500.c6r [--src "es/Saved Games/DCS/"] [--max N]
# Con el codigo de la version que grabo, debe dar 0 fotogramas distintos. Con un cambio, dice desde que fotograma se aparta.
# La reproduccion usa la camara que DCS dio en la grabacion: si el codigo nuevo mueve la camara de otra forma, DCS habria
# reaccionado distinto (sirve para ver donde diverge, no para simular DCS).
import argparse, math, os, shutil, sys, tempfile
AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import c6r
RAIZ = os.path.dirname(os.path.dirname(AQUI))


def reproducir(ruta, src=None, maxf=0, tol_p=0.01, tol_grados=0.1, conservar=False, reloj_crudo=False, camara_mod=False):
    from lupa.lua51 import LuaRuntime
    src = src or os.path.join(RAIZ, 'es', 'Saved Games', 'DCS') + '/'
    if not src.endswith('/'):
        src += '/'
    g = c6r.leer(ruta)
    d = tempfile.mkdtemp(prefix='c6d_rep_') + '/'
    try:
        for sub in ('Scripts/Camera6DOF', 'Logs', 'Config/View/Bookmarks'):
            os.makedirs(d + sub, exist_ok=True)
        for f in os.listdir(src + 'Scripts/Camera6DOF'):
            shutil.copy(src + 'Scripts/Camera6DOF/' + f, d + 'Scripts/Camera6DOF/' + f)
        with open(d + 'Config/Camera6DOF.lua', 'w', encoding='utf-8', newline='') as f:
            f.write(g.config)
        for rel, txt in g.marcadores.items():
            p = d + 'Config/View/Bookmarks/' + rel
            os.makedirs(os.path.dirname(p), exist_ok=True)
            with open(p, 'w', encoding='utf-8', newline='') as f:
                f.write(txt)
        frames = d + 'frames.txt'
        with open(frames, 'w', encoding='utf-8', newline='\n') as f:
            f.write('\n'.join(g.lineas) + '\n')
        lua = LuaRuntime(unpack_returned_tuples=True)
        G = lua.globals()
        G.DIR, G.FRAMES, G.MAXF = d, frames, int(maxf)
        G.PYMK = lambda p: (os.makedirs(p, exist_ok=True), True)[1]
        G.TOL_P, G.TOL_A = tol_p, math.cos(math.radians(tol_grados))
        if os.environ.get('C6R_DBG'): lua.execute('DBG={%s}' % os.environ['C6R_DBG'])
        if os.environ.get('C6R_DBGR'): lua.execute('DBGR=true')
        if os.environ.get('C6R_DUMP'): lua.execute("DUMPF=io.open([[%s]], 'w')" % os.environ['C6R_DUMP'])
        if reloj_crudo: lua.execute('RAWCLOCK=true')
        if camara_mod: lua.execute('MODCAM=true')
        lua.execute(open(os.path.join(RAIZ, 'dev', 'tests', 'harness_net.lua'), encoding='utf-8').read())
        lua.execute(open(os.environ.get('C6R_LUA', os.path.join(AQUI, 'reproducir.lua')), encoding='utf-8').read())
        R = G.RESULT
        res = {
            'version': g.version, 'fecha': g.fecha, 'fin': g.fin,
            'fotogramas': int(R.frames), 'distintos': int(R.diffFrames), 'primero': R.firstDiff,
            'max_m': float(R.maxP), 'max_grados': math.degrees(math.acos(max(-1.0, min(1.0, float(R.minDot))))),
            'comandos_distintos': int(R.cmdDiff), 'primer_comando': R.firstCmdDiff,
            'lecturas_distintas': int(R.readDiff or 0), 'primera_lectura': R.firstReadDiff,
            'errores': [R.errors[i] for i in range(1, len(R.errors) + 1)],
            'lista': [int(R.diffList[i]) for i in range(1, len(R.diffList) + 1)],
        }
        if conservar:
            res['carpeta'] = d
        return res
    finally:
        if not conservar:
            shutil.rmtree(d, ignore_errors=True)


def main():
    ap = argparse.ArgumentParser(description='Reproduce una grabacion de Camera6DOF (.c6r) y la compara con el codigo actual')
    ap.add_argument('grabacion')
    ap.add_argument('--src', help='carpeta Saved Games con el codigo a probar (por defecto, es/Saved Games/DCS del repo)')
    ap.add_argument('--max', type=int, default=0, help='fotogramas como mucho (0 = todos)')
    ap.add_argument('--camara-mod', action='store_true', help='la camara de DCS de cada fotograma es la que puso el mod en el anterior (para codigo que mueve la camara de otra forma)')
    ap.add_argument('--reloj-crudo', action='store_true', help='sin el reloj suavizado de la v0.8.1 (para grabaciones de versiones anteriores)')
    ap.add_argument('--conservar', action='store_true', help='no borra la carpeta temporal (logs de la reproduccion en <carpeta>/Logs)')
    a = ap.parse_args()
    r = reproducir(a.grabacion, a.src, a.max, conservar=a.conservar, reloj_crudo=a.reloj_crudo, camara_mod=a.camara_mod)
    print('grabacion: v%s, %s, fin: %s' % (r['version'], r['fecha'], r['fin'] or '(cortada)'))
    print('fotogramas reproducidos: %d' % r['fotogramas'])
    print('fotogramas con la camara distinta: %d%s' % (r['distintos'], (' (primero: %s)' % r['primero']) if r['primero'] else ''))
    print('diferencia maxima: %.3f m, %.3f grados' % (r['max_m'], r['max_grados']))
    print('fotogramas con comandos de DCS distintos: %d%s' % (r['comandos_distintos'], (' (primero: %s)' % r['primer_comando']) if r['primer_comando'] else ''))
    print('fotogramas en los que el mod lee la camara un numero de veces distinto: %d%s' % (r['lecturas_distintas'], (' (primero: %s)' % r['primera_lectura']) if r['primera_lectura'] else ''))
    for e in r['errores']:
        print('ERROR: ' + e)
    if r.get('carpeta'):
        print('carpeta: ' + r['carpeta'])
    sys.exit(0 if r['distintos'] == 0 and r['comandos_distintos'] == 0 and not r['errores'] else 1)


if __name__ == '__main__':
    main()
