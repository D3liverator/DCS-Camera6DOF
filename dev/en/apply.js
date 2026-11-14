// Genera en/Camera6DOF-Configurator.html desde es/Camera6DOF-Configurador.html con las traducciones de es_en.json
// (texto en espanol, sin espacios al principio ni al final -> texto en ingles). Uso:
//   npm i acorn@8.12.1 ; node dev/en/apply.js   (avisa de los textos que faltan por traducir)
const acorn = require('acorn'), fs = require('fs'), path = require('path');
const root = path.join(__dirname, '..', '..');
const src = process.argv[2] || path.join(root, 'es/Camera6DOF-Configurador.html');
const out = process.argv[3] || path.join(root, 'en/Camera6DOF-Configurator.html');
const map = JSON.parse(fs.readFileSync(path.join(__dirname, 'es_en.json'), 'utf8'));
const html = fs.readFileSync(src, 'utf8');
const a = html.indexOf('<script>') + 8, b = html.lastIndexOf('</script>');
const js = html.slice(a, b), reps = [], missing = new Set();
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
let pre = html.slice(0, a); const post = html.slice(b);
const H = [['lang="es"', 'lang="en"'], ['Saltar al contenido', 'Skip to content'],
  ['Configurador<small>Ejes, botones, marcadores y ajustes de DCS para la cámara libre</small>', 'Configurator<small>Axes, buttons, bookmarks and DCS settings for the free camera</small>'],
  ['aria-label="Apartados"', 'aria-label="Sections"'],
  ['aria-label="Curva de respuesta y vista previa del archivo"', 'aria-label="Response curve and file preview"'],
  ['<title>Camera6DOF Configurador</title>', '<title>Camera6DOF Configurator</title>']];
for (const [x, y] of H) { if (!pre.includes(x)) console.log('NO HTML:', x); pre = pre.split(x).join(y); }
fs.writeFileSync(out, pre + j + post);
console.log('reemplazos', reps.length, '; sin traducir', missing.size);
for (const k of missing) console.log('  FALTA: ' + k);
