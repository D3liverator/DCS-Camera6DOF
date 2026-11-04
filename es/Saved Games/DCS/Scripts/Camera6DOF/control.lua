-- Camera6DOF - control.lua   (entorno Export)
-- Hecho por Deliverator. Se puede redistribuir citando la autoria; no se permite su uso comercial sin contacto previo con el autor.
-- Botones (paso 4 del plan, desde v0.11.0): el hook solo dice que boton se ha pulsado (Camera6DOF_Btn); aqui se decide que hace
-- segun la vista: entrar en F11, encender o apagar la vista de avion (persecucion / onboard), marcadores de F11 o del avion, salto
-- de grupo o avion siguiente, ir a marcador N. Lo que pide entrar en F11 queda pendiente hasta que el hook avisa de la capa
-- CameraFree ('enter'), como mucho 3 s.
--   Camera6DOF_Btn(nombre, arg, fov, mapa, codigoF11)
--     nombre = view_f2 | view_object | view_free | next_aircraft | prev_aircraft | leader | chase (arg on|off|toggle)
--              | chase_orbit (arg on|off|toggle)
--              | bm_save | bm_next | bm_prev | bm_delete | bm_goto (arg = numero)
--     fov = FOV actual (lo lee el hook); mapa = mapa de la mision; codigoF11 = comando de DCS para entrar en F11 (lo resuelve el hook)
return function(C)
local V = C.views
local K = { pend = nil, freeCode = nil, map = nil, fov = nil, logs = 0 }

local function log(msg) if K.logs < 300 then K.logs = K.logs + 1; C.log('botones: ' .. msg) end end
local function inFree() return V.layer == 'free' end
local function CH() return C.chase end
local function chaseOn() return CH() ~= nil and CH().active() end
local function notify(text) if C.notifyText then pcall(C.notifyText, text) end end

-- entra en la camara libre (comando de DCS que resolvio el hook); what = que hacer al llegar ({ chase = true } / { go = n })
local function enterFree(what, why)
    local code = tonumber(K.freeCode)
    if not code or code <= 0 then notify('Camera6DOF: no se encontro el comando de DCS para entrar en F11 (mira Logs\\Camera6DOF_Commands.log)'); return false end
    if type(LoSetCommand) == 'function' then pcall(LoSetCommand, code) end
    K.pend = what and { what = what, t0 = C.now() } or nil
    log('se entra en F11 (' .. tostring(why) .. ', comando ' .. code .. ')')
    return true
end

local function bm(action, kind, n, dur)
    if not C.BM then return end
    local d = dur
    if d == nil then d = C.cfg.bookmarks.duration end
    local ok, err = pcall(C.BM.command, action, kind, K.map or '', K.fov or 0, d, n or 0)
    if not ok then C.noteError('marcadores: ' .. tostring(err)) end
end
local function chaseCmd(op)
    if not CH() then return end
    local ok, err = pcall(CH().command, op, C.now())
    if not ok then C.noteError('vista de avion: ' .. tostring(err)) end
end
local function chaseStart()
    if not CH() then return end
    local ok, err = pcall(CH().start, C.now())
    if not ok then C.noteError('vista de avion: ' .. tostring(err)) end
end

local ACT = {}
-- boton F2 = vista de avion en persecucion; boton de la vista de objeto = onboard. Fuera de F11 se entra antes (la vista de avion
-- empieza en el avion que se mira o el ultimo elegido)
local function viewChase(mode)
    chaseCmd(mode == 'onboard' and 'mode_onboard' or 'mode_chase')
    if inFree() then
        if not chaseOn() then chaseStart() end
    else
        enterFree({ chase = true }, 'vista de avion ' .. mode)
    end
end
ACT.view_f2 = function() viewChase('chase') end
ACT.view_object = function() viewChase('onboard') end
-- boton F11: en F11 apaga la vista de avion; fuera, entra en F11
ACT.view_free = function()
    if inFree() then
        if chaseOn() then CH().stop('boton de F11') end
    else
        enterFree(nil, 'boton de F11')
    end
end
-- avion siguiente / anterior: en F11, salto de grupo (o, con la vista de avion, el lider del grupo siguiente / anterior); fuera de F11,
-- se pasa a F11 con la vista de avion sobre el lider del grupo siguiente / anterior al avion que se ve
local function aircraft(dir)
    if not inFree() then
        chaseCmd(dir > 0 and 'out_next' or 'out_prev')
        enterFree({ chase = true }, dir > 0 and 'avion siguiente' or 'avion anterior')
    elseif chaseOn() then
        chaseCmd(dir > 0 and 'next' or 'prev')
    else
        bm(dir > 0 and 'gonext' or 'goprev', 'free')
    end
end
ACT.next_aircraft = function() aircraft(1) end
ACT.prev_aircraft = function() aircraft(-1) end
ACT.leader = function() if inFree() and chaseOn() then chaseCmd('leader') end end
-- vista de avion por su boton propio (o Touch Portal: Camara -> Vista de avion): solo en F11
ACT.chase = function(arg)
    local want
    if arg == 'on' then want = true elseif arg == 'off' then want = false else want = not chaseOn() end
    if want == chaseOn() then return end
    if not want then CH().stop('boton'); return end
    if not inFree() then notify('Vista de avion: solo en la camara libre (F11)'); log('vista de avion pedida fuera de F11'); return end
    chaseStart()
end
-- orbita de grupo (v0.11.5; Touch Portal: Camara -> Orbita de grupo; arg on|off|toggle): la persecucion orbita el centro del grupo.
-- Al encenderla, si no hay persecucion se enciende (y desde onboard se pasa a persecucion); fuera de F11 se entra antes
ACT.chase_orbit = function(arg)
    local op = (arg == 'on' or arg == 'off') and arg or 'toggle'
    local was = CH() and CH().orbit
    chaseCmd('orbit_' .. op)
    local now = CH() and CH().orbit
    if not now or was == now and op ~= 'on' then return end
    if not inFree() then
        chaseCmd('mode_chase')
        enterFree({ chase = true }, 'orbita de grupo')
    elseif not chaseOn() then
        chaseCmd('mode_chase'); chaseStart()
    elseif CH().mode_() == 'onboard' then
        chaseCmd('mode_chase')
    end
end
-- marcadores: en F11 los de F11; con la vista de avion en modo onboard, las camaras del avion; fuera de F11 no hacen nada
local function bmKind()
    if not inFree() then return nil end
    if chaseOn() and CH().mode_() == 'onboard' then return 'chase' end
    return 'free'
end
for _, a in ipairs({ 'save', 'next', 'prev', 'delete' }) do
    ACT['bm_' .. a] = function() local k = bmKind(); if k then bm(a, k) end end
end
-- ir a marcador N: siempre el de F11. En F11 (tambien con la vista de avion, que se apaga) viaja desde donde este la camara; desde
-- otra vista entra en F11 y salta directamente
ACT.bm_goto = function(arg)
    local n = math.floor(tonumber(arg) or 0)
    if n < 1 then return end
    if inFree() then
        if chaseOn() then CH().stop('ir a marcador') end
        log('ir a marcador ' .. n)
        bm('goto', 'free', n)
    else
        enterFree({ go = n }, 'ir a marcador ' .. n)
    end
end

function K.button(name, arg, fov, map, freeCode)
    name = tostring(name)
    local f = ACT[name]
    if not f then return 'err:boton desconocido ' .. name end
    fov = tonumber(fov); if fov and fov > 0 and fov < 180 then K.fov = fov end
    if map ~= nil and tostring(map) ~= '' then K.map = tostring(map) end
    freeCode = tonumber(freeCode); if freeCode and freeCode > 0 then K.freeCode = freeCode end
    f(arg ~= nil and tostring(arg) or nil)
    return 'ok'
end

-- cada fotograma (director): lo pendiente de entrar en F11
function K.tick(now)
    local p = K.pend
    if not p then return end
    if inFree() then
        p.at = p.at or now                        -- un fotograma despues de llegar (la camara de DCS ya es la de F11)
        if now > p.at then
            K.pend = nil
            if p.what.chase then chaseStart() end
            if p.what.go then log('ir a marcador ' .. p.what.go .. ' (al entrar en F11)'); bm('goto', 'free', p.what.go, 0) end
        end
    elseif now - p.t0 > 3 then
        K.pend = nil
        log('no se entro en F11 en 3 s; se cancela')
    end
end
function K.reset() K.pend = nil end

return K
end
