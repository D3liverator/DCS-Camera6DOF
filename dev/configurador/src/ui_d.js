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
