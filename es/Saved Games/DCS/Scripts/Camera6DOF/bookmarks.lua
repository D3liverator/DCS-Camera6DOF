-- Camera6DOF - bookmarks.lua   (entorno Export)
-- Hecho por Deliverator. Se puede redistribuir citando la autoria; no se permite su uso comercial sin contacto previo con el autor.
-- Marcadores de camara: guardar, ir al siguiente / anterior (con transicion suave) y borrar.
--   * Camara libre (F11): Config\View\Bookmarks\terrains\CameraBookmarks<Mapa>.lua, en el formato NATIVO de DCS
--     (edge_pos: posicion en el mundo en km y direccion; sin roll). Un archivo por mapa, el mismo que usa DCS.
--     Los marcadores del formato propio antiguo (terrains\Camera6DOF_<Mapa>.lua, en metros) se pasan solos al nativo.
--   * Object local camera (capa CameraObject): Config\View\Bookmarks\CameraObject\<TipoDeUnidad>.lua, en el formato
--     NATIVO de DCS (edge_pos: posicion en km y direccion, ejes locales del objeto). Un archivo por tipo de unidad.
-- Lo llama export.lua; el hook manda las ordenes por el puente (Camera6DOF_BM).
return function(ctx)
    local B = {}               -- estado comun de este archivo y sus partes (bm_*.lua)
    B.ctx = ctx
    B.lfs = require('lfs')
    -- Carga un modulo de esta carpeta con el mismo entorno que este archivo
    local function loadModule(name, ...)
        local f, e = loadfile(B.lfs.writedir() .. 'Scripts/Camera6DOF/' .. name)
        if not f then error(name .. ': ' .. tostring(e)) end
        if setfenv and getfenv then setfenv(f, getfenv(1)) end
        return f(...)
    end
    B.log = B.ctx.log
    B.M = {}

    -- Textos que se muestran en pantalla (modo un jugador) y en el log
    B.MSG = {
        saved     = 'Marcador %d guardado: %s',
        goto_     = 'Marcador %d/%d: %s',
        deleted   = 'Marcador borrado: %s (quedan %d)',
        none      = 'No hay marcadores guardados',
        noselect  = 'Ningun marcador seleccionado: ve a uno con siguiente/anterior para borrarlo',
        noobject  = 'No encuentro el objeto al que sigue la camara',
        nocamera  = 'Marcadores: no se puede leer la camara',
        unsupported = 'Los marcadores solo funcionan en la camara libre (F11) y en Object local camera',
        fileerr   = 'Marcadores: no se puede leer o escribir el archivo (mira el log)',
        defname   = 'Marcador %d',
        natnext   = 'Marcador siguiente (DCS)',
        natprev   = 'Marcador anterior (DCS, %d pulsaciones)',
        onlyone   = 'Solo hay un marcador',
        nonear    = 'No hay ningun marcador a menos de 1 m de la camara: ve a uno con siguiente/anterior para borrarlo',
    }
    B.MSG.viewmsg = 'Vista: %s'
    B.MSG.navnone = 'No hay otros grupos con el prefijo %s'
    B.MSG.navnoany = 'No hay otros grupos de aeronaves'
    B.MSG.navarr = 'Avion: %s'
    B.MSG.navfail = 'No se llego a %s tras %d pulsaciones (ultimo: %s)'
    B.MSG.navnocmd = 'Falta el comando de DCS "siguiente avion"'
    B.MSG.navbusy = 'Cambio de avion en curso'
    B.MSG.navnoobj = 'No encuentro el avion que sigue la camara'
    B.MSG.hop = 'Grupo %d/%d: %s (%d)'
    B.MSG.gotobad = 'No existe el marcador %d (hay %d)'
    B.MSG.gotoobj = 'Ir a marcador N solo funciona en la camara libre (F11)'
    B.MSG.hopone = 'No hay otro grupo de aviones'
    B.MSG.noonboard = 'Onboard: %s no tiene camaras guardadas; colocala con los ejes y guardala con guardar marcador'
    B.M.MSG = B.MSG

    ---------------------------------------------------------------------------
    -- Vectores y cuaterniones (vec.lua, el mismo modulo que usa Export)
    ---------------------------------------------------------------------------
    local VEC = loadModule('vec.lua')
    B.finite, B.finiteVec, B.dot, B.cross, B.scale, B.add, B.sub, B.unit, B.rot = VEC.finite, VEC.finiteVec, VEC.dot, VEC.cross, VEC.scale, VEC.add3, VEC.sub, VEC.unit, VEC.rot
    -- Base ortonormal (adelante F, arriba U) -> cuaternion normalizado; la derecha es F x U
    function B.toQuat(F, U)
        local qq = VEC.quat(F, U)
        local n = math.sqrt(qq.w * qq.w + qq.x * qq.x + qq.y * qq.y + qq.z * qq.z)
        return { w = qq.w / n, x = qq.x / n, y = qq.y / n, z = qq.z / n }
    end
    local fromQuat, slerp = VEC.axes, VEC.slerp
    B.M.toQuat, B.M.fromQuat, B.M.slerp = B.toQuat, fromQuat, slerp
    -- modelo de movimiento (motion.lua, v0.9.0): el viaje a un marcador o a otro grupo sale con la velocidad que llevaba la camara
    local MO = loadModule('motion.lua', VEC)
    B.MO = MO
    -- viaje de la pose a (con cuaternion qa) a la b (qb): sale con la velocidad de la camara si se conoce (ctx.camVel)
    function B.newTravel(a, qa, b, qb, dur, now, moving)
        local v, w, fdt
        if moving and B.ctx.camVel then v, w, fdt = B.ctx.camVel() end
        -- con la camara en movimiento, el viaje empieza un fotograma antes (la pose de partida es la que ya se ve)
        return MO.travel({ p = a.p, q = qa, v = v, w = w }, { p = b.p, q = qb }, dur, now - (v and fdt or 0))
    end

    loadModule('bm_files.lua')(B)   -- Archivos de marcadores (formato nativo de DCS) y conversion marcador <-> pose.

    loadModule('bm_world.lua')(B)   -- Objetos del mundo: lista por fotograma, objeto por id, el mas cercano y sus ejes (Object local camera).

    ---------------------------------------------------------------------------
    -- Estado
    ---------------------------------------------------------------------------
    B.objId, B.pendingPick = nil, nil
    local watching, lastWatch, prevLp, JUMP = false, -1e9, nil, 150     -- JUMP: metros entre dos lecturas que delatan un cambio de objeto
    B.idx = {}              -- clave de archivo -> marcador actual
    B.curMap = nil          -- mapa de la mision (lo manda el hook con cada orden de marcador)
    B.objLast = {}          -- vista de objeto: ultimo marcador en el que se vio la camara (por tipo de unidad)
    B.tr = nil              -- transicion en curso
    local queue, run = {}, nil  -- ordenes pendientes del hook / su ejecutor
    B.notifyFn = function() end
    function B.M.setNotify(fn) B.notifyFn = fn end

    function B.readCamera()
        if type(LoGetCameraPosition) ~= 'function' then return nil end
        local cam = LoGetCameraPosition()
        if type(cam) ~= 'table' or not (B.finiteVec(cam.p) and B.finiteVec(cam.x) and B.finiteVec(cam.y) and B.finiteVec(cam.z)) then return nil end
        local F = B.unit(cam.x)
        local U = F and B.unit(B.sub(cam.y, B.scale(F, B.dot(F, cam.y))))
        if not F or not U then return nil end
        local hand = (B.dot(cam.z, B.cross(F, U)) >= 0) and 1 or -1
        return cam, F, U, hand
    end
    local wrote = false             -- la camara la ha colocado este modulo (lo consulta export.lua)
    B.shakeOff = nil            -- vaiven de la camara en mano aplicado ahora (export.lua): no cuenta como posicion de la camara
    function B.M.setShakeOffset(o) B.shakeOff = o end
    function B.M.takeWrote() local w = wrote; wrote = false; return w end
    local function applyPose(cam, hand, p, F, U)
        F = B.unit(F)
        U = F and B.unit(B.sub(U, B.scale(F, B.dot(F, U))))
        if not (F and U and B.finiteVec(p) and B.finiteVec(F) and B.finiteVec(U)) then return false end
        cam.p, cam.x, cam.y, cam.z = p, F, U, B.scale(B.cross(F, U), hand)
        LoSetCameraPosition(cam)
        wrote = true
        return true
    end

    loadModule('bm_nav.lua')(B)   -- Vistas y cambio de avion por nombre de grupo (Prefijo-N) con el comando nativo de DCS.

    loadModule('bm_track.lua')(B)   -- Seguimiento de objetivo: eleccion del grupo, punto al que apuntar, seguimiento fijo y datos del objetivo.

    loadModule('bm_groups.lua')(B)   -- Grupos de aviones cercanos: salto de grupo en F11 y datos de la vista y de los marcadores para Touch Portal.

    -- Un paso de la transicion; true mientras sigue en curso
    local inRun = false
    local nat = nil        -- { left, code, gap, nextT }: pulsaciones nativas pendientes
    function B.M.step(now)
        while #queue > 0 and not inRun do
            local c = table.remove(queue, 1)
            inRun = true
            local ok, e = pcall(run, c[1], c[2], c[3], c[4], c[5], c[6], c[7], c[8], c[9], c[10])
            inRun = false
            if not ok then B.log('marcadores: error en la orden ' .. tostring(c[1]) .. ': ' .. tostring(e)) end
        end
        if nat and now >= nat.nextT then          -- pulsaciones del comando nativo "siguiente marcador" (ciclo de 'prev')
            if B.ctx.command then B.M.ownT = B.ctx.now(); pcall(B.ctx.command, nat.code) end
            nat.left = nat.left - 1
            nat.nextT = now + nat.gap
            if nat.left <= 0 then nat = nil end
        end
        B.navTick(now)
        -- transicion entre vistas en curso: la camara viaja hacia el objeto y el mas cercano seria uno del camino; se elige al llegar
        local vBusy = B.ctx.viewBusy and B.ctx.viewBusy()
        if vBusy and B.pendingPick then B.pendingPick = math.max(B.pendingPick, now + 0.3) end
        if B.pendingPick and now >= B.pendingPick then
            B.pendingPick = nil
            local cam = B.readCamera()
            if cam then
                local id, o = B.nearest(cam.p)
                B.objId = id
                if o then B.log(string.format('marcadores: objeto de la camara = %s (id %s)', tostring(o.Name), tostring(id))) end
            end
        end
        -- Vigilancia del objeto que sigue la camara (cada 0.25 s, solo en Object local camera): si DCS
        -- cambia de objeto la camara salta de golpe respecto al objeto anterior (o este desaparece) y
        -- se vuelve a elegir el objeto mas cercano. Asi un marcador nunca se guarda contra un objeto viejo.
        -- durante la transicion tampoco se vigila el objeto (al terminar se empieza de cero)
        if vBusy then prevLp = nil end
        if watching and not B.tr and not vBusy and now - lastWatch >= 0.25 then
            lastWatch = now
            local cam, F, U = B.readCamera()
            if cam then
                local o = B.objId and B.getObject(B.objId)
                local fr = o and B.objFrame(o)
                if not fr then
                    local id, o2 = B.nearest(cam.p)
                    if id ~= B.objId then
                        B.objId, prevLp = id, nil
                        if o2 then B.log(string.format('marcadores: objeto de la camara = %s (id %s)', tostring(o2.Name), tostring(id))) end
                    end
                else
                    local lp = B.worldToLocal(fr, cam.p, F, U)
                    if prevLp then
                        local d = B.sub(lp, prevLp)
                        if B.dot(d, d) > JUMP * JUMP then
                            local id, o2 = B.nearest(cam.p)
                            if id and id ~= B.objId then
                                B.log(string.format('marcadores: la camara salto %.0f m respecto a %s; ahora sigue a %s (id %s)',
                                    math.sqrt(B.dot(d, d)), tostring(o.Name), tostring(o2.Name), tostring(id)))
                                B.objId = id
                            end
                            prevLp = nil
                        else
                            prevLp = lp
                        end
                    else
                        prevLp = lp
                    end
                end
            end
        end
        if not B.tr then return false end
        local cam, _, _, hand = B.readCamera()
        if not cam then B.tr = nil; return false end
        local t = B.tr.dur > 0 and (now - B.tr.t0) / B.tr.dur or 1
        local done = t >= 1
        if done then t = 1 end
        local e = 1 - MO.H0(t)
        if not B.tr.mo then B.tr.mo = B.newTravel(B.tr.a, B.tr.qa, B.tr.b, B.tr.qb, B.tr.dur, B.tr.t0, false) end
        local p, q = MO.step(B.tr.mo, { p = B.tr.b.p, q = B.tr.qb }, now)
        local F, U = fromQuat(q)
        if B.tr.kind == 'free' and B.trackWanted then
            -- seguimiento de objetivo activo: la orientacion guardada se ignora y la camara apunta al objetivo durante todo el trayecto
            -- (la mezcla inicial de 0.5 s evita un giro brusco si el seguimiento acababa de activarse)
            local Tp = B.M.trackPoint(p, now, B.trackRadius, B.trackLead, B.trackStab)
            local Fd = Tp and B.unit(B.sub(Tp, p))
            if Fd then Fd = B.M.aimDir(Fd, U, B.trackOffPan, B.trackOffTilt) end
            if Fd then
                local w = B.tr.level and e or math.min(1, (now - B.tr.t0) / 0.5)   -- salto de grupo: el giro hacia el objetivo dura toda la transicion
                local Fm = B.unit(B.add(B.scale(F, 1 - w), B.scale(Fd, w)))
                if Fm then
                    U = B.unit(B.sub(U, B.scale(Fm, B.dot(Fm, U)))) or U
                    F = Fm
                end
            end
        end
        -- salto de grupo: el horizonte se mantiene nivelado durante todo el giro (alabeo 0)
        if B.tr.level then
            local Ul = B.unit(B.sub({ x = 0, y = 1, z = 0 }, B.scale(F, F.y)))
            if Ul then U = Ul end
        end
        if B.tr.kind == 'object' then
            local o = B.getObject(B.tr.objId)
            local fr = o and B.objFrame(o)
            if not fr then B.log('marcadores: el objeto de la camara ya no existe; transicion cancelada'); B.tr = nil; return false end
            p, F, U = B.localToWorld(fr, p, F, U)
        end
        applyPose(cam, hand, p, F, U)
        if done then
            if B.tr.settle > 0 and B.tr.kind == 'object' then B.tr.settle = B.tr.settle - 1 else B.tr = nil; prevLp = nil; return false end
        end
        return true
    end
    function B.M.cancel() if B.tr then B.tr = nil end end
    function B.M.reset()
        B.tr, B.objId, B.pendingPick, B.idx, watching, prevLp, queue, nat, B.nav = nil, nil, nil, {}, false, nil, {}, nil, nil
        B.trk = { ids = nil, seed = nil, nextT = 0, point = nil, members = nil, name = nil, hist = {}, view = B.trk.view, seedT = -1e9 }
    end
    function B.M.active() return B.tr ~= nil end
    function B.M.navActive() return B.nav ~= nil end
    -- el modulo pulso hace poco un comando de DCS que mueve la camara (cambio de avion, marcador nativo): ese salto no es un cambio de vista
    function B.M.ownRecent(now) return B.M.ownT ~= nil and (now or B.ctx.now()) - B.M.ownT < 1.0 end

    ---------------------------------------------------------------------------
    -- Orden del hook: action = save | next | prev | delete | enter ; kind = free | object
    ---------------------------------------------------------------------------
    -- Las ordenes se ejecutan dentro del fotograma de Export (LuaExportAfterNextFrame), el mismo
    -- momento en que se mueve la camara en las transiciones: asi la camara y el objeto se leen con la
    -- misma sincronizacion al guardar y al volver (si no, la posicion guardada queda desfasada
    -- velocidad x retraso del estado de simulacion, es decir, unos metros "por detras").
    function B.M.command(action, kind, map, fov, duration, code, gap, code2, maxn, after)
        if tostring(action) == 'enter' then return run(action, kind, map, fov, duration, code, gap) end
        queue[#queue + 1] = { action, kind, map, fov, duration, code, gap, code2, maxn, after }
        if #queue > 8 then table.remove(queue, 1) end
        return 'ok'
    end
    run = function(action, kind, map, fov, duration, code, gap, code2, maxn, after)
        action, kind = tostring(action), tostring(kind)
        if map ~= nil and tostring(map) ~= '' then B.curMap = tostring(map) end
        if action == 'view' then
            code = tonumber(code)
            if code and code > 0 and B.ctx.command then pcall(B.ctx.command, code); B.log('vistas: comando ' .. tostring(code) .. ' (' .. kind .. ')') end
            return 'ok'
        end
        if action == 'gonext' or action == 'goprev' then
            local du = tonumber(duration) or 1
            if not B.finite(du) or du < 0 then du = 0 elseif du > 30 then du = 30 end
            B.hopGroup(action == 'gonext' and 1 or -1, du)
            return 'ok'
        end
        if action == 'acnext' or action == 'acprev' then
            B.navStart(action == 'acnext' and 1 or -1, code, code2, gap, maxn, after)
            return 'ok'
        end
        duration = tonumber(duration) or 1
        if not B.finite(duration) or duration < 0 then duration = 0 end
        if duration > 30 then duration = 30 end
        fov = tonumber(fov)
        if fov and not B.finite(fov) then fov = nil end
        if action == 'enter' then
            B.tr = nil
            B.objId, prevLp = nil, nil
            watching = (kind == 'object')
            if kind == 'object' then B.pendingPick = (B.ctx.now() or 0) + 1.0 end
            return 'ok'
        end
        -- v0.9.3: 'chase' = vista de avion (sustituye a la vista de objeto de DCS): los marcadores son los del tipo de avion seguido
        -- (los mismos archivos CameraObject\<tipo>.lua), en sus ejes; el viaje lo hace chase.lua
        local CHm = (kind == 'chase') and B.ctx.chase and B.ctx.chase() or nil
        if kind == 'chase' and not (CHm and CHm.active()) then kind = 'free'; CHm = nil end
        if kind ~= 'free' and kind ~= 'object' and kind ~= 'chase' then B.notifyFn(B.MSG.unsupported); return 'ok' end
        local cam, F, U, hand = B.readCamera()
        if not cam then B.notifyFn(B.MSG.nocamera); return 'ok' end

        local path, header, key, frame, o
        if kind == 'chase' then
            local cid, refP = CHm.ref()
            o = cid and B.getObject(cid)
            if not o then B.notifyFn(B.MSG.noobject); return 'ok' end
            frame = B.objFrame(o)
            if frame and refP then frame.p = refP end       -- la camara que se ve se puso con esta posicion del avion
            if not frame then B.notifyFn(B.MSG.noobject); return 'ok' end
            path, header, key = B.M.objectPath(o.Name), 'Object local camera, ' .. tostring(o.Name), 'o:' .. tostring(o.Name)
        elseif kind == 'object' then
            if B.objId then o = B.getObject(B.objId) end
            if not o then B.objId, o = B.nearest(cam.p) end
            if not o then B.notifyFn(B.MSG.noobject); return 'ok' end
            B.pendingPick = nil
            frame = B.objFrame(o)
            if not frame then B.notifyFn(B.MSG.noobject); B.log('marcadores: no se pudo calcular la orientacion del objeto ' .. tostring(o.Name)); return 'ok' end
            path, header, key = B.M.objectPath(o.Name), 'Object local camera, ' .. tostring(o.Name), 'o:' .. tostring(o.Name)
        else
            path, header, key = B.M.freePath(map), 'camara libre, ' .. tostring(map), 'f:' .. tostring(map)
            pcall(B.migrateFree, map, path, header)
        end
        local list, err = B.loadList(path)
        if not list then
            B.log('marcadores: no se pudo leer ' .. path .. ': ' .. tostring(err))
            B.notifyFn(B.MSG.fileerr)
            return 'ok'
        end
        local n = #list
        local cur = B.idx[key]
        if cur and (cur < 1 or cur > n) then cur = nil end

        if action == 'save' then
            -- nombre por defecto sin repetir (tras borrar uno, "Marcador <n + 1>" podria existir ya)
            local used = {}
            for _, x in ipairs(list) do used[tostring(x.name)] = true end
            local k = n + 1
            while used[string.format(B.MSG.defname, k)] do k = k + 1 end
            local name = string.format(B.MSG.defname, k)
            local e
            if kind == 'object' or kind == 'chase' then
                local lp, lF, lU = B.worldToLocal(frame, cam.p, F, U)
                do
                    local id2, o2, dd = B.nearest(cam.p, B.objId)
                    B.log(string.format('marcadores: guardado en %s (id %s): camara a %.1f m del objeto, local (%.1f, %.1f, %.1f); otro objeto mas cercano: %s',
                        tostring(o.Name), tostring(B.objId), math.sqrt(B.dot(B.sub(cam.p, o.Position), B.sub(cam.p, o.Position))), lp.x, lp.y, lp.z,
                        o2 and string.format('%s a %.1f m', tostring(o2.Name), dd) or 'ninguno'))
                end
                e = B.entryFromObject(name, lp, lF, lU, fov)
            else
                e = B.entryFromFree(name, B.shakeOff and B.sub(cam.p, B.shakeOff) or cam.p, F, U, fov)
            end
            list[n + 1] = e
            local ok, werr = B.writeList(path, list, header)
            if not ok then B.log('marcadores: no se pudo escribir ' .. path .. ': ' .. tostring(werr)); B.notifyFn(B.MSG.fileerr); return 'ok' end
            B.idx[key] = n + 1
            if kind == 'chase' and CHm.setBmIdx then CHm.setBmIdx(n + 1) end
            B.log(string.format('marcadores: guardado %d en %s', n + 1, path))
            B.notifyFn(string.format(B.MSG.saved, n + 1, name), nil, nil, string.format('bm %d %d %s', n + 1, n + 1, tostring(name)))
            return 'ok'
        end

        if action == 'delete' then
            if kind == 'object' or kind == 'chase' then
                -- el salto es de DCS y no sabemos a cual fue: se busca el marcador a menos de 1 m de la camara
                local lp = B.worldToLocal(frame, cam.p, F, U)
                local bestI, bestD = nil, 1          -- margen: 1 m (distancia al cuadrado)
                for i, e in ipairs(list) do
                    local t = B.poseFromObjectEntry(e)
                    if t then
                        local d = B.sub(t.p, lp); d = B.dot(d, d)
                        if d < bestD then bestI, bestD = i, d end
                    end
                end
                cur = bestI          -- sin marcador a menos de 1 m no se borra nada
                if not cur then B.notifyFn(B.MSG.nonear); return 'ok' end
            end
            if not cur then B.notifyFn(B.MSG.noselect); return 'ok' end
            local nm = list[cur].name
            table.remove(list, cur)
            local ok, werr = B.writeList(path, list, header)
            if not ok then B.log('marcadores: no se pudo escribir ' .. path .. ': ' .. tostring(werr)); B.notifyFn(B.MSG.fileerr); return 'ok' end
            B.idx[key] = (cur > 1) and (cur - 1) or nil
            B.log(string.format('marcadores: borrado %d (%s) de %s', cur, nm, path))
            B.notifyFn(string.format(B.MSG.deleted, nm, #list), nil, nil, string.format('bm 0 %d ', #list))
            return 'ok'
        end

        if action == 'goto' and kind == 'object' then B.notifyFn(B.MSG.gotoobj); return 'ok' end
        if kind == 'chase' and (action == 'next' or action == 'prev' or action == 'goto') then
            if n == 0 then B.notifyFn(B.MSG.none, nil, nil, 'bm 0 0 '); return 'ok' end
            local i
            if action == 'goto' then
                i = math.floor(tonumber(code2) or 0)
                if i < 1 or i > n then B.notifyFn(string.format(B.MSG.gotobad, i, n)); return 'ok' end
            elseif action == 'next' then i = cur and (cur % n + 1) or 1
            else i = cur and ((cur - 2) % n + 1) or n end
            local e = list[i]
            local target = B.poseFromObjectEntry(e)
            B.idx[key] = i
            if not target then
                B.notifyFn(string.format(B.MSG.goto_, i, n, tostring(e.name) .. ' (no valido)'), nil, nil, string.format('bm %d %d %s', i, n, tostring(e.name)))
                return 'ok'
            end
            CHm.goLocal(target, duration, B.ctx.now(), i)
            B.log(string.format('marcadores: vista de avion, marcador %d/%d de %s (%s)', i, n, tostring(o.Name), tostring(e.name)))
            B.notifyFn(string.format(B.MSG.goto_, i, n, tostring(e.name)), e.fov, duration, string.format('bm %d %d %s', i, n, tostring(e.name)))
            return 'ok'
        end
        if (action == 'next' or action == 'prev') and kind == 'object' then
            -- Object local camera: el salto lo hace DCS (su comando nativo solo va hacia delante; 'prev' = N-1 veces)
            if n == 0 then B.notifyFn(B.MSG.none, nil, nil, 'bm 0 0 '); return 'ok' end
            code = tonumber(code) or 1895
            gap = tonumber(gap); if not gap or not B.finite(gap) then gap = 0.1 end
            if gap < 0.02 then gap = 0.02 elseif gap > 1 then gap = 1 end
            local presses = (action == 'next') and 1 or (n - 1)
            if presses < 1 then B.notifyFn(B.MSG.onlyone); return 'ok' end
            if nat and nat.key == path then
                -- ya hay pulsaciones pendientes de esta unidad: se SUMAN (no se pierden), un ciclo completo de n es la identidad
                nat.left = (nat.left + presses) % n
                nat.code, nat.gap = code, gap
                B.log(string.format('marcadores: salto nativo (%s) en %s: acumulado, pendientes %d de %d', action, path, nat.left, n))
                if nat.left <= 0 then nat = nil end
            else
                nat = { left = presses, code = code, gap = gap, nextT = 0, key = path }
                if nat.left <= 0 then nat = nil
                else
                    B.M.step(B.ctx.now())              -- la primera pulsacion sale ya, en este fotograma
                    B.log(string.format('marcadores: salto nativo de DCS (%s) en %s: %d pulsacion(es) del comando %d (n=%d)', action, path, presses, code, n))
                end
            end
            B.notifyFn(action == 'next' and B.MSG.natnext or string.format(B.MSG.natprev, presses), nil, 0)
            return 'ok'
        end

        if action == 'next' or action == 'prev' or action == 'goto' then
            if n == 0 then B.notifyFn(B.MSG.none, nil, nil, 'bm 0 0 '); return 'ok' end
            local i
            if action == 'goto' then
                -- ir directamente al marcador N (1 = el primero guardado)
                i = math.floor(tonumber(code2) or 0)
                if i < 1 or i > n then B.notifyFn(string.format(B.MSG.gotobad, i, n)); B.log(string.format('marcadores: no existe el marcador %d (hay %d)', i, n)); return 'ok' end
            elseif action == 'next' then i = cur and (cur % n + 1) or 1
            else i = cur and ((cur - 2) % n + 1) or n end
            local e = list[i]
            local target = (kind == 'object') and B.poseFromObjectEntry(e) or B.poseFromFreeEntry(e)
            if not target then
                B.log(string.format('marcadores: el marcador %d de %s no es valido', i, path))
                B.idx[key] = i
                B.notifyFn(string.format(B.MSG.goto_, i, n, tostring(e.name) .. ' (no valido)'), nil, nil, string.format('bm %d %d %s', i, n, tostring(e.name)))
                return 'ok'
            end
            B.idx[key] = i
            local start
            if kind == 'object' then
                local lp, lF, lU = B.worldToLocal(frame, cam.p, F, U)
                start = { p = lp, F = B.unit(lF), U = B.unit(lU) }
            else
                start = { p = cam.p, F = F, U = U }
            end
            B.tr = { kind = kind, objId = B.objId, a = start, b = target, qa = B.toQuat(start.F, start.U), qb = B.toQuat(target.F, target.U),
                   t0 = B.ctx.now(), dur = duration, settle = 3 }
            -- camara libre: sale con la velocidad que llevaba (en la vista de objeto la pose es relativa al objeto: desde parada)
            B.tr.mo = B.newTravel(B.tr.a, B.tr.qa, B.tr.b, B.tr.qb, duration, B.tr.t0, kind == 'free')
            B.M.step(B.tr.t0)           -- primer paso ya (con duracion 0 queda colocada en este mismo fotograma)
            B.notifyFn(string.format(B.MSG.goto_, i, n, tostring(e.name)), e.fov, duration, string.format('bm %d %d %s', i, n, tostring(e.name)))
            return 'ok'
        end
        return 'err:accion'
    end

    -- Vista de avion en modo onboard (chase.lua, v0.9.4): camara (marcador del tipo de avion de o) que toca al entrar en el avion: la
    -- preferida (la ultima usada en ese avion) o la ultima usada del tipo, o la primera. Lo avisa (FOV del marcador, en dur s).
    -- Devuelve la pose local {p, F, U} y su numero, o nil si el tipo no tiene marcadores.
    function B.M.onboardPick(o, preferI, dur)
        if type(o) ~= 'table' then return nil end
        local path, key = B.M.objectPath(o.Name), 'o:' .. tostring(o.Name)
        local list = B.loadList(path)
        local n = list and #list or 0
        if n == 0 then B.notifyFn(string.format(B.MSG.noonboard, tostring(o.Name)), nil, nil, 'bm 0 0 '); return nil end
        local i = math.floor(tonumber(preferI) or B.idx[key] or 1)
        if i < 1 or i > n then i = 1 end
        local e = list[i]
        local t = B.poseFromObjectEntry(e)
        if not t then return nil end
        B.idx[key] = i
        B.notifyFn(string.format(B.MSG.goto_, i, n, tostring(e.name)), e.fov, dur, string.format('bm %d %d %s', i, n, tostring(e.name)))
        return t, i
    end

    -- Marcador N de la camara libre como destino de una transicion entre vistas (ir a marcador N desde F2 o Ctrl der.+F2):
    -- devuelve pose, fov o nil. Lo marca como actual y lo avisa como si se hubiera saltado a el.
    function B.M.freeTarget(map, i)
        if map ~= nil and tostring(map) ~= '' then B.curMap = tostring(map) end
        local path, header, key = B.M.freePath(B.curMap), 'camara libre, ' .. tostring(B.curMap), 'f:' .. tostring(B.curMap)
        pcall(B.migrateFree, B.curMap, path, header)
        local list = B.loadList(path)
        if not list then B.notifyFn(B.MSG.fileerr); return nil end
        local n = #list
        i = math.floor(tonumber(i) or 0)
        if n == 0 then B.notifyFn(B.MSG.none, nil, nil, 'bm 0 0 '); return nil end
        if i < 1 or i > n then B.notifyFn(string.format(B.MSG.gotobad, i, n)); B.log(string.format('marcadores: no existe el marcador %d (hay %d)', i, n)); return nil end
        local e = list[i]
        local target = B.poseFromFreeEntry(e)
        if not target then B.log(string.format('marcadores: el marcador %d de %s no es valido', i, path)); return nil end
        B.idx[key] = i
        B.notifyFn(string.format(B.MSG.goto_, i, n, tostring(e.name)), nil, nil, string.format('bm %d %d %s', i, n, tostring(e.name)))
        return target, tonumber(e.fov)
    end

    return B.M
end
