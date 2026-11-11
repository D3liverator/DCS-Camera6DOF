# v0.8.2: prediccion del fotograma siguiente (C.ahead / C.aheadBegin en export.lua). La camara que pone el mod en un fotograma se
# dibuja en el siguiente, con el avion ya movido; el tiempo de simulacion va en ms enteros (a 60 fps: 17, 17, 16 ms...). Con
# chase.predict la camara del fotograma N queda a la misma distancia del avion del N+1 en todos los fotogramas.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile
from lupa.lua51 import LuaRuntime
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
FILES = ('Scripts/Hooks/Camera6DOF-hook.lua', 'Scripts/Camera6DOF/shared.lua', 'Scripts/Camera6DOF/export.lua', 'Scripts/Camera6DOF/link.lua', 'Scripts/Camera6DOF/vec.lua',
         'Scripts/Camera6DOF/views.lua', 'Scripts/Camera6DOF/freecam.lua', 'Scripts/Camera6DOF/director.lua', 'Scripts/Camera6DOF/recorder.lua',
         'Scripts/Camera6DOF/chase.lua', 'Scripts/Camera6DOF/control.lua', 'Scripts/Camera6DOF/motion.lua', 'Scripts/Camera6DOF/hook_input.lua', 'Scripts/Camera6DOF/hook_instance.lua', 'Scripts/Camera6DOF/hook_zoom.lua', 'Scripts/Camera6DOF/hook_viewcmd.lua',
         'Scripts/Camera6DOF/hook_remote.lua', 'Scripts/Camera6DOF/hook_camera.lua', 'Scripts/Camera6DOF/hook_probe.lua', 'Scripts/Camera6DOF/hook_engine.lua', 'Scripts/Camera6DOF/bm_files.lua', 'Scripts/Camera6DOF/bm_world.lua', 'Scripts/Camera6DOF/bm_track.lua',
         'Scripts/Camera6DOF/bm_groups.lua', 'Scripts/Camera6DOF/bookmarks.lua', 'Scripts/Camera6DOF/switch_instance.ps1')
T = os.path.dirname(os.path.abspath(__file__))

def run(predict, label):
    DIR = tempfile.mkdtemp(prefix='dcs_ahead_') + '/'
    for sub in ('Scripts/Hooks', 'Scripts/Camera6DOF', 'Logs', 'Config'): os.makedirs(DIR + sub, exist_ok=True)
    for rel in FILES: shutil.copy(SRC + rel, DIR + rel)
    lua = LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR = DIR; lua.globals().LABEL = label
    lua.globals().PYMK = lambda p: (os.makedirs(p, exist_ok=True), True)[1]
    lua.execute(open(T + '/harness_net.lua').read()); lua.execute(open(T + '/harness_bm.lua').read())
    lua.execute(r"""
cfgfile("return { smoothing=0, deadzone=0, expo=0, device_patterns={'SpaceMouse'}, active_layers={'CameraFree','CameraObject'}, external_views=true, "..
  "axes={ forward={src='JOY_Y'}, pan={src='JOY_RX'} }, view_transition={duration=1, duration_long=1, max_distance=20000}, "..
  "chase={ toggle=true, distance=60, elevation=10, azimuth=180, frame='heading', lag=0, stabilize=0, predict=%s, orbit_rate=60, zoom_rate=1, min_distance=10, max_distance=3000 }, "..
  "track={ toggle=true, smoothing=0, stabilize=0, lead=0, predict=%s, radius=100 } }")
local W=newWorld(); W.obj.vel={x=0,y=0,z=0}; W.obj.dh=0
local o0=W.obj.pos
-- tiempo de simulacion en ms enteros (60 fps: pasos de 16 y 17 ms); el avion vuela a 122 m/s y su posicion es la de ese tiempo
local PAUSE=nil
local function model() local t=PAUSE or W.T; return math.floor(t*1000+1e-6)/1000 end
W.env.LoGetModelTime=model; LoGetModelTime=model
local function pos() local t=model(); return {x=o0.x+122*t, y=o0.y+500, z=o0.z} end
local function world() local p=pos(); return { [201]={Name='A-10A',GroupName='#1 - Uno',UnitName='#1 - Uno-1',Type={level1=1,level2=1},Position=p,Heading=0,Pitch=0,Bank=0,
    PositionAsMatrix={x={x=1,y=0,z=0},y={x=0,y=1,z=0},z={x=0,y=0,z=1},p=p}} } end
W.env.LoGetWorldObjects=world; LoGetWorldObjects=world
W.env.LoGetObjectById=function(id) return world()[id] end; LoGetObjectById=W.env.LoGetObjectById
W.freecam(); W.frame(30)
do local p1=pos(); W.cam={p={x=p1.x-300,y=p1.y,z=p1.z},x={x=1,y=0,z=0},y={x=0,y=1,z=0},z={x=0,y=0,z=1}} end
BUS.send(47713, string.format('C6R1 %%d chase tap', os.time()*1000)); W.frame(200)
-- camara del fotograma N frente al avion del N+1
local rel, steps = {}, {}
for i=1,120 do
  local c=W.cam.p; local m0=model()
  W.frame(1)
  local p=pos(); rel[#rel+1]={x=c.x-p.x,y=c.y-p.y,z=c.z-p.z}; steps[math.floor((model()-m0)*1000+0.5)]=true
end
local mx=0
for i=2,#rel-1 do local a,b,c=rel[i-1],rel[i],rel[i+1]; local e=math.sqrt((c.x-2*b.x+a.x)^2+(c.y-2*b.y+a.y)^2+(c.z-2*b.z+a.z)^2); if e>mx then mx=e end end
RES_ROUGH=mx; RES_STEPS=(steps[16] and steps[17]) and true or false; RES_DIST=math.sqrt(rel[60].x^2+rel[60].y^2+rel[60].z^2)
-- pausa: el tiempo de simulacion se para (la camara no debe moverse)
PAUSE=W.T; W.frame(2); local c0=W.cam.p; W.frame(30); local c1=W.cam.p
RES_PAUSE=math.sqrt((c1.x-c0.x)^2+(c1.y-c0.y)^2+(c1.z-c0.z)^2)
PAUSE=nil; W.frame(30)
local c=W.cam.p; W.frame(1); local p=pos(); RES_AFTER=math.sqrt((c.x-p.x)^2+(c.y-p.y)^2+(c.z-p.z)^2)
-- seguimiento de objetivo (camara quieta, apunta al avion): con track.predict apunta al avion del fotograma siguiente
BUS.send(47713, string.format('C6R1 %%d chase tap', os.time()*1000)); W.frame(10)
do local p1=pos(); W.cam={p={x=p1.x+200,y=p1.y-30,z=p1.z+150},x={x=-1,y=0,z=0},y={x=0,y=1,z=0},z={x=0,y=0,z=-1}} end
BUS.send(47713, string.format('C6R1 %%d track tap', os.time()*1000)); W.frame(60)
local worst=1
for i=1,40 do
  local c0=W.cam; local c={p={x=c0.p.x,y=c0.p.y,z=c0.p.z},x={x=c0.x.x,y=c0.x.y,z=c0.x.z}}; W.frame(1); local p=pos()   -- copia: el mod puede cambiar la tabla
  local d={x=p.x-c.p.x,y=p.y-c.p.y,z=p.z-c.p.z}; local n=math.sqrt(dot(d,d))
  local k=(d.x*c.x.x+d.y*c.x.y+d.z*c.x.z)/n; if k<worst then worst=k end
end
RES_TRACK=math.deg(math.acos(math.min(1,worst)))
local el=io.open(DIR..'Logs/Camera6DOF_Export.log','rb'); local s=el and el:read('*a') or ''; if el then el:close() end
RES_ERR=s:match('ERROR[^\n]*') or ''
-- prediccion del paso con una secuencia de pasos dada (90 fps: 11 ms y 12 cada nueve; tirones; un rato sin el paso raro; ruido)
do
  local Cx=W.env.__Camera6DOF_C
  local seq={}
  local function pat(n) for i=1,n do seq[#seq+1]=(i%%9==0) and 12 or 11 end end
  pat(270); seq[#seq+1]=40; for i=1,30 do seq[#seq+1]=11 end; seq[#seq+1]=12; seq[#seq+1]=11; seq[#seq+1]=12; seq[#seq+1]=12; pat(90); for i=1,25 do seq[#seq+1]=11 end; seq[#seq+1]=12; pat(180)
  local saved=W.env.LoGetModelTime; local M=500000
  W.env.LoGetModelTime=function() return M/1000 end; LoGetModelTime=W.env.LoGetModelTime
  local pred, run, maxrun, miss, missEnd = {}, 0, 0, 0, 0
  for i,d in ipairs(seq) do
    M=M+d; Cx.aheadBegin(); local p=Cx.aheadStep(); pred[i]=p and math.floor(p*1000+0.5) or nil
    if pred[i]==12 then run=run+1; if run>maxrun then maxrun=run end else run=0 end
    if i>1 and pred[i-1] and pred[i-1]~=d then miss=miss+1; if i>#seq-150 then missEnd=missEnd+1 end end
  end
  W.env.LoGetModelTime=saved; LoGetModelTime=saved
  RES_SEQ_RUN, RES_SEQ_MISS, RES_SEQ_END = maxrun, miss, missEnd
end
""" % ((('true' if predict else 'false'),) * 2))
    G = lua.globals()
    r = dict(rough=G.RES_ROUGH, steps=G.RES_STEPS, dist=G.RES_DIST, pause=G.RES_PAUSE, after=G.RES_AFTER, track=G.RES_TRACK, err=G.RES_ERR, seqrun=G.RES_SEQ_RUN, seqmiss=G.RES_SEQ_MISS, seqend=G.RES_SEQ_END)
    shutil.rmtree(DIR, ignore_errors=True)
    return r

def chk(n, c, i=None): print(('PASS ' if c else 'FAIL ') + n + ('   [%s]' % (i,) if i is not None else ''))
a = run(False, 'sin')
b = run(True, 'con')
chk('P1. el tiempo de simulacion va a pasos de 16 y 17 ms', a['steps'] and b['steps'])
chk('P2. v0.11.9: chase.predict se quito; con predict = false la vista de avion tambien va con el avion del fotograma siguiente', a['rough'] < 0.001, round(a['rough'], 5))
chk('P3. con chase.predict: a la misma distancia del avion del fotograma siguiente en todos los fotogramas (< 1 mm)', b['rough'] < 0.001 and abs(b['dist'] - 60) < 0.5, (round(b['rough'], 5), round(b['dist'], 2)))
chk('P4. en pausa (el tiempo de simulacion no avanza) la camara se queda quieta', b['pause'] < 1e-6, b['pause'])
chk('P5. al seguir tras la pausa, vuelve a ir con el avion', abs(b['after'] - 60) < 0.5, round(b['after'], 2))
chk('P6. seguimiento: con track.predict apunta al avion del fotograma siguiente (error < 0.01 grados; sin el, mas de 0.1)', b['track'] < 0.01 and a['track'] > 0.1, (round(a['track'], 4), round(b['track'], 5)))
chk('P7. sin errores', not a['err'] and not b['err'], (a['err'], b['err']))
chk('P8. prediccion del paso: tras un tiron y un rato sin el paso raro no se sigue previendo el raro mas de dos fotogramas seguidos (v0.8.3)', b['seqrun'] <= 2, b['seqrun'])
chk('P9. y al volver el ritmo acierta todos los pasos (ultimos 150 fotogramas)', b['seqend'] == 0, (b['seqmiss'], b['seqend']))
