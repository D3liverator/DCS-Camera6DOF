import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))) if os.path.basename(os.path.dirname(os.path.abspath(__file__))) == 'configurador' else os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import sys,re
def patch(d, L):
    def rd(f): return open(d+f,encoding='utf-8').read()
    def wr(f,s): open(d+f,'w',encoding='utf-8').write(s)
    def R(s,a,b,c=1):
        assert s.count(a)==c,(a[:60],s.count(a)); return s.replace(a,b)
    m=rd('logic_mod.js')
    m=R(m,"  level: { toggle: true, pitch: false, roll: true, rate: 90, smoothing: 0.3 },",
"  speed_step: {\n    move: { step: 1.25, min: 0.5, max: 5000, repeat_delay: 0.4, repeat_rate: 8 },\n    turn: { step: 1.25, min: 1, max: 360, repeat_delay: 0.4, repeat_rate: 8 }\n  },\n  level: { toggle: true, pitch: false, roll: true, rate: 90, smoothing: 0.3 },")
    m=R(m,"'zoom','boost','level','debug'];\n  L.push('    enabled","'zoom','boost','speed_step','level','debug'];\n  L.push('    enabled") if "'zoom','boost','level','debug'];\n  L.push('    enabled" in m else R(m,"const known = ['enabled','device_patterns','active_layers','apply_mode','send_hz','watchdog','smoothing','deadzone','expo','speed','axes','zoom','boost','level','debug'];","const known = ['enabled','device_patterns','active_layers','apply_mode','send_hz','watchdog','smoothing','deadzone','expo','speed','axes','zoom','boost','speed_step','level','debug'];")
    m=R(m,"  L.push('    level = ' + inl(cfg.level,","  const sst = (c) => inl(c, ['up','down','step','min','max','repeat_delay','repeat_rate']);\n  L.push('    "+L['cm']+"');\n  L.push('    speed_step = {');\n  L.push('        move = ' + sst(cfg.speed_step.move) + ',');\n  L.push('        turn = ' + sst(cfg.speed_step.turn) + ',');\n  L.push('    },');\n  L.push('    level = ' + inl(cfg.level,")
    wr('logic_mod.js',m)
    a=rd('ui_a.js')
    a=R(a,"botones:['boost','level']","botones:['boost','speed_step','level']")
    a=R(a,"'zoom','boost','level','debug'];","'zoom','boost','speed_step','level','debug'];")
    wr('ui_a.js',a)
    b=rd('ui_b.js')
    b=R(b,"function btnAssign(base, label, help){\n  const c = getPath(state, base + '.button') || {};","function btnAssign(base, label, help, key){\n  key = key || '.button';\n  const c = getPath(state, base + key) || {};")
    b=R(b,"set(base + '.button', undefined, nm);","set(base + key, undefined, nm);")
    b=R(b,"set(base + '.button', b, nm); }","set(base + key, b, nm); }")
    b=R(b,"return shell(label, help, ctl, base + '.button', {});","return shell(label, help, ctl, base + key, {});")
    grp="""function stepGroup(title, base, kids){
  const tag = h('span', { class:'tag ok' });
  const upd = () => { const u = getPath(state, base + '.up'), d = getPath(state, base + '.down'); const n = (u && u.src ? 1 : 0) + (d && d.src ? 1 : 0);
    tag.className = 'tag ' + (n ? 'ok' : 'off'); tag.textContent = n === 2 ? '%s' : n ? '%s' : '%s'; };
  summaries.push(upd); upd();
  return h('div', { class:'grp' }, subHead(title, tag), kids);
}
function stepFields(k, unit, minSl, maxSl, minStep, maxStep){
  const P = 'speed_step.' + k + '.';
  return [
    btnAssign('speed_step.' + k, '%s', '%s', '.up'),
    btnAssign('speed_step.' + k, '%s', '%s', '.down'),
    numField(P + 'step', '%s', 1.05, 2, 0.05, '%s', { unit:'×', hard:[1.01, 4] }),
    numField(P + 'min', '%s', 0, minSl, minStep, '%s', { unit, hard:[0.01, 100000] }),
    numField(P + 'max', '%s', 1, maxSl, maxStep, '%s', { unit, hard:[0.01, 100000] }),
    numField(P + 'repeat_delay', '%s', 0.1, 2, 0.05, '%s', { unit:'s', hard:[0.1, 2] }),
    numField(P + 'repeat_rate', '%s', 0, 30, 1, '%s', { unit:'/s', hard:[0, 30] })];
}
""" % (L['tag2'],L['tag1'],L['tag0'],L['upL'],L['upH'],L['dnL'],L['dnH'],L['stepL'],L['stepH'],L['minL'],L['minH'],L['maxL'],L['maxH'],L['rdL'],L['rdH'],L['rrL'],L['rrH'])
    b=R(b,"function renderBotones(){",grp+"function renderBotones(){")
    sg="""    stepGroup('%s', 'speed_step.move', stepFields('move', 'm/s', 100, 5000, 0.5, 10)),
    stepGroup('%s', 'speed_step.turn', stepFields('turn', '°/s', 60, 720, 1, 10)),
""" % (L['gMove'],L['gTurn'])
    i=b.index("    featGroup("+"'"+L['lvl']+"'")
    b=b[:i]+sg+b[i:]
    wr('ui_b.js',b)
ES=dict(cm="-- subir / bajar la velocidad base mientras vuelas (cada pulsacion multiplica o divide por step)",
 tag2='Subir y bajar asignados',tag1='Solo un botón asignado',tag0='Sin botones: desactivado',
 upL='Botón «subir»',upH='Cada pulsación multiplica la velocidad base por «Paso»; manteniéndolo se repite. Se muestra la velocidad en pantalla aunque el indicador de depuración esté apagado.',
 dnL='Botón «bajar»',dnH='Cada pulsación divide la velocidad base por «Paso».',
 stepL='Paso',stepH='1.25 = un 25 % más (o menos) por pulsación. El deslizador va de 1.05 a 2; el cuadro admite de 1.01 a 4.',
 minL='Velocidad mínima',minH='Por debajo de este valor no baja más. El ajuste se restablece al empezar cada misión.',
 maxL='Velocidad máxima',maxH='Por encima de este valor no sube más.',
 rdL='Retardo de repetición',rdH='Segundos manteniendo el botón antes de empezar a repetir.',
 rrL='Repeticiones por segundo',rrH='Ritmo al mantener el botón. 0 = sin repetición (un paso por pulsación).',
 gMove='Velocidad base de traslación: subir / bajar',gTurn='Velocidad base de giro: subir / bajar',lvl='Nivelar con el horizonte')
EN=dict(cm="-- raise / lower the base speed while flying (each press multiplies or divides by step)",
 tag2='Up and down assigned',tag1='Only one button assigned',tag0='No buttons: disabled',
 upL='“Increase” button',upH='Each press multiplies the base speed by “Step”; hold to repeat. The speed is shown on screen even when the debug overlay is off.',
 dnL='“Decrease” button',dnH='Each press divides the base speed by “Step”.',
 stepL='Step',stepH='1.25 = 25 % more (or less) per press. The slider goes from 1.05 to 2; the number box accepts 1.01 to 4.',
 minL='Minimum speed',minH='It will not go lower than this. The adjustment resets at the start of every mission.',
 maxL='Maximum speed',maxH='It will not go higher than this.',
 rdL='Repeat delay',rdH='Seconds holding the button before it starts repeating.',
 rrL='Repeats per second',rrH='Rate while the button is held. 0 = no repeat (one step per press).',
 gMove='Base translation speed: increase / decrease',gTurn='Base rotation speed: increase / decrease',lvl='Level the horizon')
B=TESTS
patch(B+'redesign/src/',ES); patch(B+'redesign_en/src_en/',EN)
print('ok')
