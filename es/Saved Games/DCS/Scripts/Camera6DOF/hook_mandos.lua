-- Camera6DOF - hook_mandos.lua   (entorno GUI de DCS; lo carga Scripts\Hooks\Camera6DOF-hook.lua)
-- Hecho por Deliverator. Se puede redistribuir citando la autoria; no se permite su uso comercial sin contacto previo con el autor.
-- Lectura directa de los mandos con c6input.dll (DirectInput): tabla global C6Input. Ver dev/DISENO_ENTRADA_DIRECTA.md.
-- input_source = 'auto': la camara se mueve con la posicion real de cada eje y los botones se leen del mando.
--   EJES: un eje pasa a leerse por la DLL cuando, moviendolo, se ha visto que da lo mismo que DCS (nombres, signo y escala bien).
--     Se escribe en H.raw despues de H.poll(): no se cuelga (no depende de que DCS mande la vuelta al centro) y H.axisWatch no
--     lo toca (MD.dir). Con otra ventana delante vale 0.
--   BOTONES (v0.40.0): un boton de la capa del mod pasa a la DLL cuando dos pulsaciones avisadas por DCS coinciden con lo que
--     lee la DLL (JOY_BTNn = boton n; JOY_BTN_POVp_U/UR/R/DR/D/DL/L/UL = seta p). Desde entonces: se da por PULSADO con el
--     aviso de DCS o con la lectura de la DLL, lo que llegue antes (DCS no pierde un toque mas corto que un fotograma; la DLL
--     no pierde el aviso), y por SOLTADO solo con la DLL (DCS a veces no avisa al cambiar de ventana: boton colgado).
--   LO COMPROBADO SE GUARDA (Config\Camera6DOF_Mandos.lua, por el GUID de cada mando): en el siguiente arranque vale desde el
--     primer fotograma. Un eje guardado que deja de coincidir con DCS vuelve a DCS y se borra de ahi.
--   Si la DLL falla o el mando deja de leerse: ejes a 0 y botones soltados una vez, y todo vuelve por DCS (H.poll, H.axisWatch).
-- Con input_source = 'compare' solo se compara y se anota; con 'dcs' no se carga la DLL.
-- En el log del hook, lineas "entrada directa:": que mando de DCS es cual de la DLL (por el GUID de su nombre), lo que se
-- comprueba, cada vez que DCS se queda con un valor que no es el del mando (eje o boton colgado) y un resumen por eje.
-- H = estado comun del hook y sus modulos (ver Camera6DOF-hook.lua).
return function(H)

local AX = { JOY_X = 1, JOY_Y = 2, JOY_Z = 3, JOY_RX = 4, JOY_RY = 5, JOY_RZ = 6, JOY_SLIDER1 = 7, JOY_SLIDER2 = 8 }
local MD = { tried = false, api = nil, devRef = nil, map = {}, st = {}, ax = {}, logN = 0, fg = nil, fgN = 0, sumT = -1e9, sumSig = nil, devSig = nil, bad = false, chkT = -1e9,
    val = {}, dir = {}, dirList = {},    -- val[k] = eje comprobado (su indice); dir[k] = leido ahora por la DLL; dirList[mando][eje] = indice
    info = {}, guid = {},                -- por mando de DCS: lo que dice la DLL de el (ejes, botones, setas) y su GUID
    btn = {}, btnDev = {}, keyRef = nil, -- botones de la capa del mod: btn[mando|boton], btnDev[mando] = lista
    store = nil, dirty = false, saveT = 0, bstuck = 0 }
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

---------------------------------------------------------------------------
-- Lo comprobado, guardado entre sesiones: Config\Camera6DOF_Mandos.lua
--   return { dll = '1', mandos = { ['<guid>'] = { nombre = '...', ejes = { 'JOY_X', ... }, botones = { 'JOY_BTN1', ... } } } }
---------------------------------------------------------------------------
local function storePath() return H.lfs.writedir() .. 'Config/Camera6DOF_Mandos.lua' end
local function storeLoad()
    if MD.store then return end
    MD.store = {}
    local ok, err = pcall(function()
        local f = io.open(storePath(), 'rb')
        if not f then return end
        local txt = f:read('*a'); f:close()
        local chunk = loadstring(txt or '')
        if not chunk then return end
        setfenv(chunk, {})
        local okC, data = pcall(chunk)
        if not okC or type(data) ~= 'table' or type(data.mandos) ~= 'table' then return end
        if tostring(data.dll) ~= tostring(MD.api.version) then say('Camera6DOF_Mandos.lua es de otra version de la DLL: se vuelve a comprobar todo'); return end
        local n = 0
        for g, e in pairs(data.mandos) do
            if type(g) == 'string' and type(e) == 'table' then
                local it = { nombre = tostring(e.nombre or ''), ejes = {}, botones = {} }
                for _, x in ipairs(type(e.ejes) == 'table' and e.ejes or {}) do if AX[x] then it.ejes[x] = true; n = n + 1 end end
                for _, x in ipairs(type(e.botones) == 'table' and e.botones or {}) do if type(x) == 'string' and x:match('^JOY_BTN[%w_]*$') then it.botones[x] = true; n = n + 1 end end
                MD.store[g:lower()] = it
            end
        end
        if n > 0 then say('Camera6DOF_Mandos.lua: ' .. n .. ' ejes y botones ya comprobados en sesiones anteriores') end
    end)
    if not ok then say('no se pudo leer Camera6DOF_Mandos.lua (' .. tostring(err) .. '): se vuelve a comprobar todo') end
end
local function storeSave()
    MD.dirty = false
    local ok, err = pcall(function()
        local guids = {}
        for g in pairs(MD.store) do guids[#guids + 1] = g end
        table.sort(guids)
        local L = {}
        for _, g in ipairs(guids) do
            local e = MD.store[g]
            local function list(set)
                local o = {}
                for x in pairs(set) do o[#o + 1] = string.format('%q', x) end
                table.sort(o)
                return table.concat(o, ', ')
            end
            L[#L + 1] = string.format('        [%q] = { ["nombre"] = %q, ["ejes"] = { %s }, ["botones"] = { %s } },', g, (e.nombre:gsub('[%c]', ' ')), list(e.ejes), list(e.botones))
        end
        local path = storePath()
        local f = io.open(path .. '.tmp', 'wb')
        if not f then error('no se puede escribir') end
        f:write('-- Camera6DOF: ejes y botones de cada mando que ya se han comprobado con la lectura directa (c6input.dll). Lo escribe el mod.\r\n' ..
            '-- Se puede borrar: se vuelve a comprobar todo al mover cada eje y pulsar cada boton.\r\nreturn {\r\n    ["dll"] = ' .. string.format('%q', tostring(MD.api.version)) ..
            ',\r\n    ["mandos"] = {\r\n' .. table.concat(L, '\r\n') .. '\r\n    },\r\n}\r\n')
        f:close()
        pcall(os.remove, path)
        if not os.rename(path .. '.tmp', path) then error('no se puede renombrar') end
    end)
    if not ok and not MD.saveErr then MD.saveErr = true; say('no se pudo guardar Camera6DOF_Mandos.lua (' .. tostring(err) .. '): lo comprobado vale solo para esta sesion') end
end
local function storeSet(dev, kind, src, on)
    local g = MD.guid[dev]
    if not g or g == '' or not MD.store then return end
    local e = MD.store[g]
    if not e then e = { nombre = dev, ejes = {}, botones = {} }; MD.store[g] = e end
    e.nombre = dev
    if (e[kind][src] or false) ~= (on and true or false) then e[kind][src] = on and true or nil; MD.dirty = true end
end

---------------------------------------------------------------------------
-- Botones: nombre de DCS -> donde esta en el estado que da la DLL
---------------------------------------------------------------------------
local POV = { U = 0, UR = 1, R = 2, DR = 3, D = 4, DL = 5, L = 6, UL = 7 }
local function btnRef(src, d)
    local n = tonumber(src:match('^JOY_BTN(%d+)$'))
    if n then return (n >= 1 and n <= (tonumber(d.buttons) or 0)) and { b = n } or nil end
    local p, dn = src:match('^JOY_BTN_POV(%d)_(%u+)$')
    p = tonumber(p)
    if p and p >= 1 and p <= (tonumber(d.povs) or 0) and POV[dn] then return { pov = p, dir = POV[dn] } end
    return nil
end
local function btnDown(ref, st)
    if ref.b then return (st.b and st.b[ref.b]) == true end
    local a = st.pov and tonumber(st.pov[ref.pov])
    if not a or a < 0 then return false end
    return math.floor((a + 22.5) / 45) % 8 == ref.dir
end
local function btnPress(b, now, byDll) b.held, b.tPress, b.byDll = true, now, byDll; H.onButton(b.dev, b.src, true) end
local function btnRelease(b) b.held = false; H.onButton(b.dev, b.src, false) end
-- los botones de la capa del mod (H.keyByKey la rehace buildLayer): se conserva lo que ya se sabia de cada uno
local function btnRebuild()
    MD.keyRef = H.keyByKey
    local old = MD.btn
    MD.btn, MD.btnDev = {}, {}
    for _, info in pairs(H.keyByKey or {}) do
        local d = MD.info[info.dev]
        local k = info.dev .. '|' .. info.src
        if d and not MD.btn[k] then
            local ref = btnRef(info.src, d)
            if ref then
                local o = old[k]
                local e = MD.store and MD.store[MD.guid[info.dev] or '']
                local b = o or { dev = info.dev, src = info.src, okN = 0, held = false, dir = false, val = (e and e.botones[info.src]) and true or false }
                b.ref = ref
                MD.btn[k] = b
                local l = MD.btnDev[info.dev]
                if not l then l = {}; MD.btnDev[info.dev] = l end
                l[#l + 1] = b
            end
        end
    end
    for k, b in pairs(old) do if not MD.btn[k] and b.dir and b.held then btnRelease(b) end end
end
-- aviso de boton de DCS (H.poll): true = lo lleva este modulo (el boton se lee del mando); false = sigue como siempre
function H.mandosButton(dev, src, down, now)
    local b = MD.btn[dev .. '|' .. src]
    if not b then return false end
    b.evDown, b.evT = down and true or false, now
    if down then b.pend = now end
    if not b.dir then return false end
    -- pulsado: con el aviso de DCS si la DLL no lo ha visto ya. Los avisos de DCS llegan en tandas (~16 ms): uno que llega justo
    -- detras (< 0,1 s) de una pulsacion que ya conto la DLL es esa misma pulsacion, no otra
    if down and not b.held and not (b.byDll and now - (b.tPress or -1e9) < 0.1) then btnPress(b, now, false) end
    return true
end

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
    MD.val, MD.dirList, MD.info, MD.guid = {}, {}, {}, {}
    storeLoad()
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
                MD.info[name] = { axes = ',' .. tostring(hit.d.axes) .. ',', buttons = tonumber(hit.d.buttons) or 0, povs = tonumber(hit.d.povs) or 0 }
                MD.guid[name] = guidOf(name)
                -- lo comprobado en sesiones anteriores vale desde ya
                local e, pre = MD.store[MD.guid[name]], {}
                for src in pairs(e and e.ejes or {}) do
                    if MD.info[name].axes:find(',' .. src .. ',', 1, true) then
                        MD.val[name .. '|' .. src] = AX[src]
                        local dl = MD.dirList[name]
                        if not dl then dl = {}; MD.dirList[name] = dl end
                        dl[src] = AX[src]
                        pre[#pre + 1] = src
                    end
                end
                table.sort(pre)
                say(string.format('%s = mando %d de la DLL (ejes %s; %d botones, %d setas)%s', name, hit.i, tostring(hit.d.axes), tonumber(hit.d.buttons) or 0, tonumber(hit.d.povs) or 0,
                    #pre > 0 and ('; ya comprobados: ' .. table.concat(pre, ' ')) or ''))
            else
                say(name .. ': la DLL no lo encuentra (ese mando sigue por DCS)')
            end
        end
    end
    MD.keyRef = nil            -- los botones se rehacen con los mandos nuevos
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
    local nb, nd = 0, 0
    for _, b in pairs(MD.btn) do nb = nb + 1; if b.dir then nd = nd + 1 end end
    if nb > 0 then say(string.format('resumen: botones: %d de %d leidos del mando; DCS no aviso de soltar %d veces', nd, nb, MD.bstuck)) end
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
        if fg then MD.resync = true end        -- al volver: un boton que ya viene pulsado no cuenta como pulsacion nueva
        MD.fg = fg
    end
    local useDir = H.cfg.input_source == 'auto'
    if H.keyByKey ~= MD.keyRef then btnRebuild() end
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
                        if MD.val[k] then
                            -- un eje ya comprobado (en esta sesion o guardado de otra) se sigue vigilando: si en 40 lecturas seguidas
                            -- con valor reciente de DCS la diferencia media pasa de 0,2, ya no es el mismo eje: vuelve a DCS
                            a.wn = (a.wn or 0) + 1; a.wsum = (a.wsum or 0) + diff
                            if a.wn >= 40 then
                                if a.wsum / a.wn > 0.2 then
                                    say(string.format('%s de %s: YA NO coincide con DCS (diferencia media %.3f en %d lecturas): vuelve a leerse por DCS', src, dev, a.wsum / a.wn, a.wn))
                                    MD.val[k] = nil
                                    if MD.dirList[dev] then MD.dirList[dev][src] = nil end
                                    if MD.dir[k] then MD.dir[k] = nil; t[src] = v end
                                    storeSet(dev, 'ejes', src, false)
                                    a.vn, a.vsum, a.vlo, a.vhi, a.vbad = 0, 0, nil, nil, true
                                end
                                a.wn, a.wsum = 0, 0
                            end
                        else
                            a.vn = (a.vn or 0) + 1; a.vsum = (a.vsum or 0) + diff
                            if not a.vlo or d < a.vlo then a.vlo = d end
                            if not a.vhi or d > a.vhi then a.vhi = d end
                            if a.vn >= VAL_N and a.vhi - a.vlo >= VAL_RANGE then
                                if a.vsum / a.vn < VAL_DIFF then
                                    MD.val[k] = idx
                                    local dl = MD.dirList[dev]
                                    if not dl then dl = {}; MD.dirList[dev] = dl end
                                    dl[src] = idx
                                    storeSet(dev, 'ejes', src, true)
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
        -- BOTONES de este mando que estan en la capa del mod
        local bl = MD.btnDev[dev]
        if bl then
            local active = useDir and good
            for bi = 1, #bl do
                local b = bl[bi]
                local dn = good and fg and btnDown(b.ref, st) or false
                -- comprobar: un aviso de pulsacion de DCS y la DLL con ese boton pulsado, dos veces
                if not b.val and b.pend and good and fg then
                    if dn then
                        b.okN, b.pend = b.okN + 1, nil
                        if b.okN >= 2 then
                            b.val = true
                            storeSet(dev, 'botones', b.src, true)
                            say(string.format('%s de %s: boton comprobado%s', b.src, dev, useDir and ': desde ahora se lee directamente del mando' or ' (input_source = ' .. tostring(H.cfg.input_source) .. ': sigue por DCS)'))
                        end
                    elseif now - b.pend > 0.3 then
                        b.pend = nil
                    end
                end
                if active and b.val then
                    if not b.dir then
                        b.dir = true
                        b.held = dn                        -- se empieza con lo que haya, sin contar pulsacion
                    elseif MD.resync then
                        if b.held and not dn then btnRelease(b) else b.held = dn end
                    elseif dn and not b.held then
                        btnPress(b, now, true)
                    elseif not dn and b.held then
                        btnRelease(b)
                        b.relT = now
                    end
                    -- DCS no aviso de que se solto (el boton colgado): se anota; ya no afecta
                    if b.relT and now - b.relT > 0.5 then
                        if b.evDown and (b.evT or 0) < b.relT then
                            b.evDown = false
                            MD.bstuck = MD.bstuck + 1
                            if MD.logN < LOG_MAX then MD.logN = MD.logN + 1; say(string.format('DCS no aviso de que se solto %s de %s (boton colgado; el mod lo lee del mando: no le afecta)', b.src, dev)) end
                        end
                        b.relT = nil
                    end
                elseif b.dir then
                    b.dir = false
                    if b.held then btnRelease(b) end
                    say(string.format('%s de %s: se deja la lectura directa (%s): vuelve a leerse por DCS', b.src, dev, useDir and 'el mando no se puede leer' or 'input_source = ' .. tostring(H.cfg.input_source)))
                end
            end
        end
    end
    MD.resync = false
    if MD.dirty and now - MD.saveT >= 2 then MD.saveT = now; storeSave() end
    flush()
    if now - MD.sumT >= 60 then MD.sumT = now; pcall(summary, false) end
end

-- al empezar una mision: cuentas a cero
function H.mandosReset()
    MD.ax, MD.logN, MD.fgN, MD.sumSig, MD.bstuck = {}, 0, 0, nil, 0
end

-- si este modulo falla (el hook lo apaga): nada se queda puesto. Ejes leidos del mando a 0, botones soltados y todo vuelve por DCS
function H.mandosPanic()
    for dev, dl in pairs(MD.dirList) do
        local t = H.raw[dev]
        for src in pairs(dl) do if t then t[src] = 0 end end
    end
    for k in pairs(MD.dir) do MD.dir[k] = nil end
    local held = {}
    for _, b in pairs(MD.btn) do if b.dir and b.held then held[#held + 1] = b end; b.dir, b.held = false, false end
    MD.btn, MD.btnDev, MD.dirList, MD.val = {}, {}, {}, {}
    for _, b in ipairs(held) do pcall(H.onButton, b.dev, b.src, false) end
end

end
