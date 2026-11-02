-- Camera6DOF - views.lua   (entorno Export)
-- Hecho por Deliverator. Se puede redistribuir citando la autoria; no se permite su uso comercial sin contacto previo con el autor.
-- Maquina de estados de las vistas: en que vista esta la camara. Junta lo que avisa el hook (capa de entrada: F11 = 'free',
-- vista de objeto = 'object', resto = 'none') con lo que se mide aqui (distancia al avion: cabina o vista externa F2; mapa F10).
--   V.layer = capa que avisa el hook ('free' / 'object' / 'none')
--   V.ext   = vista externa sin capa (F2, F3...) activa; V.map = la camara es la del mapa (F10)
--   V.mode  = 1 si el hook manda ordenes para la vista externa (Camera6DOF_Set ext)
--   V.kind() = 'free' / 'object' / 'map' / 'ext' / 'cockpit' ('pending' justo despues de pasar a una vista sin capa, hasta medirla)
return function(C)
local finiteVec = C.vec.finiteVec
local V = { layer = 'none', ext = false, map = false, mode = 0 }

-- Vista externa del avion propio (F2, F3...): no activa ninguna capa de entrada, asi que se detecta por la distancia de la camara al
-- avion propio. El estado se publica por el canal ('ext': '1' / '0') para que el hook sepa si debe mandar zoom y ordenes.
local extT, extLogs, extFirst = -1e9, 0, true
-- Mapa (F10): tampoco activa ninguna capa de entrada y su camara esta lejos de cualquier avion, asi que pareceria una vista
-- externa. Se reconoce porque mira casi en vertical hacia abajo desde muy alto. En el mapa el mod no hace nada: ni mueve la
-- camara, ni cambia el zoom, ni hace transiciones al entrar o salir (el estado publicado es '0', como en la cabina).
local MAP_PITCH, MAP_AGL, MAP_DIST = -0.94, 1000, 1500     -- F.y (~70 grados hacia abajo), metros sobre el suelo, metros al avion
local mapLogs = 0
function V.mapLike(cam)
    local X = type(cam) == 'table' and (cam.x or cam.F)          -- camara de DCS (x = adelante) o pose propia (F)
    if not X or not finiteVec(cam.p) or not finiteVec(X) then return false end
    local n = math.sqrt(X.x * X.x + X.y * X.y + X.z * X.z)
    if n < 1e-9 or X.y / n > MAP_PITCH then return false end
    local agl = cam.p.y
    if type(LoGetAltitude) == 'function' then
        local okA, g = pcall(LoGetAltitude, cam.p.x, cam.p.z)
        if okA and tonumber(g) then agl = cam.p.y - tonumber(g) end
    end
    return agl > MAP_AGL, agl, X.y / n
end
-- Referencia: el avion propio (LoGetSelfData o LoGetPlayerPlaneId + LoGetObjectById). Sin avion propio (espectador,
-- observador...) no hay cabina: se usa la aeronave mas cercana a la camara, para que F2 sobre cualquier avion funcione.
local extNearId, extScanT = nil, -1e9
local function extRef(camP, now)
    local okS, sd = pcall(function() return type(LoGetSelfData) == 'function' and LoGetSelfData() or nil end)
    if okS and type(sd) == 'table' and finiteVec(sd.Position) then return sd.Position, 'avion propio' end
    local okI, id = pcall(function() return type(LoGetPlayerPlaneId) == 'function' and LoGetPlayerPlaneId() or nil end)
    id = okI and tonumber(id) or nil
    if id and id > 0 then
        if type(LoGetObjectById) == 'function' then
            local okO, o = pcall(LoGetObjectById, id)
            if okO and type(o) == 'table' and finiteVec(o.Position) then return o.Position, 'avion propio' end
        end
        -- id sin posicion legible (p. ej. espectador): se sigue con la aeronave mas cercana
    end
    -- sin avion propio: la aeronave mas cercana (se reutiliza; la lista completa solo cada 2 s)
    if extNearId and now < extScanT and type(LoGetObjectById) == 'function' then
        local okO, o = pcall(LoGetObjectById, extNearId)
        if okO and type(o) == 'table' and finiteVec(o.Position) then return o.Position, 'aeronave mas cercana' end
    end
    if type(LoGetWorldObjects) ~= 'function' then return nil, 'desconocida' end
    local okW, list = pcall(LoGetWorldObjects)
    if not okW or type(list) ~= 'table' then return nil, 'desconocida' end
    extScanT = now + 2
    local best, bestId, bd, any = nil, nil, 1e30, false
    for k, o in pairs(list) do
        any = true
        local t = type(o) == 'table' and o.Type
        if type(t) == 'table' and t.level1 == 1 and finiteVec(o.Position) then
            local dx, dy, dz = camP.x - o.Position.x, camP.y - o.Position.y, camP.z - o.Position.z
            local dd = dx * dx + dy * dy + dz * dz
            if dd < bd then best, bestId, bd = o.Position, k, dd end
        end
    end
    extNearId = bestId
    if best then return best, 'aeronave mas cercana' end
    return nil, any and 'ninguna' or 'desconocida'
end
function V.poll(now)
    if not C.cfg.external_views or V.layer ~= 'none' or now - extT < 0.25 then return end
    extT = now
    if type(LoGetCameraPosition) ~= 'function' then return end
    local okC, cam = pcall(LoGetCameraPosition)
    if not okC or type(cam) ~= 'table' or not finiteVec(cam.p) then return end
    local ref, src = extRef(cam.p, now)
    local d
    if ref then
        local dx, dy, dz = cam.p.x - ref.x, cam.p.y - ref.y, cam.p.z - ref.z
        d = math.sqrt(dx * dx + dy * dy + dz * dz)
    end
    local thr = C.cfg.external_min_distance
    local new
    if d then new = d > thr or (V.ext and d > thr * 0.8) else new = (src == 'ninguna') end   -- sin ninguna aeronave no hay cabina; si no se puede saber, no
    local isMap, agl, fy = V.mapLike(cam)
    isMap = isMap and (not d or d > MAP_DIST)
    local mapChanged = isMap ~= V.map
    if mapChanged then
        V.map = isMap
        if mapLogs < 60 then
            mapLogs = mapLogs + 1
            C.log(string.format('mapa (F10): %s (camara a %s m sobre el suelo, mirando %.0f grados hacia abajo, aeronave mas cercana a %s m)',
                isMap and 'SI: el mod no actua' or 'no', agl and string.format('%.0f', agl) or '?', fy and math.deg(math.asin(math.max(-1, math.min(1, -fy)))) or 0,
                d and string.format('%.0f', d) or '?'))
        end
    end
    if isMap then new = false end
    if new ~= V.ext or extFirst or mapChanged then
        extFirst = false
        V.ext = new
        if extLogs < 60 then
            extLogs = extLogs + 1
            C.log(string.format('vista externa: %s (camara a %s m de la referencia: %s; umbral %g m)', new and 'ACTIVA' or 'inactiva', d and string.format('%.1f', d) or '?', src, thr))
        end
        local f = C.S.hookFile('ext')
        if f then f:write(new and '1\n' or '0\n'); f:close() end
    end
    V.pendingT = nil                         -- ya medida: la vista sin capa es la de verdad (cabina, F2 o mapa)
end


-- el hook avisa de la capa nueva (Camera6DOF_BM 'enter'); al salir de F11 / vista de objeto la vista externa se mide desde cero
function V.setLayer(k)
    V.layer = k
    -- con otra capa no es el mapa; al volver a la vista sin capa se mide de nuevo (antes quedaba el estado del ultimo mapa y la
    -- transicion siguiente se tomaba por el mapa)
    V.map = false
    if k == 'none' and V.ext then
        V.ext, extT = false, -1e9
        local f = C.S.hookFile('ext')
        if f then f:write('0\n'); f:close() end
    end
    -- al pasar a una vista sin capa (F2, cabina, mapa) hasta la siguiente medida no se sabe cual es: 'pending' (como mucho 1 s).
    -- Asi no se anuncia "cabina" un instante al pasar de Ctrl der.+F2 a F2.
    if k == 'none' and C.cfg.external_views then V.pendingT, extT = os.clock(), -1e9 else V.pendingT = nil end
end

function V.kind()
    if V.layer == 'free' or V.layer == 'object' then return V.layer end
    if V.pendingT and os.clock() - V.pendingT < 1 then return 'pending' end
    if V.map then return 'map' end
    if V.ext then return 'ext' end
    return 'cockpit'
end

return V
end
