/* =====================================================================
   Configurador nuevo (nx): piezas comunes, apartados y render. Sustituye a renderHeader / renderMain / derived de ui_e.js
   (el resto de ui_*.js se usa tal cual: campos enlazados a state, archivos, marcadores, View.lua / Server.lua).
   ===================================================================== */
const NX_HOW = { forward:'empuja hacia delante', right:'mueve a la derecha', up:'mueve hacia arriba', pan:'gira a la derecha', tilt:'mira hacia arriba', roll:'inclina a la derecha', zoom:'acerca' };
const NX_AXT = { forward:'Adelante / atrás', right:'Izquierda / derecha', up:'Subir / bajar', pan:'Girar', tilt:'Mirar arriba / abajo', roll:'Inclinar (alabeo)', zoom:'Zoom' };
const NX_AXK = ['forward', 'right', 'up', 'pan', 'tilt', 'roll', 'zoom'];
/* nombre de cada boton (tambien en el resumen) */
const NX_BL = { 'shift':'Botón modificador', 'track.button':'Seguimiento', 'sticky.button':'Seguimiento fijo', 'autozoom.button':'Zoom automático', 'group_fit.button':'Encuadre de grupo',
  'shake.button':'Cámara en mano', 'level.button':'Nivelar horizonte', 'boost.move.button':'Traslación: velocidad alternativa', 'boost.turn.button':'Giro: velocidad alternativa',
  'speed_step.move.up':'Subir velocidad de traslación', 'speed_step.move.down':'Bajar velocidad de traslación', 'speed_step.turn.up':'Subir velocidad de giro', 'speed_step.turn.down':'Bajar velocidad de giro',
  'views.next_aircraft':'Avión siguiente', 'views.prev_aircraft':'Avión anterior', 'views.f2':'Órbita', 'views.object':'A bordo', 'views.orbit_free':'Órbita libre', 'views.free':'Cámara libre',
  'chase.button':'Vista de avión (encender / apagar)', 'views.cockpit':'Modo cabina', 'instance.switch':'Pasar a la otra instancia de DCS', 'instance.to1':'Pasar a la instancia 1', 'instance.to2':'Pasar a la instancia 2',
  'bookmarks.save':'Guardar marcador', 'bookmarks.next':'Marcador siguiente', 'bookmarks.prev':'Marcador anterior', 'bookmarks.delete':'Borrar marcador' };
for(let i = 1; i <= 8; i++) NX_BL['tp_buttons.b' + i] = 'Touch Portal ' + i;
const nxSec = t => h('h3', { class:'nxsec' }, t);
const nxSub = (...k) => h('p', { class:'nxsub' }, ...k);
function nxF(p){                      // campo por su ruta; [ruta, 'otra etiqueta'] le cambia la etiqueta
  if(typeof p === 'function') return p();
  const path = Array.isArray(p) ? p[0] : p, f = FLD[path];
  if(!f) return null;
  const r = f();
  if(Array.isArray(p)){ const l = r.querySelector('label, .lbl'); if(l) l.textContent = p[1]; }
  return r;
}
// v0.41.0 (fase 3 de la lectura directa): «Soltar ejes colgados» solo se ensena cuando los mandos se leen por DCS; con la lectura
// directa no hace nada en los ejes leidos del mando (sigue valiendo, con su valor, para un mando que la DLL no encuentre)
function nxRelease(){
  const box = h('div', { id:'nxRelease' }, nxF('axis_release'));
  const upd = () => { box.hidden = get('input_source') === 'auto'; };
  bind('input_source', upd); upd();
  return box;
}
function nxMore(list, title, plain){
  const kids = list.flatMap(p => Array.isArray(p) && typeof p[0] !== 'string' ? p : [nxF(p)]).filter(Boolean);
  if(!kids.length) return null;
  const key = 'more_' + NX.view + '_' + (NX.item[NX.view] || '') + '_' + (title || '');
  const d = h('details', { class:'nxmore' }, h('summary', {}, (title || 'Más opciones') + (plain ? '' : ' (' + kids.length + ')')), h('div', {}, ...kids));
  d.open = !!ui.open[key]; d.addEventListener('toggle', () => { ui.open[key] = d.open; });
  return d;
}
const NXM = [];        // barras en vivo: [ruta del eje, elemento]
/* Una asignacion (eje, boton o el modificador): la misma fila en todos los apartados */
function nxBind(path, label, o){
  o = o || {};
  const axis = o.kind === 'axis', isMod = path === 'shift';
  const c = getPath(state, path), has = isObj(c) && typeof c.src === 'string' && c.src.trim() !== '';
  const put = v => { set(path, v); renderMain(); };
  const cur = () => { const x = getPath(state, path); return isObj(x) ? clone(x) : {}; };
  const chip = has ? h('span', { class:'nxchip' }, c.src, h('i', { title:c.device || 'mando por defecto' }, c.device || '')) : h('span', { class:'nxchip none' }, axis ? 'Sin asignar' : isMod ? 'Sin botón modificador' : 'Sin botón (Touch Portal)');
  const mid = h('div', { class:'nxmid' }, chip, has && c.shift === true ? h('span', { class:'nxmod' }, '+ modificador') : null);
  if(axis){ const m = h('div', { class:'nxmeter', title:'El eje en vivo' }, h('i')); NXM.push([path, m.firstChild]); mid.append(m); }
  const opt = (text, on, fn) => { const i = h('input', { type:'checkbox' }); i.checked = !!on; i.addEventListener('change', () => fn(i.checked)); return h('label', { class:'nxopt' }, i, text); };
  if(has && !o.wizard){
    mid.append(h('span', { class:'nxbrk' }));
    if(axis) mid.append(opt('Invertir', c.invert === true, v => { const a = cur(); a.invert = v; put(a); }));
    if(!isMod) mid.append(opt('Con modificador', c.shift === true, v => { const a = cur(); if(v) a.shift = true; else delete a.shift; put(a); }));
  }
  const asg = h('button', { type:'button', class:'btn sm', title:axis ? 'Pulsa y ' + (NX_HOW[o.key] || 'mueve el eje') : 'Pulsa y después el botón del mando' }, has ? 'Cambiar' : 'Asignar');
  asg.addEventListener('click', () => nxStartListen(axis ? 'axis' : isMod ? 'mod' : 'button', asg, r => {
    const a = cur(); a.src = r.src;
    const frag = nxDevFrag(r.dev); if(frag) a.device = frag; else delete a.device;
    if(!isMod){ if(r.mod) a.shift = true; else delete a.shift; }
    if(axis) a.invert = !!r.neg;
    put(a);
  }));
  /* a mano: nombre del eje o boton y mando, como los llama DCS (sin mando que el navegador vea, o para un nombre que no detecta) */
  const mk = 'man_' + path;
  const man = h('button', { type:'button', class:'btn sm lnkb', title:'Escribir el nombre a mano' }, 'A mano');
  man.addEventListener('click', () => { ui.open[mk] = !ui.open[mk]; renderMain(); });
  if(ui.open[mk]){
    const nm = h('input', { type:'text', list:axis ? 'dl-axes' : 'dl-btn', placeholder:axis ? 'eje (JOY_X…)' : 'botón (JOY_BTN1…)', value:has ? c.src : '', autocomplete:'off', spellcheck:'false', 'aria-label':label + ': nombre' });
    const dv = h('input', { type:'text', list:'dl-nxdev', placeholder:'mando (vacío = por defecto)', value:(has && c.device) || '', autocomplete:'off', spellcheck:'false', 'aria-label':label + ': mando' });
    const upd = () => { const a = cur(), s = nm.value.trim(); if(!s){ set(path, undefined); return; } a.src = s; if(dv.value.trim()) a.device = dv.value.trim(); else delete a.device; set(path, a); };
    nm.addEventListener('input', upd); dv.addEventListener('input', upd);
    nm.addEventListener('change', () => renderMain()); dv.addEventListener('change', () => renderMain());
    mid.append(h('div', { class:'nxman' }, nm, dv));
  }
  const rem = has && !o.wizard ? h('button', { type:'button', class:'btn sm lnkb', onclick: () => put(undefined) }, 'Quitar') : null;
  const hint = o.wizard ? 'Para asignar: ' + NX_HOW[o.key] : (o.hint || '');
  const row = h('div', { class:'nxbind', 'data-path':path }, h('div', { class:'f-l nxlab' }, label, hint ? h('small', {}, hint) : null), mid, h('div', { class:'nxact' }, asg, man, rem));
  marks.push(() => { row.classList.toggle('is-chg', !deq(getPath(state, path), getPath(saved, path))); });
  return cwReg(row, axis ? path + '.src' : path);
}
const nxBtn = (path, hint) => nxBind(path, NX_BL[path] || path, { hint });
/* opciones propias de un eje (las de «Opciones del eje» del configurador anterior) */
function nxAxisMore(key){
  const a = state.axes[key]; if(!isObj(a)) return null;
  const P = 'axes.' + key + '.', id = 'nxax_' + key;
  const msw = swControl(P + 'minus', { id:id + '_minus', on:'Activo', off:'No', get: () => !!(state.axes[key] && state.axes[key].minus),
    onchange: on => { if(on) state.axes[key].minus = { src:'JOY_Z', mode:'unsigned' }; else delete state.axes[key].minus; renderMain(id + '_minus'); } });
  const kids = [
    selField(P + 'mode', 'Tipo de eje', [['full', 'Completo (−1 a 1)'], ['unsigned', 'Gatillo (reposa en −1)']], 'Los gatillos y deslizadores suelen reposar en −1.', { seg:true, stack:true, def:'full', delDef:true }),
    numField(P + 'scale', 'Escala', -5, 5, 0.1, 'Multiplica la salida del eje (negativo = invierte).', { hard:[-100, 100], def:1, delDef:true }),
    ovField(P + 'deadzone', 'Zona muerta propia', 0, 0.5, 0.01, 'Sustituye a la general solo para este eje.', { hard:[0, 0.95], glob:'deadzone' }),
    ovField(P + 'expo', 'Curva propia', -1, 1, 0.01, 'Sustituye a la general solo para este eje.', { hard:[-1, 1], glob:'expo' }),
    shell('Segundo eje que resta (dos gatillos)', 'Un eje suma y este otro resta.', msw, P + 'minus', { stack:true })];
  if(key === 'zoom') kids.unshift(shell('Eje absoluto (palanca de gases, deslizador)', 'La posición del eje es el zoom: un extremo, el más abierto; el otro, el más cerrado. Para ejes sin muelle, que se quedan donde los dejas. Apagado, el eje marca la velocidad del zoom.',
    swControl(P + 'absolute', { id:id + '_abs', on:'Activo', off:'No', get: () => !!(state.axes[key] && state.axes[key].absolute === true),
      onchange: on => { if(on) state.axes[key].absolute = true; else delete state.axes[key].absolute; renderMain(id + '_abs'); } }), P + 'absolute', { stack:true }));
  if(isObj(a.minus)) kids.push(h('div', { class:'subpanel' }, h('div', { class:'axgrid' },
      textField(P + 'minus.device', 'Mando', 'Vacío = por defecto.', { stack:true, list:'dl-nxdev', ph:'por defecto', del:true, aria:'Mando del eje que resta' }),
      cwReg(textField(P + 'minus.src', 'Eje', 'Nombre DCS del eje.', { stack:true, list:'dl-axes', req:true, aria:'Eje que resta' }), P + 'minus.src')),
    selField(P + 'minus.mode', 'Tipo de eje', [['full', 'Completo'], ['unsigned', 'Gatillo']], '', { seg:true, stack:true, def:'full', delDef:true })));
  return nxMore([kids], 'Más opciones de «' + NX_AXT[key] + '»');
}
const nxAxisRows = wizard => NX_AXK.flatMap(k => [nxBind('axes.' + k, NX_AXT[k], { kind:'axis', key:k, wizard }), wizard ? null : nxAxisMore(k)]).filter(Boolean);

/* ---------- funciones ---------- */
const NX_FN = [
  { k:'track', n:'Seguimiento', d:'La cámara mira sola al avión o a la formación más cercana a donde apuntas.',
    btns:[['track.button'], ['sticky.button', 'Se queda con el avión actual aunque otro pase más cerca']],
    basic:[['track.smoothing', 'Suavidad'], ['track.radius', 'Distancia entre aviones de un grupo']],
    more:[['track.toggle', 'Seguimiento: alternar (un pulso enciende, otro apaga)'], ['sticky.toggle', 'Seguimiento fijo: alternar'], 'track.rate', 'track.lead', 'track.compensate', 'track.stabilize', 'track.offset_frame', 'track.offset_max', 'track.offset_return', 'track.approach', 'track.switch_margin', 'track.hop_hold', 'track.regroup'] },
  { k:'autozoom', n:'Zoom automático', need:'Seguimiento', d:'Mantiene el avión del mismo tamaño en pantalla aunque se acerque o se aleje.',
    btns:[['autozoom.button']], basic:['autozoom.auto', 'autozoom.strength', 'autozoom.smoothing'], more:[['autozoom.toggle', 'Alternar (un pulso enciende, otro apaga)']] },
  { k:'fit', n:'Encuadre de grupo', need:'Seguimiento', d:'Abre el zoom lo justo para que toda la formación quepa en la imagen.',
    btns:[['group_fit.button']], basic:['group_fit.auto', 'autozoom.fit'], more:[['group_fit.toggle', 'Alternar (un pulso enciende, otro apaga)']] },
  { k:'shake', n:'Cámara en mano', d:'Un vaivén suave, como una cámara al hombro. A bordo del avión, el soporte cede con las g.',
    btns:[['shake.button']], basic:['shake.amplitude', 'shake.frequency'], more:[['shake.toggle', 'Alternar (un pulso enciende, otro apaga)'], 'shake.position', 'shake.ramp', 'shake.onboard_gain', 'shake.onboard_frequency', 'shake.onboard_damping'] },
  { k:'level', n:'Nivelar horizonte', d:'Endereza la cámara con el horizonte mientras está encendido.',
    btns:[['level.button']], basic:['level.rate'], more:[['level.toggle', 'Alternar (un pulso enciende, otro apaga)'], 'level.roll', 'level.pitch', 'level.smoothing', 'level.vertical_off', 'level.vertical_on'] },
  { k:'speed', n:'Cambios de velocidad', d:'Ir más despacio o más deprisa sobre la marcha: una velocidad alternativa con un botón, y subir o bajar la velocidad base paso a paso.',
    btns:[['boost.move.button'], ['boost.turn.button'], ['speed_step.move.up'], ['speed_step.move.down'], ['speed_step.turn.up'], ['speed_step.turn.down']],
    basic:[['boost.move.factor', 'Traslación: velocidad alternativa'], ['boost.turn.factor', 'Giro: velocidad alternativa']],
    more:[['boost.move.toggle', 'Traslación alternativa: alternar'], ['boost.move.ramp', 'Traslación alternativa: rampa'], ['boost.turn.toggle', 'Giro alternativo: alternar'], ['boost.turn.ramp', 'Giro alternativo: rampa'],
      () => nxSec('Subir / bajar la velocidad de traslación'), () => stepFields('move', 'm/s', 100, 5000, 0.5, 10).slice(2), () => nxSec('Subir / bajar la velocidad de giro'), () => stepFields('turn', '°/s', 60, 720, 1, 10).slice(2)] },
  { k:'chase', n:'Vista de avión', d:'La cámara va con un avión: en órbita a su alrededor, fija a bordo, o libre junto a él.',
    btns:[['views.next_aircraft'], ['views.prev_aircraft'], ['views.f2', 'La cámara sigue al avión y los ejes la orbitan'], ['views.object', 'Cámaras fijas en el avión'], ['views.orbit_free', 'Va con el avión y se mueve con los seis ejes'], ['views.free', 'Suelta el avión'], ['chase.button']],
    basic:['chase.distance', ['view_transition.duration', 'Tiempo del viaje hasta el avión'], ['chase.onboard_speed', 'A bordo: velocidad al mover la cámara']],
    more:['views.buttons', ['chase.toggle', 'Vista de avión: alternar'], 'chase.elevation', 'chase.azimuth', 'chase.frame', 'chase.lag', 'chase.orbit_rate', 'chase.zoom_rate', 'chase.min_distance', 'chase.max_distance', ['chase.onboard_turn', 'A bordo: velocidad de giro'], 'chase.speed_blend', 'view_transition.duration_long', 'view_transition.max_distance'] },
  { k:'cockpit', n:'Modo cabina', d:'Mueve la cabeza dentro de la cabina con los seis ejes. Al llegar al borde, la cámara sale a la vista a bordo y vuelve.',
    btns:[['views.cockpit']], basic:['views.cockpit_exit'], more:[] },
  { k:'inst', n:'Dos instancias de DCS', d:'Con dos DCS abiertos, un botón pasa el mando de uno a otro, o a uno concreto (la instancia 1 es la de puerto base más bajo). Asigna los mismos botones en la configuración de cada instancia. Necesita el vigilante de cambio de ventana: lo arranca el plugin de Touch Portal, o tú con Camera6DOF-SwitchHelper.cmd.',
    btns:[['instance.switch'], ['instance.to1'], ['instance.to2']], basic:['instance.autostart'], more:['udp_port'] },
  { k:'tp', n:'Botones para Touch Portal', d:'Un botón del mando que dispara acciones de Touch Portal (OBS, otros plugins…): al pulsarlo, el plugin dispara su evento «Controller button» con el número de la casilla. En Touch Portal, pon en ese evento las acciones que quieras (mejor en un Flow, para usarlo también desde un botón de la pantalla). Funciona en la cámara libre (F11), como los demás botones del mod.',
    btns:[1, 2, 3, 4, 5, 6, 7, 8].map(i => ['tp_buttons.b' + i]), basic:[], more:[] },
];
const NX_BM_BTN = ['bookmarks.save', 'bookmarks.next', 'bookmarks.prev', 'bookmarks.delete'];
const nxHas = p => { const c = getPath(state, p); return isObj(c) && !!c.src; };
function nxFnBody(f){
  return [h('h3', { class:'nxt' }, f.n), nxSub(f.d), f.need ? note('', 'info', 'Solo actúa con el ', h('b', {}, f.need), ' encendido.') : null,
    nxSec(f.btns.length > 1 ? 'Botones' : 'Botón'), ...f.btns.map(b => nxBtn(b[0], b[1])),
    f.basic.length ? nxSec('Ajustes') : null, ...f.basic.map(nxF), nxMore(f.more)];
}
/* ---------- resumen ---------- */
function nxSummary(devKey){
  const L = cwList().filter(b => nxDevKey(b) === devKey), ctl = {};
  L.forEach(b => { (ctl[b.show.toUpperCase()] = ctl[b.show.toUpperCase()] || { src:b.show, axis:b.path.startsWith('axes.'), n:[], m:[] })[b.sh ? 'm' : 'n'].push(b); });
  const ord = r => (r.axis ? '0' : '1') + r.src.toUpperCase().replace(/\d+/g, x => x.padStart(3, '0'));
  const rows = Object.values(ctl).sort((a, b) => ord(a) < ord(b) ? -1 : 1);
  const lab = b => b.path.startsWith('axes.') ? (NX_AXT[b.path.split('.')[1]] || b.label) + (b.path.endsWith('minus.src') ? ' (resta)' : '') : (NX_BL[b.path] || b.label);
  const cell = list => list.length ? h('td', {}, ...list.flatMap((b, i) => [i ? ', ' : null, h('a', { onclick: () => nxGoto(b.path) }, lab(b))]), list.length > 1 ? h('span', { class:'nxtag warn', style:'margin-left:8px' }, 'repetido') : null) : h('td', { class:'empty' }, '—');
  const tbl = (t, list) => list.length ? [nxSec(t), h('table', { class:'nxsum' }, h('tr', {}, h('th', {}, 'Control'), h('th', {}, 'Normal'), h('th', {}, 'Con modificador')), ...list.map(r => h('tr', {}, h('td', { class:'ctl' }, r.src), cell(r.n), cell(r.m))))] : [];
  return [h('h3', { class:'nxt' }, devKey || 'Mando por defecto'), nxSub(devKey ? 'Lo que el mod usa de este mando.' : 'Ejes y botones sin mando propio: usan ' + ((state.device_patterns || []).length ? '«' + state.device_patterns.join('», «') + '»' : 'cualquier mando') + '.'),
    ...tbl('Ejes', rows.filter(r => r.axis)), ...tbl('Botones', rows.filter(r => !r.axis))];
}
const nxDevKey = b => { const c = getPath(state, b.path.replace(/\.src$/, '')); return (isObj(c) && c.device) || ''; };
/* donde se configura cada asignacion */
function nxWhere(path){
  if(path.startsWith('axes.')) return ['movimiento', 'ejes'];
  if(path === 'shift') return ['funciones', 'mod'];
  if(NX_BM_BTN.includes(path)) return ['marcadores', 'libre'];
  const f = NX_FN.find(x => x.btns.some(b => b[0] === path));
  return f ? ['funciones', f.k] : ['resumen', ''];
}
function nxGoto(path){ const w = nxWhere(path); NX.item[w[0]] = w[1]; nxGo(w[0]); }

/* ---------- apartados ---------- */
const NXV = {
  inicio:{ t:'Primeros pasos' },
  movimiento:{ t:'Movimiento', lead:'Qué palanca mueve la cámara, y con qué tacto.', items: () => [
    { k:'ejes', n:'Ejes', tag:NX_AXK.filter(k => nxHas('axes.' + k)).length + ' de 7', body: () => [h('h3', { class:'nxt' }, 'Ejes'),
      nxSub('Pulsa ', h('b', {}, 'Asignar'), ' y mueve el eje en el sentido que se indica al pasar el ratón; si mantienes el modificador mientras lo mueves, queda «con modificador». La barra lo muestra en vivo.'), ...nxAxisRows(false)] },
    { k:'tacto', n:'Tacto', body: () => [h('h3', { class:'nxt' }, 'Tacto'), nxSub('Vale para todos los ejes; cada eje puede llevar su zona muerta y su curva en sus «Más opciones».'),
      nxF('speed.move'), nxF('speed.turn'), nxF('smoothing'),
      h('div', { class:'peekrow' }, h('button', { type:'button', class:'btn sm', onclick: () => openSheet(true) }, svg('curve'), 'Ver la curva de respuesta')),
      nxMore(['deadzone', 'expo', 'zoom.mode', ['zoom.fov_rate', 'Zoom: velocidad'], ['zoom.fov_min', 'Zoom más cerrado'], ['zoom.fov_max', 'Zoom más abierto']])] },
    { k:'mandos', n:'Mandos', tag:String(NX.devs.length || nxPads().length), body: nxMandos },
  ] },
  funciones:{ t:'Funciones', lead:'Cada función, con su botón y sus ajustes en el mismo sitio. Sin botón, se maneja desde Touch Portal.',
    items: () => [
  { k:'mod', n:'Botón modificador', tag:nxHas('shift') ? String(state.shift.src).replace(/^JOY_/, '') : 'sin botón', tagOn:nxHas('shift'), body: () => {
      const w = cwList().filter(b => b.sh);
      return [h('h3', { class:'nxt' }, 'Botón modificador'),
        nxSub('Un botón que, mientras lo mantienes, da una segunda función a los demás: un mismo eje puede ser el zoom y, con el modificador, subir y bajar. Es el «shift» del mando; él solo no hace nada.'),
        nxBind('shift', 'Botón modificador'), nxSec('Lo que tienes con modificador'),
        w.length ? h('div', { class:'nxlist' }, ...w.map(b => h('div', {}, h('div', { class:'grow' }, h('b', {}, b.path.startsWith('axes.') ? NX_AXT[b.path.split('.')[1]] || b.label : NX_BL[b.path] || b.label), h('small', {}, b.show + ' + modificador')), h('button', { type:'button', class:'btn sm', onclick: () => nxGoto(b.path) }, 'Ir'))))
          : nxSub('Nada todavía. Marca «Con modificador» en un eje o en un botón, o mantén el modificador mientras lo asignas.')]; } },
      ].concat(NX_FN.map(f => ({ k:f.k, n:f.n, tag:f.btns.some(b => nxHas(b[0])) ? 'con botón' : f.k === 'tp' ? 'sin botón' : 'Touch Portal', tagOn:f.btns.some(b => nxHas(b[0])), body: () => nxFnBody(f) }))) },
  marcadores:{ t:'Marcadores', tab:'bm', lead:'Posiciones de cámara guardadas y recorridos entre ellas.', items: () => nxMarcadores() },
  dcs:{ t:'DCS', tab:'view', lead:'Límites y ajustes que pone DCS, no el mod. Se guardan como copia en tu Saved Games (no tocan la instalación) y valen al reiniciar DCS.', items: () => nxDcs() },
  resumen:{ t:'Resumen', lead:'Qué hace cada eje y cada botón de cada mando. Pulsa una función para ir a donde se configura.', items: () => {
    const L = cwList(), keys = [...new Set(L.map(nxDevKey))].sort();
    const free = Object.keys(NX_BL).filter(p => !nxHas(p) && p !== 'shift' && !p.startsWith('tp_buttons.'));   // (los de Touch Portal solo existen con botón)
    return [...keys.map(k => ({ k:'d:' + k, n:k || 'Mando por defecto', tag:String(L.filter(b => nxDevKey(b) === k).length), body: () => nxSummary(k) })),
      { k:'none', n:'Sin botón', tag:String(free.length), body: () => [h('h3', { class:'nxt' }, 'Funciones sin botón'), nxSub('Se manejan desde Touch Portal. Pulsa una para ponerle botón.'),
        h('div', { class:'nxlist' }, ...free.map(p => h('div', {}, h('div', { class:'grow' }, h('b', {}, NX_BL[p])), h('button', { type:'button', class:'btn sm', onclick: () => nxGoto(p) }, 'Ir'))))] }]; } },
  avanzado:{ t:'Avanzado', lead:'Perfiles, puertos y diagnóstico. Lo normal es no tocar nada aquí.', items: () => {
    const extra = Object.keys(state).filter(k => !KNOWN_KEYS.includes(k));
    return [
      { k:'perfiles', n:'Perfiles', body: () => [h('h3', { class:'nxt' }, 'Perfiles'), nxSub('Cada perfil es una configuración completa guardada con un nombre (en Config\\Camera6DOF profiles). Cargar uno no cambia el archivo de DCS hasta que pulses «Guardar».'), h('div', { id:'pfBody' })] },
      { k:'mod', n:'El mod', body: () => [h('h3', { class:'nxt' }, 'El mod'), nxF('enabled'), nxF('language'), nxF('input_source'), nxRelease(), nxF('cockpit_release'), nxF('debug.overlay'), nxF('udp_port'),
        extra.length ? note('', 'info', 'Opciones que este configurador no conoce y se conservan al guardar: ', h('code', { class:'k' }, extra.join(', '))) : null] },
      { k:'rec', n:'Grabador', body: () => [h('h3', { class:'nxt' }, 'Grabador'), nxSub('Para diagnosticar un fallo: graba lo que el mod lee de DCS y lo que hace.'), nxF('debug.record'), nxF('debug.record_minutes'), nxF('debug.record_radius'), nxF('debug.record_keep'), nxF('debug.timing')] },
      { k:'archivo', n:'Archivo', body: () => [h('h3', { class:'nxt' }, 'Archivo de configuración'), nxSub('Abrir otro Camera6DOF.lua, descargar una copia o empezar de cero.'),
        h('div', { class:'btnrow' }, h('button', { type:'button', class:'btn', id:'btnOpen', onclick:openFile }, svg('open'), 'Abrir archivo…'), h('button', { type:'button', class:'btn', id:'btnDownload', onclick:download }, svg('down'), 'Descargar'),
          h('button', { type:'button', class:'btn', id:'btnReset', onclick:resetDefaults }, svg('reset'), 'Empezar de cero'), h('button', { type:'button', class:'btn', onclick: () => openSheet(true) }, svg('curve'), 'Ver el archivo'))] },
    ]; } },
};
function nxMandos(){
  const P = nxPads(), names = NX.devs.map(d => d.name);
  return [h('h3', { class:'nxt' }, 'Mandos'),
    nxSub('Mientras estás en la cámara libre, DCS no recibe los mandos que usa el mod; al volver a la cabina, sí.'),
    nxSec('Mandos que ve DCS'),
    names.length ? h('div', { class:'nxlist' }, ...NX.devs.map(d => h('div', {}, h('div', { class:'grow' }, h('b', {}, d.name), h('small', {}, d.axes.length + ' ejes · ' + d.btns.length + ' botones')))))
      : note('warn', 'info', cfgDir ? 'El mod aún no ha anotado tus mandos. Abre DCS una vez con Camera6DOF v0.28.0 o posterior y pulsa «Volver a leer».' : 'Conecta la carpeta Config de DCS para leer los mandos que ve DCS.'),
    h('div', { class:'btnrow' }, cfgDir ? h('button', { type:'button', class:'btn sm', onclick: async () => { await nxLoadDevs(); renderMain(); toast(NX.devs.length ? NX.devs.length + ' mando(s) leídos' : 'Sin lista de mandos todavía'); } }, 'Volver a leer') : h('button', { type:'button', class:'btn sm primary', onclick: () => pfConnect() }, svg('folder'), 'Conectar carpeta Config…'),
      NX.devDate ? h('span', { class:'hint' }, 'Anotados por el mod el ' + NX.devDate) : null),
    nxSec('Mandos que ve el navegador'),
    P.length ? h('div', { class:'nxlist' }, ...P.map(p => { const cur = nxDcsName(p);
        const sel = h('select', { 'aria-label':'Mando de DCS' }, h('option', { value:'' }, names.length ? '(sin emparejar)' : '(sin lista de DCS)'), ...names.map(n => h('option', { value:n }, n)));
        sel.value = cur || ''; sel.addEventListener('change', () => { nxSetPair(p, sel.value); renderMain(); });
        return h('div', {}, h('div', { class:'grow' }, h('b', {}, nxPadName(p)), h('small', {}, p.axes.length + ' ejes · ' + p.buttons.length + ' botones' + (nxIsStd(p) ? ' · tipo Xbox' : ''))), h('span', { class:'hint' }, 'en DCS es'), sel); }))
      : nxSub('Ninguno todavía: pulsa un botón de cada mando con esta ventana activa.'),
    nxSec('Mandos por defecto'), nxF(['device_patterns', 'Mandos por defecto']),
    nxSub('Los ejes y botones sin mando propio usan estos. Un mando distinto (por ejemplo unos pedales) queda apuntado en su eje al asignarlo.')];
}
/* ---------- primeros pasos ---------- */
const NX_CREDIT = 'Camera6DOF por Deliverator. Se puede redistribuir citando la autoría; no se permite el uso comercial sin contacto previo con el autor (CC BY-NC 4.0). Hecho para Camera6DOF v0.46.1.';
const NX_VER = (NX_CREDIT.match(/v(\d+\.\d+\.\d+)/) || [])[1];
/* lo que el configurador ha reconocido en la carpeta conectada */
function nxFound(){
  const I = cfgInfo || {}, li = (ok, ...t) => h('li', { class: ok ? 'ok' : 'no' }, h('b', {}, ok ? '✓ ' : '✗ '), ...t), L = [];
  L.push(li(loadedFromFile && I.cfg, I.cfg ? (loadedFromFile ? 'Camera6DOF.lua: cargado.' : 'Camera6DOF.lua: está en la carpeta, pero no se ha cargado (hay cambios sin guardar).') : 'Camera6DOF.lua: aún no existe; se creará al guardar.'));
  L.push(li(NX.devs.length > 0, NX.devs.length ? 'Mandos anotados por el mod: ' + NX.devs.length + (NX.devDate ? ' (' + NX.devDate + ').' : '.')
    : I.devs ? 'Camera6DOF_Dispositivos.lua está, pero no se ha podido leer ningún mando.' : 'El mod aún no ha anotado tus mandos: abre DCS una vez (basta el menú) con Camera6DOF v0.28.0 o posterior.'));
  if(I.mod == null) L.push(h('li', { class:'na' }, h('b', {}, '· '), 'Mod instalado: no se puede comprobar desde la carpeta Config. Si quieres que se compruebe, conecta Saved Games\\DCS.'));
  else if(I.mod === '') L.push(li(false, 'Mod instalado: no lo encuentro en ' + cfgRoot.name + '\\Scripts. Instálalo con Actualizar.cmd.'));
  else if(!I.hook) L.push(li(false, 'Mod instalado: falta Scripts\\Hooks\\Camera6DOF-hook.lua (DCS no lo cargará). Vuelve a ejecutar Actualizar.cmd.'));
  else if(I.mod === NX_VER) L.push(li(true, 'Mod instalado: v' + I.mod + ', la misma versión que este configurador.'));
  else L.push(li(false, 'Mod instalado: v' + I.mod + '; este configurador es de la v' + NX_VER + '. Usa el configurador que viene con tu versión del mod, o actualiza el mod con Actualizar.cmd.'));
  return note('', 'info', h('div', {}, h('b', {}, dirLabel() + (cfgMirrors.length ? ' conectadas.' : ' conectada.'))), h('ul', { class:'nxfound', id:'nxFound' }, ...L), ...nxInstances(), ...nxLogInfo(I));
}
// v0.41.0: con Saved Games conectada y varias carpetas DCS*, las instancias que se actualizan a la vez al guardar
function nxInstances(){
  if(!cfgMirrors.length) return [];
  const li = (c, ...t) => h('li', { class:c }, h('b', {}, c === 'ok' ? '✓ ' : c === 'no' ? '✗ ' : '· '), ...t), L = [];
  L.push(li('ok', cfgRoot.name + ': puerto ' + state.udp_port + '. Es la que se ve y se edita aquí (sus perfiles, sus mandos y sus archivos de vistas).'));
  cfgMirrors.forEach((m, i) => {
    if(!m.has) L.push(li('na', m.name + ': aún no tiene Camera6DOF.lua; al guardar se creará con el puerto ' + mirrorPort(m, i) + '.'));
    else if(m.same === false) L.push(li('no', m.name + ': puerto ' + mirrorPort(m, i) + '. Su configuración es distinta de la de ' + cfgRoot.name + ': al guardar se igualará (conserva su puerto).'));
    else L.push(li('ok', m.name + ': puerto ' + mirrorPort(m, i) + '. Misma configuración; al guardar se actualiza a la vez (conserva su puerto).'));
  });
  return [h('div', { class:'nxlogt' }, h('b', {}, 'Instancias de DCS'), h('small', {}, ' (al guardar se escribe la misma configuración en todas; solo cambia el puerto)')), h('ul', { class:'nxfound', id:'nxInst' }, ...L)];
}
// v0.40.0: lo que dice el log del mod de la ultima vez que DCS lo cargo (solo con Saved Games\\DCS conectada: cfgInfo.log, logParse)
function nxLogInfo(I){
  const G = I.log;
  if(!G) return [];
  const li = (c, ...t) => h('li', { class:c }, h('b', {}, c === 'ok' ? '✓ ' : c === 'no' ? '✗ ' : '· '), ...t), L = [];
  const when = G.mtime ? new Date(G.mtime).toLocaleDateString(C6D_LANG === 'en' ? 'en-GB' : 'es-ES', { day:'numeric', month:'short' }) : '';
  if(I.mod && I.mod !== '?' && G.ver !== I.mod) L.push(li('no', 'DCS cargó la v' + G.ver + ' y la instalada es la v' + I.mod + ': todavía no has abierto DCS con la versión instalada.'));
  else L.push(li('ok', 'DCS cargó el mod v' + G.ver + (when ? ' (' + when + ', ' + G.at + ').' : ' (' + G.at + ').')));
  if(!G.mission) L.push(li('na', 'En esa sesión no se llegó a entrar en una misión.'));
  if(G.dll === 'on') L.push(li('ok', 'Lectura directa de los mandos: en marcha' + (G.devs.length ? ' (' + G.devs.join(', ') + ')' : '') + '. Ejes leídos del mando: ' + G.axDir
    + (G.axDcs ? '; todavía por DCS (sin comprobar): ' + G.axDcs : '') + (G.btnAll != null ? '. Botones leídos del mando: ' + G.btnDir + ' de ' + G.btnAll + '.' : '.')));
  else if(G.dll === 'compare') L.push(li('na', 'Lectura directa de los mandos: solo compara (la cámara va por DCS). Se cambia en Avanzado → El mod.'));
  else if(G.dll === 'off') L.push(li('na', 'Lectura directa de los mandos: desactivada (los mandos se leen por DCS). Se cambia en Avanzado → El mod.'));
  else if(G.dll === 'fail') L.push(li('no', 'Lectura directa de los mandos: no funcionó (c6input.dll no se pudo cargar o dio un error) y los mandos se leen por DCS. Mira las líneas «entrada directa» de Logs\\Camera6DOF_Hook.log.'));
  else L.push(li('na', 'Lectura directa de los mandos: el log no dice nada (el mod aún no había leído los mandos).'));
  if(G.stuck) L.push(li('ok', 'DCS dejó colgado un eje o un botón ' + G.stuck + (G.stuck === 1 ? ' vez' : ' veces') + ' en esa sesión' + (G.dll === 'on' ? '; con la lectura directa no afectó.' : '.')));
  if(G.warns.length){ const w = G.warns[G.warns.length - 1]; L.push(li('no', 'Avisos en el log: ' + G.warns.length + '. El último: «' + (w.length > 180 ? w.slice(0, 180) + '…' : w) + '»')); }
  else L.push(li('ok', 'Sin avisos en el log.'));
  if(G.tm && G.tm.n){
    const T = G.tm, f = x => x.toFixed(2).replace('.', C6D_LANG === 'en' ? '.' : ',');
    L.push(li(T.o3 ? 'na' : 'ok', 'Lo que tarda el mod (medido en ' + T.n + ' fotogramas): ' + f(T.sum / T.n) + ' ms de media por fotograma'
      + (T.fine ? ', ' + f(T.max) + ' ms el peor; fotogramas de más de 1 ms: ' + T.o1 + ', de más de 3 ms: ' + T.o3 + '.' : ' (sin c6input.dll el reloj va de 1 ms en 1 ms y el peor fotograma no se puede medir).')
      + ' A 90 fps cada fotograma dura 11 ms.'));
  }
  return [h('div', { class:'nxlogt' }, h('b', {}, 'Última sesión de DCS con el mod'), h('small', {}, ' (según Logs\\Camera6DOF_Hook.log)')), h('ul', { class:'nxfound', id:'nxLog' }, ...L)];
}
const NX_STEPS = [['Carpeta de DCS', 'dónde se guarda'], ['Tu mando', 'cuál vas a usar'], ['Ejes', 'muévelos'], ['Listo', 'a volar']];
function nxInicio(){
  const st = NX.step, nav = d => () => { NX.step = Math.max(0, Math.min(3, st + d)); renderMain(); };
  const foot = (last) => h('div', { class:'nxfoot' }, st ? h('button', { type:'button', class:'btn', onclick:nav(-1) }, 'Atrás') : h('span'),
    last ? h('button', { type:'button', class:'btn primary', id:'nxFinish', onclick: async () => { await saveFile(); nxGo('movimiento'); } }, svg('save'), 'Guardar y terminar') : h('button', { type:'button', class:'btn primary', id:'nxNext', onclick:nav(1) }, 'Siguiente'));
  let card;
  if(st === 0){
    card = [h('h3', {}, '1 · Conecta tu carpeta de DCS'), nxSub('Es ', h('b', {}, 'Saved Games\\DCS'), ' (o DCS.openbeta, o la de la instancia que quieras configurar; también vale su carpeta Config). El configurador guarda ahí tu configuración, lee qué mandos ve DCS y comprueba el mod instalado. Solo hay que hacerlo una vez: se recuerda.'),
      !hasFS ? note('warn', 'info', 'Este navegador no puede abrir carpetas. Con Chrome o Edge se guarda directamente; con este, puedes seguir y descargar el archivo al final.')
        : cfgDir ? [nxFound(), h('div', { class:'btnrow' }, h('button', { type:'button', class:'btn sm', id:'nxChange', onclick: () => pfConnect() }, svg('folder'), 'Cambiar de carpeta…'))]
        : h('button', { type:'button', class:'btn primary', id:'nxConnect', onclick: () => pfConnect() }, svg('folder'), pfNeedsPerm ? 'Reconectar carpeta (permiso)…' : 'Conectar carpeta de DCS…')];
  } else if(st === 1){
    const P = nxPads(), names = NX.devs.length ? NX.devs.map(d => [d.name, d.axes.length + ' ejes · ' + d.btns.length + ' botones · visto por DCS']) : P.map(p => [nxDcsName(p) || nxPadName(p), 'visto por el navegador']);
    const pats = (state.device_patterns || []).map(x => String(x).toLowerCase());
    card = [h('h3', {}, '2 · ¿Con qué vas a mover la cámara?'), nxSub('Marca el mando principal. Podrás usar otro para algún eje (por ejemplo unos pedales para el alabeo): basta con moverlo al asignar ese eje.'),
      ...(names.length ? names.map(([n, s]) => { const r = h('input', { type:'radio', name:'nxdev' }); r.checked = pats.length === 1 && n.toLowerCase().includes(pats[0]);
          r.addEventListener('change', () => { set('device_patterns', [n]); renderMain(); }); return h('label', { class:'nxdev' }, r, h('div', {}, h('b', {}, n), h('small', {}, s))); })
        : [note('warn', 'info', 'Todavía no hay lista de mandos. Abre DCS una vez con el mod instalado para que los anote, o pulsa un botón del mando para que lo vea el navegador. También puedes seguir: al asignar los ejes moviéndolos se apunta el mando.')]),
      pats.length ? nxSub('Ahora mismo: «' + state.device_patterns.join('», «') + '».') : null];
  } else if(st === 2){
    card = [h('h3', {}, '3 · Mueve cada eje'), nxSub('Pulsa ', h('b', {}, 'Asignar'), ' y mueve la palanca o el gatillo que quieras para ese movimiento, en el sentido que se indica. Si un movimiento no lo vas a usar, déjalo sin asignar.'), ...nxAxisRows(true)];
  } else {
    card = [h('h3', {}, '4 · Listo'), nxSub('Guarda y abre DCS. En una misión, pulsa ', h('b', {}, 'F11'), ' y mueve el mando.'),
      h('div', { class:'nxlist' },
        h('div', {}, h('div', { class:'grow' }, h('b', {}, 'Ajustar cómo se mueve'), h('small', {}, 'Velocidad, suavizado, sentido de cada eje')), h('button', { type:'button', class:'btn sm', onclick: () => nxGo('movimiento') }, 'Movimiento')),
        h('div', {}, h('div', { class:'grow' }, h('b', {}, 'Seguir a un avión, cámaras a bordo, zoom automático…'), h('small', {}, 'Cada función, con su botón y sus ajustes')), h('button', { type:'button', class:'btn sm', onclick: () => nxGo('funciones') }, 'Funciones')),
        h('div', {}, h('div', { class:'grow' }, h('b', {}, 'Ver qué hace cada botón de cada mando'), h('small', {}, 'Resumen de todo lo asignado')), h('button', { type:'button', class:'btn sm', onclick: () => nxGo('resumen') }, 'Resumen')))];
  }
  return [h('div', { class:'nxhead' }, h('h2', {}, 'Primeros pasos'), h('p', {}, 'Cuatro pasos y la cámara se mueve. Todo lo demás se puede ajustar después, o no tocarse nunca.')),
    h('ol', { class:'nxsteps' }, ...NX_STEPS.map((s, i) => h('li', { class:i < st ? 'done' : i === st ? 'cur' : '', onclick: () => { NX.step = i; renderMain(); } }, s[0], h('b', {}, s[1])))),
    h('div', { class:'nxcard' }, ...card.filter(Boolean), foot(st === 3))];
}

/* ---------- cabecera y render (sustituyen a los de ui_e.js) ---------- */
function nxGo(v){ NX.view = v; NX.touched = true; ui.q = ''; openSheet(false); renderMain(); window.scrollTo({ top:0, behavior:'instant' }); }
function switchTab(id){ nxGo(id === 'bm' ? 'marcadores' : id === 'view' ? 'dcs' : 'movimiento'); }
function renderHeader(){
  const b = $('#btnCfg'); b.onclick = () => pfConnect(); updateCfgBtn();
  const T = $('#tabs');                      // las pestanas no se rehacen en cada repintado (un clic en una a medio repintar se perdia)
  if(!T.children.length) T.replaceChildren(...Object.entries(NXV).map(([id, v]) =>
    h('button', { type:'button', class:'tab', role:'tab', id:'tab-' + id, 'data-tab':id, onclick: () => nxGo(id) }, v.t)));
  for(const t of T.children) t.setAttribute('aria-selected', String(NX.view === t.dataset.tab));
  const sig = ui.tab + '|' + vwDest;
  if(NX.hdr === sig) return;
  NX.hdr = sig;
  const kbd = h('span', { class:'kbd', 'aria-hidden':'true' }, isMac ? '⌘S' : 'Ctrl S');
  const A = $('#actions');
  if(ui.tab === 'mod') A.replaceChildren(
    h('button', { type:'button', class:'btn', id:'btnSheet', onclick: () => openSheet(true) }, svg('curve'), 'Ver archivo'),
    h('button', { type:'button', class:'btn primary', id:'btnSave', title:'Guardar la configuración', onclick:saveFile }, svg('save'), 'Guardar', kbd));
  else if(ui.tab === 'bm') A.replaceChildren(
    h('button', { type:'button', class:'btn', id:'bmExportTop', onclick:bmExportAll }, svg('down'), 'Exportar todos'),
    h('button', { type:'button', class:'btn primary', id:'bmSaveAll', onclick:nxSaveAll }, svg('save'), 'Guardar', kbd));
  else A.replaceChildren(
    h('button', { type:'button', class:'btn primary', id:'vwSave', onclick:nxVwSaveAll }, svg('save'), vwDest === 'inst' ? 'Guardar en instalación' : 'Guardar copia', kbd));
}
/* en Marcadores hay opciones del mod (botones, tiempos) y archivos de marcadores: «Guardar» guarda las dos cosas */
async function nxSaveAll(){ if(modDirty()) await saveFile(); if(bmDirty()) await bmSaveAll(); }
function spy(){}
function renderMain(focusId){
  if(NX.painting){ NX.again = true; return; }        // un campo con el foco lanza «change» al quitarlo: no repintar dentro del repintado
  NX.painting = true;
  try{ nxRender(focusId); }finally{ NX.painting = false; }
  if(NX.again){ NX.again = false; setTimeout(renderMain, 0); }
}
function nxRender(focusId){
  binds = {}; vwBinds = []; marks = []; summaries = []; dgroups = []; cwRegs = []; bmMarkFns = []; NXM.length = 0;
  const V = NXV[NX.view] || NXV.inicio;
  ui.tab = V.tab || 'mod';
  const m = $('#main'), y = window.scrollY;
  const kids = [h('div', { id:'msgLoad', role:'alert', hidden:true }), h('div', { id:'cwBar', class:'note warn', role:'status', hidden:true })];
  if(NX.view === 'inicio') kids.push(...nxInicio());
  else {
    const items = V.items(), real = items.filter(i => i.k);
    const cur = real.find(i => i.k === NX.item[NX.view]) || real[0];
    NX.item[NX.view] = cur.k;
    const railItem = i => {
      if(!i.k) return h('div', { class:'nxrh' }, i.head);
      const tg = h('span', { class:'nxtag' });
      const up = () => { const r = i.live ? i.live() : null; tg.textContent = r ? r[0] : (i.tag || ''); tg.className = 'nxtag' + (r ? (r[1] ? ' ' + r[1] : '') : i.tagOn ? ' on' : ''); tg.hidden = !tg.textContent; };
      up(); if(i.live) marks.push(up);
      return h('button', { type:'button', 'data-item':i.k, 'aria-current':String(i === cur), onclick: () => { NX.item[NX.view] = i.k; renderMain(); window.scrollTo({ top:0, behavior:'instant' }); } }, h('span', {}, i.n), tg);
    };
    kids.push(h('div', { class:'nxhead' }, h('h2', {}, V.t), h('p', {}, V.lead)),
      h('div', { class:'nxcols' },
        h('div', { class:'nxrail', role:'tablist', 'aria-label':V.t }, ...items.map(railItem)),
        h('div', { class:'nxgroup', id:'nxDetail' }, ...[].concat(cur.body()).flat().filter(Boolean))));
  }
  kids.push(h('p', { class:'foot', id:'credit' }, NX_CREDIT));
  m.replaceChildren(...kids);
  renderHeader();
  paintLoadMsg(); paintProfiles();
  derived();
  window.scrollTo({ top:y, behavior:'instant' });
  if(focusId){ const e = document.getElementById(focusId); if(e) e.focus({ preventScroll:true }); }
}
{ const f0 = hdAdd; hdAdd = function(){ const n = hdPick && String(hdPick.name || '').trim(); f0(); if(n && hdBlocks(VW.Server.cur).some(b => b.name === n)){ NX.hd = n; renderMain(); } }; }
{ const f0 = hdAddMeasured; hdAddMeasured = function(name){ f0(name); NX.hd = name; renderMain(); }; }
function updateConflicts(){               // (el de ui_e.js solo actuaba en la pestaña del mod)
  const r = cwConflicts();
  for(const g of cwRegs){
    const c = r.byPath[g.path];
    g.row.classList.toggle('cw', !!c);
    g.warn.hidden = !c;
    if(c) g.warn.textContent = CW_T.same + c.map(x => x.label + (x.maybe ? CW_T.maybe : '')).join(', ');
  }
  const bar = $('#cwBar'); if(!bar) return;
  bar.hidden = !r.groups.length || NX.view === 'inicio';
  if(r.groups.length) bar.replaceChildren(svg('warn'), h('div', {}, h('b', {}, String(r.groups.length)), CW_T.bar1,
    ...r.groups.flatMap((g, i) => [i ? ' · ' : '', h('b', {}, g.show), ' → ' + [...g.labels].join(' / ')])));
}
function derived(){
  marks.forEach(f => f()); summaries.forEach(f => f()); updateConflicts();
  updateStatus(); updateCurve(); updateCode(); updateDcsMeta(); updateActions();
}
function nxFrame(){
  try{ nxPadStatus(); nxTrack(); nxPoll(); }catch(e){ const b = $('#padBar'); if(b) b.textContent = 'Error en la detección de mandos: ' + e.message; }
  if(NXM.length){
    const sh = nxModHeld();
    for(const [path, bar] of NXM){
      const a = getPath(state, path); let v = 0;
      if(isObj(a) && a.src){
        const rival = NX_AXK.some(k => { const x = state.axes[k]; return x !== a && isObj(x) && x.src === a.src && (x.device || '') === (a.device || '') && (x.shift === true) === sh; });
        if((a.shift === true) === sh || !rival) v = Math.max(-1, Math.min(1, nxLive(a)));
      }
      bar.style.left = (v < 0 ? 50 + v * 50 : 50) + '%'; bar.style.width = Math.abs(v) * 50 + '%';
    }
  }
  requestAnimationFrame(nxFrame);
}

/* ---------- arranque (como el de ui_e.js, con lo nuevo) ---------- */
/* Punto de partida neutro: sin los ejes ni los botones de la configuracion de ejemplo del paquete. Asi un usuario nuevo empieza
   con todo sin asignar, y al cargar un archivo no reaparece un eje o un boton que se quito. */
for(const [p] of CW_BTN) delPath(DEFAULTS, p);
delPath(DEFAULTS, 'chase.button');
DEFAULTS.axes = {}; DEFAULTS.device_patterns = [];
DEFAULTS.language = window.C6D_LANG || 'en';          // una configuracion nueva nace con el idioma de este configurador
state = clone(DEFAULTS); saved = clone(DEFAULTS);
{ const f0 = mergeConfig;       // los ejes del archivo, tal cual: sin rellenar los que falten
  mergeConfig = function(user){ const c = f0(user); if(!isObj(user.axes)) c.axes = {};
    if(user.language !== 'en' && user.language !== 'es') c.language = window.C6D_LANG || 'en';      // un archivo sin idioma toma el de este configurador
    return c; }; }
{ const f0 = pfAttach;          // al conectar la carpeta: la lista de mandos que anota el mod
  pfAttach = async function(dir, opts){ await f0(dir, opts); await nxLoadDevs();
    if(loadedFromFile && Object.keys(state.axes).length && NX.view === 'inicio' && NX.step === 0 && !NX.touched) NX.view = 'movimiento';
    renderMain(); }; }
function measure(){ document.documentElement.style.setProperty('--hh', $('#top').offsetHeight + 'px'); }
addEventListener('resize', measure);
$('#backdrop').addEventListener('click', () => openSheet(false));
$('#main').addEventListener('click', e => { const t = e.target.closest && e.target.closest('.f-l .hint'); if(t) t.classList.toggle('open'); });   // ayuda completa
addEventListener('keydown', e => {
  if(e.key === 'Escape' && ui.sheet) openSheet(false);
  if((e.ctrlKey || e.metaKey) && !e.shiftKey && !e.altKey && e.key.toLowerCase() === 's'){
    e.preventDefault();
    if(ui.tab === 'view') nxVwSaveAll(); else if(ui.tab === 'bm') nxSaveAll(); else saveFile();
  }
});
addEventListener('beforeunload', e => { if(modDirty() || vwAnyDirty() || bmDirty()){ e.preventDefault(); e.returnValue = ''; } });
addEventListener('gamepadconnected', () => { if(NX.view === 'movimiento' && NX.item.movimiento === 'mandos') renderMain(); });
document.body.append(
  h('datalist', { id:'dl-axes' }, AXIS_NAMES.map(v => h('option', { value:v }))),
  h('datalist', { id:'dl-dev' }, DEVICE_HINTS.map(v => h('option', { value:v }))),
  h('datalist', { id:'dl-nxdev' }),
  h('datalist', { id:'dl-btn' }, BUTTON_NAMES.map(v => h('option', { value:v }))),
  h('datalist', { id:'dl-maps' }, BM_MAPS.map(v => h('option', { value:v }))),
  h('input', { type:'file', id:'fileIn', accept:'.lua,text/plain', hidden:true }));
$('#fileIn').addEventListener('change', async ev => { const f = ev.target.files[0]; if(f) loadText(await f.text(), f.name, null); ev.target.value = ''; });
renderScope(); renderMain(); measure();
setTimeout(measure, 150); if(document.fonts) document.fonts.ready.then(measure);
pfRestore();
vwRestore();
requestAnimationFrame(nxFrame);
window.__c6 = { nx:NX, go:nxGo, get state(){ return state; }, get saved(){ return saved; }, toLua, parseLua, mergeConfig, loadText, DEFAULTS, render:renderMain,
  setDevs(list){ NX.devs = list; renderMain(); }, setDirs(i, c){ instDir = i; cfgDir = c; updateCfgBtn(); },
  hd:{ blocks:hdBlocks, limits:hdLimits, setLimits:hdSetLimits, fromViews:hdFromViews, names:hdNames, addBlock:hdAddBlock, changes:hdChanges, get pick(){ return hdPick; } },
  rt:{ get files(){ return rtFiles; }, parse:rtParse, serialize:rtSerialize, angles:rtAngles, setAngles:rtSetAngles, len:rtLen, create:rtCreate },
  bm:{ get groups(){ return bmGroups; }, parse:bmParse, serialize:bmSerialize, edge:bmEdge, angles:bmAngles, dir:bmDir, saveAll:bmSaveAll, refresh:bmRefresh, create:bmCreate, imp:bmImport },
  VW, vwApply, vwSaveInst, vwRestoreInst, vwSetDest, get vwDest(){ return vwDest; }, vwSet, vwRenderAll, vwTab, vwChangeList, vwDrift, vwOutText, vwRebuildText, vwRebuild, vwSave, vwLoad,
  analyze, luaPatch, pfConnect, bmRefresh, get vwKind(){ return vwKind; } };
