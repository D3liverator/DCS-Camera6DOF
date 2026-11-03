-- Camera6DOF - director.lua   (entorno Export)
-- Hecho por Deliverator. Se puede redistribuir citando la autoria; no se permite su uso comercial sin contacto previo con el autor.
-- Director de camara: decide en cada fotograma quien mueve la camara, por orden de prioridad:
--   1. transicion entre vistas (transition.lua)
--   2. marcador o salto de grupo / cambio de avion (bookmarks.lua)
--   3. movimiento con los ejes, seguimiento, nivelado y camara en mano (freecam.lua)
--   (si nadie la mueve, la camara es la de DCS)
-- Cada cambio de "quien lleva la camara" y de vista queda en Camera6DOF_Export.log (lineas "director:").
-- La vista (V.kind() y la capa que avisa el hook) se manda al hook ('vk <vista> <capa>') al cambiar y cada segundo: el hook la
-- usa para distinguir cabina, F2 y mapa, y para comprobar que Export tiene la misma capa que el.
return function(C)
local V, T, FC, BM = C.views, C.trans, C.free, C.BM
local D = { owner = nil, kind = nil, logs = 0, vkT = -1e9, vkSent = nil }
local viewT = -1e9

-- Para el control remoto: la aeronave o el grupo que se ve y a cual irian "avion siguiente / anterior" (nombres del editor
-- de misiones). F11 = grupos cercanos (orden del salto de grupo); F2 / Ctrl der.+F2 = objeto mas cercano y grupos Prefijo-N.
-- En cabina u otras vistas se escribe "-".
local function viewWrite(now)
    if now - viewT < 0.5 then return end
    viewT = now
    local mode = (V.layer == 'free' and 'free') or ((V.layer == 'object' or (V.layer == 'none' and V.ext)) and 'ext') or nil
    local vi = (mode and BM and BM.viewInfo) and BM.viewInfo(mode) or nil
    local f = C.S.hookFile('view')
    if not f then return end
    if vi then
        local function c(x) return (tostring(x or ''):gsub('[\t\r\n]', ' ')) end
        -- marcadores (F11 y vista de objeto): actual, siguiente y anterior
        -- (vista de avion en modo onboard: los del avion seguido, v0.9.6)
        local bl = V.layer
        if bl == 'free' and C.chase and C.chase.mode_ and C.chase.mode_() == 'onboard' then bl = 'chase' end
        local bp = (BM.bmPreview and (bl == 'free' or bl == 'object' or bl == 'chase')) and BM.bmPreview(bl) or nil
        bp = bp or { n = 0, cur = 0, next_i = 0, next = '', prev_i = 0, prev = '' }
        f:write(string.format('%s\t%s\t%s\t%s\t%d\t%s\t%d\t%s\t%d\t%d\t%d\t%d\t%s\t%d\t%s\n', mode, c(vi.group), c(vi.unit), c(vi.type), tonumber(vi.n) or 0,
            c(vi.next), tonumber(vi.next_n) or 0, c(vi.prev), tonumber(vi.prev_n) or 0,
            tonumber(bp.n) or 0, tonumber(bp.cur) or 0, tonumber(bp.next_i) or 0, c(bp.next), tonumber(bp.prev_i) or 0, c(bp.prev)))
    else
        f:write('-\n')
    end
    f:close()
end


local function note(now, vb, chaseOwn)
    local owner = 'normal'
    if vb then owner = 'transicion'
    elseif chaseOwn then owner = 'vista de avion'
    elseif BM and BM.active() then owner = 'marcador'
    elseif BM and BM.navActive and BM.navActive() then owner = 'navegacion' end
    local kind = V.kind()
    if kind == 'pending' then return owner, kind end  -- vista sin capa aun sin medir: se espera a saber cual es
    if (owner ~= D.owner or kind ~= D.kind) and D.logs < 300 then
        D.logs = D.logs + 1
        C.log(string.format('director: vista %s, camara: %s', kind, owner == 'normal' and 'ejes / DCS' or owner))
    end
    D.owner, D.kind = owner, kind
    local vk = kind .. ' ' .. tostring(V.layer)
    if vk ~= D.vkSent or now - D.vkT >= 1 then
        D.vkSent, D.vkT = vk, now
        C.hookSend('vk', vk)
    end
    return owner, kind
end

-- un fotograma (LuaExportAfterNextFrame)
function D.frame()
    local raw = os.clock()
    local now = C.frameClock and C.frameClock(raw) or raw
    C.setFrameTime(now)
    if C.frameCamReset then C.frameCamReset() end     -- camara puesta por el mod en este fotograma (export.lua)
    if C.rec then pcall(C.rec.frameBegin, raw) end      -- se graba la hora de os.clock: la reproduccion la suaviza igual
    if C.aheadBegin then pcall(C.aheadBegin) end         -- tiempo de simulacion (prediccion del fotograma siguiente, export.lua)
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
    local okE, errE = pcall(V.poll, now)
    if not okE then C.noteError('extPoll: ' .. tostring(errE)) end
    local okW, errW = pcall(viewWrite, now)
    if not okW then C.noteError('datos de vista: ' .. tostring(errW)) end
    local okB, errB = pcall(C.linkTick, now)
    if not okB then C.noteError('canal: ' .. tostring(errB)) end
    if BM then
        local okM, errM = pcall(BM.step, now)
        if not okM then C.noteError('marcadores (paso): ' .. tostring(errM)) end
    end
    if C.prevAfter then
        local okP, errP = pcall(C.prevAfter)
        if not okP then C.noteError('LuaExportAfterNextFrame encadenado: ' .. tostring(errP)) end
    end
    local okV, vb = pcall(T.tick, now)
    if not okV then C.noteError('transicion de vista: ' .. tostring(vb)); T.abort(); vb = false end
    -- vista de avion (chase.lua): lleva la camara en F11 salvo durante una transicion entre vistas; un marcador o un salto de
    -- grupo, o salir de F11, la apagan
    local CHs, chaseOwn = C.chase, false
    if CHs and CHs.active() then
        if V.layer ~= 'free' then CHs.stop('fuera de la camara libre')
        elseif BM and (BM.active() or (BM.navActive and BM.navActive())) then CHs.stop('marcador o salto de grupo')
        elseif not vb then
            local okC, cs = pcall(CHs.step, now, FC.axes())
            if not okC then C.noteError('vista de avion: ' .. tostring(cs)); CHs.stop('error') elseif cs then chaseOwn = true end
        end
    end
    if not vb and not chaseOwn and (FC.mode() or C.cfg.apply_mode) ~= 'direct' then
        local ok, res = pcall(FC.step)
        if not ok then
            C.noteError('step: ' .. tostring(res))
        elseif type(res) == 'string' and res:sub(1, 3) == 'err' then
            C.noteError(res)
        end
    end
    T.endFrame()
    local okN, owner, kind = pcall(note, now, vb, chaseOwn)
    if C.rec then pcall(C.rec.frameEnd, okN and kind or '?', V.layer, okN and owner or '?') end
    C.setFrameTime(nil)
    if C.frameCamReset then C.frameCamReset() end
end

return D
end
