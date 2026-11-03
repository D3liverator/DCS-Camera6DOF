-- Camera6DOF - views.lua   (entorno Export)
-- Hecho por Deliverator. Se puede redistribuir citando la autoria; no se permite su uso comercial sin contacto previo con el autor.
-- Vista en la que esta la camara. Desde la v0.10.0 el mod solo actua en la camara libre (F11): la vista de avion (persecucion y
-- onboard) vive dentro de ella. Las demas vistas de DCS (cabina, F2, Ctrl der.+F2, mapa...) son de DCS: el mod no las toca, asi
-- que ya no se miden (antes se detectaba la F2 por la distancia al avion y el mapa por la camara).
--   V.layer  = capa que avisa el hook: 'free' (F11), 'object' (Ctrl der.+F2 con el teclado de DCS) o 'none' (cualquier otra)
--   V.kind() = lo mismo ('free' / 'object' / 'none')
return function(C)
local V = { layer = 'none' }

-- el hook avisa de la capa nueva (Camera6DOF_BM 'enter')
function V.setLayer(k)
    if k ~= 'free' and k ~= 'object' then k = 'none' end
    V.layer = k
end

function V.kind() return V.layer end

return V
end
