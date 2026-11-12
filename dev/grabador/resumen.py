# -*- coding: utf-8 -*-
# Linea de tiempo de una grabacion del grabador de Camera6DOF (.c6r): cambios de vista y de quien lleva la camara, saltos de la
# camara que no ha hecho el mod (DCS), ordenes del hook (marcadores, vistas, grabador...) y comandos de DCS que pulsa el mod.
#   python3 dev/grabador/resumen.py Logs/Camera6DOF_Rec_20261103_201500.c6r [--saltos 5] [--todo]
# --saltos: metros a partir de los que un cambio de la camara entre fotogramas que no ha puesto el mod se anota (por defecto 5).
# --todo: tambien cada orden de movimiento (Camera6DOF_Set) que cambia los modos.
import argparse, math, os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import c6r


def cam(nums):
    v = [float(x) for x in nums]
    return v[0:3], v[3:6]


def dist(a, b):
    return math.sqrt(sum((x - y) ** 2 for x, y in zip(a, b)))


def main():
    ap = argparse.ArgumentParser(description='Linea de tiempo de una grabacion de Camera6DOF (.c6r)')
    ap.add_argument('grabacion')
    ap.add_argument('--saltos', type=float, default=5.0)
    ap.add_argument('--todo', action='store_true')
    a = ap.parse_args()
    g = c6r.leer(a.grabacion)
    fr = c6r.fotogramas(g)
    print('grabacion: v%s, %s, %d fotogramas%s' % (g.version, g.fecha, len(fr), '' if g.fin else ' (CORTADA: sin linea de fin)'))
    if fr:
        t0, t1 = fr[0][0], fr[-1][0]
        print('duracion: %.1f s, %.1f fotogramas/s; fin: %s' % (t1 - t0, (len(fr) - 1) / max(1e-9, t1 - t0), g.fin or '-'))
    print('marcadores en la grabacion: %d archivos' % len(g.marcadores))
    names, last_kind, last_owner, last_read, last_set, prev_modes = {}, None, None, None, None, None
    fights, run = 0, None
    for i, (t, ls) in enumerate(fr):
        rel = t - fr[0][0]
        first_read = None
        sets = []
        for l in ls:
            k = l[:1]
            if k == 'R':
                if l != 'R=' and l != 'R -':
                    last_read = cam(l[2:].split()[:6])
                if first_read is None:
                    first_read = last_read
            elif k == 'W' and l != 'W -':
                sets.append(cam(l[2:].split()[:6]))
            elif k == 'N':
                head, _, rest = l.partition('\t')
                p = head.split()
                nm = rest.split('\t')
                names[p[1]] = (nm[0] if nm else '?') + (' (%s)' % nm[1] if len(nm) > 1 and nm[1] else '')
            elif k == 'M':
                src = c6r.sin_escape(l[2:])
                mm = re.search(r'return (Camera6DOF_\w+)\((.*)\)', src)
                if mm:
                    fn, args = mm.group(1), mm.group(2)
                    if fn == 'Camera6DOF_Set':
                        modes = args.split(',')[6:]
                        if a.todo and modes != prev_modes:
                            print('%8.2f s  orden: movimiento, modos %s' % (rel, ','.join(modes)))
                        prev_modes = modes
                    else:
                        print('%8.2f s  orden: %s(%s)' % (rel, fn.replace('Camera6DOF_', ''), args[:90]))
            elif k == 'C':
                print('%8.2f s  comando de DCS: %s' % (rel, l[2:]))
            elif k == 'H' and l.startswith('H ev '):
                print('%8.2f s  %s' % (rel, l[5:]))           # modo cabina (v0.17.2)
            elif k == 'E':
                parts = l.split(' ', 3) + ['?'] * 4
                _, kind, layer, owner = parts[:4]
                if kind != last_kind or owner != last_owner:
                    print('%8.2f s  vista %s (capa %s), camara: %s' % (rel, kind, layer, owner))
                    last_kind, last_owner = kind, owner
        # la camara de DCS al empezar este fotograma frente a la ultima que puso el mod en el anterior: si se aparta, DCS la ha
        # movido por su cuenta. Los fotogramas seguidos se juntan en una linea.
        if first_read is not None and last_set is not None and dist(first_read[0], last_set[0]) >= a.saltos:
            d = dist(first_read[0], last_set[0])
            if run is None:
                run = [rel, rel, 0, 0.0]
            run[1], run[2], run[3] = rel, run[2] + 1, max(run[3], d)
        elif run is not None:
            fights += run[2]
            print('%8.2f s  DCS movio la camara por su cuenta en %d fotograma(s) hasta %.2f s (hasta %.1f m de la del mod)' % (run[0], run[2], run[1], run[3]))
            run = None
        last_set = sets[-1] if sets else None
    print('objetos grabados: %d (%s%s)' % (len(names), ', '.join(sorted(set(names.values()))[:12]), '...' if len(names) > 12 else ''))
    print('saltos de la camara hechos por DCS (>= %g m): %d' % (a.saltos, fights))


if __name__ == '__main__':
    main()
