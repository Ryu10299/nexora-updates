-- Nexora V1.2 Oficial 5.2.1 | evolução integrada da V4.2
local TP=game:GetService("TeleportService")
local Run=game:GetService("RunService")
local Players=game:GetService("Players")
local U=require(script.Parent.NexoraUtil)
local R=require(script.Parent.SalasServico)
local E=require(script.Parent.SessaoServico)
local V=require(script.Parent.ParticipacaoServico)
local F=require(script.Parent.AmigosServico)
local C=require(script.Parent.NexoraConfig)
local T={};local pending={};local notice=nil
function T.setNotice(remote) notice=remote end
function T.validate(uid,r,ticket)
 local m=V.get(uid,r.id)
 if m and m.estado=="revogado" then error("Acesso revogado.") end
 if R.member(uid,r) then return true end
 if ticket.kind=="public" and r.visibilidade=="Pública" then return true end
 if ticket.kind=="code" and ticket.proof==r.codigo then return true end
 if ticket.kind=="invite" then return F.check(uid,ticket.proof,r.id) end
 error("Você não tem acesso a esta sala.")
end
function T.join(p,a)
 if pending[p] then error("Uma conexão já está em andamento.") end
 if C.MesaPlaceId<=0 or C.LobbyPlaceId<=0 or C.MesaPlaceId==C.LobbyPlaceId then error("Configure as duas PlaceIds antes de conectar.") end
 local r,kind,proof
 if a.codigo then r=R.code(a.codigo);kind="code";proof=r.codigo
 else r=R.get(a.id);kind=a.convite and "invite" or "public";proof=a.convite end
 T.validate(p.UserId,r,{kind=kind,proof=proof})
 r=R.ensureRoute(r) -- tambem repara a rota ficticia das salas V4.6 sem recriar dados
 T.validate(p.UserId,r,{kind=kind,proof=proof})
 local ticket=E.reserve(r,p.UserId,kind,proof)
 pending[p]={room=r.id,token=ticket.token,time=os.time()}
 local ok,err=pcall(function()
  local options=Instance.new("TeleportOptions")
  -- Codigo secreto retornado por ReserveServerAsync, nunca o PrivateServerId.
  options.ReservedServerAccessCode=r.reservedAccessCode
  options:SetTeleportData({sala=r.id,ticket=ticket.token})
  local ultimo
  for tentativa=1,3 do
   local enviado,res=pcall(function() TP:TeleportAsync(r.destinationPlaceId,{p},options) end)
   if enviado then ultimo=nil;break end
   ultimo=res
   if tentativa<3 then task.wait(1.5*tentativa) end
  end
  if ultimo then error(ultimo) end
 end)
 if not ok then pcall(E.release,r.id,p.UserId,ticket.token);pending[p]=nil;error("Falha de teleporte. Reserva liberada; tente novamente. ") end
 return {conectando=true,mensagem="Conectando à mesa…"}
end
function T.destination(r,privateId,privateOwner,placeId)
 if r.routeVersion~=1 or type(r.privateServerId)~="string" or #r.privateServerId==0
  or r.destinationPlaceId~=placeId or privateId~=r.privateServerId or privateOwner~=0 then
  error("Destino reservado nao corresponde a esta sala. Retorne pelo lobby.")
 end
 return true
end
function T.back(p)
 if C.LobbyPlaceId<=0 then error("Configure LobbyPlaceId.") end
 TP:TeleportAsync(C.LobbyPlaceId,{p});return {conectando=true}
end
-- Teleporte em grupo (ate MaxPlayers, hoje 12). Tenta o lote inteiro, repete
-- em falha transitoria e, no ultimo caso, envia um por um para nao perder a sala.
function T.grupo(players,placeId,code,dados)
 if type(placeId)~="number" or placeId<=0 then error("Destino invalido.") end
 if type(players)~="table" or #players==0 then error("Nenhum jogador para teleportar.") end
 if #players>C.MaxPlayers then error("O limite e de "..tostring(C.MaxPlayers).." jogadores por sala.") end
 local restantes={}
 for _,p in ipairs(players) do if p and p.Parent then restantes[#restantes+1]=p end end
 if #restantes==0 then error("Nenhum jogador disponivel.") end
 local function enviar(lista)
  local options=Instance.new("TeleportOptions")
  if code then options.ReservedServerAccessCode=code end
  options:SetTeleportData(dados)
  return TP:TeleportAsync(placeId,lista,options)
 end
 local ultimo
 for tentativa=1,3 do
  local ok,res=pcall(function() return enviar(restantes) end)
  if ok then return {ok=true,enviados=#restantes,tentativas=tentativa} end
  ultimo=res
  if tentativa<3 then task.wait(1.5*tentativa) end
 end
 local enviados,falhas=0,{}
 for _,p in ipairs(restantes) do
  local ok=pcall(function() return enviar({p}) end)
  if ok then enviados=enviados+1 else falhas[#falhas+1]=p.Name end
  task.wait(.3)
 end
 if enviados==0 then error("Nao foi possivel teleportar o grupo: "..tostring(ultimo)) end
 return {ok=true,enviados=enviados,falhas=falhas}
end
TP.TeleportInitFailed:Connect(function(p,result,msg,place,options)
 local v=pending[p]
 if v then
  -- Uma falha atrasada não cancela uma tentativa nova.
  local data=options and options:GetTeleportData()
  if not data or data.ticket~=v.token or data.sala~=v.room then return end
  pcall(E.release,v.room,p.UserId,v.token);pending[p]=nil
 end
 if notice and p.Parent then notice:FireClient(p,{erro="Teleporte não concluído. Tente novamente ou continue no lobby."}) end
end)
Players.PlayerRemoving:Connect(function(p) pending[p]=nil end) -- vaga permanece até chegada/TTL, não liberar em saída normal
 task.spawn(function()
  while true do task.wait(10)
   for p,v in pairs(pending) do if os.time()-v.time>=C.SeatSeconds then
    pcall(E.release,v.room,p.UserId,v.token);pending[p]=nil
    if notice and p.Parent then notice:FireClient(p,{erro="Tempo de conexão esgotado. Tente novamente."}) end
   end end
  end
 end)
return T
