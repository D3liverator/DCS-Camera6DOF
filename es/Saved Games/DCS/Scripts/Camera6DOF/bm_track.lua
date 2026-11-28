-- Camera6DOF - bm_track.lua   (motor del mod; lo carga bookmarks.lua)
-- Hecho por Deliverator. Se puede redistribuir citando la autoria; no se permite su uso comercial sin contacto previo con el autor.
-- Seguimiento de objetivo: eleccion del grupo, punto al que apuntar, seguimiento fijo y datos del objetivo.
-- B = estado comun de bookmarks.lua y sus partes.
return function(B)

    -- Seguimiento de objetivo (solo aviones y helicopteros, nunca unidades terrestres): grupo de aviones cercanos entre si (enlace simple:
    -- cada avion a menos de 'radius' m de otro del grupo) y la camara apunta a su centro. La pertenencia se recalcula cada 0.5 s; la
    -- posicion, en cada llamada.
    -- Eleccion del objetivo:
    --   * F11 (camara libre): el avion con menor "distancia prevista" a la camara en los proximos 'approach' segundos (con la velocidad
    --     estimada de cada avion): los que se acercan cuentan como mas cerca de lo que estan y los que se alejan, como mas lejos. Asi se
    --     prefiere el grupo que va a entrar en la caja de exhibicion frente al que ya sale.
    --   * F2 y vista de objeto: el grupo del avion mas cercano (el que se esta viendo).
    --   * Con distancias parecidas se mantiene el objetivo actual: solo se cambia si el otro esta claramente mas cerca ('switch_margin' %)
    --     y el actual lleva al menos 'dwell' segundos.
    --   * "Avion siguiente/anterior" en F11 fija un grupo durante 'hop_hold' s; con el seguimiento fijo (sticky) se queda fijado.
    B.trk = { ids = nil, seed = nil, nextT = 0, point = nil, members = nil, name = nil, hist = {}, view = 'ext', seedT = -1e9 }   -- view: igual que extLayer = 'none' al cargar
    B.trackApproach, B.trackMargin, B.trackHopHold, B.trackRegroup = 4, 0.25, 10, 0
    local function d2(a, b) local x, y, z = a.x - b.x, a.y - b.y, a.z - b.z; return x * x + y * y + z * z end   -- (sin crear tablas: v0.33.9)
    local function idSig(ids)
        local t = {}
        for i, id in ipairs(ids) do t[i] = tostring(id) end
        table.sort(t)
        return table.concat(t, ',')
    end
    -- la firma de la lista seguida, calculada una vez por lista (v0.45.2: se calculaba en cada fotograma; las listas no se
    -- cambian por dentro: cada cambio de grupo deja una tabla nueva en B.trk.ids)
    local sigFor, sigVal = nil, nil
    local function idSigOf(ids)
        if sigFor ~= ids then sigFor, sigVal = ids, idSig(ids) end
        return sigVal
    end
    local function trackRefresh(camP, radius, now)
        now = now or B.ctx.now()
        local list = {}
        B.eachObject(function(k, o)
            if not B.ctx.isAircraft(o) or not B.finiteVec(o.Position) then return end   -- solo aeronaves (ni bengalas ni pilotos eyectados)
            list[#list + 1] = { id = k, p = o.Position, name = o.Name, unit = o.UnitName }
        end)
        if #list == 0 then B.trk.ids, B.trk.members, B.trk.seed = nil, nil, nil; return end
        -- velocidades estimadas entre refrescos, para predecir la distancia
        local hist, newHist = B.trk.hist or {}, {}
        local function vel(h, p)
            if not h then return nil end
            local dt = now - h.t
            if dt < 0.05 then return h.v, true end
            if dt > 3 then return nil end
            local raw = B.scale(B.sub(p, h.p), 1 / dt)
            return h.v and B.add(B.scale(h.v, 0.5), B.scale(raw, 0.5)) or raw
        end
        for _, e in ipairs(list) do
            local h = hist[e.id]
            local v, keep = vel(h, e.p)
            e.v = v
            newHist[e.id] = keep and h or { p = e.p, t = now, v = v }
        end
        B.trk.hist = newHist
        local T = (B.trk.view == 'free') and B.trackApproach or 0
        local cx, cy, cz = camP.x, camP.y, camP.z
        local function score(e)                                      -- (sin crear tablas: v0.33.9)
            local rx, ry, rz = e.p.x - cx, e.p.y - cy, e.p.z - cz
            local d = math.sqrt(rx * rx + ry * ry + rz * rz)
            if T <= 0 or not e.v or d < 1 then return d end
            local v = e.v                                            -- velocidad del avion (la camara se mueve a mano: no cuenta)
            local vv = v.x * v.x + v.y * v.y + v.z * v.z
            if vv < 4 then return d end                              -- casi quieto
            local rv = rx * v.x + ry * v.y + rz * v.z                  -- < 0: se acerca
            local dpred = d + rv / d * T                             -- distancia si sigue con la misma velocidad radial
            local tca = -rv / vv
            if tca < 0 then tca = 0 elseif tca > T then tca = T end
            local qx, qy, qz = rx + v.x * tca, ry + v.y * tca, rz + v.z * tca
            return math.max(dpred, math.sqrt(qx * qx + qy * qy + qz * qz))   -- nunca menos que el punto de maximo acercamiento
        end
        local best, prev
        for _, e in ipairs(list) do
            e.s = score(e)
            if not best or e.s < best.s then best = e end
            if e.id == B.trk.seed then prev = e end
        end
        local forced
        if B.trk.force then
            if B.trk.forceUntil and now >= B.trk.forceUntil then
                B.trk.force, B.trk.forceUntil = nil, nil                 -- fin del grupo fijado por "avion siguiente": vuelve la eleccion automatica
            else
                for _, e in ipairs(list) do if e.id == B.trk.force then forced = e; break end end
                -- v0.16.2: el avion fijado ya no esta con ese id (en multijugador, el piloto reaparece con otro): se busca por el nombre de
                -- la unidad; si no esta, se avisa (antes se fijaba sin aviso el mas cercano)
                if not forced and B.trk.forceUnit then
                    for _, e in ipairs(list) do
                        if e.unit and e.unit == B.trk.forceUnit then
                            forced = e; B.trk.force = e.id
                            B.log(string.format('seguimiento: el avion fijado (%s) vuelve con otro id (%s)', tostring(e.unit), tostring(e.id)))
                            break
                        end
                    end
                end
                if not forced then
                    if B.trk.sticky and B.notifyFn then
                        B.log('seguimiento fijo: el avion fijado (' .. tostring(B.trk.forceUnit) .. ') ya no esta; se fija el mas cercano')
                        pcall(B.notifyFn, 'Seguimiento fijo: el avion fijado ya no esta (se fija el mas cercano)')
                    end
                    B.trk.force, B.trk.forceUntil, B.trk.forceUnit = nil, nil, nil
                end
            end
        end
        local seed = forced or best
        if not forced and prev and B.trk.members then
            local curS = prev.s
            for _, e in ipairs(list) do if B.trk.members[e.id] and e.s < curS then curS = e.s end end
            local dwell = (B.trk.view == 'free') and 2 or 0.5
            if B.trk.members[best.id] or B.tr then seed = prev                            -- el mejor ya es del grupo actual / transicion en curso
            elseif now - B.trk.seedT < dwell then seed = prev                           -- recien elegido: no se cambia todavia
            elseif best.s >= curS * (1 - B.trackMargin) then seed = prev end            -- no esta claramente mejor: se mantiene
        end
        if B.trk.sticky and not forced then B.trk.force, B.trk.forceUntil = seed.id, nil end   -- seguimiento fijo: el primer objetivo se queda
        if B.trk.force == seed.id then B.trk.forceUnit = seed.unit end
        -- v0.13.0: con el seguimiento fijo el grupo se congela al fijarlo: sus aviones pueden salir (si se separan) y volver, pero no
        -- entra ninguno nuevo
        local fixed = B.trk.sticky and B.trk.force == seed.id and not B.trk.forceUntil
        local pool = nil
        if fixed and B.trk.poolFor == seed.id then pool = B.trk.pool else B.trk.pool, B.trk.poolFor = nil, nil end
        -- grupo con histeresis: un avion entra a 'radius' m de otro del grupo y solo sale al pasar de 1.3 x radius
        local same = (seed.id == B.trk.seed) and B.trk.members
        local r2, rOut2 = radius * radius, (radius * 1.3) ^ 2
        local members, ids, bfs = { [seed.id] = true }, { seed.id }, { seed }
        local qi = 1
        while not B.trk.solo and qi <= #bfs and #ids < 32 do      -- (seguimiento tomado sin el modo grupo: solo ese avion)
            local cur = bfs[qi]; qi = qi + 1
            for _, e in ipairs(list) do
                if not members[e.id] and (not pool or pool[e.id]) then
                    local lim = (same and same[e.id] and same[cur.id]) and rOut2 or r2
                    if d2(e.p, cur.p) <= lim then
                        members[e.id] = true; ids[#ids + 1] = e.id; bfs[#bfs + 1] = e
                        if #ids >= 32 then break end
                    end
                end
            end
        end
        if fixed and not pool then
            local pl = {}
            for _, id in ipairs(ids) do pl[id] = true end
            B.trk.pool, B.trk.poolFor = pl, seed.id
            B.log(string.format('seguimiento fijo: grupo congelado con %d avion(es) (id %s)', #ids, idSig(ids)))
        end
        if same and B.trk.ids then
            -- mismo objetivo, otro grupo: el cambio tiene que durar 1 s antes de aplicarse (sin parpadeos 1-2-1 en el borde)
            local sig = idSig(ids)
            if sig ~= B.trk.sig then
                if not (B.trk.pend and B.trk.pend.sig == sig) then B.trk.pend = { sig = sig, t = now } end
                if now - B.trk.pend.t < 1.0 then return end
            end
        end
        B.trk.pend = nil
        local sig = idSig(ids)
        if B.trk.seed ~= seed.id or B.trk.sig ~= sig then
            B.log(string.format('seguimiento: objetivo %s (id %s), %d avion(es) en el grupo%s', tostring(seed.name), tostring(seed.id), #ids,
                forced and (B.trk.forceUntil and ' [elegido]' or ' [fijo]') or ''))
        end
        if B.trk.seed ~= seed.id then B.trk.seedT = now end
        B.trk.ids, B.trk.members, B.trk.seed, B.trk.sig = ids, members, seed.id, sig
    end
    -- v0.33.11: calidad de los datos del seguimiento, al log cada 30 s (para ver de donde vienen los tirones sin grabar): duracion
    -- de los fotogramas, fotogramas con el tiempo de simulacion repetido o con la posicion del objetivo repetida, y cuanto se aparta
    -- cada posicion medida de la prevista con la velocidad (en multijugador las posiciones llegan por red, a saltos)
    local Q = { t0 = nil, last = nil, n = 0, dmin = 1e9, dmax = 0, simRep = 0, same = 0, rn = 0, rsum = 0, rmax = 0, amax = 0 }
    local function qReset(now) Q.t0, Q.n, Q.dmin, Q.dmax, Q.simRep, Q.same, Q.rn, Q.rsum, Q.rmax, Q.amax = now, 0, 1e9, 0, 0, 0, 0, 0, 0, 0 end
    local function qFrame(now)
        if not Q.t0 or not Q.last or now - Q.last > 1 then qReset(now) end
        local d = Q.last and now - Q.last or 0
        Q.last = now
        if d > 0 and d < 1 then Q.n = Q.n + 1; if d < Q.dmin then Q.dmin = d end; if d > Q.dmax then Q.dmax = d end end
        if now - Q.t0 >= 30 then
            if Q.n > 0 then
                B.log(string.format('seguimiento: calidad en 30 s: %d fotogramas de %.1f a %.1f ms; tiempo de simulacion repetido en %d; ' ..
                    'posicion del objetivo repetida en %d; posicion medida frente a la prevista: media %.2f m, maximo %.2f m (%.3f grados vistos ' ..
                    'desde la camara) en %d medidas', Q.n, Q.dmin * 1000, Q.dmax * 1000, Q.simRep, Q.same, Q.rn > 0 and Q.rsum / Q.rn or 0, Q.rmax,
                    Q.amax, Q.rn))
            end
            qReset(now)
        end
    end
    function B.M.trackPoint(camP, now, radius, lead, stab)
        pcall(qFrame, now)
        if now >= B.trk.nextT then B.trk.nextT = now + 0.5; trackRefresh(camP, radius, now) end
        if not B.trk.ids then return nil end
        local sx, sy, sz, n = 0, 0, 0, 0
        local gone = false
        for _, id in ipairs(B.trk.ids) do
            local o = B.getObject(id)
            if o and B.finiteVec(o.Position) then
                local q = o.Position
                sx, sy, sz, n = sx + q.x, sy + q.y, sz + q.z, n + 1
            else gone = true end
        end
        if n == 0 then B.trk.nextT = math.min(B.trk.nextT, now + 0.25); return nil end
        -- v0.16.2: el que ya no esta (se estrello, se desconecto) sale del grupo en el acto: antes seguia en la lista hasta el refresco
        -- (y cada fotograma se pedia la lista entera de objetos buscandolo) y el salto del centro se tomaba por velocidad
        if gone then
            local here = {}
            for _, id in ipairs(B.trk.ids) do
                local o = B.getObject(id)
                if o and B.finiteVec(o.Position) then here[#here + 1] = id end
            end
            B.trk.ids = here
            if B.trk.members then local m = {}; for _, id in ipairs(here) do m[id] = true end; B.trk.members = m end
        end
        local P = { x = sx / n, y = sy / n, z = sz / n }
        -- v0.37.0: transicion al cambiar el grupo (un avion se separa, entra o desaparece). El centro salta de golpe (con dos
        -- aviones que se separan, la mitad de su distancia) y la camara daba un golpe. Se guarda lo que salta (centro anterior -
        -- centro nuevo) y se le suma al nuevo, bajandolo a cero en 'regroup' s con una curva sin saltos de velocidad ni de
        -- aceleracion: el punto que se sigue va del centro anterior al nuevo con suavidad. Es el punto con el que trabaja todo lo
        -- demas (filtro, velocidad, giro propio de la camara, anticipacion).
        local rg = B.trk.rg
        if rg then
            local u = (rg.seed == B.trk.seed and rg.T > 0) and (now - rg.t0) / rg.T or 1
            if u >= 1 then B.trk.rg = nil
            else
                local w = 1 - u * u * u * (u * (u * 6 - 15) + 10)
                P = { x = P.x + rg.off.x * w, y = P.y + rg.off.y * w, z = P.z + rg.off.z * w }
            end
        end
        -- Filtro del punto objetivo. DCS no da la posicion de los objetos en cada fotograma (en multijugador llega por red, a
        -- saltos; en un jugador puede repetirse un fotograma): apuntar a la medida tal cual hace que el avion "tiemble" en
        -- pantalla. Se estima posicion y velocidad: entre medidas se predice con la velocidad y cada medida nueva corrige
        -- suavemente (constante de tiempo 'stab'). La anticipacion usa esa velocidad filtrada.
        local f = B.trk.flt
        local sig = tostring(B.trk.seed) .. ':' .. idSigOf(B.trk.ids)
        -- v0.16.2: con el juego en pausa (el tiempo de simulacion no avanza) el filtro no predice nada ni da velocidad: antes seguia
        -- llevando el punto con la velocidad y la camara se adelantaba al avion parado (hasta 9 grados) y luego volvia
        local simT = B.ctx.simTime and B.ctx.simTime()
        if simT and f and f.sim == simT and f.seed == B.trk.seed and now - f.t < 1.0 and B.finiteVec(f.p) then
            Q.simRep = Q.simRep + 1
            f.t = now
            B.trk.point = f.p
            return f.p, n, nil
        end
        if not f or now - f.t > 1.0 or f.seed ~= B.trk.seed then           -- otro objetivo (salto de grupo, otro avion mas cercano): de cero
            -- la velocidad de partida es la que ya se conoce de esos aviones (se mide cada 0.5 s para elegir objetivo): asi el filtro no
            -- tiene que "aprender" la velocidad durante varios segundos (la camara iba detras y luego daba un salto)
            local v0, nv = { x = 0, y = 0, z = 0 }, 0
            for _, id in ipairs(B.trk.ids) do
                local h = B.trk.hist and B.trk.hist[id]
                if h and h.v and B.finiteVec(h.v) and B.dot(h.v, h.v) < 600 * 600 then v0 = B.add(v0, h.v); nv = nv + 1 end   -- > 600 m/s: salto, no velocidad
            end
            f = { p = P, v = nv > 0 and B.scale(v0, 1 / nv) or nil, t = now, t0 = now, mp = P, mt = now, sig = sig, seed = B.trk.seed }
            B.trk.flt = f
        elseif now > f.t then
            local dt = now - f.t
            f.t = now
            -- prediccion
            if f.v then f.p = B.add(f.p, B.scale(f.v, dt)) end
            local dm = B.sub(P, f.mp)
            local isNew = B.dot(dm, dm) > 1e-6
            if f.sig ~= sig then
                -- cambia el grupo (entra o sale un avion): el centro salta. Con 'regroup' el salto se reparte en esos segundos (el
                -- punto sigue donde estaba y va al centro nuevo); sin el, como antes: sin tocar la velocidad, se corrige con el filtro
                f.sig = sig
                local T = tonumber(B.trackRegroup) or 0
                local was = f.v and B.add(f.mp, B.scale(f.v, math.min(now - f.mt, 0.5))) or f.mp     -- donde estaba el punto, llevado a ahora
                local off = B.sub(was, P)
                if T > 0 and B.finiteVec(off) and B.dot(off, off) < 4e6 then
                    B.trk.rg = { off = off, t0 = now, T = T, seed = B.trk.seed }
                    P = was
                    B.log(string.format('seguimiento: el grupo cambia, el centro se mueve %.0f m: transicion de %.1f s', math.sqrt(B.dot(off, off)), T))
                else B.trk.rg = nil end
                f.mp, f.mt = P, now
            elseif isNew then
                local mdt = now - f.mt
                if f.v and mdt > 0 and mdt < 0.5 then               -- (calidad: lo que se aparta la medida de lo previsto)
                    local ex, ey, ez = P.x - (f.mp.x + f.v.x * mdt), P.y - (f.mp.y + f.v.y * mdt), P.z - (f.mp.z + f.v.z * mdt)
                    local e = math.sqrt(ex * ex + ey * ey + ez * ez)
                    local rx, ry, rz = P.x - camP.x, P.y - camP.y, P.z - camP.z
                    local r = math.sqrt(rx * rx + ry * ry + rz * rz)
                    Q.rn, Q.rsum = Q.rn + 1, Q.rsum + e
                    if e > Q.rmax then Q.rmax = e end
                    if r > 1 then local a = math.deg(e / r); if a > Q.amax then Q.amax = a end end
                end
                local raw = (mdt > 0.002 and mdt < 1.0) and B.scale(dm, 1 / mdt) or nil
                if raw and B.dot(raw, raw) < 600 * 600 then             -- (v0.16.2: > 600 m/s es un salto del centro, no velocidad)
                    local k = 1 - math.exp(-mdt / 0.4)
                    if not f.v then f.snap = true end           -- primera velocidad conocida: la posicion se pone al dia de golpe
                    f.v = f.v and B.add(B.scale(f.v, 1 - k), B.scale(raw, k)) or raw
                end
                f.mp, f.mt = P, now
            elseif f.v and now - f.mt > 1.0 then
                f.v = B.scale(f.v, math.exp(-dt / 0.3))           -- sin medidas nuevas en 1 s: el objetivo esta parado
            else
                Q.same = Q.same + 1
            end
            -- correccion hacia la ultima medida llevada al instante actual con la velocidad estimada
            local target = f.v and B.add(f.mp, B.scale(f.v, math.min(now - f.mt, 0.5))) or f.mp
            local st = tonumber(stab) or 0.2
            local k = st > 0 and (1 - math.exp(-dt / st)) or 1
            local e = B.sub(target, f.p)
            if f.snap or B.dot(e, e) > 4e6 then f.p = target; f.snap = nil else f.p = B.add(f.p, B.scale(e, k)) end   -- salto > 2 km: sin suavizar
        end
        f.sim = simT
        if not (B.finiteVec(f.p) and (not f.v or B.finiteVec(f.v))) then B.trk.flt = nil; return P, n end
        P = f.p
        B.trk.point = P
        lead = tonumber(lead) or 0
        if lead > 0 and f.v then
            -- la anticipacion entra poco a poco al cambiar de objetivo (sin salto del encuadre)
            local u = math.min(1, (now - (f.t0 or now)) / math.max(0.5, tonumber(stab) or 0.2))
            local d = B.scale(f.v, lead * u * u * (3 - 2 * u))
            local len = math.sqrt(B.dot(d, d))
            if len > 2000 then d = B.scale(d, 2000 / len) end
            return B.add(P, d), n, f.v
        end
        return P, n, f.v                   -- tercer valor: velocidad filtrada del objetivo (m/s), para compensar el retraso
    end
    -- Direccion de apuntado con el desplazamiento de encuadre (giros en radianes respecto al objetivo, sobre el 'arriba' de la camara)
    function B.M.aimDir(Fd, Uref, offPan, offTilt)
        if (offPan == 0 and offTilt == 0) or not Uref then return Fd end
        local Ur = B.unit(B.sub(Uref, B.scale(Fd, B.dot(Fd, Uref))))
        if not Ur then return Fd end
        local D = B.rot(Fd, Ur, offPan)
        local R2 = B.unit(B.cross(D, Ur))
        if not R2 then return D end
        return B.unit(B.rot(D, R2, offTilt)) or D
    end
    B.trackWanted, B.trackRadius, B.trackLead, B.trackOffPan, B.trackOffTilt, B.trackStab = false, 100, 0, 0, 0, 0.2
    function B.M.setTrack(on, radius, lead, stab)
        B.trackStab = tonumber(stab) or B.trackStab
        local was = B.trackWanted
        B.trackWanted = on and true or false; B.trackRadius = tonumber(radius) or 100; B.trackLead = tonumber(lead) or 0
        if not B.trackWanted then B.trackOffPan, B.trackOffTilt = 0, 0 end
        if was and not B.trackWanted and not B.trk.sticky then B.trk.force, B.trk.forceUntil = nil, nil end   -- el grupo fijado se olvida al apagar el seguimiento (salvo seguimiento fijo)
    end
    -- approach = segundos de prevision (0 = solo distancia), margin = 0..1, hold = segundos que dura el grupo elegido con "avion siguiente"
    function B.M.setTrackParams(approach, margin, hold, regroup)
        B.trackRegroup = tonumber(regroup) or B.trackRegroup
        B.trackApproach = tonumber(approach) or B.trackApproach
        B.trackMargin = tonumber(margin) or B.trackMargin
        B.trackHopHold = tonumber(hold) or B.trackHopHold
    end
    -- Seguimiento fijo: al activarlo se queda con el objetivo actual (o con el primero que se elija); al apagarlo vuelve la eleccion automatica
    function B.M.setSticky(on)
        on = on and true or false
        if on == (B.trk.sticky or false) then return end
        B.trk.sticky = on
        B.trk.pool, B.trk.poolFor = nil, nil
        if on then
            if B.trk.force then B.trk.forceUntil = nil elseif B.trk.seed then B.trk.force, B.trk.forceUntil = B.trk.seed, nil end
            B.log('seguimiento fijo: ACTIVADO' .. (B.trk.force and (' (objetivo id ' .. tostring(B.trk.force) .. ')') or ' (se fija el siguiente objetivo)'))
        else
            B.trk.force, B.trk.forceUntil = nil, nil
            B.trk.seedT = B.ctx.now()                        -- el objetivo actual se mantiene un momento antes de volver a la eleccion automatica
            B.log('seguimiento fijo: desactivado')
        end
    end
    -- Vista actual: 'free' (F11), 'object' (Ctrl der.+F2) o 'ext' (F2 y demas vistas externas). Al cambiar, el objetivo se elige de
    -- nuevo (en F2 / objeto: el grupo del avion que se ve), salvo que haya un objetivo fijo.
    function B.M.setView(kind)
        if kind ~= 'free' and kind ~= 'object' and kind ~= 'ext' then kind = 'free' end
        if kind == B.trk.view then return end
        B.trk.view = kind
        if not B.trk.sticky then B.trk.force, B.trk.forceUntil = nil, nil end
        B.trk.ids, B.trk.members, B.trk.seed, B.trk.point, B.trk.nextT, B.trk.flt, B.trk.sig, B.trk.pend, B.trk.hist = nil, nil, nil, nil, 0, nil, nil, nil, {}
    end
    function B.M.trackSeed() return B.trk.seed end
    -- objetivo elegido desde fuera (transicion hacia F11 mirando al avion de partida): como el salto de grupo, se mantiene
    -- track.hop_hold segundos (o siempre, con seguimiento fijo) antes de volver a la eleccion automatica
    function B.M.forceTarget(id)
        if id == nil then return end
        B.trk.force, B.trk.ids, B.trk.nextT = id, nil, 0
        B.trk.pool, B.trk.poolFor = nil, nil                -- se vuelve a congelar el grupo (seguimiento fijo) alrededor de este
        B.trk.forceUntil = (not B.trk.sticky and B.trackHopHold > 0) and (B.ctx.now() + B.trackHopHold) or nil
    end
    function B.M.trackForced() return B.trk.force end
    -- suelta el avion fijado: con el seguimiento fijo, se fijara el primero que elija el seguimiento
    function B.M.forceClear()
        B.trk.force, B.trk.forceUntil, B.trk.forceUnit, B.trk.ids, B.trk.nextT = nil, nil, nil, nil, 0
        B.trk.pool, B.trk.poolFor = nil, nil
    end
    -- v0.34.0: seguimiento tomado de un solo avion (sin su formacion). Al cambiar se rehace el grupo
    function B.M.setSolo(on)
        on = on and true or false
        if on == (B.trk.solo or false) then return end
        B.trk.solo = on
        B.trk.pool, B.trk.poolFor, B.trk.nextT = nil, nil, 0
        B.log('seguimiento: ' .. (on and 'solo el avion tomado' or 'con el grupo del avion'))
    end
    -- Datos del objetivo para el control remoto: nombre de grupo y tipo del avion de referencia, aviones del grupo, centro y velocidad
    function B.M.trackInfo()
        if not B.trk.seed or not B.trk.ids then return nil end
        local o = B.getObject(B.trk.seed)
        local f = B.trk.flt
        return { group = o and (o.GroupName or o.UnitName) or '', type = o and o.Name or '', n = #B.trk.ids,
                 p = (f and f.p) or B.trk.point, v = f and f.v }
    end
    -- Posiciones de los aviones del grupo seguido (zoom automatico: mantener todo el grupo en camara)
    function B.M.trackMembers()
        if not B.trk.ids then return nil end
        local out = {}
        for _, id in ipairs(B.trk.ids) do
            local o = B.getObject(id)
            if o and B.finiteVec(o.Position) then out[#out + 1] = o.Position end
        end
        return out
    end
    function B.M.setTrackOffset(op, ot) B.trackOffPan, B.trackOffTilt = op or 0, ot or 0 end
    function B.M.trackReset()
        if not B.trk.sticky then B.trk.force, B.trk.forceUntil = nil, nil end
        B.trk.ids, B.trk.members, B.trk.seed, B.trk.point, B.trk.nextT, B.trk.flt, B.trk.sig, B.trk.pend = nil, nil, nil, nil, 0, nil, nil, nil
    end

end
