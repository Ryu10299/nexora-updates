-- Nexora V1.2 Oficial 5.2.1 | evolução integrada da V4.2
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local U=require(script.Parent.NexoraUtil)
local C=require(script.Parent.NexoraConfig)
if not C.ehPlaceMesa(game.PlaceId) and workspace:GetAttribute("NexoraModoLugar")~="Mesa" then warn("[Nexora] MesaServer fora da place configurada.");return end
local X=require(script.Parent.SalaContexto)
local R=require(script.Parent.SalasServico)
local E=require(script.Parent.SessaoServico)
local T=require(script.Parent.TeleporteServico)
local job=game.JobId~="" and game.JobId or ("studio_"..U.id())
local initializing=false
RS:SetAttribute("NexoraPlace","mesa")
local rem=U.ensure(RS,"NexoraMesaRemotes","Folder")
local control=U.ensure(rem,"Control","RemoteFunction")
local notice=U.ensure(rem,"Aviso","RemoteEvent");T.setNotice(notice)
local function added(p)
 p:SetAttribute("NexoraPapel",nil);p:SetAttribute("NexoraSalaPronta",false)
 local rid,token
 local ok,err=pcall(function()
  local data=p:GetJoinData()
  local td=data.TeleportData
  if type(td)~="table" or not U.validId(td.sala) or not U.validId(td.ticket) then error("Teleporte sem contexto válido.") end
  -- Em producao a origem e obrigatoria: Lobby ou outro mapa da mesma sala.
  if not Run:IsStudio() then
   local origem=data.SourcePlaceId
   local doLobby=origem==C.LobbyPlaceId
   local deMapa=C.ehPlaceMesa(origem) and tonumber(td.mapa)==game.PlaceId
   if data.SourceGameId~=game.GameId or not (doLobby or deMapa) then error("Entre pelo lobby da experiencia.") end
  end
  rid,token=td.sala,td.ticket
  local r=R.get(rid)
  local studio=Run:IsStudio() -- IDs no Test/Team Test diferem; acesso e ticket nunca ignorados
  if not studio then
   if game.PlaceId==C.MesaPlaceId then T.destination(r,game.PrivateServerId,game.PrivateServerOwnerId,game.PlaceId)
   elseif tonumber(td.mapa)~=game.PlaceId then error("Destino de mapa invalido. Retorne pelo lobby.") end
  end
  local ticket=E.ticket(rid,p.UserId,token);T.validate(p.UserId,r,ticket)
  while initializing do task.wait(.1) end
  if X.room and X.room.id~=rid then error("Outra sala já ocupa esta instância.") end
  if not X.room then
   initializing=true
   local acquired,root=pcall(E.acquire,rid,job)
   -- Reconexao rapida: aguarde o lease da instancia anterior em vez de
   -- ficar teleportando o dono de volta ao Lobby. Nao roubar writer ativo.
   if not acquired then
    notice:FireClient(p,{mensagem="Aguardando a sessao anterior encerrar…"})
    local deadline=os.clock()+math.min(C.LeaseSeconds+5,C.SeatSeconds-10)
    while not acquired and os.clock()<deadline and p.Parent do
     task.wait(2)
     acquired,root=pcall(E.acquire,rid,job)
    end
   end
   initializing=false
   if not acquired then error(root) end
   U.ensure(RS,"OrdemRemotes","Folder"):SetAttribute("CenaCarregando",true)
   X.start(r,root,job)
  end
  E.arrive(r,p.UserId,token,job)
  -- Participação só depois de presença confirmada; não durante envio do convite.
  T.validate(p.UserId,R.get(rid),ticket)
  R.confirm(p.UserId,r)
  X.accept(p)
 end)
 if not ok then
  if rid then pcall(E.release,rid,p.UserId,token,job) end
  warn("[Nexora Mesa] "..tostring(err))
  notice:FireClient(p,{erro=tostring(err).." Use Voltar ao Lobby para tentar novamente."})
 end
end
local rate={}
control.OnServerInvoke=function(p,action,a)
 if not U.rate(rate,p,12,60) then return {erro="Aguarde um minuto."} end
 local ok,v=pcall(function()
  if action=="lobby" then return T.back(p) end
  if not X.authorize(p) then error("Sala não autorizada.") end
  if action=="dados" then return {sala=R.card(R.get(X.room.id),E.count(X.room.id),p.UserId)} end
  if action=="importarLegado" then return require(script.Parent.MigracaoServico).import(p,a) end
  if action=="limparOrfaos" then
   if not X.master(p) then error("Apenas o dono.") end
   return {removidas=require(script.Parent.CenasArmazenamento).collect(X.room.id,U.read(E.root(X.room.id),"state"))}
  end
  error("Ação inválida.")
 end)
 return ok and v or {erro=tostring(v)}
end
Players.PlayerAdded:Connect(function(p) task.spawn(added,p) end)
for _,p in ipairs(Players:GetPlayers()) do task.spawn(added,p) end
Players.PlayerRemoving:Connect(function(p) rate[p]=nil end)
-- Não liberar lease antecipadamente: BindToClose dos módulos pode ainda estar salvando.
-- O lease expira em até 90 s; a próxima sessão recebe novo fencing token.
