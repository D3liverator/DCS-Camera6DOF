# v0.13.1: (1) paso previsto: se usa el que mas acierta entre el ritmo y "lo que suele venir tras el ultimo paso" (multijugador a
# 50 fps: pasos de 19 / 21 ms sin ritmo; tras uno de 19 suele venir uno de 21); a 90 fps sigue el ritmo. (2) onboard colocada desde
# el hook (chase.hook_onboard): Export manda la camara en los ejes del avion ('ob') y el hook la pone con el avion que lee el.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile, random
from collections import Counter, deque, defaultdict
from lupa.lua51 import LuaRuntime
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
T = os.path.dirname(os.path.abspath(__file__))

def chk(n, c, i=None): print(('PASS ' if c else 'FAIL ') + n + ('   [%s]' % (i,) if i is not None else ''))

def world(hook_onboard):
    DIR = tempfile.mkdtemp(prefix='dcs_v0131_') + '/'
    for sub in ('Scripts/Hooks', 'Scripts/Camera6DOF', 'Logs', 'Config'): os.makedirs(DIR + sub, exist_ok=True)
    shutil.copy(SRC + 'Scripts/Hooks/Camera6DOF-hook.lua', DIR + 'Scripts/Hooks/Camera6DOF-hook.lua')
    for f in os.listdir(SRC + 'Scripts/Camera6DOF'): shutil.copy(SRC + 'Scripts/Camera6DOF/' + f, DIR + 'Scripts/Camera6DOF/' + f)
    lua = LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR = DIR
    lua.globals().PYMK = lambda p: (os.makedirs(p, exist_ok=True), True)[1]
    lua.globals().HOOKOB = hook_onboard
    lua.execute(open(T + '/harness_net.lua').read()); lua.execute(open(T + '/harness_bm.lua').read())
    lua.execute(r"""
cfgfile("return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, "..
  "axes={ forward={src='JOY_Y'}, pan={src='JOY_RX'}, tilt={src='JOY_RZ'}, roll={src='JOY_RY'}, up={src='JOY_Z'}, right={src='JOY_X'} }, "..
  "bookmarks={duration=2}, views={ buttons='select' }, "..
  "chase={ toggle=true, distance=60, elevation=10, azimuth=180, frame='heading', lag=0, stabilize=0, orbit_rate=60, zoom_rate=1, min_distance=10, max_distance=3000, onboard_speed=5, onboard_turn=45, hook_onboard="..tostring(HOOKOB).." } }")
W=newWorld(); W.FPS=50
W.MT=0; W.env.LoGetModelTime=function() return W.MT end; LoGetModelTime=W.env.LoGetModelTime
-- el avion gira (rumbo y alabeo que cambian) y vuela recto
W.obj.dh=0.6
-- API de Export en el entorno del hook (como en DCS: tabla Export)
HSETS={}
Export={ LoGetObjectById=W.env.LoGetObjectById, LoGetModelTime=W.env.LoGetModelTime,
         LoSetCameraPosition=function(c) HSETS[#HSETS+1]={c=c, fr=W.objFrame()} end }
W.freecam(); W.frame(10)
C=W.env.__Camera6DOF_C
function send(f, op) BUS.send(47713, string.format('C6R1 %d %s %s', os.time()*1000, f, op or 'tap')) end
function slurp(p) local f=io.open(p,'rb'); if not f then return '' end local s=f:read('*a'); f:close(); return s end
""")
    return lua, DIR

# ---------------------------------------------------------------------------------------------------------------------------------
# 1) paso previsto
def rhythm(D):     # el predictor de antes (export.lua v0.13.0), para comparar
    st=[];n=0;iv={};last={};out=[]
    for d in D:
        st.append(d); st=st[-40:]; n+=1
        c=Counter(st); mn=max(c.values()); mode=min(v for v in c if c[v]==mn) if False else None
        # modeOf de Lua: el primero que llega a la cuenta maxima recorriendo en orden
        cc={}; best=None; bn=0
        for v in st:
            cc[v]=cc.get(v,0)+1
            if cc[v]>bn: best,bn=v,cc[v]
        mode,mn=best,bn
        if len(st)<6 or mn*2<len(st): last={}; out.append(d); continue
        if d!=mode:
            if abs(d-mode)==1:
                if d in last and n-last[d]>=2: l=iv.setdefault(d,[]); l.append(n-last[d]); del l[:-15]
                last[d]=n
            else: last={}
        nxt,b=mode,0
        for r in (mode+1,mode-1):
            l=iv.get(r)
            if r in last and l and len(l)>=2 and len(l)>b:
                k=n+1-last[r]; per=sorted(l)[len(l)//2]
                if per<=k<=per+1: nxt,b=r,len(l)
        out.append(nxt)
    return out
def errs(D, P): return sum(1 for i in range(len(D)-1) if P[i] != D[i+1])

def steps_lua(D):
    lua, DIR = world('false')
    lua.globals().SEQ = lua.table_from(D)
    P = lua.execute(r"""
local P={}
for i=1,#SEQ do W.MT=W.MT+SEQ[i]/1000; W.frame(1); local M,n=C.aheadTime(); P[i]=n or -1 end
EL=slurp(DIR..'Logs/Camera6DOF_Export.log')
return P""")
    P = [P[i+1] for i in range(len(D))]
    EL = lua.globals().EL
    shutil.rmtree(DIR, ignore_errors=True)
    return P, EL

rnd = random.Random(7)
MP = [20]*60
while len(MP) < 4000:
    r = rnd.random()
    if r < 0.016: MP += [19] + ([21] if rnd.random() < 0.6 else [20, 21] if rnd.random() < 0.5 else [20])
    elif r < 0.022: MP += [21, 20]
    else: MP.append(20)
SP = [20]*30 + ([11]*8 + [12]) * 400
for name, D in (('multijugador 50 fps', MP), ('90 fps', SP)):
    P, EL = steps_lua(D)
    eL, eR = errs(D, P), errs(D, rhythm(D))
    if name.startswith('multi'):
        chk('S1. %s: el paso previsto falla menos que solo con el ritmo (y lo dice el log)' % name, eL < eR * 0.85 and 'por el ultimo paso' in EL, (eL, eR))
    else:
        chk('S2. %s: igual que el ritmo (pasos de 11 y 12 ms)' % name, eL <= eR + 2, (eL, eR))

# ---------------------------------------------------------------------------------------------------------------------------------
# 2) onboard desde el hook
for on in ('true', 'false'):
    lua, DIR = world(on)
    lua.execute(r"""
for k=1,10 do W.MT=W.MT+0.02; W.frame(1) end
send('take_onboard')
for k=1,150 do W.MT=W.MT+0.02; W.frame(1) end
N0=#HSETS
-- camara puesta por el hook respecto al avion de ese momento: siempre la misma (pegada al avion)
local function rel(s) local fr=s.fr; local d={x=s.c.p.x-fr.p.x,y=s.c.p.y-fr.p.y,z=s.c.p.z-fr.p.z}
  return {x=dot(d,fr.x),y=dot(d,fr.y),z=dot(d,fr.z), fx=dot(s.c.x,fr.x), fy=dot(s.c.x,fr.y), fz=dot(s.c.x,fr.z)} end
local jmax=0
for k=1,60 do W.MT=W.MT+0.02; W.frame(1)
  if #HSETS>=2 then local a,b=rel(HSETS[#HSETS-1]),rel(HSETS[#HSETS])
    jmax=math.max(jmax, math.abs(a.x-b.x)+math.abs(a.y-b.y)+math.abs(a.z-b.z)+10*(math.abs(a.fx-b.fx)+math.abs(a.fy-b.fy)+math.abs(a.fz-b.fz))) end
end
JMAX=jmax; N1=#HSETS
send('take_free'); for k=1,30 do W.MT=W.MT+0.02; W.frame(1) end
N2=#HSETS
for k=1,30 do W.MT=W.MT+0.02; W.frame(1) end
N3=#HSETS
HL=slurp(DIR..'Logs/Camera6DOF_Hook.log'); EL=slurp(DIR..'Logs/Camera6DOF_Export.log'); PR=slurp(DIR..'Logs/Camera6DOF_HookOnboard.log')
""")
    G = lua.globals()
    if on == 'true':
        chk('H1. con hook_onboard, el hook pone la camara onboard en cada fotograma', G.N1 - G.N0 >= 58, (G.N0, G.N1))
        chk('H2. y queda pegada al avion que lee el hook (el avion gira: la pose respecto a el no cambia)', G.JMAX < 0.01, round(G.JMAX, 5))
        chk('H3. al volver a Libre deja de ponerla', G.N3 == G.N2, (G.N2, G.N3))
        chk('H4. el log dice que la API de Export esta y la sonda escribe sus lineas', 'API de Export disponible' in G.HL and G.PR.count('\n') > 50, G.PR.count('\n'))
    else:
        chk('H5. sin hook_onboard el hook no pone la camara', G.N3 == 0, G.N3)
    chk('H6. sin errores (%s)' % on, 'ERROR' not in G.HL and 'ERROR' not in G.EL)
    shutil.rmtree(DIR, ignore_errors=True)
