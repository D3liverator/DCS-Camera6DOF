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
    function B.camNearest()
        local cam = B.readCamera()
        if not cam then return nil end
        local id, o, d = B.nearest(cam.p)
        return id, o, d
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
            -- el grupo no sigue el patron Prefijo-N: se pasa al siguiente en el orden de DCS (una pulsacion)
            local code = (dir < 0 and codeP) or codeN
            if dir < 0 and not codeP then
                local t = B.ctx.now()
                if t - (B.M._nopatT or -1e9) >= 5 then B.M._nopatT = t; B.notifyFn(string.format(B.MSG.navnopat, tostring(o.UnitName or o.Name), tostring(g))) end
                return
            end
            if B.ctx.command then B.M.ownT = B.ctx.now(); pcall(B.ctx.command, code) end
            B.log('navegacion: ' .. tostring(g) .. ' no sigue el patron Prefijo-N; una pulsacion del comando ' .. tostring(code) .. ' (orden de DCS)')
            if after then B.nav = { after = after, target = '', code = code, gap = gap, nextT = B.ctx.now() + gap, presses = 0, max = 0, last = g, once = true } end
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
