# -*- coding: utf-8 -*-
"""Huella (SHA-256) de la fuente de c6input.dll. build.sh la guarda en c6input.dll.sello y dev/tests/t_c6input.py comprueba que
coincide (la DLL publicada se compilo con la fuente actual)."""
import hashlib
import os

AQUI = os.path.dirname(os.path.abspath(__file__))
h = hashlib.sha256()
for f in ['c6input.c']:
    h.update(f.encode())
    h.update(open(os.path.join(AQUI, f), 'rb').read().replace(b'\r\n', b'\n'))
print(h.hexdigest())
