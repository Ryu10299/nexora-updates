-- Nexora V4.7 | evolução integrada da V4.2
return {
 LobbyPlaceId=123377535533580, -- CONFIGURAR: place inicial da mesma experiência; diferente da MesaPlaceId
 MesaPlaceId=97323300672211, -- CONFIGURAR: place de mesa da mesma experiência; diferente da LobbyPlaceId
 SystemId="ordem_paranormal_1", MaxPlayers=12,
 LeaseSeconds=90, HeartbeatSeconds=20, SeatSeconds=120, PresenceSeconds=75,
 ChunkBytes=1500000, MaxBlockEncoded=3500000, MaxSceneBytes=24000000,
 MaxRoomBytes=120000000, MaxFolders=60, MaxPointers=1600,
 RecoverySeconds=86400, AutoSaveSeconds=90,
 -- Studio difere nos IDs reservados; tickets e dono continuam validados.
}
