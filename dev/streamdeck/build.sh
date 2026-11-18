#!/bin/sh
# Empaqueta el plugin de Stream Deck (carpeta com.deliverator.camera6dof.sdPlugin/) en
# es/StreamDeck/com.deliverator.camera6dof.streamDeckPlugin (un zip con esa carpeta dentro: doble clic para instalarlo).
# manifest.json, las tablas y los iconos salen de gen.py (las mismas tablas que el plugin de Touch Portal). La biblioteca ws
# (WebSocket para Node.js, MIT) va copiada en vendor/ws para no depender de la red al empaquetar.
set -e
cd "$(dirname "$0")"
N=com.deliverator.camera6dof
OUT=../../es/StreamDeck/$N.streamDeckPlugin
python3 gen.py >/dev/null
python3 -c "import json;json.load(open('$N.sdPlugin/manifest.json',encoding='utf-8'))"
if command -v node >/dev/null 2>&1; then node --check $N.sdPlugin/bin/plugin.js; node --check $N.sdPlugin/bin/tablas.js; fi
# solo ASCII en el codigo del plugin (como el resto del mod)
if LC_ALL=C grep -qP "[^\\x09\\x20-\\x7e]" $N.sdPlugin/bin/plugin.js; then echo "plugin.js: caracteres no ASCII"; exit 1; fi
T=$(mktemp -d); cp -r $N.sdPlugin "$T/"
mkdir -p "$T/$N.sdPlugin/bin/node_modules"; cp -r vendor/ws "$T/$N.sdPlugin/bin/node_modules/ws"
cp "../../es/Saved Games/DCS/Scripts/Camera6DOF/switch_instance.ps1" "$T/$N.sdPlugin/"      # el vigilante va tambien con el plugin
find "$T/$N.sdPlugin" -exec touch -h -t 202601010000 {} +                                   # zip reproducible: fechas fijas
mkdir -p "$(dirname "$OUT")"; rm -f "$OUT"; OUTABS="$(cd "$(dirname "$OUT")" && pwd)/$(basename "$OUT")"
(cd "$T" && find $N.sdPlugin -type f | LC_ALL=C sort | zip -q -X "$OUTABS" -@); rm -rf "$T"
echo "plugin de Stream Deck: $(python3 -c "import json;print(json.load(open('$N.sdPlugin/manifest.json',encoding='utf-8'))['Version'])") -> es/StreamDeck/$N.streamDeckPlugin"
