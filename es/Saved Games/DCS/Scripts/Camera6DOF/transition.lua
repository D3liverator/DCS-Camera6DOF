-- Camera6DOF - transition.lua   (entorno Export)
-- Hecho por Deliverator. Se puede redistribuir citando la autoria; no se permite su uso comercial sin contacto previo con el autor.
-- Transiciones suaves entre vistas (F2, Ctrl der.+F2 y F11), vuelta a la F11 de antes e ir a marcador desde F2.
return function(C)
local vec, V, BM = C.vec, C.views, C.BM
local finiteVec, dot, cross, scale, sub, add3, unit = vec.finiteVec, vec.dot, vec.cross, vec.scale, vec.sub, vec.add3, vec.unit
local quat, axes, slerp = vec.quat, vec.axes, vec.slerp
local T = {}
---------------------------------------------------------------------------
-- Transicion suave entre vistas (F2, Ctrl der.+F2 y F11). DCS cambia de vista de golpe; aqui se detecta el salto de la camara
-- (de un fotograma al siguiente) y, si coincide con un cambio de vista que avisa el hook, la camara viaja de la pose anterior a la
-- nueva. Las vistas ligadas a un avion (F2, vista de objeto) se miden respecto a ese avion, para que el viaje no se quede atras.
-- Mientras dura no se toca nada mas (ejes, seguimiento, nivelado, camara en mano). Al terminar se deja exactamente la pose de DCS.
---------------------------------------------------------------------------
local VB = { prev = nil, st = nil, layerT = -1e9, layerOld = 'none', layerNew = 'none', logs = 0 }
local function vbRead()
    if type(LoGetCameraPosition) ~= 'function' then return nil end
    local ok, cam = pcall(LoGetCameraPosition)
    if not ok or type(cam) ~= 'table' or not (finiteVec(cam.p) and finiteVec(cam.x) and finiteVec(cam.y) and finiteVec(cam.z)) then return nil end
    local F = unit(cam.x)
    local U = F and unit(sub(cam.y, scale(F, dot(F, cam.y))))
    if not F or not U then return nil end
    return { p = { x = cam.p.x, y = cam.p.y, z = cam.p.z }, F = F, U = U, hand = (dot(cam.z, cross(F, U)) >= 0) and 1 or -1 }
end
-- aeronave (o, con any, cualquier objeto) mas cercana a un punto, para anclar la pose a ella; nil si no hay ninguna a menos de
-- 'lim' m. Con any se prefiere una aeronave a menos de 500 m aunque haya otro objeto mas cerca (F2 suele mirar a una aeronave)
local function vbNearest(p, lim, any)
    if type(LoGetWorldObjects) ~= 'function' then return nil end
    local ok, list = pcall(LoGetWorldObjects)
    if not ok or type(list) ~= 'table' then return nil end
    local bid, bp, bd = nil, nil, lim * lim
    local oid, op, od = nil, nil, lim * lim
    for k, o in pairs(list) do
        local t = type(o) == 'table' and o.Type
        if type(t) == 'table' and finiteVec(o.Position) then
            local d = sub(o.Position, p)
            local dd = dot(d, d)
            if t.level1 == 1 then
                if dd < bd then bid, bp, bd = k, o.Position, dd end
            end
            if any and dd < od then oid, op, od = k, o.Position, dd end
        end
    end
    if any and oid and not (bid and bd <= 250000) then bid, bp, bd = oid, op, od end
    if not bid then return nil end
    return { id = bid, off = sub(p, bp), d = math.sqrt(bd) }
end
local function vbAnchorPos(a)
    if type(LoGetObjectById) == 'function' then
        local ok, o = pcall(LoGetObjectById, a.id)
        if ok and type(o) == 'table' and finiteVec(o.Position) then a.last = o.Position; return add3(o.Position, a.off) end
    end
    return a.last and add3(a.last, a.off) or nil
end
local function vbPos(pose, anchor)       -- posicion actual de una pose (anclada a su avion o fija)
    if anchor then return vbAnchorPos(anchor) or pose.p end
    return pose.p
end
local function vbSet(p, F, U, hand)
    F = unit(F); U = F and unit(sub(U, scale(F, dot(F, U))))
    if not (F and U and finiteVec(p)) then return nil end
    LoSetCameraPosition({ p = p, x = F, y = U, z = scale(cross(F, U), hand or 1) })
    return { p = p, F = F, U = U, hand = hand, t = C.now() }
end
local function vbLog(msg)
    if VB.logs < 40 then VB.logs = VB.logs + 1; C.log(msg) end
end
local function vbBusy() return VB.st ~= nil end
-- la vista que avisa el hook: 'free' / 'object' / 'none' (F2 y demas vistas sin capa de camara, o cabina)
-- Vuelta a la camara libre: al pasar de F11 a la vista de objeto o a F2 se guarda la pose de F11; al volver de una de ellas a F11
-- (DCS deja la camara libre donde estaba la otra vista) la camara viaja de vuelta a esa pose.
local function vbCopy(c) return c and { p = { x = c.p.x, y = c.p.y, z = c.p.z }, F = c.F, U = c.U, hand = c.hand } or nil end
local function vbLayer(old, new)
    local now = C.now()
    VB.layerT, VB.layerOld, VB.layerNew = now, old, new
    VB.expect = nil                                  -- el aviso del hook ya dice cual es la vista nueva
    local st = VB.st
    if st and st.phase == 'wait' then st.newKind = new end
    if new == 'free' and VB.skipUntil and now < VB.skipUntil then
        -- se entra en F11 para ir a un marcador: ni vuelta a la F11 de antes ni transicion
        VB.skipUntil, VB.freeBack, VB.freeCand, VB.st, VB.cool = nil, nil, nil, nil, now + 1.5
        vbLog('transicion de vista: entrada en F11 para ir a un marcador; sin transicion')
        return
    end
    if old == 'free' and (new == 'object' or new == 'none') then
        -- la pose de F11 justo antes del salto (si el aviso llega antes que el salto, la ultima pose de F11)
        local c = (VB.freeCand and now - VB.freeCand.t < 1.0) and VB.freeCand.pose or VB.prev
        VB.freeBack = vbCopy(c)
    elseif (old == 'object' or old == 'none') and new == 'free' and VB.freeBack then
        local G = VB.freeGoto
        if G and now - G.t > 5 then G = nil end
        VB.retPending, VB.freeBack, VB.freeGoto = { pose = VB.freeBack, t = now, from = old, go = G }, nil, nil
    elseif new == 'free' then
        VB.freeBack, VB.freeGoto = nil, nil
    end
    VB.freeCand = nil
end
local function attached(kind) return kind == 'none' or kind == 'object' end
-- arranca la mezcla con lo que se sabe de la vista nueva
-- Tras una transicion hacia F2 que no se hace o se cancela, la pose de DCS se vuelve a fijar durante medio segundo: la F2 va con
-- retraso hacia la ultima posicion que se le dio y, con una sola orden, se quedaria a medio camino.
local VT_F2_MAX = 200          -- metros: transicion hacia F2 solo si el viaje es mas corto (DCS 2.9.31: la F2 sigue con retraso la
                               -- posicion que le da el mod; en un viaje largo la imagen saldria hacia la F11 y volveria)
-- settle (al terminar una transicion hacia F2): se mantiene hasta que la F2 de DCS llega a su sitio (o 2.5 s) y se anota
-- a que distancia del avion queda.
local function vbRestore(st, now, settle)
    VB.restore = { dest = st.dest, anchor = attached(st.newKind or V.layer) and st.dAnchor or nil, untilT = now + (settle and 2.5 or 0.5),
                   t0 = now, settle = settle, dist = st.dist }
end
-- Mirar al avion (o grupo) de partida durante la transicion hacia F11 (view_transition.look_origin): la camara se "recoloca"
-- sin perderlo de vista y llega mirandolo; con track_origin, al llegar se activa el seguimiento de ese grupo.
local function vbLookSetup(st)
    local a = st.oA
    if not a or type(LoGetObjectById) ~= 'function' then return nil end
    if a.d <= C.cfg.external_min_distance then return nil end            -- venia de la cabina
    local ok, o = pcall(LoGetObjectById, a.id)
    local ids = { a.id }
    local gname = ok and type(o) == 'table' and o.GroupName
    local ap = vbAnchorPos(a)
    if gname and gname ~= '' and ap and type(LoGetWorldObjects) == 'function' then
        local okL, list = pcall(LoGetWorldObjects)
        if okL and type(list) == 'table' then
            for k, w in pairs(list) do
                if k ~= a.id and type(w) == 'table' and w.GroupName == gname and type(w.Type) == 'table' and w.Type.level1 == 1
                   and finiteVec(w.Position) then
                    local d = sub(w.Position, ap)
                    if dot(d, d) < 25000000 then ids[#ids + 1] = k end
                end
            end
        end
    end
    return { ids = ids, name = gname }
end
local function vbObjPos(a)                -- posicion del objeto de un ancla (no la de la pose anclada)
    if type(LoGetObjectById) == 'function' then
        local ok, o = pcall(LoGetObjectById, a.id)
        if ok and type(o) == 'table' and finiteVec(o.Position) then return o.Position end
    end
    return a.last
end
local function vbLookPoint(L, anchor)
    local sx, sy, sz, n = 0, 0, 0, 0
    for _, id in ipairs(L.ids) do
        local ok, o = pcall(LoGetObjectById, id)
        if ok and type(o) == 'table' and finiteVec(o.Position) then sx, sy, sz, n = sx + o.Position.x, sy + o.Position.y, sz + o.Position.z, n + 1 end
    end
    if n > 0 then return { x = sx / n, y = sy / n, z = sz / n } end
    return anchor and anchor.last or nil
end
local function vbBegin(st, now)
    -- cabina: la camara nueva esta pegada a una aeronave (a menos de external_min_distance). Una F2 lejos de cualquier aeronave
    -- (vista de otro objeto, camara alejada) si tiene transicion, anclada al objeto mas cercano.
    if st.newKind == 'none' and st.dCockpit then
        vbLog('transicion de vista: la vista nueva es la cabina; sin transicion')
        return false
    end
    -- F2 (DCS 2.9.31): la F2 se queda con la posicion que le da el mod como su distancia al avion y la sigue con retraso, asi que
    -- un viaje largo hacia F2 la deja lejos del avion. Hacia F2 solo hay transicion desde cerca (vista de objeto, F11 junto al avion).
    if st.newKind == 'none' and st.dist > VT_F2_MAX then
        vbLog(string.format('transicion de vista: a F2 desde %.0f m (mas de %d m); sin transicion (DCS 2.9.31 se quedaria con la distancia del viaje)', st.dist, VT_F2_MAX))
        return false
    end
    local vt = C.cfg.view_transition
    local dur = vt.duration
    if vt.duration_long and vt.duration_long > dur and vt.max_distance > 1000 then
        -- viajes largos: la duracion crece con la distancia (duration hasta 1 km, duration_long a max_distance)
        local k = math.max(0, math.min(1, (st.dist - 1000) / (vt.max_distance - 1000)))
        dur = dur + (vt.duration_long - dur) * k
    end
    st.dur = dur
    st.oA = attached(st.oldKind) and st.oAnchor or nil
    st.dA = attached(st.newKind) and st.dAnchor or nil
    st.phase, st.t0 = 'blend', now
    st.look, st.lookDest = nil, nil
    if vt.look_origin and st.newKind == 'free' and (st.oldKind == 'object' or st.oldKind == 'none') then st.look = vbLookSetup(st) end
    -- de F11 a la vista de objeto: el viaje mira al objeto de destino y al final gira al encuadre de la vista de objeto
    if vt.look_origin and st.newKind == 'object' and st.oldKind == 'free' and st.dA then st.lookDest = st.dA end
    vbLog(string.format('transicion de vista: %s -> %s, %.0f m, %.1f s%s', st.oldKind, st.newKind, st.dist, st.dur,
        st.look and string.format(' (mirando %s, %d avion(es))', st.look.name and ('al grupo ' .. tostring(st.look.name)) or 'al avion de partida', #st.look.ids)
        or (st.lookDest and ' (mirando al objeto de destino)' or (st.hop and ' (F2 de otro avion)' or ''))))
    -- el hook lleva el FOV de la vista anterior al de la nueva (o al de la F11 de antes, en la vuelta) en el mismo tiempo
    C.hookSend('vt', string.format('%.2f %d %.3f', dur, st.ret and 1 or 0, tonumber(st.fov) or 0))
    return true
end
local reqN = 0
local function vbFinish(st, now)
    VB.st = nil
    local p = vbPos(st.dest, st.dA)
    local F, U = st.dest.F, st.dest.U
    if st.look then
        -- llega a la posicion de F11 mirando al avion / grupo de partida (no a la orientacion de F11 de antes)
        local T = vbLookPoint(st.look, st.oA)
        local Fl = T and unit(sub(T, p))
        local Ul = Fl and math.abs(Fl.y) < 0.995 and unit(sub({ x = 0, y = 1, z = 0 }, scale(Fl, Fl.y))) or nil
        if Fl and Ul then F, U = Fl, Ul elseif st.lookF then F, U = st.lookF, st.lookU end
        if C.cfg.view_transition.track_origin and BM and BM.forceTarget then
            pcall(BM.forceTarget, st.look.ids[1])
            reqN = reqN + 1
            local f = C.S.hookFile('req')
            if f then f:write(string.format('%d-%d track\n', math.floor(os.time()), reqN)); f:close() end
            vbLog(string.format('transicion de vista: al llegar se activa el seguimiento de %s', st.look.name and ('el grupo ' .. tostring(st.look.name)) or 'el avion de partida'))
        end
    end
    VB.prev = vbSet(p, F, U, st.dest.hand) or VB.prev
    C.lastApplied = nil
    -- hacia F2: DCS se queda con la posicion que se le da y la sigue con retraso; se le vuelve a dar la suya hasta que llega
    if st.newKind == 'none' and not st.dCockpit then vbRestore(st, now, true) end
end
-- Se llama cada fotograma antes del paso normal. true = la transicion controla la camara en este fotograma.
local function vbTick(now)
    local vt = C.cfg.view_transition
    if not vt or vt.duration <= 0 or type(LoSetCameraPosition) ~= 'function' then VB.st, VB.prev = nil, nil; return false end
    local cam = vbRead()
    if not cam then VB.st = nil; return false end
    if VB.st and BM and BM.active() then VB.st = nil end    -- un marcador (p. ej. ir a marcador N al entrar en F11) manda sobre la transicion
    local RP = VB.retPending
    if RP then
        VB.retPending = nil
        local started = false
        -- solo si DCS deja la camara libre donde estaba la vista anterior (si la ha llevado a otro sitio, manda la camara de DCS)
        -- y, desde una vista sin capa, si era la F2 (no la cabina: camara a menos de external_min_distance de una aeronave)
        local pv0 = VB.prev
        local stay = true
        if pv0 then
            local dj = sub(cam.p, pv0.p)
            stay = math.sqrt(dot(dj, dj)) < 25 + 700 * math.max(0, now - (pv0.t or now))
        end
        if stay and RP.from == 'none' then
            local ac = vbNearest(cam.p, 500)
            if ac and ac.d <= C.cfg.external_min_distance then stay = false end
        end
        if not stay then
            vbLog('transicion de vista: sin vuelta a la camara libre anterior (DCS ha puesto la camara en otro sitio o venia de la cabina)')
        elseif now - RP.t < 1.0 and not VB.st and not (BM and BM.active()) then
            local d0 = sub(RP.pose.p, cam.p)
            local dist = math.sqrt(dot(d0, d0))
            if dist > vt.max_distance and RP.go then
                -- ir a marcador demasiado lejos para la transicion entre vistas: salto de marcador normal (abajo)
            elseif dist > vt.max_distance then
                started = true
                vbLog(string.format('transicion de vista: vuelta a la camara libre anterior, %.0f m (mas que max_distance); de golpe', dist))
                VB.prev = vbSet(RP.pose.p, RP.pose.F, RP.pose.U, RP.pose.hand) or cam
                VB.prev.t = now
                return true
            elseif dist > 1 or dot(cam.F, RP.pose.F) < 0.9999 then
                local stR = { orig = cam, dest = RP.pose, tj = now, dist = dist, oldKind = RP.from or 'object', newKind = 'free',
                              qa = quat(cam.F, cam.U), qb = quat(RP.pose.F, RP.pose.U),
                              v0 = (VB.v and now - (VB.vT or -1e9) < 0.1) and VB.v or nil }
                stR.oAnchor = vbNearest(cam.p, 3000, true)
                stR.ret = true
                stR.fov = RP.go and RP.go.fov or nil
                if vbBegin(stR, now) then
                    started = true
                    vbLog(RP.go and 'transicion de vista: hacia el marcador elegido (ir a marcador N)'
                          or (RP.from == 'none' and 'transicion de vista: vuelta a la camara libre de antes de F2'
                          or 'transicion de vista: vuelta a la camara libre de antes de la vista de objeto'))
                    VB.st = stR
                    cam.t = now; VB.prev = cam
                    return true
                end
            end
        end
        if RP.go and not started and BM then
            -- la transicion entre vistas no se ha podido hacer (DCS puso la camara en otro sitio, cabina, demasiado lejos...):
            -- se salta al marcador como siempre
            vbLog('transicion de vista: ir a marcador N con el salto normal de marcador')
            pcall(BM.command, unpack(RP.go.args))
        end
    end
    local R = VB.restore
    if R then
        local dp = vbPos(R.dest, R.anchor)
        local dd = sub(cam.p, dp)
        local off = math.sqrt(dot(dd, dd))
        local settled = R.settle and now - R.t0 > 0.3 and off < 2
        if now >= R.untilT or VB.layerT > R.t0 or V.layer ~= 'none' or settled then
            VB.restore = nil                                -- terminado (o el usuario ha cambiado otra vez de vista)
            if R.settle then
                local ac = vbNearest(cam.p, 3000)
                vbLog(string.format('transicion de vista: F2 tras un viaje de %.0f m: %s (camara a %s m del avion)', R.dist or 0,
                    off < 2 and 'en su sitio' or string.format('a %.0f m de su sitio', off), ac and string.format('%.0f', ac.d) or '?'))
            end
        else
            VB.prev = vbSet(vbPos(R.dest, R.anchor), cam.F, cam.U, cam.hand) or cam
            VB.prev.t = now
            return true
        end
    end
    local st = VB.st
    if st and VB.prev then
        -- La camara no esta donde la dejo la transicion en el fotograma anterior:
        --  * si el hook ha avisado de otro cambio de vista despues del salto, es una vista nueva: se empieza otra transicion
        --    desde donde va ahora;
        --  * si no, es DCS que vuelve a poner su propia camara (en algunas vistas no acepta LoSetCameraPosition): seguir
        --    reiniciando la transicion hace temblar la imagen. Si dura mas de 0.2 s se cancela y la camara vuelve a la pose
        --    de DCS (en F2, DCS si guarda la POSICION que se le da: sin devolverla, la F2 se quedaria lejos del avion).
        --  * si la posicion es la nuestra y solo cambia la orientacion, DCS apunta la camara por su cuenta (F2 que siempre
        --    mira al avion): la transicion sigue moviendo la posicion y deja que DCS la oriente.
        local d = sub(cam.p, VB.prev.p)
        local dtp = math.max(0, now - (VB.prev.t or now))
        local posBad = math.sqrt(dot(d, d)) > 3 + 700 * dtp
        if not posBad and dot(cam.F, VB.prev.F) < 0.995 and not st.dcsAim then
            st.dcsAim = true
            vbLog(string.format('transicion de vista: DCS orienta la camara en esta vista (%s -> %s); la transicion solo mueve la posicion',
                tostring(st.oldKind), tostring(st.newKind or '?')))
        end
        if posBad or (dot(cam.F, VB.prev.F) < 0.995 and not st.dcsAim) then
            if st.phase == 'wait' and now - st.tj <= 0.3 then
                -- aun esperando el aviso de este mismo salto (lo trata la fase 'wait' con la pose de DCS del salto)
                VB.fightT = nil
            elseif VB.layerT > st.tj or (VB.expect and VB.expect.t > st.tj) then
                -- otro cambio de vista despues del salto (aviso de capa, o vista pedida por el mod: p. ej. F2 otra vez en mitad de
                -- la transicion hacia F2, que pasa a otro avion): se deja la transicion y el salto se trata como uno nuevo. Sin
                -- esto se devolvia la F2 nueva al sitio de la anterior y se quedaba lejos de su avion.
                VB.st, st = nil, nil
                VB.restore = nil
            else
                VB.fightT = VB.fightT or now
                VB.fightN = (VB.fightN or 0) + 1
                VB.fightD = math.sqrt(dot(d, d))
                -- F2 de otro avion: DCS puede tardar algo mas en soltar su camara tras cambiar de avion
                if now - VB.fightT > (st.hop and 0.5 or 0.2) then
                    VB.st, VB.fightT, VB.cool = nil, nil, now + 1.0
                    local back = vbSet(vbPos(st.dest, attached(st.newKind or V.layer) and st.dAnchor or nil), cam.F, cam.U, cam.hand)
                    VB.prev = back or cam
                    VB.prev.t = now
                    if (st.newKind or V.layer) == 'none' and not st.dCockpit then vbRestore(st, now) end
                    VB.rejects = (VB.rejects or 0) + 1
                    if VB.rejects <= 20 then
                        C.log(string.format('transicion de vista: DCS no acepta la camara del mod en esta vista (la vuelve a poner en cada fotograma); transicion cancelada (%s -> %s%s; %d fotogramas, ultimo a %.1f m de la del mod, %.1f s despues de empezar)',
                            tostring(st.oldKind), tostring(st.newKind or '?'), st.hop and ', F2 de otro avion' or '', VB.fightN or 0, VB.fightD or 0, now - (st.t0 or st.tj)))
                    end
                    C.lastApplied = nil
                    return false
                end
            end
        else
            VB.fightT, VB.fightN = nil, nil
        end
    end
    if not st then VB.fightT, VB.fightN = nil, nil end
    if st then
        if st.phase == 'wait' then
            -- salto visto, cambio de vista aun sin confirmar (el hook mira la pila cada 0.05 s): se aguanta la pose anterior
            if st.newKind then
                if not vbBegin(st, now) then
                    VB.st = nil
                    VB.prev = vbSet(vbPos(st.dest, attached(st.newKind) and st.dAnchor or nil), st.dest.F, st.dest.U, st.dest.hand) or cam   -- se deja la pose de DCS tal cual
                    if st.held and st.newKind == 'none' and not st.dCockpit then vbRestore(st, now) end
                    return false
                end
            elseif now - st.tj > 0.25 then
                VB.st = nil                                   -- no era un cambio de vista: se deja la pose nueva de DCS
                if st.oldKind == 'none' then cam.t = now; VB.prev = cam; return false end   -- en F2 no se ha tocado nada
                local dA = attached(V.layer) and st.dAnchor or nil
                VB.prev = vbSet(vbPos(st.dest, dA), st.dest.F, st.dest.U, st.dest.hand) or cam
                VB.prev.t = now
                return false
            elseif st.oldKind == 'none' then
                -- desde F2 / otra vista sin capa no se aguanta la pose anterior: si la vista sigue siendo F2 (cambio de avion de
                -- DCS), DCS se quedaria con esa posicion. Se espera el aviso sin tocar la camara (puede verse 1-3 fotogramas).
                cam.t = now; VB.prev = cam
                return false
            else
                st.held = true
                local hF, hU = st.orig.F, st.orig.U
                if st.dcsAim then hF, hU = cam.F, cam.U end
                VB.prev = vbSet(vbPos(st.orig, attached(st.oldKind) and st.oAnchor or nil), hF, hU, st.orig.hand) or VB.prev
                return true
            end
        end
        local u = (now - st.t0) / (st.dur or vt.duration)
        if u >= 1 then vbFinish(st, now); return true end
        local MO = C.motion
        local e = MO and (1 - MO.H0(u)) or u * u * (3 - 2 * u)
        local pa, pb = vbPos(st.orig, st.oA), vbPos(st.dest, st.dA)
        local p
        -- v0.9.3 (modelo de movimiento, motion.lua): la posicion viaja como desfase respecto a la pose de destino (que puede ir con
        -- su avion) y sale con la velocidad que llevaba la camara en la vista anterior. Hace falta la velocidad del destino: si va con
        -- un avion, se mide en el primer fotograma (en ese, la mezcla de antes, que al empezar es la pose de partida).
        if MO and not st.mo then
            local tv = nil
            if not st.dA then tv = { x = 0, y = 0, z = 0 }
            elseif st.pbPrev and now > st.pbPrevT then tv = scale(sub(pb, st.pbPrev), 1 / (now - st.pbPrevT)) end
            if tv then
                local fdt = (C.camObs and C.camObs.dt) or 0
                local t0 = now - fdt
                local start = (VB.prev and VB.prev.p) or pa                  -- la pose que se ve ahora
                st.mo = MO.travel({ p = start, q = st.qa, v = st.v0 }, { p = sub(pb, scale(tv, fdt)), q = st.qb, v = tv },
                    math.max(0.05, st.t0 + (st.dur or vt.duration) - t0), t0)
            else st.pbPrev, st.pbPrevT = pb, now end
        end
        if st.mo then p = MO.step(st.mo, { p = pb, q = st.qb }, now)
        else p = add3(scale(pa, 1 - e), scale(pb, e)) end
        local F, U
        if st.dcsAim then F, U = cam.F, cam.U
        elseif st.look then
            -- mirando al avion / grupo de partida: la mirada entra en el primer cuarto del viaje y se mantiene hasta el final
            local T = vbLookPoint(st.look, st.oA)
            local Fl = T and unit(sub(T, p))
            local Ul = Fl and math.abs(Fl.y) < 0.995 and unit(sub({ x = 0, y = 1, z = 0 }, scale(Fl, Fl.y))) or nil
            if Fl and Ul then
                local x = math.max(0, math.min(1, u / 0.25))
                F, U = axes(slerp(st.qa, quat(Fl, Ul), x * x * (3 - 2 * x)))
                st.lookF, st.lookU = F, U
            else F, U = axes(slerp(st.qa, st.qb, e)) end
        elseif st.lookDest then
            -- mirando al objeto de destino: la mirada entra en el primer cuarto y en el ultimo 20 % gira al encuadre final
            local T = vbObjPos(st.lookDest)
            local Fl = T and unit(sub(T, p))
            local Ul = Fl and math.abs(Fl.y) < 0.995 and unit(sub({ x = 0, y = 1, z = 0 }, scale(Fl, Fl.y))) or nil
            if Fl and Ul then
                local function sm(x) x = math.max(0, math.min(1, x)); return x * x * (3 - 2 * x) end
                local q = slerp(st.qa, quat(Fl, Ul), sm(u / 0.25))
                F, U = axes(slerp(q, st.qb, sm((u - 0.8) / 0.2)))
            else F, U = axes(slerp(st.qa, st.qb, e)) end
        else F, U = axes(slerp(st.qa, st.qb, e)) end
        VB.prev = vbSet(p, F, U, st.dest.hand) or VB.prev
        return true
    end
    local pv = VB.prev
    VB.prev = cam
    -- mapa (F10): ni transicion al entrar ni al salir (la camara del mapa no es una pose desde la que viajar)
    if V.layer == 'none' then cam.map = V.mapLike(cam) or V.map end
    if not pv or now - (pv.t or now) > 0.5 then cam.t = now; return false end
    cam.t = now
    if cam.map or pv.map then return false end
    if VB.cool and now < VB.cool then return false end    -- recien cancelada porque DCS no acepta la camara: no se vuelve a empezar
    -- un salto propio (marcador, salto de grupo, cambio de avion por comandos) no cuenta
    if BM and (BM.active() or (BM.navActive and BM.navActive()) or (BM.ownRecent and BM.ownRecent(now))) then return false end
    local d = sub(cam.p, pv.p)
    local dist = math.sqrt(dot(d, d))
    local dtp = math.max(0, now - pv.t)
    -- salto = mas de 25 m (mas lo que recorre un avion rapido en ese tiempo, por si el fotograma fue largo) o, a partir de 5 m,
    -- un giro de mas de ~35 grados de un fotograma al siguiente
    local turned = dist > 5 and dot(cam.F, pv.F) < 0.82
    if dist < 25 + 700 * dtp and not turned then return false end
    if V.layer == 'free' then VB.freeCand = { pose = vbCopy(pv), t = now } end   -- por si es el paso a la vista de objeto
    if dist > vt.max_distance then
        vbLog(string.format('transicion de vista: salto de %.0f m (mas que max_distance = %g m); sin transicion', dist, vt.max_distance))
        return false
    end
    -- salto: se guardan las dos poses (y el avion de cada una) y se espera / mira el aviso del cambio de vista
    st = { orig = pv, dest = cam, tj = now, dist = dist, oldKind = V.layer, qa = quat(pv.F, pv.U), qb = quat(cam.F, cam.U),
           v0 = (VB.v and now - (VB.vT or -1e9) < 0.1) and VB.v or nil }       -- velocidad de la camara antes del salto
    st.oAnchor = vbNearest(pv.p, 3000, true)
    st.dAnchor = vbNearest(cam.p, 3000, true)
    do
        local ac = vbNearest(cam.p, 500)
        st.dCockpit = ac ~= nil and ac.d <= C.cfg.external_min_distance
    end
    if now - VB.layerT <= 0.3 then
        st.oldKind, st.newKind = VB.layerOld, VB.layerNew                   -- el aviso llego antes que el salto
    elseif VB.expect and now - VB.expect.t <= 1.5 then
        -- la vista la ha pedido el mod (boton o Touch Portal): se sabe cual es sin esperar el aviso del hook, asi que la camara
        -- vuelve a la pose anterior en el mismo fotograma en que se ve el salto
        st.newKind = VB.expect.kind
        if st.newKind == 'none' and st.oldKind == 'none' then
            -- F2 estando en F2: DCS pasa al F2 de otro avion. Transicion si las dos poses son de aviones distintos
            local oa, da = st.oAnchor, st.dAnchor
            if oa and da and oa.id ~= da.id and not st.dCockpit then st.hop = true else st.newKind = nil end
        end
    end
    VB.expect = nil
    VB.st = st
    st.phase = 'wait'
    if st.newKind then
        if not vbBegin(st, now) then VB.st = nil; return false end
    end
    -- primer fotograma: se vuelve a la pose anterior (desde F2 / vista sin capa solo si ya se sabe cual es la vista nueva: ver la
    -- fase 'wait')
    if st.oldKind == 'none' and not st.newKind then cam.t = now; VB.prev = cam; return false end
    st.held = true
    VB.prev = vbSet(vbPos(pv, attached(st.oldKind) and st.oAnchor or nil), pv.F, pv.U, pv.hand) or VB.prev
    return true
end


T.VB, T.tick, T.busy, T.onLayer, T.read = VB, vbTick, vbBusy, vbLayer, vbRead
-- ir a marcador N desde F2 o Ctrl der.+F2: el marcador es el destino de la vuelta a F11 (Camera6DOF_BM 'gotoview')
function T.gotoView(pose, bfov, args)
    VB.freeBack = { p = pose.p, F = pose.F, U = pose.U, hand = 1 }
    VB.freeGoto = { fov = bfov, args = args, t = C.now() }
end
-- el mod acaba de pedir una vista ('free' / 'object' / 'none' = F2): el siguiente salto de la camara es ese cambio de vista
function T.expectView(kind) VB.expect = { kind = kind, t = C.now() } end
function T.skipEntry(sec) VB.skipUntil = C.now() + sec end       -- la entrada en F11 que viene no lleva transicion
function T.cancel() VB.st, VB.retPending, VB.restore = nil, nil, nil end   -- un marcador manda
function T.reset() VB.st, VB.prev = nil, nil end
function T.abort() VB.st = nil end
-- pose con la que queda el fotograma (para detectar el salto del siguiente)
function T.endFrame()
    if not VB.st and C.cfg.view_transition and C.cfg.view_transition.duration > 0 then
        local c = vbRead()
        if c then c.t = C.now(); if V.layer == 'none' then c.map = V.mapLike(c) or V.map end; VB.prev = c end
        -- velocidad de la camara al empezar este fotograma (si en el siguiente hay salto de vista, el viaje sale con ella)
        local v = C.camObs and C.camObs.vel(C.now())
        if v then VB.v, VB.vT = v, C.now() end
    end
end
return T
end
