-- Camera6DOF - hook_viewcmd.lua   (entorno GUI de DCS; lo carga Scripts\Hooks\Camera6DOF-hook.lua)
-- Hecho por Deliverator. Se puede redistribuir citando la autoria; no se permite su uso comercial sin contacto previo con el autor.
-- Vistas (F2, Ctrl der.+F2, F11) y cambio de avion: busqueda de los comandos de DCS y orden a Export.
-- H = estado comun del hook y sus modulos (ver Camera6DOF-hook.lua).
return function(H)

---------------------------------------------------------------------------
-- Vistas (F2, Ctrl der.+F2, F11) y cambio de avion por nombre de grupo (Prefijo-N)
-- Los codigos de los comandos de DCS se buscan (1) en los perfiles de teclado de DCS por la tecla (F2, Ctrl der.+F2,
-- F11) y (2) por nombre simbolico en Input.getEnvTable().Actions; views.codes los fuerza a mano. Todo queda en
-- Logs\Camera6DOF_Commands.log. El cambio de avion lo ejecuta Export (bookmarks.lua): pulsa el comando nativo
-- "siguiente avion" hasta que la camara sigue al grupo Prefijo-N que toca.
---------------------------------------------------------------------------
H.VW = { codes = nil, keys = { f2 = { 'F2', '' }, object = { 'F2', 'rctrl' }, free = { 'F11', '' } } }
local function vwMods(t)
    local r = {}
    for _, m in ipairs(type(t) == 'table' and t or {}) do r[#r + 1] = (tostring(m):lower():gsub('%s', '')) end   -- 'RCtrl' -> 'rctrl'
    table.sort(r)
    return table.concat(r, '+')
end
local function vwResolve()
    if H.VW.codes then return H.VW.codes end
    local codes = {}
    H.VW.codes = codes
    local vc = H.cfg.views.codes or {}
    for k, v in pairs(vc) do codes[k] = v end
    H.logCmd('Camera6DOF v' .. H.S.VERSION .. ' - vistas y cambio de avion: busqueda de comandos')
    -- F11: "F11 Jump to free camera" (iCommandViewFreeJump) entra en la camara libre DESDE LA VISTA ACTUAL, como la tecla F11 del
    -- usuario. "F11 Airport free camera" (iCommandViewFree, la F11 del perfil por defecto) la lleva a un aeropuerto: se pierde el
    -- objeto de F2 y luego Ctrl der.+F2 no entra (en los logs: 0 de 60 desde F11 con el boton, 12 de 14 entrando con la tecla).
    if not codes.free then
        local A0 = H.getActions()
        local okJ, j = pcall(function() return A0 and A0.iCommandViewFreeJump end)
        if okJ and tonumber(j) then codes.free = tonumber(j); H.logCmd('vista free: iCommandViewFreeJump = ' .. codes.free .. ' (F11 desde la vista actual)') end
    end
    -- 1) perfiles de teclado de DCS: la combinacion de teclas dice que comando es
    local okD, InputData = pcall(require, 'Input.Data')
    if okD and type(InputData) == 'table' and not (codes.f2 and codes.object and codes.free) then
        local keys = H.loadCameraFreeDirect(InputData, { './Config/Input/Aircrafts/Default/', './Config/Input/CameraFree/', './Config/Input/View/' })
        local dumped = 0
        for _, c in ipairs(keys) do
            for _, cb in ipairs(type(c.combos) == 'table' and c.combos or {}) do
                if type(cb) == 'table' then
                    local key, mods = tostring(cb.key or ''):upper(), vwMods(cb.reformers or cb.reqModifiers)   -- DCS: 'reformers'
                    for name, spec in pairs(H.VW.keys) do
                        if key == spec[1] and mods == spec[2] and not codes[name] and tonumber(c.down) then
                            codes[name] = tonumber(c.down)
                            H.logCmd(string.format('vista %s: tecla %s%s = "%s" -> comando %s', name, spec[2] ~= '' and (spec[2] .. '+') or '', spec[1], tostring(c.name), tostring(c.down)))
                        end
                    end
                    if (key == 'F2' or key == 'F3' or key == 'F11') and dumped < 60 then
                        dumped = dumped + 1
                        H.logCmd(string.format('  tecla %s%s -> "%s" down=%s', mods ~= '' and (mods .. '+') or '', key, tostring(c.name), tostring(c.down)))
                    end
                end
            end
        end
    elseif not okD then
        H.logCmd('vistas: require("Input.Data") fallo: ' .. tostring(InputData))
    end
    -- 2) nombres simbolicos de Actions (avion siguiente / anterior; y las vistas si la busqueda por tecla fallo)
    local A = H.getActions()
    if A then
        local names = {}
        pcall(function() for k, v in pairs(A) do if type(k) == 'string' and k:find('^iCommandView') and tonumber(v) then names[#names + 1] = k end end end)
        table.sort(names)
        -- la lista completa (unas 460 lineas) solo una vez por sesion de DCS: no cambia entre misiones
        if H.cmdSymsLogged then
            H.logCmd(string.format('simbolos iCommandView*: %d (la lista completa esta mas arriba, en la primera mision de esta sesion de DCS)', #names))
        else
            H.cmdSymsLogged = true
            H.logCmd(string.format('simbolos iCommandView*: %d', #names))
            for i, k in ipairs(names) do if i <= 800 then H.logCmd(string.format('  %s = %s', k, tostring(A[k]))) end end
        end
        local function pick(pred)
            for _, k in ipairs(names) do local l = k:lower(); if pred(l) then return k end end
        end
        local function isUnit(l) return l:find('aircraft') or l:find('plane') or l:find('unit') or l:find('object') end
        if not codes.aircraft_next then
            local k = pick(function(l) return l:find('next') and isUnit(l) and not l:find('bookmark') and not l:find('camera') end)
                or pick(function(l) return l:find('next') and isUnit(l) and not l:find('bookmark') end)
            if k then codes.aircraft_next = tonumber(A[k]); H.logCmd('avion siguiente: ' .. k .. ' = ' .. tostring(A[k])) end
        end
        if not codes.aircraft_prev then
            local k = pick(function(l) return (l:find('prev') or l:find('last')) and isUnit(l) and not l:find('bookmark') and not l:find('camera') end)
                or pick(function(l) return (l:find('prev') or l:find('last')) and isUnit(l) and not l:find('bookmark') end)
            if k then codes.aircraft_prev = tonumber(A[k]); H.logCmd('avion anterior: ' .. k .. ' = ' .. tostring(A[k])) end
        end
    end
    -- vistas por nombre simbolico si la tecla no se encontro (perfiles personalizados)
    if A then
        local function sym(n) local ok, v = pcall(function() return A[n] end); return ok and tonumber(v) or nil end
        if not codes.f2 and sym('iCommandViewAir') then codes.f2 = sym('iCommandViewAir'); H.logCmd('vista f2: iCommandViewAir = ' .. codes.f2) end
        if not codes.object and sym('iCommandViewObject') then codes.object = sym('iCommandViewObject'); H.logCmd('vista object: iCommandViewObject = ' .. codes.object) end
        if not codes.free and sym('iCommandViewFree') then codes.free = sym('iCommandViewFree'); H.logCmd('vista free: iCommandViewFree = ' .. codes.free) end
    end
    H.logCmd(string.format('vistas resueltas: f2=%s object=%s free=%s aircraft_next=%s aircraft_prev=%s', H.fmt(codes.f2), H.fmt(codes.object), H.fmt(codes.free), H.fmt(codes.aircraft_next), H.fmt(codes.aircraft_prev)))
    return codes
end
H.viewCmd = function(key)
    pcall(H.zoomViewRequested)                  -- sin aprender limites de FOV mientras cambia la vista
    local c = vwResolve()
    local v = H.cfg.views
    local src
    local fch = H.FEATS.chase
    -- v0.9.0: la F2 y la vista de objeto (Ctrl der.+F2) de DCS ya no se usan. Los botones de esas vistas encienden la vista de avion
    -- en F11 (si no se esta en F11, se entra antes: la vista de avion empieza en el avion que se mira); el de F11 la apaga.
    if fch and (key == 'f2' or key == 'object') then
        -- v0.9.4: F2 = vista de avion en persecucion; vista de objeto = onboard (camaras fijas en el avion, sus marcadores)
        H.toExport(string.format('return Camera6DOF_Chase(%q)', key == 'object' and 'mode_onboard' or 'mode_chase'))
        if H.curLayer == 'CameraFree' then
            if not fch.on then fch.on, fch.pendT = true, nil; H.log('vista de avion: ACTIVADA (boton de vista ' .. key .. ')') end
            return
        end
        if c.free then
            H.log('vista de avion: se entra en F11 (boton de vista ' .. key .. ')')
            H.toExport(string.format('return Camera6DOF_BM(%q,%q,%q,0,0,%d,0)', 'view', 'free', '', c.free))
            fch.on, fch.pendT = true, DCS.getRealTime()       -- encendida ya: la capa de F11 llega en unos fotogramas
            return
        end
    end
    if fch and key == 'free' and H.curLayer == 'CameraFree' then
        if fch.on then fch.on = false; H.log('vista de avion: desactivada (boton de F11)') end
        return
    end
    if (key == 'next_aircraft' or key == 'prev_aircraft') and fch and H.curLayer ~= 'CameraFree' then
        -- fuera de F11 (F2 o vista de objeto de DCS con el teclado, cabina...): en vez de pulsar F2 hasta el avion, se pasa a F11 con la
        -- vista de avion sobre el lider del grupo siguiente / anterior (Export lo elige; viaje suave desde donde este la camara)
        local okA = H.toExport(string.format('return Camera6DOF_Chase(%q)', key == 'next_aircraft' and 'f2next' or 'f2prev'))
        local c = vwResolve()
        if okA and c.free then
            H.log('vista de avion desde F2: ' .. (key == 'next_aircraft' and 'grupo siguiente' or 'grupo anterior') .. ' (pasa a F11)')
            H.toExport(string.format('return Camera6DOF_BM(%q,%q,%q,0,0,%d,0)', 'view', 'free', '', c.free))
            fch.on, fch.pendT = true, DCS.getRealTime()       -- encendida ya: la capa de F11 llega en unos fotogramas
            return
        end
    end
    if (key == 'next_aircraft' or key == 'prev_aircraft') and H.curLayer == 'CameraFree' and fch and (fch.on or fch.held) then
        -- vista de avion: grupo siguiente / anterior (a su lider), sin salto de grupo
        src = string.format('return Camera6DOF_Chase(%q)', key == 'next_aircraft' and 'next' or 'prev')
        H.log('vista de avion: ' .. (key == 'next_aircraft' and 'grupo siguiente' or 'grupo anterior'))
    elseif (key == 'next_aircraft' or key == 'prev_aircraft') and H.curLayer == 'CameraFree' then
        -- camara libre (F11): salta al siguiente / anterior grupo de aviones y lo fija como objetivo del seguimiento
        src = string.format('return Camera6DOF_BM(%q,%q,%q,0,%.3f,0,0,0,0)', key == 'next_aircraft' and 'gonext' or 'goprev', 'free', '', H.cfg.bookmarks.duration)
        H.log('camara libre: salto de grupo (' .. key .. ')')
    elseif key == 'next_aircraft' or key == 'prev_aircraft' then
        local nC, pC = c.aircraft_next, c.aircraft_prev
        local after = 0
        if H.curLayer == 'CameraObject' then
            -- vista de objeto (Ctrl der.+F2): volver a pulsar Ctrl der.+F2 recorre los marcadores del avion actual (no cambia de
            -- avion). Se navega en F2 y al llegar se vuelve a la vista de objeto.
            nC, pC = c.f2, nil
            after = c.object or 0
            if nC then H.log(string.format('cambio de avion desde la vista de objeto: se navega con F2 (%d) y se vuelve con %s', nC, tostring(c.object))) end
        elseif not nC and not pC then
            -- sin comando propio: se repite F2 (en DCS, volver a pulsar F2 pasa al siguiente objeto); 'anterior' da la vuelta
            -- completa hasta llegar al grupo que toca
            nC = c.f2
            if nC then H.log(string.format('cambio de avion: sin comando "avion siguiente"; se repite F2 (%d)', nC)) end
        end
        if not nC and not pC then
            H.noteResult('[cambio de avion: no se encontro el comando de DCS; mira Logs\\Camera6DOF_Commands.log o pon views.codes]')
            return
        end
        if not nC then nC, pC = pC, nil end
        src = string.format('return Camera6DOF_BM(%q,%q,%q,0,0,%d,%.3f,%d,%d,%d)', key == 'next_aircraft' and 'acnext' or 'acprev', 'any', '',
            nC, v.aircraft_gap, pC or 0, v.aircraft_max, after)
    else
        if not c[key] then
            H.noteResult('[vista ' .. key .. ': no se encontro el comando de DCS; mira Logs\\Camera6DOF_Commands.log o pon views.codes]')
            return
        end
        src = string.format('return Camera6DOF_BM(%q,%q,%q,0,0,%d,0)', 'view', key, '', c[key])
    end
    local ok, res = H.toExport(src)
    if not ok or (res ~= nil and tostring(res) ~= 'ok') then H.noteResult('[vistas ' .. tostring(res) .. ']') end
end

end
