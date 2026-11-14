// Traduce el programa del configurador: sustituye los textos (cadenas del JS) en espanol por los de es_en.json
// (texto en espanol, sin espacios al principio ni al final -> texto en ingles; la version no cuenta). Uso (lo llama build.sh):
//   node dev/en/apply.js <programa en espanol.js> <salida en ingles.js>     (avisa de los textos con acentos sin traducir)
// Necesita acorn (npm i acorn@8.12.1 en una carpeta cualquiera, con NODE_PATH).
const acorn = require('acorn'), fs = require('fs'), path = require('path');
const src = process.argv[2], out = process.argv[3];
if (!src || !out) { console.error('uso: node apply.js entrada.js salida.js'); process.exit(2); }
const map = JSON.parse(fs.readFileSync(path.join(__dirname, 'es_en.json'), 'utf8'));
const js = fs.readFileSync(src, 'utf8'), reps = [], missing = new Set();
for (const t of acorn.tokenizer(js, { ecmaVersion: 2022 })) {
  if (t.type.label !== 'string' && t.type.label !== 'template') continue;
  let s = t.start, e = t.end; if (t.type.label === 'string') { s++; e--; }
  const raw = js.slice(s, e).replace(/\n/g, '\\n');
  const ver = (raw.match(/Camera6DOF (v\d+\.\d+\.\d+)/) || [])[1];
  const key = raw.trim().replace(/Camera6DOF v\d+\.\d+\.\d+/g, 'Camera6DOF v#');      // la version no cuenta
  if (Object.prototype.hasOwnProperty.call(map, key)) {
    reps.push([s, e, raw.match(/^\s*/)[0] + map[key].replace(/Camera6DOF v#/g, 'Camera6DOF ' + ver) + raw.match(/\s*$/)[0]]);
  } else if (/[áéíóúñÁÉÍÓÚÑ¿¡]/.test(raw)) missing.add(key);
}
let j = js; reps.sort((x, y) => y[0] - x[0]); for (const [s, e, v] of reps) j = j.slice(0, s) + v + j.slice(e);
fs.writeFileSync(out, j);
console.log('reemplazos', reps.length, '; sin traducir', missing.size);
for (const k of missing) console.log('  FALTA: ' + k);
if (missing.size) process.exit(1);
