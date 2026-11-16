# v0.33.9: los grupos de aviones de los datos de la vista (Touch Portal) se calculan repartidos entre fotogramas (bm_groups.lua,
# B.clusterTick) y el resultado es el mismo que el del calculo de golpe (el del salto de grupo). Con muchos aviones: grupo que se ve,
# siguiente y anterior correctos, y la lista de objetos se pide pocas veces.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, tempfile
from lupa.lua51 import LuaRuntime
SRC = sys.argv[1] if len(sys.argv) > 1 else MOD
T = os.path.dirname(os.path.abspath(__file__))
LUA = r"""
cfgfile("return { device_patterns={'SpaceMouse'}, axes={ pan={src='JOY_RX'} }, track={ toggle=true, radius=150, smoothing=0.3, rate=120, lead=0, offset_max=10, offset_return=1, stabilize=0, approach=0, switch_margin=20, hop_hold=0, compensate=100, offset_frame=0 } }")
local W=newWorld(); W.obj.vel={x=0,y=0,z=0}; W.obj.dh=0
local o0=W.obj.pos
local objs, calls = {}, 0
-- NG grupos de 3 aviones (50 m entre ellos) en un anillo de 5 km alrededor de la camara, y unidades de tierra sueltas
for g=1,NG do
  local a=2*math.pi*g/NG
  for u=1,3 do
    local P={x=o0.x+5000*math.cos(a)+u*50, y=o0.y+800, z=o0.z+5000*math.sin(a)}
    objs[1000+g*10+u]={Name='F-16C_50',GroupName='G'..g,UnitName='G'..g..'-'..u,Type={level1=1,level2=1},Position=P,Heading=0,Pitch=0,Bank=0,
      PositionAsMatrix={x={x=1,y=0,z=0},y={x=0,y=1,z=0},z={x=0,y=0,z=0},p=P}}
  end
end
for i=1,200 do local P={x=o0.x+i*20,y=o0.y,z=o0.z-3000}; objs[50000+i]={Name='T-72',GroupName='T',UnitName='T-'..i,Type={level1=2,level2=1},Position=P} end
local function world() calls=calls+1; return objs end
W.env.LoGetWorldObjects=world; LoGetWorldObjects=world
W.env.LoGetObjectById=function(id) return objs[id] end; LoGetObjectById=W.env.LoGetObjectById
W.freecam(); W.frame(30)
-- camara en el centro del anillo mirando al grupo 1 (angulo 2*pi/NG)
local a1=2*math.pi/NG
W.cam={p={x=o0.x+4000*math.cos(a1),y=o0.y+800,z=o0.z+4000*math.sin(a1)},x={x=math.cos(a1),y=0,z=math.sin(a1)},y={x=0,y=1,z=0},z={x=-math.sin(a1),y=0,z=math.cos(a1)}}
W.frame(120)
local C=W.env.__Camera6DOF_C
local vi=C.BM.viewInfo('free')
R={group=vi.group, n=vi.n, next=vi.next, prev=vi.prev}
calls=0; W.frame(600); R.calls=calls
vi=C.BM.viewInfo('free'); R.group2=vi.group
"""
def run(ng):
    DIR = tempfile.mkdtemp(prefix='dcs_grp_') + '/'
    for sub in ('Scripts/Hooks', 'Scripts/Camera6DOF', 'Logs', 'Config'): os.makedirs(DIR + sub, exist_ok=True)
    copy_mod(SRC, DIR)
    lua = LuaRuntime(unpack_returned_tuples=True); g = lua.globals(); g.DIR = DIR; g.NG = ng
    g.PYMK = lambda p: (os.makedirs(p, exist_ok=True), True)[1]
    lua.execute(open(T + '/harness_net.lua').read()); lua.execute(open(T + '/harness_bm.lua').read())
    lua.execute(LUA)
    R = dict(g.R); log = open(DIR + 'Logs/Camera6DOF_Engine.log', encoding='latin-1').read()
    shutil.rmtree(DIR, ignore_errors=True)
    return R, log
res = []
def chk(n, ok, i=''):
    ok = bool(ok); res.append(ok); print(('PASS ' if ok else 'FAIL ') + n + (' | ' + str(i) if i != '' else ''))
for ng in (8, 120):
    R, log = run(ng)
    # el grupo 2 esta a la derecha del 1 visto desde el centro (angulo mayor = a la derecha en estos ejes) y el NG a la izquierda
    chk('G1. %d grupos: datos de la vista con el grupo que se ve (G1, 3 aviones) y el siguiente / anterior a cada lado' % ng,
        R['group'] == 'G1' and R['n'] == 3 and {R['next'], R['prev']} == {'G2', 'G%d' % ng} and R['group2'] == 'G1', R)
    chk('G2. %d grupos: la lista de objetos se pide pocas veces (10 s: %d)' % (ng, R['calls']), R['calls'] <= 25, R['calls'])
    chk('G3. %d grupos: sin errores en el log del motor' % ng, 'ERROR' not in log and 'grupos (repartido)' not in log, [l for l in log.splitlines() if 'ERROR' in l or 'repartido' in l][:2])
print('%d / %d' % (sum(res), len(res)))
