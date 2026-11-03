-- Camera6DOF - hook_viewcmd.lua   (entorno GUI de DCS; lo carga Scripts\Hooks\Camera6DOF-hook.lua)
-- Hecho por Deliverator. Se puede redistribuir citando la autoria; no se permite su uso comercial sin contacto previo con el autor.
-- Botones de vista: F11, vista de avion (persecucion = boton F2, onboard = boton Ctrl der.+F2) y avion siguiente / anterior.
-- H = estado comun del hook y sus modulos (ver Camera6DOF-hook.lua).
-- Desde la v0.10.0 el mod no usa la F2 ni la vista de objeto de DCS: lo unico que pide a DCS es entrar en la camara libre (F11).
return function(H)

---------------------------------------------------------------------------
-- Comando de DCS para entrar en F11 desde la vista actual: views.codes.free si se pone a mano; si no, "F11 Jump to free camera"
-- (iCommandViewFreeJump), que entra en la camara libre DESDE LA VISTA ACTUAL, como la tecla F11. ("F11 Airport free camera",
-- iCommandViewFree, la lleva a un aeropuerto: solo si no existe el otro.) Queda anotado en Logs\Camera6DOF_Commands.log.
---------------------------------------------------------------------------
H.VW = { codes = nil }
local function vwResolve()
    if H.VW.codes then return H.VW.codes end
    local codes = {}
    H.VW.codes = codes
    local vc = H.cfg.views.codes or {}
    codes.free = tonumber(vc.free)
    H.logCmd('Camera6DOF v' .. H.S.VERSION .. ' - vistas: comando para entrar en la camara libre (F11)')
    if codes.free then
        H.logCmd('vista free: views.codes.free = ' .. codes.free)
    else
        local A = H.getActions()
        local function sym(n) local ok, v = pcall(function() return A and A[n] end); return ok and tonumber(v) or nil end
        if sym('iCommandViewFreeJump') then
            codes.free = sym('iCommandViewFreeJump'); H.logCmd('vista free: iCommandViewFreeJump = ' .. codes.free .. ' (F11 desde la vista actual)')
        elseif sym('iCommandViewFree') then
            codes.free = sym('iCommandViewFree'); H.logCmd('vista free: iCommandViewFree = ' .. codes.free)
        else
            H.logCmd('vista free: no se encontro el comando de DCS (pon views.codes.free)')
        end
    end
    return codes
end

-- pide a DCS la camara libre; devuelve true si se mando
local function enterFree(why)
    local c = vwResolve()
    if not c.free then
        H.noteResult('[vista F11: no se encontro el comando de DCS; mira Logs\\Camera6DOF_Commands.log o pon views.codes.free]')
        return false
    end
    if why then H.log('se entra en F11 (' .. why .. ')') end
    local ok, res = H.toExport(string.format('return Camera6DOF_BM(%q,%q,%q,0,0,%d)', 'view', 'free', '', c.free))
    if not ok or (res ~= nil and tostring(res) ~= 'ok') then H.noteResult('[vistas ' .. tostring(res) .. ']') end
    return ok
end

H.viewCmd = function(key)
    pcall(H.zoomViewRequested)                  -- sin aprender limites de FOV mientras cambia la vista
    local fch = H.FEATS.chase
    local inFree = H.curLayer == 'CameraFree'
    -- boton F2 = vista de avion en persecucion; boton de la vista de objeto = onboard (camaras fijas en el avion, sus marcadores).
    -- Fuera de F11 se entra antes (la vista de avion empieza en el avion que se mira).
    if key == 'f2' or key == 'object' then
        if not fch then H.noteResult('[vista de avion: desactivada en la configuracion]'); return end
        H.toExport(string.format('return Camera6DOF_Chase(%q)', key == 'object' and 'mode_onboard' or 'mode_chase'))
        if inFree then
            if not fch.on then fch.on, fch.pendT = true, nil; H.log('vista de avion: ACTIVADA (boton de vista ' .. key .. ')') end
        elseif enterFree('boton de vista ' .. key) then
            fch.on, fch.pendT = true, DCS.getRealTime()       -- encendida ya: la capa de F11 llega en unos fotogramas
        end
        return
    end
    if key == 'free' then
        -- en F11 apaga la vista de avion; fuera, entra en F11
        if inFree then
            if fch and (fch.on or fch.held) then fch.on, fch.held = false, false; H.log('vista de avion: desactivada (boton de F11)') end
        else
            enterFree()
        end
        return
    end
    if key ~= 'next_aircraft' and key ~= 'prev_aircraft' then return end
    local nx = key == 'next_aircraft'
    if not inFree then
        -- fuera de F11 (cabina, vistas de DCS): se pasa a F11 con la vista de avion sobre el lider del grupo siguiente / anterior al
        -- avion que se ve (Export lo elige; viaje suave desde donde este la camara)
        if not fch then enterFree(); return end
        local okA = H.toExport(string.format('return Camera6DOF_Chase(%q)', nx and 'f2next' or 'f2prev'))
        if okA and enterFree('vista de avion: ' .. (nx and 'grupo siguiente' or 'grupo anterior')) then
            fch.on, fch.pendT = true, DCS.getRealTime()
        end
        return
    end
    local src
    if fch and (fch.on or fch.held) then
        -- vista de avion: grupo siguiente / anterior (a su lider), sin salto de grupo
        src = string.format('return Camera6DOF_Chase(%q)', nx and 'next' or 'prev')
        H.log('vista de avion: ' .. (nx and 'grupo siguiente' or 'grupo anterior'))
    else
        -- camara libre: salta al siguiente / anterior grupo de aviones y lo fija como objetivo del seguimiento
        src = string.format('return Camera6DOF_BM(%q,%q,%q,0,%.3f,0)', nx and 'gonext' or 'goprev', 'free', '', H.cfg.bookmarks.duration)
        H.log('camara libre: salto de grupo (' .. key .. ')')
    end
    local ok, res = H.toExport(src)
    if not ok or (res ~= nil and tostring(res) ~= 'ok') then H.noteResult('[vistas ' .. tostring(res) .. ']') end
end

end
