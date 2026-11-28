-- Camera6DOF - control.lua   (motor del mod)
-- Hecho por Deliverator. Se puede redistribuir citando la autoria; no se permite su uso comercial sin contacto previo con el autor.
-- Botones (paso 4 del plan, desde v0.11.0): el hook solo dice que boton se ha pulsado (Camera6DOF_Btn); aqui se decide que hace
-- segun la vista: entrar en F11, encender o apagar la vista de avion (persecucion / onboard), marcadores de F11 o del avion, salto
-- de grupo o avion siguiente, ir a marcador N. Lo que pide entrar en F11 queda pendiente hasta que el hook avisa de la capa
-- CameraFree ('enter'), como mucho 3 s.
--   Camera6DOF_Btn(nombre, arg, fov, mapa, codigoF11)
--     nombre = view_f2 | view_object | view_free | next_aircraft | prev_aircraft | leader | chase (arg on|off|toggle)
--              | chase_orbit (arg on|off|toggle)
--              | bm_save | bm_next | bm_prev | bm_delete | bm_goto (arg = numero)
--              | v0.12.0 (Touch Portal y botones: elegir y tomar): sel_ac_next | sel_ac_prev (avion elegido) | sel_view_next |
--              sel_view_prev (camara onboard elegida del tipo de ese avion) | sel_bm_next | sel_bm_prev (marcador de F11 elegido) |
--              take_orbit (persecucion del avion elegido) | take_onboard (onboard del avion elegido en la camara elegida) |
--              take_free (al marcador elegido; con el seguimiento, el objetivo es el avion elegido)
--              | v0.14.0: take_orbit_free (orbita libre del avion elegido) | view_orbit_free (orbita libre del avion que se mira)
--              | v0.18.0 (recorridos, route.lua): rt_add | rt_del | rt_new | rt_next | rt_prev | rt_loop | rt_play | rt_stop
--              | v0.19.0: rt_goto (arg = numero de recorrido) | rt_kf_next | rt_kf_prev | rt_kf_goto (arg = numero) | rt_kf_set |
--              rt_kf_ins | rt_kf_del | v0.43.0: rt_kf_sel_next | rt_kf_sel_prev (elegir keyframe) | rt_kf_take (ir al elegido)
--              | v0.44.0: rt_kf_spd_up | rt_kf_spd_down (velocidad del tramo al keyframe elegido)
--              | v0.45.0: rt_route_goto (arg = 'N,K': elegir el recorrido N y llevar la camara a su keyframe K)
--              | v0.21.0: cockpit_out (arg = 'id,px,py,pz,Fx,Fy,Fz,Ux,Uy,Uz': del modo cabina a onboard con la camara en esa pose)
--     fov = FOV actual (lo lee el hook); mapa = mapa de la mision; codigoF11 = comando de DCS para entrar en F11 (lo resuelve el hook)
return function(C)
local V = C.views
local K = { pend = nil, freeCode = nil, map = nil, fov = nil, logs = 0 }

local function log(msg) if K.logs < 300 then K.logs = K.logs + 1; C.log('botones: ' .. msg) end end
local function inFree() return V.layer == 'free' end
local function CH() return C.chase end
local function chaseOn() return CH() ~= nil and CH().active() end
local function notify(text) if C.notifyText then pcall(C.notifyText, text) end end

-- entra en la camara libre (comando de DCS que resolvio el hook); what = que hacer al llegar ({ chase = true } / { go = n })
local function enterFree(what, why)
    local code = tonumber(K.freeCode)
    if not code or code <= 0 then notify('Camera6DOF: no se encontro el comando de DCS para entrar en F11 (mira Logs\\Camera6DOF_Commands.log)'); return false end
    if type(LoSetCommand) == 'function' then pcall(LoSetCommand, code) end
    K.pend = what and { what = what, t0 = C.now() } or nil
    log('se entra en F11 (' .. tostring(why) .. ', comando ' .. code .. ')')
    return true
end

local function bm(action, kind, n, dur)
    if not C.BM then return end
    local d = dur
    if d == nil then d = C.cfg.bookmarks.duration end
    local ok, err = pcall(C.BM.command, action, kind, K.map or '', K.fov or 0, d, n or 0)
    if not ok then C.noteError('marcadores: ' .. tostring(err)) end
end
local function chaseCmd(op)
    if not CH() then return end
    local ok, err = pcall(CH().command, op, C.now())
    if not ok then C.noteError('vista de avion: ' .. tostring(err)) end
end
local function chaseStart()
    if not CH() then return end
    local ok, err = pcall(CH().start, C.now())
    if not ok then C.noteError('vista de avion: ' .. tostring(err)) end
end

local ACT = {}
-- boton F2 = vista de avion en persecucion; boton de la vista de objeto = onboard. Fuera de F11 se entra antes (la vista de avion
-- empieza en el avion que se mira o el ultimo elegido)
local function viewChase(mode)
    chaseCmd(mode == 'onboard' and 'mode_onboard' or (mode == 'ofree' and 'mode_ofree' or 'mode_chase'))
    if inFree() then
        if not chaseOn() then chaseStart() end
    else
        enterFree({ chase = true }, 'vista de avion ' .. mode)
    end
end
ACT.view_f2 = function() viewChase('chase') end
ACT.view_object = function() viewChase('onboard') end
ACT.view_orbit_free = function() viewChase('ofree') end
-- boton F11: en F11 apaga la vista de avion; fuera, entra en F11
ACT.view_free = function()
    if inFree() then
        if chaseOn() then CH().stop('boton de F11') end
    else
        enterFree(nil, 'boton de F11')
    end
end
-- avion siguiente / anterior: en F11, salto de grupo (o, con la vista de avion, el lider del grupo siguiente / anterior); fuera de F11,
-- se pasa a F11 con la vista de avion sobre el lider del grupo siguiente / anterior al avion que se ve
local function aircraft(dir)
    if not inFree() then
        chaseCmd(dir > 0 and 'out_next' or 'out_prev')
        enterFree({ chase = true }, dir > 0 and 'avion siguiente' or 'avion anterior')
    elseif chaseOn() then
        chaseCmd(dir > 0 and 'next' or 'prev')
    else
        bm(dir > 0 and 'gonext' or 'goprev', 'free')
    end
end
ACT.next_aircraft = function() aircraft(1) end
ACT.prev_aircraft = function() aircraft(-1) end
ACT.leader = function() if inFree() and chaseOn() then chaseCmd('leader') end end
-- vista de avion por su boton propio (o Touch Portal: Camara -> Vista de avion): solo en F11
ACT.chase = function(arg)
    local want
    if arg == 'on' then want = true elseif arg == 'off' then want = false else want = not chaseOn() end
    if want == chaseOn() then return end
    if not want then CH().stop('boton'); return end
    if not inFree() then notify('Vista de avion: solo en la camara libre (F11)'); log('vista de avion pedida fuera de F11'); return end
    chaseStart()
end
-- modo grupo (v0.11.5 orbita de grupo; arg on|off|toggle). v0.34.0: es solo un interruptor. Con el encendido, la orbita y la
-- orbita libre van con el centro del grupo del avion (al tomarlas o si ya se esta en ellas) y el seguimiento tomado sigue a la
-- formacion; apagado, al avion solo. Ya no enciende la orbita por su cuenta ni saca de onboard: eso lo hacen los botones de tomar.
ACT.chase_orbit = function(arg)
    local op = (arg == 'on' or arg == 'off') and arg or 'toggle'
    chaseCmd('orbit_' .. op)
end
-- marcadores: en F11 los de F11; con la vista de avion en modo onboard, las camaras del avion; fuera de F11 no hacen nada
local function bmKind()
    if not inFree() then return nil end
    if chaseOn() and CH().mode_() == 'onboard' then return 'chase' end
    return 'free'
end
for _, a in ipairs({ 'save', 'next', 'prev', 'delete' }) do
    ACT['bm_' .. a] = function() local k = bmKind(); if k then bm(a, k) end end
end
---------------------------------------------------------------------------
-- v0.12.0: elegir y tomar (modelo de produccion de Touch Portal). Los botones anterior / siguiente solo ELIGEN (avion, camara
-- onboard de su tipo, marcador de F11); Orbita / Onboard / Libre llevan la camara a lo elegido. Lo elegido y el avion o grupo que
-- esta en camara se publican al hook ('sel') dos veces por segundo y al cambiar.
---------------------------------------------------------------------------
local SEL = { id = nil, unit = nil, view = {}, bm = {}, viewSeen = {}, bmSeen = {}, pubT = -1e9, sticky = false }
local function acName(o) local u = o.UnitName; if type(u) ~= 'string' or u == '' then u = o.GroupName end; if type(u) ~= 'string' or u == '' then u = tostring(o.Name) end; return u end
-- aviones de la mision en orden natural de sus nombres de unidad (YILDIZ-1, YILDIZ-2 ... YILDIZ-10)
local NKC, NKN = {}, 0
-- v0.45.1: la lista ordenada se hace una vez por fotograma (la piden el estado de Touch Portal, el foco de dof.lua y los botones) y,
-- si los aviones son los mismos que la ultima vez, cada uno va a su puesto sin volver a ordenar (ORD: puesto de cada id). Con
-- cientos de aviones, ordenar dos o cuatro veces por segundo era lo que mas tardaba de todo el mod
local ORD = { n = -1, rank = {} }
local AC = { src = nil, list = nil }
local function byKey(a, b) if a.k ~= b.k then return a.k < b.k end return tostring(a.id) < tostring(b.id) end
local function acList()
    if not CH() then return {} end
    local src = (C.BM and C.BM.aircraftList) and C.BM.aircraftList() or CH().list()
    if AC.src == src and AC.list then return AC.list end       -- la misma lista del fotograma: ya esta ordenada
    local nk = CH().natKey
    local n = #src
    local list, rank, same = {}, ORD.rank, (n == ORD.n)
    for i = 1, n do
        local e = src[i]
        e.name = acName(e.o)
        local k = NKC[e.name]                       -- v0.33.8: la clave de orden de cada nombre se calcula una vez
        if not k then k = nk(e.name); NKN = NKN + 1; if NKN > 5000 then NKC, NKN = {}, 0 end; NKC[e.name] = k end
        e.k = k
        if same then
            local r = rank[e.id]
            if r and not list[r] then list[r] = e else same = false end
        end
    end
    if same then
        -- (los mismos ids pueden haber cambiado de nombre: se comprueba que sigue en orden)
        for i = 2, n do if byKey(list[i], list[i - 1]) then same = false; break end end
    end
    if not same then
        list = {}
        for i = 1, n do list[i] = src[i] end
        table.sort(list, byKey)
        rank = {}
        for i = 1, n do rank[list[i].id] = i end
        ORD.n, ORD.rank = n, rank
    end
    AC.src, AC.list = src, list
    return list
end
K.acList = acList
-- aviones en camara: con la vista de avion, el seguido (y su formacion con la orbita de grupo); en F11 con el seguimiento, el grupo
-- seguido; si no, el avion al que mira la camara
local function camIds(list)
    if not inFree() then return nil end
    if chaseOn() then return CH().shown() end
    if C.BM and C.BM.tracking then
        local on, _, ids = C.BM.tracking()
        if on and ids and #ids > 0 then return ids end
    end
    local e = CH() and CH().looked(list)
    return e and { e.id } or nil
end
-- elegido: el que se eligio (si sigue en la mision; si volvio a entrar con otro id, por su nombre); si no hay, el que esta en camara
local function selCur(list)
    list = list or acList()
    if #list == 0 then return nil, 0, list end
    for i, e in ipairs(list) do if e.id == SEL.id then SEL.unit = e.name; return e, i, list end end
    if SEL.unit then for i, e in ipairs(list) do if e.name == SEL.unit then SEL.id = e.id; return e, i, list end end end
    local ids = camIds(list)
    local want = ids and ids[1]
    for i, e in ipairs(list) do if e.id == want then SEL.id, SEL.unit = e.id, e.name; return e, i, list end end
    SEL.id, SEL.unit = list[1].id, list[1].name
    return list[1], 1, list
end
-- camaras onboard del tipo del avion elegido: lista y la elegida (por tipo; al principio, la ultima usada en ese tipo)
local function viewList(e)
    if not (e and C.BM and C.BM.cachedList) then return {}, 0, nil end
    local ty = tostring(e.o.Name)
    local list = C.BM.cachedList(C.BM.objectPath(ty)) or {}
    local n = #list
    if n == 0 then return list, 0, ty end
    -- al guardar, borrar o ir a una camara del tipo (marcadores), la elegida pasa a ser esa
    local cur = C.BM.curIdx and C.BM.curIdx('o:' .. ty)
    if cur ~= SEL.viewSeen[ty] then SEL.viewSeen[ty] = cur; if cur then SEL.view[ty] = cur end end
    local i = SEL.view[ty] or 1
    if i < 1 or i > n then i = 1 end
    SEL.view[ty] = i
    return list, i, ty
end
local function curMap() return K.map or (C.BM and C.BM.curMap and C.BM.curMap()) end
K.curMap = curMap
local function bmList()
    local map = curMap()
    if not (map and C.BM and C.BM.cachedList) then return {}, 0, map end
    local list = C.BM.cachedList(C.BM.freePath(map)) or {}
    local n = #list
    if n == 0 then return list, 0, map end
    local cur = C.BM.curIdx and C.BM.curIdx('f:' .. map)
    if cur ~= SEL.bmSeen[map] then SEL.bmSeen[map] = cur; if cur then SEL.bm[map] = cur end end
    local i = SEL.bm[map] or 1
    if i < 1 or i > n then i = 1 end
    SEL.bm[map] = i
    return list, i, map
end
-- etiqueta de lo que esta en camara: un avion, su nombre; un grupo, los numeros de sus aviones (YILDIZ-1..4 -> 1-2-3-4)
local function camLabel(list)
    local ids = camIds(list)
    if not ids or #ids == 0 then return '' end
    local names = {}
    for _, e in ipairs(list) do for _, id in ipairs(ids) do if e.id == id then names[#names + 1] = e end end end
    if #names == 0 then return '' end
    if #names == 1 then return names[1].name end
    table.sort(names, function(a, b) return a.k < b.k end)
    local parts = {}
    for _, e in ipairs(names) do parts[#parts + 1] = e.name:match('(%d+)%s*$') or e.name end
    return table.concat(parts, '-')
end
-- seguimiento fijo recien encendido: el objetivo es el avion que esta en camara (v0.33.10; antes, el elegido en Touch Portal, que
-- solia ser otro: el ultimo que se eligio para Orbita / Onboard). En camara = el que se sigue (con el seguimiento encendido), el de la
-- vista de avion o, si no, el avion al que mira la camara (el elegido no cambia). Sin ninguno, el motor fija el primero que elija el
-- seguimiento (bm_track.lua).
local function stickyApply(why)
    if not (C.BM and C.BM.tracking and C.BM.forceTarget) then return end
    local _, sticky = C.BM.tracking()
    if not sticky then return end
    local list = acList()
    local ids = camIds(list)
    local id = ids and ids[1]
    if id == nil then log('seguimiento fijo: ningun avion en camara (' .. why .. '): se fija el primero que elija el seguimiento'); return end
    local name = tostring(id)
    for _, e in ipairs(list) do if e.id == id then name = e.name end end
    pcall(C.BM.forceTarget, id)
    log('seguimiento fijo: objetivo ' .. name .. ', el que esta en camara (' .. why .. ')')
end
local function publish()
    local function c(x) return (tostring(x or ''):gsub('[\t\r\n]', ' ')) end
    local e, ai, list = selCur()
    local vl, vi = viewList(e)
    local bl, bi = bmList()
    local vname = e and (#vl == 0 and 'sin vistas' or tostring(vl[vi].name or '')) or ''
    local bname = (#bl > 0) and tostring(bl[bi].name or '') or 'sin marcadores'
    -- v0.12.1: tambien el anterior y el siguiente de cada lista (lo que elegirian las flechas): indice y nombre
    local function nb(L, i, nameOf)
        local n = #L
        if n == 0 or i < 1 then return 0, '', 0, '' end
        local pi, ni = (i - 2) % n + 1, i % n + 1
        return pi, c(nameOf(L[pi])), ni, c(nameOf(L[ni]))
    end
    local function bmName(x) return tostring(x.name or '') end
    local api, apn, ani, ann = nb(list, ai, function(x) return x.name end)
    local vpi, vpn, vni, vnn = nb(vl, vi, bmName)
    local bpi, bpn, bni, bnn = nb(bl, bi, bmName)
    C.hookSend('sel', table.concat({ c(camLabel(list)), c(e and e.name or ''), ai, #list, c(vname), vi, #vl, c(bname), bi, #bl,
        api, apn, ani, ann, vpi, vpn, vni, vnn, bpi, bpn, bni, bnn }, '\t'))
end
local function selStep(what, dir)
    if what == 'ac' then
        local e, i, list = selCur()
        if not e then log('elegir avion: no hay aviones'); return end
        local j = (i - 1 + dir) % #list + 1
        SEL.id, SEL.unit = list[j].id, list[j].name
        log(string.format('avion elegido: %s (%d/%d)', SEL.unit, j, #list))
        -- v0.12.2: elegir no cambia el objetivo del seguimiento (ni con el fijo): lo cambia Libre
    elseif what == 'view' then
        local vl, vi, ty = viewList((selCur()))
        if #vl == 0 then log('camara onboard: ' .. tostring(ty) .. ' no tiene camaras'); return end
        SEL.view[ty] = (vi - 1 + dir) % #vl + 1
        log(string.format('camara onboard elegida: %s %d/%d (%s)', tostring(ty), SEL.view[ty], #vl, tostring(vl[SEL.view[ty]].name)))
    else
        local bl, bi, map = bmList()
        if #bl == 0 then log('marcador: no hay marcadores de F11 en ' .. tostring(map)); return end
        SEL.bm[map] = (bi - 1 + dir) % #bl + 1
        log(string.format('marcador elegido: %d/%d (%s)', SEL.bm[map], #bl, tostring(bl[SEL.bm[map]].name)))
    end
    SEL.force = true
end
ACT.sel_ac_next = function() selStep('ac', 1) end
ACT.sel_ac_prev = function() selStep('ac', -1) end
ACT.sel_view_next = function() selStep('view', 1) end
ACT.sel_view_prev = function() selStep('view', -1) end
ACT.sel_bm_next = function() selStep('bm', 1) end
ACT.sel_bm_prev = function() selStep('bm', -1) end
-- Orbita / Onboard: vista de avion (persecucion / onboard) sobre el avion elegido; fuera de F11 se entra antes
-- v0.13.0: dos pulsaciones seguidas (menos de 1 s) del mismo boton de tomar = corte (sin viaje)
local function double(name)
    local now, L = C.now(), SEL.lastTake
    SEL.lastTake = { name = name, t = now }
    if L and L.name == name and now - L.t < 1 then SEL.lastTake = nil; return true end
    return false
end
-- ir a marcador N: siempre el de F11. En F11 (tambien con la vista de avion, que se apaga) viaja desde donde este la camara; desde
-- otra vista entra en F11 y salta directamente. v0.41.2 (el usuario): el mismo marcador dos veces seguidas (menos de 1 s) = corte,
-- como los botones de tomar
ACT.bm_goto = function(arg)
    local n = math.floor(tonumber(arg) or 0)
    if n < 1 then return end
    local cut = double('bm_goto' .. n)
    if inFree() then
        if chaseOn() then CH().stop('ir a marcador') end
        log('ir a marcador ' .. n .. (cut and ' [corte]' or ''))
        bm('goto', 'free', n, cut and 0 or nil)
    else
        enterFree({ go = n }, 'ir a marcador ' .. n)
    end
end
local function take(mode)
    if not CH() then return end
    local cut = double(mode)
    local e = selCur()
    if not e then notify('Camera6DOF: no hay aviones en la mision'); log('tomar ' .. mode .. ': no hay aviones'); return end
    local vi
    if mode == 'onboard' then
        -- sin camaras del tipo: la de por defecto (detras y encima), para poder colocar y guardar las primeras
        local vl, i = viewList(e)
        if #vl > 0 then vi = i else log('onboard: ' .. tostring(e.o.Name) .. ' no tiene camaras: la de por defecto (detras y encima)') end
    end
    log(string.format('tomar %s: %s%s%s', mode == 'onboard' and 'onboard' or (mode == 'ofree' and 'orbita libre' or 'orbita'), e.name, vi and (' (camara ' .. vi .. ')') or '', cut and ' [corte]' or ''))
    local okT, r = pcall(CH().take, e.id, mode, vi, C.now(), cut)
    if not okT then C.noteError('vista de avion: ' .. tostring(r)); return end
    if r == 'start' then
        if inFree() then chaseStart() else enterFree({ chase = true }, mode == 'onboard' and 'onboard' or (mode == 'ofree' and 'orbita libre' or 'orbita')) end
    elseif r == 'goto' then
        bm('goto', 'chase', vi, cut and 0 or nil)
    end
    SEL.force = true
end
ACT.take_orbit = function() take('chase') end
ACT.take_onboard = function() take('onboard') end
ACT.take_orbit_free = function() take('ofree') end
-- v0.21.0: modo cabina (hook_cabina.lua): la cabeza ha llegado a un tope y se empuja contra el; el hook ya ha pasado a F11
-- (iCommandViewFreeJump, la camara se queda donde esta) y aqui se enciende la vista de avion en onboard sobre el avion propio con la
-- camara en la pose de la cabeza. arg = 'id,px,py,pz,Fx,Fy,Fz,Ux,Uy,Uz' (pose en los ejes del avion, metros)
ACT.cockpit_out = function(arg)
    local v = {}
    for x in tostring(arg or ''):gmatch('[^,]+') do v[#v + 1] = tonumber(x) end
    if #v < 10 or not CH() then log('modo cabina: salida a onboard sin datos (' .. tostring(arg) .. ')'); return end
    local t = { p = { x = v[2], y = v[3], z = v[4] }, F = { x = v[5], y = v[6], z = v[7] }, U = { x = v[8], y = v[9], z = v[10] } }
    -- v0.21.3: si trae 16 valores, los 6 ultimos son los ejes suavizados de la cabina (adelante, arriba, derecha, giro, cabeceo, alabeo)
    local cur = (#v >= 16) and { fwd = v[11], up = v[12], right = v[13], pan = v[14], tilt = v[15], roll = v[16] } or nil
    local okT, r = pcall(CH().fromCockpit, v[1], t, C.now(), cur)
    if not okT then C.noteError('modo cabina: ' .. tostring(r)); return end
    log(string.format('modo cabina: sale a onboard (avion %s, %s)', tostring(v[1]), tostring(r)))
    if r == 'start' then
        if inFree() then chaseStart()
        else K.pend = { what = { chase = true }, t0 = C.now() } end      -- F11 ya pedido por el hook: sin volver a pulsarlo
    end
end
-- Libre: al marcador de F11 elegido (sin marcadores, solo la camara libre); con el seguimiento (o el fijo), objetivo = avion elegido
-- v0.34.0: tomar seguimiento (Touch Portal): seguimiento + seguimiento fijo sobre el avion elegido, sin cambiar de vista. Si ya
-- era el objetivo tomado, lo apaga. El hook enciende / apaga los dos interruptores con el mensaje 'trk'. Con el modo grupo (el
-- boton de la orbita de grupo) sigue a la formacion del avion; sin el, solo a ese avion.
ACT.take_track = function()
    local e = selCur()
    if not e then log('tomar seguimiento: no hay aviones'); return end
    local on, st = false, false
    if C.BM and C.BM.tracking then on, st = C.BM.tracking() end
    local cur = C.BM and C.BM.trackForced and C.BM.trackForced()
    if on and st and SEL.take and cur == e.id then
        log('tomar seguimiento: apagado (' .. e.name .. ' ya era el objetivo)')
        SEL.take, SEL.takeId = nil, nil
        C.hookSend('trk', '0')
        return
    end
    SEL.take, SEL.takeId, SEL.takeT = true, e.id, C.now()
    log('tomar seguimiento: objetivo ' .. e.name)
    if not inFree() then enterFree({ track = e.id }, 'tomar seguimiento')
    elseif C.BM and C.BM.forceTarget then pcall(C.BM.forceTarget, e.id) end
    C.hookSend('trk', '1')
end
ACT.take_free = function()
    local cut = double('free')
    local e = selCur()
    local bl, bi = bmList()
    local n = (#bl > 0) and bi or nil
    local track = false
    if C.BM and C.BM.tracking then local on, st = C.BM.tracking(); track = on or st end
    log(string.format('tomar libre%s: %s%s', cut and ' [corte]' or '', n and ('marcador ' .. n .. ' (' .. tostring(bl[n].name) .. ')') or 'sin marcadores', (track and e) and (', objetivo ' .. e.name) or ''))
    if not inFree() then
        enterFree({ go = n, track = track and e and e.id or nil, free = true }, 'libre')
        return
    end
    if chaseOn() then CH().stop('libre') end
    if track and e and C.BM.forceTarget then pcall(C.BM.forceTarget, e.id); log('seguimiento: objetivo ' .. e.name .. ' (libre)') end
    if n then bm('goto', 'free', n, cut and 0 or nil) end
    SEL.force = true
end

---------------------------------------------------------------------------
-- v0.18.0: recorridos de camara (route.lua). Anadir keyframe y los demas cambios de la lista, solo en F11 (anadir) o en
-- cualquier vista (los demas); Reproducir entra en F11 si hace falta (y empieza en el primer keyframe, sin viaje). Dos pulsaciones
-- seguidas de Reproducir = corte (sin viaje inicial).
---------------------------------------------------------------------------
local function rtCmd(op, n, cut)
    if not C.route then return end
    local ok, err = pcall(C.route.command, op, curMap(), K.fov, n, cut)
    if not ok then C.noteError('recorridos: ' .. tostring(err)) end
end
ACT.rt_add = function()
    if not inFree() then notify('Recorridos: los keyframes se anaden en la camara libre (F11)'); return end
    if chaseOn() then notify('Recorridos: apaga la vista de avion para anadir keyframes (se guardan fijos en el mapa)'); return end
    rtCmd('add')
end
ACT.rt_del = function() rtCmd('del') end
ACT.rt_new = function() rtCmd('new') end
ACT.rt_next = function() rtCmd('next') end
ACT.rt_prev = function() rtCmd('prev') end
ACT.rt_loop = function() rtCmd('loop') end
ACT.rt_stop = function() rtCmd('stop') end
-- v0.19.0: reproducir el recorrido N (dos veces seguidas = corte) y editar keyframes (ir al siguiente / anterior / N, sustituir,
-- insertar detras, borrar el actual). Ir a un keyframe dos veces seguidas = sin viaje
ACT.rt_goto = function(arg)
    local n = math.floor(tonumber(arg) or 0)
    if n < 1 then return end
    local cut = double('rt_goto' .. n)
    if not inFree() then enterFree({ route = n }, 'recorrido ' .. n); return end
    if chaseOn() then CH().stop('recorrido') end
    log('recorrido ' .. n .. ': reproducir' .. (cut and ' [corte]' or ''))
    rtCmd('goto', n, cut)
end
-- v0.45.0: elegir el recorrido N y llevar la camara a su keyframe K (arg 'N,K'; dos veces seguidas = sin viaje). No lo reproduce:
-- despues va Play (el elegido). Desde otra vista entra en F11 y va sin viaje
ACT.rt_route_goto = function(arg)
    local n, k = tostring(arg or ''):match('^(%d+),(%d+)$')
    n, k = tonumber(n), tonumber(k)
    if not (n and k and n >= 1 and k >= 1) then return end
    local cut = double('rt_route_goto' .. n .. ',' .. k)
    if not inFree() then enterFree({ routeGo = n .. ',' .. k }, 'recorrido ' .. n .. ', keyframe ' .. k); return end
    if chaseOn() then CH().stop('recorrido') end
    rtCmd('route_goto', n .. ',' .. k, cut)
end
local function rtKey(op, n)
    if not inFree() then notify('Recorridos: los keyframes se editan en la camara libre (F11)'); return end
    if chaseOn() then CH().stop('keyframe') end
    rtCmd(op, n, double('rt_' .. op .. (n or '')))
end
ACT.rt_kf_next = function() rtKey('kf_next') end
ACT.rt_kf_prev = function() rtKey('kf_prev') end
ACT.rt_kf_goto = function(arg) local n = math.floor(tonumber(arg) or 0); if n >= 1 then rtKey('kf_goto', n) end end
ACT.rt_kf_set = function() if inFree() and not chaseOn() then rtCmd('kf_set') else notify('Recorridos: los keyframes se editan en la camara libre (F11), sin la vista de avion') end end
ACT.rt_kf_ins = function() if inFree() and not chaseOn() then rtCmd('kf_ins') else notify('Recorridos: los keyframes se editan en la camara libre (F11), sin la vista de avion') end end
ACT.rt_kf_del = function() rtCmd('kf_del') end
-- v0.43.0: elegir keyframe (sin mover la camara) y tomar el elegido (dos veces = sin viaje)
ACT.rt_kf_sel_next = function() rtCmd('kf_sel_next') end
ACT.rt_kf_sel_prev = function() rtCmd('kf_sel_prev') end
ACT.rt_kf_take = function() rtKey('kf_take') end
ACT.rt_kf_spd_up = function() rtCmd('kf_spd_up') end      -- v0.44.0
ACT.rt_kf_spd_down = function() rtCmd('kf_spd_down') end
ACT.rt_play = function()
    local cut = double('rt_play')
    if not inFree() then enterFree({ route = true }, 'recorrido'); return end
    if chaseOn() then CH().stop('recorrido') end
    log('recorrido: reproducir' .. (cut and ' [corte]' or ''))
    rtCmd(cut and 'play_cut' or 'play')
end

function K.button(name, arg, fov, map, freeCode)
    name = tostring(name)
    if name:sub(1, 4) == 'dof_' and C.dof and C.dof.command then   -- v0.24.0: foco de DCS-Depth-of-Field (dof.lua)
        return C.dof.command(name, arg ~= nil and tostring(arg) or nil)
    end
    local f = ACT[name]
    if not f then return 'err:boton desconocido ' .. name end
    fov = tonumber(fov); if fov and fov > 0 and fov < 180 then K.fov = fov end
    if map ~= nil and tostring(map) ~= '' then K.map = tostring(map) end
    freeCode = tonumber(freeCode); if freeCode and freeCode > 0 then K.freeCode = freeCode end
    f(arg ~= nil and tostring(arg) or nil)
    SEL.force = true
    return 'ok'
end

-- v0.37.1: el seguimiento se enciende con el seguimiento fijo ya puesto (a peticion del usuario): se fija el avion que esta en
-- pantalla en ese momento (el de la vista de avion o al que mira la camara), no el que quedo fijado la vez anterior. Sin ninguno
-- en pantalla se suelta el anterior y se fija el primero que elija el seguimiento.
local function stickyOnScreen()
    if not (C.BM and C.BM.forceTarget) or not inFree() then return end
    local list = acList()
    local id
    if chaseOn() then local ids = CH().shown(); id = ids and ids[1]
    else local e = CH() and CH().looked(list); id = e and e.id end
    if id == nil then
        if C.BM.forceClear then pcall(C.BM.forceClear) end
        log('seguimiento fijo: ningun avion en pantalla al encender el seguimiento: se fija el primero que elija')
        return
    end
    local name = tostring(id)
    for _, e in ipairs(list) do if e.id == id then name = e.name end end
    pcall(C.BM.forceTarget, id)
    log('seguimiento fijo: objetivo ' .. name .. ', el que esta en pantalla (seguimiento encendido con el fijo puesto)')
end

-- cada fotograma (director): lo pendiente de entrar en F11
function K.tick(now)
    -- seguimiento fijo recien encendido: su objetivo es el avion elegido
    if C.BM and C.BM.tracking then
        local trOn, sticky = C.BM.tracking()
        if sticky and not SEL.sticky then
            if SEL.takeId and C.BM.forceTarget then pcall(C.BM.forceTarget, SEL.takeId)     -- tomar seguimiento: el avion elegido
            else stickyApply('seguimiento fijo encendido') end
        elseif trOn and SEL.trOn == false and sticky and not SEL.take then
            stickyOnScreen()
        end
        SEL.trOn = trOn and true or false
        if sticky then SEL.takeId = nil end
        -- el seguimiento tomado se acaba al apagar el seguimiento o el fijo (1 s de margen: los interruptores llegan del hook)
        if SEL.take and not (trOn and sticky) and now - (SEL.takeT or 0) > 1 then SEL.take, SEL.takeId = nil, nil end
        SEL.sticky = sticky
        if C.BM.setSolo then C.BM.setSolo(SEL.take and not (CH() and CH().orbit)) end
    end
    local p = K.pend
    if not p then return end
    if inFree() then
        p.at = p.at or now                        -- un fotograma despues de llegar (la camara de DCS ya es la de F11)
        if now > p.at then
            K.pend = nil
            if p.what.chase then chaseStart() end
            if p.what.track and C.BM and C.BM.forceTarget then pcall(C.BM.forceTarget, p.what.track) end
            if p.what.go then log('ir a marcador ' .. p.what.go .. ' (al entrar en F11)'); bm('goto', 'free', p.what.go, 0) end
            if p.what.routeGo then log('recorrido y keyframe ' .. p.what.routeGo .. ' (al entrar en F11)'); rtCmd('route_goto', p.what.routeGo, true) end
            if p.what.route then
                log('recorrido (al entrar en F11)')
                if type(p.what.route) == 'number' then rtCmd('goto', p.what.route, true) else rtCmd('play_cut') end
            end
        end
    elseif now - p.t0 > 3 then
        K.pend = nil
        log('no se entro en F11 en 3 s; se cancela')
    end
end
function K.reset() K.pend = nil end
-- lo elegido y lo que esta en camara, al hook ('sel'): cada 0,5 s (el director lo llama justo despues de los datos de la vista, con la
-- misma lista de objetos del fotograma) y en el fotograma siguiente a un cambio
function K.publish(now)
    local due = now - SEL.pubT >= 0.5
    if not (due or SEL.force) then return end
    if due then SEL.pubT = now end
    SEL.force = false
    local okP, errP = pcall(publish)
    if not okP then C.noteError('seleccion: ' .. tostring(errP)) end
end

return K
end
