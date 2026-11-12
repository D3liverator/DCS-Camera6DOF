/* =====================================================================
   Pestaña «Marcadores»: editor de los archivos de marcadores de cámara
     Saved Games\DCS\Config\View\Bookmarks\terrains\CameraBookmarks<Mapa>.lua  = cámara libre F11 (formato nativo de DCS)
     Saved Games\DCS\Config\View\Bookmarks\CameraObject\<Unidad>.lua          = Object local camera (formato nativo de DCS)
   edge_pos = "-camera x y z -cameradir dx dy dz": posición en KILÓMETROS (F11: x norte, y altitud, z este; Object local
   camera: x delante, y arriba, z derecha respecto al objeto) y dirección (vector). Aquí se muestran en metros y grados.
   Los cambios quedan pendientes hasta «Guardar» (carpeta conectada) o se descargan (sin carpeta).
   ===================================================================== */
let bmGroups = null, bmLoading = false, bmErr = '', bmForm = null;
const BM = {
  hdr:'Marcadores de camara. Escrito por Camera6DOF (Deliverator).',
  noFS:'Este navegador no permite acceder a carpetas (usa Chrome o Edge para guardar directamente). Puedes importar archivos, editarlos y descargarlos.',
  needDir:'Conecta la carpeta Saved Games\\DCS\\Config (botón de arriba) para ver y guardar directamente los marcadores de DCS. Sin carpeta puedes importar archivos, crear otros nuevos y descargarlos.',
  noneFree:'No hay marcadores de cámara libre. Guárdalos en el juego con el botón «guardar», o crea un archivo para un mapa con «Nuevo archivo».',
  noneObj:'No hay cámaras onboard (marcadores de avión).',
  readErr:'No se pudieron leer los marcadores: ', writeErr:'Error con los marcadores: ',
  kindFree:'Mapa ', kindObj:'Unidad ', cnt:' marcador(es)'
};
const BM_MAPS = ['Caucasus','PersianGulf','Syria','MarianaIslands','MarianaIslandsWWII','Nevada','Normandy','TheChannel','SinaiMap','Falklands','Kola','Afghanistan','Iraq','GermanyCW'];
const BM_SUB = { free:'terrains', obj:'CameraObject' };

/* ---------- lectura y escritura del formato ---------- */
function bmParse(text){
  const out = []; const re = /\[\s*(\d+)\s*\]\s*=\s*\{([^{}]*)\}/g; let m;
  while((m = re.exec(text))){
    const fields = []; const fre = /\[\s*"([^"]+)"\s*\]\s*=\s*("(?:[^"\\]|\\.)*"|-?[\d.]+(?:[eE][-+]?\d+)?|true|false)/g; let f;
    while((f = fre.exec(m[2]))) fields.push([f[1], f[2][0] === '"' ? f[2].slice(1, -1).replace(/\\(.)/g, '$1') : f[2] === 'true' ? true : f[2] === 'false' ? false : Number(f[2])]);
    out.push({ idx:+m[1], fields });
  }
  out.sort((a, b) => a.idx - b.idx);
  return out.map(bmEntry);
}
const bmFld = (fields, k) => { const f = fields.find(x => x[0] === k); return f ? f[1] : undefined; };
function bmParseEdge(s){
  if(typeof s !== 'string') return null;
  const m = s.match(/-camera\s+(\S+)\s+(\S+)\s+(\S+)\s+-cameradir\s+(\S+)\s+(\S+)\s+(\S+)/);
  if(!m) return null;
  const v = m.slice(1, 7).map(x => Number(String(x).replace(',', '.')));
  if(!v.every(Number.isFinite)) return null;
  const d = v.slice(3), n = Math.hypot(...d);
  if(!(n > 1e-9)) return null;
  return { pos:v.slice(0, 3), dir:d };
}
function bmEntry(raw){
  const fields = raw.fields;
  const ep = bmParseEdge(bmFld(fields, 'edge_pos'));
  const fov = bmFld(fields, 'fov');
  return { fields, name:String(bmFld(fields, 'name') ?? ''), pos:ep ? ep.pos : null, dir:ep ? ep.dir : null,
    fov:typeof fov === 'number' && Number.isFinite(fov) ? fov : undefined,
    legacy:!ep && bmFld(fields, 'c6d_pos') !== undefined, bad:!ep && bmFld(fields, 'c6d_pos') === undefined };
}
const bmF6 = v => (Math.abs(v) < 5e-7 ? 0 : v).toFixed(6);
const bmEdge = e => e.pos && e.dir ? '-camera ' + e.pos.map(bmF6).join(' ') + ' -cameradir ' + e.dir.map(bmF6).join(' ') : '';
function bmSerialize(entries){
  const q = v => typeof v === 'string' ? '"' + v.replace(/[\r\n]/g, ' ').replace(/[\\"]/g, '\\$&') + '"' : String(v);
  return '-- ' + BM.hdr + '\r\nCameraBookmarks = {\r\n' + entries.map((e, i) => {
    let fl = e.fields.map(([k, v]) => [k, v]);
    const put = (k, v) => { const j = fl.findIndex(x => x[0] === k); if(v === undefined){ if(j >= 0) fl.splice(j, 1); } else if(j >= 0) fl[j][1] = v; else fl.push([k, v]); };
    if(!e.legacy && e.pos){ put('edge_pos', bmEdge(e)); put('name', e.name); put('fov', e.fov === undefined ? undefined : +(+e.fov).toFixed(2)); }
    else put('name', e.name);
    return '    [' + (i + 1) + '] = {\r\n' + fl.map(([k, v]) => '        ["' + k + '"] = ' + q(v) + ',\r\n').join('') + '    }' + (i < entries.length - 1 ? ',' : '') + '\r\n';
  }).join('') + '}\r\n';
}
/* rumbo (desde x hacia z: en F11, desde el norte hacia el este) y cabeceo en grados <-> vector de dirección */
const bmD = 180 / Math.PI;
function bmAngles(d){ const n = Math.hypot(...d); let hd = Math.atan2(d[2], d[0]) * bmD; if(hd < 0) hd += 360; return { hd, pt:Math.asin(Math.max(-1, Math.min(1, d[1] / n))) * bmD }; }
function bmDir(hd, pt){ const a = hd / bmD, b = pt / bmD; return [Math.cos(b) * Math.cos(a), Math.sin(b), Math.cos(b) * Math.sin(a)]; }
const bmKey = (kind, name) => kind + ':' + name.toLowerCase();
const bmSafe = s => String(s || '').trim().replace(/[^\w\-.]/g, '_') || '_';
function bmFileOf(kind, label){ return kind === 'free' ? 'CameraBookmarks' + bmSafe(label) + '.lua' : bmSafe(label) + '.lua'; }
function bmLabelOf(kind, file){
  if(kind === 'obj') return file.replace(/\.lua$/i, '');
  const m = file.match(/^CameraBookmarks(.+)\.lua$/i) || file.match(/^Camera6DOF_(.+)\.lua$/i);
  return (m ? m[1] : file).replace(/_/g, ' ');
}
function bmGuessKind(file){ return /^CameraBookmarks.+\.lua$/i.test(file) || /^Camera6DOF_.+\.lua$/i.test(file) ? 'free' : 'obj'; }
function bmNewGroup(kind, name, text, dir){
  return { kind, name, label:bmLabelOf(kind, name), dir:dir || null, text:text == null ? null : text, entries:text ? bmParse(text) : [], dirty:false, isNew:text == null, legacyFile:/^Camera6DOF_/i.test(name) };
}
const bmDirty = () => !!(bmGroups && bmGroups.some(g => g.dirty)) || (typeof rtDirty === 'function' && rtDirty());

/* ---------- carpeta ---------- */
async function bmReadText(fh){ return await (await fh.getFile()).text(); }
async function bmWriteText(dir, name, text){
  const hd = await dir.getFileHandle(name, { create:true });
  const w = await hd.createWritable(); await w.write(text); await w.close();
}
async function bmScan(){
  bmErr = '';
  const old = bmGroups || [], found = [];
  if(cfgDir){
    let root = null;
    try{ root = await (await cfgDir.getDirectoryHandle('View')).getDirectoryHandle('Bookmarks'); }catch(e){ root = null; }
    const add = async (sub, kind, rx) => {
      let d; try{ d = await root.getDirectoryHandle(sub); }catch(e){ return; }
      const names = [];
      for await (const [name, hd] of d.entries()) if(hd.kind === 'file' && rx.test(name)) names.push(name);
      names.sort((a, b) => a.localeCompare(b));
      for(const name of names){
        try{ found.push(bmNewGroup(kind, name, await bmReadText(await d.getFileHandle(name)), d)); }
        catch(e){ bmErr = BM.readErr + name + ' (' + e.message + ')'; }
      }
    };
    await rtScan(root);                      /* v0.18.0: recorridos (Bookmarks\Camera6DOF_Recorridos_<Mapa>.lua) */
    if(root){
      await add('terrains', 'free', /^CameraBookmarks(.+)\.lua$/i);
      await add('terrains', 'free', /^Camera6DOF_(.+)\.lua$/i);
      await add('CameraObject', 'obj', /^(.+)\.lua$/i);
    }
  }
  /* lo que se está editando (o aún no está en la carpeta) se conserva */
  const out = found.map(g => { const o = old.find(x => x.dirty && bmKey(x.kind, x.name) === bmKey(g.kind, g.name)); if(o){ o.dir = g.dir; o.text = g.text; o.isNew = false; return o; } return g; });
  for(const o of old) if((o.dirty || o.isNew) && !out.includes(o)){ o.dir = null; o.isNew = true; out.push(o); }
  bmGroups = out;
}
async function bmRefresh(){
  if(bmLoading) return; bmLoading = true;
  try{ await bmScan(); }catch(e){ bmErr = BM.readErr + e.message; }
  bmLoading = false; bmPaint(); derived();
}
function bmOnFolder(){ if(ui.tab === 'bm' || bmGroups) bmRefresh(); }
function paintBookmarks(){ /* compatibilidad: el resumen de la pestaña del mod */ const n = $('#bmModInfo'); if(n) n.replaceChildren(bmModInfo()); }

async function bmSave(g, quiet){
  try{
    const text = bmSerialize(g.entries);
    if(cfgDir && hasFS){
      const root = await (await cfgDir.getDirectoryHandle('View', { create:true })).getDirectoryHandle('Bookmarks', { create:true });
      const d = g.dir || await root.getDirectoryHandle(BM_SUB[g.kind], { create:true });
      let prev = null; try{ prev = await bmReadText(await d.getFileHandle(g.name)); }catch(e){ prev = null; }
      if(prev != null && !/Camera6DOF/.test(prev) && !g.backedUp){          /* copia de seguridad (una vez) de un archivo que no era nuestro */
        try{ await d.getFileHandle(g.name + '.c6d_backup'); }catch(e){ await bmWriteText(d, g.name + '.c6d_backup', prev); }
        g.backedUp = true;
      }
      await bmWriteText(d, g.name, text);
      Object.assign(g, { dir:d, text, dirty:false, isNew:false });
      if(!quiet) toast('Guardado: ' + BM_SUB[g.kind] + '\\' + g.name);
    } else {
      triggerDownload(text, g.name);
      Object.assign(g, { text, dirty:false });
      if(!quiet) toast('Descargado ' + g.name + '. Cópialo a Saved Games\\DCS\\Config\\View\\Bookmarks\\' + BM_SUB[g.kind] + '\\');
    }
  }catch(e){ bmErr = BM.writeErr + e.message; }
  bmPaint(); derived();
}
async function bmSaveAll(){
  const list = (bmGroups || []).filter(g => g.dirty);
  const rl = rtFiles.filter(f => f.dirty);
  if(!list.length && !rl.length){ toast('No hay cambios en los marcadores ni en los recorridos'); return; }
  for(const g of list) await bmSave(g, true);
  for(const f of rl) await rtSave(f, true);
  list.push(...rl);
  if(!bmErr) toast(cfgDir && hasFS ? list.length + ' archivo(s) de marcadores guardado(s)' : list.length + ' archivo(s) descargado(s): cópialos a Saved Games\\DCS\\Config\\View\\Bookmarks');
}
function bmExport(g){ triggerDownload(bmSerialize(g.entries), g.name); toast('Exportado ' + g.name); }
async function bmExportAll(){
  const list = bmGroups || []; if(!list.length){ toast('No hay marcadores que exportar'); return; }
  for(const g of list){ triggerDownload(bmSerialize(g.entries), g.name); await new Promise(r => setTimeout(r, 250)); }
  toast(list.length + ' archivo(s) exportado(s)');
}
function bmDiscard(g){
  if(g.isNew && g.text == null){ bmGroups = bmGroups.filter(x => x !== g); }
  else { g.entries = bmParse(g.text || ''); g.dirty = false; }
  bmPaint(); derived(); toast('Cambios descartados');
}
async function bmImport(files){
  if(!bmGroups) bmGroups = [];
  for(const f of files){
    const text = await f.text();
    if(!/CameraBookmarks\s*=/.test(text)){ toast(f.name + ': no es un archivo de marcadores de DCS (CameraBookmarks = {…})'); continue; }
    const kind = bmGuessKind(f.name);
    const ents = bmParse(text);
    const ex = bmGroups.find(g => bmKey(g.kind, g.name) === bmKey(kind, f.name));
    if(ex){ ex.entries.push(...ents); ex.dirty = true; toast(ents.length + ' marcador(es) añadido(s) a ' + ex.label + ' (sin guardar)'); }
    else { const g = bmNewGroup(kind, f.name, null, null); g.entries = ents; g.dirty = true; bmGroups.push(g); toast(f.name + ' importado (' + ents.length + ' marcador(es), sin guardar)'); }
  }
  bmPaint(); derived();
}
function bmCreate(kind, label){
  label = String(label || '').trim();
  if(!label){ toast(kind === 'free' ? 'Escribe el nombre del mapa' : 'Escribe el tipo de unidad'); return false; }
  if(!bmGroups) bmGroups = [];
  const name = bmFileOf(kind, label);
  const ex = bmGroups.find(g => bmKey(g.kind, g.name) === bmKey(kind, name));
  if(ex){ toast('Ese archivo ya existe: ' + ex.label); return true; }
  const g = bmNewGroup(kind, name, null, null); g.label = label; g.dirty = true;
  g.entries.push(bmBlank(g));
  bmGroups.push(g);
  return true;
}

/* ---------- edición ---------- */
function bmBlank(g){
  const last = g.entries.filter(e => e.pos).slice(-1)[0];
  const n = g.entries.length + 1;
  if(last) return { fields:[['edge_pos', ''], ['name', ''], ['fov', 0]], name:'Marcador ' + n, pos:last.pos.slice(), dir:last.dir.slice(), fov:last.fov ?? 60, legacy:false, bad:false };
  return { fields:[['edge_pos', ''], ['name', ''], ['fov', 0]], name:'Marcador ' + n, pos:g.kind === 'free' ? [0, 1, 0] : [-0.03, 0.005, 0], dir:[1, 0, 0], fov:60, legacy:false, bad:false };
}
function bmTouch(g){ g.dirty = true; bmMarks(); derived(); }
function bmMove(g, i, d){ const j = i + d; if(j < 0 || j >= g.entries.length) return; const t = g.entries[i]; g.entries[i] = g.entries[j]; g.entries[j] = t; g.dirty = true; bmPaint(); derived(); }
function bmDup(g, i){ const e = g.entries[i]; const c = { ...e, fields:e.fields.map(x => x.slice()), pos:e.pos && e.pos.slice(), dir:e.dir && e.dir.slice(), name:e.name + ' (copia)' }; g.entries.splice(i + 1, 0, c); g.dirty = true; bmPaint(); derived(); }
function bmDel(g, i){
  const e = g.entries[i], wasDirty = g.dirty;
  g.entries.splice(i, 1); g.dirty = true; bmPaint(); derived();
  toast('Marcador «' + (e.name || '#' + (i + 1)) + '» quitado (sin guardar)', { label:'Deshacer', fn: () => { g.entries.splice(i, 0, e); g.dirty = wasDirty || g.dirty; bmPaint(); derived(); } });
}
function bmAdd(g){ g.entries.push(bmBlank(g)); g.dirty = true; bmPaint(); derived(); const r = $$('#bm-' + bmGroups.indexOf(g) + ' .bme'); const l = r[r.length - 1]; if(l){ const i = $('input', l); if(i){ i.focus(); i.select(); } } }

/* ---------- pintura ---------- */
let bmMarkFns = [];
function bmMarks(){ bmMarkFns.forEach(f => f()); }
function bmNum(label, val, step, onSet, o){
  o = o || {};
  const id = uid('bmf');
  const inp = h('input', { type:'number', id, step:step, value:val, inputmode:'decimal', min:o.min, max:o.max, class:'bmnum' });
  inp.addEventListener('change', () => {
    const v = Number(String(inp.value).replace(',', '.'));
    const ok = inp.value !== '' && Number.isFinite(v) && (o.min == null || v >= o.min) && (o.max == null || v <= o.max);
    inp.setAttribute('aria-invalid', String(!ok));
    if(ok) onSet(v);
  });
  return h('div', { class:'bmfld' }, h('label', { for:id }, label, o.unit ? h('span', { class:'u' }, ' ' + o.unit) : null), inp);
}
function bmEntryView(g, gi, e, i){
  const free = g.kind === 'free';
  const r = (v, d) => String(+(+v).toFixed(d));
  const nm = h('input', { type:'text', value:e.name, 'aria-label':'Nombre del marcador ' + (i + 1), autocomplete:'off', spellcheck:'false', class:'bmname' });
  nm.addEventListener('input', () => { if(e.name === nm.value) return; e.name = nm.value; bmTouch(g); });
  const B = (t, tip, fn, cls, dis) => h('button', { type:'button', class:'btn sm' + (cls ? ' ' + cls : ''), title:tip, 'aria-label':tip + ' ' + (i + 1), disabled:dis, onclick:fn }, t);
  const head = h('div', { class:'bme-h' },
    h('span', { class:'bmn', title:free ? 'Número para «Ir a marcador N» (Touch Portal)' : 'Posición en la lista' }, String(i + 1)), nm,
    h('span', { class:'bme-b' },
      B('↑', 'Subir', () => bmMove(g, i, -1), '', i === 0), B('↓', 'Bajar', () => bmMove(g, i, 1), '', i === g.entries.length - 1),
      B('Duplicar', 'Duplicar el marcador', () => bmDup(g, i)),
      e.pos ? B('Copiar', 'Copiar la posición al portapapeles (formato de DCS)', async () => { try{ await navigator.clipboard.writeText(bmEdge(e)); toast('Posición copiada'); }catch(err){ toast('No se pudo copiar: ' + err.message); } }) : null,
      B('Quitar', 'Quitar el marcador', () => bmDel(g, i), 'danger bmdel')));
  if(!e.pos){
    return h('div', { class:'bme' }, head, h('p', { class:'hint bmsum' }, e.legacy
      ? 'Formato antiguo de Camera6DOF (metros): el mod lo convierte solo al formato de DCS la primera vez que lo usa en el juego. Aquí solo se puede renombrar.'
      : 'Sin posición válida (edge_pos): se conserva tal cual.'));
  }
  const edge = h('input', { type:'text', value:bmEdge(e), class:'bmedge', autocomplete:'off', spellcheck:'false', 'aria-label':'Posición en formato de DCS del marcador ' + (i + 1) });
  const ang = bmAngles(e.dir);
  /* solo si cambia de verdad: al repintar tras guardar, el campo con el foco lanza «change» con el mismo valor */
  const P = k => v => { if(Math.abs(e.pos[k] * 1000 - v) < 1e-6) return; e.pos[k] = v / 1000; edge.value = bmEdge(e); edge.removeAttribute('aria-invalid'); bmTouch(g); };
  const A = k => v => { const a = bmAngles(e.dir); if(Math.abs(a[k] - v) < 1e-6) return; a[k] = v; e.dir = bmDir(a.hd, a.pt); edge.value = bmEdge(e); bmTouch(g); };
  const flds = h('div', { class:'bme-f' },
    bmNum(free ? 'X (norte)' : 'Delante', r(e.pos[0] * 1000, 2), 'any', P(0), { unit:'m' }),
    bmNum(free ? 'Altitud' : 'Arriba', r(e.pos[1] * 1000, 2), 'any', P(1), { unit:'m' }),
    bmNum(free ? 'Z (este)' : 'Derecha', r(e.pos[2] * 1000, 2), 'any', P(2), { unit:'m' }),
    bmNum(free ? 'Rumbo' : 'Rumbo (rel.)', r(ang.hd, 2), 'any', A('hd'), { unit:'°', min:-360, max:360 }),
    bmNum('Cabeceo', r(ang.pt, 2), 'any', A('pt'), { unit:'°', min:-90, max:90 }),
    bmNum('FOV', e.fov === undefined ? '' : r(e.fov, 2), 'any', v => { if(e.fov === v) return; e.fov = v; edge.value = bmEdge(e); bmTouch(g); }, { unit:'°', min:1, max:170 }));
  edge.addEventListener('change', () => {
    const p = bmParseEdge(edge.value);
    edge.setAttribute('aria-invalid', String(!p));
    if(!p){ toast('Formato: -camera x y z -cameradir dx dy dz (posición en km)'); return; }
    if(bmEdge({ pos:p.pos, dir:p.dir }) === bmEdge(e)) return;
    e.pos = p.pos; e.dir = p.dir; g.dirty = true; bmPaint(); derived();
  });
  const paste = h('button', { type:'button', class:'btn sm', title:'Pegar una posición copiada de DCS', onclick: async () => {
    try{ const t = await navigator.clipboard.readText(); edge.value = t.trim(); edge.dispatchEvent(new Event('change')); }catch(err){ edge.focus(); edge.select(); toast('Pega la posición en el campo con Ctrl+V'); } } }, 'Pegar');
  return h('div', { class:'bme' }, head, flds,
    h('div', { class:'bme-t' }, h('span', { class:'lbl' }, 'Formato DCS (km)'), edge, paste));
}
function bmGroupView(g){
  const gi = bmGroups.indexOf(g);
  const tag = h('span', { class:'tag ok' }, g.entries.length + BM.cnt);
  const dirtyTag = h('span', { class:'tag', hidden:!g.dirty }, g.isNew ? 'nuevo, sin guardar' : 'sin guardar');
  bmMarkFns.push(() => { dirtyTag.hidden = !g.dirty; dirtyTag.textContent = g.isNew ? 'nuevo, sin guardar' : 'sin guardar'; card.classList.toggle('dirty', g.dirty); sv.disabled = !g.dirty; ds.disabled = !g.dirty; });
  const canDisk = cfgDir && hasFS;
  const sv = h('button', { type:'button', class:'btn sm primary', disabled:!g.dirty, onclick: () => bmSave(g) }, svg('save'), canDisk ? 'Guardar' : 'Guardar (descargar)');
  const ds = h('button', { type:'button', class:'btn sm', disabled:!g.dirty, onclick: () => bmDiscard(g) }, 'Descartar cambios');
  const card = h('div', { class:'bmgrp grp' + (g.dirty ? ' dirty' : ''), id:'bm-' + gi },
    h('div', { class:'sub' }, h('h3', {}, (g.kind === 'free' ? BM.kindFree : BM.kindObj) + g.label), h('span', { class:'bmtags' }, dirtyTag, tag)),
    h('p', { class:'hint bmfile' }, BM_SUB[g.kind] + '\\' + g.name + (g.legacyFile ? ' · formato antiguo' : '')),
    g.entries.length ? g.entries.map((e, i) => bmEntryView(g, gi, e, i)) : h('p', { class:'hint' }, 'Sin marcadores. Al guardar queda la lista vacía.'),
    h('div', { class:'btnrow bmbar' },
      h('button', { type:'button', class:'btn sm', onclick: () => bmAdd(g) }, '+ Añadir marcador'), sv, ds,
      h('button', { type:'button', class:'btn sm', onclick: () => bmExport(g) }, svg('down'), 'Exportar')));
  return card;
}
function bmFiles(){
  const kids = [];
  if(!hasFS) kids.push(note('warn', 'info', BM.noFS));
  else if(!cfgDir) kids.push(note('warn', 'info', h('div', {}, BM.needDir), h('div', { class:'btnrow' }, h('button', { type:'button', class:'btn primary', onclick:pfConnect }, svg('folder'), pfNeedsPerm ? 'Reconectar carpeta (permiso)…' : 'Conectar carpeta Config…'))));
  else kids.push(h('p', { class:'hint' }, 'Carpeta: ' + cfgDir.name + '\\View\\Bookmarks · ' + (bmGroups ? bmGroups.length : 0) + ' archivo(s).'));
  if(bmErr) kids.push(note('err', 'warn', bmErr));
  const inp = h('input', { type:'file', accept:'.lua,text/plain', multiple:true, hidden:true, id:'bmFileIn' });
  inp.addEventListener('change', async ev => { const fs = [...ev.target.files]; ev.target.value = ''; if(fs.length) await bmImport(fs); });
  kids.push(h('div', { class:'btnrow' },
    cfgDir ? h('button', { type:'button', class:'btn sm', id:'bmRefresh', onclick:bmRefresh }, 'Actualizar lista') : null,
    h('button', { type:'button', class:'btn sm', id:'bmNew', onclick: () => { bmForm = bmForm ? null : { kind:'free', label:'' }; bmPaint(); const f = $('#bmNewName'); if(f) f.focus(); } }, '+ Nuevo archivo (mapa o unidad)…'),
    h('button', { type:'button', class:'btn sm', id:'bmImport', onclick: () => inp.click() }, svg('open'), 'Importar archivo…'),
    h('button', { type:'button', class:'btn sm', id:'bmExportAll', onclick:bmExportAll }, svg('down'), 'Exportar todos'), inp));
  if(bmForm){
    const kindSel = h('select', { id:'bmNewKind', 'aria-label':'Tipo de archivo' }, h('option', { value:'free' }, 'Cámara libre (F11): un mapa'), h('option', { value:'obj' }, 'Onboard (cámaras del avión): un tipo de unidad'));
    kindSel.value = bmForm.kind;
    const nm = h('input', { type:'text', id:'bmNewName', value:bmForm.label, list:bmForm.kind === 'free' ? 'dl-maps' : null, autocomplete:'off', spellcheck:'false', placeholder:bmForm.kind === 'free' ? 'Mapa (p. ej. Caucasus)' : 'Unidad (p. ej. F-16C_50)', 'aria-label':'Nombre del mapa o de la unidad' });
    kindSel.addEventListener('change', () => { bmForm.kind = kindSel.value; bmForm.label = nm.value; bmPaint(); $('#bmNewName').focus(); });
    const go = () => { if(bmCreate(kindSel.value, nm.value)){ bmForm = null; bmPaint(); derived(); } };
    nm.addEventListener('keydown', ev => { if(ev.key === 'Enter') go(); if(ev.key === 'Escape'){ bmForm = null; bmPaint(); } });
    kids.push(h('div', { class:'profrow bmform' }, kindSel, nm,
      h('button', { type:'button', class:'btn primary', id:'bmNewOk', onclick:go }, 'Crear'),
      h('button', { type:'button', class:'btn', onclick: () => { bmForm = null; bmPaint(); } }, 'Cancelar')),
      h('p', { class:'hint' }, bmForm.kind === 'free'
        ? 'El nombre del mapa tal como lo llama DCS (Caucasus, PersianGulf, Syria, MarianaIslands, Nevada, Normandy, TheChannel, SinaiMap, Falklands, Kola, Afghanistan, Iraq, GermanyCW…). Es el que sale en el nombre de los archivos CameraBookmarks<Mapa>.lua.'
        : 'El tipo de unidad tal como lo llama DCS (el nombre del archivo en CameraObject, p. ej. F-16C_50 o FA-18C_hornet).'));
  }
  return kids;
}
let bmPainting = false, bmAgain = false;
function bmPaint(){
  if(ui.tab !== 'bm') return;
  /* al quitar un campo con el foco, el navegador lanza su «change» (y este repintaría dentro del repintado) */
  if(bmPainting){ bmAgain = true; return; }
  bmPainting = true;
  try{ bmPaint1(); }finally{ bmPainting = false; }
  if(bmAgain){ bmAgain = false; setTimeout(bmPaint, 0); }
}
function bmPaint1(){
  bmMarkFns = [];
  const F = $('#bmFiles'), L = $('#bmFree'), O = $('#bmObj');
  if(!F) return;
  F.replaceChildren(...bmFiles());
  if(bmGroups === null){
    if(cfgDir){ L.replaceChildren(h('p', { class:'hint' }, '…')); O.replaceChildren(); bmRefresh(); return; }
    bmGroups = [];
  }
  const fr = bmGroups.filter(g => g.kind === 'free'), ob = bmGroups.filter(g => g.kind === 'obj');
  L.replaceChildren(...(fr.length ? fr.map(bmGroupView) : [h('p', { class:'hint', id:'bmNone' }, BM.noneFree)]));
  rtPaint();
  O.replaceChildren(...(ob.length ? ob.map(bmGroupView) : [h('p', { class:'hint' }, BM.noneObj)]));
}
function renderBm(){
  return [
    sec('bmarchivos', 'Editor de marcadores de cámara', 'Los marcadores de la cámara libre (F11, un archivo por mapa) y las cámaras onboard de la vista de avión (un archivo por tipo de unidad, los mismos que la vista de objeto de DCS), en el formato nativo de DCS. Edita nombres, coordenadas, orientación y zoom, cambia el orden (el número es el de «Ir a marcador N» en Touch Portal), añade marcadores y mapas nuevos, impórtalos y expórtalos. Los cambios no se escriben hasta que pulsas «Guardar». El mod vuelve a leer el archivo en cada salto de F11, así que lo guardado vale en cuanto saltas; DCS lee sus propios marcadores al cargar la misión.',
      h('div', { id:'bmFiles' })),
    sec('bmlibre', 'Cámara libre (F11)', 'Coordenadas del mundo de DCS en metros: X hacia el norte, altitud sobre el nivel del mar y Z hacia el este. Rumbo en grados desde el norte (90 = este) y cabeceo (negativo = mirando hacia abajo). Sin alabeo: la cámara llega nivelada. «Formato DCS» es la misma posición en kilómetros, como la escribe DCS: puedes pegar ahí una posición copiada del juego.',
      h('div', { id:'bmFree' })),
    sec('bmobjeto', 'Onboard (cámaras del avión)', 'Posición respecto al avión, en metros (delante, arriba, derecha) y orientación respecto a él. Las usa la vista de avión en modo onboard (botón Ctrl der.+F2).',
      h('div', { id:'bmObj' })),
    rtSection()];
}
function bmModInfo(){
  const n = bmGroups ? bmGroups.reduce((a, g) => a + g.entries.length, 0) : null;
  return h('div', {}, 'Los marcadores guardados se editan en la pestaña ', h('b', {}, 'Marcadores'), ': nombres, coordenadas, orden, mapas nuevos, importar y exportar' + (n != null ? ' (' + n + ' marcador(es) en ' + bmGroups.length + ' archivo(s))' : '') + '. ',
    h('button', { type:'button', class:'btn sm', id:'bmGoTab', onclick: () => switchTab('bm') }, 'Abrir el editor de marcadores'));
}
