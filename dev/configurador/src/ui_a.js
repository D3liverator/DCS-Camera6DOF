/* =====================================================================
   INTERFAZ (diseño nuevo sobre la lógica real)
   ===================================================================== */
let state = clone(DEFAULTS);          // configuración en edición
let saved = clone(DEFAULTS);          // última configuración abierta o guardada (referencia de "cambios")
let fileHandle = null, fileName = '', loadedFromFile = false;
let vwKind = 'View', instDir = null, instNeedsPerm = false;

const ui = {
  tab:'mod', codeView:'gen', curve:'global', probe:0.6,
  profile:'', pfMode:null, open:{}, q:'', sheet:false,
  loadMsg:null, vwMsg:null, vwNote:null
};
const MOD_SECS = [['perfiles','Perfiles'],['movimiento','Movimiento'],['ejes','Ejes'],['zoom','Zoom'],['botones','Botones'],['marcadores','Marcadores'],['dispositivos','Dispositivos'],['avanzado','Avanzado']];
const SEC_KEYS = {
  perfiles:[], movimiento:['speed','smoothing','deadzone','expo'], ejes:['axes'], zoom:['zoom'], botones:['boost','speed_step','level','track','sticky','autozoom','group_fit','shake','views','view_transition','instance'], marcadores:['bookmarks'],
  dispositivos:['device_patterns','active_layers','external_views','external_min_distance'], avanzado:['enabled','debug','apply_mode','bridge','udp_port','send_hz','watchdog','*']
};
const KNOWN_KEYS = ['enabled','device_patterns','active_layers','external_views','external_min_distance','apply_mode','bridge','udp_port','send_hz','watchdog','smoothing','deadzone','expo','speed','axes','zoom','boost','speed_step','level','track','sticky','autozoom','group_fit','shake','bookmarks','views','view_transition','instance','debug'];

/* ---------- utilidades ---------- */
let _id = 0; const uid = p => p + (++_id);
function h(tag, a, ...kids){
  const e = document.createElement(tag);
  for(const k in (a||{})){
    const v = a[k]; if(v == null || v === false) continue;
    if(k === 'class') e.className = v;
    else if(k === 'html') e.innerHTML = v;
    else if(k.startsWith('on')) e.addEventListener(k.slice(2), v);
    else if(k === 'value') e.value = v;
    else e.setAttribute(k, v === true ? '' : v);
  }
  kids.flat(9).forEach(c => { if(c == null || c === false) return; e.append(c.nodeType ? c : document.createTextNode(c)); });
  return e;
}
const $ = (s, r) => (r || document).querySelector(s);
const $$ = (s, r) => [...(r || document).querySelectorAll(s)];
const decs = st => (String(st == null ? '' : st).split('.')[1] || '').length;
const rnd = (v, d) => +(+v).toFixed(d);
const esc = s => String(s).replace(/&/g,'&amp;').replace(/</g,'&lt;').replace(/>/g,'&gt;');
const fshow = v => typeof v === 'boolean' ? (v ? 'Sí' : 'No') : typeof v === 'string' ? '«' + v + '»' : String(rnd(v, 4));
const isMac = /Mac|iPhone|iPad/.test(navigator.platform || '');
function deq(a, b){
  if(a === b) return true;
  if(a == null || b == null) return a == null && b == null;
  if(typeof a !== 'object' || typeof b !== 'object') return false;
  if(Array.isArray(a) !== Array.isArray(b)) return false;
  const ka = Object.keys(a).filter(k => a[k] != null), kb = Object.keys(b).filter(k => b[k] != null);
  if(ka.length !== kb.length) return false;
  return ka.every(k => deq(a[k], b[k]));
}
function modDirty(){ return !deq(state, saved); }
function vwAnyDirty(){ return VW.View.dirty || VW.Server.dirty; }

const ICON = {
  forward:'<path d="M6 11l6-6 6 6M6 19l6-6 6 6"/>',
  right:'<path d="M5 6l6 6-6 6M13 6l6 6-6 6"/>',
  up:'<path d="M12 21V8M6 13l6-6 6 6M5 3h14"/>',
  pan:'<path d="M4 15c2.5 3.5 13.5 3.5 16 0M20 15l-.2-3.6M20 15l-3.4-1.2M12 4v6"/>',
  tilt:'<path d="M15 4c3.5 2.5 3.5 13.5 0 16M15 4l-3.6.4M15 4l.9 3.5M5 12h4"/>',
  roll:'<path d="M20 12a8 8 0 1 1-3-6.2M17 2.5V6h-3.5"/><circle cx="12" cy="12" r="1.5"/>',
  zoom:'<circle cx="10.5" cy="10.5" r="6"/><path d="M15 15l5.5 5.5M8 10.5h5M10.5 8v5"/>',
  chev:'<path d="M9 6l6 6-6 6"/>', info:'<circle cx="12" cy="12" r="9"/><path d="M12 11v6M12 7.5v.5"/>',
  lock:'<rect x="5" y="11" width="14" height="9" rx="2"/><path d="M8 11V8a4 4 0 0 1 8 0v3"/>',
  search:'<circle cx="11" cy="11" r="6.5"/><path d="M16 16l4.5 4.5"/>',
  folder:'<path d="M3 7a2 2 0 0 1 2-2h4l2 2h8a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z"/>',
  open:'<path d="M3 7a2 2 0 0 1 2-2h4l2 2h8a2 2 0 0 1 2 2v2H3z M3 11h18l-2 8H5z"/>',
  save:'<path d="M5 4h11l3 3v13H5zM8 4v5h7V4M8 20v-6h8v6"/>',
  down:'<path d="M12 4v11M7 11l5 5 5-5M5 20h14"/>',
  reset:'<path d="M4 12a8 8 0 1 1 2.5 5.8M4 12V6M4 12h6"/>',
  curve:'<path d="M4 20c8 0 8-16 16-16"/>', warn:'<path d="M12 4l9 16H3zM12 10v4M12 17v.5"/>'
};
const svg = n => h('span', { style:'display:contents', html:'<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true" focusable="false">' + ICON[n] + '</svg>' });

let toastT;
function toast(msg, action){
  const t = $('#toast'); t.hidden = false; t.replaceChildren(h('span', {}, msg));
  if(action) t.append(h('button', { type:'button', onclick: () => { t.hidden = true; action.fn(); } }, action.label));
  clearTimeout(toastT); toastT = setTimeout(() => { t.hidden = true; }, action ? 9000 : 3200);
}

/* ---------- rutas: 'speed.move' (estado del mod) o 'View/Nombre' (valor de View.lua / Server.lua) ---------- */
const isVWp = p => p.startsWith('View/') || p.startsWith('Server/');
const vwSplit = p => { const i = p.indexOf('/'); return [p.slice(0, i), p.slice(i + 1)]; };
function get(p){
  if(isVWp(p)){ const [k, n] = vwSplit(p); const a = VW[k].a; return a ? a.vals.get(n) : undefined; }
  return getPath(state, p);
}
function origOf(p){ const [k, n] = vwSplit(p); const b = VW[k].base; return b ? b.vals.get(n) : undefined; }
function savedOf(p){ return getPath(saved, p); }
let binds = {}, vwBinds = [], marks = [], summaries = [], cwRegs = [];
const bind = (p, f) => { if(isVWp(p)) vwBinds.push(f); else (binds[p] = binds[p] || []).push(f); };
function set(p, v, src){
  if(isVWp(p)){ const [k, n] = vwSplit(p); vwSet(k, n, typeof v === 'boolean' ? String(v) : fmtLua(v), src); return; }
  if(v === undefined || v === null) delPath(state, p); else setPath(state, p, v);
  (binds[p] || []).forEach(f => f(src));
  derived();
}

/* ---------- controles ---------- */
function shell(label, help, c, path, o){
  o = o || {};
  const lid = uid('l'), hid = uid('h');
  const lab = c.id ? h('label', { for:c.id, id:lid }, label) : h('span', { class:'lbl', id:lid }, label);
  if(c.main){ if(!c.id) c.main.setAttribute('aria-labelledby', lid); c.main.setAttribute('aria-describedby', hid); }
  const vw = isVWp(path);
  const hint = h('p', { class:'hint', id:hid }, help || '');
  hint.hidden = !help;
  const left = h('div', { class:'f-l' }, lab, o.code ? h('code', { class:'nm' }, o.code) : null, hint);
  const row = h('div', { class:'f field' + (o.stack ? ' stack' : ''), 'data-q':(label + ' ' + (help || '') + ' ' + (o.code || path)).toLowerCase() }, left, h('div', { class:'f-c' }, c.el));
  if(vw){
    const [k, n] = vwSplit(path);
    const rv = h('button', { type:'button', class:'lnk' }, '');
    const mr = h('div', { class:'modrow', hidden:true }, h('span', { class:'tag' }, 'modificado'), rv);
    left.append(mr);
    rv.addEventListener('click', () => { const bi = VW[k].base && VW[k].base.last.get(n); if(bi) vwSet(k, n, bi.expr); });
    marks.push(() => {
      const F = VW[k], v = get(path), orig = origOf(path), hasO = orig !== undefined;
      const m = hasO && !valEq(v, orig);
      const it = F.a && F.a.last.get(n), bi = F.base && F.base.last.get(n);
      const canRevert = m && bi && it && bi.expr !== it.expr;
      mr.hidden = !m; row.classList.toggle('is-chg', m);
      rv.hidden = !canRevert; rv.textContent = 'Volver al original (' + fshow(orig) + (o.unit ? ' ' + o.unit : '') + ')';
      const calc = it && typeof v === 'number' && !/^-?[\d.]+(?:[eE][+-]?\d+)?$/.test(it.expr);
      const t = [help, calc ? 'Calculado: ' + it.expr : null].filter(Boolean).join(' · ');
      hint.textContent = t; hint.hidden = !t;
    });
  } else if(!o.nomark){
    marks.push(() => { row.classList.toggle('is-chg', !deq(get(path), savedOf(path))); });
  }
  return row;
}

/* Número con deslizador (rango cómodo) y cuadro numérico (rango duro del mod) */
function numControl(path, label, smin, smax, step, o){
  o = o || {};
  const id = uid('n'), dec = o.free ? 6 : decs(step);
  const slider = smin != null && smax != null;
  const hard = o.hard || (slider && !o.free ? [smin, smax] : [-Infinity, Infinity]);
  const range = slider ? h('input', { type:'range', min:smin, max:smax, step, 'aria-label':label + ' (deslizador)' }) : null;
  const num = h('input', { type:'number', id, step:step || 'any', inputmode:'decimal' });
  if(isFinite(hard[0])) num.min = hard[0];
  if(isFinite(hard[1])) num.max = hard[1];
  const beyond = h('div', { class:'beyond-note', hidden:true });
  const wrap = h('div', { class:'numwrap' + (o.unit ? '' : ' nou') }, num, o.unit ? h('span', { class:'u', 'aria-hidden':'true' }, o.unit) : null);
  const el = h('div', {}, h('div', { class:'nf' + (slider ? '' : ' ns') }, range, wrap), beyond);
  const upd = src => {
    let v = get(path);
    if(v == null && o.def != null) v = o.def;
    if(v == null || typeof v !== 'number'){
      if(range){ range.disabled = true; range.value = smin; range.style.setProperty('--p', '0%'); range.style.setProperty('--f', 0); }
      num.disabled = true; num.value = ''; num.placeholder = o.ph ? o.ph() : ''; beyond.hidden = true; return;
    }
    num.disabled = false; if(range) range.disabled = false;
    if(src !== num && document.activeElement !== num) num.value = rnd(v, dec);
    if(range){
      const c = clamp(v, smin, smax);
      range.value = c; range.style.setProperty('--p', ((c - smin) / (smax - smin) * 100) + '%'); range.style.setProperty('--f', (c - smin) / (smax - smin));
      const out = v < smin || v > smax;
      num.classList.toggle('beyond', out); beyond.hidden = !out;
      if(out){
        const lim = v > smax ? hard[1] : hard[0];
        beyond.textContent = (v > smax ? 'Por encima del deslizador (máx. ' + smax + ')' : 'Por debajo del deslizador (mín. ' + smin + ')') +
          (isFinite(lim) ? '; el cuadro numérico admite hasta ' + lim + '.' : '; el cuadro numérico admite cualquier valor.');
      }
    }
  };
  const put = (n, from) => { n = clamp(n, hard[0], hard[1]); if(o.delDef && n === o.def) set(path, undefined, from); else set(path, n, from); };
  if(range) range.addEventListener('input', () => put(rnd(range.value, dec), range));
  num.addEventListener('input', () => { const n = parseFloat(num.value); if(num.value === '' || isNaN(n)) return; put(n, num); });
  num.addEventListener('change', () => { num.value = (get(path) == null ? o.def : get(path)) ?? ''; upd(); });
  bind(path, upd); upd();
  return { el, id, main:num, upd, range };
}
function numField(path, label, smin, smax, step, help, o){
  return shell(label, help, numControl(path, label, smin, smax, step, o), path, o);
}

function selControl(path, label, options, o){
  o = o || {};
  const def = o.def;
  const cur = () => { const v = get(path); return String(v == null ? def : v); };
  const apply = v => { if(o.delDef && v === def) set(path, undefined); else set(path, v); if(o.re) renderMain(o.id); };
  if(o.seg){
    const btns = options.map(([v, t]) => h('button', { type:'button', 'data-v':v, onclick: () => apply(v) }, t));
    const g = h('div', { class:'seg', role:'group', 'aria-label':label }, btns);
    const upd = () => btns.forEach(b => b.setAttribute('aria-pressed', String(b.dataset.v === cur())));
    bind(path, upd); upd(); return { el:g, main:g };
  }
  const id = o.id || uid('s');
  const sel = h('select', { id }, options.map(([v, t]) => h('option', { value:v }, t)));
  sel.addEventListener('change', () => apply(sel.value));
  const upd = () => { sel.value = cur(); };
  bind(path, upd); upd(); return { el:sel, id, main:sel };
}
function selField(path, label, options, help, o){ return shell(label, help, selControl(path, label, options, o), path, o); }

function swControl(path, o){
  o = o || {};
  const id = o.id || uid('w');
  const sw = h('input', { type:'checkbox', role:'switch', class:'sw', id });
  const t = h('span', { class:'swt' });
  const upd = () => { const v = o.get ? o.get() : !!get(path); sw.checked = v; t.textContent = v ? (o.on || 'Sí') : (o.off || 'No'); };
  sw.addEventListener('change', () => { if(o.onchange) o.onchange(sw.checked); else set(path, sw.checked); });
  bind(path, upd); upd();
  return { el:h('span', { class:'swrap' }, sw, o.hideText ? null : t), main:sw, id, upd };
}
function boolField(path, label, help, o){ return shell(label, help, swControl(path, o), path, o); }

/* Texto: o.del = vacío borra la clave; o.req = vacío se ignora y se restaura al salir */
function textControl(path, label, o){
  o = o || {};
  const id = uid('t');
  const inp = h('input', { type:'text', id, autocomplete:'off', spellcheck:'false', placeholder:o.ph || '', list:o.list || null, 'aria-label':o.aria || null });
  inp.addEventListener('input', () => {
    const t = inp.value.trim();
    if(!t){ if(o.del) set(path, undefined, inp); return; }
    set(path, t, inp);
  });
  if(o.req) inp.addEventListener('blur', () => { inp.value = get(path) ?? ''; });
  const upd = src => { if(src !== inp) inp.value = get(path) ?? ''; };
  bind(path, upd); upd();
  return { el:inp, id, main:inp };
}
function textField(path, label, help, o){ return shell(label, help, textControl(path, label, o), path, o); }

/* Valor propio opcional (sustituye al global solo para este eje) */
function ovField(path, label, smin, smax, step, help, o){
  o = o || {};
  const nc = numControl(path, label, smin, smax, step, Object.assign({}, o, { ph: () => 'global: ' + rnd(get(o.glob), decs(step)) }));
  const sw = swControl(path, { hideText:true, get: () => get(path) != null, onchange: on => set(path, on ? get(o.glob) : undefined) });
  sw.main.setAttribute('aria-label', 'Usar valor propio para ' + label);
  bind(o.glob, () => nc.upd());
  const row = h('div', { class:'f field stack', 'data-q':(label + ' ' + help).toLowerCase() },
    h('div', { class:'f-l' }, h('label', { for:nc.id }, label), h('p', { class:'hint' }, help)),
    h('div', { class:'ovr' }, sw.el, nc.el));
  marks.push(() => row.classList.toggle('is-chg', !deq(get(path), savedOf(path))));
  return row;
}

/* Lista de textos (patrones de dispositivo, capas) */
function chipList(path, label, help, sugg, emptyMsg, o){
  o = o || {};
  const box = h('div', { class:'chips', role:'list', 'aria-label':label });
  const inp = h('input', { type:'text', id:uid('c'), placeholder:'Escribe un nombre y pulsa Intro', autocomplete:'off', spellcheck:'false' });
  const add = v => {
    const items = String(v).split(o.split === false ? '\n' : ',').map(s => s.trim()).filter(Boolean); if(!items.length) return;
    let a = get(path).slice();
    for(const it of items){ if(a.includes(it)) toast('«' + it + '» ya está en la lista'); else a.push(it); }
    set(path, a); inp.value = '';
  };
  const paint = () => {
    const a = get(path);
    box.replaceChildren(
      ...(a.length ? a.map(v => h('span', { class:'chip', role:'listitem' }, (o.names && o.names[v]) || v, h('button', { type:'button', 'aria-label':'Quitar ' + v, onclick: () => set(path, get(path).filter(x => x !== v)) }, '×')))
                   : [h('span', { class:'empty' + (o.emptyWarn ? ' bad' : '') }, emptyMsg)]),
      ...sugg.filter(s => !a.includes(s[0])).map(s => h('button', { type:'button', class:'chip sug', 'aria-label':'Añadir ' + s[0], onclick: () => add(s[0]) }, '+ ' + s[1])));
  };
  inp.addEventListener('keydown', e => { if(e.key === 'Enter'){ e.preventDefault(); add(inp.value); } });
  const ctl = { el:h('div', {}, box, h('div', { class:'addrow' }, inp, h('button', { type:'button', class:'btn', onclick: () => add(inp.value) }, 'Añadir'))), id:inp.id, main:inp };
  bind(path, paint); paint();
  const row = shell(label, help, ctl, path, { stack:true });
  return row;
}

/* Filas plegables (ejes y grupos de parámetros) */
function accordion(id, o){
  const body = h('div', { class:'acc-body', id:id + '-b', role:'group', 'aria-labelledby':id + '-t' }, o.body);
  const sumEl = h('span', { class:'acc-s' });
  const btn = h('button', { type:'button', class:'acc-b', id:id + '-t', 'aria-controls':id + '-b' },
    o.icon ? h('span', { class:'ico', html:'<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">' + ICON[o.icon] + '</svg>' }) : null,
    h('span', { style:'min-width:0;flex:1' }, h('span', { class:'acc-t' }, o.title, o.sub ? h('em', {}, o.sub) : null), sumEl),
    h('span', { class:'chev', html:'<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">' + ICON.chev + '</svg>' }));
  const setOpen = v => { ui.open[id] = v; btn.setAttribute('aria-expanded', String(v)); body.hidden = !v; };
  btn.addEventListener('click', () => setOpen(!ui.open[id]));
  setOpen(!!(ui.open[id] ?? o.open));
  const el = h('div', { class:'acc' + (o.cls ? ' ' + o.cls : ''), id }, h('div', { class:'acc-h' }, btn, o.trail || null), body);
  return { el, sumEl, setOpen, btn, body };
}
