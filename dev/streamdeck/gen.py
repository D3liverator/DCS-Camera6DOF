#!/usr/bin/env python3
# Genera el plugin de Stream Deck desde las mismas tablas que el de Touch Portal (dev/touchportal/gen.py):
#   <plugin>/manifest.json   lo que Stream Deck ensena (acciones)
#   <plugin>/bin/tablas.js   lo que usa plugin.js (opciones de cada accion -> orden del mod, estados, textos)
#   <plugin>/ui/tablas.js    lo mismo para el inspector de propiedades (pi.html)
#   <plugin>/imgs/*          iconos (SVG y PNG)
# Los UUID de las acciones y las claves de sus ajustes NO se cambian: los perfiles del usuario los guardan dentro.
# Uso: python3 dev/streamdeck/gen.py   (lo llama build.sh)
import json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'touchportal'))
import gen as TP
VERSION = 4                                   # version del plugin de Stream Deck (manifest: 1.<VERSION>.0.0)
UUID = 'com.deliverator.camera6dof'
OUT = os.path.join(HERE, UUID + '.sdPlugin') + '/'

def opts(L): return [[x[0], x[1]] for x in L]
CAMMODE = [('Toggle', 'toggle'), ('Turn on', 'on'), ('Turn off', 'off'), ('On while held', 'hold')]
INST = opts(TP.INST)
F_INST = {'id': 'inst', 'label': 'DCS instance', 'options': INST}
F_NUM = {'id': 'num', 'label': 'Number', 'type': 'number', 'default': '1', 'only': None}
def num(only): return dict(F_NUM, only=only)

# ---------------------------------------------------------------- acciones: (clave, nombre, ayuda, campos)
ACTIONS = [
    ('camera', 'Camera function', 'Turn a camera function on, off or toggle it: tracking, level horizon, auto zoom, handheld camera...',
     [{'id': 'func', 'label': 'Function', 'options': opts(TP.CAM)}, {'id': 'op', 'label': 'When pressed', 'options': opts(CAMMODE)}, F_INST]),
    ('speed', 'Base speed', 'Raise, lower or reset the base speeds (keep the key held to repeat)',
     [{'id': 'func', 'label': 'Speed', 'options': opts(TP.SPEED)}, F_INST]),
    ('select', 'Aircraft view', 'Choose an aircraft, onboard camera or bookmark, take it, or go now',
     [{'id': 'func', 'label': 'Function', 'options': opts(TP.SEL)}, F_INST]),
    ('bookmark', 'Bookmark', 'Save, next, previous, delete or go to a bookmark number',
     [{'id': 'func', 'label': 'Function', 'options': opts(TP.BM)}, num(['bm_goto']), F_INST]),
    ('route', 'Route', 'Camera routes: keyframes, play, stop, loop',
     [{'id': 'func', 'label': 'Function', 'options': opts(TP.RT), 'default': 'rt_play'}, num(['rt_goto', 'rt_kf_goto']), F_INST]),
    # v1.4: elegir el recorrido N y llevar la camara a su keyframe K (despues, Play)
    ('routego', 'Go to route', 'Choose route N for the instance and take the camera to its keyframe K (then use Play)',
     [dict(F_NUM, label='Route number'), {'id': 'kf', 'label': 'Keyframe number', 'type': 'number', 'default': '1', 'only': None}, F_INST]),
    ('dof', 'Depth of field', 'DCS-Depth-of-Field: focus, aperture, lens',
     [{'id': 'func', 'label': 'Function', 'options': opts(TP.DOF)}, F_INST]),
    ('dofset', 'Depth of field: set a value', 'Set one value of DCS-Depth-of-Field',
     [{'id': 'key', 'label': 'Setting', 'options': opts(TP.DOFKEY), 'default': 'fnumber'}, {'id': 'val', 'label': 'Value', 'type': 'text', 'default': '2.8'},
      {'id': 'mode', 'label': 'Change', 'options': opts(TP.DOFMODE)}, F_INST]),
    ('focusto', 'Instances', 'Switch the DCS window and the target instance of the keys',
     [{'id': 'func', 'label': 'Switch to', 'options': opts(TP.SWITCH)}]),
    ('info', 'Status display', 'A key that only shows a piece of data of the mission (no command)',
     [F_INST]),
]

# ---------------------------------------------------------------- lo que ensena cada tecla sin configurar nada: orden -> (rotulo, dato, luz)
#   dato = estado que se escribe en la tecla ('' = nada); luz = estado que la enciende ('' = nunca)
AUTO = {
    'track': ('AUTO TRACK', 'tgt_name', 'track'), 'sticky': ('LOCK', '', 'sticky'), 'level': ('LEVEL', '', 'level'), 'autozoom': ('AUTO ZOOM', '', 'autozoom'),
    'group_fit': ('GROUP FRAMING', '', 'group_fit'), 'shake': ('HAND HELD', '', 'shake'), 'boost_move': ('ALT MOVE', 'speed_move', 'boost_move'),
    'boost_turn': ('ALT TURN', 'speed_turn', 'boost_turn'), 'record': ('RECORDER', '', 'rec'), 'chase': ('AIRCRAFT VIEW', 'veh_group', 'chase'),
    'chase_orbit': ('GROUP MODE', '', 'orbit'),
    'move_up': ('MOVE +', 'speed_move', ''), 'move_down': ('MOVE -', 'speed_move', ''), 'turn_up': ('TURN +', 'speed_turn', ''), 'turn_down': ('TURN -', 'speed_turn', ''),
    'speed_reset': ('SPEED RESET', '', ''),
    'sel_ac_next': ('AIRCRAFT >', 'sel_ac_next_name', ''), 'sel_ac_prev': ('< AIRCRAFT', 'sel_ac_prev_name', ''),
    'sel_view_next': ('ONBOARD >', 'sel_view_next_name', ''), 'sel_view_prev': ('< ONBOARD', 'sel_view_prev_name', ''),
    'sel_bm_next': ('BOOKMARK >', 'sel_bm_next_name', ''), 'sel_bm_prev': ('< BOOKMARK', 'sel_bm_prev_name', ''),
    'take_orbit': ('ORBIT', 'sel_ac_name', 'view_external'), 'take_onboard': ('ONBOARD', 'sel_view_name', 'view_object'), 'take_free': ('FREE', 'sel_bm_name', 'view_free'),
    'take_orbit_free': ('FREE ORBIT', 'sel_ac_name', 'view_orbit_free'), 'take_track': ('TAKE TRACK', 'sel_ac_name', 'take_track'),
    'take_cockpit': ('COCKPIT', '', 'cockpit'), 'cockpit_swap': ('COCKPIT IN / OUT', 'cockpit', 'cockpit'),
    'aircraft_next': ('GO NEXT', 'next_name', ''), 'aircraft_prev': ('GO PREV', 'prev_name', ''), 'chase_leader': ('LEADER', 'veh_group', ''),
    'view_f2': ('F2', '', 'view_external'), 'view_object': ('ONBOARD VIEW', '', 'view_object'), 'view_free': ('F11', '', 'view_free'),
    'view_orbit_free': ('FREE ORBIT VIEW', '', 'view_orbit_free'),
    'bm_save': ('SAVE BOOKMARK', 'bm_pos', ''), 'bm_next': ('BOOKMARK >', 'bm_next_name', ''), 'bm_prev': ('< BOOKMARK', 'bm_prev_name', ''),
    'bm_delete': ('DELETE BOOKMARK', 'bm_name', ''), 'bm_goto': ('BOOKMARK {n}', '', ''),
    'rt_add': ('ADD KEY', 'rt_keys', ''), 'rt_del': ('DELETE LAST KEY', 'rt_keys', ''), 'rt_new': ('NEW ROUTE', '', ''), 'rt_next': ('ROUTE >', 'rt_next_name', ''),
    'rt_prev': ('< ROUTE', 'rt_prev_name', ''), 'rt_play': ('PLAY', 'rt_name', 'rt_play'), 'rt_stop': ('STOP', 'rt_kf', ''), 'rt_loop': ('LOOP', '', 'rt_loop'),
    'rt_kf_next': ('KEY >', 'rt_cur', ''), 'rt_kf_prev': ('< KEY', 'rt_cur', ''), 'rt_kf_set': ('REPLACE KEY', 'rt_cur', ''), 'rt_kf_ins': ('INSERT KEY', 'rt_cur', ''),
    'rt_kf_del': ('DELETE KEY', 'rt_cur', ''), 'rt_goto': ('ROUTE {n}', '', 'rt_play'), 'rt_kf_goto': ('KEY {n}', '', ''),
    'rt_kf_sel_next': ('KEY >', 'rt_kf_next', ''), 'rt_kf_sel_prev': ('< KEY', 'rt_kf_prev', ''), 'rt_kf_take': ('TAKE KEY', 'rt_cur', ''),
    'rt_route_goto': ('ROUTE {n} KEY {k}', 'rt_name', ''),
    'rt_kf_spd_up': ('FASTER', 'rt_spd', ''), 'rt_kf_spd_down': ('SLOWER', 'rt_spd', ''),
    'dof_toggle': ('DOF', 'dof_profile', 'dof'), 'dof_ac_prev': ('< FOCUS', 'dof_sel_prev', ''), 'dof_ac_next': ('FOCUS >', 'dof_sel_next', ''),
    'dof_focus_take': ('TAKE FOCUS', 'dof_sel', 'dof_focus_on'), 'dof_follow': ('FOLLOW', '', 'dof_follow'), 'dof_auto': ('AUTO FOCUS', 'dof_focus', ''),
    'dof_focus_toggle': ('FOCUS', 'dof_sel', 'dof_focus_on'), 'dof_point_take': ('FOCUS POINT', 'dof_focus', ''),
    'dof_f_open': ('APERTURE -', 'dof_f_prev', ''), 'dof_f_close': ('APERTURE +', 'dof_f_next', ''), 'dof_f_take': ('TAKE APERTURE', 'dof_f_sel', ''),
    'dof_profile_prev': ('< LENS', 'dof_profile_prev', ''), 'dof_profile_next': ('LENS >', 'dof_profile_next', ''), 'dof_profile_take': ('TAKE LENS', 'dof_profile_sel', ''),
    'dof_mode': ('AF MODE', 'dof_src', ''), 'dof_osd': ('NOTICE', '', 'dof_osd'),
    'focus1': ('DCS 1', 'name', 'target'), 'focus2': ('DCS 2', 'name', 'target'), 'focus_other': ('SWITCH DCS', 'target', ''),
    'target1': ('TARGET 1', 'name', 'target'), 'target2': ('TARGET 2', 'name', 'target'), 'target_toggle': ('TARGET', 'target', ''),
    'dof_set': ('{key}', '', ''), 'info': ('', 'status', 'status'),
}
# estados que no son de una instancia (o que el plugin de Touch Portal no tiene), para ensenar o para la luz
EXTRA = [('rec', 'cam', 'Recorder'), ('chase', 'av', 'Aircraft view'), ('target', 'inst', 'Target instance'), ('focus', 'inst', 'Active DCS window'),
         ('switcher', 'inst', 'Window switcher')]
# valores que encienden la tecla (verde) o la dejan en ambar
LIT = ['On', 'Inside', 'In mission', 'Running']
AMBER = ['Outside', 'Not responding', 'Transition']

def tables():
    cmds = set()
    for k, n, h, fields in ACTIONS:
        for f in fields:
            if f['id'] in ('func',): cmds |= set(o[1] for o in f['options'])
    cmds |= {'dof_set', 'info'}
    missing = sorted(cmds - set(AUTO)); assert not missing, 'ordenes sin entrada en AUTO: %s' % missing
    keys = set(s[0] for s in TP.STATES) | set(e[0] for e in EXTRA)
    for c, (lab, show, light) in AUTO.items():
        assert show in keys or show == '', (c, show)
        assert light in keys or light == '', (c, light)
    return {
        'version': VERSION, 'uuid': UUID,
        'actions': dict((k, {'name': n, 'fields': fields}) for k, n, h, fields in ACTIONS),
        'auto': dict((k, list(v)) for k, v in AUTO.items()),
        'states': [[s[0], TP.SUBNAME[s[1]], s[3]] for s in TP.STATES] + [[k, TP.SUBNAME[g], d] for k, g, d in EXTRA],
        'statekeys': [s[0] for s in TP.STATES],
        'T_STATUS': dict((a, b) for a, b in TP.STATUS), 'VIEWNAME': dict((a, b) for a, b in TP.VIEWS), 'T_COCKPIT': dict(TP.COCKPIT),
        'T_DOF': dict(TP.DOFST), 'T_PHASE': dict(TP.PHASE), 'lit': LIT, 'amber': AMBER,
        'dofkeys': dict((b, a) for a, b, _ in TP.DOFKEY),
    }

def manifest():
    acts = []
    for k, n, h, fields in ACTIONS:
        acts.append({'Name': n, 'UUID': '%s.%s' % (UUID, k), 'Icon': 'imgs/act_' + k, 'Tooltip': h, 'PropertyInspectorPath': 'ui/pi.html',
                     'Controllers': ['Keypad'], 'DisableAutomaticStates': True, 'UserTitleEnabled': True,
                     'SupportedInMultiActions': k != 'info',
                     'States': [{'Image': 'imgs/key_off', 'TitleAlignment': 'middle', 'FontSize': 12}, {'Image': 'imgs/key_on', 'TitleAlignment': 'middle', 'FontSize': 12}]})
    return {'Name': 'Camera6DOF', 'Version': '1.%d.0.0' % VERSION, 'Author': 'Deliverator', 'Actions': acts, 'Category': 'Camera6DOF',
            'CategoryIcon': 'imgs/category', 'CodePath': 'bin/plugin.js', 'Description': 'Remote control of the Camera6DOF mod for DCS World: airshow camera, aircraft view, bookmarks, routes and depth of field.',
            'Icon': 'imgs/plugin', 'SDKVersion': 2, 'Software': {'MinimumVersion': '6.4'}, 'OS': [{'Platform': 'windows', 'MinimumVersion': '10'}],
            'Nodejs': {'Version': '20'}, 'UUID': UUID}

# ---------------------------------------------------------------- iconos
GLYPH = {  # trazos sencillos en una caja de 20 x 20 (blanco sobre transparente)
    'camera': '<rect x="2" y="6" width="11" height="9" rx="1.5"/><path d="M13 9l5-3v9l-5-3z"/>',
    'speed': '<path d="M3 15a7 7 0 1 1 14 0"/><path d="M10 15l4-6"/>',
    'select': '<path d="M10 2l2 6h6l-5 3 1 7-4-4-4 4 1-7-5-3h6z"/>',
    'bookmark': '<path d="M5 2h10v16l-5-4-5 4z"/>',
    'route': '<circle cx="4" cy="15" r="2"/><circle cx="16" cy="5" r="2"/><path d="M6 15c6 0 2-10 8-10"/>',
    'routego': '<circle cx="4" cy="15" r="2"/><path d="M6 15c6 0 2-10 8-10"/><path d="M13 2l4 3-4 3"/>',
    'dof': '<circle cx="10" cy="10" r="7"/><circle cx="10" cy="10" r="3"/>',
    'dofset': '<circle cx="10" cy="10" r="7"/><path d="M10 6v8M6 10h8"/>',
    'focusto': '<rect x="2" y="3" width="9" height="7" rx="1"/><rect x="9" y="10" width="9" height="7" rx="1"/>',
    'info': '<circle cx="10" cy="10" r="7"/><path d="M10 9v5M10 6v1"/>',
    'category': '<rect x="2" y="6" width="11" height="9" rx="1.5"/><path d="M13 9l5-3v9l-5-3z"/>',
}
def svg(body, size=20, extra=''):
    return ('<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 20 20">%s<g fill="none" stroke="#FFFFFF" stroke-width="1.5" '
            'stroke-linecap="round" stroke-linejoin="round">%s</g></svg>\n' % (size, size, extra, body))

def images():
    d = OUT + 'imgs/'
    for k, g in GLYPH.items():
        open(d + ('category' if k == 'category' else 'act_' + k) + '.svg', 'w', newline='\n').write(svg(g, 28 if k == 'category' else 20))
    for name, col in (('key_off', '#1F3A4D'), ('key_on', '#2E7D32')):
        open(d + name + '.svg', 'w', newline='\n').write(
            '<svg xmlns="http://www.w3.org/2000/svg" width="144" height="144" viewBox="0 0 144 144"><rect width="144" height="144" fill="%s"/></svg>\n' % col)
    try:
        from PIL import Image, ImageDraw
    except Exception:
        assert os.path.exists(d + 'plugin.png') and os.path.exists(d + 'plugin@2x.png'), 'falta Pillow para generar imgs/plugin.png'
        return
    for name, n in (('plugin.png', 256), ('plugin@2x.png', 512)):
        im = Image.new('RGBA', (n, n), (0, 0, 0, 0)); dr = ImageDraw.Draw(im); u = n / 20.0
        dr.rounded_rectangle([0, 0, n - 1, n - 1], radius=int(3 * u), fill=(31, 58, 77, 255))
        dr.rounded_rectangle([3 * u, 6.5 * u, 12.5 * u, 14.5 * u], radius=int(1.2 * u), fill=(255, 255, 255, 255))
        dr.polygon([(12.5 * u, 9.5 * u), (17 * u, 7 * u), (17 * u, 14 * u), (12.5 * u, 11.5 * u)], fill=(255, 255, 255, 255))
        dr.ellipse([5.5 * u, 8.3 * u, 10 * u, 12.8 * u], fill=(61, 126, 166, 255))
        im.save(d + name, optimize=True)

def main():
    t = tables()
    js = json.dumps(t, ensure_ascii=True, indent=1)
    head = '// Camera6DOF: tablas del plugin de Stream Deck. GENERADO por dev/streamdeck/gen.py: no editar a mano.\n'
    open(OUT + 'bin/tablas.js', 'w', newline='\n').write(head + 'module.exports = ' + js + ';\n')
    open(OUT + 'ui/tablas.js', 'w', newline='\n').write(head + 'window.C6D_TABLAS = ' + js + ';\n')
    open(OUT + 'manifest.json', 'w', encoding='utf-8', newline='\n').write(json.dumps(manifest(), ensure_ascii=False, indent=2) + '\n')
    images()
    print('plugin de Stream Deck v%d: %d acciones, %d estados' % (VERSION, len(ACTIONS), len(t['states'])))

if __name__ == '__main__':
    main()
