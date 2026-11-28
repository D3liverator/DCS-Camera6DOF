// Camera6DOF: tablas del plugin de Stream Deck. GENERADO por dev/streamdeck/gen.py: no editar a mano.
window.C6D_TABLAS = {
 "version": 5,
 "uuid": "com.deliverator.camera6dof",
 "actions": {
  "camera": {
   "name": "Camera function",
   "fields": [
    {
     "id": "func",
     "label": "Function",
     "options": [
      [
       "Tracking",
       "track"
      ],
      [
       "Locked tracking",
       "sticky"
      ],
      [
       "Level horizon",
       "level"
      ],
      [
       "Auto zoom",
       "autozoom"
      ],
      [
       "Group framing",
       "group_fit"
      ],
      [
       "Handheld camera",
       "shake"
      ],
      [
       "Alternative translation speed",
       "boost_move"
      ],
      [
       "Alternative turn speed",
       "boost_turn"
      ],
      [
       "Recorder",
       "record"
      ],
      [
       "Aircraft view",
       "chase"
      ],
      [
       "Group orbit",
       "chase_orbit"
      ]
     ]
    },
    {
     "id": "op",
     "label": "When pressed",
     "options": [
      [
       "Toggle",
       "toggle"
      ],
      [
       "Turn on",
       "on"
      ],
      [
       "Turn off",
       "off"
      ],
      [
       "On while held",
       "hold"
      ]
     ]
    },
    {
     "id": "inst",
     "label": "DCS instance",
     "options": [
      [
       "Active instance",
       "cur"
      ],
      [
       "Instance 1",
       "i1"
      ],
      [
       "Instance 2",
       "i2"
      ],
      [
       "Both",
       "both"
      ]
     ]
    }
   ]
  },
  "speed": {
   "name": "Base speed",
   "fields": [
    {
     "id": "func",
     "label": "Speed",
     "options": [
      [
       "Translation +",
       "move_up"
      ],
      [
       "Translation -",
       "move_down"
      ],
      [
       "Turn +",
       "turn_up"
      ],
      [
       "Turn -",
       "turn_down"
      ],
      [
       "Reset",
       "speed_reset"
      ]
     ]
    },
    {
     "id": "inst",
     "label": "DCS instance",
     "options": [
      [
       "Active instance",
       "cur"
      ],
      [
       "Instance 1",
       "i1"
      ],
      [
       "Instance 2",
       "i2"
      ],
      [
       "Both",
       "both"
      ]
     ]
    }
   ]
  },
  "select": {
   "name": "Aircraft view",
   "fields": [
    {
     "id": "func",
     "label": "Function",
     "options": [
      [
       "Choose: next aircraft",
       "sel_ac_next"
      ],
      [
       "Choose: previous aircraft",
       "sel_ac_prev"
      ],
      [
       "Choose: next onboard camera",
       "sel_view_next"
      ],
      [
       "Choose: previous onboard camera",
       "sel_view_prev"
      ],
      [
       "Choose: next bookmark",
       "sel_bm_next"
      ],
      [
       "Choose: previous bookmark",
       "sel_bm_prev"
      ],
      [
       "Take: orbit",
       "take_orbit"
      ],
      [
       "Take: onboard",
       "take_onboard"
      ],
      [
       "Take: free camera",
       "take_free"
      ],
      [
       "Take: free orbit",
       "take_orbit_free"
      ],
      [
       "Take: tracking",
       "take_track"
      ],
      [
       "Take: cockpit",
       "take_cockpit"
      ],
      [
       "Cockpit: leave / return",
       "cockpit_swap"
      ],
      [
       "Go now: next aircraft",
       "aircraft_next"
      ],
      [
       "Go now: previous aircraft",
       "aircraft_prev"
      ],
      [
       "Go now: group leader",
       "chase_leader"
      ],
      [
       "View: aircraft view (F2)",
       "view_f2"
      ],
      [
       "View: onboard (RCtrl+F2)",
       "view_object"
      ],
      [
       "View: free camera (F11)",
       "view_free"
      ],
      [
       "View: free orbit",
       "view_orbit_free"
      ]
     ]
    },
    {
     "id": "inst",
     "label": "DCS instance",
     "options": [
      [
       "Active instance",
       "cur"
      ],
      [
       "Instance 1",
       "i1"
      ],
      [
       "Instance 2",
       "i2"
      ],
      [
       "Both",
       "both"
      ]
     ]
    }
   ]
  },
  "bookmark": {
   "name": "Bookmark",
   "fields": [
    {
     "id": "func",
     "label": "Function",
     "options": [
      [
       "Save",
       "bm_save"
      ],
      [
       "Next",
       "bm_next"
      ],
      [
       "Previous",
       "bm_prev"
      ],
      [
       "Delete",
       "bm_delete"
      ],
      [
       "Go to number",
       "bm_goto"
      ]
     ]
    },
    {
     "id": "num",
     "label": "Number",
     "type": "number",
     "default": "1",
     "only": [
      "bm_goto"
     ]
    },
    {
     "id": "inst",
     "label": "DCS instance",
     "options": [
      [
       "Active instance",
       "cur"
      ],
      [
       "Instance 1",
       "i1"
      ],
      [
       "Instance 2",
       "i2"
      ],
      [
       "Both",
       "both"
      ]
     ]
    }
   ]
  },
  "route": {
   "name": "Route",
   "fields": [
    {
     "id": "func",
     "label": "Function",
     "options": [
      [
       "Add keyframe",
       "rt_add"
      ],
      [
       "Delete last keyframe",
       "rt_del"
      ],
      [
       "New route",
       "rt_new"
      ],
      [
       "Next route",
       "rt_next"
      ],
      [
       "Previous route",
       "rt_prev"
      ],
      [
       "Play",
       "rt_play"
      ],
      [
       "Stop",
       "rt_stop"
      ],
      [
       "Loop (on / off)",
       "rt_loop"
      ],
      [
       "Next keyframe",
       "rt_kf_next"
      ],
      [
       "Previous keyframe",
       "rt_kf_prev"
      ],
      [
       "Replace keyframe",
       "rt_kf_set"
      ],
      [
       "Insert keyframe after",
       "rt_kf_ins"
      ],
      [
       "Delete current keyframe",
       "rt_kf_del"
      ],
      [
       "Play route number",
       "rt_goto"
      ],
      [
       "Go to keyframe number",
       "rt_kf_goto"
      ],
      [
       "Choose: next keyframe",
       "rt_kf_sel_next"
      ],
      [
       "Choose: previous keyframe",
       "rt_kf_sel_prev"
      ],
      [
       "Take: chosen keyframe",
       "rt_kf_take"
      ],
      [
       "Speed: faster (leg to the chosen keyframe)",
       "rt_kf_spd_up"
      ],
      [
       "Speed: slower (leg to the chosen keyframe)",
       "rt_kf_spd_down"
      ]
     ],
     "default": "rt_play"
    },
    {
     "id": "num",
     "label": "Number",
     "type": "number",
     "default": "1",
     "only": [
      "rt_goto",
      "rt_kf_goto"
     ]
    },
    {
     "id": "inst",
     "label": "DCS instance",
     "options": [
      [
       "Active instance",
       "cur"
      ],
      [
       "Instance 1",
       "i1"
      ],
      [
       "Instance 2",
       "i2"
      ],
      [
       "Both",
       "both"
      ]
     ]
    }
   ]
  },
  "routego": {
   "name": "Go to route",
   "fields": [
    {
     "id": "num",
     "label": "Route number",
     "type": "number",
     "default": "1",
     "only": null
    },
    {
     "id": "kf",
     "label": "Keyframe number",
     "type": "number",
     "default": "1",
     "only": null
    },
    {
     "id": "inst",
     "label": "DCS instance",
     "options": [
      [
       "Active instance",
       "cur"
      ],
      [
       "Instance 1",
       "i1"
      ],
      [
       "Instance 2",
       "i2"
      ],
      [
       "Both",
       "both"
      ]
     ]
    }
   ]
  },
  "dof": {
   "name": "Depth of field",
   "fields": [
    {
     "id": "func",
     "label": "Function",
     "options": [
      [
       "On / off",
       "dof_toggle"
      ],
      [
       "Focus: previous aircraft",
       "dof_ac_prev"
      ],
      [
       "Focus: next aircraft",
       "dof_ac_next"
      ],
      [
       "Focus: take",
       "dof_focus_take"
      ],
      [
       "Focus: follow the target (on / off)",
       "dof_follow"
      ],
      [
       "Focus: automatic",
       "dof_auto"
      ],
      [
       "Focus: take / automatic (toggle)",
       "dof_focus_toggle"
      ],
      [
       "Focus: take the point at the centre of the image",
       "dof_point_take"
      ],
      [
       "Aperture: open one stop (lower f)",
       "dof_f_open"
      ],
      [
       "Aperture: close one stop (higher f)",
       "dof_f_close"
      ],
      [
       "Aperture: take",
       "dof_f_take"
      ],
      [
       "Lens: previous profile",
       "dof_profile_prev"
      ],
      [
       "Lens: next profile",
       "dof_profile_next"
      ],
      [
       "Lens: take",
       "dof_profile_take"
      ],
      [
       "Autofocus mode",
       "dof_mode"
      ],
      [
       "On-screen notice (on / off)",
       "dof_osd"
      ]
     ]
    },
    {
     "id": "inst",
     "label": "DCS instance",
     "options": [
      [
       "Active instance",
       "cur"
      ],
      [
       "Instance 1",
       "i1"
      ],
      [
       "Instance 2",
       "i2"
      ],
      [
       "Both",
       "both"
      ]
     ]
    }
   ]
  },
  "dofset": {
   "name": "Depth of field: set a value",
   "fields": [
    {
     "id": "key",
     "label": "Setting",
     "options": [
      [
       "Lens profile (name)",
       "profile"
      ],
      [
       "F-number (0 = wide open)",
       "fnumber"
      ],
      [
       "Strength",
       "strength"
      ],
      [
       "Maximum radius (%)",
       "max_radius"
      ],
      [
       "Bokeh samples",
       "samples"
      ],
      [
       "Sensor width (mm)",
       "sensor_mm"
      ],
      [
       "More bokeh on lights",
       "bokeh_lights"
      ],
      [
       "Transition (s)",
       "transition"
      ],
      [
       "On-screen notice (1 / 0)",
       "osd"
      ],
      [
       "Effect on (1 / 0)",
       "enabled"
      ],
      [
       "Autofocus (0 centre, 1 model nearest the centre, 2 closest model)",
       "focus_mode"
      ],
      [
       "Focus search area",
       "focus_area"
      ],
      [
       "Fixed focus (m; 0 = automatic)",
       "focus_manual"
      ],
      [
       "Focus smoothing (s)",
       "focus_smooth"
      ],
      [
       "Autofocus: hold the lost aircraft (s)",
       "focus_hold"
      ],
      [
       "Autofocus: time to switch aircraft (s)",
       "focus_switch"
      ],
      [
       "Maximum focus (m)",
       "focus_max"
      ],
      [
       "Focus from Camera6DOF (1 / 0)",
       "focus_external"
      ],
      [
       "Vignetting",
       "vignette"
      ],
      [
       "Lateral chromatic aberration",
       "ca_lateral"
      ],
      [
       "Flares",
       "flare"
      ],
      [
       "Flare threshold",
       "flare_threshold"
      ],
      [
       "Focus breathing",
       "breathing"
      ],
      [
       "Debug mode (0-4)",
       "debug"
      ]
     ],
     "default": "fnumber"
    },
    {
     "id": "val",
     "label": "Value",
     "type": "text",
     "default": "2.8"
    },
    {
     "id": "mode",
     "label": "Change",
     "options": [
      [
       "Instant",
       "0"
      ],
      [
       "With transition",
       "1"
      ]
     ]
    },
    {
     "id": "inst",
     "label": "DCS instance",
     "options": [
      [
       "Active instance",
       "cur"
      ],
      [
       "Instance 1",
       "i1"
      ],
      [
       "Instance 2",
       "i2"
      ],
      [
       "Both",
       "both"
      ]
     ]
    }
   ]
  },
  "focusto": {
   "name": "Instances",
   "fields": [
    {
     "id": "func",
     "label": "Switch to",
     "options": [
      [
       "Instance 1",
       "focus1"
      ],
      [
       "Instance 2",
       "focus2"
      ],
      [
       "The other instance",
       "focus_other"
      ],
      [
       "Target only: instance 1",
       "target1"
      ],
      [
       "Target only: instance 2",
       "target2"
      ],
      [
       "Target only: toggle",
       "target_toggle"
      ]
     ]
    }
   ]
  },
  "info": {
   "name": "Status display",
   "fields": [
    {
     "id": "inst",
     "label": "DCS instance",
     "options": [
      [
       "Active instance",
       "cur"
      ],
      [
       "Instance 1",
       "i1"
      ],
      [
       "Instance 2",
       "i2"
      ],
      [
       "Both",
       "both"
      ]
     ]
    }
   ]
  }
 },
 "auto": {
  "track": [
   "AUTO TRACK",
   "tgt_name",
   "track"
  ],
  "sticky": [
   "LOCK",
   "",
   "sticky"
  ],
  "level": [
   "LEVEL",
   "",
   "level"
  ],
  "autozoom": [
   "AUTO ZOOM",
   "",
   "autozoom"
  ],
  "group_fit": [
   "GROUP FRAMING",
   "",
   "group_fit"
  ],
  "shake": [
   "HAND HELD",
   "",
   "shake"
  ],
  "boost_move": [
   "ALT MOVE",
   "speed_move",
   "boost_move"
  ],
  "boost_turn": [
   "ALT TURN",
   "speed_turn",
   "boost_turn"
  ],
  "record": [
   "RECORDER",
   "",
   "rec"
  ],
  "chase": [
   "AIRCRAFT VIEW",
   "veh_group",
   "chase"
  ],
  "chase_orbit": [
   "GROUP MODE",
   "",
   "orbit"
  ],
  "move_up": [
   "MOVE +",
   "speed_move",
   ""
  ],
  "move_down": [
   "MOVE -",
   "speed_move",
   ""
  ],
  "turn_up": [
   "TURN +",
   "speed_turn",
   ""
  ],
  "turn_down": [
   "TURN -",
   "speed_turn",
   ""
  ],
  "speed_reset": [
   "SPEED RESET",
   "",
   ""
  ],
  "sel_ac_next": [
   "AIRCRAFT >",
   "sel_ac_next_name",
   ""
  ],
  "sel_ac_prev": [
   "< AIRCRAFT",
   "sel_ac_prev_name",
   ""
  ],
  "sel_view_next": [
   "ONBOARD >",
   "sel_view_next_name",
   ""
  ],
  "sel_view_prev": [
   "< ONBOARD",
   "sel_view_prev_name",
   ""
  ],
  "sel_bm_next": [
   "BOOKMARK >",
   "sel_bm_next_name",
   ""
  ],
  "sel_bm_prev": [
   "< BOOKMARK",
   "sel_bm_prev_name",
   ""
  ],
  "take_orbit": [
   "ORBIT",
   "sel_ac_name",
   "view_external"
  ],
  "take_onboard": [
   "ONBOARD",
   "sel_view_name",
   "view_object"
  ],
  "take_free": [
   "FREE",
   "sel_bm_name",
   "view_free"
  ],
  "take_orbit_free": [
   "FREE ORBIT",
   "sel_ac_name",
   "view_orbit_free"
  ],
  "take_track": [
   "TAKE TRACK",
   "sel_ac_name",
   "take_track"
  ],
  "take_cockpit": [
   "COCKPIT",
   "",
   "cockpit"
  ],
  "cockpit_swap": [
   "COCKPIT IN / OUT",
   "cockpit",
   "cockpit"
  ],
  "aircraft_next": [
   "GO NEXT",
   "next_name",
   ""
  ],
  "aircraft_prev": [
   "GO PREV",
   "prev_name",
   ""
  ],
  "chase_leader": [
   "LEADER",
   "veh_group",
   ""
  ],
  "view_f2": [
   "F2",
   "",
   "view_external"
  ],
  "view_object": [
   "ONBOARD VIEW",
   "",
   "view_object"
  ],
  "view_free": [
   "F11",
   "",
   "view_free"
  ],
  "view_orbit_free": [
   "FREE ORBIT VIEW",
   "",
   "view_orbit_free"
  ],
  "bm_save": [
   "SAVE BOOKMARK",
   "bm_pos",
   ""
  ],
  "bm_next": [
   "BOOKMARK >",
   "bm_next_name",
   ""
  ],
  "bm_prev": [
   "< BOOKMARK",
   "bm_prev_name",
   ""
  ],
  "bm_delete": [
   "DELETE BOOKMARK",
   "bm_name",
   ""
  ],
  "bm_goto": [
   "BOOKMARK {n}",
   "",
   ""
  ],
  "rt_add": [
   "ADD KEY",
   "rt_keys",
   ""
  ],
  "rt_del": [
   "DELETE LAST KEY",
   "rt_keys",
   ""
  ],
  "rt_new": [
   "NEW ROUTE",
   "",
   ""
  ],
  "rt_next": [
   "ROUTE >",
   "rt_next_name",
   ""
  ],
  "rt_prev": [
   "< ROUTE",
   "rt_prev_name",
   ""
  ],
  "rt_play": [
   "PLAY",
   "rt_name",
   "rt_play"
  ],
  "rt_stop": [
   "STOP",
   "rt_kf",
   ""
  ],
  "rt_loop": [
   "LOOP",
   "",
   "rt_loop"
  ],
  "rt_kf_next": [
   "KEY >",
   "rt_cur",
   ""
  ],
  "rt_kf_prev": [
   "< KEY",
   "rt_cur",
   ""
  ],
  "rt_kf_set": [
   "REPLACE KEY",
   "rt_cur",
   ""
  ],
  "rt_kf_ins": [
   "INSERT KEY",
   "rt_cur",
   ""
  ],
  "rt_kf_del": [
   "DELETE KEY",
   "rt_cur",
   ""
  ],
  "rt_goto": [
   "ROUTE {n}",
   "",
   "rt_play"
  ],
  "rt_kf_goto": [
   "KEY {n}",
   "",
   ""
  ],
  "rt_kf_sel_next": [
   "KEY >",
   "rt_kf_next",
   ""
  ],
  "rt_kf_sel_prev": [
   "< KEY",
   "rt_kf_prev",
   ""
  ],
  "rt_kf_take": [
   "TAKE KEY",
   "rt_cur",
   ""
  ],
  "rt_route_goto": [
   "ROUTE {n} KEY {k}",
   "rt_name",
   ""
  ],
  "rt_kf_spd_up": [
   "FASTER",
   "rt_spd",
   ""
  ],
  "rt_kf_spd_down": [
   "SLOWER",
   "rt_spd",
   ""
  ],
  "dof_toggle": [
   "DOF",
   "dof_profile",
   "dof"
  ],
  "dof_ac_prev": [
   "< FOCUS",
   "dof_sel_prev",
   ""
  ],
  "dof_ac_next": [
   "FOCUS >",
   "dof_sel_next",
   ""
  ],
  "dof_focus_take": [
   "TAKE FOCUS",
   "dof_sel",
   "dof_focus_on"
  ],
  "dof_follow": [
   "FOLLOW",
   "",
   "dof_follow"
  ],
  "dof_auto": [
   "AUTO FOCUS",
   "dof_focus",
   ""
  ],
  "dof_focus_toggle": [
   "FOCUS",
   "dof_sel",
   "dof_focus_on"
  ],
  "dof_point_take": [
   "FOCUS POINT",
   "dof_focus",
   ""
  ],
  "dof_f_open": [
   "APERTURE -",
   "dof_f_prev",
   ""
  ],
  "dof_f_close": [
   "APERTURE +",
   "dof_f_next",
   ""
  ],
  "dof_f_take": [
   "TAKE APERTURE",
   "dof_f_sel",
   ""
  ],
  "dof_profile_prev": [
   "< LENS",
   "dof_profile_prev",
   ""
  ],
  "dof_profile_next": [
   "LENS >",
   "dof_profile_next",
   ""
  ],
  "dof_profile_take": [
   "TAKE LENS",
   "dof_profile_sel",
   ""
  ],
  "dof_mode": [
   "AF MODE",
   "dof_src",
   ""
  ],
  "dof_osd": [
   "NOTICE",
   "",
   "dof_osd"
  ],
  "focus1": [
   "DCS 1",
   "name",
   "target"
  ],
  "focus2": [
   "DCS 2",
   "name",
   "target"
  ],
  "focus_other": [
   "SWITCH DCS",
   "target",
   ""
  ],
  "target1": [
   "TARGET 1",
   "name",
   "target"
  ],
  "target2": [
   "TARGET 2",
   "name",
   "target"
  ],
  "target_toggle": [
   "TARGET",
   "target",
   ""
  ],
  "dof_set": [
   "{key}",
   "",
   ""
  ],
  "info": [
   "",
   "status",
   "status"
  ]
 },
 "states": [
  [
   "status",
   "Status",
   "Status"
  ],
  [
   "name",
   "Status",
   "Saved Games folder"
  ],
  [
   "view",
   "Status",
   "View"
  ],
  [
   "msg",
   "Status",
   "Last on-screen notice"
  ],
  [
   "view_free",
   "Status",
   "Free camera (F11) active"
  ],
  [
   "view_object",
   "Status",
   "Onboard view (RCtrl+F2) active"
  ],
  [
   "view_external",
   "Status",
   "External view (F2...) active"
  ],
  [
   "view_orbit_free",
   "Status",
   "Free orbit active"
  ],
  [
   "track",
   "Camera",
   "Tracking"
  ],
  [
   "sticky",
   "Camera",
   "Locked tracking"
  ],
  [
   "take_track",
   "Camera",
   "Taken tracking"
  ],
  [
   "level",
   "Camera",
   "Level horizon"
  ],
  [
   "autozoom",
   "Camera",
   "Auto zoom"
  ],
  [
   "group_fit",
   "Camera",
   "Group framing"
  ],
  [
   "shake",
   "Camera",
   "Handheld camera"
  ],
  [
   "boost_move",
   "Camera",
   "Alternative translation speed"
  ],
  [
   "boost_turn",
   "Camera",
   "Alternative turn speed"
  ],
  [
   "speed_move",
   "Camera",
   "Translation speed (m/s)"
  ],
  [
   "speed_turn",
   "Camera",
   "Turn speed (deg/s)"
  ],
  [
   "tgt_name",
   "Camera",
   "Tracked group"
  ],
  [
   "tgt_type",
   "Camera",
   "Tracked aircraft type"
  ],
  [
   "tgt_n",
   "Camera",
   "Aircraft in the tracked group"
  ],
  [
   "tgt_dist",
   "Camera",
   "Distance to the target"
  ],
  [
   "tgt_alt",
   "Camera",
   "Target altitude (above sea level)"
  ],
  [
   "tgt_agl",
   "Camera",
   "Target height (above ground)"
  ],
  [
   "tgt_spd",
   "Camera",
   "Target speed"
  ],
  [
   "orbit",
   "Aircraft view",
   "Group orbit"
  ],
  [
   "cockpit",
   "Aircraft view",
   "Cockpit mode"
  ],
  [
   "cam_name",
   "Aircraft view",
   "Aircraft on camera (or the numbers of the group)"
  ],
  [
   "sel_ac_name",
   "Aircraft view",
   "Chosen aircraft"
  ],
  [
   "sel_ac_pos",
   "Aircraft view",
   "Chosen aircraft: position [2/7]"
  ],
  [
   "sel_ac_prev_name",
   "Aircraft view",
   "Previous aircraft (what the arrow would choose)"
  ],
  [
   "sel_ac_prev_pos",
   "Aircraft view",
   "Previous aircraft: position"
  ],
  [
   "sel_ac_next_name",
   "Aircraft view",
   "Next aircraft (what the arrow would choose)"
  ],
  [
   "sel_ac_next_pos",
   "Aircraft view",
   "Next aircraft: position"
  ],
  [
   "sel_view_name",
   "Aircraft view",
   "Chosen onboard camera"
  ],
  [
   "sel_view_pos",
   "Aircraft view",
   "Chosen onboard camera: position [1/4]"
  ],
  [
   "sel_view_prev_name",
   "Aircraft view",
   "Previous onboard camera"
  ],
  [
   "sel_view_prev_pos",
   "Aircraft view",
   "Previous onboard camera: position"
  ],
  [
   "sel_view_next_name",
   "Aircraft view",
   "Next onboard camera"
  ],
  [
   "sel_view_next_pos",
   "Aircraft view",
   "Next onboard camera: position"
  ],
  [
   "veh_group",
   "Aircraft view",
   "Group in view (mission editor name)"
  ],
  [
   "veh_unit",
   "Aircraft view",
   "Unit in view (mission editor name)"
  ],
  [
   "veh_type",
   "Aircraft view",
   "Type of the aircraft in view"
  ],
  [
   "veh_n",
   "Aircraft view",
   "Aircraft in the group in view"
  ],
  [
   "next_name",
   "Aircraft view",
   "Next group (go now: next aircraft)"
  ],
  [
   "next_n",
   "Aircraft view",
   "Aircraft in the next group"
  ],
  [
   "prev_name",
   "Aircraft view",
   "Previous group (go now: previous aircraft)"
  ],
  [
   "prev_n",
   "Aircraft view",
   "Aircraft in the previous group"
  ],
  [
   "grp_name",
   "Aircraft view",
   "Current aircraft group (F11)"
  ],
  [
   "grp_pos",
   "Aircraft view",
   "Current aircraft group: position (2/5)"
  ],
  [
   "bm_name",
   "Bookmarks",
   "Current bookmark"
  ],
  [
   "bm_pos",
   "Bookmarks",
   "Current bookmark: position (2/5)"
  ],
  [
   "bm_next_name",
   "Bookmarks",
   "Next bookmark"
  ],
  [
   "bm_next_pos",
   "Bookmarks",
   "Next bookmark: position (2/5)"
  ],
  [
   "bm_prev_name",
   "Bookmarks",
   "Previous bookmark"
  ],
  [
   "bm_prev_pos",
   "Bookmarks",
   "Previous bookmark: position (2/5)"
  ],
  [
   "sel_bm_name",
   "Bookmarks",
   "Chosen bookmark"
  ],
  [
   "sel_bm_pos",
   "Bookmarks",
   "Chosen bookmark: position [2/5]"
  ],
  [
   "sel_bm_prev_name",
   "Bookmarks",
   "Previous bookmark (what the arrow would choose)"
  ],
  [
   "sel_bm_prev_pos",
   "Bookmarks",
   "Previous bookmark to choose: position"
  ],
  [
   "sel_bm_next_name",
   "Bookmarks",
   "Next bookmark (what the arrow would choose)"
  ],
  [
   "sel_bm_next_pos",
   "Bookmarks",
   "Next bookmark to choose: position"
  ],
  [
   "rt_name",
   "Routes",
   "Chosen route"
  ],
  [
   "rt_pos",
   "Routes",
   "Chosen route: position [1/3]"
  ],
  [
   "rt_keys",
   "Routes",
   "Keyframes of the chosen route"
  ],
  [
   "rt_len",
   "Routes",
   "Duration of the chosen route (without the initial travel)"
  ],
  [
   "rt_kf",
   "Routes",
   "Keyframe the route is at (2/5; \"travel\" on the way to the first)"
  ],
  [
   "rt_cur",
   "Routes",
   "Current keyframe for editing (3/5)"
  ],
  [
   "rt_prev_name",
   "Routes",
   "Previous route (what the arrow would choose)"
  ],
  [
   "rt_next_name",
   "Routes",
   "Next route (what the arrow would choose)"
  ],
  [
   "rt_kf_prev",
   "Routes",
   "Previous keyframe to choose (2/5)"
  ],
  [
   "rt_kf_next",
   "Routes",
   "Next keyframe to choose (4/5)"
  ],
  [
   "rt_spd",
   "Routes",
   "Speed of the leg to the chosen keyframe (m/s)"
  ],
  [
   "rt_play",
   "Routes",
   "Route playing"
  ],
  [
   "rt_loop",
   "Routes",
   "Loop of the chosen route"
  ],
  [
   "dof",
   "Depth of field",
   "Depth of field"
  ],
  [
   "dof_profile",
   "Depth of field",
   "Lens profile"
  ],
  [
   "dof_f",
   "Depth of field",
   "F-number (f/2.8)"
  ],
  [
   "dof_focus",
   "Depth of field",
   "Focused distance"
  ],
  [
   "dof_src",
   "Depth of field",
   "Where the focus comes from"
  ],
  [
   "dof_follow",
   "Depth of field",
   "Follow the target"
  ],
  [
   "dof_focus_on",
   "Depth of field",
   "Focus taken (On) or automatic (Off)"
  ],
  [
   "dof_phase",
   "Depth of field",
   "Focus state"
  ],
  [
   "dof_osd",
   "Depth of field",
   "On-screen notice"
  ],
  [
   "dof_sel",
   "Depth of field",
   "Aircraft chosen for the focus"
  ],
  [
   "dof_sel_dist",
   "Depth of field",
   "Distance to the aircraft chosen for the focus"
  ],
  [
   "dof_tgt",
   "Depth of field",
   "Aircraft the focus is taken on"
  ],
  [
   "dof_sel_prev",
   "Depth of field",
   "Previous aircraft for the focus"
  ],
  [
   "dof_sel_next",
   "Depth of field",
   "Next aircraft for the focus"
  ],
  [
   "dof_f_sel",
   "Depth of field",
   "Chosen f-number"
  ],
  [
   "dof_f_prev",
   "Depth of field",
   "F-number one stop wider"
  ],
  [
   "dof_f_next",
   "Depth of field",
   "F-number one stop narrower"
  ],
  [
   "dof_profile_sel",
   "Depth of field",
   "Chosen lens profile"
  ],
  [
   "dof_profile_prev",
   "Depth of field",
   "Previous lens profile"
  ],
  [
   "dof_profile_next",
   "Depth of field",
   "Next lens profile"
  ],
  [
   "dof_trans",
   "Depth of field",
   "Transition time"
  ],
  [
   "dof_focal",
   "Depth of field",
   "Focal length for the current zoom"
  ],
  [
   "rec",
   "Camera",
   "Recorder"
  ],
  [
   "chase",
   "Aircraft view",
   "Aircraft view"
  ],
  [
   "target",
   "Instances",
   "Target instance"
  ],
  [
   "focus",
   "Instances",
   "Active DCS window"
  ],
  [
   "switcher",
   "Instances",
   "Window switcher"
  ]
 ],
 "statekeys": [
  "status",
  "name",
  "view",
  "msg",
  "view_free",
  "view_object",
  "view_external",
  "view_orbit_free",
  "track",
  "sticky",
  "take_track",
  "level",
  "autozoom",
  "group_fit",
  "shake",
  "boost_move",
  "boost_turn",
  "speed_move",
  "speed_turn",
  "tgt_name",
  "tgt_type",
  "tgt_n",
  "tgt_dist",
  "tgt_alt",
  "tgt_agl",
  "tgt_spd",
  "orbit",
  "cockpit",
  "cam_name",
  "sel_ac_name",
  "sel_ac_pos",
  "sel_ac_prev_name",
  "sel_ac_prev_pos",
  "sel_ac_next_name",
  "sel_ac_next_pos",
  "sel_view_name",
  "sel_view_pos",
  "sel_view_prev_name",
  "sel_view_prev_pos",
  "sel_view_next_name",
  "sel_view_next_pos",
  "veh_group",
  "veh_unit",
  "veh_type",
  "veh_n",
  "next_name",
  "next_n",
  "prev_name",
  "prev_n",
  "grp_name",
  "grp_pos",
  "bm_name",
  "bm_pos",
  "bm_next_name",
  "bm_next_pos",
  "bm_prev_name",
  "bm_prev_pos",
  "sel_bm_name",
  "sel_bm_pos",
  "sel_bm_prev_name",
  "sel_bm_prev_pos",
  "sel_bm_next_name",
  "sel_bm_next_pos",
  "rt_name",
  "rt_pos",
  "rt_keys",
  "rt_len",
  "rt_kf",
  "rt_cur",
  "rt_prev_name",
  "rt_next_name",
  "rt_kf_prev",
  "rt_kf_next",
  "rt_spd",
  "rt_play",
  "rt_loop",
  "dof",
  "dof_profile",
  "dof_f",
  "dof_focus",
  "dof_src",
  "dof_follow",
  "dof_focus_on",
  "dof_phase",
  "dof_osd",
  "dof_sel",
  "dof_sel_dist",
  "dof_tgt",
  "dof_sel_prev",
  "dof_sel_next",
  "dof_f_sel",
  "dof_f_prev",
  "dof_f_next",
  "dof_profile_sel",
  "dof_profile_prev",
  "dof_profile_next",
  "dof_trans",
  "dof_focal"
 ],
 "T_STATUS": {
  "live": "In mission",
  "menu": "No mission",
  "quiet": "Not responding",
  "none": "Disconnected"
 },
 "VIEWNAME": {
  "free": "F11",
  "object": "Onboard",
  "external": "External",
  "orbit_free": "Free orbit",
  "other": "Other",
  "none": "None"
 },
 "T_COCKPIT": {
  "0": "Off",
  "1": "Inside",
  "2": "Outside"
 },
 "T_DOF": {
  "-1": "Not installed",
  "0": "Off",
  "1": "On"
 },
 "T_PHASE": {
  "auto": "Automatic",
  "transicion": "Transition",
  "fijo": "Fixed",
  "siguiendo": "Following"
 },
 "lit": [
  "On",
  "Inside",
  "In mission",
  "Running"
 ],
 "amber": [
  "Outside",
  "Not responding",
  "Transition"
 ],
 "dofkeys": {
  "profile": "Lens profile (name)",
  "fnumber": "F-number (0 = wide open)",
  "strength": "Strength",
  "max_radius": "Maximum radius (%)",
  "samples": "Bokeh samples",
  "sensor_mm": "Sensor width (mm)",
  "bokeh_lights": "More bokeh on lights",
  "transition": "Transition (s)",
  "osd": "On-screen notice (1 / 0)",
  "enabled": "Effect on (1 / 0)",
  "focus_mode": "Autofocus (0 centre, 1 model nearest the centre, 2 closest model)",
  "focus_area": "Focus search area",
  "focus_manual": "Fixed focus (m; 0 = automatic)",
  "focus_smooth": "Focus smoothing (s)",
  "focus_hold": "Autofocus: hold the lost aircraft (s)",
  "focus_switch": "Autofocus: time to switch aircraft (s)",
  "focus_max": "Maximum focus (m)",
  "focus_external": "Focus from Camera6DOF (1 / 0)",
  "vignette": "Vignetting",
  "ca_lateral": "Lateral chromatic aberration",
  "flare": "Flares",
  "flare_threshold": "Flare threshold",
  "breathing": "Focus breathing",
  "debug": "Debug mode (0-4)"
 }
};
