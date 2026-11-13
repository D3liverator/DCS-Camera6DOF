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

-- un fotograma (Camera6DOF_Frame)
function D.frame()
    local raw = os.clock()
    local now = C.frameClock and C.frameClock(raw) or raw
    C.setFrameTime(now)
    if C.frameCamReset then C.frameCamReset() end     -- camara puesta por el mod en este fotograma (engine.lua)
    if C.rec then pcall(C.rec.frameBegin, raw) end      -- se graba la hora de os.clock: la reproduccion la suaviza igual
    if C.camObs then                                     -- camara al empezar el fotograma: velocidad para el modelo de movimiento
        pcall(function()
            local c = type(LoGetCameraPosition) == 'function' and LoGetCameraPosition()
            if type(c) == 'table' and C.vec.finiteVec(c.p) and C.vec.finiteVec(c.x) and C.vec.finiteVec(c.y) then
                local F = C.vec.unit(c.x); local U = F and C.vec.unit(C.vec.sub(c.y, C.vec.scale(F, C.vec.dot(F, c.y))))
                if F and U then C.camObs.feed(now, { x = c.p.x, y = c.p.y, z = c.p.z }, C.vec.quat(F, U)) end
            end
        end)
    end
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
    if C.rec then pcall(C.rec.frameEnd, okN and kind or '?', V.layer, okN and owner or '?') end
    C.setFrameTime(nil)
    if C.frameCamReset then C.frameCamReset() end
end

return D
end
