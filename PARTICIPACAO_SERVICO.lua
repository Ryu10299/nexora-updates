-- Nexora V1.2 Oficial 5.2.1 | evolução integrada da V4.2
local DS=game:GetService("DataStoreService")
local U=require(script.Parent.NexoraUtil)
local V={}
local function store(uid) return DS:GetDataStore("Nexora_Vinculos_v46",tostring(uid)) end
local function index(uid) return DS:GetOrderedDataStore("Nexora_Minhas_v46",tostring(uid)) end
function V.get(uid,rid) return U.read(store(uid),rid) end
function V.link(uid,rid)
 local d=U.retry(function() return store(uid):UpdateAsync(rid,function(old)
  if old and old.estado=="revogado" then error("Acesso revogado.") end
  return old or {sala=rid,userId=uid,estado="ativo",data=os.time()}
 end) end)
 U.retry(function() return index(uid):SetAsync(rid,d.data) end)
 return d
end
function V.revoke(uid,rid)
 U.retry(function() return store(uid):UpdateAsync(rid,function(old)
  local d=old or {sala=rid,userId=uid,data=os.time()};d.estado="revogado";return d
 end) end)
end
function V.page(uid)
 local pages=U.retry(function() return index(uid):GetSortedAsync(false,20) end)
 local rows=pages:GetCurrentPage();local ids={};local nextValue=nil
 for _,v in ipairs(rows) do
  local m=V.get(uid,v.key)
  if m and m.estado=="ativo" then ids[#ids+1]=v.key end
  nextValue=v.value
 end
 -- Paginação nativa, inclusive empates: o servidor conserva Pages, não inventa offsets.
 return ids,pages
end
function V.next(uid,pages)
 if pages.IsFinished then return {},pages end
 U.retry(function() return pages:AdvanceToNextPageAsync() end)
 local ids={};for _,v in ipairs(pages:GetCurrentPage()) do local m=V.get(uid,v.key);if m and m.estado=="ativo" then ids[#ids+1]=v.key end end
 return ids,pages
end
return V
