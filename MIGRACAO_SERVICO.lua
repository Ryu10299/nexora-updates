-- Nexora V1.2 Oficial 5.2.1 | importacao explicita, fontes antigas somente leitura
local DS=game:GetService("DataStoreService")
local X=require(script.Parent.SalaContexto)
local U=require(script.Parent.NexoraUtil)
local B=require(script.Parent.CenasArmazenamento)
local C=require(script.Parent.NexoraConfig)
local M={};local busy=false
function M.import(p,a)
 if busy then error("Importacao em andamento.") end
 if not X.master(p) or type(a)~="table" or a.confirmar~=true or a.sala~=X.room.id then error("Confirme o destino: uma sala de sua propriedade.") end
 if X.read("meta","migracao_v42") then return {ok=true,jaImportado=true,aviso="Esta sala ja recebeu a importacao. Fontes legadas intactas."} end
 busy=true
 local ok,result=pcall(function()
  -- Uma falha em qualquer leitura aborta antes do primeiro bloco novo.
  local fichas=DS:GetDataStore("OrdemFichas_v2")
  local pecas=DS:GetDataStore("OrdemP_Pecas_v2")
  local cenas=DS:GetDataStore("Nexora_Cenas_v4")
  local f=U.read(fichas,"ficha_"..p.UserId)
  local enemies=U.read(fichas,"inimigos_"..p.UserId)
  local old=U.read(cenas,"usuario_"..p.UserId)
  local boards=U.read(pecas,"boards")
  local models=U.read(pecas,"catalogoModelos")
  -- Tabuleiro e catalogoPistas legados nao tem isolamento/autoria suficiente:
  -- nunca importar globalmente; conteudo legitimamente salvo vai pelas cenas do dono.
  if old~=nil and (type(old)~="table" or type(old.pastas)~="table") then error("Esquema legado de cenas invalido.") end
  if f~=nil and type(f)~="table" then error("Ficha legada invalida.") end
  local index=X.read("cenas","usuario_"..p.UserId) or {v=46,pastas={}}
  index=U.copy(index)
  if #index.pastas+#(old and old.pastas or {})>C.MaxFolders then error("Importacao excederia 60 pastas; nenhum snapshot foi substituido.") end
  local changes={};local counts={cenas=0,ficha=false,inimigos=false,board=false,modelos=0}
  local function stage(ns,key,value) changes[ns..":"..key]=B.prepare(X.room.id,value) end
  local ids={}
  for _,folder in ipairs(old and old.pastas or {}) do ids[folder.id]="legado_"..tostring(folder.id) end
  for _,folder in ipairs(old and old.pastas or {}) do
   local dest={id=ids[folder.id],nome=folder.nome,parent=ids[folder.parent],legado=true}
   if folder.cena then
    local m=B.prepare(X.room.id,folder.cena);changes["cenas:cena_"..dest.id]=m
    dest.cenaRev=m.revision;dest.bytes=m.bytes;dest.resumo={}
    for _,it in ipairs(folder.cena.tokens or {}) do dest.resumo[#dest.resumo+1]={nome=it.nomeCena or (it.token and it.token.nome) or it.v,tipo=it.pista and "Pistas" or (it.t=="obj" and "Modelo" or "Tokens")} end
    for _,v in ipairs(require(script.Parent.CenaRegras).summaries(folder.cena.geometry or {})) do dest.resumo[#dest.resumo+1]=v end
   end
   index.pastas[#index.pastas+1]=dest;counts.cenas=counts.cenas+1
  end
  if counts.cenas>0 then stage("cenas","usuario_"..p.UserId,index) end
  if f then stage("fichas","ficha_"..p.UserId,f);counts.ficha=true end
  if enemies then stage("fichas","inimigos_"..p.UserId,enemies);counts.inimigos=true end
  local current=X.read("tokens","boards") or {}
  if boards and type(boards[tostring(p.UserId)])=="table" then current[tostring(p.UserId)]=boards[tostring(p.UserId)];stage("tokens","boards",current);counts.board=true end
  local ownModels=X.read("tokens","catalogoModelos") or {};local names={}
  for _,m in ipairs(ownModels) do names[m.nome]=true end
  for _,m in ipairs(models or {}) do
   if tonumber(m.dono)==p.UserId and not names[m.nome] then ownModels[#ownModels+1]=m;names[m.nome]=true;counts.modelos=counts.modelos+1 end
  end
  if counts.modelos>0 then stage("tokens","catalogoModelos",ownModels) end
  stage("meta","migracao_v42",{quando=os.time(),usuario=p.UserId,sala=X.room.id,counts=counts})
  X.commitMany(changes)
  warn("[Nexora] Migracao V4.2 confirmada para o dono da sala. Reentrada obrigatoria para recarregar caches.")
  -- Bloqueia autosaves com caches anteriores e reinicializa a sessao por reentrada.
  task.delay(1,function() X.stop("Importacao concluida. Entre novamente pelo lobby para restaurar os dados importados.") end)
  X.valid=false
  return {ok=true,feito=counts,aviso="Importacao confirmada. Ficha/board legados substituem somente os seus nesta sala; cenas foram adicionadas. Entre novamente pelo lobby. Backup intacto."}
 end)
 busy=false
 if not ok then error(result) end
 return result
end
return M
