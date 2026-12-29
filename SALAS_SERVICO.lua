-- Nexora V1.1 Oficial 5.1.0 | evolução integrada da V4.2
local DS=game:GetService("DataStoreService")
local Text=game:GetService("TextService")
local TP=game:GetService("TeleportService")
local U=require(script.Parent.NexoraUtil)
local V=require(script.Parent.ParticipacaoServico)
local S=require(script.Parent.SistemasRegistro)
local C=require(script.Parent.NexoraConfig)
local rooms=DS:GetDataStore("Nexora_Salas_v46")
local codes=DS:GetDataStore("Nexora_Codigos_v46")
local requests=DS:GetDataStore("Nexora_Criacoes_v46")
local public=DS:GetOrderedDataStore("Nexora_Publicas_v46")
local R={}
-- Codigo de acesso e PrivateServerId sao valores DIFERENTES, retornados pelo Roblox.
local function routeReady(r)
 return r and r.routeVersion==1 and type(r.reservedAccessCode)=="string" and #r.reservedAccessCode>0
  and type(r.privateServerId)=="string" and #r.privateServerId>0
  and type(r.destinationPlaceId)=="number" and r.destinationPlaceId>0
end
function R.ensureRoute(r)
 if C.MesaPlaceId<=0 or C.LobbyPlaceId<=0 or C.MesaPlaceId==C.LobbyPlaceId then
  error("Configure duas PlaceIds diferentes na mesma experiencia antes de criar ou entrar em mesas.")
 end
 local current=U.read(rooms,r.id)
 if not current or (current.estado~="ativa" and current.estado~="criando") then error("Sala indisponivel.") end
 if routeReady(current) then
  if current.destinationPlaceId~=C.MesaPlaceId then error("A sala pertence a outra place Mesa. Restaure a configuracao original; os dados nao foram alterados.") end
  return current
 end
 -- A API que cede execucao fica FORA do callback de UpdateAsync.
 local ok,candidate=pcall(function()
  return U.retry(function()
   local accessCode,privateId=TP:ReserveServerAsync(C.MesaPlaceId)
   if type(accessCode)~="string" or #accessCode==0 or type(privateId)~="string" or #privateId==0 then
    error("Reserva invalida.")
   end
   return {code=accessCode,id=privateId,place=C.MesaPlaceId}
  end)
 end)
 if not ok then error("Nao foi possivel reservar o servidor da mesa. Publique as places, confira as permissoes e tente novamente.") end
 local saved=U.retry(function() return rooms:UpdateAsync(r.id,function(old)
  if not old or (old.estado~="ativa" and old.estado~="criando") then error("Sala indisponivel.") end
  -- Concorrencia: apenas a PRIMEIRA reserva persistida vence. Todos usam a vencedora.
  if routeReady(old) then return old end
  local nextRoom=U.copy(old)
  nextRoom.reservedAccessCode=candidate.code;nextRoom.privateServerId=candidate.id
  nextRoom.destinationPlaceId=candidate.place;nextRoom.routeVersion=1;nextRoom.route=nil
  nextRoom.atualizada=os.time()
  return nextRoom
 end) end)
 if not routeReady(saved) or saved.destinationPlaceId~=C.MesaPlaceId then error("Rota da sala incompativel com a configuracao.") end
 return saved
end
function R.get(id)
 if not U.validId(id) then error("Sala inválida.") end
 local r=U.read(rooms,id)
 if not r or r.estado~="ativa" then error("Sala removida ou ainda não confirmada.") end
 if not S.get(r.sistema) then error("Sistema incompatível.") end
 return r
end
function R.member(uid,r)
 if uid==r.dono then return true end
 local v=V.get(uid,r.id);return v and v.estado=="ativo" or false
end
function R.create(p,a)
 if type(a)~="table" or type(a.nome)~="string" then error("Informe um nome.") end
 local name=a.nome:match("^%s*(.-)%s*$")
 if #name<1 or #name>80 or not utf8.len(name) or name:find("%c") then error("Nome deve conter de 1 a 80 bytes, sem controles.") end
 if a.visibilidade~="Pública" and a.visibilidade~="Privada" then error("Escolha a visibilidade.") end
 if type(a.capacidade)~="number" or a.capacidade%1~=0 or a.capacidade<1 or a.capacidade>C.MaxPlayers then error("Capacidade deve ser inteira, de 1 a 12.") end
 if not S.get(a.sistema) then error("Selecione o sistema: Ordem Paranormal 1 ou Ficha Universal.") end
 local fingerprint=U.hash(name..a.visibilidade..a.capacidade..a.sistema)
 local id=U.id();local now=os.time()
 local op=U.retry(function() return requests:UpdateAsync(tostring(p.UserId),function(old)
  if old and ((old.fingerprint==fingerprint and old.nome==name and old.visibilidade==a.visibilidade and old.capacidade==a.capacidade and old.sistema==a.sistema and now-old.data<120) or old.status=="pendente") then return old end
  return {id=id,fingerprint=fingerprint,data=now,status="pendente",nome=name,
   visibilidade=a.visibilidade,capacidade=a.capacidade,sistema=a.sistema}
 end) end)
 id=op.id
 local filtered=U.retry(function() return Text:FilterStringAsync(op.nome,p.UserId):GetNonChatStringForBroadcastAsync() end)
 local r=U.retry(function() return rooms:UpdateAsync(id,function(old)
  return old or {id=id,dono=p.UserId,donoNome=p.Name,nome=filtered,visibilidade=op.visibilidade,
   capacidade=op.capacidade,sistema=op.sistema,
   schema=46,criada=op.data,atualizada=now,estado="criando",participantes=1,vinculados={[tostring(p.UserId)]=true}}
 end) end)
 if r.dono~=p.UserId then error("Criação não autorizada.") end
 r=R.ensureRoute(r) -- nunca anunciar sala nova sem reserva real persistida
 if not r.codigo then
  local code,claimed
  for attempt=1,6 do
   code=U.id():sub(17,32):upper() -- 64 bits aleatorios; nunca e a rota reservada
   claimed=U.retry(function() return codes:UpdateAsync(code,function(old) return old or id end) end)
   if claimed==id then break end
  end
  if claimed~=id then error("Nao foi possivel reservar codigo unico. Tente novamente.") end
  r=U.retry(function() return rooms:UpdateAsync(id,function(old) if not old or (old.estado~="criando" and old.estado~="ativa") then error("Sala indisponivel.") end;old.codigo=code;return old end) end)
 end
 V.link(p.UserId,id)
 r=U.retry(function() return rooms:UpdateAsync(id,function(old) if not old or (old.estado~="criando" and old.estado~="ativa") then error("Sala indisponivel.") end;old.estado="ativa";return old end) end)
 if r.visibilidade=="Pública" then U.retry(function() return public:SetAsync(id,r.criada) end) end
 U.retry(function() return requests:UpdateAsync(tostring(p.UserId),function(old) if old and old.id==id then old.status="concluido" end;return old end) end)
 return r
end
function R.delete(p,rid)
 if not U.validId(rid) then error("Sala invalida.") end
 local r=U.retry(function() return rooms:UpdateAsync(rid,function(old)
  if not old or old.dono~=p.UserId then error("Somente o Mestre dono pode excluir esta mesa.") end
  if old.estado=="excluida" then return old end
  local nextRoom=U.copy(old)
  nextRoom.estado="excluida";nextRoom.excluidaEm=os.time();nextRoom.atualizada=os.time()
  return nextRoom
 end) end)
 -- Tombstone e a autoridade. Listas, codigos e convites revalidam R.get.
 -- Nao apagar fichas/cenas: operacao reversivel por manutencao, sem perda de dados.
 pcall(function() public:RemoveAsync(rid) end)
 pcall(function() requests:UpdateAsync(tostring(p.UserId),function(old)
  if old and old.id==rid then local nextOp=U.copy(old);nextOp.status="excluida";nextOp.data=0;nextOp.fingerprint=nil;return nextOp end
  return old
 end) end)
 return {ok=true,mensagem="Mesa excluida. Os dados salvos foram preservados."}
end
function R.code(code)
 if type(code)~="string" then error("Código inválido.") end
 code=code:gsub("%s",""):upper()
 if #code~=16 or not code:match("^%x+$") then error("Código inválido.") end
 local id=U.read(codes,code);if not id then error("Código inválido ou sala removida.") end
 return R.get(id)
end
function R.card(r,online,uid)
 local sis=S.get(r.sistema)
 return {id=r.id,nome=r.nome,sistema=sis and sis.nome or "Ordem Paranormal 1",sistemaId=r.sistema,dono=r.dono,donoNome=r.donoNome,
  capacidade=r.capacidade,online=online,participantes=r.participantes,visibilidade=r.visibilidade,
  codigo=uid==r.dono and r.codigo or nil}
end
function R.publicPage(pages)
 if not pages then pages=U.retry(function() return public:GetSortedAsync(false,20) end)
 elseif not pages.IsFinished then U.retry(function() return pages:AdvanceToNextPageAsync() end) end
 local list={}
 for _,v in ipairs(pages:GetCurrentPage()) do
  local r=U.read(rooms,v.key)
  -- Verificação final obrigatória: índice nunca é autoridade para visibilidade.
  if r and r.estado=="ativa" and r.visibilidade=="Pública" and S.get(r.sistema) then list[#list+1]=r end
 end
 return list,pages
end
function R.confirm(uid,r)
 local old=V.get(uid,r.id)
 V.link(uid,r.id)
 -- Set de participantes no registro durável evita dupla contagem em retry.
 U.retry(function() return rooms:UpdateAsync(r.id,function(room)
  if not room or room.estado~="ativa" then error("Sala removida.") end
  room.vinculados=room.vinculados or {[tostring(room.dono)]=true}
  if not room.vinculados[tostring(uid)] then room.vinculados[tostring(uid)]=true;room.participantes=(room.participantes or 1)+1 end
  if #game:GetService("HttpService"):JSONEncode(room)>1000000 then error("Limite operacional de vínculos da sala.") end
  return room
 end) end)
end
function R.revoke(p,rid,uid)
 local r=R.get(rid)
 if r.dono~=p.UserId or type(uid)~="number" or uid==r.dono then error("Revogação não autorizada.") end
 V.revoke(uid,rid);return true
end
return R
