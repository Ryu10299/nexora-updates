-- Nexora V1.2 Oficial 5.2.1 | evolução integrada da V4.2
local Players=game:GetService("Players")
local DS=game:GetService("DataStoreService")
local U=require(script.Parent.NexoraUtil)
local R=require(script.Parent.SalasServico)
local F={};local cache={}
function F.page(p,nextPage)
 local c=cache[p]
 if not c or os.clock()-c.time>60 or (not nextPage and c.advanced) then
  c={pages=U.retry(function() return Players:GetFriendsAsync(p.UserId) end),time=os.clock(),advanced=false};cache[p]=c
 elseif nextPage and not c.pages.IsFinished then U.retry(function() return c.pages:AdvanceToNextPageAsync() end);c.advanced=true end
 local online={}
 local ok,rows=pcall(function() return p:GetFriendsOnlineAsync(200) end)
 if ok then for _,v in ipairs(rows) do if v.IsOnline then online[v.VisitorId or v.UserId]=true end end end
 local list={}
 for _,v in ipairs(c.pages:GetCurrentPage()) do list[#list+1]={id=v.Id,nome=v.DisplayName or v.Username,usuario=v.Username,online=ok and (online[v.Id]==true) or nil} end
 return {amigos=list,mais=not c.pages.IsFinished,presencaDisponivel=ok}
end
local function inbox(uid) return DS:GetDataStore("Nexora_Convites_v46",tostring(uid)) end
function F.send(p,rid,uid)
 local r=R.get(rid)
 if r.dono~=p.UserId or type(uid)~="number" or uid%1~=0 or uid==p.UserId then error("Convite não autorizado.") end
 local friends=U.retry(function() return p:IsFriendsWithAsync(uid) end)
 if not friends then error("Escolha um amigo real do Roblox.") end
 local token=U.id()
 local result=U.retry(function() return inbox(uid):UpdateAsync("inbox",function(old)
  local list={};for _,v in ipairs(old or {}) do if v.expires>os.time() and v.sala~=rid then list[#list+1]=v elseif v.expires>os.time() and v.sala==rid then token=v.token end end
  if #list>=100 then error("Caixa de convites cheia.") end
  list[#list+1]={token=token,sala=rid,dono=p.UserId,expires=os.time()+7*86400};return list
 end) end)
 return {token=token,recipient=uid,mensagem="Convite salvo. O amigo poderá aceitá-lo no lobby; a entrega fora do jogo depende do Roblox."}
end
function F.check(uid,token,rid)
 for _,v in ipairs(U.read(inbox(uid),"inbox") or {}) do
  if v.token==token and v.sala==rid and v.expires>os.time() then
   local r=R.get(rid);if r.dono~=v.dono then error("Convite invalidado.") end
   return true
  end
 end
 error("Convite inválido ou expirado.")
end
function F.list(p)
 local list={}
 for _,v in ipairs(U.read(inbox(p.UserId),"inbox") or {}) do
  if v.expires>os.time() then
   local ok,r=pcall(R.get,v.sala)
   if ok and r.dono==v.dono then list[#list+1]={token=v.token,id=r.id,nome=r.nome,donoNome=r.donoNome,sistema="Ordem Paranormal 1",expires=v.expires} end
  end
 end
 return list
end
function F.dismiss(uid,token)
 U.retry(function() return inbox(uid):UpdateAsync("inbox",function(old)
  local list={};for _,v in ipairs(old or {}) do if v.token~=token and v.expires>os.time() then list[#list+1]=v end end;return list
 end) end)
end
Players.PlayerRemoving:Connect(function(p) cache[p]=nil end)
return F
