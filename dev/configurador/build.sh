#!/bin/sh
# Genera es/Camera6DOF-Configurador.html juntando las piezas de src/ (un solo archivo HTML, sin dependencias).
set -e
cd "$(dirname "$0")/src"
OUT=../../../es/Camera6DOF-Configurador.html
cat head.html css_proto.css css_extra.css body.html schema_gen.js logic_mod.js logic_vw.js ui_a.js ui_b.js ui_c.js ui_d.js ui_hd.js ui_bm.js ui_rt.js ui_e.js tail.html > "$OUT"
echo "configurador: $(wc -l < "$OUT") lineas -> es/Camera6DOF-Configurador.html"

# Configurador nuevo (en pruebas): la misma logica y los mismos campos, con la estructura nueva (nx_*). ui_e.js sin su arranque.
OUT2=../../../es/Camera6DOF-Configurador-nuevo.html
{ cat head.html css_proto.css css_extra.css nx_css.css nx_body.html schema_gen.js logic_mod.js logic_vw.js ui_a.js ui_b.js ui_c.js ui_d.js ui_hd.js ui_bm.js ui_rt.js
  sed '/---------- arranque ----------/,$d' ui_e.js
  cat nx_fields.js nx_pads.js nx_data.js nx_ui.js tail.html; } > "$OUT2"
echo "configurador nuevo: $(wc -l < "$OUT2") lineas -> es/Camera6DOF-Configurador-nuevo.html"
