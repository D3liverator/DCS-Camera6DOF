import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))) if os.path.basename(os.path.dirname(os.path.abspath(__file__))) == 'configurador' else os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import re,sys
LANG=sys.argv[1]; root=sys.argv[2]
ES=LANG=='es'
def T(es,en): return es if ES else en
def rw(path,fn):
    s=open(path,encoding='utf-8',newline='').read(); s2=fn(s)
    assert s2!=s,path; open(path,'w',encoding='utf-8',newline='').write(s2)
def rep(s,old,new):
    assert old in s,old[:70]; return s.replace(old,new,1)

# ================= shared.lua
def shared(s):
    s=s.replace("0.2.18","0.2.19")
    s=re.sub(r"    -- (Puente hook -> Export|Hook -> Export bridge)\..*?    bridge          = 'auto',\n",
      T("""    -- Puente hook -> Export. 'auto': net.dostring_in; si DCS no lo permite (multijugador), UDP local
    -- (127.0.0.1) y, si Export no lo confirma, un archivo pequeno en Logs\\\\. 'dostring', 'udp' o 'file' fuerzan uno.
    bridge          = 'auto',
    -- Puerto UDP del puente. Cada instancia de DCS (cada carpeta de Saved Games) debe tener el suyo
    -- si ejecutas varias a la vez: pon un valor distinto en el Config\\\\Camera6DOF.lua de cada una.
    udp_port        = 47613,
""","""    -- Hook -> Export bridge. 'auto': net.dostring_in; if DCS does not allow it (multiplayer), local UDP
    -- (127.0.0.1) and, if Export does not confirm it, a small file in Logs\\\\. 'dostring', 'udp' or 'file' force one.
    bridge          = 'auto',
    -- UDP port of the bridge. Each DCS instance (each Saved Games folder) needs its own if you run
    -- several at once: set a different value in the Config\\\\Camera6DOF.lua of each one.
    udp_port        = 47613,
"""),s,flags=re.S)
    s=rep(s,"if cfg.bridge ~= 'dostring' and cfg.bridge ~= 'file' then cfg.bridge = 'auto' end",
      "if cfg.bridge ~= 'dostring' and cfg.bridge ~= 'file' and cfg.bridge ~= 'udp' then cfg.bridge = 'auto' end\n    cfg.udp_port = math.floor(num(cfg.udp_port, 47613, 1024, 65535))")
    s=s.replace("bridge ('auto', 'dostring' o 'file')","bridge ('auto', 'dostring', 'udp' o 'file'), udp_port").replace("bridge ('auto', 'dostring' or 'file')","bridge ('auto', 'dostring', 'udp' or 'file'), udp_port")
    s=rep(s,"function M.bridgePath() return lfs.writedir() .. 'Logs/Camera6DOF_bridge.txt' end",
      "function M.bridgePath() return lfs.writedir() .. 'Logs/Camera6DOF_bridge.txt' end\n"+T("-- Confirmacion de Export al puente UDP (contiene la clave que envio el hook)\n","-- Export's confirmation of the UDP bridge (holds the key the hook sent)\n")+"function M.bridgeAckPath() return lfs.writedir() .. 'Logs/Camera6DOF_udp_ack.txt' end")
    return s
rw(f'{root}/Camera6DOF/shared.lua',shared)

# ================= export.lua
EXP=T(r'''---------------------------------------------------------------------------
-- Puentes alternativos hook -> Export (multijugador). net.dostring_in no llega aqui en
-- multijugador, asi que el hook usa UDP local (127.0.0.1:cfg.udp_port) y, si hace falta, el
-- archivo Logs\Camera6DOF_bridge.txt. Cada orden es "id<TAB>orden"; solo se ejecutan las de id
-- nuevo (da igual por que via lleguen) y solo si son llamadas exactas a Camera6DOF_Set/Cmd/Reload.
---------------------------------------------------------------------------
local bridgePath = S.bridgePath()
local bridgeLastId, bridgeNextPoll, bridgeRuns, bridgeBad = 0, 0, 0, 0
local fileSeen, nUdp, udp, udpPort = false, 0, nil, nil
local function bridgeAllowed(src)
    return src:find('^return Camera6DOF_Set%(["%w%.,%+%-_ ]*%)$')
        or src:find('^return Camera6DOF_Cmd%([%d%.,%+%-]*%)$')
        or src:find('^return Camera6DOF_Reload and Camera6DOF_Reload%(%)[ %w"_]*$')
end
local function runItems(items, via)
    table.sort(items, function(a, b) return a.id < b.id end)
    for _, it in ipairs(items) do
        if it.id > bridgeLastId then
            bridgeLastId = it.id
            if bridgeAllowed(it.src) then
                local fn, e = loadstring(it.src)
                if fn then
                    if setfenv and getfenv then pcall(setfenv, fn, getfenv(1)) end   -- mismo entorno global que este script
                    local ok, res = pcall(fn)
                    if not ok then noteError('puente: ' .. tostring(res)) end
                    bridgeRuns = bridgeRuns + 1
                    if bridgeRuns == 1 then
                        log('PUENTE (' .. via .. '): primera orden recibida del hook (net.dostring_in no llega a Export en este entorno)')
                    end
                else
                    noteError('puente: ' .. tostring(e))
                end
            else
                bridgeBad = bridgeBad + 1
                noteError('puente: orden rechazada: ' .. it.src:sub(1, 60))
            end
        end
    end
end

local function pollFile()
    local now = os.clock()
    if not fileSeen and now < bridgeNextPoll then return end
    local f = io.open(bridgePath, 'rb')
    if not f then bridgeNextPoll = now + 0.05; return end
    fileSeen = true
    local txt = f:read('*a')
    f:close()
    if not txt or not txt:find('#end%s*$') then return end      -- escritura a medias: se lee en el siguiente fotograma
    local items = {}
    for id, src in txt:gmatch('(%d+)\t([^\r\n]+)') do
        id = tonumber(id)
        if id and id > bridgeLastId then items[#items + 1] = { id = id, src = src } end
    end
    if #items > 0 then runItems(items, 'archivo') end
end

local function closeUdp()
    if udp then pcall(function() udp:close() end) end
    if _G.__Camera6DOF_udp and _G.__Camera6DOF_udp ~= udp then pcall(function() _G.__Camera6DOF_udp:close() end) end
    udp, udpPort, _G.__Camera6DOF_udp = nil, nil, nil
end
openUdp = function()
    if cfg.bridge == 'dostring' or cfg.bridge == 'file' then closeUdp(); return end
    if udp and udpPort == cfg.udp_port then return end
    closeUdp()
    local ok, socket = pcall(require, 'socket')
    if not ok or type(socket) ~= 'table' then log('UDP: no se pudo cargar socket: ' .. tostring(socket)); return end
    local ok2, s = pcall(socket.udp)
    if not ok2 or not s then log('UDP: socket.udp() fallo: ' .. tostring(s)); return end
    local okb, eb = s:setsockname('127.0.0.1', cfg.udp_port)
    if not okb then
        log('UDP: no se pudo abrir 127.0.0.1:' .. cfg.udp_port .. ' (' .. tostring(eb) .. '). ?Otra instancia de DCS usa el mismo puerto? ' ..
            'Pon un udp_port distinto en el Config\\Camera6DOF.lua de cada instancia. Se usara el archivo.')
        pcall(function() s:close() end)
        return
    end
    s:settimeout(0)
    udp, udpPort, _G.__Camera6DOF_udp = s, cfg.udp_port, s
    log('UDP: escuchando en 127.0.0.1:' .. cfg.udp_port)
end
local function pollUdp()
    if not udp then return end
    for _ = 1, 64 do
        local data = udp:receive()
        if not data then break end
        local key = data:match('^#hello\t([%w%-_]+)$')
        if key then
            local f = io.open(S.bridgeAckPath(), 'wb')
            if f then f:write(key); f:close() end
            nUdp = nUdp + 1
            if nUdp == 1 then log('UDP: primer mensaje del hook recibido; confirmacion escrita') end
        else
            local id, src = data:match('^(%d+)\t([^\r\n]+)$')
            id = tonumber(id)
            if id and id > bridgeLastId then runItems({ { id = id, src = src } }, 'UDP') end
        end
    end
end
local function pollBridge() pollUdp(); pollFile() end
pcall(openUdp)

''','''---------------------------------------------------------------------------
-- Alternative hook -> Export bridges (multiplayer). net.dostring_in does not reach here in
-- multiplayer, so the hook uses local UDP (127.0.0.1:cfg.udp_port) and, if needed, the file
-- Logs\\Camera6DOF_bridge.txt. Each command is "id<TAB>command"; only those with a new id run
-- (no matter which way they arrive) and only if they are exact calls to Camera6DOF_Set/Cmd/Reload.
---------------------------------------------------------------------------
local bridgePath = S.bridgePath()
local bridgeLastId, bridgeNextPoll, bridgeRuns, bridgeBad = 0, 0, 0, 0
local fileSeen, nUdp, udp, udpPort = false, 0, nil, nil
local function bridgeAllowed(src)
    return src:find('^return Camera6DOF_Set%(["%w%.,%+%-_ ]*%)$')
        or src:find('^return Camera6DOF_Cmd%([%d%.,%+%-]*%)$')
        or src:find('^return Camera6DOF_Reload and Camera6DOF_Reload%(%)[ %w"_]*$')
end
local function runItems(items, via)
    table.sort(items, function(a, b) return a.id < b.id end)
    for _, it in ipairs(items) do
        if it.id > bridgeLastId then
            bridgeLastId = it.id
            if bridgeAllowed(it.src) then
                local fn, e = loadstring(it.src)
                if fn then
                    if setfenv and getfenv then pcall(setfenv, fn, getfenv(1)) end   -- same global environment as this script
                    local ok, res = pcall(fn)
                    if not ok then noteError('bridge: ' .. tostring(res)) end
                    bridgeRuns = bridgeRuns + 1
                    if bridgeRuns == 1 then
                        log('BRIDGE (' .. via .. '): first command received from the hook (net.dostring_in does not reach Export in this environment)')
                    end
                else
                    noteError('bridge: ' .. tostring(e))
                end
            else
                bridgeBad = bridgeBad + 1
                noteError('bridge: command rejected: ' .. it.src:sub(1, 60))
            end
        end
    end
end

local function pollFile()
    local now = os.clock()
    if not fileSeen and now < bridgeNextPoll then return end
    local f = io.open(bridgePath, 'rb')
    if not f then bridgeNextPoll = now + 0.05; return end
    fileSeen = true
    local txt = f:read('*a')
    f:close()
    if not txt or not txt:find('#end%s*$') then return end      -- half-written file: read again next frame
    local items = {}
    for id, src in txt:gmatch('(%d+)\t([^\r\n]+)') do
        id = tonumber(id)
        if id and id > bridgeLastId then items[#items + 1] = { id = id, src = src } end
    end
    if #items > 0 then runItems(items, 'file') end
end

local function closeUdp()
    if udp then pcall(function() udp:close() end) end
    if _G.__Camera6DOF_udp and _G.__Camera6DOF_udp ~= udp then pcall(function() _G.__Camera6DOF_udp:close() end) end
    udp, udpPort, _G.__Camera6DOF_udp = nil, nil, nil
end
openUdp = function()
    if cfg.bridge == 'dostring' or cfg.bridge == 'file' then closeUdp(); return end
    if udp and udpPort == cfg.udp_port then return end
    closeUdp()
    local ok, socket = pcall(require, 'socket')
    if not ok or type(socket) ~= 'table' then log('UDP: could not load socket: ' .. tostring(socket)); return end
    local ok2, s = pcall(socket.udp)
    if not ok2 or not s then log('UDP: socket.udp() failed: ' .. tostring(s)); return end
    local okb, eb = s:setsockname('127.0.0.1', cfg.udp_port)
    if not okb then
        log('UDP: could not open 127.0.0.1:' .. cfg.udp_port .. ' (' .. tostring(eb) .. '). Is another DCS instance using the same port? ' ..
            'Set a different udp_port in the Config\\\\Camera6DOF.lua of each instance. The file will be used instead.')
        pcall(function() s:close() end)
        return
    end
    s:settimeout(0)
    udp, udpPort, _G.__Camera6DOF_udp = s, cfg.udp_port, s
    log('UDP: listening on 127.0.0.1:' .. cfg.udp_port)
end
local function pollUdp()
    if not udp then return end
    for _ = 1, 64 do
        local data = udp:receive()
        if not data then break end
        local key = data:match('^#hello\t([%w%-_]+)$')
        if key then
            local f = io.open(S.bridgeAckPath(), 'wb')
            if f then f:write(key); f:close() end
            nUdp = nUdp + 1
            if nUdp == 1 then log('UDP: first message from the hook received; confirmation written') end
        else
            local id, src = data:match('^(%d+)\t([^\r\n]+)$')
            id = tonumber(id)
            if id and id > bridgeLastId then runItems({ { id = id, src = src } }, 'UDP') end
        end
    end
end
local function pollBridge() pollUdp(); pollFile() end
pcall(openUdp)

''')
def export(s):
    s=s.replace("0.2.18","0.2.19")
    m=re.search(r"---------------------------------------------------------------------------\n-- (Puente por archivo|File bridge).*?(?=---------------------------------------------------------------------------\n-- (Encadenado|Chaining))",s,re.S)
    assert m
    s=s[:m.start()]+EXP.replace('\\\\\\\\','\\\\')+s[m.end():]
    s=rep(s,"local seenErrors, nErrors = {}, 0","local seenErrors, nErrors = {}, 0\nlocal openUdp                       "+T("-- (se define mas abajo)","-- (defined further down)"))
    s=rep(s,"    cfg = S.load()\n    log(string.format("+("'configuracion recargada" if ES else "'configuration reloaded"),
          "    cfg = S.load()\n    if openUdp then pcall(openUdp) end\n    log(string.format("+("'configuracion recargada" if ES else "'configuration reloaded"))
    s=rep(s,"function LuaExportStop()\n    if prevStop then","function LuaExportStop()\n    pcall(closeUdp)\n    if prevStop then")
    return s
rw(f'{root}/Camera6DOF/export.lua',export)

# ================= hook
HK=T(r'''-- Puente hook -> Export. 1) net.dostring_in('export', ...). 2) Si no llega (en multijugador devuelve
-- nil y no ejecuta nada): UDP local a 127.0.0.1:cfg.udp_port; Export confirma escribiendo la clave
-- recibida en Logs\Camera6DOF_udp_ack.txt (mientras no confirma, las ordenes van tambien por archivo).
-- 3) Si Export no confirma en 5 s: solo archivo Logs\Camera6DOF_bridge.txt ("id<TAB>orden" + "#end").
-- Export solo ejecuta las ordenes con id nuevo y de una lista cerrada de funciones Camera6DOF_*.
local bridgeMode = (cfg.bridge == 'file') and 'file' or ((cfg.bridge == 'udp') and 'udp' or 'dostring')
local bridgeNil, bridgeSeq, bridgeSet, bridgeCmds = 0, 0, nil, {}
local bridgePath, ackPath = S.bridgePath(), S.bridgeAckPath()
pcall(os.remove, bridgePath)
pcall(os.remove, ackPath)
local udpSock, udpPortUsed, udpState, udpSince, udpLastHello, udpProbes, token = nil, nil, nil, 0, -1e9, 0, ''
local RELOAD_SRC = 'return Camera6DOF_Reload and Camera6DOF_Reload()'

local function bridgeLabel() return bridgeMode .. (udpState and (bridgeMode == 'udp' and ('/' .. udpState) or '') or '') end

local function udpReprobe()     -- nueva clave: la confirmacion tiene que ser de ESTA comprobacion
    udpProbes = udpProbes + 1
    token = string.format('%d-%d-%d', os.time(), math.floor((os.clock() * 1e6) % 1e6), udpProbes)
    udpState, udpSince, udpLastHello = 'probation', DCS.getRealTime(), -1e9
end
local function udpClose()
    if udpSock then pcall(function() udpSock:close() end) end
    udpSock, udpPortUsed, udpState = nil, nil, nil
end
local function udpStart()
    if udpSock and udpPortUsed == cfg.udp_port then return true end
    udpClose()
    local ok, socket = pcall(require, 'socket')
    if not ok or type(socket) ~= 'table' then log('UDP: no se pudo cargar socket: ' .. tostring(socket)); return false end
    local ok2, s = pcall(socket.udp)
    if not ok2 or not s then log('UDP: socket.udp() fallo: ' .. tostring(s)); return false end
    udpSock, udpPortUsed = s, cfg.udp_port
    udpReprobe()
    log('UDP: probando 127.0.0.1:' .. cfg.udp_port .. ' (espero confirmacion de Export)')
    return true
end
local function udpSend(data)
    pcall(function() return udpSock:sendto(data, '127.0.0.1', udpPortUsed) end)
end

local function bridgeWrite(src)
    bridgeSeq = bridgeSeq + 1
    local line = bridgeSeq .. '\t' .. src
    if src:find('^return Camera6DOF_Set%(') then
        bridgeSet = line
    else
        bridgeCmds[#bridgeCmds + 1] = line
        if #bridgeCmds > 24 then table.remove(bridgeCmds, 1) end
    end
    if udpSock then udpSend(line) end
    if udpState == 'active' then return true end        -- UDP confirmado: no hace falta el archivo
    local f = io.open(bridgePath, 'wb')
    if not f then return false end
    local parts = {}
    if bridgeSet then parts[1] = bridgeSet end
    for _, l in ipairs(bridgeCmds) do parts[#parts + 1] = l end
    parts[#parts + 1] = '#end'
    f:write(table.concat(parts, '\n'))
    f:close()
    return true
end

-- Cada ciclo: durante la comprobacion UDP, envia "hola" y mira si Export ha confirmado
local function bridgeTick(now)
    if udpState ~= 'probation' then return end
    if now - udpLastHello >= 0.25 then
        udpLastHello = now
        udpSend('#hello\t' .. token)
        local f = io.open(ackPath, 'rb')
        if f then
            local s = f:read('*a'); f:close()
            if s == token then
                udpState = 'active'
                log('UDP: confirmado por Export en 127.0.0.1:' .. udpPortUsed .. ' -> puente UDP activo (ya no se escribe el archivo)')
                return
            end
        end
    end
    if now - udpSince > 5 then
        log('UDP: Export no ha confirmado en 5 s (puerto ' .. tostring(udpPortUsed) .. ' ocupado por otra instancia, o sin socket); uso el archivo ' .. bridgePath)
        udpClose()
        bridgeMode = 'file'
    end
end

-- Devuelve ok, respuesta (como pcall(net.dostring_in, 'export', src))
local function toExport(src)
    if bridgeMode == 'dostring' then
        local ok, res = pcall(net.dostring_in, 'export', src)
        if ok and res ~= nil then bridgeNil = 0; return true, res end
        if cfg.bridge == 'dostring' then return ok, res end
        bridgeNil = bridgeNil + 1
        if bridgeNil < 3 then return ok, res end
        bridgeMode = 'udp'
        log('PUENTE: net.dostring_in(\'export\') no devuelve respuesta (normal en multijugador); paso a UDP local con archivo de respaldo')
        bridgeWrite(RELOAD_SRC)
    end
    if bridgeMode == 'udp' then
        if udpSock and udpPortUsed ~= cfg.udp_port then udpClose() end
        if not udpSock and not udpStart() then bridgeMode = 'file' end
    end
    if bridgeWrite(src) then return true, 'ok' end
    return false, 'no se pudo escribir ' .. bridgePath
end

''','''-- Hook -> Export bridge. 1) net.dostring_in('export', ...). 2) If it does not get through (in
-- multiplayer it returns nil and runs nothing): local UDP to 127.0.0.1:cfg.udp_port; Export confirms
-- by writing the key it received to Logs\\Camera6DOF_udp_ack.txt (until it confirms, commands also go
-- through the file). 3) If Export does not confirm within 5 s: file only, Logs\\Camera6DOF_bridge.txt
-- ("id<TAB>command" + "#end"). Export only runs commands with a new id and only from a closed list
-- of Camera6DOF_* functions.
local bridgeMode = (cfg.bridge == 'file') and 'file' or ((cfg.bridge == 'udp') and 'udp' or 'dostring')
local bridgeNil, bridgeSeq, bridgeSet, bridgeCmds = 0, 0, nil, {}
local bridgePath, ackPath = S.bridgePath(), S.bridgeAckPath()
pcall(os.remove, bridgePath)
pcall(os.remove, ackPath)
local udpSock, udpPortUsed, udpState, udpSince, udpLastHello, udpProbes, token = nil, nil, nil, 0, -1e9, 0, ''
local RELOAD_SRC = 'return Camera6DOF_Reload and Camera6DOF_Reload()'

local function bridgeLabel() return bridgeMode .. (udpState and (bridgeMode == 'udp' and ('/' .. udpState) or '') or '') end

local function udpReprobe()     -- new key: the confirmation must belong to THIS check
    udpProbes = udpProbes + 1
    token = string.format('%d-%d-%d', os.time(), math.floor((os.clock() * 1e6) % 1e6), udpProbes)
    udpState, udpSince, udpLastHello = 'probation', DCS.getRealTime(), -1e9
end
local function udpClose()
    if udpSock then pcall(function() udpSock:close() end) end
    udpSock, udpPortUsed, udpState = nil, nil, nil
end
local function udpStart()
    if udpSock and udpPortUsed == cfg.udp_port then return true end
    udpClose()
    local ok, socket = pcall(require, 'socket')
    if not ok or type(socket) ~= 'table' then log('UDP: could not load socket: ' .. tostring(socket)); return false end
    local ok2, s = pcall(socket.udp)
    if not ok2 or not s then log('UDP: socket.udp() failed: ' .. tostring(s)); return false end
    udpSock, udpPortUsed = s, cfg.udp_port
    udpReprobe()
    log('UDP: testing 127.0.0.1:' .. cfg.udp_port .. ' (waiting for Export to confirm)')
    return true
end
local function udpSend(data)
    pcall(function() return udpSock:sendto(data, '127.0.0.1', udpPortUsed) end)
end

local function bridgeWrite(src)
    bridgeSeq = bridgeSeq + 1
    local line = bridgeSeq .. '\\t' .. src
    if src:find('^return Camera6DOF_Set%(') then
        bridgeSet = line
    else
        bridgeCmds[#bridgeCmds + 1] = line
        if #bridgeCmds > 24 then table.remove(bridgeCmds, 1) end
    end
    if udpSock then udpSend(line) end
    if udpState == 'active' then return true end        -- UDP confirmed: the file is not needed
    local f = io.open(bridgePath, 'wb')
    if not f then return false end
    local parts = {}
    if bridgeSet then parts[1] = bridgeSet end
    for _, l in ipairs(bridgeCmds) do parts[#parts + 1] = l end
    parts[#parts + 1] = '#end'
    f:write(table.concat(parts, '\\n'))
    f:close()
    return true
end

-- Every cycle: during the UDP check, send "hello" and see whether Export has confirmed
local function bridgeTick(now)
    if udpState ~= 'probation' then return end
    if now - udpLastHello >= 0.25 then
        udpLastHello = now
        udpSend('#hello\\t' .. token)
        local f = io.open(ackPath, 'rb')
        if f then
            local s = f:read('*a'); f:close()
            if s == token then
                udpState = 'active'
                log('UDP: confirmed by Export on 127.0.0.1:' .. udpPortUsed .. ' -> UDP bridge active (the file is no longer written)')
                return
            end
        end
    end
    if now - udpSince > 5 then
        log('UDP: Export did not confirm within 5 s (port ' .. tostring(udpPortUsed) .. ' used by another instance, or no socket); using the file ' .. bridgePath)
        udpClose()
        bridgeMode = 'file'
    end
end

-- Returns ok, response (like pcall(net.dostring_in, 'export', src))
local function toExport(src)
    if bridgeMode == 'dostring' then
        local ok, res = pcall(net.dostring_in, 'export', src)
        if ok and res ~= nil then bridgeNil = 0; return true, res end
        if cfg.bridge == 'dostring' then return ok, res end
        bridgeNil = bridgeNil + 1
        if bridgeNil < 3 then return ok, res end
        bridgeMode = 'udp'
        log('BRIDGE: net.dostring_in(\\'export\\') returns no response (normal in multiplayer); switching to local UDP with a file as backup')
        bridgeWrite(RELOAD_SRC)
    end
    if bridgeMode == 'udp' then
        if udpSock and udpPortUsed ~= cfg.udp_port then udpClose() end
        if not udpSock and not udpStart() then bridgeMode = 'file' end
    end
    if bridgeWrite(src) then return true, 'ok' end
    return false, 'could not write ' .. bridgePath
end

''')
def hook(s):
    s=s.replace("0.2.18","0.2.19")
    m=re.search(r"-- (Puente hook -> Export|Hook -> Export bridge)\. 1\).*?(?=local lastCode, lastCodeT)",s,re.S); assert m
    s=s[:m.start()]+HK+s[m.end():]
    s=rep(s,"sentCount, sendFail, Z.fail, bridgeMode, feats)","sentCount, sendFail, Z.fail, bridgeLabel(), feats)")
    s=rep(s,"local function tick()\n","local function tick()\n    bridgeTick(DCS.getRealTime())\n")
    # onSimulationStart: nueva comprobacion UDP
    s=rep(s,"        zeroTargets()\n        freecam, lastSentZero = false, true\n",
      "        if udpSock then udpReprobe() end        "+T("-- Export pudo reabrir su puerto: se vuelve a confirmar","-- Export may have reopened its port: confirm again")+"\n        zeroTargets()\n        freecam, lastSentZero = false, true\n")
    s=re.sub(r"log\('(puente hook->Export|hook->Export bridge): ' \.\. bridgeMode \.\. \(bridgeMode == 'file' and \(' \((ordenes escritas|commands written)='",
             lambda m:"log('"+m.group(1)+": ' .. bridgeLabel() .. (bridgeMode ~= 'dostring' and (' ("+m.group(2)+"='",s)
    return s
rw(f'{root}/Hooks/Camera6DOF-hook.lua',hook)
