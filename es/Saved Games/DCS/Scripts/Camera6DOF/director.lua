-- Camera6DOF - director.lua   (motor del mod, en el hook)
-- Hecho por Deliverator. Se puede redistribuir citando la autoria; no se permite su uso comercial sin contacto previo con el autor.
-- Director de camara: decide en cada fotograma quien mueve la camara, por orden de prioridad (solo en la camara libre, F11):
--   1. marcador, salto de grupo o recorrido (bookmarks.lua; el recorrido lo prepara route.lua, v0.18.0)
--   2. vista de avion (chase.lua); en la orbita libre (v0.14.0) la lleva con el avion y la mueve despues freecam.lua
--   3. movimiento con los ejes, seguimiento, nivelado y camara en mano (freecam.lua)
--   (si nadie la mueve, o fuera de F11, la camara es la de DCS)
-- Cada cambio de "quien lleva la camara" y de vista queda en Camera6DOF_Engine.log (lineas "director:").
-- La vista (V.kind() y la capa que avisa el hook) se manda al hook ('vk <vista> <capa>') al cambiar y cada segundo: el hook la
-- usa para comprobar que Export tiene la misma capa que el.
return function(C)
local V, FC, BM = C.views, C.free, C.BM
local D = { owner = nil, kind = nil, logs = 0 }
local viewT = -1e9

-- Para el control remoto: el grupo que se ve y a cual irian "avion siguiente / anterior" (nombres del editor de misiones; grupos
-- cercanos, en el orden del salto de grupo) y los marcadores. Fuera de F11 se escribe "-".
local function viewWrite(now)
    if now - viewT < 0.5 then return end
    viewT = now
    local mode = (V.layer == 'free') and 'free' or nil
    local vi = (mode and BM and BM.viewInfo) and BM.viewInfo(mode) or nil
    local f = C.S.hookFile('view')
    if not f then return end
    if vi then
        local function c(x) return (tostring(x or ''):gsub('[\t\r\n]', ' ')) end
        -- marcadores: actual, siguiente y anterior (vista de avion en modo onboard: los del avion seguido, v0.9.6)
        local bl = 'free'
        if C.chase and C.chase.mode_ and C.chase.mode_() == 'onboard' then bl = 'chase' end
        local bp = BM.bmPreview and BM.bmPreview(bl) or nil
        bp = bp or { n = 0, cur = 0, next_i = 0, next = '', prev_i = 0, prev = '' }
        f:write(string.format('%s\t%s\t%s\t%s\t%d\t%s\t%d\t%s\t%d\t%d\t%d\t%d\t%s\t%d\t%s\n', mode, c(vi.group), c(vi.unit), c(vi.type), tonumber(vi.n) or 0,
            c(vi.next), tonumber(vi.next_n) or 0, c(vi.prev), tonumber(vi.prev_n) or 0,
            tonumber(bp.n) or 0, tonumber(bp.cur) or 0, tonumber(bp.next_i) or 0, c(bp.next), tonumber(bp.prev_i) or 0, c(bp.prev)))
    else
        f:write('-\n')
    end
    f:close()
end


local function note(now, chaseOwn)
    local owner = 'normal'
    if chaseOwn then owner = 'vista de avion'
    elseif D.ofree then owner = 'orbita libre'
    elseif BM and BM.active() then owner = 'marcador' end
    local kind = V.kind()
    if (owner ~= D.owner or kind ~= D.kind) and D.logs < 300 then
        D.logs = D.logs + 1
        C.log(string.format('director: vista %s, camara: %s', kind, owner == 'normal' and 'ejes / DCS' or owner))
    end
    D.owner, D.kind = owner, kind
    return owner, kind
end

-- v0.33.3: diagnostico de "la camara se mueve sola". Compara la camara al empezar cada fotograma con la del final del anterior
-- (la que puso el mod o, si no puso ninguna, la que habia): lo que cambia entre medias lo ha hecho DCS (sus propias asignaciones
-- de la camara libre: otro mando, el raton, el teclado). Se suma con signo en ventanas de 3 s (el ruido se anula, lo que deriva
-- no) y se anota en el log si pasa de 0,8 grados/s o 0,5 m/s. Solo en F11 con la camara de los ejes (no en viajes ni en la
-- vista de avion, que ponen la camara sin leerla).
-- v0.40.0: saltaba sin motivo (logs del usuario). Ahora: (1) hacen falta DOS ventanas seguidas por encima del umbral (6 s: un
-- momento suelto no cuenta); (2) no se mide en los 3 s siguientes a entrar en F11 o a recuperar la camara de los ejes (DCS
-- todavia acomoda su camara); (3) no se mide mirando casi en vertical (a menos de 20 grados): alli DCS devuelve la camara algo
-- distinta de la que se le puso (sus angulos no dan para mas) y parecia un giro; (4) el umbral de giro pasa de 0,3 a 0,8 grados/s.
local DW = { prev = nil, t0 = nil, yaw = 0, pitch = 0, mv = nil, idle = 0, n = 0, logT = -1e9, logs = 0, hit = 0, since = nil }
local function driftReset(keep) DW.t0, DW.yaw, DW.pitch, DW.mv, DW.idle, DW.n = nil, 0, 0, { x = 0, y = 0, z = 0 }, 0, 0; if not keep then DW.hit = 0 end end
driftReset()
local function driftBegin(now, c0)
    local p = DW.prev
    DW.prev = nil
    if not (c0 and p) or now - p.t > 0.25 then driftReset(); return end
    local vec = C.vec
    local dF = vec.sub(c0.F, p.F)
    local yaw, pitch = vec.dot(dF, vec.cross(p.F, p.U)), vec.dot(dF, p.U)
    local d = vec.sub(c0.p, p.p)
    if math.abs(yaw) > 0.09 or math.abs(pitch) > 0.09 or vec.dot(d, d) > 2500 then driftReset(); return end   -- salto (cambio de vista, corte)
    if math.abs(c0.F.y) > 0.94 or math.abs(p.F.y) > 0.94 then driftReset(); return end                         -- casi en vertical: no se mide
    DW.t0 = DW.t0 or p.t
    DW.yaw, DW.pitch, DW.n = DW.yaw + yaw, DW.pitch + pitch, DW.n + 1
    if p.idle then DW.idle = DW.idle + 1; DW.mv = vec.add3(DW.mv, d) end    -- la posicion, solo si el mod no la puso (precision)
    local T = now - DW.t0
    if T < 3 then return end
    local wy, wp = math.deg(DW.yaw) / T, math.deg(DW.pitch) / T
    local v = DW.idle > 0 and math.sqrt(vec.dot(DW.mv, DW.mv)) / T or 0
    local over = math.abs(wy) > 0.8 or math.abs(wp) > 0.8 or v > 0.5
    DW.hit = over and DW.hit + 1 or 0
    if over and DW.hit >= 2 and now - DW.logT >= 20 and DW.logs < 20 then
        DW.logT, DW.logs = now, DW.logs + 1
        C.log(string.format('la camara se mueve sola: DCS la gira %+.2f grados/s a la derecha y %+.2f grados/s hacia arriba%s entre ' ..
            'fotogramas (%s). No es el mod: revisar en los controles de DCS las asignaciones de la camara libre (otro mando, raton, teclado)',
            wy, wp, DW.idle > 0 and string.format(' y la desplaza %.2f m/s', v) or '',
            DW.idle >= DW.n and 'el mod no la movia' or (DW.idle > 0 and 'el mod la movia a ratos' or 'ademas de lo que la mueve el mod')))
    end
    driftReset(true)
end
local function driftEnd(now, c0, owner)
    DW.prev = nil
    if V.layer ~= 'free' or owner ~= 'normal' then DW.since = nil; return end
    DW.since = DW.since or now
    if now - DW.since < 3 then return end                 -- recien llegada a la camara de los ejes: aun no se mide
    local set = C.frameCamGet and C.frameCamGet()
    if set then
        local vec = C.vec
        local F = type(set.x) == 'table' and vec.finiteVec(set.x) and vec.unit(set.x)
        local U = F and type(set.y) == 'table' and vec.finiteVec(set.y) and vec.unit(vec.sub(set.y, vec.scale(F, vec.dot(F, set.y))))
        if F and U and type(set.p) == 'table' and vec.finiteVec(set.p) then
            DW.prev = { t = now, F = F, U = U, p = { x = set.p.x, y = set.p.y, z = set.p.z }, idle = false }
        end
    elseif c0 then
        DW.prev = { t = now, F = c0.F, U = c0.U, p = c0.p, idle = true }
    end
end

-- un fotograma (Camera6DOF_Frame)
function D.frame()
    local raw = os.clock()
    local now = C.frameClock and C.frameClock(raw) or raw
    C.setFrameTime(now)
    if C.frameCamReset then C.frameCamReset() end     -- camara puesta por el mod en este fotograma (engine.lua)
    if C.rec then pcall(C.rec.frameBegin, raw) end      -- se graba la hora de os.clock: la reproduccion la suaviza igual
    local c0 = nil                                       -- camara al empezar el fotograma (F, U, p)
    pcall(function()
        local c = type(LoGetCameraPosition) == 'function' and LoGetCameraPosition()
        if type(c) == 'table' and C.vec.finiteVec(c.p) and C.vec.finiteVec(c.x) and C.vec.finiteVec(c.y) then
            local F = C.vec.unit(c.x); local U = F and C.vec.unit(C.vec.sub(c.y, C.vec.scale(F, C.vec.dot(F, c.y))))
            if F and U then c0 = { F = F, U = U, p = { x = c.p.x, y = c.p.y, z = c.p.z } } end
        end
    end)
    if c0 and C.camObs then pcall(C.camObs.feed, now, c0.p, C.vec.quat(c0.F, c0.U)) end   -- velocidad para el modelo de movimiento
    pcall(driftBegin, now, c0)
    if BM and BM.newFrame then BM.newFrame() end         -- la lista de objetos del mundo se vuelve a pedir en este fotograma
    local okW, errW = pcall(viewWrite, now)
    if not okW then C.noteError('datos de vista: ' .. tostring(errW)) end
    if C.control and C.control.publish then C.control.publish(now) end   -- eleccion de Touch Portal (v0.12.0)
    if C.route then                                      -- recorridos: estado para Touch Portal (v0.18.0)
        local okR, errR = pcall(C.route.publish, now, C.control and C.control.curMap and C.control.curMap())
        if not okR then C.noteError('recorridos: ' .. tostring(errR)) end
    end
    local okB, errB = pcall(C.linkTick, now)
    if not okB then C.noteError('canal: ' .. tostring(errB)) end
    if BM then
        local okM, errM = pcall(BM.step, now)
        if not okM then C.noteError('marcadores (paso): ' .. tostring(errM)) end
    end
    if C.control then                                    -- botones pendientes de entrar en F11 (control.lua)
        local okK, errK = pcall(C.control.tick, now)
        if not okK then C.noteError('botones: ' .. tostring(errK)) end
    end
    -- vista de avion (chase.lua): lleva la camara en F11; un marcador o un salto de grupo, o salir de F11, la apagan
    local CHs, chaseOwn = C.chase, false
    D.ofree = false
    if CHs and CHs.active() then
        if V.layer ~= 'free' then CHs.stop('fuera de la camara libre')
        elseif BM and BM.active() then CHs.stop('marcador o salto de grupo')
        else
            local okC, cs = pcall(CHs.step, now, FC.axes())
            if not okC then C.noteError('vista de avion: ' .. tostring(cs)); CHs.stop('error')
            elseif cs == 'carry' then D.ofree = true                -- orbita libre: la vista de avion la lleva y freecam la mueve con los ejes
            elseif cs then chaseOwn = true end
        end
    end
    -- (v0.16.2: el vaiven de la camara libre ya no esta puesto: que no cuente al guardar un marcador de F11 desde la vista de avion)
    if chaseOwn and BM and BM.setShakeOffset then pcall(BM.setShakeOffset, nil) end
    if V.layer == 'free' and not chaseOwn then
        local ok, res = pcall(FC.step)
        if not ok then
            C.noteError('step: ' .. tostring(res))
        elseif type(res) == 'string' and res:sub(1, 3) == 'err' then
            C.noteError(res)
        end
    end
    if C.dof then                                        -- enfoque de DCS-Depth-of-Field (dof.lua), con la camara ya puesta
        local okF, errF = pcall(C.dof.frame)
        if not okF then C.noteError('profundidad de campo: ' .. tostring(errF)) end
    end
    local okN, owner, kind = pcall(note, now, chaseOwn)
    pcall(driftEnd, now, c0, okN and owner or nil)
    if C.rec then pcall(C.rec.frameEnd, okN and kind or '?', V.layer, okN and owner or '?') end
    C.setFrameTime(nil)
    if C.frameCamReset then C.frameCamReset() end
end

return D
end
