const acorn=require('acorn'), fs=require('fs');
const html=fs.readFileSync(process.argv[2],'utf8');
const a=html.indexOf('<script>')+8, b=html.lastIndexOf('</script>');
const js=html.slice(a,b);
const lits=[];
for(const t of acorn.tokenizer(js,{ecmaVersion:2022})){
  if(t.type.label==='string'||t.type.label==='template'){
    let s=t.start,e=t.end; if(t.type.label==='string'){s++;e--;}
    const raw=js.slice(s,e);
    if(!/[A-Za-zÁÉÍÓÚáéíóúñÑ]/.test(raw)) continue;
    const es=/[áéíóúñÁÉÍÓÚÑ¿¡«»]/.test(raw) || /\s/.test(raw.trim()) || /^[A-ZÁÉÍÓÚ][a-záéíóúñ]+$/.test(raw);
    if(!es) continue;
    lits.push({s:a+s,e:a+e,raw});
  }
}
fs.writeFileSync('lits.json',JSON.stringify(lits));
const uniq=[...new Set(lits.map(l=>l.raw))];
fs.writeFileSync('uniq.txt',uniq.map((u,i)=>i+'\t'+u.replace(/\n/g,'\\n')).join('\n'));
console.log(lits.length, uniq.length, uniq.join('').length);
