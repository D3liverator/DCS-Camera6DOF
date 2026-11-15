/* =====================================================================
   Pestaña del mod: secciones
   ===================================================================== */
const note = (kind, icon, ...kids) => h('div', { class:'note' + (kind ? ' ' + kind : '') }, svg(icon), h('div', {}, ...kids));

/* ---------- Ejes ---------- */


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
function stepFields(k, unit, minSl, maxSl, minStep, maxStep){
  const P = 'speed_step.' + k + '.';
  return [
    btnAssign('speed_step.' + k, 'Botón «subir»', 'Cada pulsación multiplica la velocidad base por «Paso»; manteniéndolo se repite. La velocidad se muestra en pantalla solo con el indicador de depuración encendido.', '.up'),
    btnAssign('speed_step.' + k, 'Botón «bajar»', 'Cada pulsación divide la velocidad base por «Paso».', '.down'),
    numField(P + 'step', 'Paso', 1.05, 2, 0.05, '1.25 = un 25 % más (o menos) por pulsación. El deslizador va de 1.05 a 2; el cuadro admite de 1.01 a 4.', { unit:'×', hard:[1.01, 4] }),
    numField(P + 'min', 'Velocidad mínima', 0, minSl, minStep, 'Por debajo de este valor no baja más. El ajuste se restablece al empezar cada misión.', { unit, hard:[0.01, 100000] }),
    numField(P + 'max', 'Velocidad máxima', 1, maxSl, maxStep, 'Por encima de este valor no sube más.', { unit, hard:[0.01, 100000] }),
    numField(P + 'repeat_delay', 'Retardo de repetición', 0.1, 2, 0.05, 'Segundos manteniendo el botón antes de empezar a repetir.', { unit:'s', hard:[0.1, 2] }),
    numField(P + 'repeat_rate', 'Repeticiones por segundo', 0, 30, 1, 'Ritmo al mantener el botón. 0 = sin repetición (un paso por pulsación).', { unit:'/s', hard:[0, 30] })];
}

/* Sí/No que solo escribe la clave cuando es true (shift de los ejes) */
