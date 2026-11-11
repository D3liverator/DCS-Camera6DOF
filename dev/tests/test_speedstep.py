import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))) if os.path.basename(os.path.dirname(os.path.abspath(__file__))) == 'configurador' else os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import shutil, sys, tempfile, os
from lupa.lua51 import LuaRuntime
SRC=sys.argv[1] if len(sys.argv)>1 else MOD
DIR=tempfile.mkdtemp(prefix='dcs_ss_')+'/'
for sub in ('Scripts/Hooks','Scripts/Camera6DOF','Logs','Config'): os.makedirs(DIR+sub,exist_ok=True)
for rel in ('Scripts/Hooks/Camera6DOF-hook.lua','Scripts/Camera6DOF/shared.lua','Scripts/Camera6DOF/export.lua','Scripts/Camera6DOF/link.lua','Scripts/Camera6DOF/vec.lua','Scripts/Camera6DOF/views.lua','Scripts/Camera6DOF/freecam.lua','Scripts/Camera6DOF/director.lua','Scripts/Camera6DOF/recorder.lua','Scripts/Camera6DOF/chase.lua', 'Scripts/Camera6DOF/control.lua', 'Scripts/Camera6DOF/motion.lua','Scripts/Camera6DOF/hook_input.lua','Scripts/Camera6DOF/hook_instance.lua','Scripts/Camera6DOF/hook_zoom.lua','Scripts/Camera6DOF/hook_viewcmd.lua','Scripts/Camera6DOF/hook_remote.lua', 'Scripts/Camera6DOF/hook_camera.lua', 'Scripts/Camera6DOF/hook_probe.lua', 'Scripts/Camera6DOF/hook_engine.lua','Scripts/Camera6DOF/bm_files.lua','Scripts/Camera6DOF/bm_world.lua','Scripts/Camera6DOF/bm_track.lua','Scripts/Camera6DOF/bm_groups.lua'): shutil.copy(SRC+rel,DIR+rel)
lua=LuaRuntime(unpack_returned_tuples=True); lua.globals().DIR=DIR
lua.execute(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'harness_net.lua')).read())
lua.execute(open('speedstep_pre.lua').read())
B="{ src = 'JOY_BTN%d', device = 'spacemouse' }"
def cfg(extra=''):
    return ("return { smoothing = 0, deadzone = 0, expo = 0, speed = { move = 20, turn = 40 }, speed_step = { move = { up = "+B%4+", down = "+B%5+extra+" }, turn = { up = "+B%6+", down = "+B%7+" } } }")
lua.globals().CFG=cfg()
lua.globals().CFG2=cfg(", max = 30")
lua.globals().CFG3=cfg(", repeat_rate = 0")
lua.globals().CFG4=cfg(", repeat_delay = 0.4, repeat_rate = 8")
lua.globals().BAD="return { speed_step = { move = { up = { src = '' }, down = 7, step = 0.5, min = 50, max = 5, repeat_rate = 'x' }, turn = 3 } }"
lua.execute(r'''
local function press(W,e,frames) W.button(true,e); W.frame(frames or 2); W.button(false,e); W.frame(2) end
local function setup(c) writeFile(DIR..'Config/Camera6DOF.lua',c); local W=newWorld(); W.freecam(); W.axis('JOY_Y',1); W.frame(3); return W end
print('\n== botones de velocidad base')
local W=setup(CFG)
check('1. sin pulsar: mul 1/1', math.abs(W.mm-1)<1e-3 and math.abs(W.tm-1)<1e-3, W.mm..' '..W.tm)
press(W,5004)
check('2. subir traslacion: x1.25 (25 m/s)', math.abs(W.mm-1.25)<1e-3 and math.abs(W.tm-1)<1e-3, W.mm..' '..W.tm)
press(W,5005); press(W,5005)
check('3. bajar x2: 1.25/1.25^2 = 0.8 (16 m/s)', math.abs(W.mm-0.8)<1e-3, W.mm)
press(W,5006)
check('4. subir giro independiente', math.abs(W.tm-1.25)<1e-3 and math.abs(W.mm-0.8)<1e-3, W.mm..' '..W.tm)
press(W,5007); press(W,5007)
check('5. bajar giro', math.abs(W.tm-0.8)<1e-3, W.tm)
local ok=false; for _,m in ipairs(W.msgs or {}) do if m:find('Velocidad de traslacion: 25.0 m/s',1,true) then ok=true end end
check('6. mensaje en pantalla con la velocidad resultante', ok, W.msgs and W.msgs[1])
-- mantener: repeticion
W=setup(CFG4); W.button(true,5004); W.frame(60); W.button(false,5004); W.frame(2)
local steps=math.log(W.mm)/math.log(1.25)
check('7. mantener repite (1 s: ~1 + 4-5 pasos)', steps>=4.5 and steps<=7.5, steps)
W=setup(CFG3); W.button(true,5004); W.frame(60); W.button(false,5004); W.frame(2)
check('8. repeat_rate=0: solo un paso al mantener', math.abs(W.mm-1.25)<1e-3, W.mm)
-- limites
W=setup(CFG2); W.button(true,5004); W.frame(240); W.button(false,5004); W.frame(2)
check('9. max=30 m/s: se detiene en 1.5x', math.abs(W.mm-1.5)<1e-3, W.mm)
press(W,5004)
check('10. sigue en el maximo', math.abs(W.mm-1.5)<1e-3, W.mm)
W.button(true,5005); W.frame(600); W.button(false,5005); W.frame(2)
check('11. minimo 0.5 m/s: 0.025', math.abs(W.mm-0.025)<1e-4, W.mm)
-- reinicio al empezar la mision
press(W,5004)
W.cb.onSimulationStart(); W.freecam(); W.frame(40); W.axis('JOY_Y',1); W.frame(40)
check('12. onSimulationStart restablece a x1', math.abs(W.mm-1)<1e-3, W.mm)
-- salir de la camara libre con el boton pulsado no deja repeticion colgada
W=setup(CFG4); W.button(true,5004); W.frame(10)
table.remove(W.stack,1); W.frame(5); W.stack[#W.stack+1]=nil
W.freecam(); W.axis('JOY_Y',1); W.frame(120)
check('13. sin repeticion colgada tras salir/entrar', (math.log(W.mm)/math.log(1.25))<3, math.log(W.mm)/math.log(1.25))
-- config invalida
local ok2,err=pcall(function() W=setup(BAD); W.frame(30); press(W,5004) end)
check('14. config invalida no da error', ok2, err)
local S=dofile(DIR..'Scripts/Camera6DOF/shared.lua'); local c=S.load()
check('15. saneado: step 0.5->1.01, min<=max, repeat_rate por defecto, botones inválidos fuera', c.speed_step.move.step==1.01 and c.speed_step.move.min<=c.speed_step.move.max and c.speed_step.move.repeat_rate==8 and c.speed_step.move.up==nil and c.speed_step.move.down==nil and c.speed_step.turn.step==1.25, c.speed_step.move.min..' '..c.speed_step.move.max)
os.remove(DIR..'Config/Camera6DOF.lua')
W=newWorld(); W.freecam(); W.axis('JOY_Y',1); W.frame(5); press(W,5004)
check('16. por defecto (sin botones) no cambia nada', math.abs(W.mm-1)<1e-3, W.mm)
''')
shutil.rmtree(DIR,ignore_errors=True)
