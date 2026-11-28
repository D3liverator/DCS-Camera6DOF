# Camera6DOF: tablas del plugin de Touch Portal. GENERADO por dev/touchportal/gen.py: no editar a mano.
# Texto de cada opcion (en ingles y, para las paginas antiguas, en espanol; sin acentos y en minusculas) -> orden del mod.
$PLUGIN_VERSION = 42
$CAM = @{
    'tracking' = 'track'
    'seguimiento' = 'track'
    'locked tracking' = 'sticky'
    'seguimiento fijo' = 'sticky'
    'level horizon' = 'level'
    'nivelado' = 'level'
    'auto zoom' = 'autozoom'
    'zoom automatico' = 'autozoom'
    'group framing' = 'group_fit'
    'encuadre de grupo' = 'group_fit'
    'handheld camera' = 'shake'
    'camara en mano' = 'shake'
    'alternative translation speed' = 'boost_move'
    'boost de traslacion' = 'boost_move'
    'alternative turn speed' = 'boost_turn'
    'boost de giro' = 'boost_turn'
    'recorder' = 'record'
    'grabador' = 'record'
    'aircraft view' = 'chase'
    'vista de avion' = 'chase'
    'group orbit' = 'chase_orbit'
    'orbita de grupo' = 'chase_orbit'
}
$CAMOP = @{
    'toggle' = 'toggle'
    'alternar' = 'toggle'
    'turn on' = 'on'
    'encender' = 'on'
    'turn off' = 'off'
    'apagar' = 'off'
}
$SPEED = @{
    'translation +' = 'move_up'
    'traslacion +' = 'move_up'
    'translation -' = 'move_down'
    'traslacion -' = 'move_down'
    'turn +' = 'turn_up'
    'giro +' = 'turn_up'
    'turn -' = 'turn_down'
    'giro -' = 'turn_down'
    'reset' = 'speed_reset'
    'restablecer' = 'speed_reset'
}
$SEL = @{
    'choose: next aircraft' = 'sel_ac_next'
    'avion siguiente' = 'sel_ac_next'
    'choose: previous aircraft' = 'sel_ac_prev'
    'avion anterior' = 'sel_ac_prev'
    'choose: next onboard camera' = 'sel_view_next'
    'vista onboard siguiente' = 'sel_view_next'
    'choose: previous onboard camera' = 'sel_view_prev'
    'vista onboard anterior' = 'sel_view_prev'
    'choose: next bookmark' = 'sel_bm_next'
    'marcador siguiente' = 'sel_bm_next'
    'choose: previous bookmark' = 'sel_bm_prev'
    'marcador anterior' = 'sel_bm_prev'
    'take: orbit' = 'take_orbit'
    'tomar orbita' = 'take_orbit'
    'take: onboard' = 'take_onboard'
    'tomar onboard' = 'take_onboard'
    'take: free camera' = 'take_free'
    'tomar libre' = 'take_free'
    'take: free orbit' = 'take_orbit_free'
    'tomar orbita libre' = 'take_orbit_free'
    'take: tracking' = 'take_track'
    'take: cockpit' = 'take_cockpit'
    'tomar cabina' = 'take_cockpit'
    'cockpit: leave / return' = 'cockpit_swap'
    'salir / volver a la cabina' = 'cockpit_swap'
    'go now: next aircraft' = 'aircraft_next'
    'go now: previous aircraft' = 'aircraft_prev'
    'go now: group leader' = 'chase_leader'
    'view: aircraft view (f2)' = 'view_f2'
    'view: onboard (rctrl+f2)' = 'view_object'
    'view: free camera (f11)' = 'view_free'
    'view: free orbit' = 'view_orbit_free'
}
$VIEW = @{
    'f2' = 'view_f2'
    'objeto (ctrl der.+f2)' = 'view_object'
    'camara libre (f11)' = 'view_free'
    'orbita libre' = 'view_orbit_free'
    'avion siguiente' = 'aircraft_next'
    'avion anterior' = 'aircraft_prev'
    'lider del grupo (vista de avion)' = 'chase_leader'
}
$BM = @{
    'save' = 'bm_save'
    'guardar' = 'bm_save'
    'next' = 'bm_next'
    'siguiente' = 'bm_next'
    'previous' = 'bm_prev'
    'anterior' = 'bm_prev'
    'delete' = 'bm_delete'
    'borrar' = 'bm_delete'
    'go to number' = 'bm_goto'
}
$RT = @{
    'add keyframe' = 'rt_add'
    'anadir keyframe' = 'rt_add'
    'delete last keyframe' = 'rt_del'
    'borrar ultimo keyframe' = 'rt_del'
    'new route' = 'rt_new'
    'nuevo recorrido' = 'rt_new'
    'next route' = 'rt_next'
    'recorrido siguiente' = 'rt_next'
    'previous route' = 'rt_prev'
    'recorrido anterior' = 'rt_prev'
    'play' = 'rt_play'
    'reproducir' = 'rt_play'
    'stop' = 'rt_stop'
    'parar' = 'rt_stop'
    'loop (on / off)' = 'rt_loop'
    'bucle (encender / apagar)' = 'rt_loop'
    'next keyframe' = 'rt_kf_next'
    'keyframe siguiente' = 'rt_kf_next'
    'previous keyframe' = 'rt_kf_prev'
    'keyframe anterior' = 'rt_kf_prev'
    'replace keyframe' = 'rt_kf_set'
    'sustituir keyframe' = 'rt_kf_set'
    'insert keyframe after' = 'rt_kf_ins'
    'insertar keyframe despues' = 'rt_kf_ins'
    'delete current keyframe' = 'rt_kf_del'
    'borrar keyframe actual' = 'rt_kf_del'
    'play route number' = 'rt_goto'
    'go to keyframe number' = 'rt_kf_goto'
    'choose: next keyframe' = 'rt_kf_sel_next'
    'choose: previous keyframe' = 'rt_kf_sel_prev'
    'take: chosen keyframe' = 'rt_kf_take'
    'speed: faster (leg to the chosen keyframe)' = 'rt_kf_spd_up'
    'speed: slower (leg to the chosen keyframe)' = 'rt_kf_spd_down'
}
$DOF = @{
    'on / off' = 'dof_toggle'
    'encender / apagar' = 'dof_toggle'
    'focus: previous aircraft' = 'dof_ac_prev'
    'foco: avion anterior' = 'dof_ac_prev'
    'focus: next aircraft' = 'dof_ac_next'
    'foco: avion siguiente' = 'dof_ac_next'
    'focus: take' = 'dof_focus_take'
    'foco: tomar' = 'dof_focus_take'
    'focus: follow the target (on / off)' = 'dof_follow'
    'foco: seguir al objetivo (encender / apagar)' = 'dof_follow'
    'focus: automatic' = 'dof_auto'
    'foco: automatico' = 'dof_auto'
    'focus: take / automatic (toggle)' = 'dof_focus_toggle'
    'foco: tomar / automatico (alternar)' = 'dof_focus_toggle'
    'focus: take the point at the centre of the image' = 'dof_point_take'
    'foco: tomar el punto del centro' = 'dof_point_take'
    'aperture: open one stop (lower f)' = 'dof_f_open'
    'diafragma: abrir un paso (f menor)' = 'dof_f_open'
    'aperture: close one stop (higher f)' = 'dof_f_close'
    'diafragma: cerrar un paso (f mayor)' = 'dof_f_close'
    'aperture: take' = 'dof_f_take'
    'diafragma: tomar' = 'dof_f_take'
    'lens: previous profile' = 'dof_profile_prev'
    'lente: perfil anterior' = 'dof_profile_prev'
    'lens: next profile' = 'dof_profile_next'
    'lente: perfil siguiente' = 'dof_profile_next'
    'lens: take' = 'dof_profile_take'
    'lente: tomar' = 'dof_profile_take'
    'autofocus mode' = 'dof_mode'
    'modo de enfoque automatico' = 'dof_mode'
    'on-screen notice (on / off)' = 'dof_osd'
    'aviso en pantalla (encender / apagar)' = 'dof_osd'
}
$DOFKEY = @{
    'lens profile (name)' = 'profile'
    'perfil de lente (nombre)' = 'profile'
    'f-number (0 = wide open)' = 'fnumber'
    'numero f (0 = plena apertura)' = 'fnumber'
    'strength' = 'strength'
    'fuerza' = 'strength'
    'maximum radius (%)' = 'max_radius'
    'radio maximo (%)' = 'max_radius'
    'bokeh samples' = 'samples'
    'muestras del bokeh' = 'samples'
    'sensor width (mm)' = 'sensor_mm'
    'ancho del sensor (mm)' = 'sensor_mm'
    'more bokeh on lights' = 'bokeh_lights'
    'mas bokeh en las luces' = 'bokeh_lights'
    'transition (s)' = 'transition'
    'transicion (s)' = 'transition'
    'on-screen notice (1 / 0)' = 'osd'
    'aviso en pantalla (1 / 0)' = 'osd'
    'effect on (1 / 0)' = 'enabled'
    'efecto encendido (1 / 0)' = 'enabled'
    'autofocus (0 centre, 1 model nearest the centre, 2 closest model)' = 'focus_mode'
    'enfoque automatico (0 centro, 1 modelo proximo al centro, 2 modelo mas cercano)' = 'focus_mode'
    'focus search area' = 'focus_area'
    'zona de busqueda del enfoque' = 'focus_area'
    'fixed focus (m; 0 = automatic)' = 'focus_manual'
    'enfoque fijo (m; 0 = automatico)' = 'focus_manual'
    'focus smoothing (s)' = 'focus_smooth'
    'suavizado del enfoque (s)' = 'focus_smooth'
    'autofocus: hold the lost aircraft (s)' = 'focus_hold'
    'autofoco: mantener el avion perdido (s)' = 'focus_hold'
    'autofocus: time to switch aircraft (s)' = 'focus_switch'
    'autofoco: tiempo para cambiar de avion (s)' = 'focus_switch'
    'maximum focus (m)' = 'focus_max'
    'enfoque maximo (m)' = 'focus_max'
    'focus from camera6dof (1 / 0)' = 'focus_external'
    'enfoque desde camera6dof (1 / 0)' = 'focus_external'
    'vignetting' = 'vignette'
    'vineteo' = 'vignette'
    'lateral chromatic aberration' = 'ca_lateral'
    'aberracion cromatica lateral' = 'ca_lateral'
    'flares' = 'flare'
    'destellos' = 'flare'
    'flare threshold' = 'flare_threshold'
    'umbral de los destellos' = 'flare_threshold'
    'focus breathing' = 'breathing'
    'respiracion de foco' = 'breathing'
    'debug mode (0-4)' = 'debug'
    'modo de depuracion (0-4)' = 'debug'
}
$DOFMODE = @{
    'instant' = '0'
    'al momento' = '0'
    'with transition' = '1'
    'con transicion' = '1'
}
$INSTSEL = @{
    'active instance' = 'cur'
    'destino actual' = 'cur'
    'instance 1' = 'i1'
    'instancia 1' = 'i1'
    'instance 2' = 'i2'
    'instancia 2' = 'i2'
    'both' = 'both'
    'ambas' = 'both'
}
$SWITCH = @{
    'instance 1' = 'focus1'
    'instancia 1' = 'focus1'
    'instance 2' = 'focus2'
    'instancia 2' = 'focus2'
    'the other instance' = 'focus_other'
    'target only: instance 1' = 'target1'
    'target only: instance 2' = 'target2'
    'target only: toggle' = 'target_toggle'
}
# valores de los estados: clave del mod -> texto que ve Touch Portal
$T_STATUS = @{
    'live' = 'In mission'
    'menu' = 'No mission'
    'quiet' = 'Not responding'
    'none' = 'Disconnected'
}
$VIEWNAME = @{
    'free' = 'F11'
    'object' = 'Onboard'
    'external' = 'External'
    'orbit_free' = 'Free orbit'
    'other' = 'Other'
    'none' = 'None'
}
$T_COCKPIT = @{
    '0' = 'Off'
    '1' = 'Inside'
    '2' = 'Outside'
}
$T_DOF = @{
    '-1' = 'Not installed'
    '0' = 'Off'
    '1' = 'On'
}
$T_PHASE = @{
    'auto' = 'Automatic'
    'transicion' = 'Transition'
    'fijo' = 'Fixed'
    'siguiendo' = 'Following'
}
$GROUPNAME = @{
    'i1' = 'Instance 1'
    'i2' = 'Instance 2'
    'cur' = 'Active instance'
}
# estados de cada instancia (los crea el plugin al arrancar si hay dos instancias): clave, descripcion, valor por defecto
$STATEDEFS = @(
    ,@('status', 'Status: Status', 'Disconnected')
    ,@('name', 'Status: Saved Games folder', '—')
    ,@('view', 'Status: View', '—')
    ,@('msg', 'Status: Last on-screen notice', '')
    ,@('view_free', 'Status: Free camera (F11) active', 'Off')
    ,@('view_object', 'Status: Onboard view (RCtrl+F2) active', 'Off')
    ,@('view_external', 'Status: External view (F2...) active', 'Off')
    ,@('view_orbit_free', 'Status: Free orbit active', 'Off')
    ,@('track', 'Camera: Tracking', 'Off')
    ,@('sticky', 'Camera: Locked tracking', 'Off')
    ,@('take_track', 'Camera: Taken tracking', 'Off')
    ,@('level', 'Camera: Level horizon', 'Off')
    ,@('autozoom', 'Camera: Auto zoom', 'Off')
    ,@('group_fit', 'Camera: Group framing', 'Off')
    ,@('shake', 'Camera: Handheld camera', 'Off')
    ,@('boost_move', 'Camera: Alternative translation speed', 'Off')
    ,@('boost_turn', 'Camera: Alternative turn speed', 'Off')
    ,@('speed_move', 'Camera: Translation speed (m/s)', '—')
    ,@('speed_turn', 'Camera: Turn speed (deg/s)', '—')
    ,@('tgt_name', 'Camera: Tracked group', '')
    ,@('tgt_type', 'Camera: Tracked aircraft type', '')
    ,@('tgt_n', 'Camera: Aircraft in the tracked group', '')
    ,@('tgt_dist', 'Camera: Distance to the target', '')
    ,@('tgt_alt', 'Camera: Target altitude (above sea level)', '')
    ,@('tgt_agl', 'Camera: Target height (above ground)', '')
    ,@('tgt_spd', 'Camera: Target speed', '')
    ,@('orbit', 'Aircraft view: Group orbit', 'Off')
    ,@('cockpit', 'Aircraft view: Cockpit mode', 'Off')
    ,@('cam_name', 'Aircraft view: Aircraft on camera (or the numbers of the group)', '')
    ,@('sel_ac_name', 'Aircraft view: Chosen aircraft', '')
    ,@('sel_ac_pos', 'Aircraft view: Chosen aircraft: position [2/7]', '')
    ,@('sel_ac_prev_name', 'Aircraft view: Previous aircraft (what the arrow would choose)', '')
    ,@('sel_ac_prev_pos', 'Aircraft view: Previous aircraft: position', '')
    ,@('sel_ac_next_name', 'Aircraft view: Next aircraft (what the arrow would choose)', '')
    ,@('sel_ac_next_pos', 'Aircraft view: Next aircraft: position', '')
    ,@('sel_view_name', 'Aircraft view: Chosen onboard camera', '')
    ,@('sel_view_pos', 'Aircraft view: Chosen onboard camera: position [1/4]', '')
    ,@('sel_view_prev_name', 'Aircraft view: Previous onboard camera', '')
    ,@('sel_view_prev_pos', 'Aircraft view: Previous onboard camera: position', '')
    ,@('sel_view_next_name', 'Aircraft view: Next onboard camera', '')
    ,@('sel_view_next_pos', 'Aircraft view: Next onboard camera: position', '')
    ,@('veh_group', 'Aircraft view: Group in view (mission editor name)', '')
    ,@('veh_unit', 'Aircraft view: Unit in view (mission editor name)', '')
    ,@('veh_type', 'Aircraft view: Type of the aircraft in view', '')
    ,@('veh_n', 'Aircraft view: Aircraft in the group in view', '')
    ,@('next_name', 'Aircraft view: Next group (go now: next aircraft)', '')
    ,@('next_n', 'Aircraft view: Aircraft in the next group', '')
    ,@('prev_name', 'Aircraft view: Previous group (go now: previous aircraft)', '')
    ,@('prev_n', 'Aircraft view: Aircraft in the previous group', '')
    ,@('grp_name', 'Aircraft view: Current aircraft group (F11)', '')
    ,@('grp_pos', 'Aircraft view: Current aircraft group: position (2/5)', '')
    ,@('bm_name', 'Bookmarks: Current bookmark', '')
    ,@('bm_pos', 'Bookmarks: Current bookmark: position (2/5)', '')
    ,@('bm_next_name', 'Bookmarks: Next bookmark', '')
    ,@('bm_next_pos', 'Bookmarks: Next bookmark: position (2/5)', '')
    ,@('bm_prev_name', 'Bookmarks: Previous bookmark', '')
    ,@('bm_prev_pos', 'Bookmarks: Previous bookmark: position (2/5)', '')
    ,@('sel_bm_name', 'Bookmarks: Chosen bookmark', '')
    ,@('sel_bm_pos', 'Bookmarks: Chosen bookmark: position [2/5]', '')
    ,@('sel_bm_prev_name', 'Bookmarks: Previous bookmark (what the arrow would choose)', '')
    ,@('sel_bm_prev_pos', 'Bookmarks: Previous bookmark to choose: position', '')
    ,@('sel_bm_next_name', 'Bookmarks: Next bookmark (what the arrow would choose)', '')
    ,@('sel_bm_next_pos', 'Bookmarks: Next bookmark to choose: position', '')
    ,@('rt_name', 'Routes: Chosen route', '')
    ,@('rt_pos', 'Routes: Chosen route: position [1/3]', '')
    ,@('rt_keys', 'Routes: Keyframes of the chosen route', '')
    ,@('rt_len', 'Routes: Duration of the chosen route (without the initial travel)', '')
    ,@('rt_kf', 'Routes: Keyframe the route is at (2/5; "travel" on the way to the first)', '')
    ,@('rt_cur', 'Routes: Current keyframe for editing (3/5)', '')
    ,@('rt_prev_name', 'Routes: Previous route (what the arrow would choose)', '')
    ,@('rt_next_name', 'Routes: Next route (what the arrow would choose)', '')
    ,@('rt_kf_prev', 'Routes: Previous keyframe to choose (2/5)', '')
    ,@('rt_kf_next', 'Routes: Next keyframe to choose (4/5)', '')
    ,@('rt_spd', 'Routes: Speed of the leg to the chosen keyframe (m/s)', '')
    ,@('rt_play', 'Routes: Route playing', 'Off')
    ,@('rt_loop', 'Routes: Loop of the chosen route', 'Off')
    ,@('dof', 'Depth of field: Depth of field', 'Not installed')
    ,@('dof_profile', 'Depth of field: Lens profile', '')
    ,@('dof_f', 'Depth of field: F-number (f/2.8)', '')
    ,@('dof_focus', 'Depth of field: Focused distance', '')
    ,@('dof_src', 'Depth of field: Where the focus comes from', '')
    ,@('dof_follow', 'Depth of field: Follow the target', 'Off')
    ,@('dof_focus_on', 'Depth of field: Focus taken (On) or automatic (Off)', 'Off')
    ,@('dof_phase', 'Depth of field: Focus state', 'Automatic')
    ,@('dof_osd', 'Depth of field: On-screen notice', 'Off')
    ,@('dof_sel', 'Depth of field: Aircraft chosen for the focus', '')
    ,@('dof_sel_dist', 'Depth of field: Distance to the aircraft chosen for the focus', '')
    ,@('dof_tgt', 'Depth of field: Aircraft the focus is taken on', '')
    ,@('dof_sel_prev', 'Depth of field: Previous aircraft for the focus', '')
    ,@('dof_sel_next', 'Depth of field: Next aircraft for the focus', '')
    ,@('dof_f_sel', 'Depth of field: Chosen f-number', '')
    ,@('dof_f_prev', 'Depth of field: F-number one stop wider', '')
    ,@('dof_f_next', 'Depth of field: F-number one stop narrower', '')
    ,@('dof_profile_sel', 'Depth of field: Chosen lens profile', '')
    ,@('dof_profile_prev', 'Depth of field: Previous lens profile', '')
    ,@('dof_profile_next', 'Depth of field: Next lens profile', '')
    ,@('dof_trans', 'Depth of field: Transition time', '')
    ,@('dof_focal', 'Depth of field: Focal length for the current zoom', '')
)
