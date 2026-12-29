-- Nexora V1.1 Oficial 5.1.0 | evolução integrada da V4.2
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local U=require(script.Parent.NexoraUtil)
local C=require(script.Parent.NexoraConfig)
local E=require(script.Parent.SessaoServico)
local B=require(script.Parent.CenasArmazenamento)
local X={room=nil,root=nil,job=nil,fence=nil,valid=false,allowed={},transferindo=false}
function X.wait()
 while not X.room do task.wait(.1) end
 if not X.valid then error("Contexto de sala não disponível.") end
 return X
end
function X.start(room,root,job)
 if X.room and X.room.id~=room.id then error("Servidor já pertence a outra sala.") end
 X.room=room;X.root=root;X.job=job;X.fence=root.fence;X.valid=true
 RS:SetAttribute("NexoraSalaId",room.id);RS:SetAttribute("NexoraSistema",room.sistema)
 task.spawn(function()
  while X.valid do
   task.wait(C.HeartbeatSeconds)
   if X.transferindo then
    -- troca de mapa em andamento: nao renova presenca nem derruba ninguem
   else
    local ok,err=pcall(function()
     X.root=E.renew(room.id,job,X.fence)
     local users={}
     for p in pairs(X.allowed) do
      local R=require(script.Parent.SalasServico)
      if not p.Parent then X.allowed[p]=nil
      elseif not R.member(p.UserId,R.get(room.id)) then p:SetAttribute("NexoraPapel",nil);X.allowed[p]=nil;p:Kick("Acesso revogado. Retorne ao lobby.")
      else users[#users+1]=p.UserId end
     end
     if #users>0 then E.presence(room.id,job,users) end
    end)
    if not ok then X.stop("Conexão de sessão perdida: "..tostring(err)) end
   end
  end
 end)
end
function X.stop(reason)
 X.valid=false
 if X.transferindo then return end
 for p in pairs(X.allowed) do p:SetAttribute("NexoraPapel",nil);p:SetAttribute("NexoraSalaPronta",false);p:Kick(reason.." Retorne pelo lobby.") end
end
-- Troca de mapa: a sessao para de renovar presenca e nao derruba ninguem.
function X.beginTransfer()
 if X.transferindo then error("Transferencia ja em andamento.") end
 X.transferindo=true
end
function X.cancelTransfer()
 X.transferindo=false
end
function X.finishTransfer()
 X.transferindo=true;X.valid=false
 if X.room and X.job then pcall(E.relinquish,X.room.id,X.job) end
 X.allowed={}
end
function X.authorize(p)
 return not X.transferindo and X.valid and X.root and X.root.expires>os.time() and X.allowed[p]==true and p.Parent==Players
  and p:GetAttribute("NexoraSalaId")==X.room.id
end
function X.accept(p)
 X.allowed[p]=true
 p:SetAttribute("NexoraSalaPronta",false)
 p:SetAttribute("NexoraSalaId",X.room.id);p:SetAttribute("NexoraSistema",X.room.sistema)
 p:SetAttribute("NexoraPapel",p.UserId==X.room.dono and "Mestre" or "Player")
 p:SetAttribute("NexoraSalaPronta",true)
end
function X.master(p) return X.authorize(p) and p.UserId==X.room.dono end
function X.commitMany(changes)
 if not X.valid then error("Sessão sem autoridade de gravação.") end
 local result=U.retry(function() return E.root(X.room.id):UpdateAsync("state",function(old)
  if not old or old.writer~=X.job or old.fence~=X.fence or old.expires<=os.time() then error("Gravação recusada: fencing token vencido.") end
  local nextRoot=U.copy(old)
  for key,m in pairs(changes) do
   local prev=nextRoot.pointers[key]
   if m.deleted then nextRoot.pointers[key]=nil
   elseif prev and prev.current and prev.current.revision==m.revision then -- retry idempotente
   else nextRoot.pointers[key]={current=m,previous=prev and prev.current or nil} end
  end
  local total,n=0,0
  for _,p in pairs(nextRoot.pointers) do n=n+1;total=total+(p.current and p.current.bytes or 0)+(p.previous and p.previous.bytes or 0) end
  if n>C.MaxPointers or total>C.MaxRoomBytes or #game:GetService("HttpService"):JSONEncode(nextRoot)>1000000 then error("Limite operacional da sala atingido (120 MB, incluindo revisão anterior).") end
  return nextRoot
 end) end)
 X.root=result
end
function X.read(namespace,key)
 X.wait();local k=namespace..":"..key
 local current=U.read(E.root(X.room.id),"state")
 if not current then error("Raiz da sala ausente.") end
 X.root=current
 local p=current.pointers[k]
 if not p then return nil end
 return B.load(X.room.id,p.current)
end
function X.write(namespace,key,value)
 if not X.valid then error("Sessao sem autoridade de gravacao.") end
 local raw=game:GetService("HttpService"):JSONEncode(value)
 local existing=X.root and X.root.pointers[namespace..":"..key]
 if existing and existing.current and existing.current.bytes==#raw and existing.current.hash==U.hash(raw) then
  -- Verifica o valor completo: hash e comprimento sozinhos nao provam igualdade.
  local old=X.read(namespace,key)
  if game:GetService("HttpService"):JSONEncode(old)==raw then return existing.current end
 end
 local m=B.prepare(X.room.id,value);X.commitMany({[namespace..":"..key]=m});return m
end
function X.store(namespace)
 X.wait();local proxy={}
 function proxy:GetAsync(key) return X.read(namespace,key) end
 function proxy:SetAsync(key,v) return X.write(namespace,key,v) end
 function proxy:UpdateAsync(key,fn) local old=X.read(namespace,key);local v=fn(old);if v~=nil then X.write(namespace,key,v) end;return v end
 return proxy
end
function X.guard(p,fn,...) if not X.authorize(p) then return {erro="Sala não autorizada ou carregando."} end return fn(p,...) end
Players.PlayerRemoving:Connect(function(p)
 X.allowed[p]=nil
 if X.room and not X.transferindo then pcall(E.release,X.room.id,p.UserId,nil,X.job) end
end)
return X
