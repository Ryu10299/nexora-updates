-- Nexora V1 Oficial 5.0.0 | configuracao central
local C={
 Linha="V1 Oficial", Versao="5.0.0",
 LobbyPlaceId=123377535533580, -- place inicial da mesma experiencia; diferente da MesaPlaceId
 MesaPlaceId=97323300672211, -- place de mesa (mapa principal) da mesma experiencia; diferente da LobbyPlaceId
 SystemId="ordem_paranormal_1", MaxPlayers=12,
 -- Mapas extras: outras places da MESMA experiencia com este pacote instalado.
 -- O Mapa principal e a propria MesaPlaceId. Adicione quantos quiser:
 -- MapaPlaces={ {nome="Mansao", placeId=000000000000}, {nome="Floresta", placeId=000000000000} },
 MapaPlaces={},
 -- Limites por place (linha V1 Oficial).
 Limites={Tokens=500, Modelos=350, Pistas=400},
 LeaseSeconds=90, HeartbeatSeconds=20, SeatSeconds=120, PresenceSeconds=75,
 ChunkBytes=1500000, MaxBlockEncoded=3500000, MaxSceneBytes=24000000,
 MaxRoomBytes=120000000, MaxFolders=60, MaxPointers=3200,
 RecoverySeconds=86400, AutoSaveSeconds=90,
 -- Studio difere nos IDs reservados; tickets e dono continuam validados.
}
-- Lista de mapas validos: o principal (MesaPlaceId) + MapaPlaces configurados.
function C.mapaLista()
 local list={{nome="Mesa principal",placeId=C.MesaPlaceId,principal=true}}
 for _,m in ipairs(C.MapaPlaces or {}) do
  local id=type(m)=="table" and tonumber(m.placeId) or nil
  if id and id>0 and id~=C.LobbyPlaceId and id~=C.MesaPlaceId then
   local nome=type(m.nome)=="string" and m.nome:match("^%s*(.-)%s*$") or ""
   if nome=="" then nome="Mapa "..(#list+1) end
   list[#list+1]={nome=nome,placeId=id}
  end
 end
 return list
end
function C.mapaInfo(placeId)
 for _,m in ipairs(C.mapaLista()) do if m.placeId==placeId then return m end end
 return nil
end
function C.ehPlaceMesa(placeId) return C.mapaInfo(placeId)~=nil end
return C
