-- Contexto validado antes de inicializar qualquer estado da mesa.
local NexoraContexto=require(script.Parent:WaitForChild("SalaContexto"))
local NexoraConfig=require(script.Parent:WaitForChild("NexoraConfig"))
if not NexoraConfig.ehPlaceMesa(game.PlaceId) then return end
NexoraContexto.wait()
-- Nexora V1.1 Oficial 5.1.0 - pacote completo
-- Ficha Universal ainda e um sistema placeholder (ficha generica vem depois):
-- nenhuma ficha de Ordem Paranormal e criada neste sistema.
if NexoraContexto.room.sistema~="ordem_paranormal_1" then
 print("[Nexora] FichaServer: sistema "..tostring(NexoraContexto.room.sistema).." (placeholder, sem ficha ativa).")
 return
end
--[[
TIPO: Script
ONDE: ServerScriptService
NOME: FichaServer
Ficha, elemento, Intencao e permissoes de edicao do Mestre.
Substitua o conteudo inteiro; nao mantenha copias de versoes anteriores.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local modRegras=ReplicatedStorage:WaitForChild("FichaRegras",10)
if not modRegras or not modRegras:IsA("ModuleScript") then
 warn("[Nexora] Instale FICHA_REGRAS.lua como ModuleScript FichaRegras em ReplicatedStorage.")
 return
end
local okRegras,Regras=pcall(require,modRegras)
if not okRegras or type(Regras)~="table" or type(Regras.turnoSnapshot)~="function" then
 warn("[Nexora] FichaRegras incorreto/desatualizado: atualize com o arquivo V4.2. "..tostring(Regras))
 return
end
local function ehInimigo(alvo)
 return type(alvo)=="table" and rawget(alvo,"inimigo")==true
end

local CLASSES = { Ocultista = true, Combatente = true, Especialista = true }
local ELEMENTOS = { Morte = true, Sangue = true, Conhecimento = true, Energia = true }

--==============================================================
-- REMOTES
--==============================================================
local pasta = ReplicatedStorage:FindFirstChild("OrdemRemotes")
if not pasta then
	pasta = Instance.new("Folder")
	pasta.Name = "OrdemRemotes"
	pasta.Parent = ReplicatedStorage
end

-- cria o remote certo; se existir outro de tipo diferente, troca
local function garantir(nome, classe)
	local r = pasta:FindFirstChild(nome)
	if r and r.ClassName ~= classe then
		warn("[OrdemP] " .. nome .. " estava como " .. r.ClassName .. " e virou " .. classe)
		r:Destroy()
		r = nil
	end
	if not r then
		r = Instance.new(classe)
		r.Name = nome
		r.Parent = pasta
	end
	return r
end

garantir("MudarClima", "RemoteEvent")        -- usado pelo CLIMA_GUI
local testePericia = garantir("TestePericia", "RemoteFunction")
local pedirFicha = garantir("PedirFicha", "RemoteFunction")
local mudarFicha = garantir("MudarFicha", "RemoteEvent")
local fichaAtualizada = garantir("FichaAtualizada", "RemoteEvent")
local eventoIntencao = garantir("Intencao", "RemoteEvent")
local eventoAviso = garantir("AvisoIntencao", "RemoteEvent")
local turnoDados=garantir("TurnoDados","RemoteFunction")
local turnoControl=garantir("TurnoControl","RemoteFunction")
local turnoAtualizado=garantir("TurnoAtualizado","RemoteEvent")
local combateControl=garantir("CombateControl","RemoteFunction")
local rolarCombate=garantir("RolarCombate","RemoteFunction")

--==============================================================
-- SALVAMENTO (DataStore, opcional)
--==============================================================
local DataStoreService = game:GetService("DataStoreService")
local store = nil
do
	local ok, s = pcall(function()
		return NexoraContexto.store("fichas")
	end)
	if ok and s then
		store = s
	else
		warn("[OrdemP] DataStore indisponivel: a ficha vale so nesta sessao")
	end
end

-- Leituras sem cache evitam restaurar a ficha anterior logo apos um Stop/Play.
local function lerPersistido(key)
 local options
 pcall(function() options=Instance.new("DataStoreGetOptions");options.UseCache=false end)
 local ok,value=false,nil
 for attempt=1,3 do
  ok,value=pcall(function() return store:GetAsync(key,options) end)
  if ok then return true,value end
  if attempt<3 then task.wait(attempt) end
 end
 return false,value
end

-- Snapshots independentes e gravacoes serializadas por chave.
local gravacoes={}
local estadoGravacao={}
local revisoes={}
local encerrando=false
local prazoFechar=nil
local function copiarDados(v)
 if type(v)~="table" then return v end
 local r={};for k,x in pairs(v) do r[k]=copiarDados(x) end;return r
end
local function iniciarGravacao(key,q)
 if q.trabalhando or not q.pendente or not store then return end
 q.trabalhando=true
 task.spawn(function()
  while q.pendente do
   local job=q.pendente;q.pendente=nil
   local ok,err=false,nil
   for attempt=1,4 do
    if prazoFechar and os.clock()>=prazoFechar then err="Prazo de encerramento atingido";break end
    ok,err=pcall(function()
     if type(store.UpdateAsync)=="function" then
      store:UpdateAsync(key,function() return job.dados end)
     else store:SetAsync(key,job.dados) end
    end)
    if ok then break end
    if attempt<4 then task.wait(math.min(4,2^(attempt-1))) end
   end
   if not ok then
    if not q.pendente then q.pendente=job end
    estadoGravacao[key]={estado="erro",erro=tostring(err),revisao=job.revisao}
    warn("[Nexora] Falha ao salvar "..key.."; snapshot preservado para nova tentativa: "..tostring(err))
    q.trabalhando=false;return
   end
   estadoGravacao[key]={estado="salvo",revisao=job.revisao}
  end
  q.trabalhando=false
  if not q.pendente then gravacoes[key]=nil end
 end)
end
local function gravar(key,dados)
 if not store then return nil end
 revisoes[key]=(revisoes[key] or 0)+1
 local rev=revisoes[key]
 local q=gravacoes[key] or {};gravacoes[key]=q
 q.pendente={dados=copiarDados(dados),revisao=rev}
 estadoGravacao[key]={estado="salvando",revisao=rev}
 iniciarGravacao(key,q)
 return rev
end
local function esperarGravacao(key,rev,timeout)
 if not rev then return false,"DataStore indisponivel. Publique a experiencia e confira API Services." end
 local untilTime=os.clock()+(timeout or 18)
 repeat
  local state=estadoGravacao[key]
  if state and state.estado=="salvo" and state.revisao>=rev and not gravacoes[key] then return true end
  if state and state.estado=="erro" then return false,"Nao salvo na nuvem. Confira API Services/permissoes; tente novamente." end
  task.wait(.1)
 until os.clock()>=untilTime
 return false,"Salvamento ainda pendente; nao encerre o Play."
end

local function chave(p)
	return "ficha_" .. tostring(p.UserId)
end

local function dadosParaSalvar(f)
 local perfis=Regras.copiar(f.perfis or {normal=Regras.perfil(f),transformada=Regras.perfil(f)})
 perfis[f.intencao and "transformada" or "normal"]=Regras.perfil(f)
 return {
		nome = f.nome,
		origem = f.origem,
		classe = f.classe,
		nex = f.nex,
		nivel = f.nivel,
		elemento = f.elemento,
		intencao = f.intencao, efeito=f.efeito,perfis=perfis,barras=f.barras,habilidades=f.habilidades,
		pericias = f.pericias,
  atributos=f.atributos,treinamento=f.treinamento,defesa=f.defesa,esquiva=f.esquiva,resistencias=f.resistencias,deslocamento=f.deslocamento,rolagens=f.rolagens,
		itens = f.itens, foto=f.foto,combate=f.combate,
		rituais = f.rituais,
		atk = f.atk,
		dano = f.dano,
		inic = f.inic,
	}
end

local carregandoFichas={}
local erroLeituraFichas={}
local inimigos={}
local bancosInimigos={}
local salvarInimigos=function() end
local enviarInimigo=function() end
local function salvarFicha(p, f)
	if ehInimigo(p) then return salvarInimigos(p.dono) end
 if not store or not f or carregandoFichas[p] or erroLeituraFichas[p] then return end
 return gravar(chave(p),dadosParaSalvar(f))
end

local function carregarFicha(p)
	if not store then return nil end
	local ok, valor = lerPersistido(chave(p))
	if not ok then
  erroLeituraFichas[p]=true
  warn("[Nexora] Falha ao ler ficha; salvamento bloqueado para preservar os dados antigos: "..tostring(valor))
  return nil
 end
 if type(valor)=="table" then return valor end
 return nil
end

--==============================================================
-- FICHAS
--==============================================================
local fichas = {}
local observando = {}
local caracteresLigados={}
local listar = garantir("ListarFichas", "RemoteFunction")
local function mestre(p) return p:GetAttribute("NexoraPapel")=="Mestre" end
-- Todos os clientes veem somente nome, iniciativa e turno; nenhuma ficha privada.
local estadoTurnos={combates={},ativo=nil}
local numeroCombate=0
local turnosAlterados=false
local turnosCarregando=true
local erroLeituraTurnos=false
local hs25=game:GetService("HttpService")
-- Combates persistem no mesmo DataStore sem misturar dados privados das fichas.
local carregamentoTurnos=function()
if store then
 local ok,d=lerPersistido("combates_v25")
 if not ok then erroLeituraTurnos=true;warn("[Nexora] Leitura de combates falhou; salvamento bloqueado: "..tostring(d)) end
 if ok and not turnosAlterados and type(d)=="table" and type(d.combates)=="table" then
  numeroCombate=Regras.inteiro(d.numero,0,1000000,0)
  local used={}
  for _,c in ipairs(d.combates) do
   if #estadoTurnos.combates>=30 then break end
   if type(c)=="table" and type(c.id)=="string" and #c.id<=80 and c.id:sub(1,4)=="CMB_" and not used[c.id] then
    used[c.id]=true
    local clean=Regras.turnoNovo(Regras.limpo(c.nome,40) or "Combate",c.id)
    local refs={}
    for _,m in ipairs(type(c.membros)=="table" and c.membros or {}) do
     if #clean.membros>=400 then break end
     if type(m)=="table" and type(m.ref)=="string" and #m.ref<=80 and not refs[m.ref] then
      local nome=Regras.limpo(m.nome,40)
      if nome then refs[m.ref]=true;table.insert(clean.membros,{ref=m.ref,nome=nome,inic=Regras.inteiro(m.inic,-9999,9999,0),tipo=m.tipo=="inimigo" and "inimigo" or "player"}) end
     end
    end
    clean.atual=Regras.inteiro(c.atual,1,math.max(1,#clean.membros),1);clean.iniciado=c.iniciado==true
    table.insert(estadoTurnos.combates,clean)
   end
  end
  numeroCombate=math.max(numeroCombate,#estadoTurnos.combates)
  estadoTurnos.ativo=Regras.turnoAchar(estadoTurnos.combates,d.ativo) and d.ativo or (estadoTurnos.combates[1] and estadoTurnos.combates[1].id)
 end
end
end

local function salvarTurnos()
 if not store or turnosCarregando or erroLeituraTurnos then return end
 local data=Regras.turnoSnapshot(estadoTurnos);data.numero=numeroCombate
 for i,c in ipairs(estadoTurnos.combates) do data.combates[i].iniciado=c.iniciado==true end
 gravar("combates_v25",data)
end
local saveTurnosPendente=false
local versaoTurnos=0
local function agendarTurnos()
 if not store or saveTurnosPendente then return end
 saveTurnosPendente=true
 task.delay(1.5,function()
  local v=versaoTurnos
  salvarTurnos();saveTurnosPendente=false
  if v~=versaoTurnos then agendarTurnos() end
 end)
end
local function divulgarTurnos()
 turnosAlterados=true
 turnoAtualizado:FireAllClients(Regras.turnoSnapshot(estadoTurnos))
 versaoTurnos=versaoTurnos+1;agendarTurnos()
end
game:BindToClose(salvarTurnos)
local function combateAtivo()
 return Regras.turnoAchar(estadoTurnos.combates,estadoTurnos.ativo)
end
local function criarCombate(nome)
 if #estadoTurnos.combates>=30 then return nil end
 numeroCombate=numeroCombate+1
 local c=Regras.turnoNovo(nome or ("Combate "..tostring(numeroCombate)),"CMB_"..hs25:GenerateGUID(false))
 table.insert(estadoTurnos.combates,c);estadoTurnos.ativo=c.id;return c
end
local function registrarIniciativa(alvo,f,res)
 if turnosCarregando then return end
 local c=combateAtivo()
 if not c then c=criarCombate() end
 if not c then return end
 if #c.membros>=400 then
  local existente=false;for _,m in ipairs(c.membros) do if m.ref==tostring(alvo.UserId) then existente=true end end
  if not existente then return end
 end
 Regras.turnoEntrar(c,{ref=tostring(alvo.UserId),nome=f.nome,inic=res.total,tipo=ehInimigo(alvo) and "inimigo" or "player"})
 divulgarTurnos()
end
turnoDados.OnServerInvoke=function(p)
 if not NexoraContexto.authorize(p) then return {erro="Sala nao autorizada."} end
 if not p:GetAttribute("NexoraPapel") then return {erro="Escolha seu papel."} end
 return Regras.turnoSnapshot(estadoTurnos)
end
turnoControl.OnServerInvoke=function(p,acao,data)
 if not NexoraContexto.authorize(p) then return {erro="Sala nao autorizada."} end
 if not mestre(p) then return {erro="Somente o Mestre controla turnos."} end
 if turnosCarregando then return {erro="Combates ainda carregando. Tente novamente."} end
 if type(data)~="table" then data={} end
 local c=combateAtivo()
 if acao=="criar" then
  local nome=Regras.limpo(data.nome,40)
  if not criarCombate(nome) then return {erro="Limite de 30 combates."} end
 elseif acao=="selecionar" then
  if not Regras.turnoAchar(estadoTurnos.combates,data.id) then return {erro="Combate inexistente."} end
  estadoTurnos.ativo=data.id
 elseif acao=="apagar" then
  if not Regras.turnoAchar(estadoTurnos.combates,data.id) then return {erro="Combate inexistente."} end
  for i,v in ipairs(estadoTurnos.combates) do if v.id==data.id then table.remove(estadoTurnos.combates,i);break end end
  if estadoTurnos.ativo==data.id then estadoTurnos.ativo=estadoTurnos.combates[1] and estadoTurnos.combates[1].id or nil end
 elseif acao=="avancar" or acao=="retornar" then
  if not c then return {erro="Nenhum combate ativo."} end
  if acao=="avancar" then Regras.turnoAvancar(c) else Regras.turnoVoltar(c) end
 elseif acao=="retirar" then
  if not c or not Regras.turnoRetirar(c,data.ref) then return {erro="Selecione uma ficha do combate."} end
 else return {erro="Acao invalida."} end
 divulgarTurnos();return Regras.turnoSnapshot(estadoTurnos)
end

local function resolverAlvo(autor,id)
 if type(id)=="string" and id:sub(1,4)=="INI_" then
  local e=inimigos[id]
  if e and mestre(autor) and e.dono==autor.UserId then return e end
  return nil
 end
 return Players:GetPlayerByUserId(tonumber(id) or 0)
end

local function novaFicha()
	return {
		nome = "Sem nome",
		origem = "Sem origem",
		classe = "Nenhuma",
		nex = 5,
		nivel = 1,
		elemento = "",
		intencao = false, efeito=true,barras=Regras.sanearBarras(nil),habilidades={},
		pericias = {},
  atributos=Regras.novosAtributos(),treinamento={},defesa={0,0,0},esquiva={0,0,0},resistencias="",deslocamento="",rolagens={},
		itens = {}, foto="",combate={},
		rituais = {},
		atk = 0,
		dano = "",
		inic = 0,
	}
end

local function limitar(v, minimo, maximo, padrao)
	v = tonumber(v)
	if not v or v~=v or math.abs(v)==math.huge then return padrao end
	v = math.floor(v + 0.5)
	if v < minimo then v = minimo end
	if v > maximo then v = maximo end
	return v
end

local function limparTexto(v, limite)
	if type(v) ~= "string" then return nil end
	v = string.gsub(v, "[%z\1-\31]", "")
	v = string.sub(v, 1, limite or 24)
	v = string.gsub(v, "^%s*(.-)%s*$", "%1")
	if v == "" then return nil end
	return v
end

local sanearPericias=Regras.sanearPericias

local function sanearItens(t)
	local out = {}
	if type(t) ~= "table" then return out end
	for _, it in ipairs(t) do
		if type(it) == "table" then
			local n = limparTexto(it.n, 24)
			local q = limitar(it.q, 0, 999, 1)
			if n and q > 0 and #out < 40 then
				table.insert(out, { n = n, q = q })
			end
		end
	end
	return out
end

local function sanearRituais(t)
	if type(Regras.sanearRituais)=="function" then return Regras.sanearRituais(t) end
	local out = {}
	if type(t) ~= "table" then return out end
	for _, it in ipairs(t) do
		if type(it) == "table" then
			local n = limparTexto(it.n, 24)
			local c = limitar(it.c, 1, 4, 1)
			if n and #out < 40 then
				table.insert(out, { n = n, c = c })
			end
		end
	end
	return out
end

local function dadosCliente(alvo)
 local f=fichas[alvo];if not f then return nil end
 local d=copiarDados(f);d.perfis=nil;d._perfil=f.intencao and "transformada" or "normal";d._carregando=carregandoFichas[alvo]==true;d._erroLeitura=erroLeituraFichas[alvo]==true
 local k=ehInimigo(alvo) and ("inimigos_"..tostring(alvo.dono)) or chave(alvo)
 d._salvamento=estadoGravacao[k] and estadoGravacao[k].estado or (store and "sincronizado" or "semDataStore")
 return d
end

local function enviarPara(destino)
 if ehInimigo(destino) then enviarInimigo(destino);return end
	if destino and destino.Parent then
		if not fichas[destino] then return end
  fichaAtualizada:FireClient(destino, dadosCliente(destino), destino.UserId)
  for p,alvo in pairs(observando) do
   if alvo==destino and p.Parent and mestre(p) then fichaAtualizada:FireClient(p,dadosCliente(destino),destino.UserId) end
  end
	end
end

local saveAgendado={}
local function agendarSalvar(p)
 if saveAgendado[p] then return end
 saveAgendado[p]=true
 task.delay(1.5,function()
  saveAgendado[p]=nil
  if fichas[p] then salvarFicha(p,fichas[p]) end
 end)
end

local function aplicarMudanca(p, campo, valor)
	if not fichas[p] then fichas[p] = novaFicha() end
	local f = fichas[p]

	if campo == "nome" then
		local t = limparTexto(valor, 24)
		if not t then return false end
		f.nome = t
	elseif campo == "origem" then
		local t = limparTexto(valor, 24)
		if not t then return false end
		f.origem = t
	elseif campo == "classe" then
		if not CLASSES[valor] then return false end
		f.classe = valor
	elseif campo == "elemento" then
  if valor~="" and not require(script.Parent.SistemasRegistro).element(NexoraContexto.room.sistema,valor) then return false end
		if valor~="" and not ELEMENTOS[valor] then return false end
		f.elemento = valor
	elseif campo == "nex" then
		f.nex = limitar(valor, 1, 99, f.nex)
	elseif campo == "nivel" then
		f.nivel = limitar(valor, 1, 20, f.nivel)
	elseif campo == "pericias" then
		f.pericias = sanearPericias(valor)
	elseif campo=="efeito" then
  f.efeito=valor==true
 elseif campo=="barras" then
  f.barras=Regras.sanearBarras(valor)
 elseif campo=="habilidades" then
  -- Criacao/edicao de habilidades usa CombateControl com IDs do servidor.
  return false
 elseif campo=="atributos" then
  f.atributos=Regras.sanearAtributos(valor)
 elseif campo=="treinamento" then
  f.treinamento=Regras.sanearTreinamento(valor,f.pericias)
 elseif campo=="defesa" or campo=="esquiva" then
  f[campo]=Regras.sanearTripla(valor)
 elseif campo=="resistencias" or campo=="deslocamento" then
  if type(valor)~="string" then return false end
  f[campo]=valor:gsub("[%z\1-\31]",""):sub(1,campo=="resistencias" and 300 or 80)
 elseif campo=="foto" then
  if type(valor)~="string" then return false end
  f.foto=Regras.foto(valor)
 elseif campo=="combate" then
  f.combate=Regras.sanearCombate(valor)
 elseif campo == "itens" then
		f.itens = sanearItens(valor)
	elseif campo == "rituais" then
		f.rituais = sanearRituais(valor)
	elseif campo == "atk" then
		f.atk = limitar(valor, -50, 99, f.atk or 0)
	elseif campo == "inic" then
		f.inic = limitar(valor, -50, 99, f.inic or 0)
	elseif campo == "dano" then
		local t = tostring(valor or "")
		if #t > 20 or string.find(t, "[^%dd%+%-%s]") then return false end
		f.dano = string.gsub(t, "^%s*(.-)%s*$", "%1")
	else
		return false
	end
	return true
end

-- Inimigos: fichas privadas do Mestre, persistidas por UserId.
do
 local get=garantir("InimigosDados","RemoteFunction")
 local ctl=garantir("InimigosControl","RemoteFunction")
 local hs=game:GetService("HttpService")
 local function texto(v,max)
  if type(v)~="string" then return nil end
  v=v:gsub("[%z\1-\31]",""):match("^%s*(.-)%s*$")
  if v=="" or #v>max then return nil end
  return v
 end
 local function target(id,dono,f)
  local e={inimigo=true,UserId=id,dono=dono,Parent=true,Name=f.nome}
  function e:GetAttribute(k) if k=="NexoraPapel" then return "Player" end end
  inimigos[id]=e;fichas[e]=f
  return e
 end
 local function banco(p)
  local key=tostring(p.UserId)
  if bancosInimigos[key] then return bancosInimigos[key] end
  local b={pastas={},entradas={},carregando=true}
  bancosInimigos[key]=b
  if store then
   local ok,d=lerPersistido("inimigos_"..key)
   if not ok then b.erroLeitura=true;warn("[Nexora] Falha ao carregar inimigos; salvamento bloqueado: "..tostring(d)) end
   if ok and type(d)=="table" then
    for _,folder in ipairs(type(d.pastas)=="table" and d.pastas or {}) do
     if #b.pastas>=60 then break end
     if type(folder)=="table" and type(folder.id)=="string" and texto(folder.nome,40) and Regras.nomeCorValido(folder.cor) then table.insert(b.pastas,{id=folder.id,nome=folder.nome,cor=folder.cor}) end
    end
    for _,entry in ipairs(type(d.entradas)=="table" and d.entradas or {}) do
     if #b.entradas>=300 then break end
     if type(entry)=="table" and type(entry.id)=="string" and entry.id:sub(1,4)=="INI_" and type(entry.ficha)=="table" then
      local f=novaFicha();local e=target(entry.id,p.UserId,f)
      for campo,valor in pairs(entry.ficha) do aplicarMudanca(e,campo,valor) end
      f.intencao=entry.ficha.intencao==true
      f.rolagens=Regras.sanearHistorico(entry.ficha.rolagens)
      f.treinamento=Regras.sanearTreinamento(entry.ficha.treinamento,f.pericias)
      Regras.carregarPerfis(f,entry.ficha)
      local pastaValida=nil
      for _,folder in ipairs(b.pastas) do if folder.id==entry.pasta then pastaValida=entry.pasta end end
      table.insert(b.entradas,{id=entry.id,pasta=pastaValida})
     end
    end
   end
  end
  b.carregando=false
  return b
 end
 local function snapshot(p)
  local b=banco(p);if b.carregando then return {erro="Inimigos ainda carregando."} end;local entries={}
  for _,entry in ipairs(b.entradas) do
   local e=inimigos[entry.id];local f=e and fichas[e]
   if f then table.insert(entries,{id=entry.id,nome=f.nome,foto=f.foto,pasta=entry.pasta}) end
  end
  return {pastas=b.pastas,inimigos=entries}
 end
 salvarInimigos=function(dono)
  local b=bancosInimigos[tostring(dono)]
  if not store or not b or b.carregando or b.erroLeitura then return end
  local entries={}
  for _,entry in ipairs(b.entradas) do
   local e=inimigos[entry.id];local f=e and fichas[e]
   if f then table.insert(entries,{id=entry.id,pasta=entry.pasta,ficha=dadosParaSalvar(f)}) end
  end
  local payload={v=1,pastas=b.pastas,entradas=entries}
  return gravar("inimigos_"..tostring(dono),payload)
 end
 enviarInimigo=function(e)
  local dono=Players:GetPlayerByUserId(e.dono)
  if dono and mestre(dono) then fichaAtualizada:FireClient(dono,dadosCliente(e),e.UserId) end
 end
 get.OnServerInvoke=function(p)
 if not NexoraContexto.authorize(p) then return {erro="Sala nao autorizada."} end
  if not mestre(p) then return {erro="Apenas o Mestre pode acessar inimigos."} end
  return snapshot(p)
 end
 ctl.OnServerInvoke=function(p,acao,data)
 if not NexoraContexto.authorize(p) then return {erro="Sala nao autorizada."} end
  if not mestre(p) then return {erro="Apenas o Mestre pode gerenciar inimigos."} end
  if type(data)~="table" then return {erro="Dados invalidos."} end
  local b=banco(p)
  if b.carregando then return {erro="Inimigos ainda carregando. Tente novamente."} end
  local function folder(id) for _,v in ipairs(b.pastas) do if v.id==id then return v end end end
  local function enemy(id) for i,v in ipairs(b.entradas) do if v.id==id then return v,i end end end
  local created
  if acao=="criar" then
   local nome=texto(data.nome,24)
   if not nome or #b.entradas>=300 then return {erro="Informe nome de ate 24 bytes; limite 300 fichas."} end
   if data.pasta and not folder(data.pasta) then return {erro="Pasta invalida."} end
   local id="INI_"..hs:GenerateGUID(false)
   local f=novaFicha();f.nome=nome;f.foto=Regras.foto(data.foto);target(id,p.UserId,f)
   table.insert(b.entradas,{id=id,pasta=data.pasta});created=id
  elseif acao=="pasta" then
   local nome=texto(data.nome,40)
   if not nome or not Regras.nomeCorValido(data.cor) or #b.pastas>=60 then return {erro="Nome/cor invalidos ou limite 60 pastas."} end
   table.insert(b.pastas,{id="FOL_"..hs:GenerateGUID(false),nome=nome,cor=data.cor})
  elseif acao=="editarPasta" then
   local f=folder(data.id);local nome=texto(data.nome,40)
   if not f or not nome or not Regras.nomeCorValido(data.cor) then return {erro="Pasta invalida."} end
   f.nome=nome;f.cor=data.cor
  elseif acao=="apagarPasta" then
   if not folder(data.id) then return {erro="Pasta invalida."} end
   for i,v in ipairs(b.pastas) do if v.id==data.id then table.remove(b.pastas,i);break end end
   for _,v in ipairs(b.entradas) do if v.pasta==data.id then v.pasta=nil end end
  elseif acao=="mover" then
   local entry=enemy(data.id)
   if not entry or (data.pasta and not folder(data.pasta)) then return {erro="Ficha/pasta invalida."} end
   entry.pasta=data.pasta
  elseif acao=="apagar" then
   local entry,i=enemy(data.id);if not entry then return {erro="Ficha invalida."} end
   local e=inimigos[entry.id];table.remove(b.entradas,i)
   if e then fichas[e]=nil;e.Parent=nil end
   inimigos[entry.id]=nil;Regras.turnoSair(estadoTurnos.combates,entry.id);divulgarTurnos();fichaAtualizada:FireClient(p,nil,entry.id)
  else return {erro="Acao invalida."} end
  salvarInimigos(p.UserId)
  local d=snapshot(p);d.criado=created;return d
 end
 Players.PlayerRemoving:Connect(function(p) salvarInimigos(p.UserId) end)
 game:BindToClose(function() for dono in pairs(bancosInimigos) do salvarInimigos(tonumber(dono)) end end)
end

--==============================================================
-- ENTRADA / SAIDA DE JOGADORES
--==============================================================
local function prepararJogador(p)
 if ehInimigo(p) then return end
 -- V1.1: o Mestre nao tem ficha propria em nenhum sistema.
 if p.UserId==NexoraContexto.room.dono then fichas[p]=nil;return end
	if not NexoraContexto.authorize(p) or fichas[p] then return end
	fichas[p] = novaFicha()
 carregandoFichas[p]=true
 local fichaInicial=fichas[p]
 task.spawn(function()
		local salvo = carregarFicha(p)
  if not fichas[p] or fichas[p]~=fichaInicial then return end
  carregandoFichas[p]=nil
  if not salvo then enviarPara(p);return end
		local f = fichas[p]
		if type(salvo.nome) == "string" then f.nome = salvo.nome end
		if type(salvo.origem) == "string" then f.origem = salvo.origem end
		if CLASSES[salvo.classe] then f.classe = salvo.classe end
		f.nex = limitar(salvo.nex, 1, 99, f.nex)
		f.nivel = limitar(salvo.nivel, 1, 20, f.nivel)
		if ELEMENTOS[salvo.elemento] then f.elemento = salvo.elemento end
		f.intencao = (salvo.intencao == true)
		f.pericias = sanearPericias(salvo.pericias)
  f.atributos=Regras.sanearAtributos(salvo.atributos)
  f.treinamento=Regras.sanearTreinamento(salvo.treinamento,f.pericias)
  f.defesa=Regras.sanearTripla(salvo.defesa);f.esquiva=Regras.sanearTripla(salvo.esquiva)
  f.resistencias=type(salvo.resistencias)=="string" and salvo.resistencias:sub(1,300) or ""
  f.deslocamento=type(salvo.deslocamento)=="string" and salvo.deslocamento:sub(1,80) or ""
  f.rolagens=Regras.sanearHistorico(salvo.rolagens)
		f.foto=Regras.foto(salvo.foto);f.combate=Regras.sanearCombate(salvo.combate)
  f.itens = sanearItens(salvo.itens)
		f.rituais = sanearRituais(salvo.rituais)
		f.atk = limitar(salvo.atk, -50, 99, 0)
		f.inic = limitar(salvo.inic, -50, 99, 0)
		if type(salvo.dano) == "string" and #salvo.dano <= 20 and not string.find(salvo.dano, "[^%dd%+%-%s]") then
			f.dano = salvo.dano
		end
		Regras.carregarPerfis(f,salvo)
		enviarPara(p)
		print("[OrdemP] ficha carregada de " .. p.Name)
	end)

 if not caracteresLigados[p] then
  caracteresLigados[p]=p.CharacterAdded:Connect(function()
   task.wait(1);enviarPara(p)
  end)
 end
end

Players.PlayerAdded:Connect(function(p)
	p:GetAttributeChangedSignal("NexoraSalaPronta"):Connect(function()
  prepararJogador(p)
 end)
 prepararJogador(p)
end)

Players.PlayerRemoving:Connect(function(p)
	if fichas[p] then salvarFicha(p, fichas[p]) end
	fichas[p] = nil
 if caracteresLigados[p] then caracteresLigados[p]:Disconnect();caracteresLigados[p]=nil end
 carregandoFichas[p]=nil;erroLeituraFichas[p]=nil
 observando[p]=nil
 for pl,alvo in pairs(observando) do if alvo==p then observando[pl]=nil; fichaAtualizada:FireClient(pl,nil,p.UserId) end end
end)

for _, p in ipairs(Players:GetPlayers()) do
 p:GetAttributeChangedSignal("NexoraSalaPronta"):Connect(function() prepararJogador(p) end)
	prepararJogador(p)
end

--==============================================================
-- LEITURA
--==============================================================
listar.OnServerInvoke=function(p)
 if not NexoraContexto.authorize(p) then return {erro="Sala nao autorizada."} end
 if not mestre(p) then return {} end
 local lista={}
 for _,pl in ipairs(Players:GetPlayers()) do
  if pl:GetAttribute("NexoraPapel")=="Player" then
   prepararJogador(pl)
   table.insert(lista,{id=pl.UserId,nome=(fichas[pl] and fichas[pl].nome~="" and fichas[pl].nome) or pl.Name,usuario=pl.Name})
  end
 end
 table.sort(lista,function(a,b) return a.nome<b.nome end)
 return lista
end
pedirFicha.OnServerInvoke=function(p,id)
 if not NexoraContexto.authorize(p) then return {erro="Sala nao autorizada."} end
 -- V1.1: o Mestre nao tem ficha propria; ele so ve/edita fichas dos Players e inimigos.
 if mestre(p) and (id==nil or id==p.UserId) then return nil end
 local alvo=p
 if mestre(p) and id~=nil and id~=p.UserId then
  alvo=resolverAlvo(p,id)
  if not alvo or (not ehInimigo(alvo) and not NexoraContexto.authorize(alvo)) then observando[p]=nil; return nil end
  observando[p]=alvo
 elseif not NexoraContexto.authorize(p) or (id and id~=p.UserId) then return nil end
 prepararJogador(alvo)
 return dadosCliente(alvo)
end
--==============================================================
-- ESCRITA
--==============================================================
mudarFicha.OnServerEvent:Connect(function(p, campo, valor, id)
 if not NexoraContexto.authorize(p) then return end
 local autor=p
 if mestre(p) and (id==nil or id==p.UserId) then return end -- Mestre nao tem ficha propria
 if mestre(p) and id~=nil and id~=p.UserId then p=resolverAlvo(autor,id) end
 if not p or (not ehInimigo(p) and not NexoraContexto.authorize(p)) then return end
 if not mestre(autor) and id and id~=autor.UserId then return end
	if type(campo) ~= "string" or campo=="combate" or carregandoFichas[p] then return end
 if campo=="elemento" and valor~="" and not require(script.Parent.SistemasRegistro).element(NexoraContexto.room.sistema,valor) then return end
	local ok, err = pcall(function()
		if aplicarMudanca(p, campo, valor) then
			enviarPara(p)   -- so o dono da ficha recebe o eco
			agendarSalvar(p)
		end
	end)
	if not ok then
		warn("[OrdemP] erro ao aplicar mudanca: " .. tostring(err))
	end
end)

local confirmarSave=garantir("ConfirmarSalvarFicha","RemoteFunction")
local ultimoSave={}
confirmarSave.OnServerInvoke=function(autor,id,campos)
 if not NexoraContexto.authorize(autor) then return {erro="Sala nao autorizada."} end
 if mestre(autor) and (id==nil or id==autor.UserId) then return {erro="O Mestre nao tem ficha propria."} end
 local alvo=autor
 if mestre(autor) and id~=nil and id~=autor.UserId then alvo=resolverAlvo(autor,id)
 elseif id and id~=autor.UserId then return {erro="Ficha nao autorizada."} end
 if not alvo or (not ehInimigo(alvo) and not NexoraContexto.authorize(alvo)) or not fichas[alvo] then return {erro="Ficha indisponivel."} end
 if carregandoFichas[alvo] or erroLeituraFichas[alvo] then return {erro="Leitura incompleta/falhou; dados antigos preservados."} end
 if ehInimigo(alvo) then
  local bank=bancosInimigos[tostring(alvo.dono)]
  if not bank or bank.carregando or bank.erroLeitura then return {erro="Leitura dos inimigos falhou; dados antigos preservados."} end
 end
 local now=os.clock()
 if ultimoSave[autor] and now-ultimoSave[autor]<2 then return {erro="Aguarde dois segundos entre confirmacoes."} end
 ultimoSave[autor]=now
 if type(campos)=="table" then
  for _,field in ipairs({"nome","origem"}) do if type(campos[field])=="string" then aplicarMudanca(alvo,field,campos[field]) end end
 end
 local key=ehInimigo(alvo) and ("inimigos_"..tostring(alvo.dono)) or chave(alvo)
 local rev=salvarFicha(alvo,fichas[alvo])
 local ok,err=esperarGravacao(key,rev,18)
 if not ok then return {erro=err} end
 enviarPara(alvo)
 return {salvo=true,ficha=dadosCliente(alvo)}
end
Players.PlayerRemoving:Connect(function(p) ultimoSave[p]=nil;saveAgendado[p]=nil end)

-- Testes autoritativos: cliente manda apenas o nome e dono da ficha.
-- Resultado nao pode ser editado pelo remote MudarFicha.
do
 local ultima={}
 testePericia.OnServerInvoke=function(autor,nome,id)
 if not NexoraContexto.authorize(autor) then return {erro="Sala nao autorizada."} end
  if type(nome)~="string" then return {erro="Perícia inválida."} end
  if mestre(autor) and (id==nil or id==autor.UserId) then return {erro="O Mestre nao tem ficha propria."} end
  if nome=="Iniciativa" and turnosCarregando then return {erro="Combates ainda carregando. Tente novamente."} end
  local alvo=autor
  if mestre(autor) and id~=nil and id~=autor.UserId then alvo=resolverAlvo(autor,id)
  elseif id and id~=autor.UserId then return {erro="Ficha não autorizada."} end
  if not alvo or (not ehInimigo(alvo) and not NexoraContexto.authorize(alvo)) then return {erro="Ficha indisponível."} end
  local now=os.clock()
  if ultima[autor] and now-ultima[autor]<.2 then return {erro="Aguarde antes de rolar novamente."} end
  prepararJogador(alvo)
  local f=fichas[alvo]
  if carregandoFichas[alvo] then return {erro="A ficha ainda esta carregando. Tente novamente."} end
  if not f then return {erro="Ficha indisponível."} end
  local resultado,erro=Regras.teste(f,nome,math.random)
  if not resultado then return {erro=erro} end
  ultima[autor]=now
  if nome=="Iniciativa" then registrarIniciativa(alvo,f,resultado) end
  table.insert(f.rolagens,1,resultado)
  while #f.rolagens>10 do table.remove(f.rolagens) end
  enviarPara(alvo);agendarSalvar(alvo)
  return {resultado=resultado,rolagens=f.rolagens,id=alvo.UserId}
 end
 Players.PlayerRemoving:Connect(function(p) ultima[p]=nil end)
end

-- Itens e dados livres: edicao e resultados sempre validados pelo servidor.
do
 local ultima={}
 local function alvoAutorizado(autor,id)
  if mestre(autor) and (id==nil or id==autor.UserId) then return nil end -- Mestre nao tem ficha propria
  local alvo=autor
  if mestre(autor) and id~=nil and id~=autor.UserId then alvo=resolverAlvo(autor,id)
  elseif id and id~=autor.UserId then return nil end
  if not alvo or (not ehInimigo(alvo) and not NexoraContexto.authorize(alvo)) then return nil end
  prepararJogador(alvo);return alvo
 end
 combateControl.OnServerInvoke=function(autor,acao,data,id)
 if not NexoraContexto.authorize(autor) then return {erro="Sala nao autorizada."} end
  local alvo=alvoAutorizado(autor,id)
  if not alvo or type(data)~="table" then return {erro="Ficha nao autorizada."} end
  local f=fichas[alvo];if carregandoFichas[alvo] then return {erro="A ficha esta carregando."} end;if not f then return {erro="Ficha indisponivel."} end
  if acao=="salvar" or acao=="adicionar" then
   local dano=Regras.limpo(data.dano,30)
   if dano and Regras.formula(dano,function(a) return a end)==nil then return {erro="Dano invalido. Use dados e bonus, como 2d6+3."} end
   for _,k in ipairs({"critico","valorCrit"}) do
    local v=data[k]
    if v~=nil and tostring(v):match("%S") then
     local n=tonumber(v)
     if not n or n~=n or n<1 or n~=math.floor(n) or n>(k=="critico" and 100 or 999) then return {erro="Critico e Valor de Critico devem ser inteiros positivos ou ficar vazios."} end
    end
   end
  end
  if acao=="barraDelta" then
   if type(data.id)~="string" or not ({[-5]=true,[-1]=true,[1]=true,[5]=true})[data.delta] then return {erro="Alteracao invalida."} end
   for _,b in ipairs(f.barras) do if b.id==data.id then
    b.atual=math.clamp(b.atual+data.delta,0,b.maximo)
    enviarPara(alvo);agendarSalvar(alvo);return {barras=Regras.copiar(f.barras)}
   end end
   return {erro="Barra inexistente."}
  end
  if acao=="habilidadeAdicionar" or acao=="habilidadeSalvar" or acao=="habilidadeApagar" then
   local idx;for i,h in ipairs(f.habilidades) do if h.id==data.id then idx=i;break end end
   if acao=="habilidadeApagar" then
    if not idx then return {erro="Habilidade inexistente."} end
    table.remove(f.habilidades,idx)
   else
    local nome=Regras.limpo(data.nome,48)
    if not nome then return {erro="Informe o nome da habilidade."} end
    local id
    if acao=="habilidadeAdicionar" then
     if #f.habilidades>=40 then return {erro="Limite de 40 habilidades."} end
     id="HAB_"..hs25:GenerateGUID(false)
    else
     if not idx then return {erro="Habilidade inexistente."} end
     id=f.habilidades[idx].id
    end
    local item=Regras.sanearHabilidades({{id=id,nome=nome,bio=data.bio}})[1]
    if idx and acao=="habilidadeSalvar" then f.habilidades[idx]=item else table.insert(f.habilidades,item) end
   end
   enviarPara(alvo);agendarSalvar(alvo);return {habilidades=Regras.copiar(f.habilidades)}
  end
  if acao=="ritualAdicionar" or acao=="ritualSalvar" then
   for _,campo in ipairs({"dano","danoDiscente","danoVerdadeiro"}) do
    local txt=data[campo]
    if txt~=nil and tostring(txt):match("%S") then
     local limpo=Regras.limpo(tostring(txt),30)
     if not limpo or Regras.formula(limpo,function(a) return a end)==nil then return {erro="Dano invalido. Use dados e bonus, como 2d6+3."} end
    end
   end
   local ridx
   for i,v in ipairs(f.rituais) do if v.id==data.id then ridx=i;break end end
   if acao=="ritualAdicionar" then
    if #f.rituais>=40 then return {erro="Limite de 40 rituais."} end
    local item=Regras.ritualItem(data);item.id="RIT_"..hs25:GenerateGUID(false);table.insert(f.rituais,item)
   else
    if not ridx then return {erro="Ritual inexistente."} end
    local item=Regras.ritualItem(data);item.id=f.rituais[ridx].id;f.rituais[ridx]=item
   end
   enviarPara(alvo);agendarSalvar(alvo);return {rituais=f.rituais}
  end
  if acao=="ritualApagar" then
   local ridx
   for i,v in ipairs(f.rituais) do if v.id==data.id then ridx=i;break end end
   if not ridx then return {erro="Ritual inexistente."} end
   table.remove(f.rituais,ridx)
   enviarPara(alvo);agendarSalvar(alvo);return {rituais=f.rituais}
  end
  local idx
  for i,v in ipairs(f.combate) do if v.id==data.id then idx=i;break end end
  if acao=="adicionar" then
   if #f.combate>=40 then return {erro="Limite de 40 itens."} end
   local item=Regras.combateItem(data);item.id="ITM_"..hs25:GenerateGUID(false);table.insert(f.combate,item)
  elseif acao=="salvar" then
   if not idx then return {erro="Item inexistente."} end
   local item=Regras.combateItem(data);item.id=f.combate[idx].id;f.combate[idx]=item
  elseif acao=="apagar" then
   if not idx then return {erro="Item inexistente."} end
   table.remove(f.combate,idx)
  else return {erro="Acao invalida."} end
  enviarPara(alvo);agendarSalvar(alvo);return {itens=f.combate}
 end
 rolarCombate.OnServerInvoke=function(autor,acao,data,id)
 if not NexoraContexto.authorize(autor) then return {erro="Sala nao autorizada."} end
  local alvo=alvoAutorizado(autor,id)
  if not alvo then return {erro="Ficha nao autorizada."} end
  local now=os.clock()
  if ultima[autor] and now-ultima[autor]<.2 then return {erro="Aguarde antes de rolar novamente."} end
  local f=fichas[alvo];if carregandoFichas[alvo] then return {erro="A ficha esta carregando."} end;if not f then return {erro="Ficha indisponivel."} end;local res
  if acao=="item" then
   if type(data)~="string" then return {erro="Item invalido."} end
   local item
   for _,v in ipairs(f.combate) do if v.id==data then item=v;break end end
   if not item then return {erro="Item inexistente."} end
   res=Regras.rolarAtaque(f,item,math.random)
   if not res then return {erro="Preencha dano valido ou pericia."} end
   res.tipo="arma"
  elseif acao=="ritual" then
   if type(data)~="table" or type(data.id)~="string" then return {erro="Ritual invalido."} end
   local item
   for _,v in ipairs(f.rituais) do if v.id==data.id then item=v;break end end
   if not item then return {erro="Ritual inexistente."} end
   local campo=({dano="dano",discente="danoDiscente",verdadeiro="danoVerdadeiro"})[tostring(data.campo)]
   if not campo then return {erro="Dano invalido."} end
   local formula=item[campo]
   if not formula or formula=="" then return {erro="Preencha esse dano no ritual."} end
   local total,dados=Regras.formula(formula,math.random)
   if total==nil then return {erro="Dano invalido. Use dados e bonus, como 2d6+3."} end
   local rotulo=({dano="Dano",discente="Dano Discente",verdadeiro="Dano Verdadeiro"})[data.campo]
   res={tipo="ritual",nome=item.nome.." • "..rotulo,formula=formula,total=total,danoDados=dados}
  elseif acao=="dados" then
   if type(data)~="string" then return {erro="Dados invalidos."} end
   local txt=data:gsub("%s","")
   if txt:match("^%d+$") then txt="1d"..txt end
   local total,ds=Regras.formula(txt,math.random)
   if total==nil then return {erro="Use faces (ex.: 20) ou formula (ex.: 2d6+3)."} end
   res={tipo="dado",nome="Dados",formula=txt,total=total,dadoDados=ds}
  else return {erro="Acao invalida."} end
  ultima[autor]=now;res.instante=os.time()
  table.insert(f.rolagens,1,res);while #f.rolagens>10 do table.remove(f.rolagens) end
  enviarPara(alvo);agendarSalvar(alvo)
  return {resultado=res,rolagens=f.rolagens,id=alvo.UserId}
 end
 Players.PlayerRemoving:Connect(function(p) ultima[p]=nil end)
end

--==============================================================
-- INTENCAO
--==============================================================
-- O botao so LIGA a intencao. Quem manda o estado e o servidor.
eventoIntencao.OnServerEvent:Connect(function(p, querLigar, id)
 if not NexoraContexto.authorize(p) then return end
 local autor=p
 if mestre(p) and id~=nil and id~=p.UserId then p=resolverAlvo(autor,id) end
 if not p or (not ehInimigo(p) and not NexoraContexto.authorize(p)) or carregandoFichas[p] then return end
 if not mestre(autor) and id and id~=autor.UserId then return end
	if not fichas[p] then fichas[p] = novaFicha() end
	local f = fichas[p]
	local ligar = (querLigar == true)

	if f.intencao == ligar then return end
	Regras.trocarPerfil(f,ligar)

	eventoAviso:FireAllClients(f.nome, f.elemento, ligar)
	enviarPara(p)
	agendarSalvar(p)
end)

task.spawn(function()
 local ok,err=pcall(carregamentoTurnos)
 if not ok then erroLeituraTurnos=true;warn("[Nexora] Falha ao carregar combates: "..tostring(err)) end
 turnosCarregando=false
 turnoAtualizado:FireAllClients(Regras.turnoSnapshot(estadoTurnos))
end)
print("[OrdemP] FichaServer V4.2 pronto (ficha + inimigos + combate + turnos)")

local function salvarTodasFichas()
 local donosSalvos={}
 for p,f in pairs(fichas) do
  if ehInimigo(p) then
   if not donosSalvos[p.dono] then donosSalvos[p.dono]=true;salvarInimigos(p.dono) end
  else salvarFicha(p,f) end
 end
end
local RunSave=game:GetService("RunService")
local saveElapsed=0
RunSave.Heartbeat:Connect(function(dt)
 if encerrando then return end
 saveElapsed=saveElapsed+dt
 if saveElapsed<45 then return end
 saveElapsed=0
 salvarTodasFichas()
 for key,q in pairs(gravacoes) do iniciarGravacao(key,q) end
end)

-- Aguarda as gravacoes pendentes no encerramento; os dados nao dependem
-- de task.spawn finalizar depois de o servidor fechar.
game:BindToClose(function()
 encerrando=true;prazoFechar=os.clock()+25
 salvarTodasFichas()
 salvarTurnos()
 local limite=prazoFechar or (os.clock()+25)
 while next(gravacoes) and os.clock()<limite do
  for key,q in pairs(gravacoes) do iniciarGravacao(key,q) end
  task.wait(0.1)
 end
 if next(gravacoes) then warn("[Nexora] Encerramento com gravacoes pendentes; confira API Services.") end
end)
