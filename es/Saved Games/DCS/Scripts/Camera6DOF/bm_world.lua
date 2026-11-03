-- Camera6DOF - bm_world.lua   (entorno Export; lo carga bookmarks.lua)
-- Hecho por Deliverator. Se puede redistribuir citando la autoria; no se permite su uso comercial sin contacto previo con el autor.
-- Objetos del mundo: lista por fotograma, objeto por id, el mas cercano, el que se mira, su grupo y sus ejes.
-- B = estado comun de bookmarks.lua y sus partes.
return function(B)

    ---------------------------------------------------------------------------
    -- Objetos del mundo (Object local camera sigue a un objeto)
    ---------------------------------------------------------------------------
    -- La lista de objetos del mundo se pide como mucho una vez por fotograma (M.newFrame la invalida): en un fotograma la
    -- piden varias funciones (seguimiento, datos de vista para el control remoto, marcadores) y en misiones grandes es cara.
    local objCache, frameNo = nil, 0
    function B.M.newFrame() frameNo = frameNo + 1 end
    function B.eachObject(fn)
        if type(LoGetWorldObjects) ~= 'function' then return false end
        local objs
        if objCache and objCache.f == frameNo and B.ctx.now() - objCache.t < 0.1 then
            objs = objCache.objs
        else
            local ok, o = pcall(LoGetWorldObjects)
            if not ok or type(o) ~= 'table' then objCache = nil; return false end
            objs = o
            objCache = { f = frameNo, t = B.ctx.now(), objs = objs }
        end
        for k, v in pairs(objs) do
            if type(v) == 'table' and v.Position == nil and next(v) ~= nil and type(select(2, next(v))) == 'table' then
                for k2, v2 in pairs(v) do fn(k2, v2) end      -- agrupado por categoria
            else
                fn(k, v)
            end
        end
        return true
    end
    local function snapshotGet(id)
        local found
        B.eachObject(function(k, o) if k == id then found = o end end)
        return found
    end
    -- LoGetObjectById es mucho mas barato que pedir todos los objetos del mundo. La primera vez se comprueba que
    -- devuelve lo mismo que la lista completa (nombre, posicion y orientacion); si no, se usa siempre la lista.
    B.byId = 'untested'             -- 'ok' | 'bad' | 'untested'
    local function usableObject(o)
        return type(o) == 'table' and type(o.Name) == 'string' and B.finiteVec(o.Position)
            and (type(o.PositionAsMatrix) == 'table' or (tonumber(o.Heading) and tonumber(o.Pitch) and tonumber(o.Bank))) and true or false
    end
    local function probeById(id, ref)
        -- ref = el objeto segun la lista completa; se compara y se mide el coste de las dos vias
        local ok, o = pcall(LoGetObjectById, id)
        local fields = {}
        if ok and type(o) == 'table' then for k in pairs(o) do fields[#fields + 1] = tostring(k) end end
        table.sort(fields)
        local same = ok and usableObject(o) and ref ~= nil and o.Name == ref.Name
        local d = 0
        if same then d = math.sqrt(B.dot(B.sub(o.Position, ref.Position), B.sub(o.Position, ref.Position))); same = d < 1 end
        local N, t0 = 20, os.clock()
        for _ = 1, N do pcall(LoGetObjectById, id) end
        local tById = (os.clock() - t0) / N * 1000
        local count = 0
        t0 = os.clock()
        for _ = 1, 5 do count = 0; B.M.newFrame(); B.eachObject(function() count = count + 1 end) end
        local tAll = (os.clock() - t0) / 5 * 1000
        B.byId = same and 'ok' or 'bad'
        B.log(string.format('marcadores: LoGetObjectById %s | campos: %s | diferencia de posicion con la lista: %.2f m | coste por llamada: %.3f ms frente a %.3f ms de la lista (%d objetos)',
            same and 'VALIDO (se usa)' or 'NO valido (se usa la lista completa)', table.concat(fields, ','), d, tById, tAll, count))
    end
    function B.getObject(id)
        if B.byId ~= 'bad' and type(LoGetObjectById) == 'function' then
            if B.byId == 'untested' then
                local ref = snapshotGet(id)
                if ref then probeById(id, ref); return ref end
                return nil
            end
            local ok, o = pcall(LoGetObjectById, id)
            if ok and usableObject(o) then return o end
        end
        return snapshotGet(id)
    end
    function B.nearest(camP, skip)
        local best, bid, bd = nil, nil, 1e30
        B.eachObject(function(k, o)
            if k == skip then return end
            if type(o) ~= 'table' or type(o.Name) ~= 'string' or not B.finiteVec(o.Position) then return end
            local t = o.Type
            if type(t) == 'table' and t.level1 == 4 then return end     -- armas: no
            local d = B.dot(B.sub(o.Position, camP), B.sub(o.Position, camP))
            if d < bd then best, bid, bd = o, k, d end
        end)
        return bid, best, math.sqrt(bd)
    end

    -- Sistema de ejes del objeto (x adelante, y arriba, z derecha), todo en ejes del mundo.
    -- v0.9.5: de Heading / Pitch / Bank. La PositionAsMatrix que da LoGetObjectById no vale: en las grabaciones del 3-11 su tercera
    -- componente repite la segunda (x = (Fx, Fy, Fy)...) y su eje x no va hacia donde vuela el avion (coseno medio 0,25 con la
    -- velocidad, frente a 0,995 de Heading / Pitch); la camara onboard y el "detras" de la persecucion salian girados. La matriz
    -- solo se usa si faltan Heading / Pitch / Bank y parece una rotacion de verdad.
    local warnedFrame = false
    function B.objFrame(o)
        if type(o) ~= 'table' or not B.finiteVec(o.Position) then return nil end
        local h, p, b = tonumber(o.Heading), tonumber(o.Pitch), tonumber(o.Bank)
        local F, U
        if h and p and b and B.finite(h) and B.finite(p) and B.finite(b) then
            F = { x = math.cos(p) * math.cos(h), y = math.sin(p), z = math.cos(p) * math.sin(h) }
            local up = B.unit(B.sub({ x = 0, y = 1, z = 0 }, B.scale(F, F.y))) or { x = 1, y = 0, z = 0 }
            U = B.rot(up, F, b)
        else
            local m = o.PositionAsMatrix
            if type(m) == 'table' and B.finiteVec(m.x) and B.finiteVec(m.y) and math.abs(B.dot(m.x, m.x) - 1) < 0.02
               and math.abs(B.dot(m.y, m.y) - 1) < 0.02 and math.abs(B.dot(m.x, m.y)) < 0.02 then
                F = B.unit(m.x)
                U = F and B.unit(B.sub(m.y, B.scale(F, B.dot(F, m.y))))
            elseif not warnedFrame then
                warnedFrame = true
                B.log('AVISO marcadores: el objeto no trae Heading / Pitch / Bank ni una PositionAsMatrix valida; no se puede saber su orientacion')
            end
        end
        if not F or not U then return nil end
        return { p = o.Position, x = F, y = U, z = B.cross(F, U) }
    end
    B.M.objFrame = B.objFrame

    function B.worldToLocal(fr, p, F, U)
        local d = B.sub(p, fr.p)
        local function L(v) return { x = B.dot(v, fr.x), y = B.dot(v, fr.y), z = B.dot(v, fr.z) } end
        return L(d), L(F), L(U)
    end
    function B.localToWorld(fr, lp, lF, lU)
        local function W(v) return B.add(B.add(B.scale(fr.x, v.x), B.scale(fr.y, v.y)), B.scale(fr.z, v.z)) end
        return B.add(fr.p, W(lp)), W(lF), W(lU)
    end
    B.M.worldToLocal, B.M.localToWorld = B.worldToLocal, B.localToWorld

    -- Grupo de un objeto (nombre del editor de misiones; sin grupo, el de la unidad) y su patron Prefijo-N si lo tiene
    function B.groupInfo(o)
        local g = o.GroupName
        if type(g) ~= 'string' or g == '' then g = o.UnitName end
        if type(g) ~= 'string' or g == '' then return nil end
        local pre, n = g:match('^(.-)%-(%d+)$')
        if pre and pre ~= '' then return g, pre, tonumber(n) end
        return g, nil, nil
    end
    -- Objeto al que mira la camara: entre los objetos a menos de 400 m, el mas cercano a la linea de vista (angulo pequeno y cerca).
    -- Con aviones de distintos grupos en formacion, el mas cercano a la camara puede no ser el que se mira. Si no hay ninguno
    -- delante, el mas cercano.
    function B.camNearest()
        local cam, F = B.readCamera()
        if not cam then return nil end
        local bid, bo, bs, bd = nil, nil, 1e30, nil
        B.eachObject(function(k, o)
            if type(o) ~= 'table' or type(o.Name) ~= 'string' or not B.finiteVec(o.Position) then return end
            local t = o.Type
            if type(t) == 'table' and t.level1 == 4 then return end
            local v = B.sub(o.Position, cam.p)
            local d = math.sqrt(B.dot(v, v))
            if d > 400 or d < 0.5 then return end
            local c = B.dot(v, F) / d
            if c < 0.5 then return end                                -- detras o muy de lado (mas de 60 grados)
            local score = (1 - c) * 50 + d / 400                     -- sobre todo el angulo; la distancia desempata
            if score < bs then bid, bo, bs, bd = k, o, score, d end
        end)
        if bo then return bid, bo, bd end
        local id, o, d = B.nearest(cam.p)
        return id, o, d
    end
    -- para la vista de avion (chase.lua): el objeto al que mira la camara (avion siguiente / anterior fuera de F11)
    function B.M.camTarget() return B.camNearest() end

end
