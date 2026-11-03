-- Camera6DOF - bm_groups.lua   (entorno Export; lo carga bookmarks.lua)
-- Hecho por Deliverator. Se puede redistribuir citando la autoria; no se permite su uso comercial sin contacto previo con el autor.
-- Grupos de aviones cercanos: salto de grupo en F11 y datos de la vista y de los marcadores para Touch Portal.
-- B = estado comun de bookmarks.lua y sus partes.
return function(B)

    -- Grupos de aviones/helicopteros cercanos entre si (mismo criterio que el seguimiento), en orden estable: prefijo del nombre de
    -- grupo, numero N y nombre. F11 + "avion siguiente/anterior" salta de grupo en grupo y fija ese grupo como objetivo del seguimiento.
    local function airClusters(radius)
        local list = {}
        B.eachObject(function(k, o)
            if type(o) ~= 'table' or type(o.Name) ~= 'string' or not B.finiteVec(o.Position) then return end
            local t = o.Type
            if not (type(t) == 'table' and t.level1 == 1) then return end
            local g, pre, n = B.groupInfo(o)
            g = g or ''                       -- nombre de grupo (o de unidad) del editor de misiones; nunca el tipo
            list[#list + 1] = { id = k, p = o.Position, g = g, pre = pre or g, n = n or 0,
                                u = (type(o.UnitName) == 'string') and o.UnitName or '', ty = o.Name }
        end)
        table.sort(list, function(a, b)
            if a.pre ~= b.pre then return a.pre < b.pre end
            if a.n ~= b.n then return a.n < b.n end
            if a.g ~= b.g then return a.g < b.g end
            return tostring(a.id) < tostring(b.id)
        end)
        local r2, used, out = radius * radius, {}, {}
        for i = 1, #list do
            if not used[i] then
                used[i] = true
                local bfs, qi, c = { i }, 1, { members = {}, byId = {} }
                while qi <= #bfs do
                    local cur = list[bfs[qi]]; qi = qi + 1
                    c.members[#c.members + 1] = cur; c.byId[cur.id] = true
                    for j = 1, #list do
                        if not used[j] then
                            local d = B.sub(list[j].p, cur.p)
                            if B.dot(d, d) <= r2 then used[j] = true; bfs[#bfs + 1] = j end
                        end
                    end
                end
                local sx, sy, sz = 0, 0, 0
                for _, m in ipairs(c.members) do sx, sy, sz = sx + m.p.x, sy + m.p.y, sz + m.p.z end
                local n = #c.members
                c.centre, c.name = { x = sx / n, y = sy / n, z = sz / n }, list[i].g
                out[#out + 1] = c
            end
        end
        return out
    end
    -- Plan de salto entre grupos (F11): grupos cercanos, el actual y los que tocan a la derecha (siguiente) y a la izquierda
    -- (anterior). Lo usan el salto y la vista previa del control remoto. Devuelve cl, cur, siguiente, anterior, pos (1..n de
    -- izquierda a derecha); siguiente / anterior son nil con menos de dos grupos.
    local function hopPlan(cam, F)
        local cl = airClusters(B.trackRadius or 100)
        local n = #cl
        if n == 0 then return nil end
        -- grupo actual: el que se sigue (si hay objetivo fijado o seguimiento activo) o el mas cercano a la camara
        local cur
        if B.trk.force or (B.trackWanted and B.trk.seed) then
            local id = B.trk.force or B.trk.seed
            for i, c in ipairs(cl) do if c.byId[id] then cur = i; break end end
        end
        if not cur then
            local bd = 1e30
            for i, c in ipairs(cl) do
                for _, m in ipairs(c.members) do
                    local d = B.sub(m.p, cam.p); d = B.dot(d, d)
                    if d < bd then bd, cur = d, i end
                end
            end
        end
        if n < 2 then return cl, cur end
        -- Orden en pantalla: siguiente = el grupo mas cercano A LA DERECHA del actual, anterior = A LA IZQUIERDA (angulo horizontal
        -- visto desde la camara). Si no queda ninguno hacia ese lado, se da la vuelta al del extremo contrario.
        local up = { x = 0, y = 1, z = 0 }
        local function hdir(v) return B.unit({ x = v.x, y = 0, z = v.z }) end
        local a = hdir(B.sub(cl[cur].centre, cam.p)) or hdir(F) or { x = 1, y = 0, z = 0 }
        local function rel(c)                                   -- grados a la derecha (+) o izquierda (-) del grupo actual
            local b = hdir(B.sub(c.centre, cam.p))
            if not b then return 0 end
            return -math.deg(math.atan2(B.dot(B.cross(a, b), up), B.dot(a, b)))
        end
        local nxt, prv
        do
            local best, bestA, far, farA = nil, 1e9, nil, 1e9
            for i, c in ipairs(cl) do
                if i ~= cur then
                    local r = rel(c)
                    if r > 0 and r < bestA then best, bestA = i, r end
                    if r < farA then far, farA = i, r end            -- el mas a la izquierda, para dar la vuelta
                end
            end
            nxt = best or far
        end
        do
            local best, bestA, far, farA = nil, -1e9, nil, -1e9
            for i, c in ipairs(cl) do
                if i ~= cur then
                    local r = rel(c)
                    if r < 0 and r > bestA then best, bestA = i, r end
                    if r > farA then far, farA = i, r end            -- el mas a la derecha, para dar la vuelta
                end
            end
            prv = best or far
        end
        -- numeracion de izquierda a derecha, para el aviso "Grupo i/n"
        local order = {}
        for i, c in ipairs(cl) do order[#order + 1] = { i = i, r = (i == cur) and 0 or rel(c) } end
        table.sort(order, function(x, y) return x.r < y.r end)
        local pos = {}
        for k, o in ipairs(order) do pos[o.i] = k end
        return cl, cur, nxt, prv, pos
    end
    function B.hopGroup(dir, duration)
        local cam, F, U, hand = B.readCamera()
        if not cam then B.notifyFn(B.MSG.nocamera); return end
        local cl, cur, nxt, prv, pos = hopPlan(cam, F)
        if not cl then B.notifyFn(B.MSG.navnoobj); return end
        local n = #cl
        if n < 2 then B.notifyFn(B.MSG.hopone); return end
        local ni = (dir > 0) and nxt or prv
        local from, to = cl[cur], cl[ni]
        local ci, cn = pos[cur], pos[ni]
        -- la camara se queda donde esta: solo gira hacia el nuevo grupo
        local cpos = B.shakeOff and B.sub(cam.p, B.shakeOff) or cam.p
        local Fd = B.unit(B.sub(to.centre, cpos)) or F
        local Ud = B.unit(B.sub({ x = 0, y = 1, z = 0 }, B.scale(Fd, Fd.y))) or B.unit(B.sub(U, B.scale(Fd, B.dot(Fd, U)))) or U
        local start = { p = cam.p, F = F, U = U }
        local target = { p = cpos, F = Fd, U = Ud }
        B.trk.force, B.trk.ids, B.trk.nextT = to.members[1].id, nil, 0
        B.trk.forceUntil = (not B.trk.sticky and B.trackHopHold > 0) and (B.ctx.now() + B.trackHopHold) or nil
        B.tr = { kind = 'free', a = start, b = target, qa = B.toQuat(F, U), qb = B.toQuat(Fd, Ud), t0 = B.ctx.now(), dur = duration, settle = 3, level = true }
        B.tr.mo = B.newTravel(start, B.tr.qa, target, B.tr.qb, duration, B.tr.t0, true)
        B.log(string.format('saltar de grupo (%s): %d/%d %s (%d aviones) -> %d/%d %s (%d aviones), de izquierda a derecha', dir > 0 and 'derecha' or 'izquierda',
            ci, n, tostring(from.name), #from.members, cn, n, tostring(to.name), #to.members))
        B.M.step(B.tr.t0)
        B.notifyFn(string.format(B.MSG.hop, cn, n, tostring(to.name), #to.members), nil, duration, string.format('grp %d %d %s', cn, n, tostring(to.name)))
    end

    -- Datos para el control remoto (Touch Portal): la aeronave / grupo que se ve y a cual iria "avion siguiente / anterior".
    -- mode 'free' (F11): grupos de aviones cercanos entre si, en el orden del salto de grupo (derecha / izquierda en pantalla).
    -- mode 'ext' (F2, Ctrl der.+F2): el objeto mas cercano a la camara y los grupos Prefijo-N siguiente / anterior (orden numerico).
    -- Los nombres son SIEMPRE los del editor de misiones (nombre de grupo y de unidad), nunca el tipo de aeronave.
    local function groupCount(g)
        local n = 0
        if not g or g == '' then return 0 end
        B.eachObject(function(k, o)
            if type(o) == 'table' and B.finiteVec(o.Position) and B.groupInfo(o) == g then
                local t = o.Type
                if not (type(t) == 'table' and t.level1 == 4) then n = n + 1 end
            end
        end)
        return n
    end
    function B.M.viewInfo(mode)
        local cam, F = B.readCamera()
        if not cam then return nil end
        local r = { group = '', unit = '', type = '', n = 0, next = '', next_n = 0, prev = '', prev_n = 0 }
        if mode == 'free' then
            local cl, cur, nxt, prv = hopPlan(cam, F)
            if not cl or not cur then return r end
            local c = cl[cur]
            local best, bd = nil, 1e30
            for _, m in ipairs(c.members) do
                local d = B.sub(m.p, cam.p); d = B.dot(d, d)
                if d < bd then best, bd = m, d end
            end
            r.group, r.n = c.name or '', #c.members
            if best then r.unit, r.type = best.u or '', best.ty or '' end
            if nxt then r.next, r.next_n = cl[nxt].name or '', #cl[nxt].members end
            if prv then r.prev, r.prev_n = cl[prv].name or '', #cl[prv].members end
            return r
        end
        local id, o = B.camNearest()
        if not o then return r end
        local g, pre, num = B.groupInfo(o)
        r.group = g or ''
        r.unit = (type(o.UnitName) == 'string') and o.UnitName or ''
        r.type = (type(o.Name) == 'string') and o.Name or ''
        r.n = groupCount(g)
        local tn, tp
        if pre then
            tn, tp = B.navTargetGroup(pre, num, 1), B.navTargetGroup(pre, num, -1)
        elseif g then
            tn, tp = B.navTargetAny(g, 1), B.navTargetAny(g, -1)       -- sin patron: orden natural de los nombres
        end
        if tn and tn.g ~= g then r.next, r.next_n = tn.g, groupCount(tn.g) end
        if tp and tp.g ~= g then r.prev, r.prev_n = tp.g, groupCount(tp.g) end
        return r
    end

    -- Vista previa de marcadores para el control remoto: el actual y a cual irian "marcador siguiente / anterior".
    -- F11: el indice que lleva el mod (sin ninguno aun: siguiente = 1, anterior = el ultimo, como al pulsar).
    -- Vista de objeto: el salto lo hace DCS, asi que el actual es el marcador en el que esta la camara (a menos de 2 m) o, si
    -- se ha movido, el ultimo en el que estuvo. Los archivos se releen solo cuando cambian.
    local listCache = {}
    local function cachedList(path)
        local okM, m = pcall(B.lfs.attributes, path, 'modification')
        local okS, sz = pcall(B.lfs.attributes, path, 'size')
        m, sz = okM and m or nil, okS and sz or nil
        local c = listCache[path]
        if c and c.m == m and c.sz == sz then return c.list end
        local list = B.loadList(path) or {}
        if m or sz then listCache[path] = { m = m, sz = sz, list = list } end   -- sin datos del archivo (no existe): se relee
        return list
    end
    function B.M.bmPreview(layer)
        local r = { n = 0, cur = 0, next_i = 0, next = '', prev_i = 0, prev = '' }
        local list, cur, key
        if layer == 'free' then
            if not B.curMap then return r end
            key = 'f:' .. B.curMap
            list = cachedList(B.M.freePath(B.curMap))
            cur = B.idx[key]
        elseif layer == 'object' then
            local cam, F, U = B.readCamera()
            if not cam then return r end
            local o
            if B.objId then o = B.getObject(B.objId) end
            if not o then local _; _, o = B.nearest(cam.p) end
            if not o or type(o.Name) ~= 'string' then return r end
            key = 'o:' .. o.Name
            list = cachedList(B.M.objectPath(o.Name))
            local frame = B.objFrame(o)
            if frame then
                local lp = B.worldToLocal(frame, cam.p, F, U)
                local bestI, bestD = nil, 4          -- 2 m (distancia al cuadrado)
                for i, e in ipairs(list) do
                    local t = B.poseFromObjectEntry(e)
                    if t then
                        local d = B.sub(t.p, lp); d = B.dot(d, d)
                        if d < bestD then bestI, bestD = i, d end
                    end
                end
                if bestI then B.objLast[key] = bestI end
            end
            cur = B.objLast[key]
        elseif layer == 'chase' then
            -- v0.9.6: vista de avion en modo onboard: los marcadores del tipo de avion seguido (los que recorren siguiente / anterior)
            local CHm = B.ctx.chase and B.ctx.chase()
            local cid = CHm and CHm.active() and CHm.ref()
            local o = cid and B.getObject(cid)
            if not o or type(o.Name) ~= 'string' then return r end
            key = 'o:' .. o.Name
            list = cachedList(B.M.objectPath(o.Name))
            cur = B.idx[key]
        else
            return r
        end
        local n = #list
        r.n = n
        if n == 0 then return r end
        if cur and (cur < 1 or cur > n) then cur = nil end
        r.cur = cur or 0
        r.next_i = cur and (cur % n + 1) or 1
        r.prev_i = cur and ((cur - 2) % n + 1) or n
        r.next = tostring(list[r.next_i].name or '')
        r.prev = tostring(list[r.prev_i].name or '')
        return r
    end

end
