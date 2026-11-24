/* =====================================================================
   Pestaña «Marcadores y recorridos»: editor de los recorridos de cámara (v0.18.0)
     Saved Games\DCS\Config\View\Bookmarks\Camera6DOF_Recorridos_<Mapa>.lua  (uno por mapa; los escribe el mod con Touch Portal)
     Camera6DOF_Recorridos = { [i] = { ["name"] = "...", ["loop"] = false, ["blend"] = 3 } }
     Camera6DOF_Keyframes  = { [k] = { ["route"] = i, ["pos"] = "x y z", ["dir"] = "x y z", ["up"] = "x y z", ["fov"] = 60, ["v"] = 30, ["t"] = 5 } }
   pos en metros (coordenadas del mundo de DCS), dir / up unitarios; v = m/s del tramo que llega a ese keyframe (en bucle, el del
   primero es el del cierre); t = segundos: el del primero es el viaje desde donde esté la cámara; en los demás, lo que dura un tramo
   que solo gira (menos de 1 m). blend = segundos de la transición entre tramos (sin él, bookmarks.route_blend). Ver route.lua.
   ===================================================================== */
let rtFiles = [];
const RT_HDR = 'Escrito por Camera6DOF (Deliverator).';
const rtFileOf = map => 'Camera6DOF_Recorridos_' + bmSafe(map) + '.lua';
const rtDirty = () => rtFiles.some(f => f.dirty);

/* ---------- formato ---------- */
function rtBlocks(text){
  const out = []; const re = /\[\s*(\d+)\s*\]\s*=\s*\{([^{}]*)\}/g; let m;
  while((m = re.exec(text))){
    const o = {}; const fre = /\[\s*"([^"]+)"\s*\]\s*=\s*("(?:[^"\\]|\\.)*"|-?[\d.]+(?:[eE][-+]?\d+)?|true|false)/g; let f;
    while((f = fre.exec(m[2]))) o[f[1]] = f[2][0] === '"' ? f[2].slice(1, -1).replace(/\\(.)/g, '$1') : f[2] === 'true' ? true : f[2] === 'false' ? false : Number(f[2]);
    out.push({ idx:+m[1], o });
  }
  return out.sort((a, b) => a.idx - b.idx);
}
function rtVec(s){
  if(typeof s !== 'string') return null;
  const v = s.trim().split(/\s+/).map(Number);
  return v.length === 3 && v.every(Number.isFinite) ? v : null;
}
function rtParse(text){
  const i = text.indexOf('Camera6DOF_Keyframes');
  const A = i >= 0 ? text.slice(0, i) : text, B = i >= 0 ? text.slice(i) : '';
  const routes = [], byIdx = {};
  for(const b of rtBlocks(A)){
    const bl = typeof b.o.blend === 'number' && Number.isFinite(b.o.blend) && b.o.blend >= 0 ? Math.min(60, b.o.blend) : undefined;
    const r = { name:String(b.o.name ?? ('Recorrido ' + (routes.length + 1))), loop:b.o.loop === true, blend:bl, keys:[] }; routes.push(r); byIdx[b.idx] = r;
  }
  let bad = 0;
  for(const b of rtBlocks(B)){
    const r = byIdx[b.o.route], pos = rtVec(b.o.pos), dir = rtVec(b.o.dir), up = rtVec(b.o.up);
    const t = Number.isFinite(Number(b.o.t)) && b.o.t !== undefined ? Number(b.o.t) : 5;
    if(!r || !pos || !dir || !up){ bad++; continue; }
    const fov = typeof b.o.fov === 'number' && Number.isFinite(b.o.fov) ? b.o.fov : undefined;
    const v = typeof b.o.v === 'number' && Number.isFinite(b.o.v) && b.o.v > 0 ? b.o.v : undefined;
    r.keys.push({ pos, dir, up, fov, v, t });
  }
  return { routes, bad };
}
const rtF6 = v => (Math.abs(v) < 5e-7 ? 0 : v).toFixed(6);
const rtShort = v => String(+(+v).toFixed(3));
function rtSerialize(file){
  const q = s => '"' + String(s).replace(/[\r\n]/g, ' ').replace(/[\\"]/g, '\\$&') + '"';
  const R = file.routes;
  let s = '-- Recorridos de camara (' + file.map + '). ' + RT_HDR + '\r\n-- pos en metros (mundo de DCS), dir / up unitarios, fov en grados, v = m/s del tramo que llega al keyframe, t = segundos\r\n' +
    '-- (el del primero: viaje inicial; en los demas, lo que dura un tramo que solo gira), blend = segundos de la transicion.\r\nCamera6DOF_Recorridos = {\r\n';
  R.forEach((r, i) => { s += '    [' + (i + 1) + '] = {\r\n        ["name"] = ' + q(r.name) + ',\r\n        ["loop"] = ' + (r.loop ? 'true' : 'false') + ',\r\n' +
    (r.blend !== undefined ? '        ["blend"] = ' + rtShort(r.blend) + ',\r\n' : '') + '    }' + (i < R.length - 1 ? ',' : '') + '\r\n'; });
  s += '}\r\nCamera6DOF_Keyframes = {\r\n';
  const all = []; R.forEach((r, i) => r.keys.forEach(k => all.push([i + 1, k])));
  all.forEach(([ri, k], n) => {
    s += '    [' + (n + 1) + '] = {\r\n        ["route"] = ' + ri + ',\r\n        ["pos"] = ' + q(k.pos.map(rtF6).join(' ')) + ',\r\n        ["dir"] = ' + q(k.dir.map(rtF6).join(' ')) +
      ',\r\n        ["up"] = ' + q(k.up.map(rtF6).join(' ')) + ',\r\n' + (k.fov !== undefined ? '        ["fov"] = ' + rtShort(k.fov) + ',\r\n' : '') +
      (k.v !== undefined ? '        ["v"] = ' + rtShort(k.v) + ',\r\n' : '') +
      '        ["t"] = ' + rtShort(k.t) + ',\r\n    }' + (n < all.length - 1 ? ',' : '') + '\r\n';
  });
  return s + '}\r\n';
}

/* ---------- orientación: rumbo, cabeceo y alabeo <-> dir / up ---------- */
const rtD = 180 / Math.PI;
const rtNorm = v => { const n = Math.hypot(...v); return n > 1e-9 ? v.map(x => x / n) : null; };
const rtDot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
const rtCross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
function rtLevelUp(F){ return rtNorm([-F[0] * F[1], 1 - F[1] * F[1], -F[2] * F[1]]) || [1, 0, 0]; }
function rtAngles(k){
  const F = rtNorm(k.dir) || [1, 0, 0];
  const a = bmAngles(F);
  const Ul = rtLevelUp(F), R0 = rtCross(F, Ul);
  return { hd:a.hd, pt:a.pt, rl:Math.atan2(rtDot(k.up, R0), rtDot(k.up, Ul)) * rtD };
}
function rtSetAngles(k, hd, pt, rl){
  const F = bmDir(hd, pt), Ul = rtLevelUp(F), R0 = rtCross(F, Ul), r = rl / rtD;
  k.dir = F; k.up = [0, 1, 2].map(i => Ul[i] * Math.cos(r) + R0[i] * Math.sin(r));
}
const rtDefSpeed = () => Number(state && state.bookmarks && state.bookmarks.route_speed) || 30;
const rtDefBlend = () => { const b = Number(state && state.bookmarks && state.bookmarks.route_blend); return Number.isFinite(b) ? b : 3; };
const rtDist = (a, b) => Math.hypot(a[0] - b[0], a[1] - b[1], a[2] - b[2]);
// velocidad del tramo que llega al keyframe i (la guardada o, en recorridos anteriores a la v0.44.0, la que da su tiempo)
function rtSpeed(r, i){
  const k = r.keys[i];
  if(k.v !== undefined) return k.v;
  const p = r.keys[(i - 1 + r.keys.length) % r.keys.length], d = rtDist(p.pos, k.pos);
  return d >= 1 ? d / Math.max(0.2, k.t) : rtDefSpeed();
}
// duración aproximada (en línea recta entre keyframes; la curva redondeada es algo más corta)
function rtLen(r){
  const n = r.keys.length;
  if(n < 2) return 0;
  let s = 0, stops = !r.loop;
  for(let i = r.loop ? 0 : 1; i < n; i++){
    const d = rtDist(r.keys[(i - 1 + n) % n].pos, r.keys[i].pos);
    if(d < 1){ s += Math.max(0.2, r.keys[i].t); stops = true; } else s += d / rtSpeed(r, i);
  }
  return s + (stops ? (r.blend !== undefined ? r.blend : rtDefBlend()) : 0);
}

/* ---------- carpeta ---------- */
async function rtScan(root){
  const old = rtFiles, found = [];
  if(root){
    const names = [];
    for await (const [name, hd] of root.entries()) if(hd.kind === 'file' && /^Camera6DOF_Recorridos_(.+)\.lua$/i.test(name)) names.push(name);
    names.sort((a, b) => a.localeCompare(b));
    for(const name of names){
      try{ const text = await bmReadText(await root.getFileHandle(name)); found.push(rtNewFile(name.match(/^Camera6DOF_Recorridos_(.+)\.lua$/i)[1], text, root, name)); }
      catch(e){ bmErr = BM.readErr + name + ' (' + e.message + ')'; }
    }
  }
  const out = found.map(f => { const o = old.find(x => x.dirty && x.name.toLowerCase() === f.name.toLowerCase()); if(o){ o.dir = f.dir; o.text = f.text; o.isNew = false; return o; } return f; });
  for(const o of old) if((o.dirty || o.isNew) && !out.includes(o)){ o.dir = null; o.isNew = true; out.push(o); }
  rtFiles = out;
}
function rtNewFile(map, text, dir, name){
  const p = text ? rtParse(text) : { routes:[], bad:0 };
  return { name:name || rtFileOf(map), map, dir:dir || null, text:text == null ? null : text, routes:p.routes, bad:p.bad, dirty:false, isNew:text == null };
}
async function rtSave(f, quiet){
  try{
    const text = rtSerialize(f);
    if(cfgDir && hasFS){
      const d = f.dir || await (await cfgDir.getDirectoryHandle('View', { create:true })).getDirectoryHandle('Bookmarks', { create:true });
      await bmWriteText(d, f.name, text);
      Object.assign(f, { dir:d, text, dirty:false, isNew:false });
      if(!quiet) toast('Guardado: Bookmarks\\' + f.name);
    } else {
      triggerDownload(text, f.name);
      Object.assign(f, { text, dirty:false });
      if(!quiet) toast('Descargado ' + f.name + '. Cópialo a Saved Games\\DCS\\Config\\View\\Bookmarks\\');
    }
  }catch(e){ bmErr = BM.writeErr + e.message; }
  bmPaint(); derived();
}
function rtDiscard(f){
  if(f.isNew && f.text == null) rtFiles = rtFiles.filter(x => x !== f);
  else { const p = rtParse(f.text || ''); f.routes = p.routes; f.dirty = false; }
  bmPaint(); derived(); toast('Cambios descartados');
}
async function rtImport(files){
  for(const fl of files){
    const text = await fl.text();
    if(!/Camera6DOF_Recorridos\s*=/.test(text)){ toast(fl.name + ': no es un archivo de recorridos de Camera6DOF'); continue; }
    const m = fl.name.match(/^Camera6DOF_Recorridos_(.+)\.lua$/i);
    const map = m ? m[1] : fl.name.replace(/\.lua$/i, '');
    const p = rtParse(text);
    const ex = rtFiles.find(x => x.name.toLowerCase() === rtFileOf(map).toLowerCase());
    if(ex){ ex.routes.push(...p.routes); ex.dirty = true; toast(p.routes.length + ' recorrido(s) añadido(s) a ' + map + ' (sin guardar)'); }
    else { const f = rtNewFile(map, null); f.routes = p.routes; f.dirty = true; rtFiles.push(f); toast(fl.name + ' importado (' + p.routes.length + ' recorrido(s), sin guardar)'); }
  }
  bmPaint(); derived();
}
function rtCreate(map){
  map = String(map || '').trim();
  if(!map){ toast('Escribe el nombre del mapa'); return false; }
  const ex = rtFiles.find(x => x.name.toLowerCase() === rtFileOf(map).toLowerCase());
  if(ex){ toast('Ese mapa ya tiene archivo de recorridos'); return true; }
  const f = rtNewFile(map, null); f.routes.push({ name:'Recorrido 1', loop:false, keys:[] }); f.dirty = true;
  rtFiles.push(f);
  return true;
}

/* ---------- edición ---------- */
function rtTouch(f){ f.dirty = true; bmMarks(); derived(); }
function rtChange(f){ f.dirty = true; bmPaint(); derived(); }
function rtMove(list, i, d, f){ const j = i + d; if(j < 0 || j >= list.length) return; const t = list[i]; list[i] = list[j]; list[j] = t; rtChange(f); }
function rtCopyKey(k){ return { pos:k.pos.slice(), dir:k.dir.slice(), up:k.up.slice(), fov:k.fov, v:k.v, t:k.t }; }
function rtDel(list, i, f, what){
  const e = list[i], was = f.dirty;
  list.splice(i, 1); rtChange(f);
  toast(what + ' quitado (sin guardar)', { label:'Deshacer', fn: () => { list.splice(i, 0, e); f.dirty = was || f.dirty; bmPaint(); derived(); } });
}
function rtAddKey(f, r){
  const last = r.keys[r.keys.length - 1];
  const t = Number(state && state.bookmarks && state.bookmarks.route_time) || 5;
  const v = rtDefSpeed();
  if(last){
    const F = rtNorm(last.dir) || [1, 0, 0];
    r.keys.push({ pos:last.pos.map((x, i) => x + F[i] * 100), dir:last.dir.slice(), up:last.up.slice(), fov:last.fov, v, t });
  } else r.keys.push({ pos:[0, 1000, 0], dir:[1, 0, 0], up:[0, 1, 0], fov:60, v, t });
  rtChange(f);
}

/* ---------- pintura ---------- */
