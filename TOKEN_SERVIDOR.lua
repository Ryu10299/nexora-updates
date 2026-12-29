-- Contexto validado antes de inicializar qualquer estado da mesa.
local NexoraContexto=require(script.Parent:WaitForChild("SalaContexto"))
local NexoraConfig=require(script.Parent:WaitForChild("NexoraConfig"))
local PLACE_NS=(game.PlaceId==NexoraConfig.MesaPlaceId) and "" or ("_m"..game.PlaceId) -- tabuleiro separado por mapa
if not NexoraConfig.ehPlaceMesa(game.PlaceId) then return end
NexoraContexto.wait()
-- Nexora V1.1 Oficial 5.1.0 - pacote completo
--[[
TIPO: Script
ONDE: ServerScriptService
NOME: TokenServer
Tokens, grade por andar, selecao exclusiva e persistencia. Grade interna: nao depende do UI_Kit.
Substitua o conteudo inteiro; nao mantenha copias de versoes anteriores.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")

--==============================================================
-- CONFIGURACAO
--==============================================================
local Limites=NexoraConfig.Limites or {}
local LIMITE_TOKENS = tonumber(Limites.Tokens) or 500    -- maximo de tokens de imagem
local LIMITE_MODELOS = tonumber(Limites.Modelos) or 350  -- maximo de modelos 3D
local LIMITE_PISTAS = tonumber(Limites.Pistas) or 400    -- maximo de pistas
local LIMITE_TOTAL = LIMITE_TOKENS + LIMITE_MODELOS + LIMITE_PISTAS
local LIMITE_JOGADOR = 200     -- maximo de pecas por jogador
local PECA_W = 2.6            -- largura inicial da imagem (studs)
local PECA_H = 3.8            -- altura inicial da imagem (studs)
local COLIDE = true           -- pe do token com colisor (false = so visual)
local BASE_TAM = 0.6          -- diametro fixo do disco circular do pe
local BASE_ALT = 0.12          -- altura do pe (so o suficiente pra ficar de pe)
local PE = 0.06
local TAM_MIN = 0.05          -- praticamente sem limite pra baixo
local TAM_MAX = 50000         -- praticamente sem limite pra cima

--==============================================================
-- PASTAS / REMOTES
--==============================================================
local function pastaEm(pai, nome)
	local f = pai:FindFirstChild(nome)
	if not f then
		f = Instance.new("Folder")
		f.Name = nome
		f.Parent = pai
	end
	return f
end

local pecasFolder = pastaEm(workspace, "OrdemPecas")
local remotes = pastaEm(ReplicatedStorage, "OrdemRemotes")

local function remote(nome, classe)
	local r = remotes:FindFirstChild(nome)
	if r and r.ClassName ~= classe then
		r:Destroy()
		r = nil
	end
	if not r then
		r = Instance.new(classe)
		r.Name = nome
		r.Parent = remotes
	end
	return r
end

local pecaControl = remote("PecaControl", "RemoteEvent")
local getDados = remote("GetPecaDados", "RemoteFunction")
local pecaAviso = remote("PecaAviso", "RemoteEvent")

--==============================================================
-- ESTADO
--==============================================================
local selecionar = remote("SelecionarToken", "RemoteFunction")
local pedidosEvento=remote("PedidosColocacao","RemoteEvent")
local pedidosDados=remote("PedidosColocacaoDados","RemoteFunction")
-- Papel pertence exclusivamente ao dono persistido da sala.
local boards = {}    -- ["userId"] = { extras = {}, pastas = {}, mapa = {} }
local seq = 0
local mudou = false

local function chave(p)
	return tostring(p.UserId)
end

local function boardDe(p)
	local k = chave(p)
	local b = boards[k]
	if type(b) ~= "table" then
		b = { extras = {}, pastas = {}, mapa = {}, pistas = {}, cores = {} }
		boards[k] = b
	end
	if type(b.extras) ~= "table" then b.extras = {} end
 if type(b.tokens) ~= "table" then b.tokens = {} end
	if type(b.pastas) ~= "table" then b.pastas = {} end
	if type(b.mapa) ~= "table" then b.mapa = {} end
 if type(b.pistas) ~= "table" then b.pistas = {} end
 if type(b.cores) ~= "table" then b.cores = {} end
	return b
end

local function ehMestre(p)
	return p:GetAttribute("NexoraPapel") == "Mestre"
end

local RESERVADAS={TODAS=true,Todos=true,["3DModelos"]=true,Modelos=true,Pistas=true}
local CORES_PASTA={Vermelho=true,Roxo=true,["Amarelo Dourado"]=true,Cinza=true,Branca=true,Laranja=true,Verde=true,Azul=true,Rosa=true,Marrom=true,Turquesa=true,Preta=true}
local movimentacoes={}
local selecionados = {}
local function liberar(p)
 local m = selecionados[p]
 if m and m.Parent and m:GetAttribute("SelecionadorId") == p.UserId then
  m:SetAttribute("SelecionadorId", nil); m:SetAttribute("SelecionadorNome", nil)
 end
 selecionados[p] = nil
 movimentacoes[p]=nil
end
local function podeMexer(p, m, movimento)
 if not p:GetAttribute("NexoraPapel") then return false end
 local ocupante = m:GetAttribute("SelecionadorId")
 if ocupante and ocupante ~= p.UserId then return false end
	if m:GetAttribute("Pista") == true then return ehMestre(p) end
	if ehMestre(p) then return true end
 if movimento and m:GetAttribute("MovimentoLivre")==true then return true end
	local d = tonumber(m:GetAttribute("Dono"))
	if d == nil or d == 0 then return true end   -- token antigo, sem dono
	return d == p.UserId
end

selecionar.OnServerInvoke = function(p, m)
 if not NexoraContexto.authorize(p) then return {erro="Sala nao autorizada."} end
 if remotes:GetAttribute("CenaCarregando")==true then return false end
 if m == nil then liberar(p); return true end
 if typeof(m) ~= "Instance" or not m:IsA("Model") or m.Parent ~= pecasFolder then return false end
 if not podeMexer(p, m, true) then return false end
 if not ehMestre(p) and not m:GetAttribute("Revelado") and m:GetAttribute("Dono")~=p.UserId then return false end
 liberar(p)
 selecionados[p] = m
 m:SetAttribute("SelecionadorId", p.UserId); m:SetAttribute("SelecionadorNome", p.Name)
 return true
end
--==============================================================
-- CATALOGO DE IMAGENS
--==============================================================
local function normalizar(id)
	if type(id) ~= "string" and type(id) ~= "number" then return nil end
	local s = tostring(id):gsub("^%s+", ""):gsub("%s+$", "")
	-- aceita: 123456789, rbxassetid://123456789, link colado do site,
	-- "rbxassetid://123?x=1" e texto com espacos
	local num = string.match(s, "(%d+)")
	if not num then return nil end
	if #num < 1 or #num > 20 then return nil end
	return "rbxassetid://" .. num
end

-- Catalogo V4.2: definicoes independentes das pecas colocadas no mapa.
local function encontrarToken(p, id)
 if type(id)~="string" then return nil end
 for _,t in ipairs(boardDe(p).tokens) do if t.id==id then return t end end
end
local function validarToken(t)
 if type(t)~="table" then return nil,"Dados invalidos." end
 local nome=type(t.nome)=="string" and t.nome:match("^%s*(.-)%s*$") or ""
 if nome=="" or #nome>80 then return nil,"Informe um nome de ate 80 bytes." end
 local f1,c1=normalizar(t.frente1),normalizar(t.costas1)
 if not f1 or not c1 then return nil,"Preencha Frente 1 e Costas 1 com IDs validos." end
 local f2,c2=normalizar(t.frente2),normalizar(t.costas2)
 local tem2=(t.frente2~=nil and t.frente2~="") or (t.costas2~=nil and t.costas2~="")
 if tem2 and not (f2 and c2) then return nil,"Preencha Frente 2 e Costas 2 juntas, ou deixe ambas vazias." end
 return {nome=nome,frente1=f1,costas1=c1,frente2=f2,costas2=c2}
end
local function atributosToken(m,t)
 m:SetAttribute("NomeToken",t.nome)
 for _,k in ipairs({"frente1","costas1","frente2","costas2"}) do m:SetAttribute(k,t[k]) end
 m:SetAttribute("TokenDefId",t.id)
 m:SetAttribute("Aparencia",1)
 m:SetAttribute("ImageId",t.frente1)
end

--==============================================================
-- PASTA DE MODELOS 3D DO MAPA (Tokens / Token)
--==============================================================
local function pastaObjetos()
 local f = workspace:FindFirstChild("3DModelos")
 if not f then
  f = workspace:FindFirstChild("Tokens") or workspace:FindFirstChild("Token")
  if f then f.Name = "3DModelos" else f = pastaEm(workspace, "3DModelos") end
 end
 return f
end
local function pastaPistas() return pastaEm(workspace,"Pistas") end
local function limparModelo(m)
 for _, v in ipairs(m:GetDescendants()) do
  if v:IsA("LuaSourceContainer") or v:IsA("Light") then v:Destroy()
  elseif v:IsA("BasePart") then
   if v:GetAttribute("NexoraColisaoParte")==nil then v:SetAttribute("NexoraColisaoParte",v.CanCollide) end
   v.Anchored=true;v.CanCollide=false;v.CanTouch=false;v.CanQuery=false end
 end
end
local function limparPista(m)
 limparModelo(m)
 for _,o in ipairs(m:GetDescendants()) do
  if o:IsA("BasePart") then o.CanCollide=false;o.CanTouch=false;o.CanQuery=false
  elseif o:IsA("Sound") or o:IsA("ClickDetector") or o:IsA("ProximityPrompt") then o:Destroy() end
 end
end
local function criarPistaImagem(nome,frente,tras)
 local mod=script.Parent:FindFirstChild("PistaImagem")
 if not mod then warn("[Nexora] Instale o ModuleScript PistaImagem em ServerScriptService.");return nil end
 local ok,m=pcall(function() return require(mod).criar(nome,frente,tras) end)
 if not ok then warn("[Nexora] PistaImagem: "..tostring(m));return nil end
 return m
end
local function carregarAsset(id)
 local ok,m=pcall(function() return game:GetService("AssetService"):LoadAssetAsync(id) end)
 if ok and m then return true,m end
 return pcall(function() return game:GetService("InsertService"):LoadAsset(id) end)
end
local imagemCache={}
local function resolverImagem(id)
 local clean=normalizar(id);if not clean then return id end
 if imagemCache[clean] then return imagemCache[clean] end
 local num=tonumber(clean:match("(%d+)"))
 local ok,info=pcall(function() return game:GetService("MarketplaceService"):GetProductInfoAsync(num) end)
 if not ok then ok,info=pcall(function() return game:GetService("MarketplaceService"):GetProductInfo(num) end) end
 if ok and info and info.AssetTypeId==Enum.AssetType.Image.Value then imagemCache[clean]=clean;return clean end
 local loaded,pack=carregarAsset(num)
 if loaded and pack then
  local objects={pack};for _,v in ipairs(pack:GetDescendants()) do table.insert(objects,v) end
  local texture
  for _,v in ipairs(objects) do
   if v:IsA("Decal") or v:IsA("Texture") then
    local tex=v.Texture
    if not tex or tex=="" then
     local got,value=pcall(function() return v.ColorMapContent.Uri end)
     if got then tex=value end
    end
    if not tex or tex=="" then
     local got,value=pcall(function() return v.TextureContent.Uri end)
     if got then tex=value end
    end
    if type(tex)=="string" and tex~="" then texture=tex;break end
   end
  end
  pack:Destroy()
  if texture then imagemCache[clean]=texture;return texture end
 end
 if ok and info and info.AssetTypeId==Enum.AssetType.Decal.Value then
  warn("[Nexora] Adesivo nao convertido: "..clean..". Confira Allow Loading Third Party Assets e permissoes, ou cole o ID de Texture da propriedade do adesivo.")
 end
 -- Nao memorizar falhas transitorias; o cliente tenta carregar a imagem direta.
 return clean
end
local function importar(p, id)
 local num = tonumber(tostring(id):match("(%d+)"))
 if not num then return false end
 local ok, info = pcall(function() return game:GetService("MarketplaceService"):GetProductInfo(num) end)
 if not ok then pecaAviso:FireClient(p, {erro="Nao foi possivel consultar o ID."}); return false end
 if info.AssetTypeId ~= Enum.AssetType.Model.Value then
  pecaAviso:FireClient(p,{erro="Para imagens, use Adicionar e cadastre as faces do token."});return false
 end
 local pasta = pastaObjetos()
 local nome = "ID_" .. tostring(num)
 if pasta:FindFirstChild(nome) then return true end
 local certo, pacote = carregarAsset(num)
 if not certo then pecaAviso:FireClient(p, {erro="Model nao autorizado para importacao nesta experiencia."}); return false end
 pacote.Name = nome
 limparModelo(pacote)
 pacote:SetAttribute("AssetId", num);pacote:SetAttribute("CatalogoDono",p.UserId)
 pacote.Parent = pasta
 print("[OrdemP] Model importado: " .. nome)
 return true
end
local function arquivarFonte(fonte,pista)
 local nome=fonte.Name
 local novo="__NX_"..HttpService:GenerateGUID(false)
 fonte:SetAttribute("CatalogoOculto",true)
 fonte:SetAttribute("NomeCatalogoOriginal",nome)
 fonte.Name=novo
 -- Mantem as copias fisicas e o examinador apontando para a fonte arquivada.
 for _,m in ipairs(pecasFolder:GetChildren()) do
  if m:GetAttribute("Tipo")=="obj" and (m:GetAttribute("Pista")==true)==pista and m:GetAttribute("TokenName")==nome then m:SetAttribute("TokenName",novo) end
 end
 if pista then
  for _,bd in pairs(boards) do for _,v in ipairs(bd.pistas or {}) do if v.modelo==nome then v.modelo=novo end end end
 end
 return novo
end
-- V1.1: cada usuario ve apenas os modelos que ele mesmo importou (o Mestre ve todos).
local function listaObjetos(p)
	local out = {}
	local pasta = pastaObjetos()
	if not pasta then return out end
 local mestre=ehMestre(p)
	for _, c in ipairs(pasta:GetChildren()) do
		if (c:IsA("Model") or c:IsA("BasePart")) and c:GetAttribute("CatalogoOculto")~=true then
   if mestre or tonumber(c:GetAttribute("CatalogoDono"))==p.UserId then table.insert(out, c.Name) end
		end
	end
	table.sort(out)
	return out
end
-- V1.1: o Mestre decide se um modelo importado pode ser usado/copiado por outro usuario.
local function podeUsarModelo(p,original)
 if ehMestre(p) then return true end
 return tonumber(original:GetAttribute("CatalogoDono"))==p.UserId
end

--==============================================================
-- PECAS
--==============================================================
local function parte(nome, tamanho)
	local p = Instance.new("Part")
	p.Name = nome
	p.Size = tamanho
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = true
	p.CastShadow = false
	p.Transparency = 1
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	return p
end

local sincronizarColisao=function() end
local function aplicar(m)
	local corpo = m:FindFirstChild("Corpo")
	local base = m:FindFirstChild("Base")
	if not (corpo and base) then return end

	local w = tonumber(m:GetAttribute("W")) or PECA_W
	local h = tonumber(m:GetAttribute("H")) or PECA_H
	local fx, fz = base.Position.X, base.Position.Z
	local fy = base.Position.Y + (m:GetAttribute("Invertido")==true and BASE_ALT/2 or -BASE_ALT/2)

	corpo.Size = Vector3.new(w, h, 0.4)
	corpo.CFrame = CFrame.new(fx, fy + PE + h / 2, fz)
	base.Shape=Enum.PartType.Cylinder
 base.Size=Vector3.new(BASE_ALT,BASE_TAM,BASE_TAM)
 base.CFrame = CFrame.new(fx, fy + (m:GetAttribute("Invertido")==true and -BASE_ALT/2 or BASE_ALT/2), fz)*CFrame.Angles(0,0,math.pi/2+(m:GetAttribute("Invertido")==true and math.pi or 0))
 corpo.CanCollide=false
	-- o pe SEMPRE colide (mesmo escondido): e ele que segura o token de pe
	base.CanCollide = COLIDE and m:GetAttribute("Tipo")~="obj" and m:GetAttribute("CenaSemColisao")~=true
	base.CanQuery = false
	base.CanTouch = false
	base.Transparency = 1
	-- corpo reto; "Deitado" deita o token de imagem no chao
	local roll=m:GetAttribute("Invertido")==true and math.pi or 0
 local yawRad=math.rad(tonumber(m:GetAttribute("RotacaoY")) or 0)
 if m:GetAttribute("Deitado")==true and m:GetAttribute("Tipo")~="obj" then
  corpo.CFrame = CFrame.new(fx, fy + PE + 0.04, fz)*CFrame.Angles(0,yawRad,0)*CFrame.Angles(math.pi/2,0,0)
 else
  corpo.CFrame = CFrame.new(fx, fy + (m:GetAttribute("Invertido")==true and -1 or 1)*(PE + corpo.Size.Y / 2), fz)*CFrame.Angles(0,yawRad,roll)
 end
 -- Inversao usa apoio no teto: disco colidente acima da imagem.
 -- Corpo e imagem descem a partir da face inferior do teto.
 base:SetAttribute("Invertido",m:GetAttribute("Invertido")==true)
 sincronizarColisao(m)
end

local function contarDo(p)
	local n = 0
	for _, m in ipairs(pecasFolder:GetChildren()) do
		if m:IsA("Model") and m:GetAttribute("Dono") == p.UserId then
			n = n + 1
		end
	end
	return n
end

-- monta a peca (usado ao vivo e ao carregar do DataStore)
local function montar(tipo, valor, pos, w, h, revelado, luz, dono)
	seq = seq + 1
	local m = Instance.new("Model")
	m.Name = "Peca_" .. seq

	local base = parte("Base", Vector3.new(BASE_ALT, BASE_TAM, BASE_TAM))
	base.Shape=Enum.PartType.Cylinder
 base.CFrame = CFrame.new(pos.X, pos.Y + BASE_ALT / 2, pos.Z)*CFrame.Angles(0,0,math.pi/2)
	base.CanQuery = false
	base.Parent = m

	local corpo = parte("Corpo", Vector3.new(w, h, 0.4))
	corpo.CFrame = CFrame.new(pos.X, pos.Y + PE + h / 2, pos.Z)
	corpo.Parent = m

	m.PrimaryPart = corpo
	m:SetAttribute("Tipo", tipo)
	if tipo == "obj" then
		m:SetAttribute("TokenName", tostring(valor))
	else
		m:SetAttribute("ImageId", tostring(valor))
	end
	m:SetAttribute("Invertido",false)
 m:SetAttribute("RotacaoInicial",0)
 m:SetAttribute("RotacaoY",0)
 m:SetAttribute("BaseAlt",BASE_ALT)
 m:SetAttribute("W", w)
	m:SetAttribute("H", h)
	m:SetAttribute("Revelado", revelado == true)
	m:SetAttribute("Luz", luz == true)
	m:SetAttribute("Dono", tonumber(dono) or 0)
	m.Parent = pecasFolder

	aplicar(m)
	return m
end

local function contarCategoria(categoria)
	local n = 0
	for _, m in ipairs(pecasFolder:GetChildren()) do
		if m:IsA("Model") then
			local obj = m:GetAttribute("Tipo")=="obj"
			local pista = m:GetAttribute("Pista")==true
			if categoria=="token" then
				if not obj then n=n+1 end
			elseif categoria=="pista" then
				if obj and pista then n=n+1 end
			else
				if obj and not pista then n=n+1 end
			end
		end
	end
	return n
end
local function criarPeca(p, tipo, valor, pos, w, h)
	if #pecasFolder:GetChildren() >= LIMITE_TOTAL then return nil end
	local categoria=(tipo=="obj") and (pastaPistas():FindFirstChild(tostring(valor)) and "pista" or "modelo") or "token"
	local teto=(categoria=="token") and LIMITE_TOKENS or (categoria=="pista" and LIMITE_PISTAS or LIMITE_MODELOS)
	if contarCategoria(categoria) >= teto then return nil end
	if contarDo(p) >= LIMITE_JOGADOR then return nil end
	local m = montar(tipo, valor, pos, w, h, false, false, p.UserId)
 m:SetAttribute("MovimentoLivre",ehMestre(p))
	mudou = true
	return m
end

local function posicaoOk(pos)
	if typeof(pos) ~= "Vector3" then return nil end
	if pos.X ~= pos.X or pos.Y ~= pos.Y or pos.Z ~= pos.Z or math.abs(pos.X)==math.huge or math.abs(pos.Y)==math.huge or math.abs(pos.Z)==math.huge then return nil end
	return pos
end

local function tamanhoOk(v)
	v = tonumber(v)
	if not v or v ~= v then return nil end
	return math.clamp(v, TAM_MIN, TAM_MAX)
end

local avisoTipo = false
local function pecaDoCliente(p, m)
	if typeof(m) ~= "Instance" then
		if not avisoTipo then
			avisoTipo = true
			warn("[OrdemP] acao recusada: veio " .. typeof(m) .. " no lugar da peca - o cliente precisa mandar o Model")
		end
		return nil
	end
	if not m:IsA("Model") then return nil end
	if m.Parent ~= pecasFolder then return nil end
	return m
end

--==============================================================
-- SALVAR / CARREGAR
--==============================================================
local store, temStore = nil, false
pcall(function()
	store = NexoraContexto.store("tokens")
	temStore = store ~= nil
end)

local function serializarPecas()
	local lista = {}
	for _, m in ipairs(pecasFolder:GetChildren()) do
		if m:IsA("Model") then
			local base = m:FindFirstChild("Base")
			if base then
				table.insert(lista, {
					t = m:GetAttribute("Tipo") or "img",
					v = m:GetAttribute("ImageId") or m:GetAttribute("TokenName") or "",
					x = base.Position.X,
					y = base.Position.Y + (m:GetAttribute("Invertido")==true and BASE_ALT/2 or -BASE_ALT/2),
					z = base.Position.Z,
					w = tonumber(m:GetAttribute("W")) or PECA_W,
					h = tonumber(m:GetAttribute("H")) or PECA_H,
     profundidade=tonumber(m:GetAttribute("D")),
     token={id=m:GetAttribute("TokenDefId"),nome=m:GetAttribute("NomeToken"),frente1=m:GetAttribute("frente1"),costas1=m:GetAttribute("costas1"),frente2=m:GetAttribute("frente2"),costas2=m:GetAttribute("costas2")},
     aparencia=m:GetAttribute("Aparencia") or 1,invertido=m:GetAttribute("Invertido")==true,
     deitado=m:GetAttribute("Deitado")==true,
     rotacaoInicial=m:GetAttribute("RotacaoInicial") or m:GetAttribute("RotacaoY") or 0,
     rotacao=tonumber(m:GetAttribute("RotacaoY")) or 0,
     livre=m:GetAttribute("MovimentoLivre")==true,colisao=m:GetAttribute("Colisao")==true,travado=m:GetAttribute("Travado")==true,semColisao=m:GetAttribute("CenaSemColisao")==true,
     pista=m:GetAttribute("Pista")==true,pistaId=m:GetAttribute("PistaId"),
					r = m:GetAttribute("Revelado") == true,
					l = m:GetAttribute("Luz") == true,
					d = tonumber(m:GetAttribute("Dono")) or 0,
				})
			end
		end
	end
	return lista
end

local function regrasCenas()
 local mod=script.Parent:FindFirstChild("CenaRegras")
 if not mod or not mod:IsA("ModuleScript") then return nil end
 local ok,r=pcall(require,mod);return ok and r or nil
end
local function salvarFonteCena(m)
 if m:GetAttribute("NexoraCenaFonte")~=true then return nil end
 local r=regrasCenas();if not r then return nil end
 local ok,nodes=pcall(r.capture,{m});return ok and nodes or nil
end
local function restaurarFonteCena(v,parent)
 local r=regrasCenas();if not r then return false end
 local ok,roots=pcall(r.build,v.nodes)
 if not ok or #roots~=1 then return false end
 local m=roots[1];m.Name=v.nome;m:SetAttribute("NexoraCenaFonte",true);m:SetAttribute("CatalogoOculto",true);m.Parent=parent;return true
end
local ultimoSalve = 0
local savingTokens=false
local function salvar(agora)
 if savingTokens then mudou=true;return end
 if remotes:GetAttribute("CenaCarregando")==true then return end
	if not temStore then return end
	if not agora and not mudou then return end
	if not agora and os.clock() - ultimoSalve < NexoraConfig.AutoSaveSeconds then return end
	mudou = false
	ultimoSalve = os.clock()

 savingTokens=true
 local pending={}
 local batch={SetAsync=function(_,key,value)
  pending["tokens:"..key]=require(script.Parent.CenasArmazenamento).prepare(NexoraContexto.room.id,value)
 end}
 local ok,err=pcall(function()

		batch:SetAsync("tabuleiro"..PLACE_NS, { v = 2, pecas = serializarPecas() })
  local catalogo={};for _,m in ipairs(pastaPistas():GetChildren()) do
   local nodes=salvarFonteCena(m)
   if nodes then table.insert(catalogo,{nome=m.Name,nodes=nodes})
   elseif m:GetAttribute("ImagemPista")==true then
    table.insert(catalogo,{nome=m.Name,oculto=m:GetAttribute("CatalogoOculto")==true,imagem=true,frente=m:GetAttribute("Frente"),tras=m:GetAttribute("Tras")})
   else local id=tonumber(m:GetAttribute("AssetId"));if id then table.insert(catalogo,{nome=m.Name,id=id,oculto=m:GetAttribute("CatalogoOculto")==true}) end end
  end
  batch:SetAsync("catalogoPistas",catalogo)
  local modelos={};for _,m in ipairs(pastaObjetos():GetChildren()) do
   local nodes=salvarFonteCena(m)
   local id=tonumber(m:GetAttribute("AssetId"));if nodes then table.insert(modelos,{nome=m.Name,nodes=nodes}) elseif id then table.insert(modelos,{nome=m.Name,id=id,dono=m:GetAttribute("CatalogoDono"),oculto=m:GetAttribute("CatalogoOculto")==true}) end
  end
  batch:SetAsync("catalogoModelos",modelos)
 batch:SetAsync("boards", boards)

 end)
 if ok then ok,err=pcall(NexoraContexto.commitMany,pending) end
 savingTokens=false
 if not ok then mudou=true;warn("[Nexora] Tabuleiro nao salvo; revisao anterior preservada: "..tostring(err)) end

end

local function reconstruir(it,semColisao)
 if type(it)~="table" then return nil end
 	local pos = Vector3.new(tonumber(it.x) or 0, tonumber(it.y) or 0, tonumber(it.z) or 0)
 	local tipo = (it.t == "obj") and "obj" or "img"
 	local w = tonumber(it.w) or PECA_W
 	local h = tonumber(it.h) or PECA_H
 	local m=montar(tipo, it.v or "", pos, w, h, it.r == true, it.l == true, tonumber(it.d) or 0)
   m:SetAttribute("CenaSemColisao",false)
   m:SetAttribute("MovimentoLivre",it.livre==true);m:SetAttribute("Colisao",not semColisao and it.colisao==true);m:SetAttribute("Travado",it.travado==true)
   if it.profundidade then m:SetAttribute("D",tonumber(it.profundidade)) end
   m:SetAttribute("Invertido",it.invertido==true)
   m:SetAttribute("Deitado",it.deitado==true)
   if it.invertido==true then local base=m:FindFirstChild("Base");base.CFrame=CFrame.new(pos.X,pos.Y-BASE_ALT/2,pos.Z)*CFrame.Angles(0,0,math.pi/2) end
   m:SetAttribute("RotacaoY",(tonumber(it.rotacao) or 0)%360)
   m:SetAttribute("RotacaoInicial",(tonumber(it.rotacaoInicial) or tonumber(it.rotacao) or 0)%360)
   if it.pista==true then m:SetAttribute("Pista",true);m:SetAttribute("PistaId",it.pistaId);m:SetAttribute("Revelado",true) end
   if tipo=="img" then
    local t=type(it.token)=="table" and validarToken(it.token) or nil
    if t then t.id=it.token.id;atributosToken(m,t)
    else atributosToken(m,{nome="Token antigo",frente1=it.v,costas1=it.v}) end
    if it.aparencia==2 and m:GetAttribute("frente2") and m:GetAttribute("costas2") then m:SetAttribute("Aparencia",2) end
   end
   aplicar(m)
 return m
end

local function carregar()
	if not temStore then
		print("[OrdemP] TokenServer: DataStore desligado (nao vai salvar)")
		return
	end

	-- Restaura as fontes antes das pecas para os clientes nao perderem a geometria.
 local okmods,mods=pcall(function() return store:GetAsync("catalogoModelos") end)
 if not okmods then error("Falha de leitura catalogoModelos; salvamento bloqueado.") end
 if okmods and type(mods)=="table" then
  for i,v in ipairs(mods) do
   if i>300 then break end
   if type(v)=="table" and type(v.nome)=="string" and type(v.nodes)=="table" and not pastaObjetos():FindFirstChild(v.nome) then
    if not restaurarFonteCena(v,pastaObjetos()) then error("Fonte de modelo nao pode ser restaurada.") end
   elseif type(v)=="table" and type(v.nome)=="string" and tonumber(v.id) and not pastaObjetos():FindFirstChild(v.nome) then
    local loaded,model=carregarAsset(tonumber(v.id))
    if loaded and model then limparModelo(model);model.Name=v.nome;model:SetAttribute("AssetId",tonumber(v.id));model:SetAttribute("CatalogoDono",tonumber(v.dono));model:SetAttribute("CatalogoOculto",v.oculto==true);model.Parent=pastaObjetos() else error("Asset de modelo indisponivel; revisao preservada.") end
   end
  end
 end
 local okcat,cat=pcall(function() return store:GetAsync("catalogoPistas") end)
 if not okcat then error("Falha de leitura catalogoPistas; salvamento bloqueado.") end
 if okcat and type(cat)=="table" then
  for i,v in ipairs(cat) do
   if i>300 then break end
   if type(v)=="table" and type(v.nome)=="string" and type(v.nodes)=="table" and not pastaPistas():FindFirstChild(v.nome) then
    if not restaurarFonteCena(v,pastaPistas()) then error("Fonte de pista nao pode ser restaurada.") end
   elseif type(v)=="table" and type(v.nome)=="string" and #v.nome<=48 and v.imagem==true and not pastaPistas():FindFirstChild(v.nome) then
    local f,t=normalizar(v.frente),normalizar(v.tras)
    if f and t then f=resolverImagem(f);t=resolverImagem(t);local m=criarPistaImagem(v.nome,f,t);if m then m:SetAttribute("CatalogoOculto",v.oculto==true);m.Parent=pastaPistas() end end
   elseif type(v)=="table" and type(v.nome)=="string" and #v.nome<=48 and tonumber(v.id) and not pastaPistas():FindFirstChild(v.nome) then
    local ok,model=carregarAsset(tonumber(v.id))
    if ok and model then
     limparPista(model)
     model.Name=v.nome;model:SetAttribute("CatalogoOculto",v.oculto==true);model:SetAttribute("AssetId",tonumber(v.id));model:SetAttribute("Pista",true);model.Parent=pastaPistas()
    else error("Pista nao pode ser recarregada: "..v.nome) end
   end
  end
 end
 local ok, dados = pcall(function() return store:GetAsync("tabuleiro"..PLACE_NS) end)
 if not ok then error("Falha de leitura tabuleiro; salvamento bloqueado.") end
	if ok and type(dados) == "table" and type(dados.pecas) == "table" then
		for _, it in ipairs(dados.pecas) do reconstruir(it) end
	end

 local ok2, bd = pcall(function() return store:GetAsync("boards") end)
 if not ok2 then error("Falha de leitura boards; salvamento bloqueado.") end
	if ok2 and type(bd) == "table" then
		for k, v in pairs(bd) do
			if type(v) == "table" and type(k) == "string" then
				boards[k] = {
					extras = (type(v.extras) == "table") and v.extras or {},
     tokens = {},
					pastas = (type(v.pastas) == "table") and v.pastas or {},
     cores=type(v.cores)=="table" and v.cores or {},pistas=type(v.pistas)=="table" and v.pistas or {},
					mapa = (type(v.mapa) == "table") and v.mapa or {},
				}
    for _,t in ipairs(type(v.tokens)=="table" and v.tokens or {}) do
     local clean=validarToken(t)
     if clean and type(t.id)=="string" and #boards[k].tokens<LIMITE_TOKENS then clean.id=t.id;table.insert(boards[k].tokens,clean) end
    end
   end
  end
 end

 mudou = false
end

--==============================================================
-- DADOS PARA O CLIENTE
--==============================================================
local function dadosDe(p)
	local b = boardDe(p)
	return {
		papel = p:GetAttribute("NexoraPapel"),
		id = p.UserId,
		imagens = {},
  tokens = b.tokens,
		extras = b.extras,
		pastas = b.pastas,
		mapa = b.mapa,
  pistas = ehMestre(p) and b.pistas or {},
  cores = b.cores,
		objetos = listaObjetos(p),
	}
end

local function avisar(p)
	if p and p.Parent then
		pcall(function() pecaAviso:FireClient(p, dadosDe(p)) end)
	end
end

-- Colisoes opt-in: somente os modelos ativados bloqueiam o arrasto.
local colisoes=pastaEm(workspace,"NexoraColisoes")
local cacheColisao={}
local preparandoColisao={}
local meshColisao=require(script.Parent:WaitForChild("MeshRegras"))
sincronizarColisao=function(m)
 local v=cacheColisao[m]
 if m:GetAttribute("Colisao")~=true or m:GetAttribute("Tipo")~="obj" then
  preparandoColisao[m]=nil
  if v then v.clone:Destroy();cacheColisao[m]=nil end
  return
 end
 if not v then
  if preparandoColisao[m] then return end
  local lib=m:GetAttribute("Pista")==true and pastaPistas() or pastaObjetos()
  local source=lib:FindFirstChild(tostring(m:GetAttribute("TokenName") or ""))
  if not source then return end
  local marker={};preparandoColisao[m]=marker
  local clone=source:Clone()
  if clone:IsA("BasePart") then local wrap=Instance.new("Model");clone.Parent=wrap;wrap.PrimaryPart=clone;clone=wrap end
  -- Medir antes de remover auxiliares: conserva a escala/pivot do visual.
  local ok,cf,size=pcall(function() return clone:GetBoundingBox() end)
  if not ok or size.X<=0 then clone:Destroy();preparandoColisao[m]=nil;return end
  v={clone=clone,size=size,scale=clone:GetScale(),offset=cf:ToObjectSpace(clone:GetPivot()),rot=cf.Rotation}
  local ready,err=pcall(function()
   for _,o in ipairs(clone:GetDescendants()) do
    if o:IsA("BasePart") then
     local solid=o:GetAttribute("NexoraColisaoParte")
     -- Catalogos antigos foram limpos sem guardar CanCollide: nunca tornar
     -- um auxiliar transparente em uma caixa bloqueando o predio inteiro.
     if solid==nil then solid=o.Transparency<1 end
     if solid then o=meshColisao.collisionPart(o) end
     o.Anchored=true;o.Transparency=1;o.CanCollide=solid;o.CanTouch=false;o.CanQuery=solid
    elseif o:IsA("LuaSourceContainer") or o:IsA("Decal") or o:IsA("Texture") or o:IsA("LayerCollector") or o:IsA("ParticleEmitter") or o:IsA("Trail") or o:IsA("Beam") or o:IsA("Light") or o:IsA("Sound") or o:IsA("ClickDetector") or o:IsA("ProximityPrompt") then o:Destroy() end
   end
  end)
  if preparandoColisao[m]~=marker or not m.Parent or m:GetAttribute("Colisao")~=true then clone:Destroy();return end
  preparandoColisao[m]=nil
  if not ready then
   clone:Destroy();m:SetAttribute("Colisao",false)
   warn("[Nexora] Colisao nao ativada; nenhuma caixa substituta foi criada. "..tostring(err))
   local owner=Players:GetPlayerByUserId(tonumber(m:GetAttribute("Dono")) or 0)
   if owner then pecaAviso:FireClient(owner,{erro="Nao foi possivel preparar a colisao detalhada deste modelo. Confira as permissoes da malha no Roblox."}) end
   return
  end
  clone.PrimaryPart=nil;clone.WorldPivot=cf*v.offset
  clone.Name="Colisao_"..m.Name;clone.Parent=colisoes;cacheColisao[m]=v
 end
 local base=m:FindFirstChild("Base");if not base then return end
 local factor=(tonumber(m:GetAttribute("W")) or v.size.X)/v.size.X
 v.clone:ScaleTo(v.scale*factor)
 local pe=base.Position+Vector3.new(0,m:GetAttribute("Invertido")==true and BASE_ALT/2 or -BASE_ALT/2,0)
 local box=CFrame.new(pe+Vector3.new(0,v.size.Y*factor/2,0))*CFrame.Angles(0,math.rad(tonumber(m:GetAttribute("RotacaoY")) or 0),0)*v.rot
 v.clone:PivotTo(box*CFrame.new(v.offset.Position*factor)*v.offset.Rotation)
end
pecasFolder.ChildRemoved:Connect(function(m)
 preparandoColisao[m]=nil
 local v=cacheColisao[m];if v then v.clone:Destroy();cacheColisao[m]=nil end
end)
-- Sonda invisivel reutilizada. GetPartsInPart testa a geometria ocupada,
-- ao contrario de GetPartBoundsInBox, que fecha portas/buracos de meshes.
local sondaColisao=Instance.new("Part")
sondaColisao.Name="NexoraSondaColisao";sondaColisao.Anchored=true
sondaColisao.Transparency=1;sondaColisao.CanCollide=false;sondaColisao.CanTouch=false;sondaColisao.CanQuery=false
sondaColisao.CastShadow=false;sondaColisao.Parent=workspace
local grid={}
function grid:params(m)
 local list={}
 for owner,v in pairs(cacheColisao) do if owner~=m and owner.Parent then table.insert(list,v.clone) end end
 local rp=RaycastParams.new();rp.FilterType=Enum.RaycastFilterType.Include;rp.FilterDescendantsInstances=list;rp.RespectCanCollide=true
 local op=OverlapParams.new();op.FilterType=Enum.RaycastFilterType.Include;op.FilterDescendantsInstances=list;op.RespectCanCollide=true
 return rp,op,#list
end
function grid:volume(m,p,w,h,d)
 local obj=m:GetAttribute("Tipo")=="obj"
 local size=obj and Vector3.new(w or tonumber(m:GetAttribute("W")) or 2.6,h or tonumber(m:GetAttribute("H")) or 3.8,d or tonumber(m:GetAttribute("D")) or 2.6) or Vector3.new(.6,tonumber(m:GetAttribute("H")) or 3.8,.3)
 local center=p+Vector3.new(0,(m:GetAttribute("Invertido")==true and -1 or 1)*(size.Y/2+.035),0)
 return CFrame.new(center)*CFrame.Angles(0,math.rad(tonumber(m:GetAttribute("RotacaoY")) or 0),0),size
end
function grid:livre(m,p,w,h,d)
 local _,op,n=self:params(m);if n==0 then return true end
 local cf,size=self:volume(m,p,w,h,d)
 sondaColisao.CFrame=cf;sondaColisao.Size=size
 return #workspace:GetPartsInPart(sondaColisao,op)==0
end
function grid:superficie(x,z,y,up)
 local rp=RaycastParams.new();rp.FilterType=Enum.RaycastFilterType.Exclude
 local list={pecasFolder,pastaObjetos(),pastaPistas(),colisoes}
 for _,p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(list,p.Character) end end
 rp.FilterDescendantsInstances=list;rp.RespectCanCollide=false;rp.IgnoreWater=false
 local hit=workspace:Raycast(Vector3.new(x,y+(up and .1 or -.1),z),Vector3.new(0,up and 12000 or -12000,0),rp)
 if hit then return hit.Position end
 return nil
end
function grid:teto(x,z,y) return self:superficie(x,z,y,true) end
function grid:destino(m,p) return posicaoOk(p) end
function grid:segmento(m,a,b)
 local rp,_,n=self:params(m);if n==0 then return true end
 local delta=b-a;if delta.Magnitude<.001 then return self:livre(m,b) end
 local walked=0
 while walked<delta.Magnitude do
  local distance=math.min(512,delta.Magnitude-walked)
  local cf,size=self:volume(m,a+delta.Unit*walked)
  local hit=workspace:Blockcast(cf,size,delta.Unit*distance,rp)
  if hit then return false end
  walked=walked+distance
 end
 return self:livre(m,b)
end
function grid:avancar(m,a,b)
 if self:segmento(m,a,b) then return b end
 local low,high=0,1
 for i=1,12 do local mid=(low+high)/2;if self:segmento(m,a,a+(b-a)*mid) then low=mid else high=mid end end
 return a+(b-a)*math.max(0,low-.002)
end
local function cabe(m,w,h)
 local base=m:FindFirstChild("Base");if not base then return false end
 local pe=base.Position+Vector3.new(0,m:GetAttribute("Invertido")==true and BASE_ALT/2 or -BASE_ALT/2,0)
 local oldW=tonumber(m:GetAttribute("W")) or 2.6
 local d=(tonumber(m:GetAttribute("D")) or oldW)*((w or oldW)/oldW)
 return grid:livre(m,pe,w,h,d)
end
local function spawnSeguro(p,tipo,valor,pos,w,h,profundidade)
 local m=criarPeca(p,tipo,valor,pos,w,h)
 if not m then return nil end
 if profundidade then m:SetAttribute("D",profundidade) end
 local dest=pos
 local base=m:FindFirstChild("Base")
 base.CFrame=CFrame.new(dest.X,dest.Y+BASE_ALT/2,dest.Z)*CFrame.Angles(0,0,math.pi/2)
 aplicar(m);return m
end

-- Pedidos de colocacao: nunca cria a peca antes da decisao do Mestre.
local pedidos={}
local ordemPedidos=0
local function snapshotPedidos()
 local out={}
 for id,r in pairs(pedidos) do
  if os.clock()-r.instante<120 and r.p.Parent then
   table.insert(out,{id=id,usuario=r.p.Name,nome=r.nome,tipo=r.acao=="spawn" and "TOKEN" or "MODELO",ordem=r.ordem})
  else pedidos[id]=nil end
 end
 table.sort(out,function(a,b) return a.ordem<b.ordem end)
 return out
end
local function atualizarPedidos()
 local data=snapshotPedidos()
 for _,pl in ipairs(Players:GetPlayers()) do if ehMestre(pl) then pedidosEvento:FireClient(pl,data) end end
end
pedidosDados.OnServerInvoke=function(p)
 if not NexoraContexto.authorize(p) then return {erro="Sala nao autorizada."} end return ehMestre(p) and snapshotPedidos() or {} end
local function colocar(p,acao,a,b,c)
 if not p.Parent or not p:GetAttribute("NexoraPapel") then return end
 if acao=="spawn" then
  local t=encontrarToken(p,a);local pos=posicaoOk(b)
  if not t or not pos then return end
  local m=spawnSeguro(p,"img",t.frente1,pos,PECA_W,PECA_H)
  if m then
   atributosToken(m,t)
   local yaw=tonumber(c)
   if yaw and yaw==yaw and math.abs(yaw)<math.huge then m:SetAttribute("RotacaoY",yaw%360);m:SetAttribute("RotacaoInicial",yaw%360) end
   aplicar(m)
  end
  avisar(p);return
 end

	if acao == "spawnToken" then
		local nome = tostring(a or "")
		local pos = posicaoOk(b)
		local pasta = pastaObjetos()
		if not (pos and pasta) then return end
		if not pasta:FindFirstChild(nome) then return end
  if not pasta:FindFirstChild(nome):IsA("BasePart") and not pasta:FindFirstChild(nome):FindFirstChildWhichIsA("BasePart",true) then return end
		local original=pasta:FindFirstChild(nome)
  if original:GetAttribute("CatalogoOculto")==true then return end
  if not podeUsarModelo(p,original) then pecaAviso:FireClient(p,{erro="Este modelo pertence ao Mestre."});return end
  local ok,cf,size=pcall(function() if original:IsA("BasePart") then return original.CFrame,original.Size end return original:GetBoundingBox() end)
  local m=spawnSeguro(p,"obj",nome,pos,ok and size.X or PECA_W,ok and size.Y or PECA_H,ok and size.Z or nil)
  if m and ok then m:SetAttribute("D",size.Z) end
		avisar(p)
		return
	end

end
local function solicitar(p,acao,a,pos,yaw)
 if posicaoOk(pos) then colocar(p,acao,a,pos,yaw) end
end
Players.PlayerRemoving:Connect(function(p)
 for id,r in pairs(pedidos) do if r.p==p then pedidos[id]=nil end end
 atualizarPedidos()
end)
Players.PlayerAdded:Connect(function(p)
 p:GetAttributeChangedSignal("NexoraPapel"):Connect(atualizarPedidos)
end)
--==============================================================
-- ACOES
--==============================================================
pecaControl.OnServerEvent:Connect(function(p, acao, a, b, c)
 if not NexoraContexto.authorize(p) then return end
 if remotes:GetAttribute("CenaCarregando")==true then return end
	if type(acao) ~= "string" then return end

 if acao=="papel" then return end -- rota legada definitivamente desativada

	if not p:GetAttribute("NexoraPapel") then return end

 if acao=="addModel" then
  if type(a)~="table" or type(a.nome)~="string" then return end
  local nome=a.nome:match("^%s*(.-)%s*$")
  local num=tonumber(tostring(a.id or ""):match("(%d+)"))
  local function erro(txt) pecaAviso:FireClient(p,{erro=txt,modeloErro=true}) end
  if nome=="" or #nome>80 or not num then erro("Informe nome de ate 80 bytes e ID valido.");return end
  local pasta=pastaObjetos()
  if pasta:FindFirstChild(nome) then erro("Ja existe um modelo com esse nome.");return end
  local ok,info=pcall(function() return game:GetService("MarketplaceService"):GetProductInfo(num) end)
  if ok and info and info.AssetTypeId~=Enum.AssetType.Model.Value then erro("Use o ID de um modelo 3D da Creator Store.");return end
  local certo,pacote=carregarAsset(num)
  if not certo or not pacote then erro("Ative Allow Loading Third Party Assets nas configuracoes da experiencia para modelos publicos gratuitos; assets privados exigem permissao.");return end
  limparModelo(pacote)
  if not pacote:FindFirstChildWhichIsA("BasePart",true) then pacote:Destroy();erro("Modelo sem partes 3D.");return end
  if pasta:FindFirstChild(nome) then pacote:Destroy();erro("Nome ja utilizado.");return end
  pacote.Name=nome;pacote:SetAttribute("AssetId",num);pacote:SetAttribute("CatalogoDono",p.UserId);pacote.Parent=pasta;mudou=true
  local d=dadosDe(p);d.modeloOk=nome;pecaAviso:FireClient(p,d)
  for _,pl in ipairs(Players:GetPlayers()) do if pl~=p then avisar(pl) end end
  return
 end
 if acao=="addToken" then
  local t,erro=validarToken(a)
  if not t then pecaAviso:FireClient(p,{erro=erro,cadastroErro=true});return end
  for _,k in ipairs({"frente1","costas1","frente2","costas2"}) do if t[k] then t[k]=resolverImagem(t[k]) end end
  local bd=boardDe(p)
  if #bd.tokens>=LIMITE_TOKENS then pecaAviso:FireClient(p,{erro="Limite de tokens do tabuleiro atingido.",cadastroErro=true});return end
  t.id="TOK_"..HttpService:GenerateGUID(false)
  table.insert(bd.tokens,t);mudou=true
  local d=dadosDe(p);d.cadastroOk=t.id;pecaAviso:FireClient(p,d);return
 end
 if acao=="deleteToken" then
  local bd=boardDe(p)
  local t=encontrarToken(p,a)
  if not t then return end
  -- Apenas o catalogo pessoal: copias colocadas no mapa ficam intactas.
  for i,v in ipairs(bd.tokens) do if v.id==t.id then table.remove(bd.tokens,i);break end end
  bd.mapa[t.id]=nil;mudou=true;avisar(p);return
 end
 if acao=="deleteModel" then
  if type(a)~="string" then return end
  local fonte=pastaObjetos():FindFirstChild(a)
  if not fonte then return end
  local dono=tonumber(fonte:GetAttribute("CatalogoDono"))
  if not ehMestre(p) and dono~=p.UserId then pecaAviso:FireClient(p,{erro="Somente o dono ou o Mestre apaga este modelo."});return end
  -- Fonte permanece oculta para reconstruir copias ja colocadas no mapa.
  arquivarFonte(fonte,false)
  mudou=true
  for _,pl in ipairs(Players:GetPlayers()) do avisar(pl) end
  return
 end
 if acao=="spawn" or acao=="spawnToken" then solicitar(p,acao,a,b,c);return end
 if acao=="limparMapa" then
  if not ehMestre(p) or a~=true then return end
  for pl in pairs(selecionados) do liberar(pl) end
  for _,m in ipairs(pecasFolder:GetChildren()) do if m:IsA("Model") then m:Destroy() end end
  pedidos={};atualizarPedidos();mudou=true;salvar(true)
  for _,pl in ipairs(Players:GetPlayers()) do avisar(pl) end
  return
 end
 if acao=="aparencia" or acao=="inverter" then
  local m=pecaDoCliente(p,a)
  if not m or m:GetAttribute("Tipo")~="img" or not podeMexer(p,m) or selecionados[p]~=m or m:GetAttribute("SelecionadorId")~=p.UserId then return end
  if acao=="aparencia" then
   if b~=1 and b~=2 then return end
   if b==2 and (not m:GetAttribute("frente2") or not m:GetAttribute("costas2")) then pecaAviso:FireClient(p,{erro="Este token nao possui aparencia 2."});return end
   m:SetAttribute("Aparencia",b)
  else
   local base=m:FindFirstChild("Base");if not base then return end
   if m:GetAttribute("Deitado")==true then m:SetAttribute("Deitado",false) end -- inverter volta a pe
   local anterior=m:GetAttribute("Invertido")==true
   local anchor=base.Position+Vector3.new(0,anterior and BASE_ALT/2 or -BASE_ALT/2,0)
   local surface
   if anterior then
    surface=grid:superficie(anchor.X,anchor.Z,anchor.Y,false)
   else surface=grid:teto(anchor.X,anchor.Z,anchor.Y+0.1,150) end
   if not surface then pecaAviso:FireClient(p,{erro=anterior and "Nenhum piso abaixo para restaurar o token." or "Nenhum teto valido acima do token (ate 150 studs)."});return end
   local invertido=not anterior
   m:SetAttribute("Invertido",invertido)
   local dest=Vector3.new(surface.X,surface.Y+(invertido and -.03 or .03),surface.Z)
   if not grid:livre(m,dest) then m:SetAttribute("Invertido",anterior);pecaAviso:FireClient(p,{erro="Sem espaco livre nesse apoio."});return end
   movimentacoes[p]=nil
   base.CFrame=CFrame.new(dest.X,dest.Y+(invertido and -BASE_ALT/2 or BASE_ALT/2),dest.Z)*CFrame.Angles(0,0,math.pi/2)
   aplicar(m)
  end
  mudou=true;return
 end

 -- V1 Oficial: X deita o token de imagem no chao (alterna).
 if acao=="deitar" then
  local m=pecaDoCliente(p,a)
  if not m or m:GetAttribute("Tipo")~="img" then pecaAviso:FireClient(p,{erro="Deitar vale para tokens de imagem."});return end
  if m:GetAttribute("Travado")==true or not podeMexer(p,m) or m:GetAttribute("SelecionadorId")~=p.UserId then return end
  local deitado=not (m:GetAttribute("Deitado")==true)
  m:SetAttribute("Deitado",deitado)
  if deitado then m:SetAttribute("Invertido",false) end
  aplicar(m);mudou=true;return
 end
 -- V1 Oficial: Ctrl+C / Ctrl+V duplica o token de imagem selecionado ao lado.
 if acao=="duplicar" then
  local m=pecaDoCliente(p,a)
  if not m or m:GetAttribute("Tipo")~="img" or not podeMexer(p,m) then return end
  local base=m:FindFirstChild("Base");if not base then return end
  local w=tonumber(m:GetAttribute("W")) or PECA_W
  local h=tonumber(m:GetAttribute("H")) or PECA_H
  local origem=base.Position
  local function livre(x,z)
   for _,o in ipairs(pecasFolder:GetChildren()) do
    if o~=m and o:IsA("Model") then
     local b=o:FindFirstChild("Base")
     if b then local dx,dz=b.Position.X-x,b.Position.Z-z;if dx*dx+dz*dz < (w*0.8)*(w*0.8) then return false end end
    end
   end
   return true
  end
  local dest=nil
  for _,off in ipairs({Vector3.new(w+0.6,0,0),Vector3.new(-(w+0.6),0,0),Vector3.new(0,0,h+0.6),Vector3.new(0,0,-(h+0.6)),Vector3.new(w+0.6,0,h+0.6),Vector3.new(-(w+0.6),0,-(h+0.6))}) do
   local cand=posicaoOk(origem+off)
   if cand and livre(cand.X,cand.Z) then dest=cand;break end
  end
  if not dest then pecaAviso:FireClient(p,{erro="Sem espaco livre ao lado para colar a copia."});return end
  local valor=m:GetAttribute("ImageId") or ""
  local copia=spawnSeguro(p,"img",valor,dest,w,h)
  if not copia then pecaAviso:FireClient(p,{erro="Limite de tokens atingido."});return end
  for _,k in ipairs({"TokenDefId","NomeToken","frente1","costas1","frente2","costas2","Aparencia","frente","costas"}) do
   local v=m:GetAttribute(k);if v~=nil then copia:SetAttribute(k,v) end
  end
  local yaw=tonumber(m:GetAttribute("RotacaoY")) or 0
  copia:SetAttribute("RotacaoY",yaw);copia:SetAttribute("RotacaoInicial",yaw)
  copia:SetAttribute("Deitado",m:GetAttribute("Deitado")==true)
  copia:SetAttribute("Dono",p.UserId)
  aplicar(copia)
  avisar(p);return
 end

 if acao=="resize" or acao=="rotate" or acao=="turn" or acao=="inverter" then
  local m=pecaDoCliente(p,a)
  if m and m:GetAttribute("Travado")==true then return end
 end
 if acao=="move" then
  local m=pecaDoCliente(p,a);local pos=posicaoOk(b)
  if not m or not pos or m:GetAttribute("Travado")==true or not podeMexer(p,m,true) or m:GetAttribute("SelecionadorId")~=p.UserId then return end
  movimentacoes[p]={m=m,alvo=pos};mudou=true;return
 end
 if acao=="travar" then
  local m=pecaDoCliente(p,a)
  if not m or m:GetAttribute("Tipo")~="obj" or (not ehMestre(p) and not podeMexer(p,m,true)) then return end
  m:SetAttribute("Travado",not (m:GetAttribute("Travado")==true))
  -- Cancela inclusive movimento ja recebido antes do clique em Travar.
  for pl,estado in pairs(movimentacoes) do if estado.m==m then movimentacoes[pl]=nil end end
  mudou=true;return
 end
 if acao=="colisao" then
  local m=pecaDoCliente(p,a)
  if not m or m:GetAttribute("Tipo")~="obj" or not podeMexer(p,m,true) then return end
  m:SetAttribute("Colisao",not (m:GetAttribute("Colisao")==true));aplicar(m);mudou=true;return
 end

 if acao=="rotate" then
  local m=pecaDoCliente(p,a)
  if not m or m:GetAttribute("Tipo")~="obj" or not podeMexer(p,m) or m:GetAttribute("SelecionadorId")~=p.UserId then return end
  local old=tonumber(m:GetAttribute("RotacaoY")) or 0
  m:SetAttribute("RotacaoY",(old+90)%360)
  if not cabe(m) then
   m:SetAttribute("RotacaoY",old)
   pecaAviso:FireClient(p,{erro="Sem espaco para girar o Model."});return
  end
  mudou=true;return
 end

	if acao == "resize" then
		local m = pecaDoCliente(p, a)
		if not m then return end
		if not podeMexer(p, m) then return end
		local w = tamanhoOk(b)
		local h = tamanhoOk(c)
		if not (w and h) then return end
  if m:GetAttribute("SelecionadorId") ~= p.UserId then return end
  if m:GetAttribute("Tipo")=="obj" then h=(tonumber(m:GetAttribute("H")) or h)*(w/(tonumber(m:GetAttribute("W")) or w)) end
  if not cabe(m,w,h) then
   pecaAviso:FireClient(p,{redimRecusado=m,erro="Model sem espaco livre para este tamanho."});return
  end
		if m:GetAttribute("Tipo")=="obj" then
   local old=tonumber(m:GetAttribute("W")) or w
   h=(tonumber(m:GetAttribute("H")) or h)*(w/old)
   m:SetAttribute("D",(tonumber(m:GetAttribute("D")) or old)*(w/old))
  end
  m:SetAttribute("BaseAlt",BASE_ALT)
 m:SetAttribute("W", w)
		m:SetAttribute("H", h)
		aplicar(m)
		mudou = true
		return
	end

 if acao=="turn" then
  local m=pecaDoCliente(p,a)
  if not m or not podeMexer(p,m) or m:GetAttribute("SelecionadorId")~=p.UserId then return end
  do
   local old=tonumber(m:GetAttribute("RotacaoY")) or 0
   m:SetAttribute("RotacaoY",(old+180)%360)
   if m:GetAttribute("Tipo")=="obj" and not cabe(m) then m:SetAttribute("RotacaoY",old);return end
   aplicar(m)
  end
  mudou=true;return
 end

	if acao == "reveal" then
		if not ehMestre(p) then return end
		local m = pecaDoCliente(p, a)
		if not m or not podeMexer(p,m) then return end
		m:SetAttribute("Revelado", b == true)
		aplicar(m)
		mudou = true
		return
	end

	if acao == "luz" then
		local m = pecaDoCliente(p, a)
		if not m then return end
		if not podeMexer(p, m) or m:GetAttribute("SelecionadorId")~=p.UserId then return end
		local novo = not (m:GetAttribute("Luz") == true)
		if b ~= nil then novo = (b == true) end
		m:SetAttribute("Luz", novo)
		mudou = true
		return
	end

	if acao == "remove" then
		local m = pecaDoCliente(p, a)
		if not m then return end
		if not podeMexer(p, m) then return end
  for pl,sel in pairs(selecionados) do if sel==m then liberar(pl) end end
  for pl,mov in pairs(movimentacoes) do if mov.m==m then movimentacoes[pl]=nil end end
		m:Destroy()
		mudou = true
		return
	end

	if acao == "addId" then
		if importar(p, a) then
   for _,pl in ipairs(Players:GetPlayers()) do avisar(pl) end
  end
		return
	end

	-- pastas: cada jogador tem as suas
	local bd = boardDe(p)

	if acao == "newFolder" then
		local nome = tostring(a or ""):gsub("^%s+", ""):gsub("%s+$", "")
		if nome == "" or #nome > 18 or RESERVADAS[nome] then return end
		if #bd.pastas >= 24 then return end
		for _, n in ipairs(bd.pastas) do
			if n == nome then return end
		end
		table.insert(bd.pastas, nome)
  if type(b)=="string" and CORES_PASTA[b] then bd.cores[nome]=b end
		mudou = true
		avisar(p)
		return
	end

	if acao == "renomearPasta" then
		local velho = tostring(a or "")
		local novo = tostring(b or ""):gsub("^%s+", ""):gsub("%s+$", "")
		if novo == "" or #novo > 18 or novo == velho or RESERVADAS[novo] then return end

		local achou = false
		for _, n in ipairs(bd.pastas) do
			if n == novo then return end
			if n == velho then achou = true end
		end
		if not achou then return end

		for i, n in ipairs(bd.pastas) do
			if n == velho then bd.pastas[i] = novo end
		end
		bd.cores[novo]=bd.cores[velho];bd.cores[velho]=nil
		for id, n in pairs(bd.mapa) do
			if n == velho then bd.mapa[id] = novo end
		end
		mudou = true
		avisar(p)
		return
	end

	if acao == "delFolder" then
		local nome = tostring(a or "")
  bd.cores[nome]=nil
		for i, n in ipairs(bd.pastas) do
			if n == nome then
				table.remove(bd.pastas, i)
				break
			end
		end
		for id, n in pairs(bd.mapa) do
			if n == nome then bd.mapa[id] = nil end
		end
		mudou = true
		avisar(p)
		return
	end

  if acao == "folderColor" then
   local nome=tostring(a or "")
   local cor=tostring(b or "")
   if not CORES_PASTA[cor] then return end
   local existe=false
   for _,n in ipairs(bd.pastas) do if n==nome then existe=true end end
   if not existe then return end
   bd.cores[nome]=cor;mudou=true;avisar(p);return
  end

  if acao == "delPista" then
   if not ehMestre(p) or type(a)~="string" then return end
   local removida=nil
   for i,v in ipairs(bd.pistas) do if v.id==a then removida=v;table.remove(bd.pistas,i);break end end
   if not removida then return end
   local fonte=pastaPistas():FindFirstChild(removida.modelo)
   if fonte then arquivarFonte(fonte,true) end
   mudou=true
   for _,pl in ipairs(Players:GetPlayers()) do avisar(pl) end
   return
  end

  if acao == "addPista" then
   if not ehMestre(p) then pecaAviso:FireClient(p,{erro="Somente o Mestre adiciona pistas."});return end
   if type(a)~="table" then return end
   local nome=tostring(a.nome or ""):gsub("^%s+",""):gsub("%s+$","")
   local num=tonumber(tostring(a.id or ""):match("(%d+)"))
   local function erro(t) pecaAviso:FireClient(p,{erro=t,pistaErro=true}) end
   if nome=="" or #nome>48 then erro("Informe nome de ate 48 caracteres.");return end
   local frente=normalizar(a.frente);local tras=normalizar(a.tras)
   if not num and (not frente or not tras) then erro("Informe Frente e Tras, ou ID de modelo.");return end
   if num and (frente or tras) then erro("Escolha imagens OU modelo; nao use os dois.");return end
   if #bd.pistas>=60 then erro("Limite de 60 pistas.");return end
   for _,v in ipairs(bd.pistas) do if v.nome==nome then erro("Ja existe uma pista com esse nome.");return end end
   local pasta=pastaPistas();if not pasta then erro("Pasta Pistas indisponivel.");return end
   if pasta:FindFirstChild(nome) then erro("Ja existe um modelo com esse nome.");return end
   if not num then
    frente=resolverImagem(frente);tras=resolverImagem(tras)
    local pacote=criarPistaImagem(nome,frente,tras)
    if not pacote then erro("Instale PistaImagem em ServerScriptService.");return end
    if not ehMestre(p) or not p.Parent or pasta:FindFirstChild(nome) or #bd.pistas>=60 then pacote:Destroy();erro("Cadastro cancelado.");return end
    pacote.Parent=pasta
    table.insert(bd.pistas,{id="PST_"..HttpService:GenerateGUID(false),nome=nome,modelo=nome,tipo="imagem",frente=frente,tras=tras})
    mudou=true;local d=dadosDe(p);d.pistaOk=nome;pecaAviso:FireClient(p,d);return
   end
   local ok,info=pcall(function() return game:GetService("MarketplaceService"):GetProductInfo(num) end)
   if ok and info and info.AssetTypeId~=Enum.AssetType.Model.Value then erro("Use o ID de um modelo 3D da Creator Store.");return end
   local certo,pacote=carregarAsset(num)
   if not certo or not pacote then erro("Ative Allow Loading Third Party Assets nas configuracoes da experiencia para modelos publicos gratuitos; assets privados exigem permissao.");return end
   limparPista(pacote)
   if not ehMestre(p) or not p.Parent or pasta:FindFirstChild(nome) or #bd.pistas>=60 then pacote:Destroy();erro("Importacao cancelada: papel ou catalogo alterado.");return end
   local partes=0;for _,o in ipairs(pacote:GetDescendants()) do if o:IsA("BasePart") then partes=partes+1 end end
   if partes>1500 then pacote:Destroy();erro("Pista muito complexa: limite de 1500 partes.");return end
   if not pacote:FindFirstChildWhichIsA("BasePart",true) then pacote:Destroy();erro("Modelo sem partes 3D.");return end
   pacote.Name=nome;pacote:SetAttribute("AssetId",num);pacote:SetAttribute("Pista",true);pacote.Parent=pasta
   table.insert(bd.pistas,{id="PST_"..HttpService:GenerateGUID(false),nome=nome,modelo=nome})
   mudou=true
   local d=dadosDe(p);d.pistaOk=nome;pecaAviso:FireClient(p,d)
   for _,pl in ipairs(Players:GetPlayers()) do if pl~=p then avisar(pl) end end
   return
  end

  if acao == "spawnPista" then
   if not ehMestre(p) then pecaAviso:FireClient(p,{erro="Somente o Mestre coloca pistas no mapa."});return end
   local pos=posicaoOk(b)
   local pista=nil
   for _,v in ipairs(bd.pistas) do if v.id==tostring(a or "") then pista=v end end
   if not (pista and pos) then return end
   if contarCategoria("pista")>=LIMITE_PISTAS then return end
   local pasta=pastaPistas();local original=pasta and pasta:FindFirstChild(pista.modelo)
   if not original then return end
   local ok,cf,size=pcall(function() if original:IsA("BasePart") then return original.CFrame,original.Size end return original:GetBoundingBox() end)
   local m=spawnSeguro(p,"obj",pista.modelo,pos,ok and size.X or PECA_W,ok and size.Y or PECA_H,ok and size.Z or nil)
   if not m then return end
   m:SetAttribute("Pista",true)
   m:SetAttribute("Revelado",true)
   m:SetAttribute("PistaId",pista.id)
   m:SetAttribute("NomeToken",pista.modelo)
   if ok then m:SetAttribute("D",size.Z) end
   local yaw=tonumber(c)
   if yaw and yaw==yaw and math.abs(yaw)<math.huge then m:SetAttribute("RotacaoY",yaw%360);m:SetAttribute("RotacaoInicial",yaw%360) end
   aplicar(m);avisar(p);
   print("[OrdemP] pista colocada: "..pista.nome)
   return
  end

	if acao == "assign" then
		local t = encontrarToken(p,a)
  local id = t and t.id
  if not id then return end
		if b == nil then
			bd.mapa[id] = nil
		else
			local existe = false
			for _, n in ipairs(bd.pastas) do
				if n == b then existe = true end
			end
			if not existe then return end
			bd.mapa[id] = tostring(b)
		end
		mudou = true
		avisar(p)
		return
	end
end)

getDados.OnServerInvoke = function(p)
 if not NexoraContexto.authorize(p) then return {erro="Sala nao autorizada."} end
	return dadosDe(p)
end

RunService.Heartbeat:Connect(function(dt)
 if remotes:GetAttribute("CenaCarregando")==true then movimentacoes={};return end
 for p,estado in pairs(movimentacoes) do
  local m=estado.m
  if not p.Parent or not m or not m.Parent or m:GetAttribute("SelecionadorId")~=p.UserId or m:GetAttribute("Travado")==true or not podeMexer(p,m,true) then movimentacoes[p]=nil
  else
   local base=m:FindFirstChild("Base")
   if base then
    local pe=base.Position+Vector3.new(0,m:GetAttribute("Invertido")==true and BASE_ALT/2 or -BASE_ALT/2,0)
    local dest=grid:avancar(m,pe,estado.alvo)
    base.CFrame=CFrame.new(dest.X,dest.Y+(m:GetAttribute("Invertido")==true and -BASE_ALT/2 or BASE_ALT/2),dest.Z)*CFrame.Angles(0,0,math.pi/2)
    aplicar(m);mudou=true
   end
   movimentacoes[p]=nil
  end
 end
end)

--==============================================================
-- JOGADORES / SALVAMENTO AUTOMATICO
--==============================================================
Players.PlayerRemoving:Connect(function(p)
 liberar(p)
	salvar(true)
end)

--==============================================================
-- CENAS (API interna para MapServer)
--==============================================================
local ServerStorage=game:GetService("ServerStorage")
local mapasAviso=remote("MapasAviso","RemoteEvent")
local cenasApi=ServerStorage:FindFirstChild("NexoraCenas")
if not cenasApi or not cenasApi:IsA("BindableFunction") then
 if cenasApi then cenasApi:Destroy() end
 cenasApi=Instance.new("BindableFunction");cenasApi.Name="NexoraCenas";cenasApi.Parent=ServerStorage
end
local carregandoCena=false
local cenasProntas=false
local function limparPecas()
 for m in pairs(preparandoColisao) do preparandoColisao[m]=nil end
 for m,v in pairs(cacheColisao) do v.clone:Destroy();cacheColisao[m]=nil end
 for _,m in ipairs(pecasFolder:GetChildren()) do if m:IsA("Model") then m:Destroy() end end
 -- place limpa: nenhum clone de colisao sobra para tras
 local pastaCol=pastaEm(workspace,"NexoraColisoes")
 for _,o in ipairs(pastaCol:GetChildren()) do o:Destroy() end
 pedidos={};atualizarPedidos()
end
local function carregarCena(itens,restaurar)
 if carregandoCena then return false,"Uma cena ja esta carregando." end
 if type(itens)~="table" then return false,"Dados da cena invalidos." end
 if #itens>LIMITE_TOTAL then return false,"A cena excede o limite de pecas." end
 carregandoCena=true
 local total=#itens;local feitos=0;local falhas=0
 local ok,err=pcall(function()
  for p in pairs(selecionados) do liberar(p) end
  limparPecas();task.wait(.25)
  for i=1,total,6 do
   for j=i,math.min(i+5,total) do
    local m=reconstruir(itens[j],false)
    if m then m:SetAttribute("Entrando",true);feitos=feitos+1 else falhas=falhas+1;error("Não foi possível reconstruir o objeto "..tostring(j).." da cena") end
   end
   mapasAviso:FireAllClients({tipo="progresso",atual=feitos,total=total})
   task.wait(.12)
  end
  task.delay(5,function() for _,m in ipairs(pecasFolder:GetChildren()) do if m:IsA("Model") then m:SetAttribute("Entrando",false) end end end)
 end)
 carregandoCena=false
 if ok then mudou=true end
 mapasAviso:FireAllClients({tipo="pronto",ok=ok,erro=err,total=total,falhas=falhas})
 return ok,err
end
cenasApi.OnInvoke=function(acao,dados)
 if acao=="snapshot" then return {ok=true,itens=serializarPecas()} end
 if acao=="carregar" then return carregarCena(dados) end
 if acao=="restaurar" then return carregarCena(dados,true) end
 if acao=="limpar" then limparPecas();mudou=true;salvar(true);return true end
 if acao=="commit" then mudou=true;salvar(true);return true end
 if acao=="estado" then return {pronto=cenasProntas,carregando=carregandoCena,total=#pecasFolder:GetChildren()} end
 return false,"Acao interna desconhecida."
end

game:BindToClose(function()
	salvar(true)
end)

task.spawn(function()
	while true do
		task.wait(NexoraConfig.AutoSaveSeconds)
		salvar(false)
	end
end)

local loadOk,loadErr=pcall(carregar)
if not loadOk then NexoraContexto.stop("Falha de leitura do tabuleiro; dados preservados: "..tostring(loadErr));return end
cenasProntas=true

remotes:SetAttribute("NexoraTokenVersao","5.0")
print("[OrdemP] TokenServer pronto (" .. #pecasFolder:GetChildren() .. " pecas no mapa)")
if not temStore then
	print("[OrdemP] TokenServer: ligue Enable Studio Access to API Services pra salvar")
end

local modelos=pastaObjetos()
local agendado=false
local function atualizarCatalogo()
 if agendado then return end
 agendado=true
 task.delay(0.4,function() agendado=false; for _,p in ipairs(Players:GetPlayers()) do avisar(p) end end)
end
modelos.ChildAdded:Connect(atualizarCatalogo)
modelos.ChildRemoved:Connect(atualizarCatalogo)
