-- Camera6DOF - hook_remote.lua   (entorno GUI de DCS; lo carga Scripts\Hooks\Camera6DOF-hook.lua)
-- Hecho por Deliverator. Se puede redistribuir citando la autoria; no se permite su uso comercial sin contacto previo con el autor.
-- Control remoto (plugin de Touch Portal u otro programa): ordenes y estado por UDP local.
-- H = estado comun del hook y sus modulos (ver Camera6DOF-hook.lua).
return function(H)

---------------------------------------------------------------------------
-- Control remoto (plugin de Touch Portal u otro programa del mismo PC). Solo escucha en 127.0.0.1.
-- Ordenes por UDP a 127.0.0.1:cfg.remote.port, una por datagrama:
--   C6R1 <ms> <funcion> <op>
--   ms  = hora de envio en milisegundos desde 1970 (UTC). Las ordenes con mas de 5 s de diferencia se descartan
--         (asi no se ejecutan ordenes que llegaron mientras DCS estaba en el menu).
--   funcion = boost_move, boost_turn, level, track, sticky, autozoom, group_fit, shake, move_up, move_down, turn_up, turn_down,
--         bm_save, bm_next, bm_prev, bm_delete, view_f2, view_object, view_free, aircraft_next, aircraft_prev,
--         bm_goto (con un numero en lugar de op: 'C6R1 <ms> bm_goto 3' = ir al marcador 3 de la camara libre),
--         instance_switch, speed_reset (velocidades base al valor del archivo), record (grabador: tap/toggle, on, off),
--         chase (vista de avion: tap/toggle, on, off), chase_leader (vista de avion: al lider del grupo),
--         chase_orbit (orbita de grupo: tap/toggle, on, off),
--         v0.12.0 (elegir y tomar): sel_ac_next, sel_ac_prev (avion elegido), sel_view_next, sel_view_prev (camara onboard elegida),
--         sel_bm_next, sel_bm_prev (marcador de F11 elegido), take_orbit, take_onboard, take_free, take_orbit_free (llevar la camara a lo elegido), view_orbit_free (v0.14.0), take_cockpit (modo cabina, v0.17.0), cockpit_swap (modo cabina: salir a onboard / volver a la cabina, v0.22.0),
--         v0.18.0 (recorridos): rt_add (anadir keyframe), rt_del (borrar el ultimo), rt_new (recorrido nuevo), rt_next, rt_prev (elegir recorrido), rt_loop (bucle), rt_play (reproducir; dos veces = corte), rt_stop,
--         v0.19.0: rt_goto N (reproducir el recorrido N, con el numero en lugar de op), rt_kf_next, rt_kf_prev, rt_kf_goto N (ir a un keyframe),
--         v0.45.0: rt_route_goto N K (elegir el recorrido N y llevar la camara a su keyframe K, sin reproducir),
--         rt_kf_set (sustituir el actual por la camara), rt_kf_ins (insertar detras del actual), rt_kf_del (borrar el actual), o ping
--         (pide el estado ya).
--         profundidad de campo (DCS-Depth-of-Field, si esta instalado; hook_dof.lua): dof_toggle, dof_osd (tap / toggle, on, off), dof_mode;
--         foco: dof_ac_next, dof_ac_prev (avion elegido), dof_focus_take (tomar foco), dof_follow (seguir al objetivo: tap / toggle,
--         on, off), dof_auto (enfoque automatico), dof_focus_toggle (tomar / automatico); diafragma: dof_f_open, dof_f_close (elegir), dof_f_take (tomar); lente:
--         dof_profile_next, dof_profile_prev (elegir), dof_profile_take (tomar);
--         'C6R1 <ms> dof_set <0|1> <clave> <valor>' = un ajuste de LensDOF.cfg ('profile' con el nombre; 1 = con transicion).
--   op  = tap (pulsar y soltar; en las funciones de interruptor = alternar), toggle, on, off,
--         down / up (mantener pulsado y soltar). Mientras se mantiene, el remitente repite 'down' (cada 0.5 s);
--         si pasan 1.5 s sin repeticion la funcion se suelta sola (por si el programa se cierra con el boton pulsado).
-- Estado a 127.0.0.1:cfg.remote.notify_port y notify_port2, state_hz veces por segundo y en cuanto algo cambia:
--   C6S1 <puerto de ordenes> inst=<carpeta Saved Games> mission=0/1 view=free|object|external|orbit_free|other|none track=0/1 sticky=0/1
--        level=0/1 boost_move=0/1 boost_turn=0/1 autozoom=0/1 group_fit=0/1 shake=0/1 speed_move=<m/s> speed_turn=<grados/s> ver=<version>
--        rec=0/1 (grabador) chase=0/1 chase_grp=<grupo que sigue la vista de avion>
--        bm=<i>/<n> bm_name=<texto> grp=<i>/<n> grp_name=<texto> msg=<ultimo aviso en pantalla>
--        tgt=<grupo seguido> tgt_type=<tipo> tgt_n=<aviones> tgt_dist=<m> tgt_alt=<m sobre el mar> tgt_agl=<m sobre el suelo> tgt_spd=<m/s>
--        (sin seguimiento: tgt vacio y -1)
--        vmode=free|ext|none veh=<grupo en vista> veh_unit=<unidad> veh_type=<tipo> veh_n=<aviones del grupo>
--        nxt=<grupo siguiente> nxt_n=<aviones> prv=<grupo anterior> prv_n=<aviones>   (nombres del editor de misiones)
--        bmv_n=<marcadores> bmv_cur=<actual, 0 = ninguno> bmv_ni=<siguiente> bmv_next=<nombre> bmv_pi=<anterior> bmv_prev=<nombre>
--        cam=<avion en camara, o los numeros del grupo: 1-2-3-4> sel_ac=<avion elegido> sel_ac_i= sel_ac_n= sel_vw=<camara onboard
--        elegida, 'sin vistas'> sel_vw_i= sel_vw_n= sel_bm=<marcador elegido> sel_bm_i= sel_bm_n=   (v0.12.0)
--        sel_<ac|vw|bm>_pi=<anterior> sel_<..>_prev=<nombre> sel_<..>_ni=<siguiente> sel_<..>_next=<nombre>   (v0.12.1; 0 = ninguno)
--        rt=<recorrido elegido> rt_i= rt_n= rt_keys=<keyframes> rt_play=0/1 rt_loop=0/1 rt_kf=<keyframe por el que va, 0 = viaje inicial> rt_len=<s>   (v0.18.0)
--        rt_cur=<keyframe actual para editar, 0 = ninguno>   (v0.19.0)  rt_prev= rt_next=<recorridos anterior / siguiente> (v0.43.0)
--        rt_spd=<m/s del tramo al keyframe elegido; vacio si no tiene> (v0.44.0)
--        cockpit=0/1/2 (modo cabina: 0 apagado, 1 en la cabina, 2 fuera en la vista onboard)   (v0.22.0)
--        dof=-1/0/1 (profundidad de campo: -1 sin DCS-Depth-of-Field) dof_prof=<perfil de lente> dof_prof_sel=<perfil elegido>
--        dof_f=<numero f> dof_f_sel=<elegido> dof_focus=<m> dof_src=<centro|modelo|externo|fijo> dof_mode=0/1/2 dof_osd=0/1
--        dof_trans=<s> dof_sel=<avion elegido para el foco, Automatico> dof_sel_i= dof_sel_n= dof_sel_dist=<m, -1>
--        dof_phase=auto|transicion|fijo|siguiendo dof_follow=0/1 (seguir al objetivo) dof_tgt=<avion tomado>   (v0.24.0)
--        dof_sel_prev= dof_sel_next= dof_f_prev= dof_f_next= dof_prof_prev= dof_prof_next= (lo que elegirian las flechas)   (v0.26.1)
--        (los textos van codificados: todo lo que no sea letra, numero o - . _ ~ se escribe %XX; i = 0 = ninguno)
---------------------------------------------------------------------------
local REMOTE_FEAT = { boost_move = 'boostMove', boost_turn = 'boostTurn', level = 'level', track = 'track', sticky = 'sticky',
    autozoom = 'autozoom', group_fit = 'groupFit', shake = 'shake', move_up = 'moveUp', move_down = 'moveDown', turn_up = 'turnUp', turn_down = 'turnDown',
    bm_save = 'bmSave', bm_next = 'bmNext', bm_prev = 'bmPrev', bm_delete = 'bmDelete',
    view_f2 = 'vw_f2', view_object = 'vw_object', view_free = 'vw_free', view_orbit_free = 'vw_orbit_free', chase = 'chase',
    aircraft_next = 'vw_next_aircraft', aircraft_prev = 'vw_prev_aircraft', instance_switch = 'instSwitch' }
local LATCH = { boostMove = true, boostTurn = true, level = true, track = true, autozoom = true, groupFit = true, shake = true, sticky = true }   -- funciones con estado on/off
H.RM = { sock = nil, tx = nil, port = nil, failAt = -1e9, warned = false, lastState = nil, stateT = -1e9, mission = false, bad = 0,
    inst = ((H.lfs.writedir():gsub('[\\/]+$', '')):match('([^\\/]+)$') or 'DCS'):gsub('%s', '_') }

local function remoteClose()
    if H.RM.sock then pcall(function() H.RM.sock:close() end) end
    if H.RM.tx then pcall(function() H.RM.tx:close() end) end
    H.RM.sock, H.RM.tx, H.RM.port = nil, nil, nil
end
function H.remoteOpen(now)
    if not H.cfg.remote.enabled then
        if H.RM.sock then remoteClose() end
        local why = H.cfg.remote.why or 'remote.enabled = false'
        if H.RM.offWhy ~= why then H.RM.offWhy = why; H.log('control remoto: desactivado (' .. why .. ')') end
        return false
    end
    if H.RM.sock and H.RM.port == H.cfg.remote.port then return true end
    if now - H.RM.failAt < 10 then return false end
    remoteClose()
    local ok, socket = pcall(require, 'socket')
    local ok2, s = false, nil
    if ok and type(socket) == 'table' then ok2, s = pcall(socket.udp) end
    if not ok2 or not s then
        H.RM.failAt = now
        H.log('control remoto: no se pudo crear el socket UDP: ' .. tostring(ok and s or socket))
        return false
    end
    local okb, eb = s:setsockname('127.0.0.1', H.cfg.remote.port)
    if not okb then
        pcall(function() s:close() end)
        H.RM.failAt = now
        if not H.RM.warned then
            H.RM.warned = true
            H.log(string.format('control remoto: no se pudo abrir 127.0.0.1:%d (%s). Otra instancia de DCS puede estar usando ese puerto: ' ..
                'pon un udp_port distinto en cada una (o remote.port). Se reintenta cada 10 s', H.cfg.remote.port, tostring(eb)))
        end
        return false
    end
    s:settimeout(0)
    -- el estado sale por otro socket: en Windows, enviar a un puerto sin nadie escuchando (plugin cerrado) hace que el
    -- siguiente receivefrom del mismo socket falle con "connection reset" y retrasaria las ordenes
    local okT, tx = pcall(socket.udp)
    H.RM.sock, H.RM.tx, H.RM.port, H.RM.warned, H.RM.lastState = s, okT and tx or nil, H.cfg.remote.port, false, nil
    H.log(string.format('control remoto: escuchando ordenes en 127.0.0.1:%d; estado a 127.0.0.1:%d y %d (instancia %s)',
        H.RM.port, H.cfg.remote.notify_port, H.cfg.remote.notify_port2, H.RM.inst))
    return true
end
-- descarta las ordenes acumuladas mientras no se leia el puerto (menu de DCS, carga de mision)
function H.remoteDrain()
    if not H.RM.sock then return end
    for _ = 1, 500 do
        local ok, d = pcall(H.RM.sock.receivefrom, H.RM.sock)
        if not ok or not d then break end
    end
end

local function latched(f)
    if not f then return false end
    if f.toggle then return f.on end
    return f.held
end

-- Cambios de vista y saltos (vistas, avion siguiente / anterior, ir a marcador N): si llegan varios casi a la vez (ordenes que se
-- acumularon en el puerto o pulsaciones repetidas), se ejecuta solo el primero. Seguidos se pisarian a mitad del cambio de vista.
local VIEWCMD = { view_f2 = true, view_object = true, view_free = true, view_orbit_free = true, aircraft_next = true, aircraft_prev = true, bm_goto = true,
    take_orbit = true, take_onboard = true, take_free = true, take_orbit_free = true }
-- v0.12.0: elegir y tomar (los decide el motor, control.lua)
local SELCMD = { sel_ac_next = true, sel_ac_prev = true, sel_view_next = true, sel_view_prev = true, sel_bm_next = true, sel_bm_prev = true,
    take_orbit = true, take_onboard = true, take_free = true, take_orbit_free = true, take_track = true }
-- v0.18.0: recorridos (no cuentan como cambio de vista: sin la pausa de 0,35 s entre ordenes)
local RTCMD = { rt_add = true, rt_del = true, rt_new = true, rt_next = true, rt_prev = true, rt_loop = true, rt_play = true, rt_stop = true,
    rt_kf_next = true, rt_kf_prev = true, rt_kf_set = true, rt_kf_ins = true, rt_kf_del = true,
    rt_kf_sel_next = true, rt_kf_sel_prev = true, rt_kf_take = true, rt_kf_spd_up = true, rt_kf_spd_down = true }   -- v0.43.0: elegir keyframe y tomarlo   -- v0.19.0: editar keyframes
local VIEW_GAP = 0.35
local function viewBurst(name, now)
    if not VIEWCMD[name] then return false end
    -- v0.9.6: en F11, el boton de F11 (apaga la vista de avion) e ir a marcador N (viaje) no cambian de vista: no bloquean la
    -- orden siguiente ni los bloquea la anterior (un boton de Touch Portal con "F11" + "ir a marcador N" seguidos hace las dos)
    if (name == 'view_free' or name == 'bm_goto' or name == 'take_free') and H.curLayer == 'CameraFree' then return false end
    -- v0.13.0: el mismo boton de tomar dos veces seguidas es el corte (dos pulsaciones en menos de 1 s, control.lua): no se bloquea
    if name:sub(1, 5) == 'take_' and H.RM.viewN == name then H.RM.viewT = now; return false end
    -- v0.41.2: lo mismo con ir a marcador N (fuera de F11 la segunda llega mientras se entra en F11: salta igual, sin viaje)
    if name == 'bm_goto' and H.RM.viewN == name then H.RM.viewT = now; return false end
    H.RM.viewN = name
    if now - (H.RM.viewT or -1e9) < VIEW_GAP then
        H.RM.burst = (H.RM.burst or 0) + 1
        if H.RM.burst <= 10 then H.log(string.format('control remoto: orden %s ignorada (llego %.2f s despues de otro cambio de vista)', name, now - H.RM.viewT)) end
        return true
    end
    H.RM.viewT = now
    return false
end

local function remoteCmd(data, now)
    do  -- 'bm_goto N': ir directamente al marcador N
        local msG, nG = data:match('^C6R1%s+(%d+)%s+bm_goto%s+(%d+)')
        if msG then
            local ageG = os.time() - tonumber(msG) / 1000
            if ageG > 5 or ageG < -5 then
                if H.RM.bad < 5 then H.RM.bad = H.RM.bad + 1; H.log(string.format('control remoto: orden bm_goto %s descartada (enviada hace %.1f s)', nG, ageG)) end
                return
            end
            H.RM.lastState = nil
            if viewBurst('bm_goto', now) then return end
            H.bookmarkGoto(nG)
            return
        end
    end
    do  -- v0.45.0: 'rt_route_goto N K' (elegir el recorrido N y llevar la camara a su keyframe K; despues se reproduce con Play)
        local msS, nS, kS = data:match('^C6R1%s+(%d+)%s+rt_route_goto%s+(%d+)%s+(%d+)')
        if msS then
            local ageS = os.time() - tonumber(msS) / 1000
            if ageS > 5 or ageS < -5 then
                if H.RM.bad < 5 then H.RM.bad = H.RM.bad + 1; H.log(string.format('control remoto: orden rt_route_goto %s %s descartada (enviada hace %.1f s)', nS, kS, ageS)) end
                return
            end
            H.RM.lastState = nil
            H.log(string.format('boton remoto: rt_route_goto %s %s', nS, kS))
            H.sendBtn('rt_route_goto', nS .. ',' .. kS)
            return
        end
    end
    do  -- v0.19.0: 'rt_goto N' (reproducir el recorrido N) y 'rt_kf_goto N' (ir al keyframe N del recorrido elegido)
        local msR, nameR, nR = data:match('^C6R1%s+(%d+)%s+(rt_[%w_]*goto)%s+(%d+)')
        if msR and (nameR == 'rt_goto' or nameR == 'rt_kf_goto') then
            local ageR = os.time() - tonumber(msR) / 1000
            if ageR > 5 or ageR < -5 then
                if H.RM.bad < 5 then H.RM.bad = H.RM.bad + 1; H.log(string.format('control remoto: orden %s %s descartada (enviada hace %.1f s)', nameR, nR, ageR)) end
                return
            end
            H.RM.lastState = nil
            H.log(string.format('boton remoto: %s %s', nameR, nR))
            H.sendBtn(nameR, nR)
            return
        end
    end
    do  -- v0.24.0: 'dof_set <0|1> <clave> <valor>' (ajuste de DCS-Depth-of-Field; 1 = con transicion; el valor puede llevar espacios)
        local msD, trD, keyD, valD = data:match('^C6R1%s+(%d+)%s+dof_set%s+([01])%s+([%w_]+)%s+(.-)%s*$')
        if msD then
            local ageD = os.time() - tonumber(msD) / 1000
            if ageD > 5 or ageD < -5 then
                if H.RM.bad < 5 then H.RM.bad = H.RM.bad + 1; H.log(string.format('control remoto: orden dof_set %s descartada (enviada hace %.1f s)', keyD, ageD)) end
                return
            end
            H.RM.lastState = nil
            if H.dofSet then H.dofSet(trD, keyD, valD) end
            return
        end
    end
    local ms, name, op = data:match('^C6R1%s+(%d+)%s+([%w_]+)%s+(%a+)')
    if not ms then
        if H.RM.bad < 5 then H.RM.bad = H.RM.bad + 1; H.log('control remoto: mensaje no valido: ' .. data:sub(1, 80)) end
        return
    end
    local age = os.time() - tonumber(ms) / 1000
    if age > 5 or age < -5 then
        if H.RM.bad < 5 then H.RM.bad = H.RM.bad + 1; H.log(string.format('control remoto: orden %s %s descartada (enviada hace %.1f s)', name, op, age)) end
        return
    end
    H.RM.lastState = nil                                  -- tras cualquier orden se manda el estado en el siguiente ciclo
    if name == 'ping' then return end
    if name == 'record' then
        -- grabador (en el motor): tap / toggle alterna, on / off
        local o = (op == 'on' or op == 'off') and op or 'toggle'
        if op ~= 'up' then
            local okS, res = H.toExport(string.format('return Camera6DOF_Rec(%q)', o))
            H.log('boton remoto: grabador (' .. o .. ')' .. (okS and '' or (' NO ENVIADO: ' .. tostring(res))))
        end
        return
    end
    if name == 'chase_leader' then
        -- vista de avion: pasar al lider del grupo que se sigue
        H.log('boton remoto: vista de avion, lider del grupo')
        H.sendBtn('leader')
        return
    end
    if name == 'chase_orbit' then
        -- orbita de grupo (v0.11.5): la persecucion orbita el centro del grupo; tap / toggle alterna, on / off
        if op == 'up' then return end
        local o = (op == 'on' or op == 'off') and op or 'toggle'
        H.log('boton remoto: orbita de grupo (' .. o .. ')')
        H.sendBtn('chase_orbit', o)
        return
    end
    if name == 'chase' and op ~= 'down' and op ~= 'up' then
        -- vista de avion (la lleva el motor, v0.11.0): tap / toggle alterna, on / off (down / up: como un boton, mas abajo)
        local o = (op == 'on' or op == 'off') and op or 'toggle'
        H.log('boton remoto: vista de avion (' .. o .. ')')
        H.sendBtn('chase', o)
        return
    end
    if name == 'take_cockpit' then
        -- modo cabina (v0.17.0, hook_cabina.lua): alterna
        if op == 'up' or op == 'off' then return end
        H.log('boton remoto: modo cabina')
        if H.cockpitTake then H.cockpitTake() end
        return
    end
    if name == 'cockpit_swap' then
        -- modo cabina (v0.22.0): salir a la vista onboard / volver a la cabina sin empujar contra un tope
        if op == 'up' or op == 'off' then return end
        H.log('boton remoto: modo cabina, salir / volver')
        if H.cockpitSwap then H.cockpitSwap() end
        return
    end
    if RTCMD[name] then
        if op == 'up' or op == 'off' then return end
        H.log('boton remoto: ' .. name)
        H.sendBtn(name)
        return
    end
    if SELCMD[name] then
        if op == 'up' or op == 'off' then return end
        if viewBurst(name, now) then return end
        H.log('boton remoto: ' .. name)
        H.sendBtn(name)
        return
    end
    if H.DOF_CMDS and H.DOF_CMDS[name] then
        H.dofCmd(name, op)
        return
    end
    if name == 'speed_reset' then
        H.ADJ.move, H.ADJ.turn = 1, 1
        H.log('boton remoto: velocidades base restablecidas')
        H.overlay(string.format('Velocidades: %.1f m/s, %.1f grados/s', H.cfg.speed.move, H.cfg.speed.turn), 1.5, true)
        return
    end
    local f = H.FEATS[REMOTE_FEAT[name] or '']
    if not f then
        if H.RM.bad < 5 then H.RM.bad = H.RM.bad + 1; H.log('control remoto: funcion desconocida o no disponible: ' .. name) end
        return
    end
    local who = 'remoto'
    if op ~= 'up' and op ~= 'off' and viewBurst(name, now) then return end
    if op == 'down' then
        if not f.rHeld then H.featPress(f, true, who) end   -- las repeticiones de 'down' solo renuevan el plazo
        f.rHeld, f.rT = true, now
        return
    elseif op == 'up' then
        if f.rHeld then f.rHeld = false; H.featPress(f, false, who) end
        return
    end
    if op == 'tap' then op = LATCH[f.name] and 'toggle' or 'pulse' end
    if not LATCH[f.name] then
        if op ~= 'off' then H.featPress(f, true, who); H.featPress(f, false, who) end   -- funciones de un solo pulso
        return
    end
    if op ~= 'toggle' and op ~= 'on' and op ~= 'off' then
        if H.RM.bad < 5 then H.RM.bad = H.RM.bad + 1; H.log('control remoto: operacion desconocida: ' .. op) end
        return
    end
    local cur = latched(f)
    local want = (op == 'on') or (op == 'toggle' and not cur)
    f.rHeld = false
    if want ~= cur then
        if f.toggle then f.on = want else f.held = want end
        H.log(string.format('boton %s: %s -> %s', who, H.FEAT_LABEL[f.name], want and 'ACTIVADO' or 'desactivado'))
    end
end

-- v0.34.0: tomar seguimiento. El motor decide (control.lua, take_track) y avisa con 'trk 1|0': aqui se encienden o apagan a la vez
-- el seguimiento y el seguimiento fijo. H.TAKE = hay un seguimiento tomado (estado take_track); se acaba al apagar cualquiera de los
-- dos por otro lado (H.takeWatch, cada fotograma): si se apaga el seguimiento, el fijo se apaga con el.
local function featSet(name, want, why)
    local f = H.FEATS[name]
    if not f then return false end
    if latched(f) ~= want then
        if f.toggle then f.on = want else f.held = want end
        f.rHeld = false
        H.log(string.format('%s: %s -> %s (%s)', why and 'vista de avion' or 'boton remoto', H.FEAT_LABEL[f.name], want and 'ACTIVADO' or 'desactivado', why or 'tomar seguimiento'))
    end
    return true
end
-- v0.39.1: al entrar en una vista de avion (onboard, orbita, orbita libre) se apaga el seguimiento (y, si era un seguimiento
-- tomado, el fijo con el). Lo llama el hook al llegar el aviso 'ch' del motor; despues se pueden volver a encender con sus botones
function H.trackOffForView(mode)
    local why = 'al entrar en ' .. (mode == 'onboard' and 'onboard' or (mode == 'ofree' and 'orbita libre' or 'orbita'))
    featSet('track', false, why)          -- (si era un seguimiento tomado, H.takeWatch apaga el fijo con el)
    if H.RM then H.RM.lastState = nil end
end
function H.takeTrack(on)
    if not (featSet('track', on) and featSet('sticky', on)) then
        H.log('tomar seguimiento: faltan las funciones de seguimiento (control remoto apagado)')
        return
    end
    H.TAKE = on and true or false
    if H.RM then H.RM.lastState = nil end
end
function H.takeWatch()
    if not H.TAKE then return end
    local tr, st = latched(H.FEATS.track), latched(H.FEATS.sticky)
    if tr and st then return end
    H.TAKE = false
    if not tr and st then featSet('sticky', false) end
    if H.RM then H.RM.lastState = nil end
end

-- vista para el plugin: en F11, la vista de avion cuenta como la vista de su boton (persecucion = 'external', el de F2;
-- onboard = 'object', el de Ctrl der.+F2) para que esos botones se iluminen; fuera de F11 (vistas de DCS), 'none'
local function remoteView()
    if H.curLayer ~= 'CameraFree' then return 'none' end
    -- vista de avion: onboard = object, orbita libre = orbit_free (v0.14.1), persecucion = external
    if H.CHASE and H.CHASE.on then return H.CHASE.mode == 'onboard' and 'object' or (H.CHASE.mode == 'ofree' and 'orbit_free' or 'external') end
    return 'free'
end
-- datos que Export publica por el canal dos veces por segundo; si dejan de llegar (mas de 3 s), se dan por vacios
local function linkLine(kind, now) if H.RM.mission and H.LK.last[kind] and now - (H.LK.lastT[kind] or -1e9) < 3 then return H.LK.last[kind] end return nil end
-- objetivo del seguimiento ('tgt'): se lee como mucho cada 0.5 s
local TGT = { t = -1e9, s = '' }
local function tgtRead(now, enc)
    if now - TGT.t < 0.5 then return TGT.s end
    TGT.t = now
    local line = linkLine('tgt', now)
    local g, ty, n, d, alt, agl, spd = (line or ''):match('^([^\t]*)\t([^\t]*)\t(%d+)\t([%-%d%.]+)\t([%-%d%.]+)\t([%-%d%.]+)\t([%-%d%.]+)')
    if g then
        TGT.s = string.format(' tgt=%s tgt_type=%s tgt_n=%s tgt_dist=%s tgt_alt=%s tgt_agl=%s tgt_spd=%s', enc(g), enc(ty), n, d, alt, agl, spd)
    else
        TGT.s = ' tgt= tgt_type= tgt_n=0 tgt_dist=-1 tgt_alt=-1 tgt_agl=-1 tgt_spd=-1'
    end
    return TGT.s
end
-- aeronave / grupo en vista y siguiente / anterior ('view'): se lee como mucho cada 0.5 s
local VINFO = { t = -1e9, s = '' }
local function viewRead(now, enc)
    if now - VINFO.t < 0.5 then return VINFO.s end
    VINFO.t = now
    local line = linkLine('view', now)
    local m, g, u, ty, n, nx, nxn, pv, pvn, rest = (line or ''):match('^(%a+)\t([^\t]*)\t([^\t]*)\t([^\t]*)\t(%d+)\t([^\t]*)\t(%d+)\t([^\t]*)\t(%d+)(.*)$')
    if m then
        -- marcadores: total, actual, siguiente (indice y nombre) y anterior (indice y nombre)
        local bn, bc, bni, bnx, bpi, bpv = (rest or ''):match('^\t(%d+)\t(%d+)\t(%d+)\t([^\t]*)\t(%d+)\t([^\t\r\n]*)')
        VINFO.s = string.format(' vmode=%s veh=%s veh_unit=%s veh_type=%s veh_n=%s nxt=%s nxt_n=%s prv=%s prv_n=%s bmv_n=%s bmv_cur=%s bmv_ni=%s bmv_next=%s bmv_pi=%s bmv_prev=%s',
            m, enc(g), enc(u), enc(ty), n, enc(nx), nxn, enc(pv), pvn, bn or 0, bc or 0, bni or 0, enc(bnx or ''), bpi or 0, enc(bpv or ''))
    else
        VINFO.s = ' vmode=none veh= veh_unit= veh_type= veh_n=0 nxt= nxt_n=0 prv= prv_n=0 bmv_n=0 bmv_cur=0 bmv_ni=0 bmv_next= bmv_pi=0 bmv_prev='
    end
    return VINFO.s
end
-- eleccion y lo que esta en camara ('sel', v0.12.0)
local SELI = { t = -1e9, s = '' }
local function selRead(now, enc)
    if now - SELI.t < 0.25 then return SELI.s end
    SELI.t = now
    local line = linkLine('sel', now)
    local cam, ac, ai, an, vw, vi, vn, bmn, bi, bn = (line or ''):match('^([^\t]*)\t([^\t]*)\t(%d+)\t(%d+)\t([^\t]*)\t(%d+)\t(%d+)\t([^\t]*)\t(%d+)\t(%d+)')
    if cam then
        SELI.s = string.format(' cam=%s sel_ac=%s sel_ac_i=%s sel_ac_n=%s sel_vw=%s sel_vw_i=%s sel_vw_n=%s sel_bm=%s sel_bm_i=%s sel_bm_n=%s',
            enc(cam), enc(ac), ai, an, enc(H.tr(vw)), vi, vn, enc(bmn), bi, bn)
        -- v0.12.1: anterior y siguiente de cada lista (lo que elegirian las flechas)
        local rest = line:match('^[^\t]*\t[^\t]*\t%d+\t%d+\t[^\t]*\t%d+\t%d+\t[^\t]*\t%d+\t%d+(.*)$') or ''
        local f = {}
        for x in (rest .. '\t'):gmatch('\t([^\t]*)') do f[#f + 1] = x end
        for k, key in ipairs({ 'ac', 'vw', 'bm' }) do
            local b = (k - 1) * 4
            SELI.s = SELI.s .. string.format(' sel_%s_pi=%s sel_%s_prev=%s sel_%s_ni=%s sel_%s_next=%s', key, tonumber(f[b + 1]) or 0, key, enc(f[b + 2] or ''),
                key, tonumber(f[b + 3]) or 0, key, enc(f[b + 4] or ''))
        end
    else
        SELI.s = ' cam= sel_ac= sel_ac_i=0 sel_ac_n=0 sel_vw= sel_vw_i=0 sel_vw_n=0 sel_bm= sel_bm_i=0 sel_bm_n=0' ..
            ' sel_ac_pi=0 sel_ac_prev= sel_ac_ni=0 sel_ac_next= sel_vw_pi=0 sel_vw_prev= sel_vw_ni=0 sel_vw_next= sel_bm_pi=0 sel_bm_prev= sel_bm_ni=0 sel_bm_next='
    end
    return SELI.s
end
-- recorridos ('rt', v0.18.0)
local RTI = { t = -1e9, s = '' }
local function rtRead(now, enc)
    if now - RTI.t < 0.25 then return RTI.s end
    RTI.t = now
    local line = linkLine('rt', now)
    local nm, i, n, k, pl, lp, kf, len, cur = (line or ''):match('^([^\t]*)\t(%d+)\t(%d+)\t(%d+)\t(%d)\t(%d)\t(%d+)\t([%d%.]+)\t?(%d*)')
    local pn, nn = (line or ''):match('^[^\t]*\t%d+\t%d+\t%d+\t%d\t%d\t%d+\t[%d%.]+\t%d*\t([^\t]*)\t([^\t]*)')   -- v0.43.0
    local spd = (line or ''):match('^[^\t]*\t%d+\t%d+\t%d+\t%d\t%d\t%d+\t[%d%.]+\t%d*\t[^\t]*\t[^\t]*\t([%d%.]*)')   -- v0.44.0
    if nm then
        RTI.s = string.format(' rt=%s rt_i=%s rt_n=%s rt_keys=%s rt_play=%s rt_loop=%s rt_kf=%s rt_len=%s rt_cur=%s rt_prev=%s rt_next=%s rt_spd=%s', enc(nm), i, n, k, pl, lp, kf, len,
            (cur ~= '' and cur) or 0, enc(pn or ''), enc(nn or ''), spd or '')
    else
        RTI.s = ' rt= rt_i=0 rt_n=0 rt_keys=0 rt_play=0 rt_loop=0 rt_kf=0 rt_len=0 rt_cur=0 rt_prev= rt_next= rt_spd='
    end
    return RTI.s
end
-- El estado y los avisos van a dos puertos: notify_port (plugin de Touch Portal) y notify_port2 (plugin de Stream Deck), para que
-- los dos puedan estar en marcha a la vez (un puerto UDP solo lo puede escuchar un programa)
local function notifySend(msg)
    local r = H.cfg.remote
    pcall(function() return H.RM.tx:sendto(msg, '127.0.0.1', r.notify_port) end)
    if r.notify_port2 ~= r.notify_port and r.notify_port2 ~= H.RM.port then
        pcall(function() return H.RM.tx:sendto(msg, '127.0.0.1', r.notify_port2) end)
    end
end

function H.remoteState(now, force)
    if not H.RM.tx then return end
    local function b(name) return latched(H.FEATS[name]) and 1 or 0 end
    local function enc(s) return (tostring(s or ''):sub(1, 120):gsub('[^%w%-%._~]', function(c) return string.format('%%%02X', c:byte()) end)) end
    local st = string.format('inst=%s mission=%d view=%s track=%d sticky=%d level=%d boost_move=%d boost_turn=%d autozoom=%d group_fit=%d shake=%d speed_move=%.1f speed_turn=%.1f ver=%s' ..
        ' rec=%d chase=%d orbit=%d chase_grp=%s bm=%d/%d bm_name=%s grp=%d/%d grp_name=%s take_track=%d msg=%s',
        H.RM.inst, H.RM.mission and 1 or 0, remoteView(), b('track'), b('sticky'), b('level'), b('boostMove'), b('boostTurn'),
        H.cfg.autozoom.auto and 1 or b('autozoom'), H.cfg.group_fit.auto and 1 or b('groupFit'), b('shake'), H.cfg.speed.move * H.ADJ.move, H.cfg.speed.turn * H.ADJ.turn, H.S.VERSION,
        (H.REC and H.REC.on) and 1 or 0, (H.CHASE and H.CHASE.on) and 1 or 0, (H.GRPMODE and not (H.CHASE and H.CHASE.on and H.CHASE.mode == 'onboard')) and 1 or 0, enc(H.CHASE and H.CHASE.on and H.CHASE.group or ''), H.NOTE.bm_i, H.NOTE.bm_n, enc(H.NOTE.bm_name), H.NOTE.grp_i, H.NOTE.grp_n, enc(H.NOTE.grp_name), H.TAKE and 1 or 0, enc(H.NOTE.msg)) .. tgtRead(now, enc) .. viewRead(now, enc) .. selRead(now, enc) .. rtRead(now, enc) .. ' cockpit=' .. (H.cockpitState and H.cockpitState() or 0) .. (H.dofState and H.dofState(now, enc) or '')
    if not force and st == H.RM.lastState and now - H.RM.stateT < 1 / H.cfg.remote.state_hz then return end
    H.RM.lastState, H.RM.stateT = st, now
    notifySend('C6S1 ' .. H.RM.port .. ' ' .. st)
end

-- v0.31.0: aviso en el acto al plugin (sin esperar al estado): C6E1 <puerto de ordenes> <tipo> <datos...>. Hoy solo
-- tpbtn <1-8> <1 pulsado | 0 soltado> (botones del mando para Touch Portal). Sin control remoto no hay a quien avisar.
function H.remoteEvent(kind, a, b)
    if not (H.RM.tx and H.RM.port) then
        if not H.RM.evWarned then H.RM.evWarned = true; H.log('boton para Touch Portal: el control remoto no esta abierto (remote.enabled), no se avisa al plugin') end
        return
    end
    local msg = string.format('C6E1 %d %s %s %s', H.RM.port, tostring(kind), tostring(a), tostring(b))
    notifySend(msg)
end

function H.remoteTick(now)
    if not H.remoteOpen(now) then return end
    for _ = 1, 32 do
        local ok, data, err = pcall(H.RM.sock.receivefrom, H.RM.sock)
        if not ok or (not data and err == 'timeout') then break end
        if data then remoteCmd(data, now) end
    end
    for _, f in pairs(H.FEATS) do                          -- 'down' sin repeticion: se suelta
        if f.rHeld and now - f.rT > 1.5 then
            f.rHeld = false
            H.featPress(f, false, 'remoto (sin repeticion de down: se suelta)')
        end
    end
    H.remoteState(now)
end

end
