#!/usr/bin/env python3
# Genera el plugin de Touch Portal desde una sola tabla (este archivo):
#   Camera6DOF/entry.tp    lo que Touch Portal ensena (acciones, eventos y estados, agrupados y en ingles)
#   Camera6DOF/tablas.ps1  lo que usa plugin.ps1: texto de cada opcion -> orden del mod, y los estados de cada instancia
# Los identificadores (acciones, datos, estados, eventos) son los de siempre: una pagina hecha con el plugin anterior solo
# cambia en los textos de las opciones. plugin.ps1 sigue entendiendo los textos en espanol de las paginas antiguas.
# Uso: python3 dev/touchportal/gen.py   (lo llama build.sh)
import json, os, sys, unicodedata
HERE = os.path.dirname(os.path.abspath(__file__)) + '/Camera6DOF/'
VERSION = 41
P = 'camera6dof'

def fold(s):
    return ''.join(c for c in unicodedata.normalize('NFD', s) if unicodedata.category(c) != 'Mn').lower().strip()

# ---------------------------------------------------------------- grupos (subcategorias de acciones y eventos; grupo de los estados)
SUB = [('cam', 'Camera'), ('av', 'Aircraft view'), ('bm', 'Bookmarks'), ('rt', 'Routes'), ('dof', 'Depth of field'), ('inst', 'Instances'), ('pad', 'Controller buttons'), ('st', 'Status')]
SUBNAME = dict(SUB)

# ---------------------------------------------------------------- opciones: (texto en ingles, orden del mod, texto antiguo en espanol)
INST = [('Active instance', 'cur', 'Destino actual'), ('Instance 1', 'i1', 'Instancia 1'), ('Instance 2', 'i2', 'Instancia 2'), ('Both', 'both', 'Ambas')]
CAM = [('Tracking', 'track', 'Seguimiento'), ('Locked tracking', 'sticky', 'Seguimiento fijo'), ('Level horizon', 'level', 'Nivelado'),
       ('Auto zoom', 'autozoom', 'Zoom automático'), ('Group framing', 'group_fit', 'Encuadre de grupo'), ('Handheld camera', 'shake', 'Cámara en mano'),
       ('Alternative translation speed', 'boost_move', 'Boost de traslación'), ('Alternative turn speed', 'boost_turn', 'Boost de giro'),
       ('Recorder', 'record', 'Grabador'), ('Aircraft view', 'chase', 'Vista de avión'), ('Group orbit', 'chase_orbit', 'Órbita de grupo')]
CAMOP = [('Toggle', 'toggle', 'Alternar'), ('Turn on', 'on', 'Encender'), ('Turn off', 'off', 'Apagar')]
SPEED = [('Translation +', 'move_up', 'Traslación +'), ('Translation -', 'move_down', 'Traslación -'), ('Turn +', 'turn_up', 'Giro +'),
         ('Turn -', 'turn_down', 'Giro -'), ('Reset', 'speed_reset', 'Restablecer')]
SEL = [('Choose: next aircraft', 'sel_ac_next', 'Avión siguiente'), ('Choose: previous aircraft', 'sel_ac_prev', 'Avión anterior'),
       ('Choose: next onboard camera', 'sel_view_next', 'Vista onboard siguiente'), ('Choose: previous onboard camera', 'sel_view_prev', 'Vista onboard anterior'),
       ('Choose: next bookmark', 'sel_bm_next', 'Marcador siguiente'), ('Choose: previous bookmark', 'sel_bm_prev', 'Marcador anterior'),
       ('Take: orbit', 'take_orbit', 'Tomar Órbita'), ('Take: onboard', 'take_onboard', 'Tomar Onboard'), ('Take: free camera', 'take_free', 'Tomar Libre'),
       ('Take: free orbit', 'take_orbit_free', 'Tomar Órbita libre'), ('Take: tracking', 'take_track', None), ('Take: cockpit', 'take_cockpit', 'Tomar Cabina'),
       ('Cockpit: leave / return', 'cockpit_swap', 'Salir / volver a la cabina'),
       ('Go now: next aircraft', 'aircraft_next', None), ('Go now: previous aircraft', 'aircraft_prev', None), ('Go now: group leader', 'chase_leader', None),
       ('View: aircraft view (F2)', 'view_f2', None), ('View: onboard (RCtrl+F2)', 'view_object', None), ('View: free camera (F11)', 'view_free', None),
       ('View: free orbit', 'view_orbit_free', None)]
# (la accion antigua «view» de las paginas anteriores: sus textos en espanol)
VIEW_OLD = [('F2', 'view_f2'), ('Objeto (Ctrl der.+F2)', 'view_object'), ('Cámara libre (F11)', 'view_free'), ('Órbita libre', 'view_orbit_free'),
            ('Avión siguiente', 'aircraft_next'), ('Avión anterior', 'aircraft_prev'), ('Líder del grupo (vista de avión)', 'chase_leader')]
BM = [('Save', 'bm_save', 'Guardar'), ('Next', 'bm_next', 'Siguiente'), ('Previous', 'bm_prev', 'Anterior'), ('Delete', 'bm_delete', 'Borrar'),
      ('Go to number', 'bm_goto', None)]
RT = [('Add keyframe', 'rt_add', 'Añadir keyframe'), ('Delete last keyframe', 'rt_del', 'Borrar último keyframe'), ('New route', 'rt_new', 'Nuevo recorrido'),
      ('Next route', 'rt_next', 'Recorrido siguiente'), ('Previous route', 'rt_prev', 'Recorrido anterior'), ('Play', 'rt_play', 'Reproducir'), ('Stop', 'rt_stop', 'Parar'),
      ('Loop (on / off)', 'rt_loop', 'Bucle (encender / apagar)'), ('Next keyframe', 'rt_kf_next', 'Keyframe siguiente'), ('Previous keyframe', 'rt_kf_prev', 'Keyframe anterior'),
      ('Replace keyframe', 'rt_kf_set', 'Sustituir keyframe'), ('Insert keyframe after', 'rt_kf_ins', 'Insertar keyframe después'),
      ('Delete current keyframe', 'rt_kf_del', 'Borrar keyframe actual'), ('Play route number', 'rt_goto', None), ('Go to keyframe number', 'rt_kf_goto', None),
      ('Choose: next keyframe', 'rt_kf_sel_next', None), ('Choose: previous keyframe', 'rt_kf_sel_prev', None), ('Take: chosen keyframe', 'rt_kf_take', None),   # v39
      ('Speed: faster (leg to the chosen keyframe)', 'rt_kf_spd_up', None), ('Speed: slower (leg to the chosen keyframe)', 'rt_kf_spd_down', None)]   # v40
DOF = [('On / off', 'dof_toggle', 'Encender / apagar'), ('Focus: previous aircraft', 'dof_ac_prev', 'Foco: avión anterior'), ('Focus: next aircraft', 'dof_ac_next', 'Foco: avión siguiente'),
       ('Focus: take', 'dof_focus_take', 'Foco: tomar'), ('Focus: follow the target (on / off)', 'dof_follow', 'Foco: seguir al objetivo (encender / apagar)'),
       ('Focus: automatic', 'dof_auto', 'Foco: automático'), ('Focus: take / automatic (toggle)', 'dof_focus_toggle', 'Foco: tomar / automático (alternar)'),
       ('Focus: take the point at the centre of the image', 'dof_point_take', 'Foco: tomar el punto del centro'),
       ('Aperture: open one stop (lower f)', 'dof_f_open', 'Diafragma: abrir un paso (f menor)'), ('Aperture: close one stop (higher f)', 'dof_f_close', 'Diafragma: cerrar un paso (f mayor)'),
       ('Aperture: take', 'dof_f_take', 'Diafragma: tomar'), ('Lens: previous profile', 'dof_profile_prev', 'Lente: perfil anterior'), ('Lens: next profile', 'dof_profile_next', 'Lente: perfil siguiente'),
       ('Lens: take', 'dof_profile_take', 'Lente: tomar'), ('Autofocus mode', 'dof_mode', 'Modo de enfoque automático'), ('On-screen notice (on / off)', 'dof_osd', 'Aviso en pantalla (encender / apagar)')]
DOFKEY = [('Lens profile (name)', 'profile', 'Perfil de lente (nombre)'), ('F-number (0 = wide open)', 'fnumber', 'Número f (0 = plena apertura)'), ('Strength', 'strength', 'Fuerza'),
          ('Maximum radius (%)', 'max_radius', 'Radio máximo (%)'), ('Bokeh samples', 'samples', 'Muestras del bokeh'), ('Sensor width (mm)', 'sensor_mm', 'Ancho del sensor (mm)'),
          ('More bokeh on lights', 'bokeh_lights', 'Más bokeh en las luces'), ('Transition (s)', 'transition', 'Transición (s)'), ('On-screen notice (1 / 0)', 'osd', 'Aviso en pantalla (1 / 0)'),
          ('Effect on (1 / 0)', 'enabled', 'Efecto encendido (1 / 0)'),
          ('Autofocus (0 centre, 1 model nearest the centre, 2 closest model)', 'focus_mode', 'Enfoque automático (0 centro, 1 modelo próximo al centro, 2 modelo más cercano)'),
          ('Focus search area', 'focus_area', 'Zona de búsqueda del enfoque'), ('Fixed focus (m; 0 = automatic)', 'focus_manual', 'Enfoque fijo (m; 0 = automático)'),
          ('Focus smoothing (s)', 'focus_smooth', 'Suavizado del enfoque (s)'), ('Autofocus: hold the lost aircraft (s)', 'focus_hold', 'Autofoco: mantener el avión perdido (s)'),
          ('Autofocus: time to switch aircraft (s)', 'focus_switch', 'Autofoco: tiempo para cambiar de avión (s)'), ('Maximum focus (m)', 'focus_max', 'Enfoque máximo (m)'),
          ('Focus from Camera6DOF (1 / 0)', 'focus_external', 'Enfoque desde Camera6DOF (1 / 0)'), ('Vignetting', 'vignette', 'Viñeteo'),
          ('Lateral chromatic aberration', 'ca_lateral', 'Aberración cromática lateral'), ('Flares', 'flare', 'Destellos'), ('Flare threshold', 'flare_threshold', 'Umbral de los destellos'),
          ('Focus breathing', 'breathing', 'Respiración de foco'), ('Debug mode (0-4)', 'debug', 'Modo de depuración (0-4)')]
DOFMODE = [('Instant', '0', 'Al momento'), ('With transition', '1', 'Con transición')]
SWITCH = [('Instance 1', 'focus1', 'Instancia 1'), ('Instance 2', 'focus2', 'Instancia 2'), ('The other instance', 'focus_other', None),
          ('Target only: instance 1', 'target1', None), ('Target only: instance 2', 'target2', None), ('Target only: toggle', 'target_toggle', None)]

# ---------------------------------------------------------------- valores de los estados (clave interna -> texto)
ONOFF = ['On', 'Off']
STATUS = [('live', 'In mission'), ('menu', 'No mission'), ('quiet', 'Not responding'), ('none', 'Disconnected')]
VIEWS = [('free', 'F11'), ('object', 'Onboard'), ('external', 'External'), ('orbit_free', 'Free orbit'), ('other', 'Other'), ('none', 'None')]
COCKPIT = [('0', 'Off'), ('1', 'Inside'), ('2', 'Outside')]
DOFST = [('-1', 'Not installed'), ('0', 'Off'), ('1', 'On')]
PHASE = [('auto', 'Automatic'), ('transicion', 'Transition'), ('fijo', 'Fixed'), ('siguiendo', 'Following')]
GROUPNAME = [('i1', 'Instance 1'), ('i2', 'Instance 2'), ('cur', 'Active instance')]
DASH = '—'
TPBTN = ['%d: %s' % (i, x) for i in range(1, 9) for x in ('Pressed', 'Released')]

# ---------------------------------------------------------------- estados de una instancia: (clave, grupo, tipo, descripcion, por defecto, opciones)
def c(k, g, d, ch, df=None): return (k, g, 'choice', d, df if df is not None else ch[-1], ch)
def t(k, g, d, df=''): return (k, g, 'text', d, df, None)
STATES = [
    c('status', 'st', 'Status', [v for _, v in STATUS], 'Disconnected'), t('name', 'st', 'Saved Games folder', DASH),
    c('view', 'st', 'View', [v for _, v in VIEWS] + [DASH], DASH), t('msg', 'st', 'Last on-screen notice'),
    c('view_free', 'st', 'Free camera (F11) active', ONOFF), c('view_object', 'st', 'Onboard view (RCtrl+F2) active', ONOFF),
    c('view_external', 'st', 'External view (F2...) active', ONOFF), c('view_orbit_free', 'st', 'Free orbit active', ONOFF),
    c('track', 'cam', 'Tracking', ONOFF), c('sticky', 'cam', 'Locked tracking', ONOFF), c('take_track', 'cam', 'Taken tracking', ONOFF), c('level', 'cam', 'Level horizon', ONOFF),
    c('autozoom', 'cam', 'Auto zoom', ONOFF), c('group_fit', 'cam', 'Group framing', ONOFF), c('shake', 'cam', 'Handheld camera', ONOFF),
    c('boost_move', 'cam', 'Alternative translation speed', ONOFF), c('boost_turn', 'cam', 'Alternative turn speed', ONOFF),
    t('speed_move', 'cam', 'Translation speed (m/s)', DASH), t('speed_turn', 'cam', 'Turn speed (deg/s)', DASH),
    t('tgt_name', 'cam', 'Tracked group'), t('tgt_type', 'cam', 'Tracked aircraft type'), t('tgt_n', 'cam', 'Aircraft in the tracked group'),
    t('tgt_dist', 'cam', 'Distance to the target'), t('tgt_alt', 'cam', 'Target altitude (above sea level)'), t('tgt_agl', 'cam', 'Target height (above ground)'),
    t('tgt_spd', 'cam', 'Target speed'),
    c('orbit', 'av', 'Group orbit', ONOFF), c('cockpit', 'av', 'Cockpit mode', [v for _, v in COCKPIT], 'Off'),
    t('cam_name', 'av', 'Aircraft on camera (or the numbers of the group)'),
    t('sel_ac_name', 'av', 'Chosen aircraft'), t('sel_ac_pos', 'av', 'Chosen aircraft: position [2/7]'),
    t('sel_ac_prev_name', 'av', 'Previous aircraft (what the arrow would choose)'), t('sel_ac_prev_pos', 'av', 'Previous aircraft: position'),
    t('sel_ac_next_name', 'av', 'Next aircraft (what the arrow would choose)'), t('sel_ac_next_pos', 'av', 'Next aircraft: position'),
    t('sel_view_name', 'av', 'Chosen onboard camera'), t('sel_view_pos', 'av', 'Chosen onboard camera: position [1/4]'),
    t('sel_view_prev_name', 'av', 'Previous onboard camera'), t('sel_view_prev_pos', 'av', 'Previous onboard camera: position'),
    t('sel_view_next_name', 'av', 'Next onboard camera'), t('sel_view_next_pos', 'av', 'Next onboard camera: position'),
    t('veh_group', 'av', 'Group in view (mission editor name)'), t('veh_unit', 'av', 'Unit in view (mission editor name)'),
    t('veh_type', 'av', 'Type of the aircraft in view'), t('veh_n', 'av', 'Aircraft in the group in view'),
    t('next_name', 'av', 'Next group (go now: next aircraft)'), t('next_n', 'av', 'Aircraft in the next group'),
    t('prev_name', 'av', 'Previous group (go now: previous aircraft)'), t('prev_n', 'av', 'Aircraft in the previous group'),
    t('grp_name', 'av', 'Current aircraft group (F11)'), t('grp_pos', 'av', 'Current aircraft group: position (2/5)'),
    t('bm_name', 'bm', 'Current bookmark'), t('bm_pos', 'bm', 'Current bookmark: position (2/5)'),
    t('bm_next_name', 'bm', 'Next bookmark'), t('bm_next_pos', 'bm', 'Next bookmark: position (2/5)'),
    t('bm_prev_name', 'bm', 'Previous bookmark'), t('bm_prev_pos', 'bm', 'Previous bookmark: position (2/5)'),
    t('sel_bm_name', 'bm', 'Chosen bookmark'), t('sel_bm_pos', 'bm', 'Chosen bookmark: position [2/5]'),
    t('sel_bm_prev_name', 'bm', 'Previous bookmark (what the arrow would choose)'), t('sel_bm_prev_pos', 'bm', 'Previous bookmark to choose: position'),
    t('sel_bm_next_name', 'bm', 'Next bookmark (what the arrow would choose)'), t('sel_bm_next_pos', 'bm', 'Next bookmark to choose: position'),
    t('rt_name', 'rt', 'Chosen route'), t('rt_pos', 'rt', 'Chosen route: position [1/3]'), t('rt_keys', 'rt', 'Keyframes of the chosen route'),
    t('rt_len', 'rt', 'Duration of the chosen route (without the initial travel)'), t('rt_kf', 'rt', 'Keyframe the route is at (2/5; "travel" on the way to the first)'),
    t('rt_cur', 'rt', 'Current keyframe for editing (3/5)'), t('rt_prev_name', 'rt', 'Previous route (what the arrow would choose)'),
    t('rt_next_name', 'rt', 'Next route (what the arrow would choose)'), t('rt_kf_prev', 'rt', 'Previous keyframe to choose (2/5)'), t('rt_kf_next', 'rt', 'Next keyframe to choose (4/5)'), t('rt_spd', 'rt', 'Speed of the leg to the chosen keyframe (m/s)'), c('rt_play', 'rt', 'Route playing', ONOFF), c('rt_loop', 'rt', 'Loop of the chosen route', ONOFF),
    c('dof', 'dof', 'Depth of field', [v for _, v in DOFST], 'Not installed'), t('dof_profile', 'dof', 'Lens profile'), t('dof_f', 'dof', 'F-number (f/2.8)'),
    t('dof_focus', 'dof', 'Focused distance'), t('dof_src', 'dof', 'Where the focus comes from'),
    c('dof_follow', 'dof', 'Follow the target', ONOFF), c('dof_focus_on', 'dof', 'Focus taken (On) or automatic (Off)', ONOFF),
    c('dof_phase', 'dof', 'Focus state', [v for _, v in PHASE], 'Automatic'), c('dof_osd', 'dof', 'On-screen notice', ONOFF),
    t('dof_sel', 'dof', 'Aircraft chosen for the focus'), t('dof_sel_dist', 'dof', 'Distance to the aircraft chosen for the focus'), t('dof_tgt', 'dof', 'Aircraft the focus is taken on'),
    t('dof_sel_prev', 'dof', 'Previous aircraft for the focus'), t('dof_sel_next', 'dof', 'Next aircraft for the focus'),
    t('dof_f_sel', 'dof', 'Chosen f-number'), t('dof_f_prev', 'dof', 'F-number one stop wider'), t('dof_f_next', 'dof', 'F-number one stop narrower'),
    t('dof_profile_sel', 'dof', 'Chosen lens profile'), t('dof_profile_prev', 'dof', 'Previous lens profile'), t('dof_profile_next', 'dof', 'Next lens profile'),
    t('dof_trans', 'dof', 'Transition time'),
    t('dof_focal', 'dof', 'Focal length for the current zoom'),
]
# ---------------------------------------------------------------- eventos: (clave, grupo, nombre, frase, valores)
EV_ON = [('track', 'cam', 'Tracking'), ('sticky', 'cam', 'Locked tracking'), ('take_track', 'cam', 'Taken tracking'), ('level', 'cam', 'Level horizon'), ('autozoom', 'cam', 'Auto zoom'),
         ('group_fit', 'cam', 'Group framing'), ('shake', 'cam', 'Handheld camera'), ('boost_move', 'cam', 'Alternative translation speed'),
         ('boost_turn', 'cam', 'Alternative turn speed'), ('orbit', 'av', 'Group orbit'), ('view_free', 'st', 'Free camera (F11) active'),
         ('view_object', 'st', 'Onboard view (RCtrl+F2) active'), ('view_external', 'st', 'External view (F2...) active'), ('view_orbit_free', 'st', 'Free orbit active'),
         ('dof_focus_on', 'dof', 'Focus taken'), ('rt_play', 'rt', 'Route playing'), ('rt_loop', 'rt', 'Route loop')]
EV_INFO = [('vinfo', 'av', 'Refresh text: aircraft in view, chosen items or what is on camera'), ('tgtinfo', 'cam', 'Refresh text: tracking target data'),
           ('dofinfo', 'dof', 'Refresh text: depth of field data (focus, aperture, lens)'),
           ('rtinfo', 'rt', 'Refresh text: route data (chosen route, keyframes, editing)')]   # v38

def per_group(vals): return [g + ': ' + v for _, g in GROUPNAME for v in vals]

def build_entry():
    sid = lambda k: P + '.sub.' + k
    inst = lambda a: {'id': '%s.act.%s.inst' % (P, a), 'type': 'choice', 'default': INST[0][0], 'valueChoices': [x[0] for x in INST]}
    ch = lambda a, f, L, df=None: {'id': '%s.act.%s.%s' % (P, a, f), 'type': 'choice', 'default': df or L[0][0], 'valueChoices': [x[0] for x in L]}
    num = lambda a: {'id': '%s.act.%s.num' % (P, a), 'type': 'number', 'default': 1, 'allowDecimals': False, 'minValue': 1, 'maxValue': 999}
    v = lambda a, f: '{$%s.act.%s.%s$}' % (P, a, f)
    def act(a, sub, name, line, data, hold=None):
        lines = {'action': [{'language': 'default', 'data': [{'lineFormat': line}]}]}
        if hold: lines['onhold'] = [{'language': 'default', 'data': [{'lineFormat': hold}]}]
        return {'id': '%s.act.%s' % (P, a), 'name': name, 'type': 'communicate', 'subCategoryId': sid(sub), 'lines': lines, 'data': data}
    actions = [
        act('camera', 'cam', 'Camera function: on, off or toggle', '%s %s on %s' % (v('camera', 'op'), v('camera', 'func'), v('camera', 'inst')),
            [ch('camera', 'func', CAM), ch('camera', 'op', CAMOP), inst('camera')], '%s on while held, on %s' % (v('camera', 'func'), v('camera', 'inst'))),
        act('speed', 'cam', 'Base speed: raise, lower, reset', 'Speed %s on %s' % (v('speed', 'func'), v('speed', 'inst')),
            [ch('speed', 'func', SPEED), inst('speed')], 'Speed %s repeated while held, on %s' % (v('speed', 'func'), v('speed', 'inst'))),
        act('select', 'av', 'Aircraft view: choose, take, go now', '%s on %s' % (v('select', 'func'), v('select', 'inst')), [ch('select', 'func', SEL), inst('select')]),
        act('bookmark', 'bm', 'Bookmark: save, next, previous, delete, go to number', 'Bookmark: %s (number %s, only for "Go to number") on %s' % (v('bookmark', 'func'), v('bookmark', 'num'), v('bookmark', 'inst')),
            [ch('bookmark', 'func', BM), num('bookmark'), inst('bookmark')]),
        act('route', 'rt', 'Route: keyframes, play, stop, loop', 'Route: %s (number %s, only for the "number" options) on %s' % (v('route', 'func'), v('route', 'num'), v('route', 'inst')),
            [ch('route', 'func', RT, 'Play'), num('route'), inst('route')]),
        # v41: elegir el recorrido N y llevar la camara a su keyframe K (sin reproducirlo: despues, Play)
        act('routego', 'rt', 'Route: go to route number (choose it and go to a keyframe)', 'Route: go to route %s, keyframe %s on %s' % (v('routego', 'num'), v('routego', 'kf'), v('routego', 'inst')),
            [num('routego'), dict(num('routego'), id='%s.act.routego.kf' % P), inst('routego')]),
        act('dof', 'dof', 'Depth of field: focus, aperture, lens', 'Depth of field: %s on %s' % (v('dof', 'func'), v('dof', 'inst')), [ch('dof', 'func', DOF), inst('dof')]),
        act('dofset', 'dof', 'Depth of field: set a value', 'Depth of field: %s = %s (%s) on %s' % (v('dofset', 'key'), v('dofset', 'val'), v('dofset', 'mode'), v('dofset', 'inst')),
            [ch('dofset', 'key', DOFKEY, DOFKEY[1][0]), {'id': P + '.act.dofset.val', 'type': 'text', 'default': '2.8'}, ch('dofset', 'mode', DOFMODE), inst('dofset')]),
        act('focusto', 'inst', 'Instances: switch DCS window and target', 'Switch to %s' % v('focusto', 'inst'), [ch('focusto', 'inst', SWITCH)]),
    ]
    def ev(k, sub, name, fmt, vals):
        return {'id': '%s.ev.%s' % (P, k), 'name': name, 'format': fmt, 'type': 'communicate', 'valueType': 'choice', 'valueChoices': vals,
                'valueStateId': '%s.ev_%s' % (P, k), 'subCategoryId': sid(sub)}
    events = [ev('target', 'inst', 'Target instance changes', 'When the target instance becomes $val', ['Instance 1', 'Instance 2']),
              ev('status', 'st', 'Status changes', 'When the status becomes $val', per_group([x for _, x in STATUS])),
              ev('view', 'st', 'View changes', 'When the view becomes $val', per_group([x for _, x in VIEWS] + [DASH]))]
    events += [ev(k, g, n + ' changes', 'When ' + n[0].lower() + n[1:] + ' becomes $val', per_group(ONOFF)) for k, g, n in EV_ON]
    events += [ev(k, g, n, 'When it changes: ' + n[14:] + ' ($val)', per_group(['A', 'B'])) for k, g, n in EV_INFO]
    # v30: botones del mando para Touch Portal (tp_buttons del mod): el mod avisa en el acto (C6E1) y el estado alterna Pressed / Released
    events.append(ev('tpbtn', 'pad', 'Controller button (from Camera6DOF)', 'When controller button becomes $val', TPBTN))
    events[0]['valueStateId'] = P + '.target'
    grp = lambda g: 'Camera6DOF · ' + SUBNAME[g]
    states = [{'id': P + '.target', 'type': 'choice', 'desc': 'Target instance', 'default': 'Instance 1', 'valueChoices': ['Instance 1', 'Instance 2'], 'parentGroup': grp('inst')},
              {'id': P + '.focus', 'type': 'choice', 'desc': 'Active DCS window', 'default': DASH, 'valueChoices': ['Instance 1', 'Instance 2', 'Other window', DASH], 'parentGroup': grp('inst')},
              {'id': P + '.switcher', 'type': 'choice', 'desc': 'Window switcher (brings the DCS window to the front)', 'default': 'Not running', 'valueChoices': ['Running', 'Not running'], 'parentGroup': grp('inst')}]
    for k, g, ty, d, df, chs in STATES:
        s = {'id': '%s.cur.%s' % (P, k), 'type': ty, 'desc': d, 'default': df, 'parentGroup': grp(g)}
        if chs: s['valueChoices'] = chs
        states.append(s)
    # v33: el vigilante de cambio de ventana, con su evento (escucha su estado, como el del destino)
    events.append(ev('switcher', 'inst', 'Window switcher changes', 'When the window switcher becomes $val', ['Running', 'Not running']))
    events[-1]['valueStateId'] = P + '.switcher'
    for e in events[1:-1]:
        states.append({'id': e['valueStateId'], 'type': 'choice', 'desc': 'Internal (used by the events): ' + e['name'], 'default': '', 'valueChoices': e['valueChoices'],
                       'parentGroup': 'Camera6DOF · Internal'})
    num_s = lambda n, d: {'name': n, 'type': 'number', 'default': str(d), 'minValue': 1024, 'maxValue': 65535, 'readOnly': False}
    txt_s = lambda n, d: {'name': n, 'type': 'text', 'default': d, 'readOnly': False}
    return {
        'api': 7, 'version': VERSION, 'name': 'Camera6DOF', 'id': P,
        'configuration': {'colorDark': '#1F3A4D', 'colorLight': '#3D7EA6', 'parentCategory': 'games'},
        'plugin_start_cmd': 'powershell.exe -NoProfile -NonInteractive -WindowStyle Hidden -ExecutionPolicy Bypass -File "%TP_PLUGIN_FOLDER%Camera6DOF\\plugin.ps1"',
        'settings': [num_s('Instance 1: command port', 47713), num_s('Instance 2: command port', 47714), num_s('State port', 47700),
                     txt_s('Instance 1: Saved Games folder', 'DCS'), txt_s('Instance 2: Saved Games folder (empty = one instance only)', ''),
                     txt_s('Target follows the active DCS window (Yes / No)', 'Yes'),
                     txt_s('Start the window switcher automatically (Yes / No)', 'Yes')],
        'categories': [{'id': P + '.cat', 'name': 'Camera6DOF (DCS)', 'imagepath': '%TP_PLUGIN_FOLDER%Camera6DOF/camera6dof.png',
                        'subCategories': [{'id': sid(k), 'name': n} for k, n in SUB],
                        'actions': actions, 'events': events, 'states': states}]}

def ps_str(s): return "'" + s.replace("'", "''") + "'"
def ps_map(name, L, old=()):
    items = []
    for row in L:
        items.append(ps_str(fold(row[0])) + ' = ' + ps_str(row[1]))
        if len(row) > 2 and row[2]: items.append(ps_str(fold(row[2])) + ' = ' + ps_str(row[1]))
    for a, b in old: items.append(ps_str(fold(a)) + ' = ' + ps_str(b))
    seen, out = set(), []
    for it in items:
        k = it.split(' = ')[0]
        if k not in seen: seen.add(k); out.append(it)
    return '$%s = @{\n    %s\n}' % (name, '\n    '.join(out))

def build_tables():
    L = ['# Camera6DOF: tablas del plugin de Touch Portal. GENERADO por dev/touchportal/gen.py: no editar a mano.',
         '# Texto de cada opcion (en ingles y, para las paginas antiguas, en espanol; sin acentos y en minusculas) -> orden del mod.',
         '$PLUGIN_VERSION = %d' % VERSION,
         ps_map('CAM', CAM), ps_map('CAMOP', CAMOP), ps_map('SPEED', SPEED), ps_map('SEL', SEL), ps_map('VIEW', [], VIEW_OLD), ps_map('BM', BM), ps_map('RT', RT),
         ps_map('DOF', DOF), ps_map('DOFKEY', DOFKEY), ps_map('DOFMODE', DOFMODE), ps_map('INSTSEL', INST), ps_map('SWITCH', SWITCH),
         '# valores de los estados: clave del mod -> texto que ve Touch Portal',
         ps_map('T_STATUS', STATUS), ps_map('VIEWNAME', VIEWS), ps_map('T_COCKPIT', COCKPIT), ps_map('T_DOF', DOFST), ps_map('T_PHASE', PHASE), ps_map('GROUPNAME', GROUPNAME),
         '# estados de cada instancia (los crea el plugin al arrancar si hay dos instancias): clave, descripcion, valor por defecto',
         '$STATEDEFS = @(\n    %s\n)' % '\n    '.join(',@(%s, %s, %s)' % (ps_str(k), ps_str(SUBNAME[g] + ': ' + d), ps_str(df)) for k, g, ty, d, df, chs in STATES)]
    return '\n'.join(L) + '\n'

def main():
    e = build_entry()
    ids = [a['id'] for a in e['categories'][0]['actions']] + [s['id'] for s in e['categories'][0]['states']] + [x['id'] for x in e['categories'][0]['events']]
    assert len(ids) == len(set(ids)), 'identificadores repetidos'
    open(HERE + 'entry.tp', 'w', encoding='utf-8', newline='\n').write(json.dumps(e, ensure_ascii=False, indent=2) + '\n')
    open(HERE + 'tablas.ps1', 'w', encoding='utf-8-sig', newline='').write(build_tables().replace('\n', '\r\n'))
    c = e['categories'][0]
    print('plugin v%d: %d acciones, %d eventos, %d estados (%d por instancia)' % (VERSION, len(c['actions']), len(c['events']), len(c['states']), len(STATES)))

if __name__ == '__main__':
    main()
