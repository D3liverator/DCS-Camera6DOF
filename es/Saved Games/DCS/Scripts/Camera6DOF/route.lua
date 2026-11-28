-- Camera6DOF - route.lua   (motor del mod, v0.18.0)
-- Hecho por Deliverator. Se puede redistribuir citando la autoria; no se permite su uso comercial sin contacto previo con el autor.
-- Recorridos de camara: listas propias de keyframes (posicion, orientacion con alabeo, zoom y velocidad del tramo que llega a
-- cada uno), fijas en el mapa, aparte de los marcadores. Un archivo por mapa (compartido entre instancias, como los marcadores):
--   Config\View\Bookmarks\Camera6DOF_Recorridos_<Mapa>.lua
--     Camera6DOF_Recorridos = { [1] = { ["name"] = "Recorrido 1", ["loop"] = false, ["blend"] = 3 }, ... }
--     Camera6DOF_Keyframes  = { [1] = { ["route"] = 1, ["pos"] = "x y z", ["dir"] = "x y z", ["up"] = "x y z", ["fov"] = 60, ["v"] = 30, ["t"] = 5 }, ... }
--   pos en metros (coordenadas del mundo de DCS), dir y up unitarios; v = m/s del tramo que llega a ese keyframe (en bucle, el del
--   primero es el del cierre); t = segundos: el del primero es el viaje desde donde este la camara; en los demas, lo que dura un
--   tramo que solo gira (menos de 1 m). blend = segundos de la transicion entre tramos (sin el, bookmarks.route_blend). Sin v
--   (recorridos anteriores a la v0.44.0) la velocidad sale de t. El orden es el de la lista.
-- Reproduccion (v0.44.0): curva redondeada (B-spline) a la velocidad de cada tramo (ver "Curva"). La lleva bookmarks.lua como un
-- viaje mas (B.tr.route): el seguimiento manda en la orientacion, la camara en mano se suma, mover un eje la suelta (sale con la
-- velocidad que llevaba) y cualquier otro viaje la quita.
-- Ordenes (control.lua): add | del | new | next | prev | loop | play | play_cut | stop; v0.19.0: goto (recorrido N) y edicion con
-- un keyframe actual: kf_next | kf_prev | kf_goto (ir a el) | kf_set (sustituirlo por la camara) | kf_ins (insertar detras) | kf_del;
-- v0.43.0: kf_sel_next | kf_sel_prev | kf_take; v0.44.0: kf_spd_up | kf_spd_down (velocidad del tramo al keyframe elegido);
-- v0.45.0: route_goto ('N,K': elegir el recorrido N e ir a su keyframe K, sin reproducir)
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
        if type(r) == 'table' then
            local bl = tonumber(r.blend)                                -- v0.44.0: segundos de la transicion entre tramos
            if not (finite(bl) and bl >= 0) then bl = nil elseif bl > 60 then bl = 60 end
            routes[#routes + 1] = { id = k, name = tostring(r.name or ('Recorrido ' .. #routes + 1)), loop = r.loop == true, blend = bl, keys = {} }
        end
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
        if not finite(t) then t = 5 end
        if r and p and F and U then
            local fov = tonumber(e.fov)
            if not (finite(fov) and fov > 1 and fov < 170) then fov = nil end
            local v = tonumber(e.v)                                      -- v0.44.0: m/s del tramo que llega a este keyframe
            if not (finite(v) and v > 0) then v = nil elseif v < 0.1 then v = 0.1 elseif v > 5000 then v = 5000 end
            r.keys[#r.keys + 1] = { p = p, F = F, U = U, fov = fov, v = v, t = math.max(0.2, math.min(3600, t)) }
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
                '-- pos en metros (mundo de DCS), dir / up unitarios, fov en grados, v = m/s del tramo que llega al keyframe, t = segundos\r\n',
                '-- (el del primero: viaje inicial; en los demas, lo que dura un tramo que solo gira), blend = segundos de la transicion.\r\n',
                'Camera6DOF_Recorridos = {\r\n' }
    for i, r in ipairs(routes) do
        o[#o + 1] = string.format('    [%d] = {\r\n        ["name"] = %s,\r\n        ["loop"] = %s,\r\n%s    }%s\r\n', i, q(r.name), r.loop and 'true' or 'false',
            r.blend and ('        ["blend"] = ' .. short(r.blend) .. ',\r\n') or '', i < #routes and ',' or '')
    end
    o[#o + 1] = '}\r\nCamera6DOF_Keyframes = {\r\n'
    local n, all = 0, {}
    for i, r in ipairs(routes) do for _, k in ipairs(r.keys) do all[#all + 1] = { i, k } end end
    for _, x in ipairs(all) do
        n = n + 1
        local k = x[2]
        o[#o + 1] = string.format('    [%d] = {\r\n        ["route"] = %d,\r\n        ["pos"] = %s,\r\n        ["dir"] = %s,\r\n        ["up"] = %s,\r\n%s%s        ["t"] = %s,\r\n    }%s\r\n',
            n, x[1], q(v3(k.p)), q(v3(k.F)), q(v3(k.U)), k.fov and ('        ["fov"] = ' .. short(k.fov) .. ',\r\n') or '',
            k.v and ('        ["v"] = ' .. short(k.v) .. ',\r\n') or '', short(k.t), n < #all and ',' or '')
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
-- Curva (v0.44.0, a peticion del usuario: la de antes, que pasaba por cada keyframe a su hora, se veia "elastica"). FORMA y
-- RITMO por separado:
--   * forma: B-spline cubica uniforme con los keyframes como puntos de control (sin bucle, el primero y el ultimo tres veces:
--     empieza en el primero y acaba en el ultimo). Siempre redondeada: no pasa exactamente por los keyframes intermedios, se
--     acerca a ellos sin picos ni lazos;
--   * ritmo: velocidad constante por tramo (v del keyframe al que llega, en m/s) y, entre dos tramos, transicion suave
--     (smootherstep) que dura unos `blend` s (del recorrido, o bookmarks.route_blend): la distancia recorrida en el tiempo sale de
--     integrar 1 / v. Sin bucle arranca y frena en `blend` s; tambien para (y vuelve a arrancar) donde la forma da la vuelta
--     (ida y vuelta, bucle de dos) y en un tramo que solo gira (menos de 1 m): ese dura sus segundos (t);
--   * giro (componentes del cuaternion, normalizado) y zoom: interpolacion monotona en el tiempo por los pasos por los keyframes
--     (llegan a los de cada keyframe cuando la camara pasa por su sitio, sin pasarse).
---------------------------------------------------------------------------
local function qdot(a, b) return a.w * b.w + a.x * b.x + a.y * b.y + a.z * b.z end
local function vlen(v) return math.sqrt(dot(v, v)) end
local function smoother(x) if x <= 0 then return 0 elseif x >= 1 then return 1 end; return x * x * x * (x * (6 * x - 15) + 10) end
local function smootherI(x)                           -- integral de smoother de 0 a x (vale 0,5 en 1)
    if x <= 0 then return 0 elseif x >= 1 then return 0.5 end
    return x * x * x * x * (x * (x - 3) + 2.5)
end
local function herm1(a, ma, b, mb, h, s)              -- Hermite cubica escalar en s de 0 a 1 (pendientes por unidad, tramo de h)
    local s2, s3 = s * s, s * s * s
    return (2 * s3 - 3 * s2 + 1) * a + (s3 - 2 * s2 + s) * h * ma + (-2 * s3 + 3 * s2) * b + (s3 - s2) * h * mb
end
local function bsw(u)                                 -- pesos de la B-spline cubica uniforme
    local u2, u3, w = u * u, u * u * u, 1 - u
    return w * w * w / 6, (3 * u3 - 6 * u2 + 4) / 6, (-3 * u3 + 3 * u2 + 3 * u + 1) / 6, u3 / 6
end
local ARC_N = 64                                      -- muestras por tramo de la B-spline para medir su longitud
local HOLD_LEN = 1.0                                  -- m: un tramo mas corto solo gira (dura sus segundos)
local curveOf
-- v0.46.0: la curva de un recorrido largo tarda 10-25 ms: para el estado se hace a trozos, un poco en cada fotograma
-- (coroutine, como los grupos de aviones). pace(n) cuenta el trabajo hecho (n = evaluaciones de la curva, mas o menos) y, si la
-- curva se esta haciendo a trozos (PACE no es nil), cede al llegar a SLICE. Se cuenta trabajo, no tiempo: sale igual siempre
local PACE = nil
local SLICE = 1000
local function pace(n)
    if PACE then
        PACE = PACE + n
        if PACE >= SLICE then PACE = 0; coroutine.yield() end
    end
end
local SPEEDS = { 1, 2, 3, 5, 7, 10, 15, 20, 25, 30, 40, 50, 60, 70, 80, 100, 120, 150, 200, 250, 300, 400, 500, 700, 1000, 1500, 2000 }
RT.SPEEDS = SPEEDS
-- pendiente monotona en un nodo (Fritsch-Butland: media armonica ponderada; 0 si cambia de sentido o falta un vecino)
local function fcSlope(yp, hp, y, yn, hn)
    if not (yp and yn) or hp <= 0 or hn <= 0 then return 0 end
    local dp, dn = (y - yp) / hp, (yn - y) / hn
    if dp * dn <= 0 then return 0 end
    return 3 * (hp + hn) / ((2 * hn + hp) / dp + (hn + 2 * hp) / dn)
end
-- curva de un recorrido: { n, total, loop, V (m/s del tramo que llega a cada keyframe), T (paso por cada keyframe),
-- eval(tau) -> p, q, fov, tramo }
function RT.curve(r)
    local K, n = r.keys, #r.keys
    local cv = { n = n, loop = r.loop and n >= 2, name = r.name, V = {}, T = {}, total = 0 }
    local loop = cv.loop
    local P, Q, Fv = {}, {}, {}
    local allFov = true
    for i, k in ipairs(K) do
        P[i] = { x = k.p.x, y = k.p.y, z = k.p.z }
        local qq = VEC.quat(k.F, k.U)
        local nn = math.sqrt(qdot(qq, qq)); qq = { w = qq.w / nn, x = qq.x / nn, y = qq.y / nn, z = qq.z / nn }
        if i > 1 and qdot(qq, Q[i - 1]) < 0 then qq = { w = -qq.w, x = -qq.x, y = -qq.y, z = -qq.z } end
        Q[i] = qq
        Fv[i] = k.fov
        if not k.fov then allFov = false end
    end
    if n < 2 then
        function cv.eval() return P[1], Q[1], Fv[1], 1 end
        return cv
    end
    local bk = C.cfg.bookmarks or {}
    local blend = tonumber(r.blend) or tonumber(bk.route_blend) or 3
    if not finite(blend) or blend < 0 then blend = 0 elseif blend > 60 then blend = 60 end
    cv.blend = blend
    -- FORMA: puntos de control de cada tramo de la B-spline (sin bucle, los extremos tres veces). Un bucle de dos keyframes es
    -- una ida y vuelta (pp) por la forma sin bucle: la B-spline cerrada de dos puntos se quedaria en el tercio central
    local pp = loop and n == 2
    local sloop = loop and not pp                      -- bucle cerrado (tres keyframes o mas)
    local nseg = sloop and n or (n + 1)
    local SEGC = {}
    for j = 1, nseg do
        local c = {}
        for m = 0, 3 do
            local idx
            if sloop then idx = (j - 2 + m) % n + 1
            else
                local t = j + m
                if t <= 3 then idx = 1 elseif t >= n + 2 then idx = n else idx = t - 2 end
            end
            c[m + 1] = idx
        end
        SEGC[j] = c
    end
    local function posAt(j, u)
        local c = SEGC[j]
        local w0, w1, w2, w3 = bsw(u)
        local a, b, d, e = P[c[1]], P[c[2]], P[c[3]], P[c[4]]
        return { x = w0 * a.x + w1 * b.x + w2 * d.x + w3 * e.x, y = w0 * a.y + w1 * b.y + w2 * d.y + w3 * e.y, z = w0 * a.z + w1 * b.z + w2 * d.z + w3 * e.z }
    end
    local function velAt(j, u)                         -- |derivada| respecto al parametro
        local c = SEGC[j]
        local w = 1 - u
        local d0, d1, d2, d3 = -w * w / 2, (3 * u * u - 4 * u) / 2, (-3 * u * u + 2 * u + 1) / 2, u * u / 2
        local a, b, d, e = P[c[1]], P[c[2]], P[c[3]], P[c[4]]
        return vlen({ x = d0 * a.x + d1 * b.x + d2 * d.x + d3 * e.x, y = d0 * a.y + d1 * b.y + d2 * d.y + d3 * e.y, z = d0 * a.z + d1 * b.z + d2 * d.z + d3 * e.z })
    end
    -- longitud de cada tramo de la B-spline (Simpson) y |derivada| en cada muestra: tabla para pasar de distancia a parametro
    local SEG, SS = {}, { [1] = 0 }
    for j = 1, nseg do
        local cum, pts, dl = { [0] = 0 }, { [0] = posAt(j, 0) }, { [0] = velAt(j, 0) }
        for m = 1, ARC_N do
            pts[m] = posAt(j, m / ARC_N)
            dl[m] = velAt(j, m / ARC_N)
            cum[m] = cum[m - 1] + (dl[m - 1] + 4 * velAt(j, (m - 0.5) / ARC_N) + dl[m]) / (6 * ARC_N)
        end
        SEG[j] = { cum = cum, pts = pts, dl = dl, len = cum[ARC_N] }
        pace(3 * ARC_N)
        SS[j + 1] = SS[j] + cum[ARC_N]
    end
    local Sl = SS[nseg + 1]                           -- longitud de la forma
    local Stot = pp and 2 * Sl or Sl                  -- longitud del camino (ida y vuelta: dos veces)
    local function arcU(sg, d)
        if sg.len < 1e-9 or d <= 0 then return 0 end
        if d >= sg.len then return 1 end
        local cum, lo, hi = sg.cum, 0, ARC_N
        while hi - lo > 1 do local mid = math.floor((lo + hi) / 2); if cum[mid] <= d then lo = mid else hi = mid end end
        local span = cum[hi] - cum[lo]
        if span <= 0 then return lo / ARC_N end
        -- Hermite de u(s) con du/ds = 1 / |derivada| en las dos muestras (la pendiente, como mucho 3 veces la media)
        local du = 1 / ARC_N
        local mean = du / span
        local function sl(v) if v * mean * 3 < 1 then return 3 * mean end; return 1 / v end
        local u = herm1(lo / ARC_N, sl(sg.dl[lo]), hi / ARC_N, sl(sg.dl[hi]), span, (d - cum[lo]) / span)
        if u < lo / ARC_N then u = lo / ARC_N elseif u > hi / ARC_N then u = hi / ARC_N end
        return u
    end
    -- en bucle la distancia se cuenta desde el punto de la curva mas cercano al keyframe 1 (SH)
    local SH = 0
    local function posOfS(s)                          -- distancia (sin dar la vuelta en bucle) -> punto de la curva
        if Sl < 1e-6 then return posAt(1, 0) end       -- todos los keyframes en el mismo sitio (solo gira): x % 0 seria NaN
        if sloop then s = (s + SH) % Sl
        elseif pp then s = s % Stot; if s > Sl then s = Stot - s end end
        if s <= 0 then return posAt(1, 0) end
        if s >= Sl then return posAt(nseg, 1) end
        local lo, hi = 1, nseg + 1
        while hi - lo > 1 do local mid = math.floor((lo + hi) / 2); if SS[mid] <= s then lo = mid else hi = mid end end
        return posAt(lo, arcU(SEG[lo], s - SS[lo]))
    end
    -- donde pasa cada keyframe: el punto de la curva mas cercano a el (en los tramos de la B-spline en los que influye)
    local function nearest(i)
        local best, bs = 1e30, 0
        for j = 1, nseg do
            local c = SEGC[j]
            if c[1] == i or c[2] == i or c[3] == i or c[4] == i then
                local sg = SEG[j]
                pace(ARC_N)
                for m = 0, ARC_N do
                    local d = vlen(sub(sg.pts[m], P[i]))
                    if d < best - 1e-9 then
                        best = d
                        -- afina entre las muestras vecinas (la distancia en el tramo es casi una parabola)
                        local s0 = SS[j] + sg.cum[m]
                        bs = s0
                        if m > 0 and m < ARC_N then
                            local dm, dp = vlen(sub(sg.pts[m - 1], P[i])), vlen(sub(sg.pts[m + 1], P[i]))
                            local den = dm - 2 * d + dp
                            if den > 1e-12 then
                                local x = 0.5 * (dm - dp) / den
                                if x > 0 then bs = s0 + x * (sg.cum[m + 1] - sg.cum[m]) else bs = s0 + x * (sg.cum[m] - sg.cum[m - 1]) end
                            end
                        end
                    end
                end
            end
        end
        return bs
    end
    local Sk = {}
    if pp then Sk[1], Sk[2], Sk[3] = 0, Sl, Stot
    elseif loop then
        -- v0.45.1: cada keyframe, por delante del anterior (lo que avanza desde el, sin dar mas de una vuelta). Antes se media
        -- desde el keyframe 1 y un keyframe en el mismo sitio que el 1 (o un pelo por detras de otro) caia al otro extremo de la
        -- vuelta: la camara se paraba a girar en el keyframe anterior, lejos de su sitio
        SH = nearest(1)
        Sk[1] = 0
        local tol = math.min(5, 0.02 * Stot)
        for i = 2, n do
            local d = 0
            if Stot > 1e-6 then
                d = (nearest(i) - SH - Sk[i - 1]) % Stot
                if d > Stot - tol then d = 0 end       -- un pelo por detras del anterior: en el mismo sitio
            end
            Sk[i] = math.min(Stot, Sk[i - 1] + d)
        end
        Sk[n + 1] = Stot
    else
        Sk[1] = 0
        for i = 2, n - 1 do Sk[i] = nearest(i) end
        Sk[n] = Stot
    end
    for i = 2, n do if Sk[i] < Sk[i - 1] then Sk[i] = Sk[i - 1] end end          -- en orden (por si la forma se cruza)
    -- tramos (el tramo l va del keyframe l al siguiente) y su velocidad
    local m = loop and n or (n - 1)
    local LS, LE, LL, LV, HOLD, LD = {}, {}, {}, {}, {}, {}
    local function arrive(l) if l < n then return l + 1 end; return 1 end
    local defV = tonumber(bk.route_speed) or 30
    for l = 1, m do
        LS[l], LE[l] = Sk[l], Sk[l + 1]
        LL[l] = LE[l] - LS[l]
        local k = K[arrive(l)]
        local v = tonumber(k.v)
        if not (finite(v) and v > 0) then
            -- sin velocidad guardada (recorridos anteriores a la v0.44.0): la que daba su tiempo
            v = (LL[l] >= HOLD_LEN) and (LL[l] / math.max(0.2, tonumber(k.t) or 5)) or defV
        end
        if v < 0.1 then v = 0.1 elseif v > 5000 then v = 5000 end
        LV[l] = v
        cv.V[arrive(l)] = v
        HOLD[l] = LL[l] < HOLD_LEN
        LD[l] = math.max(0.2, tonumber(k.t) or 5)
    end
    -- paradas (en un keyframe): extremos sin bucle, junto a un tramo que solo gira, y donde la forma da la vuelta
    local function prevLeg(b) if b > 1 then return b - 1 end; return loop and m or nil end   -- tramo que llega al keyframe b
    local function nextLeg(b) if b <= m then return b end; return nil end                     -- tramo que sale del keyframe b
    local STOP, BW = {}, {}
    for b = 1, n do
        local la, lc = prevLeg(b), nextLeg(b)
        local stop = not (la and lc) or HOLD[la] or HOLD[lc]
        if not stop then
            local pa, pn = P[(b - 2) % n + 1], P[b % n + 1]
            local around = vlen(sub(P[b], pa)) + vlen(sub(pn, P[b]))
            if around > 1e-3 and vlen(sub(pn, pa)) < 0.1 * around then stop = true end
        end
        STOP[b] = stop
        if not stop then
            local Va, Vc = LV[la], LV[lc]
            local w = blend * (Va + Vc) / 4
            BW[b] = { Va = Va, Vc = Vc, h1 = math.min(w, 0.45 * LL[la]), h2 = math.min(w, 0.45 * LL[lc]) }
        end
    end
    local function vLeg(l, s)                         -- velocidad en el tramo l a la distancia s
        local bs = BW[l]
        if bs and bs.h1 + bs.h2 > 0 and s < LS[l] + bs.h2 then
            return bs.Va + (bs.Vc - bs.Va) * smoother((s - (LS[l] - bs.h1)) / (bs.h1 + bs.h2))
        end
        local be = BW[arrive(l)]
        if be and be.h1 + be.h2 > 0 and s > LE[l] - be.h1 then
            return be.Va + (be.Vc - be.Va) * smoother((s - (LE[l] - be.h1)) / (be.h1 + be.h2))
        end
        return LV[l]
    end
    -- RITMO: tramos seguidos sin paradas = una carrera: tabla de tiempo (sin arranque ni frenada) por distancia, integrando 1 / v
    local function moveRun(legs, offs, ramps)
        local run = { legs = legs, offs = offs, sa = offs[1], sb = offs[#offs] + LL[legs[#legs]] }
        local len = run.sb - run.sa
        -- nodos de la tabla: cada 4 m, o mas juntos si alguna transicion de velocidad es corta (8 por transicion como poco)
        local wmin = 32
        for _, l in ipairs(legs) do
            local bw = BW[l]
            if bw and bw.h1 + bw.h2 > 0 and bw.h1 + bw.h2 < wmin then wmin = bw.h1 + bw.h2 end
        end
        local M = math.max(64, math.min(4000, math.ceil(len / math.max(0.25, wmin / 8))))
        local kc = 1                                  -- (la tabla se hace de principio a fin: el tramo solo avanza)
        local function vRun(s)
            while kc < #legs and s >= offs[kc + 1] do kc = kc + 1 end
            while kc > 1 and s < offs[kc] do kc = kc - 1 end
            local l = legs[kc]
            return vLeg(l, LS[l] + (s - offs[kc]))
        end
        local Su, Uu, Vu = { [0] = run.sa }, { [0] = 0 }, { [0] = vRun(run.sa) }
        local ds = len / M
        for i = 1, M do
            local s1 = run.sa + i * ds
            local vm, v1 = vRun(s1 - ds / 2), vRun(s1)
            Su[i], Vu[i] = s1, v1
            Uu[i] = Uu[i - 1] + ds / 6 * (1 / Vu[i - 1] + 4 / vm + 1 / v1)
            if i % 64 == 0 then pace(128) end
        end
        local U = Uu[M]
        local E = ramps and math.min(blend, U) or 0
        run.U, run.E, run.T = U, E, U + E
        local function uOf(t)                         -- tiempo de la carrera -> tiempo sin arranque ni frenada
            if E > 0 then
                if t < E then return E * smootherI(t / E) end
                if t > run.T - E then return U - E * smootherI((run.T - t) / E) end
            end
            return t - E / 2
        end
        local function tOf(u)                         -- al reves
            local function inv(y)                     -- x en 0..1 con smootherI(x) = y
                local lo, hi = 0, 1
                for _ = 1, 40 do local mid = (lo + hi) / 2; if smootherI(mid) < y then lo = mid else hi = mid end end
                return (lo + hi) / 2
            end
            if E > 0 then
                if u < E / 2 then return E * inv(u / E) end
                if u > U - E / 2 then return run.T - E * inv((U - u) / E) end
            end
            return u + E / 2
        end
        function run.sAt(t)
            local u = uOf(t)
            if u <= 0 then return run.sa end
            if u >= U then return run.sb end
            local lo, hi = 0, M
            while hi - lo > 1 do local mid = math.floor((lo + hi) / 2); if Uu[mid] <= u then lo = mid else hi = mid end end
            local h = Uu[hi] - Uu[lo]
            local x = h > 0 and (u - Uu[lo]) / h or 0
            local s = herm1(Su[lo], Vu[lo], Su[hi], Vu[hi], h, x)
            if s < Su[lo] then s = Su[lo] elseif s > Su[hi] then s = Su[hi] end
            return s
        end
        function run.tOfS(s)
            local i = math.max(0, math.min(M - 1, math.floor((s - run.sa) / ds)))
            local x = ds > 0 and (s - Su[i]) / ds or 0
            if x < 0 then x = 0 elseif x > 1 then x = 1 end
            return tOf(Uu[i] + (Uu[i + 1] - Uu[i]) * x)
        end
        return run
    end
    local function holdRun(l, off)                    -- tramo que solo gira: quieto sus segundos
        local run = { T = LD[l], legs = { l }, offs = { off }, hold = true }
        function run.sAt() return off end
        function run.tOfS() return 0 end
        return run
    end
    local runs = {}
    local function build(L0)
        local legs, offs, off = nil, nil, LS[L0]
        local function close() if legs then runs[#runs + 1] = moveRun(legs, offs, true); legs = nil end end
        local l = L0
        for _ = 1, m do
            if HOLD[l] then close(); runs[#runs + 1] = holdRun(l, off)
            else
                if legs and STOP[l] then close() end
                if not legs then legs, offs = {}, {} end
                legs[#legs + 1] = l; offs[#offs + 1] = off
            end
            off = off + LL[l]
            l = (l % m) + 1
        end
        close()
    end
    local pieces = {}
    local anyStop = false
    for b = 1, n do if STOP[b] then anyStop = true; break end end
    if loop and not anyStop then
        local legs, offs = {}, {}
        for l = 1, m do legs[l] = l; offs[l] = LS[l] end
        local run = moveRun(legs, offs, false)
        pieces[1] = { run = run, ta = 0, tb = run.T }
    elseif not loop then
        build(1)
        for _, run in ipairs(runs) do pieces[#pieces + 1] = { run = run, ta = 0, tb = run.T } end
    else
        local b0 = 1
        while not STOP[b0] do b0 = b0 + 1 end
        build(b0)
        if b0 == 1 then
            for _, run in ipairs(runs) do pieces[#pieces + 1] = { run = run, ta = 0, tb = run.T } end
        else
            -- el keyframe 1 cae a mitad de la ultima carrera (la que da la vuelta): se empieza ahi
            local last = runs[#runs]
            local tk = last.tOfS(Stot)
            pieces[1] = { run = last, ta = tk, tb = last.T }
            for i = 1, #runs - 1 do pieces[#pieces + 1] = { run = runs[i], ta = 0, tb = runs[i].T } end
            pieces[#pieces + 1] = { run = last, ta = 0, tb = tk }
        end
    end
    local total = 0
    for _, pc in ipairs(pieces) do pc.at = total; total = total + (pc.tb - pc.ta) end
    cv.total, cv.stops = total, STOP
    -- paso por cada keyframe (el del inicio de cada tramo, dentro de su trozo de la carrera)
    local T = cv.T
    for _, pc in ipairs(pieces) do
        local run = pc.run
        for k2, l in ipairs(run.legs) do
            local tl = run.hold and 0 or run.tOfS(run.offs[k2])
            if not T[l] and tl >= pc.ta - 1e-6 and tl <= pc.tb + 1e-6 then T[l] = pc.at + (tl - pc.ta) end
        end
    end
    T[1] = 0
    if not loop then T[n] = total end
    for i = 2, n do if not T[i] then T[i] = T[i - 1] end; if T[i] < T[i - 1] then T[i] = T[i - 1] end end
    -- GIRO y ZOOM: interpolacion monotona en el tiempo por los pasos por los keyframes (llegan a cada uno a la vez que la camara
    -- pasa por su sitio y no se pasan)
    local function hNext(i) if i < n then return T[i + 1] - T[i] end; return total - T[n] end
    local function slopes(Y, wrapPrev, wrapNext)
        local M = {}
        for i = 1, n do
            local yp, hp, yn, hn
            if i > 1 then yp, hp = Y[i - 1], T[i] - T[i - 1] elseif loop then yp, hp = wrapPrev, total - T[n] end
            if i < n then yn, hn = Y[i + 1], T[i + 1] - T[i] elseif loop then yn, hn = wrapNext, total - T[n] end
            M[i] = fcSlope(yp, hp, Y[i], yn, hn)
        end
        return M
    end
    local QC, MQ = { 'w', 'x', 'y', 'z' }, {}
    local qs = (loop and qdot(Q[n], Q[1]) < 0) and -1 or 1
    for _, c in ipairs(QC) do
        local Y = {}
        for i = 1, n do Y[i] = Q[i][c] end
        MQ[c] = slopes(Y, qs * Q[n][c], qs * Q[1][c])
    end
    local MF = allFov and slopes(Fv, Fv[n], Fv[1]) or nil
    local function rotFov(tau)
        local j = n
        for i = 1, n - 1 do if tau < T[i + 1] then j = i; break end end
        if not loop and j == n then return Q[n], Fv[n] end
        local k = (j < n) and (j + 1) or 1
        local h = hNext(j)
        if h <= 1e-9 then return Q[k], Fv[k] end
        local x = (tau - T[j]) / h
        if x < 0 then x = 0 elseif x > 1 then x = 1 end
        local sb = (k == 1) and qs or 1
        local qq = {}
        for _, c in ipairs(QC) do qq[c] = herm1(Q[j][c], MQ[c][j], sb * Q[k][c], sb * MQ[c][k], h, x) end
        local nn = math.sqrt(qdot(qq, qq))
        if nn < 1e-9 then qq = Q[j] else qq = { w = qq.w / nn, x = qq.x / nn, y = qq.y / nn, z = qq.z / nn } end
        local fv = nil
        if MF then fv = herm1(Fv[j], MF[j], Fv[k], MF[k], h, x) end
        return qq, fv
    end
    local function legOf(s)
        local l = 1
        for i = 2, m do if Sk[i] <= s + 1e-9 then l = i end end
        return l
    end
    cv.Sk, cv.posOfS = Sk, posOfS
    function cv.eval(tau)
        if total <= 0 then return P[1], Q[1], Fv[1], 1 end
        if loop then tau = tau % total
        elseif tau <= 0 then return P[1], Q[1], Fv[1], 1
        elseif tau >= total then return P[n], Q[n], Fv[n], n end
        local pc = pieces[#pieces]
        for _, x in ipairs(pieces) do if tau < x.at + (x.tb - x.ta) then pc = x; break end end
        local s = pc.run.sAt(pc.ta + (tau - pc.at))
        local qq, fv = rotFov(tau)
        if loop and Stot > 1e-6 then s = s % Stot end
        return posOfS(s), qq, fv, legOf(s)
    end
    return cv
end
-- curva de un recorrido para el estado y para reproducirlo (se guarda mientras no cambie el recorrido: al guardar un cambio el
-- archivo se vuelve a leer y los recorridos son tablas nuevas)
local CVC = setmetatable({}, { __mode = 'k' })
local PEND = nil                                      -- la curva que se esta haciendo a trozos: { r, c }
local function curveSig(r)
    local bk = C.cfg.bookmarks or {}
    return string.format('%d %s %s %s %s', #r.keys, tostring(r.loop), tostring(r.blend), tostring(bk.route_blend), tostring(bk.route_speed))
end
-- lazy = para el estado: si no esta hecha se empieza (o se sigue) a trozos y devuelve nil hasta que este. Sin lazy (reproducir,
-- cambiar la velocidad) hace falta ya: se hace, o se termina, de una vez
curveOf = function(r, lazy)
    local sig = curveSig(r)
    local c = CVC[r]
    if c and c.sig == sig and c.cv then return c.cv end
    if not lazy or (c and c.sig == sig and c.bad) then
        if PEND and PEND.r == r then PEND = nil end
        local cv = RT.curve(r)                        -- (PACE es nil: de una vez)
        CVC[r] = { sig = sig, cv = cv }
        return cv
    end
    if not (PEND and PEND.r == r and PEND.c.sig == sig) then
        c = { sig = sig, co = coroutine.create(function() return RT.curve(r) end) }
        PEND = { r = r, c = c }
    end
    return nil
end
-- un trozo de la curva pendiente (cada fotograma, desde RT.publish). Si falla, se olvida: quien la pida la hara de una vez y
-- el error saldra como antes
local function curveTick()
    local pd = PEND
    if not pd then return end
    PACE = 0
    local ok, res = coroutine.resume(pd.c.co)
    PACE = nil
    if not ok then PEND = nil; CVC[pd.r] = { sig = pd.c.sig, bad = true }; log('curva a trozos: ' .. tostring(res)); return end
    if coroutine.status(pd.c.co) == 'dead' then
        PEND = nil
        if type(res) == 'table' and curveSig(pd.r) == pd.c.sig then
            CVC[pd.r] = { sig = pd.c.sig, cv = res }
            RT.force = true                           -- el estado, con la duracion y la velocidad ya calculadas
        end
    end
end
RT.curvePending = function() return PEND ~= nil end
-- (pruebas) la curva hecha a trozos, de principio a fin, y cuantos trozos han sido
function RT.curveSliced(r, each)
    local co, n = coroutine.create(function() return RT.curve(r) end), 0
    local res
    repeat
        PACE = 0
        local ok, x = coroutine.resume(co)
        PACE = nil
        if not ok then error(x, 0) end
        n, res = n + 1, x
        if each then each(n) end
    until coroutine.status(co) == 'dead'
    return res, n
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
    local cv = curveOf(r)                                 -- (la del estado, ya hecha casi siempre: construirla tarda 10-25 ms en un recorrido largo)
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
    if not ok then
        -- lo que se cambio en memoria no esta en el archivo: se vuelve a leer (v0.45.1; antes el estado ensenaba un cambio sin guardar)
        RT.cache[path] = nil
        log('no se pudo escribir ' .. path .. ': ' .. tostring(err)); notify('Recorridos: no se puede escribir el archivo (mira el log)'); return false
    end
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
-- segundos (viaje inicial, o lo que dura un tramo que solo gira) y m/s de un keyframe nuevo
local function newKey()
    local bk = C.cfg.bookmarks or {}
    local t = math.max(0.2, tonumber(bk.route_time) or 5)
    local v = math.max(0.1, tonumber(bk.route_speed) or 30)
    return t, v
end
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
    if op == 'route_goto' then
        -- v0.45.0: elegir el recorrido N (para esta instancia) y llevar la camara a su keyframe K, sin reproducirlo
        local rn, kn = tostring(n or ''):match('^(%d+),(%d+)$')
        rn, kn = tonumber(rn) or 0, tonumber(kn) or 1
        if rn < 1 or rn > #list then notify(string.format('No existe el recorrido %d (hay %d)', rn, #list)); log(string.format('no existe el recorrido %d (hay %d)', rn, #list)); return end
        RT.sel[map] = rn
        r = list[rn]
        if #r.keys == 0 then notify(string.format('Recorrido %d/%d: %s (sin keyframes)', rn, #list, r.name)); return end
        if kn < 1 or kn > #r.keys then
            notify(string.format('Recorrido %d/%d: %s elegido; no existe el keyframe %d (hay %d)', rn, #list, r.name, kn, #r.keys)); return
        end
        setCursor(map, rn, kn)
        local dur = cut and 0 or (tonumber(C.cfg.bookmarks.duration) or 1)
        if goKey(r.keys[kn], dur) then
            log(string.format('"%s" (%d/%d) elegido: al keyframe %d/%d%s', r.name, rn, #list, kn, #r.keys, cut and ' [corte]' or ''))
            notify(string.format('Recorrido %d/%d: %s, keyframe %d/%d', rn, #list, r.name, kn, #r.keys))
        end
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
        local t, v = newKey()
        r.keys[#r.keys + 1] = { p = cur.p, F = F, U = U, fov = fov, v = v, t = t }
        if save(path, map, list, string.format('keyframe %d anadido a "%s"', #r.keys, r.name)) then
            setCursor(map, i, #r.keys)
            if #r.keys == 1 then notify(string.format('%s: keyframe %d anadido (viaje inicial %g s)', r.name, #r.keys, t))
            else notify(string.format('%s: keyframe %d anadido (%g m/s)', r.name, #r.keys, v)) end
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
            r.keys[c] = { p = cur.p, F = F, U = U, fov = fov, v = k.v, t = k.t }
            if save(path, map, list, string.format('keyframe %d de "%s" sustituido', c, r.name)) then
                notify(string.format('%s: keyframe %d/%d sustituido', r.name, c, #r.keys))
            end
        else
            local t, v = newKey()
            local at = (c or #r.keys) + 1
            table.insert(r.keys, at, { p = cur.p, F = F, U = U, fov = fov, v = v, t = t })
            if save(path, map, list, string.format('keyframe insertado en "%s" (%d/%d)', r.name, at, #r.keys)) then
                setCursor(map, i, at)
                notify(string.format('%s: keyframe %d/%d insertado (%g m/s)', r.name, at, #r.keys, v))
            end
        end
        return
    end
    if not r then notify('No hay recorridos: crea uno con Anadir keyframe'); return end
    -- v0.44.0: velocidad del tramo que llega al keyframe elegido (escalones de SPEEDS)
    if op == 'kf_spd_up' or op == 'kf_spd_down' then
        local c = cursor(map, i, r)
        if not c then notify(r.name .. ': no hay keyframe elegido (elige uno con las flechas)'); return end
        if c == 1 and not r.loop then notify(r.name .. ': el keyframe 1 es el inicio: no tiene tramo (su tiempo es el del viaje inicial)'); return end
        local v0 = r.keys[c].v or curveOf(r).V[c] or tonumber(C.cfg.bookmarks.route_speed) or 30
        local v
        if op == 'kf_spd_up' then
            v = SPEEDS[#SPEEDS]
            for _, x in ipairs(SPEEDS) do if x > v0 * 1.001 then v = x; break end end
        else
            v = SPEEDS[1]
            for k2 = #SPEEDS, 1, -1 do if SPEEDS[k2] < v0 * 0.999 then v = SPEEDS[k2]; break end end
        end
        r.keys[c].v = v
        if save(path, map, list, string.format('"%s": tramo al keyframe %d a %g m/s', r.name, c, v)) then
            notify(string.format('%s: tramo al keyframe %d: %g m/s', r.name, c, v))
        end
        return
    end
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
-- keyframe actual (cursor de edicion, v0.19.0; 0 = ninguno), anterior y siguiente (v0.43.0), m/s del tramo al elegido (v0.44.0)
function RT.publish(now, map)
    local ticked = PEND ~= nil
    if ticked then curveTick() end
    local p = RT.playing()
    if not (RT.force or now - RT.pubT >= 0.5) then return end
    RT.pubT, RT.force = now, false
    map = (map and map ~= '') and map or RT.map
    local list = map and routesOf(map)
    local function c(x) return (tostring(x or ''):gsub('[\t\r\n]', ' ')) end
    if not list then C.hookSend('rt', '\t0\t0\t0\t0\t0\t0\t0'); return end
    local i = selIdx(map, list)
    local r = list[i]
    local total, spd = 0, ''
    local cur = r and cursor(map, i, r) or 0
    if r then
        local cv = curveOf(r, true)
        if not cv and not ticked then curveTick(); cv = curveOf(r, true) end   -- recien empezada: el primer trozo, ya (una corta sale entera)
        if not cv then RT.force = true; return end   -- la curva se esta haciendo a trozos: el estado sale cuando este (v0.46.0)
        total = cv.total
        if cur and cur > 0 and cv.V[cur] then spd = string.format('%g', math.floor(cv.V[cur] * 10 + 0.5) / 10) end   -- v0.44.0
    end
    -- v0.43.0: nombres de los recorridos anterior y siguiente (lo que elegirian las flechas)
    local pn, nn = '', ''
    if #list > 1 then pn = list[(i - 2) % #list + 1].name; nn = list[i % #list + 1].name end
    C.hookSend('rt', table.concat({ c(r and r.name or ''), i, #list, r and #r.keys or 0, p and 1 or 0, (r and r.loop) and 1 or 0,
        p and p.kf or 0, string.format('%.1f', total), cur or 0, c(pn), c(nn), spd }, '\t'))
end
function RT.reset() if RT.play then RT.play = nil end; PEND = nil; RT.force = true; RT.cache = {}; RT.cur = {} end

return RT
end
