import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))) if os.path.basename(os.path.dirname(os.path.abspath(__file__))) == 'configurador' else os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import re,sys
ROOT=TESTS
LANG={
'es':dict(dir=ROOT+'redesign/src/', secLabel='Marcadores',
 comment='marcadores de camara (F11 y Object local camera): botones y duracion de la transicion (0 = instantanea)',
 title='Marcadores de cámara',
 desc='Guarda posiciones de la cámara y vuelve a ellas con un botón, con transición suave. Funciona en la cámara libre (F11, un archivo por mapa) y en Object local camera (un archivo por tipo de unidad, en el formato nativo de DCS). Estos ajustes van en Camera6DOF.lua; los marcadores guardados son archivos aparte y aquí puedes verlos y borrarlos.',
 dur='Duración de la transición', durHelp='Segundos que tarda la cámara en llegar al marcador (también el zoom). 0 = salto instantáneo. Mover un eje durante la transición la cancela.',
 save='Botón «guardar»', saveHelp='Guarda la vista actual como marcador nuevo (con su zoom). Necesita estar en F11 u Object local camera.',
 next='Botón «siguiente»', nextHelp='Va al marcador siguiente (da la vuelta al llegar al final).',
 prev='Botón «anterior»', prevHelp='Va al marcador anterior.',
 delb='Botón «borrar»', delHelp='Borra el marcador actual (al que acabas de ir con siguiente o anterior).',
 listTitle='Marcadores guardados',
 needDir='Conecta la carpeta Saved Games\\DCS\\Config (arriba, en Perfiles) para ver y borrar marcadores.',
 noFS='Este navegador no permite acceder a carpetas. Usa Chrome o Edge.',
 none='No hay marcadores guardados todavía. Guárdalos en el juego con el botón «guardar».',
 refresh='Actualizar lista', kindFree='Cámara libre (F11) · mapa ', kindObj='Object local camera · unidad ',
 cnt=' marcador(es)', fov='FOV ', del1='Borrar', delTip='Borrar este marcador', nameLbl='Nombre del marcador',
 deleted='Marcador «{n}» borrado', undo='Deshacer', renamed='Marcador renombrado',
 readErr='No se pudieron leer los marcadores: ', writeErr='Error con los marcadores: ',
 offs='delante {x} m · arriba {y} m · derecha {z} m', world='x {x} · y {y} · z {z}',
 invalid='sin posición', hdr='Marcadores de camara. Escrito por Camera6DOF (Deliverator).', inDcs='(se aplican en DCS al volver a la vista)'),
'en':dict(dir=ROOT+'redesign_en/src_en/', secLabel='Bookmarks',
 comment='camera bookmarks (F11 and Object local camera): buttons and transition duration (0 = instant)',
 title='Camera bookmarks',
 desc='Save camera positions and return to them with a button, with a smooth transition. Works in the free camera (F11, one file per map) and in Object local camera (one file per unit type, in DCS\'s native format). These settings go in Camera6DOF.lua; saved bookmarks are separate files and you can list and delete them here.',
 dur='Transition duration', durHelp='Seconds the camera takes to reach the bookmark (zoom included). 0 = instant jump. Moving an axis during the transition cancels it.',
 save='«Save» button', saveHelp='Saves the current view as a new bookmark (with its zoom). You must be in F11 or Object local camera.',
 next='«Next» button', nextHelp='Goes to the next bookmark (wraps around at the end).',
 prev='«Previous» button', prevHelp='Goes to the previous bookmark.',
 delb='«Delete» button', delHelp='Deletes the current bookmark (the one you just went to with next or previous).',
 listTitle='Saved bookmarks',
 needDir='Connect the Saved Games\\DCS\\Config folder (above, under Profiles) to list and delete bookmarks.',
 noFS='This browser cannot access folders. Use Chrome or Edge.',
 none='No bookmarks saved yet. Save them in the game with the «save» button.',
 refresh='Refresh list', kindFree='Free camera (F11) · map ', kindObj='Object local camera · unit ',
 cnt=' bookmark(s)', fov='FOV ', del1='Delete', delTip='Delete this bookmark', nameLbl='Bookmark name',
 deleted='Bookmark «{n}» deleted', undo='Undo', renamed='Bookmark renamed',
 readErr='Could not read the bookmarks: ', writeErr='Bookmark error: ',
 offs='forward {x} m · up {y} m · right {z} m', world='x {x} · y {y} · z {z}',
 invalid='no position', hdr='Camera bookmarks. Written by Camera6DOF (Deliverator).', inDcs='(applied in DCS when you go back to the view)'),
}
def sub1(s,old,new,must=True):
    if old not in s:
        if must: raise SystemExit('anchor not found: '+old[:70])
        return s
    return s.replace(old,new,1)
def rd(p): return open(p,encoding='utf-8').read()
def wr(p,s): open(p,'w',encoding='utf-8').write(s)
for lg,T in LANG.items():
    D=T['dir']
    # logic_mod.js
    s=rd(D+'logic_mod.js')
    s=sub1(s,"  level: { toggle: true, pitch: false, roll: true, rate: 90, smoothing: 0.3 },\n","  level: { toggle: true, pitch: false, roll: true, rate: 90, smoothing: 0.3 },\n  bookmarks: { duration: 1 },\n")
    s=s.replace("'speed_step','level','debug'];","'speed_step','level','bookmarks','debug'];")
    s=sub1(s,"  L.push('    level = ' + inl(cfg.level, ['button','toggle','roll','pitch','rate','smoothing']) + ',');\n",
      "  L.push('    level = ' + inl(cfg.level, ['button','toggle','roll','pitch','rate','smoothing']) + ',');\n  L.push('    -- "+T['comment']+"');\n  L.push('    bookmarks = ' + inl(cfg.bookmarks, ['save','next','prev','delete','duration']) + ',');\n")
    s=sub1(s,"  { const p = Math.floor(Number(cfg.udp_port));","  if(!isObj(cfg.bookmarks)) cfg.bookmarks = clone(DEFAULTS.bookmarks);\n  { const d = Number(cfg.bookmarks.duration); cfg.bookmarks.duration = Number.isFinite(d) ? Math.min(30, Math.max(0, d)) : 1; }\n  { const p = Math.floor(Number(cfg.udp_port));")
    wr(D+'logic_mod.js',s)
    # ui_a.js
    s=rd(D+'ui_a.js')
    s=re.sub(r"(\['botones','[^']*'\],)",r"\1['marcadores','"+T['secLabel']+"'],",s,count=1)
    s=sub1(s,"botones:['boost','speed_step','level'],","botones:['boost','speed_step','level'], marcadores:['bookmarks'],")
    s=s.replace("'speed_step','level','debug'];","'speed_step','level','bookmarks','debug'];")
    wr(D+'ui_a.js',s)
    # ui_b.js : renderMarcadores
    s=rd(D+'ui_b.js')
    fn="""function renderMarcadores(){
  const body = h('div', { id:'bmBody' });
  return sec('marcadores', '%(title)s', '%(desc)s',
    numField('bookmarks.duration', '%(dur)s', 0, 5, 0.1, '%(durHelp)s', { unit:'s', hard:[0, 30] }),
    btnAssign('bookmarks', '%(save)s', '%(saveHelp)s', '.save'),
    btnAssign('bookmarks', '%(next)s', '%(nextHelp)s', '.next'),
    btnAssign('bookmarks', '%(prev)s', '%(prevHelp)s', '.prev'),
    btnAssign('bookmarks', '%(delb)s', '%(delHelp)s', '.delete'),
    h('div', { class:'grp' }, subHead('%(listTitle)s'), body));
}
""" % {k:v.replace("'","\\'") for k,v in T.items() if isinstance(v,str)}
    s=sub1(s,"function renderDispositivos(){",fn+"function renderDispositivos(){")
    wr(D+'ui_b.js',s)
    # ui_e.js
    s=rd(D+'ui_e.js')
    s=sub1(s,"renderBotones(), renderDispositivos()","renderBotones(), renderMarcadores(), renderDispositivos()")
    s=sub1(s,"paintLoadMsg(); paintProfiles();","paintLoadMsg(); paintProfiles(); paintBookmarks();")
    s=s.replace('v0.2.19','v0.3.0')
    wr(D+'ui_e.js',s)
    # ui_c.js : gestor
    s=rd(D+'ui_c.js')
    js=r"""
/* ---------------------------------------------------------------------
   Marcadores de camara: archivos en Saved Games\DCS\Config\View\Bookmarks
     CameraObject\<Unidad>.lua          = Object local camera (formato nativo de DCS)
     terrains\Camera6DOF_<Mapa>.lua      = camara libre F11 (formato propio de Camera6DOF)
   Se lee, se renombra y se borra aqui; guardar y navegar se hace en el juego.
   --------------------------------------------------------------------- */
let bmGroups = null, bmLoading = false, bmErr = '';
const BM = %(Q)s;
function bmParse(text){
  const out = []; const re = /\[\s*(\d+)\s*\]\s*=\s*\{([^{}]*)\}/g; let m;
  while((m = re.exec(text))){
    const fields = []; const fre = /\[\s*"([^"]+)"\s*\]\s*=\s*("(?:[^"\\]|\\.)*"|-?[\d.]+(?:[eE][-+]?\d+)?)/g; let f;
    while((f = fre.exec(m[2]))) fields.push([f[1], f[2][0] === '"' ? f[2].slice(1, -1).replace(/\\(.)/g, '$1') : Number(f[2])]);
    out.push({ idx:+m[1], fields });
  }
  out.sort((a, b) => a.idx - b.idx);
  return out;
}
const bmGet = (e, k) => { const f = e.fields.find(x => x[0] === k); return f ? f[1] : undefined; };
function bmSerialize(entries, header){
  const q = v => typeof v === 'string' ? '"' + v.replace(/[\r\n]/g, ' ').replace(/[\\"]/g, '\\$&') + '"' : String(v);
  return '-- ' + header + '\r\nCameraBookmarks = {\r\n' + entries.map((e, i) =>
    '    [' + (i + 1) + '] = {\r\n' + e.fields.map(([k, v]) => '        ["' + k + '"] = ' + q(v) + ',\r\n').join('') + '    }' + (i < entries.length - 1 ? ',' : '') + '\r\n').join('') + '}\r\n';
}
function bmSummary(e){
  const nums = s => (typeof s === 'string' ? s.trim().split(/\s+/).map(Number) : []);
  const r = x => String(+x.toFixed(1));
  let t = '';
  const ep = bmGet(e, 'edge_pos');
  if(typeof ep === 'string'){
    const mm = ep.match(/-camera\s+(\S+)\s+(\S+)\s+(\S+)/); const v = mm ? mm.slice(1, 4).map(Number) : null;
    if(v && v.every(Number.isFinite)) t = BM.offs.replace('{x}', r(v[0] * 1000)).replace('{y}', r(v[1] * 1000)).replace('{z}', r(v[2] * 1000));
  } else {
    const v = nums(bmGet(e, 'c6d_pos'));
    if(v.length === 3 && v.every(Number.isFinite)) t = BM.world.replace('{x}', r(v[0])).replace('{y}', r(v[1])).replace('{z}', r(v[2]));
  }
  if(!t) t = BM.invalid;
  const fov = bmGet(e, 'fov');
  return t + (typeof fov === 'number' ? ' · ' + BM.fov + r(fov) + '°' : '');
}
async function bmReadText(fh){ return await (await fh.getFile()).text(); }
async function bmWriteText(dir, name, text){
  const hd = await dir.getFileHandle(name, { create:true });
  const w = await hd.createWritable(); await w.write(text); await w.close();
}
async function bmScan(){
  bmErr = ''; bmGroups = [];
  if(!cfgDir) return;
  let root;
  try{ root = await (await cfgDir.getDirectoryHandle('View')).getDirectoryHandle('Bookmarks'); }catch(e){ return; }
  const add = async (sub, kind, rx) => {
    let d; try{ d = await root.getDirectoryHandle(sub); }catch(e){ return; }
    const names = [];
    for await (const [name, hd] of d.entries()) if(hd.kind === 'file' && rx.test(name)) names.push(name);
    names.sort((a, b) => a.localeCompare(b));
    for(const name of names){
      try{
        const text = await bmReadText(await d.getFileHandle(name));
        const label = kind === 'free' ? name.replace(rx, '$1').replace(/_/g, ' ') : name.replace(/\.lua$/i, '');
        bmGroups.push({ kind, dir:d, name, label, text, entries:bmParse(text) });
      }catch(e){ bmErr = BM.readErr + name + ' (' + e.message + ')'; }
    }
  };
  await add('CameraObject', 'obj', /^(.+)\.lua$/i);
  await add('terrains', 'free', /^Camera6DOF_(.+)\.lua$/i);
}
async function bmRefresh(){
  if(bmLoading) return; bmLoading = true;
  try{ await bmScan(); }catch(e){ bmErr = BM.readErr + e.message; }
  bmLoading = false; paintBookmarks();
}
async function bmSave(g, entries, undoText){
  try{
    if(!/Camera6DOF/.test(g.text) && !g.backedUp){          /* copia de seguridad (una vez) de un archivo que no era nuestro */
      try{ await g.dir.getFileHandle(g.name + '.c6d_backup'); }catch(e){ await bmWriteText(g.dir, g.name + '.c6d_backup', g.text); }
      g.backedUp = true;
    }
    await bmWriteText(g.dir, g.name, bmSerialize(entries, BM.hdr));
    await bmRefresh();
  }catch(e){ bmErr = BM.writeErr + e.message; paintBookmarks(); }
}
async function bmDelete(g, i){
  const old = g.text, nm = bmGet(g.entries[i], 'name') || ('#' + (i + 1));
  const rest = g.entries.filter((_, k) => k !== i);
  await bmSave(g, rest);
  toast(BM.deleted.replace('{n}', nm), { label:BM.undo, fn: async () => { try{ await bmWriteText(g.dir, g.name, old); await bmRefresh(); }catch(e){ bmErr = BM.writeErr + e.message; paintBookmarks(); } } });
}
async function bmRename(g, i, value){
  const v = value.trim(); if(!v || v === bmGet(g.entries[i], 'name')) return;
  const entries = g.entries.map((e, k) => k !== i ? e : { idx:e.idx, fields:e.fields.map(([key, val]) => key === 'name' ? [key, v] : [key, val]) });
  await bmSave(g, entries);
  toast(BM.renamed);
}
function paintBookmarks(){
  const host = $('#bmBody'); if(!host) return;
  if(!hasFS){ host.replaceChildren(note('warn', 'info', BM.noFS)); return; }
  if(!cfgDir){ host.replaceChildren(note('warn', 'info', BM.needDir)); return; }
  if(bmGroups === null){ host.replaceChildren(h('p', { class:'hint' }, '…')); bmRefresh(); return; }
  const kids = [];
  const bar = h('div', { class:'profrow', style:'padding-top:8px' }, h('button', { type:'button', class:'btn sm', id:'bmRefresh', onclick:bmRefresh }, BM.refresh));
  if(bmErr) kids.push(note('err', 'warn', bmErr));
  if(!bmGroups.length) kids.push(h('p', { class:'hint', id:'bmNone' }, BM.none));
  for(const g of bmGroups){
    const tag = h('span', { class:'tag ok' }, g.entries.length + BM.cnt);
    const rows = g.entries.map((e, i) => {
      const nm = h('input', { type:'text', value:bmGet(e, 'name') || '', 'aria-label':BM.nameLbl + ' ' + (i + 1), autocomplete:'off', spellcheck:'false', class:'bmname' });
      nm.addEventListener('change', () => bmRename(g, i, nm.value));
      nm.addEventListener('keydown', ev => { if(ev.key === 'Enter') nm.blur(); });
      return h('div', { class:'bmrow' }, h('span', { class:'bmn' }, String(i + 1)), nm, h('span', { class:'hint bmsum' }, bmSummary(e)),
        h('button', { type:'button', class:'btn sm danger bmdel', title:BM.delTip, 'aria-label':BM.delTip + ' ' + (i + 1), onclick: () => bmDelete(g, i) }, BM.del1));
    });
    kids.push(h('div', { class:'bmgrp' }, h('div', { class:'sub' }, h('h3', {}, (g.kind === 'free' ? BM.kindFree : BM.kindObj) + g.label), tag), rows));
  }
  host.replaceChildren(...kids, bar);
}
""" % {'Q':'{'+', '.join('%s:%s'%(k, "'"+T[k].replace("\\","\\\\").replace("'","\\'")+"'") for k in ['offs','world','invalid','fov','noFS','needDir','none','refresh','kindFree','kindObj','cnt','del1','delTip','nameLbl','deleted','undo','renamed','readErr','writeErr','hdr'])+'}'}
    # needDir has \\\\ already doubled for python; JS string needs single backslash pair => keep
    s=sub1(s,"function paintProfiles(){",js+"\nfunction paintProfiles(){")
    s=sub1(s,"  await pfList();\n  if(typeof vwLoad === 'function') await vwLoad();","  await pfList();\n  bmGroups = null; if(typeof paintBookmarks === 'function') paintBookmarks();\n  if(typeof vwLoad === 'function') await vwLoad();")
    wr(D+'ui_c.js',s)
    # css
    s=rd(D+'css_extra.css')
    s+="""
/* ---------- marcadores ---------- */
.bmgrp{margin-top:10px}
.bmgrp .sub{margin-top:6px}
.bmrow{display:grid;grid-template-columns:2em minmax(120px,1fr) auto auto;gap:8px;align-items:center;padding:3px 0}
.bmrow .bmn{color:var(--muted);font:600 12px var(--fm);text-align:right}
.bmrow .bmname{min-width:0}
.bmrow .bmsum{margin:0;max-width:none}
@media (max-width:700px){.bmrow{grid-template-columns:2em minmax(0,1fr) auto}.bmrow .bmsum{grid-column:2 / 4;order:3}}
"""
    wr(D+'css_extra.css',s)
    # version text elsewhere in the page
    for f in ['head.html','body.html','tail.html','ui_d.js','logic_vw.js']:
        p=D+f; t=rd(p); 
        if 'v0.2.19' in t: wr(p,t.replace('v0.2.19','v0.3.0'))
    print(lg,'ok')
