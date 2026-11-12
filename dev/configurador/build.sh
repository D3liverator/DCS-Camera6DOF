#!/bin/sh
# Genera es/Camera6DOF-Configurador.html juntando las piezas de src/ (un solo archivo HTML, sin dependencias).
set -e
cd "$(dirname "$0")/src"
OUT=../../../es/Camera6DOF-Configurador.html
cat head.html css_proto.css css_extra.css body.html schema_gen.js logic_mod.js logic_vw.js ui_a.js ui_b.js ui_c.js ui_d.js ui_hd.js ui_bm.js ui_rt.js ui_e.js tail.html > "$OUT"
echo "configurador: $(wc -l < "$OUT") lineas -> es/Camera6DOF-Configurador.html"
