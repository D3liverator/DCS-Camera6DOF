-- Camera6DOF - bm_nav.lua   (entorno Export; lo carga bookmarks.lua)
-- Hecho por Deliverator. Se puede redistribuir citando la autoria; no se permite su uso comercial sin contacto previo con el autor.
-- Vistas y cambio de avion por nombre de grupo (Prefijo-N) con el comando nativo de DCS.
-- B = estado comun de bookmarks.lua y sus partes.
return function(B)

    -- Vistas y navegacion entre aviones por nombre de grupo (Prefijo-N)
    -- 'view': pulsa una vez el comando nativo de DCS de una vista. 'acnext' / 'acprev': va al avion siguiente / anterior del
    -- mismo prefijo en orden numerico de N, pulsando el comando nativo "siguiente avion" hasta que la camara siga al grupo destino.
    B.nav = nil        -- { target, prefix, codeN, codeP, dir, gap, nextT, presses, max, last }
    function B.groupInfo(o)
        local g = o.GroupName
        if type(g) ~= 'string' or g == '' then g = o.UnitName end
        if type(g) ~= 'string' or g == '' then return nil end
        local pre, n = g:match('^(.-)%-(%d+)$')
        if pre and pre ~= '' then return g, pre, tonumber(n) end
        return g, nil, nil
    end
    -- Objeto al que mira la camara (F2 y la vista de objeto apuntan a su avion): entre los objetos a menos de 400 m, el mas cercano
    -- a la linea de vista (angulo pequeno y cerca). Con aviones de distintos grupos en formacion, el mas cercano a la camara puede
    -- no ser el que sigue la vista. Si no hay ninguno delante, el mas cercano.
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
    -- para la vista de avion (chase.lua): el objeto al que mira la camara en F2
    function B.M.camTarget() return B.camNearest() end
    -- orden natural de los nombres ('#2 - X' antes que '#10 - Y'): los numeros se comparan como numeros
    local function natKey(s)
        return (tostring(s):lower():gsub('%d+', function(n) return string.format('%09d', tonumber(n) or 0) end))
    end
    -- Grupos de aeronaves sin el patron Prefijo-N: todos los grupos de aeronaves en orden natural de nombre; siguiente / anterior
    -- dan la vuelta al llegar al final
    function B.navTargetAny(curG, dir)
        local seen, list = {}, {}
        B.eachObject(function(k, o)
            if type(o) ~= 'table' or not B.finiteVec(o.Position) then return end
            local t = o.Type
            if type(t) ~= 'table' or t.level1 ~= 1 then return end
            local g = B.groupInfo(o)
            if g and not seen[g] then seen[g] = true; list[#list + 1] = { g = g, k = natKey(g) } end
        end)
        table.sort(list, function(a, b) return a.k < b.k end)
        if #list < 2 then return nil, #list end
        local cur
        for i, e in ipairs(list) do if e.g == curG then cur = i; break end end
        if not cur then return list[dir > 0 and 1 or #list], #list end
        local j = cur + (dir > 0 and 1 or -1)
        if j > #list then j = 1 elseif j < 1 then j = #list end
        return list[j], #list
    end
    function B.navTargetGroup(pre, curN, dir)
        local seen, list = {}, {}
        B.eachObject(function(k, o)
            if type(o) ~= 'table' or not B.finiteVec(o.Position) then return end
            local t = o.Type
            if type(t) == 'table' and t.level1 == 4 then return end
            local g, p, n = B.groupInfo(o)
            if p == pre and n and not seen[g] then seen[g] = true; list[#list + 1] = { g = g, n = n } end
        end)
        table.sort(list, function(a, b) if a.n ~= b.n then return a.n < b.n end return a.g < b.g end)
        local best
        if dir > 0 then
            for _, e in ipairs(list) do if e.n > curN then best = e; break end end
            best = best or list[1]
        else
            for i = #list, 1, -1 do if list[i].n < curN then best = list[i]; break end end
            best = best or list[#list]
        end
        return best, #list
    end
    -- after: comando que se pulsa una vez al terminar (llegar o rendirse). En la vista de objeto (Ctrl der.+F2) se navega con F2,
    -- porque alli volver a pulsar Ctrl der.+F2 recorre los marcadores del avion actual, y al final se vuelve a la vista de objeto
    local function navFinish()
        local a = B.nav and B.nav.after
        B.nav = nil
        if a and B.ctx.command then B.M.ownT = B.ctx.now(); pcall(B.ctx.command, a); B.log('navegacion: vuelta a la vista de origen (comando ' .. tostring(a) .. ')') end
    end
    function B.navStart(dir, codeN, codeP, gap, maxn, after)
        if B.nav then B.notifyFn(B.MSG.navbusy); return end
        codeN, codeP = tonumber(codeN), tonumber(codeP)
        after = tonumber(after); if not after or after <= 0 then after = nil end
        if not codeN or codeN <= 0 then B.notifyFn(B.MSG.navnocmd); B.log('navegacion: falta el comando "siguiente avion"'); return end
        if not codeP or codeP <= 0 then codeP = nil end
        gap = tonumber(gap); if not gap or not B.finite(gap) then gap = 0.4 end
        if gap < 0.05 then gap = 0.05 elseif gap > 3 then gap = 3 end
        maxn = math.floor(tonumber(maxn) or 60); if maxn < 1 then maxn = 1 elseif maxn > 500 then maxn = 500 end
        local id, o, d = B.camNearest()
        if not o then B.notifyFn(B.MSG.navnoobj); return end
        local g, pre, n = B.groupInfo(o)
        if not pre then
            -- el grupo no sigue el patron Prefijo-N: siguiente / anterior en el orden natural de los nombres de todos los grupos de
            -- aeronaves, pulsando el comando hasta que la vista siga a ese grupo (DCS solo sabe ir al siguiente en su orden: para el
            -- anterior se da la vuelta). Antes (hasta v0.7.2) era una pulsacion en el orden de DCS, y "anterior" no hacia nada.
            local tg, count = B.navTargetAny(g, dir)
            local code = (dir < 0 and codeP) or codeN
            if not g or not tg then
                -- sin nombres de grupo (o un solo grupo): una pulsacion en el orden de DCS
                if B.ctx.command then B.M.ownT = B.ctx.now(); pcall(B.ctx.command, code) end
                B.log(string.format('navegacion: sin grupos con nombre que ordenar (%d); una pulsacion del comando %s (orden de DCS)', count or 0, tostring(code)))
                if after then B.nav = { target = '', code = code, gap = gap, nextT = B.ctx.now() + gap, presses = 0, max = 0, last = g, after = after, once = true } end
                return
            end
            if tg.g == g then B.notifyFn(B.MSG.navnoany); return end
            B.nav = { target = tg.g, prefix = nil, code = code, gap = gap, nextT = 0, presses = 0, max = maxn, last = g, after = after }
            B.log(string.format('navegacion: de %s (id %s, %.1f m) a %s (orden de los nombres, %d grupos de aeronaves), comando %d', tostring(g), tostring(id), d or 0, tg.g, count, code))
            B.M.step(B.ctx.now())
            return
        end
        local tg, count = B.navTargetGroup(pre, n, dir)
        if not tg or tg.g == g then B.notifyFn(string.format(B.MSG.navnone, pre)); return end
        local code = (dir < 0 and codeP) or codeN
        B.nav = { target = tg.g, prefix = pre, code = code, gap = gap, nextT = 0, presses = 0, max = maxn, last = g, after = after }
        B.log(string.format('navegacion: de %s (id %s, %.1f m) a %s (%d grupos con prefijo %s), comando %d', g, tostring(id), d or 0, tg.g, count, pre, code))
        B.M.step(B.ctx.now())
    end
    function B.navTick(now)
        if not B.nav or now < B.nav.nextT then return end
        if B.nav.once then navFinish(); return end
        local id, o = B.camNearest()
        local g = o and B.groupInfo(o)
        if g then B.nav.last = g end
        if g == B.nav.target then
            B.log(string.format('navegacion: llegado a %s tras %d pulsaciones', g, B.nav.presses))
            B.notifyFn(string.format(B.MSG.navarr, g), nil, 0)
            navFinish()
            return
        end
        if B.nav.presses >= B.nav.max then
            B.log(string.format('navegacion: no se llego a %s tras %d pulsaciones (ultimo: %s)', B.nav.target, B.nav.presses, tostring(B.nav.last)))
            B.notifyFn(string.format(B.MSG.navfail, B.nav.target, B.nav.presses, tostring(B.nav.last)), nil, 0)
            navFinish()
            return
        end
        if B.ctx.command then B.M.ownT = B.ctx.now(); pcall(B.ctx.command, B.nav.code) end
        B.nav.presses = B.nav.presses + 1
        B.nav.nextT = now + B.nav.gap
        B.log(string.format('navegacion: pulsacion %d (ahora %s, destino %s)', B.nav.presses, tostring(B.nav.last), B.nav.target))
    end

end
