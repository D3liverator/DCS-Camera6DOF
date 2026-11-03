# -*- coding: utf-8 -*-
# Lectura de las grabaciones del grabador de Camera6DOF (Logs\Camera6DOF_Rec_*.c6r; formato en recorder.lua).
# leer(ruta) -> Grabacion con:
#   .version, .fecha       cabecera
#   .config                texto de Config\Camera6DOF.lua
#   .marcadores            {ruta relativa a Config\View\Bookmarks: texto}
#   .lineas                lineas desde el primer fotograma (texto, sin el salto de linea)
#   .fin                   motivo del final (linea Q) o None si el archivo se corto
import gzip, io


class Grabacion:
    def __init__(self):
        self.version, self.fecha, self.config, self.marcadores, self.lineas, self.fin = None, None, '', {}, [], None


def leer(ruta):
    g = Grabacion()
    with (gzip.open(ruta, 'rb') if ruta.endswith('.gz') else open(ruta, 'rb')) as f:
        data = f.read()
    pos = 0

    def linea():
        nonlocal pos
        e = data.find(b'\n', pos)
        if e < 0:
            e = len(data)
        s = data[pos:e].decode('utf-8', 'replace')
        pos = e + 1
        return s

    def bloque(n):
        nonlocal pos
        s = data[pos:pos + n].decode('utf-8', 'replace')
        pos = pos + n + 1          # contenido + salto de linea
        return s

    cab = linea().split(' ', 2)
    if not cab or cab[0] != 'C6REC1':
        raise ValueError('no es una grabacion de Camera6DOF (C6REC1): ' + ruta)
    g.version = cab[1] if len(cab) > 1 else '?'
    g.fecha = cab[2] if len(cab) > 2 else '?'
    while pos < len(data):
        start = pos
        s = linea()
        if s.startswith('K '):
            g.config = bloque(int(s[2:]))
        elif s.startswith('B '):
            _, ruta_b, n = s.split(' ')
            g.marcadores[ruta_b.replace('%20', ' ')] = bloque(int(n))
        else:
            pos = start
            break
    resto = data[pos:].decode('utf-8', 'replace').split('\n')
    for s in resto:
        if not s:
            continue
        if s.startswith('Q '):
            g.fin = s[2:]
        g.lineas.append(s)
    return g


def fotogramas(g):
    """Agrupa las lineas por fotograma: lista de (hora, [lineas del fotograma, sin la F])."""
    fr, cur = [], None
    for s in g.lineas:
        if s.startswith('F '):
            cur = (float(s[2:]), [])
            fr.append(cur)
        elif cur is not None:
            cur[1].append(s)
    return fr


def sin_escape(s):
    out, i = io.StringIO(), 0
    while i < len(s):
        c = s[i]
        if c == '\\' and i + 1 < len(s):
            n = s[i + 1]
            out.write({'n': '\n', 'r': '\r', '\\': '\\'}.get(n, n))
            i += 2
        else:
            out.write(c)
            i += 1
    return out.getvalue()


def escribir(g, ruta):
    """Escribe una grabacion (p. ej. una leida con leer() y retocada) en el formato de recorder.lua."""
    out = io.BytesIO()
    out.write(('C6REC1 %s %s\n' % (g.version, g.fecha)).encode('utf-8'))
    k = g.config.encode('utf-8')
    out.write(b'K %d\n' % len(k) + k + b'\n')
    for r, txt in g.marcadores.items():
        b = txt.encode('utf-8')
        out.write(('B %s %d\n' % (r.replace(' ', '%20'), len(b))).encode('utf-8') + b + b'\n')
    for s in g.lineas:
        out.write(s.encode('utf-8') + b'\n')
    with (gzip.open(ruta, 'wb') if ruta.endswith('.gz') else open(ruta, 'wb')) as f:
        f.write(out.getvalue())
