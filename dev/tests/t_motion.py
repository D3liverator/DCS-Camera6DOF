# v0.9.0 (paso 3 del plan): modelo de movimiento unico (motion.lua). El viaje lleva el desfase entre la camara y el objetivo a
# cero en el tiempo dado, saliendo con la velocidad que llevaba la camara; el objetivo puede moverse.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile, math
from lupa.lua51 import LuaRuntime
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
T = os.path.dirname(os.path.abspath(__file__))
def chk(n, c, i=None): print(('PASS ' if c else 'FAIL ') + n + ('   [%s]' % (i,) if i is not None else ''))
lua = LuaRuntime(unpack_returned_tuples=True)
G = lua.globals()
G.VEC = lua.execute(open(SRC + 'Scripts/Camera6DOF/vec.lua', encoding='utf-8').read())
G.MO = lua.eval('function(src) return assert(loadstring(src))(VEC) end')(open(SRC + 'Scripts/Camera6DOF/motion.lua', encoding='utf-8').read())
lua.execute(r"""
local V, M = VEC, MO
local function d3(a,b) local d=V.sub(a,b); return math.sqrt(V.dot(d,d)) end
local function qang(a,b) local d=math.abs(a.w*b.w+a.x*b.x+a.y*b.y+a.z*b.z); if d>1 then d=1 end; return 2*math.acos(d) end
local qa = M.qnorm(V.quat({x=1,y=0,z=0},{x=0,y=1,z=0}))
local qb = M.qnorm(V.quat(V.unit({x=0,y=0,z=1}),{x=0,y=1,z=0}))
-- 1) desde parada a un objetivo fijo
local A, Bp = {x=0,y=0,z=0}, {x=1000,y=200,z=-300}
local tr = M.travel({p=A,q=qa}, {p=Bp,q=qb}, 4, 10)
local p0,q0 = M.step(tr, {p=Bp,q=qb}, 10)
local pm,qm = M.step(tr, {p=Bp,q=qb}, 12)
local p1,q1,done1 = M.step(tr, {p=Bp,q=qb}, 14)
local _,_,doneBefore = M.step(tr, {p=Bp,q=qb}, 13.99)
R1 = d3(p0,A) < 1e-9 and qang(q0,qa) < 1e-9 and d3(p1,Bp) < 1e-9 and qang(q1,qb) < 1e-9 and done1 and not doneBefore
R2 = d3(pm, {x=500,y=100,z=-150}) < 1e-6 and math.abs(qang(qm,qa) - qang(qm,qb)) < 1e-6
-- 2) sale con la velocidad que llevaba: velocidad numerica al empezar
local v = {x=50,y=0,z=20}
local tr2 = M.travel({p=A,q=qa,v=v}, {p=Bp,q=qb}, 4, 0)
local pa = M.step(tr2, {p=Bp,q=qb}, 0); local pb = M.step(tr2, {p=Bp,q=qb}, 0.001)
local vn = V.scale(V.sub(pb,pa), 1000)
R3 = d3(vn, v) < 0.5
-- y llega parada (velocidad al final casi 0)
local pe1 = M.step(tr2, {p=Bp,q=qb}, 3.999); local pe2 = M.step(tr2, {p=Bp,q=qb}, 3.998)
R4 = d3(pe1, pe2) / 0.001 < 0.01
-- 3) objetivo que se mueve (avion a 120 m/s): al terminar va con el
local function tgt(t) return {p={x=2000+120*t,y=500,z=0}, q=qb, v={x=120,y=0,z=0}} end
local tr3 = M.travel({p=A,q=qa}, tgt(0), 5, 0)
local pf = M.step(tr3, tgt(5), 5)
local pg = M.step(tr3, tgt(4.9), 4.9)
R5 = d3(pf, tgt(5).p) < 1e-9 and d3(pg, tgt(4.9).p) < 1
-- 4) giro con velocidad de giro al salir
local w = {x=0,y=0.5,z=0}
local tr4 = M.travel({p=A,q=qa,w=w}, {p=A,q=qb}, 2, 0)
local _,qx = M.step(tr4, {p=A,q=qb}, 0); local _,qy = M.step(tr4, {p=A,q=qb}, 0.001)
R6 = math.abs(qang(qx,qy)/0.001 - 0.5) < 0.01
-- 5) observador: velocidad de la camara entre fotogramas; un salto no es velocidad
local O = M.observer()
O.feed(1.0, {x=0,y=0,z=0}, qa); O.feed(1.01, {x=0.5,y=0,z=0}, qa)
local ov = O.vel(1.01)
O.feed(1.02, {x=900,y=0,z=0}, qa)
local oj = O.vel(1.02)
R7 = ov and math.abs(ov.x - 50) < 1e-6 and oj == nil
""")
chk('M1. viaje desde parada: sale de la pose de partida y llega exacta al destino justo al terminar el tiempo', G.R1)
chk('M2. a mitad de tiempo, a mitad de camino (y de giro)', G.R2)
chk('M3. sale con la velocidad que llevaba la camara (sin tiron)', G.R3)
chk('M4. llega sin velocidad', G.R4)
chk('M5. con un objetivo que se mueve, llega a el y va con el', G.R5)
chk('M6. el giro sale con el giro que llevaba la camara', G.R6)
chk('M7. observador: velocidad entre fotogramas; un salto de cientos de metros no cuenta como velocidad', G.R7)

# 6) en el mod: la camara avanza con el eje adelante y se pide el marcador siguiente: la velocidad no cae a cero de golpe
DIR = tempfile.mkdtemp(prefix='dcs_motion_') + '/'
for sub in ('Scripts/Hooks', 'Scripts/Camera6DOF', 'Logs', 'Config'): os.makedirs(DIR + sub, exist_ok=True)
shutil.copy(SRC + 'Scripts/Hooks/Camera6DOF-hook.lua', DIR + 'Scripts/Hooks/Camera6DOF-hook.lua')
for f in os.listdir(SRC + 'Scripts/Camera6DOF'): shutil.copy(SRC + 'Scripts/Camera6DOF/' + f, DIR + 'Scripts/Camera6DOF/' + f)
lua2 = LuaRuntime(unpack_returned_tuples=True); lua2.globals().DIR = DIR
lua2.globals().PYMK = lambda p: (os.makedirs(p, exist_ok=True), True)[1]
lua2.execute(open(T + '/harness_net.lua').read()); lua2.execute(open(T + '/harness_bm.lua').read())
lua2.execute(r"""
cfgfile("return { smoothing=0.2, deadzone=0, expo=0, speed={move=100, turn=30}, device_patterns={'SpaceMouse'}, active_layers={'CameraFree'}, "..
  "axes={ forward={src='JOY_Y'} }, bookmarks={duration=3} }")
local W=newWorld(); W.freecam()
local o=W.obj.pos
W.cam={p={x=o.x-2000,y=o.y+300,z=o.z},x={x=1,y=0,z=0},y={x=0,y=1,z=0},z={x=0,y=0,z=1}}
W.frame(20)
local function send(f) BUS.send(47713, string.format('C6R1 %d %s tap', os.time()*1000, f)) end
send('bm_save'); W.frame(10)
W.cam={p={x=o.x-2000,y=o.y+300,z=o.z+3000},x={x=1,y=0,z=0},y={x=0,y=1,z=0},z={x=0,y=0,z=1}}; W.frame(10)
W.axis('JOY_Y',1); W.frame(90)
local sp={}
local function speed() local a=W.cam.p; W.frame(1); local b=W.cam.p; return math.sqrt((b.x-a.x)^2+(b.y-a.y)^2+(b.z-a.z)^2)*60 end
local v0=speed()
W.axis('JOY_Y',0); send('bm_next')
for i=1,6 do sp[i]=speed() end
W.frame(200)
local d=math.sqrt((W.cam.p.x-(o.x-2000))^2+(W.cam.p.y-(o.y+300))^2+(W.cam.p.z-o.z)^2)
RV0, RV1, RV2, RD = v0, sp[2], sp[5], d
""")
G2 = lua2.globals()
chk('M8. en F11 avanzando a ~100 m/s, el viaje al marcador sale con esa velocidad (no se para de golpe)', G2.RV0 > 50 and G2.RV1 > 0.6 * G2.RV0, (round(G2.RV0, 1), round(G2.RV1, 1), round(G2.RV2, 1)))
chk('M9. y llega al marcador', G2.RD < 0.01, G2.RD)
shutil.rmtree(DIR, ignore_errors=True)
