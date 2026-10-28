-- Camera6DOF - bookmarks.lua   (entorno Export)
-- Hecho por Deliverator. Se puede redistribuir citando la autoria; no se permite su uso comercial sin contacto previo con el autor.
-- Marcadores de camara: guardar, ir al siguiente / anterior (con transicion suave) y borrar.
--   * Camara libre (F11): Config\View\Bookmarks\terrains\CameraBookmarks<Mapa>.lua, en el formato NATIVO de DCS
--     (edge_pos: posicion en el mundo en km y direccion; sin roll). Un archivo por mapa, el mismo que usa DCS.
--     Los marcadores del formato propio antiguo (terrains\Camera6DOF_<Mapa>.lua, en metros) se pasan solos al nativo.
--   * Object local camera (capa CameraObject): Config\View\Bookmarks\CameraObject\<TipoDeUnidad>.lua, en el formato
--     NATIVO de DCS (edge_pos: posicion en km y direccion, ejes locales del objeto). Un archivo por tipo de unidad.
-- Lo llama export.lua; el hook manda las ordenes por el puente (Camera6DOF_BM).
return function(ctx)
    local lfs = require('lfs')
    local log = ctx.log
    local M = {}

    -- Textos que se muestran en pantalla (modo un jugador) y en el log
    local MSG = {
        saved     = 'Marcador %d guardado: %s',
        goto_     = 'Marcador %d/%d: %s',
        deleted   = 'Marcador borrado: %s (quedan %d)',
        none      = 'No hay marcadores guardados',
        noselect  = 'Ningun marcador seleccionado: ve a uno con siguiente/anterior para borrarlo',
        noobject  = 'No encuentro el objeto al que sigue la camara',
        nocamera  = 'Marcadores: no se puede leer la camara',
        unsupported = 'Los marcadores solo funcionan en la camara libre (F11) y en Object local camera',
        fileerr   = 'Marcadores: no se puede leer o escribir el archivo (mira el log)',
        defname   = 'Marcador %d',
        natnext   = 'Marcador siguiente (DCS)',
        natprev   = 'Marcador anterior (DCS, %d pulsaciones)',
        onlyone   = 'Solo hay un marcador',
        nonear    = 'No hay ningun marcador a menos de 1 m de la camara: ve a uno con siguiente/anterior para borrarlo',
    }
    MSG.viewmsg = 'Vista: %s'
    MSG.navnone = 'No hay otros grupos con el prefijo %s'
    MSG.navnopat = 'Avion anterior: %s (grupo %s) no sigue el patron Prefijo-N y DCS solo sabe ir al siguiente'
    MSG.navarr = 'Avion: %s'
    MSG.navfail = 'No se llego a %s tras %d pulsaciones (ultimo: %s)'
    MSG.navnocmd = 'Falta el comando de DCS "siguiente avion"'
    MSG.navbusy = 'Cambio de avion en curso'
    MSG.navnoobj = 'No encuentro el avion que sigue la camara'
    MSG.hop = 'Grupo %d/%d: %s (%d)'
    MSG.hopone = 'No hay otro grupo de aviones'
    M.MSG = MSG

    ---------------------------------------------------------------------------
    -- Vectores y cuaterniones
    ---------------------------------------------------------------------------
    local function finite(x) return type(x) == 'number' and x == x and x ~= math.huge and x ~= -math.huge end
    local function finiteVec(v) return type(v) == 'table' and finite(v.x) and finite(v.y) and finite(v.z) end
    local function dot(a, b) return a.x * b.x + a.y * b.y + a.z * b.z end
    local function cross(a, b) return { x = a.y * b.z - a.z * b.y, y = a.z * b.x - a.x * b.z, z = a.x * b.y - a.y * b.x } end
    local function scale(a, s) return { x = a.x * s, y = a.y * s, z = a.z * s } end
    local function add(a, b) return { x = a.x + b.x, y = a.y + b.y, z = a.z + b.z } end
    local function sub(a, b) return { x = a.x - b.x, y = a.y - b.y, z = a.z - b.z } end
    local function unit(a)
        local n = math.sqrt(dot(a, a))
        if n < 1e-12 then return nil end
        return scale(a, 1 / n)
    end
    local function rot(v, a, th)
        local c, s = math.cos(th), math.sin(th)
        local k = dot(a, v) * (1 - c)
        local w = cross(a, v)
        return { x = v.x * c + w.x * s + a.x * k, y = v.y * c + w.y * s + a.y * k, z = v.z * c + w.z * s + a.z * k }
    end
    -- Base ortonormal (adelante F, arriba U) -> cuaternion; la derecha es F x U
    local function toQuat(F, U)
        local R = cross(F, U)
        local m00, m10, m20 = F.x, F.y, F.z
        local m01, m11, m21 = U.x, U.y, U.z
        local m02, m12, m22 = R.x, R.y, R.z
        local tr = m00 + m11 + m22
        local w, x, y, z
        if tr > 0 then
            local s = math.sqrt(tr + 1) * 2
            w = 0.25 * s; x = (m21 - m12) / s; y = (m02 - m20) / s; z = (m10 - m01) / s
        elseif m00 > m11 and m00 > m22 then
            local s = math.sqrt(1 + m00 - m11 - m22) * 2
            w = (m21 - m12) / s; x = 0.25 * s; y = (m01 + m10) / s; z = (m02 + m20) / s
        elseif m11 > m22 then
            local s = math.sqrt(1 + m11 - m00 - m22) * 2
            w = (m02 - m20) / s; x = (m01 + m10) / s; y = 0.25 * s; z = (m12 + m21) / s
        else
            local s = math.sqrt(1 + m22 - m00 - m11) * 2
            w = (m10 - m01) / s; x = (m02 + m20) / s; y = (m12 + m21) / s; z = 0.25 * s
        end
        local n = math.sqrt(w * w + x * x + y * y + z * z)
        return { w = w / n, x = x / n, y = y / n, z = z / n }
    end
    local function fromQuat(q)
        local w, x, y, z = q.w, q.x, q.y, q.z
        local F = { x = 1 - 2 * (y * y + z * z), y = 2 * (x * y + w * z), z = 2 * (x * z - w * y) }
        local U = { x = 2 * (x * y - w * z), y = 1 - 2 * (x * x + z * z), z = 2 * (y * z + w * x) }
        return F, U
    end
    local function slerp(a, b, t)
        local d = a.w * b.w + a.x * b.x + a.y * b.y + a.z * b.z
        local bw, bx, by, bz = b.w, b.x, b.y, b.z
        if d < 0 then d = -d; bw, bx, by, bz = -bw, -bx, -by, -bz end
        local s0, s1
        if d > 0.9995 then
            s0, s1 = 1 - t, t
        else
            local th = math.acos(d)
            local sn = math.sin(th)
            s0, s1 = math.sin((1 - t) * th) / sn, math.sin(t * th) / sn
        end
        local q = { w = a.w * s0 + bw * s1, x = a.x * s0 + bx * s1, y = a.y * s0 + by * s1, z = a.z * s0 + bz * s1 }
        local n = math.sqrt(q.w * q.w + q.x * q.x + q.y * q.y + q.z * q.z)
        return { w = q.w / n, x = q.x / n, y = q.y / n, z = q.z / n }
    end
    M.toQuat, M.fromQuat, M.slerp = toQuat, fromQuat, slerp

    ---------------------------------------------------------------------------
    -- Archivos
    ---------------------------------------------------------------------------
    local BASE = lfs.writedir() .. 'Config/View/Bookmarks/'
    local function safeName(s)
        s = tostring(s or ''):gsub('[^%w%-_%.]', '_')
        if s == '' then s = '_' end
        return s
    end
    local function mkdirs()
        for _, d in ipairs({ 'Config', 'Config/View', 'Config/View/Bookmarks', 'Config/View/Bookmarks/CameraObject',
                             'Config/View/Bookmarks/terrains' }) do
            pcall(lfs.mkdir, lfs.writedir() .. d)
        end
    end
    function M.objectPath(name) return BASE .. 'CameraObject/' .. safeName(name) .. '.lua' end
    function M.freePath(map) return BASE .. 'terrains/CameraBookmarks' .. safeName(map) .. '.lua' end
    function M.oldFreePath(map) return BASE .. 'terrains/Camera6DOF_' .. safeName(map) .. '.lua' end

    local function parseVec(s)
        if type(s) ~= 'string' then return nil end
        local a, b, c = s:match('^%s*(%S+)%s+(%S+)%s+(%S+)%s*$')
        a, b, c = tonumber(a), tonumber(b), tonumber(c)
        if a and b and c and finite(a) and finite(b) and finite(c) then return { x = a, y = b, z = c } end
        return nil
    end
    local function parseEdge(s)
        if type(s) ~= 'string' then return nil end
        local p, d = s:match('%-camera%s+(%S+%s+%S+%s+%S+)%s+%-cameradir%s+(%S+%s+%S+%s+%S+)')
        local pv, dv = parseVec(p), parseVec(d)
        if pv and dv then return pv, dv end
        return nil
    end
    M.parseEdge = parseEdge

    -- Lee un archivo de marcadores -> lista (vacia si no existe). Si existe pero no se puede leer: nil, motivo
    -- (para no sobrescribirlo).
    local function loadList(path)
        local f = io.open(path, 'rb')
        if not f then return {} end
        f:close()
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
    M.loadList = loadList

    local function q(s) return '"' .. tostring(s):gsub('[\r\n]', ' '):gsub('[\\"]', '\\%0') .. '"' end
    local function fnum(v) return string.format('%.6f', v) end
    local function fnumShort(v)
        local s = string.format('%.2f', v)
        s = s:gsub('(%.%d-)0+$', '%1'):gsub('%.$', '')
        return s
    end

    local function writeList(path, list, header)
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
                pcall(os.remove, path)                         -- en Windows, os.rename no sustituye un archivo que ya existe
                if os.rename(tmp, path) then return true end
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
    -- Objetos del mundo (Object local camera sigue a un objeto)
    ---------------------------------------------------------------------------
    -- La lista de objetos del mundo se pide como mucho una vez por fotograma (M.newFrame la invalida): en un fotograma la
    -- piden varias funciones (seguimiento, datos de vista para el control remoto, marcadores) y en misiones grandes es cara.
    local objCache, frameNo = nil, 0
    function M.newFrame() frameNo = frameNo + 1 end
    local function eachObject(fn)
        if type(LoGetWorldObjects) ~= 'function' then return false end
        local objs
        if objCache and objCache.f == frameNo and ctx.now() - objCache.t < 0.1 then
            objs = objCache.objs
        else
            local ok, o = pcall(LoGetWorldObjects)
            if not ok or type(o) ~= 'table' then objCache = nil; return false end
            objs = o
            objCache = { f = frameNo, t = ctx.now(), objs = objs }
        end
        for k, v in pairs(objs) do
            if type(v) == 'table' and v.Position == nil and next(v) ~= nil and type(select(2, next(v))) == 'table' then
                for k2, v2 in pairs(v) do fn(k2, v2) end      -- agrupado por categoria
            else
                fn(k, v)
            end
        end
        return true
    end
    local function snapshotGet(id)
        local found
        eachObject(function(k, o) if k == id then found = o end end)
        return found
    end
    -- LoGetObjectById es mucho mas barato que pedir todos los objetos del mundo. La primera vez se comprueba que
    -- devuelve lo mismo que la lista completa (nombre, posicion y orientacion); si no, se usa siempre la lista.
    local byId = 'untested'             -- 'ok' | 'bad' | 'untested'
    local function usableObject(o)
        return type(o) == 'table' and type(o.Name) == 'string' and finiteVec(o.Position)
            and (type(o.PositionAsMatrix) == 'table' or (tonumber(o.Heading) and tonumber(o.Pitch) and tonumber(o.Bank))) and true or false
    end
    local function probeById(id, ref)
        -- ref = el objeto segun la lista completa; se compara y se mide el coste de las dos vias
        local ok, o = pcall(LoGetObjectById, id)
        local fields = {}
        if ok and type(o) == 'table' then for k in pairs(o) do fields[#fields + 1] = tostring(k) end end
        table.sort(fields)
        local same = ok and usableObject(o) and ref ~= nil and o.Name == ref.Name
        local d = 0
        if same then d = math.sqrt(dot(sub(o.Position, ref.Position), sub(o.Position, ref.Position))); same = d < 1 end
        local N, t0 = 20, os.clock()
        for _ = 1, N do pcall(LoGetObjectById, id) end
        local tById = (os.clock() - t0) / N * 1000
        local count = 0
        t0 = os.clock()
        for _ = 1, 5 do count = 0; M.newFrame(); eachObject(function() count = count + 1 end) end
        local tAll = (os.clock() - t0) / 5 * 1000
        byId = same and 'ok' or 'bad'
        log(string.format('marcadores: LoGetObjectById %s | campos: %s | diferencia de posicion con la lista: %.2f m | coste por llamada: %.3f ms frente a %.3f ms de la lista (%d objetos)',
            same and 'VALIDO (se usa)' or 'NO valido (se usa la lista completa)', table.concat(fields, ','), d, tById, tAll, count))
    end
    local function getObject(id)
        if byId ~= 'bad' and type(LoGetObjectById) == 'function' then
            if byId == 'untested' then
                local ref = snapshotGet(id)
                if ref then probeById(id, ref); return ref end
                return nil
            end
            local ok, o = pcall(LoGetObjectById, id)
            if ok and usableObject(o) then return o end
        end
        return snapshotGet(id)
    end
    local function nearest(camP, skip)
        local best, bid, bd = nil, nil, 1e30
        eachObject(function(k, o)
            if k == skip then return end
            if type(o) ~= 'table' or type(o.Name) ~= 'string' or not finiteVec(o.Position) then return end
            local t = o.Type
            if type(t) == 'table' and t.level1 == 4 then return end     -- armas: no
            local d = dot(sub(o.Position, camP), sub(o.Position, camP))
            if d < bd then best, bid, bd = o, k, d end
        end)
        return bid, best, math.sqrt(bd)
    end

    -- Sistema de ejes del objeto (x adelante, y arriba, z derecha), todo en ejes del mundo
    local warnedFrame = false
    local function objFrame(o)
        local m = o.PositionAsMatrix
        local F, U
        if type(m) == 'table' and finiteVec(m.x) and finiteVec(m.y) then
            F = unit(m.x)
            U = F and unit(sub(m.y, scale(F, dot(F, m.y))))
        end
        local h, p, b = tonumber(o.Heading), tonumber(o.Pitch), tonumber(o.Bank)
        local F2, U2
        if h and p and b and finite(h) and finite(p) and finite(b) then
            F2 = { x = math.cos(p) * math.cos(h), y = math.sin(p), z = math.cos(p) * math.sin(h) }
            local up = unit(sub({ x = 0, y = 1, z = 0 }, scale(F2, F2.y))) or { x = 1, y = 0, z = 0 }
            U2 = rot(up, F2, b)
        end
        if F and F2 and not warnedFrame and dot(F, F2) < 0.99 then
            warnedFrame = true
            log(string.format('AVISO marcadores: PositionAsMatrix y Heading/Pitch/Bank no coinciden (adelante %.2f/%.2f/%.2f vs %.2f/%.2f/%.2f); se usa la matriz',
                F.x, F.y, F.z, F2.x, F2.y, F2.z))
        end
        if not F then F, U = F2, U2 end
        if not F or not U then return nil end
        if not finiteVec(o.Position) then return nil end
        return { p = o.Position, x = F, y = U, z = cross(F, U) }
    end
    M.objFrame = objFrame

    local function worldToLocal(fr, p, F, U)
        local d = sub(p, fr.p)
        local function L(v) return { x = dot(v, fr.x), y = dot(v, fr.y), z = dot(v, fr.z) } end
        return L(d), L(F), L(U)
    end
    local function localToWorld(fr, lp, lF, lU)
        local function W(v) return add(add(scale(fr.x, v.x), scale(fr.y, v.y)), scale(fr.z, v.z)) end
        return add(fr.p, W(lp)), W(lF), W(lU)
    end
    M.worldToLocal, M.localToWorld = worldToLocal, localToWorld

    ---------------------------------------------------------------------------
    -- Marcador <-> pose (p en metros; F, U unitarios) en el sistema de referencia de cada tipo
    ---------------------------------------------------------------------------
    local function refUp(F)
        return unit(sub({ x = 0, y = 1, z = 0 }, scale(F, F.y))) or unit(sub({ x = 1, y = 0, z = 0 }, scale(F, F.x)))
    end
    local function entryFromObject(name, lp, lF, lU, fov)
        local ref = refUp(lF)
        -- formato nativo de DCS: sin alabeo (edge_pos solo guarda posicion y direccion)
        local e = {
            name = name, fov = fov,
            edge_pos = string.format('-camera %s %s %s -cameradir %s %s %s',
                fnum(lp.x / 1000), fnum(lp.y / 1000), fnum(lp.z / 1000), fnum(lF.x), fnum(lF.y), fnum(lF.z)),
        }
        return e
    end
    local function poseFromObjectEntry(e)
        local p, d = parseEdge(e.edge_pos)
        if not p then return nil end
        local F = unit(d)
        if not F then return nil end
        local U = refUp(F)
        if not U then return nil end
        return { p = scale(p, 1000), F = F, U = U }
    end
    local function vstr(v) return string.format('%s %s %s', fnum(v.x), fnum(v.y), fnum(v.z)) end
    -- F11 en formato nativo de DCS: "-camera x y z -cameradir dx dy dz", posicion en KILOMETROS (coordenadas del mundo)
    local function edgeFree(p, F)
        return string.format('-camera %s %s %s -cameradir %s %s %s', fnum(p.x / 1000), fnum(p.y / 1000), fnum(p.z / 1000), fnum(F.x), fnum(F.y), fnum(F.z))
    end
    local function levelUp(F)                       -- 'arriba' sin alabeo para una direccion
        return unit(sub({ x = 0, y = 1, z = 0 }, scale(F, F.y))) or unit(cross(cross(F, { x = 1, y = 0, z = 0 }), F))
    end
    local function entryFromFree(name, p, F, U, fov)
        return { name = name, fov = fov, edge_pos = edgeFree(p, F) }
    end
    local function poseFromFreeEntry(e)
        local p, F, U
        if e.edge_pos then
            local pk, dv = parseEdge(e.edge_pos)
            if pk then p, F = scale(pk, 1000), unit(dv) end
            U = F and levelUp(F)
        else                                        -- formato propio antiguo (metros, con 'arriba')
            p, F, U = parseVec(e.c6d_pos), parseVec(e.c6d_dir), parseVec(e.c6d_up)
            if not (p and F and U) then return nil end
            F = unit(F)
            U = F and unit(sub(U, scale(F, dot(F, U))))
        end
        if not (p and F and U) then return nil end
        return { p = p, F = F, U = U }
    end
    -- Paso unico del archivo propio antiguo al nativo (se anaden al final y el antiguo se renombra a .migrado)
    local function migrateFree(map, path, header)
        local old = M.oldFreePath(map)
        local fo = io.open(old, 'rb')
        if not fo then return end
        fo:close()
        local olist = loadList(old)
        local list = loadList(path)
        if not olist or not list then return end
        local added = 0
        for _, e in ipairs(olist) do
            local t = poseFromFreeEntry(e)
            if t then list[#list + 1] = { name = e.name, fov = e.fov, edge_pos = edgeFree(t.p, t.F) }; added = added + 1 end
        end
        if added > 0 then
            local ok, werr = writeList(path, list, header)
            if not ok then log('marcadores: no se pudo escribir ' .. path .. ': ' .. tostring(werr)); return end
        end
        os.remove(old .. '.migrado')
        local okR = os.rename(old, old .. '.migrado')
        log(string.format('marcadores: %d marcador(es) de %s pasados al formato nativo de DCS (%s)%s', added, old, path, okR and '' or ' [no se pudo renombrar el antiguo]'))
    end
    M.entryFromObject, M.poseFromObjectEntry, M.entryFromFree, M.poseFromFreeEntry = entryFromObject, poseFromObjectEntry, entryFromFree, poseFromFreeEntry

    ---------------------------------------------------------------------------
    -- Estado
    ---------------------------------------------------------------------------
    local objId, pendingPick = nil, nil
    local watching, lastWatch, prevLp, JUMP = false, -1e9, nil, 150     -- JUMP: metros entre dos lecturas que delatan un cambio de objeto
    local idx = {}              -- clave de archivo -> marcador actual
    local curMap = nil          -- mapa de la mision (lo manda el hook con cada orden de marcador)
    local objLast = {}          -- vista de objeto: ultimo marcador en el que se vio la camara (por tipo de unidad)
    local tr = nil              -- transicion en curso
    local queue, run = {}, nil  -- ordenes pendientes del hook / su ejecutor
    local notifyFn = function() end
    function M.setNotify(fn) notifyFn = fn end

    local function readCamera()
        if type(LoGetCameraPosition) ~= 'function' then return nil end
        local cam = LoGetCameraPosition()
        if type(cam) ~= 'table' or not (finiteVec(cam.p) and finiteVec(cam.x) and finiteVec(cam.y) and finiteVec(cam.z)) then return nil end
        local F = unit(cam.x)
        local U = F and unit(sub(cam.y, scale(F, dot(F, cam.y))))
        if not F or not U then return nil end
        local hand = (dot(cam.z, cross(F, U)) >= 0) and 1 or -1
        return cam, F, U, hand
    end
    local wrote = false             -- la camara la ha colocado este modulo (lo consulta export.lua)
    local shakeOff = nil            -- vaiven de la camara en mano aplicado ahora (export.lua): no cuenta como posicion de la camara
    function M.setShakeOffset(o) shakeOff = o end
    function M.takeWrote() local w = wrote; wrote = false; return w end
    local function applyPose(cam, hand, p, F, U)
        F = unit(F)
        U = F and unit(sub(U, scale(F, dot(F, U))))
        if not (F and U and finiteVec(p) and finiteVec(F) and finiteVec(U)) then return false end
        cam.p, cam.x, cam.y, cam.z = p, F, U, scale(cross(F, U), hand)
        LoSetCameraPosition(cam)
        wrote = true
        return true
    end

    -- Vistas y navegacion entre aviones por nombre de grupo (Prefijo-N)
    -- 'view': pulsa una vez el comando nativo de DCS de una vista. 'acnext' / 'acprev': va al avion siguiente / anterior del
    -- mismo prefijo en orden numerico de N, pulsando el comando nativo "siguiente avion" hasta que la camara siga al grupo destino.
    local nav = nil        -- { target, prefix, codeN, codeP, dir, gap, nextT, presses, max, last }
    local function groupInfo(o)
        local g = o.GroupName
        if type(g) ~= 'string' or g == '' then g = o.UnitName end
        if type(g) ~= 'string' or g == '' then return nil end
        local pre, n = g:match('^(.-)%-(%d+)$')
        if pre and pre ~= '' then return g, pre, tonumber(n) end
        return g, nil, nil
    end
    local function camNearest()
        local cam = readCamera()
        if not cam then return nil end
        local id, o, d = nearest(cam.p)
        return id, o, d
    end
    local function navTargetGroup(pre, curN, dir)
        local seen, list = {}, {}
        eachObject(function(k, o)
            if type(o) ~= 'table' or not finiteVec(o.Position) then return end
            local t = o.Type
            if type(t) == 'table' and t.level1 == 4 then return end
            local g, p, n = groupInfo(o)
            if p == pre and n and not seen[g] then seen[g] = true; list[#list + 1] = { g = g, n = n } end
        end)
        table.sort(list, function(a, b) if a.n ~= b.n then return a.n < b.n end return a.g < b.g end)
        local best
        if dir > 0 then
            for _, e in ipairs(list) do if e.n > curN then best = e; break end end
            best = best or list[1]
        else
            for i = #list, 1, -1 do if list[i].n < curN then best = list[i]; break end end
            best = best or list[#list]
        end
        return best, #list
    end
    -- after: comando que se pulsa una vez al terminar (llegar o rendirse). En la vista de objeto (Ctrl der.+F2) se navega con F2,
    -- porque alli volver a pulsar Ctrl der.+F2 recorre los marcadores del avion actual, y al final se vuelve a la vista de objeto
    local function navFinish()
        local a = nav and nav.after
        nav = nil
        if a and ctx.command then M.ownT = ctx.now(); pcall(ctx.command, a); log('navegacion: vuelta a la vista de origen (comando ' .. tostring(a) .. ')') end
    end
    local function navStart(dir, codeN, codeP, gap, maxn, after)
        if nav then notifyFn(MSG.navbusy); return end
        codeN, codeP = tonumber(codeN), tonumber(codeP)
        after = tonumber(after); if not after or after <= 0 then after = nil end
        if not codeN or codeN <= 0 then notifyFn(MSG.navnocmd); log('navegacion: falta el comando "siguiente avion"'); return end
        if not codeP or codeP <= 0 then codeP = nil end
        gap = tonumber(gap); if not gap or not finite(gap) then gap = 0.4 end
        if gap < 0.05 then gap = 0.05 elseif gap > 3 then gap = 3 end
        maxn = math.floor(tonumber(maxn) or 60); if maxn < 1 then maxn = 1 elseif maxn > 500 then maxn = 500 end
        local id, o, d = camNearest()
        if not o then notifyFn(MSG.navnoobj); return end
        local g, pre, n = groupInfo(o)
        if not pre then
            -- el grupo no sigue el patron Prefijo-N: se pasa al siguiente en el orden de DCS (una pulsacion)
            local code = (dir < 0 and codeP) or codeN
            if dir < 0 and not codeP then
                local t = ctx.now()
                if t - (M._nopatT or -1e9) >= 5 then M._nopatT = t; notifyFn(string.format(MSG.navnopat, tostring(o.UnitName or o.Name), tostring(g))) end
                return
            end
            if ctx.command then M.ownT = ctx.now(); pcall(ctx.command, code) end
            log('navegacion: ' .. tostring(g) .. ' no sigue el patron Prefijo-N; una pulsacion del comando ' .. tostring(code) .. ' (orden de DCS)')
            if after then nav = { after = after, target = '', code = code, gap = gap, nextT = ctx.now() + gap, presses = 0, max = 0, last = g, once = true } end
            return
        end
        local tg, count = navTargetGroup(pre, n, dir)
        if not tg or tg.g == g then notifyFn(string.format(MSG.navnone, pre)); return end
        local code = (dir < 0 and codeP) or codeN
        nav = { target = tg.g, prefix = pre, code = code, gap = gap, nextT = 0, presses = 0, max = maxn, last = g, after = after }
        log(string.format('navegacion: de %s (id %s, %.1f m) a %s (%d grupos con prefijo %s), comando %d', g, tostring(id), d or 0, tg.g, count, pre, code))
        M.step(ctx.now())
    end
    local function navTick(now)
        if not nav or now < nav.nextT then return end
        if nav.once then navFinish(); return end
        local id, o = camNearest()
        local g = o and groupInfo(o)
        if g then nav.last = g end
        if g == nav.target then
            log(string.format('navegacion: llegado a %s tras %d pulsaciones', g, nav.presses))
            notifyFn(string.format(MSG.navarr, g), nil, 0)
            navFinish()
            return
        end
        if nav.presses >= nav.max then
            log(string.format('navegacion: no se llego a %s tras %d pulsaciones (ultimo: %s)', nav.target, nav.presses, tostring(nav.last)))
            notifyFn(string.format(MSG.navfail, nav.target, nav.presses, tostring(nav.last)), nil, 0)
            navFinish()
            return
        end
        if ctx.command then M.ownT = ctx.now(); pcall(ctx.command, nav.code) end
        nav.presses = nav.presses + 1
        nav.nextT = now + nav.gap
        log(string.format('navegacion: pulsacion %d (ahora %s, destino %s)', nav.presses, tostring(nav.last), nav.target))
    end

    -- Seguimiento de objetivo (solo aviones y helicopteros, nunca unidades terrestres): grupo de aviones cercanos entre si (enlace simple:
    -- cada avion a menos de 'radius' m de otro del grupo) y la camara apunta a su centro. La pertenencia se recalcula cada 0.5 s; la
    -- posicion, en cada llamada.
    -- Eleccion del objetivo:
    --   * F11 (camara libre): el avion con menor "distancia prevista" a la camara en los proximos 'approach' segundos (con la velocidad
    --     estimada de cada avion): los que se acercan cuentan como mas cerca de lo que estan y los que se alejan, como mas lejos. Asi se
    --     prefiere el grupo que va a entrar en la caja de exhibicion frente al que ya sale.
    --   * F2 y vista de objeto: el grupo del avion mas cercano (el que se esta viendo).
    --   * Con distancias parecidas se mantiene el objetivo actual: solo se cambia si el otro esta claramente mas cerca ('switch_margin' %)
    --     y el actual lleva al menos 'dwell' segundos.
    --   * "Avion siguiente/anterior" en F11 fija un grupo durante 'hop_hold' s; con el seguimiento fijo (sticky) se queda fijado.
    local trk = { ids = nil, seed = nil, nextT = 0, point = nil, members = nil, name = nil, hist = {}, view = 'ext', seedT = -1e9 }   -- view: igual que extLayer = 'none' al cargar
    local trackApproach, trackMargin, trackHopHold = 4, 0.25, 10
    local function d2(a, b) local d = sub(a, b); return dot(d, d) end
    local function idSig(ids)
        local t = {}
        for i, id in ipairs(ids) do t[i] = tostring(id) end
        table.sort(t)
        return table.concat(t, ',')
    end
    local function trackRefresh(camP, radius, now)
        now = now or ctx.now()
        local list = {}
        eachObject(function(k, o)
            if type(o) ~= 'table' or type(o.Name) ~= 'string' or not finiteVec(o.Position) then return end
            local t = o.Type
            if not (type(t) == 'table' and t.level1 == 1) then return end   -- solo aeronaves (level1 = 1: aviones y helicopteros; 2 = terrestres)
            list[#list + 1] = { id = k, p = o.Position, name = o.Name }
        end)
        if #list == 0 then trk.ids, trk.members, trk.seed = nil, nil, nil; return end
        -- velocidades estimadas entre refrescos, para predecir la distancia
        local hist, newHist = trk.hist or {}, {}
        local function vel(h, p)
            if not h then return nil end
            local dt = now - h.t
            if dt < 0.05 then return h.v, true end
            if dt > 3 then return nil end
            local raw = scale(sub(p, h.p), 1 / dt)
            return h.v and add(scale(h.v, 0.5), scale(raw, 0.5)) or raw
        end
        for _, e in ipairs(list) do
            local h = hist[e.id]
            local v, keep = vel(h, e.p)
            e.v = v
            newHist[e.id] = keep and h or { p = e.p, t = now, v = v }
        end
        trk.hist = newHist
        local T = (trk.view == 'free') and trackApproach or 0
        local function score(e)
            local r = sub(e.p, camP)
            local d = math.sqrt(dot(r, r))
            if T <= 0 or not e.v or d < 1 then return d end
            local v = e.v                                            -- velocidad del avion (la camara se mueve a mano: no cuenta)
            local vv = dot(v, v)
            if vv < 4 then return d end                              -- casi quieto
            local rv = dot(r, v)                                     -- < 0: se acerca
            local dpred = d + rv / d * T                             -- distancia si sigue con la misma velocidad radial
            local tca = -rv / vv
            if tca < 0 then tca = 0 elseif tca > T then tca = T end
            local c = add(r, scale(v, tca))
            return math.max(dpred, math.sqrt(dot(c, c)))             -- nunca menos que el punto de maximo acercamiento
        end
        local best, prev
        for _, e in ipairs(list) do
            e.s = score(e)
            if not best or e.s < best.s then best = e end
            if e.id == trk.seed then prev = e end
        end
        local forced
        if trk.force then
            if trk.forceUntil and now >= trk.forceUntil then
                trk.force, trk.forceUntil = nil, nil                 -- fin del grupo fijado por "avion siguiente": vuelve la eleccion automatica
            else
                for _, e in ipairs(list) do if e.id == trk.force then forced = e; break end end
                if not forced then trk.force, trk.forceUntil = nil, nil end
            end
        end
        local seed = forced or best
        if not forced and prev and trk.members then
            local curS = prev.s
            for _, e in ipairs(list) do if trk.members[e.id] and e.s < curS then curS = e.s end end
            local dwell = (trk.view == 'free') and 2 or 0.5
            if trk.members[best.id] or tr then seed = prev                            -- el mejor ya es del grupo actual / transicion en curso
            elseif now - trk.seedT < dwell then seed = prev                           -- recien elegido: no se cambia todavia
            elseif best.s >= curS * (1 - trackMargin) then seed = prev end            -- no esta claramente mejor: se mantiene
        end
        if trk.sticky and not forced then trk.force, trk.forceUntil = seed.id, nil end   -- seguimiento fijo: el primer objetivo se queda
        -- grupo con histeresis: un avion entra a 'radius' m de otro del grupo y solo sale al pasar de 1.3 x radius
        local same = (seed.id == trk.seed) and trk.members
        local r2, rOut2 = radius * radius, (radius * 1.3) ^ 2
        local members, ids, queue = { [seed.id] = true }, { seed.id }, { seed }
        local qi = 1
        while qi <= #queue and #ids < 32 do
            local cur = queue[qi]; qi = qi + 1
            for _, e in ipairs(list) do
                if not members[e.id] then
                    local lim = (same and same[e.id] and same[cur.id]) and rOut2 or r2
                    if d2(e.p, cur.p) <= lim then
                        members[e.id] = true; ids[#ids + 1] = e.id; queue[#queue + 1] = e
                        if #ids >= 32 then break end
                    end
                end
            end
        end
        if same and trk.ids then
            -- mismo objetivo, otro grupo: el cambio tiene que durar 1 s antes de aplicarse (sin parpadeos 1-2-1 en el borde)
            local sig = idSig(ids)
            if sig ~= trk.sig then
                if not (trk.pend and trk.pend.sig == sig) then trk.pend = { sig = sig, t = now } end
                if now - trk.pend.t < 1.0 then return end
            end
        end
        trk.pend = nil
        local sig = idSig(ids)
        if trk.seed ~= seed.id or trk.sig ~= sig then
            log(string.format('seguimiento: objetivo %s (id %s), %d avion(es) en el grupo%s', tostring(seed.name), tostring(seed.id), #ids,
                forced and (trk.forceUntil and ' [elegido]' or ' [fijo]') or ''))
        end
        if trk.seed ~= seed.id then trk.seedT = now end
        trk.ids, trk.members, trk.seed, trk.sig = ids, members, seed.id, sig
    end
    function M.trackPoint(camP, now, radius, lead, stab)
        if now >= trk.nextT then trk.nextT = now + 0.5; trackRefresh(camP, radius, now) end
        if not trk.ids then return nil end
        local sx, sy, sz, n = 0, 0, 0, 0
        for _, id in ipairs(trk.ids) do
            local o = getObject(id)
            if o and finiteVec(o.Position) then sx, sy, sz, n = sx + o.Position.x, sy + o.Position.y, sz + o.Position.z, n + 1 end
        end
        if n == 0 then trk.nextT = math.min(trk.nextT, now + 0.25); return nil end
        local P = { x = sx / n, y = sy / n, z = sz / n }
        -- Filtro del punto objetivo. DCS no da la posicion de los objetos en cada fotograma (en multijugador llega por red, a
        -- saltos; en un jugador puede repetirse un fotograma): apuntar a la medida tal cual hace que el avion "tiemble" en
        -- pantalla. Se estima posicion y velocidad: entre medidas se predice con la velocidad y cada medida nueva corrige
        -- suavemente (constante de tiempo 'stab'). La anticipacion usa esa velocidad filtrada.
        local f = trk.flt
        local sig = tostring(trk.seed) .. ':' .. #trk.ids
        if not f or now - f.t > 1.0 or f.seed ~= trk.seed then           -- otro objetivo (salto de grupo, otro avion mas cercano): de cero
            -- la velocidad de partida es la que ya se conoce de esos aviones (se mide cada 0.5 s para elegir objetivo): asi el filtro no
            -- tiene que "aprender" la velocidad durante varios segundos (la camara iba detras y luego daba un salto)
            local v0, nv = { x = 0, y = 0, z = 0 }, 0
            for _, id in ipairs(trk.ids) do
                local h = trk.hist and trk.hist[id]
                if h and h.v and finiteVec(h.v) and dot(h.v, h.v) < 600 * 600 then v0 = add(v0, h.v); nv = nv + 1 end   -- > 600 m/s: salto, no velocidad
            end
            f = { p = P, v = nv > 0 and scale(v0, 1 / nv) or nil, t = now, t0 = now, mp = P, mt = now, sig = sig, seed = trk.seed }
            trk.flt = f
        elseif now > f.t then
            local dt = now - f.t
            f.t = now
            -- prediccion
            if f.v then f.p = add(f.p, scale(f.v, dt)) end
            local dm = sub(P, f.mp)
            local isNew = dot(dm, dm) > 1e-6
            if f.sig ~= sig then
                -- cambia el grupo (entra o sale un avion): el centro salta; sin tocar la velocidad, se corrige con suavidad
                f.sig, f.mp, f.mt = sig, P, now
            elseif isNew then
                local mdt = now - f.mt
                if mdt > 0.002 and mdt < 1.0 then
                    local raw = scale(dm, 1 / mdt)
                    local k = 1 - math.exp(-mdt / 0.4)
                    if not f.v then f.snap = true end           -- primera velocidad conocida: la posicion se pone al dia de golpe
                    f.v = f.v and add(scale(f.v, 1 - k), scale(raw, k)) or raw
                end
                f.mp, f.mt = P, now
            elseif f.v and now - f.mt > 1.0 then
                f.v = scale(f.v, math.exp(-dt / 0.3))           -- sin medidas nuevas en 1 s: el objetivo esta parado
            end
            -- correccion hacia la ultima medida llevada al instante actual con la velocidad estimada
            local target = f.v and add(f.mp, scale(f.v, math.min(now - f.mt, 0.5))) or f.mp
            local st = tonumber(stab) or 0.2
            local k = st > 0 and (1 - math.exp(-dt / st)) or 1
            local e = sub(target, f.p)
            if f.snap or dot(e, e) > 4e6 then f.p = target; f.snap = nil else f.p = add(f.p, scale(e, k)) end   -- salto > 2 km: sin suavizar
        end
        if not (finiteVec(f.p) and (not f.v or finiteVec(f.v))) then trk.flt = nil; return P, n end
        P = f.p
        trk.point = P
        lead = tonumber(lead) or 0
        if lead > 0 and f.v then
            -- la anticipacion entra poco a poco al cambiar de objetivo (sin salto del encuadre)
            local u = math.min(1, (now - (f.t0 or now)) / math.max(0.5, tonumber(stab) or 0.2))
            local d = scale(f.v, lead * u * u * (3 - 2 * u))
            local len = math.sqrt(dot(d, d))
            if len > 2000 then d = scale(d, 2000 / len) end
            return add(P, d), n, f.v
        end
        return P, n, f.v                   -- tercer valor: velocidad filtrada del objetivo (m/s), para compensar el retraso
    end
    -- Direccion de apuntado con el desplazamiento de encuadre (giros en radianes respecto al objetivo, sobre el 'arriba' de la camara)
    function M.aimDir(Fd, Uref, offPan, offTilt)
        if (offPan == 0 and offTilt == 0) or not Uref then return Fd end
        local Ur = unit(sub(Uref, scale(Fd, dot(Fd, Uref))))
        if not Ur then return Fd end
        local D = rot(Fd, Ur, offPan)
        local R2 = unit(cross(D, Ur))
        if not R2 then return D end
        return unit(rot(D, R2, offTilt)) or D
    end
    local trackWanted, trackRadius, trackLead, trackOffPan, trackOffTilt, trackStab = false, 100, 0, 0, 0, 0.2
    function M.setTrack(on, radius, lead, stab)
        trackStab = tonumber(stab) or trackStab
        local was = trackWanted
        trackWanted = on and true or false; trackRadius = tonumber(radius) or 100; trackLead = tonumber(lead) or 0
        if not trackWanted then trackOffPan, trackOffTilt = 0, 0 end
        if was and not trackWanted and not trk.sticky then trk.force, trk.forceUntil = nil, nil end   -- el grupo fijado se olvida al apagar el seguimiento (salvo seguimiento fijo)
    end
    -- approach = segundos de prevision (0 = solo distancia), margin = 0..1, hold = segundos que dura el grupo elegido con "avion siguiente"
    function M.setTrackParams(approach, margin, hold)
        trackApproach = tonumber(approach) or trackApproach
        trackMargin = tonumber(margin) or trackMargin
        trackHopHold = tonumber(hold) or trackHopHold
    end
    -- Seguimiento fijo: al activarlo se queda con el objetivo actual (o con el primero que se elija); al apagarlo vuelve la eleccion automatica
    function M.setSticky(on)
        on = on and true or false
        if on == (trk.sticky or false) then return end
        trk.sticky = on
        if on then
            if trk.force then trk.forceUntil = nil elseif trk.seed then trk.force, trk.forceUntil = trk.seed, nil end
            log('seguimiento fijo: ACTIVADO' .. (trk.force and (' (objetivo id ' .. tostring(trk.force) .. ')') or ' (se fija el siguiente objetivo)'))
        else
            trk.force, trk.forceUntil = nil, nil
            trk.seedT = ctx.now()                        -- el objetivo actual se mantiene un momento antes de volver a la eleccion automatica
            log('seguimiento fijo: desactivado')
        end
    end
    -- Vista actual: 'free' (F11), 'object' (Ctrl der.+F2) o 'ext' (F2 y demas vistas externas). Al cambiar, el objetivo se elige de
    -- nuevo (en F2 / objeto: el grupo del avion que se ve), salvo que haya un objetivo fijo.
    local objPend = nil    -- { code, t, tries }: vista de objeto pendiente tras el vuelo F11 -> objeto
    function M.setView(kind)
        if kind ~= 'free' and kind ~= 'object' and kind ~= 'ext' then kind = 'free' end
        if kind ~= 'free' and objPend then
            if kind == 'object' then log('vistas: DCS entro en la vista de objeto (intento ' .. tostring(objPend.tries) .. ')') end
            objPend = nil
        end
        if kind == trk.view then return end
        trk.view = kind
        if not trk.sticky then trk.force, trk.forceUntil = nil, nil end
        trk.ids, trk.members, trk.seed, trk.point, trk.nextT, trk.flt, trk.sig, trk.pend, trk.hist = nil, nil, nil, nil, 0, nil, nil, nil, {}
    end
    function M.trackSeed() return trk.seed end
    -- Datos del objetivo para el control remoto: nombre de grupo y tipo del avion de referencia, aviones del grupo, centro y velocidad
    function M.trackInfo()
        if not trk.seed or not trk.ids then return nil end
        local o = getObject(trk.seed)
        local f = trk.flt
        return { group = o and (o.GroupName or o.UnitName) or '', type = o and o.Name or '', n = #trk.ids,
                 p = (f and f.p) or trk.point, v = f and f.v }
    end
    -- Posiciones de los aviones del grupo seguido (zoom automatico: mantener todo el grupo en camara)
    function M.trackMembers()
        if not trk.ids then return nil end
        local out = {}
        for _, id in ipairs(trk.ids) do
            local o = getObject(id)
            if o and finiteVec(o.Position) then out[#out + 1] = o.Position end
        end
        return out
    end
    function M.setTrackOffset(op, ot) trackOffPan, trackOffTilt = op or 0, ot or 0 end
    function M.trackReset()
        if not trk.sticky then trk.force, trk.forceUntil = nil, nil end
        trk.ids, trk.members, trk.seed, trk.point, trk.nextT, trk.flt, trk.sig, trk.pend = nil, nil, nil, nil, 0, nil, nil, nil
    end

    -- Grupos de aviones/helicopteros cercanos entre si (mismo criterio que el seguimiento), en orden estable: prefijo del nombre de
    -- grupo, numero N y nombre. F11 + "avion siguiente/anterior" salta de grupo en grupo y fija ese grupo como objetivo del seguimiento.
    local function airClusters(radius)
        local list = {}
        eachObject(function(k, o)
            if type(o) ~= 'table' or type(o.Name) ~= 'string' or not finiteVec(o.Position) then return end
            local t = o.Type
            if not (type(t) == 'table' and t.level1 == 1) then return end
            local g, pre, n = groupInfo(o)
            g = g or ''                       -- nombre de grupo (o de unidad) del editor de misiones; nunca el tipo
            list[#list + 1] = { id = k, p = o.Position, g = g, pre = pre or g, n = n or 0,
                                u = (type(o.UnitName) == 'string') and o.UnitName or '', ty = o.Name }
        end)
        table.sort(list, function(a, b)
            if a.pre ~= b.pre then return a.pre < b.pre end
            if a.n ~= b.n then return a.n < b.n end
            if a.g ~= b.g then return a.g < b.g end
            return tostring(a.id) < tostring(b.id)
        end)
        local r2, used, out = radius * radius, {}, {}
        for i = 1, #list do
            if not used[i] then
                used[i] = true
                local queue, qi, c = { i }, 1, { members = {}, byId = {} }
                while qi <= #queue do
                    local cur = list[queue[qi]]; qi = qi + 1
                    c.members[#c.members + 1] = cur; c.byId[cur.id] = true
                    for j = 1, #list do
                        if not used[j] then
                            local d = sub(list[j].p, cur.p)
                            if dot(d, d) <= r2 then used[j] = true; queue[#queue + 1] = j end
                        end
                    end
                end
                local sx, sy, sz = 0, 0, 0
                for _, m in ipairs(c.members) do sx, sy, sz = sx + m.p.x, sy + m.p.y, sz + m.p.z end
                local n = #c.members
                c.centre, c.name = { x = sx / n, y = sy / n, z = sz / n }, list[i].g
                out[#out + 1] = c
            end
        end
        return out
    end
    -- Plan de salto entre grupos (F11): grupos cercanos, el actual y los que tocan a la derecha (siguiente) y a la izquierda
    -- (anterior). Lo usan el salto y la vista previa del control remoto. Devuelve cl, cur, siguiente, anterior, pos (1..n de
    -- izquierda a derecha); siguiente / anterior son nil con menos de dos grupos.
    local function hopPlan(cam, F)
        local cl = airClusters(trackRadius or 100)
        local n = #cl
        if n == 0 then return nil end
        -- grupo actual: el que se sigue (si hay objetivo fijado o seguimiento activo) o el mas cercano a la camara
        local cur
        if trk.force or (trackWanted and trk.seed) then
            local id = trk.force or trk.seed
            for i, c in ipairs(cl) do if c.byId[id] then cur = i; break end end
        end
        if not cur then
            local bd = 1e30
            for i, c in ipairs(cl) do
                for _, m in ipairs(c.members) do
                    local d = sub(m.p, cam.p); d = dot(d, d)
                    if d < bd then bd, cur = d, i end
                end
            end
        end
        if n < 2 then return cl, cur end
        -- Orden en pantalla: siguiente = el grupo mas cercano A LA DERECHA del actual, anterior = A LA IZQUIERDA (angulo horizontal
        -- visto desde la camara). Si no queda ninguno hacia ese lado, se da la vuelta al del extremo contrario.
        local up = { x = 0, y = 1, z = 0 }
        local function hdir(v) return unit({ x = v.x, y = 0, z = v.z }) end
        local a = hdir(sub(cl[cur].centre, cam.p)) or hdir(F) or { x = 1, y = 0, z = 0 }
        local function rel(c)                                   -- grados a la derecha (+) o izquierda (-) del grupo actual
            local b = hdir(sub(c.centre, cam.p))
            if not b then return 0 end
            return -math.deg(math.atan2(dot(cross(a, b), up), dot(a, b)))
        end
        local nxt, prv
        do
            local best, bestA, far, farA = nil, 1e9, nil, 1e9
            for i, c in ipairs(cl) do
                if i ~= cur then
                    local r = rel(c)
                    if r > 0 and r < bestA then best, bestA = i, r end
                    if r < farA then far, farA = i, r end            -- el mas a la izquierda, para dar la vuelta
                end
            end
            nxt = best or far
        end
        do
            local best, bestA, far, farA = nil, -1e9, nil, -1e9
            for i, c in ipairs(cl) do
                if i ~= cur then
                    local r = rel(c)
                    if r < 0 and r > bestA then best, bestA = i, r end
                    if r > farA then far, farA = i, r end            -- el mas a la derecha, para dar la vuelta
                end
            end
            prv = best or far
        end
        -- numeracion de izquierda a derecha, para el aviso "Grupo i/n"
        local order = {}
        for i, c in ipairs(cl) do order[#order + 1] = { i = i, r = (i == cur) and 0 or rel(c) } end
        table.sort(order, function(x, y) return x.r < y.r end)
        local pos = {}
        for k, o in ipairs(order) do pos[o.i] = k end
        return cl, cur, nxt, prv, pos
    end
    local OBJ_NEAR = 150          -- metros: desde F11, DCS entra en la vista de objeto si hay un avion asi de cerca
    local function hopGroup(dir, duration)
        local cam, F, U, hand = readCamera()
        if not cam then notifyFn(MSG.nocamera); return end
        local cl, cur, nxt, prv, pos = hopPlan(cam, F)
        if not cl then notifyFn(MSG.navnoobj); return end
        local n = #cl
        if n < 2 then notifyFn(MSG.hopone); return end
        local ni = (dir > 0) and nxt or prv
        local from, to = cl[cur], cl[ni]
        local ci, cn = pos[cur], pos[ni]
        -- la camara se queda donde esta: solo gira hacia el nuevo grupo
        local cpos = shakeOff and sub(cam.p, shakeOff) or cam.p
        local Fd = unit(sub(to.centre, cpos)) or F
        local Ud = unit(sub({ x = 0, y = 1, z = 0 }, scale(Fd, Fd.y))) or unit(sub(U, scale(Fd, dot(Fd, U)))) or U
        local start = { p = cam.p, F = F, U = U }
        local target = { p = cpos, F = Fd, U = Ud }
        trk.force, trk.ids, trk.nextT = to.members[1].id, nil, 0
        trk.forceUntil = (not trk.sticky and trackHopHold > 0) and (ctx.now() + trackHopHold) or nil
        tr = { kind = 'free', a = start, b = target, qa = toQuat(F, U), qb = toQuat(Fd, Ud), t0 = ctx.now(), dur = duration, settle = 3, level = true }
        log(string.format('saltar de grupo (%s): %d/%d %s (%d aviones) -> %d/%d %s (%d aviones), de izquierda a derecha', dir > 0 and 'derecha' or 'izquierda',
            ci, n, tostring(from.name), #from.members, cn, n, tostring(to.name), #to.members))
        M.step(tr.t0)
        notifyFn(string.format(MSG.hop, cn, n, tostring(to.name), #to.members), nil, duration, string.format('grp %d %d %s', cn, n, tostring(to.name)))
    end

    -- Datos para el control remoto (Touch Portal): la aeronave / grupo que se ve y a cual iria "avion siguiente / anterior".
    -- mode 'free' (F11): grupos de aviones cercanos entre si, en el orden del salto de grupo (derecha / izquierda en pantalla).
    -- mode 'ext' (F2, Ctrl der.+F2): el objeto mas cercano a la camara y los grupos Prefijo-N siguiente / anterior (orden numerico).
    -- Los nombres son SIEMPRE los del editor de misiones (nombre de grupo y de unidad), nunca el tipo de aeronave.
    local function groupCount(g)
        local n = 0
        if not g or g == '' then return 0 end
        eachObject(function(k, o)
            if type(o) == 'table' and finiteVec(o.Position) and groupInfo(o) == g then
                local t = o.Type
                if not (type(t) == 'table' and t.level1 == 4) then n = n + 1 end
            end
        end)
        return n
    end
    function M.viewInfo(mode)
        local cam, F = readCamera()
        if not cam then return nil end
        local r = { group = '', unit = '', type = '', n = 0, next = '', next_n = 0, prev = '', prev_n = 0 }
        if mode == 'free' then
            local cl, cur, nxt, prv = hopPlan(cam, F)
            if not cl or not cur then return r end
            local c = cl[cur]
            local best, bd = nil, 1e30
            for _, m in ipairs(c.members) do
                local d = sub(m.p, cam.p); d = dot(d, d)
                if d < bd then best, bd = m, d end
            end
            r.group, r.n = c.name or '', #c.members
            if best then r.unit, r.type = best.u or '', best.ty or '' end
            if nxt then r.next, r.next_n = cl[nxt].name or '', #cl[nxt].members end
            if prv then r.prev, r.prev_n = cl[prv].name or '', #cl[prv].members end
            return r
        end
        local id, o = camNearest()
        if not o then return r end
        local g, pre, num = groupInfo(o)
        r.group = g or ''
        r.unit = (type(o.UnitName) == 'string') and o.UnitName or ''
        r.type = (type(o.Name) == 'string') and o.Name or ''
        r.n = groupCount(g)
        if pre then
            local tn = navTargetGroup(pre, num, 1)
            local tp = navTargetGroup(pre, num, -1)
            if tn and tn.g ~= g then r.next, r.next_n = tn.g, groupCount(tn.g) end
            if tp and tp.g ~= g then r.prev, r.prev_n = tp.g, groupCount(tp.g) end
        end
        return r
    end

    -- Vista previa de marcadores para el control remoto: el actual y a cual irian "marcador siguiente / anterior".
    -- F11: el indice que lleva el mod (sin ninguno aun: siguiente = 1, anterior = el ultimo, como al pulsar).
    -- Vista de objeto: el salto lo hace DCS, asi que el actual es el marcador en el que esta la camara (a menos de 2 m) o, si
    -- se ha movido, el ultimo en el que estuvo. Los archivos se releen solo cuando cambian.
    local listCache = {}
    local function cachedList(path)
        local okM, m = pcall(lfs.attributes, path, 'modification')
        local okS, sz = pcall(lfs.attributes, path, 'size')
        m, sz = okM and m or nil, okS and sz or nil
        local c = listCache[path]
        if c and c.m == m and c.sz == sz then return c.list end
        local list = loadList(path) or {}
        listCache[path] = { m = m, sz = sz, list = list }
        return list
    end
    function M.bmPreview(layer)
        local r = { n = 0, cur = 0, next_i = 0, next = '', prev_i = 0, prev = '' }
        local list, cur, key
        if layer == 'free' then
            if not curMap then return r end
            key = 'f:' .. curMap
            list = cachedList(M.freePath(curMap))
            cur = idx[key]
        elseif layer == 'object' then
            local cam, F, U = readCamera()
            if not cam then return r end
            local o
            if objId then o = getObject(objId) end
            if not o then local _; _, o = nearest(cam.p) end
            if not o or type(o.Name) ~= 'string' then return r end
            key = 'o:' .. o.Name
            list = cachedList(M.objectPath(o.Name))
            local frame = objFrame(o)
            if frame then
                local lp = worldToLocal(frame, cam.p, F, U)
                local bestI, bestD = nil, 4          -- 2 m (distancia al cuadrado)
                for i, e in ipairs(list) do
                    local t = poseFromObjectEntry(e)
                    if t then
                        local d = sub(t.p, lp); d = dot(d, d)
                        if d < bestD then bestI, bestD = i, d end
                    end
                end
                if bestI then objLast[key] = bestI end
            end
            cur = objLast[key]
        else
            return r
        end
        local n = #list
        r.n = n
        if n == 0 then return r end
        if cur and (cur < 1 or cur > n) then cur = nil end
        r.cur = cur or 0
        r.next_i = cur and (cur % n + 1) or 1
        r.prev_i = cur and ((cur - 2) % n + 1) or n
        r.next = tostring(list[r.next_i].name or '')
        r.prev = tostring(list[r.prev_i].name or '')
        return r
    end

    -- Un paso de la transicion; true mientras sigue en curso
    local inRun = false
    local nat = nil        -- { left, code, gap, nextT }: pulsaciones nativas pendientes
    function M.step(now)
        while #queue > 0 and not inRun do
            local c = table.remove(queue, 1)
            inRun = true
            local ok, e = pcall(run, c[1], c[2], c[3], c[4], c[5], c[6], c[7], c[8], c[9], c[10])
            inRun = false
            if not ok then log('marcadores: error en la orden ' .. tostring(c[1]) .. ': ' .. tostring(e)) end
        end
        if objPend and now >= objPend.t then
            if trk.view == 'object' then
                objPend = nil
            elseif objPend.tries >= 3 then
                log('vistas: DCS no entro en la vista de objeto tras 3 intentos (comando ' .. tostring(objPend.code) .. ')')
                objPend = nil
            else
                objPend.tries = objPend.tries + 1
                if ctx.command then pcall(ctx.command, objPend.code) end
                log(string.format('vistas: comando %s (object) tras acercarse al avion, intento %d', tostring(objPend.code), objPend.tries))
                objPend.t = now + 0.6
            end
        end
        if nat and now >= nat.nextT then          -- pulsaciones del comando nativo "siguiente marcador" (ciclo de 'prev')
            if ctx.command then M.ownT = ctx.now(); pcall(ctx.command, nat.code) end
            nat.left = nat.left - 1
            nat.nextT = now + nat.gap
            if nat.left <= 0 then nat = nil end
        end
        navTick(now)
        if pendingPick and now >= pendingPick then
            pendingPick = nil
            local cam = readCamera()
            if cam then
                local id, o = nearest(cam.p)
                objId = id
                if o then log(string.format('marcadores: objeto de la camara = %s (id %s)', tostring(o.Name), tostring(id))) end
            end
        end
        -- Vigilancia del objeto que sigue la camara (cada 0.25 s, solo en Object local camera): si DCS
        -- cambia de objeto la camara salta de golpe respecto al objeto anterior (o este desaparece) y
        -- se vuelve a elegir el objeto mas cercano. Asi un marcador nunca se guarda contra un objeto viejo.
        if watching and not tr and now - lastWatch >= 0.25 then
            lastWatch = now
            local cam, F, U = readCamera()
            if cam then
                local o = objId and getObject(objId)
                local fr = o and objFrame(o)
                if not fr then
                    local id, o2 = nearest(cam.p)
                    if id ~= objId then
                        objId, prevLp = id, nil
                        if o2 then log(string.format('marcadores: objeto de la camara = %s (id %s)', tostring(o2.Name), tostring(id))) end
                    end
                else
                    local lp = worldToLocal(fr, cam.p, F, U)
                    if prevLp then
                        local d = sub(lp, prevLp)
                        if dot(d, d) > JUMP * JUMP then
                            local id, o2 = nearest(cam.p)
                            if id and id ~= objId then
                                log(string.format('marcadores: la camara salto %.0f m respecto a %s; ahora sigue a %s (id %s)',
                                    math.sqrt(dot(d, d)), tostring(o.Name), tostring(o2.Name), tostring(id)))
                                objId = id
                            end
                            prevLp = nil
                        else
                            prevLp = lp
                        end
                    else
                        prevLp = lp
                    end
                end
            end
        end
        if not tr then return false end
        local cam, _, _, hand = readCamera()
        if not cam then tr = nil; return false end
        if tr.follow then
            -- vuelo hacia un avion (F11 -> vista de objeto): el destino viaja con el avion y mira hacia el
            local o = getObject(tr.follow)
            if o and finiteVec(o.Position) then
                local bp = add(o.Position, tr.off)
                local Fb = unit(sub(o.Position, bp)) or tr.b.F
                local Ub = unit(sub({ x = 0, y = 1, z = 0 }, scale(Fb, Fb.y))) or tr.b.U
                tr.b = { p = bp, F = Fb, U = Ub }
                tr.qb = toQuat(Fb, Ub)
            end
        end
        local t = tr.dur > 0 and (now - tr.t0) / tr.dur or 1
        local done = t >= 1
        if done then t = 1 end
        local e = t * t * (3 - 2 * t)
        local p = add(scale(tr.a.p, 1 - e), scale(tr.b.p, e))
        local F, U = fromQuat(slerp(tr.qa, tr.qb, e))
        if tr.kind == 'free' and trackWanted then
            -- seguimiento de objetivo activo: la orientacion guardada se ignora y la camara apunta al objetivo durante todo el trayecto
            -- (la mezcla inicial de 0.5 s evita un giro brusco si el seguimiento acababa de activarse)
            local Tp = M.trackPoint(p, now, trackRadius, trackLead, trackStab)
            local Fd = Tp and unit(sub(Tp, p))
            if Fd then Fd = M.aimDir(Fd, U, trackOffPan, trackOffTilt) end
            if Fd then
                local w = tr.level and e or math.min(1, (now - tr.t0) / 0.5)   -- salto de grupo: el giro hacia el objetivo dura toda la transicion
                local Fm = unit(add(scale(F, 1 - w), scale(Fd, w)))
                if Fm then
                    U = unit(sub(U, scale(Fm, dot(Fm, U)))) or U
                    F = Fm
                end
            end
        end
        -- salto de grupo: el horizonte se mantiene nivelado durante todo el giro (alabeo 0)
        if tr.level then
            local Ul = unit(sub({ x = 0, y = 1, z = 0 }, scale(F, F.y)))
            if Ul then U = Ul end
        end
        if tr.kind == 'object' then
            local o = getObject(tr.objId)
            local fr = o and objFrame(o)
            if not fr then log('marcadores: el objeto de la camara ya no existe; transicion cancelada'); tr = nil; return false end
            p, F, U = localToWorld(fr, p, F, U)
        end
        applyPose(cam, hand, p, F, U)
        if done then
            if tr.settle > 0 and tr.kind == 'object' then tr.settle = tr.settle - 1
            else
                local after = tr.after
                tr = nil; prevLp = nil
                if after then
                    -- ya cerca del avion: se deja la camara quieta un momento (DCS no entra en la vista de objeto si la orden
                    -- llega mientras el mod mueve la camara) y se pulsa; si no entra, se reintenta
                    objPend = { code = after, t = now + 0.3, tries = 0 }
                end
                return false
            end
        end
        return true
    end
    function M.cancel() if tr then tr = nil end end
    function M.reset()
        tr, objId, pendingPick, idx, watching, prevLp, queue, nat, nav = nil, nil, nil, {}, false, nil, {}, nil, nil
        trk = { ids = nil, seed = nil, nextT = 0, point = nil, members = nil, name = nil, hist = {}, view = trk.view, seedT = -1e9 }
    end
    function M.active() return tr ~= nil end
    -- vista de objeto pendiente: el mod no mueve la camara (ejes, seguimiento, nivelado, camara en mano) hasta que DCS entre
    function M.camHold() return objPend ~= nil end
    function M.navActive() return nav ~= nil end
    -- el modulo pulso hace poco un comando de DCS que mueve la camara (cambio de avion, marcador nativo): ese salto no es un cambio de vista
    function M.ownRecent(now) return M.ownT ~= nil and (now or ctx.now()) - M.ownT < 1.0 end

    ---------------------------------------------------------------------------
    -- Orden del hook: action = save | next | prev | delete | enter ; kind = free | object
    ---------------------------------------------------------------------------
    -- Las ordenes se ejecutan dentro del fotograma de Export (LuaExportAfterNextFrame), el mismo
    -- momento en que se mueve la camara en las transiciones: asi la camara y el objeto se leen con la
    -- misma sincronizacion al guardar y al volver (si no, la posicion guardada queda desfasada
    -- velocidad x retraso del estado de simulacion, es decir, unos metros "por detras").
    function M.command(action, kind, map, fov, duration, code, gap, code2, maxn, after)
        if tostring(action) == 'enter' then return run(action, kind, map, fov, duration, code, gap) end
        queue[#queue + 1] = { action, kind, map, fov, duration, code, gap, code2, maxn, after }
        if #queue > 8 then table.remove(queue, 1) end
        return 'ok'
    end
    run = function(action, kind, map, fov, duration, code, gap, code2, maxn, after)
        action, kind = tostring(action), tostring(kind)
        if map ~= nil and tostring(map) ~= '' then curMap = tostring(map) end
        if action == 'view' then
            code = tonumber(code)
            if code and code > 0 and ctx.command then pcall(ctx.command, code); log('vistas: comando ' .. tostring(code) .. ' (' .. kind .. ')') end
            return 'ok'
        end
        if action == 'viewobj' then
            -- F11 -> vista de objeto (Ctrl der.+F2). DCS solo entra si hay un avion cerca de la camara: si esta lejos, la camara
            -- vuela antes (suave, mirando al avion) hasta OBJ_NEAR m del avion que se ve (o del objetivo del seguimiento).
            code = tonumber(code)
            if not code or code <= 0 or not ctx.command then return 'ok' end
            local cam, F, U = readCamera()
            local id, o
            if cam then
                if trackWanted and trk.seed then id = trk.seed; o = getObject(id) end
                if not o then
                    local cl, cur = hopPlan(cam, F)
                    if cl and cur then
                        local bd = 1e30
                        for _, m in ipairs(cl[cur].members) do
                            local d = sub(m.p, cam.p); d = dot(d, d)
                            if d < bd then id, bd = m.id, d end
                        end
                        o = id and getObject(id)
                    end
                end
                if not o then id, o = nearest(cam.p) end
            end
            local d = (o and finiteVec(o.Position)) and math.sqrt(dot(sub(cam.p, o.Position), sub(cam.p, o.Position))) or 0
            if not o or d <= OBJ_NEAR then
                pcall(ctx.command, code); log('vistas: comando ' .. tostring(code) .. ' (object)')
                return 'ok'
            end
            local dir = unit(sub(cam.p, o.Position)) or { x = -1, y = 0, z = 0 }
            local off = scale(dir, OBJ_NEAR * 0.8)
            local base, long, maxd = tonumber(duration) or 0.8, tonumber(gap) or 0, tonumber(maxn) or 0
            local dur = base
            if long > base and maxd > 1000 then dur = base + (long - base) * math.max(0, math.min(1, (d - 1000) / (maxd - 1000))) end
            if not finite(dur) or dur < 0.2 then dur = 0.2 elseif dur > 10 then dur = 10 end
            local bp = add(o.Position, off)
            local Fb = unit(sub(o.Position, bp)) or F
            local Ub = unit(sub({ x = 0, y = 1, z = 0 }, scale(Fb, Fb.y))) or U
            tr = { kind = 'free', a = { p = cam.p, F = F, U = U }, b = { p = bp, F = Fb, U = Ub }, qa = toQuat(F, U), qb = toQuat(Fb, Ub),
                   t0 = ctx.now(), dur = dur, settle = 0, level = true, follow = id, off = off, after = code }
            log(string.format('vistas: F11 -> vista de objeto: la camara vuela %.0f m hasta %s (%.1f s) y luego entra', d, tostring(o.Name), dur))
            M.step(tr.t0)
            return 'ok'
        end
        if action == 'gonext' or action == 'goprev' then
            local du = tonumber(duration) or 1
            if not finite(du) or du < 0 then du = 0 elseif du > 30 then du = 30 end
            hopGroup(action == 'gonext' and 1 or -1, du)
            return 'ok'
        end
        if action == 'acnext' or action == 'acprev' then
            navStart(action == 'acnext' and 1 or -1, code, code2, gap, maxn, after)
            return 'ok'
        end
        duration = tonumber(duration) or 1
        if not finite(duration) or duration < 0 then duration = 0 end
        if duration > 30 then duration = 30 end
        fov = tonumber(fov)
        if fov and not finite(fov) then fov = nil end
        if action == 'enter' then
            tr = nil
            objId, prevLp = nil, nil
            watching = (kind == 'object')
            if kind == 'object' then pendingPick = (ctx.now() or 0) + 1.0 end
            return 'ok'
        end
        if kind ~= 'free' and kind ~= 'object' then notifyFn(MSG.unsupported); return 'ok' end
        local cam, F, U, hand = readCamera()
        if not cam then notifyFn(MSG.nocamera); return 'ok' end

        local path, header, key, frame, o
        if kind == 'object' then
            if objId then o = getObject(objId) end
            if not o then objId, o = nearest(cam.p) end
            if not o then notifyFn(MSG.noobject); return 'ok' end
            pendingPick = nil
            frame = objFrame(o)
            if not frame then notifyFn(MSG.noobject); log('marcadores: no se pudo calcular la orientacion del objeto ' .. tostring(o.Name)); return 'ok' end
            path, header, key = M.objectPath(o.Name), 'Object local camera, ' .. tostring(o.Name), 'o:' .. tostring(o.Name)
        else
            path, header, key = M.freePath(map), 'camara libre, ' .. tostring(map), 'f:' .. tostring(map)
            pcall(migrateFree, map, path, header)
        end
        local list, err = loadList(path)
        if not list then
            log('marcadores: no se pudo leer ' .. path .. ': ' .. tostring(err))
            notifyFn(MSG.fileerr)
            return 'ok'
        end
        local n = #list
        local cur = idx[key]
        if cur and (cur < 1 or cur > n) then cur = nil end

        if action == 'save' then
            -- nombre por defecto sin repetir (tras borrar uno, "Marcador <n + 1>" podria existir ya)
            local used = {}
            for _, x in ipairs(list) do used[tostring(x.name)] = true end
            local k = n + 1
            while used[string.format(MSG.defname, k)] do k = k + 1 end
            local name = string.format(MSG.defname, k)
            local e
            if kind == 'object' then
                local lp, lF, lU = worldToLocal(frame, cam.p, F, U)
                do
                    local id2, o2, d2 = nearest(cam.p, objId)
                    log(string.format('marcadores: guardado en %s (id %s): camara a %.1f m del objeto, local (%.1f, %.1f, %.1f); otro objeto mas cercano: %s',
                        tostring(o.Name), tostring(objId), math.sqrt(dot(sub(cam.p, o.Position), sub(cam.p, o.Position))), lp.x, lp.y, lp.z,
                        o2 and string.format('%s a %.1f m', tostring(o2.Name), d2) or 'ninguno'))
                end
                e = entryFromObject(name, lp, lF, lU, fov)
            else
                e = entryFromFree(name, shakeOff and sub(cam.p, shakeOff) or cam.p, F, U, fov)
            end
            list[n + 1] = e
            local ok, werr = writeList(path, list, header)
            if not ok then log('marcadores: no se pudo escribir ' .. path .. ': ' .. tostring(werr)); notifyFn(MSG.fileerr); return 'ok' end
            idx[key] = n + 1
            log(string.format('marcadores: guardado %d en %s', n + 1, path))
            notifyFn(string.format(MSG.saved, n + 1, name), nil, nil, string.format('bm %d %d %s', n + 1, n + 1, tostring(name)))
            return 'ok'
        end

        if action == 'delete' then
            if kind == 'object' then
                -- el salto es de DCS y no sabemos a cual fue: se busca el marcador a menos de 1 m de la camara
                local lp = worldToLocal(frame, cam.p, F, U)
                local bestI, bestD = nil, 1          -- margen: 1 m (distancia al cuadrado)
                for i, e in ipairs(list) do
                    local t = poseFromObjectEntry(e)
                    if t then
                        local d = sub(t.p, lp); d = dot(d, d)
                        if d < bestD then bestI, bestD = i, d end
                    end
                end
                cur = bestI          -- sin marcador a menos de 1 m no se borra nada
                if not cur then notifyFn(MSG.nonear); return 'ok' end
            end
            if not cur then notifyFn(MSG.noselect); return 'ok' end
            local nm = list[cur].name
            table.remove(list, cur)
            local ok, werr = writeList(path, list, header)
            if not ok then log('marcadores: no se pudo escribir ' .. path .. ': ' .. tostring(werr)); notifyFn(MSG.fileerr); return 'ok' end
            idx[key] = (cur > 1) and (cur - 1) or nil
            log(string.format('marcadores: borrado %d (%s) de %s', cur, nm, path))
            notifyFn(string.format(MSG.deleted, nm, #list), nil, nil, string.format('bm 0 %d ', #list))
            return 'ok'
        end

        if (action == 'next' or action == 'prev') and kind == 'object' then
            -- Object local camera: el salto lo hace DCS (su comando nativo solo va hacia delante; 'prev' = N-1 veces)
            if n == 0 then notifyFn(MSG.none, nil, nil, 'bm 0 0 '); return 'ok' end
            code = tonumber(code) or 1895
            gap = tonumber(gap); if not gap or not finite(gap) then gap = 0.1 end
            if gap < 0.02 then gap = 0.02 elseif gap > 1 then gap = 1 end
            local presses = (action == 'next') and 1 or (n - 1)
            if presses < 1 then notifyFn(MSG.onlyone); return 'ok' end
            if nat and nat.key == path then
                -- ya hay pulsaciones pendientes de esta unidad: se SUMAN (no se pierden), un ciclo completo de n es la identidad
                nat.left = (nat.left + presses) % n
                nat.code, nat.gap = code, gap
                log(string.format('marcadores: salto nativo (%s) en %s: acumulado, pendientes %d de %d', action, path, nat.left, n))
                if nat.left <= 0 then nat = nil end
            else
                nat = { left = presses, code = code, gap = gap, nextT = 0, key = path }
                if nat.left <= 0 then nat = nil
                else
                    M.step(ctx.now())              -- la primera pulsacion sale ya, en este fotograma
                    log(string.format('marcadores: salto nativo de DCS (%s) en %s: %d pulsacion(es) del comando %d (n=%d)', action, path, presses, code, n))
                end
            end
            notifyFn(action == 'next' and MSG.natnext or string.format(MSG.natprev, presses), nil, 0)
            return 'ok'
        end

        if action == 'next' or action == 'prev' then
            if n == 0 then notifyFn(MSG.none, nil, nil, 'bm 0 0 '); return 'ok' end
            local i
            if action == 'next' then i = cur and (cur % n + 1) or 1
            else i = cur and ((cur - 2) % n + 1) or n end
            local e = list[i]
            local target = (kind == 'object') and poseFromObjectEntry(e) or poseFromFreeEntry(e)
            if not target then
                log(string.format('marcadores: el marcador %d de %s no es valido', i, path))
                idx[key] = i
                notifyFn(string.format(MSG.goto_, i, n, tostring(e.name) .. ' (no valido)'), nil, nil, string.format('bm %d %d %s', i, n, tostring(e.name)))
                return 'ok'
            end
            idx[key] = i
            local start
            if kind == 'object' then
                local lp, lF, lU = worldToLocal(frame, cam.p, F, U)
                start = { p = lp, F = unit(lF), U = unit(lU) }
            else
                start = { p = cam.p, F = F, U = U }
            end
            tr = { kind = kind, objId = objId, a = start, b = target, qa = toQuat(start.F, start.U), qb = toQuat(target.F, target.U),
                   t0 = ctx.now(), dur = duration, settle = 3 }
            M.step(tr.t0)           -- primer paso ya (con duracion 0 queda colocada en este mismo fotograma)
            notifyFn(string.format(MSG.goto_, i, n, tostring(e.name)), e.fov, duration, string.format('bm %d %d %s', i, n, tostring(e.name)))
            return 'ok'
        end
        return 'err:accion'
    end

    return M
end
