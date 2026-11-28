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
--   Punto elegido (dof_point_take, o Ctrl+Mayus+F6 de LensDOF): se pide a LensDOF la distancia de lo que hay en el centro de la
--   imagen (LensDOF.pick; llega unos fotogramas despues por LensDOF.picked) y ese punto se sigue con el enfoque: si esta a menos
--   de PT_RANGE m del centro de un avion, se guarda en los ejes de ese avion y va con el; si no, queda fijo en el mundo. Es un
--   punto rigido (no sigue la imagen). Se suelta con dof_auto, Ctrl+Mayus+F5 o tomando el foco de un avion.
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
    pt = nil,                         -- punto elegido: { id = avion (nil = fijo en el mundo), name, l = en ejes del avion, w = en el mundo }
    pickSeq = nil, relSeq = nil,      -- contadores de LensDOF.picked() ya vistos
    pickT = nil,                      -- hora a la que se pidio el punto (para avisar si no llega)
    pubT = -1e9 }
local MAX_ANGLE_COS = math.cos(math.rad(40))     -- automatico: el avion tiene que estar a menos de 40 grados del centro de la imagen
local MIN_DIST = 2                               -- m: mas cerca, no se enfoca (camara dentro o encima del avion)
local PT_RANGE = 40                              -- m: un punto a menos de esto del centro de un avion va con ese avion
local PT_MIN, PT_MAX = 0.1, 50000                -- m: distancias validas de un punto (mas lejos = cielo: no hay nada)
local PT_WAIT = 1.5                              -- s: si LensDOF no da el punto en este tiempo, se avisa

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
    -- v0.45.1: la lista ya ordenada de control.lua (una vez por fotograma; mismo nombre y mismo orden): antes se calculaba aqui la
    -- clave de cada avion y se ordenaba cuatro veces por segundo
    if C.control and C.control.acList then return C.control.acList() end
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

-- punto elegido: donde esta ahora en el mundo (nil si su avion ya no esta)
local function pointWorld()
    local pt = M.pt
    if not pt then return nil end
    if pt.id == nil then return pt.w end
    if type(LoGetObjectById) ~= 'function' or not (C.BM and C.BM.objFrame) then return nil end
    local ok, o = pcall(LoGetObjectById, pt.id)
    local fr = ok and type(o) == 'table' and C.BM.objFrame(o) or nil
    if not fr then return nil end
    local l = pt.l
    return { x = fr.p.x + fr.x.x * l.x + fr.y.x * l.y + fr.z.x * l.z,
             y = fr.p.y + fr.x.y * l.x + fr.y.y * l.y + fr.z.y * l.z,
             z = fr.p.z + fr.x.z * l.x + fr.y.z * l.y + fr.z.z * l.z }
end
-- ... y a que distancia hay que enfocar para verlo nitido: la del plano; si queda detras de la camara, la recta
local function pointDist(cam, F)
    local P = pointWorld()
    if not finiteVec(P) then return nil end
    local d = sub(P, cam.p)
    local along = dot(d, F)
    if along >= PT_MIN then return along end
    return math.max(math.sqrt(dot(d, d)), PT_MIN)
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

-- LensDOF ha leido la distancia d de lo que hay en el centro de la imagen: ese punto pasa a ser el objetivo del enfoque
local function takePoint(L, d, cam, F)
    M.pickT = nil
    d = tonumber(d)
    if not d or d ~= d or d < PT_MIN or d > PT_MAX then
        note('punto del centro: no hay nada (' .. tostring(d) .. ' m)')
        osd(L, 'Punto: no hay nada en el centro')
        return
    end
    local P = { x = cam.p.x + F.x * d, y = cam.p.y + F.y * d, z = cam.p.z + F.z * d }
    -- el avion mas proximo al punto (su centro a menos de PT_RANGE m): el punto va con el
    local best, bestD, bestFr
    local list = (C.BM and C.BM.aircraftList) and C.BM.aircraftList() or {}
    for _, e in ipairs(list) do
        if type(e.o) == 'table' and finiteVec(e.o.Position) then
            local v = sub(P, e.o.Position)
            local n = math.sqrt(dot(v, v))
            if n < PT_RANGE and (not bestD or n < bestD) then
                local fr = C.BM.objFrame and C.BM.objFrame(e.o) or nil
                if fr then best, bestD, bestFr = e, n, fr end
            end
        end
    end
    if best then
        local v = sub(P, bestFr.p)
        M.pt = { id = best.id, name = unitName(best.o), l = { x = dot(v, bestFr.x), y = dot(v, bestFr.y), z = dot(v, bestFr.z) } }
        M.tgtName = 'Punto en ' .. M.pt.name
    else
        M.pt = { id = nil, w = P }
        M.tgtName = 'Punto fijo'
    end
    M.tgtId = nil
    startPull(L, string.format('punto del centro a %.1f m', d))
    osd(L, 'Foco: ' .. (best and ('punto en ' .. M.pt.name) or 'punto fijo') .. string.format(' (%.1f m)', d))
    M.pubT = -1e9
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
        M.pt = nil
        M.tgtId, M.tgtName = M.selId, M.selName
        startPull(L, 'tomar foco')
        osd(L, 'Foco: ' .. tostring(M.tgtName) .. (M.follow and ' (siguiendo)' or ''))
    elseif name == 'dof_focus_toggle' then
        -- un solo boton: con el foco tomado (transicion, fijo o siguiendo) en el avion elegido vuelve al automatico; si se eligio
        -- otro avion despues de tomarlo, pasa a ese (v0.26.3, a peticion del usuario); sin foco tomado, toma el elegido
        if M.phase ~= 'auto' and (M.selId == nil or M.selId == M.tgtId) then return M.command('dof_auto') end
        return M.command('dof_focus_take')
    elseif name == 'dof_point_take' then
        -- el punto llega unos fotogramas despues (M.frame lo ve en LensDOF.picked)
        if type(L.pick) ~= 'function' or type(L.picked) ~= 'function' then
            osd(L, 'Punto: hace falta DCS-Depth-of-Field 0.11.0 o posterior')
            return 'err:hace falta DCS-Depth-of-Field 0.11.0 o posterior'
        end
        local ok, run = pcall(L.pick)
        if not ok or not run then
            note('punto del centro: la profundidad de campo no esta en marcha')
            return 'err:la profundidad de campo no esta en marcha'
        end
        M.pickT = C.now()
        note('punto del centro: pedido')
    elseif name == 'dof_auto' then
        M.pt, M.pickT = nil, nil
        M.phase, M.tgtId, M.tgtName, M.last = 'auto', nil, nil, nil
        note('enfoque automatico')
        osd(L, 'Foco: automatico')
    elseif name == 'dof_follow' then
        local want = (arg == 'on') or (arg ~= 'off' and not M.follow)
        M.follow = want
        if want and M.phase == 'hold' and M.tgtId then startPull(L, 'seguir al objetivo') end
        if not want and M.phase == 'follow' and not M.pt then M.phase = 'hold' end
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
    -- punto del centro: LensDOF avisa cuando lo ha leido (pedido aqui o con su tecla) y cuando se pide soltarlo
    if type(L.picked) == 'function' then
        local okK, seq, pd, rel = pcall(L.picked)
        if okK and tonumber(seq) and tonumber(rel) then
            if M.pickSeq == nil then M.pickSeq, M.relSeq = seq, rel end        -- lo que hubiera de antes no cuenta
            if seq ~= M.pickSeq then M.pickSeq = seq; takePoint(L, pd, cam, F) end
            if rel ~= M.relSeq then
                M.relSeq = rel
                if M.pt or M.pickT then M.command('dof_auto') end
            end
        end
        if M.pickT and now - M.pickT > PT_WAIT then
            M.pickT = nil
            note('punto del centro: LensDOF no ha dado la distancia')
            osd(L, 'Punto: no se ha podido leer la distancia')
        end
    end
    local d, why
    if M.phase ~= 'auto' then
        local dt
        if M.pt then dt = pointDist(cam, F) else dt = M.tgtId and focusDist(cam, F, objPos(M.tgtId)) or nil end
        if M.phase == 'pull' then
            local target = dt or M.last
            local t = (M.dur > 0) and (now - M.t0) / M.dur or 1
            if target and M.d0 and M.d0 > 0 and t < 1 then
                local e = ease(t)
                d = math.exp(math.log(M.d0) + (math.log(target) - math.log(M.d0)) * e)
            else
                d = target
                if t >= 1 then
                    M.phase = (M.follow or M.pt) and 'follow' or 'hold'       -- un punto elegido se sigue siempre
                    note(M.phase == 'follow' and ('siguiendo a ' .. tostring(M.tgtName)) or string.format('foco fijo a %.0f m', d or 0))
                end
            end
        elseif M.phase == 'follow' then
            d = dt or M.last
            if not dt and M.last then M.phase = 'hold'; M.pt = nil; note('el avion tomado ya no esta: foco fijo') end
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
