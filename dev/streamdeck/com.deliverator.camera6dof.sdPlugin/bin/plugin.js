// Camera6DOF (Deliverator): plugin de Stream Deck para el mod Camera6DOF de DCS World.
// Se puede redistribuir citando la autoria; no se permite su uso comercial sin contacto previo con el autor.
//
// Stream Deck lo arranca solo (manifest.json, Node.js 20 que trae Stream Deck 6.4 o posterior). Hace de puente entre Stream Deck
// (WebSocket en 127.0.0.1) y el mod (UDP en 127.0.0.1): manda las ordenes de las teclas al puerto de ordenes de cada instancia de
// DCS (por defecto 47713 y 47714) y recibe el estado que publican en el puerto 47701 (remote.notify_port2 del mod; el 47700 es
// el del plugin de Touch Portal, asi pueden estar los dos en marcha), con el que pinta cada tecla (rotulo, dato y color).
// Es el mismo protocolo que el plugin de Touch Portal (dev/touchportal/Camera6DOF/plugin.ps1) y las mismas tablas (gen.py).
// Registro en %TEMP%\Camera6DOF_StreamDeck.log.
'use strict';
const dgram = require('dgram');
const fs = require('fs');
const os = require('os');
const path = require('path');
const { spawn } = require('child_process');
const WebSocket = require('ws');
const T = require('./tablas.js');

const TEMP = process.env.TEMP || process.env.TMP || os.tmpdir();
const LOG = process.env.C6D_SD_LOG || path.join(TEMP, 'Camera6DOF_StreamDeck.log');
try { if (fs.statSync(LOG).size > 1048576) fs.unlinkSync(LOG); } catch (e) { /* no existe */ }
function p2(n) { return (n < 10 ? '0' : '') + n; }
function log(m) {
    try {
        const d = new Date();
        const ms = d.getMilliseconds();
        const ts = d.getFullYear() + '-' + p2(d.getMonth() + 1) + '-' + p2(d.getDate()) + ' ' + p2(d.getHours()) + ':' + p2(d.getMinutes()) + ':' + p2(d.getSeconds()) +
            '.' + (ms < 10 ? '00' : ms < 100 ? '0' : '') + ms;
        fs.appendFileSync(LOG, ts + '  ' + m + '\r\n');
    } catch (e) { /* sin registro */ }
}
function fold(s) { return String(s == null ? '' : s).normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLowerCase().trim(); }

// ---------------------------------------------------------------------------- argumentos de Stream Deck
const ARG = {};
for (let i = 2; i + 1 < process.argv.length; i += 2) ARG[String(process.argv[i]).replace(/^-+/, '')] = process.argv[i + 1];
const SD_PORT = parseInt(ARG.port, 10);
const SD_UUID = ARG.pluginUUID || '';
const SD_EVENT = ARG.registerEvent || 'registerPlugin';

// ---------------------------------------------------------------------------- ajustes del plugin (globales) y estado
const CFG = { port1: 47713, port2: 47714, statePort: 47701, folder1: 'DCS', folder2: '', followFocus: true, autoSwitcher: true };
const Ports = [CFG.port1, CFG.port2];
const Folders = [CFG.folder1, CFG.folder2];
const NAMES = path.join(TEMP, 'Camera6DOF_StreamDeck_names.txt');
const Learned = ['', ''];
try { const l = fs.readFileSync(NAMES, 'utf8').split(/\r?\n/); for (let j = 0; j < 2 && j < l.length; j++) Learned[j] = l[j].trim(); } catch (e) { /* aun no */ }
const SWITCH_TRIGGER = path.join(TEMP, 'Camera6DOF_switch.trigger');
const SWITCH_ALIVE = path.join(TEMP, 'Camera6DOF_switch.alive');
const FOCUS_PATH = path.join(TEMP, 'Camera6DOF_focus.txt');
const TOGGLES = ['track', 'sticky', 'take_track', 'level', 'boost_move', 'boost_turn', 'autozoom', 'group_fit', 'shake', 'orbit', 'rt_play', 'rt_loop', 'dof_follow',
    'dof_osd', 'rec', 'chase'];
const TEXTKEYS = ['rt', 'bm_name', 'grp_name', 'msg', 'tgt', 'tgt_type', 'veh', 'veh_unit', 'veh_type', 'nxt', 'prv', 'bmv_next', 'bmv_prev', 'cam', 'sel_ac', 'sel_vw',
    'sel_bm', 'sel_ac_prev', 'sel_ac_next', 'sel_vw_prev', 'sel_vw_next', 'sel_bm_prev', 'sel_bm_next', 'dof_prof', 'dof_src', 'dof_prof_sel', 'dof_sel', 'dof_tgt',
    'dof_sel_prev', 'dof_sel_next', 'dof_prof_prev', 'dof_prof_next', 'rt_prev', 'rt_next'];
let Target = 0;
let FocusInst = -2;            // -2 = sin datos, -1 = otra ventana (no DCS), 0 / 1 = instancia
let focusSeen = '';
let SwitcherOn = false;
let switcherLaunch = 0;
let switchCount = 0;
let TwoInst = false;
const inst = [null, null];     // por instancia: { t: ms de la ultima noticia, kv: clave=valor del ultimo estado }
const holds = {};              // 'orden|puerto' -> { cmd, port, next }
const stat = { sdIn: 0, sent: 0, rx1: 0, rx2: 0, rxOther: 0, errs: 0 };
let hinted = false;

// ---------------------------------------------------------------------------- UDP con el mod
// Dos sockets, como el mod: en Windows, enviar a un puerto sin nadie escuchando (DCS cerrado) puede hacer fallar la recepcion
let rx = null;
const tx = dgram.createSocket('udp4');
tx.on('error', function (e) { if (stat.errs++ < 20) log('error del socket de envio: ' + e.message); });
function openUdp() {
    if (rx) { try { rx.close(); } catch (e) { /* ya cerrado */ } }
    const s = dgram.createSocket('udp4');
    rx = s;
    s.on('error', function (e) {
        if (rx !== s) return;
        log('ERROR: no se pudo escuchar en 127.0.0.1:' + CFG.statePort + ' (' + e.message + '). Otro programa usa ese puerto? Las ordenes se envian igualmente');
        try { s.close(); } catch (e2) { /* ya cerrado */ }
    });
    s.on('message', function (buf) { try { onMod(buf.toString('latin1')); } catch (e) { if (stat.errs++ < 50) log('ERROR al leer el estado: ' + e.message); } });
    s.bind(CFG.statePort, '127.0.0.1', function () { log('escuchando el estado del mod en 127.0.0.1:' + CFG.statePort + '; ordenes a ' + Ports.join(' / ')); });
}
function sendMod(port, cmd, op, quiet) {
    if (!quiet) log('-> DCS 127.0.0.1:' + port + '  ' + cmd + ' ' + op);
    stat.sent++;
    const b = Buffer.from('C6R1 ' + Date.now() + ' ' + cmd + ' ' + op, 'ascii');
    try { tx.send(b, 0, b.length, port, '127.0.0.1', function (e) { if (e && stat.errs++ < 20) log('error al enviar a ' + port + ': ' + e.message); }); }
    catch (e) { log('error al enviar a ' + port + ': ' + e.message); }
}
function unesc(v) { try { return decodeURIComponent(v); } catch (e) { return v; } }
function onMod(data) {
    if (/^C6E1 /.test(data)) return;                      // avisos de los botones para Touch Portal: aqui no se usan
    const m = /^C6S1 (\d+) (.*)$/.exec(data);
    if (!m) { if (stat.errs++ < 20) log('estado no valido: ' + data.substring(0, 80)); return; }
    const p = parseInt(m[1], 10);
    let i = -1;
    for (let j = 0; j < 2; j++) if (Ports[j] === p) i = j;
    if (i < 0) { if (stat.rxOther++ < 5) log('estado de un puerto que no esta en los ajustes: ' + p + ' (puertos: ' + Ports.join(' / ') + ')'); return; }
    if (i === 0) stat.rx1++; else stat.rx2++;
    const kv = {};
    const parts = m[2].split(' ');
    for (let k = 0; k < parts.length; k++) {
        const e = parts[k].indexOf('=');
        if (e <= 0) continue;
        const key = parts[k].substring(0, e);
        let v = parts[k].substring(e + 1);
        if (TEXTKEYS.indexOf(key) >= 0) v = unesc(v);       // textos codificados %XX (UTF-8)
        kv[key] = v;
    }
    const old = inst[i];
    if (!old || old.kv.mission !== kv.mission) log('instancia ' + (i + 1) + ' (' + kv.inst + ', puerto ' + p + '): mision=' + kv.mission + ' v' + kv.ver);
    inst[i] = { t: Date.now(), kv: kv };
    if (kv.inst && Learned[i] !== kv.inst) {
        Learned[i] = String(kv.inst);
        try { fs.writeFileSync(NAMES, Learned.join('\r\n') + '\r\n', 'utf8'); } catch (e) { /* no importa */ }
        log('instancia ' + (i + 1) + ': carpeta de Saved Games = ' + kv.inst);
    }
    dirty = true;
}

// ---------------------------------------------------------------------------- estado de una instancia (igual que Get-Group del plugin de Touch Portal)
function S(v) { return v == null ? '' : String(v); }
function dist(d) { return d >= 1000 ? (d / 1000).toFixed(2) + ' km' : d.toFixed(0) + ' m'; }
function getGroup(i) {
    const s = inst[i];
    const kv = s ? s.kv : {};
    const g = {};
    let status;
    if (!s) status = 'none';
    else if (kv.mission !== '1') status = 'menu';
    else if (Date.now() - s.t > 3000) status = 'quiet';
    else status = 'live';
    g.status = T.T_STATUS[status];
    const live = status === 'live';
    g._live = live;
    g.name = s && kv.inst ? kv.inst : '\u2014';
    const vn = live ? T.VIEWNAME[kv.view] : null;
    g.view = vn != null ? vn : '\u2014';
    TOGGLES.forEach(function (k) { g[k] = live && kv[k] === '1' ? 'On' : 'Off'; });
    ['free', 'object', 'external', 'orbit_free'].forEach(function (v) { g['view_' + v] = live && kv.view === v ? 'On' : 'Off'; });
    g.speed_move = live ? S(kv.speed_move) : '\u2014';
    g.speed_turn = live ? S(kv.speed_turn) : '\u2014';
    ['bm', 'grp'].forEach(function (k) {
        let pos = '', name = '';
        const mm = live ? /^(\d+)\/(\d+)$/.exec(S(kv[k])) : null;
        if (mm) {
            if (parseInt(mm[1], 10) > 0) { pos = kv[k]; name = S(kv[k + '_name']); }
            else if (parseInt(mm[2], 10) > 0) pos = '-/' + mm[2];
        }
        g[k + '_pos'] = pos; g[k + '_name'] = name;
    });
    g.msg = live ? S(kv.msg) : '';
    const num = function (k) { const x = parseFloat(kv[k]); return live && isFinite(x) && x >= 0 ? x : null; };
    const hasT = live && S(kv.tgt) !== '';
    g.tgt_name = hasT ? S(kv.tgt) : '';
    g.tgt_type = hasT ? S(kv.tgt_type) : '';
    g.tgt_n = hasT ? S(kv.tgt_n) : '';
    const d = num('tgt_dist'); g.tgt_dist = hasT && d != null ? dist(d) : '';
    const a = num('tgt_alt'); g.tgt_alt = hasT && a != null ? a.toFixed(0) + ' m \u00b7 ' + (a * 3.28084).toFixed(0) + ' ft' : '';
    const h = num('tgt_agl'); g.tgt_agl = hasT && h != null ? h.toFixed(0) + ' m \u00b7 ' + (h * 3.28084).toFixed(0) + ' ft' : '';
    const v = num('tgt_spd'); g.tgt_spd = hasT && v != null ? (v * 3.6).toFixed(0) + ' km/h \u00b7 ' + (v * 1.943844).toFixed(0) + ' kt' : '';
    const hasV = live && (kv.vmode === 'free' || kv.vmode === 'ext');
    g.veh_group = hasV ? S(kv.veh) : '';
    g.veh_unit = hasV ? S(kv.veh_unit) : '';
    g.veh_type = hasV ? S(kv.veh_type) : '';
    g.veh_n = hasV && S(kv.veh_n) !== '0' ? S(kv.veh_n) : '';
    g.next_name = hasV ? S(kv.nxt) : '';
    g.next_n = hasV && S(kv.nxt) !== '' ? S(kv.nxt_n) : '';
    g.prev_name = hasV ? S(kv.prv) : '';
    g.prev_n = hasV && S(kv.prv) !== '' ? S(kv.prv_n) : '';
    const bn = hasV ? (parseInt(kv.bmv_n, 10) || 0) : 0;
    const hasB = hasV && bn > 0;
    g.bm_next_name = hasB ? S(kv.bmv_next) : '';
    g.bm_next_pos = hasB ? S(kv.bmv_ni) + '/' + bn : '';
    g.bm_prev_name = hasB ? S(kv.bmv_prev) : '';
    g.bm_prev_pos = hasB ? S(kv.bmv_pi) + '/' + bn : '';
    g.cam_name = live ? S(kv.cam) : '';
    [['ac', 'sel_ac'], ['view', 'sel_vw'], ['bm', 'sel_bm']].forEach(function (p) {
        const n = live ? (parseInt(kv[p[1] + '_n'], 10) || 0) : 0;
        g['sel_' + p[0] + '_name'] = live ? S(kv[p[1]]) : '';
        g['sel_' + p[0] + '_pos'] = n > 0 ? '[' + S(kv[p[1] + '_i']) + '/' + n + ']' : '';
        [['prev', '_pi'], ['next', '_ni']].forEach(function (w) {
            g['sel_' + p[0] + '_' + w[0] + '_name'] = n > 0 ? S(kv[p[1] + '_' + w[0]]) : '';
            g['sel_' + p[0] + '_' + w[0] + '_pos'] = n > 0 ? '[' + S(kv[p[1] + w[1]]) + '/' + n + ']' : '';
        });
    });
    const rn = live ? (parseInt(kv.rt_n, 10) || 0) : 0;
    const hasR = rn > 0;
    g.rt_name = hasR ? S(kv.rt) : '';
    g.rt_pos = hasR ? '[' + S(kv.rt_i) + '/' + rn + ']' : '';
    g.rt_keys = hasR ? S(kv.rt_keys) : '';
    g.rt_len = hasR ? S(kv.rt_len) + ' s' : '';
    g.rt_cur = hasR && S(kv.rt_cur) !== '' && S(kv.rt_cur) !== '0' ? S(kv.rt_cur) + '/' + S(kv.rt_keys) : '';
    // v1.2: lo que elegirian las flechas (como Get-Group del plugin de Touch Portal v39)
    g.rt_prev_name = hasR ? S(kv.rt_prev) : '';
    g.rt_next_name = hasR ? S(kv.rt_next) : '';
    const rk = hasR ? (parseInt(S(kv.rt_keys), 10) || 0) : 0, rc = hasR ? (parseInt(S(kv.rt_cur), 10) || 0) : 0;
    g.rt_kf_next = rk > 0 ? (rc > 0 ? rc % rk + 1 : 1) + '/' + rk : '';
    g.rt_kf_prev = rk > 0 ? (rc > 0 ? (rc + rk - 2) % rk + 1 : rk) + '/' + rk : '';
    g.rt_spd = hasR && S(kv.rt_spd) !== '' ? S(kv.rt_spd) + ' m/s' : '';   // v1.3
    g.rt_kf = hasR && g.rt_play === 'On' ? (S(kv.rt_kf) === '0' ? 'travel' : S(kv.rt_kf) + '/' + S(kv.rt_keys)) : '';
    const cp = live ? S(kv.cockpit) : '0';
    g.cockpit = T.T_COCKPIT[cp === '1' || cp === '2' ? cp : '0'];
    const df = live ? S(kv.dof) : '-1';
    const hasD = live && (df === '0' || df === '1');
    g.dof = T.T_DOF[hasD ? df : '-1'];
    g.dof_profile = hasD ? S(kv.dof_prof) : '';
    g.dof_f = hasD ? 'f/' + S(kv.dof_f) : '';
    const fd = num('dof_focus'); g.dof_focus = hasD && fd != null && fd > 0 ? dist(fd) : '';
    g.dof_src = hasD ? (S(kv.dof_src) === 'externo' ? 'Camera6DOF' : S(kv.dof_src)) : '';
    const auto = function (x) { return S(x).replace(/^Automatico$/, 'Automatic'); };
    g.dof_sel = hasD ? auto(kv.dof_sel) : '';
    const sd = num('dof_sel_dist'); g.dof_sel_dist = hasD && sd != null && sd > 0 ? dist(sd) : '';
    g.dof_tgt = hasD ? S(kv.dof_tgt) : '';
    const ph = hasD && T.T_PHASE[S(kv.dof_phase)] != null ? S(kv.dof_phase) : 'auto';
    g.dof_phase = T.T_PHASE[ph];
    g.dof_focus_on = ph !== 'auto' ? 'On' : 'Off';
    g.dof_profile_sel = hasD ? S(kv.dof_prof_sel) : '';
    g.dof_f_sel = hasD ? 'f/' + S(kv.dof_f_sel) : '';
    g.dof_sel_prev = hasD ? auto(kv.dof_sel_prev) : '';
    g.dof_sel_next = hasD ? auto(kv.dof_sel_next) : '';
    g.dof_f_prev = hasD ? 'f/' + S(kv.dof_f_prev) : '';
    g.dof_f_next = hasD ? 'f/' + S(kv.dof_f_next) : '';
    g.dof_profile_prev = hasD ? S(kv.dof_prof_prev) : '';
    g.dof_profile_next = hasD ? S(kv.dof_prof_next) : '';
    g.dof_trans = hasD ? S(kv.dof_trans) + ' s' : '';
    const mm2 = num('dof_mm'); g.dof_focal = hasD && mm2 != null && mm2 > 0 ? mm2.toFixed(0) + ' mm' : '';
    return g;
}

// ---------------------------------------------------------------------------- ventana activa y vigilante de cambio de ventana (como el plugin de Touch Portal)
function setTarget(t, why) {
    Target = t;
    dirty = true;
    log('instancia de destino: ' + (t + 1) + ' (puerto ' + Ports[t] + ')' + (why ? ' - ' + why : ''));
}
function readFocus() {
    let txt;
    try { txt = fs.readFileSync(FOCUS_PATH, 'utf8'); } catch (e) { return; }
    if (txt === focusSeen) return;
    focusSeen = txt;
    dirty = true;
    if (!/dcs=1/.test(txt)) { FocusInst = -1; return; }
    let k = -1;
    let m = /ports=([\d,]*)/.exec(txt);
    if (m) {
        const pl = m[1].split(',').filter(function (x) { return x !== ''; }).map(function (x) { return parseInt(x, 10); });
        for (let j = 0; j < 2; j++) if (pl.indexOf(Ports[j]) >= 0) k = j;
    }
    m = /inst=(\S+)/.exec(txt);
    if (k < 0 && m) {
        const nm = fold(m[1]).replace(/\s/g, '_');
        for (let j = 0; j < 2; j++) {
            const a = fold(Learned[j]).replace(/\s/g, '_'), f = fold(Folders[j]).replace(/\s/g, '_');
            if ((a !== '' && a === nm) || (a === '' && f !== '' && f === nm)) k = j;
        }
    }
    if (k < 0) { log('ventana activa: una instancia de DCS que no reconozco (' + txt.trim() + '); revisa los puertos / carpetas de los ajustes'); FocusInst = -1; return; }
    FocusInst = k;
    if (CFG.followFocus && k !== Target) setTarget(k, 'ventana de DCS activa (clic con el raton o cambio de ventana)');
}
function switcherAlive() { try { return Date.now() - fs.statSync(SWITCH_ALIVE).mtimeMs <= 5000; } catch (e) { return false; } }
// El vigilante (switch_instance.ps1) va tambien con este plugin: con dos instancias, si no esta en marcha se lanza oculto y termina
// con el plugin (-Parent). Nunca hay dos: un mutex suyo hace que el segundo termine solo (p. ej. si ya lo lanzo Touch Portal).
function ensureSwitcher() {
    const on = switcherAlive();
    if (on !== SwitcherOn) { SwitcherOn = on; dirty = true; log('vigilante de cambio de ventana: ' + (on ? 'en marcha' : 'NO esta en marcha')); }
    if (on || !CFG.autoSwitcher || !TwoInst || process.platform !== 'win32') return;
    const now = Date.now();
    if (now - switcherLaunch < 20000) return;
    switcherLaunch = now;
    const ps1 = path.join(__dirname, '..', 'switch_instance.ps1');
    if (!fs.existsSync(ps1)) { log('vigilante de cambio de ventana: falta ' + ps1); return; }
    try {
        const c = spawn('powershell.exe', ['-NoProfile', '-NonInteractive', '-WindowStyle', 'Hidden', '-ExecutionPolicy', 'Bypass', '-File', ps1, '-Trigger', SWITCH_TRIGGER,
            '-Alive', SWITCH_ALIVE, '-Log', path.join(TEMP, 'Camera6DOF_SwitchHelper.log'), '-Parent', String(process.pid)],
            { windowsHide: true, detached: false, stdio: 'ignore' });
        c.on('error', function (e) { log('vigilante de cambio de ventana: no se pudo lanzar (' + e.message + '); ejecuta Scripts\\Camera6DOF\\Camera6DOF-SwitchHelper.cmd'); });
        c.unref();
        log('vigilante de cambio de ventana: no estaba en marcha, lanzado por el plugin');
    } catch (e) { log('vigilante de cambio de ventana: no se pudo lanzar (' + e.message + ')'); }
}
function focusInstance(k) {
    if (FocusInst === k && switcherAlive()) { log('instancia ' + (k + 1) + ': ya es la ventana activa, no se cambia de ventana'); return; }
    const name = Learned[k] !== '' ? Learned[k] : Folders[k];
    if (name === '') log('aviso: no se sabe la carpeta de Saved Games de la instancia ' + (k + 1) + '; se busca solo por su puerto');
    if (!switcherAlive()) log('AVISO: el vigilante de cambio de ventana no esta en marcha: la ventana no cambiara (el plugin lo arranca solo con dos instancias; si no, ejecuta Scripts\\Camera6DOF\\Camera6DOF-SwitchHelper.cmd)');
    switchCount++;
    try {
        fs.writeFileSync(SWITCH_TRIGGER, Math.floor(Date.now() / 1000) + ' ' + switchCount + ' port=' + Ports[k] + ' target=' + name, 'utf8');
        log('foco -> instancia ' + (k + 1) + ' (puerto ' + Ports[k] + ', ' + name + ')');
    } catch (e) { log('no se pudo escribir la senal ' + SWITCH_TRIGGER + ': ' + e.message); }
}
function ensureTwo() {
    if (TwoInst) return;
    if (Folders[1] === '' && Learned[1] === '' && !inst[1]) return;
    TwoInst = true;
    log('dos instancias');
}

// ---------------------------------------------------------------------------- teclas
const ctxs = {};               // contexto de Stream Deck -> { action, s (ajustes), img, state, multi }
let dirty = true;
function field(kind, id) {
    const f = T.actions[kind].fields;
    for (let i = 0; i < f.length; i++) if (f[i].id === id) return f[i];
    return null;
}
// valor de un ajuste de la tecla: el guardado si es una opcion valida; si no, el de partida
function opt(kind, s, id) {
    const f = field(kind, id);
    if (!f) return '';
    const v = s && s[id] != null ? String(s[id]) : null;
    if (!f.options) return v != null ? v : S(f.default);
    if (v != null) for (let i = 0; i < f.options.length; i++) if (f.options[i][1] === v) return v;
    return f.default || f.options[0][1];
}
function getNum(t) { const x = parseFloat(String(t == null ? '' : t).trim().replace(',', '.')); const n = Math.floor(x); return isFinite(x) && n >= 1 ? n : null; }
function targetPorts(which) {
    if (which === 'i1') return [Ports[0]];
    if (which === 'i2') return [Ports[1]];
    if (which === 'both') return [Ports[0], Ports[1]];
    return [Ports[Target]];
}
function kindOf(action) { return String(action).split('.').pop(); }
// Devuelve false si la tecla no ha podido mandar nada (ajuste no valido): Stream Deck ensena el aviso amarillo
function onKey(c, down, multi) {
    const kind = kindOf(c.action), s = c.s || {};
    if (!T.actions[kind] || kind === 'info') return true;
    const ports = targetPorts(opt(kind, s, 'inst'));
    const all = function (cmd, op) { ports.forEach(function (p) { sendMod(p, cmd, op); }); };
    if (kind === 'camera') {
        const cmd = opt(kind, s, 'func');
        let op = opt(kind, s, 'op');
        if (op === 'hold') { if (multi) op = 'toggle'; else { all(cmd, down ? 'on' : 'off'); return true; } }   // mantener = activo solo mientras se pulsa
        if (down) all(cmd, op);
        return true;
    }
    if (kind === 'speed') {
        const cmd = opt(kind, s, 'func');
        ports.forEach(function (p) {
            const key = cmd + '|' + p;
            if (cmd === 'speed_reset' || multi) { if (down) sendMod(p, cmd, 'tap'); }
            else if (down) { sendMod(p, cmd, 'down'); holds[key] = { cmd: cmd, port: p, next: Date.now() + 500 }; }
            else { delete holds[key]; sendMod(p, cmd, 'up'); }
        });
        return true;
    }
    if (!down) return true;
    if (kind === 'select' || kind === 'dof') { all(opt(kind, s, 'func'), 'tap'); return true; }
    if (kind === 'bookmark' || kind === 'route') {
        const cmd = opt(kind, s, 'func');
        let op = 'tap';
        if (cmd === 'bm_goto' || cmd === 'rt_goto' || cmd === 'rt_kf_goto') {
            const n = getNum(opt(kind, s, 'num'));
            if (n == null) { log(cmd + ': numero no valido: ' + s.num); return false; }
            op = String(n);
        }
        all(cmd, op);
        return true;
    }
    if (kind === 'routego') {                                                   // v1.4: recorrido N, keyframe K (despues, Play)
        const n = getNum(opt(kind, s, 'num'));
        if (n == null) { log('rt_route_goto: numero no valido: ' + s.num); return false; }
        all('rt_route_goto', String(n) + ' ' + String(getNum(opt(kind, s, 'kf')) || 1));
        return true;
    }
    if (kind === 'dofset') {
        const key = opt(kind, s, 'key');
        let val = opt(kind, s, 'val').trim();
        if (key !== 'profile') val = val.replace(',', '.');
        if (val === '' || !/^[A-Za-z0-9 ._+\-#()]+$/.test(val)) { log('profundidad de campo: valor no valido para ' + key + ': ' + val); return false; }
        all('dof_set', (opt(kind, s, 'mode') === '1' ? '1' : '0') + ' ' + key + ' ' + val);
        return true;
    }
    if (kind === 'focusto') {
        const f = opt(kind, s, 'func');
        if (f === 'focus2') { focusInstance(1); setTarget(1); }
        else if (f === 'focus_other') { const k = 1 - Target; focusInstance(k); setTarget(k); }
        else if (f === 'target1') setTarget(0);
        else if (f === 'target2') setTarget(1);
        else if (f === 'target_toggle') setTarget(1 - Target);
        else { focusInstance(0); setTarget(0); }
        return true;
    }
    return true;
}

// ---------------------------------------------------------------------------- dibujo de las teclas (SVG de 144 x 144)
const COL = { off: '#1F3A4D', on: '#2E7D32', amber: '#B26A00', dead: '#2B2F33' };
function xml(s) { return String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;'); }
// Ancho aproximado de un texto en Arial (en unidades del tamano de letra): no hay forma de medirlo aqui
function textW(t, bold) {
    let w = 0;
    for (let i = 0; i < t.length; i++) {
        const c = t.charAt(i);
        if (" .,:;'|!ijlI1()[]/-".indexOf(c) >= 0) w += 0.36;
        else if ('MWmw@%'.indexOf(c) >= 0) w += 0.9;
        else if (c >= 'A' && c <= 'Z') w += 0.7;
        else if (c >= '0' && c <= '9') w += 0.58;
        else w += 0.57;
    }
    return bold ? w * 1.06 : w;
}
// Parte un texto en lineas que caben en el ancho dado (por palabras; una palabra que no cabe se corta y se avisa en .cut)
function wrap(text, size, width, bold) {
    const out = [];
    let cur = '', cut = false;
    const fits = function (t) { return textW(t, bold) * size <= width; };
    String(text).split(/\s+/).forEach(function (w) {
        if (w === '') return;
        if (cur !== '' && fits(cur + ' ' + w)) { cur += ' ' + w; return; }
        if (cur !== '') { out.push(cur); cur = ''; }
        while (!fits(w) && w.length > 1) {
            let n = w.length - 1;
            while (n > 1 && !fits(w.substring(0, n))) n--;
            out.push(w.substring(0, n)); w = w.substring(n); cut = true;
        }
        cur = w;
    });
    if (cur !== '') out.push(cur);
    out.cut = cut;
    return out;
}
// El mayor tamano de letra con el que el texto cabe en el ancho y el alto dados sin cortar palabras; si no hay ninguno, el menor
// (cortando palabras y, si aun asi no cabe, el final)
function fit(text, sizes, width, height, bold) {
    for (let i = 0; i < sizes.length; i++) {
        const lines = wrap(text, sizes[i], width, bold);
        if (!lines.cut && lines.length <= Math.max(1, Math.floor(height / (sizes[i] * 1.12)))) return { size: sizes[i], lines: lines };
    }
    const size = sizes[sizes.length - 1];
    const max = Math.max(1, Math.floor(height / (size * 1.12)));
    let lines = wrap(text, size, width, bold);
    if (lines.length > max) { lines = lines.slice(0, max); lines[max - 1] = lines[max - 1].replace(/.$/, '\u2026'); }
    return { size: size, lines: lines };
}
function block(b, top, height, fill, bold) {
    const lh = b.size * 1.12;
    let y = top + (height - lh * b.lines.length) / 2 + b.size * 0.86;
    let out = '';
    b.lines.forEach(function (l) {
        out += '<text x="72" y="' + y.toFixed(1) + '" font-family="Arial" font-size="' + b.size + '"' + (bold ? ' font-weight="bold"' : '') + ' fill="' + fill +
            '" text-anchor="middle">' + xml(l) + '</text>';
        y += lh;
    });
    return out;
}
function drawKey(v) {
    let body = '<rect width="144" height="144" fill="' + COL[v.color] + '"/>';
    if (v.color === 'on' || v.color === 'amber') body += '<rect x="0" y="134" width="144" height="10" fill="#FFFFFF"/>';
    const foot = v.foot ? 22 : 0;
    const bottom = (v.color === 'on' || v.color === 'amber' ? 132 : 140) - foot;
    if (v.label !== '' && v.value !== '') {
        const lb = fit(v.label, [19, 17, 15], 136, 40, false);
        const lh = lb.lines.length * lb.size * 1.12 + 6;
        body += block(lb, 4, lh, '#C4D3DC', false);
        body += block(fit(v.value, [34, 30, 26, 22, 19, 17], 136, bottom - 4 - lh, true), 4 + lh, bottom - 4 - lh, '#FFFFFF', true);
    } else {
        const t = v.value !== '' ? v.value : v.label;
        if (t !== '') body += block(fit(t, [34, 30, 26, 22, 19, 17], 136, bottom - 6, true), 6, bottom - 6, '#FFFFFF', true);
    }
    if (v.foot) body += '<text x="72" y="' + (bottom + 17) + '" font-family="Arial" font-size="17" fill="#C4D3DC" text-anchor="middle">' + xml(v.foot) + '</text>';
    // instancia fija de la tecla: su numero abajo a la izquierda (arriba taparia el rotulo)
    if (v.badge) {
        const bw = v.badge.length > 1 ? 42 : 26;
        body += '<rect x="0" y="120" width="' + bw + '" height="24" fill="#3D7EA6"/><text x="' + (bw / 2) + '" y="138" font-family="Arial" font-size="17" font-weight="bold" fill="#FFFFFF" text-anchor="middle">' + xml(v.badge) + '</text>';
    }
    return '<svg xmlns="http://www.w3.org/2000/svg" width="144" height="144" viewBox="0 0 144 144">' + body + '</svg>';
}
// Lo que ensena una tecla: rotulo, dato, pie, color
function viewOf(c, groups) {
    const kind = kindOf(c.action), s = c.s || {};
    if (!T.actions[kind]) return null;
    const cmd = kind === 'dofset' ? 'dof_set' : kind === 'info' ? 'info' : kind === 'routego' ? 'rt_route_goto' : opt(kind, s, 'func');
    const auto = T.auto[cmd] || ['', '', ''];
    const which = kind === 'focusto' ? '' : opt(kind, s, 'inst');
    let gi = which === 'i1' ? 0 : which === 'i2' ? 1 : Target;
    const fixed = cmd === 'focus1' || cmd === 'target1' ? 0 : cmd === 'focus2' || cmd === 'target2' ? 1 : -1;
    if (fixed >= 0) gi = fixed;
    const g = groups[gi];
    const val = function (k) {
        if (k === 'target') return fixed >= 0 ? (Target === fixed ? 'On' : 'Off') : 'Instance ' + (Target + 1);
        if (k === 'focus') return FocusInst >= 0 ? 'Instance ' + (FocusInst + 1) : FocusInst === -1 ? 'Other window' : '\u2014';
        if (k === 'switcher') return SwitcherOn ? 'Running' : 'Not running';
        return g[k] == null ? '' : String(g[k]);
    };
    let showK = S(s.show) === '' || s.show === 'auto' ? auto[1] : s.show === 'none' ? '' : S(s.show);
    let lightK = S(s.light) === '' || s.light === 'auto' ? auto[2] : s.light === 'none' ? '' : S(s.light);
    if (kind === 'info' && (S(s.light) === '' || s.light === 'auto')) lightK = showK;      // un dato suelto se enciende con su propio valor
    let label = S(s.label).trim();
    if (label === '') {
        label = auto[0].replace('{n}', S(getNum(opt(kind, s, 'num')) || '?')).replace('{k}', S(getNum(opt(kind, s, 'kf')) || 1));
        if (kind === 'dofset') label = S(T.dofkeys[opt(kind, s, 'key')]).replace(/ \(.*$/, '').toUpperCase();
        if (kind === 'info' && showK !== '' && showK !== 'status') { for (let i = 0; i < T.states.length; i++) if (T.states[i][0] === showK) label = T.states[i][2].replace(/ \(.*$/, '').toUpperCase(); }
    }
    let value = showK !== '' ? val(showK) : '';
    if (showK === 'target' && fixed >= 0) value = '';
    if (kind === 'dofset') value = opt(kind, s, 'val');
    if (value === 'On' || value === 'Off') value = '';                         // un interruptor se ve en el color
    let foot = '';
    if (/_name$/.test(showK) && value !== '') foot = S(g[showK.replace(/_name$/, '_pos')]);
    const lv = lightK !== '' ? val(lightK) : '';
    let color = T.lit.indexOf(lv) >= 0 ? 'on' : T.amber.indexOf(lv) >= 0 ? 'amber' : 'off';
    if (!g._live && kind !== 'focusto' && color === 'off') color = 'dead';
    return { label: label, value: value, foot: foot, color: color, badge: which === 'i1' ? '1' : which === 'i2' ? '2' : which === 'both' ? '1+2' : '' };
}
function render() {
    if (!ws || ws.readyState !== WebSocket.OPEN) return;
    ensureTwo();
    const groups = [getGroup(0), getGroup(1)];
    Object.keys(ctxs).forEach(function (id) {
        const c = ctxs[id];
        if (c.multi) return;
        const v = viewOf(c, groups);
        if (!v) return;
        const sig = JSON.stringify(v);
        if (c.sig === sig) return;
        c.sig = sig;
        const st = v.color === 'on' ? 1 : 0;
        if (c.state !== st) { c.state = st; sdSend({ event: 'setState', context: id, payload: { state: st } }); }
        sdSend({ event: 'setImage', context: id, payload: { image: 'data:image/svg+xml;base64,' + Buffer.from(drawKey(v), 'utf8').toString('base64'), target: 0 } });
    });
}

// ---------------------------------------------------------------------------- Stream Deck
let ws = null;
function sdSend(o) { try { ws.send(JSON.stringify(o)); } catch (e) { if (stat.errs++ < 20) log('error al enviar a Stream Deck: ' + e.message); } }
function applyGlobal(g) {
    g = g || {};
    const port = function (v, d) { const n = parseInt(v, 10); return n >= 1024 && n <= 65535 ? n : d; };
    const yes = function (v, d) { return v == null || v === '' ? d : ['no', '0', 'false', 'off'].indexOf(fold(v)) < 0; };
    const n = { port1: port(g.port1, 47713), port2: port(g.port2, 47714), statePort: port(g.statePort, 47701),
        folder1: g.folder1 == null ? 'DCS' : String(g.folder1).trim(), folder2: g.folder2 == null ? '' : String(g.folder2).trim(),
        followFocus: yes(g.followFocus, true), autoSwitcher: yes(g.autoSwitcher, true) };
    const reopen = n.statePort !== CFG.statePort || !rx;
    const changed = JSON.stringify(n) !== JSON.stringify(CFG);
    Object.assign(CFG, n);
    Ports[0] = CFG.port1; Ports[1] = CFG.port2; Folders[0] = CFG.folder1; Folders[1] = CFG.folder2;
    if (changed) {
        inst[0] = null; inst[1] = null; focusSeen = ''; dirty = true;
        log('ajustes: ordenes a ' + Ports.join(' / ') + ', estado en ' + CFG.statePort + '; destino = ventana activa: ' + CFG.followFocus + '; arrancar el vigilante: ' +
            CFG.autoSwitcher + '; carpetas: ' + Folders.join(' / '));
    }
    if (reopen) openUdp();
}
function piStatus(c, id) {
    const g = [getGroup(0), getGroup(1)];
    sdSend({ event: 'sendToPropertyInspector', context: id, payload: { c6d: 'status', version: T.version,
        text: 'Instance 1: ' + g[0].status + (inst[0] ? ' (' + g[0].name + ', mod v' + S(inst[0].kv.ver) + ')' : '') + ' \u00b7 Instance 2: ' + g[1].status +
            (inst[1] ? ' (' + g[1].name + ')' : '') + ' \u00b7 keys go to instance ' + (Target + 1) } });
}
function onSd(m) {
    stat.sdIn++;
    const id = m.context;
    const p = m.payload || {};
    switch (m.event) {
        case 'willAppear':
            ctxs[id] = { action: m.action, s: p.settings || {}, sig: null, state: null, multi: !!p.isInMultiAction };
            dirty = true;
            break;
        case 'willDisappear':
            delete ctxs[id];
            break;
        case 'didReceiveSettings':
            if (ctxs[id]) { ctxs[id].s = p.settings || {}; ctxs[id].sig = null; dirty = true; }
            break;
        case 'didReceiveGlobalSettings':
            applyGlobal(p.settings);
            break;
        case 'keyDown':
        case 'keyUp': {
            const c = ctxs[id] || { action: m.action, s: p.settings || {} };
            if (p.settings) c.s = p.settings;
            const down = m.event === 'keyDown';
            if (down) log('<- Stream Deck: ' + kindOf(m.action) + ' ' + JSON.stringify(c.s));
            if (!onKey(c, down, !!p.isInMultiAction) && down) sdSend({ event: 'showAlert', context: id });
            // Stream Deck cambia el estado de la tecla al pulsarla aunque se le diga que no: se vuelve a poner el del mod
            if (!down && ctxs[id]) { ctxs[id].state = null; ctxs[id].sig = null; dirty = true; }
            break;
        }
        case 'propertyInspectorDidAppear':
            piStatus(ctxs[id], id);
            break;
        case 'sendToPlugin':
            if (p && p.c6d === 'status') piStatus(ctxs[id], id);
            break;
        default:
    }
}

// ---------------------------------------------------------------------------- arranque y bucle
log('plugin de Stream Deck v' + T.version + ' iniciado (Node ' + process.version + ', ' + __filename + ')');
process.on('uncaughtException', function (e) { log('ERROR sin atender: ' + (e && e.stack ? e.stack : e)); });
if (!SD_PORT || !SD_UUID) { log('ERROR: faltan los argumentos de Stream Deck (-port, -pluginUUID)'); process.exit(1); }
let nextPing = 0, nextFocus = 0, nextSwitcher = 0, nextBeat = Date.now() + 10000, nextDraw = 0;
function loop() {
    try {
        const now = Date.now();
        Object.keys(holds).forEach(function (k) { const h = holds[k]; if (now >= h.next) { sendMod(h.port, h.cmd, 'down', true); h.next = now + 500; } });
        if (now >= nextBeat) {
            nextBeat = now + 30000;
            log('sigue vivo: mensajes de Stream Deck=' + stat.sdIn + ', ordenes enviadas=' + stat.sent + ', estados recibidos instancia 1=' + stat.rx1 + ' instancia 2=' +
                stat.rx2 + ' (estado en 127.0.0.1:' + CFG.statePort + '; ordenes a ' + Ports.join(' / ') + '), teclas=' + Object.keys(ctxs).length);
            if (stat.rx1 + stat.rx2 === 0 && !hinted) {
                hinted = true;
                log('AVISO: ningun DCS ha respondido. El mod solo responde en mision y hace falta Camera6DOF v0.36.0 o posterior (manda el estado tambien al puerto ' +
                    CFG.statePort + ', remote.notify_port2): en Logs\\Camera6DOF_Hook.log debe salir "control remoto: escuchando ordenes en 127.0.0.1:<puerto>; estado a 127.0.0.1:47700 y 47701"');
            }
        }
        if (now >= nextPing) {
            nextPing = now + 2000;
            for (let i = 0; i < 2; i++) { const s = inst[i]; if (!s || s.kv.mission !== '1' || now - s.t > 3000) sendMod(Ports[i], 'ping', 'tap', true); }
        }
        if (now >= nextFocus) { nextFocus = now + 200; readFocus(); }
        if (now >= nextSwitcher) { nextSwitcher = now + 3000; ensureSwitcher(); }
        // se pinta cuando algo cambia y, de todos modos, cada medio segundo (una instancia que deja de responder)
        if (dirty || now >= nextDraw) { dirty = false; nextDraw = now + 500; render(); }
    } catch (e) { if (stat.errs++ < 50) log('ERROR en el bucle: ' + (e && e.stack ? e.stack : e)); }
}
ws = new WebSocket('ws://127.0.0.1:' + SD_PORT);
ws.on('open', function () {
    log('conectado con Stream Deck (puerto ' + SD_PORT + ')');
    sdSend({ event: SD_EVENT, uuid: SD_UUID });
    sdSend({ event: 'getGlobalSettings', context: SD_UUID });
    setTimeout(function () { if (!rx) applyGlobal({}); }, 1500);      // si Stream Deck no contesta con los ajustes, los de partida
    setInterval(loop, 50);
});
ws.on('message', function (d) {
    let m = null;
    try { m = JSON.parse(d.toString()); } catch (e) { return; }
    try { onSd(m); } catch (e) { log('ERROR al procesar ' + String(d).substring(0, 200) + ': ' + (e && e.stack ? e.stack : e)); }
});
ws.on('error', function (e) { log('ERROR de la conexion con Stream Deck: ' + e.message); });
ws.on('close', function () {
    log('Stream Deck ha cerrado la conexion: plugin detenido');
    Object.keys(holds).forEach(function (k) { sendMod(holds[k].port, holds[k].cmd, 'up'); });
    setTimeout(function () { process.exit(0); }, 100);
});
