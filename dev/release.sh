#!/bin/sh
# Prepara una version: comprueba que el numero coincide en todos los sitios, regenera configurador y plugin, pasa las
# pruebas y crea dist/Camera6DOF_v<version>_ES.zip (carpeta Camera6DOF_v<version>_ES con el contenido de es/).
# Uso: dev/release.sh 0.3.50 [--sin-pruebas]
set -e
V="$1"; [ -n "$V" ] || { echo "uso: dev/release.sh <version> [--sin-pruebas]"; exit 1; }
ROOT="$(cd "$(dirname "$0")/.." && pwd)"; cd "$ROOT"
fail=0
chk() { grep -q "$2" "$1" || { echo "FALTA la version $V en $1 ($2)"; fail=1; }; }
chk "es/Saved Games/DCS/Scripts/Camera6DOF/shared.lua" "M.VERSION = '$V'"
chk "es/Saved Games/DCS/Config/Camera6DOF.lua" "Camera6DOF v$V - configuracion"
chk "es/LEEME.md" "# Camera6DOF v$V"
chk "es/README.md" "# Camera6DOF v$V"
chk "es/LEEME.md" "Camera6DOF v$V listo"
chk "es/README.md" "Camera6DOF v$V ready"
chk "dev/configurador/src/nx_ui.js" "Hecho para Camera6DOF v$V"
chk "CHANGELOG.md" "## v$V"
[ $fail -eq 0 ] || exit 1
sh dev/configurador/build.sh
sh dev/touchportal/build.sh
sh dev/streamdeck/build.sh
if [ "$2" != "--sin-pruebas" ]; then python3 dev/tests/run_tests.py --si-cambia; fi   # no las repite si ya se pasaron con estos mismos archivos
mkdir -p dist; rm -rf "dist/Camera6DOF_v${V}_ES" "dist/Camera6DOF_v${V}_ES.zip"
cp -r es "dist/Camera6DOF_v${V}_ES"
(cd dist && zip -q -r -X "Camera6DOF_v${V}_ES.zip" "Camera6DOF_v${V}_ES")
rm -rf "dist/Camera6DOF_v${V}_ES"
echo "listo: dist/Camera6DOF_v${V}_ES.zip"
