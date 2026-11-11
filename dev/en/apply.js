const acorn=require('acorn'), fs=require('fs');
const [,,src,out]=process.argv;
const html=fs.readFileSync(src,'utf8');
const uniq=fs.readFileSync(__dirname+'/uniq.txt','utf8').split('\n').map(l=>{const i=l.indexOf('\t');return l.slice(i+1);});
const map=new Map();
for(const f of ['t1.tsv','t2.tsv']) for(const l of fs.readFileSync(__dirname+'/'+f,'utf8').split('\n')){ if(!l) continue; const i=l.indexOf('\t'); const k=l.slice(0,i), v=l.slice(i+1);
  if(k.startsWith('X:')) map.set(k.slice(2),v); else if(k.startsWith('XT:')) map.set(k.slice(3)+' ',v); else map.set(uniq[+k],v); }
const a=html.indexOf('<script>')+8, b=html.lastIndexOf('</script>');
const js=html.slice(a,b); const reps=[];
for(const t of acorn.tokenizer(js,{ecmaVersion:2022})){
  if(t.type.label==='string'||t.type.label==='template'){
    let s=t.start,e=t.end; if(t.type.label==='string'){s++;e--;}
    const raw=js.slice(s,e).replace(/\n/g,'\\n'); if(map.has(raw)){ const lead=raw.match(/^\s*/)[0], trail=raw.match(/\s*$/)[0]; reps.push([s,e,lead+map.get(raw).trim()+trail]); }
  }}
let j=js; reps.sort((x,y)=>y[0]-x[0]); for(const [s,e,v] of reps) j=j.slice(0,s)+v+j.slice(e);
let pre=html.slice(0,a), post=html.slice(b);
const H=[['lang="es"','lang="en"'],['Saltar al contenido','Skip to content'],['Configurador<small>Edita Saved Games\\DCS\\Config\\Camera6DOF.lua sin tocar el código</small>','Configurator<small>Edit Saved Games\\DCS\\Config\\Camera6DOF.lua without touching the code</small>'],['aria-label="Archivo a editar"','aria-label="File to edit"'],['aria-label="Secciones"','aria-label="Sections"'],['aria-label="Curva de respuesta y vista previa del código"','aria-label="Response curve and code preview"'],['<title>Camera6DOF Configurador</title>','<title>Camera6DOF Configurator</title>']];
for(const [x,y] of H){ if(!pre.includes(x)) console.log('NO HTML:',x); pre=pre.split(x).join(y); }
fs.writeFileSync(out,pre+j+post); console.log('reemplazos',reps.length);
