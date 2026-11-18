#!/bin/sh
# Compila Scripts/Camera6DOF/c6input.dll (Windows x64) con MinGW-w64, sin dependencias en tiempo de ejecucion, y guarda el sello
# de la fuente (dev/tests/t_c6input.py comprueba que la DLL publicada corresponde a la fuente).
# Necesita: x86_64-w64-mingw32-gcc (paquete gcc-mingw-w64-x86-64). Uso: sh dev/native/build.sh
set -e
AQUI="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$AQUI/../.." && pwd)"
DST="$ROOT/es/Saved Games/DCS/Scripts/Camera6DOF"
x86_64-w64-mingw32-gcc -O2 -s -shared -std=gnu11 -Wall -Wextra -Wno-unused-parameter -Wno-missing-field-initializers \
    -o "$DST/c6input.dll" "$AQUI/c6input.c" -static -static-libgcc -ldinput8 -ldxguid -luser32 -lkernel32 -Wl,--kill-at
python3 "$AQUI/sello.py" > "$AQUI/c6input.dll.sello"
echo "compilado: $DST/c6input.dll ($(wc -c < "$DST/c6input.dll") bytes)"
