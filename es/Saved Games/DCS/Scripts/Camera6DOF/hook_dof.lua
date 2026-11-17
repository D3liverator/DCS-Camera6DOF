-- Camera6DOF - hook_dof.lua   (entorno GUI de DCS; lo carga Scripts\Hooks\Camera6DOF-hook.lua)
-- Hecho por Deliverator. Se puede redistribuir citando la autoria; no se permite su uso comercial sin contacto previo con el autor.
-- Profundidad de campo con DCS-Depth-of-Field (LensDOF, mod aparte): botones del control remoto y estado para Touch Portal.
-- LensDOF deja la tabla global LensDOF en el entorno de los hooks (su DLL la crea al cargarse); sin el, esto no hace nada y el
-- estado dice dof=-1.
--   Foco (elegir avion, tomar foco, seguir, automatico): lo lleva el motor (dof.lua); aqui solo se le pasan los botones.
--   Diafragma y lente: se elige (paso a paso, perfil a perfil) y despues se toma con la transicion de LensDOF.
--   Ajustes: dof_set con cualquier clave de LensDOF.cfg (los numeros, al momento o con la transicion).
-- H = estado comun del hook y sus modulos (ver Camera6DOF-hook.lua).
return function(H)

local function api()
    local L = rawget(_G, 'LensDOF')
    if type(L) == 'table' and type(L.info) == 'function' then return L end
    return nil
end

-- ordenes del control remoto (op: tap / toggle, on, off; 'up' no hace nada):
--   dof_toggle (encender / apagar), dof_mode (modo del enfoque automatico), dof_osd (aviso en pantalla de LensDOF)
--   foco (motor): dof_ac_next, dof_ac_prev, dof_focus_take, dof_follow (seguir al objetivo), dof_auto,
--   dof_focus_toggle (tomar o, si ya esta tomado, volver al automatico), dof_point_take (enfocar y seguir el punto del centro)
--   diafragma: dof_f_open, dof_f_close (elegir un paso), dof_f_take (tomar)
--   lente: dof_profile_next, dof_profile_prev (elegir), dof_profile_take (tomar)
--   dof_set: 'C6R1 <ms> dof_set <0|1> <clave> <valor>' (1 = con transicion), en hook_remote.lua
H.DOF_CMDS = { dof_toggle = true, dof_mode = true, dof_osd = true,
    dof_ac_next = true, dof_ac_prev = true, dof_focus_take = true, dof_follow = true, dof_auto = true, dof_focus_toggle = true,
    dof_point_take = true,
    dof_f_open = true, dof_f_close = true, dof_f_take = true,
    dof_profile_next = true, dof_profile_prev = true, dof_profile_take = true }
local ENGINE = { dof_ac_next = true, dof_ac_prev = true, dof_focus_take = true, dof_follow = true, dof_auto = true, dof_focus_toggle = true,
    dof_point_take = true }
local MODES = { [0] = 'centro', [1] = 'modelo mas proximo al centro', [2] = 'modelo mas cercano' }
local STOPS = { 0.95, 1.0, 1.2, 1.4, 1.8, 2.0, 2.8, 4.0, 5.6, 8.0, 11, 16, 22, 32 }
-- lo elegido y aun no tomado (nil = lo que hay ahora)
local SELD = { f = nil, prof = nil }
H.DOFSEL = SELD

local function osd(L, text)
    if type(L.osd) == 'function' then pcall(L.osd, H.tr(text)) end
end
-- numero f como se escribe en una lente: 0.95, 2.8, 11
local function fnum(f)
    f = tonumber(f) or 0
    if f > 0 and f < 0.995 then return string.format('%.2f', f) end
    if f >= 9.95 then return string.format('%.0f', f) end
    return string.format('%.1f', f)
end
local function fmtF(f) return 'f/' .. fnum(f) end

-- un paso de diafragma desde f (dir < 0 abre, > 0 cierra), sin abrir mas que fopen
local function fStep(f, fopen, dir)
    if dir < 0 then
        for i = #STOPS, 1, -1 do if STOPS[i] < f * 0.97 then return math.max(STOPS[i], fopen) end end
        return fopen
    end
    for i = 1, #STOPS do if STOPS[i] > f * 1.03 then return STOPS[i] end end
    return STOPS[#STOPS]
end

function H.dofCmd(name, op)
    if op == 'up' then return end
    local L = api()
    if not L then H.log('boton remoto: ' .. name .. ' (DCS-Depth-of-Field no esta instalado)'); H.overlay('Profundidad de campo: DCS-Depth-of-Field no esta instalado', 2, true); return end
    if ENGINE[name] then
        local arg = (name == 'dof_follow') and ((op == 'on' or op == 'off') and op or 'toggle') or nil
        H.log('boton remoto: ' .. name .. (arg and (' ' .. arg) or ''))
        H.sendBtn(name, arg)
        return
    end
    local ok, err = pcall(function()
        local i = L.info()
        local msg, show = nil, true
        if name == 'dof_toggle' or name == 'dof_osd' then
            local key = (name == 'dof_toggle') and 'enabled' or 'osd'
            local cur = i[key] and true or false
            local want = (op == 'on') or (op ~= 'off' and not cur)
            L.set(key, want)
            msg = (name == 'dof_toggle') and ('Profundidad de campo: ' .. (want and 'encendida' or 'apagada'))
                or ('Aviso en pantalla: ' .. (want and 'encendido' or 'apagado'))
        elseif name == 'dof_mode' then
            local m = ((tonumber(i.focus_mode) or 0) + 1) % 3
            L.set('focus_mode', m)
            msg = 'Enfoque automatico: ' .. MODES[m]
        elseif name == 'dof_f_open' or name == 'dof_f_close' then
            SELD.f = fStep(SELD.f or tonumber(i.fnumber) or 2, tonumber(i.fopen) or 1, name == 'dof_f_open' and -1 or 1)
            msg = 'Diafragma elegido: ' .. fmtF(SELD.f)
        elseif name == 'dof_f_take' then
            local f = SELD.f or tonumber(i.fnumber)
            L.set('fnumber', f, tonumber(i.transition) or 0)
            SELD.f = nil
            msg = 'Diafragma: ' .. fmtF(f)
        elseif name == 'dof_profile_next' or name == 'dof_profile_prev' then
            local list = L.profiles() or {}
            local cur = SELD.prof or i.profile
            local k = 1
            for j, n in ipairs(list) do if n == cur then k = j end end
            if #list > 0 then
                k = (k - 1 + (name == 'dof_profile_next' and 1 or -1)) % #list + 1
                SELD.prof = list[k]
            end
            msg = 'Lente elegida: ' .. tostring(SELD.prof)
        elseif name == 'dof_profile_take' then
            local p = SELD.prof or i.profile
            SELD.prof = nil
            if p ~= i.profile then
                L.profile(p, tonumber(i.transition) or 0)   -- LensDOF ya saca su aviso
                show = false
            end
            msg = 'Lente: ' .. tostring(p)
        end
        if msg then
            H.log('boton remoto: ' .. name .. ' -> ' .. msg)
            if show then osd(L, msg) end
            H.overlay(msg, 1.5, true)
        end
    end)
    if not ok then H.log('ERROR LensDOF (' .. name .. '): ' .. tostring(err)) end
end

-- dof_set <0|1> <clave> <valor>: cualquier ajuste de LensDOF.cfg (y 'profile' con el nombre); 1 = con la transicion
function H.dofSet(trans, key, val)
    local L = api()
    if not L then H.log('dof_set: DCS-Depth-of-Field no esta instalado'); return end
    local ok, err = pcall(function()
        local v = tonumber(val)
        if v == nil and (val == 'on' or val == 'true') then v = 1 elseif v == nil and (val == 'off' or val == 'false') then v = 0 end
        local secs = (trans == '1') and (tonumber(L.info().transition) or 0) or 0
        local known
        if key == 'profile' then known = L.set('profile', val, secs) else known = (v ~= nil) and L.set(key, v, secs) end
        if key == 'fnumber' then SELD.f = nil elseif key == 'profile' then SELD.prof = nil end
        H.log(string.format('dof_set %s = %s%s%s', key, tostring(val), secs > 0 and ' (con transicion)' or '', known and '' or ' (NO aceptado)'))
    end)
    if not ok then H.log('ERROR dof_set: ' .. tostring(err)) end
end

-- estado para el control remoto (cada 0,25 s como mucho). dof=-1 sin LensDOF, 0 apagado, 1 encendido; dof_prof=<perfil>
-- dof_prof_sel=<elegido> dof_f=<numero f> dof_f_sel=<elegido> dof_focus=<m enfocados> dof_src=<centro|modelo|externo|fijo>
-- dof_mode=0/1/2 dof_osd=0/1 dof_trans=<s> dof_sel=<avion elegido para el foco> dof_sel_i= dof_sel_n= dof_sel_dist=<m, -1>
-- dof_phase=auto|transicion|fijo|siguiendo dof_follow=0/1 (seguir al objetivo) dof_tgt=<avion tomado> dof_sel_prev= dof_sel_next=
-- (lo que elegirian las flechas del foco) dof_f_prev= dof_f_next= (diafragma: un paso mas abierto / cerrado) dof_prof_prev= dof_prof_next=
-- dof_mm=<distancia focal equivalente al zoom actual, mm: la del sensor de LensDOF (36 mm = formato completo) con el campo
-- de vision horizontal de la camara; redondeada para que el boton no cambie con cada temblor del zoom; 0 = sin dato>
local function focalMm(i)
    local fov, sen = tonumber(i.fov), tonumber(i.sensor_mm) or 36
    if not fov or fov <= 0.1 or fov >= 179 then return 0 end
    local mm = sen * 0.5 / math.tan(math.rad(fov) * 0.5)
    local paso = (mm < 100) and 1 or ((mm < 1000) and 5 or 10)
    return math.floor(mm / paso + 0.5) * paso
end
local DS = { t = -1e9, s = '' }
function H.dofState(now, enc)
    if now - DS.t < 0.25 then return DS.s end
    DS.t = now
    local L = api()
    local okI, i = false, nil
    if L then okI, i = pcall(L.info) end
    local line = H.LK and H.LK.last and H.LK.last['dof'] or nil
    if line and H.LK.lastT and now - (H.LK.lastT['dof'] or -1e9) > 3 then line = nil end
    local F = {}
    if line then for x in (line .. '\t'):gmatch('([^\t]*)\t') do F[#F + 1] = x end end
    local sn, si, sc, sd, ph, fo, tg = F[1], tonumber(F[2]), tonumber(F[3]), tonumber(F[4]), F[5], tonumber(F[6]), F[7]
    if #F < 6 then sn, si, sc, sd, ph, fo, tg = nil, nil, nil, nil, nil, nil, nil end
    -- v0.26.1: lo que elegirian las flechas (avion del foco, diafragma y lente anterior / siguiente)
    local foc = string.format(' dof_sel=%s dof_sel_i=%s dof_sel_n=%s dof_sel_dist=%.0f dof_phase=%s dof_follow=%d dof_tgt=%s dof_sel_prev=%s dof_sel_next=%s',
        enc(H.tr(sn or 'Automatico')), si or 0, sc or 0, sd or -1, enc(ph or 'auto'), fo or 0, enc(H.tr(tg or '')), enc(H.tr(F[8] or '')), enc(H.tr(F[9] or '')))
    if not okI or type(i) ~= 'table' then
        DS.s = ' dof=-1 dof_prof= dof_prof_sel= dof_f=0 dof_f_sel=0 dof_focus=0 dof_src= dof_mode=0 dof_osd=0 dof_trans=0 dof_mm=0' .. foc
            .. ' dof_f_prev=0 dof_f_next=0 dof_prof_prev= dof_prof_next='
    else
        local fs = tonumber(SELD.f or i.fnumber) or 2
        local fo2 = tonumber(i.fopen) or 1
        local pl, pp, pn = {}, '', ''
        local okP, lst = pcall(L.profiles)
        if okP and type(lst) == 'table' then pl = lst end
        if #pl > 0 then
            local cur, k = SELD.prof or i.profile, 1
            for j, nm in ipairs(pl) do if nm == cur then k = j end end
            pp, pn = tostring(pl[(k - 2) % #pl + 1]), tostring(pl[k % #pl + 1])
        end
        foc = foc .. string.format(' dof_f_prev=%s dof_f_next=%s dof_prof_prev=%s dof_prof_next=%s', fnum(fStep(fs, fo2, -1)), fnum(fStep(fs, fo2, 1)), enc(pp), enc(pn))
        DS.s = string.format(' dof=%d dof_prof=%s dof_prof_sel=%s dof_f=%s dof_f_sel=%s dof_focus=%.0f dof_src=%s dof_mode=%d dof_osd=%d dof_trans=%.1f dof_mm=%d',
            i.enabled and 1 or 0, enc(i.profile), enc(SELD.prof or i.profile), fnum(i.fnumber), fnum(SELD.f or i.fnumber),
            tonumber(i.focus) or 0, enc(i.source or ''), tonumber(i.focus_mode) or 0, i.osd and 1 or 0, tonumber(i.transition) or 0, focalMm(i)) .. foc
    end
    return DS.s
end

end
