-- Camera6DOF - hook_viewcmd.lua   (entorno GUI de DCS; lo carga Scripts\Hooks\Camera6DOF-hook.lua)
-- Hecho por Deliverator. Se puede redistribuir citando la autoria; no se permite su uso comercial sin contacto previo con el autor.
-- Botones de vista y de marcadores: desde la v0.11.0 (paso 4 del plan) el hook solo dice que boton se ha pulsado
-- (Camera6DOF_Btn); Export (control.lua) decide que hace segun la vista. Aqui queda lo que solo sabe el hook: el comando de DCS
-- para entrar en F11 (perfiles de entrada), el FOV actual y el mapa.
-- H = estado comun del hook y sus modulos (ver Camera6DOF-hook.lua).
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

local function mapName()
    local ok, m = pcall(DCS.getMissionTheatre)
    m = ok and tostring(m or '') or ''
    m = m:gsub('[^%w_%- ]', '_')
    if m == '' then m = 'Mapa' end
    return m
end
H.mapName = mapName

-- Boton pulsado -> Export. name: view_f2 | view_object | view_free | next_aircraft | prev_aircraft | leader | chase |
-- bm_save | bm_next | bm_prev | bm_delete | bm_goto; arg: on / off / toggle (chase) o el numero (bm_goto)
-- v0.12.0: sel_* (elegir: avion, camara onboard, marcador; no mueven la camara) y take_orbit | take_onboard | take_free (tomar)
local VIEWBTN = { view_f2 = true, view_object = true, view_free = true, next_aircraft = true, prev_aircraft = true, bm_goto = true, chase_orbit = true,
    take_orbit = true, take_onboard = true, take_free = true, take_orbit_free = true, view_orbit_free = true }
function H.sendBtn(name, arg)
    if H.cockpitOtherButton then pcall(H.cockpitOtherButton, name) end   -- v0.17.0: otro boton de vista apaga el modo cabina
    if VIEWBTN[name] then pcall(H.zoomViewRequested) end   -- puede cambiar de vista: sin aprender limites de FOV mientras tanto
    if name:sub(1, 3) == 'bm_' or name:sub(1, 5) == 'take_' or name == 'next_aircraft' or name == 'prev_aircraft' or name == 'rt_play' or name == 'rt_goto' or name:sub(1, 6) == 'rt_kf_' then H.fovT = nil end   -- el FOV lo pone el marcador (o el recorrido)
    local okF, fov = pcall(DCS.getCurrentFOV)
    fov = okF and tonumber(fov) or 0
    if not (fov > 0 and fov < 180) then fov = 0 end
    local src = string.format('return Camera6DOF_Btn(%q,%q,%.3f,%q,%d)', name, tostring(arg or ''), fov, mapName(), vwResolve().free or 0)
    local ok, res = H.toExport(src)
    if not ok or (res ~= nil and tostring(res) ~= 'ok') then H.noteResult('[botones ' .. tostring(res) .. ']') end
end
-- botones de vista (los de la configuracion: f2, object, free, next_aircraft, prev_aircraft). v0.12.0, con views.buttons = 'select':
-- elegir y tomar, como Touch Portal: F2 = Orbita (persecucion del avion elegido), vista de objeto = Onboard, F11 = Libre (al
-- marcador elegido), avion siguiente / anterior = elegir avion. Con 'direct', como antes
local VIEWSEL = { f2 = 'take_orbit', object = 'take_onboard', free = 'take_free', orbit_free = 'take_orbit_free', next_aircraft = 'sel_ac_next', prev_aircraft = 'sel_ac_prev' }
local VIEWDIR = { f2 = 'view_f2', object = 'view_object', free = 'view_free', orbit_free = 'view_orbit_free', next_aircraft = 'next_aircraft', prev_aircraft = 'prev_aircraft' }
function H.selectModel() return H.cfg.views.buttons == 'select' end
H.viewCmd = function(key)
    if key == 'cockpit' then if H.cockpitTake then H.cockpitTake() end; return end   -- v0.17.0: modo cabina (hook_cabina.lua)
    local name = (H.selectModel() and VIEWSEL or VIEWDIR)[key]
    if name then H.sendBtn(name) end
end

end
