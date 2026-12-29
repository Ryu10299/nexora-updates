-- Nexora V1.2 Oficial 5.2.1 | registro de sistemas (cada sistema = uma ficha)
-- Cada sala escolhe "Selecionar Sistema" na criacao: Ordem Paranormal 1 ou Ficha Universal.
local S={}
local ordem={id="ordem_paranormal_1",nome="Ordem Paranormal 1",schema=2,
 elementos={Morte=true,Sangue=true,Conhecimento=true,Energia=true},fichaModule="FichaRegras"}
-- Placeholder da V1.1: a ficha generica sera detalhada numa proxima versao.
local universal={id="ficha_universal",nome="Ficha Universal",schema=1,
 elementos={},fichaModule="FichaRegras",placeholder=true}
local lista={ordem,universal}
function S.get(id)
 for _,s in ipairs(lista) do if s.id==id then return s end end
 return nil
end
function S.element(id,value)
 local s=S.get(id);return s and s.elementos[value]==true or false
end
-- Ordem fixa: Ordem Paranormal 1 primeiro, Ficha Universal depois.
function S.list()
 local out={}
 for _,s in ipairs(lista) do out[#out+1]={id=s.id,nome=s.nome,placeholder=s.placeholder==true} end
 return out
end
function S.ehOrdem(id) return id==ordem.id end
return S
