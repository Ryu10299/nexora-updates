-- Contexto validado antes de inicializar qualquer estado da mesa.
local NexoraContexto=require(script.Parent:WaitForChild("SalaContexto"))
local NexoraConfig=require(script.Parent:WaitForChild("NexoraConfig"))
if not NexoraConfig.ehPlaceMesa(game.PlaceId) then return end
NexoraContexto.wait()
-- Nexora V1.2 Oficial 5.2.1 | Script: MapServer em ServerScriptService
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local SS=game:GetService("ServerStorage")
local DS=game:GetService("DataStoreService")
local Http=game:GetService("HttpService")
local TP=game:GetService("TeleportService")
local Sessao=require(script.Parent:WaitForChild("SessaoServico"))
local Salas=require(script.Parent:WaitForChild("SalasServico"))
local Teleporte=require(script.Parent:WaitForChild("TeleporteServico"))
local Rules=require(script.Parent:WaitForChild("CenaRegras"))
local Base=require(script.Parent:WaitForChild("MapaBase"))
local MAPA=game.PlaceId
local MAPA_NS=(MAPA==NexoraConfig.MesaPlaceId) and "" or ("_m"..MAPA)
Base.refresh()
local function ensure(parent,name,class)
 local o=parent:FindFirstChild(name)
 if o and not o:IsA(class) then error("Objeto incompatível: "..name) end
 if not o then o=Instance.new(class);o.Name=name;o.Parent=parent end
 return o
end
local root=ensure(workspace,"Mapas","Folder")
local rem=ensure(RS,"OrdemRemotes","Folder")
local get=ensure(rem,"MapasDados","RemoteFunction")
local ctl=ensure(rem,"MapasControl","RemoteFunction")
local notice=ensure(rem,"MapasAviso","RemoteEvent")
local store
store=NexoraContexto.store("cenas"..MAPA_NS)
--==============================================================
-- MAPAS: somente places chamadas "Mesa", "Mesa 2", "Mesa 3"...
-- Fontes: place atual, MesaPlaceId, MapaPlaces do config e o registro da
-- experiencia (cada servidor de uma place "Mesa N" se registra ao iniciar).
--==============================================================
local MapStore=DS:GetDataStore("Nexora_Mapas_v1")
local function registrarPlaceAtual()
 pcall(function()
  MapStore:UpdateAsync("places",function(old)
   local list=type(old)=="table" and old or {}
   for _,v in ipairs(list) do if tonumber(v)==MAPA then return list end end
   if #list>=30 then return list end
   list[#list+1]=MAPA
   return list
  end)
 end)
end
local function placesRegistradas()
 local ok,list=pcall(function()
  local opt=Instance.new("DataStoreGetOptions");opt.UseCache=false
  return MapStore:GetAsync("places",opt)
 end)
 if ok and type(list)=="table" then return list end
 return {}
end
local mapasCache=nil
local function mapasDaSala()
 if mapasCache and os.clock()-mapasCache.at<10 then return mapasCache.list end
 local out={};local visto={}
 local function add(id,forca,nomeForca)
  id=tonumber(id)
  if not id or id<=0 or visto[id] or id==NexoraConfig.LobbyPlaceId then return end
  visto[id]=true
  local nome=NexoraConfig.nomeDaPlace(id)
  if nome==nil or nome=="" then nome=nomeForca end
  if nome==nil or nome=="" then nome="Mesa #"..tostring(id) end
  -- V1.2: tudo que esta aqui e place de mesa: as configuradas/registradas
  -- aparecem sempre (mesmo se o nome da place nao puder ser consultado).
  out[#out+1]={placeId=id,nome=nome,atual=id==MAPA}
 end
 add(MAPA,true)
 add(NexoraConfig.MesaPlaceId,true)
 for _,m in ipairs(NexoraConfig.mapaLista()) do add(m.placeId,true,m.nome) end
 for _,id in ipairs(placesRegistradas()) do add(id,true) end
 local function numero(m)
  local n=m.nome:lower():match("^%s*mesa%s+(%d+)%s*$")
  return tonumber(n) or 1
 end
 table.sort(out,function(a,b)
  local na,nb=numero(a),numero(b)
  if na~=nb then return na<nb end
  return a.nome:lower()<b.nome:lower()
 end)
 mapasCache={at=os.clock(),list=out}
 return out
end
task.spawn(function() registrarPlaceAtual() end)
local Blocks=require(script.Parent.CenasArmazenamento)
local banks={};local locks={};local last={};local sceneBusy=false
local activeId=nil;local activeOwner=nil
local recoveryReady=false
local recoveryBlocked=false
local function api(action,payload)
 local f=SS:FindFirstChild("NexoraCenas") or SS:WaitForChild("NexoraCenas",60)
 if not f or not f:IsA("BindableFunction") then error("Atualize TokenServer V4.2.") end
 return f:Invoke(action,payload)
end
local function copy(t)
 if type(t)~="table" then return t end
 local r={};for k,v in pairs(t) do r[k]=copy(v) end;return r
end
local function bank(p)
 local k=tostring(p.UserId)
 if banks[k] then return banks[k] end
 if locks[k] then error("Pastas ainda carregando.") end
 locks[k]=true
 local ok,value=false,nil
 if store then
  for attempt=1,3 do
   ok,value=pcall(function() local opt=Instance.new("DataStoreGetOptions");opt.UseCache=false;return store:GetAsync("usuario_"..k,opt) end)
   if ok then break end;task.wait(attempt)
  end
 end
 locks[k]=nil
 if not ok then error("Não foi possível ler as cenas. Confira API Services; dados antigos preservados.") end
 local b=value==nil and {v=4,pastas={}} or value
 if type(b)~="table" or type(b.pastas)~="table" then error("Banco de cenas inválido; não será sobrescrito.") end
 banks[k]=b;return b
end
local function find(b,id)
 for _,f in ipairs(b.pastas) do if f.id==id then return f end end
 return nil
end
local function summaries(s)
 local items={}
 for _,t in ipairs(s and s.tokens or {}) do
  local name=t.nomeCena or (t.token and t.token.nome) or t.v or "Objeto"
  table.insert(items,{nome=name,tipo=t.pista and "Pistas" or (t.t=="obj" and "Modelo" or "Tokens")})
 end
 for _,item in ipairs(Rules.summaries(s and s.geometry or {})) do table.insert(items,item) end
 return items
end
local function view(p,b)
 local folders={}
 for _,f in ipairs(b.pastas) do table.insert(folders,{id=f.id,nome=f.nome,parent=f.parent,salva=f.cenaRev~=nil,itens=f.resumo or summaries(f.cena)}) end
 local mapas={}
 for _,m in ipairs(mapasDaSala()) do mapas[#mapas+1]={nome=m.nome,placeId=m.placeId,atual=m.atual==true,principal=m.placeId==NexoraConfig.MesaPlaceId} end
 local mapaNome="Mesa"
 for _,m in ipairs(mapas) do if m.atual then mapaNome=m.nome end end
 return {pastas=folders,atual=activeOwner==p.UserId and activeId or nil,carregando=sceneBusy,owner=p.UserId,mapas=mapas,mapaAtual=MAPA,mapaNome=mapaNome}
end
local function mirror(p,b)
 local name="UID_"..p.UserId
 local old=root:FindFirstChild(name)
 if old and old:GetAttribute("NexoraGerenciado")~=true then return end
 if old then old:Destroy() end
 local folder=ensure(root,name,"Folder");folder:SetAttribute("Dono",p.UserId);folder:SetAttribute("NexoraGerenciado",true)
 local made={}
 for _,f in ipairs(b.pastas) do local o=Instance.new("Folder");o.Name=f.nome;o:SetAttribute("CenaId",f.id);o:SetAttribute("Dono",p.UserId);made[f.id]=o end
 for _,f in ipairs(b.pastas) do
  local o=made[f.id];o.Parent=made[f.parent] or folder
  for i,item in ipairs(f.resumo or summaries(f.cena)) do local v=Instance.new("StringValue");v.Name=item.nome;v.Value=item.tipo;v:SetAttribute("Tipo",item.tipo);v.Parent=o end
 end
end
local function persist(p,b)
 local nextBank=copy(b);local changes={}
 local kept={}
 for _,f in ipairs(nextBank.pastas) do kept[f.id]=true end
 local oldBank=banks[tostring(p.UserId)]
 for _,f in ipairs(oldBank and oldBank.pastas or {}) do if not kept[f.id] then changes["cenas"..MAPA_NS..":cena_"..f.id]={deleted=true} end end
 for _,f in ipairs(nextBank.pastas) do
  if f.cena then
   local m=Blocks.prepare(NexoraContexto.room.id,f.cena)
   f.resumo=summaries(f.cena);f.cenaRev=m.revision;f.bytes=m.bytes
   changes["cenas"..MAPA_NS..":cena_"..f.id]=m;f.cena=nil
  end
 end
 changes["cenas"..MAPA_NS..":usuario_"..p.UserId]=Blocks.prepare(NexoraContexto.room.id,nextBank)
 NexoraContexto.commitMany(changes)
 banks[tostring(p.UserId)]=nextBank;mirror(p,nextBank)
 return nextBank
end

local EXCLUDE={Mapas=true,OrdemPecas=true,["3DModelos"]=true,Pistas=true,NexoraColisoes=true,NexoraVisualTokens=true,Camera=true,Terrain=true}
local function roots()
 local entries={}
 for _,o in ipairs(workspace:GetChildren()) do
  local character=Players:GetPlayerFromCharacter(o)
  if not Base.contains(o) and not EXCLUDE[o.Name] and o:GetAttribute("NexoraGerenciado")~=true and not o:IsA("Camera") and not o:IsA("Terrain") and not character then table.insert(entries,o) end
 end
 return entries
end
local function capture()
 Base.refresh()
 local state=api("estado");if not state.pronto then error("TokenServer ainda está carregando.") end;if state.carregando then error("Uma cena está carregando.") end
 local snap=api("snapshot");if not snap.ok then error("Falha ao ler tokens.") end
 local sources={};local seen={};local sourceNames={}
 for _,item in ipairs(snap.itens) do
  if item.t=="obj" then
   local kind=item.pista and "Pistas" or "3DModelos";local key=kind..":"..item.v
   if not seen[key] then
    local lib=workspace:FindFirstChild(kind);local source=lib and lib:FindFirstChild(item.v)
   if source then sourceNames[key]=source:GetAttribute("NomeCenaOriginal") or source.Name end
    if not source then error("Fonte do modelo/pista ausente: "..tostring(item.v)) end
    local display=source:GetAttribute("NomeCenaOriginal") or source.Name
    sources[#sources+1]={key=key,kind=kind,name=display,nodes=Rules.capture({source})};seen[key]=true
   end
   item.nomeCena=sourceNames[key]
  end
 end
 return {v=42,tokens=snap.itens,geometry=Rules.capture(roots()),sources=sources}
end
local function loadScene(p,f)
 Base.refresh()
 if not api("estado").pronto then error("TokenServer ainda está carregando.") end
 if sceneBusy then error("Uma troca de cena já está em andamento.") end
 if not f.cena then
  if not f.cenaRev then error("Esta pasta ainda nao tem cena salva. Use Salvar primeiro.") end
  f=copy(f);f.cena=store:GetAsync("cena_"..f.id)
  if not f.cena then error("Revisao ausente. Cena atual preservada.") end
 end
 sceneBusy=true;rem:SetAttribute("CenaCarregando",true)
 local frozen=Base.freezePlayers()
 local stage={};local sources={};local old=roots();local oldTokens={};local oldFlags={};local changed=false
 for _,o in ipairs(old) do local all={o};for _,d in ipairs(o:GetDescendants()) do all[#all+1]=d end;for _,d in ipairs(all) do if d:IsA("BasePart") then oldFlags[d]={d.CanCollide,d.CanTouch} end end end
 local function cleanup() for _,o in ipairs(stage) do if o.Parent==nil then o:Destroy() end end;for _,s in ipairs(sources) do if s.obj.Parent==nil then s.obj:Destroy() end end end
 local ok,err=pcall(function()
  -- Prepara malhas antes de tocar a atual: asset negado não apaga o mapa.
  oldTokens=api("snapshot").itens
  stage=Rules.build(f.cena.geometry or {})
  local replacements={}
  for _,s in ipairs(f.cena.sources or {}) do
   local rebuilt=Rules.build(s.nodes);if #rebuilt~=1 then error("Fonte de cena inválida") end
   local o=rebuilt[1];o.Name="__Cena_"..Http:GenerateGUID(false);o:SetAttribute("CatalogoOculto",true);o:SetAttribute("NexoraCenaFonte",true);o:SetAttribute("NomeCenaOriginal",s.name)
   sources[#sources+1]={obj=o,kind=s.kind};replacements[s.key]=o.Name
  end
  local tokens=copy(f.cena.tokens or {})
  for _,t in ipairs(tokens) do if t.t=="obj" then t.v=replacements[(t.pista and "Pistas" or "3DModelos")..":"..t.v] or t.v end end
  changed=true
  for _,s in ipairs(sources) do s.obj.Parent=ensure(workspace,s.kind,"Folder") end
  for _,o in ipairs(old) do o.Parent=nil end
  notice:FireAllClients({tipo="inicio",nome=f.nome})
  local restored,why=api("carregar",tokens)
  if not restored then error(why or "Falha ao carregar tokens") end
  for i,o in ipairs(stage) do
   o:SetAttribute("NexoraCenaId",f.id);o.Parent=workspace
   notice:FireAllClients({tipo="progresso",atual=i,total=#stage,nome=f.nome})
   task.wait(.12)
  end
  NexoraContexto.write("mesa"..MAPA_NS,"ativa",{id=f.id,owner=p.UserId,nome=f.nome,cena=f.cena})
  for _,o in ipairs(old) do o:Destroy() end
  local keep={};for _,source in ipairs(sources) do keep[source.obj]=true end
  for _,kind in ipairs({"3DModelos","Pistas"}) do
   local lib=workspace:FindFirstChild(kind)
   if lib then for _,o in ipairs(lib:GetChildren()) do if o:GetAttribute("NexoraCenaFonte")==true and not keep[o] then o:Destroy() end end end
  end
  activeId=f.id;activeOwner=p.UserId;recoveryBlocked=false
 end)
 if not ok then
  for _,o in ipairs(stage) do pcall(function() o:Destroy() end) end
  for _,s in ipairs(sources) do pcall(function() s.obj:Destroy() end) end
  for _,o in ipairs(old) do if not o.Parent then o.Parent=workspace end end
  for part,flags in pairs(oldFlags) do pcall(function() part.CanCollide=flags[1];part.CanTouch=flags[2] end) end
  if changed then pcall(function() api("restaurar",oldTokens) end) end
  cleanup()
 end
 Base.releasePlayers(frozen)
 sceneBusy=false;rem:SetAttribute("CenaCarregando",false)
 if ok then pcall(function() api("commit") end) end
 notice:FireAllClients({tipo="fim",ok=ok,erro=not ok and tostring(err) or nil,nome=f.nome})
 if not ok then error(err) end
end
get.OnServerInvoke=function(p)
 if not NexoraContexto.authorize(p) then return {erro="Sala nao autorizada."} end
 if p:GetAttribute("NexoraPapel")~="Mestre" then return {erro="Apenas o Mestre pode gerenciar a cena compartilhada."} end
 if last[p] and os.clock()-last[p]<.3 then return {erro="Aguarde um instante."} end;last[p]=os.clock()
 local ok,result=pcall(function() local b=bank(p);mirror(p,b);return view(p,b) end)
 return ok and result or {erro=tostring(result)}
end
ctl.OnServerInvoke=function(p,action,arg)
 if not NexoraContexto.authorize(p) then return {erro="Sala nao autorizada."} end
 if p:GetAttribute("NexoraPapel")~="Mestre" then return {erro="Apenas o Mestre pode gerenciar a cena compartilhada."} end
 if not recoveryReady then return {erro="Mesa ainda restaurando. Aguarde."} end
 if type(action)~="string" or type(arg)~="table" then return {erro="Pedido inválido."} end
 local key=tostring(p.UserId)
 if locks[key] then return {erro="Uma operação já está em andamento."} end
 local ok,b=pcall(function() return bank(p) end);if not ok then return {erro=tostring(b)} end
 locks[key]=true
 local success,result=pcall(function()
  if sceneBusy then error("Aguarde o carregamento terminar.") end
  if action=="criar" then
   local name=type(arg.nome)=="string" and arg.nome:match("^%s*(.-)%s*$") or ""
   if name=="" or #name>60 then error("Nome deve ter de 1 a 60 bytes.") end
   if #b.pastas>=NexoraConfig.MaxFolders then error("Limite de 60 pastas por usuário.") end
   if arg.parent and not find(b,arg.parent) then error("Pasta pai inválida.") end
   for _,f in ipairs(b.pastas) do if f.parent==arg.parent and f.nome==name then error("Já existe uma pasta com esse nome neste nível.") end end
   local nextBank=copy(b);local id=Http:GenerateGUID(false)
   table.insert(nextBank.pastas,{id=id,nome=name,parent=arg.parent});nextBank=persist(p,nextBank)
   local d=view(p,nextBank);d.criado=id;return d
  elseif action=="excluir" then
   if not find(b,arg.id) then error("Pasta inválida ou de outro usuário.") end
   local removed={[arg.id]=true};local changed=true
   while changed do changed=false;for _,f in ipairs(b.pastas) do if f.parent and removed[f.parent] and not removed[f.id] then removed[f.id]=true;changed=true end end end
   local nextBank=copy(b);local keep={};for _,f in ipairs(nextBank.pastas) do if not removed[f.id] then keep[#keep+1]=f end end;nextBank.pastas=keep;nextBank=persist(p,nextBank)
   if activeOwner==p.UserId and removed[activeId] then activeId=nil end
   return view(p,nextBank)
  elseif action=="salvar" then
   if not find(b,arg.id) then error("Crie ou selecione uma pasta para salvar a cena.") end
   sceneBusy=true;rem:SetAttribute("CenaCarregando",true)
   local captured,snapshot=pcall(capture);sceneBusy=false;rem:SetAttribute("CenaCarregando",false)
   if not captured then warn("[Nexora Map] Salvar: "..tostring(snapshot));error(snapshot) end
   local nextBank=copy(b);find(nextBank,arg.id).cena=snapshot;nextBank=persist(p,nextBank)
   activeOwner=p.UserId;activeId=arg.id
   NexoraContexto.write("mesa"..MAPA_NS,"ativa",{id=arg.id,owner=p.UserId,nome=find(nextBank,arg.id).nome,cena=snapshot})
   return view(p,nextBank)
  elseif action=="carregar" then
   local f=find(b,arg.id);if not f then error("Pasta inválida ou de outro usuário.") end
   loadScene(p,f);return view(p,b)
  elseif action=="apagarCena" then
   Base.refresh();sceneBusy=true
   local done,why=pcall(function()
    for _,o in ipairs(roots()) do o:Destroy() end
    api("limpar")
    -- place limpa: fontes de cena antigas, colisoes auxiliares e restos visuais
    for _,kind in ipairs({"3DModelos","Pistas"}) do
     local lib=workspace:FindFirstChild(kind)
     if lib then for _,o in ipairs(lib:GetChildren()) do if o:GetAttribute("NexoraCenaFonte")==true then o:Destroy() end end end
    end
    local col=workspace:FindFirstChild("NexoraColisoes")
    if col then for _,o in ipairs(col:GetChildren()) do o:Destroy() end end
    local vis=workspace:FindFirstChild("NexoraVisualTokens")
    if vis then for _,o in ipairs(vis:GetChildren()) do if o:GetAttribute("NexoraLocal")~=true then o:Destroy() end end end
   end)
   sceneBusy=false;if not done then error(why) end
   activeId=nil;activeOwner=nil;NexoraContexto.write("mesa"..MAPA_NS,"ativa",{vazia=true});return view(p,b)
  elseif action=="adicionarMapa" then
   local novo=tonumber(arg.placeId)
   if not novo or novo<=0 or novo~=math.floor(novo) then error("Informe o ID da place (somente numeros).") end
   if novo==NexoraConfig.LobbyPlaceId then error("O Lobby nao pode ser mapa.") end
   local listaAtual=placesRegistradas()
   local existe=false
   for _,v in ipairs(listaAtual) do if tonumber(v)==novo then existe=true end end
   if not existe and #listaAtual<30 then
    pcall(function() MapStore:UpdateAsync("places",function(old)
     local l=type(old)=="table" and old or {}
     for _,v in ipairs(l) do if tonumber(v)==novo then return l end end
     l[#l+1]=novo;return l
    end) end)
   end
   mapasCache=nil
   return view(p,b)
  elseif action=="irMapa" then
   -- Leva a sala inteira (limite de 12) para outro mapa configurado.
   local dest=type(arg.placeId)=="number" and arg.placeId or tonumber(arg.placeId)
   local info=nil
   for _,m in ipairs(mapasDaSala()) do if m.placeId==dest then info=m end end
   if not info then error("Mapa indisponivel. So aparecem places chamadas Mesa, Mesa 2, Mesa 3...") end
   if dest==MAPA then error("A mesa ja esta neste mapa.") end
   if sceneBusy then error("Aguarde o carregamento terminar.") end
   if not recoveryReady then error("Mesa ainda restaurando. Aguarde.") end
   -- 1) guarda a cena atual deste mapa antes de sair
   local snap=capture()
   NexoraContexto.write("mesa"..MAPA_NS,"ativa",{id=activeId,owner=activeOwner,nome="Mesa atual",cena=snap})
   -- 2) jogadores presentes e autorizados
   local grupo={}
   for _,pl in ipairs(Players:GetPlayers()) do if NexoraContexto.authorize(pl) then grupo[#grupo+1]=pl end end
   if #grupo==0 then error("Nenhum jogador na sala.") end
   if #grupo>NexoraConfig.MaxPlayers then error("Limite de "..tostring(NexoraConfig.MaxPlayers).." jogadores por sala.") end
   -- 3) servidor reservado no destino
   local code
   if dest==NexoraConfig.MesaPlaceId then
    local r=Salas.get(NexoraContexto.room.id);code=r.reservedAccessCode
   else
    local okc,ac=pcall(function() return TP:ReserveServerAsync(dest) end)
    if not okc or type(ac)~="string" or #ac==0 then error("Nao foi possivel reservar o servidor do mapa. Confira se a place existe na mesma experiencia.") end
    code=ac
   end
   -- 4) ticket unico de transferencia para o grupo
   local uids={};for _,pl in ipairs(grupo) do uids[#uids+1]=pl.UserId end
   local token=Sessao.transfer(NexoraContexto.room.id,uids,dest)
   -- 5) congela a sessao local: sem heartbeat, sem kick, sem liberar vagas
   NexoraContexto.beginTransfer()
   local ok,res=pcall(function()
    return Teleporte.grupo(grupo,dest,code,{sala=NexoraContexto.room.id,ticket=token,mapa=dest})
   end)
   if not ok then
    pcall(Sessao.cancelTransfer,NexoraContexto.room.id,uids,NexoraContexto.job)
    NexoraContexto.cancelTransfer()
    error(tostring(res))
   end
   -- 6) libera o lease para a proxima instancia assumir a sala
   task.delay(1.5,function() pcall(NexoraContexto.finishTransfer) end)
   if res.falhas and #res.falhas>0 then
    -- quem nao conseguiu viajar sai limpo, com a vaga liberada
    task.delay(3,function()
     for _,pl in ipairs(grupo) do
      if pl.Parent then
       pcall(Sessao.release,NexoraContexto.room.id,pl.UserId,token)
       pcall(function() pl:Kick("Nao foi possivel acompanhar o grupo. Volte pelo lobby e entre novamente.") end)
      end
     end
    end)
   end
   return {transferindo=true,destino=dest,nome=info.nome,enviados=res.enviados or #grupo,mapas=view(p,b).mapas}
  end
  error("Ação inválida.")
 end)
 locks[key]=nil
 return success and result or {erro=tostring(result)}
end
Players.PlayerRemoving:Connect(function(p) last[p]=nil end)
print("[Nexora] MapServer V1.2 Oficial 5.2.1: cenas por usuario e por mapa, e secao de mapas (places Mesa).")

-- Recuperacao da ultima cena confirmada, mesmo se o Mestre estiver offline.
local liveBusy=false
local function saveLive()
 if liveBusy or sceneBusy or not recoveryReady or recoveryBlocked or not NexoraContexto.valid then return end
 liveBusy=true
 local ok,err=pcall(function()
  local snapshot=capture()
  NexoraContexto.write("mesa"..MAPA_NS,"ativa",{id=activeId,owner=activeOwner,nome="Mesa atual",cena=snapshot})
 end)
 liveBusy=false
 if not ok then warn("[Nexora Map] Autosave falhou; revisao anterior mantida: "..tostring(err)) end
end
local recoveryOk,recoveryError=pcall(function()
 local live=NexoraContexto.read("mesa"..MAPA_NS,"ativa")
 if live and not live.vazia and live.cena then
  local start=os.clock()
  while not api("estado").pronto and os.clock()-start<120 do task.wait(.2) end
  loadScene({UserId=NexoraContexto.room.dono},{id=live.id,nome=live.nome or "Mesa atual",cena=live.cena})
 end
end)
if not recoveryOk then
 recoveryBlocked=true;warn("[Nexora Map] Restauracao falhou; autosave bloqueado: "..tostring(recoveryError))
 notice:FireAllClients({tipo="fim",ok=false,erro="Falha ao restaurar mesa. Dados preservados; tente Carregar no Map."})
end
recoveryReady=true;rem:SetAttribute("CenaCarregando",false)
 task.spawn(function() while NexoraContexto.valid do task.wait(NexoraConfig.AutoSaveSeconds);saveLive() end end)
game:BindToClose(saveLive)
