#!/bin/sh
# Genera es/Camera6DOF-Configurador.html juntando las piezas de src/ (un solo archivo HTML, sin dependencias): la logica y los
# campos (schema_gen, logic_*, ui_*; ui_e.js sin su arranque) con la estructura por apartados (nx_*).
# La pagina lleva el programa dos veces, en espanol y en ingles (los textos traducidos con dev/en/apply.js y es_en.json), y
# nx_boot.js carga el del idioma elegido. La version en ingles se guarda en gen/app_en.js con el sello del programa en espanol:
# con node y acorn (NODE_PATH) se regenera; sin ellos (GitHub Actions) se usa la guardada, si su sello coincide.
set -e
cd "$(dirname "$0")/src"
GEN=../gen; mkdir -p "$GEN"
ES="$GEN/app_es.js"; EN="$GEN/app_en.js"; SELLO="$GEN/app_en.sello"
{ echo "'use strict';"; cat schema_gen.js logic_mod.js logic_vw.js ui_a.js ui_b.js ui_c.js ui_d.js ui_hd.js ui_bm.js ui_rt.js
  sed '/---------- arranque ----------/,$d' ui_e.js
  cat nx_fields.js nx_pads.js nx_data.js nx_ui.js; } > "$ES"
H=$( { cat "$ES" ../../en/es_en.json; } | sha256sum | cut -d' ' -f1)
if node -e "require('acorn')" 2>/dev/null; then
  node ../../en/apply.js "$ES" "$EN"; echo "$H" > "$SELLO"
elif [ "$(cat "$SELLO" 2>/dev/null)" = "$H" ]; then
  echo "configurador: sin node/acorn; se usa gen/app_en.js (al dia)"
else
  echo "ERROR: gen/app_en.js no esta al dia y no hay node con acorn para regenerarlo (npm i acorn@8.12.1; NODE_PATH)"; exit 1
fi
OUT=../../../es/Camera6DOF-Configurador.html
{ cat head.html css_proto.css css_extra.css nx_css.css nx_body.html
  printf '<script type="text/plain" id="js-es">\n'; cat "$ES"; printf '</script>\n<script type="text/plain" id="js-en">\n'; cat "$EN"
  printf '</script>\n<script>\n'; cat nx_boot.js; cat tail.html; } > "$OUT"
rm -f "$ES"
echo "configurador: $(wc -l < "$OUT") lineas -> es/Camera6DOF-Configurador.html"

# El configurador anterior (hasta la v0.28.0) ya no se publica: se sigue generando solo como arnes de las pruebas antiguas, que
# comprueban la logica comun (leer y escribir Camera6DOF.lua, View.lua, Server.lua, marcadores, recorridos, conflictos).
OUT2=../../tests/antiguo/Camera6DOF-Configurador-antiguo.html
cat head.html css_proto.css css_extra.css body.html schema_gen.js logic_mod.js logic_vw.js ui_a.js ui_b.js ui_c.js ui_d.js ui_hd.js ui_bm.js ui_rt.js ui_e.js tail.html > "$OUT2"
echo "arnes de pruebas (configurador anterior): $(wc -l < "$OUT2") lineas -> dev/tests/antiguo/"
