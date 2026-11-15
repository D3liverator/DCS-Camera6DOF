#!/bin/sh
# Empaqueta el plugin de Touch Portal (carpeta Camera6DOF/) en es/TouchPortal/Camera6DOF.tpp.
# Ojo con las codificaciones: plugin.ps1 va en UTF-8 CON BOM y finales CRLF (PowerShell 5.1 de Windows); entry.tp en
# UTF-8 sin BOM, sangrado de 2 espacios. Al cambiar el plugin, sube "version" en entry.tp y el "plugin vN" del log.
set -e
cd "$(dirname "$0")"
OUT=../../es/TouchPortal/Camera6DOF.tpp
python3 gen.py >/dev/null      # entry.tp y tablas.ps1 salen de la tabla de gen.py
python3 -c "import json;json.load(open('Camera6DOF/entry.tp',encoding='utf-8'))"
for f in plugin.ps1 tablas.ps1; do head -c 3 Camera6DOF/$f | od -An -tx1 | grep -q "ef bb bf" || { echo "$f sin BOM UTF-8"; exit 1; }; done
# zip reproducible: fechas fijas, asi el .tpp solo cambia en git cuando cambia su contenido
T=$(mktemp -d); cp -r Camera6DOF "$T/"; cp "../../es/Saved Games/DCS/Scripts/Camera6DOF/switch_instance.ps1" "$T/Camera6DOF/"   # el vigilante va tambien con el plugin
find "$T/Camera6DOF" -exec touch -h -t 202601010000 {} +
rm -f "$OUT"; OUTABS="$(cd "$(dirname "$OUT")" && pwd)/$(basename "$OUT")"
(cd "$T" && zip -q -X -r "$OUTABS" Camera6DOF/); rm -rf "$T"
echo "plugin: $(python3 -c "import json;print(json.load(open('Camera6DOF/entry.tp',encoding='utf-8'))['version'])") -> es/TouchPortal/Camera6DOF.tpp"
