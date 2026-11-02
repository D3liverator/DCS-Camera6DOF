-- Camera6DOF - hook_zoom.lua   (entorno GUI de DCS; lo carga Scripts\Hooks\Camera6DOF-hook.lua)
-- Hecho por Deliverator. Se puede redistribuir citando la autoria; no se permite su uso comercial sin contacto previo con el autor.
-- Zoom: campo de vision (DCS.setCurrentFOV), limites de View.lua, cambio de vista y zoom automatico.
-- H = estado comun del hook y sus modulos (ver Camera6DOF-hook.lua).
return function(H)

---------------------------------------------------------------------------
-- Zoom: el eje cambia el campo de vision con DCS.setCurrentFOV (modo 'fov'). Los modos antiguos que emulaban las teclas o el
-- eje de zoom de DCS ('auto', 'keys', 'axis') se quitaron en la v0.6.3.
---------------------------------------------------------------------------
H.Z = { mode = nil, cur = 0, lastT = nil, tried = 0, fail = 0 }

function H.zoomWanted()
    return H.cfg.axes.zoom ~= nil and H.cfg.zoom.mode ~= 'off'
end

function H.fmt(v) return v ~= nil and tostring(v) or '-' end

-- Carga directa de los archivos de perfiles de entrada. Los comandos de zoom de
-- las vistas (incluida la camara libre) no estan en el perfil CameraFree sino en
-- el perfil general de vista (Aircrafts/Default). Input.Data solo tiene perfiles
-- cuando DCS los ha registrado en ese estado, asi que se leen los archivos con la
-- misma funcion que usa DCS (resuelve iCommand* a su codigo numerico).
local DIRECT_DIRS = { './Config/Input/CameraFree/', './Config/Input/Aircrafts/Default/' }
local DIRECT_TYPES = { { 'keyboard', 'Keyboard' }, { 'mouse', 'Mouse' }, { 'joystick', nil },
                       { 'headtracker', nil }, { 'trackir', nil } }
function H.loadCameraFreeDirect(InputData, dirs)
    local keys, axes = {}, {}
    if type(InputData.loadDeviceProfileFromFile) ~= 'function' then
        H.logCmd('carga directa: Input.Data no ofrece loadDeviceProfileFromFile')
        return keys, axes
    end
    for _, dir in ipairs(dirs or DIRECT_DIRS) do
        for _, sub in ipairs(DIRECT_TYPES) do
            local folder = dir .. sub[1] .. '/'
            local ok, res, err = pcall(InputData.loadDeviceProfileFromFile, folder .. 'default.lua', sub[2], folder)
            if not ok then
                H.logCmd(string.format('carga directa %s: error: %s', folder, tostring(res)))
            elseif type(res) ~= 'table' then
                H.logCmd(string.format('carga directa %s: sin archivo (%s)', folder, tostring(err)))
            else
                local nk, na = 0, 0
                for _, c in ipairs(res.keyCommands or {}) do keys[#keys + 1] = c; nk = nk + 1 end
                for _, c in ipairs(res.axisCommands or {}) do axes[#axes + 1] = c; na = na + 1 end
                H.logCmd(string.format('carga directa %s: %d comandos de tecla, %d de eje', folder, nk, na))
            end
        end
    end
    return keys, axes
end

-- Codigos de los comandos de DCS por su nombre simbolico (Input.getEnvTable().Actions); lo usan las vistas (hook_viewcmd.lua)
function H.getActions()
    if not H.Input or type(H.Input.getEnvTable) ~= 'function' then return nil, 'Input.getEnvTable no existe' end
    local ok, env = pcall(H.Input.getEnvTable)
    if not ok then return nil, tostring(env) end
    if type(env) ~= 'table' or type(env.Actions) ~= 'table' then return nil, 'getEnvTable().Actions no es una tabla' end
    return env.Actions
end



function H.discoverZoom(tag)
    H.Z.tried = H.Z.tried + 1
    H.Z.mode = (H.cfg.zoom.mode == 'fov') and 'fov' or nil
    if H.Z.mode then
        H.log(string.format('zoom (%s): modo=fov | FOV %g..%g grados | rate %g/s', tag, H.cfg.zoom.fov_min, H.cfg.zoom.fov_max, H.cfg.zoom.fov_rate))
    end
end

local FZ = { on = false, fov = nil, n = 0, t0 = 0, last = nil, distinct = 0 }
-- Limites de FOV que impone DCS. El motor no baja nunca de 3 grados (S.FOV_MIN) aunque View.lua diga menos; View.lua
-- (ExternalViewAngleMin / ExternalViewAngleMax) puede ademas estrecharlo. El mod los lee de View.lua al empezar cada mision
-- y, ademas, los aprende si ve que DCS recorta lo pedido.
local DZ = { min = H.S.FOV_MIN, max = nil, src = nil, warned = false }
local function viewLuaLimits()
    local paths = { H.lfs.writedir() .. 'Config/View/View.lua' }               -- copia completa en Saved Games (manda sobre la de la instalacion)
    local okD, dir = pcall(H.lfs.currentdir)
    if okD and type(dir) == 'string' then paths[#paths + 1] = dir:gsub('[\\/]$', '') .. '/Config/View/View.lua' end
    for _, p in ipairs(paths) do
        local f = io.open(p, 'rb')
        if f then
            local t = f:read('*a'); f:close()
            local mn = tonumber((t or ''):match('\nExternalViewAngleMin%s*=%s*([%d%.]+)') or (t or ''):match('^ExternalViewAngleMin%s*=%s*([%d%.]+)'))
            local mx = tonumber((t or ''):match('\nExternalViewAngleMax%s*=%s*([%d%.]+)'))
            if mn or mx then return mn, mx, p end
        end
    end
    return nil, nil, nil
end
function H.dzRefresh()
    local vmin
    vmin, DZ.max, DZ.src = viewLuaLimits()
    DZ.min = math.max(vmin or H.S.FOV_MIN, H.S.FOV_MIN)
    DZ.baseMin, DZ.baseMax = DZ.min, DZ.max          -- los de View.lua: se vuelve a ellos al cambiar de vista
    DZ.warned = false
    if vmin then
        H.log(string.format('zoom: View.lua de DCS limita el FOV a %g..%s grados (ExternalViewAngleMin/Max, %s)%s%s', vmin, DZ.max and string.format('%g', DZ.max) or '?', DZ.src,
            (vmin < H.S.FOV_MIN) and string.format('; DCS no baja de %g grados aunque View.lua diga menos', H.S.FOV_MIN) or '',
            (DZ.min > H.cfg.zoom.fov_min + 1e-6) and string.format('; el fov_min del mod (%g) no se alcanzara: baja ExternalViewAngleMin (minimo %g) en el configurador, pestana View.lua, y reinicia DCS', H.cfg.zoom.fov_min, H.S.FOV_MIN) or ''))
    end
end
-- Cambio de vista: al cambiar de vista DCS pone el FOV de la vista nueva y durante un momento no acepta otro, asi que un zoom
-- que cruza el cambio parece "atascado". Se termina el movimiento (el siguiente parte del FOV de la vista nueva), se olvidan
-- los limites aprendidos (vuelven los de View.lua) y durante 1.5 s no se aprende ninguno.
local zoomViewT = -1e9
-- Al pedir una vista por boton o desde Touch Portal (F2, Ctrl der.+F2, F11, avion siguiente...) tampoco se aprende nada durante
-- 1.5 s: DCS pone el FOV de la vista nueva antes de que el hook vea el cambio de capa (la mira cada 0.05 s) y, si el zoom estaba en
-- marcha, ese FOV parecia un limite (el "no deja bajar de 78 grados" del 30-10).
function H.zoomViewRequested(now) zoomViewT = now or DCS.getRealTime() end
-- FOV de las ultimas fracciones de segundo (para saber el de la vista anterior al cambiar de vista: DCS pone el de la nueva al
-- instante) y el de la ultima F11, al que se vuelve con la camara.
H.VF = { before = nil, t = -1e9, freeFov = nil }
-- muestras del FOV en un anillo fijo (se toma una por fotograma; sin crear tablas nuevas)
local VFN = 40
local vfT, vfF, vfI, vfCount = {}, {}, 0, 0
function H.vfSample(now)
    local ok, f = pcall(DCS.getCurrentFOV)
    f = ok and tonumber(f) or nil
    if not f or f <= 0 then return end
    vfI = vfI % VFN + 1
    vfT[vfI], vfF[vfI] = now, f
    if vfCount < VFN then vfCount = vfCount + 1 end
end
local function vfBefore(now)
    -- el FOV de hace 0.1 s (el aviso del cambio de vista llega hasta 0.05 s despues del salto de DCS); si no hay ninguna tan
    -- antigua, la mas antigua que haya
    if vfCount == 0 then return nil end
    local i = vfI
    for _ = 1, vfCount do
        if vfT[i] <= now - 0.1 then return vfF[i] end
        i = (i - 2) % VFN + 1
    end
    return vfF[(vfI - vfCount) % VFN + 1]
end
function H.zoomViewChanged(now, oldLayer)
    zoomViewT = now
    H.VF.before, H.VF.t = vfBefore(now), now
    if oldLayer == 'CameraFree' and H.VF.before then H.VF.freeFov = H.VF.before end
    if FZ.on then
        FZ.on = false
        H.log('zoom fov: movimiento cortado por el cambio de vista; sigue desde el FOV de la vista nueva')
    end
    FZ.last, FZ.prevReal, FZ.stuck = nil, nil, 0
    if DZ.baseMin ~= nil or DZ.baseMax ~= nil then DZ.min, DZ.max = DZ.baseMin, DZ.baseMax end
end
-- limites efectivos del zoom: los del mod, recortados por los de DCS
local function fovLimits()
    local lo, hi = H.cfg.zoom.fov_min, H.cfg.zoom.fov_max
    if DZ.min and DZ.min > lo then lo = DZ.min end
    if DZ.max and DZ.max < hi then hi = DZ.max end
    if hi < lo then hi = lo end
    return lo, hi
end
-- al salir de F11 o terminar la mision: el movimiento de zoom se da por terminado
function H.zoomRelease()
    H.Z.cur = 0
    FZ.on = false
end

-- Zoom por campo de vision. La deflexion del eje (tras el suavizado) cambia
-- ln(FOV) a razon de zoom.fov_rate por segundo: sensacion uniforme a cualquier FOV. El FOV se
-- lee de DCS al empezar cada movimiento (asi respeta cambios hechos por DCS o por marcadores).
local function fovZoomStep(dt, now)
    local zc = H.cfg.zoom
    if H.Z.cur == 0 then
        if FZ.on then
            FZ.on = false
            local okR, real = pcall(DCS.getCurrentFOV)
            real = okR and tonumber(real) or nil
            H.log(string.format('zoom fov: fin del movimiento: %d ajustes en %.2f s (%.1f/s), %d valores distintos, FOV final %.2f (pedido %.2f)',
                FZ.n, now - FZ.t0, FZ.n / math.max(now - FZ.t0, 1e-3), FZ.distinct, real or -1, FZ.fov or -1))
        end
        return
    end
    if not FZ.on then
        local ok, v = pcall(DCS.getCurrentFOV)
        v = ok and tonumber(v) or nil
        if not v or v <= 0 then H.noteResult('zoom fov: getCurrentFOV no devuelve un valor') return end
        FZ.on, FZ.fov, FZ.n, FZ.t0, FZ.last, FZ.distinct, FZ.prevReal, FZ.stuck = true, v, 0, now, nil, 0, nil, 0
        H.fovT = nil                              -- cancela una transicion de marcador en curso
        H.log(string.format('zoom fov: inicio desde FOV %.2f', v))
    end
    if dt <= 0 then return end
    -- lo que DCS aplico de verdad la ultima vez: si recorto lo pedido, ese es su limite (se aprende y se avisa una vez)
    if FZ.last then
        local okR, real = pcall(DCS.getCurrentFOV)
        real = okR and tonumber(real) or nil
        -- solo cuenta si DCS se queda quieto varios pasos seguidos mientras se le pide menos (por si aplica el FOV con un fotograma de retraso)
        local stuckIn = real and real > FZ.last * 1.01 + 0.005 and H.Z.cur > 0 and FZ.prevReal and real >= FZ.prevReal - 1e-4
        local stuckOut = real and real < FZ.last * 0.99 - 0.005 and H.Z.cur < 0 and FZ.prevReal and real <= FZ.prevReal + 1e-4
        FZ.stuck = (stuckIn or stuckOut) and (FZ.stuck or 0) + 1 or 0
        FZ.prevReal = real
        if real and real > 0 and FZ.stuck >= 3 and now - zoomViewT > 1.5 then
            if stuckIn then
                if not DZ.min or real > DZ.min + 1e-3 then DZ.min = real end
                if not DZ.warned then
                    DZ.warned = true
                    if real <= H.S.FOV_MIN + 0.05 then
                        H.log(string.format('zoom: DCS no deja bajar el FOV de %.2f grados (pedido %.2f): es el minimo del motor de DCS', real, FZ.last))
                    else
                        H.log(string.format('zoom: DCS no deja bajar el FOV de %.2f grados (pedido %.2f). Es ExternalViewAngleMin de View.lua: bajalo (minimo %g) en el configurador, pestana View.lua, y reinicia DCS', real, FZ.last, H.S.FOV_MIN))
                        H.overlay(string.format('Camera6DOF: DCS limita el zoom a %.2f grados (View.lua: ExternalViewAngleMin)', real), 4, true)
                    end
                end
                FZ.fov = real
            else
                if not DZ.max or real < DZ.max - 1e-3 then DZ.max = real end
                FZ.fov = real
            end
        end
    end
    local f = FZ.fov * math.exp(-H.Z.cur * zc.fov_rate * dt)      -- eje positivo = acercar (FOV menor)
    local lo, hi = fovLimits()                                   -- sin "recorrido en vacio" por debajo del limite de DCS
    if f < lo then f = lo elseif f > hi then f = hi end
    if f ~= FZ.fov then
        FZ.fov = f
        H.fovSet(f)
        FZ.n = FZ.n + 1
        if FZ.last == nil or math.abs(f - FZ.last) > 1e-9 then FZ.distinct = FZ.distinct + 1 end
        FZ.last = f
    end
end

function H.zoomApply(now, active)
    if not H.Z.mode or not H.zoomWanted() then return end
    local t = (active and H.zoomWanted()) and H.targets.zoom or 0
    local dt = H.Z.lastT and math.min(now - H.Z.lastT, 0.1) or 0
    H.Z.lastT = now
    if dt > 0 then
        local a = 1
        if H.cfg.smoothing > 0 then a = 1 - math.exp(-dt / H.cfg.smoothing) end
        H.Z.cur = H.Z.cur + (t - H.Z.cur) * a
        if t == 0 and math.abs(H.Z.cur) < 0.0005 then H.Z.cur = 0 end
    end
    return fovZoomStep(dt, now)
end

-- Zoom automatico: Export publica por el canal ('az') 'contador objetivo distancia' (10 veces/s) mientras sigue un objetivo;
-- aqui se convierte en FOV: tan(fov/2) = tan(fov0/2) * (d0/d)^k, con k = strength/100 (referencia fov0, d0 al empezar).
H.AZ = { readT = -1e9, seq = nil, seqT = -1e9, seed = nil, d = nil, need = nil, base = nil, fov = nil, want = nil, lastT = nil, lastSet = nil }
function H.azReset() H.AZ.base, H.AZ.fov, H.AZ.want, H.AZ.lastSet, H.AZ.lastT = nil, nil, nil, nil, nil end
function H.azTick(now)
    if H.azFlag ~= 1 then if H.AZ.base then H.azReset() end H.AZ.mode = nil return end
    local mode = (H.azDist and 'd' or '') .. (H.azFit and 'f' or '')
    if mode ~= H.AZ.mode then H.AZ.mode = mode; H.azReset() end           -- se enciende / apaga una parte: nueva referencia
    if now - H.AZ.readT >= 0.1 then
        H.AZ.readT = now
        local t = H.LK.last.az                       -- lo publica Export por el canal ('az')
        if t then
            local q, seed, dist, need = tostring(t or ''):match('^(%S+)%s+(%S+)%s+(%S+)%s*(%S*)')
            dist = tonumber(dist)
            need = tonumber(need)
            H.AZ.need = (need and need > 0) and need or nil
            if q and q ~= H.AZ.seq then                   -- solo cuenta si el contador cambia (un archivo viejo no vale)
                if H.AZ.seq ~= nil then H.AZ.seqT = now end
                H.AZ.seq = q
            end
            if dist and dist > 0.5 then
                if H.AZ.seed and seed ~= H.AZ.seed then H.AZ.base = nil end   -- otro objetivo: nueva referencia
                H.AZ.seed, H.AZ.d = seed, dist
            end
        end
    end
    if now - H.AZ.seqT > 0.6 or not H.AZ.d then return end            -- sin datos recientes de Export
    local okC, cur = pcall(DCS.getCurrentFOV)
    cur = okC and tonumber(cur)
    if not cur then return end
    -- zoom a mano, transicion de marcador o cambio externo del FOV: se toma nueva referencia al terminar
    if H.targets.zoom ~= 0 or FZ.on or H.fovT or (H.AZ.lastSet and math.abs(cur - H.AZ.lastSet) > math.min(0.5, math.max(0.01, H.AZ.lastSet * 0.05))) then H.azReset(); return end
    if not H.AZ.base then H.AZ.base = { fov = cur, d = H.AZ.d }; H.AZ.fov = cur; H.AZ.lastT = now; return end
    local k = H.cfg.autozoom.strength / 100
    local t0 = math.tan(math.rad(H.AZ.base.fov) / 2) * (H.AZ.base.d / H.AZ.d) ^ k
    local want = math.deg(2 * math.atan(t0))
    if not H.azDist then want = H.AZ.base.fov end                             -- solo encuadre de grupo: sin zoom por distancia
    local opening = false
    if H.azFit and H.AZ.need and H.AZ.need > want then want, opening = H.AZ.need, true end   -- todo el grupo en camara
    local lo, hi = fovLimits()
    if want < lo then want = lo elseif want > hi then want = hi end
    local dt = H.AZ.lastT and math.min(now - H.AZ.lastT, 0.2) or 0
    H.AZ.lastT = now
    local sm = H.cfg.autozoom.smoothing
    if opening and want > H.AZ.fov then sm = math.min(sm, 0.4) end           -- abrir rapido (que nadie se salga) y cerrar despacio
    local a = sm > 0 and (1 - math.exp(-dt / sm)) or 1
    H.AZ.fov = H.AZ.fov + (want - H.AZ.fov) * a
    if math.abs(H.AZ.fov - cur) > math.min(0.005, cur * 0.002) then H.fovSet(H.AZ.fov); H.AZ.lastSet = H.AZ.fov end   -- relativo: tambien con FOV muy cerrado
end

end
