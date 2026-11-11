local FC=W.eng.__Camera6DOF_C.free
P('upvalues de FC.step:', debug.getinfo(FC.step,'u').nups)
for _,n in ipairs({'director','chase','control'}) do end
P('upvalues de CH.step:', debug.getinfo(W.eng.__Camera6DOF_C.chase.step,'u').nups, ' D.frame:', debug.getinfo(W.eng.__Camera6DOF_C.director.frame,'u').nups, ' cb.onSimulationFrame->tick n/d')
-- coste del protocolo en texto
local N=200000
local t0=os.clock()
local src
for i=1,N do src=string.format('return Camera6DOF_Set(%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%q,%.4f,%.4f,%d,%d,%.3f)', 0.1234+i*1e-7,0,0.5,-0.3,0,0,'export_frame',1,1,3,5,78.123) end
local tf=(os.clock()-t0)/N
-- parseCall: copia de engine.lua
local function parseCall(src)
    local name, body = src:match('^return (Camera6DOF_%a+)%((.*)%)$')
    if not name or #body > 400 then return nil end
    local args, pos = {}, 1
    while true do
        local str, e = body:match('^"([%w%.,%+%-_ ]*)"()', pos)
        if str then args[#args + 1] = str; pos = e
        else
            local num; num, e = body:match('^([%+%-]?%d+%.?%d*[eE]?[%+%-]?%d*)()', pos)
            if not num then num, e = body:match('^([%+%-]?%.%d+)()', pos) end
            local v = num and tonumber(num)
            if not v then return nil end
            args[#args + 1] = v; pos = e
        end
        if pos == #body + 1 then return name, args end
        if body:sub(pos, pos) ~= ',' then return nil end
        pos = pos + 1
    end
end
t0=os.clock(); for i=1,N do parseCall(src) end; local tp=(os.clock()-t0)/N
P(string.format('formatear Set: %.2f us; analizar: %.2f us; total por fotograma %.2f us (a 90 Hz: %.3f %% de un fotograma de 11,1 ms)', tf*1e6, tp*1e6, (tf+tp)*1e6, (tf+tp)/0.0111*100))
-- fragilidad
for _,s in ipairs({'return Camera6DOF_Btn("bm_goto","3",78.000,"Caucasus",0)','return Camera6DOF_Btn("bm_goto","3",78.000,"Sinaí",0)','return Camera6DOF_Btn("x","a:b",1,"m",0)','return Camera6DOF_Set(nan,0,0,0,0,0,"export_frame",1,1,0,0,78)','return Camera6DOF_Set(0,5000,0)','return Camera6DOF_Btn("a\\"b","",1,"m",0)','return Camera6DOF_Set(1e400,0)','return Camera6DOF_Set(-1.#IND,0)'}) do P(parseCall(s)~=nil, s) end
