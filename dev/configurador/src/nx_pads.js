/* =====================================================================
   Configurador nuevo (nx): mandos. El navegador dice QUE eje o boton se ha movido; el nombre del mando sale de DCS
   (Config\Camera6DOF_Dispositivos.lua, que escribe el mod con los nombres de Windows).
   ===================================================================== */
const NX = { view:'inicio', item:{}, step:0, devs:[], devDate:'', pair:{}, last:'', touched:false };
try{ NX.pair = JSON.parse(localStorage.getItem('c6d_pads') || '{}') || {}; }catch(e){ NX.pair = {}; }
const nxClean = n => String(n == null ? '' : n).replace(/\s*\{[0-9A-Fa-f-]{8,}\}\s*$/, '').trim();
const nxArr = v => Array.isArray(v) ? v : isObj(v) ? Object.values(v) : [];
async function nxLoadDevs(){
  NX.devs = []; NX.devDate = '';
  if(!cfgDir) return;
  try{
    const f = await (await cfgDir.getFileHandle('Camera6DOF_Dispositivos.lua')).getFile();
    const t = parseLua(await f.text());
    NX.devs = nxArr(t && t.dispositivos).filter(isObj).map(d => ({ name:nxClean(d.nombre), axes:nxArr(d.ejes).map(String), btns:nxArr(d.botones).map(String) })).filter(d => d.name);
    NX.devDate = String((t && t.fecha) || '');
  }catch(e){ /* aun no existe: el mod lo escribe al abrir DCS */ }
}
/* mando tipo Xbox (XInput): correspondencia fija con los nombres de DCS; los demas, en el orden de DirectInput */
const NX_STD_AX = ['JOY_X', 'JOY_Y', 'JOY_RX', 'JOY_RY'];
const NX_STD_BTN = { 0:'JOY_BTN1', 1:'JOY_BTN2', 2:'JOY_BTN3', 3:'JOY_BTN4', 4:'JOY_BTN5', 5:'JOY_BTN6', 8:'JOY_BTN7', 9:'JOY_BTN8', 10:'JOY_BTN9', 11:'JOY_BTN10',
  12:'JOY_BTN_POV1_U', 13:'JOY_BTN_POV1_D', 14:'JOY_BTN_POV1_L', 15:'JOY_BTN_POV1_R' };
const NX_DI_AX = ['JOY_X', 'JOY_Y', 'JOY_Z', 'JOY_RX', 'JOY_RY', 'JOY_RZ', 'JOY_SLIDER1', 'JOY_SLIDER2'];
let nxPadErr = '';
function nxPads(){ try{ return [...(navigator.getGamepads ? navigator.getGamepads() : [])].filter(Boolean); }catch(e){ nxPadErr = String(e && e.message || e); return []; } }
const nxPadName = p => p.id.replace(/\s*\((STANDARD GAMEPAD\s*)?Vendor:.*$/i, '').replace(/\s*\(.*?\)\s*$/, '').trim() || p.id;
const nxIsStd = p => p.mapping === 'standard';
const nxAxisName = (p, i) => nxIsStd(p) ? NX_STD_AX[i] : NX_DI_AX[i];
const nxBtnName = (p, i) => nxIsStd(p) ? NX_STD_BTN[i] : 'JOY_BTN' + (i + 1);
/* nombre de DCS de un mando del navegador: el que dijo el usuario; tipo Xbox = "Controller (...)"; nombre parecido; el unico que queda */
function nxGuess(p){
  const names = NX.devs.map(d => d.name);
  const saved = NX.pair[p.id];
  if(saved && (!names.length || names.includes(saved))) return saved;
  if(!names.length) return null;
  if(nxIsStd(p)){ const c = names.filter(n => /^Controller \(/i.test(n) || /xbox/i.test(n)); if(c.length === 1) return c[0]; return null; }
  const w = nxPadName(p).toLowerCase().split(/\s+/).filter(x => x.length > 2 && x !== 'unknown' && x !== 'gamepad');
  const hit = names.filter(n => !/^Controller \(/i.test(n) && w.length && w.slice(0, 2).every(x => n.toLowerCase().includes(x)));
  return hit.length === 1 ? hit[0] : null;
}
function nxDcsName(p){
  const g = nxGuess(p); if(g) return g;
  const P = nxPads(), taken = P.filter(q => q !== p).map(nxGuess).filter(Boolean);
  const free = NX.devs.map(d => d.name).filter(n => !taken.includes(n));
  const unp = P.filter(q => !nxGuess(q));
  if(free.length === 1 && unp.length === 1) return free[0];        // por eliminacion
  return null;
}
function nxSetPair(p, name){ if(name) NX.pair[p.id] = name; else delete NX.pair[p.id]; try{ localStorage.setItem('c6d_pads', JSON.stringify(NX.pair)); }catch(e){} }
/* fragmento de nombre que se guarda en la configuracion: vacio si el mando ya es de los "por defecto" */
function nxDevFrag(name){
  if(!name) return '';
  const pats = (state.device_patterns || []).map(x => String(x).trim().toLowerCase()).filter(Boolean);
  return pats.some(x => name.toLowerCase().includes(x)) ? '' : name;
}
function nxPadMatches(p, device){
  const dn = (nxDcsName(p) || nxPadName(p)).toLowerCase();
  if(device) return dn.includes(String(device).toLowerCase());
  const pats = (state.device_patterns || []).map(x => String(x).trim().toLowerCase()).filter(Boolean);
  return !pats.length || pats.some(x => dn.includes(x));
}
function nxModHeld(){
  const m = state.shift; if(!isObj(m) || !m.src) return false;
  const want = String(m.src).toUpperCase();
  for(const p of nxPads()){ if(!nxPadMatches(p, m.device)) continue; for(let i = 0; i < p.buttons.length; i++) if(p.buttons[i].pressed && nxBtnName(p, i) === want) return true; }
  return false;
}
const nxSnap = () => nxPads().map(p => ({ a:[...p.axes], b:p.buttons.map(x => x.value) }));
let nxListen = null;
function nxStartListen(kind, btn, done){
  if(nxListen) nxListen.cancel();
  const old = btn.textContent;
  btn.textContent = kind === 'axis' ? 'Mueve el eje…' : 'Pulsa el botón…'; btn.classList.add('listen');
  const stop = () => { btn.textContent = old; btn.classList.remove('listen'); nxListen = null; clearTimeout(tm); };
  const tm = setTimeout(() => { stop(); if(!nxPads().length) toast('El navegador no ve ningún mando: pulsa antes un botón del mando, o asígnalo a mano'); }, 15000);
  nxListen = { kind, base:nxSnap(), cancel:stop, done };
}
function nxFinish(p, r){
  const L = nxListen; if(!L) return;
  L.cancel();
  const dev = nxDcsName(p);
  if(dev || !NX.devs.length){ r.dev = dev || (nxIsStd(p) ? '' : nxPadName(p)); L.done(r); return; }
  nxAskPair(p, name => { r.dev = name; L.done(r); });
}
function nxPoll(){
  const L = nxListen; if(!L) return;
  const P = nxPads(), B = L.base;
  for(let pi = 0; pi < P.length; pi++){
    const p = P[pi], b = B[pi]; if(!b){ L.base = nxSnap(); return; }
    const mod = L.kind !== 'mod' && nxModHeld();
    if(L.kind === 'axis'){
      for(let i = 0; i < p.axes.length; i++){
        const d = p.axes[i] - (b.a[i] || 0);
        if(Math.abs(d) > 0.4 && nxAxisName(p, i)) return nxFinish(p, { src:nxAxisName(p, i), neg:d < 0, mod });
      }
      if(nxIsStd(p)) for(const [bi, sign] of [[6, 1], [7, -1]]){           // los gatillos de un mando tipo Xbox son el eje Z de DCS
        if(p.buttons[bi] && p.buttons[bi].value - (b.b[bi] || 0) > 0.4) return nxFinish(p, { src:'JOY_Z', neg:sign < 0, mod });
      }
    } else {
      const ms = isObj(state.shift) && state.shift.src ? String(state.shift.src).toUpperCase() : null;
      for(let i = 0; i < p.buttons.length; i++){
        if(!p.buttons[i].pressed || b.b[i] > 0.5) continue;
        if(nxIsStd(p) && (i === 6 || i === 7)) continue;
        const nm = nxBtnName(p, i); if(!nm) continue;
        if(L.kind === 'button' && nm === ms && nxPadMatches(p, state.shift.device)) continue;      // el modificador no se asigna como boton
        return nxFinish(p, { src:nm, mod });
      }
    }
  }
}
/* valor en vivo del eje de la configuracion (para la barra) */
function nxLive(a){
  if(!isObj(a) || !a.src) return 0;
  const src = String(a.src).toUpperCase();
  for(const p of nxPads()){
    if(!nxPadMatches(p, a.device)) continue;
    let v = null;
    if(src === 'JOY_Z' && nxIsStd(p)) v = (p.buttons[6] ? p.buttons[6].value : 0) - (p.buttons[7] ? p.buttons[7].value : 0);
    else { const i = (nxIsStd(p) ? NX_STD_AX : NX_DI_AX).indexOf(src); if(i >= 0 && i < p.axes.length) v = p.axes[i]; }
    if(v == null) continue;
    if(a.mode === 'unsigned') v = (v + 1) / 2;
    return a.invert ? -v : v;
  }
  return 0;
}
let nxPrev = null;
function nxTrack(){
  const P = nxPads(), S = nxSnap();
  if(nxPrev && nxPrev.length === S.length) P.forEach((p, pi) => {
    const nm = nxDcsName(p) || nxPadName(p);
    p.axes.forEach((v, i) => { if(Math.abs(v) > 0.5 && Math.abs(v - (nxPrev[pi].a[i] || 0)) > 0.01) NX.last = nm + ' · ' + (nxAxisName(p, i) || 'eje ' + i); });
    p.buttons.forEach((b, i) => { if(b.pressed && !(nxPrev[pi].b[i] > 0.5)) NX.last = nm + ' · ' + (nxBtnName(p, i) || 'botón ' + i); });
  });
  nxPrev = S;
}
function nxPadStatus(){
  const bar = $('#padBar'); if(!bar) return;
  const P = nxPads(); let t, ok = false;
  if(!navigator.getGamepads) t = 'Este navegador no puede leer mandos: los ejes y botones se asignan a mano. Con Chrome o Edge se asignan moviéndolos.';
  else if(nxPadErr || (window.top !== window.self && !P.length)) t = 'Vista previa incrustada: aquí el navegador no enseña los mandos. Abre el archivo directamente en Chrome o Edge.';
  else if(!P.length) t = 'Para asignar moviendo: pulsa un botón de cada mando con esta ventana activa (el navegador no los ve hasta entonces).';
  else { ok = true; t = 'Mandos: ' + P.map(p => nxDcsName(p) || (nxPadName(p) + ' (sin emparejar)')).join(' · ') + (nxModHeld() ? '   |   MODIFICADOR pulsado' : '') + (NX.last ? '   |   último: ' + NX.last : ''); }
  if(bar.textContent !== t){ bar.textContent = t; bar.className = 'nxbar' + (ok ? ' ok' : ''); if(typeof measure === 'function') measure(); }
}
/* pregunta una vez que mando de DCS es un mando del navegador que no se ha podido emparejar */
function nxAskPair(p, cb){
  const d = h('dialog', { class:'nxdlg' });
  const taken = nxPads().filter(q => q !== p).map(nxDcsName).filter(Boolean);
  const close = name => { d.close(); d.remove(); if(name){ nxSetPair(p, name); cb(name); } };
  d.append(h('h3', { style:'margin:0 0 6px;font:700 19px var(--fh)' }, '¿Qué mando es este?'),
    h('p', { class:'nxsub' }, 'El navegador lo llama «' + nxPadName(p) + '». Elige cómo se llama en DCS (solo te lo pregunto una vez):'),
    ...NX.devs.map(x => h('label', { class:'nxdev' }, h('input', { type:'radio', name:'nxpair', onchange: () => close(x.name) }), h('div', {}, h('b', {}, x.name), h('small', {}, x.axes.length + ' ejes · ' + x.btns.length + ' botones' + (taken.includes(x.name) ? ' · ya emparejado con otro' : ''))))),
    h('div', { class:'nxfoot' }, h('span'), h('button', { type:'button', class:'btn', onclick: () => close(null) }, 'Cancelar')));
  document.body.append(d); d.showModal();
}
