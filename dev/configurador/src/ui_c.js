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
      // con varias instancias conectadas (Saved Games): la misma configuracion en todas, cada una con su puerto
      if(cfgMirrors.length && cfgDir && fileName === 'Camera6DOF.lua'){
        const r = await mirrorSave();
        markSaved();
        if(r.bad.length) showLoadMsg('err', 'Guardado en ' + cfgRoot.name + ', pero no se pudo guardar en: ' + r.bad.join(', ') + '.');
        toast('Guardado en ' + (r.done.length + 1) + ' instancias: ' + [cfgRoot.name].concat(r.done).join(', '));
        if(ui.tab === 'mod') renderMain();
        return;
      }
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

/* La carpeta elegida puede ser Saved Games\DCS\Config, Saved Games\DCS (su Config esta dentro) o Saved Games (si solo hay una
   carpeta DCS*). Cualquier otra se rechaza: antes se aceptaba sin mirar, no se encontraba nada y se guardaba en mal sitio. */
// cfgMirrors (v0.41.0): las demas instancias, si se conecto Saved Games con varias carpetas DCS*: { name, cfg, port, has, same }
let cfgMirrors = [];
let cfgRoot = null, cfgInfo = null;       // Saved Games\DCS (si se sabe cual es) y lo que se ha reconocido en la carpeta
async function fsHas(dir, name, isDir){ try{ if(isDir) await dir.getDirectoryHandle(name); else await dir.getFileHandle(name); return true; }catch(e){ return false; } }
async function fsText(dir, path){
  try{ let d = dir; for(const p of path.slice(0, -1)) d = await d.getDirectoryHandle(p); return await (await (await d.getFileHandle(path[path.length - 1])).getFile()).text(); }catch(e){ return null; }
}
// Ultima sesion de DCS con el mod, segun Logs\\Camera6DOF_Hook.log (v0.40.0): desde la ultima linea «Camera6DOF-hook vX cargado».
// Devuelve null si el log no tiene ninguna. No interpreta nada: cuenta lineas que el mod escribe siempre igual.
function logParse(text, mtime){
  const all = String(text || '').split(/\r?\n/);
  let i0 = -1;
  for(let i = all.length - 1; i >= 0; i--) if(/Camera6DOF-hook v[\d.]+ cargado/.test(all[i])){ i0 = i; break; }
  if(i0 < 0) return null;
  const L = all.slice(i0), dir = new Set(), viaDcs = new Set();
  const R = { ver:(L[0].match(/hook v([\d.]+)/) || [])[1] || '?', at:L[0].slice(0, 5), mtime:mtime || 0, dll:null, devs:[], axDir:0, axDcs:0, btnDir:null, btnAll:null, stuck:0, mission:false, warns:[], tm:null };
  for(const raw of L){
    const m = raw.replace(/^\d\d:\d\d:\d\d\s+/, '');
    if(m.includes('onSimulationStart')) R.mission = true;
    if(/AVISO|ERROR/.test(m)) R.warns.push(m);
    // medida de tiempos (debug.timing): se juntan todas las lineas de la sesion
    const tm = m.match(/^tiempos en [^:]+: (\d+) fotogramas \| hook media ([\d.]+) ms, max ([\d.]+) \| motor media ([\d.]+) ms, max ([\d.]+) \| total media ([\d.]+) ms, max ([\d.]+) \| fotogramas de mas de 1 ms: (\d+), de mas de 3 ms: (\d+) \| reloj (preciso|de 1 ms)/);
    if(tm){
      const T = R.tm || (R.tm = { n:0, sum:0, max:0, o1:0, o3:0, fine:true });
      T.n += +tm[1]; T.sum += +tm[6] * +tm[1]; T.max = Math.max(T.max, +tm[7]); T.o1 += +tm[8]; T.o3 += +tm[9]; if(tm[10] !== 'preciso') T.fine = false;
    }
    if(!m.startsWith('entrada directa: ')) continue;
    const e = m.slice(17);
    let a;
    if(/^c6input\.dll v\S+ cargada/.test(e)) R.dll = e.includes('Solo compara') ? 'compare' : 'on';
    else if(e.startsWith('no se pudo cargar') || e.startsWith('ERROR')) R.dll = 'fail';
    else if(e.startsWith('desactivada')) R.dll = 'off';
    else if(/ = mando \d+ de la DLL/.test(e)){
      const n = e.split(' = mando')[0].replace(/\s*\{[^}]*\}\s*$/, ''); if(!R.devs.includes(n)) R.devs.push(n);
      a = e.match(/ya comprobados: ([A-Z0-9_ ]+)/); if(a) a[1].trim().split(/\s+/).forEach(x => dir.add(x));
    }
    else if(/DCS se quedo en|DCS no aviso de que se solto/.test(e)) R.stuck++;
    else if((a = e.match(/^(JOY_[A-Z0-9_]+) de .*: comprobado \(.*desde ahora/))) dir.add(a[1]);
    else if((a = e.match(/^(JOY_[A-Z0-9_]+) de .*(YA NO coincide|se deja la lectura directa)/))) dir.delete(a[1]);
    else if((a = e.match(/^resumen: botones: (\d+) de (\d+) leidos/))){ R.btnDir = +a[1]; R.btnAll = +a[2]; }
    else if((a = e.match(/^resumen: (JOY_[A-Z0-9_]+) \((lectura directa|por DCS)\)/))){ if(a[2] === 'por DCS') viaDcs.add(a[1]); else { viaDcs.delete(a[1]); dir.add(a[1]); } }
  }
  dir.forEach(x => viaDcs.delete(x));
  R.axDir = dir.size; R.axDcs = viaDcs.size;
  return R;
}
async function cfgLooks(dir){ for(const n of ['Camera6DOF.lua', 'Camera6DOF_Dispositivos.lua', 'options.lua']) if(await fsHas(dir, n)) return true; return false; }
async function cfgResolve(dir){
  if(dir.name === PF_DIR_NAME) return { cfg:null, root:null };
  if(await cfgLooks(dir)) return { cfg:dir, root:null };
  // v0.41.3: primero, lo que solo tiene Saved Games\DCS (su Config con options.lua o archivos del mod, o la carpeta Logs). Algunos mods
  // y programas crean en Saved Games\DCS una carpeta «bin» o «CoreMods», y por eso se tomaba por la instalacion
  let cfgSub = null;
  try{ if(await fsHas(dir, 'Config', true)) cfgSub = await dir.getDirectoryHandle('Config'); }catch(e){ cfgSub = null; }
  if(cfgSub && (await cfgLooks(cfgSub) || await fsHas(dir, 'Logs', true))) return { cfg:cfgSub, root:dir };
  for(const n of ['bin', 'bin-mt', 'CoreMods']) if(await fsHas(dir, n, true))
    return { err:'«' + dir.name + '» es la carpeta de instalación de DCS. La configuración del mod va en Saved Games: elige Saved Games\\DCS (o su carpeta Config).' };
  if(await fsHas(dir, 'Config', true)) return { cfg:await dir.getDirectoryHandle('Config'), root:dir };
  const subs = [];
  try{ for await (const [name, hd] of dir.entries()) if(hd.kind === 'directory' && /^DCS(\.|$)/i.test(name) && await fsHas(hd, 'Config', true)) subs.push(name); }catch(e){}
  if(subs.length === 1){ const r = await dir.getDirectoryHandle(subs[0]); return { cfg:await r.getDirectoryHandle('Config'), root:r }; }
  if(subs.length > 1){
    // varias instancias (v0.41.0): la principal es «DCS» (o la primera por nombre); las demas se actualizan al guardar
    subs.sort((a, b) => a.localeCompare(b));
    const main = subs.find(n => /^DCS$/i.test(n)) || subs[0], mirrors = [];
    for(const n of subs) if(n !== main){ const r2 = await dir.getDirectoryHandle(n); mirrors.push({ name:n, cfg:await r2.getDirectoryHandle('Config'), port:null, has:false, same:null }); }
    const r = await dir.getDirectoryHandle(main);
    return { cfg:await r.getDirectoryHandle('Config'), root:r, mirrors };
  }
  if(/^config$/i.test(dir.name)) return { cfg:dir, root:null };       // una Config en la que DCS aun no ha escrito nada
  return { err:'«' + dir.name + '» no parece la carpeta de DCS de Saved Games: no tiene «Config», ni options.lua, ni archivos del mod. Elige Saved Games\\DCS (o su carpeta Config).' };
}
// lo que hay instalado: archivos del mod en Config y, si se conecto Saved Games\DCS, la version del mod en Scripts
async function cfgScan(){
  const I = { cfg:false, devs:false, cabs:false, mod:null, hook:null, log:null };
  if(cfgDir){
    I.cfg = await fsHas(cfgDir, 'Camera6DOF.lua'); I.devs = await fsHas(cfgDir, 'Camera6DOF_Dispositivos.lua'); I.cabs = await fsHas(cfgDir, 'Camera6DOF_Cabinas.lua');
    if(cfgRoot){
      I.hook = await fsHas(cfgRoot, 'Scripts', true) ? (await fsText(cfgRoot, ['Scripts', 'Hooks', 'Camera6DOF-hook.lua'])) != null : false;
      const sh = await fsText(cfgRoot, ['Scripts', 'Camera6DOF', 'shared.lua']);
      I.mod = sh == null ? '' : ((sh.match(/M\.VERSION\s*=\s*['"]([\d.]+)['"]/) || [])[1] || '?');
      try{
        const f = await (await (await cfgRoot.getDirectoryHandle('Logs')).getFileHandle('Camera6DOF_Hook.log')).getFile();
        if(f.size < 4e6) I.log = logParse(await f.text(), f.lastModified);
      }catch(e){ /* sin log: DCS aun no ha arrancado con el mod */ }
    }
  }
  cfgInfo = I;
  await mirrorScan();
}
// Otras instancias: su puerto (lo unico que es de cada una) y si su configuracion es igual que la de la principal
// (v0.45.2: un remote.port escrito a mano tampoco puede ser el mismo en dos instancias: cada una lleva el suyo, a la misma distancia de su udp_port)
function mirrorText(port){
  const c = clone(state), rp = isObj(c.remote) ? Number(c.remote.port) : NaN;
  if(Number.isFinite(rp)) c.remote.port = clamp(Math.round(rp + port - (Number(state.udp_port) || 0)), 1024, 65535);
  c.udp_port = port; return toLua(c);
}
function mirrorPort(m, i){ return m.port != null ? m.port : Math.min(65535, (Number(state.udp_port) || 47613) + i + 1); }
async function mirrorScan(){
  let main = null;
  if(cfgMirrors.length && cfgDir){ const t = await fsText(cfgDir, ['Camera6DOF.lua']); if(t != null){ try{ main = mergeConfig(parseLua(t)); }catch(e){ main = null; } } }
  for(const m of cfgMirrors){
    const t = await fsText(m.cfg, ['Camera6DOF.lua']);
    m.has = t != null; m.port = null; m.same = null;
    if(t != null){
      try{
        const c = mergeConfig(parseLua(t));
        if(Number.isFinite(Number(c.udp_port))) m.port = Number(c.udp_port);
        if(main){ const a = clone(c), b = clone(main); for(const x of [a, b]){ x.udp_port = 0; if(isObj(x.remote)) delete x.remote.port; } m.same = deq(a, b); }
      }catch(e){ /* archivo que no se puede leer: se reescribira al guardar, con el puerto que le toque */ }
    }
  }
}
// al guardar: el mismo Camera6DOF.lua en las demas instancias, cada una con su puerto. Devuelve los nombres escritos y los fallos
async function mirrorSave(){
  const done = [], bad = [];
  for(let i = 0; i < cfgMirrors.length; i++){
    const m = cfgMirrors[i];
    try{
      const port = mirrorPort(m, i);
      const hd = await m.cfg.getFileHandle('Camera6DOF.lua', { create:true });
      const w = await hd.createWritable(); await w.write(mirrorText(port)); await w.close();
      m.port = port; m.has = true; m.same = true; done.push(m.name);
    }catch(e){ bad.push(m.name + ' (' + e.message + ')'); }
  }
  return { done, bad };
}
async function pfAttach(dir, opts){
  opts = opts || {};
  const r = await cfgResolve(dir);
  if(r.err) throw Object.assign(new Error(r.err), { name:'C6DFolder' });
  const moved = !!(cfgDir && r.cfg && typeof cfgDir.isSameEntry === 'function' && !(await cfgDir.isSameEntry(r.cfg)));
  cfgMirrors = r.mirrors || [];
  if(!r.cfg){ cfgDir = null; cfgRoot = null; pfDir = dir; }
  else { cfgDir = r.cfg; cfgRoot = r.root; pfDir = await cfgDir.getDirectoryHandle(PF_DIR_NAME, { create:true }); }
  pfNeedsPerm = false;
  await cfgScan();
  // otra carpeta (p. ej. la Config de la otra instancia): lo que se guarde va a ella, y se carga su configuracion
  let movedMsg = null;
  if(moved){
    fileHandle = null; fileName = '';
    if(typeof hdCab !== 'undefined') hdCab = undefined;
    if(modDirty()){ loadedFromFile = false; movedMsg = 'Hay cambios sin guardar: no se ha cargado la configuración de «' + dirLabel() + '». Al guardar se escribirán en esa carpeta.'; }
    else if(cfgInfo.cfg) loadedFromFile = false;
    else { movedMsg = 'En «' + dirLabel() + '» no hay Camera6DOF.lua: sigue en pantalla la configuración que tenías; al guardar se creará ahí.'; loadedFromFile = false; saved = clone(DEFAULTS); }
  }
  await pfList();
  if(typeof bmOnFolder === 'function') bmOnFolder();
  if(typeof vwLoad === 'function') await vwLoad();
  if(opts.autoload && cfgDir && !loadedFromFile && !modDirty()){
    try{ const hd = await cfgDir.getFileHandle('Camera6DOF.lua'); const f = await hd.getFile(); loadText(await f.text(), f.name, hd); }catch(e){ /* aun no existe */ }
  }
  if(movedMsg) showLoadMsg('warn', movedMsg);
  else if(cfgInfo && cfgInfo.mod === '' ) showLoadMsg('warn', 'En «' + cfgRoot.name + '\\Scripts» no encuentro el mod. Instálalo con Actualizar.cmd (o comprueba que esta es la carpeta de DCS que usas).');
  else if(cfgInfo && cfgInfo.mod && typeof NX_VER === 'string' && cfgInfo.mod !== NX_VER)
    showLoadMsg('warn', 'El mod instalado en «' + cfgRoot.name + '» es la v' + cfgInfo.mod + ' y este configurador es de la v' + NX_VER + ': puede faltar o sobrar alguna opción. Usa el configurador de tu versión o actualiza el mod con Actualizar.cmd.');
  updateCfgBtn();
}
// nombre para ensenar de la carpeta conectada: DCS\Config si se sabe cual es
function dirLabel(){ return !cfgDir ? '' : cfgMirrors.length ? [cfgRoot.name].concat(cfgMirrors.map(m => m.name)).join(' + ') : cfgRoot ? cfgRoot.name + '\\' + cfgDir.name : cfgDir.name; }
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
    clearLoadMsg();
    await pfAttach(dir, { autoload:true });
    await idbSet('dir', dir);
    toast('Carpeta conectada');
  }catch(e){ if(e.name === 'C6DFolder') showLoadMsg('err', e.message); else if(e.name !== 'AbortError') showLoadMsg('err', 'No se pudo conectar la carpeta: ' + e.message); }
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
  if(!vwChangeList(kind).length && !vwCustom(kind).length && !hdChanges(kind).length){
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
  if(F.base && !vwChangeList(kind).length && !vwCustom(kind).length && !hdChanges(kind).length){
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
