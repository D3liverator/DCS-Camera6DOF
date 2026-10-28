local function allowed(src)
    return src:find('^return Camera6DOF_Set%(["%w%.,%+%-_ ]*%)$')
        or src:find('^return Camera6DOF_Cmd%([%d%.,%+%-]*%)$')
        or src:find('^return Camera6DOF_BM%(["%w%.,%+%-_ ]*%)$')
        or src:find('^return Camera6DOF_Reload and Camera6DOF_Reload%(%)[ %w"_]*$')
end
local tests = {
 'return Camera6DOF_Set(os.execute"calc")',
 'return Camera6DOF_BM(io.open"x",1)',
 'return Camera6DOF_Set(dofile"payload")',
 'return Camera6DOF_Set(1,2,3,4,5,6,"direct",1,1,0)',
}
for _,t in ipairs(tests) do print(allowed(t) and 'ACEPTADO' or 'rechazado', t) end
-- ejecuta de verdad en un entorno simulado
local ran=false
local env={os={execute=function(c) ran=c end}, Camera6DOF_Set=function() end}
local fn=load('return Camera6DOF_Set(os.execute"calc")','x','t',env)
fn(); print('os.execute llamado con:',ran)
