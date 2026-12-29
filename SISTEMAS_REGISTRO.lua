-- Nexora V1 Oficial 5.0.0 | evolução integrada da V4.2
local S={}
local ordem={id="ordem_paranormal_1",nome="Ordem Paranormal 1",schema=2,
 elementos={Morte=true,Sangue=true,Conhecimento=true,Energia=true},fichaModule="FichaRegras"}
function S.get(id) if id==ordem.id then return ordem end return nil end
function S.element(id,value) local s=S.get(id);return s and s.elementos[value]==true or false end
function S.list() return {{id=ordem.id,nome=ordem.nome}} end
return S
