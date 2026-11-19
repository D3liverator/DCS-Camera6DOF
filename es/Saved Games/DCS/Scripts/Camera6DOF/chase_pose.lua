-- Camera6DOF - chase_pose.lua   (motor del mod; parte de chase.lua desde la v0.23.0)
-- Cada fotograma de la vista de avion: punto que se sigue, ejes, pose de persecucion u onboard, viajes, nivelado y orbita libre.
-- Lo carga chase.lua (C.module) y deja sus funciones en X (lo que comparten las partes de la vista de avion).
return function(C, CH, X)
local vec = C.vec
local dot, cross, scale, sub, add3, unit, rot = vec.dot, vec.cross, vec.scale, vec.sub, vec.add3, vec.unit, vec.rot
local quat, axes = vec.quat, vec.axes
local log, UP, LOCAL_MAX = X.log, X.UP, X.LOCAL_MAX
local readCam = X.readCam
local setCam = X.setCam
local offsetFor = X.offsetFor
local refKey = X.refKey
local groupCenter = X.groupCenter
local fitDist = X.fitDist

-- ---------------------------------------------------------------------------------------------------------------------------------
-- Cada fotograma (CH.step, v0.11.9 en partes): punto que se sigue -> ejes -> pose de persecucion u onboard -> viaje -> nivelado ->
-- soporte (camara en mano onboard) -> camara.
-- ---------------------------------------------------------------------------------------------------------------------------------

-- Punto que se sigue: el avion (el de este fotograma, que es con el que se dibuja la camara) o, con la orbita de grupo, el centro
-- de la formacion. Devuelve la posicion del avion y el punto.
local function followPoint(o, now, dt)
    local Pm = o.Position
    local OP = Pm
    local T = CH.otr
    if T and CH.mode ~= 'chase' then CH.otr, CH.dTr, CH.otrK, T = nil, nil, nil, nil end
    local gc, gr, gn
    if (CH.orbit and CH.mode ~= 'onboard') or T then gc, gr, gn = groupCenter(o, Pm, now, dt) end
    if CH.orbit and CH.mode ~= 'onboard' then
        OP = gc
        local fit = fitDist(gr)
        if CH.refit then
            CH.refit = nil
            if not CH.distSave then CH.distSave = CH.dist end
            CH.dist, CH.fitMax, CH.widen = fit, fit, 0
            log(string.format('orbita de grupo: %s, %d avion(es), radio %.0f m, distancia %.0f m', tostring(CH.group), gn, gr, CH.dist))
        elseif CH.fitMax then
            -- la formacion crece por encima de lo mas abierta que ha estado (entra un avion, se abre): la camara se aleja lo que haga
            -- falta, suave (v0.11.9). Si se cierra no se acerca sola: el zoom es del usuario
            if fit > CH.fitMax then CH.widen = (CH.widen or 0) + (fit - CH.fitMax); CH.fitMax = fit end
            if (CH.widen or 0) > 0.01 then
                local d = CH.widen * (1 - math.exp(-dt / 1.0))
                CH.widen = CH.widen - d
                CH.dist = math.min(C.cfg.chase.max_distance, CH.dist + d)
            end
        end
    else
        CH.fitMax, CH.widen = nil, nil
    end
    -- paso a / desde la orbita de grupo (v0.13.0): punto y distancia van del de antes al de ahora con una curva suave
    if T then
        local u = T.dur > 0 and math.max(0, math.min(1, (now - T.t0) / T.dur)) or 1
        local sm = u * u * (3 - 2 * u)
        local k = T.k0 + (T.k1 - T.k0) * sm
        OP = add3(Pm, scale(sub(gc, Pm), k))
        CH.dTr = T.d0 + (CH.dist - T.d0) * sm
        CH.otrK = k
        if u >= 1 then CH.otr, CH.dTr, CH.otrK = nil, nil, nil end
    end
    return Pm, OP
end

-- Ejes (con el suavizado general): en onboard mueven la camara de destino en los ejes del avion (adelante / derecha / arriba de la
-- propia camara y sus giros); en persecucion orbitan, cabecean y acercan. Durante un viaje no lo cortan: mueven el destino y el
-- viaje sigue hasta el (v0.11.8).
local function readAxes(ax, dt, cfg)
    local a = (C.cfg.smoothing > 0) and (1 - math.exp(-dt / C.cfg.smoothing)) or 1
    for k in pairs(CH.cur) do CH.cur[k] = CH.cur[k] + ((ax and tonumber(ax[k]) or 0) - CH.cur[k]) * a end
    local c = CH.cur
    if CH.mode == 'onboard' and CH.bm then
        -- v0.21.2: con los multiplicadores de velocidad (velocidad aumentada y ajuste), como la camara libre y el modo cabina
        local mm, tm = 1, 1
        if C.free and C.free.mul then mm, tm = C.free.mul() end
        -- v0.40.0: viniendo de la orbita libre, la velocidad baja de la de la camara libre a la de onboard en chase.speed_blend s
        local sm, st = 1, 1
        if CH.speedScale then sm, st = CH.speedScale(C.now()) end
        local mv = (tonumber(cfg.onboard_speed) or 5) * (tonumber(mm) or 1) * dt * sm
        local tr = math.rad(tonumber(cfg.onboard_turn) or 45) * (tonumber(tm) or 1) * dt * st
        local bF, bU = CH.bm.F, CH.bm.U
        if math.abs(c.fwd) + math.abs(c.right) + math.abs(c.up) + math.abs(c.pan) + math.abs(c.tilt) + math.abs(c.roll) > 0.002 then
            -- v0.25.0: la traslacion en los ejes de la camara tal como se ve (con el nivelado; los guarda chase.lua en CH.dispL cada
            -- fotograma): adelante = hacia donde mira, derecha y arriba = los de la imagen. Antes iba en los ejes de la camara sin
            -- nivelar, que con el nivelado y el avion inclinado eran los del avion
            local dl = CH.dispL
            local tF, tU = bF, bU
            if dl and dl.id == CH.id and dl.F and dl.U then tF, tU = dl.F, dl.U end
            local tR = cross(tF, tU)
            CH.bm.p = add3(CH.bm.p, add3(add3(scale(tF, c.fwd * mv), scale(tR, c.right * mv)), scale(tU, c.up * mv)))
            if c.roll ~= 0 then bU = rot(bU, bF, c.roll * tr) end
            -- v0.13.0: con el nivelado, el giro (pan / tilt) va con el arriba del mundo y no con el del avion; la traslacion sigue en
            -- los ejes de la camara en el avion
            local fr = CH.curFr
            local vz = CH.vz or math.abs(CH.lvOff or 0) > 0.02      -- en la zona de la vertical, o enderezandose al salir de ella
            local lv = fr and C.BM.worldToLocal and C.free and C.free.level and (C.free.level() or 0) > 0 and not vz
            local wF, wU
            if lv and (c.tilt ~= 0 or c.pan ~= 0) then
                local _, F1, U1 = C.BM.localToWorld(fr, CH.bm.p, bF, bU)
                wF = unit(F1); wU = wF and unit(sub(U1, scale(wF, dot(wF, U1))))
            end
            if wF and wU then
                if c.tilt ~= 0 then
                    local Rh = unit(cross(wF, UP))
                    if Rh then wF = rot(wF, Rh, c.tilt * tr); wU = rot(wU, Rh, c.tilt * tr) end
                end
                if c.pan ~= 0 then wF = rot(wF, UP, -c.pan * tr); wU = rot(wU, UP, -c.pan * tr) end
                local _, lF, lU = C.BM.worldToLocal(fr, fr.p, wF, wU)
                if lF and lU then bF, bU = lF, lU end
            elseif vz and dl and dl.id == CH.id and dl.F and dl.U then
                -- v0.31.2: en la zona de la vertical (nivelado suspendido, ver applyLevel) y mientras se endereza al salir, los giros
                -- van con la imagen que se ve (con la camara boca abajo, los del mundo irian al reves y la devolverian a la vertical)
                if c.tilt ~= 0 then local R2 = cross(dl.F, dl.U); bF = rot(bF, R2, c.tilt * tr); bU = rot(bU, R2, c.tilt * tr) end
                if c.pan ~= 0 then bF = rot(bF, dl.U, -c.pan * tr); bU = rot(bU, dl.U, -c.pan * tr) end
            else
                if c.tilt ~= 0 then local R2 = cross(bF, bU); bF = rot(bF, R2, c.tilt * tr); bU = rot(bU, R2, c.tilt * tr) end
                if c.pan ~= 0 then bF = rot(bF, bU, -c.pan * tr) end
            end
            bF = unit(bF); bU = bF and unit(sub(bU, scale(bF, dot(bF, bU))))
            if bF and bU then CH.bm.F, CH.bm.U = bF, bU end
        end
    else
        CH.az = CH.az + c.pan * cfg.orbit_rate * dt
        if CH.az > 180 then CH.az = CH.az - 360 elseif CH.az < -180 then CH.az = CH.az + 360 end
        CH.el = math.max(-80, math.min(80, CH.el + c.tilt * cfg.orbit_rate * dt))
        CH.dist = math.max(cfg.min_distance, math.min(cfg.max_distance, CH.dist * math.exp(-c.fwd * cfg.zoom_rate * dt)))
    end
end

-- Pose de persecucion: en az / el / dist del punto, con retraso en los giros (chase.lag), mirandolo. Devuelve p, F, U y el arriba
-- de referencia.
local function chasePose(o, OP, dt, cfg)
    local want, upRef = offsetFor(o)
    if not CH.off or cfg.lag <= 0 then CH.off = want
    else CH.off = add3(CH.off, scale(sub(want, CH.off), 1 - math.exp(-dt / cfg.lag))) end
    local p = add3(OP, CH.off)
    local F = unit(sub(OP, p))
    if not F then return nil end
    return p, F, unit(sub(upRef, scale(F, dot(F, upRef)))) or UP, upRef
end

-- Giro del avion (rad/s) entre los dos ultimos fotogramas en que se puso la camara en sus ejes (CH.hist), o nil
local function attitudeRate()
    local MO, h = C.motion, CH.hist
    local a, b = h and h.prev, h and h.cur
    if not (MO and a and b and a.fr and b.fr and a.id == CH.id and b.id == CH.id) then return nil end
    local dt = b.t - a.t
    if not (dt > 0.001 and dt < 0.25) then return nil end
    local qa, qb = MO.qnorm(quat(a.fr.x, a.fr.y)), MO.qnorm(quat(b.fr.x, b.fr.y))
    if not (qa and qb) then return nil end
    local w = scale(MO.qlog(MO.qmul(qb, MO.qconj(qa))), 1 / dt)
    if dot(w, w) > 36 then return nil end                   -- > ~6 rad/s: salto, no un giro
    return w
end

-- Pose onboard: la camara del avion (CH.bm, en sus ejes) con la posicion y el giro del avion en este fotograma. Deja los ejes
-- usados en CH.curFr. Devuelve p, F, U o nil.
local function onboardPose(o, OP)
    if not (CH.bm and C.BM and C.BM.objFrame) then return nil end
    local fr = C.BM.objFrame(o)
    if not fr then return nil end
    fr.p = OP
    CH.curFr = fr
    CH.rigQ = fr.x and fr.y and quat(fr.x, fr.y) or nil      -- v0.40.1: actitud del avion en este fotograma (para soltarse en la orbita libre)
    -- v0.41.0: viniendo de la orbita libre (CH.spd.eng) la camara se engancha al avion poco a poco: de lo que gira el avion en el
    -- fotograma solo se lleva una parte w (de 0 a 1 en chase.speed_blend s); el resto se le quita a la pose onboard
    local sp = CH.spd
    if sp and sp.eng and CH.rigQ and C.motion and C.BM.worldToLocal then
        local q0 = sp.q
        sp.q = CH.rigQ
        local dur = tonumber(C.cfg.chase.speed_blend) or 0
        local u = dur > 0 and (C.now() - sp.t0) / dur or 1
        if u >= 1 then sp.eng = nil
        elseif q0 then
            if u < 0 then u = 0 end
            local w = u * u * u * (u * (u * 6 - 15) + 10)
            local MO = C.motion
            local r = MO.qlog(MO.qmul(CH.rigQ, MO.qconj(q0)))
            local th = math.sqrt(dot(r, r))
            if th > 1e-7 and th < 0.6 then
                local a, ang = scale(r, 1 / th), -(1 - w) * th
                local wp, wF, wU = C.BM.localToWorld(fr, CH.bm.p, CH.bm.F, CH.bm.U)
                local lp, lF, lU = C.BM.worldToLocal(fr, add3(fr.p, rot(sub(wp, fr.p), a, ang)), rot(wF, a, ang), rot(wU, a, ang))
                CH.bm = { p = lp, F = lF, U = lU }
            end
        end
    end
    local bp, bF, bU = C.BM.localToWorld(fr, CH.bm.p, CH.bm.F, CH.bm.U)
    bF = unit(bF); bU = bF and unit(sub(bU, scale(bF, dot(bF, bU))))
    if bF and bU then return bp, bF, bU end
    return nil
end

-- Velocidad del punto que se sigue: la de este fotograma y la de los dos anteriores (la de la camara, C.camObs, se mide entre esos
-- mismos: v0.11.7). Con otra referencia que en el fotograma anterior (avion / centro del grupo) no hay velocidad (v0.11.6: el salto
-- entre los dos lanzaba la camara al encender o apagar la orbita de grupo).
local function pointVel(OP, dt)
    local tv = nil
    local ref = (CH.orbit and CH.mode ~= 'onboard') and 'grupo' or 'avion'
    if CH.otr and CH.prevRef then ref = CH.prevRef end    -- paso a / desde la orbita de grupo: el punto no salta
    if CH.prevOP and CH.prevId == CH.id and CH.prevRef == ref and dt > 0 then tv = scale(sub(OP, CH.prevOP), 1 / dt) end
    CH.prevOP, CH.prevId, CH.prevRef = { x = OP.x, y = OP.y, z = OP.z }, CH.id, ref
    local tvPrev = CH.tvLast
    CH.tvLast = tv
    return tv, tvPrev
end

-- Viaje en los ejes del avion (onboard, v0.11.7): en linea recta respecto a el, saliendo con la velocidad que la camara llevaba
-- respecto a el. Se usa si la camara sale a menos de LOCAL_MAX m del avion y el fotograma anterior ya era onboard en el mismo avion.
local function armLocal(B)
    B.loc = false
    local h = CH.hist and CH.hist.cur
    local MO = C.motion
    if not (CH.bm and CH.curFr and MO and h and h.fr and h.id == CH.id and C.BM.worldToLocal) then return end
    local d = sub(h.p, h.fr.p)
    if dot(d, d) >= LOCAL_MAX * LOCAL_MAX then return end
    local lp, lF, lU = C.BM.worldToLocal(h.fr, h.p, h.F, h.U)
    local v, w = nil, nil
    local hp = CH.hist.prev
    if hp and hp.fr and hp.id == CH.id and h.t > hp.t and h.t - hp.t < 0.2 then
        local pp, pF, pU = C.BM.worldToLocal(hp.fr, hp.p, hp.F, hp.U)
        v = scale(sub(lp, pp), 1 / (h.t - hp.t))
        w = scale(MO.qlog(MO.qmul(quat(lF, lU), MO.qconj(quat(pF, pU)))), 1 / (h.t - hp.t))
    end
    B.lt = MO.travel({ p = lp, q = quat(lF, lU), v = v, w = w }, { p = CH.bm.p, q = quat(CH.bm.F, CH.bm.U) }, B.dur, h.t)
    B.loc = true
end
local function stepLocal(B, now)
    local MO = C.motion
    local lp, lq, done = MO.step(B.lt, { p = CH.bm.p, q = quat(CH.bm.F, CH.bm.U) }, now)
    local lF, lU = axes(lq)
    local wp, wF, wU = C.BM.localToWorld(CH.curFr, lp, lF, lU)
    wF = unit(wF); wU = wF and unit(sub(wU, scale(wF, dot(wF, wU))))
    if done then CH.blend = nil end
    if wF and wU then return wp, wF, wU end
    return nil
end

-- Viaje en los ejes del mundo (al encender la vista, al cambiar de avion, entre persecucion y onboard lejos): la posicion va al
-- punto de la vista en B.dur; la orientacion, a mirar al punto en la cuarta parte (o, a una camara del avion, a la suya en todo el
-- viaje). Sin la velocidad del punto todavia, ese fotograma la camara sigue como iba (devuelve 'wait').
local function stepWorld(B, now, dt, p, F, U, OP, upRef, tv, tvPrev)
    local MO = C.motion
    if not B.mo then
        if not tv then
            local cam, v = readCam(), nil
            if C.camObs then v = C.camObs.vel(now) end
            local fdt = (dt > 0 and dt) or (C.camObs and C.camObs.dt) or 0     -- al encenderla, dt es 0: el del fotograma
            if cam and v and fdt > 0 then setCam(add3(cam.p, scale(v, fdt)), cam.F, cam.U); C.lastApplied = nil; return 'wait' end
            return 'none'
        end
        -- desde la pose y la velocidad de la camara de ahora (el fotograma de espera la ha podido mover)
        local cam = readCam()
        if cam then B.p, B.F, B.U = cam.p, cam.F, cam.U end
        local fdt = nil
        if C.camObs then B.v, B.w, fdt = C.camObs.vel(now) end
        local t0 = now - (fdt or 0)
        -- el desfase de partida es respecto al punto de la vista en t0 (un fotograma antes)
        B.mo = MO.travel({ p = B.p, q = quat(B.F, B.U), v = B.v }, { p = sub(p, scale(tv, now - t0)), q = quat(F, U), v = tvPrev or tv }, B.dur, t0)
        -- a donde mirar al salir: al punto en t0, como el destino de la posicion (v0.11.6: con el de ahora salia girada)
        local Fl0 = unit(sub(sub(OP, scale(tv, now - t0)), B.p)) or F
        local Ul0 = unit(sub(upRef, scale(Fl0, dot(Fl0, upRef)))) or UP
        if CH.bm then Fl0, Ul0 = F, U end                    -- a una camara del avion: gira a su orientacion en todo el viaje
        B.fixedRot = CH.bm ~= nil
        local tw = nil                                       -- giro del destino al salir: el del avion en sus camaras (v0.11.6)
        if B.fixedRot then tw = attitudeRate() end
        B.mr = MO.travel({ p = B.p, q = quat(B.F, B.U), w = B.w }, { p = B.p, q = quat(Fl0, Ul0), w = tw }, B.fixedRot and B.dur or B.dur * 0.25, t0)
    end
    local pc, _, done = MO.step(B.mo, { p = p, q = quat(F, U) }, now)
    local Fl = unit(sub(OP, pc))
    if B.fixedRot and CH.bm then
        local _, q = MO.step(B.mr, { p = pc, q = quat(F, U) }, now)
        F, U = axes(q)
    elseif Fl then
        local Ul = unit(sub(upRef, scale(Fl, dot(Fl, upRef)))) or UP
        local _, q = MO.step(B.mr, { p = pc, q = quat(Fl, Ul) }, now)
        F, U = axes(q)
    end
    if done then CH.blend = nil end
    return pc, F, U
end

-- Nivelado (boton de nivelar, v0.11.4): en onboard la camara sigue en su sitio del avion, pero con el horizonte recto (alabeo y, si
-- se pide, cabeceo a 0). Entra y sale suavizado (level.smoothing). En persecucion no hace falta.
local function applyLevel(dt, F, U)
    local lc = (CH.bm and C.free and C.free.level) and C.free.level() or 0
    local want = lc > 0
    if want then CH.lvlCode = lc end
    local ls = tonumber(C.cfg.level and C.cfg.level.smoothing) or 0
    local aL = ls > 0 and (1 - math.exp(-dt / ls)) or 1
    local w = (CH.lvlW or 0) + ((want and 1 or 0) - (CH.lvlW or 0)) * aL
    if not want and w < 0.002 then w = 0 end
    CH.lvlW = w
    if not (w > 0 and CH.bm and C.motion) then CH.vz, CH.vzD, CH.lvOff, CH.lvOffV = nil, nil, nil, nil; return F, U end
    local code = CH.lvlCode or 0
    local F2 = F
    if code % 2 == 1 then F2 = unit({ x = F.x, y = 0, z = F.z }) or F end      -- cabeceo a 0
    local U2
    if code >= 2 then U2 = unit(sub(UP, scale(F2, dot(F2, UP)))) end            -- alabeo a 0
    if not U2 then U2 = unit(sub(U, scale(F2, dot(F2, U)))) end
    if not U2 then return F, U end
    -- v0.31.2: cerca de la vertical el nivelado se suspende, como en la camara libre (CH.vz: desde level.vertical_off grados de cabeceo, arriba o
    -- abajo, hasta volver a menos de level.vertical_on; la lleve alli el eje o el avion). En la zona la camara conserva el giro que tenia respecto
    -- a la camara sin nivelar (CH.vzD): va rigida con el avion y los ejes giran con la imagen. Al salir, lo que le falta para el
    -- horizonte recto (CH.lvOff; media vuelta si cruzo la vertical) se quita sin tirones en el tiempo del nivelado (C.vec.settle)
    if code == 2 then
        local ay = math.abs(F2.y)
        local lc2 = C.cfg.level
        if CH.vz then if ay < math.sin(math.rad(lc2.vertical_on)) then CH.vz, CH.vzD = nil, nil end
        elseif ay > math.sin(math.rad(lc2.vertical_off)) then CH.vz = true end
        local Ur = unit(sub(U, scale(F2, dot(F2, U))))
        if CH.vz and Ur then
            if not CH.vzD then
                local Ud = rot(U2, F2, CH.lvOff or 0)
                CH.vzD = math.atan2(dot(cross(Ur, Ud), F2), dot(Ur, Ud))
            end
            local Ud = rot(Ur, F2, CH.vzD)
            CH.lvOff, CH.lvOffV = math.atan2(dot(cross(U2, Ud), F2), dot(U2, Ud)), 0
        elseif (CH.lvOff or 0) ~= 0 then
            CH.lvOff, CH.lvOffV = C.vec.settle(CH.lvOff, CH.lvOffV or 0, ls, dt)
        end
        if (CH.lvOff or 0) ~= 0 then U2 = rot(U2, F2, CH.lvOff) end
    else CH.vz, CH.vzD, CH.lvOff, CH.lvOffV = nil, nil, nil, nil end
    local MO = C.motion
    local q0 = quat(F, U)
    local r = MO.qlog(MO.qmul(quat(F2, U2), MO.qconj(q0)))
    local Fq, Uq = axes(MO.qnorm(MO.qmul(MO.qexp(scale(r, w)), q0)))
    if Fq and Uq then return Fq, Uq end
    return F, U
end

-- Orbita libre (v0.14.0): la camara se lleva lo que se ha movido el punto de referencia desde el fotograma anterior; los ejes los
-- aplica despues freecam.lua (el director lo llama si esto devuelve 'carry'). Al pasar de avion a grupo (o al reves) ese fotograma se
-- lleva lo que se movio el avion. Un salto (mas de 500 m en un fotograma, otro avion) no se arrastra.
-- v0.40.1: viniendo de onboard (CH.spd.rig) la camara se suelta del avion poco a poco: durante chase.speed_blend s se le aplica una
-- parte w (de 1 a 0, sin saltos) de lo que gira el avion en cada fotograma, alrededor del avion. Devuelve la posicion, F, U y la
-- funcion que gira un vector igual, o nil si no toca.
local function rigCarry(o, Pm, p, F, U, now)
    local sp = CH.spd
    if not (sp and sp.rig and o and C.BM and C.BM.objFrame and C.motion) then return nil end
    local of = C.BM.objFrame(o)
    local q = of and of.x and of.y and quat(of.x, of.y)
    local q0 = sp.q
    sp.q = q
    if not (q and q0) then return nil end
    local dur = tonumber(C.cfg.chase.speed_blend) or 0
    local u = dur > 0 and (now - sp.t0) / dur or 1
    if u >= 1 then sp.rig = nil; return nil end
    if u < 0 then u = 0 end
    local w = 1 - u * u * u * (u * (u * 6 - 15) + 10)
    local MO = C.motion
    local r = MO.qlog(MO.qmul(q, MO.qconj(q0)))
    local th = math.sqrt(dot(r, r))
    if not (th > 1e-7 and th < 0.6) then return nil end          -- nada que girar, o un salto (otro avion, un tiron): no se arrastra
    local a = scale(r, 1 / th)
    local ang = th * w
    local np = add3(Pm, rot(sub(p, Pm), a, ang))
    -- la orientacion: con el nivelado puesto, onboard solo seguia el rumbo del avion (el alabeo y el cabeceo los quitaba el nivelado)
    local a2, ang2 = a, ang
    if C.free and C.free.level and (C.free.level() or 0) > 0 then a2, ang2 = UP, r.y * w end
    local function rotf(v) return rot(v, a2, ang2) end
    local nF = unit(rotf(F))
    local nU = nF and rotf(U)
    nU = nU and unit(sub(nU, scale(nF, dot(nF, nU))))
    if not (nF and nU) then return nil end
    return np, nF, nU, rotf
end

local function freeOrbit(Pm, OP, dt, now, o)
    pointVel(OP, dt)                          -- la velocidad del punto sigue al dia (para el viaje al salir de la orbita libre)
    local cam = readCam()
    if not cam then return false end
    CH.hand = cam.hand
    local ref, fp = refKey(), CH.fprev
    local d = nil
    if fp and fp.ref == ref then d = sub(OP, fp.p)
    elseif fp and fp.id == CH.id and fp.pm then d = sub(Pm, fp.pm) end
    if d then
        -- un salto no se arrastra: mas de 1500 m/s (tras un tiron largo de DCS el avion se ha movido mucho, pero en ese tiempo)
        local lim = 1500 * math.max(now - (fp.t or now), 0.05)
        if dot(d, d) < lim * lim and dot(d, d) > 0 then
            local p, F, U, rotf = add3(cam.p, d), cam.F, cam.U, nil
            local okR, np, nF, nU, rf = pcall(rigCarry, o, Pm, p, F, U, now)
            if okR and np then p, F, U, rotf = np, nF, nU, rf end
            setCam(p, F, U)
            if C.free and C.free.carry then C.free.carry(sub(p, cam.p), rotf) end
        end
    end
    CH.fprev = { ref = ref, id = CH.id, t = now, p = { x = OP.x, y = OP.y, z = OP.z }, pm = { x = Pm.x, y = Pm.y, z = Pm.z } }
    CH.refP = { x = OP.x, y = OP.y, z = OP.z }
    CH.hist = nil
    return 'carry'
end

X.followPoint = followPoint
X.readAxes = readAxes
X.chasePose = chasePose
X.attitudeRate = attitudeRate
X.onboardPose = onboardPose
X.pointVel = pointVel
X.armLocal = armLocal
X.stepLocal = stepLocal
X.stepWorld = stepWorld
X.applyLevel = applyLevel
X.freeOrbit = freeOrbit
end
