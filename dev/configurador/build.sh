#!/bin/sh
# Genera es/Camera6DOF-Configurador.html juntando las piezas de src/ (un solo archivo HTML, sin dependencias): la logica y los
# campos (schema_gen, logic_*, ui_*; ui_e.js sin su arranque) con la estructura por apartados (nx_*).
set -e
cd "$(dirname "$0")/src"
OUT=../../../es/Camera6DOF-Configurador.html
{ cat head.html css_proto.css css_extra.css nx_css.css nx_body.html schema_gen.js logic_mod.js logic_vw.js ui_a.js ui_b.js ui_c.js ui_d.js ui_hd.js ui_bm.js ui_rt.js
  sed '/---------- arranque ----------/,$d' ui_e.js
  cat nx_fields.js nx_pads.js nx_data.js nx_ui.js tail.html; } > "$OUT"
echo "configurador: $(wc -l < "$OUT") lineas -> es/Camera6DOF-Configurador.html"

# El configurador anterior (hasta la v0.28.0) ya no se publica: se sigue generando solo como arnes de las pruebas antiguas, que
# comprueban la logica comun (leer y escribir Camera6DOF.lua, View.lua, Server.lua, marcadores, recorridos, conflictos).
OUT2=../../tests/antiguo/Camera6DOF-Configurador-antiguo.html
cat head.html css_proto.css css_extra.css body.html schema_gen.js logic_mod.js logic_vw.js ui_a.js ui_b.js ui_c.js ui_d.js ui_hd.js ui_bm.js ui_rt.js ui_e.js tail.html > "$OUT2"
echo "arnes de pruebas (configurador anterior): $(wc -l < "$OUT2") lineas -> dev/tests/antiguo/"
