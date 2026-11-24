/* ===== LÓGICA DEL MOD (verbatim del configurador actual) ===== */
/* DEFAULTS, RULES, ORDER y KNOWN_KEYS vienen de schema_gen.js (generado desde dev/schema/opciones.py) */
const AXIS_INFO = [
  ['forward', 'Adelante / atrás',  'Traslación en la dirección en la que mira la cámara.'],
  ['right',   'Derecha / izquierda', 'Traslación lateral.'],
  ['up',      'Arriba / abajo',    'Traslación vertical respecto a la cámara.'],
  ['tilt',    'Cabeceo',           'Mirar hacia arriba / abajo.'],
  ['roll',    'Alabeo',            'Inclinar la imagen a un lado u otro.'],
  ['pan',     'Giro',              'Girar a la derecha / izquierda.'],
  ['zoom',    'Zoom',              'Opcional. Acercar / alejar con un eje (campo de visión real).']
];
const AXIS_NAMES = ['JOY_X','JOY_Y','JOY_Z','JOY_RX','JOY_RY','JOY_RZ','JOY_SLIDER1','JOY_SLIDER2'];
const BUTTON_NAMES = Array.from({ length:32 }, (_, i) => 'JOY_BTN' + (i+1)).concat(['U','UR','R','DR','D','DL','L','UL'].map(d => 'JOY_BTN_POV1_' + d));
const DEVICE_HINTS = ['spacemouse','gamepad','controller','joystick','xbox','8bitdo','throttle'];
function clone(o){ return JSON.parse(JSON.stringify(o)); }
function isObj(v){ return v && typeof v === 'object' && !Array.isArray(v); }
function getPath(o, p){ return p.split('.').reduce((a,k)=> a==null?undefined:a[k], o); }
function setPath(o, p, v){ const ks=p.split('.'); let t=o; for(let i=0;i<ks.length-1;i++){ if(!isObj(t[ks[i]])) t[ks[i]]={}; t=t[ks[i]]; } t[ks[ks.length-1]]=v; }
function delPath(o, p){ const ks=p.split('.'); let t=o; for(let i=0;i<ks.length-1;i++){ t=t&&t[ks[i]]; if(!t) return; } delete t[ks[ks.length-1]]; }
function clamp(v,lo,hi){ return Math.min(hi, Math.max(lo, v)); }
function fmt(n){ return String(+Number(n).toFixed(4)); }
/* ---------------------------------------------------------------------
   Lector de tablas Lua (solo datos: return { ... })
   --------------------------------------------------------------------- */
function parseLua(src){
  let i = 0; const n = src.length;
  const lineOf = pos => src.slice(0, pos).split('\n').length;
  function fail(msg, pos){ throw new Error('Línea ' + lineOf(pos==null?i:pos) + ': ' + msg); }
  function skip(){
    for(;;){
      while(i<n && /\s/.test(src[i])) i++;
      if(src.startsWith('--', i)){
        const m = /^--\[(=*)\[/.exec(src.slice(i, i+40));
        if(m){ const close = ']' + m[1] + ']'; const e = src.indexOf(close, i); if(e<0) fail('comentario sin cerrar', i); i = e + close.length; }
        else { const e = src.indexOf('\n', i); i = e<0 ? n : e+1; }
      } else break;
    }
  }
  const reNum = /-?(?:0[xX][0-9a-fA-F]+|(?:\d+\.?\d*|\.\d+)(?:[eE][+-]?\d+)?)/y;
  const reName = /[A-Za-z_][A-Za-z0-9_]*/y;
  function readString(){
    const q = src[i]; i++; let out = '';
    while(i<n && src[i]!==q){
      if(src[i]==='\n') fail('cadena de texto sin cerrar');
      if(src[i]==='\\'){ i++; const c = src[i]; out += ({n:'\n',t:'\t',r:'\r'})[c] || c; i++; }
      else out += src[i++];
    }
    if(i>=n) fail('cadena de texto sin cerrar');
    i++; return out;
  }
  function readLong(){
    const m = /\[(=*)\[/y; m.lastIndex = i; const r = m.exec(src);
    const close = ']' + r[1] + ']'; const e = src.indexOf(close, i + r[0].length);
    if(e<0) fail('texto largo sin cerrar');
    const out = src.slice(i + r[0].length, e); i = e + close.length; return out;
  }
  function readValue(){
    skip(); const c = src[i];
    if(c===undefined) fail('se esperaba un valor y el archivo termina');
    if(c==='{') return readTable();
    if(c==='"' || c==="'") return readString();
    if(c==='[' && /^\[=*\[/.test(src.slice(i, i+12))) return readLong();
    reNum.lastIndex = i; let m = reNum.exec(src);
    if(m){ i += m[0].length; return Number(m[0]); }
    reName.lastIndex = i; m = reName.exec(src);
    if(m){
      i += m[0].length;
      if(m[0]==='true') return true;
      if(m[0]==='false') return false;
      if(m[0]==='nil') return null;
      fail('«' + m[0] + '» no es un valor simple (solo se admiten números, textos, true/false y tablas)', i - m[0].length);
    }
    fail('carácter inesperado «' + c + '»');
  }
  function readTable(){
    i++; const named = {}; const pos = []; let hasNamed = false;
    for(;;){
      skip();
      if(i>=n) fail('falta cerrar una llave «}»');
      if(src[i]==='}'){ i++; break; }
      let key = null;
      if(src[i]==='[' && !/^\[=*\[/.test(src.slice(i, i+12))){
        i++; key = readValue(); skip();
        if(src[i]!==']') fail('se esperaba «]»'); i++; skip();
        if(src[i]!=='=') fail('se esperaba «=»'); i++;
      } else {
        reName.lastIndex = i; const m = reName.exec(src);
        if(m){
          const save = i; i += m[0].length; skip();
          if(src[i]==='=' && src[i+1]!=='='){ key = m[0]; i++; } else i = save;
        }
      }
      const val = readValue();
      if(key===null) pos.push(val); else { named[key] = val; hasNamed = true; }
      skip();
      if(src[i]===',' || src[i]===';') i++;
      else if(i>=n) fail('falta cerrar una llave «}»');
      else if(src[i]!=='}') fail('se esperaba «,» o «}»');
    }
    if(!hasNamed) return pos;
    pos.forEach((v, k) => { named[String(k+1)] = v; });
    return named;
  }
  skip();
  if(!/^return\b/.test(src.slice(i, i+7))) fail('el archivo debe empezar por «return {» (solo se admite una tabla de datos)');
  i += 6; skip();
  if(src[i]!=='{') fail('después de «return» se esperaba «{»');
  const value = readTable();
  skip(); if(src[i]===';') { i++; skip(); }
  if(i<n){
    const rest = src.slice(i, i+60).split('\n')[0];
    fail('hay texto después de cerrar «return { … }»: «' + rest + '». Seguramente una opción quedó fuera de la tabla (debe ir antes de la llave «}» final).');
  }
  return value;
}

/* ---------------------------------------------------------------------
   Normalización: lo leído se mezcla con los valores por defecto
   --------------------------------------------------------------------- */
function deepMerge(dst, src){
  for(const k of Object.keys(src)){
    const v = src[k];
    /* un boton ({ src = ... }) se toma entero: no hereda el device ni el shift del de por defecto */
    if(isObj(v) && isObj(dst[k]) && typeof v.src !== 'string') deepMerge(dst[k], v);
    else if(v!==null) dst[k] = clone(v);
  }
  return dst;
}
function toNum(v){ if(typeof v === 'number') return v; if(typeof v === 'string' && v.trim() !== '') return Number(v); return NaN; }
/* Reglas del esquema (las mismas que applyRules() de shared.lua). Solo se tocan las opciones presentes: las que faltan no se
   escriben y el mod usa su valor de seguridad. */
function applyRules(cfg){
  for(const r of RULES){
    const [path, kind] = r, ks = path.split('.');
    let t = cfg, ok = true;
    for(let i = 0; i < ks.length - 1; i++){
      if(t[ks[i]] === undefined){ ok = false; break; }
      if(!isObj(t[ks[i]])) t[ks[i]] = {};      // no es una tabla: como en el mod, valores de seguridad
      t = t[ks[i]];
    }
    const k = ks[ks.length - 1];
    if(!ok || t[k] === undefined) continue;
    const v = t[k];
    if(kind === 'removed') delete t[k];
    else if(kind === 'num' || kind === 'int'){
      let d = r[2]; if(r[5]){ const dv = getPath(cfg, r[5]); if(typeof dv === 'number') d = dv; }
      let n = toNum(v); n = Number.isFinite(n) ? clamp(n, r[3], r[4]) : d;
      if(kind === 'int') n = Math.floor(n);
      t[k] = n;
    }
    else if(kind === 'bool') t[k] = r[2] ? v !== false : v === true;
    else if(kind === 'enum'){ if(!r[3].includes(v)) t[k] = r[2]; }
    else if(kind === 'button'){
      if(!isObj(v) || typeof v.src !== 'string' || !v.src) delete t[k];
      else {
        if(typeof v.device !== 'string' || !v.device) delete v.device;
        if(v.shift !== true) delete v.shift;      // shift = true: solo con el botón shift pulsado
      }
    }
  }
}
function mergeConfig(user){
  const cfg = clone(DEFAULTS);
  for(const k of Object.keys(user)){
    const v = user[k];
    if(k==='axes' && isObj(v)){
      for(const a of Object.keys(v)) if(isObj(v[a]) && typeof v[a].src==='string'){ cfg.axes[a] = v[a]; if(v[a].shift !== true) delete v[a].shift; if(v[a].absolute !== true || a !== 'zoom') delete v[a].absolute; if(isObj(v[a].minus)) delete v[a].minus.shift; }
    } else if(isObj(v) && isObj(cfg[k])) {
      deepMerge(cfg[k], v);
    } else if(v!==null) cfg[k] = v;
  }
  if(!Array.isArray(cfg.device_patterns)) cfg.device_patterns = clone(DEFAULTS.device_patterns);
  if(isObj(cfg.chase)) delete cfg.chase.hook_onboard;
  for(const k of ['axes','zoom','views','instance','tp_buttons']) if(!isObj(cfg[k]) || Array.isArray(cfg[k])) cfg[k] = {};   // (una tabla vacia de Lua se lee como lista)
  applyRules(cfg);
  /* lo que no cabe en una regla (igual que en sanitize()) */
  { const n = (x) => typeof x === 'number';
    const z = cfg.zoom; if(n(z.fov_min) && n(z.fov_max) && z.fov_max <= z.fov_min){ z.fov_min = 5; z.fov_max = 120; }
    for(const k of ['move','turn']){ const c = cfg.speed_step && cfg.speed_step[k]; if(isObj(c) && n(c.min) && n(c.max) && c.min > c.max){ const m = c.min; c.min = c.max; c.max = m; } }
    const l = cfg.level; if(isObj(l) && l.pitch === false && l.roll === false) l.roll = true;
    if(isObj(l) && n(l.vertical_on) && n(l.vertical_off) && l.vertical_on > l.vertical_off - 1) l.vertical_on = l.vertical_off - 1; }
  if(isObj(cfg.views.codes)){ for(const k of Object.keys(cfg.views.codes)){ const n = Number(cfg.views.codes[k]); if(!(Number.isFinite(n) && n > 0 && n < 100000) || !['free'].includes(k)) delete cfg.views.codes[k]; else cfg.views.codes[k] = Math.floor(n); } if(!Object.keys(cfg.views.codes).length) delete cfg.views.codes; } else delete cfg.views.codes;
  if(cfg.instance.autostart !== true) delete cfg.instance.autostart;
  return cfg;
}

/* ---------------------------------------------------------------------
   Generador de Lua
   --------------------------------------------------------------------- */
function q(s){ return "'" + String(s).replace(/\\/g,'\\\\').replace(/'/g,"\\'").replace(/\n/g,'\\n') + "'"; }
function keyName(k){ return /^[A-Za-z_][A-Za-z0-9_]*$/.test(k) ? k : '[' + q(k) + ']'; }
function val(v){
  if(typeof v==='string') return q(v);
  if(typeof v==='number') return fmt(v);
  if(typeof v==='boolean') return String(v);
  if(Array.isArray(v)) return v.length ? '{ ' + v.map(val).join(', ') + ' }' : '{}';
  if(isObj(v)) return inl(v);
  return 'nil';
}
function inl(o, order){
  order = order || ['src','device','mode'];
  const keys = Object.keys(o).filter(k => o[k]!==undefined && o[k]!==null);
  keys.sort((a,b) => { const ia=order.indexOf(a), ib=order.indexOf(b); return (ia<0?99:ia)-(ib<0?99:ib) || (ia<0&&ib<0 ? a.localeCompare(b) : 0); });
  if(!keys.length) return '{}';
  return '{ ' + keys.map(k => keyName(k) + ' = ' + val(o[k])).join(', ') + ' }';
}
const AXIS_ORDER = ['src','device','invert','shift','absolute','mode','scale','deadzone','expo','minus'];
function axisToLua(a){
  const o = {};
  for(const k of Object.keys(a)){
    if(k==='device' && !a[k]) continue;
    if(k==='mode' && a[k]==='full') continue;
    if(k==='scale' && Number(a[k])===1) continue;
    if(k==='shift' && a[k]!==true) continue;
    if(k==='absolute' && a[k]!==true) continue;
    if((k==='deadzone'||k==='expo') && (a[k]===''||a[k]==null)) continue;
    if(k==='minus'){ if(isObj(a.minus) && a.minus.src){ const m={}; for(const mk of Object.keys(a.minus)){ if(mk==='device' && !a.minus[mk]) continue; if(mk==='mode' && a.minus[mk]==='full') continue; m[mk]=a.minus[mk]; } o.minus = m; } continue; }
    o[k] = a[k];
  }
  if(o.invert===undefined) o.invert = false;
  return inl(o, AXIS_ORDER);
}
function toLua(cfg){
  const L = [];
  L.push('-- Camera6DOF - configuracion de usuario (generada por el configurador)');
  L.push('-- Se vuelve a leer al iniciar cada mision (no hace falta reiniciar DCS).');
  L.push('return {');
  const known = KNOWN_KEYS;
  L.push('    enabled = ' + val(cfg.enabled) + ',');
  if(cfg.language !== undefined) L.push('    language = ' + val(cfg.language) + ",   -- idioma de los avisos en pantalla y de los textos para Touch Portal: 'en' (ingles) o 'es' (espanol)");
  L.push('    device_patterns = ' + val(cfg.device_patterns) + ',   -- dispositivos usados por los ejes sin "device"');
  if(cfg.cockpit_release !== undefined) L.push('    cockpit_release = ' + val(cfg.cockpit_release) + ',   -- fuera de F11 (cabina, vistas de DCS, mapa) el mod suelta sus ejes y botones para que los use DCS');
  L.push('');
  L.push('    speed = ' + inl(cfg.speed, ORDER.speed) + ',   -- metros/s y grados/s a fondo de eje');
  L.push('    smoothing = ' + val(cfg.smoothing) + ',   -- suavizado en segundos (0 = sin suavizado)');
  L.push('    deadzone = ' + val(cfg.deadzone) + ',   -- zona muerta (0..0.95)');
  L.push('    expo = ' + val(cfg.expo) + ',   -- curva: 0 = lineal, 1 = cubica');
  if(cfg.axis_release !== undefined) L.push('    axis_release = ' + val(cfg.axis_release) + ',   -- s sin valores nuevos de un eje desviado: se suelta (DCS a veces no manda la vuelta al centro; 0 = nunca)');
  if(cfg.input_source !== undefined) L.push('    input_source = ' + val(cfg.input_source) + ",   -- lectura de los mandos: 'auto' = directa (c6input.dll) en cuanto se comprueba cada eje; 'compare' = por DCS y la directa solo se compara en el log; 'dcs' = solo DCS");
  L.push('');
  L.push('    axes = {');
  const order = ['forward','right','up','tilt','roll','pan','zoom'];
  const names = order.filter(k => cfg.axes[k]).concat(Object.keys(cfg.axes).filter(k => !order.includes(k)));
  for(const k of names) L.push('        ' + keyName(k) + ' = ' + axisToLua(cfg.axes[k]) + ',');
  L.push('    },');
  L.push('');
  L.push('    zoom = ' + inl(cfg.zoom, ORDER.zoom) + ',');
  L.push('');
  L.push('    -- botones opcionales (sin "button" la funcion esta desactivada)');
  if(isObj(cfg.shift)){ L.push('    -- boton shift: mientras se mantiene, los botones y ejes con shift = true sustituyen a los normales del mismo control'); L.push('    shift = ' + val(cfg.shift) + ','); }
  const bst = (c) => inl(c, ORDER['boost.move']).replace(/\{ button = (\{[^}]*\}), /, '{ button = $1, ');
  L.push('    boost = {');
  L.push('        move = ' + bst(cfg.boost.move) + ',');
  L.push('        turn = ' + bst(cfg.boost.turn) + ',');
  L.push('    },');
  const sst = (c) => inl(c, ORDER['speed_step.move']);
  L.push('    -- subir / bajar la velocidad base mientras vuelas (cada pulsacion multiplica o divide por step)');
  L.push('    speed_step = {');
  L.push('        move = ' + sst(cfg.speed_step.move) + ',');
  L.push('        turn = ' + sst(cfg.speed_step.turn) + ',');
  L.push('    },');
  L.push('    level = ' + inl(cfg.level, ORDER.level) + ',');
  L.push('    -- seguimiento de objetivo: la camara apunta al avion mas cercano o al centro del grupo (radius = metros entre aviones del grupo)');
  L.push('    -- approach = segundos de prevision (se prefieren los que se acercan), switch_margin = % para cambiar de grupo, hop_hold = segundos del grupo elegido con avion siguiente, regroup = segundos de la transicion cuando el grupo cambia');
  L.push('    track = ' + inl(cfg.track, ORDER.track) + ',');
  L.push('    -- seguimiento fijo: se queda con el objetivo actual (o el elegido con avion siguiente / anterior)');
  L.push('    sticky = ' + inl(cfg.sticky, ORDER.sticky) + ',');
  L.push('    autozoom = ' + inl(cfg.autozoom, ORDER.autozoom) + ',');
  L.push('    group_fit = ' + inl(cfg.group_fit, ORDER.group_fit) + ',');
  L.push('    shake = ' + inl(cfg.shake, ORDER.shake) + ',');
  L.push('    -- vista de avion: la camara libre (F11) sigue a un avion sin usar F2 (giro / cabeceo = orbitar, adelante = acercarse)');
  L.push('    chase = ' + inl(cfg.chase, ORDER.chase) + ',');
  L.push('    -- marcadores de camara (F11 y vista de avion onboard): botones y duracion del viaje (0 = instantaneo); route_time / route_speed / route_blend = recorridos: segundos (viaje inicial) y m/s de cada keyframe nuevo y segundos de la transicion');
  L.push('    bookmarks = ' + inl(cfg.bookmarks, ORDER.bookmarks) + ',');
  L.push('    -- botones de vista: f2 = vista de avion en persecucion, object = onboard, free = F11 (apaga la vista de avion), avion siguiente / anterior;');
  L.push('    -- codes = { free = n } fuerza el codigo de comando de DCS para entrar en F11');
  L.push('    views = ' + inl(cfg.views, ORDER.views) + ',');
  L.push('    -- viaje al encender la vista de avion o cambiar de avion (duration 0 = salto instantaneo; max_distance = metros;');
  L.push('    -- duration_long = segundos en max_distance: los viajes de mas de 1 km tardan mas, hasta ese valor)');
  L.push('    view_transition = ' + inl(cfg.view_transition, ORDER.view_transition) + ',');
  L.push('    -- varias instancias de DCS: boton que pasa el foco a la siguiente instancia (hace falta Camera6DOF-SwitchHelper.cmd en marcha; autostart = que lo lance DCS)');
  L.push('    instance = ' + inl(cfg.instance, ORDER.instance) + ',');
  L.push('    -- botones para Touch Portal (b1..b8): al pulsarlos el plugin dispara su evento Controller button (acciones de Touch Portal, OBS...)');
  L.push('    tp_buttons = ' + inl(cfg.tp_buttons || {}, ORDER.tp_buttons) + ',');
  L.push('');
  L.push('    debug = ' + inl(cfg.debug, ORDER.debug) + ',');
  L.push('');
  L.push('    udp_port = ' + val(cfg.udp_port) + ',');
  const extra = Object.keys(cfg).filter(k => !known.includes(k));
  if(extra.length){ L.push(''); L.push('    -- opciones que el configurador no conoce (se conservan)'); for(const k of extra) L.push('    ' + keyName(k) + ' = ' + val(cfg[k]) + ','); }
  L.push('}');
  return L.join('\n') + '\n';
}
