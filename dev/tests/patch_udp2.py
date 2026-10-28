import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))) if os.path.basename(os.path.dirname(os.path.abspath(__file__))) == 'configurador' else os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import sys
root=sys.argv[1]; ES=sys.argv[2]=='es'
def T(a,b): return a if ES else b
def rw(path,fn):
    s=open(path,encoding='utf-8',newline='').read(); s2=fn(s); assert s2!=s,path; open(path,'w',encoding='utf-8',newline='').write(s2)
def rep(s,o,n):
    assert o in s,o[:80]; return s.replace(o,n,1)
def shared(s):
    return rep(s,"function M.bridgePath()",
      T("-- Clave de esta instancia de DCS (derivada de su carpeta Saved Games): los mensajes UDP que no la llevan se ignoran,\n-- asi una instancia nunca ejecuta ordenes de otra aunque compartan puerto\n","-- Key of this DCS instance (derived from its Saved Games folder): UDP messages without it are ignored,\n-- so an instance never runs commands from another one even if they share a port\n")+
      "function M.instanceKey()\n    local s = string.lower(lfs.writedir())\n    local h = 5381\n    for i = 1, #s do h = (h * 33 + s:byte(i)) % 4294967291 end\n    return string.format('%x', h)\nend\nfunction M.bridgePath()")
rw(f'{root}/Camera6DOF/shared.lua',shared)

def export(s):
    s=rep(s,"local function pollUdp()\n    if not udp then return end\n    for _ = 1, 64 do\n        local data = udp:receive()\n        if not data then break end\n",
"local myKey, nForeign = S.instanceKey(), 0\nlocal function pollUdp()\n    if not udp then return end\n    for _ = 1, 64 do\n        local data = udp:receive()\n        if not data then break end\n"
"        local k, rest = data:match('^(%x+)\\t(.*)$')\n        if k ~= myKey then\n            nForeign = nForeign + 1\n            if nForeign == 1 then log('"+T("UDP: mensaje de otra instancia de DCS ignorado (comparte puerto?)","UDP: message from another DCS instance ignored (shared port?)")+"') end\n            rest = nil\n        end\n        data = rest or ''\n")
    return s
rw(f'{root}/Camera6DOF/export.lua',export)

def hook(s):
    s=rep(s,"local RELOAD_SRC =","local instKey = S.instanceKey()\nlocal udpRecheckAt, udpCheckStart = 0, nil\nlocal RELOAD_SRC =")
    s=rep(s,"pcall(function() return udpSock:sendto(data, '127.0.0.1', udpPortUsed) end)","pcall(function() return udpSock:sendto(instKey .. '\\t' .. data, '127.0.0.1', udpPortUsed) end)")
    old_start=s.index("local function bridgeTick(now)")
    old_end=s.index("-- Devuelve ok, respuesta" if ES else "-- Returns ok, response")
    new=T('''local function bridgeTick(now)
    if udpState == 'active' then
        -- cada 10 s se vuelve a comprobar que Export sigue recibiendo (reabrio el puerto, otro proceso, etc.)
        if not udpCheckStart then
            if now >= udpRecheckAt then
                token = token:gsub('%-[%w]*$', '') .. '-' .. tostring(math.floor(now * 1000))
                udpCheckStart, udpLastHello = now, -1e9
            else return end
        end
        if now - udpLastHello >= 0.25 then
            udpLastHello = now
            udpSend('#hello\\t' .. token)
            local f = io.open(ackPath, 'rb')
            if f then
                local s = f:read('*a'); f:close()
                if s == token then udpCheckStart, udpRecheckAt = nil, now + 10; return end
            end
        end
        if now - udpCheckStart > 3 then
            log('UDP: Export dejo de confirmar; vuelvo al archivo ' .. bridgePath)
            udpClose(); bridgeMode = 'file'
        end
        return
    end
    if udpState ~= 'probation' then return end
    if now - udpLastHello >= 0.25 then
        udpLastHello = now
        udpSend('#hello\\t' .. token)
        local f = io.open(ackPath, 'rb')
        if f then
            local s = f:read('*a'); f:close()
            if s == token then
                udpState, udpCheckStart, udpRecheckAt = 'active', nil, now + 10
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

''','''local function bridgeTick(now)
    if udpState == 'active' then
        -- every 10 s, check again that Export still receives (it reopened the port, another process, etc.)
        if not udpCheckStart then
            if now >= udpRecheckAt then
                token = token:gsub('%-[%w]*$', '') .. '-' .. tostring(math.floor(now * 1000))
                udpCheckStart, udpLastHello = now, -1e9
            else return end
        end
        if now - udpLastHello >= 0.25 then
            udpLastHello = now
            udpSend('#hello\\t' .. token)
            local f = io.open(ackPath, 'rb')
            if f then
                local s = f:read('*a'); f:close()
                if s == token then udpCheckStart, udpRecheckAt = nil, now + 10; return end
            end
        end
        if now - udpCheckStart > 3 then
            log('UDP: Export stopped confirming; going back to the file ' .. bridgePath)
            udpClose(); bridgeMode = 'file'
        end
        return
    end
    if udpState ~= 'probation' then return end
    if now - udpLastHello >= 0.25 then
        udpLastHello = now
        udpSend('#hello\\t' .. token)
        local f = io.open(ackPath, 'rb')
        if f then
            local s = f:read('*a'); f:close()
            if s == token then
                udpState, udpCheckStart, udpRecheckAt = 'active', nil, now + 10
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

''')
    s=s[:old_start]+new+s[old_end:]
    return s
rw(f'{root}/Hooks/Camera6DOF-hook.lua',hook)
