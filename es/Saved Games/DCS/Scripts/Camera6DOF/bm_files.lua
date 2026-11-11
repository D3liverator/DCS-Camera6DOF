-- Camera6DOF - bm_files.lua   (motor del mod; lo carga bookmarks.lua)
-- Hecho por Deliverator. Se puede redistribuir citando la autoria; no se permite su uso comercial sin contacto previo con el autor.
-- Archivos de marcadores (formato nativo de DCS) y conversion marcador <-> pose.
-- B = estado comun de bookmarks.lua y sus partes.
return function(B)

    ---------------------------------------------------------------------------
    -- Archivos
    ---------------------------------------------------------------------------
    local BASE = B.lfs.writedir() .. 'Config/View/Bookmarks/'
    local function safeName(s)
        s = tostring(s or ''):gsub('[^%w%-_%.]', '_')
        if s == '' then s = '_' end
        return s
    end
    local function mkdirs()
        for _, d in ipairs({ 'Config', 'Config/View', 'Config/View/Bookmarks', 'Config/View/Bookmarks/CameraObject',
                             'Config/View/Bookmarks/terrains' }) do
            pcall(B.lfs.mkdir, B.lfs.writedir() .. d)
        end
    end
    function B.M.objectPath(name) return BASE .. 'CameraObject/' .. safeName(name) .. '.lua' end
    function B.M.freePath(map) return BASE .. 'terrains/CameraBookmarks' .. safeName(map) .. '.lua' end
    function B.M.oldFreePath(map) return BASE .. 'terrains/Camera6DOF_' .. safeName(map) .. '.lua' end

    local function parseVec(s)
        if type(s) ~= 'string' then return nil end
        local a, b, c = s:match('^%s*(%S+)%s+(%S+)%s+(%S+)%s*$')
        a, b, c = tonumber(a), tonumber(b), tonumber(c)
        if a and b and c and B.finite(a) and B.finite(b) and B.finite(c) then return { x = a, y = b, z = c } end
        return nil
    end
    local function parseEdge(s)
        if type(s) ~= 'string' then return nil end
        local p, d = s:match('%-camera%s+(%S+%s+%S+%s+%S+)%s+%-cameradir%s+(%S+%s+%S+%s+%S+)')
        local pv, dv = parseVec(p), parseVec(d)
        if pv and dv then return pv, dv end
        return nil
    end
    B.M.parseEdge = parseEdge

    -- Lee un archivo de marcadores -> lista (vacia si no existe). Si existe pero no se puede leer: nil, motivo
    -- (para no sobrescribirlo).
    function B.loadList(path)
        local f = io.open(path, 'rb')
        if not f then
            -- v0.16.2: no esta el archivo pero si el temporal de una escritura cortada (DCS se cerro entre borrar el viejo y renombrar):
            -- se recupera (antes se perdian los marcadores y la siguiente escritura pisaba el temporal)
            local t = io.open(path .. '.c6d_tmp', 'rb')
            if not t then return {} end
            t:close()
            local ck = loadfile(path .. '.c6d_tmp')
            if ck and os.rename(path .. '.c6d_tmp', path) then
                if B.log then B.log('marcadores: recuperado ' .. path .. ' de una escritura cortada (.c6d_tmp)') end
            else return {} end
        else f:close() end
        local chunk, err = loadfile(path)
        if not chunk then return nil, err end
        local env = {}
        if setfenv then setfenv(chunk, env) end
        local ok, e2 = pcall(chunk)
        if not ok then return nil, e2 end
        local raw = env.CameraBookmarks
        local list = {}
        if type(raw) == 'table' then
            local keys = {}
            for k in pairs(raw) do if type(k) == 'number' then keys[#keys + 1] = k end end
            table.sort(keys)
            for _, k in ipairs(keys) do
                local e = raw[k]
                if type(e) == 'table' then
                    local it = {
                        name = tostring(e.name or ''), edge_pos = e.edge_pos, fov = tonumber(e.fov),
                        c6d_roll = tonumber(e.c6d_roll), c6d_pos = e.c6d_pos, c6d_dir = e.c6d_dir, c6d_up = e.c6d_up,
                    }
                    -- otros campos que escriba DCS: se conservan tal cual al reescribir el archivo
                    for kk, vv in pairs(e) do
                        if type(kk) == 'string' and it[kk] == nil and kk ~= 'name' and kk ~= 'fov'
                           and (type(vv) == 'string' or type(vv) == 'number' or type(vv) == 'boolean') then
                            it.extra = it.extra or {}
                            it.extra[kk] = vv
                        end
                    end
                    list[#list + 1] = it
                end
            end
        end
        return list
    end
    B.M.loadList = B.loadList

    local function q(s) return '"' .. tostring(s):gsub('[\r\n]', ' '):gsub('[\\"]', '\\%0') .. '"' end
    local function fnum(v) return string.format('%.6f', v) end
    local function fnumShort(v)
        local s = string.format('%.2f', v)
        s = s:gsub('(%.%d-)0+$', '%1'):gsub('%.$', '')
        return s
    end

    function B.writeList(path, list, header)
        mkdirs()
        -- copia de seguridad (una sola vez) de un archivo que no hemos escrito nosotros
        local bak = path .. '.c6d_backup'
        local fo = io.open(path, 'rb')
        if fo then
            local txt = fo:read('*a'); fo:close()
            if txt and not txt:find('Camera6DOF', 1, true) then
                local fb = io.open(bak, 'rb')
                if fb then fb:close() else
                    local fw = io.open(bak, 'wb'); if fw then fw:write(txt); fw:close() end
                end
            end
        end
        header = tostring(header):gsub('[%c]', ' ')
        local out = { '-- Marcadores de camara (' .. header .. '). Escrito por Camera6DOF (Deliverator).\r\nCameraBookmarks = {\r\n' }
        for i, e in ipairs(list) do
            out[#out + 1] = string.format('    [%d] = {\r\n', i)
            if e.edge_pos then out[#out + 1] = '        ["edge_pos"] = ' .. q(e.edge_pos) .. ',\r\n' end
            if e.c6d_pos then out[#out + 1] = '        ["c6d_pos"] = ' .. q(e.c6d_pos) .. ',\r\n' end
            if e.c6d_dir then out[#out + 1] = '        ["c6d_dir"] = ' .. q(e.c6d_dir) .. ',\r\n' end
            if e.c6d_up then out[#out + 1] = '        ["c6d_up"] = ' .. q(e.c6d_up) .. ',\r\n' end
            out[#out + 1] = '        ["name"] = ' .. q(e.name) .. ',\r\n'
            if e.fov then out[#out + 1] = '        ["fov"] = ' .. fnumShort(e.fov) .. ',\r\n' end
            if e.extra then
                local ks = {}
                for kk in pairs(e.extra) do ks[#ks + 1] = kk end
                table.sort(ks)
                for _, kk in ipairs(ks) do
                    local vv = e.extra[kk]
                    local lit = type(vv) == 'string' and q(vv) or tostring(vv)
                    if type(vv) == 'number' then lit = string.format('%.10g', vv) end
                    out[#out + 1] = '        [' .. q(kk) .. '] = ' .. lit .. ',\r\n'
                end
            end
            out[#out + 1] = '    }' .. (i < #list and ',' or '') .. '\r\n'
        end
        out[#out + 1] = '}\r\n'
        local txt = table.concat(out)
        -- se escribe primero en un temporal y luego se sustituye: si DCS se cierra a mitad, el archivo de marcadores no se
        -- queda cortado (un archivo ilegible ya no se toca, asi que se perderian todos los marcadores de ese mapa / unidad)
        local tmp = path .. '.c6d_tmp'
        local tmpOk = false
        local ft = io.open(tmp, 'wb')
        if ft then
            local okW = pcall(ft.write, ft, txt)
            ft:close()
            if okW then
                local chk = io.open(tmp, 'rb')
                local back = chk and chk:read('*a'); if chk then chk:close() end
                tmpOk = (back == txt)
            end
            if tmpOk then
                -- en Windows, os.rename no sustituye un archivo que ya existe: el viejo se aparta (.c6d_old) en vez de borrarlo, y solo
                -- se borra cuando el nuevo ya esta en su sitio (v0.16.2: si DCS se cerraba entre medias, se perdia todo)
                local old = path .. '.c6d_old'
                pcall(os.remove, old)
                local moved = os.rename(path, old)
                if os.rename(tmp, path) then pcall(os.remove, old); return true end
                if moved then os.rename(old, path) end
            else
                pcall(os.remove, tmp)
            end
        end
        local f, err = io.open(path, 'wb')                    -- sin temporal, o no se pudo renombrar
        if not f then return false, err end                   -- (si habia temporal bueno, se queda: no se pierde nada)
        f:write(txt); f:close()
        if tmpOk then pcall(os.remove, tmp) end
        return true
    end

    ---------------------------------------------------------------------------
    -- Marcador <-> pose (p en metros; F, U unitarios) en el sistema de referencia de cada tipo
    ---------------------------------------------------------------------------
    local function refUp(F)
        return B.unit(B.sub({ x = 0, y = 1, z = 0 }, B.scale(F, F.y))) or B.unit(B.sub({ x = 1, y = 0, z = 0 }, B.scale(F, F.x)))
    end
    function B.entryFromObject(name, lp, lF, lU, fov)
        local ref = refUp(lF)
        -- formato nativo de DCS: sin alabeo (edge_pos solo guarda posicion y direccion)
        local e = {
            name = name, fov = fov,
            edge_pos = string.format('-camera %s %s %s -cameradir %s %s %s',
                fnum(lp.x / 1000), fnum(lp.y / 1000), fnum(lp.z / 1000), fnum(lF.x), fnum(lF.y), fnum(lF.z)),
        }
        return e
    end
    function B.poseFromObjectEntry(e)
        local p, d = parseEdge(e.edge_pos)
        if not p then return nil end
        local F = B.unit(d)
        if not F then return nil end
        local U = refUp(F)
        if not U then return nil end
        return { p = B.scale(p, 1000), F = F, U = U }
    end
    local function vstr(v) return string.format('%s %s %s', fnum(v.x), fnum(v.y), fnum(v.z)) end
    -- F11 en formato nativo de DCS: "-camera x y z -cameradir dx dy dz", posicion en KILOMETROS (coordenadas del mundo)
    local function edgeFree(p, F)
        return string.format('-camera %s %s %s -cameradir %s %s %s', fnum(p.x / 1000), fnum(p.y / 1000), fnum(p.z / 1000), fnum(F.x), fnum(F.y), fnum(F.z))
    end
    local function levelUp(F)                       -- 'arriba' sin alabeo para una direccion
        return B.unit(B.sub({ x = 0, y = 1, z = 0 }, B.scale(F, F.y))) or B.unit(B.cross(B.cross(F, { x = 1, y = 0, z = 0 }), F))
    end
    function B.entryFromFree(name, p, F, U, fov)
        return { name = name, fov = fov, edge_pos = edgeFree(p, F) }
    end
    function B.poseFromFreeEntry(e)
        local p, F, U
        if e.edge_pos then
            local pk, dv = parseEdge(e.edge_pos)
            if pk then p, F = B.scale(pk, 1000), B.unit(dv) end
            U = F and levelUp(F)
        else                                        -- formato propio antiguo (metros, con 'arriba')
            p, F, U = parseVec(e.c6d_pos), parseVec(e.c6d_dir), parseVec(e.c6d_up)
            if not (p and F and U) then return nil end
            F = B.unit(F)
            U = F and B.unit(B.sub(U, B.scale(F, B.dot(F, U))))
        end
        if not (p and F and U) then return nil end
        return { p = p, F = F, U = U }
    end
    -- Paso unico del archivo propio antiguo al nativo (se anaden al final y el antiguo se renombra a .migrado)
    function B.migrateFree(map, path, header)
        local old = B.M.oldFreePath(map)
        local fo = io.open(old, 'rb')
        if not fo then return end
        fo:close()
        local olist = B.loadList(old)
        local list = B.loadList(path)
        if not olist or not list then return end
        local added = 0
        for _, e in ipairs(olist) do
            local t = B.poseFromFreeEntry(e)
            if t then list[#list + 1] = { name = e.name, fov = e.fov, edge_pos = edgeFree(t.p, t.F) }; added = added + 1 end
        end
        if added > 0 then
            local ok, werr = B.writeList(path, list, header)
            if not ok then B.log('marcadores: no se pudo escribir ' .. path .. ': ' .. tostring(werr)); return end
        end
        os.remove(old .. '.migrado')
        local okR = os.rename(old, old .. '.migrado')
        B.log(string.format('marcadores: %d marcador(es) de %s pasados al formato nativo de DCS (%s)%s', added, old, path, okR and '' or ' [no se pudo renombrar el antiguo]'))
    end
    B.M.entryFromObject, B.M.poseFromObjectEntry, B.M.entryFromFree, B.M.poseFromFreeEntry = B.entryFromObject, B.poseFromObjectEntry, B.entryFromFree, B.poseFromFreeEntry

end
