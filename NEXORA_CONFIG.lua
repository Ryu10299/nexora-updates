-- Nexora V1.2 Oficial 5.2.1 | configuracao central
local C={
 Linha="V1.2 Oficial", Versao="5.2.1",
 LobbyPlaceId=123377535533580, -- place inicial da mesma experiencia; diferente da MesaPlaceId
 MesaPlaceId=97323300672211, -- place de mesa (mapa principal) da mesma experiencia; diferente da LobbyPlaceId
 SystemId="ordem_paranormal_1", MaxPlayers=12,
 -- Mapas extras (opcional): outras places da mesma experiencia com este pacote instalado.
 -- A secao Mapas do painel Map lista SOMENTE places chamadas "Mesa", "Mesa 2", "Mesa 3"...
 -- (o nome real da place e consultado no Roblox). Uma place nova "Mesa 3" aparece sozinha
 -- depois de abrir nela uma vez com o pacote instalado; este campo e apenas um atalho garantido.
 -- MapaPlaces={ {nome="Mesa 3", placeId=000000000000} },
 MapaPlaces={},
 -- Limites por place (linha V1 Oficial).
 Limites={Tokens=500, Modelos=350, Pistas=400},
 LeaseSeconds=90, HeartbeatSeconds=20, SeatSeconds=120, PresenceSeconds=75,
 ChunkBytes=1500000, MaxBlockEncoded=3500000, MaxSceneBytes=24000000,
 MaxRoomBytes=120000000, MaxFolders=60, MaxPointers=3200,
 RecoverySeconds=86400, AutoSaveSeconds=90,
 -- Studio difere nos IDs reservados; tickets e dono continuam validados.
}
-- Lista de mapas validos configurados: o principal (MesaPlaceId) + MapaPlaces.
function C.mapaLista()
 local list={{nome="Mesa",placeId=C.MesaPlaceId,principal=true}}
 for _,m in ipairs(C.MapaPlaces or {}) do
  local id=type(m)=="table" and tonumber(m.placeId) or nil
  if id and id>0 and id~=C.LobbyPlaceId and id~=C.MesaPlaceId then
   local nome=type(m.nome)=="string" and m.nome:match("^%s*(.-)%s*$") or ""
   if nome=="" then nome="Mesa "..(#list+1) end
   list[#list+1]={nome=nome,placeId=id}
  end
 end
 return list
end
function C.mapaInfo(placeId)
 for _,m in ipairs(C.mapaLista()) do if m.placeId==placeId then return m end end
 return nil
end
-- Nome real da place no Roblox (cache de 15 min). nil quando nao foi possivel consultar.
local nomePlaceCache={}
function C.nomeDaPlace(placeId)
 placeId=tonumber(placeId)
 if not placeId or placeId<=0 then return nil end
 local c=nomePlaceCache[placeId]
 if c and os.clock()-c.at<900 then return c.nome end
 local ok,info=pcall(function() return game:GetService("MarketplaceService"):GetProductInfo(placeId) end)
 local nome=(ok and type(info)=="table" and type(info.Name)=="string") and info.Name or nil
 nomePlaceCache[placeId]={nome=nome,at=os.clock()}
 return nome
end
function C.forcarNomePlace(placeId,nome)
 placeId=tonumber(placeId)
 if placeId and type(nome)=="string" then nomePlaceCache[placeId]={nome=nome,at=os.clock()} end
end
-- Padrao pedido pela linha V1.1: apenas "Mesa" ou "Mesa N" (Mesa, Mesa 2, Mesa 3...).
function C.ehNomeMesa(nome)
 if type(nome)~="string" then return false end
 local n=nome:match("^%s*(.-)%s*$"):lower()
 if n=="mesa" then return true end
 return n:match("^mesa%s+%d+$")~=nil
end
-- Place de mesa: configurada no config OU chamada "Mesa"/"Mesa N".
-- Assim uma place nova chamada "Mesa 3" funciona sem editar o config.
function C.ehPlaceMesa(placeId)
 placeId=tonumber(placeId)
 if not placeId or placeId<=0 or placeId==C.LobbyPlaceId then return false end
 if C.mapaInfo(placeId) then return true end
 local nome=C.nomeDaPlace(placeId)
 if nome==nil then return placeId==game.PlaceId end -- consulta falhou: mantem este servidor como mesa
 return C.ehNomeMesa(nome)
end
return C
