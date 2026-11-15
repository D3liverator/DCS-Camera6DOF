// Quita de es_en.json las traducciones que el programa ya no usa (tras borrar codigo). Uso, desde dev/configurador/src:
//   cat schema_gen.js logic_*.js ui_*.js nx_fields.js nx_pads.js nx_data.js nx_ui.js > /tmp/p.js && node ../../en/usadas.js /tmp/p.js
// (necesita acorn, como apply.js). Conserva el formato: una entrada por linea, en orden.
const acorn = require('acorn'), fs = require('fs'), path = require('path');
const file = path.join(__dirname, 'es_en.json'), map = JSON.parse(fs.readFileSync(file, 'utf8'));
const js = fs.readFileSync(process.argv[2], 'utf8'), used = new Set();
for (const t of acorn.tokenizer(js, { ecmaVersion: 2022 })) {
  if (t.type.label !== 'string' && t.type.label !== 'template') continue;
  let s = t.start, e = t.end; if (t.type.label === 'string') { s++; e--; }
  used.add(js.slice(s, e).replace(/\n/g, '\\n').trim().replace(/Camera6DOF v\d+\.\d+\.\d+/g, 'Camera6DOF v#'));
}
const keys = Object.keys(map), keep = keys.filter(k => used.has(k));
fs.writeFileSync(file, '{\n' + keep.map(k => JSON.stringify(k) + ': ' + JSON.stringify(map[k])).join(',\n') + '\n}\n');
console.log('traducciones:', keys.length, '->', keep.length);
