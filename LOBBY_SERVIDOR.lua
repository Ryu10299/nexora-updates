-- Nexora V1.2 Oficial 5.2.1 | evolução integrada da V4.2
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local U=require(script.Parent.NexoraUtil)
local C=require(script.Parent.NexoraConfig)
-- Sem PlaceIds configuradas a experiencia abre o lobby com instrucoes,
-- em vez de iniciar a mesa sobre a tela inicial.
local semConfig=C.LobbyPlaceId==0 and C.MesaPlaceId==0
if game.PlaceId~=C.LobbyPlaceId and workspace:GetAttribute("NexoraModoLugar")~="Lobby" and not semConfig then warn("[Nexora] LobbyServer fora da place configurada. Configure NexoraConfig.");return end
local R=require(script.Parent.SalasServico)
local V=require(script.Parent.ParticipacaoServico)
local E=require(script.Parent.SessaoServico)
local F=require(script.Parent.AmigosServico)
local T=require(script.Parent.TeleporteServico)
local S=require(script.Parent.SistemasRegistro)
RS:SetAttribute("NexoraPlace","lobby")
local rem=U.ensure(RS,"NexoraLobbyRemotes","Folder")
local invoke=U.ensure(rem,"Control","RemoteFunction")
local notice=U.ensure(rem,"Aviso","RemoteEvent");T.setNotice(notice)
local rate={};local codes={};local busy={};local pages={}
local function card(r,p)
 local ok,n=pcall(E.count,r.id)
 local c=R.card(r,ok and n or nil,p.UserId);c.presencaDisponivel=ok;return c
end
local function cards(list,p) local out={};for _,r in ipairs(list) do out[#out+1]=card(r,p) end;return out end
local function mine(p,nextPage)
 local c=pages[p] or {};pages[p]=c
 local ids,pg
 if nextPage and c.mine then ids,pg=V.next(p.UserId,c.mine) else ids,pg=V.page(p.UserId) end
 c.mine=pg;local out={}
 for _,id in ipairs(ids) do local ok,r=pcall(R.get,id);if ok and R.member(p.UserId,r) then out[#out+1]=card(r,p) end end
 return {salas=out,mais=not pg.IsFinished}
end
invoke.OnServerInvoke=function(p,action,a)
 if not U.rate(rate,p,24,60) then return {erro="Muitas ações. Aguarde um minuto."} end
 if busy[p] then return {erro="Pedido em andamento."} end
 if type(action)~="string" or (a~=nil and type(a)~="table") then return {erro="Pedido inválido."} end
 a=a or {};busy[p]=true
 local ok,r=pcall(function()
  if action=="sistemas" then return {sistemas=S.list()}
  elseif action=="criar" then local room=R.create(p,a);return {sala=card(room,p),mensagem="Sala persistida. Use Entrar para conectar."}
  elseif action=="excluir" then return R.delete(p,a.id)
  elseif action=="minhas" then return mine(p,a.mais==true)
  elseif action=="publicas" then
   local c=pages[p] or {};pages[p]=c
   local list,pg=R.publicPage(a.mais and c.public or nil);c.public=pg
   return {salas=cards(list,p),mais=not pg.IsFinished}
  elseif action=="entrar" then
   if a.codigo and not U.rate(codes,p,5,60) then error("Muitas tentativas de código. Aguarde um minuto.") end
   return T.join(p,a)
  elseif action=="amigos" then return F.page(p,a.mais==true)
  elseif action=="convidar" then return F.send(p,a.id,a.userId)
  elseif action=="convites" then return {convites=F.list(p)}
  elseif action=="recusar" then F.dismiss(p.UserId,a.token);return {ok=true}
  elseif action=="revogar" then R.revoke(p,a.id,a.userId);return {ok=true}
  end
  error("Ação desconhecida.")
 end)
 busy[p]=nil
 if not ok then warn("[Nexora Lobby] "..tostring(r));return {erro=tostring(r)} end
 return r
end
local function added(p) p:SetAttribute("NexoraPapel",nil);p:SetAttribute("NexoraSalaPronta",false) end
Players.PlayerAdded:Connect(added);for _,p in ipairs(Players:GetPlayers()) do added(p) end
Players.PlayerRemoving:Connect(function(p) rate[p]=nil;codes[p]=nil;busy[p]=nil;pages[p]=nil end)
