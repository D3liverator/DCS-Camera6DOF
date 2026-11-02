-- Camera6DOF - export.lua   (entorno Export / simulacion)
-- Hecho por Deliverator. Se puede redistribuir citando la autoria; no se permite su uso comercial sin contacto previo con el autor.
-- Se carga desde Saved Games\DCS\Scripts\Export.lua (ver LEEME).
-- Define Camera6DOF_Set() / _Cmd() / _BM() / _Reload(), que el hook llama por el canal UDP local (link.lua), y mueve la camara
-- con LoGetCameraPosition / LoSetCameraPosition. Lo que el hook necesita saber (vista externa, avisos, objetivo...) va por el
-- mismo canal.
--
-- Convenciones (comprobadas en el autotest: la camara avanza por cam.x):
--   cam.x = hacia donde mira, cam.y = arriba, cam.p = posicion.
--   "derecha" se calcula como adelante x arriba (sistema dextrogiro), sin
--   depender de cam.z; al guardar, cam.z conserva su signo original.

local lfs = require('lfs')
local S   = dofile(lfs.writedir() .. 'Scripts/Camera6DOF/shared.lua')
S.journal('export', 'carga de Export; Export.log anterior: ' .. S.fileInfo(lfs.writedir() .. 'Logs/Camera6DOF_Export.log'))
local cfg = S.load()
S.setJournal(cfg.debug.journal)
local log = S.logger('Camera6DOF_Export.log', 1500)

-- Canal con el hook (link.lua): Export escucha en cfg.udp_port y envia al hook en udp_port + 200.
local LINKMOD = dofile(lfs.writedir() .. 'Scripts/Camera6DOF/link.lua')
local LINK = nil
local linkSess = string.format('%x-%x', os.time() % 16777216, math.floor((os.clock() * 1000) % 65536))
local function hookSend(kind, data) if LINK then return LINK:send(kind, data) end return false end
-- los datos que antes iban a archivos de Logs\: se escriben igual (write / close) y salen como un mensaje al cerrar
local function hookFile(kind)
    local b = {}
    return { write = function(_, x) b[#b + 1] = tostring(x) end,
             close = function() hookSend(kind, (table.concat(b):gsub('[\r\n]+$', ''))) end }
end
S.hookFile = hookFile      -- por S (ya visible en todas las funciones): step() no admite mas upvalues (limite de Lua 5.1)
local function openLink()
    -- En el entorno Export, require('socket') encuentra bin\lua-socket.dll (que no es el modulo 'socket') y falla con
    -- "No se encontro el proceso especificado". Hay que anadir antes la carpeta LuaSocket de DCS (lo mismo que hacen SRS o Tacview).
    if not _G.__Camera6DOF_luasocket then
        _G.__Camera6DOF_luasocket = true
        local okD, dir = pcall(lfs.currentdir)
        dir = (okD and type(dir) == 'string' and dir ~= '') and dir:gsub('[\\/]$', '') or '.'
        package.path = dir .. '/LuaSocket/?.lua;' .. package.path
        package.cpath = package.cpath .. ';' .. dir .. '/LuaSocket/?.dll'
    end
    local peer = LINKMOD.hookPort(cfg.udp_port)
    if LINK and LINK:isOpen() and LINK.port == cfg.udp_port then LINK.peer = peer; return true end
    if _G.__Camera6DOF_link then pcall(function() _G.__Camera6DOF_link:close() end); _G.__Camera6DOF_link = nil end   -- Export recargado
    local ok, socket = pcall(require, 'socket')
    if not ok or type(socket) ~= 'table' then log('ERROR canal: no se pudo cargar socket: ' .. tostring(socket)); return false end
    LINK = LINK or LINKMOD.new(socket, S.instanceKey(), log)
    local okO, why = LINK:open(cfg.udp_port, peer)
    if not okO then
        log('ERROR canal: no se pudo abrir 127.0.0.1:' .. cfg.udp_port .. ' (' .. tostring(why) .. '). ?Otra instancia de DCS usa el mismo ' ..
            'udp_port? Pon uno distinto en el Config\\Camera6DOF.lua de cada instancia.')
        return false
    end
    _G.__Camera6DOF_link = LINK
    log(string.format('canal: escuchando al hook en 127.0.0.1:%d; envio al hook en 127.0.0.1:%d', cfg.udp_port, peer))
    LINK:send('hello', linkSess .. ' ' .. S.VERSION)
    return true
end

-- Marcadores de camara (bookmarks.lua). Export avisa al hook por archivo (texto y FOV del marcador).
local BM, bmRun, bmN = nil, string.format('%x', os.time() % 1000000), 0
do
    local okM, modOrErr = pcall(function() return dofile(lfs.writedir() .. 'Scripts/Camera6DOF/bookmarks.lua') end)
    if okM and type(modOrErr) == 'function' then
        local okB, m = pcall(modOrErr, { log = log, now = os.clock,
            command = function(code) if type(LoSetCommand) == 'function' then LoSetCommand(code) end end })
        if okB and type(m) == 'table' then
            BM = m
            if BM.setTrackParams then BM.setTrackParams(cfg.track.approach, cfg.track.switch_margin / 100, cfg.track.hop_hold) end
            BM.setNotify(function(text, fov, dur, label)
                bmN = bmN + 1
                local f = S.hookFile('bm')
                if f then
                    -- quinto campo: etiqueta para el control remoto ("bm i n nombre" o "grp i n nombre"), vacia si no hay
                    f:write(string.format('%s-%d\t%s\t%s\t%s\t%s\n', bmRun, bmN, fov and string.format('%.3f', fov) or '-',
                        string.format('%.3f', tonumber(dur) or 0), (tostring(text):gsub('[\r\n\t]', ' ')), (tostring(label or ''):gsub('[\r\n\t]', ' '))))
                    f:close()
                end
                log('marcadores: ' .. tostring(text))
            end)
        else
            log('ERROR cargando marcadores: ' .. tostring(m))
        end
    else
        log('ERROR cargando bookmarks.lua: ' .. tostring(modOrErr))
    end
end

local KEYS = { 'fwd', 'up', 'right', 'pan', 'tilt', 'roll' }
local target, cur = {}, {}
for _, k in ipairs(KEYS) do target[k] = 0; cur[k] = 0 end

local MAXDT = 0.1
local moveMul, turnMul, levelCode = 1, 1, 0   -- multiplicadores de velocidad y nivelado (1 = cabeceo, 2 = alabeo)
local offPan, offTilt = 0, 0              -- desplazamiento de encuadre del seguimiento (rad)
local offFP, offFT = 0, 0                -- el mismo desplazamiento como fraccion del margen de encuadre (-1..1), modo relativo a la imagen
local curFov = nil                       -- FOV horizontal actual (grados), lo manda el hook
local azOn, shakeOn = false, false     -- zoom automatico (publicar distancia) / camara en mano
local shakeClean, shakeHold = nil, false   -- pose limpia (sin vaiven) del ultimo paso / pausa por cambio de avion
local shakeRef = nil                    -- posicion y direccion en que se dejo la camara con el vaiven aplicado
local shakeW, shakeP = 0, nil           -- intensidad 0..1 y ultimo desplazamiento aplicado
local azT, azSeq = -1e9, 0
local AZ_PAD = 10                       -- metros: medio tamano de un avion (para que no quede cortado en el borde)
local tgtT, tgtLive = -1e9, false        -- datos del objetivo para el control remoto
local viewT = -1e9              -- datos de la vista (aeronave en vista, marcadores) para el control remoto
local trackOn = false                    -- seguimiento de objetivo pedido por el hook
local trkCam, trkCamV, trkW, trkSeed = nil, nil, nil, nil   -- posicion / velocidad de la camara y giro propio filtrado (compensacion del retraso)
local levelW, levelLast = 0, 0              -- fuerza del nivelado (0..1, suavizada) y ultimo codigo pedido
local lastSet, lastStep = -1e9, nil
local curMode = nil                     -- modo de aplicacion que manda el hook (si no, el de la config)
local lastMoveLog, firstCam = -1e9, true
local lastApplied = nil                -- posicion que fijamos en el paso anterior
local nSteps, nOver, nOverLogged = 0, 0, 0
-- F2 y mapa (F10): si DCS mueve la camara a saltos por su cuenta (animacion del mapa al abrirse, cambio de objeto...), el mod no
-- la escribe hasta 0.5 s despues del ultimo salto: si no, la imagen alterna entre la camara de DCS y la del mod (tiembla)
local dcsHold, dcsHoldP, dcsHoldLogs = nil, nil, 0
local seenErrors, nErrors = {}, 0

local function finite(x) return type(x) == 'number' and x == x and x ~= math.huge and x ~= -math.huge end
local function finiteVec(v) return type(v) == 'table' and finite(v.x) and finite(v.y) and finite(v.z) end

local function noteError(msg)
    if seenErrors[msg] or nErrors >= 10 then return end
    seenErrors[msg] = true
    nErrors = nErrors + 1
    log('ERROR: ' .. msg)
end

---------------------------------------------------------------------------
-- Vectores {x,y,z}
---------------------------------------------------------------------------
local function dot(a, b) return a.x * b.x + a.y * b.y + a.z * b.z end
local function cross(a, b)
    return { x = a.y * b.z - a.z * b.y,
             y = a.z * b.x - a.x * b.z,
             z = a.x * b.y - a.y * b.x }
end
local function scale(a, s) return { x = a.x * s, y = a.y * s, z = a.z * s } end
local function sub(a, b) return { x = a.x - b.x, y = a.y - b.y, z = a.z - b.z } end
local function add3(a, b) return { x = a.x + b.x, y = a.y + b.y, z = a.z + b.z } end
local function unit(a)
    local n = math.sqrt(dot(a, a))
    if n < 1e-9 then return nil end
    return scale(a, 1 / n)
end
-- Gira v un angulo th (rad) alrededor del eje unitario a (regla de la mano derecha)
local function rot(v, a, th)
    local c, s = math.cos(th), math.sin(th)
    local k = dot(a, v) * (1 - c)
    local w = cross(a, v)
    return { x = v.x * c + w.x * s + a.x * k,
             y = v.y * c + w.y * s + a.y * k,
             z = v.z * c + w.z * s + a.z * k }
end

---------------------------------------------------------------------------
-- Un paso de integracion: suaviza las ordenes y mueve la camara
---------------------------------------------------------------------------
-- Vista externa del avion propio (F2, F3...): no activa ninguna capa de entrada, asi que se detecta por la distancia de la camara al
-- avion propio. El estado se publica por el canal ('ext': '1' / '0') para que el hook sepa si debe mandar zoom y ordenes.
local extMode, extState, extT, extLogs, extFirst = 0, false, -1e9, 0, true
-- Mapa (F10): tampoco activa ninguna capa de entrada y su camara esta lejos de cualquier avion, asi que pareceria una vista
-- externa. Se reconoce porque mira casi en vertical hacia abajo desde muy alto. En el mapa el mod no hace nada: ni mueve la
-- camara, ni cambia el zoom, ni hace transiciones al entrar o salir (el estado publicado es '0', como en la cabina).
local MAP_PITCH, MAP_AGL, MAP_DIST = -0.94, 1000, 1500     -- F.y (~70 grados hacia abajo), metros sobre el suelo, metros al avion
local mapState, mapLogs = false, 0
local function mapLike(cam)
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
local extLayer = 'none'        -- capa de camara que avisa el hook ('free' / 'object' / 'none'); solo se vigila con 'none'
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
local function extPoll(now)
    if not cfg.external_views or extLayer ~= 'none' or now - extT < 0.25 then return end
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
    local thr = cfg.external_min_distance
    local new
    if d then new = d > thr or (extState and d > thr * 0.8) else new = (src == 'ninguna') end   -- sin ninguna aeronave no hay cabina; si no se puede saber, no
    local isMap, agl, fy = mapLike(cam)
    isMap = isMap and (not d or d > MAP_DIST)
    local mapChanged = isMap ~= mapState
    if mapChanged then
        mapState = isMap
        if mapLogs < 60 then
            mapLogs = mapLogs + 1
            log(string.format('mapa (F10): %s (camara a %s m sobre el suelo, mirando %.0f grados hacia abajo, aeronave mas cercana a %s m)',
                isMap and 'SI: el mod no actua' or 'no', agl and string.format('%.0f', agl) or '?', fy and math.deg(math.asin(math.max(-1, math.min(1, -fy)))) or 0,
                d and string.format('%.0f', d) or '?'))
        end
    end
    if isMap then new = false end
    if new ~= extState or extFirst or mapChanged then
        extFirst = false
        extState = new
        if extLogs < 60 then
            extLogs = extLogs + 1
            log(string.format('vista externa: %s (camara a %s m de la referencia: %s; umbral %g m)', new and 'ACTIVA' or 'inactiva', d and string.format('%.1f', d) or '?', src, thr))
        end
        local f = S.hookFile('ext')
        if f then f:write(new and '1\n' or '0\n'); f:close() end
    end
end

---------------------------------------------------------------------------
-- Transicion suave entre vistas (F2, Ctrl der.+F2 y F11). DCS cambia de vista de golpe; aqui se detecta el salto de la camara
-- (de un fotograma al siguiente) y, si coincide con un cambio de vista que avisa el hook, la camara viaja de la pose anterior a la
-- nueva. Las vistas ligadas a un avion (F2, vista de objeto) se miden respecto a ese avion, para que el viaje no se quede atras.
-- Mientras dura no se toca nada mas (ejes, seguimiento, nivelado, camara en mano). Al terminar se deja exactamente la pose de DCS.
---------------------------------------------------------------------------
local VB = { prev = nil, st = nil, layerT = -1e9, layerOld = 'none', layerNew = 'none', logs = 0 }
local function vbQuat(F, U)          -- base (F, U, F x U) -> cuaternion
    local R = cross(F, U)
    local m00, m01, m02 = F.x, U.x, R.x
    local m10, m11, m12 = F.y, U.y, R.y
    local m20, m21, m22 = F.z, U.z, R.z
    local tr = m00 + m11 + m22
    local w, x, y, z
    if tr > 0 then
        local S2 = math.sqrt(tr + 1) * 2
        w, x, y, z = 0.25 * S2, (m21 - m12) / S2, (m02 - m20) / S2, (m10 - m01) / S2
    elseif m00 > m11 and m00 > m22 then
        local S2 = math.sqrt(1 + m00 - m11 - m22) * 2
        w, x, y, z = (m21 - m12) / S2, 0.25 * S2, (m01 + m10) / S2, (m02 + m20) / S2
    elseif m11 > m22 then
        local S2 = math.sqrt(1 + m11 - m00 - m22) * 2
        w, x, y, z = (m02 - m20) / S2, (m01 + m10) / S2, 0.25 * S2, (m12 + m21) / S2
    else
        local S2 = math.sqrt(1 + m22 - m00 - m11) * 2
        w, x, y, z = (m10 - m01) / S2, (m02 + m20) / S2, (m12 + m21) / S2, 0.25 * S2
    end
    return { w = w, x = x, y = y, z = z }
end
local function vbAxes(q)
    local w, x, y, z = q.w, q.x, q.y, q.z
    local F = { x = 1 - 2 * (y * y + z * z), y = 2 * (x * y + w * z), z = 2 * (x * z - w * y) }
    local U = { x = 2 * (x * y - w * z), y = 1 - 2 * (x * x + z * z), z = 2 * (y * z + w * x) }
    return F, U
end
local function vbSlerp(a, b, t)
    local d = a.w * b.w + a.x * b.x + a.y * b.y + a.z * b.z
    if d < 0 then b = { w = -b.w, x = -b.x, y = -b.y, z = -b.z }; d = -d end
    local ka, kb
    if d > 0.9995 then ka, kb = 1 - t, t
    else
        local th = math.acos(d)
        local sn = math.sin(th)
        ka, kb = math.sin((1 - t) * th) / sn, math.sin(t * th) / sn
    end
    local q = { w = a.w * ka + b.w * kb, x = a.x * ka + b.x * kb, y = a.y * ka + b.y * kb, z = a.z * ka + b.z * kb }
    local n = math.sqrt(q.w * q.w + q.x * q.x + q.y * q.y + q.z * q.z)
    if n < 1e-9 then return a end
    return { w = q.w / n, x = q.x / n, y = q.y / n, z = q.z / n }
end
local function vbRead()
    if type(LoGetCameraPosition) ~= 'function' then return nil end
    local ok, cam = pcall(LoGetCameraPosition)
    if not ok or type(cam) ~= 'table' or not (finiteVec(cam.p) and finiteVec(cam.x) and finiteVec(cam.y) and finiteVec(cam.z)) then return nil end
    local F = unit(cam.x)
    local U = F and unit(sub(cam.y, scale(F, dot(F, cam.y))))
    if not F or not U then return nil end
    return { p = { x = cam.p.x, y = cam.p.y, z = cam.p.z }, F = F, U = U, hand = (dot(cam.z, cross(F, U)) >= 0) and 1 or -1 }
end
-- aeronave (o, con any, cualquier objeto) mas cercana a un punto, para anclar la pose a ella; nil si no hay ninguna a menos de
-- 'lim' m. Con any se prefiere una aeronave a menos de 500 m aunque haya otro objeto mas cerca (F2 suele mirar a una aeronave)
local function vbNearest(p, lim, any)
    if type(LoGetWorldObjects) ~= 'function' then return nil end
    local ok, list = pcall(LoGetWorldObjects)
    if not ok or type(list) ~= 'table' then return nil end
    local bid, bp, bd = nil, nil, lim * lim
    local oid, op, od = nil, nil, lim * lim
    for k, o in pairs(list) do
        local t = type(o) == 'table' and o.Type
        if type(t) == 'table' and finiteVec(o.Position) then
            local d = sub(o.Position, p)
            local dd = dot(d, d)
            if t.level1 == 1 then
                if dd < bd then bid, bp, bd = k, o.Position, dd end
            end
            if any and dd < od then oid, op, od = k, o.Position, dd end
        end
    end
    if any and oid and not (bid and bd <= 250000) then bid, bp, bd = oid, op, od end
    if not bid then return nil end
    return { id = bid, off = sub(p, bp), d = math.sqrt(bd) }
end
local function vbAnchorPos(a)
    if type(LoGetObjectById) == 'function' then
        local ok, o = pcall(LoGetObjectById, a.id)
        if ok and type(o) == 'table' and finiteVec(o.Position) then a.last = o.Position; return add3(o.Position, a.off) end
    end
    return a.last and add3(a.last, a.off) or nil
end
local function vbPos(pose, anchor)       -- posicion actual de una pose (anclada a su avion o fija)
    if anchor then return vbAnchorPos(anchor) or pose.p end
    return pose.p
end
local function vbSet(p, F, U, hand)
    F = unit(F); U = F and unit(sub(U, scale(F, dot(F, U))))
    if not (F and U and finiteVec(p)) then return nil end
    LoSetCameraPosition({ p = p, x = F, y = U, z = scale(cross(F, U), hand or 1) })
    return { p = p, F = F, U = U, hand = hand, t = os.clock() }
end
local function vbLog(msg)
    if VB.logs < 40 then VB.logs = VB.logs + 1; log(msg) end
end
local function vbBusy() return VB.st ~= nil end
-- la vista que avisa el hook: 'free' / 'object' / 'none' (F2 y demas vistas sin capa de camara, o cabina)
-- Vuelta a la camara libre: al pasar de F11 a la vista de objeto o a F2 se guarda la pose de F11; al volver de una de ellas a F11
-- (DCS deja la camara libre donde estaba la otra vista) la camara viaja de vuelta a esa pose.
local function vbCopy(c) return c and { p = { x = c.p.x, y = c.p.y, z = c.p.z }, F = c.F, U = c.U, hand = c.hand } or nil end
local function vbLayer(old, new)
    local now = os.clock()
    VB.layerT, VB.layerOld, VB.layerNew = now, old, new
    local st = VB.st
    if st and st.phase == 'wait' then st.newKind = new end
    if new == 'free' and VB.skipUntil and now < VB.skipUntil then
        -- se entra en F11 para ir a un marcador: ni vuelta a la F11 de antes ni transicion
        VB.skipUntil, VB.freeBack, VB.freeCand, VB.st, VB.cool = nil, nil, nil, nil, now + 1.5
        vbLog('transicion de vista: entrada en F11 para ir a un marcador; sin transicion')
        return
    end
    if old == 'free' and (new == 'object' or new == 'none') then
        -- la pose de F11 justo antes del salto (si el aviso llega antes que el salto, la ultima pose de F11)
        local c = (VB.freeCand and now - VB.freeCand.t < 1.0) and VB.freeCand.pose or VB.prev
        VB.freeBack = vbCopy(c)
    elseif (old == 'object' or old == 'none') and new == 'free' and VB.freeBack then
        local G = VB.freeGoto
        if G and now - G.t > 5 then G = nil end
        VB.retPending, VB.freeBack, VB.freeGoto = { pose = VB.freeBack, t = now, from = old, go = G }, nil, nil
    elseif new == 'free' then
        VB.freeBack, VB.freeGoto = nil, nil
    end
    VB.freeCand = nil
end
local function attached(kind) return kind == 'none' or kind == 'object' end
-- arranca la mezcla con lo que se sabe de la vista nueva
-- Tras una transicion hacia F2 que no se hace o se cancela, la pose de DCS se vuelve a fijar durante medio segundo: la F2 va con
-- retraso hacia la ultima posicion que se le dio y, con una sola orden, se quedaria a medio camino.
local VT_F2_MAX = 200          -- metros: transicion hacia F2 solo si el viaje es mas corto (DCS 2.9.31: la F2 sigue con retraso la
                               -- posicion que le da el mod; en un viaje largo la imagen saldria hacia la F11 y volveria)
-- settle (al terminar una transicion hacia F2): se mantiene hasta que la F2 de DCS llega a su sitio (o 2.5 s) y se anota
-- a que distancia del avion queda.
local function vbRestore(st, now, settle)
    VB.restore = { dest = st.dest, anchor = attached(st.newKind or extLayer) and st.dAnchor or nil, untilT = now + (settle and 2.5 or 0.5),
                   t0 = now, settle = settle, dist = st.dist }
end
-- Mirar al avion (o grupo) de partida durante la transicion hacia F11 (view_transition.look_origin): la camara se "recoloca"
-- sin perderlo de vista y llega mirandolo; con track_origin, al llegar se activa el seguimiento de ese grupo.
local function vbLookSetup(st)
    local a = st.oA
    if not a or type(LoGetObjectById) ~= 'function' then return nil end
    if a.d <= cfg.external_min_distance then return nil end            -- venia de la cabina
    local ok, o = pcall(LoGetObjectById, a.id)
    local ids = { a.id }
    local gname = ok and type(o) == 'table' and o.GroupName
    local ap = vbAnchorPos(a)
    if gname and gname ~= '' and ap and type(LoGetWorldObjects) == 'function' then
        local okL, list = pcall(LoGetWorldObjects)
        if okL and type(list) == 'table' then
            for k, w in pairs(list) do
                if k ~= a.id and type(w) == 'table' and w.GroupName == gname and type(w.Type) == 'table' and w.Type.level1 == 1
                   and finiteVec(w.Position) then
                    local d = sub(w.Position, ap)
                    if dot(d, d) < 25000000 then ids[#ids + 1] = k end
                end
            end
        end
    end
    return { ids = ids, name = gname }
end
local function vbObjPos(a)                -- posicion del objeto de un ancla (no la de la pose anclada)
    if type(LoGetObjectById) == 'function' then
        local ok, o = pcall(LoGetObjectById, a.id)
        if ok and type(o) == 'table' and finiteVec(o.Position) then return o.Position end
    end
    return a.last
end
local function vbLookPoint(L, anchor)
    local sx, sy, sz, n = 0, 0, 0, 0
    for _, id in ipairs(L.ids) do
        local ok, o = pcall(LoGetObjectById, id)
        if ok and type(o) == 'table' and finiteVec(o.Position) then sx, sy, sz, n = sx + o.Position.x, sy + o.Position.y, sz + o.Position.z, n + 1 end
    end
    if n > 0 then return { x = sx / n, y = sy / n, z = sz / n } end
    return anchor and anchor.last or nil
end
local function vbBegin(st, now)
    local thr = cfg.external_min_distance
    -- cabina: la camara nueva esta pegada a una aeronave (a menos de external_min_distance). Una F2 lejos de cualquier aeronave
    -- (vista de otro objeto, camara alejada) si tiene transicion, anclada al objeto mas cercano.
    if st.newKind == 'none' and st.dCockpit then
        vbLog('transicion de vista: la vista nueva es la cabina; sin transicion')
        return false
    end
    -- F2 (DCS 2.9.31): la F2 se queda con la posicion que le da el mod como su distancia al avion y la sigue con retraso, asi que
    -- un viaje largo hacia F2 la deja lejos del avion. Hacia F2 solo hay transicion desde cerca (vista de objeto, F11 junto al avion).
    if st.newKind == 'none' and st.dist > VT_F2_MAX then
        vbLog(string.format('transicion de vista: a F2 desde %.0f m (mas de %d m); sin transicion (DCS 2.9.31 se quedaria con la distancia del viaje)', st.dist, VT_F2_MAX))
        return false
    end
    local vt = cfg.view_transition
    local dur = vt.duration
    if vt.duration_long and vt.duration_long > dur and vt.max_distance > 1000 then
        -- viajes largos: la duracion crece con la distancia (duration hasta 1 km, duration_long a max_distance)
        local k = math.max(0, math.min(1, (st.dist - 1000) / (vt.max_distance - 1000)))
        dur = dur + (vt.duration_long - dur) * k
    end
    st.dur = dur
    st.oA = attached(st.oldKind) and st.oAnchor or nil
    st.dA = attached(st.newKind) and st.dAnchor or nil
    st.phase, st.t0 = 'blend', now
    st.look, st.lookDest = nil, nil
    if vt.look_origin and st.newKind == 'free' and (st.oldKind == 'object' or st.oldKind == 'none') then st.look = vbLookSetup(st) end
    -- de F11 a la vista de objeto: el viaje mira al objeto de destino y al final gira al encuadre de la vista de objeto
    if vt.look_origin and st.newKind == 'object' and st.oldKind == 'free' and st.dA then st.lookDest = st.dA end
    vbLog(string.format('transicion de vista: %s -> %s, %.0f m, %.1f s%s', st.oldKind, st.newKind, st.dist, st.dur,
        st.look and string.format(' (mirando %s, %d avion(es))', st.look.name and ('al grupo ' .. tostring(st.look.name)) or 'al avion de partida', #st.look.ids)
        or (st.lookDest and ' (mirando al objeto de destino)' or '')))
    -- el hook lleva el FOV de la vista anterior al de la nueva (o al de la F11 de antes, en la vuelta) en el mismo tiempo
    hookSend('vt', string.format('%.2f %d %.3f', dur, st.ret and 1 or 0, tonumber(st.fov) or 0))
    return true
end
local reqN = 0
local function vbFinish(st, now)
    VB.st = nil
    local p = vbPos(st.dest, st.dA)
    local F, U = st.dest.F, st.dest.U
    if st.look then
        -- llega a la posicion de F11 mirando al avion / grupo de partida (no a la orientacion de F11 de antes)
        local T = vbLookPoint(st.look, st.oA)
        local Fl = T and unit(sub(T, p))
        local Ul = Fl and math.abs(Fl.y) < 0.995 and unit(sub({ x = 0, y = 1, z = 0 }, scale(Fl, Fl.y))) or nil
        if Fl and Ul then F, U = Fl, Ul elseif st.lookF then F, U = st.lookF, st.lookU end
        if cfg.view_transition.track_origin and BM and BM.forceTarget then
            pcall(BM.forceTarget, st.look.ids[1])
            reqN = reqN + 1
            local f = S.hookFile('req')
            if f then f:write(string.format('%d-%d track\n', math.floor(os.time()), reqN)); f:close() end
            vbLog(string.format('transicion de vista: al llegar se activa el seguimiento de %s', st.look.name and ('el grupo ' .. tostring(st.look.name)) or 'el avion de partida'))
        end
    end
    VB.prev = vbSet(p, F, U, st.dest.hand) or VB.prev
    lastApplied = nil
    -- hacia F2: DCS se queda con la posicion que se le da y la sigue con retraso; se le vuelve a dar la suya hasta que llega
    if st.newKind == 'none' and not st.dCockpit then vbRestore(st, now, true) end
end
-- Se llama cada fotograma antes del paso normal. true = la transicion controla la camara en este fotograma.
local function vbTick(now)
    local vt = cfg.view_transition
    if not vt or vt.duration <= 0 or type(LoSetCameraPosition) ~= 'function' then VB.st, VB.prev = nil, nil; return false end
    local cam = vbRead()
    if not cam then VB.st = nil; return false end
    if VB.st and BM and BM.active() then VB.st = nil end    -- un marcador (p. ej. ir a marcador N al entrar en F11) manda sobre la transicion
    local RP = VB.retPending
    if RP then
        VB.retPending = nil
        local started = false
        -- solo si DCS deja la camara libre donde estaba la vista anterior (si la ha llevado a otro sitio, manda la camara de DCS)
        -- y, desde una vista sin capa, si era la F2 (no la cabina: camara a menos de external_min_distance de una aeronave)
        local pv0 = VB.prev
        local stay = true
        if pv0 then
            local dj = sub(cam.p, pv0.p)
            stay = math.sqrt(dot(dj, dj)) < 25 + 700 * math.max(0, now - (pv0.t or now))
        end
        if stay and RP.from == 'none' then
            local ac = vbNearest(cam.p, 500)
            if ac and ac.d <= cfg.external_min_distance then stay = false end
        end
        if not stay then
            vbLog('transicion de vista: sin vuelta a la camara libre anterior (DCS ha puesto la camara en otro sitio o venia de la cabina)')
        elseif now - RP.t < 1.0 and not VB.st and not (BM and BM.active()) then
            local d0 = sub(RP.pose.p, cam.p)
            local dist = math.sqrt(dot(d0, d0))
            if dist > vt.max_distance and RP.go then
                -- ir a marcador demasiado lejos para la transicion entre vistas: salto de marcador normal (abajo)
            elseif dist > vt.max_distance then
                started = true
                vbLog(string.format('transicion de vista: vuelta a la camara libre anterior, %.0f m (mas que max_distance); de golpe', dist))
                VB.prev = vbSet(RP.pose.p, RP.pose.F, RP.pose.U, RP.pose.hand) or cam
                VB.prev.t = now
                return true
            elseif dist > 1 or dot(cam.F, RP.pose.F) < 0.9999 then
                local stR = { orig = cam, dest = RP.pose, tj = now, dist = dist, oldKind = RP.from or 'object', newKind = 'free',
                              qa = vbQuat(cam.F, cam.U), qb = vbQuat(RP.pose.F, RP.pose.U) }
                stR.oAnchor = vbNearest(cam.p, 3000, true)
                stR.ret = true
                stR.fov = RP.go and RP.go.fov or nil
                if vbBegin(stR, now) then
                    started = true
                    vbLog(RP.go and 'transicion de vista: hacia el marcador elegido (ir a marcador N)'
                          or (RP.from == 'none' and 'transicion de vista: vuelta a la camara libre de antes de F2'
                          or 'transicion de vista: vuelta a la camara libre de antes de la vista de objeto'))
                    VB.st = stR
                    cam.t = now; VB.prev = cam
                    return true
                end
            end
        end
        if RP.go and not started and BM then
            -- la transicion entre vistas no se ha podido hacer (DCS puso la camara en otro sitio, cabina, demasiado lejos...):
            -- se salta al marcador como siempre
            vbLog('transicion de vista: ir a marcador N con el salto normal de marcador')
            pcall(BM.command, unpack(RP.go.args))
        end
    end
    local R = VB.restore
    if R then
        local dp = vbPos(R.dest, R.anchor)
        local dd = sub(cam.p, dp)
        local off = math.sqrt(dot(dd, dd))
        local settled = R.settle and now - R.t0 > 0.3 and off < 2
        if now >= R.untilT or VB.layerT > R.t0 or extLayer ~= 'none' or settled then
            VB.restore = nil                                -- terminado (o el usuario ha cambiado otra vez de vista)
            if R.settle then
                local ac = vbNearest(cam.p, 3000)
                vbLog(string.format('transicion de vista: F2 tras un viaje de %.0f m: %s (camara a %s m del avion)', R.dist or 0,
                    off < 2 and 'en su sitio' or string.format('a %.0f m de su sitio', off), ac and string.format('%.0f', ac.d) or '?'))
            end
        else
            VB.prev = vbSet(vbPos(R.dest, R.anchor), cam.F, cam.U, cam.hand) or cam
            VB.prev.t = now
            return true
        end
    end
    local st = VB.st
    if st and VB.prev then
        -- La camara no esta donde la dejo la transicion en el fotograma anterior:
        --  * si el hook ha avisado de otro cambio de vista despues del salto, es una vista nueva: se empieza otra transicion
        --    desde donde va ahora;
        --  * si no, es DCS que vuelve a poner su propia camara (en algunas vistas no acepta LoSetCameraPosition): seguir
        --    reiniciando la transicion hace temblar la imagen. Si dura mas de 0.2 s se cancela y la camara vuelve a la pose
        --    de DCS (en F2, DCS si guarda la POSICION que se le da: sin devolverla, la F2 se quedaria lejos del avion).
        --  * si la posicion es la nuestra y solo cambia la orientacion, DCS apunta la camara por su cuenta (F2 que siempre
        --    mira al avion): la transicion sigue moviendo la posicion y deja que DCS la oriente.
        local d = sub(cam.p, VB.prev.p)
        local dtp = math.max(0, now - (VB.prev.t or now))
        local posBad = math.sqrt(dot(d, d)) > 3 + 700 * dtp
        if not posBad and dot(cam.F, VB.prev.F) < 0.995 and not st.dcsAim then
            st.dcsAim = true
            vbLog(string.format('transicion de vista: DCS orienta la camara en esta vista (%s -> %s); la transicion solo mueve la posicion',
                tostring(st.oldKind), tostring(st.newKind or '?')))
        end
        if posBad or (dot(cam.F, VB.prev.F) < 0.995 and not st.dcsAim) then
            if st.phase == 'wait' and now - st.tj <= 0.3 then
                -- aun esperando el aviso de este mismo salto (lo trata la fase 'wait' con la pose de DCS del salto)
                VB.fightT = nil
            elseif VB.layerT > st.tj then
                VB.st, st = nil, nil
            else
                VB.fightT = VB.fightT or now
                if now - VB.fightT > 0.2 then
                    VB.st, VB.fightT, VB.cool = nil, nil, now + 1.0
                    local back = vbSet(vbPos(st.dest, attached(st.newKind or extLayer) and st.dAnchor or nil), cam.F, cam.U, cam.hand)
                    VB.prev = back or cam
                    VB.prev.t = now
                    if (st.newKind or extLayer) == 'none' and not st.dCockpit then vbRestore(st, now) end
                    VB.rejects = (VB.rejects or 0) + 1
                    if VB.rejects <= 20 then
                        log(string.format('transicion de vista: DCS no acepta la camara del mod en esta vista (la vuelve a poner en cada fotograma); transicion cancelada (%s -> %s)',
                            tostring(st.oldKind), tostring(st.newKind or '?')))
                    end
                    lastApplied = nil
                    return false
                end
            end
        else
            VB.fightT = nil
        end
    end
    if not st then VB.fightT = nil end
    if st then
        if st.phase == 'wait' then
            -- salto visto, cambio de vista aun sin confirmar (el hook mira la pila cada 0.05 s): se aguanta la pose anterior
            if st.newKind then
                if not vbBegin(st, now) then
                    VB.st = nil
                    VB.prev = vbSet(vbPos(st.dest, attached(st.newKind) and st.dAnchor or nil), st.dest.F, st.dest.U, st.dest.hand) or cam   -- se deja la pose de DCS tal cual
                    if st.held and st.newKind == 'none' and not st.dCockpit then vbRestore(st, now) end
                    return false
                end
            elseif now - st.tj > 0.25 then
                VB.st = nil                                   -- no era un cambio de vista: se deja la pose nueva de DCS
                if st.oldKind == 'none' then cam.t = now; VB.prev = cam; return false end   -- en F2 no se ha tocado nada
                local dA = attached(extLayer) and st.dAnchor or nil
                VB.prev = vbSet(vbPos(st.dest, dA), st.dest.F, st.dest.U, st.dest.hand) or cam
                VB.prev.t = now
                return false
            elseif st.oldKind == 'none' then
                -- desde F2 / otra vista sin capa no se aguanta la pose anterior: si la vista sigue siendo F2 (cambio de avion de
                -- DCS), DCS se quedaria con esa posicion. Se espera el aviso sin tocar la camara (puede verse 1-3 fotogramas).
                cam.t = now; VB.prev = cam
                return false
            else
                st.held = true
                local hF, hU = st.orig.F, st.orig.U
                if st.dcsAim then hF, hU = cam.F, cam.U end
                VB.prev = vbSet(vbPos(st.orig, attached(st.oldKind) and st.oAnchor or nil), hF, hU, st.orig.hand) or VB.prev
                return true
            end
        end
        local u = (now - st.t0) / (st.dur or vt.duration)
        if u >= 1 then vbFinish(st, now); return true end
        local e = u * u * (3 - 2 * u)
        local pa, pb = vbPos(st.orig, st.oA), vbPos(st.dest, st.dA)
        local p = add3(scale(pa, 1 - e), scale(pb, e))
        local F, U
        if st.dcsAim then F, U = cam.F, cam.U
        elseif st.look then
            -- mirando al avion / grupo de partida: la mirada entra en el primer cuarto del viaje y se mantiene hasta el final
            local T = vbLookPoint(st.look, st.oA)
            local Fl = T and unit(sub(T, p))
            local Ul = Fl and math.abs(Fl.y) < 0.995 and unit(sub({ x = 0, y = 1, z = 0 }, scale(Fl, Fl.y))) or nil
            if Fl and Ul then
                local x = math.max(0, math.min(1, u / 0.25))
                F, U = vbAxes(vbSlerp(st.qa, vbQuat(Fl, Ul), x * x * (3 - 2 * x)))
                st.lookF, st.lookU = F, U
            else F, U = vbAxes(vbSlerp(st.qa, st.qb, e)) end
        elseif st.lookDest then
            -- mirando al objeto de destino: la mirada entra en el primer cuarto y en el ultimo 20 % gira al encuadre final
            local T = vbObjPos(st.lookDest)
            local Fl = T and unit(sub(T, p))
            local Ul = Fl and math.abs(Fl.y) < 0.995 and unit(sub({ x = 0, y = 1, z = 0 }, scale(Fl, Fl.y))) or nil
            if Fl and Ul then
                local function sm(x) x = math.max(0, math.min(1, x)); return x * x * (3 - 2 * x) end
                local q = vbSlerp(st.qa, vbQuat(Fl, Ul), sm(u / 0.25))
                F, U = vbAxes(vbSlerp(q, st.qb, sm((u - 0.8) / 0.2)))
            else F, U = vbAxes(vbSlerp(st.qa, st.qb, e)) end
        else F, U = vbAxes(vbSlerp(st.qa, st.qb, e)) end
        VB.prev = vbSet(p, F, U, st.dest.hand) or VB.prev
        return true
    end
    local pv = VB.prev
    VB.prev = cam
    -- mapa (F10): ni transicion al entrar ni al salir (la camara del mapa no es una pose desde la que viajar)
    if extLayer == 'none' then cam.map = mapLike(cam) or mapState end
    if not pv or now - (pv.t or now) > 0.5 then cam.t = now; return false end
    cam.t = now
    if cam.map or pv.map then return false end
    if VB.cool and now < VB.cool then return false end    -- recien cancelada porque DCS no acepta la camara: no se vuelve a empezar
    -- un salto propio (marcador, salto de grupo, cambio de avion por comandos) no cuenta
    if BM and (BM.active() or (BM.navActive and BM.navActive()) or (BM.ownRecent and BM.ownRecent(now))) then return false end
    local d = sub(cam.p, pv.p)
    local dist = math.sqrt(dot(d, d))
    local dtp = math.max(0, now - pv.t)
    -- salto = mas de 25 m (mas lo que recorre un avion rapido en ese tiempo, por si el fotograma fue largo) o, a partir de 5 m,
    -- un giro de mas de ~35 grados de un fotograma al siguiente
    local turned = dist > 5 and dot(cam.F, pv.F) < 0.82
    if dist < 25 + 700 * dtp and not turned then return false end
    if extLayer == 'free' then VB.freeCand = { pose = vbCopy(pv), t = now } end   -- por si es el paso a la vista de objeto
    if dist > vt.max_distance then
        vbLog(string.format('transicion de vista: salto de %.0f m (mas que max_distance = %g m); sin transicion', dist, vt.max_distance))
        return false
    end
    -- salto: se guardan las dos poses (y el avion de cada una) y se espera / mira el aviso del cambio de vista
    st = { orig = pv, dest = cam, tj = now, dist = dist, oldKind = extLayer, qa = vbQuat(pv.F, pv.U), qb = vbQuat(cam.F, cam.U) }
    st.oAnchor = vbNearest(pv.p, 3000, true)
    st.dAnchor = vbNearest(cam.p, 3000, true)
    do
        local ac = vbNearest(cam.p, 500)
        st.dCockpit = ac ~= nil and ac.d <= cfg.external_min_distance
    end
    if now - VB.layerT <= 0.3 then
        st.oldKind, st.newKind = VB.layerOld, VB.layerNew                   -- el aviso llego antes que el salto
    end
    VB.st = st
    st.phase = 'wait'
    if st.newKind then
        if not vbBegin(st, now) then VB.st = nil; return false end
    end
    -- primer fotograma: se vuelve a la pose anterior (salvo desde F2 / vista sin capa: ver la fase 'wait')
    if st.oldKind == 'none' then cam.t = now; VB.prev = cam; return false end
    st.held = true
    VB.prev = vbSet(vbPos(pv, attached(st.oldKind) and st.oAnchor or nil), pv.F, pv.U, pv.hand) or VB.prev
    return true
end

local function step()
    local now = os.clock()
    local dt = lastStep and (now - lastStep) or 0
    lastStep = now
    if dt <= 0 then return 'ok' end
    if dt > MAXDT then dt = MAXDT end

    extPoll(now)
    if VB.st then                                  -- transicion entre vistas en curso: no se toca la camara
        shakeW, shakeP, shakeRef, shakeClean, shakeHold, lastApplied = 0, nil, nil, nil, true, nil
        if BM and BM.setShakeOffset then BM.setShakeOffset(nil) end
        return 'ok'
    end
    local active = (now - lastSet) <= cfg.watchdog
    if extMode == 1 and not extState and (active or levelW > 0) then
        -- vista externa terminada (cabina): parada en seco, sin acabar suavizados
        for _, k in ipairs(KEYS) do cur[k] = 0 end
        levelW, lastApplied, active = 0, nil, false
    end
    if active and extMode == 1 and not extState then active = false end      -- modo vista externa (F2...) pero la camara esta en cabina
    local a = 1
    if cfg.smoothing > 0 then a = 1 - math.exp(-dt / cfg.smoothing) end

    local moving = false
    local bmHold = BM and BM.active()          -- un marcador mueve la camara: sin velocidad residual que pelee con el
    for _, k in ipairs(KEYS) do
        local t = active and target[k] or 0
        if bmHold then t = 0; cur[k] = 0 end
        local v = cur[k] + (t - cur[k]) * a
        if t == 0 and math.abs(v) < 0.0005 then v = 0 end
        cur[k] = v
        if v ~= 0 then moving = true end
    end
    -- Nivelado suavizado: levelW sube hacia 1 mientras se pide (aceleracion progresiva) y
    -- baja hacia 0 al soltar (frenada progresiva); levelLast recuerda que ejes se nivelaban.
    -- Mientras un marcador mueve la camara el nivelado se suspende (si no, pelea con la transicion);
    -- al terminar vuelve a subir de forma suave.
    local bmBusy = BM and BM.active()
    if bmBusy then levelW, lastApplied = 0, nil end
    local onMap = mapState and extLayer == 'none'      -- mapa F10: solo ejes y zoom
    local lvlWant = active and levelCode ~= 0 and not bmBusy and not onMap
    if lvlWant then levelLast = levelCode end
    local ls = cfg.level.smoothing
    local aL = ls > 0 and (1 - math.exp(-dt / ls)) or 1
    levelW = levelW + ((lvlWant and 1 or 0) - levelW) * aL
    if not lvlWant and levelW < 0.002 then levelW = 0 end
    local leveling = levelW > 0
    local tracking = trackOn and active and BM ~= nil and not bmBusy and not onMap
    if not trackOn and tgtLive then                 -- sin seguimiento: el control remoto deja de mostrar el objetivo
        tgtLive = false
        local f = S.hookFile('tgt')
        if f then f:write('-\n'); f:close() end
    end
    local sk = cfg.shake
    -- mientras se cambia de avion o de grupo (transicion o navegacion por comandos de DCS) la camara en mano se corta de golpe
    -- y no se toca la camara en absoluto (la coloca la transicion o DCS); al terminar vuelve de golpe
    local changing = BM and (BM.active() or (BM.navActive and BM.navActive()))
    if changing then
        shakeW, shakeP, shakeRef, shakeClean, shakeHold = 0, nil, nil, nil, true
        if BM.setShakeOffset then BM.setShakeOffset(nil) end
    else
        local shWant = (shakeOn and active and not onMap) and 1 or 0
        if shakeHold then shakeHold = false; if shWant == 1 then shakeW = 1 end end
        if sk.ramp > 0 then shakeW = shakeW + (shWant - shakeW) * (1 - math.exp(-dt / sk.ramp)) else shakeW = shWant end
        if shWant == 0 and shakeW < 0.002 then shakeW = 0 end
    end
    local shaking = shakeW > 0 or shakeP ~= nil
    local acted = moving or shaking             -- si nada cambia no hace falta reescribir la camara
    if not moving and not leveling and not tracking and not shaking then lastApplied = nil; return 'ok' end

    if type(LoGetCameraPosition) ~= 'function' or type(LoSetCameraPosition) ~= 'function' then
        return 'err:sin_API_de_camara'
    end
    local cam = LoGetCameraPosition()
    if type(cam) ~= 'table' or type(cam.p) ~= 'table' or type(cam.x) ~= 'table'
       or type(cam.y) ~= 'table' or type(cam.z) ~= 'table' then
        return 'err:camara_invalida'
    end
    if not (finiteVec(cam.p) and finiteVec(cam.x) and finiteVec(cam.y) and finiteVec(cam.z)) then
        return 'err:camara_no_finita'                  -- nunca se reescribe una camara con NaN/inf
    end

    -- Diagnostico: si DCS recoloca la camara por su cuenta (p. ej. en cabina o en
    -- vistas externas ligadas a un objeto), la posicion leida no coincide con la
    -- que fijamos en el paso anterior.
    local dcsJump = 25 + 700 * dt
    local dcsJumped = false
    if lastApplied then
        nSteps = nSteps + 1
        local dx, dy, dz = cam.p.x - lastApplied.x, cam.p.y - lastApplied.y, cam.p.z - lastApplied.z
        local d = math.sqrt(dx * dx + dy * dy + dz * dz)
        if d > 2 then
            nOver = nOver + 1
            if nOverLogged < 8 then
                nOverLogged = nOverLogged + 1
                log(string.format('AVISO: DCS movio la camara por su cuenta %.1f m desde nuestra ultima orden (%d de %d pasos)', d, nOver, nSteps))
            end
        end
        dcsJumped = d > dcsJump
    elseif dcsHold and dcsHoldP and now < dcsHold then
        local d = sub(cam.p, dcsHoldP)
        dcsJumped = math.sqrt(dot(d, d)) > dcsJump
    end
    if extLayer == 'none' then
        if dcsJumped then
            if not dcsHold and dcsHoldLogs < 20 then
                dcsHoldLogs = dcsHoldLogs + 1
                log(string.format('vista externa%s: DCS mueve la camara por su cuenta; el mod espera a que termine', mapState and ' (mapa F10)' or ''))
            end
            dcsHold = now + 0.5
        end
        if dcsHold then
            dcsHoldP = { x = cam.p.x, y = cam.p.y, z = cam.p.z }
            if now < dcsHold then
                for _, k in ipairs(KEYS) do cur[k] = 0 end
                lastApplied = nil
                return 'ok'
            end
            dcsHold, dcsHoldP = nil, nil
        end
    else
        dcsHold, dcsHoldP = nil, nil
    end

    local F = unit(cam.x)
    local U = F and unit(sub(cam.y, scale(F, dot(F, cam.y))))
    if not F or not U then return 'err:base_degenerada' end
    if BM and BM.takeWrote and BM.takeWrote() then shakeP = nil end      -- un marcador / salto de grupo ya coloco la camara limpia
    if shakeP and shakeRef and shakeClean then
        -- si la camara sigue donde la dejamos (mas o menos 25 cm / 0.06 grados: DCS guarda la posicion con poca precision),
        -- se recupera la posicion limpia guardada (exacta, sin acumular errores); si DCS la movio, el vaiven ya no esta
        local d = sub(cam.p, shakeRef.p)
        if dot(d, d) <= 0.0625 and dot(F, shakeRef.F) >= 0.9999995 then
            cam.p, F, U = { x = shakeClean.p.x, y = shakeClean.p.y, z = shakeClean.p.z }, shakeClean.F, shakeClean.U
        end
    end
    shakeP, shakeRef, shakeClean = nil, nil, nil
    if BM and BM.setShakeOffset then BM.setShakeOffset(nil) end
    local Rr = cross(F, U)
    local hand = (dot(cam.z, Rr) >= 0) and 1 or -1

    if firstCam then
        firstCam = false
        log(string.format('primera camara: p=(%.1f, %.1f, %.1f) adelante=(%.2f, %.2f, %.2f) arriba=(%.2f, %.2f, %.2f) lado_z_vs_derecha=%d',
            cam.p.x, cam.p.y, cam.p.z, F.x, F.y, F.z, U.x, U.y, U.z, hand))
    end

    -- Traslacion relativa a la camara
    local mv = cfg.speed.move * moveMul * dt
    local p = cam.p
    cam.p = {
        x = p.x + (F.x * cur.fwd + U.x * cur.up + Rr.x * cur.right) * mv,
        y = p.y + (F.y * cur.fwd + U.y * cur.up + Rr.y * cur.right) * mv,
        z = p.z + (F.z * cur.fwd + U.z * cur.up + Rr.z * cur.right) * mv,
    }

    -- Giros (alrededor de los ejes de la propia camara)
    local tn = cfg.speed.turn * turnMul * dt * math.pi / 180
    local aRoll, aTilt, aPan = cur.roll * tn, cur.tilt * tn, -cur.pan * tn
    if tracking then
        -- pan / tilt desplazan el encuadre respecto al objetivo (con retorno suave al soltar); no giran la camara directamente
        local tk = cfg.track
        if tk.offset_frame > 0 then
            -- encuadre relativo a la imagen: el desplazamiento es una fraccion del medio encuadre (offset_frame %), igual con
            -- cualquier zoom. A fondo de eje recorre todo el margen en ~60 / velocidad de giro segundos (50 grados/s -> 1,2 s).
            local hf = math.rad(math.max(0.05, math.min(170, curFov or 60)) / 2)
            local vf = math.atan(math.tan(hf) * 9 / 16)                -- vertical, suponiendo 16:9
            local lim = tk.offset_frame / 100
            local rt = cfg.speed.turn * turnMul / 60 * dt
            offFP = math.max(-1, math.min(1, offFP + (-cur.pan) * rt))
            offFT = math.max(-1, math.min(1, offFT + cur.tilt * rt))
            if tk.offset_return > 0 then
                local dec = math.exp(-dt / tk.offset_return)
                if math.abs(cur.pan) < 0.01 then offFP = offFP * dec end
                if math.abs(cur.tilt) < 0.01 then offFT = offFT * dec end
            end
            if math.abs(offFP) < 1e-5 then offFP = 0 end
            if math.abs(offFT) < 1e-5 then offFT = 0 end
            offPan = math.atan(offFP * lim * math.tan(hf))
            offTilt = math.atan(offFT * lim * math.tan(vf))
        else
        local mx = tk.offset_max * math.pi / 180
        offPan = offPan + (-cur.pan) * tn
        offTilt = offTilt + cur.tilt * tn
        if tk.offset_return > 0 then
            local dec = math.exp(-dt / tk.offset_return)
            if math.abs(cur.pan) < 0.01 then offPan = offPan * dec end
            if math.abs(cur.tilt) < 0.01 then offTilt = offTilt * dec end
        end
        if offPan > mx then offPan = mx elseif offPan < -mx then offPan = -mx end
        if offTilt > mx then offTilt = mx elseif offTilt < -mx then offTilt = -mx end
        end
        if math.abs(offPan) < 1e-6 then offPan = 0 end
        if math.abs(offTilt) < 1e-6 then offTilt = 0 end
        BM.setTrackOffset(offPan, offTilt)
        aTilt, aPan = 0, 0
    end
    if aRoll ~= 0 then
        U = rot(U, F, aRoll)                      -- alabeo a la derecha: arriba se inclina a la derecha
    end
    if aTilt ~= 0 then
        local R2 = cross(F, U)
        F = rot(F, R2, aTilt)                     -- cabeceo positivo: mirar hacia arriba
        U = rot(U, R2, aTilt)
    end
    if aPan ~= 0 then
        F = rot(F, U, aPan)                       -- giro positivo: mirar hacia la derecha
    end

    -- Seguimiento de objetivo: gira hacia el punto (avion o centro del grupo) con amortiguacion; el alabeo lo corrige el nivelado si esta activo
    if tracking then
        local Tp, _, Vt = BM.trackPoint(cam.p, now, cfg.track.radius, cfg.track.lead, cfg.track.stabilize)
        -- velocidad de la propia camara (F2 y vista de objeto viajan con el avion; en F11, al moverla con los ejes)
        do
            local lp = trkCam
            if lp and now > lp.t and now - lp.t < 0.2 then
                local d = sub(cam.p, lp.p)
                if dot(d, d) < 2500 then
                    local raw = scale(d, 1 / (now - lp.t))
                    local k = 1 - math.exp(-(now - lp.t) / 0.25)
                    trkCamV = trkCamV and add3(scale(trkCamV, 1 - k), scale(raw, k)) or raw
                else trkCamV = nil end                      -- salto de la camara: se vuelve a medir
            else trkCamV, trkW = nil, nil end               -- el seguimiento no actuaba (transicion, otra vista): giro propio de cero
            local sd = BM.trackSeed and BM.trackSeed()
            if sd ~= trkSeed then trkSeed, trkW = sd, nil end   -- otro objetivo: el giro propio del anterior no vale
            trkCam = { p = { x = cam.p.x, y = cam.p.y, z = cam.p.z }, t = now }
        end
        if now - tgtT >= 0.5 and BM.trackInfo then
            -- datos del objetivo para el plugin de Touch Portal (el hook los lee y los publica con el estado)
            tgtT = now
            local ti = BM.trackInfo()
            local f = S.hookFile('tgt')
            if f then
                if ti and ti.p and finiteVec(ti.p) then
                    local d = sub(ti.p, cam.p)
                    local agl = -1
                    if type(LoGetAltitude) == 'function' then
                        local okA, g = pcall(LoGetAltitude, ti.p.x, ti.p.z)
                        if okA and tonumber(g) then agl = ti.p.y - tonumber(g) end
                    end
                    local spd = (ti.v and finiteVec(ti.v)) and math.sqrt(dot(ti.v, ti.v)) or -1
                    f:write(string.format('%s\t%s\t%d\t%.0f\t%.0f\t%.0f\t%.1f\n', (tostring(ti.group):gsub('[\t\r\n]', ' ')),
                        (tostring(ti.type):gsub('[\t\r\n]', ' ')), ti.n, math.sqrt(dot(d, d)), ti.p.y, agl, spd))
                else f:write('-\n') end
                f:close()
                tgtLive = true
            end
        end
        if Tp and azOn and now - azT >= 0.1 then
            azT, azSeq = now, azSeq + 1
            local dd = sub(Tp, cam.p)
            -- FOV horizontal minimo para que todo el grupo quepa en el autozoom.fit % central de la imagen (-1 = sin limite).
            -- Se mide con la direccion actual de la camara: incluye el desplazamiento de encuadre (pan / tilt).
            local need = -1
            local fit = cfg.autozoom.fit / 100
            if fit > 0.05 and BM.trackMembers then
                local mem = BM.trackMembers()
                if mem and #mem > 0 then
                    local Rc = cross(F, U)
                    local th, tv = 0, 0                                       -- tangentes maximas (horizontal / vertical)
                    for _, mp in ipairs(mem) do
                        local r = sub(mp, cam.p)
                        local z = dot(r, F)
                        local dist = math.sqrt(dot(r, r))
                        -- a mas de ~80 grados del eje (o detras: la camara entre los aviones) no se puede encuadrar: no cuenta
                        if z > dist * 0.17 then
                            local pad = AZ_PAD / z                                -- tamano del propio avion
                            th = math.max(th, math.abs(dot(r, Rc)) / z + pad)
                            tv = math.max(tv, math.abs(dot(r, U)) / z + pad)
                        end
                    end
                    local t = math.max(th, tv * S.ASPECT) / fit                  -- tan(FOV/2) necesaria
                    if t > 0 then need = math.deg(2 * math.atan(t)) end
                end
            end
            local f = S.hookFile('az')
            if f then f:write(string.format('%d %s %.2f %.3f\n', azSeq, tostring(BM.trackSeed and BM.trackSeed() or '-'), math.sqrt(dot(dd, dd)), need)); f:close() end
        end
        if Tp then
            -- Compensacion del retraso: la camara gira por si sola con la velocidad angular con que el objetivo se mueve visto
            -- desde ella (w = r x v / r^2). Asi la amortiguacion (smoothing) solo corrige lo que falta y la camara no se queda
            -- detras del avion aunque el suavizado sea alto. compensate = 0..100 % (0 = como antes: va detras).
            local comp = cfg.track.compensate / 100
            if not (Vt and finiteVec(Vt)) then trkW = nil end
            if comp > 0 and Vt and finiteVec(Vt) then
                local r = sub(Tp, cam.p)
                local rr = dot(r, r)
                if rr > 1 then
                    local w = scale(cross(r, trkCamV and sub(Vt, trkCamV) or Vt), 1 / rr)
                    -- la velocidad angular tambien se filtra (la velocidad estimada del objetivo trae ruido de red): sin esto el
                    -- giro propio temblaria. Constante de tiempo: 1/4 de smoothing (minimo 0.15 s).
                    local tw = math.max(0.15, cfg.track.smoothing * 0.25)
                    if trkW then local kw = 1 - math.exp(-dt / tw); w = add3(scale(trkW, 1 - kw), scale(w, kw)) end
                    trkW = w
                    local wm = math.sqrt(dot(w, w))
                    if wm > 1e-6 then
                        local a = math.min(wm, 3) * dt * comp                   -- como mucho ~170 grados/s
                        local ax = scale(w, 1 / wm)
                        F = rot(F, ax, a); U = rot(U, ax, a); acted = true
                    end
                end
            end
            local Fd = unit(sub(Tp, cam.p))
            if Fd then
                Fd = BM.aimDir(Fd, U, offPan, offTilt)
                local c = dot(F, Fd)
                if c > 1 then c = 1 elseif c < -1 then c = -1 end
                local ang = math.acos(c)
                if ang > 1e-5 then
                    local ts = cfg.track.smoothing
                    local st = ts > 0 and ang * (1 - math.exp(-dt / ts)) or ang
                    local mx = cfg.track.rate * dt * math.pi / 180
                    if st > mx then st = mx end
                    local ax = unit(cross(F, Fd))
                    if ax and st > 0 then F = rot(F, ax, st); U = rot(U, ax, st); acted = true end
                end
            end
        end
    end

    -- Nivelado con el horizonte (el mundo tiene 'arriba' = +y).
    -- Paso maximo = velocidad * levelW (arranque suave); ademas, cerca del objetivo el paso
    -- se limita a una fraccion del error que falta (frenada exponencial, sin rebasar).
    if leveling then
        local maxA = cfg.level.rate * levelW * dt * math.pi / 180
        local kb = ls > 0 and (1 - math.exp(-dt / ls)) or 1
        local function stepTo(err)                       -- angulo a girar para reducir 'err' (rad)
            if math.abs(err) < 1e-9 then return 0 end
            local lim = math.min(maxA, math.abs(err) * kb)
            if math.abs(err) < 0.00002 then return err end
            if err > lim then return lim elseif err < -lim then return -lim end
            return err
        end
        if levelLast % 2 == 1 and not tracking and math.abs(F.y) < 0.9999 then          -- cabeceo a 0
            local R2 = cross(F, U)
            local e = math.asin(math.max(-1, math.min(1, F.y)))
            local d = stepTo(-e)
            if d ~= 0 then acted = true end
            F = rot(F, R2, d)
            U = rot(U, R2, d)
        end
        if levelLast >= 2 then                                           -- alabeo a 0
            local F1 = unit(F)
            if F1 and math.abs(F1.y) < 0.9999 then
                local Ut = unit(sub({ x = 0, y = 1, z = 0 }, scale(F1, F1.y)))
                local U1 = unit(sub(U, scale(F1, dot(F1, U))))
                if Ut and U1 then
                    local phi = math.atan2(dot(cross(U1, Ut), F1), dot(U1, Ut))
                    local d = stepTo(phi)
                    if d ~= 0 then acted = true end
                    U = rot(U1, F1, d)
                end
            end
        end
    end

    if shaking and shakeW > 0 then
        -- camara en mano: suma de senos de frecuencias no multiplas (movimiento organico, sin repetirse)
        local w = 2 * math.pi * sk.frequency
        local function nz(a, b, c) return (0.6 * math.sin(w * now + a) + 0.3 * math.sin(w * 2.31 * now + b) + 0.4 * math.sin(w * 0.53 * now + c)) / 1.3 end
        local A = math.rad(sk.amplitude) * shakeW
        local P = sk.position * shakeW
        local sp = { y = A * nz(0.0, 1.7, 4.1), t = A * nz(2.3, 0.4, 5.2), r = 0.5 * A * nz(4.4, 3.1, 0.9) }
        F = unit(F); U = F and unit(sub(U, scale(F, dot(F, U))))
        if F and U then
            shakeClean = { p = { x = cam.p.x, y = cam.p.y, z = cam.p.z }, F = F, U = U }
            local R0 = cross(F, U)
            local off = add3(add3(scale(R0, P * nz(1.1, 2.9, 0.2)), scale(U, P * nz(3.6, 0.8, 2.2))), scale(F, 0.5 * P * nz(5.0, 1.3, 3.3)))
            F = rot(F, R0, sp.t); U = rot(U, R0, sp.t); F = rot(F, U, sp.y); U = rot(U, F, sp.r)
            cam.p = { x = cam.p.x + off.x, y = cam.p.y + off.y, z = cam.p.z + off.z }
            sp.p = off
            shakeP = sp
            if BM and BM.setShakeOffset then BM.setShakeOffset(off) end
        end
    end
    if not acted then                           -- nivelado ya en el horizonte y sin movimiento: no se toca
        lastApplied = { x = cam.p.x, y = cam.p.y, z = cam.p.z }
        return 'ok'
    end
    F = unit(F)
    U = F and unit(sub(U, scale(F, dot(F, U))))
    if not F or not U then return 'err:base_degenerada' end
    Rr = cross(F, U)
    cam.x, cam.y, cam.z = F, U, scale(Rr, hand)
    if not (finiteVec(cam.p) and finiteVec(F) and finiteVec(U) and finiteVec(cam.z)) then
        for _, k in ipairs(KEYS) do target[k] = 0; cur[k] = 0 end
        levelW, levelLast, lastApplied = 0, 0, nil
        return 'err:resultado_no_finito'
    end
    LoSetCameraPosition(cam)
    shakeRef = shakeP and { p = { x = cam.p.x, y = cam.p.y, z = cam.p.z }, F = F } or nil
    lastApplied = { x = cam.p.x, y = cam.p.y, z = cam.p.z }

    if now - lastMoveLog >= 2 then
        lastMoveLog = now
        log(string.format('mueve: p=(%.1f, %.1f, %.1f) adelante=(%.2f, %.2f, %.2f) arriba=(%.2f, %.2f, %.2f) vel[fwd %.2f right %.2f up %.2f | pan %.2f tilt %.2f roll %.2f]',
            cam.p.x, cam.p.y, cam.p.z, F.x, F.y, F.z, U.x, U.y, U.z,
            cur.fwd, cur.right, cur.up, cur.pan, cur.tilt, cur.roll))
    end
    return 'ok'
end

---------------------------------------------------------------------------
-- API para el hook: net.dostring_in('export', 'return Camera6DOF_Set(...)')
-- Valores ya procesados (zona muerta y curva), de -1 a 1.
---------------------------------------------------------------------------
function Camera6DOF_Set(fwd, up, right, pan, tilt, roll, mode, mmul, tmul, level, track, ext, fov)
    if not cfg.enabled then return 'ok' end
    local function n(v, d, lo, hi)
        v = tonumber(v); if not finite(v) then return d end
        if lo and v < lo then return lo elseif hi and v > hi then return hi end
        return v
    end
    target.fwd   = n(fwd, 0, -2, 2)
    target.up    = n(up, 0, -2, 2)
    target.right = n(right, 0, -2, 2)
    target.pan   = n(pan, 0, -2, 2)
    target.tilt  = n(tilt, 0, -2, 2)
    target.roll  = n(roll, 0, -2, 2)
    moveMul  = n(mmul, 1, 0, 100)
    turnMul  = n(tmul, 1, 0, 100)
    if mode == 'direct' or mode == 'export_frame' then curMode = mode end
    levelCode = n(level, 0, -1, 3)
    extMode = n(ext, 0, 0, 1)
    do local fv = tonumber(fov); if fv and finite(fv) and fv > 0 and fv < 180 then curFov = fv end end
    do
        local flags = math.floor(n(track, 0, 0, 15))
        local want = flags % 2 == 1
        azOn = math.floor(flags / 2) % 2 == 1
        shakeOn = math.floor(flags / 4) % 2 == 1
        if BM and BM.setSticky then pcall(BM.setSticky, math.floor(flags / 8) % 2 == 1) end
        if trackOn and not want and BM then pcall(BM.trackReset) end
        if not want then offPan, offTilt, offFP, offFT = 0, 0, 0, 0 end
        trackOn = want
        if BM then pcall(BM.setTrack, want, cfg.track.radius, cfg.track.lead, cfg.track.stabilize) end
    end
    if levelCode < 0 then
        -- parada en seco (el hook sale de la camara libre): sin acabar los suavizados
        for _, k in ipairs(KEYS) do target[k] = 0; cur[k] = 0 end
        levelCode, levelW, levelLast, lastApplied = 0, 0, 0, nil
        trackOn, azOn, shakeOn, shakeW, shakeP, shakeRef, shakeClean = false, false, false, 0, nil, nil, nil
        if BM and BM.setShakeOffset then pcall(BM.setShakeOffset, nil) end
        offPan, offTilt, offFP, offFT = 0, 0, 0, 0
        if BM then pcall(BM.trackReset); pcall(BM.setTrack, false) end
        moveMul, turnMul = 1, 1
        return 'ok'
    end
    lastSet = os.clock()
    if BM and BM.active() then
        for _, k in ipairs(KEYS) do if math.abs(target[k]) > 0.001 then BM.cancel(); break end end
    end
    if mode == 'direct' then
        local ok, res = pcall(step)
        if not ok then
            noteError('step: ' .. tostring(res))
            return 'err:' .. tostring(res)
        end
        if type(res) == 'string' and res:sub(1, 3) == 'err' then
            noteError(res)
            return res
        end
        -- en modo direct solo hay pasos cuando llegan ordenes: sin ordenes de movimiento no
        -- debe quedar velocidad residual para el siguiente movimiento
        local idle = true
        for _, k in ipairs(KEYS) do if target[k] ~= 0 then idle = false end end
        if idle then for _, k in ipairs(KEYS) do cur[k] = 0 end end
    end
    return 'ok'
end

-- El hook lo llama al iniciar cada mision: relee Config\Camera6DOF.lua tambien aqui
function Camera6DOF_Reload()
    cfg = S.load()
    if BM then pcall(BM.reset) end
    VB.st, VB.prev = nil, nil
    if BM and BM.setTrackParams then pcall(BM.setTrackParams, cfg.track.approach, cfg.track.switch_margin / 100, cfg.track.hop_hold) end
    pcall(openLink)
    log(string.format('configuracion recargada (velocidad=%g m/s y %g grad/s)%s', cfg.speed.move, cfg.speed.turn,
        S.lastError and ('  AVISO: ' .. S.lastError) or ''))
    return 'ok'
end

---------------------------------------------------------------------------
-- Comandos de DCS (zoom): net.dostring_in('export', 'return Camera6DOF_Cmd(codigo[, valor])')
-- Sin valor = comando discreto (como una tecla); con valor = comando analogico.
---------------------------------------------------------------------------
local cmdCount = 0
function Camera6DOF_Cmd(code, value)
    if not cfg.enabled then return 'ok' end
    code = tonumber(code)
    if not code then return 'err:codigo_invalido' end
    if type(LoSetCommand) ~= 'function' then return 'err:sin_LoSetCommand' end
    value = tonumber(value)
    local ok, e = pcall(function()
        if value ~= nil then LoSetCommand(code, value) else LoSetCommand(code) end
    end)
    cmdCount = cmdCount + 1
    if cmdCount <= 40 then
        log(string.format('comando %d%s -> %s', code, value and string.format(' valor %.3f', value) or '',
            ok and 'ok' or tostring(e)))
    end
    if not ok then
        noteError('LoSetCommand: ' .. tostring(e))
        return 'err:' .. tostring(e)
    end
    return 'ok'
end

---------------------------------------------------------------------------
-- Marcadores de camara: net.dostring_in('export', 'return Camera6DOF_BM(accion, tipo, mapa, fov, duracion)')
--   accion = save | next | prev | delete | enter ; tipo = free | object ; code = comando nativo 'siguiente marcador'
---------------------------------------------------------------------------
function Camera6DOF_BM(action, kind, map, fov, duration, code, gap, code2, maxn, after)
    if not cfg.enabled or not BM then return 'ok' end
    if action == 'gotoview' then
        -- ir a marcador N desde F2 o Ctrl der.+F2: el marcador es el destino de la transicion hacia F11 (mismas reglas que la
        -- vuelta a la F11 de antes: mirando al avion de partida, FOV suave, seguimiento al llegar). El hook pulsa F11 despues.
        local okT, pose, bfov = pcall(BM.freeTarget, map, code2)
        if okT and pose then
            VB.freeBack = { p = pose.p, F = pose.F, U = pose.U, hand = 1 }
            VB.freeGoto = { fov = bfov, args = { 'goto', 'free', map, fov, duration, code, gap, code2 }, t = os.clock() }
            log(string.format('transicion de vista: ir al marcador %s al entrar en F11', tostring(code2)))
        end
        return 'ok'
    end
    if action == 'goto_pending' then
        -- ir a marcador N desde otra vista: la entrada en F11 que viene no lleva transicion de vista (el marcador manda)
        VB.skipUntil = os.clock() + 3
        return 'ok'
    end
    if action == 'goto' then VB.st, VB.retPending, VB.restore = nil, nil, nil end
    if action == 'enter' then
        local k = (kind == 'free' or kind == 'object') and kind or 'none'
        if k ~= 'none' then extMode = 0 end
        if k ~= extLayer then
            pcall(vbLayer, extLayer, k)
            if BM.setView then pcall(BM.setView, k == 'none' and 'ext' or k) end
            extLayer = k
            if k == 'none' and extState then            -- al salir de F11 / vista de objeto: se vuelve a medir desde cero
                extState, extT = false, -1e9
                local f = S.hookFile('ext')
                if f then f:write('0\n'); f:close() end
            end
        end
    end
    local ok, res = pcall(BM.command, action, kind, map, fov, duration, code, gap, code2, maxn, after)
    if not ok then
        noteError('marcadores: ' .. tostring(res))
        return 'err:' .. tostring(res)
    end
    return 'ok'
end

---------------------------------------------------------------------------
-- Ordenes del hook por el canal (link.lua): 'call <sesion> <n>\t<llamada>'. Solo se ejecutan las de numero nuevo de cada sesion
-- del hook y solo si son llamadas exactas a Camera6DOF_Set/Cmd/BM/Reload. Si la llamada no devuelve 'ok', se le contesta
-- 'res <n>\t<resultado>' para que lo anote.
---------------------------------------------------------------------------
-- Las ordenes NO se pasan a loadstring: se analizan con un tokenizador estricto (solo numeros y cadenas simples entre
-- comillas) y se llama a la funcion directamente. Asi no cabe ninguna otra sintaxis aunque otro proceso escriba en el puerto.
local ENV = (getfenv and getfenv(1)) or _G      -- entorno donde se definen las funciones Camera6DOF_*
local BRIDGE_FN = { Camera6DOF_Set = true, Camera6DOF_Cmd = true, Camera6DOF_BM = true }
local function parseCall(src)
    if src:find('^return Camera6DOF_Reload and Camera6DOF_Reload%(%) or "[%w _]*"$')
        or src == 'return Camera6DOF_Reload and Camera6DOF_Reload()' then
        return 'Camera6DOF_Reload', {}
    end
    local name, body = src:match('^return (Camera6DOF_%a+)%((.*)%)$')
    if not name or not BRIDGE_FN[name] or #body > 400 then return nil end
    local args, pos = {}, 1
    if body == '' then return name, args end
    while true do
        local tok
        local str, e = body:match('^"([%w%.,%+%-_ ]*)"()', pos)
        if str then
            args[#args + 1] = str; pos = e
        else
            local num; num, e = body:match('^([%+%-]?%d+%.?%d*[eE]?[%+%-]?%d*)()', pos)
            if not num then num, e = body:match('^([%+%-]?%.%d+)()', pos) end
            local v = num and tonumber(num)
            if not v or v ~= v or v == math.huge or v == -math.huge then return nil end
            args[#args + 1] = v; pos = e
        end
        if #args > 16 then return nil end
        if pos == #body + 1 then return name, args end
        if body:sub(pos, pos) ~= ',' then return nil end
        pos = pos + 1
    end
end
local callSess, callLast, callRuns, callBad = nil, 0, 0, 0
local function onCall(data)
    local sess, n, src = data:match('^(%S+) (%d+)\t([^\r\n]+)$')
    n = tonumber(n)
    if not n then callBad = callBad + 1; return end
    if sess ~= callSess then callSess, callLast = sess, 0 end          -- hook nuevo (DCS reiniciado): se empieza de cero
    if n <= callLast then return end                                   -- repetida o atrasada
    callLast = n
    local name, args = parseCall(src)
    local fn = name and ENV[name]
    if not fn then
        callBad = callBad + 1
        noteError('canal: orden rechazada: ' .. src:sub(1, 60))
        return
    end
    local ok, res
    if name == 'Camera6DOF_Reload' then ok, res = pcall(fn) else ok, res = pcall(fn, unpack(args)) end
    callRuns = callRuns + 1
    if callRuns == 1 then log('canal: primera orden del hook recibida') end
    if not ok then res = 'err:' .. tostring(res); noteError('canal: ' .. tostring(res)) end
    if res ~= 'ok' then hookSend('res', n .. '\t' .. tostring(res):gsub('[\r\n]', ' ')) end
end
local aliveT = -1e9
local function linkTick(now)
    if not LINK or not LINK:isOpen() then
        if now >= (_G.__Camera6DOF_linkRetry or 0) then _G.__Camera6DOF_linkRetry = now + 5; pcall(openLink) end
        if not LINK or not LINK:isOpen() then return end
    end
    LINK:poll(function(kind, data)
        if kind == 'call' then onCall(data)
        elseif kind == 'hi' then LINK:send('hello', linkSess .. ' ' .. S.VERSION) end   -- el hook pregunta si hay Export
    end)
    if now - aliveT >= 1 then aliveT = now; LINK:send('alive', linkSess) end
end
pcall(openLink)

---------------------------------------------------------------------------
-- Encadenado con otras funciones LuaExport* (SRS, Tacview, DCS-BIOS...)
---------------------------------------------------------------------------
local prevAfter = LuaExportAfterNextFrame
local prevStop  = LuaExportStop

-- Para el control remoto: la aeronave o el grupo que se ve y a cual irian "avion siguiente / anterior" (nombres del editor
-- de misiones). F11 = grupos cercanos (orden del salto de grupo); F2 / Ctrl der.+F2 = objeto mas cercano y grupos Prefijo-N.
-- En cabina u otras vistas se escribe "-".
local function viewWrite(now)
    if now - viewT < 0.5 then return end
    viewT = now
    local mode = (extLayer == 'free' and 'free') or ((extLayer == 'object' or (extLayer == 'none' and extState)) and 'ext') or nil
    local vi = (mode and BM and BM.viewInfo) and BM.viewInfo(mode) or nil
    local f = S.hookFile('view')
    if not f then return end
    if vi then
        local function c(x) return (tostring(x or ''):gsub('[\t\r\n]', ' ')) end
        -- marcadores (F11 y vista de objeto): actual, siguiente y anterior
        local bp = (BM.bmPreview and (extLayer == 'free' or extLayer == 'object')) and BM.bmPreview(extLayer) or nil
        bp = bp or { n = 0, cur = 0, next_i = 0, next = '', prev_i = 0, prev = '' }
        f:write(string.format('%s\t%s\t%s\t%s\t%d\t%s\t%d\t%s\t%d\t%d\t%d\t%d\t%s\t%d\t%s\n', mode, c(vi.group), c(vi.unit), c(vi.type), tonumber(vi.n) or 0,
            c(vi.next), tonumber(vi.next_n) or 0, c(vi.prev), tonumber(vi.prev_n) or 0,
            tonumber(bp.n) or 0, tonumber(bp.cur) or 0, tonumber(bp.next_i) or 0, c(bp.next), tonumber(bp.prev_i) or 0, c(bp.prev)))
    else
        f:write('-\n')
    end
    f:close()
end

function LuaExportAfterNextFrame()
    if BM and BM.newFrame then BM.newFrame() end         -- la lista de objetos del mundo se vuelve a pedir en este fotograma
    local okE, errE = pcall(extPoll, os.clock())
    if not okE then noteError('extPoll: ' .. tostring(errE)) end
    local okW, errW = pcall(viewWrite, os.clock())
    if not okW then noteError('datos de vista: ' .. tostring(errW)) end
    local okB, errB = pcall(linkTick, os.clock())
    if not okB then noteError('canal: ' .. tostring(errB)) end
    if BM then
        local okM, errM = pcall(BM.step, os.clock())
        if not okM then noteError('marcadores (paso): ' .. tostring(errM)) end
    end
    if prevAfter then
        local okP, errP = pcall(prevAfter)
        if not okP then noteError('LuaExportAfterNextFrame encadenado: ' .. tostring(errP)) end
    end
    local okV, vb = pcall(vbTick, os.clock())
    if not okV then noteError('transicion de vista: ' .. tostring(vb)); VB.st, vb = nil, false end
    if not vb and (curMode or cfg.apply_mode) ~= 'direct' then
        local ok, res = pcall(step)
        if not ok then
            noteError('step: ' .. tostring(res))
        elseif type(res) == 'string' and res:sub(1, 3) == 'err' then
            noteError(res)
        end
    end
    if not VB.st and cfg.view_transition and cfg.view_transition.duration > 0 then   -- pose con la que queda este fotograma
        local c = vbRead()
        if c then c.t = os.clock(); if extLayer == 'none' then c.map = mapLike(c) or mapState end; VB.prev = c end
    end
end

function LuaExportStop()
    if LINK then pcall(function() LINK:close() end) end
    _G.__Camera6DOF_link = nil
    if prevStop then
        local okP, errP = pcall(prevStop)
        if not okP then noteError('LuaExportStop encadenado: ' .. tostring(errP)) end
    end
    log(string.format('canal: ordenes del hook ejecutadas=%d rechazadas=%d; mensajes enviados=%d recibidos=%d', callRuns, callBad,
        LINK and LINK.sent or 0, LINK and LINK.recv or 0))
    log(string.format('LuaExportStop (pasos con movimiento=%d, camara recolocada por DCS=%d)', nSteps, nOver))
end

log(string.format('export.lua v%s cargado (modo=%s, velocidad=%g m/s y %g grad/s)%s',
    S.VERSION, cfg.apply_mode, cfg.speed.move, cfg.speed.turn,
    S.lastError and ('  AVISO: ' .. S.lastError) or ''))
