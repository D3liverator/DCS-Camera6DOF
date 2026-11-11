local W=mk(); W.frame(3)
local C=W.eng.__Camera6DOF_C
for _,n in ipairs({'step','set'}) do print('upvalues FC.'..n, debug.getinfo(C.free[n],'u').nups) end
print('upvalues D.frame', debug.getinfo(C.director.frame,'u').nups, 'K.button', debug.getinfo(C.control.button,'u').nups)
