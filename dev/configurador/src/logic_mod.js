/* ===== LÓGICA DEL MOD (verbatim del configurador actual) ===== */
/* ---------------------------------------------------------------------
   Valores por defecto (los mismos que el Config\Camera6DOF.lua del paquete)
   --------------------------------------------------------------------- */
const DEFAULTS = {
  enabled: true,
  device_patterns: ['Controller'],
  active_layers: ['CameraFree', 'CameraObject'],
  apply_mode: 'export_frame',
  bridge: 'auto',
  external_views: true,
  external_min_distance: 12,
  udp_port: 47613,
  send_hz: 120,
  watchdog: 1,
  smoothing: 0.15,
  deadzone: 0.01,
  expo: 0.1,
  speed: { move: 160, turn: 50 },
  axes: {
    forward: { src: 'JOY_Y',  invert: true },
    right:   { src: 'JOY_X',  invert: false },
    up:      { src: 'JOY_Z',  invert: true, scale: 0.5 },
    tilt:    { src: 'JOY_RY', invert: true },
    roll:    { src: 'JOY_RZ', device: 'Saitek Pro', invert: false, deadzone: 0.05 },
    pan:     { src: 'JOY_RX', invert: false },
    zoom:    { src: 'JOY_X', device: 'Saitek Pro', invert: true, mode: 'unsigned', deadzone: 0, expo: 0, minus: { src: 'JOY_Y', device: 'Saitek Pro', mode: 'unsigned' } }
  },
  zoom: { mode: 'fov', fov_min: 3, fov_max: 140, fov_rate: 1, set: 'external', threshold: 0.15, proportional: true, period: 0.1 },
  boost: {
    move: { button: { src: 'JOY_BTN5' }, factor: 0.25, toggle: true, ramp: 0.5 },
    turn: { button: { src: 'JOY_BTN6' }, factor: 0.12, toggle: true, ramp: 0.5 }
  },
  speed_step: {
    move: { up: { src: 'JOY_BTN_POV1_U' }, down: { src: 'JOY_BTN_POV1_D' }, step: 1.25, min: 0.5, max: 500, repeat_delay: 0.4, repeat_rate: 8 },
    turn: { up: { src: 'JOY_BTN_POV1_R' }, down: { src: 'JOY_BTN_POV1_L' }, step: 1.25, min: 1, max: 120, repeat_delay: 0.4, repeat_rate: 8 }
  },
  level: { button: { src: 'JOY_BTN4' }, toggle: true, pitch: false, roll: true, rate: 90, smoothing: 0.2, in_object: true },
  track: { toggle: true, radius: 150, smoothing: 1, rate: 180, lead: 0.15, offset_max: 10, offset_return: 1.5, in_object: false, stabilize: 0.85, approach: 4, switch_margin: 25, hop_hold: 10, compensate: 100, offset_frame: 80 },
  sticky: { button: { src: 'JOY_BTN3' }, toggle: true },
  autozoom: { toggle: true, auto: false, strength: 75, smoothing: 1.0, fit: 75 },
  group_fit: { toggle: true, auto: false },
  shake: { toggle: true, amplitude: 0.1, position: 0, frequency: 0.15, ramp: 2 },
  bookmarks: { save: { src: 'JOY_BTN14', device: 'VKB' }, next: { src: 'JOY_BTN15', device: 'VKB' }, prev: { src: 'JOY_BTN17', device: 'VKB' }, delete: { src: 'JOY_BTN16', device: 'VKB' }, duration: 5, native_gap: 0.2 },
  views: { next_aircraft: { src: 'JOY_BTN2' }, prev_aircraft: { src: 'JOY_BTN1' }, aircraft_gap: 0.1 },
  view_transition: { duration: 0.8, duration_long: 2.5, max_distance: 20000, look_origin: true, track_origin: true },
  instance: { switch: { src: 'JOY_BTN10' } },
  debug: { overlay: false }
};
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
const KNOWN_LAYERS = [['CameraFree','Cámara libre (F11)'],['CameraObject','Vistas externas (F2, F3, F4…)']];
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
    if(isObj(v) && isObj(dst[k])) deepMerge(dst[k], v);
    else if(v!==null) dst[k] = clone(v);
  }
  return dst;
}
function mergeConfig(user){
  const cfg = clone(DEFAULTS);
  for(const k of Object.keys(user)){
    const v = user[k];
    if(k==='axes' && isObj(v)){
      for(const a of Object.keys(v)) if(isObj(v[a]) && typeof v[a].src==='string') cfg.axes[a] = v[a];
    } else if(isObj(v) && isObj(cfg[k])) {
      deepMerge(cfg[k], v);
    } else if(v!==null) cfg[k] = v;
  }
  if(!Array.isArray(cfg.device_patterns)) cfg.device_patterns = clone(DEFAULTS.device_patterns);
  if(!Array.isArray(cfg.active_layers)) cfg.active_layers = clone(DEFAULTS.active_layers);
  if(!['fov','auto','keys','off'].includes(cfg.zoom.mode)) cfg.zoom.mode = 'fov';   // 'axis' ya no se ofrece
  { const z = cfg.zoom, n = (v, d, lo, hi) => { v = Number(v); return Number.isFinite(v) ? Math.min(hi, Math.max(lo, v)) : d; };
    z.fov_min = n(z.fov_min, 5, 3, 139); z.fov_max = n(z.fov_max, 120, 4, 140); if(z.fov_max <= z.fov_min){ z.fov_min = 5; z.fov_max = 120; } z.fov_rate = n(z.fov_rate, 1, 0.05, 10); }
  if(cfg.bridge!=='dostring' && cfg.bridge!=='file' && cfg.bridge!=='udp') cfg.bridge = 'auto';
  { const n = (v, d, lo, hi) => { v = Number(v); return Number.isFinite(v) ? Math.min(hi, Math.max(lo, v)) : d; };
    const a = cfg.autozoom; a.toggle = a.toggle !== false; a.auto = a.auto === true; a.strength = n(a.strength, 50, 0, 100); a.smoothing = n(a.smoothing, 1.0, 0, 10); a.fit = n(a.fit, 75, 0, 100);
    if(!isObj(a.button) || typeof a.button.src !== 'string' || !a.button.src) delete a.button;
    if(!isObj(cfg.group_fit)) cfg.group_fit = {}; const gf = cfg.group_fit; gf.toggle = gf.toggle !== false; gf.auto = gf.auto === true;
    const k = cfg.shake; k.toggle = k.toggle !== false; k.amplitude = n(k.amplitude, 0.4, 0, 10); k.position = n(k.position, 0.1, 0, 10); k.frequency = n(k.frequency, 0.4, 0.02, 5); k.ramp = n(k.ramp, 1.0, 0, 10);
    if(!isObj(k.button) || typeof k.button.src !== 'string' || !k.button.src) delete k.button; }
  { const t = cfg.track, n = (v, d, lo, hi) => { v = Number(v); return Number.isFinite(v) ? Math.min(hi, Math.max(lo, v)) : d; };
    t.toggle = t.toggle !== false; t.radius = n(t.radius, 100, 20, 5000); t.smoothing = n(t.smoothing, 0.25, 0, 3); t.rate = n(t.rate, 180, 5, 720); t.lead = n(t.lead, 0, 0, 2); t.offset_max = n(t.offset_max, 30, 0, 90); t.offset_return = n(t.offset_return, 1.5, 0, 10); t.stabilize = n(t.stabilize, 0.2, 0, 2); t.in_object = t.in_object === true; t.approach = n(t.approach, 4, 0, 15); t.switch_margin = n(t.switch_margin, 25, 0, 90); t.hop_hold = n(t.hop_hold, 10, 0, 600); t.compensate = n(t.compensate, 100, 0, 100); t.offset_frame = n(t.offset_frame, 60, 0, 100);
    if(!isObj(t.button) || typeof t.button.src !== 'string' || !t.button.src) delete t.button;
    if(!isObj(cfg.sticky)) cfg.sticky = { toggle: true };
    const k = cfg.sticky; k.toggle = k.toggle !== false; if(!isObj(k.button) || typeof k.button.src !== 'string' || !k.button.src) delete k.button;
    if(!isObj(cfg.view_transition)) cfg.view_transition = {};
    const v = cfg.view_transition; v.duration = n(v.duration, 0.8, 0, 5); v.max_distance = n(v.max_distance, 3000, 10, 100000); v.duration_long = n(v.duration_long, v.duration, 0, 10); v.look_origin = v.look_origin === true; v.track_origin = v.track_origin === true; }
  if(!isObj(cfg.views)) cfg.views = {};
  for(const k of ['f2','object','free','next_aircraft','prev_aircraft']){ const b = cfg.views[k]; if(!isObj(b) || typeof b.src !== 'string' || !b.src) delete cfg.views[k]; }
  { const g = Number(cfg.views.aircraft_gap); if(cfg.views.aircraft_gap !== undefined){ if(Number.isFinite(g)) cfg.views.aircraft_gap = Math.min(3, Math.max(0.05, g)); else delete cfg.views.aircraft_gap; } }
  { const m = Number(cfg.views.aircraft_max); if(cfg.views.aircraft_max !== undefined){ if(Number.isFinite(m)) cfg.views.aircraft_max = Math.min(500, Math.max(1, Math.round(m))); else delete cfg.views.aircraft_max; } }
  if(isObj(cfg.views.codes)){ for(const k of Object.keys(cfg.views.codes)){ const n = Number(cfg.views.codes[k]); if(!(Number.isFinite(n) && n > 0 && n < 100000) || !['f2','object','free','aircraft_next','aircraft_prev'].includes(k)) delete cfg.views.codes[k]; else cfg.views.codes[k] = Math.round(n); } if(!Object.keys(cfg.views.codes).length) delete cfg.views.codes; } else delete cfg.views.codes;
  if(!isObj(cfg.instance)) cfg.instance = {};
  if(!isObj(cfg.instance.switch) || typeof cfg.instance.switch.src !== 'string' || !cfg.instance.switch.src) delete cfg.instance.switch;
  if(cfg.instance.autostart !== true) delete cfg.instance.autostart;
  if(!isObj(cfg.bookmarks)) cfg.bookmarks = clone(DEFAULTS.bookmarks);
  { const d = Number(cfg.bookmarks.duration); cfg.bookmarks.duration = Number.isFinite(d) ? Math.min(30, Math.max(0, d)) : 1; { const g = Number(cfg.bookmarks.native_gap); cfg.bookmarks.native_gap = Number.isFinite(g) ? Math.min(1, Math.max(0.02, g)) : 0.1; } delete cfg.bookmarks.native_next; }
  cfg.external_views = cfg.external_views !== false;
  { const v = Number(cfg.external_min_distance); cfg.external_min_distance = Number.isFinite(v) ? Math.min(500, Math.max(3, v)) : 12; }
  { const p = Math.floor(Number(cfg.udp_port)); cfg.udp_port = (Number.isFinite(p) ? Math.min(65535, Math.max(1024, p)) : 47613); }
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
const AXIS_ORDER = ['src','device','invert','mode','scale','deadzone','expo','minus'];
function axisToLua(a){
  const o = {};
  for(const k of Object.keys(a)){
    if(k==='device' && !a[k]) continue;
    if(k==='mode' && a[k]==='full') continue;
    if(k==='scale' && Number(a[k])===1) continue;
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
  const known = ['enabled','device_patterns','active_layers','external_views','external_min_distance','apply_mode','bridge','udp_port','send_hz','watchdog','smoothing','deadzone','expo','speed','axes','zoom','boost','speed_step','level','track','sticky','autozoom','group_fit','shake','bookmarks','views','view_transition','instance','debug'];
  L.push('    enabled = ' + val(cfg.enabled) + ',');
  L.push('    device_patterns = ' + val(cfg.device_patterns) + ',   -- dispositivos usados por los ejes sin "device"');
  L.push('    active_layers = ' + val(cfg.active_layers) + ',   -- capas de entrada en las que se mueve la camara');
  L.push('    external_views = ' + val(cfg.external_views) + ',   -- tambien en las vistas externas del avion propio (F2, F3...)');
  L.push('    external_min_distance = ' + val(cfg.external_min_distance) + ',   -- metros de la camara al avion propio a partir de los cuales cuenta como vista externa');
  L.push('');
  L.push('    speed = ' + inl(cfg.speed, ['move','turn']) + ',   -- metros/s y grados/s a fondo de eje');
  L.push('    smoothing = ' + val(cfg.smoothing) + ',   -- suavizado en segundos (0 = sin suavizado)');
  L.push('    deadzone = ' + val(cfg.deadzone) + ',   -- zona muerta (0..0.95)');
  L.push('    expo = ' + val(cfg.expo) + ',   -- curva: 0 = lineal, 1 = cubica');
  L.push('');
  L.push('    axes = {');
  const order = ['forward','right','up','tilt','roll','pan','zoom'];
  const names = order.filter(k => cfg.axes[k]).concat(Object.keys(cfg.axes).filter(k => !order.includes(k)));
  for(const k of names) L.push('        ' + keyName(k) + ' = ' + axisToLua(cfg.axes[k]) + ',');
  L.push('    },');
  L.push('');
  L.push('    zoom = ' + inl(cfg.zoom, ['mode','fov_min','fov_max','fov_rate','set','threshold','proportional','period','axis_mode','rate','axis_symbol']) + ',');
  L.push('');
  L.push('    -- botones opcionales (sin "button" la funcion esta desactivada)');
  const bst = (c) => inl(c, ['button','factor','toggle','ramp']).replace(/\{ button = (\{[^}]*\}), /, '{ button = $1, ');
  L.push('    boost = {');
  L.push('        move = ' + bst(cfg.boost.move) + ',');
  L.push('        turn = ' + bst(cfg.boost.turn) + ',');
  L.push('    },');
  const sst = (c) => inl(c, ['up','down','step','min','max','repeat_delay','repeat_rate']);
  L.push('    -- subir / bajar la velocidad base mientras vuelas (cada pulsacion multiplica o divide por step)');
  L.push('    speed_step = {');
  L.push('        move = ' + sst(cfg.speed_step.move) + ',');
  L.push('        turn = ' + sst(cfg.speed_step.turn) + ',');
  L.push('    },');
  L.push('    level = ' + inl(cfg.level, ['button','toggle','roll','pitch','rate','smoothing','in_object']) + ',');
  L.push('    -- seguimiento de objetivo: la camara apunta al avion mas cercano o al centro del grupo (radius = metros entre aviones del grupo)');
  L.push('    -- approach = segundos de prevision (se prefieren los que se acercan), switch_margin = % para cambiar de grupo, hop_hold = segundos del grupo elegido con avion siguiente');
  L.push('    track = ' + inl(cfg.track, ['button','toggle','radius','smoothing','rate','lead','offset_max','offset_return','in_object','stabilize','approach','switch_margin','hop_hold','compensate','offset_frame']) + ',');
  L.push('    -- seguimiento fijo: se queda con el objetivo actual (o el elegido con avion siguiente / anterior)');
  L.push('    sticky = ' + inl(cfg.sticky, ['button','toggle']) + ',');
  L.push('    autozoom = ' + inl(cfg.autozoom, ['button','toggle','auto','strength','smoothing','fit']) + ',');
  L.push('    group_fit = ' + inl(cfg.group_fit, ['button','toggle','auto']) + ',');
  L.push('    shake = ' + inl(cfg.shake, ['button','toggle','amplitude','position','frequency','ramp']) + ',');
  L.push('    -- marcadores de camara (F11 y Object local camera): botones y duracion de la transicion (0 = instantanea)');
  L.push('    bookmarks = ' + inl(cfg.bookmarks, ['save','next','prev','delete','duration','native_gap']) + ',');
  L.push('    -- vistas (F2, Ctrl der.+F2, F11) y avion siguiente / anterior por nombre de grupo Prefijo-N; codes fuerza el codigo de comando de DCS');
  L.push('    views = ' + inl(cfg.views, ['f2','object','free','next_aircraft','prev_aircraft','aircraft_gap','aircraft_max','codes']) + ',');
  L.push('    -- transicion suave al cambiar entre F2, Ctrl der.+F2 y F11 (duration 0 = cambio instantaneo; max_distance = metros;');
  L.push('    -- duration_long = segundos en max_distance: los viajes de mas de 1 km tardan mas, hasta ese valor)');
  L.push('    view_transition = ' + inl(cfg.view_transition, ['duration','duration_long','max_distance','look_origin','track_origin']) + ',');
  L.push('    -- varias instancias de DCS: boton que pasa el foco a la siguiente instancia (hace falta Camera6DOF-SwitchHelper.cmd en marcha; autostart = que lo lance DCS)');
  L.push('    instance = ' + inl(cfg.instance, ['switch','autostart']) + ',');
  L.push('');
  L.push('    debug = ' + inl(cfg.debug, ['overlay']) + ',');
  L.push('');
  L.push('    apply_mode = ' + val(cfg.apply_mode) + ',');
  L.push('    bridge = ' + val(cfg.bridge) + ',');
  L.push('    udp_port = ' + val(cfg.udp_port) + ',');
  L.push('    send_hz = ' + val(cfg.send_hz) + ',');
  L.push('    watchdog = ' + val(cfg.watchdog) + ',');
  const extra = Object.keys(cfg).filter(k => !known.includes(k));
  if(extra.length){ L.push(''); L.push('    -- opciones que el configurador no conoce (se conservan)'); for(const k of extra) L.push('    ' + keyName(k) + ' = ' + val(cfg[k]) + ','); }
  L.push('}');
  return L.join('\n') + '\n';
}
