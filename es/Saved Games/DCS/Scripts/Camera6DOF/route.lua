-- Camera6DOF - route.lua   (motor del mod, v0.18.0)
-- Hecho por Deliverator. Se puede redistribuir citando la autoria; no se permite su uso comercial sin contacto previo con el autor.
-- Recorridos de camara: listas propias de keyframes (posicion, orientacion con alabeo, zoom y segundos para llegar a cada uno),
-- fijas en el mapa, aparte de los marcadores. Un archivo por mapa (compartido entre instancias, como los marcadores):
--   Config\View\Bookmarks\Camera6DOF_Recorridos_<Mapa>.lua
--     Camera6DOF_Recorridos = { [1] = { ["name"] = "Recorrido 1", ["loop"] = false }, ... }
--     Camera6DOF_Keyframes  = { [1] = { ["route"] = 1, ["pos"] = "x y z", ["dir"] = "x y z", ["up"] = "x y z", ["fov"] = 60, ["t"] = 5 }, ... }
--   pos en metros (coordenadas del mundo de DCS), dir y up unitarios; t = segundos para llegar a ese keyframe desde el anterior (el
--   del primero: el viaje desde donde este la camara y, en bucle, el tramo del ultimo al primero). El orden es el de la lista.
-- Reproduccion: curva suave que pasa por todos los keyframes (Hermite con tangentes de Catmull-Rom segun los tiempos: sin tirones en
-- los keyframes; sin bucle empieza y acaba parada). La lleva bookmarks.lua como un viaje mas (B.tr.route): el seguimiento manda en la
-- orientacion, la camara en mano se suma, mover un eje la suelta (sale con la velocidad que llevaba) y cualquier otro viaje la quita.
-- Ordenes (control.lua): add | del | new | next | prev | loop | play | play_cut | stop; v0.19.0: goto (recorrido N) y edicion con
-- un keyframe actual: kf_next | kf_prev | kf_goto (ir a el) | kf_set (sustituirlo por la camara) | kf_ins (insertar detras) | kf_del
return function(C)
local VEC, MO = C.vec, C.motion
local dot, sub, scale = VEC.dot, VEC.sub, VEC.scale
local RT = { sel = {}, cur = {}, cache = {}, logs = 0, pubT = -1e9, force = true, play = nil, map = nil }
local lfs = require('lfs')

local function log(m) if RT.logs < 400 then RT.logs = RT.logs + 1; C.log('recorridos: ' .. m) end end
local function notify(t) if C.notifyText then pcall(C.notifyText, t) end end
local function finite(x) return type(x) == 'number' and x == x and x ~= math.huge and x ~= -math.huge end

---------------------------------------------------------------------------
-- Archivo
---------------------------------------------------------------------------
local function safeName(s)
    s = tostring(s or ''):gsub('[^%w%-_%.]', '_')
    if s == '' then s = '_' end
    return s
end
local function dirOf() return lfs.writedir() .. 'Config/View/Bookmarks/' end
function RT.path(map) return dirOf() .. 'Camera6DOF_Recorridos_' .. safeName(map) .. '.lua' end
local function vec3(s)
    if type(s) ~= 'string' then return nil end
    local a, b, c = s:match('^%s*(%S+)%s+(%S+)%s+(%S+)%s*$')
    a, b, c = tonumber(a), tonumber(b), tonumber(c)
    if finite(a) and finite(b) and finite(c) then return { x = a, y = b, z = c } end
    return nil
end
local function sortedNum(t)
    local ks = {}
    if type(t) == 'table' then for k in pairs(t) do if type(k) == 'number' then ks[#ks + 1] = k end end end
    table.sort(ks)
    return ks
end
-- lee el archivo: lista de recorridos { name, loop, keys = { { p, F, U, fov, t } } }; nil, motivo si existe pero no se puede leer
local function load(path)
    local f = io.open(path, 'rb')
    if not f then
        local t = io.open(path .. '.c6d_tmp', 'rb')                 -- escritura cortada (como en los marcadores)
        if not t then return {} end
        t:close()
        if not (loadfile(path .. '.c6d_tmp') and os.rename(path .. '.c6d_tmp', path)) then return {} end
        log('recuperado ' .. path .. ' de una escritura cortada')
    else f:close() end
    local chunk, err = loadfile(path)
    if not chunk then return nil, err end
    local env = {}
    if setfenv then setfenv(chunk, env) end
    local ok, e2 = pcall(chunk)
    if not ok then return nil, e2 end
    local routes, bad = {}, 0
    local R, K = env.Camera6DOF_Recorridos, env.Camera6DOF_Keyframes
    for _, k in ipairs(sortedNum(R)) do
        local r = R[k]
        if type(r) == 'table' then routes[#routes + 1] = { id = k, name = tostring(r.name or ('Recorrido ' .. #routes + 1)), loop = r.loop == true, keys = {} } end
    end
    local byId = {}
    for _, r in ipairs(routes) do byId[r.id] = r end
    for _, k in ipairs(sortedNum(K)) do
        local e = K[k]
        local r = type(e) == 'table' and byId[tonumber(e.route) or -1]
        local p, F, U = type(e) == 'table' and vec3(e.pos), type(e) == 'table' and vec3(e.dir), type(e) == 'table' and vec3(e.up)
        F = F and VEC.unit(F)
        U = (F and U) and VEC.unit(sub(U, scale(F, dot(F, U)))) or nil
        local t = type(e) == 'table' and tonumber(e.t)
        if r and p and F and U and finite(t) then
            local fov = tonumber(e.fov)
            if not (finite(fov) and fov > 1 and fov < 170) then fov = nil end
            r.keys[#r.keys + 1] = { p = p, F = F, U = U, fov = fov, t = math.max(0.2, math.min(3600, t)) }
        else bad = bad + 1 end
    end
    if bad > 0 then log(string.format('%d keyframe(s) no validos en %s (se ignoran)', bad, path)) end
    return routes
end
local function f6(v) return string.format('%.6f', v) end
local function v3(v) return f6(v.x) .. ' ' .. f6(v.y) .. ' ' .. f6(v.z) end
local function q(s) return '"' .. tostring(s):gsub('[\r\n]', ' '):gsub('[\\"]', '\\%0') .. '"' end
local function short(v) local s = string.format('%.3f', v); s = s:gsub('(%.%d-)0+$', '%1'):gsub('%.$', ''); return s end
local function write(path, map, routes)
    for _, d in ipairs({ 'Config', 'Config/View', 'Config/View/Bookmarks' }) do pcall(lfs.mkdir, lfs.writedir() .. d) end
    local o = { '-- Recorridos de camara (' .. tostring(map):gsub('%c', ' ') .. '). Escrito por Camera6DOF (Deliverator).\r\n',
                '-- pos en metros (mundo de DCS), dir / up unitarios, fov en grados, t = segundos para llegar desde el keyframe anterior.\r\n',
                'Camera6DOF_Recorridos = {\r\n' }
    for i, r in ipairs(routes) do
        o[#o + 1] = string.format('    [%d] = {\r\n        ["name"] = %s,\r\n        ["loop"] = %s,\r\n    }%s\r\n', i, q(r.name), r.loop and 'true' or 'false', i < #routes and ',' or '')
    end
    o[#o + 1] = '}\r\nCamera6DOF_Keyframes = {\r\n'
    local n, all = 0, {}
    for i, r in ipairs(routes) do for _, k in ipairs(r.keys) do all[#all + 1] = { i, k } end end
    for _, x in ipairs(all) do
        n = n + 1
        local k = x[2]
        o[#o + 1] = string.format('    [%d] = {\r\n        ["route"] = %d,\r\n        ["pos"] = %s,\r\n        ["dir"] = %s,\r\n        ["up"] = %s,\r\n%s        ["t"] = %s,\r\n    }%s\r\n',
            n, x[1], q(v3(k.p)), q(v3(k.F)), q(v3(k.U)), k.fov and ('        ["fov"] = ' .. short(k.fov) .. ',\r\n') or '', short(k.t), n < #all and ',' or '')
    end
    o[#o + 1] = '}\r\n'
    local txt = table.concat(o)
    local tmp, old = path .. '.c6d_tmp', path .. '.c6d_old'
    local ft = io.open(tmp, 'wb')
    if ft then
        local okW = pcall(ft.write, ft, txt); ft:close()
        local chk = okW and io.open(tmp, 'rb')
        local back = chk and chk:read('*a'); if chk then chk:close() end
        if back == txt then
            pcall(os.remove, old)
            local moved = os.rename(path, old)
            if os.rename(tmp, path) then pcall(os.remove, old); RT.cache[path] = nil; return true end
            if moved then os.rename(old, path) end
        else pcall(os.remove, tmp) end
    end
    local f, err = io.open(path, 'wb')
    if not f then return false, err end
    f:write(txt); f:close()
    RT.cache[path] = nil
    return true
end
-- lista del mapa (se vuelve a leer si el archivo ha cambiado: el configurador puede editarlo con la mision en marcha)
local function routesOf(map)
    local path = RT.path(map)
    local okA, mt = pcall(lfs.attributes, path, 'modification')
    mt = okA and mt or nil
    local c = RT.cache[path]
    if c and c.mt == mt then return c.list, path end
    local list, err = load(path)
    if not list then
        if not (c and c.err == err) then log('no se pudo leer ' .. path .. ': ' .. tostring(err)) end
        RT.cache[path] = { mt = mt, list = nil, err = err }
        return nil, path, err
    end
    RT.cache[path] = { mt = mt, list = list }
    return list, path
end
RT.load, RT.routesOf = load, routesOf

---------------------------------------------------------------------------
-- Curva (v0.42.0, a peticion del usuario: con keyframes mal repartidos la de antes se pasaba y volvia, "elastica"). La FORMA y el
-- RITMO van por separado:
--   * forma: Catmull-Rom centripeta (alfa 0,5: sin lazos ni picos) por tramos de Hermite, con las tangentes recortadas a la
--     longitud del tramo y sin componente hacia atras: pasa exactamente por cada keyframe y no se sale del tramo;
--   * ritmo: la distancia recorrida en funcion del tiempo es una interpolacion monotona (Fritsch-Butland) por los puntos (tiempo
--     del keyframe, distancia hasta el): llega a cada keyframe en su tiempo, nunca retrocede ni se pasa, y la velocidad cambia
--     sin saltos de un tramo a otro (sin bucle, arranca y acaba parada);
--   * giro (cuaternion, componente a componente, normalizado) y zoom: interpolacion monotona en el tiempo por los mismos tiempos:
--     llegan a cada keyframe a la vez que la posicion y no se pasan.
---------------------------------------------------------------------------
local function qdot(a, b) return a.w * b.w + a.x * b.x + a.y * b.y + a.z * b.z end
local function vlen(v) return math.sqrt(dot(v, v)) end
local function vadd(a, b) return { x = a.x + b.x, y = a.y + b.y, z = a.z + b.z } end
-- pendiente monotona en un nodo (Fritsch-Butland: media armonica ponderada; 0 si cambia de sentido o falta un vecino)
local function fcSlope(yp, hp, y, yn, hn)
    if not (yp and yn) then return 0 end
    local dp, dn = (y - yp) / hp, (yn - y) / hn
    if dp * dn <= 0 then return 0 end
    return 3 * (hp + hn) / ((2 * hn + hp) / dp + (hn + 2 * hp) / dn)
end
local function herm1(a, ma, b, mb, h, s)              -- Hermite cubica escalar en s de 0 a 1 (pendientes por segundo, tramo de h s)
    local s2, s3 = s * s, s * s * s
    return (2 * s3 - 3 * s2 + 1) * a + (s3 - 2 * s2 + s) * h * ma + (-2 * s3 + 3 * s2) * b + (s3 - s2) * h * mb
end
local function hermV(a, ma, b, mb, s)                 -- Hermite cubica de vectores (tangentes ya en unidades del tramo)
    local s2, s3 = s * s, s * s * s
    local h00, h10, h01, h11 = 2 * s3 - 3 * s2 + 1, s3 - 2 * s2 + s, -2 * s3 + 3 * s2, s3 - s2
    return { x = h00 * a.x + h10 * ma.x + h01 * b.x + h11 * mb.x,
             y = h00 * a.y + h10 * ma.y + h01 * b.y + h11 * mb.y,
             z = h00 * a.z + h10 * ma.z + h01 * b.z + h11 * mb.z }
end
local ARC_N = 32                                      -- muestras por tramo para medir su longitud
-- curva de un recorrido (copia de sus keyframes): { n, total, loop, eval(tau) -> p, q, fov, i (tramo) }
function RT.curve(r)
    local K, n = r.keys, #r.keys
    local cv = { n = n, loop = r.loop and n >= 2, name = r.name }
    local loop = cv.loop
    local P, Q, Fv, D, T = {}, {}, {}, {}, {}
    local allFov = true
    for i, k in ipairs(K) do
        P[i] = { x = k.p.x, y = k.p.y, z = k.p.z }
        local qq = VEC.quat(k.F, k.U)
        local nn = math.sqrt(qdot(qq, qq)); qq = { w = qq.w / nn, x = qq.x / nn, y = qq.y / nn, z = qq.z / nn }
        if i > 1 and qdot(qq, Q[i - 1]) < 0 then qq = { w = -qq.w, x = -qq.x, y = -qq.y, z = -qq.z } end
        Q[i] = qq
        Fv[i] = k.fov
        if not k.fov then allFov = false end
        D[i] = math.max(0.05, tonumber(k.t) or 1)          -- segundos del tramo que LLEGA al keyframe i (el del 1: cierre del bucle)
    end
    T[1] = 0
    for i = 2, n do T[i] = T[i - 1] + D[i] end
    cv.total = (n >= 2) and (T[n] + (loop and D[1] or 0)) or 0
    if n < 2 then
        function cv.eval() return P[1], Q[1], Fv[1], 1 end
        return cv
    end
    local nseg = loop and n or n - 1
    local function nx(i) if i < n then return i + 1 end; return 1 end           -- keyframe siguiente (el n -> 1 solo en bucle)
    local function hseg(j) return D[nx(j)] end                                  -- duracion del tramo j -> siguiente
    -- forma: tangente centripeta (direccion) en cada nodo; en los extremos sin bucle, un punto fantasma en linea recta
    local function pt(i)
        if i >= 1 and i <= n then return P[i] end
        if loop then return P[(i - 1) % n + 1] end
        if i < 1 then return vadd(P[1], sub(P[1], P[2])) end
        return vadd(P[n], sub(P[n], P[n - 1]))
    end
    local function knot(a, b) return math.max(1e-4, math.sqrt(vlen(sub(b, a)))) end
    local TG = {}                                     -- derivada respecto al parametro centripeto en cada nodo
    for i = 1, n do
        local a, b, c = pt(i - 1), P[i], pt(i + 1)
        local d0, d1 = knot(a, b), knot(b, c)
        TG[i] = vadd(sub(scale(sub(b, a), 1 / d0), scale(sub(c, a), 1 / (d0 + d1))), scale(sub(c, b), 1 / d1))
    end
    -- tangentes de cada tramo en sus unidades (s de 0 a 1), recortadas: como mucho la longitud del tramo y nunca hacia atras
    local SEG, corner = {}, {}
    -- esquina: en ese keyframe la forma no puede seguir con la misma direccion (vuelve hacia atras); ahi el ritmo se para
    local function clampT(m, chord, L, i)
        if L < 1e-6 then return { x = 0, y = 0, z = 0 } end
        if dot(m, chord) <= 0 then corner[i] = true; return { x = 0, y = 0, z = 0 } end
        local ml = vlen(m)
        if ml > L then m = scale(m, L / ml) end
        return m
    end
    for j = 1, nseg do
        local k = nx(j)
        local chord = sub(P[k], P[j])
        local L = vlen(chord)
        local dk = knot(P[j], P[k])
        local sg = { a = P[j], b = P[k], ma = clampT(scale(TG[j], dk), chord, L, j), mb = clampT(scale(TG[k], dk), chord, L, k) }
        -- longitud por muestras (tabla para pasar de distancia a parametro)
        local cum, prev = { [0] = 0 }, sg.a
        for m = 1, ARC_N do
            local q = hermV(sg.a, sg.ma, sg.b, sg.mb, m / ARC_N)
            cum[m] = cum[m - 1] + vlen(sub(q, prev)); prev = q
        end
        sg.cum, sg.len = cum, cum[ARC_N]
        SEG[j] = sg
    end
    local S = { [1] = 0 }                             -- distancia hasta cada keyframe
    for i = 2, n do S[i] = S[i - 1] + SEG[i - 1].len end
    local Stot = loop and (S[n] + SEG[n].len) or S[n]
    -- ritmo y valores en el tiempo: pendiente monotona de cada nodo para una lista de valores Y (con el cierre del bucle)
    local function slopes(Y, wrapPrev, wrapNext)
        local M = {}
        for i = 1, n do
            local yp, hp, yn, hn
            if i > 1 then yp, hp = Y[i - 1], D[i] elseif loop then yp, hp = wrapPrev, D[1] end
            if i < n then yn, hn = Y[i + 1], D[i + 1] elseif loop then yn, hn = wrapNext, D[1] end
            M[i] = fcSlope(yp, hp, Y[i], yn, hn)
        end
        return M
    end
    local MS = slopes(S, S[n] - Stot, Stot)
    for i = 1, n do if corner[i] then MS[i] = 0 end end          -- en una esquina la camara llega parada (si no, cambiaria de golpe de sentido)
    local QC, MQ = { 'w', 'x', 'y', 'z' }, {}
    local qs = (loop and qdot(Q[n], Q[1]) < 0) and -1 or 1      -- signo del primero visto desde el ultimo (cierre del bucle)
    for _, c in ipairs(QC) do
        local Y = {}
        for i = 1, n do Y[i] = Q[i][c] end
        MQ[c] = slopes(Y, qs * Q[n][c], qs * Q[1][c])
    end
    local MF = nil
    if allFov then MF = slopes(Fv, Fv[n], Fv[1]) end
    local function arcU(sg, d)                         -- parametro del tramo a la distancia d desde su inicio
        if sg.len < 1e-6 then return 0 end
        if d <= 0 then return 0 end
        if d >= sg.len then return 1 end
        local cum, lo, hi = sg.cum, 0, ARC_N
        while hi - lo > 1 do local mid = math.floor((lo + hi) / 2); if cum[mid] <= d then lo = mid else hi = mid end end
        local span = cum[hi] - cum[lo]
        return (lo + (span > 0 and (d - cum[lo]) / span or 0)) / ARC_N
    end
    function cv.eval(tau)
        if loop then tau = tau % cv.total
        elseif tau <= 0 then return P[1], Q[1], Fv[1], 1
        elseif tau >= cv.total then return P[n], Q[n], Fv[n], n end
        local j = nseg
        for i = 1, n - 1 do if tau < T[i + 1] then j = i; break end end
        local k = nx(j)
        local h = hseg(j)
        local x = (tau - T[j]) / h
        if x < 0 then x = 0 elseif x > 1 then x = 1 end
        -- posicion: distancia recorrida (monotona) -> parametro del tramo -> punto de la curva
        local sEnd = (k == 1) and Stot or S[k]
        local sv = herm1(S[j], MS[j], sEnd, MS[k], h, x)
        local sg = SEG[j]
        local p = hermV(sg.a, sg.ma, sg.b, sg.mb, arcU(sg, sv - S[j]))
        -- giro: cada componente monotona en el tiempo; normalizado
        local sb = (k == 1) and qs or 1
        local qq = {}
        for _, c in ipairs(QC) do qq[c] = herm1(Q[j][c], MQ[c][j], sb * Q[k][c], sb * MQ[c][k], h, x) end
        local nn = math.sqrt(qdot(qq, qq))
        if nn < 1e-9 then qq = Q[j] else qq = { w = qq.w / nn, x = qq.x / nn, y = qq.y / nn, z = qq.z / nn } end
        local fv = nil
        if MF then fv = herm1(Fv[j], MF[j], Fv[k], MF[k], h, x) end
        return p, qq, fv, j
    end
    return cv
end

---------------------------------------------------------------------------
-- Reproduccion
---------------------------------------------------------------------------
local function sendFov(fv)
    if not fv then return end
    if fv < 3 then fv = 3 elseif fv > 160 then fv = 160 end
    if RT.lastFov and math.abs(RT.lastFov - fv) < 0.005 then return end
    RT.lastFov = fv
    C.hookSend('rf', string.format('%d %.3f', RT.playN or 0, fv))
end
-- empieza el recorrido r: viaje de A s desde la camara hasta el recorrido (que ya va en marcha si es un bucle) y luego la curva
local function start(r, now, cut)
    local BM = C.BM
    if not (BM and BM.routeStart and BM.readPose) then return false end
    local cv = RT.curve(r)
    if cv.n == 0 then notify('Recorrido ' .. r.name .. ': no tiene keyframes (anadelos con Anadir keyframe)'); return false end
    local A = cut and 0 or r.keys[1].t
    local t0 = now + A                                    -- reloj del recorrido: 0 al llegar al primer keyframe
    local cur = BM.readPose()
    if not cur then notify('Recorridos: no se puede leer la camara'); return false end
    local function at(tt) local p, qq, fv, j = cv.eval(tt - t0); return p, qq, fv, j end
    local p0, q0 = at(now)
    local p1, q1 = at(now + 0.01)
    local tv = scale(sub(p1, p0), 100)
    local tw = scale(MO.qlog(MO.qmul(q1, MO.qconj(q0))), 100)
    local v, w, fdt
    if C.camObs then v, w, fdt = C.camObs.vel(now) end
    local mo = MO.travel({ p = cur.p, q = cur.q, v = v, w = w }, { p = p0, q = q0, v = tv, w = tw }, A, now - (v and fdt or 0))
    RT.playN = (RT.playN or 0) + 1
    RT.lastFov = nil
    local play = { r = r, cv = cv, t0 = t0, A = A, kf = 0, n = cv.n, loop = cv.loop, startT = now }
    function play.pose(tnow)
        local p, qq, fv, j = at(tnow)
        local pp, q2 = MO.step(mo, { p = p, q = qq }, tnow)
        play.kf = (tnow < t0) and 0 or j
        -- zoom: durante el viaje inicial, del actual al del primer keyframe (lo hace el hook con el viaje); luego, el de la curva
        if tnow >= t0 then sendFov(fv) end
        local done = (not cv.loop) and (tnow - t0 >= cv.total)
        return pp, q2, done
    end
    play.tr = BM.routeStart(play, now, A)
    RT.play = play
    -- zoom del viaje inicial: hasta el del primer keyframe en A s (como un marcador)
    if r.keys[1].fov then
        C.hookSend('bm', string.format('rt-%d\t%.3f\t%.3f\t\t', RT.playN, r.keys[1].fov, A))
    end
    log(string.format('reproduciendo "%s" (%d keyframes, %.1f s%s, viaje %.1f s)', r.name, cv.n, cv.total, cv.loop and ', en bucle' or '', A))
    RT.force = true
    return true
end
function RT.playing()
    local p = RT.play
    if p and C.BM and C.BM.current and C.BM.current() == p.tr then return p end
    if p then
        RT.play = nil; RT.force = true
        log('recorrido terminado o soltado')
        C.hookSend('rf', string.format('%d -', RT.playN or 0))
    end
    return nil
end

---------------------------------------------------------------------------
-- Ordenes
---------------------------------------------------------------------------
local function uniqueName(list)
    local used = {}
    for _, r in ipairs(list) do used[r.name] = true end
    local k = #list + 1
    while used['Recorrido ' .. k] do k = k + 1 end
    return 'Recorrido ' .. k
end
local function selIdx(map, list)
    local i = RT.sel[map] or 1
    if i < 1 or i > #list then i = (#list > 0) and 1 or 0 end
    RT.sel[map] = i
    return i
end
local function save(path, map, list, what)
    local ok, err = write(path, map, list)
    if not ok then log('no se pudo escribir ' .. path .. ': ' .. tostring(err)); notify('Recorridos: no se puede escribir el archivo (mira el log)'); return false end
    log(what .. ' (' .. path .. ')')
    return true
end
-- cursor de keyframe (v0.19.0): el keyframe "actual" de cada recorrido, para ir a el, sustituirlo, insertar detras o borrarlo
local function curKey(map, i) return tostring(map) .. '#' .. tostring(i) end
local function cursor(map, i, r)
    local c = RT.cur[curKey(map, i)]
    if c and (c < 1 or c > #r.keys) then c = (#r.keys > 0) and #r.keys or nil end
    RT.cur[curKey(map, i)] = c
    return c
end
local function setCursor(map, i, c) RT.cur[curKey(map, i)] = c end
-- lleva la camara al keyframe k (viaje de dur s, como un marcador; con su zoom)
local function goKey(k, dur)
    local BM = C.BM
    if not (BM and BM.goPose) then return false end
    if RT.playing() then BM.cancel(); RT.playing() end
    if not BM.goPose(k.p, k.F, k.U, dur) then notify('Recorridos: no se puede leer la camara'); return false end
    if k.fov then
        RT.goN = (RT.goN or 0) + 1
        C.hookSend('bm', string.format('rtk-%d\t%.3f\t%.3f\t\t', RT.goN, k.fov, dur))
    end
    return true
end
function RT.command(op, map, fov, n, cut)
    map = tostring(map or '')
    if map == '' then map = RT.map or 'Mapa' end
    RT.map = map
    RT.force = true
    local now = C.now()
    if op == 'stop' then
        if RT.playing() then C.BM.cancel(); RT.playing(); notify('Recorrido parado') end
        return
    end
    local list, path = routesOf(map)
    if not list then notify('Recorridos: no se puede leer el archivo (mira el log)'); return end
    local i = selIdx(map, list)
    local r = list[i]
    if op == 'new' then
        list[#list + 1] = { name = uniqueName(list), loop = false, keys = {} }
        if save(path, map, list, 'nuevo: ' .. list[#list].name) then RT.sel[map] = #list; notify(string.format('%s (%d/%d): nuevo, sin keyframes', list[#list].name, #list, #list)) end
        return
    end
    if op == 'goto' then
        -- v0.19.0: reproducir el recorrido N directamente (lo elige)
        n = math.floor(tonumber(n) or 0)
        if n < 1 or n > #list then notify(string.format('No existe el recorrido %d (hay %d)', n, #list)); log(string.format('no existe el recorrido %d (hay %d)', n, #list)); return end
        RT.sel[map] = n
        r = list[n]
        if start(r, now, cut) then notify(string.format('Recorrido %d/%d: %s', n, #list, r.name)) end
        return
    end
    if op == 'next' or op == 'prev' then
        if #list == 0 then notify('No hay recorridos: crea uno con Anadir keyframe o Nuevo recorrido'); return end
        i = (i - 1 + (op == 'next' and 1 or -1)) % #list + 1
        RT.sel[map] = i
        r = list[i]
        notify(string.format('Recorrido %d/%d: %s (%d keyframes%s)', i, #list, r.name, #r.keys, r.loop and ', bucle' or ''))
        return
    end
    if op == 'add' then
        local BM = C.BM
        local cur = BM and BM.readPose and BM.readPose()
        if not cur then notify('Recorridos: no se puede leer la camara'); return end
        if not r then list[1] = { name = uniqueName(list), loop = false, keys = {} }; i = 1; RT.sel[map] = 1; r = list[1] end
        local F, U = VEC.axes(cur.q)
        fov = tonumber(fov)
        if not (fov and fov > 1 and fov < 170) then fov = nil end
        local t = tonumber(C.cfg.bookmarks.route_time) or 5
        r.keys[#r.keys + 1] = { p = cur.p, F = F, U = U, fov = fov, t = math.max(0.2, t) }
        if save(path, map, list, string.format('keyframe %d anadido a "%s"', #r.keys, r.name)) then
            setCursor(map, i, #r.keys)
            notify(string.format('%s: keyframe %d anadido (%g s)', r.name, #r.keys, t))
        end
        return
    end
    -- v0.19.0: editar keyframes desde el juego (el actual = el ultimo al que se fue, se anadio o se inserto)
    -- v0.43.0 (pagina de recorridos como la de elegir y tomar): elegir el keyframe anterior / siguiente sin mover la camara, y
    -- tomar el elegido (ir a el)
    if op == 'kf_sel_next' or op == 'kf_sel_prev' then
        if not r or #r.keys == 0 then notify('Recorridos: el recorrido elegido no tiene keyframes'); return end
        local c = cursor(map, i, r)
        local j
        if op == 'kf_sel_next' then j = c and (c % #r.keys + 1) or 1 else j = c and ((c - 2) % #r.keys + 1) or #r.keys end
        setCursor(map, i, j)
        notify(string.format('%s: keyframe %d/%d elegido', r.name, j, #r.keys))
        return
    end
    if op == 'kf_take' then
        if not r or #r.keys == 0 then notify('Recorridos: el recorrido elegido no tiene keyframes'); return end
        op, n = 'kf_goto', cursor(map, i, r) or 1
    end
    if op == 'kf_next' or op == 'kf_prev' or op == 'kf_goto' then
        if not r or #r.keys == 0 then notify('Recorridos: el recorrido elegido no tiene keyframes'); return end
        local c = cursor(map, i, r)
        local j
        if op == 'kf_goto' then
            j = math.floor(tonumber(n) or 0)
            if j < 1 or j > #r.keys then notify(string.format('%s: no existe el keyframe %d (hay %d)', r.name, j, #r.keys)); return end
        elseif op == 'kf_next' then j = c and (c % #r.keys + 1) or 1
        else j = c and ((c - 2) % #r.keys + 1) or #r.keys end
        setCursor(map, i, j)
        local dur = cut and 0 or (tonumber(C.cfg.bookmarks.duration) or 1)
        if goKey(r.keys[j], dur) then
            log(string.format('"%s": al keyframe %d/%d', r.name, j, #r.keys))
            notify(string.format('%s: keyframe %d/%d', r.name, j, #r.keys))
        end
        return
    end
    if op == 'kf_set' or op == 'kf_ins' then
        local BM = C.BM
        local cur = BM and BM.readPose and BM.readPose()
        if not cur then notify('Recorridos: no se puede leer la camara'); return end
        if not r then notify('No hay recorridos: crea uno con Anadir keyframe'); return end
        local F, U = VEC.axes(cur.q)
        fov = tonumber(fov)
        if not (fov and fov > 1 and fov < 170) then fov = nil end
        local c = cursor(map, i, r)
        if op == 'kf_set' then
            if not c then notify(r.name .. ': no hay keyframe actual (ve a uno con Keyframe siguiente / anterior)'); return end
            local k = r.keys[c]
            r.keys[c] = { p = cur.p, F = F, U = U, fov = fov, t = k.t }
            if save(path, map, list, string.format('keyframe %d de "%s" sustituido', c, r.name)) then
                notify(string.format('%s: keyframe %d/%d sustituido', r.name, c, #r.keys))
            end
        else
            local t = tonumber(C.cfg.bookmarks.route_time) or 5
            local at = (c or #r.keys) + 1
            table.insert(r.keys, at, { p = cur.p, F = F, U = U, fov = fov, t = math.max(0.2, t) })
            if save(path, map, list, string.format('keyframe insertado en "%s" (%d/%d)', r.name, at, #r.keys)) then
                setCursor(map, i, at)
                notify(string.format('%s: keyframe %d/%d insertado (%g s)', r.name, at, #r.keys, t))
            end
        end
        return
    end
    if not r then notify('No hay recorridos: crea uno con Anadir keyframe'); return end
    if op == 'kf_del' then
        local c = cursor(map, i, r)
        if not c then notify(r.name .. ': no hay keyframe actual (ve a uno con Keyframe siguiente / anterior)'); return end
        table.remove(r.keys, c)
        if save(path, map, list, string.format('keyframe %d borrado de "%s" (quedan %d)', c, r.name, #r.keys)) then
            setCursor(map, i, (#r.keys > 0) and math.max(1, c - 1) or nil)
            notify(string.format('%s: keyframe %d borrado (quedan %d)', r.name, c, #r.keys))
        end
        return
    end
    if op == 'del' then
        if #r.keys == 0 then notify(r.name .. ': no tiene keyframes'); return end
        table.remove(r.keys)
        if save(path, map, list, string.format('ultimo keyframe borrado de "%s" (quedan %d)', r.name, #r.keys)) then
            notify(string.format('%s: ultimo keyframe borrado (quedan %d)', r.name, #r.keys))
        end
        return
    end
    if op == 'loop' then
        r.loop = not r.loop
        if save(path, map, list, string.format('"%s": bucle %s', r.name, r.loop and 'encendido' or 'apagado')) then
            notify(string.format('%s: bucle %s', r.name, r.loop and 'encendido' or 'apagado'))
        end
        return
    end
    if op == 'play' or op == 'play_cut' then
        if start(r, now, op == 'play_cut') then notify(string.format('Recorrido %d/%d: %s', i, #list, r.name)) end
        return
    end
    log('orden desconocida: ' .. tostring(op))
end

-- estado para el control remoto ('rt'): nombre, i, n, keyframes, reproduciendo, bucle, keyframe por el que va, duracion (s),
-- keyframe actual (cursor de edicion, v0.19.0; 0 = ninguno)
function RT.publish(now, map)
    local p = RT.playing()
    if not (RT.force or now - RT.pubT >= 0.5) then return end
    RT.pubT, RT.force = now, false
    map = (map and map ~= '') and map or RT.map
    local list = map and routesOf(map)
    local function c(x) return (tostring(x or ''):gsub('[\t\r\n]', ' ')) end
    if not list then C.hookSend('rt', '\t0\t0\t0\t0\t0\t0\t0'); return end
    local i = selIdx(map, list)
    local r = list[i]
    local total = 0
    if r then total = RT.curve(r).total end
    -- v0.43.0: nombres de los recorridos anterior y siguiente (lo que elegirian las flechas)
    local pn, nn = '', ''
    if #list > 1 then pn = list[(i - 2) % #list + 1].name; nn = list[i % #list + 1].name end
    C.hookSend('rt', table.concat({ c(r and r.name or ''), i, #list, r and #r.keys or 0, p and 1 or 0, (r and r.loop) and 1 or 0,
        p and p.kf or 0, string.format('%.1f', total), r and cursor(map, i, r) or 0, c(pn), c(nn) }, '\t'))
end
function RT.reset() if RT.play then RT.play = nil end; RT.force = true; RT.cache = {}; RT.cur = {} end

return RT
end
