// Carpetas de mentira para las pruebas del configurador (File System Access API): window.__fs.dir(nombre, arbol) crea una carpeta
// desde un objeto { nombre: 'texto' | { ... } }; window.__fs.pick = [carpetas] es lo que devolvera showDirectoryPicker, por orden.
(() => {
  const err = (name, msg) => { const e = new Error(msg || name); e.name = name; return e; };
  const file = (name, box) => ({ kind:'file', name,
    getFile: async () => ({ name, lastModified: box.t || 0, size: box.v.length, text: async () => box.v }),
    createWritable: async () => { let buf = ''; return { write: async d => { buf += (typeof d === 'string' ? d : (d && d.data) || ''); }, close: async () => { box.v = buf; box.t = Date.now(); } }; } });
  const dir = (name, tree) => {
    const h = { kind:'directory', name, tree,
      getDirectoryHandle: async (n, o) => { let v = tree[n]; if(v === undefined && o && o.create){ v = tree[n] = {}; } if(v === undefined || typeof v !== 'object' || v.__file) throw err('NotFoundError', n); return dir(n, v); },
      getFileHandle: async (n, o) => { let v = tree[n]; if(v === undefined && o && o.create){ v = tree[n] = { __file:true, v:'' }; } if(typeof v === 'string'){ v = tree[n] = { __file:true, v }; }
        if(v === undefined || !v.__file) throw err('NotFoundError', n); return file(n, v); },
      removeEntry: async n => { if(tree[n] === undefined) throw err('NotFoundError', n); delete tree[n]; },
      entries: async function*(){ for(const n of Object.keys(tree)){ const v = tree[n]; yield [n, (typeof v === 'string' || v.__file) ? await h.getFileHandle(n) : dir(n, v)]; } },
      keys: async function*(){ for(const n of Object.keys(tree)) yield n; },
      values: async function*(){ for await (const [, x] of h.entries()) yield x; },
      queryPermission: async () => 'granted', requestPermission: async () => 'granted', isSameEntry: async o => !!o && o.tree === tree };
    return h;
  };
  const read = (tree, path) => { let v = tree; for(const p of path.split('/')){ if(v == null) return null; v = v[p]; } return v == null ? null : typeof v === 'string' ? v : v.__file ? v.v : '<dir>'; };
  window.__fs = { dir, read, pick: [], picked: [] };
  window.showDirectoryPicker = async o => { window.__fs.picked.push(o && o.id); if(!window.__fs.pick.length) throw err('AbortError'); return window.__fs.pick.shift(); };
})();
