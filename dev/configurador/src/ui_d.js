/* =====================================================================
   Pestaña View.lua / Server.lua de DCS
   ===================================================================== */
const VW_GDESC = {
  cockpit:'Giro de cabeza con el ratón y el teclado en cabina.',
  ext:'Vistas externas (F2, F3, F4…): zoom, aceleraciones y campo de visión.',
  free:'Cámara libre (F11): velocidades y teclas WASDEQ.',
  fluc:'Temblor de cámara por tipo de vista.',
  srv:'Qué vistas permite el servidor y sus límites.',
  other:'Sin descripción, tal como vienen en el archivo.'
};
let dgroups = [];

function vwSet(kind, name, raw, src){
  const F = VW[kind]; F.cur = luaPatch(F.cur, name, raw); vwReeval(kind); F.dirty = true;
  vwBinds.forEach(f => f(src));
  derived();
}
function vwRow(kind, name, meta){
  const path = kind + '/' + name;
  const [, label, help, min, max, step, unit] = meta;
  const isBool = typeof get(path) === 'boolean';
  const ctl = isBool ? swControl(path, {}) : numControl(path, label, min, max, step, { unit, free:true });
  return shell(label, help, ctl, path, { code: label !== name ? name : null, unit });
}
function vwConnBlock(kind){
  const F = VW[kind], file = VW_FILES[kind];
  const instTxt = !hasFS ? 'Este navegador no permite acceder a carpetas. Usa Chrome o Edge.' : instNeedsPerm ? 'Carpeta recordada: pulsa «Reconectar» y acepta el permiso.' : !instDir ? 'Elige la carpeta de DCS (p. ej. M:\\Juegos\\DCS World). Solo se lee, salvo que guardes en la instalación.' : instDir.name + ' · ' + file + ': ' + (!F.base ? 'NO encontrado (busco Config\\View\\' + file + ')' : F.instMod ? 'modificado por ti (original guardado en ' + file + '.c6d_original)' : 'original');
  const cfgTxt = !cfgDir ? 'La misma carpeta Saved Games\\DCS\\Config que usan los perfiles.' : cfgDir.name + '\\View\\' + file + ': ' + (F.savedText != null ? 'hay copia tuya' : 'sin copia (DCS usa el original)');
  return h('div', { class:'connbar' },
    h('div', { class:'conn' }, h('button', { type:'button', class:'btn cfg' + (instDir ? '' : ' primary'), id:'vwInstBtn', 'aria-pressed':String(!!instDir && !instNeedsPerm), onclick:vwConnectInst }, svg('folder'),
      instNeedsPerm ? 'Reconectar instalación (permiso)…' : instDir ? 'Cambiar carpeta de instalación…' : 'Conectar instalación de DCS…'), h('p', { class:'hint', id:'vwInstInfo' }, instTxt)),
    h('div', { class:'conn' }, h('button', { type:'button', class:'btn cfg' + (cfgDir ? '' : ' primary'), id:'vwCfgBtn', 'aria-pressed':String(!!cfgDir), onclick: () => pfConnect() }, svg('folder'),
      cfgDir ? 'Cambiar carpeta Config…' : 'Conectar carpeta Config…'), h('p', { class:'hint', id:'vwCfgInfo' }, cfgTxt)));
}
function renderDcs(){
  const kind = vwKind, F = VW[kind], file = VW_FILES[kind];
  const seg = h('div', { class:'seg', id:'vwSeg', role:'group', 'aria-label':'Archivo a editar' },
    Object.keys(VW_FILES).map(k => h('button', { type:'button', 'data-k':k, 'aria-pressed':String(k === kind), onclick: () => { vwKind = k; ui.q = ''; renderMain(); } }, '')));
  const facts = h('div', { class:'facts', id:'facts' });
  const lock = vwDest === 'inst'
    ? note('warn', 'warn', h('b', {}, 'Se escribe en el archivo de la instalación de DCS. '), 'Antes de la primera escritura se guarda el original como ' + file + '.c6d_original, junto al archivo, y con «Restaurar original de la instalación» se vuelve a él. Una actualización o reparación de DCS lo sobrescribe (tendrás que volver a guardar) y los servidores con comprobación de integridad podrían rechazar el archivo cambiado. Si existe una copia en Saved Games, DCS usa esa en su lugar.')
    : note('', 'lock', h('b', {}, 'El archivo de la instalación no se modifica. '), 'Se guarda una copia completa en Saved Games y DCS la usa en lugar del original al reiniciar; para volver al original basta eliminar tu copia. Si prefieres cambiar el archivo de la propia instalación, elige «Guardar en: instalación de DCS».');
  const dest = h('div', { class:'findrow' }, h('span', { class:'hint' }, 'Guardar en:'),
    h('div', { class:'seg', id:'vwDest', role:'group', 'aria-label':'Dónde guardar' },
      h('button', { type:'button', 'aria-pressed':String(vwDest === 'saved'), onclick: () => vwSetDest('saved') }, 'Saved Games (recomendado)'),
      h('button', { type:'button', 'aria-pressed':String(vwDest === 'inst'), onclick: () => vwSetDest('inst') }, 'Instalación de DCS')));
  const find = h('div', { class:'find' }, svg('search'), h('input', { type:'text', id:'q', 'aria-label':'Buscar parámetro', placeholder:'Buscar parámetro, por ejemplo «zoom» o «temblor»', value:ui.q, autocomplete:'off' }));
  $('input', find).addEventListener('input', e => { ui.q = e.target.value; applyFilter(); });
  const noRes = h('p', { class:'empty', id:'nores', hidden:true });
  const host = h('div', { id:'vwGroups' });
  const cards = [];
  if(!F.a){
    host.append(note('warn', 'info', h('b', {}, 'Sin archivo. '), 'Conecta la carpeta de instalación de DCS (para leer el original) y/o la carpeta Config de Saved Games (si ya tienes una copia).'));
  } else {
    const cat = VW_CAT[kind], seen = new Set(), names = [];
    for(const it of F.a.items) if(!seen.has(it.name) && (typeof it.value === 'number' || typeof it.value === 'boolean')){ seen.add(it.name); names.push(it.name); }
    const catOrder = Object.keys(cat);
    for(const [gk, gt] of VW_GROUPS[kind]){
      const mine = names.filter(n => (cat[n] ? cat[n][0] : 'other') === gk);
      if(gk !== 'other') mine.sort((a, b) => catOrder.indexOf(a) - catOrder.indexOf(b));
      if(!mine.length) continue;
      const rows = mine.map(n => vwRow(kind, n, cat[n] || ['other', n, '', null, null, null]));
      const cnt = h('span', { class:'cnt', hidden:true });
      const acc = accordion('grp_' + kind + '_' + gk, { title:gt + (gk === 'other' ? ' (' + mine.length + ')' : ''), sub:VW_GDESC[gk], body:rows, trail:cnt, open:gk !== 'other', cls:'dgrp' });
      acc.g = { gk, gt }; dgroups.push(acc);
      marks.push(() => {
        const mod = vwChangeList(kind).filter(c => mine.includes(c.name)).length;
        cnt.hidden = !mod; cnt.textContent = mod + (mod === 1 ? ' modificado' : ' modificados');
      });
      host.append(acc.el); cards.push(acc);
    }
  }
  const tools = h('div', { class:'tools inline' },
    h('button', { type:'button', class:'btn sm', onclick: () => dgroups.forEach(a => a.setOpen(true)) }, 'Desplegar todos'),
    h('button', { type:'button', class:'btn sm', onclick: () => dgroups.forEach(a => a.setOpen(false)) }, 'Plegar todos'));
  const prev = h('details', { class:'prev', id:'vwPrevD' }, h('summary', {}, 'Ver el archivo resultante'),
    h('div', { class:'mfd' }, h('div', { class:'mfd-h' }, h('span', {}, file), h('small', { id:'vwPrevSub' }, '')), h('pre', { class:'codebox', id:'vwPreview', tabindex:'0', 'aria-label':'Archivo resultante' })));
  prev.addEventListener('toggle', () => { if(prev.open) paintVwPreview(); });
  const btns = h('div', { class:'btnrow' },
    h('button', { type:'button', class:'btn primary', id:'vwSave2', onclick: () => vwSave(vwKind) }, svg('save'), 'Guardar ' + file + (vwDest === 'inst' ? ' en la instalación' : ' en Saved Games')),
    h('button', { type:'button', class:'btn', id:'vwDownload2', onclick: () => vwDownload(vwKind) }, svg('down'), 'Descargar'),
    h('button', { type:'button', class:'btn', id:'vwDiscard', onclick:vwDiscard }, 'Descartar cambios'),
    h('button', { type:'button', class:'btn', id:'vwRestoreAll', onclick:vwRestoreAllToOrig }, 'Todo al original'),
    h('button', { type:'button', class:'btn danger', id:'vwDelCopy', onclick: () => vwDelCopy(vwKind) }, 'Eliminar mi copia de Saved Games'),
    h('button', { type:'button', class:'btn danger', id:'vwRestInst', onclick: () => vwRestoreInst(vwKind) }, 'Restaurar original de la instalación'));
  return [
    h('section', { class:'sec', id:'sec-conexion', 'aria-labelledby':'h-conexion' }, h('div', { class:'sec-h' }, h('h2', { id:'h-conexion' }, 'Archivo'),
      h('p', {}, 'DCS carga Config\\View\\View.lua y Server.lua de la instalación; si hay una copia completa en Saved Games\\DCS\\Config\\View, usa esa en su lugar.')),
      h('div', { id:'vwMsg', role:'alert', hidden:true }), vwConnBlock(kind), seg, dest, facts, h('div', { id:'vwDrift' }), lock),
    h('section', { class:'sec', id:'sec-parametros', 'aria-labelledby':'h-parametros' }, h('div', { class:'sec-h' }, h('h2', { id:'h-parametros' }, 'Parámetros'),
      h('p', {}, kind === 'View' ? 'Cómo se mueve y se ve la cámara en DCS.' : 'Qué vistas permite el servidor (en multijugador manda el servidor).')),
      h('div', { class:'findrow' }, find, F.a ? tools : null), noRes, host),
    kind === 'Server' ? hdSection() : null,
    h('section', { class:'sec', id:'sec-cambios', 'aria-labelledby':'h-cambios' }, h('div', { class:'sec-h' }, h('h2', { id:'h-cambios' }, 'Cambios respecto al original'),
      h('p', {}, 'Lo que difiere de la instalación. Los cambios de View.lua y Server.lua son del juego, no del mod, y se aplican al reiniciar DCS.')),
      h('div', { id:'vwChanges' }), btns, prev)
  ].filter(Boolean);
}
function applyFilter(){
  const q = ui.q.trim().toLowerCase(); let any = false;
  dgroups.forEach(a => {
    let hit = 0;
    $$('.f', a.el).forEach(r => { const m = !q || r.dataset.q.includes(q) || a.g.gt.toLowerCase().includes(q); r.hidden = !m; if(m) hit++; });
    a.el.hidden = !hit; if(hit) any = true;
    if(q && hit) a.setOpen(true);
  });
  const nr = $('#nores'); if(nr){ nr.hidden = any || !dgroups.length; nr.textContent = 'Ningún parámetro coincide con «' + ui.q + '». Prueba con otro término.'; }
}

/* avisos de deriva */
function vwRenderDrift(){
  const host = $('#vwDrift'); if(!host) return;
  host.replaceChildren();
  const kind = vwKind, d = vwDrift(kind); if(!d) return;
  const lst = a => a.slice(0, 8).join(', ') + (a.length > 8 ? ' … (+' + (a.length - 8) + ')' : '');
  const box = (cls, icon, ...kids) => host.append(note(cls, icon, ...kids));
  if(d.stale || d.missing.length){
    box('warn', 'warn', h('b', {}, 'Tu copia está desfasada respecto al original. '),
      d.stale ? 'DCS ha cambiado ' + VW_FILES[kind] + ' desde que guardaste tu copia. ' : '',
      d.missing.length ? 'Faltan en tu copia ' + d.missing.length + ' parámetros del original: ' + lst(d.missing) + '. ' : '',
      d.extra.length ? 'Y tiene otros que ya no existen en el original: ' + lst(d.extra) + '. ' : '',
      'Mientras exista tu copia, DCS ignora las novedades del original. ',
      h('div', { class:'btnrow', style:'margin-top:8px' }, h('button', { type:'button', class:'btn', onclick:vwRebuild }, 'Reconstruir desde el original conservando mis valores')));
  } else if(d.extra.length) box('warn', 'warn', 'Tu copia tiene parámetros que no existen en el original: ' + lst(d.extra) + '.');
  if(d.custom.length) box('', 'info', 'Tu copia incluye funciones propias (' + d.custom.join(', ') + '): no se editan aquí, pero se conservan al guardar y al reconstruir.');
  if(ui.vwNote && ui.vwNote.kind === kind && ui.vwNote.text) box('warn', 'warn', ui.vwNote.text);
}
function paintVwPreview(){
  const pre = $('#vwPreview'); if(!pre) return;
  const kind = vwKind, F = VW[kind];
  if(F.cur == null){ pre.textContent = ''; return; }
  const out = vwOutText(kind).split(/\r?\n/), baseSet = new Set(F.baseText != null ? F.baseText.split(/\r?\n/) : []);
  const hasBase = F.baseText != null;
  pre.innerHTML = out.map((l, i) => '<span class="l' + (hasBase && i > 0 && !baseSet.has(l) ? ' diff' : '') + '">' + (hl(l) || ' ') + '</span>').join('');
  const sub = $('#vwPrevSub'); if(sub) sub.textContent = hasBase ? 'líneas distintas del original resaltadas' : 'sin original para comparar';
}
function updateDcsMeta(){
  if(ui.tab !== 'view') return;
  const kind = vwKind, F = VW[kind], file = VW_FILES[kind];
  for(const b of $$('#vwSeg button')){ const k = b.dataset.k; b.setAttribute('aria-pressed', String(k === kind)); b.textContent = VW_FILES[k] + (VW[k].dirty ? ' ●' : ''); }
  const ch = vwChangeList(kind), cu = vwCustom(kind), hc = hdChanges(kind), n = ch.length + cu.length + hc.length;
  const f = $('#facts');
  if(f) f.replaceChildren(
    h('div', { class:'fact' }, h('b', {}, !F.base ? (instDir ? 'No encontrado' : 'Sin leer') : F.instMod ? 'Modificado' : 'Original'), h('span', {}, F.base ? 'Archivo de la instalación' : 'Conecta la instalación')),
    h('div', { class:'fact' }, h('b', {}, !cfgDir ? 'Desconocido' : F.savedText != null ? 'Existe' : 'No existe'), h('span', {}, cfgDir ? 'Copia en Saved Games' : 'Conecta la carpeta Config')),
    h('div', { class:'fact' }, h('b', {}, F.cur == null ? '–' : n), h('span', {}, n === 1 ? 'Cambio respecto al original' : 'Cambios respecto al original')));
  const L = $('#vwChanges');
  if(L){
    const cat = VW_CAT[kind];
    const rows = [];
    if(F.cur == null) rows.push(h('p', { class:'empty' }, 'Conecta las carpetas para cargar ' + file + '.'));
    else {
      if(!F.base) rows.push(h('p', { class:'empty' }, 'Sin el original no se puede comparar ni restaurar.'));
      else if(!n) rows.push(h('p', { class:'empty' }, 'Sin cambios respecto al original.'));
      for(const c of ch){
        const m = cat[c.name], it = F.a.last.get(c.name), bi = F.base && F.base.last.get(c.name);
        const canRev = bi && it && bi.expr !== it.expr;
        rows.push(h('div', { class:'chg' },
          h('div', {}, h('b', {}, m ? m[1] : c.name), m ? h('code', {}, c.name) : null),
          h('div', { class:'vals' }, h('s', {}, fshow(c.from)), ' → ', h('b', {}, fshow(c.to))),
          canRev ? h('button', { type:'button', class:'btn sm', 'aria-label':'Volver al original: ' + (m ? m[1] : c.name), onclick: () => vwSet(kind, c.name, bi.expr) }, 'Volver al original')
                 : h('span', { class:'hint' }, 'calculado')));
      }
      for(const c of hc) rows.push(h('div', { class:'chg' }, h('div', {}, h('b', {}, 'Límites de la cabeza'), h('code', {}, c.name)),
        h('div', { class:'vals' }, c.added ? 'bloque añadido' : 'cambiado', c.lim ? ' · x ' + c.lim.x.map(hdF).join('/') + ' y ' + c.lim.y.map(hdF).join('/') + ' z ' + c.lim.z.map(hdF).join('/') : ''),
        h('button', { type:'button', class:'btn sm', onclick: () => hdRevert(c.name) }, c.added ? 'Quitar' : 'Volver al original')));
      for(const fn of cu) rows.push(h('div', { class:'chg' }, h('div', {}, h('b', {}, 'Función propia'), h('code', {}, fn + '()')), h('div', { class:'vals' }, 'se conserva'), h('span', {})));
    }
    const other = kind === 'View' ? 'Server' : 'View';
    if(VW[other].dirty) rows.push(h('p', { class:'hint' }, VW_FILES[other] + ' también tiene cambios sin guardar. ', h('button', { type:'button', class:'lnk', onclick: () => { vwKind = other; ui.q = ''; renderMain(); } }, 'Ir a ' + VW_FILES[other])));
    L.replaceChildren(...rows);
  }
  const none = F.cur == null;
  const dis = (id, v) => { const b = $('#' + id); if(b) b.disabled = v; };
  dis('vwSave2', none); dis('vwDownload2', none); dis('vwDiscard', none || !F.dirty); dis('vwRestoreAll', none || !F.base); dis('vwDelCopy', none || F.savedText == null); dis('vwRestInst', !F.instMod);
  vwRenderDrift(); paintVwMsg();
  const pd = $('#vwPrevD'); if(pd && pd.open) paintVwPreview();
}
function vwRenderAll(){ if(ui.tab === 'view') renderMain(); else derived(); }
