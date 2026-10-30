-- Camera6DOF: canal UDP local entre el hook (entorno GUI de DCS) y Export. Es el UNICO camino entre los dos, igual en un
-- jugador y en multijugador.
--
--   hook   -> Export : 127.0.0.1:udp_port          (ordenes: 'call <sesion> <n>\t<llamada>')
--   Export -> hook   : 127.0.0.1:udp_port + 200    (estado y avisos: hello, alive, res, ext, bm, tgt, view, az, req)
--
-- Mensaje = 'C6L1 <instancia> <tipo> <datos>' en un datagrama (texto ASCII). <instancia> es la clave de la carpeta Saved
-- Games: si dos instancias de DCS compartieran puerto, los mensajes de la otra se descartan.
-- Cada lado recibe por un socket ligado a su puerto y envia por otro sin ligar: en Windows, enviar a un puerto donde nadie
-- escucha hace fallar el siguiente receivefrom del mismo socket ("connection reset").
local L = {}
L.HOOK_OFFSET = 200

function L.hookPort(udpPort)
    local p = udpPort + L.HOOK_OFFSET
    if p > 65535 then p = udpPort - L.HOOK_OFFSET end
    return p
end

function L.new(socket, key, logf)
    local o = { socket = socket, key = key, log = logf or function() end, rx = nil, tx = nil, port = nil, peer = nil,
                sent = 0, recv = 0, foreign = 0, bad = 0, sendErr = 0 }

    function o:close()
        if self.rx then pcall(function() self.rx:close() end) end
        if self.tx then pcall(function() self.tx:close() end) end
        self.rx, self.tx, self.port = nil, nil, nil
    end

    -- liga el puerto propio y fija el del otro lado; true o false, motivo
    function o:open(port, peer)
        self.peer = peer
        if self.rx and self.port == port then return true end
        self:close()
        if type(self.socket) ~= 'table' or type(self.socket.udp) ~= 'function' then return false, 'sin modulo socket' end
        local ok, s = pcall(self.socket.udp)
        if not ok or not s then return false, 'socket.udp: ' .. tostring(s) end
        local okb, eb = s:setsockname('127.0.0.1', port)
        if not okb then
            pcall(function() s:close() end)
            return false, tostring(eb)
        end
        s:settimeout(0)
        local okT, t = pcall(self.socket.udp)
        if not okT or not t then
            pcall(function() s:close() end)
            return false, 'socket.udp (envio): ' .. tostring(t)
        end
        self.rx, self.tx, self.port = s, t, port
        return true
    end

    function o:isOpen() return self.rx ~= nil end

    function o:send(kind, data)
        if not self.tx or not self.peer then return false end
        local msg = 'C6L1 ' .. self.key .. ' ' .. kind
        if data ~= nil and data ~= '' then msg = msg .. ' ' .. tostring(data) end
        local ok, r = pcall(self.tx.sendto, self.tx, msg, '127.0.0.1', self.peer)
        if ok and r then self.sent = self.sent + 1; return true end
        self.sendErr = self.sendErr + 1
        return false
    end

    -- lee todo lo recibido y llama a handler(tipo, datos) por cada mensaje de esta instancia; devuelve cuantos
    function o:poll(handler, max)
        if not self.rx then return 0 end
        local n = 0
        for _ = 1, max or 256 do
            local ok, data = pcall(self.rx.receivefrom, self.rx)
            if not ok or not data then break end
            local k, kind, rest = data:match('^C6L1 (%x+) (%a+) ?(.*)$')
            if not k then
                self.bad = self.bad + 1
                if self.bad == 1 then self.log('canal: mensaje no valido descartado: ' .. data:sub(1, 60):gsub('[%c]', ' ')) end
            elseif k ~= self.key then
                self.foreign = self.foreign + 1
                if self.foreign == 1 then self.log('canal: mensaje de otra instancia de DCS descartado (comparten udp_port?)') end
            else
                n = n + 1
                self.recv = self.recv + 1
                local okH, errH = pcall(handler, kind, rest)
                if not okH then self.log('canal: ERROR al tratar "' .. kind .. '": ' .. tostring(errH)) end
            end
        end
        return n
    end

    return o
end

return L
