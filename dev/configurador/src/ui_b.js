/* =====================================================================
   Pestaña del mod: secciones
   ===================================================================== */
function sec(id, title, desc, ...kids){
  return h('section', { class:'sec', id:'sec-' + id, 'aria-labelledby':'h-' + id },
    h('div', { class:'sec-h' }, h('h2', { id:'h-' + id }, title), h('span', { class:'dot', title:'Hay cambios sin guardar en esta sección' }), desc ? h('p', {}, desc) : null), ...kids);
}
const subHead = (t, trail) => h('div', { class:'sub' }, h('h3', {}, t), trail || null);
const note = (kind, icon, ...kids) => h('div', { class:'note' + (kind ? ' ' + kind : '') }, svg(icon), h('div', {}, ...kids));

/* ---------- Ejes ---------- */
const AXIS_ICON = { forward:'forward', right:'right', up:'up', tilt:'tilt', roll:'roll', pan:'pan', zoom:'zoom' };
function axisSummary(k){
  const a = state.axes[k];
  if(!a) return 'Desactivado';
  const parts = [a.src];
  if(a.invert) parts.push('invertido');
  if(a.shift === true) parts.push('con shift');
  if(a.device) parts.push(a.device);
  if(a.mode === 'unsigned') parts.push('gatillo');
  if(a.scale != null && Number(a.scale) !== 1) parts.push('×' + rnd(a.scale, 4));
  if(isObj(a.minus) && a.minus.src) parts.push('resta con ' + a.minus.src);
  const ov = ['deadzone', 'expo'].filter(x => typeof a[x] === 'number').length;
  if(ov) parts.push(ov + (ov === 1 ? ' ajuste propio' : ' ajustes propios'));
  return parts.join(' · ');
}
function axisCard(key, title, desc){
  const P = 'axes.' + key + '.';
  const id = 'axis_' + key;
  const a = state.axes[key];
  const isZoom = key === 'zoom';
  let body, trail = null;
  if(!a){
    body = [h('p', { class:'hint' }, desc), h('p', { class:'hint' }, 'Activa el zoom con el interruptor de la derecha para asignarle un eje.')];
  } else {
    const grid = h('div', { class:'axgrid' },
      textField(P + 'device', 'Dispositivo', 'Vacío = los dispositivos por defecto.', { stack:true, list:'dl-dev', ph:'por defecto', del:true, aria:'Dispositivo' }),
      cwReg(textField(P + 'src', 'Eje', 'Nombre DCS del eje.', { stack:true, list:'dl-axes', req:true, aria:'Eje' }), P + 'src'),
      boolField(P + 'invert', 'Invertir sentido', '', { stack:true, on:'Invertido', off:'Normal' }));
    const hasAdv = !!(a.mode || (a.scale != null && Number(a.scale) !== 1) || a.deadzone != null || a.expo != null || a.minus || a.shift);
    const minusOn = isObj(a.minus);
    const minusKids = [];
    const msw = swControl(P + 'minus', { id:id + '_minus', on:'Activo', off:'No', get: () => !!(state.axes[key] && state.axes[key].minus),
      onchange: on => { if(on) state.axes[key].minus = { src:'JOY_Z', mode:'unsigned' }; else delete state.axes[key].minus; renderMain(id + '_minus'); } });
    const mrow = shell('Segundo eje que resta (dos gatillos)', 'Un eje suma y este otro resta; útil con los gatillos de un mando (tipo «Gatillo»).', msw, P + 'minus', { stack:true });
    minusKids.push(mrow);
    if(minusOn) minusKids.push(h('div', { class:'subpanel' },
      h('div', { class:'axgrid' },
        textField(P + 'minus.device', 'Dispositivo', 'Vacío = por defecto.', { stack:true, list:'dl-dev', ph:'por defecto', del:true, aria:'Dispositivo del eje que resta' }),
        cwReg(textField(P + 'minus.src', 'Eje', 'Nombre DCS del eje.', { stack:true, list:'dl-axes', req:true, aria:'Eje que resta' }), P + 'minus.src')),
      selField(P + 'minus.mode', 'Tipo de eje', [['full', 'Completo'], ['unsigned', 'Gatillo']], '', { seg:true, stack:true, def:'full', delDef:true })));
    const adv = accordion(id + '_adv', { title:'Opciones del eje', cls:'adv', open:hasAdv, body:[
      selField(P + 'mode', 'Tipo de eje', [['full', 'Completo (−1 a 1)'], ['unsigned', 'Gatillo (reposa en −1)']], 'Los gatillos y deslizadores suelen reposar en −1.', { seg:true, stack:true, def:'full', delDef:true }),
      numField(P + 'scale', 'Escala', -5, 5, 0.1, 'Multiplica la salida del eje (admite de −100 a 100; negativo = invierte).', { hard:[-100, 100], def:1, delDef:true }),
      ovField(P + 'deadzone', 'Zona muerta propia', 0, 0.5, 0.01, 'Sustituye a la global solo para este eje.', { hard:[0, 0.95], glob:'deadzone' }),
      ovField(P + 'expo', 'Curva propia', -1, 1, 0.01, 'Sustituye a la global solo para este eje.', { hard:[-1, 1], glob:'expo' }),
      swField(P + 'shift', 'Solo con el botón shift', 'Shift + eje: este eje solo mueve con el botón shift pulsado, y mientras tanto el eje normal del mismo control se queda quieto (p. ej., giro en JOY_RX y zoom en JOY_RX con shift).'),
      ...minusKids ] });
    body = [h('p', { class:'hint' }, desc), grid, adv.el];
  }
  if(isZoom){
    const sw = swControl('axes.zoom', { id:'axis_zoom_on', hideText:true, get: () => !!state.axes.zoom,
      onchange: on => { if(on) state.axes.zoom = { src:'JOY_SLIDER1', device:'', invert:false }; else delete state.axes.zoom; renderMain('axis_zoom_on'); } });
    sw.main.setAttribute('aria-label', 'Activar el eje de zoom');
    const t = h('span', { class:'swt' }, a ? 'Activo' : 'Apagado');
    trail = h('span', { class:'swrap trail' }, sw.el, t);
  }
  const acc = accordion(id, { title, sub:key, icon:AXIS_ICON[key], body, trail, open:key === 'forward', cls:isZoom && !a ? 'off' : '' });
  const upd = () => { acc.sumEl.textContent = axisSummary(key); acc.sumEl.title = acc.sumEl.textContent; };
  summaries.push(upd); upd();
  acc.el.addEventListener('focusin', () => { if(state.axes[key] && ui.curve !== key){ ui.curve = key; syncCurveSel(); updateCurve(); } });
  return acc;
}

function renderPerfiles(){
  const body = h('div', { id:'pfBody' });
  const s = sec('perfiles', 'Perfiles', 'Cada perfil es un archivo .lua dentro de Saved Games\\DCS\\Config\\Camera6DOF profiles, con el mismo formato que Camera6DOF.lua. Cargar un perfil no toca el archivo de DCS hasta que pulses «Guardar».', body);
  return s;
}
function renderMovimiento(){
  const s = sec('movimiento', 'Movimiento y respuesta', 'Se aplican a todos los ejes. Cada eje puede tener sus propios valores de zona muerta y curva en «Opciones del eje».',
    numField('speed.move', 'Velocidad de traslación', 0, 500, 1, 'Metros por segundo con el eje a fondo. El deslizador llega a 500; el cuadro numérico admite hasta 100000.', { unit:'m/s', hard:[0, 100000] }),
    numField('speed.turn', 'Velocidad de giro', 0, 360, 1, 'Grados por segundo con el eje a fondo. El deslizador llega a 360; el cuadro numérico, a 3600.', { unit:'°/s', hard:[0, 3600] }),
    numField('smoothing', 'Suavizado', 0, 1.5, 0.01, 'Segundos que tarda en responder. 0 = sin suavizado. El deslizador llega a 1.5; el cuadro, a 5.', { unit:'s', hard:[0, 5] }),
    numField('deadzone', 'Zona muerta', 0, 0.5, 0.01, 'Parte central del eje que se ignora. El deslizador llega a 0.5; el cuadro admite hasta 0.95.', { hard:[0, 0.95] }),
    numField('expo', 'Curva (expo)', -1, 1, 0.01, '0 = lineal. Positivo: más fino cerca del centro (1 = cúbica). Negativo: más sensible cerca del centro (−1 = máximo).', { hard:[-1, 1] }));
  s.append(h('div', { class:'peekrow' }, h('button', { type:'button', class:'btn sm', onclick: () => openSheet(true) }, svg('curve'), 'Ver curva y código')));
  return s;
}
function renderEjes(){
  const cards = AXIS_INFO.map(([k, t, d]) => axisCard(k, t, d));
  const list = h('div', { class:'axlist' }, cards.map(c => c.el));
  const tools = h('div', { class:'tools' },
    h('button', { type:'button', class:'btn sm', onclick: () => cards.forEach(c => c.setOpen(true)) }, 'Desplegar todos'),
    h('button', { type:'button', class:'btn sm', onclick: () => cards.forEach(c => c.setOpen(false)) }, 'Plegar todos'));
  const extra = Object.keys(state.axes).filter(k => !AXIS_INFO.some(i => i[0] === k));
  return sec('ejes', 'Ejes', 'Qué eje físico mueve cada cosa. «Dispositivo»: fragmento del nombre tal y como lo ve DCS (sin distinguir mayúsculas); vacío = los dispositivos por defecto. Los nombres exactos aparecen en Camera6DOF_Hook.log (línea «capa construida»).',
    tools, list, extra.length ? note('warn', 'warn', 'Ejes que el configurador no muestra pero se conservan: ' + extra.join(', ')) : null);
}
function renderZoom(){
  const fov = state.zoom.mode === 'fov';
  const items = [
    selField('zoom.mode', 'Modo', [['fov', 'Campo de visión'], ['off', 'Desactivado']],
      'El eje cambia el FOV real de la cámara: suave y proporcional. «Desactivado» quita el zoom aunque haya un eje asignado.', { id:'zoomMode', re:true })
  ];
  if(fov){
    items.push(
      numField('zoom.fov_rate', 'Velocidad', 0.1, 4, 0.05, 'Con el eje a fondo, el FOV se divide por e (~2,7) cada 1/velocidad segundos. 1 = ~1 s; sube para hacer zoom más rápido.', { hard:[0.05, 10] }),
      numField('zoom.fov_min', 'FOV mínimo', 3, 60, 0.1, 'Zoom máximo (grados). Más bajo = más acercamiento. 3° es el mínimo que permite DCS: por debajo el motor no acerca más, aunque se cambie View.lua. Cerca de 3° es un teleobjetivo fuerte: cualquier temblor se nota, así que conviene subir la estabilización y la amortiguación del seguimiento.', { unit:'°', hard:[3, 139] }),
      numField('zoom.fov_max', 'FOV máximo', 30, 140, 1, 'Zoom mínimo (grados). DCS admite hasta 140.', { unit:'°', hard:[4, 140] }));
  }
  const s = sec('zoom', 'Zoom', 'El eje cambia el campo de visión de la cámara (DCS.setCurrentFOV) de forma continua. Asigna un eje en la fila «Zoom» de Ejes; eje positivo = acercar (usa «invertir» si sale al revés).', ...items);
  if(state.zoom.mode === 'off') s.classList.add('dim');
  return s;
}

/* Botón asignado: nombre del botón + dispositivo (sin botón, la función está desactivada) */
/* Aviso de conflicto de asignación: cada campo de botón/eje se registra aquí y updateConflicts() (ui_e.js) rellena el aviso */
function cwReg(row, path){
  const warn = h('p', { class:'cwarn', hidden:true, role:'status' });
  (row.querySelector('.f-l') || row).append(warn);
  cwRegs.push({ row, path, warn });
  return row;
}
function btnAssign(base, label, help, key){
  key = key || '.button';
  const c = getPath(state, base + key) || {};
  const nm = h('input', { type:'text', id:uid('b'), list:'dl-btn', placeholder:'sin botón', value:c.src || '', autocomplete:'off', spellcheck:'false', 'aria-label':label + ': botón' });
  const dv = h('input', { type:'text', list:'dl-dev', placeholder:'dispositivo', value:c.device || '', autocomplete:'off', spellcheck:'false', 'aria-label':label + ': dispositivo' });
  const isShift = base + key === 'shift';
  const sh = isShift ? null : h('input', { type:'checkbox', 'aria-label':label + ': solo con el botón shift' });
  if(sh) sh.checked = c.shift === true;
  const upd = () => {
    const src = nm.value.trim();
    if(!src) set(base + key, undefined, nm);
    else { const b = { src }; if(dv.value.trim()) b.device = dv.value.trim(); if(sh && sh.checked) b.shift = true; set(base + key, b, nm); }
  };
  nm.addEventListener('input', upd); dv.addEventListener('input', upd); if(sh) sh.addEventListener('change', upd);
  const shWrap = sh ? h('label', { class:'shk', title:'Solo con el botón shift pulsado (combinación shift + botón). Necesita un botón shift en «Botón shift».' }, sh, ' + shift') : null;
  const ctl = { el:h('div', { class:sh ? 'two shrow' : 'two' }, nm, dv, shWrap), id:nm.id, main:nm };
  return cwReg(shell(label, help, ctl, base + key, {}), base + key);
}
function featGroup(title, base, kids){
  const tag = h('span', { class:'tag ok' });
  // sin botón la función sigue disponible desde Touch Portal (control remoto), salvo con remote.enabled = false
  const upd = () => { const b = getPath(state, base + '.button'), auto = getPath(state, base + '.auto') === true;
    const remote = !(state.remote && state.remote.enabled === false);
    tag.className = 'tag ' + ((b && b.src) || auto ? 'ok' : 'off');
    tag.textContent = b && b.src ? 'Botón ' + b.src : auto ? 'Siempre con el seguimiento' : remote ? 'Sin botón: solo Touch Portal' : 'Sin botón: desactivado'; };
  summaries.push(upd); upd();
  return h('div', { class:'grp' }, subHead(title, tag), kids);
}
function stepGroup(title, base, kids){
  const tag = h('span', { class:'tag ok' });
  const upd = () => { const u = getPath(state, base + '.up'), d = getPath(state, base + '.down'); const n = (u && u.src ? 1 : 0) + (d && d.src ? 1 : 0);
    tag.className = 'tag ' + (n ? 'ok' : 'off'); tag.textContent = n === 2 ? 'Subir y bajar asignados' : n ? 'Solo un botón asignado' : (state.remote && state.remote.enabled === false) ? 'Sin botones: desactivado' : 'Sin botones: solo Touch Portal'; };
  summaries.push(upd); upd();
  return h('div', { class:'grp' }, subHead(title, tag), kids);
}
function stepFields(k, unit, minSl, maxSl, minStep, maxStep){
  const P = 'speed_step.' + k + '.';
  return [
    btnAssign('speed_step.' + k, 'Botón «subir»', 'Cada pulsación multiplica la velocidad base por «Paso»; manteniéndolo se repite. Se muestra la velocidad en pantalla aunque el indicador de depuración esté apagado.', '.up'),
    btnAssign('speed_step.' + k, 'Botón «bajar»', 'Cada pulsación divide la velocidad base por «Paso».', '.down'),
    numField(P + 'step', 'Paso', 1.05, 2, 0.05, '1.25 = un 25 % más (o menos) por pulsación. El deslizador va de 1.05 a 2; el cuadro admite de 1.01 a 4.', { unit:'×', hard:[1.01, 4] }),
    numField(P + 'min', 'Velocidad mínima', 0, minSl, minStep, 'Por debajo de este valor no baja más. El ajuste se restablece al empezar cada misión.', { unit, hard:[0.01, 100000] }),
    numField(P + 'max', 'Velocidad máxima', 1, maxSl, maxStep, 'Por encima de este valor no sube más.', { unit, hard:[0.01, 100000] }),
    numField(P + 'repeat_delay', 'Retardo de repetición', 0.1, 2, 0.05, 'Segundos manteniendo el botón antes de empezar a repetir.', { unit:'s', hard:[0.1, 2] }),
    numField(P + 'repeat_rate', 'Repeticiones por segundo', 0, 30, 1, 'Ritmo al mantener el botón. 0 = sin repetición (un paso por pulsación).', { unit:'/s', hard:[0, 30] })];
}
function shiftGroup(){
  const tag = h('span', { class:'tag ok' });
  const upd = () => { const b = state.shift; tag.className = 'tag ' + (b && b.src ? 'ok' : 'off'); tag.textContent = b && b.src ? 'Botón ' + b.src : 'Sin shift'; };
  summaries.push(upd); upd();
  return h('div', { class:'grp' }, subHead('Botón shift (combinaciones)', tag), [
    btnAssign('', 'Botón shift', 'Mientras lo mantienes pulsado, los botones marcados con «+ shift» hacen su función en lugar de la normal del mismo botón (shift + botón), y los ejes marcados con «Solo con shift» sustituyen al eje normal que use el mismo control (shift + eje). Un botón sin combinación con shift funciona igual con o sin shift. El botón shift no hace nada por sí solo.', 'shift')]);
}
function renderBotones(){
  return sec('botones', 'Botones', 'Funciones opcionales sobre un botón. Escribe el nombre del botón como lo ve DCS (JOY_BTN1, JOY_BTN2…; la cruceta es JOY_BTN_POV1_U/_R/_D/_L). Sin botón, la función solo se puede usar desde Touch Portal (control remoto). El botón solo se «roba» a DCS en el dispositivo indicado. Marca «+ shift» para que un botón solo actúe con el botón shift pulsado.',
    shiftGroup(),
    featGroup('Velocidad de traslación aumentada', 'boost.move', [
      btnAssign('boost.move', 'Botón', 'Multiplica la velocidad de movimiento mientras se mantiene el botón (o con un pulso, si activas «toggle»).'),
      numField('boost.move.factor', 'Multiplicador', 0.1, 20, 0.1, '3 = tres veces más rápido. Menor que 1 = modo lento. Deslizador de 0.1 a 20; el cuadro admite desde 0.05.', { unit:'×', hard:[0.05, 20] }),
      numField('boost.move.ramp', 'Rampa', 0, 5, 0.05, 'Segundos en pasar de la velocidad normal a la aumentada (0 = de golpe). El deslizador llega a 5; el cuadro, a 10.', { unit:'s', hard:[0, 10] }),
      boolField('boost.move.toggle', 'Toggle (un pulso activa, otro desactiva)', '')]),
    featGroup('Velocidad de giro aumentada', 'boost.turn', [
      btnAssign('boost.turn', 'Botón', 'Igual, para la velocidad de rotación (cabeceo, alabeo y giro).'),
      numField('boost.turn.factor', 'Multiplicador', 0.1, 20, 0.1, '2 = el doble de rápido.', { unit:'×', hard:[0.05, 20] }),
      numField('boost.turn.ramp', 'Rampa', 0, 5, 0.05, 'Segundos en pasar de la velocidad normal a la aumentada. El deslizador llega a 5; el cuadro, a 10.', { unit:'s', hard:[0, 10] }),
      boolField('boost.turn.toggle', 'Toggle (un pulso activa, otro desactiva)', '')]),
    stepGroup('Velocidad base de traslación: subir / bajar', 'speed_step.move', stepFields('move', 'm/s', 100, 5000, 0.5, 10)),
    stepGroup('Velocidad base de giro: subir / bajar', 'speed_step.turn', stepFields('turn', '°/s', 60, 720, 1, 10)),
    featGroup('Nivelar con el horizonte', 'level', [
      btnAssign('level', 'Botón', 'Fuerza el alabeo a 0: la imagen queda sin inclinar. Mientras está activo, los ejes de los giros forzados se ignoran; el resto de movimientos sigue libre.'),
      boolField('level.toggle', 'Toggle (un pulso activa, otro desactiva)', ''),
      boolField('level.in_object', 'También en la vista de objeto (F4)', 'Por defecto el nivelado se desactiva al entrar en esa vista.'),
boolField('level.roll', 'Forzar el alabeo (roll) a 0', 'Imagen sin inclinar.'),
      boolField('level.pitch', 'Forzar también el cabeceo (tilt) a 0', 'Mirar al horizonte.'),
      numField('level.rate', 'Velocidad de nivelado', 5, 720, 5, 'Grados por segundo con los que la cámara se endereza (velocidad máxima).', { unit:'°/s', hard:[5, 720] }),
      numField('level.smoothing', 'Suavizado', 0, 3, 0.05, 'Segundos de suavizado, como el global: el nivelado acelera poco a poco al empezar y frena poco a poco al llegar al horizonte o al soltar el botón. 0 = sin suavizado. El deslizador llega a 3; el cuadro, a 5.', { unit:'s', hard:[0, 5] })]),
    featGroup('Seguimiento de objetivo', 'track', [
      btnAssign('track', 'Botón', 'La cámara apunta, con amortiguación, a un avión o, si hay aviones a menos del radio unos de otros, al centro de ese grupo. En F11 elige el que estará más cerca (prefiere los que se acercan a la cámara y, con distancias parecidas, se queda con el actual); en F2 y en la vista de objeto, el grupo del avión que se ve. No mueve la posición. Los ejes pan / tilt no giran la cámara: desplazan el encuadre respecto al objetivo y vuelven solos al soltarlos; traslación, alabeo y zoom siguen libres. Con «Nivelar con el horizonte» activo, el alabeo se nivela igual, pero el cabeceo a 0 se suspende mientras dura el seguimiento.'),
      boolField('track.toggle', 'Toggle (un pulso activa, otro desactiva)', ''),
      boolField('track.in_object', 'También en la vista de objeto (F4)', 'Por defecto el seguimiento se desactiva al entrar en esa vista.'),
numField('track.radius', 'Radio del grupo', 20, 2000, 10, 'Dos aviones a menos de esta distancia (en cadena) cuentan como el mismo grupo y la cámara apunta a su centro (por defecto 100 m).', { unit:'m', hard:[20, 5000] }),
      numField('track.smoothing', 'Amortiguación', 0, 2, 0.05, 'Segundos de amortiguación del giro hacia el objetivo. Más alto = movimiento más suave y sin saltos (con la compensación del retraso, la cámara no se queda detrás); también hace más suave el giro al cambiar de grupo. 0 = apunta de golpe.', { unit:'s', hard:[0, 3] }),
      boolField('track.predict', 'Apuntar al fotograma siguiente', 'La cámara que pone el mod se dibuja en el fotograma siguiente, con el avión ya un paso más allá (y ese paso no es igual en todos los fotogramas). Con esto apunta a la posición que tendrá entonces y el avión no vibra adelante y atrás en la imagen. Va mejor con la estabilización a 0.'),
      numField('track.stabilize', 'Estabilización', 0, 1, 0.05, 'Segundos de filtrado de la posición del objetivo. Con «Apuntar al fotograma siguiente», 0 (sin filtro) es lo más estable en un jugador; súbelo solo si en multijugador los aviones llegan a saltos. Más alto = más estable ante saltos, pero reacciona algo más tarde a giros bruscos.', { unit:'s', hard:[0, 2] }),
      numField('track.compensate', 'Compensación del retraso', 0, 100, 5, 'La cámara gira por sí sola con la velocidad a la que se mueve el objetivo y la amortiguación solo corrige lo que falta: así puedes poner una amortiguación alta (movimiento muy suave, sin saltos) sin que la cámara se quede detrás del avión. 100 % = sin retraso; 0 % = como en versiones anteriores (cuanto más suave, más detrás).', { unit:'%', hard:[0, 100] }),
      numField('track.lead', 'Anticipación', 0, 1, 0.05, 'Segundos de anticipación: la cámara apunta a donde estará el objetivo (velocidad estimada × este tiempo), es decir, deja aire por delante del avión en el encuadre. 0 = centrado. Con la compensación del retraso ya no hace falta para no ir detrás.', { unit:'s', hard:[0, 2] }),
      numField('track.offset_frame', 'Desplazamiento máximo del encuadre', 0, 100, 5, 'Hasta dónde pueden pan / tilt llevar el avión desde el centro, en % del camino hasta el borde de la imagen (60 % = puede quedar a un 60 % del centro al borde). Es igual con cualquier zoom: con mucho zoom el avión nunca se sale. 0 = modo antiguo en grados (campo siguiente).', { unit:'%', hard:[0, 100] }),
      numField('track.offset_max', 'Desplazamiento máximo en grados (modo antiguo)', 0, 90, 1, 'Solo si el campo anterior está a 0: hasta cuántos grados pueden pan / tilt separar la mira del objetivo. Con mucho zoom unos pocos grados ya sacan el avión de la imagen.', { unit:'°', hard:[0, 90] }),
      numField('track.offset_return', 'Retorno del encuadre', 0, 5, 0.1, 'Segundos que tarda el desplazamiento en volver al objetivo al soltar los ejes. 0 = el desplazamiento se queda.', { unit:'s', hard:[0, 10] }),
      numField('track.rate', 'Giro máximo', 10, 720, 10, 'Velocidad máxima de giro hacia el objetivo.', { unit:'°/s', hard:[5, 720] }),
      numField('track.approach', 'Previsión (aviones que se acercan)', 0, 10, 0.5, 'En F11 el objetivo es el avión que estará más cerca de la cámara dentro de estos segundos, según su velocidad: se prefieren los que se acercan (los que van a entrar en la caja de exhibición) a los que ya se alejan. 0 = solo la distancia actual. En F2 y en la vista de objeto el objetivo es siempre el grupo del avión que se ve.', { unit:'s', hard:[0, 15] }),
      numField('track.switch_margin', 'Margen para cambiar de objetivo', 0, 60, 5, 'Con distancias parecidas se queda el objetivo actual: otro grupo tiene que estar al menos este porcentaje más cerca (contando la previsión) para cambiar. Además, un objetivo recién elegido se mantiene 2 s.', { unit:'%', hard:[0, 90] }),
      numField('track.hop_hold', 'Grupo elegido con «avión siguiente»', 0, 60, 1, 'En F11, «avión siguiente/anterior» fija ese grupo como objetivo durante estos segundos y después vuelve la elección automática. 0 = hasta apagar el seguimiento. Con el seguimiento fijo se queda siempre.', { unit:'s', hard:[0, 600] })]),
    featGroup('Seguimiento fijo', 'sticky', [
      btnAssign('sticky', 'Botón', 'Mientras está activo, el seguimiento se queda con el avión o grupo actual (o con el que elijas con «avión siguiente/anterior») aunque otro quede más cerca, también al cambiar de vista. Al apagarlo vuelve la elección automática. Con el seguimiento apagado no hace nada.'),
      boolField('sticky.toggle', 'Toggle (un pulso activa, otro desactiva)', '')]),
    featGroup('Zoom automático (con seguimiento)', 'autozoom', [
      btnAssign('autozoom', 'Botón', 'Con el seguimiento activo, el campo de visión se ajusta con la distancia al objetivo: al alejarse se cierra (zoom) y al acercarse se abre. Al activarlo, o al terminar de usar el zoom a mano, se toma como referencia el encuadre de ese momento.'),
      boolField('autozoom.toggle', 'Toggle (un pulso activa, otro desactiva)', ''),
      boolField('autozoom.auto', 'Siempre con el seguimiento', 'Activo siempre que haya seguimiento, sin necesidad de botón.'),
      numField('autozoom.strength', 'Intensidad', 0, 100, 5, '0 % = sin efecto (el tamaño en pantalla cambia con la distancia como siempre). 100 % = el objetivo ocupa siempre lo mismo. Entre medias, el tamaño varía con la distancia, pero menos (50 % ≈ a doble distancia se ve un 70 % del tamaño).', { unit:'%', hard:[0, 100] }),
      numField('autozoom.smoothing', 'Suavizado', 0, 5, 0.1, 'Segundos de suavizado del cambio de zoom.', { unit:'s', hard:[0, 10] })]),
    featGroup('Encuadre de grupo (con seguimiento)', 'group_fit', [
      btnAssign('group_fit', 'Botón', 'Interruptor propio, independiente del zoom automático: mantiene todo el grupo seguido en cámara. Si los aviones se separan (rompimiento, formación abierta, entra otro avión) o desplazas el encuadre, el zoom se abre lo justo para que quepan; cuando vuelven a juntarse, el zoom vuelve poco a poco (al de la distancia si el zoom automático está encendido; si no, al encuadre que tenías).'),
      boolField('group_fit.toggle', 'Toggle (un pulso activa, otro desactiva)', ''),
      boolField('group_fit.auto', 'Siempre con el seguimiento', 'Activo siempre que haya seguimiento, sin necesidad de botón.'),
      numField('autozoom.fit', 'Tamaño máximo del grupo', 0, 100, 5, 'Porcentaje central de la imagen en el que tiene que caber todo el grupo. Abre rápido y cierra con el suavizado del zoom automático. 0 = desactivado.', { unit:'%', hard:[0, 100] })]),
    featGroup('Cámara en mano', 'shake', [
      btnAssign('shake', 'Botón', 'Añade un vaivén suave y orgánico, como una cámara sujeta a mano. Funciona también con el seguimiento y el nivelado (se suma a ellos).'),
      boolField('shake.toggle', 'Toggle (un pulso activa, otro desactiva)', ''),
      numField('shake.amplitude', 'Giro', 0, 3, 0.05, 'Amplitud del balanceo en grados (cabeceo y giro; el alabeo, la mitad).', { unit:'°', hard:[0, 10] }),
      numField('shake.position', 'Desplazamiento', 0, 2, 0.05, 'Amplitud del vaivén de posición en metros.', { unit:'m', hard:[0, 10] }),
      numField('shake.frequency', 'Ritmo', 0.05, 2, 0.05, 'Frecuencia principal del movimiento. Bajo = lento y suave; alto = nervioso.', { unit:'Hz', hard:[0.02, 5] }),
      numField('shake.ramp', 'Entrada / salida', 0, 5, 0.1, 'Segundos en que el efecto aparece y desaparece al pulsar el botón.', { unit:'s', hard:[0, 10] })]),
    featGroup('Vista de avión', 'chase', [
      btnAssign('chase', 'Botón', 'En la cámara libre (F11), la cámara sigue al avión al que mira (o al del seguimiento) sin usar F2: se coloca detrás y por encima y lo mira siempre. Giro y cabeceo orbitan alrededor del avión; adelante / atrás acercan y alejan. «Avión siguiente / anterior» pasan al líder del grupo siguiente / anterior (orden de los nombres). Con ella, los marcadores son los del avión (los de la vista de objeto de DCS). Un salto de grupo o salir de F11 la apagan. También desde Touch Portal (Cámara → Vista de avión).'),
      boolField('chase.toggle', 'Toggle (un pulso activa, otro desactiva)', ''),
      numField('chase.distance', 'Distancia al empezar', 5, 500, 1, 'Metros del avión a la cámara.', { unit:'m', hard:[5, 5000] }),
      numField('chase.elevation', 'Altura al empezar', -80, 80, 1, 'Grados por encima del avión (negativo = por debajo).', { unit:'°', hard:[-80, 80] }),
      numField('chase.azimuth', 'Ángulo al empezar', -180, 180, 5, '180 = detrás, 0 = delante, 90 = a la derecha.', { unit:'°', hard:[-180, 180] }),
      selField('chase.frame', 'Referencia', [['heading', 'Rumbo del avión'], ['world', 'Fija respecto al mapa'], ['attitude', 'El avión entero (también su alabeo)']], 'Con «Rumbo del avión» la cámara se queda detrás aunque el avión gire, sin inclinarse con él.'),
      numField('chase.lag', 'Retraso', 0, 3, 0.05, 'Segundos con que la cámara sigue los giros del avión. 0 = rígida.', { unit:'s', hard:[0, 10] }),
      boolField('chase.predict', 'Ir con el fotograma siguiente', 'La cámara que pone el mod se dibuja en el fotograma siguiente, con el avión ya un paso más allá (y ese paso no es igual en todos los fotogramas). Con esto la cámara va con la posición que tendrá entonces el avión y no vibra adelante y atrás. Va con la estabilidad a 0.'),
      numField('chase.stabilize', 'Estabilidad', 0, 1, 0.05, 'Suavizado de la posición del avión (el de la v0.8.1). Con «Ir con el fotograma siguiente», 0 = rígida con el avión, que es lo correcto; súbelo solo para probar o si en multijugador el avión llega a saltos.', { hard:[0, 1] }),
      numField('chase.orbit_rate', 'Velocidad de órbita', 1, 180, 1, 'Grados por segundo con el eje a fondo.', { unit:'°/s', hard:[1, 360] }),
      numField('chase.zoom_rate', 'Velocidad de acercamiento', 0.05, 3, 0.05, 'Factor por segundo con el eje adelante a fondo.', { hard:[0.05, 10] }),
      numField('chase.min_distance', 'Distancia mínima', 1, 200, 1, '', { unit:'m', hard:[1, 1000] }),
      numField('chase.max_distance', 'Distancia máxima', 100, 10000, 50, '', { unit:'m', hard:[10, 50000] }),
      numField('chase.onboard_speed', 'Onboard: velocidad al mover la cámara', 0.5, 30, 0.5, 'Con el botón de la vista de objeto (onboard), la cámara va fija en el avión, en sus marcadores (los de la vista de objeto de DCS). Los ejes la mueven respecto al avión: metros por segundo con el eje a fondo.', { unit:'m/s', hard:[0.1, 200] }),
      numField('chase.onboard_turn', 'Onboard: velocidad de giro', 5, 180, 5, 'Grados por segundo con el eje a fondo al girar la cámara onboard respecto al avión.', { unit:'°/s', hard:[1, 360] })]),
    h('div', { class:'grp' }, subHead('Vistas y cambio de avión'),
      btnAssign('views', 'Botón «vista F2» (vista de avión: persecución)', 'No usa la F2 de DCS: enciende la vista de avión en persecución en la cámara libre (si no estás en F11, entra antes; empieza en el avión que miras). Los marcadores son los de F11.', '.f2'),
      btnAssign('views', 'Botón «Ctrl der.+F2» (onboard)', 'No usa la vista de objeto de DCS: cámaras fijas en el avión (sus marcadores de Ctrl der.+F2), en la última que usaste en ese avión. Marcador siguiente / anterior cambian de cámara; los ejes la mueven respecto al avión.', '.object'),
      btnAssign('views', 'Botón «F11» (cámara libre)', 'Entra en la cámara libre; si ya estás en ella con la vista de avión, la apaga (la cámara se queda donde está).', '.free'),
      btnAssign('views', 'Botón «avión siguiente»', 'En la cámara libre (F11) gira la cámara hacia el grupo de aviones/helicópteros más cercano a la DERECHA del actual (si no hay más a la derecha, da la vuelta al de más a la izquierda) y lo fija como objetivo del seguimiento (unos segundos, o para siempre con el seguimiento fijo). Con la vista de avión, pasa al líder del grupo siguiente (orden natural de los nombres). Fuera de F11 (si entras en F2 con el teclado), pasa a F11 con la vista de avión sobre el líder del grupo siguiente.', '.next_aircraft'),
      btnAssign('views', 'Botón «avión anterior»', 'En F11, igual hacia la IZQUIERDA (si no hay más a la izquierda, da la vuelta al de más a la derecha). En las demás vistas, hacia el N anterior (da la vuelta al llegar al principio).', '.prev_aircraft'),
      numField('views.aircraft_gap', 'Pausa entre pulsaciones del cambio de avión', 0.05, 1.5, 0.05, 'Segundos entre pulsaciones del comando de DCS mientras busca el grupo destino; súbelo si DCS se salta alguna.', { unit:'s', hard:[0.05, 3] }),
      numField('views.aircraft_max', 'Máximo de pulsaciones', 5, 200, 1, 'Tope de pulsaciones por cambio de avión, por si el grupo destino no llega a aparecer.', { hard:[1, 500] }),
      numField('view_transition.duration', 'Transición entre vistas', 0, 3, 0.1, 'Al cambiar entre F2, Ctrl der.+F2 y F11 (con tecla o con botón), la cámara viaja suavemente de la vista anterior a la nueva durante estos segundos, en lugar del corte de DCS. 0 = corte instantáneo.', { unit:'s', hard:[0, 5] }),
      numField('view_transition.duration_long', 'Transición en viajes largos', 0, 6, 0.1, 'Duración cuando las dos vistas están a la distancia máxima. Entre 1 km y la distancia máxima la duración crece poco a poco desde la de arriba hasta esta, para que los viajes largos no vayan disparados. Igual que la de arriba = siempre la misma duración.', { unit:'s', hard:[0, 10] }),
      numField('view_transition.max_distance', 'Distancia máxima de la transición', 100, 50000, 100, 'Si las dos vistas están más lejos que esto, se cambia de golpe.', { unit:'m', hard:[10, 100000] }),
      boolField('view_transition.look_origin', 'Hacia F11, mirar al avión de partida', 'De F2 o Ctrl der.+F2 a F11, la cámara viaja a la posición de F11 mirando al avión (o al centro de su grupo) que estabas viendo, como si la recolocaras, y llega mirándolo (no recupera la orientación de F11 de antes). De F11 a Ctrl der.+F2, al revés: viaja mirando al avión de destino y al final gira al encuadre de la vista de objeto. Desactivado: giro directo de una orientación a otra.', { on:'Mirando al avión', off:'Giro directo' }),
      boolField('view_transition.track_origin', 'Y al llegar, seguir ese grupo', 'Con lo anterior activado: al terminar el viaje se activa el seguimiento de objetivo con el grupo de partida (como el botón de seguimiento; se apaga igual). Tras track.hop_hold segundos vuelve la elección automática, salvo con seguimiento fijo.', { on:'Activa el seguimiento', off:'Sin seguimiento' })),
    h('div', { class:'grp' }, subHead('Varias instancias de DCS'),
      btnAssign('instance', 'Botón «pasar a la otra instancia»', 'Solo la ventana de DCS con el foco recibe el mando, así que este botón pasa el foco a la siguiente instancia (el botón solo escribe una señal; quien cambia de ventana es un vigilante de PowerShell que arrancas tú una vez con Scripts\\Camera6DOF\\Camera6DOF-SwitchHelper.cmd). Asígnalo igual en la configuración de cada instancia. Con una sola instancia no hace nada. El diagnóstico queda en Logs\\Camera6DOF_Switch.log.', '.switch'),
      boolField('instance.autostart', 'Que DCS lance el vigilante (no recomendado)', 'Si lo activas, DCS lanza el vigilante al abrirse, sin necesidad de Camera6DOF-SwitchHelper.cmd. Puede bloquear DCS unos segundos al arrancar y no funciona en todas las instalaciones.', { stack:true, on:'DCS lo lanza', off:'Lo arrancas tú' })));
}
function renderMarcadores(){
  const body = h('div', { id:'bmModInfo', class:'bmmodinfo' });
  return sec('marcadores', 'Marcadores de cámara', 'Guarda posiciones de la cámara y vuelve a ellas con un botón, con transición suave. Funciona en la cámara libre (F11, un archivo por mapa) y en Object local camera (un archivo por tipo de unidad, en el formato nativo de DCS). Estos ajustes van en Camera6DOF.lua; los marcadores guardados son archivos aparte y se editan en la pestaña «Marcadores».',
    numField('bookmarks.duration', 'Duración de la transición', 0, 5, 0.1, 'Segundos que tarda la cámara en llegar al marcador (también el zoom). 0 = salto instantáneo. Mover un eje durante la transición la cancela. Solo cámara libre: en Object local camera la transición la hace DCS (View.lua, CameraBookmarkAnimationTime).', { unit:'s', hard:[0, 30] }),
    btnAssign('bookmarks', 'Botón «guardar»', 'Guarda la vista actual como marcador nuevo (con su zoom). Necesita estar en F11 u Object local camera.', '.save'),
    btnAssign('bookmarks', 'Botón «siguiente»', 'Va al marcador siguiente (da la vuelta al llegar al final). En Object local camera lo hace DCS con su comando nativo.', '.next'),
    btnAssign('bookmarks', 'Botón «anterior»', 'Va al marcador anterior. En Object local camera DCS solo avanza, así que se pulsa «siguiente» N−1 veces.', '.prev'),
    btnAssign('bookmarks', 'Botón «borrar»', 'Borra el marcador actual (al que acabas de ir con siguiente o anterior).', '.delete'),
    numField('bookmarks.native_gap', 'Pausa entre pulsaciones nativas', 0.02, 0.5, 0.01, 'Solo Object local camera: DCS solo sabe ir al marcador siguiente, así que «anterior» pulsa ese comando (N−1) veces seguidas. Segundos entre pulsaciones; súbelo si DCS se salta alguna.', { unit:'s', hard:[0.02, 1] }),
    h('div', { class:'grp' }, subHead('Marcadores guardados'), note('', 'info', body)));
}
function renderDispositivos(){
  return sec('dispositivos', 'Dispositivos y vistas', 'A qué dispositivos hace caso el mod y en qué vistas mueve la cámara.',
    chipList('device_patterns', 'Dispositivos por defecto', 'Fragmentos del nombre del dispositivo, sin distinguir mayúsculas. Los ejes sin «Dispositivo» propio usan estos.',
      DEVICE_HINTS.map(v => [v, v]), 'Lista vacía: el mod usa cualquier dispositivo (salvo teclado y ratón).'),
    chipList('active_layers', 'Vistas en las que se mueve la cámara', 'CameraFree es la cámara libre (F11). CameraObject es la vista de objeto (F4 / Object local camera).',
      KNOWN_LAYERS.map(([id, t]) => [id, id + ' · ' + t]), 'Sin ninguna vista marcada la cámara nunca se moverá.', { names:{ CameraFree:'CameraFree · cámara libre (F11)', CameraObject:'CameraObject · vistas externas (F2, F3, F4…)' }, emptyWarn:true }),
    boolField('external_views', 'También en las vistas externas del avión propio (F2, F3…)', 'Esas vistas no activan ninguna capa propia: el mod las detecta cuando la cámara está lejos del avión propio. En cabina (F1) no actúa.', { on:'Sí', off:'No' }),
    numField('external_min_distance', 'Distancia mínima para vista externa', 3, 100, 1, 'Metros entre la cámara y el avión propio a partir de los cuales cuenta como vista externa. Súbela si en cabina de un avión grande se mueve la cámara; bájala si en F2 muy cerca del avión no responde.', { unit:'m', hard:[3, 500] }),
    boolField('cockpit_release', 'En cabina (F1), dejar los ejes y botones a DCS', 'En la cabina el mod no mueve la cámara, pero sigue «robando» los ejes de sus mandos y sus botones. Con esto activado, al entrar en F1 (medio segundo después) los suelta y DCS los recibe como si el mod no estuviera; al salir de la cabina los vuelve a tomar. Mientras estás en F1, los botones del mod no hacen nada (Touch Portal sí funciona).', { on:'Sí', off:'No' }));
}
function renderAvanzado(){
  const extra = Object.keys(state).filter(k => !KNOWN_KEYS.includes(k));
  return sec('avanzado', 'Avanzado y depuración', 'Solo hace falta tocarlo si hay tirones o quieres diagnosticar.',
    boolField('enabled', 'Mod activado', 'Desmarcar desactiva el control sin desinstalar nada.'),
    boolField('debug.overlay', 'Indicador en pantalla (depuración)', 'Mensajes del mod sobre el juego, útiles para ver las lecturas de los ejes. Desactivado por defecto.', { on:'Visible', off:'Oculto' }),
    boolField('debug.record', 'Grabador: grabar cada misión', 'Graba, fotograma a fotograma, lo que el mod lee de DCS y lo que hace, en Logs\\Camera6DOF_Rec_<fecha>.c6r (sirve para diagnosticar fallos: mándalo junto con los logs). También se enciende y apaga desde Touch Portal (acción Cámara → Grabador). Unos 5-20 MB por minuto.', { on:'Sí', off:'No' }),
    numField('debug.record_minutes', 'Grabador: minutos máximos', 1, 60, 1, 'Cada grabación se para sola al llegar a este tiempo.', { unit:'min', hard:[1, 120] }),
    numField('debug.record_radius', 'Grabador: radio de las aeronaves', 1000, 50000, 500, 'Se graban las aeronaves a menos de esta distancia de la cámara (los demás objetos, a 3 km).', { unit:'m', hard:[1000, 100000] }),
    selField('apply_mode', 'Modo de aplicación', [['export_frame', 'En cada fotograma (recomendado)'], ['direct', 'Directo']], 'Directo solo si quisieras mover con el juego en pausa (no lo necesitas).'),
    numField('udp_port', 'Puerto UDP del mod', 1024, 65535, 1, 'El hook y el script de Export se hablan por UDP local: Export escucha en este puerto y el hook en este + 200; el control remoto (Touch Portal) usa este + 100. Si ejecutas varias instancias de DCS a la vez, cada una (cada carpeta de Saved Games) necesita un puerto distinto. Este valor es el de la configuración que estás editando.', { hard:[1024, 65535] }),
    numField('send_hz', 'Órdenes por segundo', 1, 120, 1, 'Frecuencia con la que el hook envía datos a la cámara.', { unit:'Hz', hard:[1, 120] }),
    numField('watchdog', 'Parada automática', 0.1, 5, 0.05, 'Segundos sin datos tras los que la cámara se detiene sola.', { unit:'s', hard:[0.1, 5] }),
    extra.length ? note('', 'info', 'Opciones que este configurador no conoce y se conservan al guardar: ', h('code', { class:'k' }, extra.join(', '))) : null);
}

/* Sí/No que solo escribe la clave cuando es true (shift de los ejes) */
function swField(path, label, help){
  return shell(label, help, swControl(path, { on:'Sí', off:'No', get: () => getPath(state, path) === true,
    onchange: on => set(path, on ? true : undefined) }), path, { stack:true });
}
