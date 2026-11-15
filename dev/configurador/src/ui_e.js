/* =====================================================================
   Cabecera, raíl, cajón, panel de curva y código, render principal
   ===================================================================== */
function updateCfgBtn(){
  const b = $('#btnCfg'); if(!b) return;
  const on = !!(cfgDir || pfDir) && !pfNeedsPerm;
  b.setAttribute('aria-pressed', String(on));
  b.replaceChildren(svg('folder'), pfNeedsPerm ? 'Reconectar carpeta Config…' : on ? 'Config de DCS conectada' : 'Conectar carpeta Config de DCS');
  b.title = 'Saved Games\\DCS\\Config' + (cfgDir ? ' (' + cfgDir.name + ')' : '');
}
function renderHeader(){
  const b = $('#btnCfg'); b.onclick = () => pfConnect(); updateCfgBtn();
  $('#tabs').replaceChildren(...[['mod', 'Camera6DOF (mod)'], ['bm', 'Marcadores y recorridos'], ['view', 'View.lua / Server.lua de DCS']].map(([id, t]) =>
    h('button', { type:'button', class:'tab', role:'tab', 'aria-selected':String(ui.tab === id), id:'tab-' + id, 'data-tab':id, onclick: () => switchTab(id) }, t)));
  const kbd = h('span', { class:'kbd', 'aria-hidden':'true' }, isMac ? '⌘S' : 'Ctrl S');
  const A = $('#actions');
  if(ui.tab === 'mod'){
    A.replaceChildren(
      h('button', { type:'button', class:'btn', id:'btnOpen', title:'Abrir un Camera6DOF.lua existente', onclick:openFile }, svg('open'), 'Abrir archivo…'),
      h('button', { type:'button', class:'btn', id:'btnDownload', title:'Descargar una copia como Camera6DOF.lua', onclick:download }, svg('down'), 'Descargar'),
      h('button', { type:'button', class:'btn', id:'btnReset', title:'Volver a los valores por defecto del mod', onclick:resetDefaults }, svg('reset'), 'Valores por defecto'),
      h('button', { type:'button', class:'btn primary', id:'btnSave', title:'Guardar los cambios en el archivo abierto', onclick:saveFile }, svg('save'), 'Guardar', kbd));
  } else if(ui.tab === 'bm'){
    A.replaceChildren(
      h('button', { type:'button', class:'btn', id:'bmExportTop', title:'Descargar todos los archivos de marcadores', onclick:bmExportAll }, svg('down'), 'Exportar todos'),
      h('button', { type:'button', class:'btn primary', id:'bmSaveAll', title:cfgDir ? 'Guardar todos los archivos de marcadores cambiados' : 'Sin carpeta conectada: descarga los archivos cambiados', onclick:bmSaveAll }, svg('save'), cfgDir ? 'Guardar todo' : 'Guardar (descargar)', kbd));
  } else {
    A.replaceChildren(
      h('button', { type:'button', class:'btn', id:'vwDownload', onclick: () => vwDownload(vwKind) }, svg('down'), 'Descargar'),
      h('button', { type:'button', class:'btn primary', id:'vwSave', title:vwDest === 'inst' ? 'Guardar en Config\\View de la instalación de DCS (con respaldo del original)' : 'Guardar la copia completa en Saved Games\\DCS\\Config\\View', onclick: () => vwSave(vwKind) }, svg('save'), vwDest === 'inst' ? 'Guardar en instalación' : 'Guardar copia', kbd));
  }
  renderDock();
}
function renderDock(){
  $('#dock').replaceChildren(...[
    h('span', { class:'pill', id:'dockPill' }, h('i'), h('span', {}, '')),
    h('span', { class:'spacer' }),
    ui.tab === 'mod' ? h('button', { type:'button', class:'btn', id:'btnSheet', 'aria-haspopup':'dialog', onclick: () => openSheet(true) }, svg('curve'), 'Curva y código') : null,
    h('button', { type:'button', class:'btn primary', id:'dockSave', onclick: () => ui.tab === 'mod' ? saveFile() : ui.tab === 'bm' ? bmSaveAll() : vwSave(vwKind) }, svg('save'), ui.tab === 'mod' ? 'Guardar' : ui.tab === 'bm' ? 'Guardar todo' : vwDest === 'inst' ? 'Guardar en instalación' : 'Guardar copia')].filter(Boolean));
}
function switchTab(id){
  ui.tab = id; ui.q = ''; renderHeader(); renderMain(); $('#shell').classList.toggle('dcs', id !== 'mod'); openSheet(false); window.scrollTo({ top:0, behavior:'instant' });
}
function vwTab(which){ switchTab(which === 'view' ? 'view' : 'mod'); }

function secDirty(id){
  const keys = SEC_KEYS[id] || [];
  return keys.some(k => {
    if(k === '*') return [...new Set(Object.keys(state).concat(Object.keys(saved)))].filter(x => !KNOWN_KEYS.includes(x)).some(x => !deq(state[x], saved[x]));
    return !deq(state[k], saved[k]);
  });
}
function renderRail(){
  const items = ui.tab === 'mod' ? MOD_SECS : ui.tab === 'bm' ? [['bmarchivos', 'Archivos'], ['bmlibre', 'Cámara libre (F11)'], ['bmobjeto', 'Onboard'], ['bmrecorridos', 'Recorridos']] : (vwKind === 'Server' ? [['conexion', 'Archivo'], ['parametros', 'Parámetros'], ['cabeza', 'Límites de cabeza'], ['cambios', 'Cambios']] : [['conexion', 'Archivo'], ['parametros', 'Parámetros'], ['cambios', 'Cambios']]);
  $('#rail').replaceChildren(...items.map(([id, t]) =>
    h('a', { href:'#sec-' + id, 'data-id':id, onclick: e => { e.preventDefault(); const s = $('#sec-' + id); if(s) s.scrollIntoView({ block:'start' }); } },
      h('span', {}, t), ui.tab !== 'view' ? h('span', { class:'dot', hidden:true, title:'Cambios sin guardar' }) : h('span', { class:'cnt', hidden:true }))));
}
function updateRail(){
  for(const a of $$('#rail a')){
    const id = a.dataset.id, d = a.lastChild;
    if(ui.tab === 'mod'){ const dirty = secDirty(id); d.hidden = !dirty; const s = $('#sec-' + id); if(s) s.classList.toggle('dirty', dirty); }
    else if(ui.tab === 'bm'){ const k = id === 'bmlibre' ? 'free' : id === 'bmobjeto' ? 'obj' : null; const dirty = id === 'bmrecorridos' ? rtDirty() : !!(k && bmGroups && bmGroups.some(g => g.kind === k && g.dirty)); d.hidden = !dirty; const s = $('#sec-' + id); if(s) s.classList.toggle('dirty', dirty); }
    else if(id === 'cambios'){ const F = VW[vwKind]; const n = F.cur == null ? 0 : vwChangeList(vwKind).length + vwCustom(vwKind).length; d.hidden = !n; d.textContent = n; }
    else d.hidden = true;
  }
}
function spy(){
  const secs = $$('main .sec'); if(!secs.length) return;
  const off = window.innerWidth >= 1180 ? (parseFloat(getComputedStyle(document.documentElement).getPropertyValue('--hh')) || 96) + 40 : 100;
  let cur = secs[0].id;
  secs.forEach(s => { if(s.getBoundingClientRect().top <= off) cur = s.id; });
  if(window.innerHeight + window.scrollY >= document.documentElement.scrollHeight - 4) cur = secs[secs.length - 1].id;
  for(const a of $$('#rail a')){
    const on = 'sec-' + a.dataset.id === cur;
    if(on) a.setAttribute('aria-current', 'true'); else a.removeAttribute('aria-current');
    if(on && window.innerWidth < 1180){ const r = $('#rail'); const l = a.offsetLeft - r.clientWidth / 2 + a.clientWidth / 2; if(Math.abs(r.scrollLeft - l) > 40) r.scrollTo({ left:l }); }
  }
}
let ticking = false;
addEventListener('scroll', () => { if(!ticking){ ticking = true; requestAnimationFrame(() => { ticking = false; spy(); }); } }, { passive:true });

/* ---------- render principal ---------- */
function renderMain(focusId){
  binds = {}; vwBinds = []; marks = []; summaries = []; dgroups = []; cwRegs = [];
  const m = $('#main'), y = window.scrollY;
  m.replaceChildren();
  if(ui.tab === 'mod'){
    m.append(...[
      h('div', { id:'msgLoad', role:'alert', hidden:true }),
      h('div', { id:'cwBar', class:'note warn', role:'status', hidden:true }),
      window.showOpenFilePicker ? null : note('warn', 'info', 'Tu navegador no puede guardar directamente sobre el archivo (usa Chrome o Edge para eso). Con este puedes abrir el archivo y «Descargar».'),
      renderPerfiles(), renderMovimiento(), renderEjes(), renderZoom(), renderBotones(), renderMarcadores(), renderDispositivos(), renderAvanzado()].filter(Boolean));
    paintLoadMsg(); paintProfiles(); paintBookmarks();
    $('#shell').classList.remove('dcs');
  } else if(ui.tab === 'bm'){
    m.append(...renderBm()); bmPaint();
    $('#shell').classList.add('dcs');
  } else {
    m.append(...renderDcs()); applyFilter();
    $('#shell').classList.add('dcs');
  }
  if(ui.tab === 'bm') m.append(h('footer', { class:'foot', id:'foot' }, 'Al guardar un archivo de marcadores, la primera vez que se reescribe uno que no era de Camera6DOF se guarda una copia como .c6d_backup. Sin carpeta conectada, «Guardar» descarga el archivo: cópialo a Saved Games\\DCS\\Config\\View\\Bookmarks\\terrains (F11), \\CameraObject (onboard) o, los recorridos, a Bookmarks. ', h('span', { class:'hint' }, 'Atajo: Ctrl/Cmd+S guarda todo.')));
  else m.append(h('footer', { class:'foot', id:'foot' }, ui.tab === 'mod'
    ? [h('span', {}, 'Al guardar, el archivo se reescribe entero con todos los valores explícitos; '), h('b', {}, 'se pierden los comentarios'), ' que hubiera escrito a mano. Las opciones que este configurador no conoce se conservan. Hecho para Camera6DOF v0.31.0 (las curvas negativas y los botones requieren versiones recientes del mod). ', h('span', { class:'hint' }, 'Atajo: Ctrl/Cmd+S guarda.')]
    : ['Aquí el texto de tu copia se conserva tal cual (comentarios, funciones y parámetros desconocidos): solo se sustituyen los valores que cambias. El archivo de la instalación solo se modifica si eliges «Guardar en: instalación de DCS» (antes se guarda el original como .c6d_original). Los cambios de View.lua y Server.lua son del juego, no del mod, y se aplican al reiniciar DCS. Hecho para Camera6DOF v0.31.0. ', h('span', { class:'hint' }, 'Atajo: Ctrl/Cmd+S guarda.')]));
  m.append(h('p', { class:'foot', id:'credit' }, 'Camera6DOF por Deliverator. Se puede redistribuir citando la autoría; no se permite el uso comercial sin contacto previo con el autor (CC BY-NC 4.0).'));
  renderRail(); derived();
  window.scrollTo({ top:y, behavior:'instant' });
  if(focusId){ const e = document.getElementById(focusId); if(e) e.focus({ preventScroll:true }); }
}

/* ---------- curva de respuesta y código ---------- */
function shapeFn(v, dz, ex){
  const a = Math.min(1, Math.abs(v)); if(a <= dz) return 0;
  const x = (a - dz) / (1 - dz);
  if(ex >= 0) return (1 - ex) * x + ex * x*x*x;
  const e = -ex; return (1 - e) * x + e * (1 - Math.pow(1 - x, 3));
}
const CW = 300, CH = 220, CL = 36, CR = 10, CT = 10, CB = 32, PW = CW - CL - CR, PH = CH - CT - CB;
const CX = x => CL + x * PW, CY = y => CT + (1 - y) * PH;
function curveParams(){
  const k = ui.curve, a = k !== 'global' && state.axes[k];
  if(k !== 'global' && !a) ui.curve = 'global';
  const dz = a && typeof a.deadzone === 'number' ? a.deadzone : state.deadzone;
  const ex = a && typeof a.expo === 'number' ? a.expo : state.expo;
  return { dz, ex };
}
let sc = {};
function renderScope(){
  const ns = 'http://www.w3.org/2000/svg';
  const E = (t, a) => { const e = document.createElementNS(ns, t); for(const k in a) e.setAttribute(k, a[k]); return e; };
  const s = E('svg', { viewBox:'0 0 ' + CW + ' ' + CH, class:'curve', id:'curve', role:'img', 'aria-label':'Curva de respuesta: entrada de 0 a 1 en horizontal, salida de 0 a 1 en vertical' });
  for(const v of [0, .25, .5, .75, 1]){
    s.append(E('line', { class:'gr', x1:CX(v), x2:CX(v), y1:CY(0), y2:CY(1) }), E('line', { class:'gr', x1:CX(0), x2:CX(1), y1:CY(v), y2:CY(v) }));
    const tx = E('text', { x:CX(v), y:CY(0) + 14, 'text-anchor':'middle' }); tx.textContent = v; s.append(tx);
    const ty = E('text', { x:CL - 6, y:CY(v) + 4, 'text-anchor':'end' }); ty.textContent = v; s.append(ty);
  }
  sc.dz = E('rect', { class:'dz', y:CY(1), height:PH, x:CX(0) }); sc.ref = E('line', { class:'ref', x1:CX(0), y1:CY(0), x2:CX(1), y2:CY(1) });
  sc.ln = E('path', { class:'ln' }); sc.pl = E('line', { class:'pl' }); sc.pr = E('circle', { class:'pr', r:4.5 });
  s.append(sc.dz, sc.ref, E('line', { class:'ax', x1:CX(0), x2:CX(1), y1:CY(0), y2:CY(0) }), E('line', { class:'ax', x1:CX(0), x2:CX(0), y1:CY(0), y2:CY(1) }), sc.ln, sc.pl, sc.pr);
  const xt = E('text', { x:CX(.5), y:CH - 3, 'text-anchor':'middle' }); xt.textContent = 'Entrada (deflexión del eje)';
  const yt = E('text', { x:10, y:CY(.5), 'text-anchor':'middle', transform:'rotate(-90 10 ' + CY(.5) + ')' }); yt.textContent = 'Salida';
  s.append(xt, yt);

  sc.sel = h('select', { id:'curveSel', 'aria-label':'Mostrar la curva de' });
  sc.sel.addEventListener('change', () => { ui.curve = sc.sel.value; updateCurve(); });
  const probe = h('input', { type:'range', min:0, max:1, step:0.01, id:'probe', 'aria-label':'Probar una deflexión de entrada', value:ui.probe });
  probe.addEventListener('input', () => { ui.probe = +probe.value; updateCurve(); });
  sc.read1 = h('span'); sc.read2 = h('span'); sc.curveSub = h('small', { id:'curveSub' });
  const curveBox = h('div', { class:'mfd' }, h('div', { class:'mfd-h' }, h('span', {}, 'Curva de respuesta'), sc.curveSub), s,
    h('div', { class:'readout', role:'status' }, sc.read1, sc.read2),
    h('div', { class:'keys' }, h('label', { for:'curveSel' }, 'Curva de'), sc.sel, h('span', { class:'sp' }), h('label', { for:'probe' }, 'Probar'), probe));

  sc.pre = h('pre', { class:'codebox', id:'preview', tabindex:'0', 'aria-label':'Código de Camera6DOF.lua' });
  sc.tg = h('button', { type:'button', id:'cvGen', 'aria-pressed':'true', onclick: () => { ui.codeView = 'gen'; updateCode(); } }, 'Generado');
  sc.ta = h('button', { type:'button', id:'cvCur', 'aria-pressed':'false', onclick: () => { ui.codeView = 'saved'; updateCode(); } }, 'Actual');
  const copy = h('button', { type:'button', id:'btnCopy', onclick: async () => {
    const t = ui.codeView === 'gen' ? toLua(state) : toLua(saved);
    try{ await navigator.clipboard.writeText(t); toast('Código copiado'); }
    catch(e){ const x = h('textarea', { style:'position:fixed;opacity:0' }); x.value = t; document.body.append(x); x.select(); let ok = false; try{ ok = document.execCommand('copy'); }catch(_){} x.remove(); toast(ok ? 'Código copiado' : 'Selecciona el código y copia con Ctrl+C'); }
  } }, 'Copiar');
  sc.sub = h('small', {});
  const codeBox = h('div', { class:'mfd code' }, h('div', { class:'mfd-h' }, h('span', {}, 'Camera6DOF.lua'), sc.sub), sc.pre, h('div', { class:'keys' }, sc.tg, sc.ta, h('span', { class:'sp' }), copy));
  $('#scope').replaceChildren(h('div', { class:'sheet-h' }, h('span', {}, 'Curva y código'), h('button', { type:'button', class:'btn sm', id:'sheetClose', onclick: () => openSheet(false) }, 'Cerrar')), curveBox, codeBox);
}
function syncCurveSel(){
  if(!sc.sel) return;
  const keys = ['global'].concat(AXIS_INFO.map(a => a[0]).filter(k => state.axes[k]));
  const sig = keys.join(',');
  if(sc.sig !== sig){
    sc.sig = sig;
    sc.sel.replaceChildren(...keys.map(k => h('option', { value:k }, k === 'global' ? 'Global' : AXIS_INFO.find(a => a[0] === k)[1])));
  }
  if(!keys.includes(ui.curve)) ui.curve = 'global';
  sc.sel.value = ui.curve;
}
function updateCurve(){
  if(!sc.ln) return;
  syncCurveSel();
  const { dz, ex } = curveParams();
  let d = ''; for(let i = 0; i <= 100; i++){ const x = i / 100; d += (i ? 'L' : 'M') + CX(x).toFixed(1) + ' ' + CY(shapeFn(x, dz, ex)).toFixed(1); }
  sc.ln.setAttribute('d', d); sc.dz.setAttribute('width', Math.max(0, dz * PW));
  const px = ui.probe, py = shapeFn(px, dz, ex);
  sc.pr.setAttribute('cx', CX(px)); sc.pr.setAttribute('cy', CY(py));
  sc.pl.setAttribute('x1', CX(px)); sc.pl.setAttribute('x2', CX(px)); sc.pl.setAttribute('y1', CY(0)); sc.pl.setAttribute('y2', CY(py));
  const k = ui.curve, rot = k === 'tilt' || k === 'roll' || k === 'pan';
  const speed = k === 'zoom' ? '' : ' · ' + fmt(py * (rot ? state.speed.turn : state.speed.move)) + (rot ? ' °/s' : ' m/s');
  sc.read1.textContent = 'Zona muerta ' + fmt(dz) + '  ·  Curva ' + fmt(ex);
  sc.read2.textContent = 'Entrada ' + px.toFixed(2) + ' → salida ' + py.toFixed(2) + speed;
  $('#probe').style.setProperty('--p', px * 100 + '%'); $('#probe').style.setProperty('--f', px);
  sc.curveSub.textContent = k === 'global' ? 'Valores globales' : AXIS_INFO.find(a => a[0] === k)[1];
}
function diffIdx(a, b){
  const n = a.length, m = b.length, dp = Array.from({ length:n + 1 }, () => new Uint16Array(m + 1));
  for(let i = n - 1; i >= 0; i--) for(let j = m - 1; j >= 0; j--) dp[i][j] = a[i] === b[j] ? dp[i + 1][j + 1] + 1 : Math.max(dp[i + 1][j], dp[i][j + 1]);
  const out = new Set(); let i = 0, j = 0;
  while(i < n && j < m){ if(a[i] === b[j]){ i++; j++; } else if(dp[i + 1][j] >= dp[i][j + 1]){ out.add(i); i++; } else j++; }
  while(i < n){ out.add(i); i++; }
  return out;
}
function hl(line){
  const re = /(--.*$)|('(?:\\.|[^'\\])*'|"(?:\\.|[^"\\])*")|\b(true|false|nil)\b|(-?\b\d+(?:\.\d+)?\b)/g;
  let out = '', last = 0, m;
  while((m = re.exec(line))){
    out += esc(line.slice(last, m.index));
    const cls = m[1] ? 'c' : m[2] ? 's' : m[3] ? 'k' : 'n';
    out += '<span class="' + cls + '">' + esc(m[0]) + '</span>'; last = m.index + m[0].length;
  }
  return out + esc(line.slice(last));
}
function updateCode(){
  if(!sc.pre) return;
  const gen = toLua(state).replace(/\n$/, '').split('\n'), cur = toLua(saved).replace(/\n$/, '').split('\n');
  const showGen = ui.codeView === 'gen', lines = showGen ? gen : cur;
  const dif = showGen ? diffIdx(gen, cur) : new Set();
  sc.pre.innerHTML = lines.map((l, i) => '<span class="l' + (dif.has(i) ? ' diff' : '') + '">' + (hl(l) || ' ') + '</span>').join('');
  sc.tg.setAttribute('aria-pressed', String(showGen)); sc.ta.setAttribute('aria-pressed', String(!showGen));
  const n = dif.size;
  sc.sub.textContent = showGen ? (n ? 'generado · ' + n + (n === 1 ? ' línea distinta' : ' líneas distintas') + ' de lo guardado' : 'generado · igual que lo guardado') : 'actual · lo último abierto o guardado';
}
function openSheet(v){
  ui.sheet = v; document.body.classList.toggle('sheet', v);
  if(v) setTimeout(() => { const c = $('#sheetClose'); if(c) c.focus(); }, 30);
  else if(document.activeElement && $('#scope').contains(document.activeElement)){ const b = $('#btnSheet'); if(b) b.focus(); }
}

/* ---------- derivados: se llama tras cada cambio ---------- */
function updateStatus(){
  const st = $('#status'); let dirty, label, txt, short;
  if(ui.tab === 'mod'){
    dirty = modDirty(); label = 'Archivo: ' + (fileName || '(ninguno abierto)');
    txt = dirty ? 'Cambios sin guardar' : loadedFromFile ? 'Guardado' : 'Valores por defecto';
  } else if(ui.tab === 'bm'){
    dirty = bmDirty(); label = 'Marcadores: ' + (cfgDir ? cfgDir.name + '\\View\\Bookmarks' : 'sin carpeta conectada');
    txt = dirty ? 'Cambios sin guardar' : 'Sin cambios';
  } else {
    const F = VW[vwKind]; dirty = F.dirty; label = 'Archivo: ' + VW_FILES[vwKind];
    txt = dirty ? 'Cambios sin guardar' : F.cur == null ? 'Sin cargar' : F.savedText != null ? 'Copia guardada' : 'Original';
  }
  short = dirty ? 'Sin guardar' : txt;
  st.replaceChildren(h('span', {}, h('b', {}, label)), h('span', { class:'pill' + (dirty ? ' dirty' : '') }, h('i'), txt));
  const dp = $('#dockPill'); if(dp){ dp.className = 'pill' + (dirty ? ' dirty' : ''); dp.lastChild.textContent = short; dp.title = label; }
  document.title = ((modDirty() || vwAnyDirty() || bmDirty()) ? '● ' : '') + 'Camera6DOF · Configurador';
}
function updateActions(){
  if(ui.tab !== 'view') return;
  const none = VW[vwKind].cur == null;
  for(const id of ['vwSave', 'vwDownload', 'dockSave']){ const b = $('#' + id); if(b) b.disabled = none; }
}
const CW_BTN = [
  ['shift', 'Botón shift'],
  ['boost.move.button', 'Velocidad de traslación aumentada'], ['boost.turn.button', 'Velocidad de giro aumentada'],
  ['speed_step.move.up', 'Subir velocidad de traslación'], ['speed_step.move.down', 'Bajar velocidad de traslación'],
  ['speed_step.turn.up', 'Subir velocidad de giro'], ['speed_step.turn.down', 'Bajar velocidad de giro'],
  ['level.button', 'Nivelar con el horizonte'], ['track.button', 'Seguimiento de objetivo'], ['sticky.button', 'Seguimiento fijo'], ['autozoom.button', 'Zoom automático'], ['group_fit.button', 'Encuadre de grupo'], ['shake.button', 'Cámara en mano'], ['chase.button', 'Vista de avión'],
  ['bookmarks.save', 'Marcador: guardar'], ['bookmarks.next', 'Marcador: siguiente'], ['bookmarks.prev', 'Marcador: anterior'], ['bookmarks.delete', 'Marcador: borrar'],
  ['views.f2', 'Vista F2'], ['views.object', 'Vista Ctrl der.+F2'], ['views.free', 'Vista F11'], ['views.orbit_free', 'Órbita libre'], ['views.cockpit', 'Cabina'],
  ['views.next_aircraft', 'Avión siguiente'], ['views.prev_aircraft', 'Avión anterior'],
  ['instance.switch', 'Pasar a la otra instancia'],
  ...[1, 2, 3, 4, 5, 6, 7, 8].map(i => ['tp_buttons.b' + i, 'Touch Portal ' + i])];
const CW_T = { axisOf:'Eje', minus:'(resta)', same:'⚠ Mismo control que: ', maybe:' (dispositivos distintos que podrían coincidir)',
  bar1:' control(es) asignado(s) a varias funciones a la vez. Una pulsación o un eje activaría todas ellas: ', barEnd:'' };
function cwList(){
  const out = [];
  const add = (path, label, c) => {
    if(!isObj(c) || typeof c.src !== 'string' || !c.src.trim()) return;
    out.push({ path, label, show:c.src.trim(), src:c.src.trim().toLowerCase(), dev:String(c.device || '').trim().toLowerCase(), sh:c.shift === true, any:path === 'shift' });
    const o = out[out.length - 1]; o.devs = o.dev ? [o.dev] : (state.device_patterns || []).map(x => String(x).trim().toLowerCase()).filter(Boolean);
  };
  for(const [p, lb] of CW_BTN) add(p, lb, getPath(state, p));
  for(const k of Object.keys(state.axes || {})){
    const a = state.axes[k]; if(!isObj(a)) continue;
    const info = AXIS_INFO.find(i => i[0] === k), nm = CW_T.axisOf + ': ' + (info ? info[1] : k);
    add('axes.' + k + '.src', nm, a);
    if(isObj(a.minus)) add('axes.' + k + '.minus.src', nm + ' ' + CW_T.minus, Object.assign({}, a.minus, { shift:a.shift }));
  }
  return out;
}
/* sin device propio un control usa device_patterns; dispositivos distintos no son conflicto */
const cwOverlap = (a, b) => a.dev === b.dev || a.devs.some(x => b.devs.some(y => x === y || x.includes(y) || y.includes(x)));
function cwConflicts(){
  const L = cwList(), byPath = {}, bySrc = {};
  for(let i = 0; i < L.length; i++) for(let j = i + 1; j < L.length; j++){
    const a = L[i], b = L[j];
    if(a.src !== b.src || !cwOverlap(a, b)) continue;
    if(a.sh !== b.sh && !a.any && !b.any) continue;      // uno con shift y otro sin: es una combinación, no un conflicto
    const maybe = a.dev !== b.dev;
    (byPath[a.path] = byPath[a.path] || []).push({ label:b.label, maybe });
    (byPath[b.path] = byPath[b.path] || []).push({ label:a.label, maybe });
    const g = bySrc[a.src] = bySrc[a.src] || { show:a.show, labels:new Set() };
    g.labels.add(a.label); g.labels.add(b.label);
  }
  return { byPath, groups:Object.values(bySrc) };
}
function updateConflicts(){
  if(ui.tab !== 'mod') return;
  const r = cwConflicts();
  for(const g of cwRegs){
    const c = r.byPath[g.path];
    g.row.classList.toggle('cw', !!c);
    g.warn.hidden = !c;
    g.warn.textContent = c ? CW_T.same + c.map(x => x.label).join(', ') + (c.some(x => x.maybe) ? CW_T.maybe : '') : '';
  }
  const bar = $('#cwBar'); if(!bar) return;
  bar.hidden = !r.groups.length;
  if(r.groups.length) bar.replaceChildren(svg('warn'), h('div', {}, h('b', {}, String(r.groups.length)), CW_T.bar1,
    ...r.groups.flatMap((g, i) => [i ? ' · ' : '', h('b', {}, g.show), ' → ' + [...g.labels].join(' / ')])));
}
function derived(){
  marks.forEach(f => f()); summaries.forEach(f => f()); updateConflicts();
  updateStatus(); updateRail(); updateCurve(); updateCode(); updateDcsMeta(); updateActions(); spy();
}

/* ---------- arranque ---------- */
function measure(){ document.documentElement.style.setProperty('--hh', $('#top').offsetHeight + 'px'); }
addEventListener('resize', () => { measure(); spy(); });
$('#backdrop').addEventListener('click', () => openSheet(false));
addEventListener('keydown', e => {
  if(e.key === 'Escape' && ui.sheet) openSheet(false);
  if((e.ctrlKey || e.metaKey) && !e.shiftKey && !e.altKey && e.key.toLowerCase() === 's'){
    e.preventDefault();
    if(ui.tab === 'view') vwSave(vwKind); else if(ui.tab === 'bm') bmSaveAll(); else saveFile();
  }
});
addEventListener('beforeunload', e => { if(modDirty() || vwAnyDirty() || bmDirty()){ e.preventDefault(); e.returnValue = ''; } });
document.body.append(
  h('datalist', { id:'dl-axes' }, AXIS_NAMES.map(v => h('option', { value:v }))),
  h('datalist', { id:'dl-dev' }, DEVICE_HINTS.map(v => h('option', { value:v }))),
  h('datalist', { id:'dl-btn' }, BUTTON_NAMES.map(v => h('option', { value:v }))),
  h('datalist', { id:'dl-maps' }, BM_MAPS.map(v => h('option', { value:v }))),
  h('input', { type:'file', id:'fileIn', accept:'.lua,text/plain', hidden:true }));
$('#fileIn').addEventListener('change', async ev => { const f = ev.target.files[0]; if(f) loadText(await f.text(), f.name, null); ev.target.value = ''; });

renderHeader(); renderScope(); renderMain(); measure();
setTimeout(measure, 150); if(document.fonts) document.fonts.ready.then(measure);
pfRestore();
vwRestore();

window.__c6 = { hd:{ blocks:hdBlocks, limits:hdLimits, setLimits:hdSetLimits, fromViews:hdFromViews, names:hdNames, addBlock:hdAddBlock, changes:hdChanges, get pick(){ return hdPick; } }, rt:{ get files(){ return rtFiles; }, parse:rtParse, serialize:rtSerialize, angles:rtAngles, setAngles:rtSetAngles, len:rtLen, create:rtCreate }, bm:{ get groups(){ return bmGroups; }, parse:bmParse, serialize:bmSerialize, edge:bmEdge, angles:bmAngles, dir:bmDir, saveAll:bmSaveAll, refresh:bmRefresh, create:bmCreate, imp:bmImport }, VW, vwApply, vwSaveInst, vwRestoreInst, vwSetDest, get vwDest(){ return vwDest; }, vwSet, vwRenderAll, vwTab, vwChangeList, vwDrift, vwOutText, vwRebuildText, vwRebuild, vwSave, vwLoad, analyze, luaPatch,
  setDirs(i, c){ instDir = i; cfgDir = c; updateCfgBtn(); }, pfConnect, parseLua, mergeConfig, toLua, get state(){ return state; }, loadText, DEFAULTS };
