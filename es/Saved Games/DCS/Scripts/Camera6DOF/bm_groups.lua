-- Camera6DOF - bm_groups.lua   (motor del mod; lo carga bookmarks.lua)
-- Hecho por Deliverator. Se puede redistribuir citando la autoria; no se permite su uso comercial sin contacto previo con el autor.
-- Grupos de aviones cercanos: salto de grupo en F11 y datos de la vista y de los marcadores para Touch Portal.
-- B = estado comun de bookmarks.lua y sus partes.
return function(B)

    -- Grupos de aviones/helicopteros cercanos entre si (mismo criterio que el seguimiento), en orden estable: prefijo del nombre de
    -- grupo, numero N y nombre. F11 + "avion siguiente/anterior" salta de grupo en grupo y fija ese grupo como objetivo del seguimiento.
    -- v0.33.9: con 'step' (coroutine.yield) el calculo se reparte entre fotogramas: se llama cada SLICE aviones (ver B.clusterTick).
    local SLICE = 40
    local GI = {}                                  -- grupo -> { prefijo, numero } (los nombres no cambian: se analizan una vez)
    local function airClusters(radius, step)
        local raw = {}
        B.eachObject(function(k, o) raw[#raw + 1] = k; raw[#raw + 1] = o end)
        local list = {}
        for r = 1, #raw, 2 do
            local k, o = raw[r], raw[r + 1]
            if B.ctx.isAircraft(o) and B.finiteVec(o.Position) then
                local g = o.GroupName
                if type(g) ~= 'string' or g == '' then g = o.UnitName end
                local gi = type(g) == 'string' and GI[g]
                if type(g) == 'string' and not gi then
                    local _, pre, n = B.groupInfo(o)
                    gi = { pre, n }
                    GI[g] = gi
                end
                if type(g) ~= 'string' or g == '' then g = ''; gi = { nil, nil } end   -- (nombre de grupo o de unidad del editor; nunca el tipo)
                list[#list + 1] = { id = k, p = o.Position, g = g, pre = gi[1] or g, n = gi[2] or 0, sid = tostring(k),
                                    u = (type(o.UnitName) == 'string') and o.UnitName or '', ty = o.Name }
            end
            if step and r % (2 * SLICE) == 1 and r > 1 then step() end
        end
        table.sort(list, function(a, b)
            if a.pre ~= b.pre then return a.pre < b.pre end
            if a.n ~= b.n then return a.n < b.n end
            if a.g ~= b.g then return a.g < b.g end
            return a.sid < b.sid
        end)
        if step then step() end
        -- v0.33.8: rejilla de celdas de 'radius' m: cada avion solo se compara con los de su celda y las 26 vecinas (antes, con todos:
        -- con cientos de aviones costaba decenas de ms cada medio segundo, un tiron). Mismo resultado: los vecinos se anaden en el
        -- orden de la lista, como antes.
        local r2, used, out = radius * radius, {}, {}
        local cs = math.max(radius, 1)
        local grid, cell = {}, {}
        local floor = math.floor
        for i = 1, #list do
            local p = list[i].p
            local cx, cy, cz = floor(p.x / cs), floor(p.y / cs), floor(p.z / cs)
            cell[i] = { cx, cy, cz }
            if step and i % SLICE == 0 then step() end
            local key = (cx + 50000) * 1e10 + (cy + 50000) * 1e5 + (cz + 50000)   -- (numero: sin crear textos)
            local g = grid[key]
            if not g then g = {}; grid[key] = g end
            g[#g + 1] = i
        end
        local cand = {}
        for i = 1, #list do
            if step and i % SLICE == 0 then step() end
            if not used[i] then
                used[i] = true
                local bfs, qi, c = { i }, 1, { members = {}, byId = {} }
                while qi <= #bfs do
                    local ci = bfs[qi]; qi = qi + 1
                    local cur = list[ci]
                    c.members[#c.members + 1] = cur; c.byId[cur.id] = true
                    local px, py, pz = cur.p.x, cur.p.y, cur.p.z
                    local cc = cell[ci]
                    local nc = 0
                    for dx = -1, 1 do for dy = -1, 1 do for dz = -1, 1 do
                        local g = grid[(cc[1] + dx + 50000) * 1e10 + (cc[2] + dy + 50000) * 1e5 + (cc[3] + dz + 50000)]
                        if g then
                            for _, j in ipairs(g) do
                                if not used[j] then
                                    local q = list[j].p
                                    local ex, ey, ez = q.x - px, q.y - py, q.z - pz
                                    if ex * ex + ey * ey + ez * ez <= r2 then nc = nc + 1; cand[nc] = j end
                                end
                            end
                        end
                    end end end
                    if nc > 0 then
                        for k = #cand, nc + 1, -1 do cand[k] = nil end
                        table.sort(cand)
                        for k = 1, nc do local j = cand[k]; if not used[j] then used[j] = true; bfs[#bfs + 1] = j end end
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
    -- v0.33.9: grupos para los datos de la vista (Touch Portal, cada 0,5 s): se calculan repartidos entre fotogramas (B.clusterTick, cada
    -- fotograma desde B.M.step) y se usa el ultimo terminado; con cientos de aviones el calculo entero de golpe era un tiron de varios
    -- ms. El salto de grupo (un boton) los calcula al momento, con las posiciones de ese fotograma.
    local CJ = { co = nil, res = nil, t = -1e9, r = nil, t0 = nil }
    local function clusterResume()
        local ok, res = coroutine.resume(CJ.co)
        if not ok then CJ.co = nil; B.log('grupos (repartido): ' .. tostring(res)); return end
        if coroutine.status(CJ.co) == 'dead' then
            CJ.co = nil
            if type(res) == 'table' then CJ.res, CJ.t = res, CJ.t0 end
        end
    end
    local function clustersCached(radius, now)
        -- el calculo nuevo empieza aqui (su primer trozo lee la lista de objetos: la misma que usan en este fotograma los datos de
        -- la vista y la eleccion de Touch Portal) y sigue en los fotogramas siguientes (B.clusterTick)
        if not CJ.co and now - CJ.t >= 0.5 and type(coroutine) == 'table' then
            CJ.r, CJ.t0 = radius, now
            CJ.co = coroutine.create(function() return airClusters(radius, coroutine.yield) end)
            clusterResume()
        end
        if CJ.res and CJ.r == radius and now - CJ.t < 2 then return CJ.res end
        local res = airClusters(radius)                         -- (la primera vez, o si hace mucho: de golpe)
        CJ.res, CJ.r, CJ.t = res, radius, now
        return res
    end
    function B.clusterTick()
        if CJ.co then clusterResume() end
    end
    local function hopPlan(cam, F, cached)
        local cl = cached and clustersCached(B.trackRadius or 100, B.ctx.now()) or airClusters(B.trackRadius or 100)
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
            local px, py, pz = cam.p.x, cam.p.y, cam.p.z
            for i, c in ipairs(cl) do
                for _, m in ipairs(c.members) do
                    local q = m.p
                    local dx, dy, dz = q.x - px, q.y - py, q.z - pz
                    local d = dx * dx + dy * dy + dz * dz
                    if d < bd then bd, cur = d, i end
                end
            end
        end
        if n < 2 then return cl, cur end
        -- Orden en pantalla: siguiente = el grupo mas cercano A LA DERECHA del actual, anterior = A LA IZQUIERDA (angulo horizontal
        -- visto desde la camara). Si no queda ninguno hacia ese lado, se da la vuelta al del extremo contrario.
        -- (v0.33.9: el angulo de cada grupo se calcula una vez y sin crear tablas: atan2 no cambia al escalar los dos vectores)
        local function hdir(v) return B.unit({ x = v.x, y = 0, z = v.z }) end
        local a = hdir(B.sub(cl[cur].centre, cam.p)) or hdir(F) or { x = 1, y = 0, z = 0 }
        local ax, az = a.x, a.z
        local px, pz = cam.p.x, cam.p.z
        local R = {}
        for i, c in ipairs(cl) do
            local bx, bz = c.centre.x - px, c.centre.z - pz
            if bx * bx + bz * bz < 1e-18 then R[i] = 0
            else R[i] = -math.deg(math.atan2(az * bx - ax * bz, ax * bx + az * bz)) end
        end
        local nxt, prv
        do
            local best, bestA, far, farA = nil, 1e9, nil, 1e9
            for i = 1, n do
                if i ~= cur then
                    local r = R[i]
                    if r > 0 and r < bestA then best, bestA = i, r end
                    if r < farA then far, farA = i, r end            -- el mas a la izquierda, para dar la vuelta
                end
            end
            nxt = best or far
        end
        do
            local best, bestA, far, farA = nil, -1e9, nil, -1e9
            for i = 1, n do
                if i ~= cur then
                    local r = R[i]
                    if r < 0 and r > bestA then best, bestA = i, r end
                    if r > farA then far, farA = i, r end            -- el mas a la derecha, para dar la vuelta
                end
            end
            prv = best or far
        end
        if cached then return cl, cur, nxt, prv end          -- (los datos de la vista no necesitan la numeracion)
        -- numeracion de izquierda a derecha, para el aviso "Grupo i/n"
        local order = {}
        for i, c in ipairs(cl) do order[#order + 1] = { i = i, r = (i == cur) and 0 or R[i] } end
        table.sort(order, function(x, y) return x.r < y.r end)
        local pos = {}
        for k, o in ipairs(order) do pos[o.i] = k end
        return cl, cur, nxt, prv, pos
    end
    function B.hopGroup(dir, duration)
        local cam, F, U = B.readCamera()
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
    -- Los nombres son SIEMPRE los del editor de misiones (nombre de grupo y de unidad), nunca el tipo de aeronave.
    function B.M.viewInfo(mode)
        local cam, F = B.readCamera()
        if not cam then return nil end
        local r = { group = '', unit = '', type = '', n = 0, next = '', next_n = 0, prev = '', prev_n = 0 }
        if mode == 'free' then
            local cl, cur, nxt, prv = hopPlan(cam, F, true)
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
        return r
    end

    -- Vista previa de marcadores para el control remoto: el actual y a cual irian "marcador siguiente / anterior" (F11 o, en la vista
    -- de avion onboard, las camaras del avion): el indice que lleva el mod (sin ninguno aun: siguiente = 1, anterior = el ultimo, como
    -- al pulsar). Los archivos se releen solo cuando cambian.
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
    -- v0.12.0: para la seleccion de Touch Portal (control.lua)
    B.M.cachedList = cachedList
    function B.M.curMap() return B.curMap end
    -- aeronaves del mundo { id, o } con la lista del fotograma (la misma que el salto de grupo y los datos de la vista)
    -- v0.45.1: una sola vez por fotograma (la piden la vista de avion, la seleccion de Touch Portal y el foco): la misma tabla para
    -- todos, que no deben cambiarle el orden ni quitarle entradas
    local acFrame = { no = -1, t = -1e9, list = nil }
    function B.M.aircraftList()
        local no, now = B.frameNo and B.frameNo() or nil, B.ctx.now()
        if no and acFrame.list and acFrame.no == no and now - acFrame.t < 0.1 then return acFrame.list end
        local r = {}
        B.eachObject(function(k, o)
            if B.ctx.isAircraft(o) and B.finiteVec(o.Position) then r[#r + 1] = { id = k, o = o } end
        end)
        acFrame.no, acFrame.t, acFrame.list = no or -1, now, r
        return r
    end
    function B.M.curIdx(key) return B.idx[key] end
    function B.M.tracking() return B.trackWanted, B.trk.sticky and true or false, B.trk.ids end
    function B.M.bmPreview(layer)
        local r = { n = 0, cur = 0, next_i = 0, next = '', prev_i = 0, prev = '' }
        local list, cur, key
        if layer == 'free' then
            if not B.curMap then return r end
            key = 'f:' .. B.curMap
            list = cachedList(B.M.freePath(B.curMap))
            cur = B.idx[key]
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
