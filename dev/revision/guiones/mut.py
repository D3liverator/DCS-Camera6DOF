#!/usr/bin/env python3
# uso: mut.py nombre  archivo_rel::viejo::nuevo [...]   (archivo relativo al repo; aplica en una copia y pasa las pruebas del mod)
import sys, os, shutil, subprocess, re, concurrent.futures as cf
SP='/tmp/claude-0/-home-claude/cfea6f39-1481-577a-88fd-f6c67662dcf3/scratchpad/rev/'
name=sys.argv[1]; d=SP+'m_'+name+'/'
shutil.rmtree(d, ignore_errors=True)
shutil.copytree('/home/claude/dcs-camera6dof', d, ignore=shutil.ignore_patterns('dist','.git','__pycache__'))
for a in sys.argv[2:]:
    if a.startswith('@'):
        exec(open(a[1:]).read(), {'D':d}); continue
    f,old,new=a.split('::')
    p=d+f; s=open(p,encoding='utf-8').read()
    assert old in s, 'no encuentro: '+old
    open(p,'w',encoding='utf-8').write(s.replace(old,new))
T=d+'dev/tests/'
sys.path.insert(0,T); os.chdir(T)
os.environ['C6D_OUT']=d+'out/'
import importlib; rt=importlib.import_module('run_tests')
tests=sorted(f for f in os.listdir(T) if re.match(r'(t_|test_).*\.py$', f))
tests=[t for t in tests if rt.group_of(t)=='mod']
only=os.environ.get('ONLY'); 
if only: tests=[t for t in tests if any(x in t for x in only.split(','))]
base={}
for l in open(T+'baseline.txt'):
    m=re.match(r'(\S+) pass=(\d+) fail=(\d+) err=(\d+)', l)
    if m: base[m.group(1)]=tuple(map(int,m.group(2,3,4)))
src=rt.make_src(); bad=0
with cf.ThreadPoolExecutor(8) as ex:
    for path,r,fails in ex.map(lambda t: rt.run(t,src), tests):
        if r!=base.get(path):
            bad+=1; print('  DETECTA %-22s %s (base %s)'%(path,r,base.get(path)))
            for l in fails[:3]: print('       '+l[:170])
print('== %s: %d de %d pruebas del mod lo detectan'%(name,bad,len(tests)))
