-- Nexora V4.6 | evolução integrada da V4.2
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local U=require(script.Parent.NexoraUtil)
local C=require(script.Parent.NexoraConfig)
if game.PlaceId~=C.MesaPlaceId and workspace:GetAttribute("NexoraModoLugar")~="Mesa" then warn("[Nexora] MesaServer fora da place configurada.");return end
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
  -- Em producao a origem e obrigatoria; Studio nao reproduz SourcePlaceId.
  if not Run:IsStudio() and (data.SourceGameId~=game.GameId or data.SourcePlaceId~=C.LobbyPlaceId) then error("Entre pelo lobby da experiencia.") end
  local td=data.TeleportData
  if type(td)~="table" or not U.validId(td.sala) or not U.validId(td.ticket) then error("Teleporte sem contexto válido.") end
  rid,token=td.sala,td.ticket
  local r=R.get(rid)
  local studio=Run:IsStudio() -- IDs no Test/Team Test diferem; acesso e ticket nunca ignorados
  if not studio and (game.PrivateServerId~=r.route or game.PrivateServerOwnerId~=0) then error("Destino reservado não corresponde à sala.") end
  local ticket=E.ticket(rid,p.UserId,token);T.validate(p.UserId,r,ticket)
  while initializing do task.wait(.1) end
  if X.room and X.room.id~=rid then error("Outra sala já ocupa esta instância.") end
  if not X.room then
   initializing=true
   local acquired,root=pcall(E.acquire,rid,job)
   initializing=false
   if not acquired then error(root) end
   U.ensure(RS,"OrdemRemotes","Folder"):SetAttribute("CenaCarregando",true)
   X.start(r,root,job)
  end
  E.arrive(r,p.UserId,token,job)
  -- Participação só depois de presença confirmada; não durante envio do convite.
  T.validate(p.UserId,R.get(rid),ticket)
  R.confirm(p.UserId,r)
  -- Ficha do criador preserva esquema real: escolha inicial fica na ficha pessoal.
  if p.UserId==r.dono then
   local f=X.read("fichas","ficha_"..p.UserId)
   if not f then X.write("fichas","ficha_"..p.UserId,{elemento=r.elementoCriador}) end
  end
  X.accept(p)
 end)
 if not ok then
  if rid then pcall(E.release,rid,p.UserId,token,job) end
  warn("[Nexora Mesa] "..tostring(err))
  notice:FireClient(p,{erro=tostring(err).." Retornando ao lobby…"})
  task.delay(1,function()
   if p.Parent then
    local backOk=pcall(T.back,p)
    if not backOk then p:Kick(tostring(err).." Retorne ao lobby.") end
   end
  end)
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
