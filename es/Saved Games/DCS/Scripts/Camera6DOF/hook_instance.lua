-- Camera6DOF - hook_instance.lua   (entorno GUI de DCS; lo carga Scripts\Hooks\Camera6DOF-hook.lua)
-- Hecho por Deliverator. Se puede redistribuir citando la autoria; no se permite su uso comercial sin contacto previo con el autor.
-- Varias instancias de DCS: boton que pasa el foco a la siguiente (vigilante switch_instance.ps1).
-- H = estado comun del hook y sus modulos (ver Camera6DOF-hook.lua).
return function(H)

-- Varias instancias de DCS: solo la ventana con el foco recibe el mando. El boton escribe una senal en un archivo y un
-- vigilante de PowerShell (switch_instance.ps1) pasa el foco a la siguiente ventana de DCS (en orden de proceso, dando
-- la vuelta). Por defecto el vigilante lo arranca el usuario (Camera6DOF-SwitchHelper.cmd); con instance.autostart = true
-- lo lanza DCS una sola vez, pero os.execute bloquea DCS varios segundos (medido: ~6 s) y en una instalacion no funciona.
-- Lo que hace el hook queda en Logs\\Camera6DOF_Switch.log para poder diagnosticar fallos.
-- La senal y el archivo "vivo" van en la carpeta temporal de Windows para que las dos instancias compartan un solo vigilante.
local swLog = H.lfs.writedir() .. 'Logs/Camera6DOF_Switch.log'
local function swNote(msg)
    H.log('cambio de instancia: ' .. msg)
    local f = io.open(swLog, 'ab')
    if f then f:write(os.date('%H:%M:%S') .. '  hook: ' .. msg .. '\r\n'); f:close() end
end
local swDir = nil
local function swPaths()
    if not swDir then
        local t = type(os) == 'table' and type(os.getenv) == 'function' and os.getenv('TEMP') or nil
        if type(t) ~= 'string' or t == '' then t = H.lfs.writedir() .. 'Logs' end
        swDir = (t:gsub('\\', '/'):gsub('/+$', ''))
    end
    return swDir .. '/Camera6DOF_switch.trigger', swDir .. '/Camera6DOF_switch.alive'
end
local function swWatcherAlive()
    local _, alive = swPaths()
    if type(H.lfs.attributes) ~= 'function' then return false end
    local okA, m = pcall(H.lfs.attributes, alive, 'modification')
    return okA and type(m) == 'number' and math.abs(os.time() - m) <= 5
end
local swLaunchAt = -1e9
local function swLaunchWatcher(why)
    local t0 = DCS.getRealTime()
    if t0 - swLaunchAt < 20 then return end           -- no relanzar en bucle si algo falla
    swLaunchAt = t0
    local ps1 = H.lfs.writedir() .. 'Scripts/Camera6DOF/switch_instance.ps1'
    local fh = io.open(ps1, 'rb')
    if not fh then swNote('falta Scripts\\Camera6DOF\\switch_instance.ps1'); return false end
    fh:close()
    if type(os) ~= 'table' or type(os.execute) ~= 'function' then
        swNote('os.execute no esta disponible en el entorno de hooks de este DCS: no se puede lanzar PowerShell desde el mod')
        return false
    end
    local trig, alive = swPaths()
    local win = function(path) return (path:gsub('/', '\\')) end
    -- 'start /B' lanza PowerShell sin esperar; la politica de ejecucion se salta solo para este script
    local cmd = string.format('start "" /B powershell.exe -NoProfile -NonInteractive -WindowStyle Hidden -ExecutionPolicy Bypass -File "%s" -Trigger "%s" -Alive "%s" -Log "%s"',
        win(ps1), win(trig), win(alive), win(swLog))
    local ok, r1, r2, r3 = pcall(os.execute, cmd)
    swNote(string.format('vigilante lanzado (%s): pcall=%s resultado=%s %s %s | os.execute tardo %.2f s | orden: %s',
        why, tostring(ok), tostring(r1), tostring(r2), tostring(r3), DCS.getRealTime() - t0, cmd))
    if not ok or r1 ~= 0 then
        -- el os.execute normal de Lua 5.1 devuelve siempre un numero (0 = bien). Si devuelve otra cosa, algo lo ha sustituido
        local what = 'sin informacion'
        if type(debug) == 'table' and type(debug.getinfo) == 'function' then
            local okI, i = pcall(debug.getinfo, os.execute, 'S')
            if okI and type(i) == 'table' then what = string.format('tipo=%s origen=%s linea=%s', tostring(i.what), tostring(i.short_src), tostring(i.linedefined)) end
        end
        swNote('AVISO: os.execute no devolvio 0, es probable que NO haya lanzado nada (otro mod puede haberlo sustituido) | ' .. what ..
            ' | si otra instancia de DCS lo lanza bien, basta con eso: esta solo escribe la senal')
    end
    return ok
end
local swCount = 0
local swHintAt = -1e9
local swAt = -10
H.switchInstance = function(index)             -- index = 1 / 2: a esa instancia (la 1 = la de udp_port mas bajo); sin el, a la siguiente
    local now = DCS.getRealTime()
    if now - swAt < 0.6 then return end               -- antirrebote
    swAt = now
    local trig = swPaths()
    local alive = swWatcherAlive()
    swNote(string.format('boton pulsado (%s) | vigilante %s | senal=%s', index and ('a la instancia ' .. index) or 'a la siguiente', alive and 'vivo' or 'NO vivo', trig))
    if not alive then
        if H.cfg.instance.autostart then
            swLaunchWatcher('al pulsar: no estaba vivo')
        else
            swNote('el vigilante NO esta activo: ejecuta Scripts\\Camera6DOF\\Camera6DOF-SwitchHelper.cmd (o pon instance.autostart = true para que lo lance DCS)')
            if now - swHintAt > 20 then
                swHintAt = now
                H.overlay('Camera6DOF: el vigilante de cambio de instancia no esta activo (Camera6DOF-SwitchHelper.cmd)', 6, true)
            end
        end
    end
    swCount = swCount + 1
    local f, e = io.open(trig, 'wb')
    if not f then swNote('no se pudo escribir la senal: ' .. tostring(e)); return end
    -- (v0.16.2: con el reloj del proceso, para que dos instancias no escriban la misma senal en el mismo segundo y una se pierda)
    f:write(string.format('%d %d %d%s', os.time(), swCount, math.floor((os.clock() * 1000) % 1000000), index and (' index=' .. index) or '')); f:close()
    -- a la siguiente: esta ventana pierde el foco seguro. A una concreta puede ser esta misma: los ejes se sueltan cuando el
    -- vigilante publica que el foco esta en otra ventana (H.focusTick)
    if not index then pcall(H.inputFocusLost, 'cambio de instancia') end
end
-- v0.32.0: cada instancia deja dicho quien es (%TEMP%\Camera6DOF_inst_<carpeta>.txt: "port=<puerto de ordenes> inst=<carpeta>").
-- El vigilante sabe la carpeta de cada proceso DCS por su linea de comandos (-w) y con esto, su puerto: reconoce las ventanas
-- sin preguntar a Windows que proceso tiene cada puerto (lento) y puede ordenarlas (instancia 1 = el puerto mas bajo)
local REG = { t = -1e9, said = nil }
local function instName()
    if H.RM and H.RM.inst then return tostring(H.RM.inst) end
    local w = tostring(H.lfs.writedir() or ''):gsub('\\', '/'):gsub('/+$', '')
    return (w:match('([^/]+)$') or 'DCS'):gsub('%s', '_')
end
local function instRegister(now)
    if now - REG.t < 5 then return end
    REG.t = now
    swPaths()
    local port = H.cfg.remote and H.cfg.remote.enabled ~= false and H.RM and H.RM.port or 0
    local line = string.format('port=%d inst=%s', port or 0, instName())
    if line == REG.said then return end
    local f = io.open(swDir .. '/Camera6DOF_inst_' .. instName():gsub('[^%w%._%-]', '_') .. '.txt', 'wb')
    if f then f:write(line); f:close(); REG.said = line; H.log('instancias: ' .. line) end
end
-- Ventana activa: el vigilante (switch_instance.ps1) escribe en %TEMP%\Camera6DOF_focus.txt que ventana tiene el foco
-- ("<ticks> dcs=1 pid=<pid> inst=<carpeta> ports=<puertos> seq=<n>" o "<ticks> dcs=0 pid=<pid> seq=<n>"; seq cuenta los cambios de
-- ventana; act cuenta las ventanas que ha activado el propio vigilante). Si pasa de esta instancia a otra ventana se sueltan los ejes (H.inputFocusLost): DCS deja de mandar sus cambios y el
-- ultimo valor se quedaria fijo. Sin vigilante en marcha no hace nada.
-- v0.33.2: se mira cada 0,1 s (antes 0,5); con seq se ve tambien una perdida del foco que dura menos que eso (otra ventana un
-- momento y vuelta a esta); esta ventana se reconoce por su puerto, por su proceso (una vez reconocida) o por su carpeta.
local FOC = { t = -1e9, line = nil, mine = nil, seq = nil, pid = nil, act = nil }
local function myPorts()
    -- el unico puerto UDP que abre el mod es el del control remoto (udp_port + 100); con remote.enabled = false no hay ninguno
    local t = {}
    if H.cfg.remote and H.cfg.remote.enabled ~= false and H.cfg.remote.port then t[H.cfg.remote.port] = true end
    return t
end
function H.focusTick(now)
    pcall(instRegister, now)
    if now - FOC.t < 0.1 then return end
    FOC.t = now
    local f = io.open(swDir and (swDir .. '/Camera6DOF_focus.txt') or (swPaths():gsub('switch%.trigger$', 'focus.txt')), 'rb')
    if not f then return end
    local line = f:read('*l'); f:close()
    if not line or line == FOC.line then return end
    FOC.line = line
    local seq, act = tonumber(line:match('seq=(%d+)')), tonumber(line:match('act=(%d+)'))
    local pid = line:match('pid=(%d+)')
    local mine
    if line:find('dcs=0', 1, true) then
        mine = false
    else
        local mp = myPorts()
        local ports = line:match('ports=([%d,]*)')
        if ports and ports ~= '' and next(mp) then
            mine = false
            for p in ports:gmatch('%d+') do if mp[tonumber(p)] then mine = true end end
        elseif pid and FOC.pid then
            mine = (pid == FOC.pid)
        else
            local inst = line:match('inst=(%S+)')
            if not inst then return end                           -- aun no se sabe que instancia es
            mine = inst:lower() == instName():lower()
        end
    end
    if mine and pid then FOC.pid = pid end
    local blip = mine and FOC.mine == true and seq and FOC.seq and seq - FOC.seq >= 2
    if FOC.mine == true and mine == false then pcall(H.inputFocusLost, 'la ventana de DCS ya no tiene el foco')
    elseif blip then pcall(H.inputFocusLost, 'la ventana de DCS perdio el foco un momento (' .. (seq - FOC.seq) .. ' cambios de ventana)')
    elseif mine and act and FOC.act and act ~= FOC.act then pcall(H.inputFocusLost, 'el vigilante ha activado esta ventana') end
    if FOC.mine ~= mine and FOC.mine ~= nil then H.log('foco: ' .. (mine and 'esta ventana de DCS vuelve a tener el foco' or 'el foco esta en otra ventana')) end
    FOC.mine, FOC.seq, FOC.act = mine, seq or FOC.seq, act or FOC.act
end
-- al cargar DCS (y al empezar cada mision) se deja el vigilante listo, para que el boton responda al instante
function H.swEnsureWatcher(why)
    if H.cfg.instance.switch and H.cfg.instance.autostart and not swWatcherAlive() then swLaunchWatcher(why) end
end

end
