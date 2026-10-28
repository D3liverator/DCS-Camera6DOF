/* =====================================================================
   Archivos del mod (abrir / guardar / descargar) y perfiles
   ===================================================================== */
function paintLoadMsg(){
  const m = $('#msgLoad'); if(!m) return;
  m.replaceChildren(); m.hidden = !ui.loadMsg;
  if(ui.loadMsg) m.append(note(ui.loadMsg.kind === 'err' ? 'warn err' : ui.loadMsg.kind === 'warn' ? 'warn' : '', 'warn', ui.loadMsg.text));
}
function showLoadMsg(kind, text){ ui.loadMsg = { kind, text }; paintLoadMsg(); }
function clearLoadMsg(){ ui.loadMsg = null; paintLoadMsg(); }

const snap = () => ({ state:clone(state), saved:clone(saved), fileHandle, fileName, loadedFromFile });
function restoreSnap(s){
  state = s.state; saved = s.saved; fileHandle = s.fileHandle; fileName = s.fileName; loadedFromFile = s.loadedFromFile;
  ui.curve = 'global'; if(ui.tab === 'mod') renderMain(); else derived();
}

function loadText(text, name, handle){
  try{
    const user = parseLua(text);
    if(!isObj(user) && !Array.isArray(user)) throw new Error('El archivo no devuelve una tabla.');
    const before = snap();
    state = mergeConfig(user); saved = clone(state);
    fileHandle = handle || null; fileName = name || ''; loadedFromFile = true; ui.curve = 'global';
    clearLoadMsg(); if(ui.tab === 'mod') renderMain(); else derived();
    toast('Configuración cargada', { label:'Deshacer', fn: () => restoreSnap(before) });
  }catch(e){
    showLoadMsg('err', 'No se pudo leer «' + (name || 'archivo') + '». ' + e.message + ' No se ha cambiado nada.');
  }
}
async function openFile(){
  if(window.showOpenFilePicker){
    try{
      const [hd] = await window.showOpenFilePicker({ types:[{ description:'Camera6DOF.lua', accept:{ 'text/plain':['.lua'] } }], multiple:false, startIn: cfgDir || 'documents' });
      const f = await hd.getFile(); loadText(await f.text(), f.name, hd);
    }catch(e){ if(e.name !== 'AbortError') showLoadMsg('err', 'No se pudo abrir el archivo: ' + e.message); }
  } else $('#fileIn').click();
}
function markSaved(){ saved = clone(state); loadedFromFile = true; derived(); }
async function saveFile(){
  const text = toLua(state);
  try{
    if(!fileHandle && cfgDir){ fileHandle = await cfgDir.getFileHandle('Camera6DOF.lua', { create:true }); fileName = 'Camera6DOF.lua'; }
    if(fileHandle && fileHandle.createWritable){
      const w = await fileHandle.createWritable(); await w.write(text); await w.close();
      markSaved(); toast('Guardado en ' + fileName); return;
    }
    if(window.showSaveFilePicker){
      const hd = await window.showSaveFilePicker({ startIn: cfgDir || 'documents', suggestedName:'Camera6DOF.lua', types:[{ description:'Lua', accept:{ 'text/plain':['.lua'] } }] });
      const w = await hd.createWritable(); await w.write(text); await w.close();
      fileHandle = hd; fileName = hd.name; markSaved(); toast('Guardado en ' + fileName); return;
    }
    download();
  }catch(e){ if(e.name !== 'AbortError') showLoadMsg('err', 'No se pudo guardar: ' + e.message + ' Usa «Descargar».'); }
}
function triggerDownload(text, name){
  const blob = new Blob([text], { type:'text/plain' });
  const a = h('a', { href:URL.createObjectURL(blob), download:name });
  document.body.append(a); a.click(); a.remove(); setTimeout(() => URL.revokeObjectURL(a.href), 1000);
}
function download(){ triggerDownload(toLua(state), 'Camera6DOF.lua'); toast('Copia descargada. Cópiala a Saved Games\\DCS\\Config\\'); }
function resetDefaults(){
  const before = snap();
  state = clone(DEFAULTS); ui.curve = 'global'; clearLoadMsg(); renderMain();
  toast('Valores por defecto restaurados (sin guardar)', { label:'Deshacer', fn: () => restoreSnap(before) });
}

/* ---------------------------------------------------------------------
   Perfiles: archivos .lua en  Saved Games\DCS\Config\Camera6DOF profiles
   (File System Access API; la carpeta se recuerda entre sesiones)
   --------------------------------------------------------------------- */
const PF_DIR_NAME = 'Camera6DOF profiles';
let cfgDir = null, pfDir = null, pfNames = [], pfNeedsPerm = false;
const hasFS = !!window.showDirectoryPicker;

function idb(){ return new Promise((res, rej) => { const r = indexedDB.open('camera6dof-configurator', 1); r.onupgradeneeded = () => r.result.createObjectStore('h'); r.onsuccess = () => res(r.result); r.onerror = () => rej(r.error); }); }
async function idbGet(k){ try{ const d = await idb(); return await new Promise((res, rej) => { const q = d.transaction('h').objectStore('h').get(k); q.onsuccess = () => res(q.result); q.onerror = () => rej(q.error); }); }catch(e){ return null; } }
async function idbSet(k, v){ try{ const d = await idb(); await new Promise((res, rej) => { const t = d.transaction('h', 'readwrite'); t.objectStore('h').put(v, k); t.oncomplete = res; t.onerror = () => rej(t.error); }); }catch(e){} }

function safeName(n){ return n.replace(/[\\\/:*?"<>|\x00-\x1f]/g, '_').replace(/[. ]+$/, '').trim().slice(0, 60); }
function pfFileName(n){ return safeName(n) + '.lua'; }

async function pfAttach(dir, opts){
  opts = opts || {};
  if(dir.name === PF_DIR_NAME){ cfgDir = null; pfDir = dir; }
  else { cfgDir = dir; pfDir = await dir.getDirectoryHandle(PF_DIR_NAME, { create:true }); }
  pfNeedsPerm = false;
  await pfList();
  bmGroups = null; if(typeof paintBookmarks === 'function') paintBookmarks();
  if(typeof vwLoad === 'function') await vwLoad();
  if(opts.autoload && cfgDir && !loadedFromFile && !modDirty()){
    try{ const hd = await cfgDir.getFileHandle('Camera6DOF.lua'); const f = await hd.getFile(); loadText(await f.text(), f.name, hd); }catch(e){ /* aun no existe */ }
  }
  updateCfgBtn();
}
async function pfList(){
  pfNames = [];
  if(pfDir){
    for await (const [name, hd] of pfDir.entries()) if(hd.kind === 'file' && /\.lua$/i.test(name)) pfNames.push(name.replace(/\.lua$/i, ''));
    pfNames.sort((a, b) => a.localeCompare(b));
  }
  if(!pfNames.includes(ui.profile)) ui.profile = '';
  paintProfiles(); updateCfgBtn();
}
async function pfConnect(){
  if(!hasFS){ toast('Este navegador no permite acceder a carpetas'); return; }
  try{
    let dir = null;
    if(pfNeedsPerm){
      const s = await idbGet('dir');
      if(s && await s.requestPermission({ mode:'readwrite' }) === 'granted') dir = s;
    }
    if(!dir) dir = await window.showDirectoryPicker({ id:'camera6dof-config', mode:'readwrite', startIn:'documents' });
    await pfAttach(dir, { autoload:true });
    await idbSet('dir', dir);
    toast('Carpeta conectada');
  }catch(e){ if(e.name !== 'AbortError') showLoadMsg('err', 'No se pudo conectar la carpeta: ' + e.message); }
}
async function pfRestore(){
  paintProfiles();
  if(!hasFS) return;
  const s = await idbGet('dir'); if(!s) return;
  try{
    const perm = await s.queryPermission({ mode:'readwrite' });
    if(perm === 'granted') await pfAttach(s, { autoload:true });
    else { pfNeedsPerm = true; paintProfiles(); updateCfgBtn(); }
  }catch(e){ pfNeedsPerm = true; paintProfiles(); updateCfgBtn(); }
}
async function pfReadText(n){ try{ return await (await (await pfDir.getFileHandle(pfFileName(n))).getFile()).text(); }catch(e){ return null; } }
async function pfWriteText(n, text){
  const hd = await pfDir.getFileHandle(pfFileName(n), { create:true });
  const w = await hd.createWritable(); await w.write(text); await w.close();
}
function pfCatch(e){ showLoadMsg('err', 'Error con la carpeta de perfiles: ' + e.message); }
function pfCleanName(raw){ const t = safeName(raw || ''); if(!t){ toast('El nombre no es válido'); return null; } return t; }

async function pfStore(n){            /* guardar la configuración actual como perfil (crea o sobrescribe) */
  try{
    const prev = pfNames.includes(n) ? await pfReadText(n) : null;
    await pfWriteText(n, toLua(state)); await pfList(); ui.profile = n; ui.pfMode = null; paintProfiles();
    toast(prev != null ? 'Perfil «' + n + '» sobrescrito' : 'Perfil «' + n + '» guardado', { label:'Deshacer', fn: async () => {
      try{ if(prev != null) await pfWriteText(n, prev); else await pfDir.removeEntry(pfFileName(n)); await pfList(); paintProfiles(); }catch(e){ pfCatch(e); }
    } });
  }catch(e){ pfCatch(e); }
}
async function pfLoad(){
  const n = ui.profile; if(!n) return;
  try{
    const text = await pfReadText(n); if(text == null) throw new Error('no se pudo leer el archivo');
    const user = parseLua(text);
    const before = snap();
    state = mergeConfig(user); ui.curve = 'global'; clearLoadMsg(); renderMain();
    toast('Perfil «' + n + '» cargado (pulsa «Guardar» para aplicarlo en DCS)', { label:'Deshacer', fn: () => restoreSnap(before) });
  }catch(e){ showLoadMsg('err', 'No se pudo leer el perfil «' + n + '». ' + e.message); }
}
async function pfRenameTo(n){
  const old = ui.profile; if(!old || n === old){ ui.pfMode = null; paintProfiles(); return; }
  try{
    const prevN = pfNames.includes(n) ? await pfReadText(n) : null;
    const text = await pfReadText(old); if(text == null) throw new Error('no se pudo leer el perfil');
    await pfWriteText(n, text); await pfDir.removeEntry(pfFileName(old)); await pfList(); ui.profile = n; ui.pfMode = null; paintProfiles();
    toast('Perfil renombrado a «' + n + '»', { label:'Deshacer', fn: async () => {
      try{ await pfWriteText(old, text); if(prevN != null) await pfWriteText(n, prevN); else await pfDir.removeEntry(pfFileName(n)); await pfList(); ui.profile = old; paintProfiles(); }catch(e){ pfCatch(e); }
    } });
  }catch(e){ pfCatch(e); }
}
async function pfDelete(){
  const n = ui.profile; if(!n) return;
  try{
    const text = await pfReadText(n);
    await pfDir.removeEntry(pfFileName(n)); await pfList(); paintProfiles();
    toast('Perfil «' + n + '» eliminado', { label:'Deshacer', fn: async () => { try{ await pfWriteText(n, text == null ? '' : text); await pfList(); ui.profile = n; paintProfiles(); }catch(e){ pfCatch(e); } } });
  }catch(e){ pfCatch(e); }
}
async function pfUpdate(){ const n = ui.profile; if(n) await pfStore(n); }


/* ---------------------------------------------------------------------
   Marcadores de camara: archivos en Saved Games\DCS\Config\View\Bookmarks
     CameraObject\<Unidad>.lua          = Object local camera (formato nativo de DCS)
     terrains\CameraBookmarks<Mapa>.lua  = camara libre F11 (formato nativo de DCS, km)
   Se lee, se renombra y se borra aqui; guardar y navegar se hace en el juego.
   --------------------------------------------------------------------- */
let bmGroups = null, bmLoading = false, bmErr = '';
const BM = {offs:'delante {x} m · arriba {y} m · derecha {z} m', world:'x {x} · y {y} · z {z}', invalid:'sin posición', fov:'FOV ', noFS:'Este navegador no permite acceder a carpetas. Usa Chrome o Edge.', needDir:'Conecta la carpeta Saved Games\\DCS\\Config (arriba, en Perfiles) para ver y borrar marcadores.', none:'No hay marcadores guardados todavía. Guárdalos en el juego con el botón «guardar».', refresh:'Actualizar lista', kindFree:'Cámara libre (F11) · mapa ', kindObj:'Object local camera · unidad ', cnt:' marcador(es)', del1:'Borrar', delTip:'Borrar este marcador', nameLbl:'Nombre del marcador', deleted:'Marcador «{n}» borrado', undo:'Deshacer', renamed:'Marcador renombrado', readErr:'No se pudieron leer los marcadores: ', writeErr:'Error con los marcadores: ', hdr:'Marcadores de camara. Escrito por Camera6DOF (Deliverator).'};
function bmParse(text){
  const out = []; const re = /\[\s*(\d+)\s*\]\s*=\s*\{([^{}]*)\}/g; let m;
  while((m = re.exec(text))){
    const fields = []; const fre = /\[\s*"([^"]+)"\s*\]\s*=\s*("(?:[^"\\]|\\.)*"|-?[\d.]+(?:[eE][-+]?\d+)?)/g; let f;
    while((f = fre.exec(m[2]))) fields.push([f[1], f[2][0] === '"' ? f[2].slice(1, -1).replace(/\\(.)/g, '$1') : Number(f[2])]);
    out.push({ idx:+m[1], fields });
  }
  out.sort((a, b) => a.idx - b.idx);
  return out;
}
const bmGet = (e, k) => { const f = e.fields.find(x => x[0] === k); return f ? f[1] : undefined; };
function bmSerialize(entries, header){
  const q = v => typeof v === 'string' ? '"' + v.replace(/[\r\n]/g, ' ').replace(/[\\"]/g, '\\$&') + '"' : String(v);
  return '-- ' + header + '\r\nCameraBookmarks = {\r\n' + entries.map((e, i) =>
    '    [' + (i + 1) + '] = {\r\n' + e.fields.map(([k, v]) => '        ["' + k + '"] = ' + q(v) + ',\r\n').join('') + '    }' + (i < entries.length - 1 ? ',' : '') + '\r\n').join('') + '}\r\n';
}
function bmSummary(e, kind){
  const nums = s => (typeof s === 'string' ? s.trim().split(/\s+/).map(Number) : []);
  const r = x => String(+x.toFixed(1));
  let t = '';
  const ep = bmGet(e, 'edge_pos');
  if(typeof ep === 'string'){
    const mm = ep.match(/-camera\s+(\S+)\s+(\S+)\s+(\S+)/); const v = mm ? mm.slice(1, 4).map(Number) : null;
    if(v && v.every(Number.isFinite)) t = (kind === 'free' ? BM.world : BM.offs).replace('{x}', r(v[0] * 1000)).replace('{y}', r(v[1] * 1000)).replace('{z}', r(v[2] * 1000));
  } else {
    const v = nums(bmGet(e, 'c6d_pos'));
    if(v.length === 3 && v.every(Number.isFinite)) t = BM.world.replace('{x}', r(v[0])).replace('{y}', r(v[1])).replace('{z}', r(v[2]));
  }
  if(!t) t = BM.invalid;
  const fov = bmGet(e, 'fov');
  return t + (typeof fov === 'number' ? ' · ' + BM.fov + r(fov) + '°' : '');
}
async function bmReadText(fh){ return await (await fh.getFile()).text(); }
async function bmWriteText(dir, name, text){
  const hd = await dir.getFileHandle(name, { create:true });
  const w = await hd.createWritable(); await w.write(text); await w.close();
}
async function bmScan(){
  bmErr = ''; bmGroups = [];
  if(!cfgDir) return;
  let root;
  try{ root = await (await cfgDir.getDirectoryHandle('View')).getDirectoryHandle('Bookmarks'); }catch(e){ return; }
  const add = async (sub, kind, rx) => {
    let d; try{ d = await root.getDirectoryHandle(sub); }catch(e){ return; }
    const names = [];
    for await (const [name, hd] of d.entries()) if(hd.kind === 'file' && rx.test(name)) names.push(name);
    names.sort((a, b) => a.localeCompare(b));
    for(const name of names){
      try{
        const text = await bmReadText(await d.getFileHandle(name));
        const label = kind === 'free' ? name.replace(rx, '$1').replace(/_/g, ' ') : name.replace(/\.lua$/i, '');
        bmGroups.push({ kind, dir:d, name, label, text, entries:bmParse(text) });
      }catch(e){ bmErr = BM.readErr + name + ' (' + e.message + ')'; }
    }
  };
  await add('CameraObject', 'obj', /^(.+)\.lua$/i);
  await add('terrains', 'free', /^CameraBookmarks(.+)\.lua$/i);
  await add('terrains', 'free', /^Camera6DOF_(.+)\.lua$/i);
}
async function bmRefresh(){
  if(bmLoading) return; bmLoading = true;
  try{ await bmScan(); }catch(e){ bmErr = BM.readErr + e.message; }
  bmLoading = false; paintBookmarks();
}
async function bmSave(g, entries, undoText){
  try{
    if(!/Camera6DOF/.test(g.text) && !g.backedUp){          /* copia de seguridad (una vez) de un archivo que no era nuestro */
      try{ await g.dir.getFileHandle(g.name + '.c6d_backup'); }catch(e){ await bmWriteText(g.dir, g.name + '.c6d_backup', g.text); }
      g.backedUp = true;
    }
    await bmWriteText(g.dir, g.name, bmSerialize(entries, BM.hdr));
    await bmRefresh();
  }catch(e){ bmErr = BM.writeErr + e.message; paintBookmarks(); }
}
async function bmDelete(g, i){
  const old = g.text, nm = bmGet(g.entries[i], 'name') || ('#' + (i + 1));
  const rest = g.entries.filter((_, k) => k !== i);
  await bmSave(g, rest);
  toast(BM.deleted.replace('{n}', nm), { label:BM.undo, fn: async () => { try{ await bmWriteText(g.dir, g.name, old); await bmRefresh(); }catch(e){ bmErr = BM.writeErr + e.message; paintBookmarks(); } } });
}
async function bmRename(g, i, value){
  const v = value.trim(); if(!v || v === bmGet(g.entries[i], 'name')) return;
  const entries = g.entries.map((e, k) => k !== i ? e : { idx:e.idx, fields:e.fields.map(([key, val]) => key === 'name' ? [key, v] : [key, val]) });
  await bmSave(g, entries);
  toast(BM.renamed);
}
function paintBookmarks(){
  const host = $('#bmBody'); if(!host) return;
  if(!hasFS){ host.replaceChildren(note('warn', 'info', BM.noFS)); return; }
  if(!cfgDir){ host.replaceChildren(note('warn', 'info', BM.needDir)); return; }
  if(bmGroups === null){ host.replaceChildren(h('p', { class:'hint' }, '…')); bmRefresh(); return; }
  const kids = [];
  const bar = h('div', { class:'profrow', style:'padding-top:8px' }, h('button', { type:'button', class:'btn sm', id:'bmRefresh', onclick:bmRefresh }, BM.refresh));
  if(bmErr) kids.push(note('err', 'warn', bmErr));
  if(!bmGroups.length) kids.push(h('p', { class:'hint', id:'bmNone' }, BM.none));
  for(const g of bmGroups){
    const tag = h('span', { class:'tag ok' }, g.entries.length + BM.cnt);
    const rows = g.entries.map((e, i) => {
      const nm = h('input', { type:'text', value:bmGet(e, 'name') || '', 'aria-label':BM.nameLbl + ' ' + (i + 1), autocomplete:'off', spellcheck:'false', class:'bmname' });
      nm.addEventListener('change', () => bmRename(g, i, nm.value));
      nm.addEventListener('keydown', ev => { if(ev.key === 'Enter') nm.blur(); });
      return h('div', { class:'bmrow' }, h('span', { class:'bmn' }, String(i + 1)), nm, h('span', { class:'hint bmsum' }, bmSummary(e, g.kind)),
        h('button', { type:'button', class:'btn sm danger bmdel', title:BM.delTip, 'aria-label':BM.delTip + ' ' + (i + 1), onclick: () => bmDelete(g, i) }, BM.del1));
    });
    kids.push(h('div', { class:'bmgrp' }, h('div', { class:'sub' }, h('h3', {}, (g.kind === 'free' ? BM.kindFree : BM.kindObj) + g.label), tag), rows));
  }
  host.replaceChildren(...kids, bar);
}

function paintProfiles(){
  const host = $('#pfBody'); if(!host) return;
  const ok = !!pfDir;
  if(!hasFS){ host.replaceChildren(note('warn', 'info', 'Este navegador no permite acceder a carpetas. Usa Chrome o Edge para los perfiles.')); return; }
  if(!ok){
    host.replaceChildren(note('warn', 'info',
      h('div', {}, pfNeedsPerm ? 'Carpeta recordada: pulsa «Reconectar» y acepta el permiso del navegador.' : 'Conecta una vez la carpeta Saved Games\\DCS\\Config (se recordará). La carpeta «Camera6DOF profiles» se crea sola.'),
      h('div', { class:'btnrow' }, h('button', { type:'button', class:'btn primary', id:'pfConnect', onclick:pfConnect }, svg('folder'), pfNeedsPerm ? 'Reconectar carpeta (permiso)…' : 'Conectar carpeta Config…'))));
    return;
  }
  const sel = h('select', { id:'profSel', 'aria-label':'Perfil guardado' },
    h('option', { value:'' }, pfNames.length ? '— elige un perfil —' : '(aún no hay perfiles)'), pfNames.map(n => h('option', { value:n }, n)));
  sel.value = pfNames.includes(ui.profile) ? ui.profile : '';
  sel.addEventListener('change', () => { ui.profile = sel.value; paintProfiles(); });
  const has = !!sel.value;
  const B = (id, t, fn, dis, cls) => h('button', { type:'button', class:'btn' + (cls ? ' ' + cls : ''), id, disabled:dis, onclick:fn }, t);
  const row = h('div', { class:'profrow' }, sel,
    B('pfLoad', 'Cargar', pfLoad, !has), B('pfUpdate', 'Actualizar', pfUpdate, !has), B('pfSaveAs', 'Guardar como…', () => { ui.pfMode = 'saveAs'; paintProfiles(); $('#profName').focus(); }, false),
    B('pfRename', 'Renombrar', () => { ui.pfMode = 'rename'; paintProfiles(); $('#profName').focus(); $('#profName').select(); }, !has),
    B('pfDelete', 'Eliminar', pfDelete, !has, 'danger'));
  const info = h('p', { class:'hint', id:'pfInfo' }, 'Carpeta: ' + (cfgDir ? cfgDir.name + '\\' : '') + PF_DIR_NAME + ' · ' + pfNames.length + ' perfil(es). ',
    h('button', { type:'button', class:'lnk', id:'pfConnect', onclick:pfConnect }, 'Cambiar carpeta…'));
  host.replaceChildren(info, row);
  if(ui.pfMode){
    const rn = ui.pfMode === 'rename';
    const inp = h('input', { type:'text', id:'profName', 'aria-label':rn ? 'Nuevo nombre del perfil' : 'Nombre del perfil', placeholder:rn ? 'Nuevo nombre' : 'Nombre del perfil', value:rn ? ui.profile : '', autocomplete:'off', style:'max-width:260px' });
    const go = () => { const n = pfCleanName(inp.value); if(!n) return; rn ? pfRenameTo(n) : pfStore(n); };
    inp.addEventListener('keydown', e => { if(e.key === 'Enter') go(); if(e.key === 'Escape'){ ui.pfMode = null; paintProfiles(); } });
    host.append(h('div', { class:'profrow', style:'padding-top:0' }, inp,
      h('button', { type:'button', class:'btn primary', id:'profNameOk', onclick:go }, rn ? 'Renombrar' : 'Guardar perfil'),
      h('button', { type:'button', class:'btn', onclick: () => { ui.pfMode = null; paintProfiles(); } }, 'Cancelar')));
  }
}

/* ---------------------------------------------------------------------
   Editor de View.lua y Server.lua: archivos
   DCS lee Config\View\*.lua de la instalacion; si existe una copia COMPLETA en
   Saved Games\DCS\Config\View, usa esa. Aqui se lee el original, se cambian valores
   sueltos sobre el texto y se guarda la copia completa en Saved Games (recomendado) o,
   si se elige «Guardar en: instalacion», en el propio archivo de la instalacion. En ese
   caso, antes de la primera escritura se guarda el original como <archivo>.c6d_original
   (junto al archivo) y desde ahi se puede restaurar; ese respaldo es tambien la base
   con la que se comparan los cambios.
   --------------------------------------------------------------------- */
function vwSnap(kind){ const F = VW[kind]; return { baseText:F.baseText, savedText:F.savedText, cur:F.cur, markHash:F.markHash, dirty:F.dirty }; }
function vwRestoreSnap(kind, s){ const F = VW[kind]; Object.assign(F, s); vwReeval(kind); }
function vwMsg(kind, text){ ui.vwMsg = text ? { kind, text } : null; paintVwMsg(); }
function paintVwMsg(){ const m = $('#vwMsg'); if(!m) return; m.replaceChildren(); m.hidden = !ui.vwMsg; if(ui.vwMsg) m.append(note(ui.vwMsg.kind === 'err' ? 'warn err' : 'warn', 'warn', ui.vwMsg.text)); }

async function vwFindFile(dir, file){ const r = await vwFindLoc(dir, file); return r ? r.hd : null; }
// carpeta de la instalacion que contiene el archivo (Config\View, o la propia carpeta elegida si es esa) y su handle
async function vwFindLoc(dir, file){
  for(const path of [['Config', 'View'], ['View'], []]){
    try{ let d = dir; for(const p of path) d = await d.getDirectoryHandle(p); return { dir:d, hd:await d.getFileHandle(file) }; }catch(e){}
  }
  return null;
}
const VW_BAK = '.c6d_original';
let vwDest = (() => { try{ return localStorage.getItem('c6d_vwDest') === 'inst' ? 'inst' : 'saved'; }catch(e){ return 'saved'; } })();
function vwSetDest(d){ vwDest = d === 'inst' ? 'inst' : 'saved'; try{ localStorage.setItem('c6d_vwDest', vwDest); }catch(e){} renderHeader(); renderMain(); }
async function vwSavedDir(create){ if(!cfgDir) return null; try{ return await cfgDir.getDirectoryHandle('View', { create:!!create }); }catch(e){ return null; } }
async function vwLoad(force){
  if(!force && vwAnyDirty()){ vwRenderAll(); return; }
  const repl = [];
  for(const kind of Object.keys(VW_FILES)){
    const file = VW_FILES[kind]; let b = null, s = null, bak = null;
    if(instDir){
      try{
        const loc = await vwFindLoc(instDir, file);
        if(loc){
          b = await (await loc.hd.getFile()).text();
          try{ bak = await (await (await loc.dir.getFileHandle(file + VW_BAK)).getFile()).text(); }catch(e){}
        }
      }catch(e){}
    }
    // hay respaldo pero el archivo de la instalacion ya no lleva la marca del configurador: una actualizacion o reparacion de DCS
    // lo ha sustituido. El original nuevo es el de la instalacion (el respaldo viejo se reemplaza al volver a guardar ahi).
    let replaced = bak != null && b != null && !VW_MARK.test(b);
    if(replaced){ bak = null; repl.push(file); }
    VW[kind].instText = b; VW[kind].instMod = bak != null;
    if(bak != null) b = bak;              // el original de verdad es el respaldo: el archivo de la instalacion ya lo cambiaste tu
    const sd = await vwSavedDir(false);
    if(sd){ try{ s = await (await (await sd.getFileHandle(file)).getFile()).text(); }catch(e){} }
    vwApply(kind, b, s);
  }
  ui.vwNote = null;
  vwRenderAll();
  if(repl.length) vwMsg('warn', 'DCS ha sustituido ' + repl.join(' y ') + ' de la instalación (actualización o reparación): tus cambios de la instalación se han perdido. Vuelve a aplicarlos y guarda.');
}
async function vwConnectInst(){
  if(!window.showDirectoryPicker){ vwMsg('warn', 'Este navegador no permite acceder a carpetas. Usa Chrome o Edge.'); return; }
  try{
    let dir = null;
    if(instNeedsPerm){ const s = await idbGet('dcsdir'); if(s && await s.requestPermission({ mode:'read' }) === 'granted') dir = s; }
    if(!dir) dir = await window.showDirectoryPicker({ id:'dcs-install', mode:'read', startIn:'documents' });
    instDir = dir; instNeedsPerm = false; await idbSet('dcsdir', dir);
    vwMsg('', ''); await vwLoad(true);
    if(!VW.View.base) vwMsg('err', 'No encuentro Config\\View\\View.lua dentro de «' + dir.name + '». Elige la carpeta principal de DCS (la que contiene «Config» y «bin»).');
  }catch(e){ if(e.name !== 'AbortError') vwMsg('err', 'No se pudo conectar la carpeta: ' + e.message); }
}
async function vwRestore(){
  if(!window.showDirectoryPicker) return;
  const s = await idbGet('dcsdir'); if(!s) return;
  try{
    const perm = await s.queryPermission({ mode:'read' });
    if(perm === 'granted'){ instDir = s; await vwLoad(); } else { instNeedsPerm = true; vwRenderAll(); }
  }catch(e){ instNeedsPerm = true; vwRenderAll(); }
}
async function vwWriteCopy(kind, text){
  const sd = await vwSavedDir(true); if(!sd) throw new Error('no se pudo crear Config\\View');
  const w = await (await sd.getFileHandle(VW_FILES[kind], { create:true })).createWritable(); await w.write(text); await w.close();
}
// Escribir en la instalacion: hace falta permiso de escritura en esa carpeta (se pide al pulsar). Antes de la primera escritura
// se guarda el original como <archivo>.c6d_original; si lo que queda es igual al original, se restaura y se borra el respaldo.
async function vwInstWritable(){
  if(!instDir){ vwMsg('err', 'Conecta primero la carpeta de instalación de DCS (botón «Conectar instalación de DCS»).'); return null; }
  try{
    if(await instDir.queryPermission({ mode:'readwrite' }) !== 'granted' && await instDir.requestPermission({ mode:'readwrite' }) !== 'granted'){
      vwMsg('err', 'Sin permiso de escritura en la carpeta de instalación. Vuelve a pulsar y acepta «Editar archivos».'); return null;
    }
  }catch(e){ vwMsg('err', 'No se pudo pedir permiso de escritura: ' + e.message); return null; }
  return instDir;
}
async function vwWriteHandle(hd, text){ const w = await hd.createWritable(); await w.write(text); await w.close(); }
async function vwSaveInst(kind){
  const F = VW[kind], file = VW_FILES[kind]; if(F.cur == null) return;
  if(!F.base){ vwMsg('err', 'No encuentro el ' + file + ' original en la instalación (Config\\View\\' + file + '): no se puede guardar ahí.'); return; }
  if(!await vwInstWritable()) return;
  if(!vwChangeList(kind).length && !vwCustom(kind).length){
    if(F.instMod) return vwRestoreInst(kind, 'Sin diferencias con el original: se ha restaurado el original de la instalación');
    toast('Sin cambios respecto al original: no hay nada que guardar'); return;
  }
  try{
    const loc = await vwFindLoc(instDir, file); if(!loc) throw new Error('no encuentro Config\\View\\' + file);
    if(!F.instMod){                                  // primera escritura: respaldo del original
      await vwWriteHandle(await loc.dir.getFileHandle(file + VW_BAK, { create:true }), F.baseText);
      F.instMod = true;
    }
    const text = vwOutText(kind, true);
    await vwWriteHandle(loc.hd, text);
    F.instText = text; F.dirty = false; vwMsg('', '');
    vwRenderAll();
    toast('Guardado en la instalación: ' + instDir.name + '\\Config\\View\\' + file + ' (original en ' + file + VW_BAK + ')');
    if(F.savedText != null) vwMsg('warn', 'Tienes además una copia en Saved Games\\DCS\\Config\\View\\' + file + ': mientras exista, DCS usa esa y no la de la instalación. Elimínala con «Eliminar mi copia de Saved Games».');
  }catch(e){ vwMsg('err', 'No se pudo guardar en la instalación: ' + e.message + '. Si DCS está en «Archivos de programa», Windows no deja escribir ahí sin permisos de administrador: guarda en Saved Games.'); }
}
async function vwRestoreInst(kind, msg){
  const F = VW[kind], file = VW_FILES[kind]; if(!F.instMod) return;
  if(!await vwInstWritable()) return;
  try{
    const loc = await vwFindLoc(instDir, file); if(!loc) throw new Error('no encuentro Config\\View\\' + file);
    const orig = await (await (await loc.dir.getFileHandle(file + VW_BAK)).getFile()).text();
    await vwWriteHandle(loc.hd, orig);
    await loc.dir.removeEntry(file + VW_BAK);
    F.instText = orig; F.instMod = false;
    vwApply(kind, orig, F.savedText); vwRenderAll();
    toast(msg || ('Restaurado el ' + file + ' original de la instalación'));
  }catch(e){ vwMsg('err', 'No se pudo restaurar el original: ' + e.message); }
}
async function vwSave(kind){
  if(vwDest === 'inst') return vwSaveInst(kind);
  const F = VW[kind], file = VW_FILES[kind]; if(F.cur == null) return;
  if(!cfgDir){ vwMsg('err', 'Conecta primero la carpeta Config de Saved Games (botón «Conectar carpeta Config»).'); return; }
  if(F.base && !vwChangeList(kind).length && !vwCustom(kind).length){
    if(F.savedText != null) return vwDelCopy(kind, 'Sin diferencias con el original: la copia ya no hace falta y se ha eliminado (DCS usará el original)');
    toast('Sin cambios respecto al original: no hay nada que guardar'); return;
  }
  try{
    const text = vwOutText(kind);
    await vwWriteCopy(kind, text);
    F.savedText = text; F.dirty = false; vwMsg('', ''); vwRenderAll();
    toast('Guardado en Saved Games\\DCS\\Config\\View\\' + file);
  }catch(e){ vwMsg('err', 'No se pudo guardar: ' + e.message + '. Usa «Descargar» y copia el archivo a Saved Games\\DCS\\Config\\View\\.'); }
}
async function vwDelCopy(kind, msg){
  const F = VW[kind], file = VW_FILES[kind];
  const before = vwSnap(kind);
  try{
    const sd = await vwSavedDir(false); if(sd) await sd.removeEntry(file);
    vwApply(kind, F.baseText, null); vwRenderAll();
    toast(msg || 'Copia eliminada: DCS usará el original de la instalación', { label:'Deshacer', fn: async () => {
      try{ if(before.savedText != null) await vwWriteCopy(kind, before.savedText); vwRestoreSnap(kind, before); vwRenderAll(); }catch(e){ vwMsg('err', 'No se pudo restaurar la copia: ' + e.message); }
    } });
  }catch(e){ vwMsg('err', 'No se pudo eliminar: ' + e.message); }
}
function vwDownload(kind){
  triggerDownload(vwOutText(kind), VW_FILES[kind]);
  toast('Copia descargada. Cópiala a Saved Games\\DCS\\Config\\View\\');
}
function vwUndoable(kind, fn){
  const before = vwSnap(kind), n0 = ui.vwNote;
  const msg = fn(); vwRenderAll();
  toast(msg, { label:'Deshacer', fn: () => { vwRestoreSnap(kind, before); ui.vwNote = n0; vwRenderAll(); } });
}
function vwRebuild(){
  const kind = vwKind, F = VW[kind]; if(!F.base || !F.a) return;
  vwUndoable(kind, () => {
    const r = vwRebuildText(kind);
    F.cur = r.text; F.markHash = null; vwReeval(kind); F.dirty = true;
    ui.vwNote = r.lost.length ? { kind, text:'Al reconstruir se descartaron (ya no existen en el original): ' + r.lost.join(', ') + '.' } : null;
    return 'Reconstruido desde el original actual: ' + r.kept.length + ' valores tuyos conservados' + (r.funcs.length ? ' y tus funciones (' + r.funcs.join(', ') + ')' : '') + '. Falta guardar.';
  });
}
function vwDiscard(){ const kind = vwKind, F = VW[kind]; if(F.cur == null) return; vwUndoable(kind, () => { vwApply(kind, F.baseText, F.savedText); ui.vwNote = null; return 'Cambios sin guardar de ' + VW_FILES[kind] + ' descartados'; }); }
function vwRestoreAllToOrig(){ const kind = vwKind, F = VW[kind]; if(!F.base) return; vwUndoable(kind, () => { F.cur = F.baseText; F.markHash = null; vwReeval(kind); F.dirty = true; ui.vwNote = null; return 'Todos los valores vuelven al original (falta guardar)'; }); }
