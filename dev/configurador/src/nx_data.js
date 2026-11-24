/* =====================================================================
   Configurador nuevo (nx): Marcadores y DCS con el mismo esquema que el resto.
   La logica (leer, escribir, mover, deshacer) es la de ui_bm.js, ui_rt.js, ui_d.js y ui_hd.js; aqui solo va la pintura:
   se elige un archivo (mapa, avion) con fichas, cada elemento es una fila corta y sus campos se abren con «Editar».
   ===================================================================== */
NX.bm = { free:null, obj:null, rt:null, form:null };       // archivo elegido de cada tipo y formulario de archivo nuevo abierto
NX.hd = null;                                              // avion elegido en «Cabeza en cabina»
const NXO = new WeakSet();                                 // filas abiertas (marcadores, recorridos, keyframes)
const nxR = (v, d) => String(+(+v).toFixed(d));
const nxSp = s => String(s).replace(/_/g, ' ');

/* ---------- piezas comunes ---------- */
function nxBmEnsure(){
  if(bmGroups !== null) return;
  if(cfgDir && !bmErr){ if(!bmLoading) bmRefresh(); } else bmGroups = [];
}
function nxBmTop(){
  const k = [];
  if(!hasFS) k.push(note('warn', 'info', BM.noFS));
  else if(!cfgDir) k.push(note('warn', 'info', h('div', {}, BM.needDir), h('div', { class:'btnrow' }, h('button', { type:'button', class:'btn primary', onclick:pfConnect }, svg('folder'), pfNeedsPerm ? 'Reconectar carpeta (permiso)…' : 'Conectar carpeta Config…'))));
  if(bmErr) k.push(note('err', 'warn', bmErr));
  return k;
}
/* fichas para elegir un archivo */
function nxPick(list, cur, label, count, onPick, addLabel, onAdd, addOn){
  return h('div', { class:'nxpick', role:'group' },
    ...list.map(x => h('button', { type:'button', class:'nxpk', 'aria-pressed':String(x === cur), onclick: () => onPick(x) },
      label(x), h('small', {}, String(count(x))), x.dirty ? h('span', { class:'nxdot', title:'Con cambios sin guardar' }) : null)),
    addLabel ? h('button', { type:'button', class:'nxpk add', 'aria-pressed':String(!!addOn), onclick:onAdd }, addLabel) : null);
}
function nxNewForm(ph, listId, hint, onOk, onCancel){
  const nm = h('input', { type:'text', id:'nxNewName', list:listId, autocomplete:'off', spellcheck:'false', placeholder:ph, 'aria-label':ph });
  nm.addEventListener('keydown', ev => { if(ev.key === 'Enter') onOk(nm.value); if(ev.key === 'Escape') onCancel(); });
  return h('div', { class:'nxform' },
    h('div', {}, nm, h('button', { type:'button', class:'btn primary', id:'nxNewOk', onclick: () => onOk(nm.value) }, 'Crear'), h('button', { type:'button', class:'btn', onclick:onCancel }, 'Cancelar')),
    hint ? h('p', { class:'nxsub' }, hint) : null);
}
const nxB = (t, tip, fn, cls, dis) => h('button', { type:'button', class:'btn sm' + (cls ? ' ' + cls : ''), title:tip, 'aria-label':tip, disabled:dis, onclick:fn }, t);
function nxToggle(obj, what){
  const open = NXO.has(obj);
  return h('button', { type:'button', class:'btn sm nxtog', 'aria-expanded':String(open), 'aria-label':(open ? 'Cerrar ' : 'Editar ') + what, onclick: () => { if(open) NXO.delete(obj); else NXO.add(obj); renderMain(); } }, open ? 'Cerrar' : 'Editar');
}
/* barra de un archivo: anadir, descartar, exportar y su ruta */
function nxFileBar(o){
  const tag = h('span', { class:'nxtag warn', hidden:!o.f.dirty }, 'sin guardar');
  const ds = h('button', { type:'button', class:'btn sm', disabled:!o.f.dirty, onclick:o.discard }, 'Descartar cambios');
  bmMarkFns.push(() => { tag.hidden = !o.f.dirty; ds.disabled = !o.f.dirty; });
  return h('div', { class:'nxfbar' },
    h('button', { type:'button', class:'btn sm primary', id:o.addId, onclick:o.add }, o.addLabel), ds,
    h('button', { type:'button', class:'btn sm', onclick:o.exp }, svg('down'), 'Exportar'),
    h('span', { class:'nxpath' }, o.path), tag);
}

/* ---------- marcadores (camara libre y a bordo) ---------- */
function nxBmSum(g, e){
  if(!e.pos) return e.legacy ? 'formato antiguo: el mod lo convierte al usarlo' : 'sin posición válida';
  const a = bmAngles(e.dir), zoom = e.fov === undefined ? '' : ' · zoom ' + nxR(e.fov, 1) + '°';
  return g.kind === 'free'
    ? 'altitud ' + nxR(e.pos[1] * 1000, 0) + ' m · rumbo ' + nxR(a.hd, 0) + '°' + zoom
    : 'Delante ' + nxR(e.pos[0] * 1000, 2) + ' · arriba ' + nxR(e.pos[1] * 1000, 2) + ' · derecha ' + nxR(e.pos[2] * 1000, 2) + ' m' + zoom;
}
function nxBmRow(g, e, i){
  const free = g.kind === 'free', open = NXO.has(e) && !!e.pos, n = i + 1;
  const nm = h('input', { type:'text', value:e.name, 'aria-label':'Nombre del marcador ' + n, autocomplete:'off', spellcheck:'false', class:'nxname' });
  nm.addEventListener('input', () => { if(e.name === nm.value) return; e.name = nm.value; bmTouch(g); });
  const sum = h('small', { class:'nxrsum' }, nxBmSum(g, e));
  bmMarkFns.push(() => { sum.textContent = nxBmSum(g, e); });
  const row = h('div', { class:'nxrow' + (open ? ' open' : '') },
    h('span', { class:'nxnum', title:free ? 'Número para «Ir a marcador N» (Touch Portal)' : 'Posición en la lista' }, String(n)), nm, sum,
    h('span', { class:'nxract' },
      nxB('↑', 'Subir el marcador ' + n, () => bmMove(g, i, -1), '', i === 0), nxB('↓', 'Bajar el marcador ' + n, () => bmMove(g, i, 1), '', i === g.entries.length - 1),
      e.pos ? nxToggle(e, 'el marcador ' + n) : nxB('Quitar', 'Quitar el marcador ' + n, () => bmDel(g, i), 'danger')));
  if(!open) return [row];
  const edge = h('input', { type:'text', value:bmEdge(e), class:'bmedge', autocomplete:'off', spellcheck:'false', 'aria-label':'Posición en formato de DCS del marcador ' + n });
  const P = k => v => { if(Math.abs(e.pos[k] * 1000 - v) < 1e-6) return; e.pos[k] = v / 1000; edge.value = bmEdge(e); edge.removeAttribute('aria-invalid'); bmTouch(g); };
  const A = k => v => { const a = bmAngles(e.dir); if(Math.abs(a[k] - v) < 1e-6) return; a[k] = v; e.dir = bmDir(a.hd, a.pt); edge.value = bmEdge(e); bmTouch(g); };
  const ang = bmAngles(e.dir);
  edge.addEventListener('change', () => {
    const p = bmParseEdge(edge.value);
    edge.setAttribute('aria-invalid', String(!p));
    if(!p){ toast('Formato: -camera x y z -cameradir dx dy dz (posición en km)'); return; }
    if(bmEdge({ pos:p.pos, dir:p.dir }) === bmEdge(e)) return;
    e.pos = p.pos; e.dir = p.dir; g.dirty = true; bmPaint(); derived();
  });
  return [row, h('div', { class:'nxedit' },
    h('div', { class:'nxgrid' },
      bmNum(free ? 'X (norte)' : 'Delante', nxR(e.pos[0] * 1000, 2), 'any', P(0), { unit:'m' }),
      bmNum(free ? 'Altitud' : 'Arriba', nxR(e.pos[1] * 1000, 2), 'any', P(1), { unit:'m' }),
      bmNum(free ? 'Z (este)' : 'Derecha', nxR(e.pos[2] * 1000, 2), 'any', P(2), { unit:'m' }),
      bmNum(free ? 'Rumbo' : 'Rumbo (rel.)', nxR(ang.hd, 2), 'any', A('hd'), { unit:'°', min:-360, max:360 }),
      bmNum('Cabeceo', nxR(ang.pt, 2), 'any', A('pt'), { unit:'°', min:-90, max:90 }),
      bmNum('Zoom (FOV)', e.fov === undefined ? '' : nxR(e.fov, 2), 'any', v => { if(e.fov === v) return; e.fov = v; edge.value = bmEdge(e); bmTouch(g); }, { unit:'°', min:1, max:170 })),
    h('div', { class:'nxedge' }, h('span', {}, 'Formato de DCS (km)'), edge,
      nxB('Copiar', 'Copiar la posición al portapapeles (formato de DCS)', async () => { try{ await navigator.clipboard.writeText(bmEdge(e)); toast('Posición copiada'); }catch(err){ toast('No se pudo copiar: ' + err.message); } }),
      nxB('Pegar', 'Pegar una posición copiada de DCS', async () => { try{ const t = await navigator.clipboard.readText(); edge.value = t.trim(); edge.dispatchEvent(new Event('change')); }catch(err){ edge.focus(); edge.select(); toast('Pega la posición en el campo con Ctrl+V'); } })),
    h('div', { class:'nxeact' }, nxB('Duplicar', 'Duplicar el marcador ' + n, () => bmDup(g, i)), nxB('Quitar', 'Quitar el marcador ' + n, () => bmDel(g, i), 'danger')))];
}
function nxBmKind(kind){
  nxBmEnsure();
  const free = kind === 'free', L = (bmGroups || []).filter(g => g.kind === kind);
  const g = L.find(x => x.name === NX.bm[kind]) || L[0] || null;
  NX.bm[kind] = g ? g.name : null;
  const form = NX.bm.form === kind, kids = nxBmTop();
  if(bmGroups === null){ kids.push(nxSub('Leyendo los marcadores…')); return kids; }
  kids.push(nxPick(L, g, x => nxSp(x.label), x => x.entries.length, x => { NX.bm[kind] = x.name; NX.bm.form = null; renderMain(); },
    free ? '＋ Otro mapa' : '＋ Otro avión', () => { NX.bm.form = form ? null : kind; renderMain('nxNewName'); }, form));
  if(form) kids.push(nxNewForm(free ? 'Mapa (p. ej. Caucasus)' : 'Tipo de avión (p. ej. F-16C_50)', free ? 'dl-maps' : null,
    free ? 'El nombre del mapa como lo llama DCS (Caucasus, PersianGulf, Syria, Nevada, Normandy, SinaiMap, Kola…): el de los archivos CameraBookmarks<Mapa>.lua.'
         : 'El tipo de unidad como lo llama DCS (p. ej. F-16C_50 o FA-18C_hornet): el nombre de su archivo en CameraObject.',
    v => { if(bmCreate(kind, v)){ const x = bmGroups.find(q => bmKey(q.kind, q.name) === bmKey(kind, bmFileOf(kind, String(v).trim()))); if(x){ NX.bm[kind] = x.name; x.entries.forEach(e => NXO.add(e)); } NX.bm.form = null; renderMain(); } },
    () => { NX.bm.form = null; renderMain(); }));
  if(!g){ kids.push(nxSub(free ? 'No hay marcadores de cámara libre. Guárdalos en el juego con el botón «Guardar marcador», o crea aquí el archivo de un mapa.' : 'No hay cámaras a bordo. Guárdalas en el juego desde la vista a bordo, o crea aquí el archivo de un avión.')); return kids; }
  kids.push(g.entries.length ? h('div', { class:'nxrows', id:'nxRows' }, ...g.entries.flatMap((e, i) => nxBmRow(g, e, i))) : nxSub('Sin marcadores. Al guardar queda la lista vacía.'),
    nxFileBar({ f:g, addId:'nxBmAdd', addLabel:'＋ Añadir marcador', path:BM_SUB[g.kind] + '\\' + g.name + (g.legacyFile ? ' · formato antiguo' : ''),
      add: () => { const e = bmBlank(g); g.entries.push(e); NXO.add(e); g.dirty = true; renderMain(); const r = $$('#nxRows .nxname'); const l = r[r.length - 1]; if(l){ l.focus(); l.select(); } },
      discard: () => bmDiscard(g), exp: () => bmExport(g) }));
  return kids;
}

/* ---------- recorridos ---------- */
function nxRtKeySum(r, k, i){
  const a = rtAngles(k);
  const sp = rtShort(Math.round(rtSpeed(r, i) * 10) / 10) + ' m/s';
  return (i === 0 ? 'viaje inicial ' + rtShort(k.t) + ' s' + (r.loop ? ' · cierre ' + sp : '') : sp) + ' · altitud ' + nxR(k.pos[1], 0) + ' m · rumbo ' + nxR(a.hd, 0) + '°' + (k.fov === undefined ? '' : ' · zoom ' + nxR(k.fov, 1) + '°');
}
function nxRtRouteSum(r){
  const n = r.keys.length;
  return n + (n === 1 ? ' keyframe' : ' keyframes') + (n >= 2 ? ' · unos ' + rtShort(Math.round(rtLen(r))) + ' s' + (r.loop ? ' por vuelta' : '') : n === 1 ? ' · va a él como a un marcador' : ' · añádelos en el juego (Touch Portal) o aquí');
}
function nxRtKey(f, r, k, i){
  const open = NXO.has(k), n = i + 1;
  const sum = h('small', { class:'nxrsum' }, nxRtKeySum(r, k, i));
  bmMarkFns.push(() => { sum.textContent = nxRtKeySum(r, k, i); });
  const row = h('div', { class:'nxrow key' + (open ? ' open' : '') },
    h('span', { class:'nxnum', title:'Keyframe ' + n }, String(n)), sum,
    h('span', { class:'nxract' },
      nxB('↑', 'Subir el keyframe ' + n, () => rtMove(r.keys, i, -1, f), '', i === 0), nxB('↓', 'Bajar el keyframe ' + n, () => rtMove(r.keys, i, 1, f), '', i === r.keys.length - 1),
      nxToggle(k, 'el keyframe ' + n)));
  if(!open) return [row];
  const P = j => v => { if(Math.abs(k.pos[j] - v) < 1e-6) return; k.pos[j] = v; rtTouch(f); };
  const A = w => v => { const a = rtAngles(k); if(Math.abs(a[w] - v) < 1e-6) return; a[w] = v; rtSetAngles(k, a.hd, a.pt, a.rl); rtTouch(f); };
  const ang = rtAngles(k);
  return [row, h('div', { class:'nxedit' },
    h('div', { class:'nxgrid g8' },
      (i > 0 || r.loop) ? bmNum(i === 0 ? 'Velocidad del cierre' : 'Velocidad', nxR(rtSpeed(r, i), 1), 'any', v => { if(k.v === v) return; k.v = v; rtTouch(f); }, { unit:'m/s', min:0.1, max:5000 }) : null,
      bmNum(i === 0 ? 'Viaje inicial' : 'Si solo gira', nxR(k.t, 3), 'any', v => { if(k.t === v) return; k.t = v; rtTouch(f); }, { unit:'s', min:0.2, max:3600 }),
      bmNum('X (norte)', nxR(k.pos[0], 2), 'any', P(0), { unit:'m' }),
      bmNum('Altitud', nxR(k.pos[1], 2), 'any', P(1), { unit:'m' }),
      bmNum('Z (este)', nxR(k.pos[2], 2), 'any', P(2), { unit:'m' }),
      bmNum('Rumbo', nxR(ang.hd, 2), 'any', A('hd'), { unit:'°', min:-360, max:360 }),
      bmNum('Cabeceo', nxR(ang.pt, 2), 'any', A('pt'), { unit:'°', min:-89.9, max:89.9 }),
      bmNum('Alabeo', nxR(ang.rl, 2), 'any', A('rl'), { unit:'°', min:-180, max:180 }),
      bmNum('Zoom (FOV)', k.fov === undefined ? '' : nxR(k.fov, 2), 'any', v => { if(k.fov === v) return; k.fov = v; rtTouch(f); }, { unit:'°', min:1, max:170 })),
    h('p', { class:'nxsub' }, (i === 0 ? '«Viaje inicial»: segundos desde donde esté la cámara hasta este keyframe.' + (r.loop ? ' «Velocidad del cierre»: la del tramo que vuelve del último keyframe a este.' : '')
      : '«Velocidad»: la del tramo que llega aquí desde el keyframe ' + i + ' (entre dos tramos cambia poco a poco, en los segundos de «Transición» del recorrido). «Si solo gira»: lo que dura el tramo si los dos keyframes están en el mismo sitio.')
      + ' La cámara no pasa exactamente por los keyframes de en medio: la curva los redondea.'),
    h('div', { class:'nxeact' }, nxB('Duplicar', 'Duplicar el keyframe ' + n, () => { const c = rtCopyKey(k); r.keys.splice(i + 1, 0, c); rtChange(f); }), nxB('Quitar', 'Quitar el keyframe ' + n, () => rtDel(r.keys, i, f, 'Keyframe ' + n), 'danger')))];
}
function nxRtRoute(f, r, ri){
  const open = NXO.has(r), n = ri + 1;
  const nm = h('input', { type:'text', value:r.name, 'aria-label':'Nombre del recorrido ' + n, autocomplete:'off', spellcheck:'false', class:'nxname' });
  nm.addEventListener('input', () => { if(r.name === nm.value) return; r.name = nm.value; rtTouch(f); });
  const sum = h('small', { class:'nxrsum' }, nxRtRouteSum(r));
  bmMarkFns.push(() => { sum.textContent = nxRtRouteSum(r); });
  const lp = h('input', { type:'checkbox', checked:r.loop });
  lp.addEventListener('change', () => { r.loop = lp.checked; rtChange(f); });
  const row = h('div', { class:'nxrow' + (open ? ' open' : '') },
    h('span', { class:'nxnum', title:'Número del recorrido (orden de «Recorrido siguiente / anterior» en Touch Portal)' }, String(n)), nm, sum,
    h('span', { class:'nxract' }, h('label', { class:'nxopt', title:'Al llegar al último keyframe vuelve al primero y sigue' }, lp, 'Bucle'),
      nxB('↑', 'Subir el recorrido ' + n, () => rtMove(f.routes, ri, -1, f), '', ri === 0), nxB('↓', 'Bajar el recorrido ' + n, () => rtMove(f.routes, ri, 1, f), '', ri === f.routes.length - 1),
      nxToggle(r, 'el recorrido ' + n)));
  if(!open) return [row];
  const bl = r.blend !== undefined ? r.blend : rtDefBlend();
  return [row, h('div', { class:'nxedit route' },
    h('div', { class:'nxgrid g8' }, bmNum('Transición', nxR(bl, 2), 'any', v => { if(r.blend === v) return; r.blend = v; rtChange(f); }, { unit:'s', min:0, max:60 })),
    nxSub('«Transición»: segundos en los que la velocidad pasa de la de un tramo a la del siguiente; sin bucle, también lo que tarda en arrancar y en frenar.'),
    r.keys.length ? h('div', { class:'nxrows nxkeys' }, ...r.keys.flatMap((k, i) => nxRtKey(f, r, k, i))) : nxSub('Sin keyframes.'),
    h('div', { class:'nxeact' }, nxB('＋ Añadir keyframe', 'Añadir un keyframe al recorrido ' + n, () => { rtAddKey(f, r); NXO.add(r.keys[r.keys.length - 1]); renderMain(); }, 'primary'),
      nxB('Duplicar recorrido', 'Duplicar el recorrido ' + n, () => { f.routes.splice(ri + 1, 0, { name:r.name + ' (copia)', loop:r.loop, blend:r.blend, keys:r.keys.map(rtCopyKey) }); rtChange(f); }),
      nxB('Quitar recorrido', 'Quitar el recorrido ' + n, () => rtDel(f.routes, ri, f, 'Recorrido «' + r.name + '»'), 'danger')))];
}
function nxRtView(){
  nxBmEnsure();
  const f = rtFiles.find(x => x.name === NX.bm.rt) || rtFiles[0] || null;
  NX.bm.rt = f ? f.name : null;
  const form = NX.bm.form === 'rt', kids = nxBmTop();
  if(bmGroups === null){ kids.push(nxSub('Leyendo los recorridos…')); return kids; }
  kids.push(nxPick(rtFiles, f, x => nxSp(x.map), x => x.routes.length, x => { NX.bm.rt = x.name; NX.bm.form = null; renderMain(); },
    '＋ Otro mapa', () => { NX.bm.form = form ? null : 'rt'; renderMain('nxNewName'); }, form));
  if(form) kids.push(nxNewForm('Mapa (p. ej. Caucasus)', 'dl-maps', 'El nombre del mapa como lo llama DCS.',
    v => { if(rtCreate(v)){ const x = rtFiles.find(q => q.name.toLowerCase() === rtFileOf(String(v).trim()).toLowerCase()); if(x){ NX.bm.rt = x.name; x.routes.forEach(r => NXO.add(r)); } NX.bm.form = null; renderMain(); derived(); } },
    () => { NX.bm.form = null; renderMain(); }));
  if(!f){ kids.push(nxSub('No hay recorridos. Créalos en el juego con Touch Portal (Recorridos → «Añadir keyframe» en la cámara libre) o crea aquí el archivo de un mapa.')); return kids; }
  if(f.bad) kids.push(note('warn', 'warn', f.bad + ' keyframe(s) no válidos en el archivo: se quitan al guardar.'));
  kids.push(f.routes.length ? h('div', { class:'nxrows', id:'nxRows' }, ...f.routes.flatMap((r, ri) => nxRtRoute(f, r, ri))) : nxSub('Sin recorridos.'),
    nxFileBar({ f, addId:'nxRtAdd', addLabel:'＋ Nuevo recorrido', path:'Bookmarks\\' + f.name,
      add: () => { const r = { name:'Recorrido ' + (f.routes.length + 1), loop:false, keys:[] }; f.routes.push(r); NXO.add(r); rtChange(f); },
      discard: () => rtDiscard(f), exp: () => { triggerDownload(rtSerialize(f), f.name); toast('Exportado ' + f.name); } }));
  return kids;
}

/* ---------- archivos ---------- */
function nxBmFiles(){
  nxBmEnsure();
  const kids = nxBmTop(), G = bmGroups || [];
  const inp = h('input', { type:'file', accept:'.lua,text/plain', multiple:true, hidden:true, id:'nxBmIn' });
  inp.addEventListener('change', async ev => {
    const fs = [...ev.target.files]; ev.target.value = ''; if(!fs.length) return;
    const rt = [], bm = [];
    for(const f of fs) (/Camera6DOF_Recorridos\s*=/.test(await f.text()) ? rt : bm).push(f);
    if(bm.length) await bmImport(bm);
    if(rt.length) await rtImport(rt);
  });
  if(cfgDir) kids.push(nxSub('Carpeta: ' + cfgDir.name + '\\View\\Bookmarks'));
  kids.push(h('div', { class:'btnrow' },
    cfgDir ? h('button', { type:'button', class:'btn sm', id:'bmRefresh', onclick:bmRefresh }, 'Volver a leer la carpeta') : null,
    h('button', { type:'button', class:'btn sm', id:'bmImport', onclick: () => inp.click() }, svg('open'), 'Importar archivos…'),
    h('button', { type:'button', class:'btn sm', id:'bmExportAll', onclick: async () => { await bmExportAll(); for(const f of rtFiles){ triggerDownload(rtSerialize(f), f.name); await new Promise(r => setTimeout(r, 250)); } } }, svg('down'), 'Exportar todos'), inp));
  const row = (name, what, path, n, f, go, exp, dis) => h('div', {},
    h('div', { class:'grow' }, h('b', {}, name), h('small', {}, what + ' · ' + n + ' · ' + path)),
    f.dirty ? h('span', { class:'nxtag warn' }, f.isNew ? 'nuevo, sin guardar' : 'sin guardar') : null,
    f.dirty ? h('button', { type:'button', class:'btn sm', onclick:dis }, 'Descartar') : null,
    h('button', { type:'button', class:'btn sm', onclick:exp }, 'Exportar'), h('button', { type:'button', class:'btn sm', onclick:go }, 'Abrir'));
  const open = (it, key, name) => () => { NX.item.marcadores = it; NX.bm[key] = name; renderMain(); };
  const rows = [
    ...G.filter(g => g.kind === 'free').map(g => row(nxSp(g.label), 'Cámara libre', 'terrains\\' + g.name, g.entries.length + ' marcador(es)', g, open('libre', 'free', g.name), () => bmExport(g), () => bmDiscard(g))),
    ...G.filter(g => g.kind === 'obj').map(g => row(nxSp(g.label), 'Cámaras a bordo', 'CameraObject\\' + g.name, g.entries.length + ' cámara(s)', g, open('bordo', 'obj', g.name), () => bmExport(g), () => bmDiscard(g))),
    ...rtFiles.map(f => row(nxSp(f.map), 'Recorridos', f.name, f.routes.length + ' recorrido(s)', f, open('rutas', 'rt', f.name), () => { triggerDownload(rtSerialize(f), f.name); toast('Exportado ' + f.name); }, () => rtDiscard(f)))];
  kids.push(rows.length ? h('div', { class:'nxlist' }, ...rows) : nxSub('No hay ningún archivo todavía.'),
    nxSub('Son archivos de DCS (en su formato): los marcadores de la cámara libre, uno por mapa; las cámaras a bordo, uno por tipo de avión, los mismos que usa la vista de objeto de DCS; y los recorridos, uno por mapa. La primera vez que se guarda uno que no era del mod, se deja una copia (.c6d_backup).'));
  return kids;
}
const nxBmCount = k => bmGroups ? bmGroups.filter(g => g.kind === k).reduce((a, g) => a + g.entries.length, 0) : null;
const nxBmLive = test => () => test() ? ['sin guardar', 'warn'] : null;
function nxMarcadores(){
  const cnt = v => v == null ? '' : String(v);
  return [
    { k:'libre', n:'Cámara libre', tag:cnt(nxBmCount('free')), live:nxBmLive(() => (bmGroups || []).some(g => g.kind === 'free' && g.dirty)), body: () => [h('h3', { class:'nxt' }, 'Marcadores de la cámara libre'),
      nxSub('Posiciones guardadas en el mapa, un archivo por mapa. La cámara viaja de una a otra; el número de cada una es el de «Ir a marcador N» en Touch Portal.'),
      nxSec('Botones'), ...NX_BM_BTN.map(p => nxBtn(p)), nxSec('Ajustes'), nxF(['bookmarks.duration', 'Tiempo del viaje a un marcador']),
      nxSec('Marcadores guardados'), ...nxBmKind('free'),
      nxMore([[h('p', { class:'nxsub' }, 'Posición en metros en el mundo de DCS: X hacia el norte, altitud sobre el nivel del mar y Z hacia el este. Rumbo en grados desde el norte (90 = este); cabeceo negativo = mirando hacia abajo. La cámara llega nivelada (sin alabeo). «Formato de DCS» es la misma posición en kilómetros, como la escribe DCS: se puede pegar ahí una copiada del juego.')]], 'Qué significa cada campo', true)] },
    { k:'bordo', n:'Cámaras a bordo', tag:cnt(nxBmCount('obj')), live:nxBmLive(() => (bmGroups || []).some(g => g.kind === 'obj' && g.dirty)), body: () => [h('h3', { class:'nxt' }, 'Cámaras a bordo'),
      nxSub('Posiciones fijas en el avión, un archivo por tipo de avión. Son las de la vista «A bordo» (Funciones → Vista de avión). En esa vista, los botones de los marcadores guardan y recorren estas cámaras.'),
      nxSec('Cámaras guardadas'), ...nxBmKind('obj'),
      nxMore([[h('p', { class:'nxsub' }, 'Posición respecto al avión, en metros (delante, arriba, derecha), y orientación respecto a él.')]], 'Qué significa cada campo', true)] },
    { k:'rutas', n:'Recorridos', tag:rtFiles.length ? String(rtFiles.reduce((a, f) => a + f.routes.length, 0)) : '', live:nxBmLive(() => rtFiles.some(f => f.dirty)), body: () => [h('h3', { class:'nxt' }, 'Recorridos'),
      nxSub('La cámara pasa sola por una lista de keyframes con una curva suave, un archivo por mapa. Se crean en el juego desde Touch Portal; aquí se retocan.'),
      nxSec('Ajustes'), nxF(['bookmarks.route_speed', 'Velocidad de un keyframe nuevo']), nxF(['bookmarks.route_blend', 'Transición entre tramos']), nxF(['bookmarks.route_time', 'Viaje inicial y giro de un keyframe nuevo']), nxSec('Recorridos guardados'), ...nxRtView(),
      nxMore([[h('p', { class:'nxsub' }, 'Cada keyframe guarda la posición, la orientación (con alabeo) y el zoom, y los segundos que se tarda en llegar a él desde el anterior. El tiempo del primero es el viaje desde donde esté la cámara y, en bucle, también el tramo del último al primero.')]], 'Qué significa cada campo', true)] },
    { k:'archivos', n:'Archivos', tag:bmGroups ? String(bmGroups.length + rtFiles.length) : '', body: () => [h('h3', { class:'nxt' }, 'Archivos de marcadores'), nxSub('Todos los archivos de marcadores y recorridos: importar, exportar y volver a leer.'), ...nxBmFiles()] },
  ];
}

/* ---------- DCS: View.lua y Server.lua ---------- */
function nxVwNames(kind){
  const F = VW[kind], seen = new Set(), names = [];
  if(F.a) for(const it of F.a.items) if(!seen.has(it.name) && (typeof it.value === 'number' || typeof it.value === 'boolean')){ seen.add(it.name); names.push(it.name); }
  return names;
}
function nxVwMine(kind, gk){
  const cat = VW_CAT[kind], order = Object.keys(cat);
  const mine = nxVwNames(kind).filter(n => (cat[n] ? cat[n][0] : 'other') === gk);
  if(gk !== 'other') mine.sort((a, b) => order.indexOf(a) - order.indexOf(b));
  return mine;
}
const nxVwGo = () => h('button', { type:'button', class:'lnk', onclick: () => { NX.item.dcs = 'carpetas'; renderMain(); } }, 'Carpetas y guardado');
function nxVwNeed(kind){
  return VW[kind].a ? null : note('warn', 'info', h('b', {}, 'Falta ' + VW_FILES[kind] + '. '), 'Conecta la instalación de DCS (para leer el original) o la carpeta Config (si ya tienes una copia) en ', nxVwGo(), '.');
}
const nxVwN = (kind, names) => { const n = vwChangeList(kind).filter(c => names.includes(c.name)).length; return n ? [n + (n === 1 ? ' cambiado' : ' cambiados'), 'warn'] : null; };
function nxVwGroup(kind, gk, gt){
  vwKind = kind;
  const cat = VW_CAT[kind], mine = nxVwMine(kind, gk);
  return [h('h3', { class:'nxt' }, gt), nxSub(VW_GDESC[gk] + ' Son de ' + VW_FILES[kind] + ', del juego: valen al reiniciar DCS.'), nxVwNeed(kind),
    ...mine.map(n => vwRow(kind, n, cat[n] || ['other', n, '', null, null, null])),
    VW[kind].a && !mine.length ? nxSub('Este archivo no tiene parámetros de este grupo.') : null];
}
/* un archivo de DCS (View.lua o Server.lua): como esta, que se puede hacer con el y que difiere del original */
function nxVwFile(kind){
  const F = VW[kind], file = VW_FILES[kind], cat = VW_CAT[kind];
  const act = fn => () => { vwKind = kind; fn(); };
  const ch = F.cur == null ? [] : vwChangeList(kind), cu = F.cur == null ? [] : vwCustom(kind), hc = F.cur == null ? [] : hdChanges(kind), n = ch.length + cu.length + hc.length;
  const kids = [h('div', { class:'nxfh' }, h('b', {}, file),
    F.dirty ? h('span', { class:'nxtag warn' }, 'sin guardar') : null,
    h('span', { class:'nxtag' + (n ? ' on' : '') }, F.cur == null ? 'sin leer' : !F.base ? 'sin original para comparar' : n ? n + (n === 1 ? ' cambio' : ' cambios') + ' respecto al original' : 'igual que el original'))];
  kids.push(h('p', { class:'nxsub' },
    'Instalación: ' + (!instDir ? 'sin conectar' : !F.base ? 'no encontrado (Config\\View\\' + file + ')' : F.instMod ? 'modificado por ti (original guardado en ' + file + '.c6d_original)' : 'original') +
    ' · Saved Games: ' + (!cfgDir ? 'sin conectar' : F.savedText != null ? 'hay copia tuya (DCS usa esa)' : 'sin copia (DCS usa el de la instalación)')));
  if(F.cur == null) return h('div', { class:'nxfile', 'data-k':kind }, ...kids);
  /* avisos: copia desfasada, funciones propias */
  const d = vwDrift(kind), lst = a => a.slice(0, 8).join(', ') + (a.length > 8 ? ' … (+' + (a.length - 8) + ')' : '');
  if(d){
    if(d.stale || d.missing.length) kids.push(note('warn', 'warn', h('b', {}, 'Tu copia está desfasada respecto al original. '),
      d.stale ? 'DCS ha cambiado ' + file + ' desde que guardaste tu copia. ' : '',
      d.missing.length ? 'Faltan en tu copia ' + d.missing.length + ' parámetros del original: ' + lst(d.missing) + '. ' : '',
      d.extra.length ? 'Y tiene otros que ya no existen en el original: ' + lst(d.extra) + '. ' : '',
      'Mientras exista tu copia, DCS ignora las novedades del original. ',
      h('div', { class:'btnrow', style:'margin-top:8px' }, h('button', { type:'button', class:'btn', onclick:act(vwRebuild) }, 'Reconstruir desde el original conservando mis valores'))));
    else if(d.extra.length) kids.push(note('warn', 'warn', 'Tu copia tiene parámetros que no existen en el original: ' + lst(d.extra) + '.'));
    if(d.custom.length) kids.push(note('', 'info', 'Tu copia incluye funciones propias (' + d.custom.join(', ') + '): no se editan aquí, pero se conservan al guardar y al reconstruir.'));
  }
  if(ui.vwNote && ui.vwNote.kind === kind && ui.vwNote.text) kids.push(note('warn', 'warn', ui.vwNote.text));
  kids.push(h('div', { class:'btnrow' },
    F.dirty ? h('button', { type:'button', class:'btn sm', onclick:act(vwDiscard) }, 'Descartar lo no guardado') : null,
    F.base && n ? h('button', { type:'button', class:'btn sm', onclick:act(vwRestoreAllToOrig) }, 'Dejar todo como el original') : null,
    h('button', { type:'button', class:'btn sm', onclick: () => vwDownload(kind) }, svg('down'), 'Descargar'),
    F.savedText != null ? h('button', { type:'button', class:'btn sm danger', 'data-a':'delcopy', onclick: () => vwDelCopy(kind) }, 'Eliminar mi copia de Saved Games') : null,
    F.instMod ? h('button', { type:'button', class:'btn sm danger', 'data-a':'restinst', onclick: () => vwRestoreInst(kind) }, 'Restaurar original de la instalación') : null));
  /* lo que difiere del original, plegado */
  if(n){
    const rows = [];
    for(const c of ch){
      const m = cat[c.name], it = F.a.last.get(c.name), bi = F.base && F.base.last.get(c.name), canRev = bi && it && bi.expr !== it.expr;
      rows.push(h('div', { class:'chg' }, h('div', {}, h('b', {}, m ? m[1] : c.name), m ? h('code', {}, c.name) : null),
        h('div', { class:'vals' }, h('s', {}, fshow(c.from)), ' → ', h('b', {}, fshow(c.to))),
        canRev ? h('button', { type:'button', class:'btn sm', 'aria-label':'Volver al original: ' + (m ? m[1] : c.name), onclick: () => { vwSet(kind, c.name, bi.expr); renderMain(); } }, 'Volver al original') : h('span', { class:'hint' }, 'calculado')));
    }
    for(const c of hc) rows.push(h('div', { class:'chg' }, h('div', {}, h('b', {}, 'Límites de la cabeza'), h('code', {}, c.name)),
      h('div', { class:'vals' }, c.added ? 'bloque añadido' : 'cambiado', c.lim ? ' · x ' + c.lim.x.map(hdF).join('/') + ' y ' + c.lim.y.map(hdF).join('/') + ' z ' + c.lim.z.map(hdF).join('/') : ''),
      h('button', { type:'button', class:'btn sm', onclick: () => hdRevert(c.name) }, c.added ? 'Quitar' : 'Volver al original')));
    for(const fn of cu) rows.push(h('div', { class:'chg' }, h('div', {}, h('b', {}, 'Función propia'), h('code', {}, fn + '()')), h('div', { class:'vals' }, 'se conserva'), h('span', {})));
    const key = 'vwchg_' + kind, dl = h('details', { class:'nxmore' }, h('summary', {}, 'Ver ' + (n === 1 ? 'el cambio' : 'los ' + n + ' cambios') + ' respecto al original'), h('div', {}, ...rows));
    dl.open = !!ui.open[key]; dl.addEventListener('toggle', () => { ui.open[key] = dl.open; });
    kids.push(dl);
  }
  /* el archivo que se guardaria */
  const pre = h('pre', { class:'codebox', tabindex:'0', 'aria-label':'Archivo resultante: ' + file });
  const pv = h('details', { class:'nxmore' }, h('summary', {}, 'Ver el archivo resultante'), h('div', { class:'mfd' }, h('div', { class:'mfd-h' }, h('span', {}, file), h('small', {}, F.baseText != null ? 'líneas distintas del original resaltadas' : 'sin original para comparar')), pre));
  pv.addEventListener('toggle', () => { if(!pv.open) return;
    const out = vwOutText(kind).split(/\r?\n/), base = new Set(F.baseText != null ? F.baseText.split(/\r?\n/) : []), hasB = F.baseText != null;
    pre.innerHTML = out.map((l, i) => '<span class="l' + (hasB && i > 0 && !base.has(l) ? ' diff' : '') + '">' + (hl(l) || ' ') + '</span>').join(''); });
  kids.push(pv);
  return h('div', { class:'nxfile', 'data-k':kind }, ...kids);
}
function nxVwFolders(){
  return [h('h3', { class:'nxt' }, 'Carpetas y guardado'),
    nxSub('DCS carga View.lua y Server.lua de su instalación; si hay una copia completa en Saved Games\\DCS\\Config\\View, usa esa en su lugar.'),
    h('div', { id:'vwMsg', role:'alert', hidden:true }),
    nxSec('Carpetas'),
    h('div', { class:'nxlist' },
      h('div', {}, h('div', { class:'grow' }, h('b', {}, 'Instalación de DCS'), h('small', {}, !hasFS ? 'Este navegador no permite acceder a carpetas. Usa Chrome o Edge.' : instNeedsPerm ? 'Carpeta recordada: pulsa «Reconectar» y acepta el permiso.' : !instDir ? 'La carpeta de DCS (p. ej. M:\\Juegos\\DCS World). Solo se lee, salvo que guardes en la instalación.' : instDir.name)),
        h('button', { type:'button', class:'btn sm' + (instDir ? '' : ' primary'), id:'vwInstBtn', onclick:vwConnectInst }, svg('folder'), instNeedsPerm ? 'Reconectar…' : instDir ? 'Cambiar…' : 'Conectar…')),
      h('div', {}, h('div', { class:'grow' }, h('b', {}, 'Carpeta Config de Saved Games'), h('small', {}, !cfgDir ? 'La misma Saved Games\\DCS\\Config de la configuración del mod.' : cfgDir.name + '\\View')),
        h('button', { type:'button', class:'btn sm' + (cfgDir ? '' : ' primary'), id:'vwCfgBtn', onclick: () => pfConnect() }, svg('folder'), cfgDir ? 'Cambiar…' : 'Conectar…'))),
    nxSec('Dónde se guarda'),
    h('div', { class:'seg', id:'vwDest', role:'group', 'aria-label':'Dónde guardar' },
      h('button', { type:'button', 'aria-pressed':String(vwDest === 'saved'), onclick: () => vwSetDest('saved') }, 'Saved Games (recomendado)'),
      h('button', { type:'button', 'aria-pressed':String(vwDest === 'inst'), onclick: () => vwSetDest('inst') }, 'Instalación de DCS')),
    vwDest === 'inst'
      ? note('warn', 'warn', h('b', {}, 'Se escribe en el archivo de la instalación de DCS. '), 'Antes de la primera escritura se guarda el original (.c6d_original) y se puede restaurar aquí abajo. Una actualización o reparación de DCS lo sobrescribe, y los servidores con comprobación de integridad podrían rechazar el archivo cambiado. Si existe una copia en Saved Games, DCS usa esa.')
      : note('', 'lock', h('b', {}, 'El archivo de la instalación no se modifica. '), 'Se guarda una copia completa en Saved Games y DCS la usa en lugar del original al reiniciar. Para volver al original basta eliminar tu copia (aquí abajo).'),
    nxSec('Los dos archivos'),
    nxSub('«Guardar copia» (arriba) guarda los que tengan cambios.'),
    nxVwFile('View'), nxVwFile('Server')];
}
function nxVwZoom(){
  vwKind = 'View';
  const zr = n => VW.View.a && VW.View.a.last.get(n) ? vwRow('View', n, VW_CAT.View[n] || ['other', n, '', null, null, null]) : null;
  return [h('h3', { class:'nxt' }, 'Límites del zoom'),
    nxSub('DCS no deja cerrar ni abrir el zoom de la cámara más allá de estos dos límites (el mínimo real es 3°). Para un teleobjetivo más largo, baja el mínimo. Son de View.lua: valen al reiniciar DCS.'),
    nxVwNeed('View'), zr('ExternalViewAngleMin'), zr('ExternalViewAngleMax')];
}
/* la caja de un avion: seis lados y el alabeo (la logica de hdBlockView, de ui_hd.js) */
function nxHdBlock(b, base){
  const F = VW.Server, l = b.lim || hdDefault(F.cur), bl = base && base.lim, c = hdCabOf(b.name);
  const set = (k, i) => v => {
    const now = hdBlocks(F.cur).find(x => x.name === b.name), cl = (now && now.lim) || l;
    const n = { x:cl.x.slice(), y:cl.y.slice(), z:cl.z.slice(), roll:cl.roll };
    if(i == null) n[k] = v; else n[k][i] = v;
    if(now && now.lim && hdLimText(n) === hdLimText(now.lim)) return;
    F.cur = hdSetLimits(F.cur, b.name, n); vwReeval('Server'); F.dirty = true; derived(); upd();
  };
  const changed = () => { const now = hdBlocks(F.cur).find(x => x.name === b.name); return !base || !now || base.text !== now.text; };
  const tag = h('span', { class:'nxtag' }), rv = h('button', { type:'button', class:'btn sm', onclick: () => hdRevert(b.name) }, base ? 'Volver al original' : 'Quitar de Server.lua');
  const upd = () => { const ch = changed(); tag.textContent = !base ? 'añadido' : ch ? 'cambiado' : 'como el original'; tag.className = 'nxtag' + (ch ? ' warn' : ''); rv.hidden = !ch; };
  upd();
  const SIDE = { x:['Atrás', 'Delante'], y:['Abajo', 'Arriba'], z:['Derecha', 'Izquierda'] };
  const fld = (k, i) => { const m = hdMeas(c, k, i), o = bl ? hdF(bl[k][i]) : null;
    const f = bmNum(SIDE[k][i], hdF(l[k][i]), 0.01, set(k, i), { unit:'m', min:-3, max:3 });
    f.append(h('small', { class:'nxfs' }, [m == null ? (c ? 'sin medir' : null) : 'medido ' + hdF(m), o == null ? null : 'original ' + o].filter(Boolean).join(' · ')));
    return f; };
  const roll = bmNum('Alabeo', l.roll == null ? '' : hdF(l.roll), 1, set('roll'), { unit:'°', min:0, max:180 });
  roll.append(h('small', { class:'nxfs' }, bl && bl.roll != null ? 'original ' + hdF(bl.roll) : ''));
  return [h('div', { class:'nxfh nxhdh' }, h('b', {}, b.name), tag, rv),
    b.lim ? null : nxSub('Este avión no tiene caja propia en Server.lua: usa la de serie (la que ves). Si cambias un valor, se le añade.'),
    h('div', { class:'nxgrid g7', id:'nxHdGrid' }, fld('x', 0), fld('x', 1), fld('y', 0), fld('y', 1), fld('z', 0), fld('z', 1), roll),
    nxSub('Metros desde la posición normal de la cabeza.' + (c ? ' «Medido»: hasta dónde llegó la cabeza en el modo cabina' + (c.fecha ? ' (' + c.fecha + ')' : '') + ', con los límites de entonces.' : ' El modo cabina todavía no ha medido este avión.'))];
}
/* un avion medido por el modo cabina que aun no tiene caja en Server.lua */
function nxHdMeasured(n){
  const c = hdCabOf(n), r = c.views ? hdFromViews(c.views) : null, lim = r && !r.err ? r.lim : null;
  return [h('div', { class:'nxfh nxhdh' }, h('b', {}, n), h('span', { class:'nxtag' }, 'de serie'),
      lim ? h('button', { type:'button', class:'btn sm primary', onclick: () => hdAddMeasured(n) }, 'Cambiar su caja') : null),
    nxSub('Medido por el modo cabina' + (c.fecha ? ' (' + c.fecha + ')' : '') + ': ' + hdMeasText(c) + '.'),
    lim ? nxSub('Límites de serie (' + (c.carpeta || 'Views.lua') + '): x ' + lim.x.map(hdF).join(' / ') + ' · y ' + lim.y.map(hdF).join(' / ') + ' · z ' + lim.z.map(hdF).join(' / ') + (lim.roll != null ? ' · alabeo ' + hdF(lim.roll) : '') + '. «Cambiar su caja» los copia a Server.lua para poder ampliarlos.') : null,
    !c.views ? nxSub('El mod no encontró el Views.lua de este avión: añádelo con «＋ Añadir un avión».') : (r && r.err ? nxSub('No se puede copiar su Views.lua: ' + r.err + '.') : null)];
}
/* cabeza en cabina: un avion cada vez */
function nxVwHead(){
  vwKind = 'Server';
  const F = VW.Server;
  const kids = [h('h3', { class:'nxt' }, 'Espacio para mover la cabeza en cabina'),
    nxSub('DCS no deja que la cabeza salga de una caja en la cabina de cada avión (con TrackIR y con el modo cabina del mod). El modo cabina mide esa caja en cada avión que usas; si se queda corta, aquí se amplía. Es de Server.lua: vale al reiniciar DCS.'),
    nxVwNeed('Server')];
  if(F.cur == null) return kids;
  if(cfgDir && hdCab === undefined) setTimeout(hdCabLoad, 0);
  if(hdCabErr) kids.push(note('warn', 'warn', hdCabErr));
  const base = new Map(hdBlocks(F.baseText).map(b => [b.name, b]));
  const blocks = hdBlocks(F.cur).filter(b => b.editable), inS = new Set(blocks.map(b => b.name));
  const meas = Object.keys(hdCab || {}).filter(n => hdCabOf(n) && !inS.has(n)).sort((a, b) => a.localeCompare(b));
  const all = [...blocks.map(b => ({ n:b.name, b, dirty:!base.get(b.name) || base.get(b.name).text !== b.text })), ...meas.map(n => ({ n, m:true }))];
  const add = NX.hd === '+';
  const cur = add ? null : all.find(x => x.n === NX.hd) || all[0] || null;
  if(!add) NX.hd = cur ? cur.n : null;
  kids.push(nxSec('Aviones'), nxPick(all, cur, x => x.n, x => x.m ? 'medido' : hdCabOf(x.n) ? 'medido' : '', x => { NX.hd = x.n; renderMain(); },
    '＋ Añadir un avión', () => { NX.hd = add ? null : '+'; renderMain(); }, add));
  if(add) kids.push(h('div', { class:'nxold nxhd' }, ...hdAddKids().slice(1)));
  else if(!cur) kids.push(nxSub('Server.lua no tiene todavía ningún avión y el modo cabina no ha medido ninguno. Añade uno, o usa el modo cabina en el juego.'));
  else if(cur.b) kids.push(...nxHdBlock(cur.b, base.get(cur.n)));
  else kids.push(...nxHdMeasured(cur.n));
  kids.push(nxMore([[h('p', { class:'nxsub' }, 'La caja son los «limits_6DOF» del avión, en metros respecto a la posición normal de la cabeza: x hacia delante (negativo = atrás), y hacia arriba, z hacia la izquierda (negativo = derecha). «Medido» es hasta dónde llegó la cabeza en el modo cabina con los límites de entonces. Un avión sin bloque propio en Server.lua usa los de su Views.lua: con «Cambiar su caja» se copia aquí para poder cambiarlos.')],
    cfgDir ? [h('div', { class:'btnrow' }, h('button', { type:'button', class:'btn sm', onclick: () => { hdCab = undefined; renderMain(); } }, 'Volver a leer las cabinas medidas'))] : [h('p', { class:'nxsub' }, 'Conecta la carpeta Config para ver las cabinas que ha medido el mod.')]], 'Cómo funciona', true));
  return kids;
}
function nxDcs(){
  const n = k => VW[k].cur == null ? 0 : vwChangeList(k).length + vwCustom(k).length + hdChanges(k).length;
  const st = () => (VW.View.dirty || VW.Server.dirty) ? ['sin guardar', 'warn'] : instDir && cfgDir ? ['conectadas', 'on'] : ['sin conectar', ''];
  const grp = (kind, gk, gt) => { const mine = nxVwMine(kind, gk); return { k:kind + '.' + gk, n:gt.replace(/ \(F2.*\)$/, '').replace(' por tipo de vista', ''), tag:VW[kind].a ? String(mine.length) : '', live: () => nxVwN(kind, mine), body: () => nxVwGroup(kind, gk, gt) }; };
  const full = i => i.tag !== '0';                         // un grupo sin parametros en el archivo cargado no se lista
  const hc = () => { const c = hdChanges('Server').length; return c ? [c + (c === 1 ? ' cambiado' : ' cambiados'), 'warn'] : null; };
  return [
    { k:'carpetas', n:'Carpetas y guardado', live:st, body:nxVwFolders },
    { k:'zoom', n:'Límites del zoom', live: () => nxVwN('View', ['ExternalViewAngleMin', 'ExternalViewAngleMax']), body:nxVwZoom },
    { k:'cabeza', n:'Cabeza en cabina', live:hc, body:nxVwHead },
    { head:'View.lua' }, ...VW_GROUPS.View.map(([gk, gt]) => grp('View', gk, gt)).filter(full),
    { head:'Server.lua' }, ...VW_GROUPS.Server.map(([gk, gt]) => grp('Server', gk, gt)).filter(full),
  ];
}
/* «Guardar» de la cabecera: los dos archivos, si los dos tienen cambios */
async function nxVwSaveAll(){
  const d = Object.keys(VW_FILES).filter(k => VW[k].dirty);
  if(!d.length) return vwSave(vwKind);
  for(const k of d) await vwSave(k);
}
