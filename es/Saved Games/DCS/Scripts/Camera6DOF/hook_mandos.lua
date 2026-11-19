-- Camera6DOF - hook_mandos.lua   (entorno GUI de DCS; lo carga Scripts\Hooks\Camera6DOF-hook.lua)
-- Hecho por Deliverator. Se puede redistribuir citando la autoria; no se permite su uso comercial sin contacto previo con el autor.
-- Lectura directa de los mandos con c6input.dll (DirectInput): tabla global C6Input. Ver dev/DISENO_ENTRADA_DIRECTA.md.
-- FASE 2 (v0.39.0), input_source = 'auto': la camara se mueve con la posicion real de cada eje. Un eje pasa a leerse por la DLL
-- cuando, moviendolo, se ha visto que da lo mismo que DCS (nombres, signo y escala bien); hasta entonces, y si la DLL falla, va
-- por DCS como siempre (H.poll, H.axisWatch). Los ejes leidos asi se escriben en H.raw despues de H.poll(): no se cuelgan (no
-- dependen de que DCS mande la vuelta al centro) y H.axisWatch no los toca (MD.dir). Con otra ventana delante valen 0.
-- Los botones siguen por DCS. Con input_source = 'compare' solo se compara y se anota; con 'dcs' no se carga la DLL.
-- En el log del hook, lineas "entrada directa:": que mando de DCS es cual de la DLL (por el GUID de su nombre), cada eje que se
-- comprueba, cada vez que DCS se queda con un valor que no es el del mando (el eje colgado) y un resumen por eje.
-- H = estado comun del hook y sus modulos (ver Camera6DOF-hook.lua).
return function(H)

local AX = { JOY_X = 1, JOY_Y = 2, JOY_Z = 3, JOY_RX = 4, JOY_RY = 5, JOY_RZ = 6, JOY_SLIDER1 = 7, JOY_SLIDER2 = 8 }
local MD = { tried = false, api = nil, devRef = nil, map = {}, st = {}, ax = {}, logN = 0, fg = nil, fgN = 0, sumT = -1e9, sumSig = nil, devSig = nil, bad = false, chkT = -1e9,
    val = {}, dir = {}, dirList = {} }   -- val[k] = eje comprobado (su indice); dir[k] = leido ahora por la DLL; dirList[mando][eje] = indice
H.MD = MD
local LOG_MAX = 60                 -- avisos de ejes distintos por mision
local DIFF_ON, DIFF_OFF = 0.15, 0.05

local function say(s) H.log('entrada directa: ' .. s) end
local function flush()
    if not MD.api then return end
    local ok, m = pcall(MD.api.messages)
    if ok and type(m) == 'table' then for _, s in ipairs(m) do say('DLL: ' .. tostring(s)) end end
end
local function guidOf(name) return (tostring(name):match('{([^}]*)}%s*$') or ''):lower() end

-- carga la DLL (una vez). En las pruebas la tabla C6Input ya existe (de mentira) y require falla sin mas
local function load()
    if MD.tried then return MD.api ~= nil end
    MD.tried = true
    if H.cfg.input_source == 'dcs' then say('desactivada (input_source = dcs): no se carga c6input.dll'); return false end
    local okR, eR = pcall(function()
        local dir = H.lfs.writedir() .. 'Scripts\\Camera6DOF\\'
        if not package.cpath:find(dir, 1, true) then package.cpath = package.cpath .. ';' .. dir .. '?.dll' end
        return require('c6input')
    end)
    local api = rawget(_G, 'C6Input')
    if type(api) ~= 'table' or type(api.read) ~= 'function' then
        say('no se pudo cargar c6input.dll (' .. tostring(okR and 'sin tabla C6Input' or eR):gsub('%s+', ' '):sub(1, 300) .. '): el mod sigue igual, leyendo por DCS')
        -- solo entonces sirve el diagnostico del entorno (que ofrece DCS, como carga las DLL): 145 lineas, una vez
        local okD, eD = pcall(H.inputApiDump)
        if not okD then H.log('diagnostico entrada: no se pudo terminar: ' .. tostring(eD)) end
        return false
    end
    MD.api = api
    say('c6input.dll v' .. tostring(api.version) .. ' cargada. ' .. (H.cfg.input_source == 'auto' and 'Lectura directa: cada eje pasa a leerse del mando en cuanto se comprueba que da lo mismo que DCS'
        or 'Solo compara (input_source = ' .. tostring(H.cfg.input_source) .. '): la camara sigue con la lectura de DCS'))
    return true
end

-- empareja los mandos de la capa del mod (H.devById, los nombres de DCS) con los de la DLL
local function match()
    local rebuilt = H.devById ~= MD.devRef
    MD.devRef = H.devById
    -- DCS rehace la capa a menudo (cada entrada en F11): enumerar los mandos con DirectInput puede tardar, asi que solo se
    -- vuelve a hacer si han cambiado los mandos de DCS o si alguno de la DLL ha dejado de leerse
    local names = {}
    for _, name in pairs(H.devById or {}) do names[#names + 1] = tostring(name) end
    table.sort(names)
    local sig = table.concat(names, '|')
    if sig == MD.devSig and not (MD.bad and rebuilt) then return end
    MD.devSig, MD.bad = sig, false
    MD.map, MD.ax = {}, {}
    for k in pairs(MD.dir) do MD.dir[k] = nil end          -- (la tabla es la misma: H.axisWatch la mira)
    MD.val, MD.dirList = {}, {}
    local okN, n = pcall(MD.api.refresh)
    n = okN and tonumber(n) or 0
    local byGuid, list = {}, {}
    for i = 1, n do
        local okD, d = pcall(MD.api.device, i)
        if okD and type(d) == 'table' then
            list[#list + 1] = tostring(d.name)
            local g = tostring(d.guid or ''):lower()
            if g ~= '' then byGuid[g] = { i = i, d = d } end
        end
    end
    flush()
    say(string.format('la DLL ve %d mando(s): %s', n, #list > 0 and table.concat(list, ' | ') or 'ninguno'))
    local seen = {}
    for _, name in pairs(H.devById or {}) do
        if not seen[name] then
            seen[name] = true
            local hit = byGuid[guidOf(name)]
            if hit then
                MD.map[name] = hit.i
                MD.st[hit.i] = MD.st[hit.i] or {}
                say(string.format('%s = mando %d de la DLL (ejes %s; %d botones, %d setas)', name, hit.i, tostring(hit.d.axes), tonumber(hit.d.buttons) or 0, tonumber(hit.d.povs) or 0))
            else
                say(name .. ': la DLL no lo encuentra (ese mando seguiria por DCS)')
            end
        end
    end
end

local function axStat(k)
    local a = MD.ax[k]
    if not a then a = { n = 0, sum = 0, max = 0, stuck = 0, stuckMax = 0, cut = 0, other = 0 }; MD.ax[k] = a end
    return a
end

local function summary(force)
    local parts = {}
    for k, a in pairs(MD.ax) do
        if a.n > 0 or a.stuck > 0 or a.cut > 0 or a.other > 0 then
            parts[#parts + 1] = string.format('%s (%s): %d lecturas con valor reciente de DCS, diferencia media %.3f y maxima %.3f; DCS colgado %d veces (la mas larga %.2f s); sueltas del mod con el eje sujeto %d; otras diferencias %d',
                (k:gsub('^.*|', '')), MD.dir[k] and 'lectura directa' or 'por DCS', a.n, a.n > 0 and a.sum / a.n or 0, a.max, a.stuck, a.stuckMax, a.cut, a.other)
        end
    end
    table.sort(parts)
    local sig = table.concat(parts, ' || ')
    if sig == '' or (sig == MD.sumSig and not force) then return end
    MD.sumSig = sig
    for _, p in ipairs(parts) do say('resumen: ' .. p) end
end
H.mandosSummary = function() pcall(summary, true) end

-- un eje pasa a leerse por la DLL cuando se ha visto que da lo mismo que DCS: al menos VAL_N lecturas (12: un gatillo apretado deprisa da unas 10 por pulsacion; con 25 el zoom tardaba minutos) con un valor de DCS
-- reciente, moviendose (VAL_RANGE de recorrido: en el centro cualquier eje coincide) y con una diferencia media pequena
local VAL_N, VAL_RANGE, VAL_DIFF = 12, 0.25, 0.04

-- cada fotograma, despues de H.poll() (los valores de DCS ya estan en H.raw)
function H.mandosTick(now)
    if not load() then return end
    if H.devById ~= MD.devRef or now - MD.chkT >= 2 then MD.chkT = now; match() end
    local okF, fg = pcall(MD.api.foreground)
    if not okF then fg = true end
    if fg ~= MD.fg then
        if MD.fg ~= nil and MD.fgN < 30 then
            MD.fgN = MD.fgN + 1
            say(fg and 'la ventana de DCS vuelve a estar delante' or 'la ventana de DCS ya no esta delante')
        end
        MD.fg = fg
    end
    local useDir = H.cfg.input_source == 'auto'
    for dev, i in pairs(MD.map) do
        local st = MD.st[i]
        local okR, good = pcall(MD.api.read, i, st)
        good = okR and good and true or false
        if not good then MD.bad = true end
        local t = H.raw[dev]
        if good and t and fg then
            for src, v in pairs(t) do
                local idx = AX[src]
                if idx then
                    local k = dev .. '|' .. src
                    local d = st[idx] or 0
                    local a = axStat(k)
                    local hs = H.EV.hist[k]
                    local last = hs and hs[#hs]
                    local direct = MD.dir[k]
                    -- con la lectura directa en uso H.raw ya no es lo que dice DCS: su valor es el ultimo que mando
                    if direct then v = last and last[2] or d end
                    local diff = math.abs(v - d)
                    -- con un valor de DCS de hace menos de 50 ms las dos lecturas deben coincidir: mide nombres, signo y escala
                    if last and now - last[1] <= 0.05 then
                        a.n = a.n + 1; a.sum = a.sum + diff
                        if diff > a.max then a.max = diff end
                        if not MD.val[k] then
                            a.vn = (a.vn or 0) + 1; a.vsum = (a.vsum or 0) + diff
                            if not a.vlo or d < a.vlo then a.vlo = d end
                            if not a.vhi or d > a.vhi then a.vhi = d end
                            if a.vn >= VAL_N and a.vhi - a.vlo >= VAL_RANGE then
                                if a.vsum / a.vn < VAL_DIFF then
                                    MD.val[k] = idx
                                    local dl = MD.dirList[dev]
                                    if not dl then dl = {}; MD.dirList[dev] = dl end
                                    dl[src] = idx
                                    say(string.format('%s de %s: comprobado (%d lecturas iguales a las de DCS, diferencia media %.3f)%s', src, dev, a.vn, a.vsum / a.vn,
                                        useDir and ': desde ahora la camara lo lee directamente del mando' or ' (input_source = ' .. tostring(H.cfg.input_source) .. ': se sigue leyendo por DCS)'))
                                else
                                    if not a.vbad then
                                        a.vbad = true
                                        say(string.format('%s de %s: NO coincide con DCS (diferencia media %.3f en %d lecturas): ese eje sigue por DCS', src, dev, a.vsum / a.vn, a.vn))
                                    end
                                    a.vn, a.vsum, a.vlo, a.vhi = 0, 0, nil, nil
                                end
                            end
                        end
                    end
                    if diff > DIFF_ON then
                        if not a.t0 then a.t0, a.v0, a.said = now, v, false end
                        if not a.said and now - a.t0 >= 0.1 then
                            a.said = true
                            local kind
                            -- H.raw a cero con un ultimo valor de DCS que no lo era: lo ha puesto a cero el mod (axis_release o foco)
                            if not direct and v == 0 and last and math.abs(last[2]) > 0.05 then kind = 'cut'; a.cut = a.cut + 1
                            elseif math.abs(d) < 0.05 then kind = 'stuck'; a.stuck = a.stuck + 1
                            else kind = 'other'; a.other = a.other + 1 end
                            a.kind = kind
                            if MD.logN < LOG_MAX then
                                MD.logN = MD.logN + 1
                                local tail = direct and '; la camara usa la lectura directa: no le afecta' or ''
                                if kind == 'cut' then
                                    say(string.format('el mod ha soltado %s de %s y el mando sigue en %+.3f (suelta indebida)', src, dev, d))
                                elseif kind == 'stuck' then
                                    say(string.format('DCS se quedo en %+.3f en %s de %s y el mando esta en %+.3f (eje colgado; ultimo valor de DCS hace %.2f s%s)',
                                        v, src, dev, d, last and now - last[1] or -1, tail))
                                else
                                    say(string.format('%s de %s: DCS dice %+.3f y el mando esta en %+.3f (ultimo valor de DCS hace %.2f s%s)',
                                        src, dev, v, d, last and now - last[1] or -1, tail))
                                end
                            end
                        end
                    elseif diff < DIFF_OFF and a.t0 then
                        if a.said and a.kind == 'stuck' and now - a.t0 > a.stuckMax then a.stuckMax = now - a.t0 end
                        a.t0, a.said, a.kind = nil, false, nil
                    end
                end
            end
        end
        -- LECTURA DIRECTA (input_source = 'auto'): los ejes comprobados de este mando se ponen en H.raw con su posicion real.
        -- Con otra ventana delante, a cero (DCS tampoco recibe el mando). Si el mando deja de leerse, a cero una vez y vuelve DCS
        local dl = MD.dirList[dev]
        if dl then
            local active = useDir and good
            if active and not t then t = {}; H.raw[dev] = t end
            for src, idx in pairs(dl) do
                local k = dev .. '|' .. src
                if active then
                    t[src] = fg and (st[idx] or 0) or 0
                    MD.dir[k] = true
                elseif MD.dir[k] then
                    MD.dir[k] = nil
                    if t then t[src] = 0 end
                    say(string.format('%s de %s: se deja la lectura directa (%s): vuelve a leerse por DCS', src, dev, useDir and 'el mando no se puede leer' or 'input_source = ' .. tostring(H.cfg.input_source)))
                end
            end
        end
    end
    flush()
    if now - MD.sumT >= 60 then MD.sumT = now; pcall(summary, false) end
end

-- al empezar una mision: cuentas a cero
function H.mandosReset()
    MD.ax, MD.logN, MD.fgN, MD.sumSig = {}, 0, 0, nil
end

end
