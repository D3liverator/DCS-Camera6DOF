-- Camera6DOF - dof.lua   (motor del mod, en el hook)
-- Hecho por Deliverator. Se puede redistribuir citando la autoria; no se permite su uso comercial sin contacto previo con el autor.
-- Enfoque para DCS-Depth-of-Field (LensDOF, mod aparte): si esta instalado, la tabla global LensDOF existe en el entorno de los
-- hooks y aqui se le dice cada fotograma a que distancia enfocar.
--   Foco elegido (Touch Portal): una lista propia de aviones (independiente de la camara), la primera entrada es 'Automatico'.
--   - dof_ac_next / dof_ac_prev: elige avion (no cambia el enfoque);
--   - dof_focus_take: lleva el enfoque al avion elegido en el tiempo de la transicion de LensDOF (cambio de foco de cine, en
--     escala logaritmica y con el avion moviendose). Despues lo sigue ('seguir al objetivo', encendido de fabrica) o, apagado, lo deja fijo;
--     con 'Automatico' elegido, vuelve el enfoque automatico;
--   - dof_follow (on / off / toggle): seguir al objetivo; dof_auto: vuelve al enfoque automatico;
--   - dof_focus_toggle: tomar el foco o, si ya esta tomado en el avion elegido, volver al automatico (con otro elegido: pasa a
--     ese) (un solo boton).
--   Automatico: el de LensDOF; en F11 con el seguimiento de Camera6DOF encendido, el avion del grupo seguido mas proximo al centro
--   de la imagen (camara libre y orbita libre) o el de la vista de avion (orbita y onboard), si LensDOF acepta el enfoque externo.
-- La distancia es la del plano de enfoque (a lo largo del eje de la camara), no la recta. El enfoque externo de LensDOF caduca a
-- los 0,5 s: aqui se manda cada fotograma. Estado para el hook: mensaje 'dof'. Sin LensDOF no hace nada.
return function(C)
local vec = C.vec
local dot, sub, unit, finiteVec = vec.dot, vec.sub, vec.unit, vec.finiteVec
local M = { src = nil, logs = 0, seen = false,
    selId = nil, selName = nil,       -- avion elegido para el foco (nil = Automatico)
    phase = 'auto',                   -- auto | pull (transicion) | hold (fijo) | follow (siguiendo)
    follow = true,                    -- seguir al objetivo tomado (de fabrica, encendido: el foco va con el avion)
    tgtId = nil, tgtName = nil,       -- avion tomado
    d0 = nil, t0 = 0, dur = 0,        -- transicion: desde d0, empezo en t0, dura dur s
    last = nil,                       -- ultima distancia mandada
    pubT = -1e9 }
local MAX_ANGLE_COS = math.cos(math.rad(40))     -- automatico: el avion tiene que estar a menos de 40 grados del centro de la imagen
local MIN_DIST = 2                               -- m: mas cerca, no se enfoca (camara dentro o encima del avion)

local function note(msg) if M.logs < 80 then M.logs = M.logs + 1; C.log('profundidad de campo: ' .. msg) end end

local function api()
    local L = rawget(_G, 'LensDOF')
    if type(L) == 'table' and type(L.focus) == 'function' then return L end
    return nil
end
local function osd(L, text)
    if L and type(L.osd) == 'function' then pcall(L.osd, C.tr and C.tr(text) or text) end
end

-- distancia del plano de enfoque a P desde la camara (nil si queda detras, demasiado cerca o fuera de la imagen)
local function planeDist(cam, F, P)
    if not finiteVec(P) then return nil end
    local d = sub(P, cam.p)
    local n = math.sqrt(dot(d, d))
    if n < MIN_DIST then return nil end
    local along = dot(d, F)
    if along < MIN_DIST or along / n < MAX_ANGLE_COS then return nil end
    return along, along / n
end
-- distancia de enfoque a un avion elegido: la del plano si queda delante; si no, la recta (para que la transicion tenga sentido
-- aunque aun no este en la imagen)
local function focusDist(cam, F, P)
    if not finiteVec(P) then return nil end
    local d = sub(P, cam.p)
    local n = math.sqrt(dot(d, d))
    if n < MIN_DIST then return nil end
    local along = dot(d, F)
    if along >= MIN_DIST then return along end
    return n
end

local function objPos(id)
    if id == nil or type(LoGetObjectById) ~= 'function' then return nil end
    local ok, o = pcall(LoGetObjectById, id)
    if ok and type(o) == 'table' and finiteVec(o.Position) then return o.Position end
    return nil
end

local function unitName(o)
    local u = o.UnitName
    if type(u) ~= 'string' or u == '' then u = o.GroupName end
    if type(u) ~= 'string' or u == '' then u = tostring(o.Name) end
    return u
end
-- aviones de la mision en orden natural de su nombre de unidad (lista propia del foco)
local function acList()
    local CH = C.chase
    local list = (C.BM and C.BM.aircraftList) and C.BM.aircraftList() or (CH and CH.list and CH.list()) or {}
    local nk = CH and CH.natKey or function(s) return tostring(s) end
    local r = {}
    for _, e in ipairs(list) do if type(e.o) == 'table' then r[#r + 1] = { id = e.id, name = unitName(e.o), k = nk(unitName(e.o)) } end end
    table.sort(r, function(a, b) if a.k ~= b.k then return a.k < b.k end return tostring(a.id) < tostring(b.id) end)
    return r
end
-- posicion del elegido en la lista (0 = Automatico); si salio y volvio con otro id, por su nombre
local function selIndex(list)
    if M.selId == nil and M.selName == nil then return 0 end
    for i, e in ipairs(list) do if e.id == M.selId then M.selName = e.name; return i end end
    if M.selName then for i, e in ipairs(list) do if e.name == M.selName then M.selId = e.id; return i end end end
    return 0
end

local function readCam()
    local cam = type(LoGetCameraPosition) == 'function' and LoGetCameraPosition() or nil
    if type(cam) ~= 'table' or not finiteVec(cam.p) or not finiteVec(cam.x) then return nil end
    local F = unit(cam.x)
    if not F then return nil end
    return cam, F
end

-- automatico: a que distancia enfocar en este fotograma y por que (nil si nada). Solo con el seguimiento de Camera6DOF encendido
-- (v0.26.2, a peticion del usuario: en la vista de avion sin seguimiento se queda el enfoque automatico de LensDOF)
local function autoTarget(cam, F)
    if not (C.views and C.views.layer == 'free') then return nil end
    local FC = C.free
    if not (FC and FC.tracking and FC.tracking()) then return nil end
    local CH = C.chase
    local chOn = CH and CH.active and CH.active()
    -- camara libre y orbita libre (la camara la lleva el seguimiento): el avion del grupo seguido mas proximo al centro
    local BM = C.BM
    if (not chOn or CH.mode == 'ofree') and BM and BM.trackInfo and BM.trackInfo() and BM.trackMembers then
        local best, bestCos
        for _, P in ipairs(BM.trackMembers() or {}) do
            local d, c = planeDist(cam, F, P)
            if d and (not bestCos or c > bestCos) then best, bestCos = d, c end
        end
        if best then return best, 'seguimiento' end
    end
    if chOn then                                            -- vista de avion: el avion que lleva la camara
        local d = planeDist(cam, F, objPos(CH.ref()))
        if d then return d, 'vista de avion' end
    end
    return nil
end

local function curFocus(L)
    if M.last then return M.last end
    local ok, i = pcall(L.info)
    if ok and type(i) == 'table' and tonumber(i.focus) and i.focus > 0 then return i.focus end
    return nil
end
local function transition(L)
    local ok, i = pcall(L.info)
    local t = ok and type(i) == 'table' and tonumber(i.transition) or nil
    return t or 2
end
local function ease(t) if t <= 0 then return 0 elseif t >= 1 then return 1 end return t * t * (3 - 2 * t) end

local function startPull(L, why)
    M.d0, M.t0, M.dur = curFocus(L), C.now(), transition(L)
    M.phase = 'pull'
    note(string.format('%s: %s en %.1f s', why, tostring(M.tgtName), M.dur))
end

-- ordenes (control.lua: Camera6DOF_Btn con nombre dof_*)
function M.command(name, arg)
    local L = api()
    if not L then return 'err:DCS-Depth-of-Field no esta instalado' end
    if name == 'dof_ac_next' or name == 'dof_ac_prev' then
        local list = acList()
        local i = (selIndex(list) + (name == 'dof_ac_next' and 1 or -1)) % (#list + 1)
        if i == 0 then M.selId, M.selName = nil, nil else M.selId, M.selName = list[i].id, list[i].name end
        local txt = 'Foco elegido: ' .. (i == 0 and 'Automatico' or M.selName)
        local cam, F = readCam()
        if i > 0 and cam then
            local d = focusDist(cam, F, objPos(M.selId))
            if d then txt = txt .. string.format(' (%.0f m)', d) end
        end
        note(txt)
        osd(L, txt)
    elseif name == 'dof_focus_take' then
        if M.selId == nil then return M.command('dof_auto') end
        M.tgtId, M.tgtName = M.selId, M.selName
        startPull(L, 'tomar foco')
        osd(L, 'Foco: ' .. tostring(M.tgtName) .. (M.follow and ' (siguiendo)' or ''))
    elseif name == 'dof_focus_toggle' then
        -- un solo boton: con el foco tomado (transicion, fijo o siguiendo) en el avion elegido vuelve al automatico; si se eligio
        -- otro avion despues de tomarlo, pasa a ese (v0.26.3, a peticion del usuario); sin foco tomado, toma el elegido
        if M.phase ~= 'auto' and (M.selId == nil or M.selId == M.tgtId) then return M.command('dof_auto') end
        return M.command('dof_focus_take')
    elseif name == 'dof_auto' then
        M.phase, M.tgtId, M.tgtName, M.last = 'auto', nil, nil, nil
        note('enfoque automatico')
        osd(L, 'Foco: automatico')
    elseif name == 'dof_follow' then
        local want = (arg == 'on') or (arg ~= 'off' and not M.follow)
        M.follow = want
        if want and M.phase == 'hold' and M.tgtId then startPull(L, 'seguir al objetivo') end
        if not want and M.phase == 'follow' then M.phase = 'hold' end
        note('seguir al objetivo: ' .. (want and 'si' or 'no'))
        osd(L, 'Seguir al objetivo: ' .. (want and 'si' or 'no'))
    else
        return 'err:orden desconocida ' .. tostring(name)
    end
    M.pubT = -1e9
    return 'ok'
end

-- estado para el hook (cada 0,25 s y tras una orden): elegido, su n y total, su distancia, fase, seguir, el avion tomado y los
-- aviones anterior y siguiente de la lista
local PHASE = { auto = 'auto', pull = 'transicion', hold = 'fijo', follow = 'siguiendo' }
local function publish(now, cam, F)
    if now - M.pubT < 0.25 then return end
    M.pubT = now
    local list = acList()
    local i = selIndex(list)
    local d = (i > 0 and cam) and focusDist(cam, F, objPos(M.selId)) or nil
    -- v0.26.1: y los que elegirian las flechas (anterior / siguiente; 0 = Automatico), para el texto de los botones
    local n = #list
    local function nameAt(k) k = k % (n + 1); return (k == 0) and 'Automatico' or tostring(list[k].name) end
    local s = table.concat({ (i == 0) and 'Automatico' or tostring(M.selName), i, #list, d and string.format('%.0f', d) or '-1',
        PHASE[M.phase] or 'auto', M.follow and 1 or 0, tostring(M.tgtName or ''), nameAt(i - 1), nameAt(i + 1) }, '\t')
    C.hookSend('dof', (s:gsub('[\r\n]', ' ')))
end

-- cada fotograma, al final (director.lua), con la camara ya puesta
function M.frame()
    local L = api()
    if not L then return end
    if not M.seen then M.seen = true; note('LensDOF ' .. tostring(L.version) .. ' encontrado: enfoque desde Camera6DOF') end
    local now = C.now()
    local cam, F = readCam()
    local okP, errP = pcall(publish, now, cam, F)
    if not okP then C.noteError('dof publish: ' .. tostring(errP)) end
    if not cam then return end
    local d, why
    if M.phase ~= 'auto' then
        local dt = M.tgtId and focusDist(cam, F, objPos(M.tgtId)) or nil
        if M.phase == 'pull' then
            local target = dt or M.last
            local t = (M.dur > 0) and (now - M.t0) / M.dur or 1
            if target and M.d0 and M.d0 > 0 and t < 1 then
                local e = ease(t)
                d = math.exp(math.log(M.d0) + (math.log(target) - math.log(M.d0)) * e)
            else
                d = target
                if t >= 1 then
                    M.phase = M.follow and 'follow' or 'hold'
                    note(M.phase == 'follow' and ('siguiendo a ' .. tostring(M.tgtName)) or string.format('foco fijo a %.0f m', d or 0))
                end
            end
        elseif M.phase == 'follow' then
            d = dt or M.last
            if not dt and M.last then M.phase = 'hold'; note('el avion tomado ya no esta: foco fijo') end
        else
            d = M.last
        end
        why = PHASE[M.phase]
    else
        M.last = nil
        if C.views and C.views.layer == 'free' then d, why = autoTarget(cam, F) end
    end
    if why ~= M.src then
        M.src = why
        note(why and ('enfoque: ' .. why .. (d and string.format(' (%.0f m)', d) or '')) or 'enfoque automatico de LensDOF')
    end
    if d and d > 0 then
        if M.phase ~= 'auto' then M.last = d end
        local ok, e = pcall(L.focus, d)
        if not ok then C.noteError('LensDOF.focus: ' .. tostring(e)) end
    end
end

return M
end
