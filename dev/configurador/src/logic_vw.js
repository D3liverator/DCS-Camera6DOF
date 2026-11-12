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
  View:   [['cockpit','Ratón y cabina'], ['ext','Vistas externas (F2, F3, F4…)'], ['free','Cámara libre (F11)'], ['fluc','Temblor de cámara por tipo de vista'], ['other','Otros parámetros']],
  Server: [['srv','Restricciones de vistas'], ['other','Otros parámetros']]
};
/* [grupo, etiqueta, ayuda, min, max, paso, unidad]  (min/max solo definen el deslizador) */
const VW_CAT = {
  View: {
    mouseSpeedCoeff:['cockpit','Sensibilidad general del ratón','Las velocidades del ratón en cabina y en vistas externas se calculan a partir de este coeficiente.',0,2,0.01],
    CockpitMouse:['cockpit','Mirar con el ratón en cabina',''],
    CockpitKeyboardAccelerationSlow:['cockpit','Teclado en cabina · aceleración lenta','',0,200,1],
    CockpitKeyboardAccelerationNormal:['cockpit','Teclado en cabina · aceleración normal','',0,200,1],
    CockpitKeyboardAccelerationFast:['cockpit','Teclado en cabina · aceleración rápida','',0,200,1],
    CockpitKeyboardZoomAcceleration:['cockpit','Teclado en cabina · aceleración del zoom','',0,1000,1],
    CockpitPanStepHor:['cockpit','Salto de panorámica horizontal','',0,180,1,'°'],
    CockpitPanStepVert:['cockpit','Salto de panorámica vertical','',0,180,1,'°'],
    CockpitHAngleAccelerateTimeMax:['cockpit','Tiempo máx. de aceleración horizontal','',0,3,0.01,'s'],
    CockpitVAngleAccelerateTimeMax:['cockpit','Tiempo máx. de aceleración vertical','',0,3,0.01,'s'],
    CockpitZoomAccelerateTimeMax:['cockpit','Tiempo máx. de aceleración del zoom','',0,3,0.01,'s'],
    ExternalMouse:['ext','Mirar con el ratón en vistas externas',''],
    ExternalViewAngleMin:['ext','Campo de visión mínimo (zoom máximo)','Límite de acercamiento con el zoom de las vistas externas y de la cámara libre. DCS también recorta aquí el zoom del mod: para que el FOV mínimo del mod funcione, este valor tiene que ser igual o menor. 3° (el valor de serie) es también el mínimo del motor: poner menos no da más zoom. Se aplica al reiniciar DCS.',3,30,0.1,'°'],
    ExternalViewAngleMax:['ext','Campo de visión máximo (zoom mínimo)','',30,180,1,'°'],
    ExternalViewAngleDefault:['ext','Campo de visión predeterminado','',10,140,1,'°'],
    ExternalKeyboardZoomAcceleration:['ext','Zoom con teclado · aceleración','El zoom proporcional de Camera6DOF pulsa estas teclas: estos valores cambian lo fino o brusco que resulta.',0,100,0.5],
    ExternalKeyboardZoomAccelerateTimeMax:['ext','Zoom con teclado · tiempo máx. de aceleración','',0,5,0.05,'s'],
    ExternalZoomBrakeTimeMax:['ext','Zoom con teclado · tiempo de frenado','',0,2,0.05,'s'],
    ExternalKeyboardAccelerationSlow:['ext','Teclado externo · aceleración lenta','',0,10,0.1],
    ExternalKeyboardAccelerationNormal:['ext','Teclado externo · aceleración normal','',0,50,0.5],
    ExternalKeyboardAccelerationFast:['ext','Teclado externo · aceleración rápida','',0,100,1],
    ExternalAngleAcceleration:['ext','Aceleración angular','',0,300,1],
    ExternalAngleAccelerateTimeMax:['ext','Tiempo máx. de aceleración angular','',0,10,0.1,'s'],
    ExternalMoveAcceleration:['ext','Aceleración de movimiento','',0,200,1],
    ExternalMoveAccelerateTimeMax:['ext','Tiempo máx. de aceleración de movimiento','',0,10,0.1,'s'],
    ExternalBrakeTimeMax:['ext','Tiempo de frenado','',0,5,0.05,'s'],
    ExternalCameraInertia:['ext','Inercia de la cámara externa',''],
    CameraBookmarkAnimationTime:['ext','Duración de la animación entre marcadores','',0,10,0.1,'s'],
    CameraAnimationTime:['ext','Duración de la animación de cambio de vista','',0,10,0.1,'s'],
    FreeCamera_speedWSNormal:['free','Velocidad normal adelante/atrás (W/S)','Es la que usa el teclado de DCS; Camera6DOF usa sus propias velocidades.',0,20000,1,'m/s'],
    FreeCamera_speedWSFast:['free','Velocidad rápida adelante/atrás','',0,50000,10,'m/s'],
    FreeCamera_speedWSSlow:['free','Velocidad lenta adelante/atrás','',0,2000,1,'m/s'],
    FreeCamera_AD_WS_coeff:['free','Velocidad lateral (A/D) respecto a W/S','Las velocidades A/D se calculan multiplicando las de W/S por este coeficiente.',0,2,0.01],
    FreeCamera_EQ_WS_coeff:['free','Velocidad vertical (E/Q) respecto a W/S','',0,2,0.005],
    FreeCamera_speedScaleMin:['free','Escala de velocidad mínima','',0,1,0.001],
    FreeCamera_speedScaleMax:['free','Escala de velocidad máxima','',1,100,0.5],
    FreeCamera_useRealTime:['free','Usar tiempo real','Por el nombre, la cámara libre no depende del tiempo de simulación (pausa). No comprobado.'],
    FreeCameraAngleIncrement:['free','Incremento angular','',0,20,0.1],
    FreeCameraDistanceIncrement:['free','Incremento de distancia','',0,1000,1],
    FreeCameraLeftRightIncrement:['free','Incremento lateral','',0,20,0.1],
    FreeCameraAltitudeIncrement:['free','Incremento de altitud','',0,20,0.1],
    FreeCameraScalarSpeedAcceleration:['free','Aceleración del escalar de velocidad','',0,2,0.01],
    FreeCameraMoveAcceleration:['free','Aceleración de movimiento','',0,10000,10],
    FreeCameraMoveAccelerateTimeMax:['free','Tiempo máx. de aceleración','',0,30,0.1,'s'],
    FreeCameraBrakeTimeMax:['free','Tiempo de frenado','',0,10,0.05,'s'],
    FreeCamera_inputLayer:['free','Teclas WASDEQ activas por defecto en cámara libre','Se alterna en el juego con RAlt+RCtrl+RShift+F11.'],
    ObjectCamera_inputLayer:['free','Teclas WASDEQ activas por defecto en vista de objeto',''],
    SupercarrierCamera_inputLayer:['free','Teclas WASDEQ activas por defecto en el Supercarrier',''],
    PlaneCameraFluctus:['fluc','Cabina / avión','"Fluctus" es el nombre del juego; por lo que parece, una oscilación de la cámara en cada tipo de vista.'],
    ArcadeCameraFluctus:['fluc','Vista arcade',''],
    WingmanCameraFluctus:['fluc','Vista de punto de ala',''],
    FlyByCameraFluctus:['fluc','Vista de sobrevuelo (fly-by)',''],
    ObjectCameraFluctus:['fluc','Vista de objeto',''],
    WeaponCameraFluctus:['fluc','Vista de arma',''],
    GroundCameraFluctus:['fluc','Vista de terreno',''],
    NavyCameraFluctus:['fluc','Vista naval',''],
    FreeCameraFluctus:['fluc','Cámara libre (F11)','Si con el mod notas un temblor en F11, prueba a desactivarlo (hipótesis, sin comprobar).']
  },
  Server: {
    DisableCombatViews:['srv','Desactivar las vistas de combate (F5 y Ctrl+F5)',''],
    CameraTerrainRestriction:['srv','Impedir que la cámara atraviese el terreno','Desactivado, la cámara libre puede bajar del suelo. En multijugador manda el servidor.'],
    ShowTargetInfo:['srv','Mostrar información del objetivo',''],
    ExternalObjectsLockDistance:['srv','Distancia de bloqueo de objetos en vistas externas','',0,100000,100,'m'],
    hAngleCustomDefault:['srv','Vista personalizada · ángulo horizontal por defecto','',-180,180,1,'°'],
    vAngleCustomDefault:['srv','Vista personalizada · ángulo vertical por defecto','',-90,90,1,'°'],
    vAngleCustomMin:['srv','Vista personalizada · ángulo vertical mínimo','',-90,90,1,'°'],
    vAngleCustomMax:['srv','Vista personalizada · ángulo vertical máximo','',-90,90,1,'°'],
    UseGreenieBoardLandingDataHistory:['srv','Historial de aterrizajes (sala de briefing del portaaviones)',''],
    UseKillBoardDataHistory:['srv','Historial de derribos','']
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
function fmtShow(v){ return typeof v === 'boolean' ? (v ? 'sí' : 'no') : String(+Number(v).toFixed(4)); }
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
  if(inst) return '-- [Camera6DOF] Archivo de la instalacion modificado por el configurador; base ' + h + '. Original en ' + VW_FILES[kind] + '.c6d_original.' + eol + F.cur;
  return '-- [Camera6DOF] Copia completa de ' + VW_FILES[kind] + ' de la instalacion de DCS; base ' + h + '. Generada por el configurador.' + eol + F.cur;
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
  if(blocks.length){ const eol = t.includes('\r\n') ? '\r\n' : '\n'; t = t.replace(/\s*$/, '') + eol + eol + '-- [Camera6DOF] funciones personalizadas conservadas de tu copia anterior' + eol + blocks.join(eol) + eol; }
  return { text:t, kept, lost, funcs:vwCustom(kind) };
}
