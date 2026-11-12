/* =====================================================================
   Pestaña «Marcadores y recorridos»: editor de los recorridos de cámara (v0.18.0)
     Saved Games\DCS\Config\View\Bookmarks\Camera6DOF_Recorridos_<Mapa>.lua  (uno por mapa; los escribe el mod con Touch Portal)
     Camera6DOF_Recorridos = { [i] = { ["name"] = "...", ["loop"] = false } }
     Camera6DOF_Keyframes  = { [k] = { ["route"] = i, ["pos"] = "x y z", ["dir"] = "x y z", ["up"] = "x y z", ["fov"] = 60, ["t"] = 5 } }
   pos en metros (coordenadas del mundo de DCS), dir / up unitarios; t = segundos para llegar a ese keyframe desde el anterior (el del
   primero: el viaje desde donde esté la cámara y, en bucle, el tramo del último al primero).
   ===================================================================== */
let rtFiles = [], rtForm = null;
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
  for(const b of rtBlocks(A)){ const r = { name:String(b.o.name ?? ('Recorrido ' + (routes.length + 1))), loop:b.o.loop === true, keys:[] }; routes.push(r); byIdx[b.idx] = r; }
  let bad = 0;
  for(const b of rtBlocks(B)){
    const r = byIdx[b.o.route], pos = rtVec(b.o.pos), dir = rtVec(b.o.dir), up = rtVec(b.o.up), t = Number(b.o.t);
    if(!r || !pos || !dir || !up || !Number.isFinite(t)){ bad++; continue; }
    const fov = typeof b.o.fov === 'number' && Number.isFinite(b.o.fov) ? b.o.fov : undefined;
    r.keys.push({ pos, dir, up, fov, t });
  }
  return { routes, bad };
}
const rtF6 = v => (Math.abs(v) < 5e-7 ? 0 : v).toFixed(6);
const rtShort = v => String(+(+v).toFixed(3));
function rtSerialize(file){
  const q = s => '"' + String(s).replace(/[\r\n]/g, ' ').replace(/[\\"]/g, '\\$&') + '"';
  const R = file.routes;
  let s = '-- Recorridos de camara (' + file.map + '). ' + RT_HDR + '\r\n-- pos en metros (mundo de DCS), dir / up unitarios, fov en grados, t = segundos para llegar desde el keyframe anterior.\r\nCamera6DOF_Recorridos = {\r\n';
  R.forEach((r, i) => { s += '    [' + (i + 1) + '] = {\r\n        ["name"] = ' + q(r.name) + ',\r\n        ["loop"] = ' + (r.loop ? 'true' : 'false') + ',\r\n    }' + (i < R.length - 1 ? ',' : '') + '\r\n'; });
  s += '}\r\nCamera6DOF_Keyframes = {\r\n';
  const all = []; R.forEach((r, i) => r.keys.forEach(k => all.push([i + 1, k])));
  all.forEach(([ri, k], n) => {
    s += '    [' + (n + 1) + '] = {\r\n        ["route"] = ' + ri + ',\r\n        ["pos"] = ' + q(k.pos.map(rtF6).join(' ')) + ',\r\n        ["dir"] = ' + q(k.dir.map(rtF6).join(' ')) +
      ',\r\n        ["up"] = ' + q(k.up.map(rtF6).join(' ')) + ',\r\n' + (k.fov !== undefined ? '        ["fov"] = ' + rtShort(k.fov) + ',\r\n' : '') +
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
function rtLen(r){
  if(r.keys.length < 2) return 0;
  let s = 0; for(let i = 1; i < r.keys.length; i++) s += r.keys[i].t;
  return r.loop ? s + r.keys[0].t : s;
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
function rtCopyKey(k){ return { pos:k.pos.slice(), dir:k.dir.slice(), up:k.up.slice(), fov:k.fov, t:k.t }; }
function rtDel(list, i, f, what){
  const e = list[i], was = f.dirty;
  list.splice(i, 1); rtChange(f);
  toast(what + ' quitado (sin guardar)', { label:'Deshacer', fn: () => { list.splice(i, 0, e); f.dirty = was || f.dirty; bmPaint(); derived(); } });
}
function rtAddKey(f, r){
  const last = r.keys[r.keys.length - 1];
  const t = Number(state && state.bookmarks && state.bookmarks.route_time) || 5;
  if(last){
    const F = rtNorm(last.dir) || [1, 0, 0];
    r.keys.push({ pos:last.pos.map((v, i) => v + F[i] * 100), dir:last.dir.slice(), up:last.up.slice(), fov:last.fov, t });
  } else r.keys.push({ pos:[0, 1000, 0], dir:[1, 0, 0], up:[0, 1, 0], fov:60, t });
  rtChange(f);
}

/* ---------- pintura ---------- */
function rtKeyView(f, r, ri, k, i){
  const r2 = (v, d) => String(+(+v).toFixed(d));
  const ang = rtAngles(k);
  const B = (t, tip, fn, cls, dis) => h('button', { type:'button', class:'btn sm' + (cls ? ' ' + cls : ''), title:tip, 'aria-label':tip + ' ' + (i + 1), disabled:dis, onclick:fn }, t);
  const P = j => v => { if(Math.abs(k.pos[j] - v) < 1e-6) return; k.pos[j] = v; rtTouch(f); };
  const A = w => v => { const a = rtAngles(k); if(Math.abs(a[w] - v) < 1e-6) return; a[w] = v; rtSetAngles(k, a.hd, a.pt, a.rl); rtTouch(f); };
  const first = i === 0;
  const tTip = first ? (r.loop ? 'Viaje y cierre' : 'Viaje inicial') : 'Tramo';
  return h('div', { class:'bme rtk' },
    h('div', { class:'bme-h' },
      h('span', { class:'bmn', title:'Keyframe ' + (i + 1) }, String(i + 1)),
      h('span', { class:'hint rtkh' }, first ? (r.loop ? 'Primero: «Viaje y cierre» = segundos desde donde esté la cámara y, en bucle, desde el último' : 'Primero: «Viaje inicial» = segundos desde donde esté la cámara') : 'Segundos para llegar desde el ' + i),
      h('span', { class:'bme-b' },
        B('↑', 'Subir el keyframe', () => rtMove(r.keys, i, -1, f), '', i === 0), B('↓', 'Bajar el keyframe', () => rtMove(r.keys, i, 1, f), '', i === r.keys.length - 1),
        B('Duplicar', 'Duplicar el keyframe', () => { r.keys.splice(i + 1, 0, rtCopyKey(k)); rtChange(f); }),
        B('Quitar', 'Quitar el keyframe', () => rtDel(r.keys, i, f, 'Keyframe ' + (i + 1)), 'danger'))),
    h('div', { class:'bme-f rtf' },
      bmNum(tTip, r2(k.t, 3), 'any', v => { if(k.t === v) return; k.t = v; rtTouch(f); }, { unit:'s', min:0.2, max:3600 }),
      bmNum('X (norte)', r2(k.pos[0], 2), 'any', P(0), { unit:'m' }),
      bmNum('Altitud', r2(k.pos[1], 2), 'any', P(1), { unit:'m' }),
      bmNum('Z (este)', r2(k.pos[2], 2), 'any', P(2), { unit:'m' }),
      bmNum('Rumbo', r2(ang.hd, 2), 'any', A('hd'), { unit:'°', min:-360, max:360 }),
      bmNum('Cabeceo', r2(ang.pt, 2), 'any', A('pt'), { unit:'°', min:-89.9, max:89.9 }),
      bmNum('Alabeo', r2(ang.rl, 2), 'any', A('rl'), { unit:'°', min:-180, max:180 }),
      bmNum('FOV', k.fov === undefined ? '' : r2(k.fov, 2), 'any', v => { if(k.fov === v) return; k.fov = v; rtTouch(f); }, { unit:'°', min:1, max:170 })));
}
function rtRouteView(f, r, ri){
  const nm = h('input', { type:'text', value:r.name, 'aria-label':'Nombre del recorrido ' + (ri + 1), autocomplete:'off', spellcheck:'false', class:'bmname' });
  nm.addEventListener('input', () => { if(r.name === nm.value) return; r.name = nm.value; rtTouch(f); });
  const lp = h('input', { type:'checkbox', checked:r.loop, id:uid('rtl') });
  lp.addEventListener('change', () => { r.loop = lp.checked; rtChange(f); });
  const sumText = () => { const len = rtLen(r), app = r.keys.length ? r.keys[0].t : 0;
    return r.keys.length + ' keyframe(s)' + (r.keys.length >= 2 ? ' · recorrido ' + rtShort(len) + ' s' + (r.loop ? ' por vuelta' : '') + ' · viaje inicial ' + rtShort(app) + ' s' : r.keys.length === 1 ? ' · un solo keyframe: va a él como un marcador' : ' · añádelos en el juego (Touch Portal: «Añadir keyframe») o aquí'); };
  const sum = h('p', { class:'hint rtsum' }, sumText());
  bmMarkFns.push(() => { sum.textContent = sumText(); });
  const B = (t, tip, fn, cls, dis) => h('button', { type:'button', class:'btn sm' + (cls ? ' ' + cls : ''), title:tip, 'aria-label':tip + ' ' + (ri + 1), disabled:dis, onclick:fn }, t);
  return h('div', { class:'rtr' },
    h('div', { class:'bme-h rth' },
      h('span', { class:'bmn', title:'Número del recorrido (orden de «Recorrido siguiente / anterior» en Touch Portal)' }, String(ri + 1)), nm,
      h('span', { class:'bme-b' },
        h('label', { class:'rtloop', for:lp.id }, lp, ' Bucle'),
        B('↑', 'Subir el recorrido', () => rtMove(f.routes, ri, -1, f), '', ri === 0), B('↓', 'Bajar el recorrido', () => rtMove(f.routes, ri, 1, f), '', ri === f.routes.length - 1),
        B('Duplicar', 'Duplicar el recorrido', () => { f.routes.splice(ri + 1, 0, { name:r.name + ' (copia)', loop:r.loop, keys:r.keys.map(rtCopyKey) }); rtChange(f); }),
        B('Quitar', 'Quitar el recorrido', () => rtDel(f.routes, ri, f, 'Recorrido «' + r.name + '»'), 'danger'))),
    sum,
    ...r.keys.map((k, i) => rtKeyView(f, r, ri, k, i)),
    h('div', { class:'btnrow bmbar' }, h('button', { type:'button', class:'btn sm', onclick: () => rtAddKey(f, r) }, '+ Añadir keyframe')));
}
function rtFileView(f){
  const n = f.routes.length;
  const dirtyTag = h('span', { class:'tag', hidden:!f.dirty }, f.isNew ? 'nuevo, sin guardar' : 'sin guardar');
  const canDisk = cfgDir && hasFS;
  const sv = h('button', { type:'button', class:'btn sm primary', disabled:!f.dirty, onclick: () => rtSave(f) }, svg('save'), canDisk ? 'Guardar' : 'Guardar (descargar)');
  const ds = h('button', { type:'button', class:'btn sm', disabled:!f.dirty, onclick: () => rtDiscard(f) }, 'Descartar cambios');
  const card = h('div', { class:'bmgrp grp rtgrp' + (f.dirty ? ' dirty' : '') },
    h('div', { class:'sub' }, h('h3', {}, 'Mapa ' + f.map.replace(/_/g, ' ')), h('span', { class:'bmtags' }, dirtyTag, h('span', { class:'tag ok' }, n + ' recorrido(s)'))),
    h('p', { class:'hint bmfile' }, 'Bookmarks\\' + f.name + (f.bad ? ' · ' + f.bad + ' keyframe(s) no válidos (se quitan al guardar)' : '')),
    n ? f.routes.map((r, ri) => rtRouteView(f, r, ri)) : h('p', { class:'hint' }, 'Sin recorridos.'),
    h('div', { class:'btnrow bmbar' },
      h('button', { type:'button', class:'btn sm', onclick: () => { f.routes.push({ name:'Recorrido ' + (f.routes.length + 1), loop:false, keys:[] }); rtChange(f); } }, '+ Nuevo recorrido'), sv, ds,
      h('button', { type:'button', class:'btn sm', onclick: () => { triggerDownload(rtSerialize(f), f.name); toast('Exportado ' + f.name); } }, svg('down'), 'Exportar')));
  bmMarkFns.push(() => { dirtyTag.hidden = !f.dirty; card.classList.toggle('dirty', f.dirty); sv.disabled = !f.dirty; ds.disabled = !f.dirty; });
  return card;
}
function rtPaint(){
  const L = $('#rtList'); if(!L) return;
  const inp = h('input', { type:'file', accept:'.lua,text/plain', multiple:true, hidden:true });
  inp.addEventListener('change', async ev => { const fs = [...ev.target.files]; ev.target.value = ''; if(fs.length) await rtImport(fs); });
  const kids = [h('div', { class:'btnrow' },
    h('button', { type:'button', class:'btn sm', id:'rtNew', onclick: () => { rtForm = rtForm ? null : { map:'' }; bmPaint(); const x = $('#rtNewMap'); if(x) x.focus(); } }, '+ Recorridos de otro mapa…'),
    h('button', { type:'button', class:'btn sm', onclick: () => inp.click() }, svg('open'), 'Importar archivo…'), inp)];
  if(rtForm){
    const nm = h('input', { type:'text', id:'rtNewMap', value:rtForm.map, list:'dl-maps', autocomplete:'off', spellcheck:'false', placeholder:'Mapa (p. ej. Caucasus)', 'aria-label':'Nombre del mapa' });
    const go = () => { if(rtCreate(nm.value)){ rtForm = null; bmPaint(); derived(); } };
    nm.addEventListener('keydown', ev => { if(ev.key === 'Enter') go(); if(ev.key === 'Escape'){ rtForm = null; bmPaint(); } });
    kids.push(h('div', { class:'profrow bmform' }, nm, h('button', { type:'button', class:'btn primary', onclick:go }, 'Crear'),
      h('button', { type:'button', class:'btn', onclick: () => { rtForm = null; bmPaint(); } }, 'Cancelar')));
  }
  kids.push(...(rtFiles.length ? rtFiles.map(rtFileView) : [h('p', { class:'hint', id:'rtNone' }, 'No hay recorridos. Créalos en el juego con Touch Portal (Recorridos → «Añadir keyframe» en la cámara libre) o aquí con «Recorridos de otro mapa…».')]));
  L.replaceChildren(...kids);
}
function rtSection(){
  return sec('bmrecorridos', 'Recorridos de cámara', 'Listas propias de keyframes (aparte de los marcadores), un archivo por mapa. Cada keyframe guarda la posición, la orientación (con alabeo) y el zoom, y los segundos que se tarda en llegar a él desde el anterior: el del primero es el viaje desde donde esté la cámara y, en bucle, también el tramo del último al primero. La cámara pasa por todos con una curva suave, sin pararse; sin bucle arranca y se para suave. En el juego: Touch Portal → Recorridos («Añadir keyframe», «Reproducir», «Parar», «Bucle»…). Mover un eje durante el recorrido lo suelta; con el seguimiento encendido la cámara mira al avión. El mod relee el archivo al guardarlo aquí, también con la misión en marcha.',
    h('div', { id:'rtList' }));
}
