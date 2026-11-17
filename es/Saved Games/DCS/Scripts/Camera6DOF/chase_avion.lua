-- Camera6DOF - chase_avion.lua   (motor del mod; parte de chase.lua desde la v0.23.0)
-- Aviones, grupos y camara: los aviones del mundo, grupos y lider, el avion al que se mira, ejes del avion, centro de la formacion, leer y poner la camara y los marcadores onboard.
-- Lo carga chase.lua (C.module) y deja sus funciones en X (lo que comparten las partes de la vista de avion).
return function(C, CH, X)
local vec = C.vec
local dot, cross, scale, sub, add3, unit, finiteVec = vec.dot, vec.cross, vec.scale, vec.sub, vec.add3, vec.unit, vec.finiteVec
local log, UP = X.log, X.UP

local function getObj(id)
    if not id or type(LoGetObjectById) ~= 'function' then return nil end
    local ok, o = pcall(LoGetObjectById, id)
    if ok and type(o) == 'table' and finiteVec(o.Position) then return o end
    return nil
end
local function readCam()
    if type(LoGetCameraPosition) ~= 'function' then return nil end
    local ok, c = pcall(LoGetCameraPosition)
    if not ok or type(c) ~= 'table' or not (finiteVec(c.p) and finiteVec(c.x) and finiteVec(c.y)) then return nil end
    local F = unit(c.x)
    local U = F and unit(sub(c.y, scale(F, dot(F, c.y))))
    if not F or not U then return nil end
    local hand = (finiteVec(c.z) and dot(c.z, cross(F, U)) < 0) and -1 or 1
    return { p = c.p, F = F, U = U, hand = hand }
end
local function setCam(p, F, U)
    F = unit(F); U = F and unit(sub(U, scale(F, dot(F, U))))
    if not (F and U and finiteVec(p) and finiteVec(F) and finiteVec(U)) then return false end   -- (v0.16.2: nunca NaN a DCS)
    LoSetCameraPosition({ p = p, x = F, y = U, z = scale(cross(F, U), CH.hand or 1) })
    return true
end
local function natKey(s)
    return (tostring(s or ''):lower():gsub('%d+', function(n) return string.format('%09d', tonumber(n) or 0) end))
end
-- aeronaves del mundo: lista de { id, o }
local function aircraft()
    -- v0.33.8: con la lista del fotograma de los marcadores (LoGetWorldObjects una sola vez por fotograma para todo el mod)
    local BMm = C.BM
    if BMm and BMm.aircraftList then
        local okL, l = pcall(BMm.aircraftList)
        if okL and type(l) == 'table' then return l end
    end
    local r = {}
    if type(LoGetWorldObjects) ~= 'function' then return r end
    local ok, list = pcall(LoGetWorldObjects)
    if not ok or type(list) ~= 'table' then return r end
    for id, o in pairs(list) do
        if type(o) == 'table' and type(o.Type) == 'table' and o.Type.level1 == 1 and finiteVec(o.Position) then r[#r + 1] = { id = id, o = o } end
    end
    return r
end
local function groupOf(o)
    local g = o.GroupName
    if type(g) ~= 'string' or g == '' then g = o.UnitName end
    if type(g) ~= 'string' or g == '' then g = tostring(o.Name) end
    return g
end
-- lider de un grupo: la unidad de nombre mas bajo en orden natural (Grupo-1 antes que Grupo-2)
local function leaderOf(list, g)
    local best, bk
    for _, e in ipairs(list) do
        if groupOf(e.o) == g then
            local k = natKey(e.o.UnitName or e.id)
            if not bk or k < bk then best, bk = e, k end
        end
    end
    return best
end
-- avion al que mira la camara (el mas cercano a la linea de vista, hasta 20 km)
local function lookedAt(cam, list)
    local best, bs
    for _, e in ipairs(list) do
        local v = sub(e.o.Position, cam.p)
        local d = math.sqrt(dot(v, v))
        if d > 1 and d < 20000 then
            local c = dot(v, cam.F) / d
            if c > 0.7 then
                local s = (1 - c) * 20 + d / 20000
                if not bs or s < bs then best, bs = e, s end
            end
        end
    end
    return best
end
-- ejes de referencia de la vista: adelante (horizontal o del avion), derecha y arriba
local function frameOf(o)
    local fr = C.cfg.chase.frame
    if fr == 'world' then return { x = 1, y = 0, z = 0 }, { x = 0, y = 0, z = 1 }, UP end
    -- ejes del avion (bm_world.lua: de la PositionAsMatrix reparada desde v0.11.3)
    local of = C.BM and C.BM.objFrame and C.BM.objFrame(o)
    local Fw = of and of.x
    if not Fw then
        local h = tonumber(o.Heading) or 0
        Fw = { x = math.cos(h), y = 0, z = math.sin(h) }
    end
    if fr == 'attitude' and of then return of.x, of.z, of.y end
    local fh = unit({ x = Fw.x, y = 0, z = Fw.z }) or { x = 1, y = 0, z = 0 }
    return fh, cross(fh, UP), UP
end
-- desplazamiento de la camara respecto al avion para az / el / dist
local function offsetFor(o)
    local f, r, u = frameOf(o)
    local az, el = math.rad(CH.az), math.rad(CH.el)
    local hor = add3(scale(f, math.cos(az)), scale(r, math.sin(az)))
    local dist = CH.dTr or CH.dist                -- durante el paso a / desde la orbita de grupo, la distancia de la transicion
    return add3(scale(hor, math.cos(el) * dist), scale(u, math.sin(el) * dist)), u
end
-- v0.13.0: al entrar en persecucion la camara no va a la vista de detras: se queda donde la recta desde ella hasta el avion corta la
-- esfera de la distancia de persecucion (az / el = direccion del avion a la camara, en los ejes de la vista)
local function aimFromCam(o, cam)
    cam = cam or readCam()
    if not (cam and o and finiteVec(o.Position)) then return false end
    local d = sub(cam.p, o.Position)
    local n = math.sqrt(dot(d, d))
    if n < 0.5 then return false end
    local f, r, u = frameOf(o)
    CH.el = math.max(-80, math.min(80, math.deg(math.asin(math.max(-1, math.min(1, dot(d, u) / n))))))
    CH.az = math.deg(math.atan2(dot(d, r), dot(d, f)))
    return true
end
local function blendDur(d)
    local vt = C.cfg.view_transition
    if not vt or vt.duration <= 0 then return 0 end
    if d > vt.max_distance then return 0 end
    local dur = vt.duration
    if vt.duration_long and vt.duration_long > dur and vt.max_distance > 1000 then
        dur = dur + (vt.duration_long - dur) * math.max(0, math.min(1, (d - 1000) / (vt.max_distance - 1000)))
    end
    return dur
end
local function notify()
    C.hookSend('grp', CH.orbit and '1' or '0')          -- v0.34.0: el modo grupo vale tambien sin la vista de avion (seguimiento tomado)
    C.hookSend('ch', CH.on and ('1 ' .. (tostring(CH.group):gsub('[\t\r\n]', ' ')) .. '\t' .. (tostring(CH.unit or ''):gsub('[\t\r\n]', ' '))
        .. '\t' .. tostring(CH.mode) .. '\t' .. (CH.orbit and 'grupo' or '')) or '0')
end
-- referencia de la orbita libre: el avion o el centro de su grupo (cambiar de una a otra no arrastra la camara ese fotograma)
local function refKey() return tostring(CH.id) .. ((CH.orbit and CH.mode ~= 'onboard') and ':grupo' or ':avion') end
-- centro del grupo del avion seguido y su radio. Los miembros se buscan
-- cada segundo; cuando entra o sale uno el centro no salta: la diferencia se va a cero en un segundo largo
local function groupCenter(lead, LP, now, dt)
    local G = CH.grp
    if not G or G.lead ~= CH.id or now - G.t > 1 or now < G.t then
        local list, lp = aircraft(), nil
        for _, e in ipairs(list) do if e.id == CH.id then lp = e.o.Position end end
        local rad = tonumber(C.cfg.track and C.cfg.track.radius) or 150
        -- v0.16.2: margen como el del seguimiento: entra a rad metros y no sale hasta 1,3 * rad (antes, un avion volando justo en el
        -- borde entraba y salia cada segundo y la camara iba y venia)
        local was = {}
        if G and G.lead == CH.id then for _, id in ipairs(G.ids) do was[id] = true end end
        local r2, r2out, ids, used, q, qi = rad * rad, (1.3 * rad) ^ 2, {}, {}, { lp or lead.Position }, 1
        while qi <= #q do
            local P = q[qi]; qi = qi + 1
            for i, e in ipairs(list) do
                if not used[i] and e.id ~= CH.id then
                    local d = sub(e.o.Position, P)
                    if dot(d, d) <= (was[e.id] and r2out or r2) then used[i] = true; ids[#ids + 1] = e.id; q[#q + 1] = e.o.Position end
                end
            end
        end
        local same = G and G.lead == CH.id
        G = { lead = CH.id, t = now, ids = ids, c = same and G.c or nil, off = same and G.off or nil, key = same and G.key or nil, n = same and G.n or nil, present = same and G.present or nil, rel = same and G.rel or nil }
        CH.grp = G
    end
    -- posiciones de los que estan ahora (el avion seguido y los de la formacion)
    local function posOf(id)
        local o = getObj(id)
        return o and o.Position or nil
    end
    local sum, n, pts, present = { x = LP.x, y = LP.y, z = LP.z }, 1, { LP }, {}
    local rel = {}                          -- donde esta cada uno respecto al lider (por si en el fotograma siguiente ya no esta)
    for _, id in ipairs(G.ids) do
        local P = posOf(id)
        if P then sum = add3(sum, P); n = n + 1; pts[#pts + 1] = P; present[#present + 1] = tostring(id); rel[tostring(id)] = sub(P, LP) end
    end
    table.sort(present)
    local key = tostring(CH.id) .. ',' .. table.concat(present, ',')
    local c = scale(sum, 1 / n)
    local r = 0
    for _, P in ipairs(pts) do local d = sub(P, c); r = math.max(r, math.sqrt(dot(d, d))) end
    -- entra o sale un avion: el centro no salta. La diferencia se mide ahora entre el centro de los de antes y el de los de ahora
    -- (v0.11.9: con el centro del fotograma anterior, al rehacer la lista cada segundo el centro se quedaba un paso atras)
    if G.key and G.key ~= key and G.present then
        local s2, n2 = { x = LP.x, y = LP.y, z = LP.z }, 1
        for _, ids in ipairs(G.present) do
            -- v0.16.2: el que ya no esta (se estrello, se desconecto) cuenta donde estaba respecto al lider en el fotograma anterior:
            -- antes no contaba, el centro de antes y el de ahora salian iguales y la camara saltaba (39 m con una pareja a 78 m)
            local P = posOf(tonumber(ids) or ids) or (G.rel and G.rel[ids] and add3(LP, G.rel[ids]))
            if P then s2 = add3(s2, P); n2 = n2 + 1 end
        end
        G.off = add3(G.off or { x = 0, y = 0, z = 0 }, sub(scale(s2, 1 / n2), c))
    end
    G.rel = rel
    G.key, G.present, G.c, G.n = key, present, c, n
    if G.off then
        G.off = scale(G.off, math.exp(-dt / 0.6))
        if dot(G.off, G.off) < 1e-4 then G.off = nil end
    end
    return G.off and add3(c, G.off) or c, r, n
end
-- distancia para que quepa un grupo de radio r
local function fitDist(r)
    local cfg = C.cfg.chase
    return math.max(cfg.min_distance, math.min(cfg.max_distance, math.max(cfg.distance, 2.5 * r + 30)))
end
-- onboard: camara (marcador del avion) para el avion o: la ultima usada en ese avion, o la del tipo, o la primera; sin marcadores,
-- detras y encima del avion mirando adelante (para colocarla con los ejes y guardarla)
local function onboardPick(o, dur)
    local pose, i
    if C.BM and C.BM.onboardPick then pose, i = C.BM.onboardPick(o, CH.bmIdx[tostring(CH.unit)], dur) end
    if pose then CH.bmIdx[tostring(CH.unit)] = i
    else
        pose = { p = { x = -15, y = 3, z = 0 }, F = { x = 1, y = 0, z = 0 }, U = { x = 0, y = 1, z = 0 } }
        log('onboard: ' .. tostring(o and o.Name) .. ' no tiene marcadores; camara detras y encima (coloca una con los ejes y guardala)')
    end
    CH.bm = { p = pose.p, F = pose.F, U = pose.U }
end
X.getObj = getObj
X.readCam = readCam
X.setCam = setCam
X.natKey = natKey
X.aircraft = aircraft
X.groupOf = groupOf
X.leaderOf = leaderOf
X.lookedAt = lookedAt
X.frameOf = frameOf
X.offsetFor = offsetFor
X.aimFromCam = aimFromCam
X.blendDur = blendDur
X.notify = notify
X.refKey = refKey
X.groupCenter = groupCenter
X.fitDist = fitDist
X.onboardPick = onboardPick
end
