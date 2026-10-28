import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))) if os.path.basename(os.path.dirname(os.path.abspath(__file__))) == 'configurador' else os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import re,sys
LANG=sys.argv[1]; root=sys.argv[2]
ES=LANG=='es'
def T(es,en): return es if ES else en
def rw(path,fn):
    s=open(path,encoding='utf-8').read(); s2=fn(s)
    assert s2!=s,path; open(path,'w',encoding='utf-8',newline='').write(s2)
def rep(s,old,new,count=1):
    assert s.count(old)>=1,(old[:60]); return s.replace(old,new,count)

# ---------------- shared.lua
def shared(s):
    s=s.replace("0.2.17","0.2.18")
    s=rep(s,"    send_hz         = 30,", T(
"""    -- Puente hook -> Export. 'auto': usa net.dostring_in y, si DCS no lo permite (multijugador),
    -- pasa solo a un archivo pequeno en Logs\\ que Export lee en cada fotograma.
    -- 'dostring' o 'file' fuerzan uno de los dos.
    bridge          = 'auto',
""","""    -- Hook -> Export bridge. 'auto': uses net.dostring_in and, if DCS does not allow it
    -- (multiplayer), switches by itself to a small file in Logs\\ that Export reads every frame.
    -- 'dostring' or 'file' force one of them.
    bridge          = 'auto',
""")+"    send_hz         = 30,")
    s=rep(s,"    if cfg.apply_mode ~= 'direct' then cfg.apply_mode = 'export_frame' end",
"    if cfg.apply_mode ~= 'direct' then cfg.apply_mode = 'export_frame' end\n    if cfg.bridge ~= 'dostring' and cfg.bridge ~= 'file' then cfg.bridge = 'auto' end")
    s=s.replace("apply_mode\n    -- ('export_frame' or 'direct'), send_hz, watchdog.","apply_mode\n    -- ('export_frame' or 'direct'), bridge ('auto', 'dostring' or 'file'), send_hz, watchdog.")
    s=s.replace("apply_mode\n    -- ('export_frame' o 'direct'), send_hz, watchdog.","apply_mode\n    -- ('export_frame' o 'direct'), bridge ('auto', 'dostring' o 'file'), send_hz, watchdog.")
    s=rep(s,"function M.logger(", "-- Archivo del puente hook -> Export (se usa si net.dostring_in no llega a Export, p. ej. en multijugador)\nfunction M.bridgePath() return lfs.writedir() .. 'Logs/Camera6DOF_bridge.txt' end\n\nfunction M.logger(" if ES else "-- File of the hook -> Export bridge (used when net.dostring_in does not reach Export, e.g. in multiplayer)\nfunction M.bridgePath() return lfs.writedir() .. 'Logs/Camera6DOF_bridge.txt' end\n\nfunction M.logger(")
    return s
rw(f'{root}/Camera6DOF/shared.lua',shared)

# ---------------- hook
BRIDGE = T('''-- Puente hook -> Export. 1) net.dostring_in('export', ...). 2) Si no llega (en multijugador
-- devuelve nil y Export no ejecuta nada): archivo Logs\\Camera6DOF_bridge.txt con lineas
-- "id<TAB>orden" y marca final "#end"; Export lo lee en cada fotograma y solo ejecuta
-- las ordenes con id nuevo (y de una lista cerrada de funciones Camera6DOF_*).
local bridgeMode = (cfg.bridge == 'file') and 'file' or 'dostring'
local bridgeNil, bridgeSeq, bridgeSet, bridgeCmds = 0, 0, nil, {}
local bridgePath = S.bridgePath()
pcall(os.remove, bridgePath)

local function bridgeWrite(src)
    bridgeSeq = bridgeSeq + 1
    local line = bridgeSeq .. '\\t' .. src
    if src:find('^return Camera6DOF_Set%(') then
        bridgeSet = line
    else
        bridgeCmds[#bridgeCmds + 1] = line
        if #bridgeCmds > 24 then table.remove(bridgeCmds, 1) end
    end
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

-- Devuelve ok, respuesta (como pcall(net.dostring_in, 'export', src))
local function toExport(src)
    if bridgeMode == 'dostring' then
        local ok, res = pcall(net.dostring_in, 'export', src)
        if ok and res ~= nil then bridgeNil = 0; return true, res end
        if cfg.bridge == 'dostring' then return ok, res end
        bridgeNil = bridgeNil + 1
        if bridgeNil < 3 then return ok, res end
        bridgeMode = 'file'
        log('PUENTE: net.dostring_in(\\'export\\') no devuelve respuesta (normal en multijugador); paso al puente por archivo ' .. bridgePath)
        bridgeWrite('return Camera6DOF_Reload and Camera6DOF_Reload()')
    end
    if bridgeWrite(src) then return true, 'ok' end
    return false, 'no se pudo escribir ' .. bridgePath
end

''','''-- Hook -> Export bridge. 1) net.dostring_in('export', ...). 2) If it does not get through (in
-- multiplayer it returns nil and Export runs nothing): file Logs\\Camera6DOF_bridge.txt with lines
-- "id<TAB>command" and an "#end" marker; Export reads it every frame and only runs
-- commands with a new id (and only from a closed list of Camera6DOF_* functions).
local bridgeMode = (cfg.bridge == 'file') and 'file' or 'dostring'
local bridgeNil, bridgeSeq, bridgeSet, bridgeCmds = 0, 0, nil, {}
local bridgePath = S.bridgePath()
pcall(os.remove, bridgePath)

local function bridgeWrite(src)
    bridgeSeq = bridgeSeq + 1
    local line = bridgeSeq .. '\\t' .. src
    if src:find('^return Camera6DOF_Set%(') then
        bridgeSet = line
    else
        bridgeCmds[#bridgeCmds + 1] = line
        if #bridgeCmds > 24 then table.remove(bridgeCmds, 1) end
    end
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

-- Returns ok, response (like pcall(net.dostring_in, 'export', src))
local function toExport(src)
    if bridgeMode == 'dostring' then
        local ok, res = pcall(net.dostring_in, 'export', src)
        if ok and res ~= nil then bridgeNil = 0; return true, res end
        if cfg.bridge == 'dostring' then return ok, res end
        bridgeNil = bridgeNil + 1
        if bridgeNil < 3 then return ok, res end
        bridgeMode = 'file'
        log('BRIDGE: net.dostring_in(\\'export\\') returns no response (normal in multiplayer); switching to the file bridge ' .. bridgePath)
        bridgeWrite('return Camera6DOF_Reload and Camera6DOF_Reload()')
    end
    if bridgeWrite(src) then return true, 'ok' end
    return false, 'could not write ' .. bridgePath
end

''')
def hook(s):
    s=s.replace("0.2.17","0.2.18")
    s=rep(s,"local lastCode, lastCodeT = nil, -1e9\n",BRIDGE+"local lastCode, lastCodeT = nil, -1e9\n")
    s=rep(s,"    local ok, res = pcall(net.dostring_in, 'export', code)\n    if not ok then\n        sendFail","    local ok, res = toExport(code)\n    if not ok then\n        sendFail")
    s=rep(s,"    local ok, res = pcall(net.dostring_in, 'export', src)\n    if not ok or tostring(res)","    local ok, res = toExport(src)\n    if not ok or tostring(res)")
    s=re.sub(r"pcall\(net\.dostring_in, 'export', 'return Camera6DOF_Reload and Camera6DOF_Reload\(\) or \"[^\"]*\"'\)",
             "pcall(toExport, 'return Camera6DOF_Reload and Camera6DOF_Reload() or \"%s\"')"%T('sin Export','no Export'),s)
    s=rep(s,"net.dostring_in('export', ...). Cada eje" if ES else "net.dostring_in('export', ...). Each axis",
          ("net.dostring_in('export', ...) (o, si no llega, por un archivo; ver cfg.bridge). Cada eje" if ES else "net.dostring_in('export', ...) (or, if it does not get through, a file; see cfg.bridge). Each axis"))
    # overlay + stop log
    old_a=T("entrada %s | env %d err %d zoomerr %d%s'","input %s | sent %d err %d zoomerr %d%s'")
    new_a=T("entrada %s | env %d err %d zoomerr %d | puente %s%s'","input %s | sent %d err %d zoomerr %d | bridge %s%s'")
    s=rep(s,old_a,new_a)
    s=rep(s,"sentCount, sendFail, Z.fail, feats)","sentCount, sendFail, Z.fail, bridgeMode, feats)")
    s=rep(s,T("log(string.format('onSimulationStop: ordenes=%d fallos=%d zoom envios=%d fallos=%d',","log(string.format('onSimulationStop: bridge=%s ordenes=%d fallos=%d zoom envios=%d fallos=%d',") if ES else "x","x") if False else s
    return s


def hook2(s):
    s=hook(s)
    s=rep(s,"        pcall(sendStop)\n        freecam = false",
      T("        log('puente hook->Export: ' .. bridgeMode .. (bridgeMode == 'file' and (' (ordenes escritas=' .. bridgeSeq .. ')') or ''))\n","        log('hook->Export bridge: ' .. bridgeMode .. (bridgeMode == 'file' and (' (commands written=' .. bridgeSeq .. ')') or ''))\n")+"        pcall(sendStop)\n        freecam = false")
    return s
rw(f'{root}/Hooks/Camera6DOF-hook.lua',hook2)

POLL=T("""---------------------------------------------------------------------------
-- Puente por archivo (multijugador): el hook escribe Logs\\Camera6DOF_bridge.txt cuando
-- net.dostring_in no llega a este entorno. Cada linea es "id<TAB>orden"; solo se
-- ejecutan las de id nuevo y solo si son llamadas exactas a Camera6DOF_Set/Cmd/Reload.
---------------------------------------------------------------------------
local bridgePath = S.bridgePath()
local bridgeLastId, bridgeNextPoll, bridgeRuns, bridgeBad = 0, 0, 0, 0
local function bridgeAllowed(src)
    return src:find('^return Camera6DOF_Set%\(["%w%.,%+%-_ ]*%\)$')
        or src:find('^return Camera6DOF_Cmd%\([%d%.,%+%-]*%\)$')
        or src:find('^return Camera6DOF_Reload and Camera6DOF_Reload%\(%\)')
end
local function pollBridge()
    local now = os.clock()
    if bridgeRuns == 0 and now < bridgeNextPoll then return end
    local f = io.open(bridgePath, 'rb')
    if not f then bridgeNextPoll = now + 0.25; return end
    local txt = f:read('*a')
    f:close()
    if not txt or not txt:find('#end%\s*$') then return end      -- escritura a medias: se lee en el siguiente fotograma
    local items = {}
    for id, src in txt:gmatch('(%\d+)\t([^\r\n]+)') do
        id = tonumber(id)
        if id and id > bridgeLastId then items[#items + 1] = { id = id, src = src } end
    end
    if #items == 0 then return end
    table.sort(items, function(a, b) return a.id < b.id end)
    for _, it in ipairs(items) do
        bridgeLastId = it.id
        if bridgeAllowed(it.src) then
            local fn, e = loadstring(it.src)
            if fn then
                local ok, res = pcall(fn)
                if not ok then noteError('puente: ' .. tostring(res)) end
                bridgeRuns = bridgeRuns + 1
                if bridgeRuns == 1 then
                    log('PUENTE POR ARCHIVO: primera orden recibida del hook (net.dostring_in no llega a Export en este entorno)')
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

""","""---------------------------------------------------------------------------
-- File bridge (multiplayer): the hook writes Logs\\Camera6DOF_bridge.txt when
-- net.dostring_in does not reach this environment. Each line is "id<TAB>command"; only
-- those with a new id run, and only if they are exact calls to Camera6DOF_Set/Cmd/Reload.
---------------------------------------------------------------------------
local bridgePath = S.bridgePath()
local bridgeLastId, bridgeNextPoll, bridgeRuns, bridgeBad = 0, 0, 0, 0
local function bridgeAllowed(src)
    return src:find('^return Camera6DOF_Set%\(["%w%.,%+%-_ ]*%\)$')
        or src:find('^return Camera6DOF_Cmd%\([%d%.,%+%-]*%\)$')
        or src:find('^return Camera6DOF_Reload and Camera6DOF_Reload%\(%\)')
end
local function pollBridge()
    local now = os.clock()
    if bridgeRuns == 0 and now < bridgeNextPoll then return end
    local f = io.open(bridgePath, 'rb')
    if not f then bridgeNextPoll = now + 0.25; return end
    local txt = f:read('*a')
    f:close()
    if not txt or not txt:find('#end%\s*$') then return end      -- half-written file: read again next frame
    local items = {}
    for id, src in txt:gmatch('(%\d+)\t([^\r\n]+)') do
        id = tonumber(id)
        if id and id > bridgeLastId then items[#items + 1] = { id = id, src = src } end
    end
    if #items == 0 then return end
    table.sort(items, function(a, b) return a.id < b.id end)
    for _, it in ipairs(items) do
        bridgeLastId = it.id
        if bridgeAllowed(it.src) then
            local fn, e = loadstring(it.src)
            if fn then
                local ok, res = pcall(fn)
                if not ok then noteError('bridge: ' .. tostring(res)) end
                bridgeRuns = bridgeRuns + 1
                if bridgeRuns == 1 then
                    log('FILE BRIDGE: first command received from the hook (net.dostring_in does not reach Export in this environment)')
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

""")
def export(s):
    s=s.replace("0.2.17","0.2.18")
    s=rep(s,"---------------------------------------------------------------------------\n-- Encadenado" if ES else "---------------------------------------------------------------------------\n-- Chaining", POLL+("---------------------------------------------------------------------------\n-- Encadenado" if ES else "---------------------------------------------------------------------------\n-- Chaining"))
    s=rep(s,"function LuaExportAfterNextFrame()\n","function LuaExportAfterNextFrame()\n    local okB, errB = pcall(pollBridge)\n    if not okB then noteError('bridge poll: ' .. tostring(errB)) end\n")
    s=rep(s,"    log(string.format('LuaExportStop (","    log(string.format('"+T("puente por archivo: ordenes ejecutadas=%d rechazadas=%d","file bridge: commands run=%d rejected=%d")+"', bridgeRuns, bridgeBad))\n    log(string.format('LuaExportStop (")
    return s
rw(f'{root}/Camera6DOF/export.lua',export)
