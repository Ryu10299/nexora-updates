-- Nexora V1.1 Oficial 5.1.0 | evolução integrada da V4.2
local DS=game:GetService("DataStoreService")
local MS=game:GetService("MemoryStoreService")
local U=require(script.Parent.NexoraUtil)
local C=require(script.Parent.NexoraConfig)
local seats=MS:GetHashMap("Nexora_Vagas_v46")
local E={}
function E.root(rid) return DS:GetDataStore("Nexora_Raiz_v46",rid) end
function E.acquire(rid,job)
 local root=E.root(rid);local now=os.time()
 local r=U.retry(function() return root:UpdateAsync("state",function(old)
  old=old or {schema=46,fence=0,pointers={}}
  if old.writer and old.writer~=job and old.expires>now then error("Mesa já ativa em outra instância. Volte ao lobby e tente novamente.") end
  if old.writer~=job then old.fence=old.fence+1 end
  old.writer=job;old.expires=now+C.LeaseSeconds;return old
 end) end)
 return r
end
function E.renew(rid,job,fence)
 return U.retry(function() return E.root(rid):UpdateAsync("state",function(old)
  if not old or old.writer~=job or old.fence~=fence or old.expires<=os.time() then error("Lease perdida.") end
  old.expires=os.time()+C.LeaseSeconds;return old
 end) end)
end
local function prune(s,now)
 s=s or {users={}}
 for uid,v in pairs(s.users) do if v.expires<=now then s.users[uid]=nil end end
 return s
end
function E.reserve(r,uid,kind,proof)
 local token=U.id();local now=os.time();local key=tostring(uid)
 local s=U.retry(function() return seats:UpdateAsync(r.id,function(old)
  local s=prune(old,now)
  if s.users[key] then error("Você já tem uma entrada ou presença nessa mesa. Aguarde a reconexão.") end
  local n=0;for _ in pairs(s.users) do n=n+1 end
  if n>=r.capacidade then error("Sala cheia.") end
  s.users[key]={token=token,expires=now+C.SeatSeconds,estado="pendente",kind=kind,proof=proof}
  return s
 end,86400) end)
 return s.users[key]
end
function E.ticket(rid,uid,token)
 local s=U.retry(function() return seats:GetAsync(rid) end)
 local v=s and s.users[tostring(uid)]
 if not v or v.token~=token or v.expires<=os.time() or v.estado~="pendente" then error("Reserva ausente, expirada ou já utilizada.") end
 return v
end
function E.arrive(r,uid,token,job)
 local key=tostring(uid)
 return U.retry(function() return seats:UpdateAsync(r.id,function(old)
  local s=prune(old,os.time());local v=s.users[key]
  if not v or v.token~=token then error("Reserva invalida.") end
  if v.estado=="online" and v.job==job then return s end -- retry idempotente de chegada
  if v.estado~="pendente" then error("Reserva ja convertida.") end
  local n=0;for _ in pairs(s.users) do n=n+1 end;if n>r.capacidade then error("Sala cheia.") end
  v.estado="online";v.job=job;v.expires=os.time()+C.PresenceSeconds;return s
 end,86400) end)
end
-- Transferencia de sala para outro mapa: todos recebem o mesmo ticket e o
-- assento fica pendente; a instancia antiga nao libera essas vagas.
function E.transfer(rid,uids,placeId)
 local token=U.id();local now=os.time()
 U.retry(function() return seats:UpdateAsync(rid,function(old)
  local s=prune(old,now)
  for _,uid in ipairs(uids) do
   local k=tostring(uid);local v=s.users[k]
   if not v or v.estado~="online" or v.expires<=now then error("Jogador sem presenca confirmada na mesa.") end
   v.estado="pendente";v.token=token;v.job=nil;v.kind="transfer";v.proof=placeId;v.expires=now+C.SeatSeconds
  end
  return s
 end,86400) end)
 return token
end
-- Desfaz uma transferencia que nem chegou a ser enviada.
function E.cancelTransfer(rid,uids,job)
 local now=os.time()
 U.retry(function() return seats:UpdateAsync(rid,function(old)
  local s=prune(old,now)
  for _,uid in ipairs(uids) do
   local v=s.users[tostring(uid)]
   if v and v.estado=="pendente" and v.kind=="transfer" then
    v.estado="online";v.job=job;v.expires=now+C.PresenceSeconds
   end
  end
  return s
 end,86400) end)
end
-- Libera o lease da instancia que esta saindo para o mapa de destino.
function E.relinquish(rid,job)
 return U.retry(function() return E.root(rid):UpdateAsync("state",function(old)
  if not old or old.writer~=job then return old end
  old.writer=nil;old.expires=0;return old
 end) end)
end
function E.release(rid,uid,token,job)
 return U.retry(function() return seats:UpdateAsync(rid,function(old)
  local s=prune(old,os.time());local k=tostring(uid);local v=s.users[k]
  if v and ((token and v.token==token and v.estado=="pendente") or (job and v.job==job)) then s.users[k]=nil end
  return s
 end,86400) end)
end
function E.presence(rid,job,users)
 return U.retry(function() return seats:UpdateAsync(rid,function(old)
  local s=prune(old,os.time())
  for _,uid in ipairs(users) do
   local v=s.users[tostring(uid)]
   if not v or v.estado~="online" or v.job~=job then error("Presença expirada. Retorne pelo lobby.") end
   v.expires=os.time()+C.PresenceSeconds
  end
  return s
 end,86400) end)
end
function E.count(rid)
 local s=U.retry(function() return seats:GetAsync(rid) end);local n=0
 for _,v in pairs(s and s.users or {}) do if v.estado=="online" and v.expires>os.time() then n=n+1 end end
 return n
end
return E
