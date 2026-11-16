-- Camera6DOF - bookmarks.lua   (motor del mod)
-- Hecho por Deliverator. Se puede redistribuir citando la autoria; no se permite su uso comercial sin contacto previo con el autor.
-- Marcadores de camara: guardar, ir al siguiente / anterior / al N (con viaje suave) y borrar.
--   * Camara libre (F11): Config\View\Bookmarks\terrains\CameraBookmarks<Mapa>.lua, en el formato NATIVO de DCS
--     (edge_pos: posicion en el mundo en km y direccion; sin roll). Un archivo por mapa, el mismo que usa DCS.
--     Los marcadores del formato propio antiguo (terrains\Camera6DOF_<Mapa>.lua, en metros) se pasan solos al nativo.
--   * Vista de avion onboard ('chase', chase.lua): Config\View\Bookmarks\CameraObject\<TipoDeUnidad>.lua, los mismos archivos
--     y el mismo formato que la vista de objeto de DCS (edge_pos: posicion en km y direccion, ejes locales del avion).
-- Lo llama engine.lua; el hook manda las ordenes por la cola (Camera6DOF_BM / Camera6DOF_Btn).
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
        noobject  = 'No encuentro el avion de la vista de avion',
        nocamera  = 'Marcadores: no se puede leer la camara',
        unsupported = 'Los marcadores solo funcionan en la camara libre (F11)',
        fileerr   = 'Marcadores: no se puede leer o escribir el archivo (mira el log)',
        defname   = 'Marcador %d',
        nonear    = 'No hay ningun marcador a menos de 1 m de la camara: ve a uno con siguiente/anterior para borrarlo',
    }
    B.MSG.navnoobj = 'No encuentro el avion que sigue la camara'
    B.MSG.hop = 'Grupo %d/%d: %s (%d)'
    B.MSG.gotobad = 'No existe el marcador %d (hay %d)'
    B.MSG.hopone = 'No hay otro grupo de aviones'
    B.MSG.noonboard = 'Onboard: %s no tiene camaras guardadas; colocala con los ejes y guardala con guardar marcador'
    B.M.MSG = B.MSG

    ---------------------------------------------------------------------------
    -- Vectores y cuaterniones (vec.lua, el mismo modulo que usa el resto del motor)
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

    loadModule('bm_world.lua')(B)   -- Objetos del mundo: lista por fotograma, objeto por id, el mas cercano, el que se mira y sus ejes.

    ---------------------------------------------------------------------------
    -- Estado
    ---------------------------------------------------------------------------
    B.idx = {}              -- clave de archivo -> marcador actual
    B.curMap = nil          -- mapa de la mision (lo manda el hook con cada orden de marcador)
    B.tr = nil              -- viaje a un marcador o a otro grupo en curso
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
    local wrote = false             -- la camara la ha colocado este modulo (lo consulta freecam.lua)
    B.shakeOff = nil            -- vaiven de la camara en mano aplicado ahora (freecam.lua): no cuenta como posicion de la camara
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

    loadModule('bm_track.lua')(B)   -- Seguimiento de objetivo: eleccion del grupo, punto al que apuntar, seguimiento fijo y datos del objetivo.

    loadModule('bm_groups.lua')(B)   -- Grupos de aviones cercanos: salto de grupo en F11 y datos de la vista y de los marcadores para Touch Portal.

    -- Un paso del viaje; true mientras sigue en curso
    local inRun = false
    function B.M.step(now)
        if B.clusterTick then                    -- v0.33.9: grupos de aviones repartidos entre fotogramas (bm_groups.lua)
            local okC, errC = pcall(B.clusterTick, now)
            if not okC then B.log('grupos (repartido): ' .. tostring(errC)) end
        end
        while #queue > 0 and not inRun do
            local c = table.remove(queue, 1)
            inRun = true
            local ok, e = pcall(run, c[1], c[2], c[3], c[4], c[5], c[6])
            inRun = false
            if not ok then B.log('marcadores: error en la orden ' .. tostring(c[1]) .. ': ' .. tostring(e)) end
        end
        if not B.tr then return false end
        local cam, _, _, hand = B.readCamera()
        if not cam then B.tr = nil; return false end
        local t = B.tr.dur > 0 and (now - B.tr.t0) / B.tr.dur or 1
        local done = t >= 1
        if done then t = 1 end
        local e = 1 - MO.H0(t)
        local p, q
        if B.tr.route then
            -- v0.18.0: recorrido (route.lua): la pose la da la curva; termina cuando lo dice el recorrido (en bucle, nunca)
            local okR, pr, qr, dr = pcall(B.tr.route.pose, now)
            if not okR or not pr then
                B.log('recorridos: error en la curva: ' .. tostring(pr)); B.tr = nil; return false
            end
            p, q, done = pr, qr, dr
        else
            if not B.tr.mo then B.tr.mo = B.newTravel(B.tr.a, B.tr.qa, B.tr.b, B.tr.qb, B.tr.dur, B.tr.t0, false) end
            p, q = MO.step(B.tr.mo, { p = B.tr.b.p, q = B.tr.qb }, now)
        end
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
        elseif B.tr.lvl then
            -- v0.14.1: viaje a un marcador de F11 con el nivelado (alabeo): el horizonte va recto en todo el viaje (antes solo llegaba
            -- recto y por el camino se torcia, y al llegar el nivelado lo enderezaba de golpe). Si salia torcido, se endereza suave en
            -- el primer 30 % del viaje
            local Ul = B.unit(B.sub({ x = 0, y = 1, z = 0 }, B.scale(F, F.y)))
            if Ul then
                local w = B.tr.lvlNow and 1 or math.min(1, t / 0.3)
                w = w * w * (3 - 2 * w)
                local Um = B.unit(B.add(B.scale(U, 1 - w), B.scale(Ul, w)))
                Um = Um and B.unit(B.sub(Um, B.scale(F, B.dot(F, Um))))
                if Um then U = Um end
            end
        end
        applyPose(cam, hand, p, F, U)
        if done then B.tr = nil; return false end
        return true
    end
    function B.M.cancel() if B.tr then B.tr = nil end end
    -- v0.18.0: pose de la camara para guardarla (sin el vaiven de la camara en mano): { p, q }
    function B.M.readPose()
        local cam, F, U = B.readCamera()
        if not cam then return nil end
        return { p = B.shakeOff and B.sub(cam.p, B.shakeOff) or cam.p, q = B.toQuat(F, U) }
    end
    -- v0.19.0: viaje a una pose del mundo (keyframe de un recorrido, route.lua), como a un marcador de F11 pero sin nivelar
    function B.M.goPose(p, F, U, dur)
        local cam, cF, cU = B.readCamera()
        if not cam then return false end
        local start = { p = B.shakeOff and B.sub(cam.p, B.shakeOff) or cam.p, F = cF, U = cU }
        B.tr = { kind = 'free', a = start, b = { p = p, F = F, U = U }, qa = B.toQuat(cF, cU), qb = B.toQuat(F, U), t0 = B.ctx.now(), dur = tonumber(dur) or 0 }
        B.tr.mo = B.newTravel(B.tr.a, B.tr.qa, B.tr.b, B.tr.qb, B.tr.dur, B.tr.t0, true)
        B.M.step(B.tr.t0)
        return true
    end
    -- v0.18.0: recorrido (route.lua) como viaje: rt.pose(now) -> p, q, terminado. A = segundos del viaje inicial (nivelado)
    function B.M.routeStart(rt, now, A)
        local lc = B.ctx.level and (tonumber(B.ctx.level()) or 0) or 0
        B.tr = { kind = 'free', route = rt, t0 = now, dur = math.max(0.5, tonumber(A) or 0), lvl = lc >= 2 }
        if B.tr.lvl then
            local _, F, U = B.readCamera()
            local Ul0 = F and B.unit(B.sub({ x = 0, y = 1, z = 0 }, B.scale(F, F.y)))
            B.tr.lvlNow = Ul0 ~= nil and B.dot(Ul0, U) > 0.99939
        end
        local tr = B.tr
        B.M.step(now)
        return tr
    end
    function B.M.reset()
        B.tr, B.idx, queue = nil, {}, {}
        B.trk = { ids = nil, seed = nil, nextT = 0, point = nil, members = nil, name = nil, hist = {}, view = B.trk.view, seedT = -1e9 }
    end
    function B.M.active() return B.tr ~= nil end
    function B.M.current() return B.tr end     -- el viaje en curso (para saber si es otro: freecam.lua)

    ---------------------------------------------------------------------------
    -- Orden (control.lua y el aviso de vista del hook): action = save | next | prev | goto | delete | enter | gonext | goprev ;
    -- kind = free | chase
    ---------------------------------------------------------------------------
    -- Las ordenes se ejecutan dentro del fotograma del motor, el mismo momento en que se mueve la camara en los viajes.
    -- n = numero del marcador ('goto')
    function B.M.command(action, kind, map, fov, duration, n)
        if tostring(action) == 'enter' then return run(action, kind, map, fov, duration, n) end
        queue[#queue + 1] = { action, kind, map, fov, duration, n }
        if #queue > 8 then table.remove(queue, 1) end
        return 'ok'
    end
    run = function(action, kind, map, fov, duration, nGo)
        action, kind = tostring(action), tostring(kind)
        if map ~= nil and tostring(map) ~= '' then B.curMap = tostring(map) end
        if action == 'gonext' or action == 'goprev' then
            local du = tonumber(duration) or 1
            if not B.finite(du) or du < 0 then du = 0 elseif du > 30 then du = 30 end
            B.hopGroup(action == 'gonext' and 1 or -1, du)
            return 'ok'
        end
        duration = tonumber(duration) or 1
        if not B.finite(duration) or duration < 0 then duration = 0 end
        if duration > 30 then duration = 30 end
        fov = tonumber(fov)
        if fov and not B.finite(fov) then fov = nil end
        if action == 'enter' then B.tr = nil; return 'ok' end
        -- v0.9.3: 'chase' = vista de avion (sustituye a la vista de objeto de DCS): los marcadores son los del tipo de avion seguido
        -- (los mismos archivos CameraObject\<tipo>.lua), en sus ejes; el viaje lo hace chase.lua
        local CHm = (kind == 'chase') and B.ctx.chase and B.ctx.chase() or nil
        if kind == 'chase' and not (CHm and CHm.active()) then kind = 'free'; CHm = nil end
        if kind ~= 'free' and kind ~= 'chase' then B.notifyFn(B.MSG.unsupported); return 'ok' end
        local cam, F, U = B.readCamera()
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
            if kind == 'chase' then
                local lp, lF, lU
                -- v0.16.2: la pose exacta de la vista de avion (antes, la camara leida: con el vaiven del soporte y, en un viraje, el giro
                -- de un fotograma, se guardaba girada)
                if CHm.localPose then lp, lF, lU = CHm.localPose() end
                if not lp then lp, lF, lU = B.worldToLocal(frame, cam.p, F, U) end
                B.log(string.format('marcadores: guardado en %s: camara a %.1f m del avion, local (%.1f, %.1f, %.1f)',
                    tostring(o.Name), math.sqrt(B.dot(B.sub(cam.p, frame.p), B.sub(cam.p, frame.p))), lp.x, lp.y, lp.z))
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
            if kind == 'chase' then
                -- la camara se puede haber movido con los ejes: se borra el marcador a menos de 1 m de la camara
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

        if kind == 'chase' and (action == 'next' or action == 'prev' or action == 'goto') then
            if n == 0 then B.notifyFn(B.MSG.none, nil, nil, 'bm 0 0 '); return 'ok' end
            local i
            if action == 'goto' then
                i = math.floor(tonumber(nGo) or 0)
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
        if action == 'next' or action == 'prev' or action == 'goto' then
            if n == 0 then B.notifyFn(B.MSG.none, nil, nil, 'bm 0 0 '); return 'ok' end
            local i
            if action == 'goto' then
                -- ir directamente al marcador N (1 = el primero guardado)
                i = math.floor(tonumber(nGo) or 0)
                if i < 1 or i > n then B.notifyFn(string.format(B.MSG.gotobad, i, n)); B.log(string.format('marcadores: no existe el marcador %d (hay %d)', i, n)); return 'ok' end
            elseif action == 'next' then i = cur and (cur % n + 1) or 1
            else i = cur and ((cur - 2) % n + 1) or n end
            local e = list[i]
            local target = B.poseFromFreeEntry(e)
            if not target then
                B.log(string.format('marcadores: el marcador %d de %s no es valido', i, path))
                B.idx[key] = i
                B.notifyFn(string.format(B.MSG.goto_, i, n, tostring(e.name) .. ' (no valido)'), nil, nil, string.format('bm %d %d %s', i, n, tostring(e.name)))
                return 'ok'
            end
            B.idx[key] = i
            -- v0.13.0: con el nivelado, el viaje llega ya nivelado (alabeo y, si se pide, cabeceo a 0; el seguimiento manda en el
            -- cabeceo): asi no se ve torcido al llegar ni hay que enderezarlo despues
            local lc = (kind == 'free' and B.ctx.level) and (tonumber(B.ctx.level()) or 0) or 0
            if lc > 0 then
                local tF, tU = target.F, target.U
                if lc % 2 == 1 and not B.trackWanted then tF = B.unit({ x = tF.x, y = 0, z = tF.z }) or tF end
                if lc >= 2 then tU = B.unit(B.sub({ x = 0, y = 1, z = 0 }, B.scale(tF, tF.y))) or tU
                else tU = B.unit(B.sub(tU, B.scale(tF, B.dot(tF, tU)))) or tU end
                target = { p = target.p, F = tF, U = tU }
            end
            -- (v0.16.2: sin el vaiven de la camara en mano en la posicion: freecam se lo vuelve a sumar durante el viaje)
            local start = { p = (B.shakeOff and kind == 'free') and B.sub(cam.p, B.shakeOff) or cam.p, F = F, U = U }
            B.tr = { kind = kind, a = start, b = target, qa = B.toQuat(start.F, start.U), qb = B.toQuat(target.F, target.U),
                   t0 = B.ctx.now(), dur = duration, lvl = lc >= 2 }
            if B.tr.lvl then      -- sale ya nivelada (menos de 2 grados de alabeo): recta desde el primer fotograma
                local Ul0 = B.unit(B.sub({ x = 0, y = 1, z = 0 }, B.scale(F, F.y)))
                B.tr.lvlNow = Ul0 ~= nil and B.dot(Ul0, U) > 0.99939
            end
            -- sale con la velocidad que llevaba la camara
            B.tr.mo = B.newTravel(B.tr.a, B.tr.qa, B.tr.b, B.tr.qb, duration, B.tr.t0, true)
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

    return B.M
end
