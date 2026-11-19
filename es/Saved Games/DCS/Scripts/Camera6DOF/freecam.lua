-- Camera6DOF - freecam.lua   (motor del mod)
-- Hecho por Deliverator. Se puede redistribuir citando la autoria; no se permite su uso comercial sin contacto previo con el autor.
-- Movimiento de la camara con los ejes: suavizado, velocidad, nivelado, seguimiento de objetivo, zoom automatico (datos para el
-- hook) y camara en mano. FC.set = ordenes del hook (Camera6DOF_Set); FC.step = un paso (una vez por fotograma o por orden).
return function(C)
local vec, BM, S = C.vec, C.BM, C.S
local finite, finiteVec, dot, cross, scale, sub, add3, unit, rot = vec.finite, vec.finiteVec, vec.dot, vec.cross, vec.scale, vec.sub, vec.add3, vec.unit, vec.rot
local FC = {}
local KEYS = { 'fwd', 'up', 'right', 'pan', 'tilt', 'roll' }
local target, cur = {}, {}
for _, k in ipairs(KEYS) do target[k] = 0; cur[k] = 0 end

local MAXDT = 0.1
local moveMul, turnMul, levelCode = 1, 1, 0   -- multiplicadores de velocidad y nivelado (1 = cabeceo, 2 = alabeo)
-- seguimiento: desplazamiento de encuadre (rad; TK.offFP / TK.offFT = fraccion del margen de encuadre, -1..1, modo relativo a la imagen)
-- y posicion / velocidad de la camara y giro propio filtrado (compensacion del retraso)
local TK = { offPan = 0, offTilt = 0, offFP = 0, offFT = 0, cam = nil, camV = nil, w = nil, seed = nil, fresh = nil, mt = nil, mu = nil }
local curFov = nil                       -- FOV horizontal actual (grados), lo manda el hook
local azOn = false                      -- zoom automatico (publicar distancia)
-- camara en mano: on = pedida; clean = pose limpia (sin vaiven) del ultimo paso; hold = pausa por cambio de avion; ref = posicion y
-- direccion en que se dejo la camara con el vaiven aplicado; w = intensidad 0..1; p = ultimo desplazamiento aplicado
local SH = { on = false, clean = nil, hold = false, ref = nil, w = 0, p = nil }
local CX = { tr = nil, base = nil }      -- viaje de marcador en curso y los ejes al empezarlo (cancelar por eje, FC.set)
local azT, azSeq = -1e9, 0
local AZ_PAD = 10                       -- metros: medio tamano de un avion (para que no quede cortado en el borde)
local tgtT, tgtLive = -1e9, false        -- datos del objetivo para el control remoto
local trackOn = false                    -- seguimiento de objetivo pedido por el hook
local levelW, levelLast = 0, 0              -- fuerza del nivelado (0..1, suavizada) y ultimo codigo pedido
local lastSet, lastStep = -1e9, nil
local WATCHDOG = 1                     -- s sin ordenes del hook -> la camara se para sola (el hook repite la orden cada 0,3 s como mucho)
local lastMoveLog, firstCam = -1e9, true
local nSteps, nOver, nOverLogged = 0, 0, 0

-- Partes de step() que van aparte (v0.11.1): asi step() no se acerca al limite de 60 upvalues de Lua 5.1.
-- Datos del objetivo para el plugin de Touch Portal (el hook los lee y los publica con el estado), cada 0.5 s
local function publishTarget(now, cam)
    tgtT = now
    local ti = BM.trackInfo()
    local f = S.hookFile('tgt')
    if f then
        if ti and ti.p and finiteVec(ti.p) then
            local d = sub(ti.p, cam.p)
            local agl = -1
            if type(LoGetAltitude) == 'function' then
                local okA, g = pcall(LoGetAltitude, ti.p.x, ti.p.z)
                if okA and tonumber(g) then agl = ti.p.y - tonumber(g) end
            end
            local spd = (ti.v and finiteVec(ti.v)) and math.sqrt(dot(ti.v, ti.v)) or -1
            f:write(string.format('%s\t%s\t%d\t%.0f\t%.0f\t%.0f\t%.1f\n', (tostring(ti.group):gsub('[\t\r\n]', ' ')),
                (tostring(ti.type):gsub('[\t\r\n]', ' ')), ti.n, math.sqrt(dot(d, d)), ti.p.y, agl, spd))
        else f:write('-\n') end
        f:close()
        tgtLive = true
    end
end
-- Zoom automatico: distancia al objetivo y FOV que necesita el grupo, para el hook (10 veces / s)
local function publishAutozoom(now, cam, Tp, F, U)
    local cfg = C.cfg
    azT, azSeq = now, azSeq + 1
    local dd = sub(Tp, cam.p)
    -- FOV horizontal minimo para que todo el grupo quepa en el autozoom.fit % central de la imagen (-1 = sin limite).
    -- Se mide con la direccion actual de la camara: incluye el desplazamiento de encuadre (pan / tilt).
    local need = -1
    local fit = cfg.autozoom.fit / 100
    -- v0.34.1: al cambiar de objetivo la camara tarda en girar hacia el nuevo. Mientras llega (hasta estar a 3 grados o
    -- 3 x track.smoothing s, 2 s como poco) el encuadre se mide como si ya lo mirase: medido con la direccion de la camara,
    -- el grupo nuevo salia muy lejos del eje y el zoom se abria de golpe (y la referencia nueva se tomaba a medio abrir)
    do
        local sd = BM.trackSeed and BM.trackSeed() or nil
        if sd ~= TK.azSeed then
            if TK.azSeed ~= nil and sd ~= nil then TK.azHold = now end
            TK.azSeed = sd
        end
        if TK.azHold then
            local Fd = unit(dd)
            local c = Fd and dot(F, Fd) or 1
            if not Fd or c > 0.99863 or now - TK.azHold > math.max(2, 3 * cfg.track.smoothing) then TK.azHold = nil
            else
                local Ud = unit(sub(U, scale(Fd, dot(U, Fd))))
                if Ud then F, U = Fd, Ud else TK.azHold = nil end
            end
        end
    end
    if fit > 0.05 and BM.trackMembers then
        local mem = BM.trackMembers()
        if mem and #mem > 0 then
            local Rc = cross(F, U)
            local th, tv = 0, 0                                       -- tangentes maximas (horizontal / vertical)
            for _, mp in ipairs(mem) do
                local r = sub(mp, cam.p)
                local z = dot(r, F)
                local dist = math.sqrt(dot(r, r))
                -- a mas de ~80 grados del eje (o detras: la camara entre los aviones) no se puede encuadrar: no cuenta
                if z > dist * 0.17 then
                    local pad = AZ_PAD / z                                -- tamano del propio avion
                    th = math.max(th, math.abs(dot(r, Rc)) / z + pad)
                    tv = math.max(tv, math.abs(dot(r, U)) / z + pad)
                end
            end
            local t = math.max(th, tv * S.ASPECT) / fit                  -- tan(FOV/2) necesaria
            if t > 0 then need = math.deg(2 * math.atan(t)) end
        end
    end
    local f = S.hookFile('az')
    if f then f:write(string.format('%d %s %.2f %.3f\n', azSeq, tostring(BM.trackSeed and BM.trackSeed() or '-'), math.sqrt(dot(dd, dd)), need)); f:close() end
end
-- Camara en mano: devuelve la orientacion con el vaiven (y mueve cam.p)
local function applyShake(now, cam, F, U, sk)
    -- suma de senos de frecuencias no multiplas (movimiento organico, sin repetirse)
    local w = 2 * math.pi * sk.frequency
    local function nz(a, b, c) return (0.6 * math.sin(w * now + a) + 0.3 * math.sin(w * 2.31 * now + b) + 0.4 * math.sin(w * 0.53 * now + c)) / 1.3 end
    local A = math.rad(sk.amplitude) * SH.w
    local P = sk.position * SH.w
    local sp = { y = A * nz(0.0, 1.7, 4.1), t = A * nz(2.3, 0.4, 5.2), r = 0.5 * A * nz(4.4, 3.1, 0.9) }
    F = unit(F); U = F and unit(sub(U, scale(F, dot(F, U))))
    if F and U then
        SH.clean = { p = { x = cam.p.x, y = cam.p.y, z = cam.p.z }, F = F, U = U }
        local R0 = cross(F, U)
        local off = add3(add3(scale(R0, P * nz(1.1, 2.9, 0.2)), scale(U, P * nz(3.6, 0.8, 2.2))), scale(F, 0.5 * P * nz(5.0, 1.3, 3.3)))
        F = rot(F, R0, sp.t); U = rot(U, R0, sp.t); F = rot(F, U, sp.y); U = rot(U, F, sp.r)
        cam.p = { x = cam.p.x + off.x, y = cam.p.y + off.y, z = cam.p.z + off.z }
        sp.p = off
        SH.p = sp
        if BM and BM.setShakeOffset then BM.setShakeOffset(off) end
    end
    return F, U
end

local function step()
    local cfg = C.cfg
    local now = C.now()
    -- v0.16.2: sin pasos un rato (la vista de avion llevaba la camara, otra vista): se empieza de cero. La velocidad de los ejes, el
    -- nivelado a medias y el giro inicial del seguimiento eran de antes y, aplicados de golpe, hacian saltar la camara (8 m con la
    -- palanca a fondo al pulsar Orbita; el alabeo a 25 grados con el nivelado a medias). La camara en mano vuelve a entrar suave.
    if lastStep and now - lastStep > 0.25 then
        SH.w, SH.p, SH.ref, SH.clean = 0, nil, nil, nil
        for _, k in ipairs(KEYS) do cur[k] = 0 end
        -- v0.40.1: viniendo de onboard a la orbita libre, los ejes suavizados siguen como iban (FC.seedAxes)
        local sd = SH.seedAx
        SH.seedAx = nil
        levelW, C.lastApplied = 0, nil
        TK.mt, TK.mu, TK.lres, TK.w, TK.cam, TK.camV = nil, nil, nil, nil, nil, nil
        if sd and now - sd.t < 0.5 and sd.dt > 0 then
            -- ... y este fotograma ya se mueve (con la duracion del ultimo de onboard): sin un fotograma parado
            for _, k in ipairs(KEYS) do cur[k] = sd[k] end
            lastStep = now - sd.dt
        else
            lastStep = now
            return 'ok'
        end
    end
    local dt = lastStep and (now - lastStep) or 0
    lastStep = now
    if dt <= 0 then return 'ok' end
    if dt > MAXDT then dt = MAXDT end

    local active = (now - lastSet) <= WATCHDOG
    local a = 1
    if cfg.smoothing > 0 then a = 1 - math.exp(-dt / cfg.smoothing) end

    local moving = false
    local bmHold = BM and BM.active()          -- un marcador mueve la camara: sin velocidad residual que pelee con el
    for _, k in ipairs(KEYS) do
        local t = active and target[k] or 0
        if bmHold then t = 0; cur[k] = 0 end
        local v = cur[k] + (t - cur[k]) * a
        if t == 0 and math.abs(v) < 0.0005 then v = 0 end
        cur[k] = v
        if v ~= 0 then moving = true end
    end
    -- Nivelado suavizado: levelW sube hacia 1 mientras se pide (aceleracion progresiva) y
    -- baja hacia 0 al soltar (frenada progresiva); levelLast recuerda que ejes se nivelaban.
    -- Mientras un marcador mueve la camara el nivelado se suspende (si no, pelea con la transicion);
    -- al terminar vuelve a subir de forma suave.
    local bmBusy = BM and BM.active()
    if bmBusy then levelW, C.lastApplied, TK.lres = 0, nil, nil end
    local lvlWant = active and levelCode ~= 0 and not bmBusy
    -- v0.31.2: cerca de la vertical el nivelado se suspende (TK.vz: desde level.vertical_off grados de cabeceo, arriba o abajo,
    -- hasta volver a menos de level.vertical_on; 88,5 y 80): ahi "horizonte recto" no significa nada (un movimiento minimo hace girar la imagen entera) y la camara va como
    -- sin nivelar. Al salir de la zona, por el lado que sea, el nivelado vuelve a empezar: endereza suave lo que haya (media vuelta
    -- si se cruzo la vertical)
    if TK.vz then lvlWant, levelW = false, 0 end
    if lvlWant then levelLast = levelCode end
    local ls = cfg.level.smoothing
    local aL = ls > 0 and (1 - math.exp(-dt / ls)) or 1
    levelW = levelW + ((lvlWant and 1 or 0) - levelW) * aL
    if not lvlWant and levelW < 0.002 then levelW = 0 end
    if not lvlWant and cur.roll ~= 0 then levelW = 0 end     -- v0.16.2: apagado y con el eje de alabeo: manda el eje en el acto
    local leveling = levelW > 0
    if not leveling or levelLast < 2 then TK.lres = nil end
    local tracking = trackOn and active and BM ~= nil and not bmBusy
    if not trackOn and tgtLive then                 -- sin seguimiento: el control remoto deja de mostrar el objetivo
        tgtLive = false
        local f = S.hookFile('tgt')
        if f then f:write('-\n'); f:close() end
    end
    local sk = cfg.shake
    -- v0.14.1: la camara en mano sigue durante los viajes a marcadores y los saltos de grupo (bookmarks.lua pone cada fotograma la
    -- pose limpia del viaje y aqui se le suma el vaiven): antes se cortaba de golpe al salir y volvia de golpe al llegar
    local shWant = (SH.on and active) and 1 or 0
    if sk.ramp > 0 then SH.w = SH.w + (shWant - SH.w) * (1 - math.exp(-dt / sk.ramp)) else SH.w = shWant end
    if shWant == 0 and SH.w < 0.002 then SH.w = 0 end
    local shaking = SH.w > 0 or SH.p ~= nil
    local acted = moving or shaking             -- si nada cambia no hace falta reescribir la camara
    if not moving and not leveling and not tracking and not shaking then C.lastApplied = nil; return 'ok' end

    if type(LoGetCameraPosition) ~= 'function' or type(LoSetCameraPosition) ~= 'function' then
        return 'err:sin_API_de_camara'
    end
    local cam = LoGetCameraPosition()
    if type(cam) ~= 'table' or type(cam.p) ~= 'table' or type(cam.x) ~= 'table'
       or type(cam.y) ~= 'table' or type(cam.z) ~= 'table' then
        return 'err:camara_invalida'
    end
    if not (finiteVec(cam.p) and finiteVec(cam.x) and finiteVec(cam.y) and finiteVec(cam.z)) then
        return 'err:camara_no_finita'                  -- nunca se reescribe una camara con NaN/inf
    end

    -- Diagnostico: si DCS recoloca la camara por su cuenta, la posicion leida no coincide con la que fijamos en el paso anterior.
    if C.lastApplied then
        nSteps = nSteps + 1
        local dx, dy, dz = cam.p.x - C.lastApplied.x, cam.p.y - C.lastApplied.y, cam.p.z - C.lastApplied.z
        local d = math.sqrt(dx * dx + dy * dy + dz * dz)
        if d > 2 then
            nOver = nOver + 1
            if nOverLogged < 8 then
                nOverLogged = nOverLogged + 1
                C.log(string.format('AVISO: DCS movio la camara por su cuenta %.1f m desde nuestra ultima orden (%d de %d pasos)', d, nOver, nSteps))
            end
        end
    end

    local F = unit(cam.x)
    local U = F and unit(sub(cam.y, scale(F, dot(F, cam.y))))
    if not F or not U then return 'err:base_degenerada' end
    if BM and BM.takeWrote and BM.takeWrote() then SH.p = nil end      -- un marcador / salto de grupo ya coloco la camara limpia
    if SH.p and SH.ref and SH.clean then
        -- si la camara sigue donde la dejamos (mas o menos 25 cm / 0.06 grados: DCS guarda la posicion con poca precision),
        -- se recupera la posicion limpia guardada (exacta, sin acumular errores); si DCS la movio, el vaiven ya no esta
        local d = sub(cam.p, SH.ref.p)
        if dot(d, d) <= 0.0625 and dot(F, SH.ref.F) >= 0.9999995 then
            cam.p, F, U = { x = SH.clean.p.x, y = SH.clean.p.y, z = SH.clean.p.z }, SH.clean.F, SH.clean.U
        end
    end
    SH.p, SH.ref, SH.clean = nil, nil, nil
    if BM and BM.setShakeOffset then BM.setShakeOffset(nil) end
    local Rr = cross(F, U)
    local hand = (dot(cam.z, Rr) >= 0) and 1 or -1

    if firstCam then
        firstCam = false
        C.log(string.format('primera camara: p=(%.1f, %.1f, %.1f) adelante=(%.2f, %.2f, %.2f) arriba=(%.2f, %.2f, %.2f) lado_z_vs_derecha=%d',
            cam.p.x, cam.p.y, cam.p.z, F.x, F.y, F.z, U.x, U.y, U.z, hand))
    end

    -- Traslacion relativa a la camara
    -- v0.40.0: al pasar de onboard a la orbita libre la velocidad no salta de la de onboard a la de la camara libre: la vista de
    -- avion da un factor que va de una a otra en chase.speed_blend s (1 fuera de ese cambio). Solo dentro de step().
    local moveMul, turnMul = moveMul, turnMul
    if C.chase and C.chase.speedScale then
        local okS, sm, st = pcall(C.chase.speedScale, now)
        if okS and tonumber(sm) and tonumber(st) then moveMul, turnMul = moveMul * sm, turnMul * st end
    end
    local mv = cfg.speed.move * moveMul * dt
    local p = cam.p
    cam.p = {
        x = p.x + (F.x * cur.fwd + U.x * cur.up + Rr.x * cur.right) * mv,
        y = p.y + (F.y * cur.fwd + U.y * cur.up + Rr.y * cur.right) * mv,
        z = p.z + (F.z * cur.fwd + U.z * cur.up + Rr.z * cur.right) * mv,
    }

    -- Giros (alrededor de los ejes de la propia camara)
    local tn = cfg.speed.turn * turnMul * dt * math.pi / 180
    local aRoll, aTilt, aPan = cur.roll * tn, cur.tilt * tn, -cur.pan * tn
    if tracking then
        -- pan / tilt desplazan el encuadre respecto al objetivo (con retorno suave al soltar); no giran la camara directamente
        local tk = cfg.track
        if tk.offset_frame > 0 then
            -- encuadre relativo a la imagen: el desplazamiento es una fraccion del medio encuadre (offset_frame %), igual con
            -- cualquier zoom. A fondo de eje recorre todo el margen en ~60 / velocidad de giro segundos (50 grados/s -> 1,2 s).
            local hf = math.rad(math.max(0.05, math.min(170, curFov or 60)) / 2)
            local vf = math.atan(math.tan(hf) / S.ASPECT)                -- vertical, con la proporcion de la imagen de DCS
            local lim = tk.offset_frame / 100
            local rt = cfg.speed.turn * turnMul / 60 * dt
            TK.offFP = math.max(-1, math.min(1, TK.offFP + (-cur.pan) * rt))
            TK.offFT = math.max(-1, math.min(1, TK.offFT + cur.tilt * rt))
            if tk.offset_return > 0 then
                local dec = math.exp(-dt / tk.offset_return)
                if math.abs(cur.pan) < 0.01 then TK.offFP = TK.offFP * dec end
                if math.abs(cur.tilt) < 0.01 then TK.offFT = TK.offFT * dec end
            end
            if math.abs(TK.offFP) < 1e-5 then TK.offFP = 0 end
            if math.abs(TK.offFT) < 1e-5 then TK.offFT = 0 end
            TK.offPan = math.atan(TK.offFP * lim * math.tan(hf))
            TK.offTilt = math.atan(TK.offFT * lim * math.tan(vf))
        else
        local mx = tk.offset_max * math.pi / 180
        TK.offPan = TK.offPan + (-cur.pan) * tn
        TK.offTilt = TK.offTilt + cur.tilt * tn
        if tk.offset_return > 0 then
            local dec = math.exp(-dt / tk.offset_return)
            if math.abs(cur.pan) < 0.01 then TK.offPan = TK.offPan * dec end
            if math.abs(cur.tilt) < 0.01 then TK.offTilt = TK.offTilt * dec end
        end
        if TK.offPan > mx then TK.offPan = mx elseif TK.offPan < -mx then TK.offPan = -mx end
        if TK.offTilt > mx then TK.offTilt = mx elseif TK.offTilt < -mx then TK.offTilt = -mx end
        end
        if math.abs(TK.offPan) < 1e-6 then TK.offPan = 0 end
        if math.abs(TK.offTilt) < 1e-6 then TK.offTilt = 0 end
        BM.setTrackOffset(TK.offPan, TK.offTilt)
        aTilt, aPan = 0, 0
    end
    if aRoll ~= 0 then
        U = rot(U, F, aRoll)                      -- alabeo a la derecha: arriba se inclina a la derecha
    end
    if aTilt ~= 0 then
        local R2 = cross(F, U)
        F = rot(F, R2, aTilt)                     -- cabeceo positivo: mirar hacia arriba
        U = rot(U, R2, aTilt)
    end
    if aPan ~= 0 then
        F = rot(F, U, aPan)                       -- giro positivo: mirar hacia la derecha
    end

    -- Seguimiento de objetivo: gira hacia el punto (avion o centro del grupo) con amortiguacion; el alabeo lo corrige el nivelado si esta activo
    if tracking then
        local Tp, _, Vt = BM.trackPoint(cam.p, now, cfg.track.radius, cfg.track.lead, cfg.track.stabilize)
        -- velocidad de la propia camara (F2 y vista de objeto viajan con el avion; en F11, al moverla con los ejes)
        do
            local lp = TK.cam
            if lp and now > lp.t and now - lp.t < 0.2 then
                local d = sub(cam.p, lp.p)
                if dot(d, d) < 2500 then
                    local raw = scale(d, 1 / (now - lp.t))
                    local k = 1 - math.exp(-(now - lp.t) / 0.25)
                    TK.camV = TK.camV and add3(scale(TK.camV, 1 - k), scale(raw, k)) or raw
                    TK.camD = d                             -- lo que se ha movido la camara en este fotograma (exacto)
                else TK.camV, TK.camD = nil, nil end        -- salto de la camara: se vuelve a medir
            else TK.camV, TK.camD, TK.w, TK.fresh = nil, nil, nil, true end   -- el seguimiento no actuaba (transicion, otra vista): giro propio de cero
            local sd = BM.trackSeed and BM.trackSeed()
            if sd ~= TK.seed then TK.seed, TK.w, TK.fresh = sd, nil, true end   -- otro objetivo: el giro propio del anterior no vale
            TK.cam = { p = { x = cam.p.x, y = cam.p.y, z = cam.p.z }, t = now }
        end
        if now - tgtT >= 0.5 and BM.trackInfo then publishTarget(now, cam) end
        if Tp and azOn and now - azT >= 0.1 then publishAutozoom(now, cam, Tp, F, U) end
        if Tp then
            -- Compensacion del retraso: la camara gira por si sola con la velocidad angular con que el objetivo se mueve visto
            -- desde ella (w = r x v / r^2). Asi la amortiguacion (smoothing) solo corrige lo que falta y la camara no se queda
            -- detras del avion aunque el suavizado sea alto. compensate = 0..100 % (0 = como antes: va detras).
            local comp = cfg.track.compensate / 100
            -- v0.33.13: el giro propio dura lo que ha avanzado la simulacion en este fotograma, que es lo que se ha movido el
            -- avion, no lo que dura el fotograma: DCS da pasos de 19, 20 y 21 ms con fotogramas de 20 y, girando 20 ms de giro
            -- cuando el avion avanzo 21, el avion bailaba en la imagen (unos pixeles con el zoom cerrado; grabacion del 16-11)
            local sdt = dt
            do
                local ms = C.modelTimeMs and C.modelTimeMs() or nil
                if ms and TK.simMs and ms >= TK.simMs and ms - TK.simMs < 200 then sdt = (ms - TK.simMs) / 1000 end
                TK.simMs = ms
            end
            if not (Vt and finiteVec(Vt)) and sdt > 0 then TK.w = nil end   -- (con el tiempo de simulacion repetido no hay velocidad nueva: vale la anterior)
            -- v0.9.2 (modelo de movimiento, motion.lua): al empezar el seguimiento o al cambiar de objetivo, si hay que girar mas de 3
            -- grados, el giro hasta el objetivo es un viaje: sale con el giro que llevaba la camara y llega en un tiempo que depende
            -- de track.smoothing y track.rate (antes arrancaba de golpe, con el giro mas rapido al principio)
            if TK.fresh then
                TK.fresh, TK.mt = nil, nil                  -- v0.16.2: el viaje de un seguimiento anterior no vale
                local Fd0 = unit(sub(Tp, cam.p))
                if Fd0 and C.motion then Fd0 = BM.aimDir(Fd0, U, TK.offPan, TK.offTilt) end
                local a0 = Fd0 and math.acos(math.max(-1, math.min(1, dot(F, Fd0)))) or 0
                if a0 > math.rad(3) then
                    local dur = math.max(0.4, 3 * cfg.track.smoothing, 1.875 * a0 / math.max(0.01, math.rad(cfg.track.rate)))
                    local _, w0, fdt = nil, nil, nil
                    if C.camObs then _, w0, fdt = C.camObs.vel(now) end
                    -- v0.11.9: el viaje sale en t0 = un fotograma antes, desde la camara de entonces: a donde mirar en t0 es al objetivo de
                    -- entonces (Tp - Vt * fdt), y el destino gira lo que gira la linea de vista al objetivo (si no, el primer fotograma
                    -- daba un tiron de giro cuando el avion pasa cerca, como en la vista de avion hasta la v0.11.6)
                    local Ft0, tw = Fd0, nil
                    if Vt and finiteVec(Vt) and fdt and fdt > 0 then
                        local r0 = sub(sub(Tp, scale(Vt, fdt)), cam.p)
                        local Fr = unit(r0)
                        if Fr then Ft0 = BM.aimDir(Fr, U, TK.offPan, TK.offTilt) or Fd0 end
                        local rr = dot(r0, r0)
                        if rr > 1 then tw = scale(cross(r0, TK.camV and sub(Vt, TK.camV) or Vt), 1 / rr) end
                    end
                    local Ud0 = unit(sub(U, scale(Ft0, dot(Ft0, U)))) or U
                    TK.mt = C.motion.travel({ p = cam.p, q = C.vec.quat(F, U), w = w0 }, { p = cam.p, q = C.vec.quat(Ft0, Ud0), w = tw }, dur, now - (fdt or 0))
                    TK.mu = U
                end
            end
            if TK.mt then
                -- viaje de giro en curso: el destino es mirar al objetivo de este fotograma (con el desplazamiento de encuadre)
                if aRoll ~= 0 and TK.mu then TK.mu = rot(TK.mu, F, aRoll) end   -- v0.16.2: el eje de alabeo tambien cuenta en el viaje
                local Fdm = unit(sub(Tp, cam.p))
                if Fdm then Fdm = BM.aimDir(Fdm, TK.mu, TK.offPan, TK.offTilt) end
                local Udm = Fdm and unit(sub(TK.mu, scale(Fdm, dot(Fdm, TK.mu))))
                if Fdm and Udm then
                    local _, q, done = C.motion.step(TK.mt, { p = cam.p, q = C.vec.quat(Fdm, Udm) }, now)
                    F, U = C.vec.axes(q); acted = true
                    if done then TK.mt = nil end
                else TK.mt = nil end
            elseif comp > 0 and Vt and finiteVec(Vt) then
                local r = sub(Tp, cam.p)
                local rr = dot(r, r)
                if rr > 1 then
                    -- v0.33.14: el giro del fotograma tiene dos partes. La del avion: su velocidad angular (w = r x v / r^2) por el paso
                    -- de la simulacion; se filtra (la velocidad estimada trae ruido de red; constante de tiempo: 1/4 de smoothing,
                    -- minimo 0.15 s). La de la camara: lo que se ha movido ella en este fotograma, exacto (antes iba con su velocidad
                    -- suavizada y el paso del avion: moviendo la camara deprisa cerca del avion, el avion bailaba en la imagen)
                    local w = scale(cross(r, Vt), 1 / rr)
                    local tw = math.max(0.15, cfg.track.smoothing * 0.25)
                    if TK.w then local kw = 1 - math.exp(-dt / tw); w = add3(scale(TK.w, 1 - kw), scale(w, kw)) end
                    TK.w = w
                    local rv = scale(w, sdt)
                    if TK.camD then rv = sub(rv, scale(cross(r, TK.camD), 1 / rr))
                    elseif TK.camV then rv = sub(rv, scale(cross(r, TK.camV), dt / rr)) end
                    local am = math.sqrt(dot(rv, rv))
                    if am > 1e-9 then
                        local a = math.min(am, 3 * math.max(dt, sdt)) * comp   -- como mucho ~170 grados/s
                        local ax = scale(rv, 1 / am)
                        F = rot(F, ax, a); U = rot(U, ax, a); acted = true
                    end
                end
            end
            local Fd = (not TK.mt) and unit(sub(Tp, cam.p)) or nil
            if Fd then
                Fd = BM.aimDir(Fd, U, TK.offPan, TK.offTilt)
                local c = dot(F, Fd)
                if c > 1 then c = 1 elseif c < -1 then c = -1 end
                local ang = math.acos(c)
                if ang > 1e-5 then
                    local ts = cfg.track.smoothing
                    local st = ts > 0 and ang * (1 - math.exp(-dt / ts)) or ang
                    local mx = cfg.track.rate * dt * math.pi / 180
                    if st > mx then st = mx end
                    local ax = unit(cross(F, Fd))
                    if ax and st > 0 then F = rot(F, ax, st); U = rot(U, ax, st); acted = true end
                end
            end
        end
    end

    -- Nivelado con el horizonte (el mundo tiene 'arriba' = +y).
    -- Paso maximo = velocidad * levelW (arranque suave); ademas, cerca del objetivo el paso
    -- se limita a una fraccion del error que falta (frenada exponencial, sin rebasar).
    do
        local n = math.sqrt(dot(F, F))
        local ay = n > 0 and math.abs(F.y) / n or 0
        if TK.vz then if ay < math.sin(math.rad(cfg.level.vertical_on)) then TK.vz = nil end
        elseif ay > math.sin(math.rad(cfg.level.vertical_off)) then TK.vz = true; levelW = 0; TK.lres = nil end
    end
    if leveling and not TK.vz then
        local maxA = cfg.level.rate * levelW * dt * math.pi / 180
        local kb = ls > 0 and (1 - math.exp(-dt / ls)) or 1
        local function stepTo(err)                       -- angulo a girar para reducir 'err' (rad)
            if math.abs(err) < 1e-9 then return 0 end
            local lim = math.min(maxA, math.abs(err) * kb)
            if math.abs(err) < 0.00002 then return err end
            if err > lim then return lim elseif err < -lim then return -lim end
            return err
        end
        if levelLast % 2 == 1 and not tracking and math.abs(F.y) < 0.9999 then          -- cabeceo a 0
            local R2 = cross(F, U)
            local e = math.asin(math.max(-1, math.min(1, F.y)))
            local d = stepTo(-e)
            if U.y < 0 then d = -d end                       -- v0.16.2: con la camara boca abajo el giro es al reves
            if d ~= 0 then acted = true end
            F = rot(F, R2, d)
            U = rot(U, R2, d)
        end
        if levelLast >= 2 then                                           -- alabeo a 0
            local F1 = unit(F)
            if F1 and math.abs(F1.y) < 0.9999 then
                local Ut = unit(sub({ x = 0, y = 1, z = 0 }, scale(F1, F1.y)))
                local U1 = unit(sub(U, scale(F1, dot(F1, U))))
                if Ut and U1 then
                    local phi = math.atan2(dot(cross(U1, Ut), F1), dot(U1, Ut))
                    -- v0.13.0: lo que queda por enderezar al empezar (TK.lres) se quita suave; el alabeo que aparece despues (los giros
                    -- del seguimiento no son alrededor de la vertical y cada fotograma metian un poco: con el paso limitado quedaba
                    -- torcida) se quita entero en el mismo fotograma
                    local res = TK.lres
                    -- v0.16.2: al apagarlo (bajando levelW) solo el paso suave: lo que aparece no se quita entero (si no, el eje de
                    -- alabeo no hacia nada hasta que levelW llegaba a 0, 1,2 s)
                    if res == nil or not lvlWant or math.abs(phi - res) > math.pi then res = phi end
                    local sr = stepTo(res)
                    local d = (phi - res) + sr
                    TK.lres = res - sr
                    if d ~= 0 then acted = true end
                    U = rot(U1, F1, d)
                end
            end
        end
    end

    if shaking and SH.w > 0 then F, U = applyShake(now, cam, F, U, sk) end
    if not acted then                           -- nivelado ya en el horizonte y sin movimiento: no se toca
        C.lastApplied = { x = cam.p.x, y = cam.p.y, z = cam.p.z }
        return 'ok'
    end
    F = unit(F)
    U = F and unit(sub(U, scale(F, dot(F, U))))
    if not F or not U then return 'err:base_degenerada' end
    Rr = cross(F, U)
    cam.x, cam.y, cam.z = F, U, scale(Rr, hand)
    if not (finiteVec(cam.p) and finiteVec(F) and finiteVec(U) and finiteVec(cam.z)) then
        for _, k in ipairs(KEYS) do target[k] = 0; cur[k] = 0 end
        levelW, levelLast, C.lastApplied = 0, 0, nil
        return 'err:resultado_no_finito'
    end
    LoSetCameraPosition(cam)
    SH.ref = SH.p and { p = { x = cam.p.x, y = cam.p.y, z = cam.p.z }, F = F } or nil
    C.lastApplied = { x = cam.p.x, y = cam.p.y, z = cam.p.z }

    if now - lastMoveLog >= 2 then
        lastMoveLog = now
        C.log(string.format('mueve: p=(%.1f, %.1f, %.1f) adelante=(%.2f, %.2f, %.2f) arriba=(%.2f, %.2f, %.2f) vel[fwd %.2f right %.2f up %.2f | pan %.2f tilt %.2f roll %.2f]',
            cam.p.x, cam.p.y, cam.p.z, F.x, F.y, F.z, U.x, U.y, U.z,
            cur.fwd, cur.right, cur.up, cur.pan, cur.tilt, cur.roll))
    end
    return 'ok'
end

---------------------------------------------------------------------------
-- API para el hook: la orden 'return Camera6DOF_Set(...)' (cola del motor)
-- Valores ya procesados (zona muerta y curva), de -1 a 1.
---------------------------------------------------------------------------
function FC.set(fwd, up, right, pan, tilt, roll, mode, mmul, tmul, level, track, fov)
    local cfg = C.cfg
    if not cfg.enabled then return 'ok' end
    local function n(v, d, lo, hi)
        v = tonumber(v); if not finite(v) then return d end
        if lo and v < lo then return lo elseif hi and v > hi then return hi end
        return v
    end
    local prev = { fwd = target.fwd, up = target.up, right = target.right, pan = target.pan, tilt = target.tilt, roll = target.roll }
    target.fwd   = n(fwd, 0, -2, 2)
    target.up    = n(up, 0, -2, 2)
    target.right = n(right, 0, -2, 2)
    target.pan   = n(pan, 0, -2, 2)
    target.tilt  = n(tilt, 0, -2, 2)
    target.roll  = n(roll, 0, -2, 2)
    moveMul  = n(mmul, 1, 0, 100)
    turnMul  = n(tmul, 1, 0, 100)
    levelCode = n(level, 0, -1, 3)
    do local fv = tonumber(fov); if fv and finite(fv) and fv > 0 and fv < 180 then curFov = fv end end
    do
        local flags = math.floor(n(track, 0, 0, 15))     -- (el bit 16, vista de avion, se quito en la v0.11.0: va por Camera6DOF_Btn)
        local want = flags % 2 == 1
        azOn = math.floor(flags / 2) % 2 == 1
        SH.on = math.floor(flags / 4) % 2 == 1
        if BM and BM.setSticky then pcall(BM.setSticky, math.floor(flags / 8) % 2 == 1) end
        if trackOn and not want and BM then pcall(BM.trackReset) end
        if not want then TK.offPan, TK.offTilt, TK.offFP, TK.offFT, TK.mt = 0, 0, 0, 0, nil end
        trackOn = want
        if BM then pcall(BM.setTrack, want, cfg.track.radius, cfg.track.lead, cfg.track.stabilize) end
    end
    if levelCode < 0 then
        -- parada en seco (el hook sale de la camara libre): sin acabar los suavizados
        for _, k in ipairs(KEYS) do target[k] = 0; cur[k] = 0 end
        levelCode, levelW, levelLast, C.lastApplied = 0, 0, 0, nil
        trackOn, azOn, SH.on, SH.w, SH.p, SH.ref, SH.clean = false, false, false, 0, nil, nil, nil
        if BM and BM.setShakeOffset then pcall(BM.setShakeOffset, nil) end
        TK.offPan, TK.offTilt, TK.offFP, TK.offFT = 0, 0, 0, 0
        if BM then pcall(BM.trackReset); pcall(BM.setTrack, false) end
        moveMul, turnMul = 1, 1
        return 'ok'
    end
    lastSet = C.now()
    -- un marcador o salto de grupo en curso se cancela si se MUEVE un eje (no por un eje que se queda fijo desviado: un valor
    -- atascado, p. ej. tras pasar el foco a otra ventana, cancelaba todos los marcadores al instante)
    -- v0.16.2: se compara con el eje al empezar el viaje (antes, con la orden anterior: como ahora va una por fotograma, empujar la
    -- palanca despacio no lo cancelaba)
    local tr = BM and BM.active() and (BM.current and BM.current() or true) or nil
    if tr then
        if CX.tr ~= tr then CX.tr, CX.base = tr, prev end
        for _, k in ipairs(KEYS) do
            if math.abs(target[k]) > 0.001 and math.abs(target[k] - (CX.base[k] or 0)) > 0.05 then
                local v = C.camObs and C.camObs.vel(C.now())
                BM.cancel(); CX.tr = nil
                -- sale con la velocidad que llevaba el viaje (en unidades de eje, en los ejes de la camara), no parada en seco
                local cam = v and finiteVec(v) and type(LoGetCameraPosition) == 'function' and LoGetCameraPosition()
                local F = cam and type(cam.x) == 'table' and unit(cam.x)
                local U = F and type(cam.y) == 'table' and unit(sub(cam.y, scale(F, dot(F, cam.y))))
                local sp = cfg.speed.move * moveMul
                if F and U and sp > 0 then
                    local Rr = cross(F, U)
                    local function cl(x) x = x / sp; if x > 1 then return 1 elseif x < -1 then return -1 end return x end
                    cur.fwd, cur.up, cur.right = cl(dot(v, F)), cl(dot(v, U)), cl(dot(v, Rr))
                end
                break
            end
        end
    else CX.tr = nil end
    return 'ok'
end

FC.step = step
-- v0.41.0: los ejes suavizados de la camara libre, si esta en marcha (para que sigan igual al engancharse al avion desde la orbita libre)
function FC.curAxes()
    if not lastStep or C.now() - lastStep > 0.25 then return nil end
    local c = {}
    for _, k in ipairs(KEYS) do c[k] = cur[k] end
    return c
end
function FC.axes()
    -- v0.16.2: con la misma parada que la camara libre (si el hook deja de mandar ordenes, la vista de avion tampoco sigue girando)
    if C.now() - lastSet > WATCHDOG then return { fwd = 0, pan = 0, tilt = 0, right = 0, up = 0, roll = 0 } end
    return { fwd = target.fwd, pan = target.pan, tilt = target.tilt, right = target.right, up = target.up, roll = target.roll }
end
function FC.tracking() return trackOn end      -- v0.26.2: seguimiento pedido (enfoque automatico de dof.lua)
function FC.mul() return moveMul, turnMul end   -- v0.21.2: multiplicadores de velocidad (aumentada / ajuste), tambien en onboard
function FC.shakeOn() return SH.on end      -- camara en mano pedida (en onboard la hace chase.lua, v0.11.7)
function FC.level() return levelCode end      -- nivelado pedido (0 nada, 1 cabeceo, 2 alabeo, 3 ambos): tambien en onboard (chase.lua)
function FC.stats() return nSteps, nOver end
-- orbita libre (chase.lua, v0.14.0): la camara se ha llevado d (lo que se movio el avion); lo que freecam recuerda de su posicion
-- (camara en mano, comprobacion de que DCS no la mueve) se lleva lo mismo
-- rotf (v0.40.1): ademas la camara ha girado (soltandose poco a poco del avion al venir de onboard): rotf(v) gira un vector igual
function FC.carry(d, rotf)
    local function mv(p) if p then p.x, p.y, p.z = p.x + d.x, p.y + d.y, p.z + d.z end end
    if SH.ref then mv(SH.ref.p) end
    if SH.clean then mv(SH.clean.p) end
    mv(C.lastApplied)
    if rotf then
        if SH.ref and SH.ref.F then SH.ref.F = rotf(SH.ref.F) end
        if SH.clean then
            if SH.clean.F then SH.clean.F = rotf(SH.clean.F) end
            if SH.clean.U then SH.clean.U = rotf(SH.clean.U) end
        end
    end
end
-- v0.40.1: los ejes suavizados de onboard pasan a la orbita libre (chase.lua, al cambiar de modo): con el eje empujado la camara
-- no se para un instante para volver a arrancar
function FC.seedAxes(c, dt)
    if type(c) ~= 'table' then return end
    local s = { t = C.now(), dt = math.max(0, math.min(MAXDT, tonumber(dt) or 0)) }
    for _, k in ipairs(KEYS) do s[k] = tonumber(c[k]) or 0 end
    SH.seedAx = s
end
return FC
end
