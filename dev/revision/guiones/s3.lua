local realW = W.env.LoGetWorldObjects
local gone, newid = false, false
local function world() local r=realW(); r[16777999]=nil; local o=r[16777472]; o.UnitName='YILDIZ-1'; o.GroupName='YILDIZ'
  if gone then r[16777472]=nil end; if newid then r[16777472]=nil; r[16780000]=o end; return r end
W.env.LoGetWorldObjects=world; W.env.LoGetObjectById=function(id) return world()[id] end
LoGetWorldObjects=W.env.LoGetWorldObjects; LoGetObjectById=W.env.LoGetObjectById
W.frame(30)
for _,mode in ipairs({'take_onboard','take_orbit','take_orbit_free'}) do
  gone=false; send(mode); W.frame(200)
  local s0=state():match('chase=%d')
  gone=true; W.frame(100)
  local c1=W.cam.p; W.frame(50)
  P(mode, 'antes', s0, 'despues', state():match('chase=%d'), state():match('view=%S+'), 'camara quieta:', dd(c1,W.cam.p)<1e-6, 'ch:', BUS.msg('ch'), 'msg=', state():match('msg=%S*'))
  gone=false; W.frame(60); P('   al volver el avion (mismo id): ', state():match('chase=%d'))
end
gone=false; send('take_free'); W.frame(100); send('track','on'); W.frame(200)
P('seguimiento: ', state():match('tgt=%S*'), state():match('tgt_n=%d+'), 'punteria', ang(W.cam.x,toObj()))
gone=true; W.frame(200); P('  objetivo desaparecido: ', state():match('tgt=%S*'), state():match('tgt_n=%d+'), state():match('track=%d'))
gone=false; W.frame(200); P('  vuelve: ', state():match('tgt=%S*'), 'punteria', ang(W.cam.x,toObj()))
send('track','off'); W.frame(10); send('take_onboard'); W.frame(200); P('onboard; ', state():match('sel_ac=%S*'), state():match('chase=%d'))
newid=true; W.frame(100); P('  vuelve con otro id: ', state():match('chase=%d'), state():match('sel_ac=%S*'), state():match('sel_ac_n=%d'))
send('take_onboard'); W.frame(200); P('  tomar onboard otra vez: ', state():match('chase=%d'), 'deriva local en 20 fotogramas:', (function() local L0=W.toLocal(W.cam); W.frame(20); return dd(W.toLocal(W.cam).p, L0.p) end)())
P(errs())
