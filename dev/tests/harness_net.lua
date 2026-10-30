-- Red UDP local simulada (127.0.0.1): un socket ligado a un puerto recibe lo que se manda a ese puerto. BUS.log guarda todo
-- lo enviado (para las pruebas). Con NOSOCK no hay modulo socket (como si LuaSocket no cargara).
BUS={ports={},log={}}
local function mksock()
  local s={q={},port=nil,closed=false}
  function s:setsockname(h,port) port=tonumber(port); if BUS.ports[port] and BUS.ports[port]~=self then return nil,'address already in use' end; self.port=port; BUS.ports[port]=self; return 1 end
  function s:getsockname() return '127.0.0.1', self.port end
  function s:settimeout() return 1 end
  function s:setoption() return 1 end
  function s:close() if self.port and BUS.ports[self.port]==self then BUS.ports[self.port]=nil end; self.closed=true; return 1 end
  function s:sendto(data,h,port) port=tonumber(port); BUS.log[#BUS.log+1]={port=port,data=data}; local d=BUS.ports[port]; if d and not d.closed then d.q[#d.q+1]={data=data,port=self.port or 0} end; return #data end
  function s:receivefrom() local m=table.remove(self.q,1); if m then return m.data,'127.0.0.1',m.port end; return nil,'timeout' end
  function s:receive() local m=table.remove(self.q,1); if m then return m.data end; return nil,'timeout' end
  return s
end
function BUS.send(port,data) local s=mksock(); s:sendto(data,'127.0.0.1',port) end
function BUS.sent(port) local r={} for _,m in ipairs(BUS.log) do if m.port==port then r[#r+1]=m.data end end return r end
if not package.loaded['socket'] then
  package.preload['socket']=function() if NOSOCK then error("module 'socket' not found") end return {udp=mksock} end
end

-- mensajes del canal hook <-> Export de un tipo ('tgt', 'bm', 'view'...): todos (BUS.msgs) o el ultimo (BUS.msg)
function BUS.msgs(kind) local r={} for _,m in ipairs(BUS.log) do local k,d=m.data:match('^C6L1 %x+ (%a+) ?(.*)$'); if k==kind then r[#r+1]=d end end return r end
function BUS.msg(kind) local r=BUS.msgs(kind); return r[#r] end
