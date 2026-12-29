-- Nexora V1.1 Oficial 5.1.0 | evolução integrada da V4.2
local DS=game:GetService("DataStoreService")
local Http=game:GetService("HttpService")
local U=require(script.Parent.NexoraUtil)
local C=require(script.Parent.NexoraConfig)
local B={}
local cleanupPages={}
-- Blocos imutáveis; publicar manifesto só pelo commit fenced da raiz da sala.
function B.store(rid) return DS:GetDataStore("Nexora_Blocos_v46",rid) end
function B.prepare(rid,value)
 local raw=Http:JSONEncode(value)
 if #raw>C.MaxSceneBytes then error("Conteúdo excede 24 MB por snapshot.") end
 local rev=U.id();local blocks={};local pos=1;local store=B.store(rid)
 local journal=DS:GetDataStore("Nexora_Revisoes_v46",rid)
 U.retry(function() return journal:SetAsync(rev,{revision=rev,date=os.time(),blocks={},pendente=true}) end)
 while pos<=#raw do
  local finish=math.min(#raw,pos+C.ChunkBytes-1)
  -- Não dividir no meio de um caractere UTF-8.
  while finish<#raw and raw:byte(finish+1)>=128 and raw:byte(finish+1)<192 do finish=finish-1 end
  local chunk=raw:sub(pos,finish)
  while #Http:JSONEncode(chunk)>C.MaxBlockEncoded do
   finish=pos+math.floor((finish-pos)/2)
   while finish<#raw and raw:byte(finish+1)>=128 and raw:byte(finish+1)<192 do finish=finish-1 end
   chunk=raw:sub(pos,finish)
  end
  local key=rev.."_"..tostring(#blocks+1)
  U.retry(function() return store:SetAsync(key,chunk) end)
  local check=U.read(store,key)
  if type(check)~="string" or #check~=#chunk or U.hash(check)~=U.hash(chunk) then error("Bloco não confirmado. Revisão anterior preservada.") end
  blocks[#blocks+1]={key=key,bytes=#chunk,hash=U.hash(chunk)};pos=finish+1
 end
 local m={schema=46,revision=rev,blocks=blocks,bytes=#raw,hash=U.hash(raw),date=os.time()}
 U.retry(function() return journal:SetAsync(rev,m) end)
 return m
end
function B.load(rid,m)
 if type(m)~="table" or m.schema~=46 or not U.validId(m.revision) or type(m.blocks)~="table" or #m.blocks<1 or #m.blocks>100 then error("Manifesto inválido.") end
 local parts={};local bytes=0
 for i,b in ipairs(m.blocks) do
  if b.key~=m.revision.."_"..i then error("Ordem de blocos inválida.") end
  local s=U.read(B.store(rid),b.key)
  if type(s)~="string" or #s~=b.bytes or U.hash(s)~=b.hash then error("Bloco ausente/corrompido; cena atual preservada.") end
  bytes=bytes+#s;if bytes>C.MaxSceneBytes then error("Cena excede limite operacional.") end;parts[i]=s
 end
 local raw=table.concat(parts)
 if bytes~=m.bytes or U.hash(raw)~=m.hash then error("Integridade da revisão inválida.") end
 return Http:JSONDecode(raw)
end
-- Limpeza limitada e explícita, nunca automática sobre revisão não inventariada.
function B.collect(rid,root)
 local keep={};for _,p in pairs(root.pointers or {}) do
  if p.current then keep[p.current.revision]=true end
  if p.previous then keep[p.previous.revision]=true end
 end
 local journal=DS:GetDataStore("Nexora_Revisoes_v46",rid)
 local pages=cleanupPages[rid]
 if not pages or pages.IsFinished then pages=U.retry(function() return journal:ListKeysAsync("",20) end) else U.retry(function() return pages:AdvanceToNextPageAsync() end) end
 cleanupPages[rid]=pages;local removed=0
 for _,k in ipairs(pages:GetCurrentPage()) do
  local m=U.read(journal,k.KeyName)
  if m and not keep[m.revision] and os.time()-m.date>C.RecoverySeconds then
   if m.pendente then
    local keys=U.retry(function() return B.store(rid):ListKeysAsync(m.revision.."_",100) end)
    for _,key in ipairs(keys:GetCurrentPage()) do U.retry(function() return B.store(rid):RemoveAsync(key.KeyName) end) end
   else
    for _,b in ipairs(m.blocks) do U.retry(function() return B.store(rid):RemoveAsync(b.key) end) end
   end
   U.retry(function() return journal:RemoveAsync(k.KeyName) end);removed=removed+1
  end
 end
 return removed -- próxima execução continua após chaves removidas; no máximo 20 revisões.
end
return B
