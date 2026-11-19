# v0.33.3: "la camara se mueve sola". El motor compara la camara al empezar cada fotograma con la del final del anterior: lo que
# cambia entre medias lo ha hecho DCS (sus asignaciones de la camara libre), no el mod, y lo anota en Camera6DOF_Engine.log. Y el
# aviso "eje quieto" del hook solo sale si el valor quieto esta fuera de la zona muerta (dentro no mueve nada).
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile
from lupa.lua51 import LuaRuntime
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
T = os.path.dirname(os.path.abspath(__file__))
LUA = r"""
cfgfile("return { "..(REL and ("axis_release="..REL..", ") or "").."smoothing=0.2, deadzone=0.05, expo=0, speed={ move=10, turn=40 }, device_patterns={'SpaceMouse'}, "..
  "axes={ forward={src='JOY_Y'}, pan={src='JOY_RX'}, tilt={src='JOY_RZ'} }, "..
  "track={ toggle=true, radius=150, smoothing=0.3, rate=120, lead=0, offset_max=10, offset_return=1, stabilize=0, approach=0, switch_margin=20, hop_hold=0, compensate=100, offset_frame=0 } }")
local W=newWorld(); W.obj.vel={x=0,y=0,z=0}; W.obj.dh=0
local o0=W.obj.pos
local P={x=o0.x, y=o0.y+300, z=o0.z+800}
local function world() return {[201]={Name='A-10A',GroupName='#1 - Uno',UnitName='#1 - Uno-1',Type={level1=1,level2=1},Position=P,Heading=0,Pitch=0,Bank=0,
    PositionAsMatrix={x={x=1,y=0,z=0},y={x=0,y=1,z=1},z={x=0,y=0,z=0},p=P}}} end
W.env.LoGetWorldObjects=world; LoGetWorldObjects=world
W.env.LoGetObjectById=function(id) return world()[id] end; LoGetObjectById=W.env.LoGetObjectById
W.freecam(); W.frame(120)
W.cam={p={x=o0.x-200,y=o0.y+300,z=o0.z},x={x=1,y=0,z=0},y={x=0,y=1,z=0},z={x=0,y=0,z=1}}
local function send(f, op) BUS.send(47713, string.format('C6R1 %d %s %s', os.time()*1000, f, op or 'tap')) end
local function yawBy(c, a)     -- DCS gira la camara a por su cuenta (alrededor de la vertical)
  local s, co = math.sin(a), math.cos(a)
  local function r(v) return {x=v.x*co - v.z*s, y=v.y, z=v.x*s + v.z*co} end
  W.cam={p=c.p, x=r(c.x), y=r(c.y), z=r(c.z)}
end
local DRIFT = math.rad(DRIFTDEG or 0) / 60
if SC=='pan' then W.axis('JOY_RX', 0.6) end
if SC=='track' then send('track','on') end
if SC=='raw' then W.axis('JOY_RX', RAW) end
if SC=='suelta' then for _, v in ipairs({0.9, 0.7, 0.41}) do W.axis('JOY_RX', v); W.frame(1) end end
if SC=='orden' then for _, v in ipairs({-0.133, -0.120, -0.027, -0.005, 0, -0.147}) do W.axis('JOY_RX', v) end; W.frame(1) end
local function axt(v, tm) W.axis('JOY_RX', v); W.queue[#W.queue].time = tm end
if SC=='ordent' then
  for i=1,30 do axt(-0.3 - i*0.002, 1000 + i*10); W.frame(1) end
  for _, x in ipairs({{-0.133,1400},{-0.120,1401},{-0.027,1402},{-0.005,1403},{0,1404},{-0.147,1399}}) do axt(x[1], x[2]) end; W.frame(1)
end
if SC=='cerca' then
  for i=1,400 do axt(0.9 + (i % 3) * 0.001, math.floor(W.T*1000)); W.frame(1) end
  for _, v in ipairs({0.96, 0.989, 1.0, 0.972}) do axt(v, math.floor(W.T*1000)); W.frame(1) end
end
if SC=='tanda' then
  for i=1,30 do axt(-0.5 - i*0.005, 1000 + i*16); W.frame(1) end
  for _, v in ipairs({-0.4, -0.2, -0.05, 0, -0.18}) do axt(v, 1600) end; W.frame(1)
end
if SC=='tope' then
  for i=1,20 do axt(0.9 + i*0.005, 1000 + i*16); W.frame(1) end
  for _, v in ipairs({1.0, 0.99, 0.96}) do axt(v, 1400) end; W.frame(1)
end
if SC=='diag' then
  for i=1,20 do W.axis('JOY_RY', 0.5 + i*0.01); axt(0.5 + i*0.01, 1000 + i*16); W.frame(1) end
  W.axis('JOY_RY', 0.70); axt(0.69, 1400); W.frame(1)
end
if SC=='fondo' then W.axis('JOY_RX', 1) end
if SC=='lento' then W.axis('JOY_RX', 0.4) end
if SC=='baja' then for _, v in ipairs({0.60, 0.57, 0.54, 0.51}) do W.axis('JOY_RX', v); W.frame(6) end end                 -- baja despacio y se corta
if SC=='sujeto' then      -- como el XBOX 360 del log: sujeto, un cambio de 0,003 de vez en cuando
  for _, v in ipairs({-0.450, -0.453, -0.455, -0.458, -0.460, -0.463}) do W.axis('JOY_RX', v); W.frame(3) end
  W.frame(85); W.axis('JOY_RX', -0.460); W.frame(95); W.axis('JOY_RX', -0.463)
end
if SC=='cruce' then       -- cruza el centro deprisa y llega al tope: +0,000 y +1,000 a 31 ms segun DCS (a un fotograma de reloj)
  axt(-0.88, 1296); W.frame(1); axt(0, 1328); W.frame(1); axt(1, 1359)
end
if SC=='otra' then table.insert(W.queue, {hasValue=true, action=2001, value=0.25, deviceId=3}) end
if SC=='vertical' then W.cam={p=W.cam.p,x={x=0.2,y=-0.9798,z=0},y={x=0.9798,y=0.2,z=0},z={x=0,y=0,z=1}}; W.frame(5) end   -- mirando casi recto hacia abajo
for i=1,(N or 900) do
  if SC=='track' then P={x=P.x+2,y=P.y,z=P.z} end
  if DRIFT ~= 0 and not (SC=='breve' and i > 240) then yawBy(W.cam, DRIFT) end
  W.frame(1)
end
"""
def run(sc, drift=0, raw=0, n=900, rel=None):
    DIR = tempfile.mkdtemp(prefix='dcs_deriva_') + '/'
    for sub in ('Scripts/Hooks', 'Scripts/Camera6DOF', 'Logs', 'Config'): os.makedirs(DIR + sub, exist_ok=True)
    copy_mod(SRC, DIR)
    lua = LuaRuntime(unpack_returned_tuples=True); g = lua.globals(); g.DIR = DIR; g.SC = sc; g.DRIFTDEG = drift; g.RAW = raw; g.N = n; g.REL = rel
    g.PYMK = lambda p: (os.makedirs(p, exist_ok=True), True)[1]
    lua.execute(open(T + '/harness_net.lua').read()); lua.execute(open(T + '/harness_bm.lua').read())
    lua.execute(LUA)
    def rd(name):
        try: return open(DIR + 'Logs/' + name, encoding='latin-1').read()
        except OSError: return ''
    eng, hook = rd('Camera6DOF_Engine.log'), rd('Camera6DOF_Hook.log')
    shutil.rmtree(DIR, ignore_errors=True)
    return [l for l in eng.splitlines() if 'se mueve sola' in l], [l for l in hook.splitlines() if 'eje quieto' in l], eng, hook
res = []
def chk(n, ok, i=''):
    ok = bool(ok); res.append(ok); print(('PASS ' if ok else 'FAIL ') + n + (' | ' + str(i) if i != '' else ''))
L, _, e, _ = run('quieta', drift=1)
chk('D1. F11 sin tocar nada y DCS gira la camara 1 grado/s: se anota que la mueve DCS, no el mod', len(L) >= 1 and 'el mod no la movia' in L[0] and '+1.0' in L[0], L or e[-600:])
L, _, _, _ = run('breve', drift=2)
chk('D1b. v0.40.0: DCS la gira solo un momento (4 s) y para: no se anota (hacen falta dos ventanas seguidas)', not L, L)
L, _, _, _ = run('vertical', drift=20)
chk('D1c. v0.40.0: mirando casi en vertical no se mide (alli DCS no devuelve la camara que se le puso): no se anota', not L, L)
L, _, _, _ = run('quieta', drift=0.6)
chk('D1d. v0.40.0: por debajo de 0,8 grados/s no se anota', not L, L)
L, _, _, _ = run('quieta')
chk('D2. sin nada que la mueva: no se anota nada', not L, L)
L, _, _, _ = run('pan')
chk('D3. girando con el eje (el mod la mueve): no se anota nada', not L, L)
L, _, _, _ = run('pan', drift=-1)
chk('D4. girando con el eje y DCS gira ademas: se anota', len(L) >= 1 and 'ademas' in L[0] and '-1.0' in L[0], L)
L, _, _, _ = run('track')
chk('D5. siguiendo un avion que se mueve: no se anota nada', not L, L)
_, Q, _, _ = run('raw', raw=0.014, n=800)
chk('D6. eje quieto en 0,014 con zona muerta 0,05 (no mueve nada): no hay aviso de eje quieto', not Q, Q)
_, Q, _, _ = run('raw', raw=0.3, n=800)
chk('D7. eje quieto en 0,3 (fuera de la zona muerta): aviso de eje quieto', len(Q) == 1 and 'zona muerta' in Q[0], Q)
_, _, _, h = run('suelta', n=200)
P = [l for l in h.splitlines() if 'eje parado' in l]
chk('D8. el eje va hacia el centro y deja de llegar (0,9, 0,7, 0,41): a los 2 s se anota "eje parado" con sus ultimos valores', len(P) == 1 and '+0.900 a -2.' in P[0] and '+0.410' in P[0], P)
_, _, _, h = run('quieta', n=200)
chk('D9. sin ejes movidos: ningun "eje parado"', 'eje parado' not in h)
_, _, _, h = run('otra', n=30)
O = [l for l in h.splitlines() if 'va a otra capa' in l]
chk('D10. un eje de nuestro mando que llega con una accion de otra capa (una asignacion de DCS): se anota una vez', len(O) == 1, O)
import re
def solt(h):
    return [l for l in h.splitlines() if 'eje soltado' in l]
_, _, _, h = run('suelta', n=120, rel=1)
S = solt(h)
chk('D11. axis_release = 1: el eje venia deprisa hacia el centro y deja de llegar: se suelta a los 0,25 s', len(S) == 1 and 'deprisa' in S[0] and re.search(r'llevaba 0\.2[5-9]', S[0]), S)
_, _, _, h = run('lento', n=120, rel=1)
S = solt(h)
chk('D12. v0.37.2: eje quieto en 0,4 sin valores nuevos: NO se suelta (quieto no es colgado; antes, a 1 s)', not S, S)
_, _, _, h = run('baja', n=120, rel=1)
S = solt(h)
chk('D12b. el eje venia bajando despacio hacia el centro (0,60 -> 0,51) y deja de llegar: se suelta a 1 s', len(S) == 1 and 'bajando' in S[0] and re.search(r'llevaba 1\.0', S[0]), S)
_, _, _, h = run('sujeto', n=300, rel=1)
chk('D12c. stick sujeto en un mando que no tiembla (un cambio de 0,003 cada segundo o mas), 8 s: no se suelta', not solt(h), solt(h))
_, _, _, h = run('cruce', n=300, rel=1)
chk('D12d. el stick cruza el centro deprisa y se queda a fondo (+0,000 y +1,000 a 31 ms por la hora de DCS): no se suelta', not solt(h), solt(h))
_, _, _, h = run('orden', n=120, rel=1)
S = solt(h)
chk('D15. como en DCS: el eje llega al centro y en la misma lectura llega despues un valor anterior (-0,147): se suelta en un momento (0,06 s)', len(S) == 1 and 'fuera de orden' in S[0] and re.search(r'llevaba 0\.0[6-9]', S[0]) and 'lectura' in S[0], S)
D = [l for l in h.splitlines() if 'campos de una accion' in l]
chk('D16. se anotan una vez los campos de una accion de eje', len(D) == 1 and 'value=' in D[0], D)
_, _, _, h = run('ordent', n=120, rel=1)
O = [l for l in h.splitlines() if 'fuera de orden descartado' in l]
chk('D17. con el campo time: el valor anterior que llega detras del centro se descarta y el eje se queda en el centro (nada que soltar)', len(O) == 1 and '-0.147' in O[0] and not solt(h), (O, solt(h)))
_, _, _, h = run('cerca', n=180, rel=1)
U = [l for l in h.splitlines() if 'unidades por segundo' in l]
chk('D18. sujetando cerca del tope (1,000 -> 0,972, una bajada pequena): no se suelta; la unidad de time se mide (1000 por segundo)', not solt(h) and len(U) == 1 and ' 1000 unidades' in U[0], (solt(h), U))
_, _, _, h = run('tanda', n=60, rel=1)
S = solt(h)
chk('D19. con time: el centro y un valor anterior con la misma hora (misma tanda de DCS): se suelta en 0,06 s', len(S) == 1 and 'misma tanda' in S[0] and re.search(r'llevaba 0\.0[6-9]', S[0]), S)
_, _, _, h = run('tope', n=300, rel=1)
chk('D20. sujeto cerca del tope (1,000 -> 0,960, sin valores nuevos) 5 s: no se suelta', not solt(h), solt(h))
_, _, _, h = run('diag', n=300, rel=1)
chk('D21. stick a fondo en diagonal (0,69 / 0,70, sin valores nuevos) 5 s: no se suelta', not solt(h), solt(h))
_, _, _, h = run('fondo', n=300, rel=1)
chk('D13. eje a fondo (contra el tope) 5 s: no se suelta', not solt(h), solt(h))
_, _, _, h = run('suelta', n=300, rel=0)
chk('D14. axis_release = 0: no se suelta nunca', not solt(h), solt(h))
print('%d / %d' % (sum(res), len(res)))
