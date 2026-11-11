import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))) if os.path.basename(os.path.dirname(os.path.abspath(__file__))) == 'configurador' else os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import os, shutil, sys, tempfile, random, math
from lupa.lua51 import LuaRuntime
SP=TESTS
NEW=sys.argv[1] if len(sys.argv)>1 else MOD
PRE=open(SP+'harness_pre2.lua').read()
def session(scenario, cfg_text=None, src=NEW, pre_globals=''):
    DIR=tempfile.mkdtemp(prefix='dcs_rb_')+'/'
    for sub in ('Scripts/Hooks','Scripts/Camera6DOF','Logs','Config'): os.makedirs(DIR+sub,exist_ok=True)
    for rel in ('Scripts/Hooks/Camera6DOF-hook.lua','Scripts/Camera6DOF/shared.lua','Scripts/Camera6DOF/export.lua','Scripts/Camera6DOF/link.lua','Scripts/Camera6DOF/vec.lua','Scripts/Camera6DOF/views.lua','Scripts/Camera6DOF/freecam.lua','Scripts/Camera6DOF/director.lua','Scripts/Camera6DOF/recorder.lua','Scripts/Camera6DOF/chase.lua', 'Scripts/Camera6DOF/control.lua', 'Scripts/Camera6DOF/motion.lua','Scripts/Camera6DOF/hook_input.lua','Scripts/Camera6DOF/hook_instance.lua','Scripts/Camera6DOF/hook_zoom.lua','Scripts/Camera6DOF/hook_viewcmd.lua','Scripts/Camera6DOF/hook_remote.lua', 'Scripts/Camera6DOF/hook_camera.lua', 'Scripts/Camera6DOF/hook_probe.lua', 'Scripts/Camera6DOF/hook_engine.lua','Scripts/Camera6DOF/bm_files.lua','Scripts/Camera6DOF/bm_world.lua','Scripts/Camera6DOF/bm_track.lua','Scripts/Camera6DOF/bm_groups.lua'): shutil.copy(src+rel,DIR+rel)
    if cfg_text is not None: open(DIR+'Config/Camera6DOF.lua','w').write(cfg_text)
    lua=LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR=DIR
    lua.execute(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'harness_net.lua')).read())
    lua.execute(PRE)
    if pre_globals: lua.execute(pre_globals)
    return lua.eval("function() "+scenario+" end")(), DIR
res=[]
def chk(n,ok,i=''):
    res.append(ok); print(('PASS ' if ok else 'FAIL ')+n+(' | '+str(i) if i!='' else ''))
def hooklog(DIR):
    p=DIR+'Logs/Camera6DOF_Hook.log'; return open(p).read() if os.path.exists(p) else ''

# 1 device_patterns con elementos no-string
SC1=r'''
  local W=newWorld(); W.freecam(); W.axis('JOY_Y',-1); W.frame(30)
  return W.cb~=nil and 1 or 0, W.cam.p.x
'''
for tag,cfg in (('tabla',"return { device_patterns = {{}}, level = { button = { src='JOY_BTN4' } } }"),
                ('booleano',"return { device_patterns = {true} }"),
                ('numero',"return { device_patterns = {5} }")):
    try:
        (cb,x),D=session(SC1,cfg); lg=hooklog(D)
        chk('device_patterns con %s: el hook sigue vivo y sin ERROR'%tag, cb==1 and 'ERROR' not in lg, (cb,round(x,2),[l for l in lg.split('\n') if 'ERROR' in l][:1]))
    except Exception as e:
        chk('device_patterns con %s: el hook sigue vivo'%tag, False, str(e)[:120])

# 2 NaN en la config -> nunca se escribe NaN en la camara
SC2=r'''
  local W=newWorld(); W.freecam(); W.axis('JOY_Y',-1); W.axis('JOY_RX',1); W.frame(60)
  local bad=0
  local c=W.cam
  for _,v in ipairs({c.p.x,c.p.y,c.p.z,c.x.x,c.x.y,c.x.z,c.y.x,c.y.y,c.y.z}) do if v~=v or v==math.huge or v==-math.huge then bad=bad+1 end end
  return bad
'''
for k,cfg in (('speed.move',"return { speed = { move = 0/0 } }"),('speed.turn',"return { speed = { turn = 0/0 } }"),
              ('scale',"return { axes = { forward = { src='JOY_Y', scale = 0/0 } } }"),('deadzone',"return { deadzone = 0/0 }"),
              ('smoothing',"return { smoothing = 0/0 }"),('watchdog',"return { watchdog = 0/0 }"),('send_hz',"return { send_hz = 0/0 }"),
              ('expo',"return { expo = 0/0 }"),('level.rate',"return { level = { rate = 0/0, button = { src='JOY_BTN4' } } }")):
    bad,D=session(SC2,cfg); chk('NaN en %s: la camara no recibe NaN'%k, bad==0, bad)
# camara de entrada con NaN
SC2b=r'''
  local W=newWorld(); W.freecam(); W.cam=tilted(0,0); W.cam.p.x=0/0; W.axis('JOY_Y',-1); W.frame(30)
  return W.sets
'''
sets,D=session(SC2b,None); chk('camara de DCS con NaN: no se reescribe', sets==0, sets)

# 3 direct: sin dedupe
SC3=r'''
  local W=newWorld(); W.freecam(); W.axis('JOY_Y',-1); W.frame(60); local x0=W.cam.p.x; W.frame(60)
  return W.cam.p.x-x0
'''
dx,_=session(SC3,"return { apply_mode='direct', smoothing=0 }"); ex,_=session(SC3,"return { apply_mode='export_frame', smoothing=0 }")
chk('modo direct: recorrido similar al modo normal', dx>0.9*ex, 'direct %.2f vs frame %.2f'%(dx,ex))
# 4 direct: sin velocidad residual
SC4=r'''
  local W=newWorld(); W.freecam(); W.axis('JOY_Y',-1); W.frame(60); W.axis('JOY_Y',0); W.frame(10)
  W.T=W.T+5; W.cam.p.z=0; local z0=W.cam.p.z
  W.axis('JOY_X',0.0001); W.axis('JOY_X',1); W.frame(2)
  -- el eje JOY_X mueve en el eje 'right' (z); lo que se mueva en x es residual del eje forward
  return math.abs(W.cam.p.x-W.cam.p.x)
'''
SC4=r'''
  local W=newWorld(); W.freecam(); W.axis('JOY_Y',-1); W.frame(60); W.axis('JOY_Y',0); W.frame(10)
  local x0=W.cam.p.x; W.T=W.T+5
  W.axis('JOY_X',1); W.frame(1)
  return math.abs(W.cam.p.x-x0)
'''
r,_=session(SC4,"return { apply_mode='direct' }")
chk('modo direct: sin deriva residual del eje soltado', r<0.05, '%.3f m'%r)
# 5 recarga de configuracion de Export al iniciar la mision
SC5=r'''
  local W=newWorld(); W.freecam(); W.axis('JOY_Y',-1); W.frame(60); local x0=W.cam.p.x; W.frame(60); local d1=W.cam.p.x-x0
  writeFile(DIR..'Config/Camera6DOF.lua',"return { speed = { move = 80 }, smoothing = 0 }")
  W.cb.onSimulationStart(); W.axis('JOY_Y',-1); W.frame(5)
  local x1=W.cam.p.x; W.frame(60); local d2=W.cam.p.x-x1
  return d2/d1
'''
ratio,_=session(SC5,"return { speed = { move = 20 }, smoothing = 0 }")
chk('config nueva al iniciar mision: tambien en Export (x4)', abs(ratio-4)<0.3, 'ratio %.2f'%ratio)
# 8 error en LuaExportAfterNextFrame encadenado
SC8=r'''
  local W=newWorld(); W.freecam(); W.axis('JOY_Y',-1)
  local ok=pcall(function() W.frame(60) end)
  return ok and 1 or 0, W.cam.p.x
'''
(ok,x),_=session(SC8,"return { smoothing = 0 }",pre_globals="PREV_AFTER=function() error('otro mod roto') end")
chk('error de otro script de Export no detiene ni propaga', ok==1 and x>5, (ok,round(x,2)))

# 9 fuzz de configuraciones
random.seed(2024)
def rnd_val(depth=0):
    r=random.random()
    if r<0.12: return 'nil'
    if r<0.22: return random.choice(['true','false'])
    if r<0.32: return random.choice(['0/0','1/0','-1/0'])
    if r<0.5: return str(random.choice([0,-1,1,5,100,1e9,-1e9,0.5,3600,1e-9]))
    if r<0.62: return random.choice(["'JOY_X'","''","'abc'","'unsigned'","'direct'","'external'"])
    if depth<3 and r<0.9:
        n=random.randint(0,3)
        if random.random()<0.5: return '{'+', '.join(rnd_val(depth+1) for _ in range(n))+'}'
        keys=random.choice([['src','device','mode','invert','scale','deadzone','expo','minus','button','factor','toggle','ramp','rate','smoothing','threshold','period','set','axis_mode','in_cmd','out_cmd','down','pressed','up']])
        return '{'+', '.join('%s = %s'%(random.choice(keys),rnd_val(depth+1)) for _ in range(n))+'}'
    return str(random.random())
TOP=['enabled','device_patterns','active_layers','apply_mode','send_hz','watchdog','smoothing','deadzone','expo','speed','axes','zoom','boost','level','debug']
fails=0; errs=[]
for i in range(500):
    parts=[]
    for k in TOP:
        if random.random()<0.55:
            if k=='axes':
                inner=', '.join('%s = %s'%(a,rnd_val(1)) for a in ['forward','right','up','tilt','roll','pan','zoom'] if random.random()<0.6)
                parts.append('axes = {%s}'%inner)
            elif k=='boost':
                parts.append('boost = {move = %s, turn = %s}'%(rnd_val(1),rnd_val(1)))
            else:
                parts.append('%s = %s'%(k,rnd_val(0)))
    cfg='return { '+', '.join(parts)+' }'
    SCF=r'''
      local W=newWorld(); W.freecam()
      for _,n in ipairs({'JOY_X','JOY_Y','JOY_Z','JOY_RX','JOY_RY','JOY_RZ'}) do W.axis(n,math.random()*2-1) end
      W.button(true,5004); W.button(true,5005); W.button(true,5006)
      W.frame(90); W.leave(); W.frame(5)
      local c=W.cam; local bad=0
      for _,v in ipairs({c.p.x,c.p.y,c.p.z,c.x.x,c.x.y,c.x.z,c.y.x,c.y.y,c.y.z}) do if v~=v or v==math.huge or v==-math.huge then bad=bad+1 end end
      return bad
    '''
    try:
        bad,D=session(SCF,cfg); lg=hooklog(D)
        if bad or 'ERROR' in lg:
            fails+=1; errs.append((cfg[:200],bad,[l for l in lg.split('\n') if 'ERROR' in l][:1]))
    except Exception as e:
        fails+=1; errs.append((cfg[:200],'EXC',str(e)[:100]))
chk('fuzz: 500 configuraciones rotas (sin excepciones, sin NaN, sin ERROR en log)', fails==0, '%d fallos'%fails)
for e in errs[:6]: print('    ',e)
print(sum(res),'/',len(res))
