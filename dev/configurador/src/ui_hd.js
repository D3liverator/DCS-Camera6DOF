/* =====================================================================
   Pestaña View.lua / Server.lua → «Límites de la cabeza en cabina» (v0.20.0)
   DCS limita la cabeza en la cabina (TrackIR y el modo cabina del mod) a los limits_6DOF de cada avión. Se amplían con un bloque
   ViewSettings["<nombre interno>"] = { Cockpit = { [1] = { … limits_6DOF = {x = {..}, y = {..}, z = {..}, roll = ..} } }, … }
   en Server.lua (copia de Saved Games o la instalación), copiado del Views.lua del avión (Mods\aircraft\<carpeta>\Views.lua) con el
   nombre interno de su entry.lua (make_flyable("…")). Probado el 12-11 con el F/A-18C (FA-18C_hornet), en Saved Games y en la
   instalación. Hay que reiniciar DCS entero.
   ===================================================================== */
let hdMods = null, hdModsErr = '', hdBusy = false, hdPick = null;
/* v0.23.0: cabinas medidas por el modo cabina del mod (Saved Games\DCS\Config\Camera6DOF_Cabinas.lua; las escribe el mod) */
let hdCab = undefined, hdCabErr = '';
const HD_CABFILE = 'Camera6DOF_Cabinas.lua';
const HD_SIDES = { x:['atras', 'delante'], y:['abajo', 'arriba'], z:['derecha', 'izquierda'] };
async function hdCabLoad(){
  hdCab = null; hdCabErr = '';
  try{
    const t = await (await (await cfgDir.getFileHandle(HD_CABFILE)).getFile()).text();
    const d = parseLua(t);
    hdCab = (d && typeof d === 'object') ? d : {};
  }catch(e){ hdCab = {}; if(e && e.name !== 'NotFoundError') hdCabErr = 'No se pudo leer ' + HD_CABFILE + ': ' + e.message; }
  renderMain();
}
function hdCabOf(name){ const c = hdCab && hdCab[name]; return c && typeof c === 'object' ? c : null; }
/* lo medido de un lado (o null) */
function hdMeas(c, k, i){ const t = c && c.topes; const v = t && t[HD_SIDES[k][i]]; return typeof v === 'number' && Number.isFinite(v) ? v : null; }
function hdMeasText(c){
  const parts = [];
  for(const [k] of HD_AX) for(const i of [0, 1]){ const v = hdMeas(c, k, i); parts.push(HD_SIDES[k][i].replace('atras', 'atrás') + ' ' + (v == null ? '—' : hdF(v))); }
  return parts.join(' · ');
}
/* añade a Server.lua el bloque de un avión medido con la copia de su Views.lua que guardó el mod */
function hdAddMeasured(name){
  const c = hdCabOf(name); if(!c || !c.views) return;
  const r = hdFromViews(c.views);
  if(r.err){ toast('No se puede añadir ' + name + ': ' + r.err); return; }
  const F = VW.Server; if(F.cur == null){ toast('Primero carga Server.lua (conecta la instalación de DCS)'); return; }
  vwUndoable('Server', () => {
    F.cur = hdAddBlock(F.cur, name, r.table);
    if(!r.lim) F.cur = hdSetLimits(F.cur, name, hdDefault(F.cur));
    vwReeval('Server'); F.dirty = true;
    return 'Añadido ' + name + ' a Server.lua: cambia su caja abajo (falta guardar y reiniciar DCS)';
  });
}
const HD_AX = [['x', 'Delante / detrás (x)', 'mín = hacia atrás, máx = hacia delante'], ['y', 'Abajo / arriba (y)', 'mín = hacia abajo, máx = hacia arriba'], ['z', 'Izquierda / derecha (z)', 'mín y máx = a cada lado']];

/* ---------- texto ---------- */
/* fin (índice tras la llave de cierre) de la tabla que empieza en la llave abierta de la posición i del texto enmascarado */
function hdClose(mk, i){
  let d = 0;
  for(let k = i; k < mk.length; k++){ const c = mk[k]; if(c === '{') d++; else if(c === '}'){ d--; if(!d) return k + 1; } }
  return -1;
}
/* bloques ViewSettings["NOMBRE"] = … del texto: { name, start, end, text, editable, lim } (lim = null si no tiene limits_6DOF) */
function hdBlocks(src){
  if(src == null) return [];
  const mk = maskLua(src), out = [];
  const re = /^ViewSettings\s*\[\s*"([^"\r\n]*)"\s*\]\s*=[ \t]*/gm; let m;
  while((m = re.exec(mk))){
    const name = src.slice(m.index, m.index + m[0].length).match(/"([^"]*)"/)[1];
    const rhs = m.index + m[0].length;
    let end = -1, editable = false;
    const ob = mk.indexOf('{', rhs);
    const lineEnd = (() => { const e = mk.indexOf('\n', rhs); return e < 0 ? mk.length : e; })();
    if(ob >= 0 && (ob === rhs || /^[\w.]*\s*\(\s*$/.test(mk.slice(rhs, ob)))){ end = hdClose(mk, ob); if(end > 0 && mk[end] === ')') end++; editable = end > 0; }
    if(end < 0) end = lineEnd;
    const text = src.slice(m.index, end);
    out.push({ name, start:m.index, end, text, editable, lim:editable ? hdLimits(text) : null });
  }
  return out;
}
function hdNum(s){ const v = Number(String(s).trim()); return Number.isFinite(v) ? v : null; }
/* limits_6DOF de un bloque: { x:[a,b], y:[a,b], z:[a,b], roll, s, e } (s / e = posición de la tabla dentro del bloque) */
function hdLimits(text){
  const mk = maskLua(text);
  const i = mk.search(/\blimits_6DOF\s*=\s*\{/); if(i < 0) return null;
  const s = mk.indexOf('{', i), e = hdClose(mk, s); if(e < 0) return null;
  const body = text.slice(s, e), r = { s, e };
  for(const [k] of HD_AX){
    const mm = body.match(new RegExp('\\b' + k + '\\s*=\\s*\\{\\s*([-+.\\deE]+)\\s*,\\s*([-+.\\deE]+)\\s*\\}'));
    const a = mm && hdNum(mm[1]), b = mm && hdNum(mm[2]);
    if(a == null || b == null) return null;
    r[k] = [a, b];
  }
  const ro = body.match(/\broll\s*=\s*([-+.\deE]+)/); r.roll = ro ? hdNum(ro[1]) : null;
  return r;
}
const hdF = v => String(+(+v).toFixed(3));
function hdLimText(l){ return '{x = {' + hdF(l.x[0]) + ', ' + hdF(l.x[1]) + '}, y = {' + hdF(l.y[0]) + ', ' + hdF(l.y[1]) + '}, z = {' + hdF(l.z[0]) + ', ' + hdF(l.z[1]) + '}' + (l.roll != null ? ', roll = ' + hdF(l.roll) : '') + '}'; }
/* cambia los límites del bloque NOMBRE en el texto (o los añade a la primera plaza de la cabina si el bloque no los tiene) */
function hdSetLimits(src, name, l){
  const b = hdBlocks(src).find(x => x.name === name); if(!b || !b.editable) return src;
  let t = b.text;
  if(b.lim){ t = t.slice(0, b.lim.s) + hdLimText(l) + t.slice(b.lim.e); }
  else {
    const mk = maskLua(t), c = mk.search(/\bCockpit\s*=\s*\{/); if(c < 0) return src;
    const j = mk.indexOf('{', mk.indexOf('{', c) + 1); if(j < 0) return src;
    t = t.slice(0, j + 1) + 'limits_6DOF = ' + hdLimText(l) + ', ' + t.slice(j + 1);
  }
  return src.slice(0, b.start) + t + src.slice(b.end);
}
/* tabla ViewSettings = { … } de un Views.lua (texto, o null si no está o usa funciones del archivo, como el Mi-24P) */
function hdFromViews(views){
  const mk = maskLua(views), m = /^ViewSettings\s*=\s*/m.exec(mk); if(!m) return { err:'no tiene «ViewSettings = {…}»' };
  const s = mk.indexOf('{', m.index + m[0].length); if(s < 0 || mk.slice(m.index + m[0].length, s).trim()) return { err:'su ViewSettings no es una tabla escrita en el archivo' };
  const e = hdClose(mk, s); if(e < 0) return { err:'ViewSettings sin cerrar' };
  const body = mk.slice(s, e);
  const calls = [...body.matchAll(/\b([A-Za-z_]\w*)\s*\(/g)].map(x => x[1]);
  if(calls.length) return { err:'su ViewSettings usa funciones del propio archivo (' + [...new Set(calls)].slice(0, 3).join(', ') + '): no se puede copiar a Server.lua (pasa con el Mi-24P)' };
  return { table:views.slice(s, e), lim:hdLimits(views.slice(s, e)) };
}
/* nombres internos de un entry.lua: make_flyable("NOMBRE", …) */
function hdNames(entry){ return [...new Set([...String(entry || '').matchAll(/make_flyable\s*\(\s*['"]([^'"]+)['"]/g)].map(x => x[1]))]; }
/* añade (o sustituye) el bloque del avión al final del texto */
function hdAddBlock(src, name, table){
  const eol = src.includes('\r\n') ? '\r\n' : '\n';
  const ex = hdBlocks(src).find(x => x.name === name);
  const blk = 'ViewSettings["' + name + '"] = ' + table.replace(/\r?\n/g, eol);
  if(ex) return src.slice(0, ex.start) + blk + src.slice(ex.end);
  return src.replace(/\s*$/, '') + eol + eol + '-- [Camera6DOF] limites de la cabeza en cabina (copiado de su Views.lua)' + eol + blk + eol;
}
/* bloques añadidos o cambiados respecto al original */
function hdChanges(kind){
  if(kind !== 'Server') return [];
  const F = VW[kind]; if(F.cur == null) return [];
  const base = new Map(hdBlocks(F.baseText).map(b => [b.name, b.text]));
  return hdBlocks(F.cur).filter(b => base.get(b.name) !== b.text).map(b => ({ name:b.name, added:!base.has(b.name), lim:b.lim, baseLim:base.has(b.name) ? hdLimits(base.get(b.name)) : null }));
}
/* al reconstruir desde el original: conserva los bloques tuyos */
function hdCarry(t, cur, baseText){
  const base = new Map(hdBlocks(baseText).map(b => [b.name, b.text]));
  for(const b of hdBlocks(cur)){
    if(base.get(b.name) === b.text) continue;
    const inT = hdBlocks(t).find(x => x.name === b.name);
    if(inT) t = t.slice(0, inT.start) + b.text + t.slice(inT.end);
    else { const eol = t.includes('\r\n') ? '\r\n' : '\n'; t = t.replace(/\s*$/, '') + eol + eol + b.text + eol; }
  }
  return t;
}
function hdSetText(t){ const F = VW.Server; F.cur = t; vwReeval('Server'); F.dirty = true; renderMain(); }
function hdRevert(name){
  const F = VW.Server, b = hdBlocks(F.cur).find(x => x.name === name); if(!b) return;
  const o = hdBlocks(F.baseText).find(x => x.name === name);
  vwUndoable('Server', () => {
    F.cur = o ? F.cur.slice(0, b.start) + o.text + F.cur.slice(b.end) : (F.cur.slice(0, b.start).replace(/(\r?\n)?-- \[Camera6DOF\] limites[^\r\n]*\r?\n$/, '$1') + F.cur.slice(b.end).replace(/^\r?\n/, ''));
    vwReeval('Server'); F.dirty = true;
    return o ? 'Límites de ' + name + ' al original (falta guardar)' : 'Bloque de ' + name + ' quitado (falta guardar)';
  });
}

/* ---------- aviones de la instalación ---------- */
async function hdScan(){
  if(hdBusy) return; hdBusy = true; hdModsErr = '';
  const list = [];
  try{
    const ac = await (await instDir.getDirectoryHandle('Mods')).getDirectoryHandle('aircraft');
    for await (const [name, hd] of ac.entries()){
      if(hd.kind !== 'directory') continue;
      try{ await hd.getFileHandle('Views.lua'); list.push({ folder:name, dir:hd }); }catch(e){}
    }
    list.sort((a, b) => a.folder.localeCompare(b.folder));
  }catch(e){ hdModsErr = 'No encuentro Mods\\aircraft en la carpeta de instalación.'; }
  hdMods = list; hdBusy = false; renderMain();
}
async function hdLoadFolder(folder){
  const it = (hdMods || []).find(x => x.folder === folder); if(!it) return;
  hdPick = { folder, err:'', names:[], name:'', table:null, lim:null, src:'Mods\\aircraft\\' + folder };
  try{
    const views = await (await (await it.dir.getFileHandle('Views.lua')).getFile()).text();
    let entry = ''; try{ entry = await (await (await it.dir.getFileHandle('entry.lua')).getFile()).text(); }catch(e){}
    hdPickFrom(views, entry);
  }catch(e){ hdPick.err = 'No se pudo leer: ' + e.message; }
  renderMain();
}
function hdPickFrom(views, entry){
  const r = hdFromViews(views);
  if(r.err){ hdPick.err = 'Este avión no se puede añadir: ' + r.err + '.'; return; }
  hdPick.table = r.table; hdPick.lim = r.lim;
  hdPick.names = hdNames(entry); hdPick.name = hdPick.names[0] || '';
  if(!r.lim) hdPick.err = 'Su Views.lua no tiene limits_6DOF: se añadirán al bloque.';
}
async function hdImport(files){
  let views = '', entry = '';
  for(const f of files){ const t = await f.text(); if(/entry\.lua$/i.test(f.name)) entry = t; else views = t; }
  hdPick = { folder:'', err:'', names:[], name:'', table:null, lim:null, src:'archivo importado' };
  if(!views){ hdPick.err = 'Elige el Views.lua del avión (y, si puedes, su entry.lua para el nombre).'; renderMain(); return; }
  hdPickFrom(views, entry); renderMain();
}
function hdAdd(){
  const p = hdPick; if(!p || !p.table) return;
  const name = String(p.name || '').trim();
  if(!name){ toast('Escribe el nombre interno del avión (el de make_flyable en su entry.lua)'); return; }
  const F = VW.Server; if(F.cur == null){ toast('Primero carga Server.lua (conecta la instalación de DCS)'); return; }
  vwUndoable('Server', () => {
    F.cur = hdAddBlock(F.cur, name, p.table);
    if(!p.lim) F.cur = hdSetLimits(F.cur, name, hdDefault(F.cur));
    vwReeval('Server'); F.dirty = true; hdPick = null;
    return 'Añadido ' + name + ' a Server.lua (falta guardar y reiniciar DCS)';
  });
}

/* límites de serie de los bloques que no los llevan: los de default_fighter_player del propio Server.lua (o unos normales) */
function hdDefault(src){
  const i = src ? src.search(/function\s+default_fighter_player\b/) : -1;
  const l = i >= 0 ? hdLimits(src.slice(i, i + 2000)) : null;
  return l ? { x:l.x, y:l.y, z:l.z, roll:l.roll } : { x:[-0.05, 0.45], y:[-0.3, 0.1], z:[-0.22, 0.22], roll:90 };
}
/* ---------- pintura ---------- */
function hdBlockView(b, base){
  const F = VW.Server;
  const l = b.lim || hdDefault(F.cur);
  const set = (k, i) => v => {
    const now = hdBlocks(F.cur).find(x => x.name === b.name), cl = (now && now.lim) || l;   /* lo de ahora (otros campos ya cambiados) */
    const n = { x:cl.x.slice(), y:cl.y.slice(), z:cl.z.slice(), roll:cl.roll };
    if(i == null) n[k] = v; else n[k][i] = v;
    if(now && now.lim && hdLimText(n) === hdLimText(now.lim)) return;
    F.cur = hdSetLimits(F.cur, b.name, n); vwReeval('Server'); F.dirty = true; derived();
  };
  const bl = base && base.lim;
  const orig = (k, i) => bl ? ' (original ' + hdF(i == null ? bl[k] : bl[k][i]) + ')' : '';
  const flds = [];
  const LAB = { x:['x · atrás', 'x · delante'], y:['y · abajo', 'y · arriba'], z:['z · derecha', 'z · izquierda'] };
  const c = hdCabOf(b.name);
  const ml = (k, i) => { const v = hdMeas(c, k, i); return v == null ? '' : ' (medido ' + hdF(v) + ')'; };
  for(const [k] of HD_AX){
    flds.push(bmNum(LAB[k][0] + ml(k, 0), hdF(l[k][0]), 0.01, set(k, 0), { unit:'m', min:-3, max:3 }));
    flds.push(bmNum(LAB[k][1] + ml(k, 1), hdF(l[k][1]), 0.01, set(k, 1), { unit:'m', min:-3, max:3 }));
  }
  flds.push(bmNum('Alabeo', l.roll == null ? '' : hdF(l.roll), 1, set('roll'), { unit:'°', min:0, max:180 }));
  const changed = !base || base.text !== b.text;
  return h('div', { class:'bme hdb' },
    h('div', { class:'bme-h' }, h('span', { class:'bmn', title:'Avión' }, '✈'), h('b', { class:'hdname' }, b.name),
      h('span', { class:'bme-b' }, h('span', { class:'tag' + (changed ? '' : ' ok') }, !base ? 'añadido' : changed ? 'cambiado' : 'original'),
        changed ? h('button', { type:'button', class:'btn sm', onclick: () => hdRevert(b.name) }, base ? 'Volver al original' : 'Quitar') : null)),
    b.lim ? null : h('p', { class:'hint bmsum' }, 'Este bloque no tiene limits_6DOF: usa los de serie de default_fighter_player (los que ves). Si cambias un valor se añaden al bloque.'),
    h('div', { class:'bme-f hdf' }, ...flds),
 c ? h('p', { class:'hint bmsum' }, 'Medido por el modo cabina' + (c.fecha ? ' (' + c.fecha + ')' : '') + ': ' + hdMeasText(c) + '. Lo medido es hasta dónde llegó la cabeza con los límites de entonces; «—» = ese lado no se ha medido.') : null,
    bl ? h('p', { class:'hint bmsum' }, 'Original: x ' + bl.x.map(hdF).join(' / ') + ' · y ' + bl.y.map(hdF).join(' / ') + ' · z ' + bl.z.map(hdF).join(' / ') + (bl.roll != null ? ' · alabeo ' + hdF(bl.roll) : '')) : null);
}
/* v0.23.0: aviones que ha medido el modo cabina y no tienen bloque en Server.lua */
function hdCabCard(n){
  const c = hdCabOf(n);
  const r = c.views ? hdFromViews(c.views) : null;
  const lim = r && !r.err ? r.lim : null;
  return h('div', { class:'bme hdb' },
    h('div', { class:'bme-h' }, h('span', { class:'bmn', title:'Avión' }, '✈'), h('b', { class:'hdname' }, n),
      h('span', { class:'bme-b' }, h('span', { class:'tag ok' }, 'de serie'),
        r && !r.err ? h('button', { type:'button', class:'btn sm', onclick: () => hdAddMeasured(n) }, 'Cambiar su caja (añadir a Server.lua)') : null)),
    h('p', { class:'hint bmsum' }, 'Medido' + (c.fecha ? ' (' + c.fecha + ')' : '') + ': ' + hdMeasText(c) + '.'),
    lim ? h('p', { class:'hint bmsum' }, 'Límites de serie (' + (c.carpeta || 'Views.lua') + '): x ' + lim.x.map(hdF).join(' / ') + ' · y ' + lim.y.map(hdF).join(' / ') + ' · z ' + lim.z.map(hdF).join(' / ') + (lim.roll != null ? ' · alabeo ' + hdF(lim.roll) : '')) : null,
    !c.views ? h('p', { class:'hint bmsum' }, 'El mod no encontró su Views.lua: añádelo con «Añadir un avión» (abajo).') : (r && r.err ? h('p', { class:'hint bmsum' }, 'No se puede copiar su Views.lua: ' + r.err + '.') : null));
}
function hdCabSection(inServer){
  const kids = [h('h3', { class:'hdh' }, 'Cabinas medidas por el modo cabina')];
  if(!cfgDir){ kids.push(h('p', { class:'hint' }, 'Abre la carpeta Config (arriba, con la configuración) para ver las cabinas que ha medido el mod.')); return h('div', { class:'hdadd' }, ...kids); }
  if(hdCab === undefined){ setTimeout(hdCabLoad, 0); kids.push(h('p', { class:'hint' }, 'Leyendo ' + HD_CABFILE + '…')); return h('div', { class:'hdadd' }, ...kids); }
  if(hdCabErr) kids.push(note('warn', 'warn', hdCabErr));
  const names = Object.keys(hdCab || {}).filter(n => hdCabOf(n)).sort((a, b) => a.localeCompare(b));
  if(!names.length){ kids.push(h('p', { class:'hint' }, 'Todavía no hay ninguna: cada vez que usas el modo cabina en un avión, el mod guarda su caja en Config\\' + HD_CABFILE + '.')); }
  for(const n of names){
    const c = hdCabOf(n);
    if(inServer.has(n)){ kids.push(h('p', { class:'hint' }, h('b', {}, n), ': su caja está arriba (Server.lua).')); continue; }
    kids.push(hdCabCard(n));
  }
  kids.push(h('div', { class:'btnrow' }, h('button', { type:'button', class:'btn sm', onclick: () => { hdCab = undefined; renderMain(); } }, 'Volver a leer ' + HD_CABFILE)));
  return h('div', { class:'hdadd' }, ...kids);
}
function hdAddKids(){
  const add = [h('h3', { class:'hdh' }, 'Añadir un avión')];
  if(!instDir) add.push(h('p', { class:'hint' }, 'Conecta la instalación de DCS para elegir el avión de Mods\\aircraft.'));
  else if(hdMods === null){ add.push(h('p', { class:'hint' }, hdBusy ? 'Buscando aviones…' : '')); if(!hdBusy) setTimeout(hdScan, 0); }
  else if(hdModsErr) add.push(note('warn', 'warn', hdModsErr));
  else {
    const sel = h('select', { id:'hdFolder', 'aria-label':'Avión de la instalación' }, h('option', { value:'' }, 'Elige un avión de Mods\\aircraft (' + hdMods.length + ')…'), ...hdMods.map(x => h('option', { value:x.folder }, x.folder)));
    if(hdPick && hdPick.folder) sel.value = hdPick.folder;
    sel.addEventListener('change', () => { if(sel.value) hdLoadFolder(sel.value); });
    add.push(h('div', { class:'profrow bmform' }, sel));
  }
  const inp = h('input', { type:'file', accept:'.lua', multiple:true, hidden:true, id:'hdFiles' });
  inp.addEventListener('change', async ev => { const fs = [...ev.target.files]; ev.target.value = ''; if(fs.length) await hdImport(fs); });
  add.push(h('div', { class:'btnrow' }, h('button', { type:'button', class:'btn sm', onclick: () => inp.click() }, svg('open'), 'Avión de la comunidad: elegir su Views.lua (y entry.lua)…'), inp),
    h('p', { class:'hint' }, 'Los aviones de la comunidad están en Saved Games\\DCS\\Mods\\aircraft\\<avión>: elige a la vez su Views.lua y su entry.lua.'));
  if(hdPick){
    const p = hdPick;
    if(p.err) add.push(note(p.table ? '' : 'warn', p.table ? 'info' : 'warn', p.err));
    if(p.table){
      const nm = h('input', { type:'text', id:'hdName', value:p.name, list:'dl-hdnames', autocomplete:'off', spellcheck:'false', 'aria-label':'Nombre interno del avión' });
      nm.addEventListener('input', () => { p.name = nm.value; });
      add.push(h('p', { class:'hint' }, 'De ' + p.src + (p.lim ? ' · límites de serie: x ' + p.lim.x.map(hdF).join(' / ') + ', y ' + p.lim.y.map(hdF).join(' / ') + ', z ' + p.lim.z.map(hdF).join(' / ') : '') + '. Nombre interno (el del editor de misiones; sale de make_flyable en su entry.lua' + (p.names.length ? '' : ', que no se ha encontrado: escríbelo') + '):'),
        h('datalist', { id:'dl-hdnames' }, p.names.map(v => h('option', { value:v }))),
        h('div', { class:'profrow bmform' }, nm, h('button', { type:'button', class:'btn primary', id:'hdAdd', onclick:hdAdd }, 'Añadir a Server.lua'), h('button', { type:'button', class:'btn', onclick: () => { hdPick = null; renderMain(); } }, 'Cancelar')));
    }
  }
  return add;
}
function hdSection(){
  const F = VW.Server;
  const kids = [];
  if(F.cur == null){ kids.push(note('warn', 'info', 'Conecta la instalación de DCS (arriba) para cargar Server.lua.')); }
  else {
    const base = new Map(hdBlocks(F.baseText).map(b => [b.name, b]));
    const blocks = hdBlocks(F.cur).filter(b => b.editable);
    kids.push(note('', 'info', h('b', {}, 'Cómo funciona. '), 'El modo cabina del mod mide la caja de cada avión que usas y la guarda (abajo, «Cabinas medidas»). DCS no deja que la cabeza salga de una caja en la cabina (con TrackIR y con el modo cabina del mod). Esa caja son los «limits_6DOF» de cada avión, en metros respecto a la posición normal de la cabeza (los negativos: atrás, abajo y a la derecha). Para ampliarla, el avión tiene que tener aquí su bloque (se copia de su Views.lua) con los límites que quieras. Se aplica al ', h('b', {}, 'reiniciar DCS entero'), '. Probado con el F/A-18C, en Saved Games y en la instalación. Con límites grandes la cabeza puede atravesar el asiento o el fuselaje: ajústalos a ojo; el modo cabina del mod mide solo los topes nuevos.'));
    if(blocks.length) kids.push(...blocks.map(b => hdBlockView(b, base.get(b.name))));
    else kids.push(h('p', { class:'hint' }, 'Server.lua no tiene todavía ningún bloque de avión.'));
    kids.push(hdCabSection(new Set(blocks.map(b => b.name))));
    kids.push(h('div', { class:'hdadd' }, ...hdAddKids()));
  }
  return h('section', { class:'sec', id:'sec-cabeza', 'aria-labelledby':'h-cabeza' },
    h('div', { class:'sec-h' }, h('h2', { id:'h-cabeza' }, 'Límites de la cabeza en cabina'),
      h('p', {}, 'Hasta dónde deja DCS mover la cabeza en la cabina de cada avión (TrackIR y el modo cabina de Camera6DOF). Se guarda con el resto de Server.lua (botones de abajo) y vale al reiniciar DCS.')),
    ...kids);
}
