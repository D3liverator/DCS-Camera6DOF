'use strict';
/* ===== GENERADO por dev/schema/build.py desde dev/schema/opciones.py y Config/Camera6DOF.lua del paquete: no editar a mano ===== */
/* Valores por defecto = Config\Camera6DOF.lua del paquete */
const DEFAULTS = {
  enabled: true,
  language: 'en',
  device_patterns: [],
  cockpit_release: true,
  speed: { move: 160, turn: 55 },
  smoothing: 0.15,
  deadzone: 0.01,
  expo: 0.1,
  axes: {},
  zoom: { mode: 'fov', fov_min: 3, fov_max: 140, fov_rate: 1 },
  boost: {
    move: { factor: 0.25, toggle: true, ramp: 0.5 },
    turn: { factor: 0.12, toggle: true, ramp: 0.5 }
  },
  speed_step: {
    move: { step: 1.25, min: 0.5, max: 500, repeat_delay: 0.4, repeat_rate: 8 },
    turn: { step: 1.25, min: 1, max: 120, repeat_delay: 0.4, repeat_rate: 8 }
  },
  level: { toggle: true, roll: true, pitch: false, rate: 90, smoothing: 0.2 },
  track: { toggle: true, radius: 150, smoothing: 1, rate: 180, lead: 0.15, offset_max: 10, offset_return: 1.5, stabilize: 0, approach: 4, switch_margin: 25, hop_hold: 10, compensate: 100, offset_frame: 80 },
  sticky: { toggle: true },
  autozoom: { toggle: true, auto: false, strength: 75, smoothing: 1, fit: 75 },
  group_fit: { toggle: true, auto: false },
  shake: { toggle: true, amplitude: 0.1, position: 0, frequency: 0.15, ramp: 2, onboard_gain: 0.6, onboard_frequency: 2.5, onboard_damping: 0.3 },
  chase: { toggle: true, distance: 60, elevation: 8, azimuth: 180, frame: 'heading', lag: 0.6, orbit_rate: 60, zoom_rate: 1, min_distance: 10, max_distance: 3000, onboard_speed: 5, onboard_turn: 45 },
  bookmarks: { duration: 10, route_time: 5 },
  views: { cockpit_exit: true },
  view_transition: { duration: 10, duration_long: 15, max_distance: 20000 },
  instance: {},
  tp_buttons: {},
  debug: { overlay: false, record: false, record_minutes: 10, record_radius: 20000, record_keep: 10 },
  udp_port: 47613
};
/* Reglas de normalización (los mismos límites que sanitize() de shared.lua): [ruta, tipo, valor de seguridad, lo | valores, hi, ruta del valor de seguridad] */
const RULES = [
  ['enabled', 'bool', true],
  ['language', 'enum', 'en', ['en', 'es']],
  ['active_layers', 'removed'],
  ['external_views', 'removed'],
  ['external_min_distance', 'removed'],
  ['cockpit_release', 'bool', false],
  ['hook_camera', 'removed'],
  ['engine', 'removed'],
  ['shift', 'button'],
  ['apply_mode', 'removed'],
  ['bridge', 'removed'],
  ['udp_port', 'int', 47613, 1024, 65535],
  ['send_hz', 'removed'],
  ['watchdog', 'removed'],
  ['smoothing', 'num', 0.15, 0, 5],
  ['deadzone', 'num', 0.01, 0, 0.95],
  ['expo', 'num', 0.2, -1, 1],
  ['speed.move', 'num', 20, 0, 100000],
  ['speed.turn', 'num', 40, 0, 3600],
  ['zoom.mode', 'enum', 'fov', ['fov', 'off']],
  ['zoom.fov_min', 'num', 5, 3, 139],
  ['zoom.fov_max', 'num', 120, 4, 140],
  ['zoom.fov_rate', 'num', 1, 0.05, 10],
  ['zoom.set', 'removed'],
  ['zoom.threshold', 'removed'],
  ['zoom.proportional', 'removed'],
  ['zoom.period', 'removed'],
  ['zoom.axis_mode', 'removed'],
  ['zoom.rate', 'removed'],
  ['zoom.axis_symbol', 'removed'],
  ['zoom.axis_action', 'removed'],
  ['zoom.dump', 'removed'],
  ['zoom.in_cmd', 'removed'],
  ['zoom.out_cmd', 'removed'],
  ['boost.move.button', 'button'],
  ['boost.move.factor', 'num', 3, 0.05, 20],
  ['boost.move.toggle', 'bool', false],
  ['boost.move.ramp', 'num', 0.5, 0, 10],
  ['boost.turn.button', 'button'],
  ['boost.turn.factor', 'num', 2, 0.05, 20],
  ['boost.turn.toggle', 'bool', false],
  ['boost.turn.ramp', 'num', 0.5, 0, 10],
  ['speed_step.move.up', 'button'],
  ['speed_step.move.down', 'button'],
  ['speed_step.move.step', 'num', 1.25, 1.01, 4],
  ['speed_step.move.min', 'num', 0.5, 0.01, 100000],
  ['speed_step.move.max', 'num', 5000, 0.01, 100000],
  ['speed_step.move.repeat_delay', 'num', 0.4, 0.1, 2],
  ['speed_step.move.repeat_rate', 'num', 8, 0, 30],
  ['speed_step.turn.up', 'button'],
  ['speed_step.turn.down', 'button'],
  ['speed_step.turn.step', 'num', 1.25, 1.01, 4],
  ['speed_step.turn.min', 'num', 1, 0.01, 100000],
  ['speed_step.turn.max', 'num', 360, 0.01, 100000],
  ['speed_step.turn.repeat_delay', 'num', 0.4, 0.1, 2],
  ['speed_step.turn.repeat_rate', 'num', 8, 0, 30],
  ['level.button', 'button'],
  ['level.toggle', 'bool', true],
  ['level.roll', 'bool', true],
  ['level.pitch', 'bool', false],
  ['level.rate', 'num', 90, 5, 720],
  ['level.smoothing', 'num', 0.3, 0, 5],
  ['level.in_object', 'removed'],
  ['track.button', 'button'],
  ['track.toggle', 'bool', true],
  ['track.radius', 'num', 100, 20, 5000],
  ['track.smoothing', 'num', 0.25, 0, 3],
  ['track.rate', 'num', 180, 5, 720],
  ['track.lead', 'num', 0, 0, 2],
  ['track.offset_max', 'num', 30, 0, 90],
  ['track.offset_return', 'num', 1.5, 0, 10],
  ['track.in_object', 'removed'],
  ['track.stabilize', 'num', 0.2, 0, 2],
  ['track.predict', 'removed'],
  ['track.approach', 'num', 4, 0, 15],
  ['track.switch_margin', 'num', 25, 0, 90],
  ['track.hop_hold', 'num', 10, 0, 600],
  ['track.compensate', 'num', 100, 0, 100],
  ['track.offset_frame', 'num', 60, 0, 100],
  ['sticky.button', 'button'],
  ['sticky.toggle', 'bool', true],
  ['autozoom.button', 'button'],
  ['autozoom.toggle', 'bool', true],
  ['autozoom.auto', 'bool', false],
  ['autozoom.strength', 'num', 50, 0, 100],
  ['autozoom.smoothing', 'num', 1, 0, 10],
  ['autozoom.fit', 'num', 75, 0, 100],
  ['group_fit.button', 'button'],
  ['group_fit.toggle', 'bool', true],
  ['group_fit.auto', 'bool', false],
  ['shake.button', 'button'],
  ['shake.toggle', 'bool', true],
  ['shake.amplitude', 'num', 0.4, 0, 10],
  ['shake.position', 'num', 0.1, 0, 10],
  ['shake.frequency', 'num', 0.4, 0.02, 5],
  ['shake.ramp', 'num', 1, 0, 10],
  ['shake.onboard_gain', 'num', 0.5, 0, 10],
  ['shake.onboard_frequency', 'num', 2.5, 0.2, 15],
  ['shake.onboard_damping', 'num', 0.3, 0.02, 2],
  ['chase.button', 'button'],
  ['chase.toggle', 'bool', true],
  ['chase.distance', 'num', 60, 5, 5000],
  ['chase.elevation', 'num', 8, -80, 80],
  ['chase.azimuth', 'num', 180, -180, 180],
  ['chase.frame', 'enum', 'heading', ['heading', 'world', 'attitude']],
  ['chase.lag', 'num', 0.6, 0, 10],
  ['chase.stabilize', 'removed'],
  ['chase.predict', 'removed'],
  ['chase.hook_onboard', 'removed'],
  ['chase.orbit_rate', 'num', 60, 1, 360],
  ['chase.zoom_rate', 'num', 1, 0.05, 10],
  ['chase.min_distance', 'num', 10, 1, 1000],
  ['chase.max_distance', 'num', 3000, 10, 50000],
  ['chase.onboard_speed', 'num', 5, 0.1, 200],
  ['chase.onboard_turn', 'num', 45, 1, 360],
  ['chase.from_f2', 'removed'],
  ['bookmarks.save', 'button'],
  ['bookmarks.next', 'button'],
  ['bookmarks.prev', 'button'],
  ['bookmarks.delete', 'button'],
  ['bookmarks.duration', 'num', 1, 0, 30],
  ['bookmarks.route_time', 'num', 5, 0.2, 600],
  ['bookmarks.native_gap', 'removed'],
  ['bookmarks.native_next', 'removed'],
  ['views.buttons', 'enum', 'direct', ['select', 'direct']],
  ['views.f2', 'button'],
  ['views.object', 'button'],
  ['views.free', 'button'],
  ['views.orbit_free', 'button'],
  ['views.cockpit', 'button'],
  ['views.cockpit_exit', 'bool', true],
  ['views.next_aircraft', 'button'],
  ['views.prev_aircraft', 'button'],
  ['views.aircraft_gap', 'removed'],
  ['views.aircraft_max', 'removed'],
  ['view_transition.duration', 'num', 0.8, 0, 30],
  ['view_transition.duration_long', 'num', null, 0, 60, 'view_transition.duration'],
  ['view_transition.max_distance', 'num', 3000, 10, 100000],
  ['view_transition.look_origin', 'removed'],
  ['view_transition.track_origin', 'removed'],
  ['instance.switch', 'button'],
  ['tp_buttons.b1', 'button'],
  ['tp_buttons.b2', 'button'],
  ['tp_buttons.b3', 'button'],
  ['tp_buttons.b4', 'button'],
  ['tp_buttons.b5', 'button'],
  ['tp_buttons.b6', 'button'],
  ['tp_buttons.b7', 'button'],
  ['tp_buttons.b8', 'button'],
  ['remote.enabled', 'bool', true],
  ['remote.notify_port', 'int', 47700, 1024, 65535],
  ['remote.state_hz', 'num', 2, 0.2, 20],
  ['debug.overlay', 'bool', false],
  ['debug.journal', 'bool', true],
  ['debug.max_log_lines', 'num', 3000, 100, 100000],
  ['debug.overlay_period', 'num', 0.5, 0.1, 10],
  ['debug.record', 'bool', false],
  ['debug.record_minutes', 'num', 10, 1, 120],
  ['debug.record_radius', 'num', 20000, 1000, 100000],
  ['debug.record_keep', 'int', 10, 1, 500],
];
/* Orden de las claves de cada tabla en el Camera6DOF.lua que escribe toLua */
const ORDER = {
  "speed": ['move', 'turn'],
  "zoom": ['mode', 'fov_min', 'fov_max', 'fov_rate'],
  "boost": ['move', 'turn'],
  "boost.move": ['button', 'factor', 'toggle', 'ramp'],
  "boost.turn": ['button', 'factor', 'toggle', 'ramp'],
  "speed_step": ['move', 'turn'],
  "speed_step.move": ['up', 'down', 'step', 'min', 'max', 'repeat_delay', 'repeat_rate'],
  "speed_step.turn": ['up', 'down', 'step', 'min', 'max', 'repeat_delay', 'repeat_rate'],
  "level": ['button', 'toggle', 'roll', 'pitch', 'rate', 'smoothing'],
  "track": ['button', 'toggle', 'radius', 'smoothing', 'rate', 'lead', 'offset_max', 'offset_return', 'stabilize', 'approach', 'switch_margin', 'hop_hold', 'compensate', 'offset_frame'],
  "sticky": ['button', 'toggle'],
  "autozoom": ['button', 'toggle', 'auto', 'strength', 'smoothing', 'fit'],
  "group_fit": ['button', 'toggle', 'auto'],
  "shake": ['button', 'toggle', 'amplitude', 'position', 'frequency', 'ramp', 'onboard_gain', 'onboard_frequency', 'onboard_damping'],
  "chase": ['button', 'toggle', 'distance', 'elevation', 'azimuth', 'frame', 'lag', 'orbit_rate', 'zoom_rate', 'min_distance', 'max_distance', 'onboard_speed', 'onboard_turn'],
  "bookmarks": ['save', 'next', 'prev', 'delete', 'duration', 'route_time'],
  "views": ['buttons', 'f2', 'object', 'free', 'orbit_free', 'cockpit', 'cockpit_exit', 'next_aircraft', 'prev_aircraft', 'codes'],
  "view_transition": ['duration', 'duration_long', 'max_distance'],
  "instance": ['switch', 'autostart'],
  "tp_buttons": ['b1', 'b2', 'b3', 'b4', 'b5', 'b6', 'b7', 'b8'],
  "remote": ['enabled', 'port', 'notify_port', 'state_hz'],
  "debug": ['overlay', 'journal', 'max_log_lines', 'overlay_period', 'record', 'record_minutes', 'record_radius', 'record_keep']
};
/* Claves de primer nivel que el configurador conoce (las demás se conservan tal cual) */
const KNOWN_KEYS = ['enabled', 'language', 'device_patterns', 'cockpit_release', 'shift', 'udp_port', 'smoothing', 'deadzone', 'expo', 'speed', 'axes', 'zoom', 'boost', 'speed_step', 'level', 'track', 'sticky', 'autozoom', 'group_fit', 'shake', 'chase', 'bookmarks', 'views', 'view_transition', 'instance', 'tp_buttons', 'debug'];
/* ===== LÓGICA DEL MOD (verbatim del configurador actual) ===== */
/* DEFAULTS, RULES, ORDER y KNOWN_KEYS vienen de schema_gen.js (generado desde dev/schema/opciones.py) */
const AXIS_INFO = [
  ['forward', 'Forward / back',  'Translation in the direction the camera is looking.'],
  ['right',   'Right / left', 'Sideways translation.'],
  ['up',      'Up / down',    'Vertical translation relative to the camera.'],
  ['tilt',    'Pitch',           'Look up / down.'],
  ['roll',    'Roll',            'Tilt the image to one side or the other.'],
  ['pan',     'Yaw',              'Turn right / left.'],
  ['zoom',    'Zoom',              'Optional. Zoom in / out with an axis (real field of view).']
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
  function fail(msg, pos){ throw new Error('Line ' + lineOf(pos==null?i:pos) + ': ' + msg); }
  function skip(){
    for(;;){
      while(i<n && /\s/.test(src[i])) i++;
      if(src.startsWith('--', i)){
        const m = /^--\[(=*)\[/.exec(src.slice(i, i+40));
        if(m){ const close = ']' + m[1] + ']'; const e = src.indexOf(close, i); if(e<0) fail('unclosed comment', i); i = e + close.length; }
        else { const e = src.indexOf('\n', i); i = e<0 ? n : e+1; }
      } else break;
    }
  }
  const reNum = /-?(?:0[xX][0-9a-fA-F]+|(?:\d+\.?\d*|\.\d+)(?:[eE][+-]?\d+)?)/y;
  const reName = /[A-Za-z_][A-Za-z0-9_]*/y;
  function readString(){
    const q = src[i]; i++; let out = '';
    while(i<n && src[i]!==q){
      if(src[i]==='\n') fail('unclosed string');
      if(src[i]==='\\'){ i++; const c = src[i]; out += ({n:'\n',t:'\t',r:'\r'})[c] || c; i++; }
      else out += src[i++];
    }
    if(i>=n) fail('unclosed string');
    i++; return out;
  }
  function readLong(){
    const m = /\[(=*)\[/y; m.lastIndex = i; const r = m.exec(src);
    const close = ']' + r[1] + ']'; const e = src.indexOf(close, i + r[0].length);
    if(e<0) fail('unclosed long string');
    const out = src.slice(i + r[0].length, e); i = e + close.length; return out;
  }
  function readValue(){
    skip(); const c = src[i];
    if(c===undefined) fail('a value was expected but the file ends');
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
      fail('«' + m[0] + '» is not a simple value (only numbers, strings, true/false and tables are allowed)', i - m[0].length);
    }
    fail('unexpected character «' + c + '»');
  }
  function readTable(){
    i++; const named = {}; const pos = []; let hasNamed = false;
    for(;;){
      skip();
      if(i>=n) fail('missing closing brace «}»');
      if(src[i]==='}'){ i++; break; }
      let key = null;
      if(src[i]==='[' && !/^\[=*\[/.test(src.slice(i, i+12))){
        i++; key = readValue(); skip();
        if(src[i]!==']') fail('expected «]»'); i++; skip();
        if(src[i]!=='=') fail('expected «=»'); i++;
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
      else if(i>=n) fail('missing closing brace «}»');
      else if(src[i]!=='}') fail('expected «,» or «}»');
    }
    if(!hasNamed) return pos;
    pos.forEach((v, k) => { named[String(k+1)] = v; });
    return named;
  }
  skip();
  if(!/^return\b/.test(src.slice(i, i+7))) fail('the file must start with «return {» (only a data table is allowed)');
  i += 6; skip();
  if(src[i]!=='{') fail('expected «{» after «return»');
  const value = readTable();
  skip(); if(src[i]===';') { i++; skip(); }
  if(i<n){
    const rest = src.slice(i, i+60).split('\n')[0];
    fail('there is text after the closing «return { … }»: «' + rest + '». An option probably ended up outside the table (it must go before the final «}»).');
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
      for(const a of Object.keys(v)) if(isObj(v[a]) && typeof v[a].src==='string'){ cfg.axes[a] = v[a]; if(v[a].shift !== true) delete v[a].shift; if(isObj(v[a].minus)) delete v[a].minus.shift; }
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
    const l = cfg.level; if(isObj(l) && l.pitch === false && l.roll === false) l.roll = true; }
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
const AXIS_ORDER = ['src','device','invert','shift','mode','scale','deadzone','expo','minus'];
function axisToLua(a){
  const o = {};
  for(const k of Object.keys(a)){
    if(k==='device' && !a[k]) continue;
    if(k==='mode' && a[k]==='full') continue;
    if(k==='scale' && Number(a[k])===1) continue;
    if(k==='shift' && a[k]!==true) continue;
    if((k==='deadzone'||k==='expo') && (a[k]===''||a[k]==null)) continue;
    if(k==='minus'){ if(isObj(a.minus) && a.minus.src){ const m={}; for(const mk of Object.keys(a.minus)){ if(mk==='device' && !a.minus[mk]) continue; if(mk==='mode' && a.minus[mk]==='full') continue; m[mk]=a.minus[mk]; } o.minus = m; } continue; }
    o[k] = a[k];
  }
  if(o.invert===undefined) o.invert = false;
  return inl(o, AXIS_ORDER);
}
function toLua(cfg){
  const L = [];
  L.push('-- Camera6DOF - user configuration (generated by the configurator)');
  L.push('-- Read again at the start of every mission (no need to restart DCS).');
  L.push('return {');
  const known = KNOWN_KEYS;
  L.push('    enabled = ' + val(cfg.enabled) + ',');
  if(cfg.language !== undefined) L.push('    language = ' + val(cfg.language) + ",   -- idioma de los avisos en pantalla y de los textos para Touch Portal: 'en' (ingles) o 'es' (espanol)");
  L.push('    device_patterns = ' + val(cfg.device_patterns) + ',   -- devices used by the axes without "device"');
  if(cfg.cockpit_release !== undefined) L.push('    cockpit_release = ' + val(cfg.cockpit_release) + ',   -- outside F11 (cockpit, DCS views, map) the mod releases its axes and buttons so DCS can use them');
  L.push('');
  L.push('    speed = ' + inl(cfg.speed, ORDER.speed) + ',   -- metres/s and degrees/s at full axis');
  L.push('    smoothing = ' + val(cfg.smoothing) + ',   -- smoothing in seconds (0 = no smoothing)');
  L.push('    deadzone = ' + val(cfg.deadzone) + ',   -- dead zone (0..0.95)');
  L.push('    expo = ' + val(cfg.expo) + ',   -- curve: 0 = linear, 1 = cubic');
  L.push('');
  L.push('    axes = {');
  const order = ['forward','right','up','tilt','roll','pan','zoom'];
  const names = order.filter(k => cfg.axes[k]).concat(Object.keys(cfg.axes).filter(k => !order.includes(k)));
  for(const k of names) L.push('        ' + keyName(k) + ' = ' + axisToLua(cfg.axes[k]) + ',');
  L.push('    },');
  L.push('');
  L.push('    zoom = ' + inl(cfg.zoom, ORDER.zoom) + ',');
  L.push('');
  L.push('    -- optional buttons (without "button" the function is disabled)');
  if(isObj(cfg.shift)){ L.push('    -- shift button: while held, buttons and axes with shift = true replace the normal ones on the same control'); L.push('    shift = ' + val(cfg.shift) + ','); }
  const bst = (c) => inl(c, ORDER['boost.move']).replace(/\{ button = (\{[^}]*\}), /, '{ button = $1, ');
  L.push('    boost = {');
  L.push('        move = ' + bst(cfg.boost.move) + ',');
  L.push('        turn = ' + bst(cfg.boost.turn) + ',');
  L.push('    },');
  const sst = (c) => inl(c, ORDER['speed_step.move']);
  L.push('    -- raise / lower the base speed while flying (each press multiplies or divides by step)');
  L.push('    speed_step = {');
  L.push('        move = ' + sst(cfg.speed_step.move) + ',');
  L.push('        turn = ' + sst(cfg.speed_step.turn) + ',');
  L.push('    },');
  L.push('    level = ' + inl(cfg.level, ORDER.level) + ',');
  L.push('    -- target tracking: the camera points at the nearest aircraft or at the group centre (radius = metres between aircraft of the group)');
  L.push('    -- approach = look-ahead seconds (approaching aircraft are preferred), switch_margin = % to change group, hop_hold = seconds the group picked with next aircraft is kept');
  L.push('    track = ' + inl(cfg.track, ORDER.track) + ',');
  L.push('    -- sticky tracking: keeps the current target (or the one picked with next / previous aircraft)');
  L.push('    sticky = ' + inl(cfg.sticky, ORDER.sticky) + ',');
  L.push('    autozoom = ' + inl(cfg.autozoom, ORDER.autozoom) + ',');
  L.push('    group_fit = ' + inl(cfg.group_fit, ORDER.group_fit) + ',');
  L.push('    shake = ' + inl(cfg.shake, ORDER.shake) + ',');
  L.push('    -- aircraft view: the free camera (F11) follows an aircraft without using F2 (yaw / pitch = orbit, forward = get closer)');
  L.push('    chase = ' + inl(cfg.chase, ORDER.chase) + ',');
  L.push('    -- marcadores de camara (F11 y vista de avion onboard): botones y duracion del viaje (0 = instantaneo); route_time = recorridos: segundos del tramo de cada keyframe nuevo');
  L.push('    bookmarks = ' + inl(cfg.bookmarks, ORDER.bookmarks) + ',');
  L.push('    -- view buttons: f2 = aircraft view in chase, object = onboard, free = F11 (turns the aircraft view off), next / previous aircraft;');
  L.push('    -- codes = { free = n } forces the DCS command code used to enter F11');
  L.push('    views = ' + inl(cfg.views, ORDER.views) + ',');
  L.push('    -- travel when turning the aircraft view on or changing aircraft (duration 0 = instant jump; max_distance = metres;');
  L.push('    -- duration_long = seconds at max_distance: trips longer than 1 km take longer, up to that value)');
  L.push('    view_transition = ' + inl(cfg.view_transition, ORDER.view_transition) + ',');
  L.push('    -- several DCS instances: button that moves the focus to the next instance (needs Camera6DOF-SwitchHelper.cmd running; autostart = DCS launches it)');
  L.push('    instance = ' + inl(cfg.instance, ORDER.instance) + ',');
  L.push('    -- botones para Touch Portal (b1..b8): al pulsarlos el plugin dispara su evento Controller button (acciones de Touch Portal, OBS...)');
  L.push('    tp_buttons = ' + inl(cfg.tp_buttons || {}, ORDER.tp_buttons) + ',');
  L.push('');
  L.push('    debug = ' + inl(cfg.debug, ORDER.debug) + ',');
  L.push('');
  L.push('    udp_port = ' + val(cfg.udp_port) + ',');
  const extra = Object.keys(cfg).filter(k => !known.includes(k));
  if(extra.length){ L.push(''); L.push('    -- options the configurator does not know (kept)'); for(const k of extra) L.push('    ' + keyName(k) + ' = ' + val(cfg[k]) + ','); }
  L.push('}');
  return L.join('\n') + '\n';
}
/* ===== LÓGICA DE VIEW/SERVER (verbatim del configurador actual) ===== */
/* ---------------------------------------------------------------------
   Editor de View.lua y Server.lua
   DCS lee Config\View\*.lua de la instalacion; si existe una copia COMPLETA en
   Saved Games\DCS\Config\View, usa esa. Aqui se lee el original, se cambian valores
   sueltos sobre el texto y se guarda la copia completa en Saved Games o, si se elige,
   directamente en la instalacion (guardando antes el original como <archivo>.c6d_original).
   --------------------------------------------------------------------- */
const VW_FILES = { View:'View.lua', Server:'Server.lua' };
const VW_GROUPS = {
  View:   [['cockpit','Mouse and cockpit'], ['ext','External views (F2, F3, F4…)'], ['free','Free camera (F11)'], ['fluc','Camera shake per view type'], ['other','Other parameters']],
  Server: [['srv','View restrictions'], ['other','Other parameters']]
};
/* [grupo, etiqueta, ayuda, min, max, paso, unidad]  (min/max solo definen el deslizador) */
const VW_CAT = {
  View: {
    mouseSpeedCoeff:['cockpit','General mouse sensitivity','Mouse speeds in the cockpit and in external views are calculated from this coefficient.',0,2,0.01],
    CockpitMouse:['cockpit','Mouse look in the cockpit',''],
    CockpitKeyboardAccelerationSlow:['cockpit','Cockpit keyboard · slow acceleration','',0,200,1],
    CockpitKeyboardAccelerationNormal:['cockpit','Cockpit keyboard · normal acceleration','',0,200,1],
    CockpitKeyboardAccelerationFast:['cockpit','Cockpit keyboard · fast acceleration','',0,200,1],
    CockpitKeyboardZoomAcceleration:['cockpit','Cockpit keyboard · zoom acceleration','',0,1000,1],
    CockpitPanStepHor:['cockpit','Horizontal pan step','',0,180,1,'°'],
    CockpitPanStepVert:['cockpit','Vertical pan step','',0,180,1,'°'],
    CockpitHAngleAccelerateTimeMax:['cockpit','Max. horizontal acceleration time','',0,3,0.01,'s'],
    CockpitVAngleAccelerateTimeMax:['cockpit','Max. vertical acceleration time','',0,3,0.01,'s'],
    CockpitZoomAccelerateTimeMax:['cockpit','Max. zoom acceleration time','',0,3,0.01,'s'],
    ExternalMouse:['ext','Mouse look in external views',''],
    ExternalViewAngleMin:['ext','Minimum field of view (maximum zoom)','Zoom-in limit for the external views and the free camera. DCS also clamps the mod’s zoom here: for the mod’s minimum FOV to work, this value must be equal or lower. 3° (the stock value) is also the engine minimum: setting less gives no extra zoom. Applied when DCS restarts.',3,30,0.1,'°'],
    ExternalViewAngleMax:['ext','Maximum field of view (minimum zoom)','',30,180,1,'°'],
    ExternalViewAngleDefault:['ext','Default field of view','',10,140,1,'°'],
    ExternalKeyboardZoomAcceleration:['ext','Keyboard zoom · acceleration','Camera6DOF’s proportional zoom presses these keys: these values change how fine or abrupt it feels.',0,100,0.5],
    ExternalKeyboardZoomAccelerateTimeMax:['ext','Keyboard zoom · max. acceleration time','',0,5,0.05,'s'],
    ExternalZoomBrakeTimeMax:['ext','Keyboard zoom · braking time','',0,2,0.05,'s'],
    ExternalKeyboardAccelerationSlow:['ext','External keyboard · slow acceleration','',0,10,0.1],
    ExternalKeyboardAccelerationNormal:['ext','External keyboard · normal acceleration','',0,50,0.5],
    ExternalKeyboardAccelerationFast:['ext','External keyboard · fast acceleration','',0,100,1],
    ExternalAngleAcceleration:['ext','Angular acceleration','',0,300,1],
    ExternalAngleAccelerateTimeMax:['ext','Max. angular acceleration time','',0,10,0.1,'s'],
    ExternalMoveAcceleration:['ext','Movement acceleration','',0,200,1],
    ExternalMoveAccelerateTimeMax:['ext','Max. movement acceleration time','',0,10,0.1,'s'],
    ExternalBrakeTimeMax:['ext','Braking time','',0,5,0.05,'s'],
    ExternalCameraInertia:['ext','External camera inertia',''],
    CameraBookmarkAnimationTime:['ext','Animation time between bookmarks','',0,10,0.1,'s'],
    CameraAnimationTime:['ext','View change animation time','',0,10,0.1,'s'],
    FreeCamera_speedWSNormal:['free','Normal forward/back speed (W/S)','This is the one the DCS keyboard uses; Camera6DOF uses its own speeds.',0,20000,1,'m/s'],
    FreeCamera_speedWSFast:['free','Fast forward/back speed','',0,50000,10,'m/s'],
    FreeCamera_speedWSSlow:['free','Slow forward/back speed','',0,2000,1,'m/s'],
    FreeCamera_AD_WS_coeff:['free','Sideways speed (A/D) relative to W/S','A/D speeds are W/S speeds multiplied by this coefficient.',0,2,0.01],
    FreeCamera_EQ_WS_coeff:['free','Vertical speed (E/Q) relative to W/S','',0,2,0.005],
    FreeCamera_speedScaleMin:['free','Minimum speed scale','',0,1,0.001],
    FreeCamera_speedScaleMax:['free','Maximum speed scale','',1,100,0.5],
    FreeCamera_useRealTime:['free','Use real time','Judging by the name, the free camera does not depend on simulation time (pause). Not verified.'],
    FreeCameraAngleIncrement:['free','Angular increment','',0,20,0.1],
    FreeCameraDistanceIncrement:['free','Distance increment','',0,1000,1],
    FreeCameraLeftRightIncrement:['free','Sideways increment','',0,20,0.1],
    FreeCameraAltitudeIncrement:['free','Altitude increment','',0,20,0.1],
    FreeCameraScalarSpeedAcceleration:['free','Speed scalar acceleration','',0,2,0.01],
    FreeCameraMoveAcceleration:['free','Movement acceleration','',0,10000,10],
    FreeCameraMoveAccelerateTimeMax:['free','Max. acceleration time','',0,30,0.1,'s'],
    FreeCameraBrakeTimeMax:['free','Braking time','',0,10,0.05,'s'],
    FreeCamera_inputLayer:['free','WASDEQ keys active by default in the free camera','Toggled in game with RAlt+RCtrl+RShift+F11.'],
    ObjectCamera_inputLayer:['free','WASDEQ keys active by default in the object view',''],
    SupercarrierCamera_inputLayer:['free','WASDEQ keys active by default in the Supercarrier',''],
    PlaneCameraFluctus:['fluc','Cockpit / aircraft','"Fluctus" is the game’s name for it; apparently, a camera oscillation for each view type.'],
    ArcadeCameraFluctus:['fluc','Arcade view',''],
    WingmanCameraFluctus:['fluc','Wingtip view',''],
    FlyByCameraFluctus:['fluc','Fly-by view',''],
    ObjectCameraFluctus:['fluc','Object view',''],
    WeaponCameraFluctus:['fluc','Weapon view',''],
    GroundCameraFluctus:['fluc','Ground view',''],
    NavyCameraFluctus:['fluc','Naval view',''],
    FreeCameraFluctus:['fluc','Free camera (F11)','If you notice a shake in F11 with the mod, try disabling it (hypothesis, unverified).']
  },
  Server: {
    DisableCombatViews:['srv','Disable combat views (F5 and Ctrl+F5)',''],
    CameraTerrainRestriction:['srv','Prevent the camera from going through the terrain','When disabled, the free camera can go below ground. In multiplayer the server decides.'],
    ShowTargetInfo:['srv','Show target information',''],
    ExternalObjectsLockDistance:['srv','Object lock distance in external views','',0,100000,100,'m'],
    hAngleCustomDefault:['srv','Custom view · default horizontal angle','',-180,180,1,'°'],
    vAngleCustomDefault:['srv','Custom view · default vertical angle','',-90,90,1,'°'],
    vAngleCustomMin:['srv','Custom view · minimum vertical angle','',-90,90,1,'°'],
    vAngleCustomMax:['srv','Custom view · maximum vertical angle','',-90,90,1,'°'],
    UseGreenieBoardLandingDataHistory:['srv','Landing history (carrier briefing room)',''],
    UseKillBoardDataHistory:['srv','Kill history','']
  }
};
const VW = { View: vwNew(), Server: vwNew() };
function vwNew(){ return { baseText:null, savedText:null, base:null, cur:null, a:null, dirty:false, markHash:null }; }

/* ---- Analisis minimo de Lua: asignaciones de nivel superior ---- */
function maskLua(s){
  const o = s.split(''), n = s.length; let i = 0;
  const blank = (a, b) => { for(let k = a; k < b; k++) if(o[k] !== '\n' && o[k] !== '\r') o[k] = ' '; };
  while(i < n){
    const c = s[i];
    if(c === '-' && s[i+1] === '-'){
      const m = /^--\[(=*)\[/.exec(s.slice(i, i + 24));
      if(m){ const close = ']' + m[1] + ']'; let e = s.indexOf(close, i + m[0].length); e = e < 0 ? n : e + close.length; blank(i, e); i = e; continue; }
      let e = s.indexOf('\n', i); if(e < 0) e = n; blank(i, e); i = e; continue;
    }
    if(c === '"' || c === "'"){
      let j = i + 1; while(j < n && s[j] !== c && s[j] !== '\n'){ if(s[j] === '\\') j++; j++; }
      blank(i + 1, Math.min(j, n)); i = j + 1; continue;
    }
    if(c === '['){
      const m = /^\[(=*)\[/.exec(s.slice(i, i + 24));
      if(m){ const close = ']' + m[1] + ']'; let e = s.indexOf(close, i + m[0].length); e = e < 0 ? n : e + close.length; blank(i, e); i = e; continue; }
    }
    i++;
  }
  return o.join('');
}
function luaEval(expr, env){
  const toks = []; const re = /\s*(?:(\d+\.?\d*(?:[eE][+-]?\d+)?|\.\d+)|([A-Za-z_]\w*)|([()+\-*\/]))/y;
  expr = expr.trim(); let pos = 0;
  while(pos < expr.length){
    re.lastIndex = pos; const m = re.exec(expr); if(!m) return undefined;
    toks.push(m[1] !== undefined ? { n:parseFloat(m[1]) } : m[2] !== undefined ? { id:m[2] } : { op:m[3] });
    pos = re.lastIndex;
  }
  if(!toks.length) return undefined;
  let p = 0, bad = false;
  const num = v => { if(typeof v !== 'number'){ bad = true; return 0; } return v; };
  function prim(){
    const t = toks[p++]; if(!t){ bad = true; return 0; }
    if(t.n !== undefined) return t.n;
    if(t.id !== undefined){
      if(t.id === 'true') return true; if(t.id === 'false') return false;
      if(env.has(t.id)) return env.get(t.id); bad = true; return 0;
    }
    if(t.op === '('){ const v = sum(); const c = toks[p++]; if(!c || c.op !== ')') bad = true; return v; }
    bad = true; return 0;
  }
  function unary(){ const t = toks[p]; if(t && t.op === '-'){ p++; return -num(unary()); } if(t && t.op === '+'){ p++; return num(unary()); } return prim(); }
  function prod(){ let v = unary(); while(toks[p] && (toks[p].op === '*' || toks[p].op === '/')){ const o = toks[p++].op, r = num(unary()); v = o === '*' ? num(v) * r : num(v) / r; } return v; }
  function sum(){ let v = prod(); while(toks[p] && (toks[p].op === '+' || toks[p].op === '-')){ const o = toks[p++].op, r = num(prod()); v = o === '+' ? num(v) + r : num(v) - r; } return v; }
  const v = sum();
  if(bad || p !== toks.length) return undefined;
  if(typeof v === 'number' && !isFinite(v)) return undefined;
  return v;
}
function analyze(src){
  const mk = maskLua(src), items = [], funcs = [], last = new Map(), vals = new Map(), names = new Set();
  let off = 0, dB = 0, dK = 0, idx = 0;
  for(const line of mk.split('\n')){
    if(dB === 0 && dK === 0){
      let r = /^([ \t]*)([A-Za-z_][A-Za-z0-9_]*)([ \t]*=(?!=)[ \t]*)(.*?)[ \t\r]*$/.exec(line);
      if(r && r[4] !== ''){
        const start = off + r[1].length + r[2].length + r[3].length;
        const it = { name:r[2], expr:r[4], start, end:start + r[4].length };
        it.value = luaEval(it.expr, vals);
        if(it.value === undefined) vals.delete(it.name); else vals.set(it.name, it.value);
        items.push(it); last.set(it.name, it); names.add(it.name);
      } else {
        r = /^function[ \t]+([A-Za-z_][\w.:]*)/.exec(line);
        if(r){ funcs.push({ name:r[1], line:idx }); names.add(r[1]); }
      }
    }
    for(const t of line.matchAll(/[{}]|\b(?:function|if|do|repeat|end|until)\b/g)){
      const w = t[0];
      if(w === '{') dB++; else if(w === '}') dB--; else if(w === 'end' || w === 'until') dK--; else dK++;
    }
    off += line.length + 1; idx++;
  }
  return { items, funcs, last, vals, names, masked:mk };
}
function luaPatch(src, name, raw){
  const it = analyze(src).last.get(name);
  if(!it || it.value === undefined) return src;
  return src.slice(0, it.start) + raw + src.slice(it.end);
}
function fmtLua(n){ return Number.isInteger(n) ? n.toFixed(1) : String(+n.toFixed(6)); }
function fmtShow(v){ return typeof v === 'boolean' ? (v ? 'yes' : 'no') : String(+Number(v).toFixed(4)); }
function valEq(a, b){ return typeof a === 'number' && typeof b === 'number' ? Math.abs(a - b) <= 1e-9 * Math.max(1, Math.abs(a), Math.abs(b)) : a === b; }
function fnv(s){ s = s.replace(/\r\n/g, '\n').replace(/\s+$/, ''); let h = 0x811c9dc5; for(let i = 0; i < s.length; i++){ h ^= s.charCodeAt(i); h = Math.imul(h, 0x01000193) >>> 0; } return h.toString(16).padStart(8, '0'); }
const VW_MARK = /^-- \[Camera6DOF\][^\r\n]*base ([0-9a-f]{8})[^\r\n]*\r?\n/;

/* bloque "function NOMBRE ... end" (end en columna 0) del texto, o null */
function funcBlock(src, an, name){
  const f = an.funcs.find(x => x.name === name); if(!f) return null;
  const lines = src.split('\n'), mk = an.masked.split('\n');
  for(let j = f.line + 1; j < lines.length; j++) if(/^end\b/.test(mk[j])) return lines.slice(f.line, j + 1).join('\n').replace(/\r$/, '');
  return null;
}

/* ---- Estado ---- */
function vwReeval(kind){ const F = VW[kind]; F.a = F.cur == null ? null : analyze(F.cur); }
function vwApply(kind, baseText, savedText){
  const F = VW[kind];
  F.baseText = baseText; F.savedText = savedText; F.base = baseText == null ? null : analyze(baseText);
  // sin copia en Saved Games: lo que usa DCS es el archivo de la instalacion (modificado o no)
  let cur = savedText != null ? savedText : (F.instMod && F.instText != null ? F.instText : baseText); F.markHash = null;
  if(cur != null){ const m = VW_MARK.exec(cur); if(m){ F.markHash = m[1]; cur = cur.slice(m[0].length); } }
  F.cur = cur; F.dirty = false; vwReeval(kind);
}
function vwChangeList(kind){
  const F = VW[kind], out = [];
  if(!F.a || !F.base) return out;
  for(const [name, v] of F.a.vals){
    if(!F.base.vals.has(name)) continue;
    const o = F.base.vals.get(name); if(!valEq(v, o)) out.push({ name, from:o, to:v });
  }
  return out;
}
function vwCustom(kind){ const F = VW[kind]; if(!F.a || !F.base) return []; const bf = new Set(F.base.funcs.map(f => f.name)); return F.a.funcs.filter(f => !bf.has(f.name)).map(f => f.name); }
function vwDrift(kind){
  const F = VW[kind]; if(!F.a || !F.base) return null;
  const missing = [...F.base.names].filter(n => !F.a.names.has(n) && !F.base.funcs.some(f => f.name === n));
  const bf = new Set(F.base.funcs.map(f => f.name));
  const extra = [...F.a.names].filter(n => !F.base.names.has(n) && !F.a.funcs.some(f => f.name === n));
  return { stale: !!F.markHash && F.markHash !== fnv(F.baseText), missing, extra, custom: F.a.funcs.map(f => f.name).filter(n => !bf.has(n)) };
}
function vwOutText(kind, inst){
  const F = VW[kind]; if(F.cur == null) return '';
  const eol = F.cur.includes('\r\n') ? '\r\n' : '\n';
  const h = F.baseText != null ? fnv(F.baseText) : F.markHash;
  if(!h) return F.cur;
  if(inst) return '-- [Camera6DOF] Installation file modified by the configurator; base ' + h + '. Original in ' + VW_FILES[kind] + '.c6d_original.' + eol + F.cur;
  return '-- [Camera6DOF] Full copy of ' + VW_FILES[kind] + ' from the DCS installation; base ' + h + '. Generated by the configurator.' + eol + F.cur;
}
/* Rehace la copia a partir del original actual conservando tus valores y tus funciones */
function vwRebuildText(kind){
  const F = VW[kind]; let t = F.baseText, kept = [], lost = [];
  for(const it of F.a.items){
    if(it.value === undefined) continue;
    const bi = analyze(t).last.get(it.name);
    if(!bi || bi.value === undefined){ lost.push(it.name); continue; }
    if(!valEq(bi.value, it.value)){ t = luaPatch(t, it.name, it.expr); kept.push(it.name); }
  }
  if(kind === 'Server') t = hdCarry(t, F.cur, F.baseText);      /* v0.20.0: bloques de limites de la cabeza */
  const blocks = [];
  for(const n of vwCustom(kind)){ const b = funcBlock(F.cur, F.a, n); if(b) blocks.push(b); else lost.push(n + '()'); }
  if(blocks.length){ const eol = t.includes('\r\n') ? '\r\n' : '\n'; t = t.replace(/\s*$/, '') + eol + eol + '-- [Camera6DOF] custom functions kept from your previous copy' + eol + blocks.join(eol) + eol; }
  return { text:t, kept, lost, funcs:vwCustom(kind) };
}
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
const MOD_SECS = [['perfiles','Profiles'],['movimiento','Movement'],['ejes','Axes'],['zoom','Zoom'],['buttons','Buttons'],['marcadores','Bookmarks'],['dispositivos','Devices'],['avanzado','Advanced']];
const SEC_KEYS = {
  perfiles:[], movimiento:['speed','smoothing','deadzone','expo'], ejes:['axes'], zoom:['zoom'], botones:['shift','boost','speed_step','level','track','sticky','autozoom','group_fit','shake','chase','views','view_transition','instance'], marcadores:['bookmarks'],
  dispositivos:['device_patterns','cockpit_release'], avanzado:['enabled','debug','udp_port','*']
};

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
const fshow = v => typeof v === 'boolean' ? (v ? 'Yes' : 'No') : typeof v === 'string' ? '«' + v + '»' : String(rnd(v, 4));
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
    const mr = h('div', { class:'modrow', hidden:true }, h('span', { class:'tag' }, 'modified'), rv);
    left.append(mr);
    rv.addEventListener('click', () => { const bi = VW[k].base && VW[k].base.last.get(n); if(bi) vwSet(k, n, bi.expr); });
    marks.push(() => {
      const F = VW[k], v = get(path), orig = origOf(path), hasO = orig !== undefined;
      const m = hasO && !valEq(v, orig);
      const it = F.a && F.a.last.get(n), bi = F.base && F.base.last.get(n);
      const canRevert = m && bi && it && bi.expr !== it.expr;
      mr.hidden = !m; row.classList.toggle('is-chg', m);
      rv.hidden = !canRevert; rv.textContent = 'Back to the original (' + fshow(orig) + (o.unit ? ' ' + o.unit : '') + ')';
      const calc = it && typeof v === 'number' && !/^-?[\d.]+(?:[eE][+-]?\d+)?$/.test(it.expr);
      const t = [help, calc ? 'Calculated: ' + it.expr : null].filter(Boolean).join(' · ');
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
  const rule = RULES.find(r => r[0] === path && (r[1] === 'num' || r[1] === 'int'));   // límites del esquema (los mismos que el mod)
  const hard = rule ? [rule[3], rule[4]] : (o.hard || (slider && !o.free ? [smin, smax] : [-Infinity, Infinity]));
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
        beyond.textContent = (v > smax ? 'Above the slider (max. ' + smax + ')' : 'Below the slider (min. ' + smin + ')') +
          (isFinite(lim) ? '; the number box accepts up to ' + lim + '.' : '; the number box accepts any value.');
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
  const upd = () => { const v = o.get ? o.get() : !!get(path); sw.checked = v; t.textContent = v ? (o.on || 'Yes') : (o.off || 'No'); };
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
  sw.main.setAttribute('aria-label', 'Use a custom value for ' + label);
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
  const inp = h('input', { type:'text', id:uid('c'), placeholder:'Type a name and press Enter', autocomplete:'off', spellcheck:'false' });
  const add = v => {
    const items = String(v).split(o.split === false ? '\n' : ',').map(s => s.trim()).filter(Boolean); if(!items.length) return;
    let a = get(path).slice();
    for(const it of items){ if(a.includes(it)) toast('«' + it + '» is already in the list'); else a.push(it); }
    set(path, a); inp.value = '';
  };
  const paint = () => {
    const a = get(path);
    box.replaceChildren(
      ...(a.length ? a.map(v => h('span', { class:'chip', role:'listitem' }, (o.names && o.names[v]) || v, h('button', { type:'button', 'aria-label':'Remove ' + v, onclick: () => set(path, get(path).filter(x => x !== v)) }, '×')))
                   : [h('span', { class:'empty' + (o.emptyWarn ? ' bad' : '') }, emptyMsg)]),
      ...sugg.filter(s => !a.includes(s[0])).map(s => h('button', { type:'button', class:'chip sug', 'aria-label':'Add ' + s[0], onclick: () => add(s[0]) }, '+ ' + s[1])));
  };
  inp.addEventListener('keydown', e => { if(e.key === 'Enter'){ e.preventDefault(); add(inp.value); } });
  const ctl = { el:h('div', {}, box, h('div', { class:'addrow' }, inp, h('button', { type:'button', class:'btn', onclick: () => add(inp.value) }, 'Add'))), id:inp.id, main:inp };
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
/* =====================================================================
   Pestaña del mod: secciones
   ===================================================================== */
function sec(id, title, desc, ...kids){
  return h('section', { class:'sec', id:'sec-' + id, 'aria-labelledby':'h-' + id },
    h('div', { class:'sec-h' }, h('h2', { id:'h-' + id }, title), h('span', { class:'dot', title:'There are unsaved changes in this section' }), desc ? h('p', {}, desc) : null), ...kids);
}
const subHead = (t, trail) => h('div', { class:'sub' }, h('h3', {}, t), trail || null);
const note = (kind, icon, ...kids) => h('div', { class:'note' + (kind ? ' ' + kind : '') }, svg(icon), h('div', {}, ...kids));

/* ---------- Ejes ---------- */
const AXIS_ICON = { forward:'forward', right:'right', up:'up', tilt:'tilt', roll:'roll', pan:'pan', zoom:'zoom' };
function axisSummary(k){
  const a = state.axes[k];
  if(!a) return 'Off';
  const parts = [a.src];
  if(a.invert) parts.push('inverted');
  if(a.shift === true) parts.push('with shift');
  if(a.device) parts.push(a.device);
  if(a.mode === 'unsigned') parts.push('trigger');
  if(a.scale != null && Number(a.scale) !== 1) parts.push('×' + rnd(a.scale, 4));
  if(isObj(a.minus) && a.minus.src) parts.push('subtracts with ' + a.minus.src);
  const ov = ['deadzone', 'expo'].filter(x => typeof a[x] === 'number').length;
  if(ov) parts.push(ov + (ov === 1 ? ' custom setting' : ' custom settings'));
  return parts.join(' · ');
}
function axisCard(key, title, desc){
  const P = 'axes.' + key + '.';
  const id = 'axis_' + key;
  const a = state.axes[key];
  const isZoom = key === 'zoom';
  let body, trail = null;
  if(!a){
    body = [h('p', { class:'hint' }, desc), h('p', { class:'hint' }, 'Turn zoom on with the switch on the right to assign it an axis.')];
  } else {
    const grid = h('div', { class:'axgrid' },
      textField(P + 'device', 'Device', 'Empty = the default devices.', { stack:true, list:'dl-dev', ph:'default', del:true, aria:'Device' }),
      cwReg(textField(P + 'src', 'Axis', 'DCS name of the axis.', { stack:true, list:'dl-axes', req:true, aria:'Axis' }), P + 'src'),
      boolField(P + 'invert', 'Invert direction', '', { stack:true, on:'Inverted', off:'Normal' }));
    const hasAdv = !!(a.mode || (a.scale != null && Number(a.scale) !== 1) || a.deadzone != null || a.expo != null || a.minus || a.shift);
    const minusOn = isObj(a.minus);
    const minusKids = [];
    const msw = swControl(P + 'minus', { id:id + '_minus', on:'Active', off:'No', get: () => !!(state.axes[key] && state.axes[key].minus),
      onchange: on => { if(on) state.axes[key].minus = { src:'JOY_Z', mode:'unsigned' }; else delete state.axes[key].minus; renderMain(id + '_minus'); } });
    const mrow = shell('Second axis that subtracts (two triggers)', 'One axis adds and this other one subtracts; useful with a gamepad’s triggers («Trigger» type).', msw, P + 'minus', { stack:true });
    minusKids.push(mrow);
    if(minusOn) minusKids.push(h('div', { class:'subpanel' },
      h('div', { class:'axgrid' },
        textField(P + 'minus.device', 'Device', 'Empty = default.', { stack:true, list:'dl-dev', ph:'default', del:true, aria:'Device of the subtracting axis' }),
        cwReg(textField(P + 'minus.src', 'Axis', 'DCS name of the axis.', { stack:true, list:'dl-axes', req:true, aria:'Subtracting axis' }), P + 'minus.src')),
      selField(P + 'minus.mode', 'Axis type', [['full', 'Full'], ['unsigned', 'Trigger']], '', { seg:true, stack:true, def:'full', delDef:true })));
    const adv = accordion(id + '_adv', { title:'Axis options', cls:'adv', open:hasAdv, body:[
      selField(P + 'mode', 'Axis type', [['full', 'Full (−1 to 1)'], ['unsigned', 'Trigger (rests at −1)']], 'Triggers and sliders usually rest at −1.', { seg:true, stack:true, def:'full', delDef:true }),
      numField(P + 'scale', 'Scale', -5, 5, 0.1, 'Multiplies the axis output (accepts −100 to 100; negative = inverts).', { hard:[-100, 100], def:1, delDef:true }),
      ovField(P + 'deadzone', 'Own dead zone', 0, 0.5, 0.01, 'Replaces the global one for this axis only.', { hard:[0, 0.95], glob:'deadzone' }),
      ovField(P + 'expo', 'Own curve', -1, 1, 0.01, 'Replaces the global one for this axis only.', { hard:[-1, 1], glob:'expo' }),
      swField(P + 'shift', 'Only with the shift button', 'Shift + axis: this axis only moves with the shift button held, and meanwhile the normal axis of the same control stays still (e.g. yaw on JOY_RX and zoom on JOY_RX with shift).'),
      ...minusKids ] });
    body = [h('p', { class:'hint' }, desc), grid, adv.el];
  }
  if(isZoom){
    const sw = swControl('axes.zoom', { id:'axis_zoom_on', hideText:true, get: () => !!state.axes.zoom,
      onchange: on => { if(on) state.axes.zoom = { src:'JOY_SLIDER1', device:'', invert:false }; else delete state.axes.zoom; renderMain('axis_zoom_on'); } });
    sw.main.setAttribute('aria-label', 'Enable the zoom axis');
    const t = h('span', { class:'swt' }, a ? 'Active' : 'Off');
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
  const s = sec('perfiles', 'Profiles', 'Each profile is a .lua file inside Saved Games\\DCS\\Config\\Camera6DOF profiles, with the same format as Camera6DOF.lua. Loading a profile does not touch the DCS file until you press «Save».', body);
  return s;
}
function renderMovimiento(){
  const s = sec('movimiento', 'Movement and response', 'They apply to every axis. Each axis can have its own dead zone and curve in «Axis options».',
    numField('speed.move', 'Translation speed', 0, 500, 1, 'Metres per second at full axis. The slider goes up to 500; the number box accepts up to 100000.', { unit:'m/s', hard:[0, 100000] }),
    numField('speed.turn', 'Rotation speed', 0, 360, 1, 'Degrees per second at full axis. The slider goes up to 360; the number box, to 3600.', { unit:'°/s', hard:[0, 3600] }),
    numField('smoothing', 'Smoothing', 0, 1.5, 0.01, 'Seconds it takes to respond. 0 = no smoothing. The slider goes up to 1.5; the box, to 5.', { unit:'s', hard:[0, 5] }),
    numField('deadzone', 'Dead zone', 0, 0.5, 0.01, 'Central part of the axis that is ignored. The slider goes up to 0.5; the box accepts up to 0.95.', { hard:[0, 0.95] }),
    numField('expo', 'Curve (expo)', -1, 1, 0.01, '0 = linear. Positive: finer near the centre (1 = cubic). Negative: more sensitive near the centre (−1 = maximum).', { hard:[-1, 1] }));
  s.append(h('div', { class:'peekrow' }, h('button', { type:'button', class:'btn sm', onclick: () => openSheet(true) }, svg('curve'), 'Show curve and code')));
  return s;
}
function renderEjes(){
  const cards = AXIS_INFO.map(([k, t, d]) => axisCard(k, t, d));
  const list = h('div', { class:'axlist' }, cards.map(c => c.el));
  const tools = h('div', { class:'tools' },
    h('button', { type:'button', class:'btn sm', onclick: () => cards.forEach(c => c.setOpen(true)) }, 'Expand all'),
    h('button', { type:'button', class:'btn sm', onclick: () => cards.forEach(c => c.setOpen(false)) }, 'Collapse all'));
  const extra = Object.keys(state.axes).filter(k => !AXIS_INFO.some(i => i[0] === k));
  return sec('ejes', 'Axes', 'Which physical axis moves each thing. «Device»: part of the name as DCS sees it (case-insensitive); empty = the default devices. The exact names appear in Camera6DOF_Hook.log (line «capa construida»).',
    tools, list, extra.length ? note('warn', 'warn', 'Axes the configurator does not show but are kept: ' + extra.join(', ')) : null);
}
function renderZoom(){
  const fov = state.zoom.mode === 'fov';
  const items = [
    selField('zoom.mode', 'Mode', [['fov', 'Field of view'], ['off', 'Off']],
      'The axis changes the camera’s real FOV: smooth and proportional. «Off» removes the zoom even if an axis is assigned.', { id:'zoomMode', re:true })
  ];
  if(fov){
    items.push(
      numField('zoom.fov_rate', 'Speed', 0.1, 4, 0.05, 'With the axis at full, the FOV is divided by e (~2.7) every 1/speed seconds. 1 = ~1 s; raise it for faster zoom.', { hard:[0.05, 10] }),
      numField('zoom.fov_min', 'Minimum FOV', 3, 60, 0.1, 'Maximum zoom (degrees). Lower = closer. 3° is the minimum DCS allows: below that the engine does not zoom further, even if View.lua is changed. Near 3° it is a strong telephoto: any shake shows, so raise the tracking stabilization and damping.', { unit:'°', hard:[3, 139] }),
      numField('zoom.fov_max', 'Maximum FOV', 30, 140, 1, 'Minimum zoom (degrees). DCS allows up to 140.', { unit:'°', hard:[4, 140] }));
  }
  const s = sec('zoom', 'Zoom', 'The axis changes the camera’s field of view (DCS.setCurrentFOV) continuously. Assign an axis on the «Zoom» row of Axes; positive axis = zoom in (use «invert» if it goes the wrong way).', ...items);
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
  const nm = h('input', { type:'text', id:uid('b'), list:'dl-btn', placeholder:'no button', value:c.src || '', autocomplete:'off', spellcheck:'false', 'aria-label':label + ': button' });
  const dv = h('input', { type:'text', list:'dl-dev', placeholder:'device', value:c.device || '', autocomplete:'off', spellcheck:'false', 'aria-label':label + ': device' });
  const isShift = base + key === 'shift';
  const sh = isShift ? null : h('input', { type:'checkbox', 'aria-label':label + ': only with the shift button' });
  if(sh) sh.checked = c.shift === true;
  const upd = () => {
    const src = nm.value.trim();
    if(!src) set(base + key, undefined, nm);
    else { const b = { src }; if(dv.value.trim()) b.device = dv.value.trim(); if(sh && sh.checked) b.shift = true; set(base + key, b, nm); }
  };
  nm.addEventListener('input', upd); dv.addEventListener('input', upd); if(sh) sh.addEventListener('change', upd);
  const shWrap = sh ? h('label', { class:'shk', title:'Only with the shift button held (shift + button combination). Needs a shift button in «Shift button».' }, sh, ' + shift') : null;
  const ctl = { el:h('div', { class:sh ? 'two shrow' : 'two' }, nm, dv, shWrap), id:nm.id, main:nm };
  return cwReg(shell(label, help, ctl, base + key, {}), base + key);
}
function featGroup(title, base, kids){
  const tag = h('span', { class:'tag ok' });
  // sin botón la función sigue disponible desde Touch Portal (control remoto), salvo con remote.enabled = false
  const upd = () => { const b = getPath(state, base + '.button'), auto = getPath(state, base + '.auto') === true;
    const remote = !(state.remote && state.remote.enabled === false);
    tag.className = 'tag ' + ((b && b.src) || auto ? 'ok' : 'off');
    tag.textContent = b && b.src ? 'Button ' + b.src : auto ? 'Always with tracking' : remote ? 'No button: Touch Portal only' : 'No button: disabled'; };
  summaries.push(upd); upd();
  return h('div', { class:'grp' }, subHead(title, tag), kids);
}
function stepGroup(title, base, kids){
  const tag = h('span', { class:'tag ok' });
  const upd = () => { const u = getPath(state, base + '.up'), d = getPath(state, base + '.down'); const n = (u && u.src ? 1 : 0) + (d && d.src ? 1 : 0);
    tag.className = 'tag ' + (n ? 'ok' : 'off'); tag.textContent = n === 2 ? 'Up and down assigned' : n ? 'Only one button assigned' : (state.remote && state.remote.enabled === false) ? 'No buttons: disabled' : 'No buttons: Touch Portal only'; };
  summaries.push(upd); upd();
  return h('div', { class:'grp' }, subHead(title, tag), kids);
}
function stepFields(k, unit, minSl, maxSl, minStep, maxStep){
  const P = 'speed_step.' + k + '.';
  return [
    btnAssign('speed_step.' + k, '«Up» button', 'Each press multiplies the base speed by “Step”; hold to repeat. The speed is shown on screen only when the debug overlay is on.', '.up'),
    btnAssign('speed_step.' + k, '«Down» button', 'Each press divides the base speed by «Step».', '.down'),
    numField(P + 'step', 'Step', 1.05, 2, 0.05, '1.25 = 25 % more (or less) per press. The slider goes from 1.05 to 2; the box accepts 1.01 to 4.', { unit:'×', hard:[1.01, 4] }),
    numField(P + 'min', 'Minimum speed', 0, minSl, minStep, 'It does not go below this value. The setting resets at the start of every mission.', { unit, hard:[0.01, 100000] }),
    numField(P + 'max', 'Maximum speed', 1, maxSl, maxStep, 'It does not go above this value.', { unit, hard:[0.01, 100000] }),
    numField(P + 'repeat_delay', 'Repeat delay', 0.1, 2, 0.05, 'Seconds holding the button before it starts repeating.', { unit:'s', hard:[0.1, 2] }),
    numField(P + 'repeat_rate', 'Repeats per second', 0, 30, 1, 'Rate while holding the button. 0 = no repeat (one step per press).', { unit:'/s', hard:[0, 30] })];
}
function shiftGroup(){
  const tag = h('span', { class:'tag ok' });
  const upd = () => { const b = state.shift; tag.className = 'tag ' + (b && b.src ? 'ok' : 'off'); tag.textContent = b && b.src ? 'Button ' + b.src : 'No shift'; };
  summaries.push(upd); upd();
  return h('div', { class:'grp' }, subHead('Shift button (combinations)', tag), [
    btnAssign('', 'Shift button', 'While you hold it, buttons marked «+ shift» perform their function instead of the normal one of the same button (shift + button), and axes marked «Only with shift» replace the normal axis on the same control (shift + axis). A button without a shift combination works the same with or without shift. The shift button does nothing on its own.', 'shift')]);
}
function renderBotones(){
  return sec('buttons', 'Buttons', 'Optional functions on a button. Type the button name as DCS sees it (JOY_BTN1, JOY_BTN2…; the hat is JOY_BTN_POV1_U/_R/_D/_L). Without a button, the function can only be used from Touch Portal (remote control). The button is only «stolen» from DCS on the given device. Tick «+ shift» so that a button only acts with the shift button held.',
    shiftGroup(),
    featGroup('Boosted translation speed', 'boost.move', [
      btnAssign('boost.move', 'Button', 'Multiplies the movement speed while the button is held (or with one press, if you enable «toggle»).'),
      numField('boost.move.factor', 'Multiplier', 0.1, 20, 0.1, '3 = three times faster. Less than 1 = slow mode. Slider from 0.1 to 20; the box accepts from 0.05.', { unit:'×', hard:[0.05, 20] }),
      numField('boost.move.ramp', 'Ramp', 0, 5, 0.05, 'Seconds to go from the normal to the boosted speed (0 = instantly). The slider goes up to 5; the box, to 10.', { unit:'s', hard:[0, 10] }),
      boolField('boost.move.toggle', 'Toggle (one press turns on, another turns off)', '')]),
    featGroup('Boosted rotation speed', 'boost.turn', [
      btnAssign('boost.turn', 'Button', 'The same, for the rotation speed (pitch, roll and yaw).'),
      numField('boost.turn.factor', 'Multiplier', 0.1, 20, 0.1, '2 = twice as fast.', { unit:'×', hard:[0.05, 20] }),
      numField('boost.turn.ramp', 'Ramp', 0, 5, 0.05, 'Seconds to go from the normal to the boosted speed. The slider goes up to 5; the box, to 10.', { unit:'s', hard:[0, 10] }),
      boolField('boost.turn.toggle', 'Toggle (one press turns on, another turns off)', '')]),
    stepGroup('Base translation speed: up / down', 'speed_step.move', stepFields('move', 'm/s', 100, 5000, 0.5, 10)),
    stepGroup('Base rotation speed: up / down', 'speed_step.turn', stepFields('turn', '°/s', 60, 720, 1, 10)),
    featGroup('Level with the horizon', 'level', [
      btnAssign('level', 'Button', 'Forces roll to 0: the image stays untilted. While active, the axes of the forced rotations are ignored; the other movements stay free.'),
      boolField('level.toggle', 'Toggle (one press turns on, another turns off)', ''),
boolField('level.roll', 'Force roll to 0', 'Untilted image.'),
      boolField('level.pitch', 'Also force pitch (tilt) to 0', 'Look at the horizon.'),
      numField('level.rate', 'Levelling speed', 5, 720, 5, 'Degrees per second at which the camera straightens (maximum speed).', { unit:'°/s', hard:[5, 720] }),
      numField('level.smoothing', 'Smoothing', 0, 3, 0.05, 'Smoothing seconds, like the global one: levelling speeds up gradually when it starts and slows down gradually when it reaches the horizon or when you release the button. 0 = no smoothing. The slider goes up to 3; the box, to 5.', { unit:'s', hard:[0, 5] })]),
    featGroup('Target tracking', 'track', [
      btnAssign('track', 'Button', 'The camera points, with damping, at an aircraft or, if there are aircraft within the radius of each other, at the centre of that group. It picks the one that will be closest (prefers those approaching the camera and, at similar distances, keeps the current one). It does not move the position. The pan / tilt axes do not turn the camera: they offset the framing from the target and return by themselves when released; translation, roll and zoom stay free. With «Level with the horizon» on, roll is levelled the same, but pitch to 0 is suspended while tracking.'),
      boolField('track.toggle', 'Toggle (one press turns on, another turns off)', ''),
numField('track.radius', 'Group radius', 20, 2000, 10, 'Two aircraft closer than this distance (chained) count as the same group and the camera points at its centre (default 100 m).', { unit:'m', hard:[20, 5000] }),
      numField('track.smoothing', 'Damping', 0, 2, 0.05, 'Damping seconds of the turn towards the target. Higher = smoother movement without jumps (with lag compensation the camera does not fall behind); it also smooths the turn when changing group. 0 = points instantly.', { unit:'s', hard:[0, 3] }),
      numField('track.stabilize', 'Stabilization', 0, 1, 0.05, 'Seconds of filtering of the target position. 0 (no filter) is the most stable in single player; raise it only if in multiplayer the aircraft arrive in jumps. Higher = more stable against jumps, but reacts a bit later to sharp turns.', { unit:'s', hard:[0, 2] }),
      numField('track.compensate', 'Lag compensation', 0, 100, 5, 'The camera turns by itself with the speed at which the target moves and the damping only corrects what is missing: so you can set high damping (very smooth movement, no jumps) without the camera falling behind the aircraft. 100 % = no lag; 0 % = as in earlier versions (the smoother, the further behind).', { unit:'%', hard:[0, 100] }),
      numField('track.lead', 'Lead', 0, 1, 0.05, 'Lead seconds: the camera points where the target will be (estimated speed × this time), i.e. it leaves room ahead of the aircraft in the frame. 0 = centred. With lag compensation it is no longer needed to avoid falling behind.', { unit:'s', hard:[0, 2] }),
      numField('track.offset_frame', 'Maximum framing offset', 0, 100, 5, 'How far pan / tilt can move the aircraft from the centre, in % of the way to the edge of the image (60 % = it can sit 60 % of the way from centre to edge). The same at any zoom: with a lot of zoom the aircraft never leaves the image. 0 = old mode in degrees (next field).', { unit:'%', hard:[0, 100] }),
      numField('track.offset_max', 'Maximum offset in degrees (old mode)', 0, 90, 1, 'Only if the previous field is 0: how many degrees pan / tilt can separate the aim from the target. With a lot of zoom a few degrees already take the aircraft out of the image.', { unit:'°', hard:[0, 90] }),
      numField('track.offset_return', 'Framing return', 0, 5, 0.1, 'Seconds the offset takes to return to the target when the axes are released. 0 = the offset stays.', { unit:'s', hard:[0, 10] }),
      numField('track.rate', 'Maximum turn rate', 10, 720, 10, 'Maximum turning speed towards the target.', { unit:'°/s', hard:[5, 720] }),
      numField('track.approach', 'Look-ahead (approaching aircraft)', 0, 10, 0.5, 'The target is the aircraft that will be closest to the camera within these seconds, according to its speed: those approaching (about to enter the display box) are preferred to those already moving away. 0 = current distance only.', { unit:'s', hard:[0, 15] }),
      numField('track.switch_margin', 'Margin to change target', 0, 60, 5, 'At similar distances the current target is kept: another group must be at least this percentage closer (counting the look-ahead) to switch. Also, a newly chosen target is kept for 2 s.', { unit:'%', hard:[0, 90] }),
      numField('track.hop_hold', 'Group picked with «next aircraft»', 0, 60, 1, 'In F11, «next/previous aircraft» locks that group as the target for these seconds and then automatic selection returns. 0 = until tracking is turned off. With sticky tracking it stays for good.', { unit:'s', hard:[0, 600] })]),
    featGroup('Sticky tracking', 'sticky', [
      btnAssign('sticky', 'Button', 'While active, tracking keeps the current aircraft or group (or the one you pick with «next/previous aircraft») even if another gets closer, also when changing view. When turned off, automatic selection returns. With tracking off it does nothing.'),
      boolField('sticky.toggle', 'Toggle (one press turns on, another turns off)', '')]),
    featGroup('Auto zoom (with tracking)', 'autozoom', [
      btnAssign('autozoom', 'Button', 'With tracking on, the field of view adjusts with the distance to the target: it closes (zooms) as the target moves away and opens as it gets closer. When turned on, or when you stop zooming by hand, the framing at that moment is taken as reference.'),
      boolField('autozoom.toggle', 'Toggle (one press turns on, another turns off)', ''),
      boolField('autozoom.auto', 'Always with tracking', 'Active whenever tracking is on, no button needed.'),
      numField('autozoom.strength', 'Strength', 0, 100, 5, '0 % = no effect (the on-screen size changes with distance as usual). 100 % = the target always takes up the same size. In between, the size varies with distance, but less (50 % ≈ at twice the distance it looks 70 % of the size).', { unit:'%', hard:[0, 100] }),
      numField('autozoom.smoothing', 'Smoothing', 0, 5, 0.1, 'Smoothing seconds of the zoom change.', { unit:'s', hard:[0, 10] })]),
    featGroup('Group framing (with tracking)', 'group_fit', [
      btnAssign('group_fit', 'Button', 'Its own switch, independent of auto zoom: keeps the whole tracked group in shot. If the aircraft separate (break, open formation, another aircraft joins) or you offset the framing, the zoom opens just enough for them to fit; when they come together again, the zoom returns gradually (to the distance-based one if auto zoom is on; otherwise, to the framing you had).'),
      boolField('group_fit.toggle', 'Toggle (one press turns on, another turns off)', ''),
      boolField('group_fit.auto', 'Always with tracking', 'Active whenever tracking is on, no button needed.'),
      numField('autozoom.fit', 'Maximum group size', 0, 100, 5, 'Central percentage of the image the whole group must fit in. Opens fast and closes with the auto zoom smoothing. 0 = disabled.', { unit:'%', hard:[0, 100] })]),
    featGroup('Handheld camera', 'shake', [
      btnAssign('shake', 'Button', 'Adds a smooth, organic sway, like a hand-held camera. Also works with tracking and levelling (it adds to them).'),
      boolField('shake.toggle', 'Toggle (one press turns on, another turns off)', ''),
      numField('shake.amplitude', 'Yaw', 0, 3, 0.05, 'Sway amplitude in degrees (pitch and yaw; roll, half).', { unit:'°', hard:[0, 10] }),
      numField('shake.position', 'Position', 0, 2, 0.05, 'Amplitude of the position sway in metres.', { unit:'m', hard:[0, 10] }),
      numField('shake.frequency', 'Rhythm', 0.05, 2, 0.05, 'Main frequency of the movement. Low = slow and smooth; high = nervous.', { unit:'Hz', hard:[0.02, 5] }),
      numField('shake.ramp', 'Fade in / out', 0, 5, 0.1, 'Seconds for the effect to appear and disappear when pressing the button.', { unit:'s', hard:[0, 10] }),
      numField('shake.onboard_gain', 'Onboard: mount give', 0, 3, 0.05, 'In the onboard view the handheld camera is different: the camera sits on a mount that gives with the aircraft’s acceleration (pulls, turns, turbulence) and bounces. Degrees of yaw and pitch per g above or below 1. 0 = no effect.', { unit:'°/g', hard:[0, 10] }),
      numField('shake.onboard_frequency', 'Onboard: mount stiffness', 0.5, 8, 0.1, 'Natural frequency of the mount: low = soft and slow; high = stiff and fast.', { unit:'Hz', hard:[0.2, 15] }),
      numField('shake.onboard_damping', 'Onboard: damping', 0.05, 1.5, 0.05, 'How much the mount bounces: low = bounces several times; 1 = returns without bouncing.', { unit:'', hard:[0.02, 2] })]),
    featGroup('Aircraft view', 'chase', [
      btnAssign('chase', 'Button', 'In the free camera (F11), the camera follows the aircraft it is looking at (or the tracked one) without using F2: it sits behind and above and always looks at it. Yaw and pitch orbit around the aircraft; forward / back move closer and further. «Next / previous aircraft» go to the leader of the next / previous group (name order). With it, the bookmarks are the aircraft’s ones (those of the DCS object view). A group jump or leaving F11 turns it off. Also from Touch Portal (Camera → Aircraft view).'),
      boolField('chase.toggle', 'Toggle (one press turns on, another turns off)', ''),
      numField('chase.distance', 'Starting distance', 5, 500, 1, 'Metres from the aircraft to the camera.', { unit:'m', hard:[5, 5000] }),
      numField('chase.elevation', 'Starting height', -80, 80, 1, 'Degrees above the aircraft (negative = below).', { unit:'°', hard:[-80, 80] }),
      numField('chase.azimuth', 'Starting angle', -180, 180, 5, '180 = behind, 0 = in front, 90 = to the right.', { unit:'°', hard:[-180, 180] }),
      selField('chase.frame', 'Reference', [['heading', 'Aircraft heading'], ['world', 'Fixed to the map'], ['attitude', 'The whole aircraft (including its roll)']], 'With «Aircraft heading» the camera stays behind even when the aircraft turns, without banking with it.'),
      numField('chase.lag', 'Lag', 0, 3, 0.05, 'Seconds with which the camera follows the aircraft’s turns. 0 = rigid.', { unit:'s', hard:[0, 10] }),
      numField('chase.orbit_rate', 'Orbit speed', 1, 180, 1, 'Degrees per second at full axis.', { unit:'°/s', hard:[1, 360] }),
      numField('chase.zoom_rate', 'Approach speed', 0.05, 3, 0.05, 'Factor per second with the forward axis at full.', { hard:[0.05, 10] }),
      numField('chase.min_distance', 'Minimum distance', 1, 200, 1, '', { unit:'m', hard:[1, 1000] }),
      numField('chase.max_distance', 'Maximum distance', 100, 10000, 50, '', { unit:'m', hard:[10, 50000] }),
      numField('chase.onboard_speed', 'Onboard: camera movement speed', 0.5, 30, 0.5, 'With the object view button (onboard), the camera is fixed on the aircraft, at its bookmarks (those of the DCS object view). The axes move it relative to the aircraft: metres per second at full axis.', { unit:'m/s', hard:[0.1, 200] }),
      numField('chase.onboard_turn', 'Onboard: rotation speed', 5, 180, 5, 'Degrees per second at full axis when rotating the onboard camera relative to the aircraft.', { unit:'°/s', hard:[1, 360] })]),
    h('div', { class:'grp' }, subHead('Views and aircraft change'),
      selField('views.buttons', 'What the buttons do', [['select', 'Pick and take (like Touch Portal)'], ['direct', 'Direct (as before v0.12.0)']], '«Pick and take»: next / previous aircraft and next / previous bookmark only PICK (the aircraft, the F11 bookmark; the selection shows in Touch Portal); F2 = Orbit (chase of the picked aircraft), RCtrl+F2 = Onboard (at the picked onboard camera) and F11 = Free (to the picked bookmark; with tracking, the target is the picked aircraft). «Direct»: each button moves the camera when pressed, as described below.'),
      btnAssign('views', '«F2 view» button (aircraft view: chase)', 'Does not use the DCS F2: turns on the aircraft view in chase mode in the free camera (if you are not in F11, it enters it first; it starts on the aircraft you are looking at). The bookmarks are the F11 ones.', '.f2'),
      btnAssign('views', '«RCtrl+F2» button (onboard)', 'Does not use the DCS object view: cameras fixed on the aircraft (its RCtrl+F2 bookmarks), at the last one you used on that aircraft. Next / previous bookmark switch camera; the axes move it relative to the aircraft.', '.object'),
      btnAssign('views', '«Free orbit» button', 'Aircraft view in free orbit (v0.14.0): the camera moves with the aircraft (or with the group centre, with group orbit), but the axes move it freely in all six axes, as in F11. With «Pick and take», on the picked aircraft; otherwise, on the one you are looking at.', '.orbit_free'),
      btnAssign('views', '«Cockpit» button', 'Cockpit mode (v0.17.0): in your aircraft\'s cockpit (F1) the six axes move the camera as in the free orbit; where DCS no longer lets the head move there is a stop (and, with the option below, pushing against it switches to the onboard view). Another press turns it off. Outside F11 the controller buttons do not reach the mod (cockpit_release): to turn it on from the cockpit, use Touch Portal.', '.cockpit'),
      boolField('views.cockpit_exit', 'Cockpit mode: leave to onboard at the stops', 'Pushing against a cockpit stop switches the camera to the F11 onboard view (it stays attached to the aircraft and turns with it) from where it is, and going back inside the cockpit box returns to the cockpit. Off, the camera stays at the stop. The exterior model and outside sound are noticeable in the switch.'),
      btnAssign('views', '«F11» button (free camera)', 'Enters the free camera; if you are already in it with the aircraft view, turns it off (the camera stays where it is).', '.free'),
      btnAssign('views', '«Next aircraft» button', 'In the free camera (F11) turns the camera towards the nearest group of aircraft/helicopters to the RIGHT of the current one (if there are no more to the right, wraps around to the leftmost) and locks it as tracking target (a few seconds, or for good with sticky tracking). With the aircraft view, goes to the leader of the next group (natural name order). Outside F11 (cockpit or a DCS view), switches to F11 with the aircraft view on the leader of the next group.', '.next_aircraft'),
      btnAssign('views', '«Previous aircraft» button', 'In F11, the same towards the LEFT (if there are no more to the left, wraps around to the rightmost). With the aircraft view and outside F11, to the leader of the previous group.', '.prev_aircraft'),
      numField('view_transition.duration', 'Aircraft view travel', 0, 30, 0.1, 'When turning on the aircraft view or changing aircraft, the camera travels smoothly to it during these seconds (up to 1 km). 0 = instant jump.', { unit:'s', hard:[0, 30] }),
      numField('view_transition.duration_long', 'Long travel', 0, 60, 0.1, 'Duration when the aircraft is at the maximum distance. Between 1 km and the maximum distance the duration grows gradually from the one above up to this one, so long trips are not too fast. Same as the one above = always the same duration.', { unit:'s', hard:[0, 60] }),
      numField('view_transition.max_distance', 'Maximum travel distance', 100, 50000, 100, 'Further than this, the camera jumps to the aircraft without travelling.', { unit:'m', hard:[10, 100000] })),
    h('div', { class:'grp' }, subHead('Several DCS instances'),
      btnAssign('instance', '«Switch to the other instance» button', 'Only the DCS window with focus receives the controller, so this button moves the focus to the next instance (the button only writes a signal; the window switch is done by a PowerShell watcher you start once with Scripts\\Camera6DOF\\Camera6DOF-SwitchHelper.cmd). Assign it the same way in each instance’s configuration. With a single instance it does nothing. The diagnostics go to Logs\\Camera6DOF_Switch.log.', '.switch'),
      boolField('instance.autostart', 'Let DCS launch the watcher (not recommended)', 'If enabled, DCS launches the watcher when it opens, without needing Camera6DOF-SwitchHelper.cmd. It may freeze DCS for a few seconds at startup and does not work on every installation.', { stack:true, on:'DCS launches it', off:'You start it' })));
}
function renderMarcadores(){
  const body = h('div', { id:'bmModInfo', class:'bmmodinfo' });
  return sec('marcadores', 'Camera bookmarks', 'Save camera positions and return to them with a button, with smooth travel. Works in the free camera (F11, one file per map) and in the onboard aircraft view (the aircraft’s cameras: one file per unit type, those of the DCS object view). These settings go in Camera6DOF.lua; saved bookmarks are separate files and are edited in the «Bookmarks» tab.',
    numField('bookmarks.duration', 'Transition duration', 0, 5, 0.1, 'Seconds the camera takes to reach the bookmark (zoom too). 0 = instant jump. Moving an axis during the trip cancels it.', { unit:'s', hard:[0, 30] }),
    numField('bookmarks.route_time', 'Routes: segment of a new keyframe', 1, 30, 0.5, 'Seconds it takes to reach each keyframe you add to a camera path from Touch Portal (from the previous one; for the first, the trip from wherever the camera is). You can change it keyframe by keyframe later in the Paths section.', { unit:'s', hard:[0.2, 600] }),
    btnAssign('bookmarks', '«Save» button', 'Saves the current view as a new bookmark (with its zoom). In F11; in onboard it saves an aircraft camera.', '.save'),
    btnAssign('bookmarks', '«Next» button', 'Goes to the next bookmark (wraps around at the end). In onboard, to the aircraft’s next camera.', '.next'),
    btnAssign('bookmarks', '«Previous» button', 'Goes to the previous bookmark.', '.prev'),
    btnAssign('bookmarks', '«Delete» button', 'Deletes the current bookmark (the one you just went to with next or previous).', '.delete'),
    h('div', { class:'grp' }, subHead('Saved bookmarks'), note('', 'info', body)));
}
function renderDispositivos(){
  return sec('dispositivos', 'Devices and views', 'Which devices the mod listens to. It only moves the camera in the free camera (F11).',
    chipList('device_patterns', 'Default devices', 'Parts of the device name, case-insensitive. Axes without their own «Device» use these.',
      DEVICE_HINTS.map(v => [v, v]), 'Empty list: the mod uses any device (except keyboard and mouse).'),
    boolField('cockpit_release', 'Outside F11, leave the axes and buttons to DCS', 'The mod only moves the camera in the free camera (F11). Outside it (cockpit, F2 and other DCS views, map) it keeps «stealing» the axes and buttons of its controllers, unless this is on: half a second after leaving F11 it releases them and DCS receives them as if the mod were not there; on returning to F11 it takes them again. Meanwhile, the mod’s buttons do nothing (Touch Portal does work).', { on:'Yes', off:'No' }));
}
function renderAvanzado(){
  const extra = Object.keys(state).filter(k => !KNOWN_KEYS.includes(k));
  return sec('avanzado', 'Advanced and debugging', 'Only needs touching if there is stutter or you want to diagnose.',
    boolField('enabled', 'Mod enabled', 'Unticking disables the control without uninstalling anything.'),
    boolField('debug.overlay', 'On-screen overlay (debug)', 'Mod messages over the game (axis readings, warnings, speed, view…). When off, the mod shows no text on screen at all (for production); warnings go to the log. Off by default.', { on:'Visible', off:'Hidden' }),
    boolField('debug.record', 'Recorder: record every mission', 'Records, frame by frame, what the mod reads from DCS and what it does, in Logs\\Camera6DOF_Rec_<date>.c6r (useful to diagnose bugs: send it along with the logs). Can also be turned on and off from Touch Portal (Camera → Recorder action). About 5-20 MB per minute.', { on:'Yes', off:'No' }),
    numField('debug.record_minutes', 'Recorder: maximum minutes', 1, 60, 1, 'Each recording stops by itself when it reaches this time.', { unit:'min', hard:[1, 120] }),
    numField('debug.record_radius', 'Recorder: aircraft radius', 1000, 50000, 500, 'Aircraft closer than this distance to the camera are recorded (other objects, within 3 km).', { unit:'m', hard:[1000, 100000] }),
    numField('debug.record_keep', 'Recorder: recordings kept', 1, 100, 1, 'When a new recording starts, the oldest ones in Logs are deleted and at most this many remain (counting the new one).', { hard:[1, 500] }),
    numField('udp_port', 'Instance base port', 1024, 65535, 1, 'Remote control (Touch Portal) listens on this number + 100 (47713 with 47613). If you run several DCS instances at once, each one (each Saved Games folder) needs a different number. This value is the one of the configuration you are editing. Since v0.16.0 the mod no longer opens this port or this + 200 (its two parts talk without UDP).', { hard:[1024, 65535] }),
    extra.length ? note('', 'info', 'Options this configurator does not know, kept when saving: ', h('code', { class:'k' }, extra.join(', '))) : null);
}

/* Sí/No que solo escribe la clave cuando es true (shift de los ejes) */
function swField(path, label, help){
  return shell(label, help, swControl(path, { on:'Yes', off:'No', get: () => getPath(state, path) === true,
    onchange: on => set(path, on ? true : undefined) }), path, { stack:true });
}
/* =====================================================================
   Archivos del mod (abrir / guardar / descargar) y perfiles
   ===================================================================== */
function paintLoadMsg(){
  const m = $('#msgLoad'); if(!m) return;
  m.replaceChildren(); m.hidden = !ui.loadMsg;
  if(ui.loadMsg) m.append(note(ui.loadMsg.kind === 'err' ? 'warn err' : ui.loadMsg.kind === 'warn' ? 'warn' : '', 'warn', ui.loadMsg.text));
}
function showLoadMsg(kind, text){ ui.loadMsg = { kind, text }; paintLoadMsg(); }
function clearLoadMsg(){ ui.loadMsg = null; paintLoadMsg(); }

const snap = () => ({ state:clone(state), saved:clone(saved), fileHandle, fileName, loadedFromFile });
function restoreSnap(s){
  state = s.state; saved = s.saved; fileHandle = s.fileHandle; fileName = s.fileName; loadedFromFile = s.loadedFromFile;
  ui.curve = 'global'; if(ui.tab === 'mod') renderMain(); else derived();
}

function loadText(text, name, handle){
  try{
    const user = parseLua(text);
    if(!isObj(user) && !Array.isArray(user)) throw new Error('The file does not return a table.');
    const before = snap();
    state = mergeConfig(user); saved = clone(state);
    fileHandle = handle || null; fileName = name || ''; loadedFromFile = true; ui.curve = 'global';
    clearLoadMsg(); if(ui.tab === 'mod') renderMain(); else derived();
    toast('Configuration loaded', { label:'Undo', fn: () => restoreSnap(before) });
  }catch(e){
    showLoadMsg('err', 'Could not read «' + (name || 'file') + '». ' + e.message + ' Nothing was changed.');
  }
}
async function openFile(){
  if(window.showOpenFilePicker){
    try{
      const [hd] = await window.showOpenFilePicker({ types:[{ description:'Camera6DOF.lua', accept:{ 'text/plain':['.lua'] } }], multiple:false, startIn: cfgDir || 'documents' });
      const f = await hd.getFile(); loadText(await f.text(), f.name, hd);
    }catch(e){ if(e.name !== 'AbortError') showLoadMsg('err', 'Could not open the file: ' + e.message); }
  } else $('#fileIn').click();
}
function markSaved(){ saved = clone(state); loadedFromFile = true; derived(); }
async function saveFile(){
  const text = toLua(state);
  try{
    if(!fileHandle && cfgDir){ fileHandle = await cfgDir.getFileHandle('Camera6DOF.lua', { create:true }); fileName = 'Camera6DOF.lua'; }
    if(fileHandle && fileHandle.createWritable){
      const w = await fileHandle.createWritable(); await w.write(text); await w.close();
      markSaved(); toast('Saved to ' + fileName); return;
    }
    if(window.showSaveFilePicker){
      const hd = await window.showSaveFilePicker({ startIn: cfgDir || 'documents', suggestedName:'Camera6DOF.lua', types:[{ description:'Lua', accept:{ 'text/plain':['.lua'] } }] });
      const w = await hd.createWritable(); await w.write(text); await w.close();
      fileHandle = hd; fileName = hd.name; markSaved(); toast('Saved to ' + fileName); return;
    }
    download();
  }catch(e){ if(e.name !== 'AbortError') showLoadMsg('err', 'Could not save: ' + e.message + ' Use «Download».'); }
}
function triggerDownload(text, name){
  const blob = new Blob([text], { type:'text/plain' });
  const a = h('a', { href:URL.createObjectURL(blob), download:name });
  document.body.append(a); a.click(); a.remove(); setTimeout(() => URL.revokeObjectURL(a.href), 1000);
}
function download(){ triggerDownload(toLua(state), 'Camera6DOF.lua'); toast('Copy downloaded. Copy it to Saved Games\\DCS\\Config\\'); }
function resetDefaults(){
  const before = snap();
  state = clone(DEFAULTS); ui.curve = 'global'; clearLoadMsg(); renderMain();
  toast('Defaults restored (not saved)', { label:'Undo', fn: () => restoreSnap(before) });
}

/* ---------------------------------------------------------------------
   Perfiles: archivos .lua en  Saved Games\DCS\Config\Camera6DOF profiles
   (File System Access API; la carpeta se recuerda entre sesiones)
   --------------------------------------------------------------------- */
const PF_DIR_NAME = 'Camera6DOF profiles';
let cfgDir = null, pfDir = null, pfNames = [], pfNeedsPerm = false;
const hasFS = !!window.showDirectoryPicker;

function idb(){ return new Promise((res, rej) => { const r = indexedDB.open('camera6dof-configurator', 1); r.onupgradeneeded = () => r.result.createObjectStore('h'); r.onsuccess = () => res(r.result); r.onerror = () => rej(r.error); }); }
async function idbGet(k){ try{ const d = await idb(); return await new Promise((res, rej) => { const q = d.transaction('h').objectStore('h').get(k); q.onsuccess = () => res(q.result); q.onerror = () => rej(q.error); }); }catch(e){ return null; } }
async function idbSet(k, v){ try{ const d = await idb(); await new Promise((res, rej) => { const t = d.transaction('h', 'readwrite'); t.objectStore('h').put(v, k); t.oncomplete = res; t.onerror = () => rej(t.error); }); }catch(e){} }

function safeName(n){ return n.replace(/[\\\/:*?"<>|\x00-\x1f]/g, '_').replace(/[. ]+$/, '').trim().slice(0, 60); }
function pfFileName(n){ return safeName(n) + '.lua'; }

async function pfAttach(dir, opts){
  opts = opts || {};
  if(dir.name === PF_DIR_NAME){ cfgDir = null; pfDir = dir; }
  else { cfgDir = dir; pfDir = await dir.getDirectoryHandle(PF_DIR_NAME, { create:true }); }
  pfNeedsPerm = false;
  await pfList();
  if(typeof bmOnFolder === 'function') bmOnFolder();
  if(typeof vwLoad === 'function') await vwLoad();
  if(opts.autoload && cfgDir && !loadedFromFile && !modDirty()){
    try{ const hd = await cfgDir.getFileHandle('Camera6DOF.lua'); const f = await hd.getFile(); loadText(await f.text(), f.name, hd); }catch(e){ /* aun no existe */ }
  }
  updateCfgBtn();
}
async function pfList(){
  pfNames = [];
  if(pfDir){
    for await (const [name, hd] of pfDir.entries()) if(hd.kind === 'file' && /\.lua$/i.test(name)) pfNames.push(name.replace(/\.lua$/i, ''));
    pfNames.sort((a, b) => a.localeCompare(b));
  }
  if(!pfNames.includes(ui.profile)) ui.profile = '';
  paintProfiles(); updateCfgBtn();
}
async function pfConnect(){
  if(!hasFS){ toast('This browser does not allow folder access'); return; }
  try{
    let dir = null;
    if(pfNeedsPerm){
      const s = await idbGet('dir');
      if(s && await s.requestPermission({ mode:'readwrite' }) === 'granted') dir = s;
    }
    if(!dir) dir = await window.showDirectoryPicker({ id:'camera6dof-config', mode:'readwrite', startIn:'documents' });
    await pfAttach(dir, { autoload:true });
    await idbSet('dir', dir);
    toast('Folder connected');
  }catch(e){ if(e.name !== 'AbortError') showLoadMsg('err', 'Could not connect the folder: ' + e.message); }
}
async function pfRestore(){
  paintProfiles();
  if(!hasFS) return;
  const s = await idbGet('dir'); if(!s) return;
  try{
    const perm = await s.queryPermission({ mode:'readwrite' });
    if(perm === 'granted') await pfAttach(s, { autoload:true });
    else { pfNeedsPerm = true; paintProfiles(); updateCfgBtn(); }
  }catch(e){ pfNeedsPerm = true; paintProfiles(); updateCfgBtn(); }
}
async function pfReadText(n){ try{ return await (await (await pfDir.getFileHandle(pfFileName(n))).getFile()).text(); }catch(e){ return null; } }
async function pfWriteText(n, text){
  const hd = await pfDir.getFileHandle(pfFileName(n), { create:true });
  const w = await hd.createWritable(); await w.write(text); await w.close();
}
function pfCatch(e){ showLoadMsg('err', 'Error with the profiles folder: ' + e.message); }
function pfCleanName(raw){ const t = safeName(raw || ''); if(!t){ toast('The name is not valid'); return null; } return t; }

async function pfStore(n){            /* guardar la configuración actual como perfil (crea o sobrescribe) */
  try{
    const prev = pfNames.includes(n) ? await pfReadText(n) : null;
    await pfWriteText(n, toLua(state)); await pfList(); ui.profile = n; ui.pfMode = null; paintProfiles();
    toast(prev != null ? 'Profile «' + n + '» overwritten' : 'Profile «' + n + '» saved', { label:'Undo', fn: async () => {
      try{ if(prev != null) await pfWriteText(n, prev); else await pfDir.removeEntry(pfFileName(n)); await pfList(); paintProfiles(); }catch(e){ pfCatch(e); }
    } });
  }catch(e){ pfCatch(e); }
}
async function pfLoad(){
  const n = ui.profile; if(!n) return;
  try{
    const text = await pfReadText(n); if(text == null) throw new Error('could not read the file');
    const user = parseLua(text);
    const before = snap();
    state = mergeConfig(user); ui.curve = 'global'; clearLoadMsg(); renderMain();
    toast('Profile «' + n + '» loaded (press «Save» to apply it in DCS)', { label:'Undo', fn: () => restoreSnap(before) });
  }catch(e){ showLoadMsg('err', 'Could not read profile «' + n + '». ' + e.message); }
}
async function pfRenameTo(n){
  const old = ui.profile; if(!old || n === old){ ui.pfMode = null; paintProfiles(); return; }
  try{
    const prevN = pfNames.includes(n) ? await pfReadText(n) : null;
    const text = await pfReadText(old); if(text == null) throw new Error('could not read the profile');
    await pfWriteText(n, text); await pfDir.removeEntry(pfFileName(old)); await pfList(); ui.profile = n; ui.pfMode = null; paintProfiles();
    toast('Profile renamed to «' + n + '»', { label:'Undo', fn: async () => {
      try{ await pfWriteText(old, text); if(prevN != null) await pfWriteText(n, prevN); else await pfDir.removeEntry(pfFileName(n)); await pfList(); ui.profile = old; paintProfiles(); }catch(e){ pfCatch(e); }
    } });
  }catch(e){ pfCatch(e); }
}
async function pfDelete(){
  const n = ui.profile; if(!n) return;
  try{
    const text = await pfReadText(n);
    await pfDir.removeEntry(pfFileName(n)); await pfList(); paintProfiles();
    toast('Profile «' + n + '» deleted', { label:'Undo', fn: async () => { try{ await pfWriteText(n, text == null ? '' : text); await pfList(); ui.profile = n; paintProfiles(); }catch(e){ pfCatch(e); } } });
  }catch(e){ pfCatch(e); }
}
async function pfUpdate(){ const n = ui.profile; if(n) await pfStore(n); }


function paintProfiles(){
  const host = $('#pfBody'); if(!host) return;
  const ok = !!pfDir;
  if(!hasFS){ host.replaceChildren(note('warn', 'info', 'This browser does not allow folder access. Use Chrome or Edge for profiles.')); return; }
  if(!ok){
    host.replaceChildren(note('warn', 'info',
      h('div', {}, pfNeedsPerm ? 'Folder remembered: press «Reconnect» and accept the browser permission.' : 'Connect the Saved Games\\DCS\\Config folder once (it will be remembered). The «Camera6DOF profiles» folder is created automatically.'),
      h('div', { class:'btnrow' }, h('button', { type:'button', class:'btn primary', id:'pfConnect', onclick:pfConnect }, svg('folder'), pfNeedsPerm ? 'Reconnect folder (permission)…' : 'Connect Config folder…'))));
    return;
  }
  const sel = h('select', { id:'profSel', 'aria-label':'Profile saved' },
    h('option', { value:'' }, pfNames.length ? '— choose a profile —' : '(no profiles yet)'), pfNames.map(n => h('option', { value:n }, n)));
  sel.value = pfNames.includes(ui.profile) ? ui.profile : '';
  sel.addEventListener('change', () => { ui.profile = sel.value; paintProfiles(); });
  const has = !!sel.value;
  const B = (id, t, fn, dis, cls) => h('button', { type:'button', class:'btn' + (cls ? ' ' + cls : ''), id, disabled:dis, onclick:fn }, t);
  const row = h('div', { class:'profrow' }, sel,
    B('pfLoad', 'Load', pfLoad, !has), B('pfUpdate', 'Refresh', pfUpdate, !has), B('pfSaveAs', 'Save as…', () => { ui.pfMode = 'saveAs'; paintProfiles(); $('#profName').focus(); }, false),
    B('pfRename', 'Rename', () => { ui.pfMode = 'rename'; paintProfiles(); $('#profName').focus(); $('#profName').select(); }, !has),
    B('pfDelete', 'Delete', pfDelete, !has, 'danger'));
  const info = h('p', { class:'hint', id:'pfInfo' }, 'Folder: ' + (cfgDir ? cfgDir.name + '\\' : '') + PF_DIR_NAME + ' · ' + pfNames.length + ' perfil(es). ',
    h('button', { type:'button', class:'lnk', id:'pfConnect', onclick:pfConnect }, 'Change folder…'));
  host.replaceChildren(info, row);
  if(ui.pfMode){
    const rn = ui.pfMode === 'rename';
    const inp = h('input', { type:'text', id:'profName', 'aria-label':rn ? 'New profile name' : 'Profile name', placeholder:rn ? 'New name' : 'Profile name', value:rn ? ui.profile : '', autocomplete:'off', style:'max-width:260px' });
    const go = () => { const n = pfCleanName(inp.value); if(!n) return; rn ? pfRenameTo(n) : pfStore(n); };
    inp.addEventListener('keydown', e => { if(e.key === 'Enter') go(); if(e.key === 'Escape'){ ui.pfMode = null; paintProfiles(); } });
    host.append(h('div', { class:'profrow', style:'padding-top:0' }, inp,
      h('button', { type:'button', class:'btn primary', id:'profNameOk', onclick:go }, rn ? 'Rename' : 'Save profile'),
      h('button', { type:'button', class:'btn', onclick: () => { ui.pfMode = null; paintProfiles(); } }, 'Cancel')));
  }
}

/* ---------------------------------------------------------------------
   Editor de View.lua y Server.lua: archivos
   DCS lee Config\View\*.lua de la instalacion; si existe una copia COMPLETA en
   Saved Games\DCS\Config\View, usa esa. Aqui se lee el original, se cambian valores
   sueltos sobre el texto y se guarda la copia completa en Saved Games (recomendado) o,
   si se elige «Guardar en: instalacion», en el propio archivo de la instalacion. En ese
   caso, antes de la primera escritura se guarda el original como <archivo>.c6d_original
   (junto al archivo) y desde ahi se puede restaurar; ese respaldo es tambien la base
   con la que se comparan los cambios.
   --------------------------------------------------------------------- */
function vwSnap(kind){ const F = VW[kind]; return { baseText:F.baseText, savedText:F.savedText, cur:F.cur, markHash:F.markHash, dirty:F.dirty }; }
function vwRestoreSnap(kind, s){ const F = VW[kind]; Object.assign(F, s); vwReeval(kind); }
function vwMsg(kind, text){ ui.vwMsg = text ? { kind, text } : null; paintVwMsg(); }
function paintVwMsg(){ const m = $('#vwMsg'); if(!m) return; m.replaceChildren(); m.hidden = !ui.vwMsg; if(ui.vwMsg) m.append(note(ui.vwMsg.kind === 'err' ? 'warn err' : 'warn', 'warn', ui.vwMsg.text)); }

async function vwFindFile(dir, file){ const r = await vwFindLoc(dir, file); return r ? r.hd : null; }
// carpeta de la instalacion que contiene el archivo (Config\View, o la propia carpeta elegida si es esa) y su handle
async function vwFindLoc(dir, file){
  for(const path of [['Config', 'View'], ['View'], []]){
    try{ let d = dir; for(const p of path) d = await d.getDirectoryHandle(p); return { dir:d, hd:await d.getFileHandle(file) }; }catch(e){}
  }
  return null;
}
const VW_BAK = '.c6d_original';
let vwDest = (() => { try{ return localStorage.getItem('c6d_vwDest') === 'inst' ? 'inst' : 'saved'; }catch(e){ return 'saved'; } })();
function vwSetDest(d){ vwDest = d === 'inst' ? 'inst' : 'saved'; try{ localStorage.setItem('c6d_vwDest', vwDest); }catch(e){} renderHeader(); renderMain(); }
async function vwSavedDir(create){ if(!cfgDir) return null; try{ return await cfgDir.getDirectoryHandle('View', { create:!!create }); }catch(e){ return null; } }
async function vwLoad(force){
  if(!force && vwAnyDirty()){ vwRenderAll(); return; }
  const repl = [];
  for(const kind of Object.keys(VW_FILES)){
    const file = VW_FILES[kind]; let b = null, s = null, bak = null;
    if(instDir){
      try{
        const loc = await vwFindLoc(instDir, file);
        if(loc){
          b = await (await loc.hd.getFile()).text();
          try{ bak = await (await (await loc.dir.getFileHandle(file + VW_BAK)).getFile()).text(); }catch(e){}
        }
      }catch(e){}
    }
    // hay respaldo pero el archivo de la instalacion ya no lleva la marca del configurador: una actualizacion o reparacion de DCS
    // lo ha sustituido. El original nuevo es el de la instalacion (el respaldo viejo se reemplaza al volver a guardar ahi).
    let replaced = bak != null && b != null && !VW_MARK.test(b);
    if(replaced){ bak = null; repl.push(file); }
    VW[kind].instText = b; VW[kind].instMod = bak != null;
    if(bak != null) b = bak;              // el original de verdad es el respaldo: el archivo de la instalacion ya lo cambiaste tu
    const sd = await vwSavedDir(false);
    if(sd){ try{ s = await (await (await sd.getFileHandle(file)).getFile()).text(); }catch(e){} }
    vwApply(kind, b, s);
  }
  ui.vwNote = null;
  vwRenderAll();
  if(repl.length) vwMsg('warn', 'DCS has replaced ' + repl.join(' and ') + ' in the installation (update or repair): your installation changes are lost. Apply them again and save.');
}
async function vwConnectInst(){
  if(!window.showDirectoryPicker){ vwMsg('warn', 'This browser does not allow folder access. Use Chrome or Edge.'); return; }
  try{
    let dir = null;
    if(instNeedsPerm){ const s = await idbGet('dcsdir'); if(s && await s.requestPermission({ mode:'read' }) === 'granted') dir = s; }
    if(!dir) dir = await window.showDirectoryPicker({ id:'dcs-install', mode:'read', startIn:'documents' });
    instDir = dir; instNeedsPerm = false; await idbSet('dcsdir', dir);
    vwMsg('', ''); await vwLoad(true);
    if(!VW.View.base) vwMsg('err', 'Cannot find Config\\View\\View.lua inside «' + dir.name + '». Choose the main DCS folder (the one containing «Config» and «bin»).');
  }catch(e){ if(e.name !== 'AbortError') vwMsg('err', 'Could not connect the folder: ' + e.message); }
}
async function vwRestore(){
  if(!window.showDirectoryPicker) return;
  const s = await idbGet('dcsdir'); if(!s) return;
  try{
    const perm = await s.queryPermission({ mode:'read' });
    if(perm === 'granted'){ instDir = s; await vwLoad(); } else { instNeedsPerm = true; vwRenderAll(); }
  }catch(e){ instNeedsPerm = true; vwRenderAll(); }
}
async function vwWriteCopy(kind, text){
  const sd = await vwSavedDir(true); if(!sd) throw new Error('could not create Config\\View');
  const w = await (await sd.getFileHandle(VW_FILES[kind], { create:true })).createWritable(); await w.write(text); await w.close();
}
// Escribir en la instalacion: hace falta permiso de escritura en esa carpeta (se pide al pulsar). Antes de la primera escritura
// se guarda el original como <archivo>.c6d_original; si lo que queda es igual al original, se restaura y se borra el respaldo.
async function vwInstWritable(){
  if(!instDir){ vwMsg('err', 'Connect the DCS installation folder first («Connect DCS installation» button).'); return null; }
  try{
    if(await instDir.queryPermission({ mode:'readwrite' }) !== 'granted' && await instDir.requestPermission({ mode:'readwrite' }) !== 'granted'){
      vwMsg('err', 'No write permission on the installation folder. Press again and accept «Edit files».'); return null;
    }
  }catch(e){ vwMsg('err', 'Could not request write permission: ' + e.message); return null; }
  return instDir;
}
async function vwWriteHandle(hd, text){ const w = await hd.createWritable(); await w.write(text); await w.close(); }
async function vwSaveInst(kind){
  const F = VW[kind], file = VW_FILES[kind]; if(F.cur == null) return;
  if(!F.base){ vwMsg('err', 'Cannot find the original ' + file + ' in the installation (Config\\View\\' + file + '): cannot save there.'); return; }
  if(!await vwInstWritable()) return;
  if(!vwChangeList(kind).length && !vwCustom(kind).length && !hdChanges(kind).length){
    if(F.instMod) return vwRestoreInst(kind, 'No differences from the original: the installation original has been restored');
    toast('No changes from the original: nothing to save'); return;
  }
  try{
    const loc = await vwFindLoc(instDir, file); if(!loc) throw new Error('cannot find Config\\View\\' + file);
    if(!F.instMod){                                  // primera escritura: respaldo del original
      await vwWriteHandle(await loc.dir.getFileHandle(file + VW_BAK, { create:true }), F.baseText);
      F.instMod = true;
    }
    const text = vwOutText(kind, true);
    await vwWriteHandle(loc.hd, text);
    F.instText = text; F.dirty = false; vwMsg('', '');
    vwRenderAll();
    toast('Saved to the installation: ' + instDir.name + '\\Config\\View\\' + file + ' (original in ' + file + VW_BAK + ')');
    if(F.savedText != null) vwMsg('warn', 'You also have a copy in Saved Games\\DCS\\Config\\View\\' + file + ': while it exists, DCS uses that one and not the installation one. Delete it with «Delete my Saved Games copy».');
  }catch(e){ vwMsg('err', 'Could not save to the installation: ' + e.message + '. If DCS is in «Program Files», Windows does not allow writing there without administrator rights: save to Saved Games.'); }
}
async function vwRestoreInst(kind, msg){
  const F = VW[kind], file = VW_FILES[kind]; if(!F.instMod) return;
  if(!await vwInstWritable()) return;
  try{
    const loc = await vwFindLoc(instDir, file); if(!loc) throw new Error('cannot find Config\\View\\' + file);
    const orig = await (await (await loc.dir.getFileHandle(file + VW_BAK)).getFile()).text();
    await vwWriteHandle(loc.hd, orig);
    await loc.dir.removeEntry(file + VW_BAK);
    F.instText = orig; F.instMod = false;
    vwApply(kind, orig, F.savedText); vwRenderAll();
    toast(msg || ('Restored the original ' + file + ' from the installation'));
  }catch(e){ vwMsg('err', 'Could not restore the original: ' + e.message); }
}
async function vwSave(kind){
  if(vwDest === 'inst') return vwSaveInst(kind);
  const F = VW[kind], file = VW_FILES[kind]; if(F.cur == null) return;
  if(!cfgDir){ vwMsg('err', 'Connect the Saved Games Config folder first («Connect Config folder» button).'); return; }
  if(F.base && !vwChangeList(kind).length && !vwCustom(kind).length && !hdChanges(kind).length){
    if(F.savedText != null) return vwDelCopy(kind, 'No differences from the original: the copy is no longer needed and has been deleted (DCS will use the original)');
    toast('No changes from the original: nothing to save'); return;
  }
  try{
    const text = vwOutText(kind);
    await vwWriteCopy(kind, text);
    F.savedText = text; F.dirty = false; vwMsg('', ''); vwRenderAll();
    toast('Saved to Saved Games\\DCS\\Config\\View\\' + file);
  }catch(e){ vwMsg('err', 'Could not save: ' + e.message + '. Use «Download» and copy the file to Saved Games\\DCS\\Config\\View\\.'); }
}
async function vwDelCopy(kind, msg){
  const F = VW[kind], file = VW_FILES[kind];
  const before = vwSnap(kind);
  try{
    const sd = await vwSavedDir(false); if(sd) await sd.removeEntry(file);
    vwApply(kind, F.baseText, null); vwRenderAll();
    toast(msg || 'Copy deleted: DCS will use the installation original', { label:'Undo', fn: async () => {
      try{ if(before.savedText != null) await vwWriteCopy(kind, before.savedText); vwRestoreSnap(kind, before); vwRenderAll(); }catch(e){ vwMsg('err', 'Could not restore the copy: ' + e.message); }
    } });
  }catch(e){ vwMsg('err', 'Could not delete: ' + e.message); }
}
function vwDownload(kind){
  triggerDownload(vwOutText(kind), VW_FILES[kind]);
  toast('Copy downloaded. Copy it to Saved Games\\DCS\\Config\\View\\');
}
function vwUndoable(kind, fn){
  const before = vwSnap(kind), n0 = ui.vwNote;
  const msg = fn(); vwRenderAll();
  toast(msg, { label:'Undo', fn: () => { vwRestoreSnap(kind, before); ui.vwNote = n0; vwRenderAll(); } });
}
function vwRebuild(){
  const kind = vwKind, F = VW[kind]; if(!F.base || !F.a) return;
  vwUndoable(kind, () => {
    const r = vwRebuildText(kind);
    F.cur = r.text; F.markHash = null; vwReeval(kind); F.dirty = true;
    ui.vwNote = r.lost.length ? { kind, text:'Discarded when rebuilding (no longer in the original): ' + r.lost.join(', ') + '.' } : null;
    return 'Rebuilt from the current original: ' + r.kept.length + ' of your values kept' + (r.funcs.length ? ' and your functions (' + r.funcs.join(', ') + ')' : '') + '. Not saved yet.';
  });
}
function vwDiscard(){ const kind = vwKind, F = VW[kind]; if(F.cur == null) return; vwUndoable(kind, () => { vwApply(kind, F.baseText, F.savedText); ui.vwNote = null; return 'Unsaved changes to ' + VW_FILES[kind] + ' discarded'; }); }
function vwRestoreAllToOrig(){ const kind = vwKind, F = VW[kind]; if(!F.base) return; vwUndoable(kind, () => { F.cur = F.baseText; F.markHash = null; vwReeval(kind); F.dirty = true; ui.vwNote = null; return 'All values back to the original (not saved yet)'; }); }
/* =====================================================================
   Pestaña View.lua / Server.lua de DCS
   ===================================================================== */
const VW_GDESC = {
  cockpit:'Head movement with the mouse and keyboard in the cockpit.',
  ext:'External views (F2, F3, F4…): zoom, accelerations and field of view.',
  free:'Free camera (F11): speeds and WASDEQ keys.',
  fluc:'Camera shake per view type.',
  srv:'Which views the server allows and their limits.',
  other:'No description, as they come in the file.'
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
  const instTxt = !hasFS ? 'This browser does not allow folder access. Use Chrome or Edge.' : instNeedsPerm ? 'Folder remembered: press «Reconnect» and accept the permission.' : !instDir ? 'Choose the DCS folder (e.g. M:\\Games\\DCS World). It is only read, unless you save to the installation.' : instDir.name + ' · ' + file + ': ' + (!F.base ? 'NOT found (looking for Config\\View\\' + file + ')' : F.instMod ? 'modified by you (original saved as ' + file + '.c6d_original)' : 'original');
  const cfgTxt = !cfgDir ? 'The same Saved Games\\DCS\\Config folder the profiles use.' : cfgDir.name + '\\View\\' + file + ': ' + (F.savedText != null ? 'you have a copy' : 'no copy (DCS uses the original)');
  return h('div', { class:'connbar' },
    h('div', { class:'conn' }, h('button', { type:'button', class:'btn cfg' + (instDir ? '' : ' primary'), id:'vwInstBtn', 'aria-pressed':String(!!instDir && !instNeedsPerm), onclick:vwConnectInst }, svg('folder'),
      instNeedsPerm ? 'Reconnect installation (permission)…' : instDir ? 'Change installation folder…' : 'Connect DCS installation…'), h('p', { class:'hint', id:'vwInstInfo' }, instTxt)),
    h('div', { class:'conn' }, h('button', { type:'button', class:'btn cfg' + (cfgDir ? '' : ' primary'), id:'vwCfgBtn', 'aria-pressed':String(!!cfgDir), onclick: () => pfConnect() }, svg('folder'),
      cfgDir ? 'Change Config folder…' : 'Connect Config folder…'), h('p', { class:'hint', id:'vwCfgInfo' }, cfgTxt)));
}
function renderDcs(){
  const kind = vwKind, F = VW[kind], file = VW_FILES[kind];
  const seg = h('div', { class:'seg', id:'vwSeg', role:'group', 'aria-label':'File to edit' },
    Object.keys(VW_FILES).map(k => h('button', { type:'button', 'data-k':k, 'aria-pressed':String(k === kind), onclick: () => { vwKind = k; ui.q = ''; renderMain(); } }, '')));
  const facts = h('div', { class:'facts', id:'facts' });
  const lock = vwDest === 'inst'
    ? note('warn', 'warn', h('b', {}, 'Written to the DCS installation file. '), 'Before the first write the original is saved as ' + file + '.c6d_original, next to the file, and «Restore installation original» goes back to it. A DCS update or repair overwrites it (you will have to save again) and servers with integrity check might reject the changed file. If there is a copy in Saved Games, DCS uses that one instead.')
    : note('', 'lock', h('b', {}, 'The installation file is not modified. '), 'A full copy is saved in Saved Games and DCS uses it instead of the original after restarting; to go back to the original just delete your copy. If you prefer to change the installation file itself, choose «Save to: DCS installation».');
  const dest = h('div', { class:'findrow' }, h('span', { class:'hint' }, 'Save to:'),
    h('div', { class:'seg', id:'vwDest', role:'group', 'aria-label':'Where to save' },
      h('button', { type:'button', 'aria-pressed':String(vwDest === 'saved'), onclick: () => vwSetDest('saved') }, 'Saved Games (recommended)'),
      h('button', { type:'button', 'aria-pressed':String(vwDest === 'inst'), onclick: () => vwSetDest('inst') }, 'DCS installation')));
  const find = h('div', { class:'find' }, svg('search'), h('input', { type:'text', id:'q', 'aria-label':'Search parameter', placeholder:'Search parameter, for example «zoom» or «shake»', value:ui.q, autocomplete:'off' }));
  $('input', find).addEventListener('input', e => { ui.q = e.target.value; applyFilter(); });
  const noRes = h('p', { class:'empty', id:'nores', hidden:true });
  const host = h('div', { id:'vwGroups' });
  const cards = [];
  if(!F.a){
    host.append(note('warn', 'info', h('b', {}, 'No file. '), 'Connect the DCS installation folder (to read the original) and/or the Saved Games Config folder (if you already have a copy).'));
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
        cnt.hidden = !mod; cnt.textContent = mod + (mod === 1 ? ' modified' : ' modified');
      });
      host.append(acc.el); cards.push(acc);
    }
  }
  const tools = h('div', { class:'tools inline' },
    h('button', { type:'button', class:'btn sm', onclick: () => dgroups.forEach(a => a.setOpen(true)) }, 'Expand all'),
    h('button', { type:'button', class:'btn sm', onclick: () => dgroups.forEach(a => a.setOpen(false)) }, 'Collapse all'));
  const prev = h('details', { class:'prev', id:'vwPrevD' }, h('summary', {}, 'Show the resulting file'),
    h('div', { class:'mfd' }, h('div', { class:'mfd-h' }, h('span', {}, file), h('small', { id:'vwPrevSub' }, '')), h('pre', { class:'codebox', id:'vwPreview', tabindex:'0', 'aria-label':'Resulting file' })));
  prev.addEventListener('toggle', () => { if(prev.open) paintVwPreview(); });
  const btns = h('div', { class:'btnrow' },
    h('button', { type:'button', class:'btn primary', id:'vwSave2', onclick: () => vwSave(vwKind) }, svg('save'), 'Save ' + file + (vwDest === 'inst' ? ' in the installation' : ' in Saved Games')),
    h('button', { type:'button', class:'btn', id:'vwDownload2', onclick: () => vwDownload(vwKind) }, svg('down'), 'Download'),
    h('button', { type:'button', class:'btn', id:'vwDiscard', onclick:vwDiscard }, 'Discard changes'),
    h('button', { type:'button', class:'btn', id:'vwRestoreAll', onclick:vwRestoreAllToOrig }, 'All to original'),
    h('button', { type:'button', class:'btn danger', id:'vwDelCopy', onclick: () => vwDelCopy(vwKind) }, 'Delete my Saved Games copy'),
    h('button', { type:'button', class:'btn danger', id:'vwRestInst', onclick: () => vwRestoreInst(vwKind) }, 'Restore installation original'));
  return [
    h('section', { class:'sec', id:'sec-conexion', 'aria-labelledby':'h-conexion' }, h('div', { class:'sec-h' }, h('h2', { id:'h-conexion' }, 'File'),
      h('p', {}, 'DCS loads Config\\View\\View.lua and Server.lua from the installation; if there is a full copy in Saved Games\\DCS\\Config\\View, it uses that one instead.')),
      h('div', { id:'vwMsg', role:'alert', hidden:true }), vwConnBlock(kind), seg, dest, facts, h('div', { id:'vwDrift' }), lock),
    h('section', { class:'sec', id:'sec-parametros', 'aria-labelledby':'h-parametros' }, h('div', { class:'sec-h' }, h('h2', { id:'h-parametros' }, 'Parameters'),
      h('p', {}, kind === 'View' ? 'How the camera moves and looks in DCS.' : 'Which views the server allows (in multiplayer the server decides).')),
      h('div', { class:'findrow' }, find, F.a ? tools : null), noRes, host),
    kind === 'Server' ? hdSection() : null,
    h('section', { class:'sec', id:'sec-cambios', 'aria-labelledby':'h-cambios' }, h('div', { class:'sec-h' }, h('h2', { id:'h-cambios' }, 'Changes from the original'),
      h('p', {}, 'What differs from the installation. Changes to View.lua and Server.lua belong to the game, not the mod, and apply when DCS restarts.')),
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
  const nr = $('#nores'); if(nr){ nr.hidden = any || !dgroups.length; nr.textContent = 'No parameter matches «' + ui.q + '». Try another term.'; }
}

/* avisos de deriva */
function vwRenderDrift(){
  const host = $('#vwDrift'); if(!host) return;
  host.replaceChildren();
  const kind = vwKind, d = vwDrift(kind); if(!d) return;
  const lst = a => a.slice(0, 8).join(', ') + (a.length > 8 ? ' … (+' + (a.length - 8) + ')' : '');
  const box = (cls, icon, ...kids) => host.append(note(cls, icon, ...kids));
  if(d.stale || d.missing.length){
    box('warn', 'warn', h('b', {}, 'Your copy is out of date with the original. '),
      d.stale ? 'DCS has changed ' + VW_FILES[kind] + ' since you saved your copy. ' : '',
      d.missing.length ? 'Your copy is missing ' + d.missing.length + ' parameters of the original: ' + lst(d.missing) + '. ' : '',
      d.extra.length ? 'And it has others that no longer exist in the original: ' + lst(d.extra) + '. ' : '',
      'While your copy exists, DCS ignores what is new in the original. ',
      h('div', { class:'btnrow', style:'margin-top:8px' }, h('button', { type:'button', class:'btn', onclick:vwRebuild }, 'Rebuild from the original keeping my values')));
  } else if(d.extra.length) box('warn', 'warn', 'Your copy has parameters that do not exist in the original: ' + lst(d.extra) + '.');
  if(d.custom.length) box('', 'info', 'Your copy includes custom functions (' + d.custom.join(', ') + '): they are not edited here, but they are kept when saving and rebuilding.');
  if(ui.vwNote && ui.vwNote.kind === kind && ui.vwNote.text) box('warn', 'warn', ui.vwNote.text);
}
function paintVwPreview(){
  const pre = $('#vwPreview'); if(!pre) return;
  const kind = vwKind, F = VW[kind];
  if(F.cur == null){ pre.textContent = ''; return; }
  const out = vwOutText(kind).split(/\r?\n/), baseSet = new Set(F.baseText != null ? F.baseText.split(/\r?\n/) : []);
  const hasBase = F.baseText != null;
  pre.innerHTML = out.map((l, i) => '<span class="l' + (hasBase && i > 0 && !baseSet.has(l) ? ' diff' : '') + '">' + (hl(l) || ' ') + '</span>').join('');
  const sub = $('#vwPrevSub'); if(sub) sub.textContent = hasBase ? 'lines different from the original highlighted' : 'no original to compare';
}
function updateDcsMeta(){
  if(ui.tab !== 'view') return;
  const kind = vwKind, F = VW[kind], file = VW_FILES[kind];
  for(const b of $$('#vwSeg button')){ const k = b.dataset.k; b.setAttribute('aria-pressed', String(k === kind)); b.textContent = VW_FILES[k] + (VW[k].dirty ? ' ●' : ''); }
  const ch = vwChangeList(kind), cu = vwCustom(kind), hc = hdChanges(kind), n = ch.length + cu.length + hc.length;
  const f = $('#facts');
  if(f) f.replaceChildren(
    h('div', { class:'fact' }, h('b', {}, !F.base ? (instDir ? 'Not found' : 'Not read') : F.instMod ? 'Modified' : 'Original'), h('span', {}, F.base ? 'Installation file' : 'Connect the installation')),
    h('div', { class:'fact' }, h('b', {}, !cfgDir ? 'Unknown' : F.savedText != null ? 'Exists' : 'Does not exist'), h('span', {}, cfgDir ? 'Copy in Saved Games' : 'Connect the Config folder')),
    h('div', { class:'fact' }, h('b', {}, F.cur == null ? '–' : n), h('span', {}, n === 1 ? 'Change from the original' : 'Changes from the original')));
  const L = $('#vwChanges');
  if(L){
    const cat = VW_CAT[kind];
    const rows = [];
    if(F.cur == null) rows.push(h('p', { class:'empty' }, 'Connect the folders to load ' + file + '.'));
    else {
      if(!F.base) rows.push(h('p', { class:'empty' }, 'Without the original it cannot compare or restore.'));
      else if(!n) rows.push(h('p', { class:'empty' }, 'No changes from the original.'));
      for(const c of ch){
        const m = cat[c.name], it = F.a.last.get(c.name), bi = F.base && F.base.last.get(c.name);
        const canRev = bi && it && bi.expr !== it.expr;
        rows.push(h('div', { class:'chg' },
          h('div', {}, h('b', {}, m ? m[1] : c.name), m ? h('code', {}, c.name) : null),
          h('div', { class:'vals' }, h('s', {}, fshow(c.from)), ' → ', h('b', {}, fshow(c.to))),
          canRev ? h('button', { type:'button', class:'btn sm', 'aria-label':'Back to the original: ' + (m ? m[1] : c.name), onclick: () => vwSet(kind, c.name, bi.expr) }, 'Back to the original')
                 : h('span', { class:'hint' }, 'calculated')));
      }
      for(const c of hc) rows.push(h('div', { class:'chg' }, h('div', {}, h('b', {}, 'Head limits'), h('code', {}, c.name)),
        h('div', { class:'vals' }, c.added ? 'block added' : 'changed', c.lim ? ' · x ' + c.lim.x.map(hdF).join('/') + ' and ' + c.lim.y.map(hdF).join('/') + ' z ' + c.lim.z.map(hdF).join('/') : ''),
        h('button', { type:'button', class:'btn sm', onclick: () => hdRevert(c.name) }, c.added ? 'Remove' : 'Back to the original')));
      for(const fn of cu) rows.push(h('div', { class:'chg' }, h('div', {}, h('b', {}, 'Custom function'), h('code', {}, fn + '()')), h('div', { class:'vals' }, 'kept'), h('span', {})));
    }
    const other = kind === 'View' ? 'Server' : 'View';
    if(VW[other].dirty) rows.push(h('p', { class:'hint' }, VW_FILES[other] + ' also has unsaved changes. ', h('button', { type:'button', class:'lnk', onclick: () => { vwKind = other; ui.q = ''; renderMain(); } }, 'Go to ' + VW_FILES[other])));
    L.replaceChildren(...rows);
  }
  const none = F.cur == null;
  const dis = (id, v) => { const b = $('#' + id); if(b) b.disabled = v; };
  dis('vwSave2', none); dis('vwDownload2', none); dis('vwDiscard', none || !F.dirty); dis('vwRestoreAll', none || !F.base); dis('vwDelCopy', none || F.savedText == null); dis('vwRestInst', !F.instMod);
  vwRenderDrift(); paintVwMsg();
  const pd = $('#vwPrevD'); if(pd && pd.open) paintVwPreview();
}
function vwRenderAll(){ if(ui.tab === 'view') renderMain(); else derived(); }
/* =====================================================================
   Pestaña View.lua / Server.lua → «Límites de la cabeza en cabina» (v0.20.0)
   DCS limita la cabeza en la cabina (TrackIR y el modo cabina del mod) a los limits_6DOF de cada avión. Se amplían con un bloque
   ViewSettings["<nombre interno>"] = { Cockpit = { [1] = { … limits_6DOF = {x = {..}, y = {..}, z = {..}, roll = ..} } }, … }
   en Server.lua (copia de Saved Games o la instalación), copiado del Views.lua del avión (Mods\aircraft\<carpeta>\Views.lua) con el
   nombre interno de su entry.lua (make_flyable("…")). Probado el 12-11 con el F/A-18C (FA-18C_hornet), en Saved Games y en la
   instalación. Hay que reiniciar DCS entero.
   ===================================================================== */
let hdMods = null, hdModsErr = '', hdBusy = false, hdPick = null;
/* v0.23.0: cabinas medidas por el modo cabina del mod (Saved Games\DCS\Config\Camera6DOF_Cabinas.lua; las escribe el mod) */
let hdCab = undefined, hdCabErr = '';
const HD_CABFILE = 'Camera6DOF_Cabinas.lua';
const HD_SIDES = { x:['atras', 'delante'], y:['abajo', 'arriba'], z:['derecha', 'izquierda'] };
async function hdCabLoad(){
  hdCab = null; hdCabErr = '';
  try{
    const t = await (await (await cfgDir.getFileHandle(HD_CABFILE)).getFile()).text();
    const d = parseLua(t);
    hdCab = (d && typeof d === 'object') ? d : {};
  }catch(e){ hdCab = {}; if(e && e.name !== 'NotFoundError') hdCabErr = 'No se pudo leer ' + HD_CABFILE + ': ' + e.message; }
  renderMain();
}
function hdCabOf(name){ const c = hdCab && hdCab[name]; return c && typeof c === 'object' ? c : null; }
/* lo medido de un lado (o null) */
function hdMeas(c, k, i){ const t = c && c.topes; const v = t && t[HD_SIDES[k][i]]; return typeof v === 'number' && Number.isFinite(v) ? v : null; }
function hdMeasText(c){
  const parts = [];
  for(const [k] of HD_AX) for(const i of [0, 1]){ const v = hdMeas(c, k, i); parts.push(HD_SIDES[k][i].replace('atras', 'back') + ' ' + (v == null ? '—' : hdF(v))); }
  return parts.join(' · ');
}
/* añade a Server.lua el bloque de un avión medido con la copia de su Views.lua que guardó el mod */
function hdAddMeasured(name){
  const c = hdCabOf(name); if(!c || !c.views) return;
  const r = hdFromViews(c.views);
  if(r.err){ toast('Cannot add ' + name + ': ' + r.err); return; }
  const F = VW.Server; if(F.cur == null){ toast('Load Server.lua first (connect the DCS installation)'); return; }
  vwUndoable('Server', () => {
    F.cur = hdAddBlock(F.cur, name, r.table);
    if(!r.lim) F.cur = hdSetLimits(F.cur, name, hdDefault(F.cur));
    vwReeval('Server'); F.dirty = true;
    return 'Added ' + name + ' a Server.lua: cambia su caja abajo (falta guardar y reiniciar DCS)';
  });
}
const HD_AX = [['x', 'Forward / back (x)', 'min = back, max = forward'], ['and', 'Abajo / arriba (y)', 'min = down, max = up'], ['z', 'Izquierda / derecha (z)', 'min and max = each side']];

/* ---------- texto ---------- */
/* fin (índice tras la llave de cierre) de la tabla que empieza en la llave abierta de la posición i del texto enmascarado */
function hdClose(mk, i){
  let d = 0;
  for(let k = i; k < mk.length; k++){ const c = mk[k]; if(c === '{') d++; else if(c === '}'){ d--; if(!d) return k + 1; } }
  return -1;
}
/* bloques ViewSettings["NOMBRE"] = … del texto: { name, start, end, text, editable, lim } (lim = null si no tiene limits_6DOF) */
function hdBlocks(src){
  if(src == null) return [];
  const mk = maskLua(src), out = [];
  const re = /^ViewSettings\s*\[\s*"([^"\r\n]*)"\s*\]\s*=[ \t]*/gm; let m;
  while((m = re.exec(mk))){
    const name = src.slice(m.index, m.index + m[0].length).match(/"([^"]*)"/)[1];
    const rhs = m.index + m[0].length;
    let end = -1, editable = false;
    const ob = mk.indexOf('{', rhs);
    const lineEnd = (() => { const e = mk.indexOf('\n', rhs); return e < 0 ? mk.length : e; })();
    if(ob >= 0 && (ob === rhs || /^[\w.]*\s*\(\s*$/.test(mk.slice(rhs, ob)))){ end = hdClose(mk, ob); if(end > 0 && mk[end] === ')') end++; editable = end > 0; }
    if(end < 0) end = lineEnd;
    const text = src.slice(m.index, end);
    out.push({ name, start:m.index, end, text, editable, lim:editable ? hdLimits(text) : null });
  }
  return out;
}
function hdNum(s){ const v = Number(String(s).trim()); return Number.isFinite(v) ? v : null; }
/* limits_6DOF de un bloque: { x:[a,b], y:[a,b], z:[a,b], roll, s, e } (s / e = posición de la tabla dentro del bloque) */
function hdLimits(text){
  const mk = maskLua(text);
  const i = mk.search(/\blimits_6DOF\s*=\s*\{/); if(i < 0) return null;
  const s = mk.indexOf('{', i), e = hdClose(mk, s); if(e < 0) return null;
  const body = text.slice(s, e), r = { s, e };
  for(const [k] of HD_AX){
    const mm = body.match(new RegExp('\\b' + k + '\\s*=\\s*\\{\\s*([-+.\\deE]+)\\s*,\\s*([-+.\\deE]+)\\s*\\}'));
    const a = mm && hdNum(mm[1]), b = mm && hdNum(mm[2]);
    if(a == null || b == null) return null;
    r[k] = [a, b];
  }
  const ro = body.match(/\broll\s*=\s*([-+.\deE]+)/); r.roll = ro ? hdNum(ro[1]) : null;
  return r;
}
const hdF = v => String(+(+v).toFixed(3));
function hdLimText(l){ return '{x = {' + hdF(l.x[0]) + ', ' + hdF(l.x[1]) + '}, y = {' + hdF(l.y[0]) + ', ' + hdF(l.y[1]) + '}, z = {' + hdF(l.z[0]) + ', ' + hdF(l.z[1]) + '}' + (l.roll != null ? ', roll = ' + hdF(l.roll) : '') + '}'; }
/* cambia los límites del bloque NOMBRE en el texto (o los añade a la primera plaza de la cabina si el bloque no los tiene) */
function hdSetLimits(src, name, l){
  const b = hdBlocks(src).find(x => x.name === name); if(!b || !b.editable) return src;
  let t = b.text;
  if(b.lim){ t = t.slice(0, b.lim.s) + hdLimText(l) + t.slice(b.lim.e); }
  else {
    const mk = maskLua(t), c = mk.search(/\bCockpit\s*=\s*\{/); if(c < 0) return src;
    const j = mk.indexOf('{', mk.indexOf('{', c) + 1); if(j < 0) return src;
    t = t.slice(0, j + 1) + 'limits_6DOF = ' + hdLimText(l) + ', ' + t.slice(j + 1);
  }
  return src.slice(0, b.start) + t + src.slice(b.end);
}
/* tabla ViewSettings = { … } de un Views.lua (texto, o null si no está o usa funciones del archivo, como el Mi-24P) */
function hdFromViews(views){
  const mk = maskLua(views), m = /^ViewSettings\s*=\s*/m.exec(mk); if(!m) return { err:'no tiene «ViewSettings = {…}»' };
  const s = mk.indexOf('{', m.index + m[0].length); if(s < 0 || mk.slice(m.index + m[0].length, s).trim()) return { err:'su ViewSettings no es una tabla escrita en el archivo' };
  const e = hdClose(mk, s); if(e < 0) return { err:'ViewSettings sin cerrar' };
  const body = mk.slice(s, e);
  const calls = [...body.matchAll(/\b([A-Za-z_]\w*)\s*\(/g)].map(x => x[1]);
  if(calls.length) return { err:'su ViewSettings usa funciones del propio archivo (' + [...new Set(calls)].slice(0, 3).join(', ') + '): no se puede copiar a Server.lua (pasa con el Mi-24P)' };
  return { table:views.slice(s, e), lim:hdLimits(views.slice(s, e)) };
}
/* nombres internos de un entry.lua: make_flyable("NOMBRE", …) */
function hdNames(entry){ return [...new Set([...String(entry || '').matchAll(/make_flyable\s*\(\s*['"]([^'"]+)['"]/g)].map(x => x[1]))]; }
/* añade (o sustituye) el bloque del avión al final del texto */
function hdAddBlock(src, name, table){
  const eol = src.includes('\r\n') ? '\r\n' : '\n';
  const ex = hdBlocks(src).find(x => x.name === name);
  const blk = 'ViewSettings["' + name + '"] = ' + table.replace(/\r?\n/g, eol);
  if(ex) return src.slice(0, ex.start) + blk + src.slice(ex.end);
  return src.replace(/\s*$/, '') + eol + eol + '-- [Camera6DOF] limites de la cabeza en cabina (copiado de su Views.lua)' + eol + blk + eol;
}
/* bloques añadidos o cambiados respecto al original */
function hdChanges(kind){
  if(kind !== 'Server') return [];
  const F = VW[kind]; if(F.cur == null) return [];
  const base = new Map(hdBlocks(F.baseText).map(b => [b.name, b.text]));
  return hdBlocks(F.cur).filter(b => base.get(b.name) !== b.text).map(b => ({ name:b.name, added:!base.has(b.name), lim:b.lim, baseLim:base.has(b.name) ? hdLimits(base.get(b.name)) : null }));
}
/* al reconstruir desde el original: conserva los bloques tuyos */
function hdCarry(t, cur, baseText){
  const base = new Map(hdBlocks(baseText).map(b => [b.name, b.text]));
  for(const b of hdBlocks(cur)){
    if(base.get(b.name) === b.text) continue;
    const inT = hdBlocks(t).find(x => x.name === b.name);
    if(inT) t = t.slice(0, inT.start) + b.text + t.slice(inT.end);
    else { const eol = t.includes('\r\n') ? '\r\n' : '\n'; t = t.replace(/\s*$/, '') + eol + eol + b.text + eol; }
  }
  return t;
}
function hdSetText(t){ const F = VW.Server; F.cur = t; vwReeval('Server'); F.dirty = true; renderMain(); }
function hdRevert(name){
  const F = VW.Server, b = hdBlocks(F.cur).find(x => x.name === name); if(!b) return;
  const o = hdBlocks(F.baseText).find(x => x.name === name);
  vwUndoable('Server', () => {
    F.cur = o ? F.cur.slice(0, b.start) + o.text + F.cur.slice(b.end) : (F.cur.slice(0, b.start).replace(/(\r?\n)?-- \[Camera6DOF\] limites[^\r\n]*\r?\n$/, '$1') + F.cur.slice(b.end).replace(/^\r?\n/, ''));
    vwReeval('Server'); F.dirty = true;
    return o ? 'Limits of ' + name + ' al original (falta guardar)' : 'Bloque de ' + name + ' quitado (falta guardar)';
  });
}

/* ---------- aviones de la instalación ---------- */
async function hdScan(){
  if(hdBusy) return; hdBusy = true; hdModsErr = '';
  const list = [];
  try{
    const ac = await (await instDir.getDirectoryHandle('Mods')).getDirectoryHandle('aircraft');
    for await (const [name, hd] of ac.entries()){
      if(hd.kind !== 'directory') continue;
      try{ await hd.getFileHandle('Views.lua'); list.push({ folder:name, dir:hd }); }catch(e){}
    }
    list.sort((a, b) => a.folder.localeCompare(b.folder));
  }catch(e){ hdModsErr = 'I can\'t find Mods\\aircraft in the installation folder.'; }
  hdMods = list; hdBusy = false; renderMain();
}
async function hdLoadFolder(folder){
  const it = (hdMods || []).find(x => x.folder === folder); if(!it) return;
  hdPick = { folder, err:'', names:[], name:'', table:null, lim:null, src:'Mods\\aircraft\\' + folder };
  try{
    const views = await (await (await it.dir.getFileHandle('Views.lua')).getFile()).text();
    let entry = ''; try{ entry = await (await (await it.dir.getFileHandle('entry.lua')).getFile()).text(); }catch(e){}
    hdPickFrom(views, entry);
  }catch(e){ hdPick.err = 'No se pudo leer: ' + e.message; }
  renderMain();
}
function hdPickFrom(views, entry){
  const r = hdFromViews(views);
  if(r.err){ hdPick.err = 'This aircraft can\'t be added: ' + r.err + '.'; return; }
  hdPick.table = r.table; hdPick.lim = r.lim;
  hdPick.names = hdNames(entry); hdPick.name = hdPick.names[0] || '';
  if(!r.lim) hdPick.err = 'Its Views.lua has no limits_6DOF: they will be added to the block.';
}
async function hdImport(files){
  let views = '', entry = '';
  for(const f of files){ const t = await f.text(); if(/entry\.lua$/i.test(f.name)) entry = t; else views = t; }
  hdPick = { folder:'', err:'', names:[], name:'', table:null, lim:null, src:'archivo importado' };
  if(!views){ hdPick.err = 'Choose the aircraft\'s Views.lua (and, if you can, its entry.lua for the name).'; renderMain(); return; }
  hdPickFrom(views, entry); renderMain();
}
function hdAdd(){
  const p = hdPick; if(!p || !p.table) return;
  const name = String(p.name || '').trim();
  if(!name){ toast('Type the aircraft\'s internal name (the one in make_flyable in its entry.lua)'); return; }
  const F = VW.Server; if(F.cur == null){ toast('Load Server.lua first (connect the DCS installation)'); return; }
  vwUndoable('Server', () => {
    F.cur = hdAddBlock(F.cur, name, p.table);
    if(!p.lim) F.cur = hdSetLimits(F.cur, name, hdDefault(F.cur));
    vwReeval('Server'); F.dirty = true; hdPick = null;
    return 'Added ' + name + ' a Server.lua (falta guardar y reiniciar DCS)';
  });
}

/* límites de serie de los bloques que no los llevan: los de default_fighter_player del propio Server.lua (o unos normales) */
function hdDefault(src){
  const i = src ? src.search(/function\s+default_fighter_player\b/) : -1;
  const l = i >= 0 ? hdLimits(src.slice(i, i + 2000)) : null;
  return l ? { x:l.x, y:l.y, z:l.z, roll:l.roll } : { x:[-0.05, 0.45], y:[-0.3, 0.1], z:[-0.22, 0.22], roll:90 };
}
/* ---------- pintura ---------- */
function hdBlockView(b, base){
  const F = VW.Server;
  const l = b.lim || hdDefault(F.cur);
  const set = (k, i) => v => {
    const now = hdBlocks(F.cur).find(x => x.name === b.name), cl = (now && now.lim) || l;   /* lo de ahora (otros campos ya cambiados) */
    const n = { x:cl.x.slice(), y:cl.y.slice(), z:cl.z.slice(), roll:cl.roll };
    if(i == null) n[k] = v; else n[k][i] = v;
    if(now && now.lim && hdLimText(n) === hdLimText(now.lim)) return;
    F.cur = hdSetLimits(F.cur, b.name, n); vwReeval('Server'); F.dirty = true; derived();
  };
  const bl = base && base.lim;
  const orig = (k, i) => bl ? ' (original ' + hdF(i == null ? bl[k] : bl[k][i]) + ')' : '';
  const flds = [];
  const LAB = { x:['x · back', 'x · delante'], y:['y · abajo', 'y · arriba'], z:['z · derecha', 'z · izquierda'] };
  const c = hdCabOf(b.name);
  const ml = (k, i) => { const v = hdMeas(c, k, i); return v == null ? '' : ' (measured ' + hdF(v) + ')'; };
  for(const [k] of HD_AX){
    flds.push(bmNum(LAB[k][0] + ml(k, 0), hdF(l[k][0]), 0.01, set(k, 0), { unit:'m', min:-3, max:3 }));
    flds.push(bmNum(LAB[k][1] + ml(k, 1), hdF(l[k][1]), 0.01, set(k, 1), { unit:'m', min:-3, max:3 }));
  }
  flds.push(bmNum('Roll', l.roll == null ? '' : hdF(l.roll), 1, set('roll'), { unit:'°', min:0, max:180 }));
  const changed = !base || base.text !== b.text;
  return h('div', { class:'bme hdb' },
    h('div', { class:'bme-h' }, h('span', { class:'bmn', title:'Aircraft' }, '✈'), h('b', { class:'hdname' }, b.name),
      h('span', { class:'bme-b' }, h('span', { class:'tag' + (changed ? '' : ' ok') }, !base ? 'added' : changed ? 'changed' : 'original'),
        changed ? h('button', { type:'button', class:'btn sm', onclick: () => hdRevert(b.name) }, base ? 'Back to the original' : 'Remove') : null)),
    b.lim ? null : h('p', { class:'hint bmsum' }, 'This block has no limits_6DOF: it uses the stock ones from default_fighter_player (the ones shown). If you change a value they are added to the block.'),
    h('div', { class:'bme-f hdf' }, ...flds),
 c ? h('p', { class:'hint bmsum' }, 'Measured by cockpit mode' + (c.fecha ? ' (' + c.fecha + ')' : '') + ': ' + hdMeasText(c) + '. Measured = how far the head got with the limits at that time; «—» = that side has not been measured.') : null,
    bl ? h('p', { class:'hint bmsum' }, 'Original: x ' + bl.x.map(hdF).join(' / ') + ' · y ' + bl.y.map(hdF).join(' / ') + ' · z ' + bl.z.map(hdF).join(' / ') + (bl.roll != null ? ' · roll ' + hdF(bl.roll) : '')) : null);
}
/* v0.23.0: aviones que ha medido el modo cabina y no tienen bloque en Server.lua */
function hdCabCard(n){
  const c = hdCabOf(n);
  const r = c.views ? hdFromViews(c.views) : null;
  const lim = r && !r.err ? r.lim : null;
  return h('div', { class:'bme hdb' },
    h('div', { class:'bme-h' }, h('span', { class:'bmn', title:'Aircraft' }, '✈'), h('b', { class:'hdname' }, n),
      h('span', { class:'bme-b' }, h('span', { class:'tag ok' }, 'stock'),
        r && !r.err ? h('button', { type:'button', class:'btn sm', onclick: () => hdAddMeasured(n) }, 'Change its box (add to Server.lua)') : null)),
    h('p', { class:'hint bmsum' }, 'Measured' + (c.fecha ? ' (' + c.fecha + ')' : '') + ': ' + hdMeasText(c) + '.'),
    lim ? h('p', { class:'hint bmsum' }, 'Stock limits (' + (c.carpeta || 'Views.lua') + '): x ' + lim.x.map(hdF).join(' / ') + ' · y ' + lim.y.map(hdF).join(' / ') + ' · z ' + lim.z.map(hdF).join(' / ') + (lim.roll != null ? ' · roll ' + hdF(lim.roll) : '')) : null,
    !c.views ? h('p', { class:'hint bmsum' }, 'The mod did not find its Views.lua: add it with «Add an aircraft» (below).') : (r && r.err ? h('p', { class:'hint bmsum' }, 'Its Views.lua cannot be copied: ' + r.err + '.') : null));
}
function hdCabSection(inServer){
  const kids = [h('h3', { class:'hdh' }, 'Cockpits measured by cockpit mode')];
  if(!cfgDir){ kids.push(h('p', { class:'hint' }, 'Open the Config folder (above, with the configuration) to see the cockpits the mod has measured.')); return h('div', { class:'hdadd' }, ...kids); }
  if(hdCab === undefined){ setTimeout(hdCabLoad, 0); kids.push(h('p', { class:'hint' }, 'Reading ' + HD_CABFILE + '…')); return h('div', { class:'hdadd' }, ...kids); }
  if(hdCabErr) kids.push(note('warn', 'warn', hdCabErr));
  const names = Object.keys(hdCab || {}).filter(n => hdCabOf(n)).sort((a, b) => a.localeCompare(b));
  if(!names.length){ kids.push(h('p', { class:'hint' }, 'None yet: each time you use cockpit mode in an aircraft, the mod saves its box in Config\\' + HD_CABFILE + '.')); }
  for(const n of names){
    const c = hdCabOf(n);
    if(inServer.has(n)){ kids.push(h('p', { class:'hint' }, h('b', {}, n), ': its box is above (Server.lua).')); continue; }
    kids.push(hdCabCard(n));
  }
  kids.push(h('div', { class:'btnrow' }, h('button', { type:'button', class:'btn sm', onclick: () => { hdCab = undefined; renderMain(); } }, 'Read again ' + HD_CABFILE)));
  return h('div', { class:'hdadd' }, ...kids);
}
function hdAddKids(){
  const add = [h('h3', { class:'hdh' }, 'Add an aircraft')];
  if(!instDir) add.push(h('p', { class:'hint' }, 'Connect the DCS installation to choose the aircraft from Mods\\aircraft.'));
  else if(hdMods === null){ add.push(h('p', { class:'hint' }, hdBusy ? 'Buscando aviones…' : '')); if(!hdBusy) setTimeout(hdScan, 0); }
  else if(hdModsErr) add.push(note('warn', 'warn', hdModsErr));
  else {
    const sel = h('select', { id:'hdFolder', 'aria-label':'Aircraft from the installation' }, h('option', { value:'' }, 'Choose an aircraft from Mods\\aircraft (' + hdMods.length + ')…'), ...hdMods.map(x => h('option', { value:x.folder }, x.folder)));
    if(hdPick && hdPick.folder) sel.value = hdPick.folder;
    sel.addEventListener('change', () => { if(sel.value) hdLoadFolder(sel.value); });
    add.push(h('div', { class:'profrow bmform' }, sel));
  }
  const inp = h('input', { type:'file', accept:'.lua', multiple:true, hidden:true, id:'hdFiles' });
  inp.addEventListener('change', async ev => { const fs = [...ev.target.files]; ev.target.value = ''; if(fs.length) await hdImport(fs); });
  add.push(h('div', { class:'btnrow' }, h('button', { type:'button', class:'btn sm', onclick: () => inp.click() }, svg('open'), 'Community aircraft: choose its Views.lua (and entry.lua)…'), inp),
    h('p', { class:'hint' }, 'Community aircraft are in Saved Games\\DCS\\Mods\\aircraft\\<aircraft>: choose its Views.lua and entry.lua together.'));
  if(hdPick){
    const p = hdPick;
    if(p.err) add.push(note(p.table ? '' : 'warn', p.table ? 'info' : 'warn', p.err));
    if(p.table){
      const nm = h('input', { type:'text', id:'hdName', value:p.name, list:'dl-hdnames', autocomplete:'off', spellcheck:'false', 'aria-label':'Aircraft internal name' });
      nm.addEventListener('input', () => { p.name = nm.value; });
      add.push(h('p', { class:'hint' }, 'De ' + p.src + (p.lim ? ' · stock limits: x ' + p.lim.x.map(hdF).join(' / ') + ', y ' + p.lim.y.map(hdF).join(' / ') + ', z ' + p.lim.z.map(hdF).join(' / ') : '') + '. Nombre interno (el del editor de misiones; sale de make_flyable en su entry.lua' + (p.names.length ? '' : ', not found: type it') + '):'),
        h('datalist', { id:'dl-hdnames' }, p.names.map(v => h('option', { value:v }))),
        h('div', { class:'profrow bmform' }, nm, h('button', { type:'button', class:'btn primary', id:'hdAdd', onclick:hdAdd }, 'Add to Server.lua'), h('button', { type:'button', class:'btn', onclick: () => { hdPick = null; renderMain(); } }, 'Cancel')));
    }
  }
  return add;
}
function hdSection(){
  const F = VW.Server;
  const kids = [];
  if(F.cur == null){ kids.push(note('warn', 'info', 'Connect the DCS installation (above) to load Server.lua.')); }
  else {
    const base = new Map(hdBlocks(F.baseText).map(b => [b.name, b]));
    const blocks = hdBlocks(F.cur).filter(b => b.editable);
    kids.push(note('', 'info', h('b', {}, 'How it works. '), 'The mod\'s cockpit mode measures the box of each aircraft you use and saves it (below, «Measured cockpits»). DCS keeps the head inside a box in the cockpit (with TrackIR and with the mod\'s cockpit mode). That box is each aircraft\'s «limits_6DOF», in metres from the normal head position (negatives: back, down and right). To enlarge it, the aircraft needs its block here (copied from its Views.lua) with the limits you want. It applies after  ', h('b', {}, 'reiniciar DCS entero'), '. Tested with the F/A-18C, in Saved Games and in the installation. With large limits the head can go through the seat or the fuselage: adjust them by eye; the mod\'s cockpit mode measures the new stops by itself.'));
    if(blocks.length) kids.push(...blocks.map(b => hdBlockView(b, base.get(b.name))));
    else kids.push(h('p', { class:'hint' }, 'Server.lua has no aircraft block yet.'));
    kids.push(hdCabSection(new Set(blocks.map(b => b.name))));
    kids.push(h('div', { class:'hdadd' }, ...hdAddKids()));
  }
  return h('section', { class:'sec', id:'sec-cabeza', 'aria-labelledby':'h-cabeza' },
    h('div', { class:'sec-h' }, h('h2', { id:'h-cabeza' }, 'Cockpit head limits'),
      h('p', {}, 'How far DCS lets the head move in each aircraft\'s cockpit (TrackIR and Camera6DOF\'s cockpit mode). It is saved with the rest of Server.lua (buttons below) and applies after restarting DCS.')),
    ...kids);
}
/* =====================================================================
   Pestaña «Marcadores»: editor de los archivos de marcadores de cámara
     Saved Games\DCS\Config\View\Bookmarks\terrains\CameraBookmarks<Mapa>.lua  = cámara libre F11 (formato nativo de DCS)
     Saved Games\DCS\Config\View\Bookmarks\CameraObject\<Unidad>.lua          = Object local camera (formato nativo de DCS)
   edge_pos = "-camera x y z -cameradir dx dy dz": posición en KILÓMETROS (F11: x norte, y altitud, z este; Object local
   camera: x delante, y arriba, z derecha respecto al objeto) y dirección (vector). Aquí se muestran en metros y grados.
   Los cambios quedan pendientes hasta «Guardar» (carpeta conectada) o se descargan (sin carpeta).
   ===================================================================== */
let bmGroups = null, bmLoading = false, bmErr = '', bmForm = null;
const BM = {
  hdr:'Camera bookmarks. Written by Camera6DOF (Deliverator).',
  noFS:'This browser does not allow folder access (use Chrome or Edge to save directly). You can import files, edit them and download them.',
  needDir:'Connect the Saved Games\\DCS\\Config folder (button above) to see and save the DCS bookmarks directly. Without a folder you can import files, create new ones and download them.',
  noneFree:'There are no free camera bookmarks. Save them in game with the «save» button, or create a file for a map with «New file».',
  noneObj:'There are no onboard cameras (aircraft bookmarks).',
  readErr:'Could not read the bookmarks: ', writeErr:'Error with the bookmarks: ',
  kindFree:'Map ', kindObj:'Unit ', cnt:' bookmark(s)'
};
const BM_MAPS = ['Caucasus','PersianGulf','Syria','MarianaIslands','MarianaIslandsWWII','Nevada','Normandy','TheChannel','SinaiMap','Falklands','Kola','Afghanistan','Iraq','GermanyCW'];
const BM_SUB = { free:'terrains', obj:'CameraObject' };

/* ---------- lectura y escritura del formato ---------- */
function bmParse(text){
  const out = []; const re = /\[\s*(\d+)\s*\]\s*=\s*\{([^{}]*)\}/g; let m;
  while((m = re.exec(text))){
    const fields = []; const fre = /\[\s*"([^"]+)"\s*\]\s*=\s*("(?:[^"\\]|\\.)*"|-?[\d.]+(?:[eE][-+]?\d+)?|true|false)/g; let f;
    while((f = fre.exec(m[2]))) fields.push([f[1], f[2][0] === '"' ? f[2].slice(1, -1).replace(/\\(.)/g, '$1') : f[2] === 'true' ? true : f[2] === 'false' ? false : Number(f[2])]);
    out.push({ idx:+m[1], fields });
  }
  out.sort((a, b) => a.idx - b.idx);
  return out.map(bmEntry);
}
const bmFld = (fields, k) => { const f = fields.find(x => x[0] === k); return f ? f[1] : undefined; };
function bmParseEdge(s){
  if(typeof s !== 'string') return null;
  const m = s.match(/-camera\s+(\S+)\s+(\S+)\s+(\S+)\s+-cameradir\s+(\S+)\s+(\S+)\s+(\S+)/);
  if(!m) return null;
  const v = m.slice(1, 7).map(x => Number(String(x).replace(',', '.')));
  if(!v.every(Number.isFinite)) return null;
  const d = v.slice(3), n = Math.hypot(...d);
  if(!(n > 1e-9)) return null;
  return { pos:v.slice(0, 3), dir:d };
}
function bmEntry(raw){
  const fields = raw.fields;
  const ep = bmParseEdge(bmFld(fields, 'edge_pos'));
  const fov = bmFld(fields, 'fov');
  return { fields, name:String(bmFld(fields, 'name') ?? ''), pos:ep ? ep.pos : null, dir:ep ? ep.dir : null,
    fov:typeof fov === 'number' && Number.isFinite(fov) ? fov : undefined,
    legacy:!ep && bmFld(fields, 'c6d_pos') !== undefined, bad:!ep && bmFld(fields, 'c6d_pos') === undefined };
}
const bmF6 = v => (Math.abs(v) < 5e-7 ? 0 : v).toFixed(6);
const bmEdge = e => e.pos && e.dir ? '-camera ' + e.pos.map(bmF6).join(' ') + ' -cameradir ' + e.dir.map(bmF6).join(' ') : '';
function bmSerialize(entries){
  const q = v => typeof v === 'string' ? '"' + v.replace(/[\r\n]/g, ' ').replace(/[\\"]/g, '\\$&') + '"' : String(v);
  return '-- ' + BM.hdr + '\r\nCameraBookmarks = {\r\n' + entries.map((e, i) => {
    let fl = e.fields.map(([k, v]) => [k, v]);
    const put = (k, v) => { const j = fl.findIndex(x => x[0] === k); if(v === undefined){ if(j >= 0) fl.splice(j, 1); } else if(j >= 0) fl[j][1] = v; else fl.push([k, v]); };
    if(!e.legacy && e.pos){ put('edge_pos', bmEdge(e)); put('name', e.name); put('fov', e.fov === undefined ? undefined : +(+e.fov).toFixed(2)); }
    else put('name', e.name);
    return '    [' + (i + 1) + '] = {\r\n' + fl.map(([k, v]) => '        ["' + k + '"] = ' + q(v) + ',\r\n').join('') + '    }' + (i < entries.length - 1 ? ',' : '') + '\r\n';
  }).join('') + '}\r\n';
}
/* rumbo (desde x hacia z: en F11, desde el norte hacia el este) y cabeceo en grados <-> vector de dirección */
const bmD = 180 / Math.PI;
function bmAngles(d){ const n = Math.hypot(...d); let hd = Math.atan2(d[2], d[0]) * bmD; if(hd < 0) hd += 360; return { hd, pt:Math.asin(Math.max(-1, Math.min(1, d[1] / n))) * bmD }; }
function bmDir(hd, pt){ const a = hd / bmD, b = pt / bmD; return [Math.cos(b) * Math.cos(a), Math.sin(b), Math.cos(b) * Math.sin(a)]; }
const bmKey = (kind, name) => kind + ':' + name.toLowerCase();
const bmSafe = s => String(s || '').trim().replace(/[^\w\-.]/g, '_') || '_';
function bmFileOf(kind, label){ return kind === 'free' ? 'CameraBookmarks' + bmSafe(label) + '.lua' : bmSafe(label) + '.lua'; }
function bmLabelOf(kind, file){
  if(kind === 'obj') return file.replace(/\.lua$/i, '');
  const m = file.match(/^CameraBookmarks(.+)\.lua$/i) || file.match(/^Camera6DOF_(.+)\.lua$/i);
  return (m ? m[1] : file).replace(/_/g, ' ');
}
function bmGuessKind(file){ return /^CameraBookmarks.+\.lua$/i.test(file) || /^Camera6DOF_.+\.lua$/i.test(file) ? 'free' : 'obj'; }
function bmNewGroup(kind, name, text, dir){
  return { kind, name, label:bmLabelOf(kind, name), dir:dir || null, text:text == null ? null : text, entries:text ? bmParse(text) : [], dirty:false, isNew:text == null, legacyFile:/^Camera6DOF_/i.test(name) };
}
const bmDirty = () => !!(bmGroups && bmGroups.some(g => g.dirty)) || (typeof rtDirty === 'function' && rtDirty());

/* ---------- carpeta ---------- */
async function bmReadText(fh){ return await (await fh.getFile()).text(); }
async function bmWriteText(dir, name, text){
  const hd = await dir.getFileHandle(name, { create:true });
  const w = await hd.createWritable(); await w.write(text); await w.close();
}
async function bmScan(){
  bmErr = '';
  const old = bmGroups || [], found = [];
  if(cfgDir){
    let root = null;
    try{ root = await (await cfgDir.getDirectoryHandle('View')).getDirectoryHandle('Bookmarks'); }catch(e){ root = null; }
    const add = async (sub, kind, rx) => {
      let d; try{ d = await root.getDirectoryHandle(sub); }catch(e){ return; }
      const names = [];
      for await (const [name, hd] of d.entries()) if(hd.kind === 'file' && rx.test(name)) names.push(name);
      names.sort((a, b) => a.localeCompare(b));
      for(const name of names){
        try{ found.push(bmNewGroup(kind, name, await bmReadText(await d.getFileHandle(name)), d)); }
        catch(e){ bmErr = BM.readErr + name + ' (' + e.message + ')'; }
      }
    };
    await rtScan(root);                      /* v0.18.0: recorridos (Bookmarks\Camera6DOF_Recorridos_<Mapa>.lua) */
    if(root){
      await add('terrains', 'free', /^CameraBookmarks(.+)\.lua$/i);
      await add('terrains', 'free', /^Camera6DOF_(.+)\.lua$/i);
      await add('CameraObject', 'obj', /^(.+)\.lua$/i);
    }
  }
  /* lo que se está editando (o aún no está en la carpeta) se conserva */
  const out = found.map(g => { const o = old.find(x => x.dirty && bmKey(x.kind, x.name) === bmKey(g.kind, g.name)); if(o){ o.dir = g.dir; o.text = g.text; o.isNew = false; return o; } return g; });
  for(const o of old) if((o.dirty || o.isNew) && !out.includes(o)){ o.dir = null; o.isNew = true; out.push(o); }
  bmGroups = out;
}
async function bmRefresh(){
  if(bmLoading) return; bmLoading = true;
  try{ await bmScan(); }catch(e){ bmErr = BM.readErr + e.message; }
  bmLoading = false; bmPaint(); derived();
}
function bmOnFolder(){ if(ui.tab === 'bm' || bmGroups) bmRefresh(); }
function paintBookmarks(){ /* compatibilidad: el resumen de la pestaña del mod */ const n = $('#bmModInfo'); if(n) n.replaceChildren(bmModInfo()); }

async function bmSave(g, quiet){
  try{
    const text = bmSerialize(g.entries);
    if(cfgDir && hasFS){
      const root = await (await cfgDir.getDirectoryHandle('View', { create:true })).getDirectoryHandle('Bookmarks', { create:true });
      const d = g.dir || await root.getDirectoryHandle(BM_SUB[g.kind], { create:true });
      let prev = null; try{ prev = await bmReadText(await d.getFileHandle(g.name)); }catch(e){ prev = null; }
      if(prev != null && !/Camera6DOF/.test(prev) && !g.backedUp){          /* copia de seguridad (una vez) de un archivo que no era nuestro */
        try{ await d.getFileHandle(g.name + '.c6d_backup'); }catch(e){ await bmWriteText(d, g.name + '.c6d_backup', prev); }
        g.backedUp = true;
      }
      await bmWriteText(d, g.name, text);
      Object.assign(g, { dir:d, text, dirty:false, isNew:false });
      if(!quiet) toast('Saved: ' + BM_SUB[g.kind] + '\\' + g.name);
    } else {
      triggerDownload(text, g.name);
      Object.assign(g, { text, dirty:false });
      if(!quiet) toast('Downloaded ' + g.name + '. Copy it to Saved Games\\DCS\\Config\\View\\Bookmarks\\' + BM_SUB[g.kind] + '\\');
    }
  }catch(e){ bmErr = BM.writeErr + e.message; }
  bmPaint(); derived();
}
async function bmSaveAll(){
  const list = (bmGroups || []).filter(g => g.dirty);
  const rl = rtFiles.filter(f => f.dirty);
  if(!list.length && !rl.length){ toast('No hay cambios en los marcadores ni en los recorridos'); return; }
  for(const g of list) await bmSave(g, true);
  for(const f of rl) await rtSave(f, true);
  list.push(...rl);
  if(!bmErr) toast(cfgDir && hasFS ? list.length + ' bookmark file(s) saved' : list.length + ' file(s) downloaded: copy them to Saved Games\\DCS\\Config\\View\\Bookmarks');
}
function bmExport(g){ triggerDownload(bmSerialize(g.entries), g.name); toast('Exported ' + g.name); }
async function bmExportAll(){
  const list = bmGroups || []; if(!list.length){ toast('No bookmarks to export'); return; }
  for(const g of list){ triggerDownload(bmSerialize(g.entries), g.name); await new Promise(r => setTimeout(r, 250)); }
  toast(list.length + ' file(s) exported');
}
function bmDiscard(g){
  if(g.isNew && g.text == null){ bmGroups = bmGroups.filter(x => x !== g); }
  else { g.entries = bmParse(g.text || ''); g.dirty = false; }
  bmPaint(); derived(); toast('Changes discarded');
}
async function bmImport(files){
  if(!bmGroups) bmGroups = [];
  for(const f of files){
    const text = await f.text();
    if(!/CameraBookmarks\s*=/.test(text)){ toast(f.name + ': is not a DCS bookmarks file (CameraBookmarks = {…})'); continue; }
    const kind = bmGuessKind(f.name);
    const ents = bmParse(text);
    const ex = bmGroups.find(g => bmKey(g.kind, g.name) === bmKey(kind, f.name));
    if(ex){ ex.entries.push(...ents); ex.dirty = true; toast(ents.length + ' bookmark(s) added to ' + ex.label + ' (not saved)'); }
    else { const g = bmNewGroup(kind, f.name, null, null); g.entries = ents; g.dirty = true; bmGroups.push(g); toast(f.name + ' imported (' + ents.length + ' bookmark(s), not saved)'); }
  }
  bmPaint(); derived();
}
function bmCreate(kind, label){
  label = String(label || '').trim();
  if(!label){ toast(kind === 'free' ? 'Type the map name' : 'Type the unit type'); return false; }
  if(!bmGroups) bmGroups = [];
  const name = bmFileOf(kind, label);
  const ex = bmGroups.find(g => bmKey(g.kind, g.name) === bmKey(kind, name));
  if(ex){ toast('That file already exists: ' + ex.label); return true; }
  const g = bmNewGroup(kind, name, null, null); g.label = label; g.dirty = true;
  g.entries.push(bmBlank(g));
  bmGroups.push(g);
  return true;
}

/* ---------- edición ---------- */
function bmBlank(g){
  const last = g.entries.filter(e => e.pos).slice(-1)[0];
  const n = g.entries.length + 1;
  if(last) return { fields:[['edge_pos', ''], ['name', ''], ['fov', 0]], name:'Bookmark ' + n, pos:last.pos.slice(), dir:last.dir.slice(), fov:last.fov ?? 60, legacy:false, bad:false };
  return { fields:[['edge_pos', ''], ['name', ''], ['fov', 0]], name:'Bookmark ' + n, pos:g.kind === 'free' ? [0, 1, 0] : [-0.03, 0.005, 0], dir:[1, 0, 0], fov:60, legacy:false, bad:false };
}
function bmTouch(g){ g.dirty = true; bmMarks(); derived(); }
function bmMove(g, i, d){ const j = i + d; if(j < 0 || j >= g.entries.length) return; const t = g.entries[i]; g.entries[i] = g.entries[j]; g.entries[j] = t; g.dirty = true; bmPaint(); derived(); }
function bmDup(g, i){ const e = g.entries[i]; const c = { ...e, fields:e.fields.map(x => x.slice()), pos:e.pos && e.pos.slice(), dir:e.dir && e.dir.slice(), name:e.name + ' (copy)' }; g.entries.splice(i + 1, 0, c); g.dirty = true; bmPaint(); derived(); }
function bmDel(g, i){
  const e = g.entries[i], wasDirty = g.dirty;
  g.entries.splice(i, 1); g.dirty = true; bmPaint(); derived();
  toast('Bookmark «' + (e.name || '#' + (i + 1)) + '» removed (not saved)', { label:'Undo', fn: () => { g.entries.splice(i, 0, e); g.dirty = wasDirty || g.dirty; bmPaint(); derived(); } });
}
function bmAdd(g){ g.entries.push(bmBlank(g)); g.dirty = true; bmPaint(); derived(); const r = $$('#bm-' + bmGroups.indexOf(g) + ' .bme'); const l = r[r.length - 1]; if(l){ const i = $('input', l); if(i){ i.focus(); i.select(); } } }

/* ---------- pintura ---------- */
let bmMarkFns = [];
function bmMarks(){ bmMarkFns.forEach(f => f()); }
function bmNum(label, val, step, onSet, o){
  o = o || {};
  const id = uid('bmf');
  const inp = h('input', { type:'number', id, step:step, value:val, inputmode:'decimal', min:o.min, max:o.max, class:'bmnum' });
  inp.addEventListener('change', () => {
    const v = Number(String(inp.value).replace(',', '.'));
    const ok = inp.value !== '' && Number.isFinite(v) && (o.min == null || v >= o.min) && (o.max == null || v <= o.max);
    inp.setAttribute('aria-invalid', String(!ok));
    if(ok) onSet(v);
  });
  return h('div', { class:'bmfld' }, h('label', { for:id }, label, o.unit ? h('span', { class:'u' }, ' ' + o.unit) : null), inp);
}
function bmEntryView(g, gi, e, i){
  const free = g.kind === 'free';
  const r = (v, d) => String(+(+v).toFixed(d));
  const nm = h('input', { type:'text', value:e.name, 'aria-label':'Name of bookmark ' + (i + 1), autocomplete:'off', spellcheck:'false', class:'bmname' });
  nm.addEventListener('input', () => { if(e.name === nm.value) return; e.name = nm.value; bmTouch(g); });
  const B = (t, tip, fn, cls, dis) => h('button', { type:'button', class:'btn sm' + (cls ? ' ' + cls : ''), title:tip, 'aria-label':tip + ' ' + (i + 1), disabled:dis, onclick:fn }, t);
  const head = h('div', { class:'bme-h' },
    h('span', { class:'bmn', title:free ? 'Number for «Go to bookmark N» (Touch Portal)' : 'Position in the list' }, String(i + 1)), nm,
    h('span', { class:'bme-b' },
      B('↑', 'Move up', () => bmMove(g, i, -1), '', i === 0), B('↓', 'Move down', () => bmMove(g, i, 1), '', i === g.entries.length - 1),
      B('Duplicate', 'Duplicate the bookmark', () => bmDup(g, i)),
      e.pos ? B('Copy', 'Copy the position to the clipboard (DCS format)', async () => { try{ await navigator.clipboard.writeText(bmEdge(e)); toast('Position copied'); }catch(err){ toast('Could not copy: ' + err.message); } }) : null,
      B('Remove', 'Remove the bookmark', () => bmDel(g, i), 'danger bmdel')));
  if(!e.pos){
    return h('div', { class:'bme' }, head, h('p', { class:'hint bmsum' }, e.legacy
      ? 'Old Camera6DOF format (metres): the mod converts it to the DCS format by itself the first time it uses it in game. Here it can only be renamed.'
      : 'No valid position (edge_pos): kept as is.'));
  }
  const edge = h('input', { type:'text', value:bmEdge(e), class:'bmedge', autocomplete:'off', spellcheck:'false', 'aria-label':'Position in DCS format of bookmark ' + (i + 1) });
  const ang = bmAngles(e.dir);
  /* solo si cambia de verdad: al repintar tras guardar, el campo con el foco lanza «change» con el mismo valor */
  const P = k => v => { if(Math.abs(e.pos[k] * 1000 - v) < 1e-6) return; e.pos[k] = v / 1000; edge.value = bmEdge(e); edge.removeAttribute('aria-invalid'); bmTouch(g); };
  const A = k => v => { const a = bmAngles(e.dir); if(Math.abs(a[k] - v) < 1e-6) return; a[k] = v; e.dir = bmDir(a.hd, a.pt); edge.value = bmEdge(e); bmTouch(g); };
  const flds = h('div', { class:'bme-f' },
    bmNum(free ? 'X (north)' : 'Forward', r(e.pos[0] * 1000, 2), 'any', P(0), { unit:'m' }),
    bmNum(free ? 'Altitude' : 'Up', r(e.pos[1] * 1000, 2), 'any', P(1), { unit:'m' }),
    bmNum(free ? 'Z (east)' : 'Right', r(e.pos[2] * 1000, 2), 'any', P(2), { unit:'m' }),
    bmNum(free ? 'Heading' : 'Heading (rel.)', r(ang.hd, 2), 'any', A('hd'), { unit:'°', min:-360, max:360 }),
    bmNum('Pitch', r(ang.pt, 2), 'any', A('pt'), { unit:'°', min:-90, max:90 }),
    bmNum('FOV', e.fov === undefined ? '' : r(e.fov, 2), 'any', v => { if(e.fov === v) return; e.fov = v; edge.value = bmEdge(e); bmTouch(g); }, { unit:'°', min:1, max:170 }));
  edge.addEventListener('change', () => {
    const p = bmParseEdge(edge.value);
    edge.setAttribute('aria-invalid', String(!p));
    if(!p){ toast('Format: -camera x y z -cameradir dx dy dz (position in km)'); return; }
    if(bmEdge({ pos:p.pos, dir:p.dir }) === bmEdge(e)) return;
    e.pos = p.pos; e.dir = p.dir; g.dirty = true; bmPaint(); derived();
  });
  const paste = h('button', { type:'button', class:'btn sm', title:'Paste a position copied from DCS', onclick: async () => {
    try{ const t = await navigator.clipboard.readText(); edge.value = t.trim(); edge.dispatchEvent(new Event('change')); }catch(err){ edge.focus(); edge.select(); toast('Paste the position into the field with Ctrl+V'); } } }, 'Paste');
  return h('div', { class:'bme' }, head, flds,
    h('div', { class:'bme-t' }, h('span', { class:'lbl' }, 'DCS format (km)'), edge, paste));
}
function bmGroupView(g){
  const gi = bmGroups.indexOf(g);
  const tag = h('span', { class:'tag ok' }, g.entries.length + BM.cnt);
  const dirtyTag = h('span', { class:'tag', hidden:!g.dirty }, g.isNew ? 'new, not saved' : 'not saved');
  bmMarkFns.push(() => { dirtyTag.hidden = !g.dirty; dirtyTag.textContent = g.isNew ? 'new, not saved' : 'not saved'; card.classList.toggle('dirty', g.dirty); sv.disabled = !g.dirty; ds.disabled = !g.dirty; });
  const canDisk = cfgDir && hasFS;
  const sv = h('button', { type:'button', class:'btn sm primary', disabled:!g.dirty, onclick: () => bmSave(g) }, svg('save'), canDisk ? 'Save' : 'Save (download)');
  const ds = h('button', { type:'button', class:'btn sm', disabled:!g.dirty, onclick: () => bmDiscard(g) }, 'Discard changes');
  const card = h('div', { class:'bmgrp grp' + (g.dirty ? ' dirty' : ''), id:'bm-' + gi },
    h('div', { class:'sub' }, h('h3', {}, (g.kind === 'free' ? BM.kindFree : BM.kindObj) + g.label), h('span', { class:'bmtags' }, dirtyTag, tag)),
    h('p', { class:'hint bmfile' }, BM_SUB[g.kind] + '\\' + g.name + (g.legacyFile ? ' · old format' : '')),
    g.entries.length ? g.entries.map((e, i) => bmEntryView(g, gi, e, i)) : h('p', { class:'hint' }, 'No bookmarks. Saving leaves the list empty.'),
    h('div', { class:'btnrow bmbar' },
      h('button', { type:'button', class:'btn sm', onclick: () => bmAdd(g) }, '+ Add bookmark'), sv, ds,
      h('button', { type:'button', class:'btn sm', onclick: () => bmExport(g) }, svg('down'), 'Export')));
  return card;
}
function bmFiles(){
  const kids = [];
  if(!hasFS) kids.push(note('warn', 'info', BM.noFS));
  else if(!cfgDir) kids.push(note('warn', 'info', h('div', {}, BM.needDir), h('div', { class:'btnrow' }, h('button', { type:'button', class:'btn primary', onclick:pfConnect }, svg('folder'), pfNeedsPerm ? 'Reconnect folder (permission)…' : 'Connect Config folder…'))));
  else kids.push(h('p', { class:'hint' }, 'Folder: ' + cfgDir.name + '\\View\\Bookmarks · ' + (bmGroups ? bmGroups.length : 0) + ' file(s).'));
  if(bmErr) kids.push(note('err', 'warn', bmErr));
  const inp = h('input', { type:'file', accept:'.lua,text/plain', multiple:true, hidden:true, id:'bmFileIn' });
  inp.addEventListener('change', async ev => { const fs = [...ev.target.files]; ev.target.value = ''; if(fs.length) await bmImport(fs); });
  kids.push(h('div', { class:'btnrow' },
    cfgDir ? h('button', { type:'button', class:'btn sm', id:'bmRefresh', onclick:bmRefresh }, 'Refresh list') : null,
    h('button', { type:'button', class:'btn sm', id:'bmNew', onclick: () => { bmForm = bmForm ? null : { kind:'free', label:'' }; bmPaint(); const f = $('#bmNewName'); if(f) f.focus(); } }, '+ New file (map or unit)…'),
    h('button', { type:'button', class:'btn sm', id:'bmImport', onclick: () => inp.click() }, svg('open'), 'Import file…'),
    h('button', { type:'button', class:'btn sm', id:'bmExportAll', onclick:bmExportAll }, svg('down'), 'Export all'), inp));
  if(bmForm){
    const kindSel = h('select', { id:'bmNewKind', 'aria-label':'File type' }, h('option', { value:'free' }, 'Free camera (F11): a map'), h('option', { value:'obj' }, 'Onboard (aircraft cameras): a unit type'));
    kindSel.value = bmForm.kind;
    const nm = h('input', { type:'text', id:'bmNewName', value:bmForm.label, list:bmForm.kind === 'free' ? 'dl-maps' : null, autocomplete:'off', spellcheck:'false', placeholder:bmForm.kind === 'free' ? 'Map (e.g. Caucasus)' : 'Unit (e.g. F-16C_50)', 'aria-label':'Map or unit name' });
    kindSel.addEventListener('change', () => { bmForm.kind = kindSel.value; bmForm.label = nm.value; bmPaint(); $('#bmNewName').focus(); });
    const go = () => { if(bmCreate(kindSel.value, nm.value)){ bmForm = null; bmPaint(); derived(); } };
    nm.addEventListener('keydown', ev => { if(ev.key === 'Enter') go(); if(ev.key === 'Escape'){ bmForm = null; bmPaint(); } });
    kids.push(h('div', { class:'profrow bmform' }, kindSel, nm,
      h('button', { type:'button', class:'btn primary', id:'bmNewOk', onclick:go }, 'Create'),
      h('button', { type:'button', class:'btn', onclick: () => { bmForm = null; bmPaint(); } }, 'Cancel')),
      h('p', { class:'hint' }, bmForm.kind === 'free'
        ? 'The map name as DCS calls it (Caucasus, PersianGulf, Syria, MarianaIslands, Nevada, Normandy, TheChannel, SinaiMap, Falklands, Kola, Afghanistan, Iraq, GermanyCW…). It is the one in the file names CameraBookmarks<Map>.lua.'
        : 'The unit type as DCS calls it (the file name in CameraObject, e.g. F-16C_50 or FA-18C_hornet).'));
  }
  return kids;
}
let bmPainting = false, bmAgain = false;
function bmPaint(){
  if(ui.tab !== 'bm') return;
  /* al quitar un campo con el foco, el navegador lanza su «change» (y este repintaría dentro del repintado) */
  if(bmPainting){ bmAgain = true; return; }
  bmPainting = true;
  try{ bmPaint1(); }finally{ bmPainting = false; }
  if(bmAgain){ bmAgain = false; setTimeout(bmPaint, 0); }
}
function bmPaint1(){
  bmMarkFns = [];
  const F = $('#bmFiles'), L = $('#bmFree'), O = $('#bmObj');
  if(!F) return;
  F.replaceChildren(...bmFiles());
  if(bmGroups === null){
    if(cfgDir){ L.replaceChildren(h('p', { class:'hint' }, '…')); O.replaceChildren(); bmRefresh(); return; }
    bmGroups = [];
  }
  const fr = bmGroups.filter(g => g.kind === 'free'), ob = bmGroups.filter(g => g.kind === 'obj');
  L.replaceChildren(...(fr.length ? fr.map(bmGroupView) : [h('p', { class:'hint', id:'bmNone' }, BM.noneFree)]));
  rtPaint();
  O.replaceChildren(...(ob.length ? ob.map(bmGroupView) : [h('p', { class:'hint' }, BM.noneObj)]));
}
function renderBm(){
  return [
    sec('bmarchivos', 'Camera bookmark editor', 'The free camera bookmarks (F11, one file per map) and the onboard cameras of the aircraft view (one file per unit type, the same as the DCS object view), in the native DCS format. Edit names, coordinates, orientation and zoom, change the order (the number is the one of «Go to bookmark N» in Touch Portal), add new bookmarks and maps, import and export them. Changes are not written until you press «Save». The mod reads the file again on every F11 jump, so what you save applies as soon as you jump; DCS reads its own bookmarks when loading the mission.',
      h('div', { id:'bmFiles' })),
    sec('bmlibre', 'Free camera (F11)', 'DCS world coordinates in metres: X to the north, altitude above sea level and Z to the east. Heading in degrees from north (90 = east) and pitch (negative = looking down). No roll: the camera arrives level. «DCS format» is the same position in kilometres, as DCS writes it: you can paste a position copied from the game there.',
      h('div', { id:'bmFree' })),
    sec('bmobjeto', 'Onboard (aircraft cameras)', 'Position relative to the aircraft, in metres (forward, up, right) and orientation relative to it. Used by the aircraft view in onboard mode (RCtrl+F2 button).',
      h('div', { id:'bmObj' })),
    rtSection()];
}
function bmModInfo(){
  const n = bmGroups ? bmGroups.reduce((a, g) => a + g.entries.length, 0) : null;
  return h('div', {}, 'Saved bookmarks are edited in the tab ', h('b', {}, 'Bookmarks'), ': names, coordinates, order, new maps, import and export' + (n != null ? ' (' + n + ' bookmark(s) in ' + bmGroups.length + ' file(s))' : '') + '. ',
    h('button', { type:'button', class:'btn sm', id:'bmGoTab', onclick: () => switchTab('bm') }, 'Open the bookmark editor'));
}
/* =====================================================================
   Pestaña «Marcadores y recorridos»: editor de los recorridos de cámara (v0.18.0)
     Saved Games\DCS\Config\View\Bookmarks\Camera6DOF_Recorridos_<Mapa>.lua  (uno por mapa; los escribe el mod con Touch Portal)
     Camera6DOF_Recorridos = { [i] = { ["name"] = "...", ["loop"] = false } }
     Camera6DOF_Keyframes  = { [k] = { ["route"] = i, ["pos"] = "x y z", ["dir"] = "x y z", ["up"] = "x y z", ["fov"] = 60, ["t"] = 5 } }
   pos en metros (coordenadas del mundo de DCS), dir / up unitarios; t = segundos para llegar a ese keyframe desde el anterior (el del
   primero: el viaje desde donde esté la cámara y, en bucle, el tramo del último al primero).
   ===================================================================== */
let rtFiles = [], rtForm = null;
const RT_HDR = 'Escrito por Camera6DOF (Deliverator).';
const rtFileOf = map => 'Camera6DOF_Recorridos_' + bmSafe(map) + '.lua';
const rtDirty = () => rtFiles.some(f => f.dirty);

/* ---------- formato ---------- */
function rtBlocks(text){
  const out = []; const re = /\[\s*(\d+)\s*\]\s*=\s*\{([^{}]*)\}/g; let m;
  while((m = re.exec(text))){
    const o = {}; const fre = /\[\s*"([^"]+)"\s*\]\s*=\s*("(?:[^"\\]|\\.)*"|-?[\d.]+(?:[eE][-+]?\d+)?|true|false)/g; let f;
    while((f = fre.exec(m[2]))) o[f[1]] = f[2][0] === '"' ? f[2].slice(1, -1).replace(/\\(.)/g, '$1') : f[2] === 'true' ? true : f[2] === 'false' ? false : Number(f[2]);
    out.push({ idx:+m[1], o });
  }
  return out.sort((a, b) => a.idx - b.idx);
}
function rtVec(s){
  if(typeof s !== 'string') return null;
  const v = s.trim().split(/\s+/).map(Number);
  return v.length === 3 && v.every(Number.isFinite) ? v : null;
}
function rtParse(text){
  const i = text.indexOf('Camera6DOF_Keyframes');
  const A = i >= 0 ? text.slice(0, i) : text, B = i >= 0 ? text.slice(i) : '';
  const routes = [], byIdx = {};
  for(const b of rtBlocks(A)){ const r = { name:String(b.o.name ?? ('Route ' + (routes.length + 1))), loop:b.o.loop === true, keys:[] }; routes.push(r); byIdx[b.idx] = r; }
  let bad = 0;
  for(const b of rtBlocks(B)){
    const r = byIdx[b.o.route], pos = rtVec(b.o.pos), dir = rtVec(b.o.dir), up = rtVec(b.o.up), t = Number(b.o.t);
    if(!r || !pos || !dir || !up || !Number.isFinite(t)){ bad++; continue; }
    const fov = typeof b.o.fov === 'number' && Number.isFinite(b.o.fov) ? b.o.fov : undefined;
    r.keys.push({ pos, dir, up, fov, t });
  }
  return { routes, bad };
}
const rtF6 = v => (Math.abs(v) < 5e-7 ? 0 : v).toFixed(6);
const rtShort = v => String(+(+v).toFixed(3));
function rtSerialize(file){
  const q = s => '"' + String(s).replace(/[\r\n]/g, ' ').replace(/[\\"]/g, '\\$&') + '"';
  const R = file.routes;
  let s = '-- Recorridos de camara (' + file.map + '). ' + RT_HDR + '\r\n-- pos en metros (mundo de DCS), dir / up unitarios, fov en grados, t = segundos para llegar desde el keyframe anterior.\r\nCamera6DOF_Recorridos = {\r\n';
  R.forEach((r, i) => { s += '    [' + (i + 1) + '] = {\r\n        ["name"] = ' + q(r.name) + ',\r\n        ["loop"] = ' + (r.loop ? 'true' : 'false') + ',\r\n    }' + (i < R.length - 1 ? ',' : '') + '\r\n'; });
  s += '}\r\nCamera6DOF_Keyframes = {\r\n';
  const all = []; R.forEach((r, i) => r.keys.forEach(k => all.push([i + 1, k])));
  all.forEach(([ri, k], n) => {
    s += '    [' + (n + 1) + '] = {\r\n        ["route"] = ' + ri + ',\r\n        ["pos"] = ' + q(k.pos.map(rtF6).join(' ')) + ',\r\n        ["dir"] = ' + q(k.dir.map(rtF6).join(' ')) +
      ',\r\n        ["up"] = ' + q(k.up.map(rtF6).join(' ')) + ',\r\n' + (k.fov !== undefined ? '        ["fov"] = ' + rtShort(k.fov) + ',\r\n' : '') +
      '        ["t"] = ' + rtShort(k.t) + ',\r\n    }' + (n < all.length - 1 ? ',' : '') + '\r\n';
  });
  return s + '}\r\n';
}

/* ---------- orientación: rumbo, cabeceo y alabeo <-> dir / up ---------- */
const rtD = 180 / Math.PI;
const rtNorm = v => { const n = Math.hypot(...v); return n > 1e-9 ? v.map(x => x / n) : null; };
const rtDot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
const rtCross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
function rtLevelUp(F){ return rtNorm([-F[0] * F[1], 1 - F[1] * F[1], -F[2] * F[1]]) || [1, 0, 0]; }
function rtAngles(k){
  const F = rtNorm(k.dir) || [1, 0, 0];
  const a = bmAngles(F);
  const Ul = rtLevelUp(F), R0 = rtCross(F, Ul);
  return { hd:a.hd, pt:a.pt, rl:Math.atan2(rtDot(k.up, R0), rtDot(k.up, Ul)) * rtD };
}
function rtSetAngles(k, hd, pt, rl){
  const F = bmDir(hd, pt), Ul = rtLevelUp(F), R0 = rtCross(F, Ul), r = rl / rtD;
  k.dir = F; k.up = [0, 1, 2].map(i => Ul[i] * Math.cos(r) + R0[i] * Math.sin(r));
}
function rtLen(r){
  if(r.keys.length < 2) return 0;
  let s = 0; for(let i = 1; i < r.keys.length; i++) s += r.keys[i].t;
  return r.loop ? s + r.keys[0].t : s;
}

/* ---------- carpeta ---------- */
async function rtScan(root){
  const old = rtFiles, found = [];
  if(root){
    const names = [];
    for await (const [name, hd] of root.entries()) if(hd.kind === 'file' && /^Camera6DOF_Recorridos_(.+)\.lua$/i.test(name)) names.push(name);
    names.sort((a, b) => a.localeCompare(b));
    for(const name of names){
      try{ const text = await bmReadText(await root.getFileHandle(name)); found.push(rtNewFile(name.match(/^Camera6DOF_Recorridos_(.+)\.lua$/i)[1], text, root, name)); }
      catch(e){ bmErr = BM.readErr + name + ' (' + e.message + ')'; }
    }
  }
  const out = found.map(f => { const o = old.find(x => x.dirty && x.name.toLowerCase() === f.name.toLowerCase()); if(o){ o.dir = f.dir; o.text = f.text; o.isNew = false; return o; } return f; });
  for(const o of old) if((o.dirty || o.isNew) && !out.includes(o)){ o.dir = null; o.isNew = true; out.push(o); }
  rtFiles = out;
}
function rtNewFile(map, text, dir, name){
  const p = text ? rtParse(text) : { routes:[], bad:0 };
  return { name:name || rtFileOf(map), map, dir:dir || null, text:text == null ? null : text, routes:p.routes, bad:p.bad, dirty:false, isNew:text == null };
}
async function rtSave(f, quiet){
  try{
    const text = rtSerialize(f);
    if(cfgDir && hasFS){
      const d = f.dir || await (await cfgDir.getDirectoryHandle('View', { create:true })).getDirectoryHandle('Bookmarks', { create:true });
      await bmWriteText(d, f.name, text);
      Object.assign(f, { dir:d, text, dirty:false, isNew:false });
      if(!quiet) toast('Guardado: Bookmarks\\' + f.name);
    } else {
      triggerDownload(text, f.name);
      Object.assign(f, { text, dirty:false });
      if(!quiet) toast('Downloaded ' + f.name + '. Copy it to Saved Games\\DCS\\Config\\View\\Bookmarks\\');
    }
  }catch(e){ bmErr = BM.writeErr + e.message; }
  bmPaint(); derived();
}
function rtDiscard(f){
  if(f.isNew && f.text == null) rtFiles = rtFiles.filter(x => x !== f);
  else { const p = rtParse(f.text || ''); f.routes = p.routes; f.dirty = false; }
  bmPaint(); derived(); toast('Changes discarded');
}
async function rtImport(files){
  for(const fl of files){
    const text = await fl.text();
    if(!/Camera6DOF_Recorridos\s*=/.test(text)){ toast(fl.name + ': no es un archivo de recorridos de Camera6DOF'); continue; }
    const m = fl.name.match(/^Camera6DOF_Recorridos_(.+)\.lua$/i);
    const map = m ? m[1] : fl.name.replace(/\.lua$/i, '');
    const p = rtParse(text);
    const ex = rtFiles.find(x => x.name.toLowerCase() === rtFileOf(map).toLowerCase());
    if(ex){ ex.routes.push(...p.routes); ex.dirty = true; toast(p.routes.length + ' path(s) added to ' + map + ' (not saved)'); }
    else { const f = rtNewFile(map, null); f.routes = p.routes; f.dirty = true; rtFiles.push(f); toast(fl.name + ' imported (' + p.routes.length + ' recorrido(s), sin guardar)'); }
  }
  bmPaint(); derived();
}
function rtCreate(map){
  map = String(map || '').trim();
  if(!map){ toast('Type the map name'); return false; }
  const ex = rtFiles.find(x => x.name.toLowerCase() === rtFileOf(map).toLowerCase());
  if(ex){ toast('Ese mapa ya tiene archivo de recorridos'); return true; }
  const f = rtNewFile(map, null); f.routes.push({ name:'Recorrido 1', loop:false, keys:[] }); f.dirty = true;
  rtFiles.push(f);
  return true;
}

/* ---------- edición ---------- */
function rtTouch(f){ f.dirty = true; bmMarks(); derived(); }
function rtChange(f){ f.dirty = true; bmPaint(); derived(); }
function rtMove(list, i, d, f){ const j = i + d; if(j < 0 || j >= list.length) return; const t = list[i]; list[i] = list[j]; list[j] = t; rtChange(f); }
function rtCopyKey(k){ return { pos:k.pos.slice(), dir:k.dir.slice(), up:k.up.slice(), fov:k.fov, t:k.t }; }
function rtDel(list, i, f, what){
  const e = list[i], was = f.dirty;
  list.splice(i, 1); rtChange(f);
  toast(what + ' quitado (sin guardar)', { label:'Undo', fn: () => { list.splice(i, 0, e); f.dirty = was || f.dirty; bmPaint(); derived(); } });
}
function rtAddKey(f, r){
  const last = r.keys[r.keys.length - 1];
  const t = Number(state && state.bookmarks && state.bookmarks.route_time) || 5;
  if(last){
    const F = rtNorm(last.dir) || [1, 0, 0];
    r.keys.push({ pos:last.pos.map((v, i) => v + F[i] * 100), dir:last.dir.slice(), up:last.up.slice(), fov:last.fov, t });
  } else r.keys.push({ pos:[0, 1000, 0], dir:[1, 0, 0], up:[0, 1, 0], fov:60, t });
  rtChange(f);
}

/* ---------- pintura ---------- */
function rtKeyView(f, r, ri, k, i){
  const r2 = (v, d) => String(+(+v).toFixed(d));
  const ang = rtAngles(k);
  const B = (t, tip, fn, cls, dis) => h('button', { type:'button', class:'btn sm' + (cls ? ' ' + cls : ''), title:tip, 'aria-label':tip + ' ' + (i + 1), disabled:dis, onclick:fn }, t);
  const P = j => v => { if(Math.abs(k.pos[j] - v) < 1e-6) return; k.pos[j] = v; rtTouch(f); };
  const A = w => v => { const a = rtAngles(k); if(Math.abs(a[w] - v) < 1e-6) return; a[w] = v; rtSetAngles(k, a.hd, a.pt, a.rl); rtTouch(f); };
  const first = i === 0;
  const tTip = first ? (r.loop ? 'Travel and closing' : 'Initial travel') : 'Segment';
  return h('div', { class:'bme rtk' },
    h('div', { class:'bme-h' },
      h('span', { class:'bmn', title:'Keyframe ' + (i + 1) }, String(i + 1)),
      h('span', { class:'hint rtkh' }, first ? (r.loop ? 'First: «Trip and closing» = seconds from wherever the camera is and, when looping, from the last one' : 'First: «Initial trip» = seconds from wherever the camera is') : 'Segundos para llegar desde el ' + i),
      h('span', { class:'bme-b' },
        B('↑', 'Move up keyframe', () => rtMove(r.keys, i, -1, f), '', i === 0), B('↓', 'Move down keyframe', () => rtMove(r.keys, i, 1, f), '', i === r.keys.length - 1),
        B('Duplicate', 'Duplicate keyframe', () => { r.keys.splice(i + 1, 0, rtCopyKey(k)); rtChange(f); }),
        B('Remove', 'Remove keyframe', () => rtDel(r.keys, i, f, 'Keyframe ' + (i + 1)), 'danger'))),
    h('div', { class:'bme-f rtf' },
      bmNum(tTip, r2(k.t, 3), 'any', v => { if(k.t === v) return; k.t = v; rtTouch(f); }, { unit:'s', min:0.2, max:3600 }),
      bmNum('X (north)', r2(k.pos[0], 2), 'any', P(0), { unit:'m' }),
      bmNum('Altitude', r2(k.pos[1], 2), 'any', P(1), { unit:'m' }),
      bmNum('Z (east)', r2(k.pos[2], 2), 'any', P(2), { unit:'m' }),
      bmNum('Heading', r2(ang.hd, 2), 'any', A('hd'), { unit:'°', min:-360, max:360 }),
      bmNum('Pitch', r2(ang.pt, 2), 'any', A('pt'), { unit:'°', min:-89.9, max:89.9 }),
      bmNum('Roll', r2(ang.rl, 2), 'any', A('rl'), { unit:'°', min:-180, max:180 }),
      bmNum('FOV', k.fov === undefined ? '' : r2(k.fov, 2), 'any', v => { if(k.fov === v) return; k.fov = v; rtTouch(f); }, { unit:'°', min:1, max:170 })));
}
function rtRouteView(f, r, ri){
  const nm = h('input', { type:'text', value:r.name, 'aria-label':'Name of route ' + (ri + 1), autocomplete:'off', spellcheck:'false', class:'bmname' });
  nm.addEventListener('input', () => { if(r.name === nm.value) return; r.name = nm.value; rtTouch(f); });
  const lp = h('input', { type:'checkbox', checked:r.loop, id:uid('rtl') });
  lp.addEventListener('change', () => { r.loop = lp.checked; rtChange(f); });
  const sumText = () => { const len = rtLen(r), app = r.keys.length ? r.keys[0].t : 0;
    return r.keys.length + ' keyframe(s)' + (r.keys.length >= 2 ? ' · recorrido ' + rtShort(len) + ' s' + (r.loop ? ' per lap' : '') + ' · viaje inicial ' + rtShort(app) + ' s' : r.keys.length === 1 ? ' · a single keyframe: goes to it like a bookmark' : ' · add them in the game (Touch Portal: «Añadir keyframe») or here'); };
  const sum = h('p', { class:'hint rtsum' }, sumText());
  bmMarkFns.push(() => { sum.textContent = sumText(); });
  const B = (t, tip, fn, cls, dis) => h('button', { type:'button', class:'btn sm' + (cls ? ' ' + cls : ''), title:tip, 'aria-label':tip + ' ' + (ri + 1), disabled:dis, onclick:fn }, t);
  return h('div', { class:'rtr' },
    h('div', { class:'bme-h rth' },
      h('span', { class:'bmn', title:'Path number (order of «Recorrido siguiente / anterior» in Touch Portal)' }, String(ri + 1)), nm,
      h('span', { class:'bme-b' },
        h('label', { class:'rtloop', for:lp.id }, lp, ' Loop'),
        B('↑', 'Move up route', () => rtMove(f.routes, ri, -1, f), '', ri === 0), B('↓', 'Move down route', () => rtMove(f.routes, ri, 1, f), '', ri === f.routes.length - 1),
        B('Duplicate', 'Duplicate route', () => { f.routes.splice(ri + 1, 0, { name:r.name + ' (copy)', loop:r.loop, keys:r.keys.map(rtCopyKey) }); rtChange(f); }),
        B('Remove', 'Remove route', () => rtDel(f.routes, ri, f, 'Route «' + r.name + '»'), 'danger'))),
    sum,
    ...r.keys.map((k, i) => rtKeyView(f, r, ri, k, i)),
    h('div', { class:'btnrow bmbar' }, h('button', { type:'button', class:'btn sm', onclick: () => rtAddKey(f, r) }, '+ Add keyframe')));
}
function rtFileView(f){
  const n = f.routes.length;
  const dirtyTag = h('span', { class:'tag', hidden:!f.dirty }, f.isNew ? 'new, not saved' : 'not saved');
  const canDisk = cfgDir && hasFS;
  const sv = h('button', { type:'button', class:'btn sm primary', disabled:!f.dirty, onclick: () => rtSave(f) }, svg('save'), canDisk ? 'Save' : 'Save (download)');
  const ds = h('button', { type:'button', class:'btn sm', disabled:!f.dirty, onclick: () => rtDiscard(f) }, 'Discard changes');
  const card = h('div', { class:'bmgrp grp rtgrp' + (f.dirty ? ' dirty' : '') },
    h('div', { class:'sub' }, h('h3', {}, 'Map ' + f.map.replace(/_/g, ' ')), h('span', { class:'bmtags' }, dirtyTag, h('span', { class:'tag ok' }, n + ' route(s)'))),
    h('p', { class:'hint bmfile' }, 'Bookmarks\\' + f.name + (f.bad ? ' · ' + f.bad + ' invalid keyframe(s) (removed when saving)' : '')),
    n ? f.routes.map((r, ri) => rtRouteView(f, r, ri)) : h('p', { class:'hint' }, 'No routes.'),
    h('div', { class:'btnrow bmbar' },
      h('button', { type:'button', class:'btn sm', onclick: () => { f.routes.push({ name:'Route ' + (f.routes.length + 1), loop:false, keys:[] }); rtChange(f); } }, '+ Nuevo recorrido'), sv, ds,
      h('button', { type:'button', class:'btn sm', onclick: () => { triggerDownload(rtSerialize(f), f.name); toast('Exported ' + f.name); } }, svg('down'), 'Export')));
  bmMarkFns.push(() => { dirtyTag.hidden = !f.dirty; card.classList.toggle('dirty', f.dirty); sv.disabled = !f.dirty; ds.disabled = !f.dirty; });
  return card;
}
function rtPaint(){
  const L = $('#rtList'); if(!L) return;
  const inp = h('input', { type:'file', accept:'.lua,text/plain', multiple:true, hidden:true });
  inp.addEventListener('change', async ev => { const fs = [...ev.target.files]; ev.target.value = ''; if(fs.length) await rtImport(fs); });
  const kids = [h('div', { class:'btnrow' },
    h('button', { type:'button', class:'btn sm', id:'rtNew', onclick: () => { rtForm = rtForm ? null : { map:'' }; bmPaint(); const x = $('#rtNewMap'); if(x) x.focus(); } }, '+ Recorridos de otro mapa…'),
    h('button', { type:'button', class:'btn sm', onclick: () => inp.click() }, svg('open'), 'Import file…'), inp)];
  if(rtForm){
    const nm = h('input', { type:'text', id:'rtNewMap', value:rtForm.map, list:'dl-maps', autocomplete:'off', spellcheck:'false', placeholder:'Map (e.g. Caucasus)', 'aria-label':'Nombre del mapa' });
    const go = () => { if(rtCreate(nm.value)){ rtForm = null; bmPaint(); derived(); } };
    nm.addEventListener('keydown', ev => { if(ev.key === 'Enter') go(); if(ev.key === 'Escape'){ rtForm = null; bmPaint(); } });
    kids.push(h('div', { class:'profrow bmform' }, nm, h('button', { type:'button', class:'btn primary', onclick:go }, 'Create'),
      h('button', { type:'button', class:'btn', onclick: () => { rtForm = null; bmPaint(); } }, 'Cancel')));
  }
  kids.push(...(rtFiles.length ? rtFiles.map(rtFileView) : [h('p', { class:'hint', id:'rtNone' }, 'No camera paths. Create them in the game with Touch Portal (Recorridos → «Añadir keyframe» in the free camera) or here with «Paths for another map…».')]));
  L.replaceChildren(...kids);
}
function rtSection(){
  return sec('bmrecorridos', 'Camera paths', 'Lists of keyframes of their own (separate from the bookmarks), one file per map. Each keyframe stores the position, the orientation (with roll) and the zoom, and the seconds it takes to reach it from the previous one: for the first, the trip from wherever the camera is and, when looping, also the leg from the last to the first. The camera passes through all of them on a smooth curve without stopping; without loop it starts and stops smoothly. In the game: Touch Portal → Recorridos («Añadir keyframe», «Reproducir», «Parar», «Bucle»…). Moving an axis during the path releases it; with target tracking on, the camera looks at the aircraft. The mod reloads the file when you save it here, even during a mission.',
    h('div', { id:'rtList' }));
}
/* =====================================================================
   Cabecera, raíl, cajón, panel de curva y código, render principal
   ===================================================================== */
function updateCfgBtn(){
  const b = $('#btnCfg'); if(!b) return;
  const on = !!(cfgDir || pfDir) && !pfNeedsPerm;
  b.setAttribute('aria-pressed', String(on));
  b.replaceChildren(svg('folder'), pfNeedsPerm ? 'Reconnect Config folder…' : on ? 'DCS Config connected' : 'Connect DCS Config folder');
  b.title = 'Saved Games\\DCS\\Config' + (cfgDir ? ' (' + cfgDir.name + ')' : '');
}
function renderHeader(){
  const b = $('#btnCfg'); b.onclick = () => pfConnect(); updateCfgBtn();
  $('#tabs').replaceChildren(...[['mod', 'Camera6DOF (mod)'], ['bm', 'Marcadores y recorridos'], ['view', 'DCS View.lua / Server.lua']].map(([id, t]) =>
    h('button', { type:'button', class:'tab', role:'tab', 'aria-selected':String(ui.tab === id), id:'tab-' + id, 'data-tab':id, onclick: () => switchTab(id) }, t)));
  const kbd = h('span', { class:'kbd', 'aria-hidden':'true' }, isMac ? '⌘S' : 'Ctrl S');
  const A = $('#actions');
  if(ui.tab === 'mod'){
    A.replaceChildren(
      h('button', { type:'button', class:'btn', id:'btnOpen', title:'Open an existing Camera6DOF.lua', onclick:openFile }, svg('open'), 'Open file…'),
      h('button', { type:'button', class:'btn', id:'btnDownload', title:'Download a copy as Camera6DOF.lua', onclick:download }, svg('down'), 'Download'),
      h('button', { type:'button', class:'btn', id:'btnReset', title:'Back to the mod defaults', onclick:resetDefaults }, svg('reset'), 'Defaults'),
      h('button', { type:'button', class:'btn primary', id:'btnSave', title:'Save the changes to the open file', onclick:saveFile }, svg('save'), 'Save', kbd));
  } else if(ui.tab === 'bm'){
    A.replaceChildren(
      h('button', { type:'button', class:'btn', id:'bmExportTop', title:'Download all bookmark files', onclick:bmExportAll }, svg('down'), 'Export all'),
      h('button', { type:'button', class:'btn primary', id:'bmSaveAll', title:cfgDir ? 'Save all changed bookmark files' : 'No folder connected: download the changed files', onclick:bmSaveAll }, svg('save'), cfgDir ? 'Save all' : 'Save (download)', kbd));
  } else {
    A.replaceChildren(
      h('button', { type:'button', class:'btn', id:'vwDownload', onclick: () => vwDownload(vwKind) }, svg('down'), 'Download'),
      h('button', { type:'button', class:'btn primary', id:'vwSave', title:vwDest === 'inst' ? 'Save to Config\\View of the DCS installation (with a backup of the original)' : 'Save the full copy to Saved Games\\DCS\\Config\\View', onclick: () => vwSave(vwKind) }, svg('save'), vwDest === 'inst' ? 'Save to installation' : 'Save copy', kbd));
  }
  renderDock();
}
function renderDock(){
  $('#dock').replaceChildren(...[
    h('span', { class:'pill', id:'dockPill' }, h('i'), h('span', {}, '')),
    h('span', { class:'spacer' }),
    ui.tab === 'mod' ? h('button', { type:'button', class:'btn', id:'btnSheet', 'aria-haspopup':'dialog', onclick: () => openSheet(true) }, svg('curve'), 'Curve and code') : null,
    h('button', { type:'button', class:'btn primary', id:'dockSave', onclick: () => ui.tab === 'mod' ? saveFile() : ui.tab === 'bm' ? bmSaveAll() : vwSave(vwKind) }, svg('save'), ui.tab === 'mod' ? 'Save' : ui.tab === 'bm' ? 'Save all' : vwDest === 'inst' ? 'Save to installation' : 'Save copy')].filter(Boolean));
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
  const items = ui.tab === 'mod' ? MOD_SECS : ui.tab === 'bm' ? [['bmarchivos', 'Files'], ['bmlibre', 'Free camera (F11)'], ['bmobjeto', 'Onboard'], ['bmrecorridos', 'Routes']] : (vwKind === 'Server' ? [['conexion', 'File'], ['parametros', 'Parameters'], ['cabeza', 'Head limits'], ['changes', 'Changes']] : [['conexion', 'File'], ['parametros', 'Parameters'], ['changes', 'Changes']]);
  $('#rail').replaceChildren(...items.map(([id, t]) =>
    h('a', { href:'#sec-' + id, 'data-id':id, onclick: e => { e.preventDefault(); const s = $('#sec-' + id); if(s) s.scrollIntoView({ block:'start' }); } },
      h('span', {}, t), ui.tab !== 'view' ? h('span', { class:'dot', hidden:true, title:'Unsaved changes' }) : h('span', { class:'cnt', hidden:true }))));
}
function updateRail(){
  for(const a of $$('#rail a')){
    const id = a.dataset.id, d = a.lastChild;
    if(ui.tab === 'mod'){ const dirty = secDirty(id); d.hidden = !dirty; const s = $('#sec-' + id); if(s) s.classList.toggle('dirty', dirty); }
    else if(ui.tab === 'bm'){ const k = id === 'bmlibre' ? 'free' : id === 'bmobjeto' ? 'obj' : null; const dirty = id === 'bmrecorridos' ? rtDirty() : !!(k && bmGroups && bmGroups.some(g => g.kind === k && g.dirty)); d.hidden = !dirty; const s = $('#sec-' + id); if(s) s.classList.toggle('dirty', dirty); }
    else if(id === 'changes'){ const F = VW[vwKind]; const n = F.cur == null ? 0 : vwChangeList(vwKind).length + vwCustom(vwKind).length; d.hidden = !n; d.textContent = n; }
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
      window.showOpenFilePicker ? null : note('warn', 'info', 'Your browser cannot save directly over the file (use Chrome or Edge for that). With this one you can open the file and «Download».'),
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
  if(ui.tab === 'bm') m.append(h('footer', { class:'foot', id:'foot' }, 'When saving a bookmark file, the first time one that was not from Camera6DOF is rewritten, a copy is kept as .c6d_backup. Without a connected folder, «Save» downloads the file: copy it to Saved Games\\DCS\\Config\\View\\Bookmarks\\terrains (F11), \\CameraObject (onboard) or, for camera paths, to Bookmarks. ', h('span', { class:'hint' }, 'Shortcut: Ctrl/Cmd+S saves everything.')));
  else m.append(h('footer', { class:'foot', id:'foot' }, ui.tab === 'mod'
    ? [h('span', {}, 'When saving, the file is rewritten in full with every value explicit; '), h('b', {}, 'comments are lost'), ' that you had written by hand. Options this configurator does not know are kept. Made for Camera6DOF v0.31.0 (negative curves and buttons need recent versions of the mod). ', h('span', { class:'hint' }, 'Shortcut: Ctrl/Cmd+S saves.')]
    : ['Here the text of your copy is kept as is (comments, functions and unknown parameters): only the values you change are replaced. The installation file is only modified if you choose «Save to: DCS installation» (the original is saved first as .c6d_original). Changes to View.lua and Server.lua belong to the game, not the mod, and apply when DCS restarts. Made for Camera6DOF v0.31.0. ', h('span', { class:'hint' }, 'Shortcut: Ctrl/Cmd+S saves.')]));
  m.append(h('p', { class:'foot', id:'credit' }, 'Camera6DOF by Deliverator. May be redistributed crediting the author; commercial use is not allowed without contacting the author first (CC BY-NC 4.0).'));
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
  const s = E('svg', { viewBox:'0 0 ' + CW + ' ' + CH, class:'curve', id:'curve', role:'img', 'aria-label':'Response curve: input from 0 to 1 horizontally, output from 0 to 1 vertically' });
  for(const v of [0, .25, .5, .75, 1]){
    s.append(E('line', { class:'gr', x1:CX(v), x2:CX(v), y1:CY(0), y2:CY(1) }), E('line', { class:'gr', x1:CX(0), x2:CX(1), y1:CY(v), y2:CY(v) }));
    const tx = E('text', { x:CX(v), y:CY(0) + 14, 'text-anchor':'middle' }); tx.textContent = v; s.append(tx);
    const ty = E('text', { x:CL - 6, y:CY(v) + 4, 'text-anchor':'end' }); ty.textContent = v; s.append(ty);
  }
  sc.dz = E('rect', { class:'dz', y:CY(1), height:PH, x:CX(0) }); sc.ref = E('line', { class:'ref', x1:CX(0), y1:CY(0), x2:CX(1), y2:CY(1) });
  sc.ln = E('path', { class:'ln' }); sc.pl = E('line', { class:'pl' }); sc.pr = E('circle', { class:'pr', r:4.5 });
  s.append(sc.dz, sc.ref, E('line', { class:'ax', x1:CX(0), x2:CX(1), y1:CY(0), y2:CY(0) }), E('line', { class:'ax', x1:CX(0), x2:CX(0), y1:CY(0), y2:CY(1) }), sc.ln, sc.pl, sc.pr);
  const xt = E('text', { x:CX(.5), y:CH - 3, 'text-anchor':'middle' }); xt.textContent = 'Input (axis deflection)';
  const yt = E('text', { x:10, y:CY(.5), 'text-anchor':'middle', transform:'rotate(-90 10 ' + CY(.5) + ')' }); yt.textContent = 'Output';
  s.append(xt, yt);

  sc.sel = h('select', { id:'curveSel', 'aria-label':'Show the curve of' });
  sc.sel.addEventListener('change', () => { ui.curve = sc.sel.value; updateCurve(); });
  const probe = h('input', { type:'range', min:0, max:1, step:0.01, id:'probe', 'aria-label':'Try an input deflection', value:ui.probe });
  probe.addEventListener('input', () => { ui.probe = +probe.value; updateCurve(); });
  sc.read1 = h('span'); sc.read2 = h('span'); sc.curveSub = h('small', { id:'curveSub' });
  const curveBox = h('div', { class:'mfd' }, h('div', { class:'mfd-h' }, h('span', {}, 'Response curve'), sc.curveSub), s,
    h('div', { class:'readout', role:'status' }, sc.read1, sc.read2),
    h('div', { class:'keys' }, h('label', { for:'curveSel' }, 'Curve of'), sc.sel, h('span', { class:'sp' }), h('label', { for:'probe' }, 'Try'), probe));

  sc.pre = h('pre', { class:'codebox', id:'preview', tabindex:'0', 'aria-label':'Camera6DOF.lua code' });
  sc.tg = h('button', { type:'button', id:'cvGen', 'aria-pressed':'true', onclick: () => { ui.codeView = 'gen'; updateCode(); } }, 'Generated');
  sc.ta = h('button', { type:'button', id:'cvCur', 'aria-pressed':'false', onclick: () => { ui.codeView = 'saved'; updateCode(); } }, 'Current');
  const copy = h('button', { type:'button', id:'btnCopy', onclick: async () => {
    const t = ui.codeView === 'gen' ? toLua(state) : toLua(saved);
    try{ await navigator.clipboard.writeText(t); toast('Code copied'); }
    catch(e){ const x = h('textarea', { style:'position:fixed;opacity:0' }); x.value = t; document.body.append(x); x.select(); let ok = false; try{ ok = document.execCommand('copy'); }catch(_){} x.remove(); toast(ok ? 'Code copied' : 'Select the code and copy with Ctrl+C'); }
  } }, 'Copy');
  sc.sub = h('small', {});
  const codeBox = h('div', { class:'mfd code' }, h('div', { class:'mfd-h' }, h('span', {}, 'Camera6DOF.lua'), sc.sub), sc.pre, h('div', { class:'keys' }, sc.tg, sc.ta, h('span', { class:'sp' }), copy));
  $('#scope').replaceChildren(h('div', { class:'sheet-h' }, h('span', {}, 'Curve and code'), h('button', { type:'button', class:'btn sm', id:'sheetClose', onclick: () => openSheet(false) }, 'Close')), curveBox, codeBox);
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
  sc.read1.textContent = 'Dead zone ' + fmt(dz) + '  ·  Curve ' + fmt(ex);
  sc.read2.textContent = 'Input ' + px.toFixed(2) + ' → output ' + py.toFixed(2) + speed;
  $('#probe').style.setProperty('--p', px * 100 + '%'); $('#probe').style.setProperty('--f', px);
  sc.curveSub.textContent = k === 'global' ? 'Global values' : AXIS_INFO.find(a => a[0] === k)[1];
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
  sc.sub.textContent = showGen ? (n ? 'generated · ' + n + (n === 1 ? ' line different' : ' lines different') + ' from what is saved' : 'generated · same as saved') : 'current · the last opened or saved';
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
    dirty = modDirty(); label = 'File: ' + (fileName || '(none open)');
    txt = dirty ? 'Unsaved changes' : loadedFromFile ? 'Saved' : 'Defaults';
  } else if(ui.tab === 'bm'){
    dirty = bmDirty(); label = 'Bookmarks: ' + (cfgDir ? cfgDir.name + '\\View\\Bookmarks' : 'no folder connected');
    txt = dirty ? 'Unsaved changes' : 'No changes';
  } else {
    const F = VW[vwKind]; dirty = F.dirty; label = 'File: ' + VW_FILES[vwKind];
    txt = dirty ? 'Unsaved changes' : F.cur == null ? 'Not loaded' : F.savedText != null ? 'Copy saved' : 'Original';
  }
  short = dirty ? 'Not saved' : txt;
  st.replaceChildren(h('span', {}, h('b', {}, label)), h('span', { class:'pill' + (dirty ? ' dirty' : '') }, h('i'), txt));
  const dp = $('#dockPill'); if(dp){ dp.className = 'pill' + (dirty ? ' dirty' : ''); dp.lastChild.textContent = short; dp.title = label; }
  document.title = ((modDirty() || vwAnyDirty() || bmDirty()) ? '● ' : '') + 'Camera6DOF · Configurator';
}
function updateActions(){
  if(ui.tab !== 'view') return;
  const none = VW[vwKind].cur == null;
  for(const id of ['vwSave', 'vwDownload', 'dockSave']){ const b = $('#' + id); if(b) b.disabled = none; }
}
const CW_BTN = [
  ['shift', 'Shift button'],
  ['boost.move.button', 'Boosted translation speed'], ['boost.turn.button', 'Boosted rotation speed'],
  ['speed_step.move.up', 'Raise translation speed'], ['speed_step.move.down', 'Lower translation speed'],
  ['speed_step.turn.up', 'Raise rotation speed'], ['speed_step.turn.down', 'Lower rotation speed'],
  ['level.button', 'Level with the horizon'], ['track.button', 'Target tracking'], ['sticky.button', 'Sticky tracking'], ['autozoom.button', 'Auto zoom'], ['group_fit.button', 'Group framing'], ['shake.button', 'Handheld camera'], ['chase.button', 'Aircraft view'],
  ['bookmarks.save', 'Bookmark: save'], ['bookmarks.next', 'Bookmark: next'], ['bookmarks.prev', 'Bookmark: previous'], ['bookmarks.delete', 'Bookmark: delete'],
  ['views.f2', 'F2 view'], ['views.object', 'RCtrl+F2 view'], ['views.free', 'F11 view'], ['views.orbit_free', 'Free orbit'], ['views.cockpit', 'Cabina'],
  ['views.next_aircraft', 'Next aircraft'], ['views.prev_aircraft', 'Previous aircraft'],
  ['instance.switch', 'Switch to the other instance'],
  ...[1, 2, 3, 4, 5, 6, 7, 8].map(i => ['tp_buttons.b' + i, 'Touch Portal ' + i])];
const CW_T = { axisOf:'Axis', minus:'(subtracts)', same:'⚠ Same control as: ', maybe:' (different devices that might match)',
  bar1:' control(s) assigned to several functions at once. One press or one axis would trigger all of them: ', barEnd:'' };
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

/* =====================================================================
   Campos de las opciones del mod, por su ruta (generado una vez desde ui_b.js; ahora se edita aqui).
   FLD['track.radius']() devuelve la fila del campo, enlazada a state.
   ===================================================================== */
const FLD = {
  'language': () => selField('language', 'Mod language', [['en', 'English'], ['es', 'Español']], 'Language of the on-screen notices and of the texts the mod sends to Touch Portal. The language of this configurator is changed at the top.'),
  'speed.move': () => numField('speed.move', 'Translation speed', 0, 500, 1, 'Metres per second at full axis. The slider goes up to 500; the number box accepts up to 100000.', { unit:'m/s', hard:[0, 100000] }),
  'speed.turn': () => numField('speed.turn', 'Rotation speed', 0, 360, 1, 'Degrees per second at full axis. The slider goes up to 360; the number box, to 3600.', { unit:'°/s', hard:[0, 3600] }),
  'smoothing': () => numField('smoothing', 'Smoothing', 0, 1.5, 0.01, 'Seconds it takes to respond. 0 = no smoothing. The slider goes up to 1.5; the box, to 5.', { unit:'s', hard:[0, 5] }),
  'deadzone': () => numField('deadzone', 'Dead zone', 0, 0.5, 0.01, 'Central part of the axis that is ignored. The slider goes up to 0.5; the box accepts up to 0.95.', { hard:[0, 0.95] }),
  'expo': () => numField('expo', 'Curve (expo)', -1, 1, 0.01, '0 = linear. Positive: finer near the centre (1 = cubic). Negative: more sensitive near the centre (−1 = maximum).', { hard:[-1, 1] }),
  'zoom.mode': () => selField('zoom.mode', 'Mode', [['fov', 'Field of view'], ['off', 'Off']],
      'The axis changes the camera’s real FOV: smooth and proportional. «Off» removes the zoom even if an axis is assigned.', { id:'zoomMode', re:true }),
  'zoom.fov_rate': () => numField('zoom.fov_rate', 'Speed', 0.1, 4, 0.05, 'With the axis at full, the FOV is divided by e (~2.7) every 1/speed seconds. 1 = ~1 s; raise it for faster zoom.', { hard:[0.05, 10] }),
  'zoom.fov_min': () => numField('zoom.fov_min', 'Minimum FOV', 3, 60, 0.1, 'Maximum zoom (degrees). Lower = closer. 3° is the minimum DCS allows: below that the engine does not zoom further, even if View.lua is changed. Near 3° it is a strong telephoto: any shake shows, so raise the tracking stabilization and damping.', { unit:'°', hard:[3, 139] }),
  'zoom.fov_max': () => numField('zoom.fov_max', 'Maximum FOV', 30, 140, 1, 'Minimum zoom (degrees). DCS allows up to 140.', { unit:'°', hard:[4, 140] }),
  'boost.move.factor': () => numField('boost.move.factor', 'Multiplier', 0.1, 20, 0.1, '3 = three times faster. Less than 1 = slow mode. Slider from 0.1 to 20; the box accepts from 0.05.', { unit:'×', hard:[0.05, 20] }),
  'boost.move.ramp': () => numField('boost.move.ramp', 'Ramp', 0, 5, 0.05, 'Seconds to go from the normal to the boosted speed (0 = instantly). The slider goes up to 5; the box, to 10.', { unit:'s', hard:[0, 10] }),
  'boost.move.toggle': () => boolField('boost.move.toggle', 'Toggle (one press turns on, another turns off)', ''),
  'boost.turn.factor': () => numField('boost.turn.factor', 'Multiplier', 0.1, 20, 0.1, '2 = twice as fast.', { unit:'×', hard:[0.05, 20] }),
  'boost.turn.ramp': () => numField('boost.turn.ramp', 'Ramp', 0, 5, 0.05, 'Seconds to go from the normal to the boosted speed. The slider goes up to 5; the box, to 10.', { unit:'s', hard:[0, 10] }),
  'boost.turn.toggle': () => boolField('boost.turn.toggle', 'Toggle (one press turns on, another turns off)', ''),
  'level.toggle': () => boolField('level.toggle', 'Toggle (one press turns on, another turns off)', ''),
  'level.roll': () => boolField('level.roll', 'Force roll to 0', 'Untilted image.'),
  'level.pitch': () => boolField('level.pitch', 'Also force pitch (tilt) to 0', 'Look at the horizon.'),
  'level.rate': () => numField('level.rate', 'Levelling speed', 5, 720, 5, 'Degrees per second at which the camera straightens (maximum speed).', { unit:'°/s', hard:[5, 720] }),
  'level.smoothing': () => numField('level.smoothing', 'Smoothing', 0, 3, 0.05, 'Smoothing seconds, like the global one: levelling speeds up gradually when it starts and slows down gradually when it reaches the horizon or when you release the button. 0 = no smoothing. The slider goes up to 3; the box, to 5.', { unit:'s', hard:[0, 5] }),
  'track.toggle': () => boolField('track.toggle', 'Toggle (one press turns on, another turns off)', ''),
  'track.radius': () => numField('track.radius', 'Group radius', 20, 2000, 10, 'Two aircraft closer than this distance (chained) count as the same group and the camera points at its centre (default 100 m).', { unit:'m', hard:[20, 5000] }),
  'track.smoothing': () => numField('track.smoothing', 'Damping', 0, 2, 0.05, 'Damping seconds of the turn towards the target. Higher = smoother movement without jumps (with lag compensation the camera does not fall behind); it also smooths the turn when changing group. 0 = points instantly.', { unit:'s', hard:[0, 3] }),
  'track.stabilize': () => numField('track.stabilize', 'Stabilization', 0, 1, 0.05, 'Seconds of filtering of the target position. 0 (no filter) is the most stable in single player; raise it only if in multiplayer the aircraft arrive in jumps. Higher = more stable against jumps, but reacts a bit later to sharp turns.', { unit:'s', hard:[0, 2] }),
  'track.compensate': () => numField('track.compensate', 'Lag compensation', 0, 100, 5, 'The camera turns by itself with the speed at which the target moves and the damping only corrects what is missing: so you can set high damping (very smooth movement, no jumps) without the camera falling behind the aircraft. 100 % = no lag; 0 % = as in earlier versions (the smoother, the further behind).', { unit:'%', hard:[0, 100] }),
  'track.lead': () => numField('track.lead', 'Lead', 0, 1, 0.05, 'Lead seconds: the camera points where the target will be (estimated speed × this time), i.e. it leaves room ahead of the aircraft in the frame. 0 = centred. With lag compensation it is no longer needed to avoid falling behind.', { unit:'s', hard:[0, 2] }),
  'track.offset_frame': () => numField('track.offset_frame', 'Maximum framing offset', 0, 100, 5, 'How far pan / tilt can move the aircraft from the centre, in % of the way to the edge of the image (60 % = it can sit 60 % of the way from centre to edge). The same at any zoom: with a lot of zoom the aircraft never leaves the image. 0 = old mode in degrees (next field).', { unit:'%', hard:[0, 100] }),
  'track.offset_max': () => numField('track.offset_max', 'Maximum offset in degrees (old mode)', 0, 90, 1, 'Only if the previous field is 0: how many degrees pan / tilt can separate the aim from the target. With a lot of zoom a few degrees already take the aircraft out of the image.', { unit:'°', hard:[0, 90] }),
  'track.offset_return': () => numField('track.offset_return', 'Framing return', 0, 5, 0.1, 'Seconds the offset takes to return to the target when the axes are released. 0 = the offset stays.', { unit:'s', hard:[0, 10] }),
  'track.rate': () => numField('track.rate', 'Maximum turn rate', 10, 720, 10, 'Maximum turning speed towards the target.', { unit:'°/s', hard:[5, 720] }),
  'track.approach': () => numField('track.approach', 'Look-ahead (approaching aircraft)', 0, 10, 0.5, 'The target is the aircraft that will be closest to the camera within these seconds, according to its speed: those approaching (about to enter the display box) are preferred to those already moving away. 0 = current distance only.', { unit:'s', hard:[0, 15] }),
  'track.switch_margin': () => numField('track.switch_margin', 'Margin to change target', 0, 60, 5, 'At similar distances the current target is kept: another group must be at least this percentage closer (counting the look-ahead) to switch. Also, a newly chosen target is kept for 2 s.', { unit:'%', hard:[0, 90] }),
  'track.hop_hold': () => numField('track.hop_hold', 'Group picked with «next aircraft»', 0, 60, 1, 'In F11, «next/previous aircraft» locks that group as the target for these seconds and then automatic selection returns. 0 = until tracking is turned off. With sticky tracking it stays for good.', { unit:'s', hard:[0, 600] }),
  'sticky.toggle': () => boolField('sticky.toggle', 'Toggle (one press turns on, another turns off)', ''),
  'autozoom.toggle': () => boolField('autozoom.toggle', 'Toggle (one press turns on, another turns off)', ''),
  'autozoom.auto': () => boolField('autozoom.auto', 'Always with tracking', 'Active whenever tracking is on, no button needed.'),
  'autozoom.strength': () => numField('autozoom.strength', 'Strength', 0, 100, 5, '0 % = no effect (the on-screen size changes with distance as usual). 100 % = the target always takes up the same size. In between, the size varies with distance, but less (50 % ≈ at twice the distance it looks 70 % of the size).', { unit:'%', hard:[0, 100] }),
  'autozoom.smoothing': () => numField('autozoom.smoothing', 'Smoothing', 0, 5, 0.1, 'Smoothing seconds of the zoom change.', { unit:'s', hard:[0, 10] }),
  'group_fit.toggle': () => boolField('group_fit.toggle', 'Toggle (one press turns on, another turns off)', ''),
  'group_fit.auto': () => boolField('group_fit.auto', 'Always with tracking', 'Active whenever tracking is on, no button needed.'),
  'autozoom.fit': () => numField('autozoom.fit', 'Maximum group size', 0, 100, 5, 'Central percentage of the image the whole group must fit in. Opens fast and closes with the auto zoom smoothing. 0 = disabled.', { unit:'%', hard:[0, 100] }),
  'shake.toggle': () => boolField('shake.toggle', 'Toggle (one press turns on, another turns off)', ''),
  'shake.amplitude': () => numField('shake.amplitude', 'Yaw', 0, 3, 0.05, 'Sway amplitude in degrees (pitch and yaw; roll, half).', { unit:'°', hard:[0, 10] }),
  'shake.position': () => numField('shake.position', 'Position', 0, 2, 0.05, 'Amplitude of the position sway in metres.', { unit:'m', hard:[0, 10] }),
  'shake.frequency': () => numField('shake.frequency', 'Rhythm', 0.05, 2, 0.05, 'Main frequency of the movement. Low = slow and smooth; high = nervous.', { unit:'Hz', hard:[0.02, 5] }),
  'shake.ramp': () => numField('shake.ramp', 'Fade in / out', 0, 5, 0.1, 'Seconds for the effect to appear and disappear when pressing the button.', { unit:'s', hard:[0, 10] }),
  'shake.onboard_gain': () => numField('shake.onboard_gain', 'Onboard: mount give', 0, 3, 0.05, 'In the onboard view the handheld camera is different: the camera sits on a mount that gives with the aircraft’s acceleration (pulls, turns, turbulence) and bounces. Degrees of yaw and pitch per g above or below 1. 0 = no effect.', { unit:'°/g', hard:[0, 10] }),
  'shake.onboard_frequency': () => numField('shake.onboard_frequency', 'Onboard: mount stiffness', 0.5, 8, 0.1, 'Natural frequency of the mount: low = soft and slow; high = stiff and fast.', { unit:'Hz', hard:[0.2, 15] }),
  'shake.onboard_damping': () => numField('shake.onboard_damping', 'Onboard: damping', 0.05, 1.5, 0.05, 'How much the mount bounces: low = bounces several times; 1 = returns without bouncing.', { unit:'', hard:[0.02, 2] }),
  'chase.toggle': () => boolField('chase.toggle', 'Toggle (one press turns on, another turns off)', ''),
  'chase.distance': () => numField('chase.distance', 'Starting distance', 5, 500, 1, 'Metres from the aircraft to the camera.', { unit:'m', hard:[5, 5000] }),
  'chase.elevation': () => numField('chase.elevation', 'Starting height', -80, 80, 1, 'Degrees above the aircraft (negative = below).', { unit:'°', hard:[-80, 80] }),
  'chase.azimuth': () => numField('chase.azimuth', 'Starting angle', -180, 180, 5, '180 = behind, 0 = in front, 90 = to the right.', { unit:'°', hard:[-180, 180] }),
  'chase.frame': () => selField('chase.frame', 'Reference', [['heading', 'Aircraft heading'], ['world', 'Fixed to the map'], ['attitude', 'The whole aircraft (including its roll)']], 'With «Aircraft heading» the camera stays behind even when the aircraft turns, without banking with it.'),
  'chase.lag': () => numField('chase.lag', 'Lag', 0, 3, 0.05, 'Seconds with which the camera follows the aircraft’s turns. 0 = rigid.', { unit:'s', hard:[0, 10] }),
  'chase.orbit_rate': () => numField('chase.orbit_rate', 'Orbit speed', 1, 180, 1, 'Degrees per second at full axis.', { unit:'°/s', hard:[1, 360] }),
  'chase.zoom_rate': () => numField('chase.zoom_rate', 'Approach speed', 0.05, 3, 0.05, 'Factor per second with the forward axis at full.', { hard:[0.05, 10] }),
  'chase.min_distance': () => numField('chase.min_distance', 'Minimum distance', 1, 200, 1, '', { unit:'m', hard:[1, 1000] }),
  'chase.max_distance': () => numField('chase.max_distance', 'Maximum distance', 100, 10000, 50, '', { unit:'m', hard:[10, 50000] }),
  'chase.onboard_speed': () => numField('chase.onboard_speed', 'Onboard: camera movement speed', 0.5, 30, 0.5, 'With the object view button (onboard), the camera is fixed on the aircraft, at its bookmarks (those of the DCS object view). The axes move it relative to the aircraft: metres per second at full axis.', { unit:'m/s', hard:[0.1, 200] }),
  'chase.onboard_turn': () => numField('chase.onboard_turn', 'Onboard: rotation speed', 5, 180, 5, 'Degrees per second at full axis when rotating the onboard camera relative to the aircraft.', { unit:'°/s', hard:[1, 360] }),
  'views.buttons': () => selField('views.buttons', 'What the buttons do', [['select', 'Pick and take (like Touch Portal)'], ['direct', 'Direct (as before v0.12.0)']], '«Pick and take»: next / previous aircraft and next / previous bookmark only PICK (the aircraft, the F11 bookmark; the selection shows in Touch Portal); F2 = Orbit (chase of the picked aircraft), RCtrl+F2 = Onboard (at the picked onboard camera) and F11 = Free (to the picked bookmark; with tracking, the target is the picked aircraft). «Direct»: each button moves the camera when pressed, as described below.'),
  'views.cockpit_exit': () => boolField('views.cockpit_exit', 'Cockpit mode: leave to onboard at the stops', 'Pushing against a cockpit stop switches the camera to the F11 onboard view (it stays attached to the aircraft and turns with it) from where it is, and going back inside the cockpit box returns to the cockpit. Off, the camera stays at the stop. The exterior model and outside sound are noticeable in the switch.'),
  'view_transition.duration': () => numField('view_transition.duration', 'Aircraft view travel', 0, 30, 0.1, 'When turning on the aircraft view or changing aircraft, the camera travels smoothly to it during these seconds (up to 1 km). 0 = instant jump.', { unit:'s', hard:[0, 30] }),
  'view_transition.duration_long': () => numField('view_transition.duration_long', 'Long travel', 0, 60, 0.1, 'Duration when the aircraft is at the maximum distance. Between 1 km and the maximum distance the duration grows gradually from the one above up to this one, so long trips are not too fast. Same as the one above = always the same duration.', { unit:'s', hard:[0, 60] }),
  'view_transition.max_distance': () => numField('view_transition.max_distance', 'Maximum travel distance', 100, 50000, 100, 'Further than this, the camera jumps to the aircraft without travelling.', { unit:'m', hard:[10, 100000] }),
  'instance.autostart': () => boolField('instance.autostart', 'Let DCS launch the watcher (not recommended)', 'If enabled, DCS launches the watcher when it opens, without needing Camera6DOF-SwitchHelper.cmd. It may freeze DCS for a few seconds at startup and does not work on every installation.', { stack:true, on:'DCS launches it', off:'You start it' }),
  'bookmarks.duration': () => numField('bookmarks.duration', 'Transition duration', 0, 5, 0.1, 'Seconds the camera takes to reach the bookmark (zoom too). 0 = instant jump. Moving an axis during the trip cancels it.', { unit:'s', hard:[0, 30] }),
  'bookmarks.route_time': () => numField('bookmarks.route_time', 'Routes: segment of a new keyframe', 1, 30, 0.5, 'Seconds it takes to reach each keyframe you add to a camera path from Touch Portal (from the previous one; for the first, the trip from wherever the camera is). You can change it keyframe by keyframe later in the Paths section.', { unit:'s', hard:[0.2, 600] }),
  'device_patterns': () => chipList('device_patterns', 'Default devices', 'Parts of the device name, case-insensitive. Axes without their own «Device» use these.',
      DEVICE_HINTS.map(v => [v, v]), 'Empty list: the mod uses any device (except keyboard and mouse).'),
  'cockpit_release': () => boolField('cockpit_release', 'Outside F11, leave the axes and buttons to DCS', 'The mod only moves the camera in the free camera (F11). Outside it (cockpit, F2 and other DCS views, map) it keeps «stealing» the axes and buttons of its controllers, unless this is on: half a second after leaving F11 it releases them and DCS receives them as if the mod were not there; on returning to F11 it takes them again. Meanwhile, the mod’s buttons do nothing (Touch Portal does work).', { on:'Yes', off:'No' }),
  'enabled': () => boolField('enabled', 'Mod enabled', 'Unticking disables the control without uninstalling anything.'),
  'debug.overlay': () => boolField('debug.overlay', 'On-screen overlay (debug)', 'Mod messages over the game (axis readings, warnings, speed, view…). When off, the mod shows no text on screen at all (for production); warnings go to the log. Off by default.', { on:'Visible', off:'Hidden' }),
  'debug.record': () => boolField('debug.record', 'Recorder: record every mission', 'Records, frame by frame, what the mod reads from DCS and what it does, in Logs\\Camera6DOF_Rec_<date>.c6r (useful to diagnose bugs: send it along with the logs). Can also be turned on and off from Touch Portal (Camera → Recorder action). About 5-20 MB per minute.', { on:'Yes', off:'No' }),
  'debug.record_minutes': () => numField('debug.record_minutes', 'Recorder: maximum minutes', 1, 60, 1, 'Each recording stops by itself when it reaches this time.', { unit:'min', hard:[1, 120] }),
  'debug.record_radius': () => numField('debug.record_radius', 'Recorder: aircraft radius', 1000, 50000, 500, 'Aircraft closer than this distance to the camera are recorded (other objects, within 3 km).', { unit:'m', hard:[1000, 100000] }),
  'debug.record_keep': () => numField('debug.record_keep', 'Recorder: recordings kept', 1, 100, 1, 'When a new recording starts, the oldest ones in Logs are deleted and at most this many remain (counting the new one).', { hard:[1, 500] }),
  'udp_port': () => numField('udp_port', 'Instance base port', 1024, 65535, 1, 'Remote control (Touch Portal) listens on this number + 100 (47713 with 47613). If you run several DCS instances at once, each one (each Saved Games folder) needs a different number. This value is the one of the configuration you are editing. Since v0.16.0 the mod no longer opens this port or this + 200 (its two parts talk without UDP).', { hard:[1024, 65535] }),
};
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
  btn.textContent = kind === 'axis' ? 'Move the axis…' : 'Press the button…'; btn.classList.add('listen');
  const stop = () => { btn.textContent = old; btn.classList.remove('listen'); nxListen = null; clearTimeout(tm); };
  const tm = setTimeout(() => { stop(); if(!nxPads().length) toast('The browser sees no controller: press a button on the controller first, or assign it by hand'); }, 15000);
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
    p.axes.forEach((v, i) => { if(Math.abs(v) > 0.5 && Math.abs(v - (nxPrev[pi].a[i] || 0)) > 0.01) NX.last = nm + ' · ' + (nxAxisName(p, i) || 'axis ' + i); });
    p.buttons.forEach((b, i) => { if(b.pressed && !(nxPrev[pi].b[i] > 0.5)) NX.last = nm + ' · ' + (nxBtnName(p, i) || 'button ' + i); });
  });
  nxPrev = S;
}
function nxPadStatus(){
  const bar = $('#padBar'); if(!bar) return;
  const P = nxPads(); let t, ok = false;
  if(!navigator.getGamepads) t = 'This browser cannot read controllers: axes and buttons are assigned by hand. With Chrome or Edge you assign them by moving them.';
  else if(nxPadErr || (window.top !== window.self && !P.length)) t = 'Embedded preview: the browser does not expose controllers here. Open the file directly in Chrome or Edge.';
  else if(!P.length) t = 'To assign by moving: press a button on each controller with this window active (the browser cannot see them until then).';
  else { ok = true; t = 'Controllers: ' + P.map(p => nxDcsName(p) || (nxPadName(p) + ' (not paired)')).join(' · ') + (nxModHeld() ? '   |   MODIFIER held' : '') + (NX.last ? '   |   last: ' + NX.last : ''); }
  if(bar.textContent !== t){ bar.textContent = t; bar.className = 'nxbar' + (ok ? ' ok' : ''); if(typeof measure === 'function') measure(); }
}
/* pregunta una vez que mando de DCS es un mando del navegador que no se ha podido emparejar */
function nxAskPair(p, cb){
  const d = h('dialog', { class:'nxdlg' });
  const taken = nxPads().filter(q => q !== p).map(nxDcsName).filter(Boolean);
  const close = name => { d.close(); d.remove(); if(name){ nxSetPair(p, name); cb(name); } };
  d.append(h('h3', { style:'margin:0 0 6px;font:700 19px var(--fh)' }, 'Which controller is this?'),
    h('p', { class:'nxsub' }, 'The browser calls it «' + nxPadName(p) + '». Choose its name in DCS (you are only asked once):'),
    ...NX.devs.map(x => h('label', { class:'nxdev' }, h('input', { type:'radio', name:'nxpair', onchange: () => close(x.name) }), h('div', {}, h('b', {}, x.name), h('small', {}, x.axes.length + ' axes · ' + x.btns.length + ' buttons' + (taken.includes(x.name) ? ' · already paired with another one' : ''))))),
    h('div', { class:'nxfoot' }, h('span'), h('button', { type:'button', class:'btn', onclick: () => close(null) }, 'Cancel')));
  document.body.append(d); d.showModal();
}
/* =====================================================================
   Configurador nuevo (nx): Marcadores y DCS con el mismo esquema que el resto.
   La logica (leer, escribir, mover, deshacer) es la de ui_bm.js, ui_rt.js, ui_d.js y ui_hd.js; aqui solo va la pintura:
   se elige un archivo (mapa, avion) con fichas, cada elemento es una fila corta y sus campos se abren con «Editar».
   ===================================================================== */
NX.bm = { free:null, obj:null, rt:null, form:null };       // archivo elegido de cada tipo y formulario de archivo nuevo abierto
NX.hd = null;                                              // avion elegido en «Cabeza en cabina»
const NXO = new WeakSet();                                 // filas abiertas (marcadores, recorridos, keyframes)
const nxR = (v, d) => String(+(+v).toFixed(d));
const nxSp = s => String(s).replace(/_/g, ' ');

/* ---------- piezas comunes ---------- */
function nxBmEnsure(){
  if(bmGroups !== null) return;
  if(cfgDir && !bmErr){ if(!bmLoading) bmRefresh(); } else bmGroups = [];
}
function nxBmTop(){
  const k = [];
  if(!hasFS) k.push(note('warn', 'info', BM.noFS));
  else if(!cfgDir) k.push(note('warn', 'info', h('div', {}, BM.needDir), h('div', { class:'btnrow' }, h('button', { type:'button', class:'btn primary', onclick:pfConnect }, svg('folder'), pfNeedsPerm ? 'Reconnect folder (permission)…' : 'Connect Config folder…'))));
  if(bmErr) k.push(note('err', 'warn', bmErr));
  return k;
}
/* fichas para elegir un archivo */
function nxPick(list, cur, label, count, onPick, addLabel, onAdd, addOn){
  return h('div', { class:'nxpick', role:'group' },
    ...list.map(x => h('button', { type:'button', class:'nxpk', 'aria-pressed':String(x === cur), onclick: () => onPick(x) },
      label(x), h('small', {}, String(count(x))), x.dirty ? h('span', { class:'nxdot', title:'With unsaved changes' }) : null)),
    addLabel ? h('button', { type:'button', class:'nxpk add', 'aria-pressed':String(!!addOn), onclick:onAdd }, addLabel) : null);
}
function nxNewForm(ph, listId, hint, onOk, onCancel){
  const nm = h('input', { type:'text', id:'nxNewName', list:listId, autocomplete:'off', spellcheck:'false', placeholder:ph, 'aria-label':ph });
  nm.addEventListener('keydown', ev => { if(ev.key === 'Enter') onOk(nm.value); if(ev.key === 'Escape') onCancel(); });
  return h('div', { class:'nxform' },
    h('div', {}, nm, h('button', { type:'button', class:'btn primary', id:'nxNewOk', onclick: () => onOk(nm.value) }, 'Create'), h('button', { type:'button', class:'btn', onclick:onCancel }, 'Cancel')),
    hint ? h('p', { class:'nxsub' }, hint) : null);
}
const nxB = (t, tip, fn, cls, dis) => h('button', { type:'button', class:'btn sm' + (cls ? ' ' + cls : ''), title:tip, 'aria-label':tip, disabled:dis, onclick:fn }, t);
function nxToggle(obj, what){
  const open = NXO.has(obj);
  return h('button', { type:'button', class:'btn sm nxtog', 'aria-expanded':String(open), 'aria-label':(open ? 'Close ' : 'Edit ') + what, onclick: () => { if(open) NXO.delete(obj); else NXO.add(obj); renderMain(); } }, open ? 'Close' : 'Edit');
}
/* barra de un archivo: anadir, descartar, exportar y su ruta */
function nxFileBar(o){
  const tag = h('span', { class:'nxtag warn', hidden:!o.f.dirty }, 'not saved');
  const ds = h('button', { type:'button', class:'btn sm', disabled:!o.f.dirty, onclick:o.discard }, 'Discard changes');
  bmMarkFns.push(() => { tag.hidden = !o.f.dirty; ds.disabled = !o.f.dirty; });
  return h('div', { class:'nxfbar' },
    h('button', { type:'button', class:'btn sm primary', id:o.addId, onclick:o.add }, o.addLabel), ds,
    h('button', { type:'button', class:'btn sm', onclick:o.exp }, svg('down'), 'Export'),
    h('span', { class:'nxpath' }, o.path), tag);
}

/* ---------- marcadores (camara libre y a bordo) ---------- */
function nxBmSum(g, e){
  if(!e.pos) return e.legacy ? 'old format: the mod converts it when it is used' : 'no valid position';
  const a = bmAngles(e.dir), zoom = e.fov === undefined ? '' : ' · zoom ' + nxR(e.fov, 1) + '°';
  return g.kind === 'free'
    ? 'altitude ' + nxR(e.pos[1] * 1000, 0) + ' m · heading ' + nxR(a.hd, 0) + '°' + zoom
    : 'Forward ' + nxR(e.pos[0] * 1000, 2) + ' · up ' + nxR(e.pos[1] * 1000, 2) + ' · right ' + nxR(e.pos[2] * 1000, 2) + ' m' + zoom;
}
function nxBmRow(g, e, i){
  const free = g.kind === 'free', open = NXO.has(e) && !!e.pos, n = i + 1;
  const nm = h('input', { type:'text', value:e.name, 'aria-label':'Name of bookmark ' + n, autocomplete:'off', spellcheck:'false', class:'nxname' });
  nm.addEventListener('input', () => { if(e.name === nm.value) return; e.name = nm.value; bmTouch(g); });
  const sum = h('small', { class:'nxrsum' }, nxBmSum(g, e));
  bmMarkFns.push(() => { sum.textContent = nxBmSum(g, e); });
  const row = h('div', { class:'nxrow' + (open ? ' open' : '') },
    h('span', { class:'nxnum', title:free ? 'Number for «Go to bookmark N» (Touch Portal)' : 'Position in the list' }, String(n)), nm, sum,
    h('span', { class:'nxract' },
      nxB('↑', 'Move up bookmark ' + n, () => bmMove(g, i, -1), '', i === 0), nxB('↓', 'Move down bookmark ' + n, () => bmMove(g, i, 1), '', i === g.entries.length - 1),
      e.pos ? nxToggle(e, 'bookmark ' + n) : nxB('Remove', 'Remove the bookmark ' + n, () => bmDel(g, i), 'danger')));
  if(!open) return [row];
  const edge = h('input', { type:'text', value:bmEdge(e), class:'bmedge', autocomplete:'off', spellcheck:'false', 'aria-label':'Position in DCS format of bookmark ' + n });
  const P = k => v => { if(Math.abs(e.pos[k] * 1000 - v) < 1e-6) return; e.pos[k] = v / 1000; edge.value = bmEdge(e); edge.removeAttribute('aria-invalid'); bmTouch(g); };
  const A = k => v => { const a = bmAngles(e.dir); if(Math.abs(a[k] - v) < 1e-6) return; a[k] = v; e.dir = bmDir(a.hd, a.pt); edge.value = bmEdge(e); bmTouch(g); };
  const ang = bmAngles(e.dir);
  edge.addEventListener('change', () => {
    const p = bmParseEdge(edge.value);
    edge.setAttribute('aria-invalid', String(!p));
    if(!p){ toast('Format: -camera x y z -cameradir dx dy dz (position in km)'); return; }
    if(bmEdge({ pos:p.pos, dir:p.dir }) === bmEdge(e)) return;
    e.pos = p.pos; e.dir = p.dir; g.dirty = true; bmPaint(); derived();
  });
  return [row, h('div', { class:'nxedit' },
    h('div', { class:'nxgrid' },
      bmNum(free ? 'X (north)' : 'Forward', nxR(e.pos[0] * 1000, 2), 'any', P(0), { unit:'m' }),
      bmNum(free ? 'Altitude' : 'Up', nxR(e.pos[1] * 1000, 2), 'any', P(1), { unit:'m' }),
      bmNum(free ? 'Z (east)' : 'Right', nxR(e.pos[2] * 1000, 2), 'any', P(2), { unit:'m' }),
      bmNum(free ? 'Heading' : 'Heading (rel.)', nxR(ang.hd, 2), 'any', A('hd'), { unit:'°', min:-360, max:360 }),
      bmNum('Pitch', nxR(ang.pt, 2), 'any', A('pt'), { unit:'°', min:-90, max:90 }),
      bmNum('Zoom (FOV)', e.fov === undefined ? '' : nxR(e.fov, 2), 'any', v => { if(e.fov === v) return; e.fov = v; edge.value = bmEdge(e); bmTouch(g); }, { unit:'°', min:1, max:170 })),
    h('div', { class:'nxedge' }, h('span', {}, 'DCS format (km)'), edge,
      nxB('Copy', 'Copy the position to the clipboard (DCS format)', async () => { try{ await navigator.clipboard.writeText(bmEdge(e)); toast('Position copied'); }catch(err){ toast('Could not copy: ' + err.message); } }),
      nxB('Paste', 'Paste a position copied from DCS', async () => { try{ const t = await navigator.clipboard.readText(); edge.value = t.trim(); edge.dispatchEvent(new Event('change')); }catch(err){ edge.focus(); edge.select(); toast('Paste the position into the field with Ctrl+V'); } })),
    h('div', { class:'nxeact' }, nxB('Duplicate', 'Duplicate the bookmark ' + n, () => bmDup(g, i)), nxB('Remove', 'Remove the bookmark ' + n, () => bmDel(g, i), 'danger')))];
}
function nxBmKind(kind){
  nxBmEnsure();
  const free = kind === 'free', L = (bmGroups || []).filter(g => g.kind === kind);
  const g = L.find(x => x.name === NX.bm[kind]) || L[0] || null;
  NX.bm[kind] = g ? g.name : null;
  const form = NX.bm.form === kind, kids = nxBmTop();
  if(bmGroups === null){ kids.push(nxSub('Reading the bookmarks…')); return kids; }
  kids.push(nxPick(L, g, x => nxSp(x.label), x => x.entries.length, x => { NX.bm[kind] = x.name; NX.bm.form = null; renderMain(); },
    free ? '＋ Another map' : '＋ Another aircraft', () => { NX.bm.form = form ? null : kind; renderMain('nxNewName'); }, form));
  if(form) kids.push(nxNewForm(free ? 'Map (e.g. Caucasus)' : 'Aircraft type (e.g. F-16C_50)', free ? 'dl-maps' : null,
    free ? 'The map name as DCS calls it (Caucasus, PersianGulf, Syria, Nevada, Normandy, SinaiMap, Kola…): the one in the CameraBookmarks<Map>.lua file names.'
         : 'The unit type as DCS calls it (e.g. F-16C_50 or FA-18C_hornet): the name of its file in CameraObject.',
    v => { if(bmCreate(kind, v)){ const x = bmGroups.find(q => bmKey(q.kind, q.name) === bmKey(kind, bmFileOf(kind, String(v).trim()))); if(x){ NX.bm[kind] = x.name; x.entries.forEach(e => NXO.add(e)); } NX.bm.form = null; renderMain(); } },
    () => { NX.bm.form = null; renderMain(); }));
  if(!g){ kids.push(nxSub(free ? 'There are no free camera bookmarks. Save them in the game with the «Save bookmark» button, or create a map file here.' : 'There are no onboard cameras. Save them in the game from the onboard view, or create an aircraft file here.')); return kids; }
  kids.push(g.entries.length ? h('div', { class:'nxrows', id:'nxRows' }, ...g.entries.flatMap((e, i) => nxBmRow(g, e, i))) : nxSub('No bookmarks. Saving leaves the list empty.'),
    nxFileBar({ f:g, addId:'nxBmAdd', addLabel:'＋ Add bookmark', path:BM_SUB[g.kind] + '\\' + g.name + (g.legacyFile ? ' · old format' : ''),
      add: () => { const e = bmBlank(g); g.entries.push(e); NXO.add(e); g.dirty = true; renderMain(); const r = $$('#nxRows .nxname'); const l = r[r.length - 1]; if(l){ l.focus(); l.select(); } },
      discard: () => bmDiscard(g), exp: () => bmExport(g) }));
  return kids;
}

/* ---------- recorridos ---------- */
function nxRtKeySum(r, k, i){
  const a = rtAngles(k);
  return (i === 0 ? (r.loop ? 'travel and closing ' : 'initial travel ') : 'segment ') + rtShort(k.t) + ' s · altitude ' + nxR(k.pos[1], 0) + ' m · heading ' + nxR(a.hd, 0) + '°' + (k.fov === undefined ? '' : ' · zoom ' + nxR(k.fov, 1) + '°');
}
function nxRtRouteSum(r){
  const n = r.keys.length;
  return n + (n === 1 ? ' keyframe' : ' keyframes') + (n >= 2 ? ' · ' + rtShort(rtLen(r)) + ' s' + (r.loop ? ' per lap' : '') : n === 1 ? ' · goes to it like a bookmark' : ' · add them in the game (Touch Portal) or here');
}
function nxRtKey(f, r, k, i){
  const open = NXO.has(k), n = i + 1;
  const sum = h('small', { class:'nxrsum' }, nxRtKeySum(r, k, i));
  bmMarkFns.push(() => { sum.textContent = nxRtKeySum(r, k, i); });
  const row = h('div', { class:'nxrow key' + (open ? ' open' : '') },
    h('span', { class:'nxnum', title:'Keyframe ' + n }, String(n)), sum,
    h('span', { class:'nxract' },
      nxB('↑', 'Move up keyframe ' + n, () => rtMove(r.keys, i, -1, f), '', i === 0), nxB('↓', 'Move down keyframe ' + n, () => rtMove(r.keys, i, 1, f), '', i === r.keys.length - 1),
      nxToggle(k, 'keyframe ' + n)));
  if(!open) return [row];
  const P = j => v => { if(Math.abs(k.pos[j] - v) < 1e-6) return; k.pos[j] = v; rtTouch(f); };
  const A = w => v => { const a = rtAngles(k); if(Math.abs(a[w] - v) < 1e-6) return; a[w] = v; rtSetAngles(k, a.hd, a.pt, a.rl); rtTouch(f); };
  const ang = rtAngles(k);
  return [row, h('div', { class:'nxedit' },
    h('div', { class:'nxgrid g8' },
      bmNum(i === 0 ? (r.loop ? 'Travel and closing' : 'Initial travel') : 'Segment', nxR(k.t, 3), 'any', v => { if(k.t === v) return; k.t = v; rtTouch(f); }, { unit:'s', min:0.2, max:3600 }),
      bmNum('X (north)', nxR(k.pos[0], 2), 'any', P(0), { unit:'m' }),
      bmNum('Altitude', nxR(k.pos[1], 2), 'any', P(1), { unit:'m' }),
      bmNum('Z (east)', nxR(k.pos[2], 2), 'any', P(2), { unit:'m' }),
      bmNum('Heading', nxR(ang.hd, 2), 'any', A('hd'), { unit:'°', min:-360, max:360 }),
      bmNum('Pitch', nxR(ang.pt, 2), 'any', A('pt'), { unit:'°', min:-89.9, max:89.9 }),
      bmNum('Roll', nxR(ang.rl, 2), 'any', A('rl'), { unit:'°', min:-180, max:180 }),
      bmNum('Zoom (FOV)', k.fov === undefined ? '' : nxR(k.fov, 2), 'any', v => { if(k.fov === v) return; k.fov = v; rtTouch(f); }, { unit:'°', min:1, max:170 })),
    h('p', { class:'nxsub' }, i === 0 ? (r.loop ? '«Travel and closing»: seconds from wherever the camera is to this keyframe and, when looping, from the last one.' : '«Initial travel»: seconds from wherever the camera is to this keyframe.') : '«Segment»: seconds to arrive from keyframe ' + i + '.'),
    h('div', { class:'nxeact' }, nxB('Duplicate', 'Duplicate keyframe ' + n, () => { const c = rtCopyKey(k); r.keys.splice(i + 1, 0, c); rtChange(f); }), nxB('Remove', 'Remove keyframe ' + n, () => rtDel(r.keys, i, f, 'Keyframe ' + n), 'danger')))];
}
function nxRtRoute(f, r, ri){
  const open = NXO.has(r), n = ri + 1;
  const nm = h('input', { type:'text', value:r.name, 'aria-label':'Name of route ' + n, autocomplete:'off', spellcheck:'false', class:'nxname' });
  nm.addEventListener('input', () => { if(r.name === nm.value) return; r.name = nm.value; rtTouch(f); });
  const sum = h('small', { class:'nxrsum' }, nxRtRouteSum(r));
  bmMarkFns.push(() => { sum.textContent = nxRtRouteSum(r); });
  const lp = h('input', { type:'checkbox', checked:r.loop });
  lp.addEventListener('change', () => { r.loop = lp.checked; rtChange(f); });
  const row = h('div', { class:'nxrow' + (open ? ' open' : '') },
    h('span', { class:'nxnum', title:'Path number (order of «Recorrido siguiente / anterior» in Touch Portal)' }, String(n)), nm, sum,
    h('span', { class:'nxract' }, h('label', { class:'nxopt', title:'On reaching the last keyframe it goes back to the first and carries on' }, lp, 'Loop'),
      nxB('↑', 'Move up route ' + n, () => rtMove(f.routes, ri, -1, f), '', ri === 0), nxB('↓', 'Move down route ' + n, () => rtMove(f.routes, ri, 1, f), '', ri === f.routes.length - 1),
      nxToggle(r, 'route ' + n)));
  if(!open) return [row];
  return [row, h('div', { class:'nxedit route' },
    r.keys.length ? h('div', { class:'nxrows nxkeys' }, ...r.keys.flatMap((k, i) => nxRtKey(f, r, k, i))) : nxSub('No keyframes.'),
    h('div', { class:'nxeact' }, nxB('＋ Add keyframe', 'Add a keyframe to route ' + n, () => { rtAddKey(f, r); NXO.add(r.keys[r.keys.length - 1]); renderMain(); }, 'primary'),
      nxB('Duplicate route', 'Duplicate route ' + n, () => { f.routes.splice(ri + 1, 0, { name:r.name + ' (copy)', loop:r.loop, keys:r.keys.map(rtCopyKey) }); rtChange(f); }),
      nxB('Remove route', 'Remove route ' + n, () => rtDel(f.routes, ri, f, 'Route «' + r.name + '»'), 'danger')))];
}
function nxRtView(){
  nxBmEnsure();
  const f = rtFiles.find(x => x.name === NX.bm.rt) || rtFiles[0] || null;
  NX.bm.rt = f ? f.name : null;
  const form = NX.bm.form === 'rt', kids = nxBmTop();
  if(bmGroups === null){ kids.push(nxSub('Reading the routes…')); return kids; }
  kids.push(nxPick(rtFiles, f, x => nxSp(x.map), x => x.routes.length, x => { NX.bm.rt = x.name; NX.bm.form = null; renderMain(); },
    '＋ Another map', () => { NX.bm.form = form ? null : 'rt'; renderMain('nxNewName'); }, form));
  if(form) kids.push(nxNewForm('Map (e.g. Caucasus)', 'dl-maps', 'The map name as DCS calls it.',
    v => { if(rtCreate(v)){ const x = rtFiles.find(q => q.name.toLowerCase() === rtFileOf(String(v).trim()).toLowerCase()); if(x){ NX.bm.rt = x.name; x.routes.forEach(r => NXO.add(r)); } NX.bm.form = null; renderMain(); derived(); } },
    () => { NX.bm.form = null; renderMain(); }));
  if(!f){ kids.push(nxSub('There are no routes. Create them in the game with Touch Portal (Routes → «Add keyframe» in the free camera) or create a map file here.')); return kids; }
  if(f.bad) kids.push(note('warn', 'warn', f.bad + ' invalid keyframe(s) in the file: they are removed on saving.'));
  kids.push(f.routes.length ? h('div', { class:'nxrows', id:'nxRows' }, ...f.routes.flatMap((r, ri) => nxRtRoute(f, r, ri))) : nxSub('No routes.'),
    nxFileBar({ f, addId:'nxRtAdd', addLabel:'＋ New route', path:'Bookmarks\\' + f.name,
      add: () => { const r = { name:'Route ' + (f.routes.length + 1), loop:false, keys:[] }; f.routes.push(r); NXO.add(r); rtChange(f); },
      discard: () => rtDiscard(f), exp: () => { triggerDownload(rtSerialize(f), f.name); toast('Exported ' + f.name); } }));
  return kids;
}

/* ---------- archivos ---------- */
function nxBmFiles(){
  nxBmEnsure();
  const kids = nxBmTop(), G = bmGroups || [];
  const inp = h('input', { type:'file', accept:'.lua,text/plain', multiple:true, hidden:true, id:'nxBmIn' });
  inp.addEventListener('change', async ev => {
    const fs = [...ev.target.files]; ev.target.value = ''; if(!fs.length) return;
    const rt = [], bm = [];
    for(const f of fs) (/Camera6DOF_Recorridos\s*=/.test(await f.text()) ? rt : bm).push(f);
    if(bm.length) await bmImport(bm);
    if(rt.length) await rtImport(rt);
  });
  if(cfgDir) kids.push(nxSub('Folder: ' + cfgDir.name + '\\View\\Bookmarks'));
  kids.push(h('div', { class:'btnrow' },
    cfgDir ? h('button', { type:'button', class:'btn sm', id:'bmRefresh', onclick:bmRefresh }, 'Read the folder again') : null,
    h('button', { type:'button', class:'btn sm', id:'bmImport', onclick: () => inp.click() }, svg('open'), 'Import files…'),
    h('button', { type:'button', class:'btn sm', id:'bmExportAll', onclick: async () => { await bmExportAll(); for(const f of rtFiles){ triggerDownload(rtSerialize(f), f.name); await new Promise(r => setTimeout(r, 250)); } } }, svg('down'), 'Export all'), inp));
  const row = (name, what, path, n, f, go, exp, dis) => h('div', {},
    h('div', { class:'grow' }, h('b', {}, name), h('small', {}, what + ' · ' + n + ' · ' + path)),
    f.dirty ? h('span', { class:'nxtag warn' }, f.isNew ? 'new, not saved' : 'not saved') : null,
    f.dirty ? h('button', { type:'button', class:'btn sm', onclick:dis }, 'Discard') : null,
    h('button', { type:'button', class:'btn sm', onclick:exp }, 'Export'), h('button', { type:'button', class:'btn sm', onclick:go }, 'Open'));
  const open = (it, key, name) => () => { NX.item.marcadores = it; NX.bm[key] = name; renderMain(); };
  const rows = [
    ...G.filter(g => g.kind === 'free').map(g => row(nxSp(g.label), 'Free camera', 'terrains\\' + g.name, g.entries.length + ' bookmark(s)', g, open('libre', 'free', g.name), () => bmExport(g), () => bmDiscard(g))),
    ...G.filter(g => g.kind === 'obj').map(g => row(nxSp(g.label), 'Onboard cameras', 'CameraObject\\' + g.name, g.entries.length + ' camera(s)', g, open('bordo', 'obj', g.name), () => bmExport(g), () => bmDiscard(g))),
    ...rtFiles.map(f => row(nxSp(f.map), 'Routes', f.name, f.routes.length + ' route(s)', f, open('rutas', 'rt', f.name), () => { triggerDownload(rtSerialize(f), f.name); toast('Exported ' + f.name); }, () => rtDiscard(f)))];
  kids.push(rows.length ? h('div', { class:'nxlist' }, ...rows) : nxSub('There are no files yet.'),
    nxSub('They are DCS files (in its format): the free camera bookmarks, one per map; the onboard cameras, one per aircraft type, the same ones the DCS object view uses; and the routes, one per map. The first time one that was not the mod\'s is saved, a copy is kept (.c6d_backup).'));
  return kids;
}
const nxBmCount = k => bmGroups ? bmGroups.filter(g => g.kind === k).reduce((a, g) => a + g.entries.length, 0) : null;
const nxBmLive = test => () => test() ? ['not saved', 'warn'] : null;
function nxMarcadores(){
  const cnt = v => v == null ? '' : String(v);
  return [
    { k:'libre', n:'Free camera', tag:cnt(nxBmCount('free')), live:nxBmLive(() => (bmGroups || []).some(g => g.kind === 'free' && g.dirty)), body: () => [h('h3', { class:'nxt' }, 'Free camera bookmarks'),
      nxSub('Positions saved on the map, one file per map. The camera travels from one to another; the number of each one is the one used by «Go to bookmark N» in Touch Portal.'),
      nxSec('Buttons'), ...NX_BM_BTN.map(p => nxBtn(p)), nxSec('Settings'), nxF(['bookmarks.duration', 'Travel time to a bookmark']),
      nxSec('Saved bookmarks'), ...nxBmKind('free'),
      nxMore([[h('p', { class:'nxsub' }, 'Position in metres in the DCS world: X towards north, altitude above sea level and Z towards east. Heading in degrees from north (90 = east); negative pitch = looking down. The camera arrives level (no roll). «DCS format» is the same position in kilometres, as DCS writes it: one copied from the game can be pasted there.')]], 'What each field means', true)] },
    { k:'bordo', n:'Onboard cameras', tag:cnt(nxBmCount('obj')), live:nxBmLive(() => (bmGroups || []).some(g => g.kind === 'obj' && g.dirty)), body: () => [h('h3', { class:'nxt' }, 'Onboard cameras'),
      nxSub('Fixed positions on the aircraft, one file per aircraft type. They are the ones of the «Onboard» view (Functions → Aircraft view). In that view, the bookmark buttons save and cycle through these cameras.'),
      nxSec('Saved cameras'), ...nxBmKind('obj'),
      nxMore([[h('p', { class:'nxsub' }, 'Position relative to the aircraft, in metres (forward, up, right), and orientation relative to it.')]], 'What each field means', true)] },
    { k:'rutas', n:'Routes', tag:rtFiles.length ? String(rtFiles.reduce((a, f) => a + f.routes.length, 0)) : '', live:nxBmLive(() => rtFiles.some(f => f.dirty)), body: () => [h('h3', { class:'nxt' }, 'Routes'),
      nxSub('The camera goes by itself through a list of keyframes along a smooth curve, one file per map. They are created in the game from Touch Portal; here they are fine-tuned.'),
      nxSec('Settings'), nxF(['bookmarks.route_time', 'Time between keyframes of a new route']), nxSec('Saved routes'), ...nxRtView(),
      nxMore([[h('p', { class:'nxsub' }, 'Each keyframe stores the position, the orientation (with roll) and the zoom, and the seconds it takes to reach it from the previous one. The time of the first one is the travel from wherever the camera is and, when looping, also the segment from the last to the first.')]], 'What each field means', true)] },
    { k:'archivos', n:'Files', tag:bmGroups ? String(bmGroups.length + rtFiles.length) : '', body: () => [h('h3', { class:'nxt' }, 'Bookmark files'), nxSub('All bookmark and route files: import, export and read again.'), ...nxBmFiles()] },
  ];
}

/* ---------- DCS: View.lua y Server.lua ---------- */
function nxVwNames(kind){
  const F = VW[kind], seen = new Set(), names = [];
  if(F.a) for(const it of F.a.items) if(!seen.has(it.name) && (typeof it.value === 'number' || typeof it.value === 'boolean')){ seen.add(it.name); names.push(it.name); }
  return names;
}
function nxVwMine(kind, gk){
  const cat = VW_CAT[kind], order = Object.keys(cat);
  const mine = nxVwNames(kind).filter(n => (cat[n] ? cat[n][0] : 'other') === gk);
  if(gk !== 'other') mine.sort((a, b) => order.indexOf(a) - order.indexOf(b));
  return mine;
}
const nxVwGo = () => h('button', { type:'button', class:'lnk', onclick: () => { NX.item.dcs = 'carpetas'; renderMain(); } }, 'Folders and saving');
function nxVwNeed(kind){
  return VW[kind].a ? null : note('warn', 'info', h('b', {}, 'Missing ' + VW_FILES[kind] + '. '), 'Connect the DCS installation (to read the original) or the Config folder (if you already have a copy) in ', nxVwGo(), '.');
}
const nxVwN = (kind, names) => { const n = vwChangeList(kind).filter(c => names.includes(c.name)).length; return n ? [n + (n === 1 ? ' changed' : ' changed'), 'warn'] : null; };
function nxVwGroup(kind, gk, gt){
  vwKind = kind;
  const cat = VW_CAT[kind], mine = nxVwMine(kind, gk);
  return [h('h3', { class:'nxt' }, gt), nxSub(VW_GDESC[gk] + ' They belong to ' + VW_FILES[kind] + ', of the game: they apply when DCS is restarted.'), nxVwNeed(kind),
    ...mine.map(n => vwRow(kind, n, cat[n] || ['other', n, '', null, null, null])),
    VW[kind].a && !mine.length ? nxSub('This file has no parameters in this group.') : null];
}
/* un archivo de DCS (View.lua o Server.lua): como esta, que se puede hacer con el y que difiere del original */
function nxVwFile(kind){
  const F = VW[kind], file = VW_FILES[kind], cat = VW_CAT[kind];
  const act = fn => () => { vwKind = kind; fn(); };
  const ch = F.cur == null ? [] : vwChangeList(kind), cu = F.cur == null ? [] : vwCustom(kind), hc = F.cur == null ? [] : hdChanges(kind), n = ch.length + cu.length + hc.length;
  const kids = [h('div', { class:'nxfh' }, h('b', {}, file),
    F.dirty ? h('span', { class:'nxtag warn' }, 'not saved') : null,
    h('span', { class:'nxtag' + (n ? ' on' : '') }, F.cur == null ? 'not read' : !F.base ? 'no original to compare' : n ? n + (n === 1 ? ' change' : ' changes') + ' from the original' : 'same as the original'))];
  kids.push(h('p', { class:'nxsub' },
    'Installation: ' + (!instDir ? 'not connected' : !F.base ? 'not found (Config\\View\\' + file + ')' : F.instMod ? 'modified by you (original saved as ' + file + '.c6d_original)' : 'original') +
    ' · Saved Games: ' + (!cfgDir ? 'not connected' : F.savedText != null ? 'there is a copy of yours (DCS uses that one)' : 'no copy (DCS uses the installation\'s)')));
  if(F.cur == null) return h('div', { class:'nxfile', 'data-k':kind }, ...kids);
  /* avisos: copia desfasada, funciones propias */
  const d = vwDrift(kind), lst = a => a.slice(0, 8).join(', ') + (a.length > 8 ? ' … (+' + (a.length - 8) + ')' : '');
  if(d){
    if(d.stale || d.missing.length) kids.push(note('warn', 'warn', h('b', {}, 'Your copy is out of date with the original. '),
      d.stale ? 'DCS has changed ' + file + ' since you saved your copy. ' : '',
      d.missing.length ? 'Your copy is missing ' + d.missing.length + ' parameters of the original: ' + lst(d.missing) + '. ' : '',
      d.extra.length ? 'And it has others that no longer exist in the original: ' + lst(d.extra) + '. ' : '',
      'While your copy exists, DCS ignores what is new in the original. ',
      h('div', { class:'btnrow', style:'margin-top:8px' }, h('button', { type:'button', class:'btn', onclick:act(vwRebuild) }, 'Rebuild from the original keeping my values'))));
    else if(d.extra.length) kids.push(note('warn', 'warn', 'Your copy has parameters that do not exist in the original: ' + lst(d.extra) + '.'));
    if(d.custom.length) kids.push(note('', 'info', 'Your copy includes custom functions (' + d.custom.join(', ') + '): they are not edited here, but they are kept when saving and rebuilding.'));
  }
  if(ui.vwNote && ui.vwNote.kind === kind && ui.vwNote.text) kids.push(note('warn', 'warn', ui.vwNote.text));
  kids.push(h('div', { class:'btnrow' },
    F.dirty ? h('button', { type:'button', class:'btn sm', onclick:act(vwDiscard) }, 'Discard unsaved changes') : null,
    F.base && n ? h('button', { type:'button', class:'btn sm', onclick:act(vwRestoreAllToOrig) }, 'Set everything back to the original') : null,
    h('button', { type:'button', class:'btn sm', onclick: () => vwDownload(kind) }, svg('down'), 'Download'),
    F.savedText != null ? h('button', { type:'button', class:'btn sm danger', 'data-a':'delcopy', onclick: () => vwDelCopy(kind) }, 'Delete my Saved Games copy') : null,
    F.instMod ? h('button', { type:'button', class:'btn sm danger', 'data-a':'restinst', onclick: () => vwRestoreInst(kind) }, 'Restore installation original') : null));
  /* lo que difiere del original, plegado */
  if(n){
    const rows = [];
    for(const c of ch){
      const m = cat[c.name], it = F.a.last.get(c.name), bi = F.base && F.base.last.get(c.name), canRev = bi && it && bi.expr !== it.expr;
      rows.push(h('div', { class:'chg' }, h('div', {}, h('b', {}, m ? m[1] : c.name), m ? h('code', {}, c.name) : null),
        h('div', { class:'vals' }, h('s', {}, fshow(c.from)), ' → ', h('b', {}, fshow(c.to))),
        canRev ? h('button', { type:'button', class:'btn sm', 'aria-label':'Back to the original: ' + (m ? m[1] : c.name), onclick: () => { vwSet(kind, c.name, bi.expr); renderMain(); } }, 'Back to the original') : h('span', { class:'hint' }, 'calculated')));
    }
    for(const c of hc) rows.push(h('div', { class:'chg' }, h('div', {}, h('b', {}, 'Head limits'), h('code', {}, c.name)),
      h('div', { class:'vals' }, c.added ? 'block added' : 'changed', c.lim ? ' · x ' + c.lim.x.map(hdF).join('/') + ' and ' + c.lim.y.map(hdF).join('/') + ' z ' + c.lim.z.map(hdF).join('/') : ''),
      h('button', { type:'button', class:'btn sm', onclick: () => hdRevert(c.name) }, c.added ? 'Remove' : 'Back to the original')));
    for(const fn of cu) rows.push(h('div', { class:'chg' }, h('div', {}, h('b', {}, 'Custom function'), h('code', {}, fn + '()')), h('div', { class:'vals' }, 'kept'), h('span', {})));
    const key = 'vwchg_' + kind, dl = h('details', { class:'nxmore' }, h('summary', {}, 'See ' + (n === 1 ? 'the change' : 'the ' + n + ' changes') + ' from the original'), h('div', {}, ...rows));
    dl.open = !!ui.open[key]; dl.addEventListener('toggle', () => { ui.open[key] = dl.open; });
    kids.push(dl);
  }
  /* el archivo que se guardaria */
  const pre = h('pre', { class:'codebox', tabindex:'0', 'aria-label':'Resulting file: ' + file });
  const pv = h('details', { class:'nxmore' }, h('summary', {}, 'Show the resulting file'), h('div', { class:'mfd' }, h('div', { class:'mfd-h' }, h('span', {}, file), h('small', {}, F.baseText != null ? 'lines different from the original highlighted' : 'no original to compare')), pre));
  pv.addEventListener('toggle', () => { if(!pv.open) return;
    const out = vwOutText(kind).split(/\r?\n/), base = new Set(F.baseText != null ? F.baseText.split(/\r?\n/) : []), hasB = F.baseText != null;
    pre.innerHTML = out.map((l, i) => '<span class="l' + (hasB && i > 0 && !base.has(l) ? ' diff' : '') + '">' + (hl(l) || ' ') + '</span>').join(''); });
  kids.push(pv);
  return h('div', { class:'nxfile', 'data-k':kind }, ...kids);
}
function nxVwFolders(){
  return [h('h3', { class:'nxt' }, 'Folders and saving'),
    nxSub('DCS loads View.lua and Server.lua from its installation; if there is a full copy in Saved Games\\DCS\\Config\\View, it uses that one instead.'),
    h('div', { id:'vwMsg', role:'alert', hidden:true }),
    nxSec('Folders'),
    h('div', { class:'nxlist' },
      h('div', {}, h('div', { class:'grow' }, h('b', {}, 'DCS installation'), h('small', {}, !hasFS ? 'This browser does not allow folder access. Use Chrome or Edge.' : instNeedsPerm ? 'Folder remembered: press «Reconnect» and accept the permission.' : !instDir ? 'The DCS folder (e.g. C:\\Games\\DCS World). It is only read, unless you save to the installation.' : instDir.name)),
        h('button', { type:'button', class:'btn sm' + (instDir ? '' : ' primary'), id:'vwInstBtn', onclick:vwConnectInst }, svg('folder'), instNeedsPerm ? 'Reconnect…' : instDir ? 'Change…' : 'Connect…')),
      h('div', {}, h('div', { class:'grow' }, h('b', {}, 'Saved Games Config folder'), h('small', {}, !cfgDir ? 'The same Saved Games\\DCS\\Config as the mod\'s configuration.' : cfgDir.name + '\\View')),
        h('button', { type:'button', class:'btn sm' + (cfgDir ? '' : ' primary'), id:'vwCfgBtn', onclick: () => pfConnect() }, svg('folder'), cfgDir ? 'Change…' : 'Connect…'))),
    nxSec('Where it is saved'),
    h('div', { class:'seg', id:'vwDest', role:'group', 'aria-label':'Where to save' },
      h('button', { type:'button', 'aria-pressed':String(vwDest === 'saved'), onclick: () => vwSetDest('saved') }, 'Saved Games (recommended)'),
      h('button', { type:'button', 'aria-pressed':String(vwDest === 'inst'), onclick: () => vwSetDest('inst') }, 'DCS installation')),
    vwDest === 'inst'
      ? note('warn', 'warn', h('b', {}, 'Written to the DCS installation file. '), 'Before the first write the original is kept (.c6d_original) and can be restored below. A DCS update or repair overwrites it, and servers with integrity check might reject the changed file. If there is a copy in Saved Games, DCS uses that one.')
      : note('', 'lock', h('b', {}, 'The installation file is not modified. '), 'A full copy is saved in Saved Games and DCS uses it instead of the original after a restart. To go back to the original, just delete your copy (below).'),
    nxSec('The two files'),
    nxSub('«Save copy» (above) saves the ones with changes.'),
    nxVwFile('View'), nxVwFile('Server')];
}
function nxVwZoom(){
  vwKind = 'View';
  const zr = n => VW.View.a && VW.View.a.last.get(n) ? vwRow('View', n, VW_CAT.View[n] || ['other', n, '', null, null, null]) : null;
  return [h('h3', { class:'nxt' }, 'Zoom limits'),
    nxSub('DCS does not let the camera zoom in or out beyond these two limits (the real minimum is 3°). For a longer telephoto, lower the minimum. They belong to View.lua: they apply when DCS is restarted.'),
    nxVwNeed('View'), zr('ExternalViewAngleMin'), zr('ExternalViewAngleMax')];
}
/* la caja de un avion: seis lados y el alabeo (la logica de hdBlockView, de ui_hd.js) */
function nxHdBlock(b, base){
  const F = VW.Server, l = b.lim || hdDefault(F.cur), bl = base && base.lim, c = hdCabOf(b.name);
  const set = (k, i) => v => {
    const now = hdBlocks(F.cur).find(x => x.name === b.name), cl = (now && now.lim) || l;
    const n = { x:cl.x.slice(), y:cl.y.slice(), z:cl.z.slice(), roll:cl.roll };
    if(i == null) n[k] = v; else n[k][i] = v;
    if(now && now.lim && hdLimText(n) === hdLimText(now.lim)) return;
    F.cur = hdSetLimits(F.cur, b.name, n); vwReeval('Server'); F.dirty = true; derived(); upd();
  };
  const changed = () => { const now = hdBlocks(F.cur).find(x => x.name === b.name); return !base || !now || base.text !== now.text; };
  const tag = h('span', { class:'nxtag' }), rv = h('button', { type:'button', class:'btn sm', onclick: () => hdRevert(b.name) }, base ? 'Back to the original' : 'Remove from Server.lua');
  const upd = () => { const ch = changed(); tag.textContent = !base ? 'added' : ch ? 'changed' : 'same as the original'; tag.className = 'nxtag' + (ch ? ' warn' : ''); rv.hidden = !ch; };
  upd();
  const SIDE = { x:['Back', 'Forward'], y:['Down', 'Up'], z:['Right', 'Left'] };
  const fld = (k, i) => { const m = hdMeas(c, k, i), o = bl ? hdF(bl[k][i]) : null;
    const f = bmNum(SIDE[k][i], hdF(l[k][i]), 0.01, set(k, i), { unit:'m', min:-3, max:3 });
    f.append(h('small', { class:'nxfs' }, [m == null ? (c ? 'not measured' : null) : 'measured ' + hdF(m), o == null ? null : 'original ' + o].filter(Boolean).join(' · ')));
    return f; };
  const roll = bmNum('Roll', l.roll == null ? '' : hdF(l.roll), 1, set('roll'), { unit:'°', min:0, max:180 });
  roll.append(h('small', { class:'nxfs' }, bl && bl.roll != null ? 'original ' + hdF(bl.roll) : ''));
  return [h('div', { class:'nxfh nxhdh' }, h('b', {}, b.name), tag, rv),
    b.lim ? null : nxSub('This aircraft has no box of its own in Server.lua: it uses the stock one (the one you see). If you change a value, it is added.'),
    h('div', { class:'nxgrid g7', id:'nxHdGrid' }, fld('x', 0), fld('x', 1), fld('and', 0), fld('and', 1), fld('z', 0), fld('z', 1), roll),
    nxSub('Metres from the normal head position.' + (c ? ' «Measured»: how far the head got in cockpit mode' + (c.fecha ? ' (' + c.fecha + ')' : '') + ', with the limits at that time.' : ' Cockpit mode has not measured this aircraft yet.'))];
}
/* un avion medido por el modo cabina que aun no tiene caja en Server.lua */
function nxHdMeasured(n){
  const c = hdCabOf(n), r = c.views ? hdFromViews(c.views) : null, lim = r && !r.err ? r.lim : null;
  return [h('div', { class:'nxfh nxhdh' }, h('b', {}, n), h('span', { class:'nxtag' }, 'stock'),
      lim ? h('button', { type:'button', class:'btn sm primary', onclick: () => hdAddMeasured(n) }, 'Change its box') : null),
    nxSub('Measured by cockpit mode' + (c.fecha ? ' (' + c.fecha + ')' : '') + ': ' + hdMeasText(c) + '.'),
    lim ? nxSub('Stock limits (' + (c.carpeta || 'Views.lua') + '): x ' + lim.x.map(hdF).join(' / ') + ' · y ' + lim.y.map(hdF).join(' / ') + ' · z ' + lim.z.map(hdF).join(' / ') + (lim.roll != null ? ' · roll ' + hdF(lim.roll) : '') + '. «Change its box» copies them to Server.lua so they can be enlarged.') : null,
    !c.views ? nxSub('The mod did not find this aircraft\'s Views.lua: add it with «＋ Add an aircraft».') : (r && r.err ? nxSub('Its Views.lua cannot be copied: ' + r.err + '.') : null)];
}
/* cabeza en cabina: un avion cada vez */
function nxVwHead(){
  vwKind = 'Server';
  const F = VW.Server;
  const kids = [h('h3', { class:'nxt' }, 'Room to move the head in the cockpit'),
    nxSub('DCS does not let the head leave a box in each aircraft\'s cockpit (with TrackIR and with the mod\'s cockpit mode). Cockpit mode measures that box in each aircraft you use; if it is too small, it is enlarged here. It belongs to Server.lua: it applies when DCS is restarted.'),
    nxVwNeed('Server')];
  if(F.cur == null) return kids;
  if(cfgDir && hdCab === undefined) setTimeout(hdCabLoad, 0);
  if(hdCabErr) kids.push(note('warn', 'warn', hdCabErr));
  const base = new Map(hdBlocks(F.baseText).map(b => [b.name, b]));
  const blocks = hdBlocks(F.cur).filter(b => b.editable), inS = new Set(blocks.map(b => b.name));
  const meas = Object.keys(hdCab || {}).filter(n => hdCabOf(n) && !inS.has(n)).sort((a, b) => a.localeCompare(b));
  const all = [...blocks.map(b => ({ n:b.name, b, dirty:!base.get(b.name) || base.get(b.name).text !== b.text })), ...meas.map(n => ({ n, m:true }))];
  const add = NX.hd === '+';
  const cur = add ? null : all.find(x => x.n === NX.hd) || all[0] || null;
  if(!add) NX.hd = cur ? cur.n : null;
  kids.push(nxSec('Aircraft'), nxPick(all, cur, x => x.n, x => x.m ? 'measured' : hdCabOf(x.n) ? 'measured' : '', x => { NX.hd = x.n; renderMain(); },
    '＋ Add an aircraft', () => { NX.hd = add ? null : '+'; renderMain(); }, add));
  if(add) kids.push(h('div', { class:'nxold nxhd' }, ...hdAddKids().slice(1)));
  else if(!cur) kids.push(nxSub('Server.lua has no aircraft yet and cockpit mode has not measured any. Add one, or use cockpit mode in the game.'));
  else if(cur.b) kids.push(...nxHdBlock(cur.b, base.get(cur.n)));
  else kids.push(...nxHdMeasured(cur.n));
  kids.push(nxMore([[h('p', { class:'nxsub' }, 'The box is the aircraft\'s «limits_6DOF», in metres from the normal head position: x forward (negative = back), y up, z to the left (negative = right). «Measured» is how far the head got in cockpit mode with the limits at that time. An aircraft without its own block in Server.lua uses the ones in its Views.lua: «Change its box» copies it here so they can be changed.')],
    cfgDir ? [h('div', { class:'btnrow' }, h('button', { type:'button', class:'btn sm', onclick: () => { hdCab = undefined; renderMain(); } }, 'Read the measured cockpits again'))] : [h('p', { class:'nxsub' }, 'Connect the Config folder to see the cockpits the mod has measured.')]], 'How it works', true));
  return kids;
}
function nxDcs(){
  const n = k => VW[k].cur == null ? 0 : vwChangeList(k).length + vwCustom(k).length + hdChanges(k).length;
  const st = () => (VW.View.dirty || VW.Server.dirty) ? ['not saved', 'warn'] : instDir && cfgDir ? ['connected', 'on'] : ['not connected', ''];
  const grp = (kind, gk, gt) => { const mine = nxVwMine(kind, gk); return { k:kind + '.' + gk, n:gt.replace(/ \(F2.*\)$/, '').replace(' by view type', ''), tag:VW[kind].a ? String(mine.length) : '', live: () => nxVwN(kind, mine), body: () => nxVwGroup(kind, gk, gt) }; };
  const full = i => i.tag !== '0';                         // un grupo sin parametros en el archivo cargado no se lista
  const hc = () => { const c = hdChanges('Server').length; return c ? [c + (c === 1 ? ' changed' : ' changed'), 'warn'] : null; };
  return [
    { k:'carpetas', n:'Folders and saving', live:st, body:nxVwFolders },
    { k:'zoom', n:'Zoom limits', live: () => nxVwN('View', ['ExternalViewAngleMin', 'ExternalViewAngleMax']), body:nxVwZoom },
    { k:'cabeza', n:'Head in the cockpit', live:hc, body:nxVwHead },
    { head:'View.lua' }, ...VW_GROUPS.View.map(([gk, gt]) => grp('View', gk, gt)).filter(full),
    { head:'Server.lua' }, ...VW_GROUPS.Server.map(([gk, gt]) => grp('Server', gk, gt)).filter(full),
  ];
}
/* «Guardar» de la cabecera: los dos archivos, si los dos tienen cambios */
async function nxVwSaveAll(){
  const d = Object.keys(VW_FILES).filter(k => VW[k].dirty);
  if(!d.length) return vwSave(vwKind);
  for(const k of d) await vwSave(k);
}
/* =====================================================================
   Configurador nuevo (nx): piezas comunes, apartados y render. Sustituye a renderHeader / renderMain / derived de ui_e.js
   (el resto de ui_*.js se usa tal cual: campos enlazados a state, archivos, marcadores, View.lua / Server.lua).
   ===================================================================== */
const NX_HOW = { forward:'push forward', right:'move right', up:'move up', pan:'turn right', tilt:'look up', roll:'tilt right', zoom:'zoom in' };
const NX_AXT = { forward:'Forward / back', right:'Left / right', up:'Up / down', pan:'Turn', tilt:'Look up / down', roll:'Tilt (roll)', zoom:'Zoom' };
const NX_AXK = ['forward', 'right', 'up', 'pan', 'tilt', 'roll', 'zoom'];
/* nombre de cada boton (tambien en el resumen) */
const NX_BL = { 'shift':'Modifier button', 'track.button':'Tracking', 'sticky.button':'Sticky tracking', 'autozoom.button':'Auto zoom', 'group_fit.button':'Group framing',
  'shake.button':'Handheld camera', 'level.button':'Level horizon', 'boost.move.button':'Translation: alternative speed', 'boost.turn.button':'Turn: alternative speed',
  'speed_step.move.up':'Raise translation speed', 'speed_step.move.down':'Lower translation speed', 'speed_step.turn.up':'Raise rotation speed', 'speed_step.turn.down':'Lower rotation speed',
  'views.next_aircraft':'Next aircraft', 'views.prev_aircraft':'Previous aircraft', 'views.f2':'Orbit', 'views.object':'Onboard', 'views.orbit_free':'Free orbit', 'views.free':'Free camera',
  'chase.button':'Aircraft view (on / off)', 'views.cockpit':'Cockpit mode', 'instance.switch':'Switch to the other DCS instance',
  'bookmarks.save':'Save bookmark', 'bookmarks.next':'Next bookmark', 'bookmarks.prev':'Previous bookmark', 'bookmarks.delete':'Delete bookmark' };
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
function nxMore(list, title, plain){
  const kids = list.flatMap(p => Array.isArray(p) && typeof p[0] !== 'string' ? p : [nxF(p)]).filter(Boolean);
  if(!kids.length) return null;
  const key = 'more_' + NX.view + '_' + (NX.item[NX.view] || '') + '_' + (title || '');
  const d = h('details', { class:'nxmore' }, h('summary', {}, (title || 'More options') + (plain ? '' : ' (' + kids.length + ')')), h('div', {}, ...kids));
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
  const chip = has ? h('span', { class:'nxchip' }, c.src, h('i', { title:c.device || 'default controller' }, c.device || '')) : h('span', { class:'nxchip none' }, axis ? 'Not assigned' : isMod ? 'No modifier button' : 'No button (Touch Portal)');
  const mid = h('div', { class:'nxmid' }, chip, has && c.shift === true ? h('span', { class:'nxmod' }, '+ modifier') : null);
  if(axis){ const m = h('div', { class:'nxmeter', title:'The axis, live' }, h('i')); NXM.push([path, m.firstChild]); mid.append(m); }
  const opt = (text, on, fn) => { const i = h('input', { type:'checkbox' }); i.checked = !!on; i.addEventListener('change', () => fn(i.checked)); return h('label', { class:'nxopt' }, i, text); };
  if(has && !o.wizard){
    mid.append(h('span', { class:'nxbrk' }));
    if(axis) mid.append(opt('Invert', c.invert === true, v => { const a = cur(); a.invert = v; put(a); }));
    if(!isMod) mid.append(opt('With modifier', c.shift === true, v => { const a = cur(); if(v) a.shift = true; else delete a.shift; put(a); }));
  }
  const asg = h('button', { type:'button', class:'btn sm', title:axis ? 'Press and ' + (NX_HOW[o.key] || 'move the axis') : 'Press, then the controller button' }, has ? 'Change' : 'Assign');
  asg.addEventListener('click', () => nxStartListen(axis ? 'axis' : isMod ? 'mod' : 'button', asg, r => {
    const a = cur(); a.src = r.src;
    const frag = nxDevFrag(r.dev); if(frag) a.device = frag; else delete a.device;
    if(!isMod){ if(r.mod) a.shift = true; else delete a.shift; }
    if(axis) a.invert = !!r.neg;
    put(a);
  }));
  /* a mano: nombre del eje o boton y mando, como los llama DCS (sin mando que el navegador vea, o para un nombre que no detecta) */
  const mk = 'man_' + path;
  const man = h('button', { type:'button', class:'btn sm lnkb', title:'Type the name by hand' }, 'By hand');
  man.addEventListener('click', () => { ui.open[mk] = !ui.open[mk]; renderMain(); });
  if(ui.open[mk]){
    const nm = h('input', { type:'text', list:axis ? 'dl-axes' : 'dl-btn', placeholder:axis ? 'axis (JOY_X…)' : 'button (JOY_BTN1…)', value:has ? c.src : '', autocomplete:'off', spellcheck:'false', 'aria-label':label + ': name' });
    const dv = h('input', { type:'text', list:'dl-nxdev', placeholder:'controller (empty = default)', value:(has && c.device) || '', autocomplete:'off', spellcheck:'false', 'aria-label':label + ': controller' });
    const upd = () => { const a = cur(), s = nm.value.trim(); if(!s){ set(path, undefined); return; } a.src = s; if(dv.value.trim()) a.device = dv.value.trim(); else delete a.device; set(path, a); };
    nm.addEventListener('input', upd); dv.addEventListener('input', upd);
    nm.addEventListener('change', () => renderMain()); dv.addEventListener('change', () => renderMain());
    mid.append(h('div', { class:'nxman' }, nm, dv));
  }
  const rem = has && !o.wizard ? h('button', { type:'button', class:'btn sm lnkb', onclick: () => put(undefined) }, 'Remove') : null;
  const hint = o.wizard ? 'To assign: ' + NX_HOW[o.key] : (o.hint || '');
  const row = h('div', { class:'nxbind', 'data-path':path }, h('div', { class:'f-l nxlab' }, label, hint ? h('small', {}, hint) : null), mid, h('div', { class:'nxact' }, asg, man, rem));
  marks.push(() => { row.classList.toggle('is-chg', !deq(getPath(state, path), getPath(saved, path))); });
  return cwReg(row, axis ? path + '.src' : path);
}
const nxBtn = (path, hint) => nxBind(path, NX_BL[path] || path, { hint });
/* opciones propias de un eje (las de «Opciones del eje» del configurador anterior) */
function nxAxisMore(key){
  const a = state.axes[key]; if(!isObj(a)) return null;
  const P = 'axes.' + key + '.', id = 'nxax_' + key;
  const msw = swControl(P + 'minus', { id:id + '_minus', on:'Active', off:'No', get: () => !!(state.axes[key] && state.axes[key].minus),
    onchange: on => { if(on) state.axes[key].minus = { src:'JOY_Z', mode:'unsigned' }; else delete state.axes[key].minus; renderMain(id + '_minus'); } });
  const kids = [
    selField(P + 'mode', 'Axis type', [['full', 'Full (−1 to 1)'], ['unsigned', 'Trigger (rests at −1)']], 'Triggers and sliders usually rest at −1.', { seg:true, stack:true, def:'full', delDef:true }),
    numField(P + 'scale', 'Scale', -5, 5, 0.1, 'Multiplies the axis output (negative = inverts).', { hard:[-100, 100], def:1, delDef:true }),
    ovField(P + 'deadzone', 'Own dead zone', 0, 0.5, 0.01, 'Replaces the general one for this axis only.', { hard:[0, 0.95], glob:'deadzone' }),
    ovField(P + 'expo', 'Own curve', -1, 1, 0.01, 'Replaces the general one for this axis only.', { hard:[-1, 1], glob:'expo' }),
    shell('Second axis that subtracts (two triggers)', 'One axis adds and this other one subtracts.', msw, P + 'minus', { stack:true })];
  if(isObj(a.minus)) kids.push(h('div', { class:'subpanel' }, h('div', { class:'axgrid' },
      textField(P + 'minus.device', 'Controller', 'Empty = default.', { stack:true, list:'dl-nxdev', ph:'default', del:true, aria:'Controller of the subtracting axis' }),
      cwReg(textField(P + 'minus.src', 'Axis', 'DCS name of the axis.', { stack:true, list:'dl-axes', req:true, aria:'Subtracting axis' }), P + 'minus.src')),
    selField(P + 'minus.mode', 'Axis type', [['full', 'Full'], ['unsigned', 'Trigger']], '', { seg:true, stack:true, def:'full', delDef:true })));
  return nxMore([kids], 'More options for «' + NX_AXT[key] + '»');
}
const nxAxisRows = wizard => NX_AXK.flatMap(k => [nxBind('axes.' + k, NX_AXT[k], { kind:'axis', key:k, wizard }), wizard ? null : nxAxisMore(k)]).filter(Boolean);

/* ---------- funciones ---------- */
const NX_FN = [
  { k:'track', n:'Tracking', d:'The camera looks by itself at the aircraft or formation nearest to where you are aiming.',
    btns:[['track.button'], ['sticky.button', 'Stays with the current aircraft even if another one passes closer']],
    basic:[['track.smoothing', 'Smoothness'], ['track.radius', 'Distance between aircraft of a group']],
    more:[['track.toggle', 'Tracking: toggle (one press turns it on, another off)'], ['sticky.toggle', 'Locked tracking: toggle'], 'track.rate', 'track.lead', 'track.compensate', 'track.stabilize', 'track.offset_frame', 'track.offset_max', 'track.offset_return', 'track.approach', 'track.switch_margin', 'track.hop_hold'] },
  { k:'autozoom', n:'Auto zoom', need:'Tracking', d:'Keeps the aircraft the same size on screen as it gets closer or farther.',
    btns:[['autozoom.button']], basic:['autozoom.auto', 'autozoom.strength', 'autozoom.smoothing'], more:[['autozoom.toggle', 'Toggle (one press turns it on, another off)']] },
  { k:'fit', n:'Group framing', need:'Tracking', d:'Opens the zoom just enough for the whole formation to fit in the picture.',
    btns:[['group_fit.button']], basic:['group_fit.auto', 'autozoom.fit'], more:[['group_fit.toggle', 'Toggle (one press turns it on, another off)']] },
  { k:'shake', n:'Handheld camera', d:'A gentle sway, like a shoulder camera. Onboard the aircraft, the mount gives with the g\'s.',
    btns:[['shake.button']], basic:['shake.amplitude', 'shake.frequency'], more:[['shake.toggle', 'Toggle (one press turns it on, another off)'], 'shake.position', 'shake.ramp', 'shake.onboard_gain', 'shake.onboard_frequency', 'shake.onboard_damping'] },
  { k:'level', n:'Level horizon', d:'Straightens the camera with the horizon while it is on.',
    btns:[['level.button']], basic:['level.rate'], more:[['level.toggle', 'Toggle (one press turns it on, another off)'], 'level.roll', 'level.pitch', 'level.smoothing'] },
  { k:'speed', n:'Speed changes', d:'Go slower or faster on the fly: an alternative speed with one button, and raise or lower the base speed step by step.',
    btns:[['boost.move.button'], ['boost.turn.button'], ['speed_step.move.up'], ['speed_step.move.down'], ['speed_step.turn.up'], ['speed_step.turn.down']],
    basic:[['boost.move.factor', 'Translation: alternative speed'], ['boost.turn.factor', 'Turn: alternative speed']],
    more:[['boost.move.toggle', 'Alternative translation: toggle'], ['boost.move.ramp', 'Alternative translation: ramp'], ['boost.turn.toggle', 'Alternative turn: toggle'], ['boost.turn.ramp', 'Alternative turn: ramp'],
      () => nxSec('Raise / lower the translation speed'), () => stepFields('move', 'm/s', 100, 5000, 0.5, 10).slice(2), () => nxSec('Raise / lower the turn speed'), () => stepFields('turn', '°/s', 60, 720, 1, 10).slice(2)] },
  { k:'chase', n:'Aircraft view', d:'The camera goes with an aircraft: orbiting around it, fixed onboard, or free next to it.',
    btns:[['views.next_aircraft'], ['views.prev_aircraft'], ['views.f2', 'The camera follows the aircraft and the axes orbit it'], ['views.object', 'Fixed cameras on the aircraft'], ['views.orbit_free', 'Goes with the aircraft and moves with the six axes'], ['views.free', 'Lets go of the aircraft'], ['chase.button']],
    basic:['chase.distance', ['view_transition.duration', 'Travel time to the aircraft'], ['chase.onboard_speed', 'Onboard: speed when moving the camera']],
    more:['views.buttons', ['chase.toggle', 'Aircraft view: toggle'], 'chase.elevation', 'chase.azimuth', 'chase.frame', 'chase.lag', 'chase.orbit_rate', 'chase.zoom_rate', 'chase.min_distance', 'chase.max_distance', ['chase.onboard_turn', 'Onboard: turn speed'], 'view_transition.duration_long', 'view_transition.max_distance'] },
  { k:'cockpit', n:'Cockpit mode', d:'Moves the head inside the cockpit with the six axes. On reaching the edge, the camera leaves to the onboard view and comes back.',
    btns:[['views.cockpit']], basic:['views.cockpit_exit'], more:[] },
  { k:'inst', n:'Two DCS instances', d:'With two DCS open, one button passes control from one to the other.',
    btns:[['instance.switch']], basic:['instance.autostart'], more:['udp_port'] },
  { k:'tp', n:'Buttons for Touch Portal', d:'A controller button that triggers Touch Portal actions (OBS, other plugins…): when pressed, the plugin fires its «Controller button» event with the number of the slot. In Touch Portal, put the actions you want in that event (better in a Flow, so a screen button can use it too). It works in the free camera (F11), like the other buttons of the mod.',
    btns:[1, 2, 3, 4, 5, 6, 7, 8].map(i => ['tp_buttons.b' + i]), basic:[], more:[] },
];
const NX_BM_BTN = ['bookmarks.save', 'bookmarks.next', 'bookmarks.prev', 'bookmarks.delete'];
const nxHas = p => { const c = getPath(state, p); return isObj(c) && !!c.src; };
function nxFnBody(f){
  return [h('h3', { class:'nxt' }, f.n), nxSub(f.d), f.need ? note('', 'info', 'It only acts with ', h('b', {}, f.need), ' on.') : null,
    nxSec(f.btns.length > 1 ? 'Buttons' : 'Button'), ...f.btns.map(b => nxBtn(b[0], b[1])),
    f.basic.length ? nxSec('Settings') : null, ...f.basic.map(nxF), nxMore(f.more)];
}
/* ---------- resumen ---------- */
function nxSummary(devKey){
  const L = cwList().filter(b => nxDevKey(b) === devKey), ctl = {};
  L.forEach(b => { (ctl[b.show.toUpperCase()] = ctl[b.show.toUpperCase()] || { src:b.show, axis:b.path.startsWith('axes.'), n:[], m:[] })[b.sh ? 'm' : 'n'].push(b); });
  const ord = r => (r.axis ? '0' : '1') + r.src.toUpperCase().replace(/\d+/g, x => x.padStart(3, '0'));
  const rows = Object.values(ctl).sort((a, b) => ord(a) < ord(b) ? -1 : 1);
  const lab = b => b.path.startsWith('axes.') ? (NX_AXT[b.path.split('.')[1]] || b.label) + (b.path.endsWith('minus.src') ? ' (subtracts)' : '') : (NX_BL[b.path] || b.label);
  const cell = list => list.length ? h('td', {}, ...list.flatMap((b, i) => [i ? ', ' : null, h('a', { onclick: () => nxGoto(b.path) }, lab(b))]), list.length > 1 ? h('span', { class:'nxtag warn', style:'margin-left:8px' }, 'repeated') : null) : h('td', { class:'empty' }, '—');
  const tbl = (t, list) => list.length ? [nxSec(t), h('table', { class:'nxsum' }, h('tr', {}, h('th', {}, 'Control'), h('th', {}, 'Normal'), h('th', {}, 'With modifier')), ...list.map(r => h('tr', {}, h('td', { class:'ctl' }, r.src), cell(r.n), cell(r.m))))] : [];
  return [h('h3', { class:'nxt' }, devKey || 'Default controller'), nxSub(devKey ? 'What the mod uses from this controller.' : 'Axes and buttons without their own controller: they use ' + ((state.device_patterns || []).length ? '«' + state.device_patterns.join('», «') + '»' : 'any controller') + '.'),
    ...tbl('Axes', rows.filter(r => r.axis)), ...tbl('Buttons', rows.filter(r => !r.axis))];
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
  inicio:{ t:'First steps' },
  movimiento:{ t:'Movement', lead:'Which stick moves the camera, and how it feels.', items: () => [
    { k:'ejes', n:'Axes', tag:NX_AXK.filter(k => nxHas('axes.' + k)).length + ' de 7', body: () => [h('h3', { class:'nxt' }, 'Axes'),
      nxSub('Press ', h('b', {}, 'Assign'), ' and move the axis in the direction shown when hovering; if you hold the modifier while moving it, it is set «with modifier». The bar shows it live.'), ...nxAxisRows(false)] },
    { k:'tacto', n:'Feel', body: () => [h('h3', { class:'nxt' }, 'Feel'), nxSub('It applies to all axes; each axis can have its own deadzone and curve in its «More options».'),
      nxF('speed.move'), nxF('speed.turn'), nxF('smoothing'),
      h('div', { class:'peekrow' }, h('button', { type:'button', class:'btn sm', onclick: () => openSheet(true) }, svg('curve'), 'See the response curve')),
      nxMore(['deadzone', 'expo', 'zoom.mode', ['zoom.fov_rate', 'Zoom: speed'], ['zoom.fov_min', 'Tightest zoom'], ['zoom.fov_max', 'Widest zoom']])] },
    { k:'mandos', n:'Controllers', tag:String(NX.devs.length || nxPads().length), body: nxMandos },
  ] },
  funciones:{ t:'Functions', lead:'Each function, with its button and its settings in the same place. Without a button, it is operated from Touch Portal.',
    items: () => [
  { k:'mod', n:'Modifier button', tag:nxHas('shift') ? String(state.shift.src).replace(/^JOY_/, '') : 'no button', tagOn:nxHas('shift'), body: () => {
      const w = cwList().filter(b => b.sh);
      return [h('h3', { class:'nxt' }, 'Modifier button'),
        nxSub('A button that, while held, gives the others a second function: the same axis can be the zoom and, with the modifier, up and down. It is the controller\'s «shift»; by itself it does nothing.'),
        nxBind('shift', 'Modifier button'), nxSec('What you have with modifier'),
        w.length ? h('div', { class:'nxlist' }, ...w.map(b => h('div', {}, h('div', { class:'grow' }, h('b', {}, b.path.startsWith('axes.') ? NX_AXT[b.path.split('.')[1]] || b.label : NX_BL[b.path] || b.label), h('small', {}, b.show + ' + modifier')), h('button', { type:'button', class:'btn sm', onclick: () => nxGoto(b.path) }, 'Go'))))
          : nxSub('Nothing yet. Tick «With modifier» on an axis or a button, or hold the modifier while assigning it.')]; } },
      ].concat(NX_FN.map(f => ({ k:f.k, n:f.n, tag:f.btns.some(b => nxHas(b[0])) ? 'with button' : f.k === 'tp' ? 'no button' : 'Touch Portal', tagOn:f.btns.some(b => nxHas(b[0])), body: () => nxFnBody(f) }))) },
  marcadores:{ t:'Bookmarks', tab:'bm', lead:'Saved camera positions and routes between them.', items: () => nxMarcadores() },
  dcs:{ t:'DCS', tab:'view', lead:'Limits and settings set by DCS, not by the mod. They are saved as a copy in your Saved Games (the installation is not touched) and apply when DCS is restarted.', items: () => nxDcs() },
  resumen:{ t:'Summary', lead:'What each axis and each button of each controller does. Click a function to go to where it is set up.', items: () => {
    const L = cwList(), keys = [...new Set(L.map(nxDevKey))].sort();
    const free = Object.keys(NX_BL).filter(p => !nxHas(p) && p !== 'shift' && !p.startsWith('tp_buttons.'));   // (los de Touch Portal solo existen con botón)
    return [...keys.map(k => ({ k:'d:' + k, n:k || 'Default controller', tag:String(L.filter(b => nxDevKey(b) === k).length), body: () => nxSummary(k) })),
      { k:'none', n:'No button', tag:String(free.length), body: () => [h('h3', { class:'nxt' }, 'Functions without a button'), nxSub('They are operated from Touch Portal. Click one to give it a button.'),
        h('div', { class:'nxlist' }, ...free.map(p => h('div', {}, h('div', { class:'grow' }, h('b', {}, NX_BL[p])), h('button', { type:'button', class:'btn sm', onclick: () => nxGoto(p) }, 'Go'))))] }]; } },
  avanzado:{ t:'Advanced', lead:'Profiles, ports and diagnostics. Normally nothing needs changing here.', items: () => {
    const extra = Object.keys(state).filter(k => !KNOWN_KEYS.includes(k));
    return [
      { k:'perfiles', n:'Profiles', body: () => [h('h3', { class:'nxt' }, 'Profiles'), nxSub('Each profile is a full configuration saved under a name (in Config\\Camera6DOF profiles). Loading one does not change the DCS file until you press «Save».'), h('div', { id:'pfBody' })] },
      { k:'mod', n:'The mod', body: () => [h('h3', { class:'nxt' }, 'The mod'), nxF('enabled'), nxF('language'), nxF('cockpit_release'), nxF('debug.overlay'), nxF('udp_port'),
        extra.length ? note('', 'info', 'Options this configurator does not know, kept when saving: ', h('code', { class:'k' }, extra.join(', '))) : null] },
      { k:'rec', n:'Recorder', body: () => [h('h3', { class:'nxt' }, 'Recorder'), nxSub('To diagnose a fault: it records what the mod reads from DCS and what it does.'), nxF('debug.record'), nxF('debug.record_minutes'), nxF('debug.record_radius'), nxF('debug.record_keep')] },
      { k:'file', n:'File', body: () => [h('h3', { class:'nxt' }, 'Configuration file'), nxSub('Open another Camera6DOF.lua, download a copy or start from scratch.'),
        h('div', { class:'btnrow' }, h('button', { type:'button', class:'btn', id:'btnOpen', onclick:openFile }, svg('open'), 'Open file…'), h('button', { type:'button', class:'btn', id:'btnDownload', onclick:download }, svg('down'), 'Download'),
          h('button', { type:'button', class:'btn', id:'btnReset', onclick:resetDefaults }, svg('reset'), 'Start from scratch'), h('button', { type:'button', class:'btn', onclick: () => openSheet(true) }, svg('curve'), 'See the file'))] },
    ]; } },
};
function nxMandos(){
  const P = nxPads(), names = NX.devs.map(d => d.name);
  return [h('h3', { class:'nxt' }, 'Controllers'),
    nxSub('While you are in the free camera, DCS does not receive the controllers the mod uses; back in the cockpit, it does.'),
    nxSec('Controllers DCS sees'),
    names.length ? h('div', { class:'nxlist' }, ...NX.devs.map(d => h('div', {}, h('div', { class:'grow' }, h('b', {}, d.name), h('small', {}, d.axes.length + ' axes · ' + d.btns.length + ' buttons')))))
      : note('warn', 'info', cfgDir ? 'The mod has not listed your controllers yet. Open DCS once with Camera6DOF v0.28.0 or later and press «Read again».' : 'Connect the DCS Config folder to read the controllers DCS sees.'),
    h('div', { class:'btnrow' }, cfgDir ? h('button', { type:'button', class:'btn sm', onclick: async () => { await nxLoadDevs(); renderMain(); toast(NX.devs.length ? NX.devs.length + ' controller(s) read' : 'No controller list yet'); } }, 'Read again') : h('button', { type:'button', class:'btn sm primary', onclick: () => pfConnect() }, svg('folder'), 'Connect Config folder…'),
      NX.devDate ? h('span', { class:'hint' }, 'Listed by the mod on ' + NX.devDate) : null),
    nxSec('Controllers the browser sees'),
    P.length ? h('div', { class:'nxlist' }, ...P.map(p => { const cur = nxDcsName(p);
        const sel = h('select', { 'aria-label':'DCS controller' }, h('option', { value:'' }, names.length ? '(not paired)' : '(no DCS list)'), ...names.map(n => h('option', { value:n }, n)));
        sel.value = cur || ''; sel.addEventListener('change', () => { nxSetPair(p, sel.value); renderMain(); });
        return h('div', {}, h('div', { class:'grow' }, h('b', {}, nxPadName(p)), h('small', {}, p.axes.length + ' axes · ' + p.buttons.length + ' buttons' + (nxIsStd(p) ? ' · Xbox type' : ''))), h('span', { class:'hint' }, 'in DCS it is'), sel); }))
      : nxSub('None yet: press a button on each controller with this window active.'),
    nxSec('Default controllers'), nxF(['device_patterns', 'Default controllers']),
    nxSub('Axes and buttons without their own controller use these. A different controller (for example pedals) is noted on its axis when you assign it.')];
}
/* ---------- primeros pasos ---------- */
const NX_STEPS = [['DCS folder', 'where it is saved'], ['Your controller', 'which one you will use'], ['Axes', 'move them'], ['Done', 'let\'s fly']];
function nxInicio(){
  const st = NX.step, nav = d => () => { NX.step = Math.max(0, Math.min(3, st + d)); renderMain(); };
  const foot = (last) => h('div', { class:'nxfoot' }, st ? h('button', { type:'button', class:'btn', onclick:nav(-1) }, 'Back') : h('span'),
    last ? h('button', { type:'button', class:'btn primary', id:'nxFinish', onclick: async () => { await saveFile(); nxGo('movimiento'); } }, svg('save'), 'Save and finish') : h('button', { type:'button', class:'btn primary', id:'nxNext', onclick:nav(1) }, 'Next'));
  let card;
  if(st === 0){
    card = [h('h3', {}, '1 · Connect your DCS folder'), nxSub('Es ', h('b', {}, 'Saved Games\\DCS\\Config'), ' (or the DCS.openbeta one). The configurator saves your configuration there and reads which controllers DCS sees. It only needs doing once: it is remembered.'),
      !hasFS ? note('warn', 'info', 'This browser cannot open folders. With Chrome or Edge it saves directly; with this one, you can carry on and download the file at the end.')
        : cfgDir ? note('', 'info', h('b', {}, cfgDir.name + ' connected. '), loadedFromFile ? 'Your Camera6DOF.lua has been loaded. ' : 'There is no Camera6DOF.lua yet: it will be created on saving. ',
            NX.devs.length ? 'The mod has listed ' + NX.devs.length + ' controller(s).' : 'The mod has not listed your controllers yet: open DCS once (the menu is enough) with Camera6DOF v0.28.0 or later.')
        : h('button', { type:'button', class:'btn primary', id:'nxConnect', onclick: () => pfConnect() }, svg('folder'), pfNeedsPerm ? 'Reconnect folder (permission)…' : 'Connect DCS Config folder…')];
  } else if(st === 1){
    const P = nxPads(), names = NX.devs.length ? NX.devs.map(d => [d.name, d.axes.length + ' axes · ' + d.btns.length + ' buttons · seen by DCS']) : P.map(p => [nxDcsName(p) || nxPadName(p), 'seen by the browser']);
    const pats = (state.device_patterns || []).map(x => String(x).toLowerCase());
    card = [h('h3', {}, '2 · What will you move the camera with?'), nxSub('Tick the main controller. You can use another one for some axis (for example pedals for roll): just move it when assigning that axis.'),
      ...(names.length ? names.map(([n, s]) => { const r = h('input', { type:'radio', name:'nxdev' }); r.checked = pats.length === 1 && n.toLowerCase().includes(pats[0]);
          r.addEventListener('change', () => { set('device_patterns', [n]); renderMain(); }); return h('label', { class:'nxdev' }, r, h('div', {}, h('b', {}, n), h('small', {}, s))); })
        : [note('warn', 'info', 'There is no controller list yet. Open DCS once with the mod installed so it lists them, or press a controller button so the browser sees it. You can also carry on: assigning the axes by moving them notes the controller.')]),
      pats.length ? nxSub('Right now: «' + state.device_patterns.join('», «') + '».') : null];
  } else if(st === 2){
    card = [h('h3', {}, '3 · Move each axis'), nxSub('Press ', h('b', {}, 'Assign'), ' and move the stick or trigger you want for that movement, in the direction shown. If you are not going to use a movement, leave it unassigned.'), ...nxAxisRows(true)];
  } else {
    card = [h('h3', {}, '4 · Done'), nxSub('Save and open DCS. In a mission, press ', h('b', {}, 'F11'), ' and move the controller.'),
      h('div', { class:'nxlist' },
        h('div', {}, h('div', { class:'grow' }, h('b', {}, 'Adjust how it moves'), h('small', {}, 'Speed, smoothing, direction of each axis')), h('button', { type:'button', class:'btn sm', onclick: () => nxGo('movimiento') }, 'Movement')),
        h('div', {}, h('div', { class:'grow' }, h('b', {}, 'Follow an aircraft, onboard cameras, automatic zoom…'), h('small', {}, 'Each function, with its button and its settings')), h('button', { type:'button', class:'btn sm', onclick: () => nxGo('funciones') }, 'Functions')),
        h('div', {}, h('div', { class:'grow' }, h('b', {}, 'See what each button of each controller does'), h('small', {}, 'Summary of everything assigned')), h('button', { type:'button', class:'btn sm', onclick: () => nxGo('resumen') }, 'Summary')))];
  }
  return [h('div', { class:'nxhead' }, h('h2', {}, 'First steps'), h('p', {}, 'Four steps and the camera moves. Everything else can be adjusted later, or never touched.')),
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
    h('button', { type:'button', class:'btn', id:'btnSheet', onclick: () => openSheet(true) }, svg('curve'), 'See file'),
    h('button', { type:'button', class:'btn primary', id:'btnSave', title:'Save the configuration', onclick:saveFile }, svg('save'), 'Save', kbd));
  else if(ui.tab === 'bm') A.replaceChildren(
    h('button', { type:'button', class:'btn', id:'bmExportTop', onclick:bmExportAll }, svg('down'), 'Export all'),
    h('button', { type:'button', class:'btn primary', id:'bmSaveAll', onclick:nxSaveAll }, svg('save'), 'Save', kbd));
  else A.replaceChildren(
    h('button', { type:'button', class:'btn primary', id:'vwSave', onclick:nxVwSaveAll }, svg('save'), vwDest === 'inst' ? 'Save to installation' : 'Save copy', kbd));
}
/* en Marcadores hay opciones del mod (botones, tiempos) y archivos de marcadores: «Guardar» guarda las dos cosas */
async function nxSaveAll(){ if(modDirty()) await saveFile(); if(bmDirty()) await bmSaveAll(); }
function renderDock(){}
function renderRail(){}
function updateRail(){}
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
  kids.push(h('p', { class:'foot', id:'credit' }, 'Camera6DOF by Deliverator. It may be redistributed crediting the author; commercial use is not allowed without contacting the author first (CC BY-NC 4.0). Made for Camera6DOF v0.31.0.'));
  m.replaceChildren(...kids);
  renderHeader();
  paintLoadMsg(); paintProfiles();
  derived();
  window.scrollTo({ top:y, behavior:'instant' });
  if(focusId){ const e = document.getElementById(focusId); if(e) e.focus({ preventScroll:true }); }
}
/* en DCS la cabecera habla de los dos archivos (View.lua y Server.lua), no del ultimo que se toco */
{ const f0 = updateStatus; updateStatus = function(){ f0(); if(ui.tab !== 'view') return;
    const L = Object.keys(VW_FILES).map(k => VW[k]), dirty = L.some(F => F.dirty);
    const txt = dirty ? 'Unsaved changes' : L.every(F => F.cur == null) ? 'Not loaded' : L.some(F => F.savedText != null) ? 'Copy saved' : 'Originals';
    $('#status').replaceChildren(h('span', {}, h('b', {}, 'View.lua and Server.lua')), h('span', { class:'pill' + (dirty ? ' dirty' : '') }, h('i'), txt)); }; }
updateActions = function(){ if(ui.tab !== 'view') return; const b = $('#vwSave'); if(b) b.disabled = Object.keys(VW_FILES).every(k => VW[k].cur == null); };
bmPaint = function(){ if(ui.tab === 'bm') renderMain(); };       // (ui_bm.js y ui_rt.js lo llaman tras cada cambio de la lista)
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
  try{ nxPadStatus(); nxTrack(); nxPoll(); }catch(e){ const b = $('#padBar'); if(b) b.textContent = 'Error detecting controllers: ' + e.message; }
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
  VW, vwLoad, get bm(){ return bmGroups; }, get rt(){ return rtFiles; }, bmRefresh, get vwKind(){ return vwKind; } };
