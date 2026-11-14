-- luacheck (comprobacion estatica del Lua del mod): dev/tests/t_luacheck.py
std = 'lua51'
max_line_length = false
read_globals = { 'DCS', 'net', 'lfs', 'LoGetCameraPosition', 'LoSetCameraPosition', 'LoGetObjectById', 'LoGetWorldObjects', 'LoGetModelTime',
    'LoSetCommand', 'LoGetAltitude', 'LoGetSelfData', 'LoGetPlayerPlaneId' }
globals = { 'Camera6DOF_Stop', 'Camera6DOF_Set', 'Camera6DOF_Reload', 'Camera6DOF_Rec', 'Camera6DOF_Frame', 'Camera6DOF_Btn', 'Camera6DOF_BM' }
ignore = { '212', '213', '421', '431', '542' }     -- argumentos sin usar, variables que tapan a otras, ramas vacias
