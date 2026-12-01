-- Nexora V3.1 - pacote completo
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
local LIMITE_TOTAL = 300      -- maximo de pecas no mapa
local LIMITE_JOGADOR = 80     -- maximo de pecas por jogador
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
local papeis = {}    -- [userId] = "Mestre" / "Player"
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
local function podeMexer(p, m)
 if not p:GetAttribute("NexoraPapel") then return false end
 local ocupante = m:GetAttribute("SelecionadorId")
 if ocupante and ocupante ~= p.UserId then return false end
	if m:GetAttribute("Pista") == true then return ehMestre(p) end
	if ehMestre(p) then return true end
	local d = tonumber(m:GetAttribute("Dono"))
	if d == nil or d == 0 then return true end   -- token antigo, sem dono
	return d == p.UserId
end

selecionar.OnServerInvoke = function(p, m)
 if m == nil then liberar(p); return true end
 if typeof(m) ~= "Instance" or not m:IsA("Model") or m.Parent ~= pecasFolder then return false end
 if not podeMexer(p, m) then return false end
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
	local num = string.match(s, "(%d%d%d%d%d+)")
	if not num then return nil end
	if #num < 5 or #num > 18 then return nil end
	return "rbxassetid://" .. num
end

-- Catalogo V2: definicoes independentes das pecas colocadas no mapa.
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
  if v:IsA("LuaSourceContainer") then v:Destroy()
  elseif v:IsA("BasePart") then v.Anchored = true end
 end
end
local function limparPista(m)
 limparModelo(m)
 for _,o in ipairs(m:GetDescendants()) do
  if o:IsA("BasePart") then o.CanCollide=false;o.CanTouch=false;o.CanQuery=false
  elseif o:IsA("Sound") or o:IsA("ClickDetector") or o:IsA("ProximityPrompt") then o:Destroy() end
 end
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
 local certo, pacote = pcall(function() return game:GetService("InsertService"):LoadAsset(num) end)
 if not certo then pecaAviso:FireClient(p, {erro="Model nao autorizado para importacao nesta experiencia."}); return false end
 pacote.Name = nome
 limparModelo(pacote)
 pacote:SetAttribute("AssetId", num)
 pacote.Parent = pasta
 print("[OrdemP] Model importado: " .. nome)
 return true
end
local function listaObjetos()
	local out = {}
	local pasta = pastaObjetos()
	if not pasta then return out end
	for _, c in ipairs(pasta:GetChildren()) do
		if c:IsA("Model") or c:IsA("BasePart") then
			table.insert(out, c.Name)
		end
	end
	table.sort(out)
	return out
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
	base.CanCollide = COLIDE
	base.CanQuery = false
	base.CanTouch = false
	base.Transparency = 1
	-- corpo sempre reto: nada de deitar
	local roll=m:GetAttribute("Invertido")==true and math.pi or 0
 corpo.CFrame = CFrame.new(fx, fy + (m:GetAttribute("Invertido")==true and -1 or 1)*(PE + corpo.Size.Y / 2), fz)*CFrame.Angles(0,math.rad(tonumber(m:GetAttribute("RotacaoY")) or 0),roll)
 -- Inversao usa apoio no teto: disco colidente acima da imagem.
 -- Corpo e imagem descem a partir da face inferior do teto.
 base:SetAttribute("Invertido",m:GetAttribute("Invertido")==true)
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

local function criarPeca(p, tipo, valor, pos, w, h)
	if #pecasFolder:GetChildren() >= LIMITE_TOTAL then return nil end
	if contarDo(p) >= LIMITE_JOGADOR then return nil end
	local m = montar(tipo, valor, pos, w, h, false, false, p.UserId)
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
	store = DataStoreService:GetDataStore("OrdemP_Pecas_v2")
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
     rotacaoInicial=m:GetAttribute("RotacaoInicial") or m:GetAttribute("RotacaoY") or 0,
     rotacao=tonumber(m:GetAttribute("RotacaoY")) or 0,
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

local ultimoSalve = 0
local function salvar(agora)
	if not temStore then return end
	if not agora and not mudou then return end
	if not agora and os.clock() - ultimoSalve < 3 then return end
	mudou = false
	ultimoSalve = os.clock()

	pcall(function()
		store:SetAsync("tabuleiro", { v = 2, pecas = serializarPecas() })
  local catalogo={};for _,m in ipairs(pastaPistas():GetChildren()) do
   local id=tonumber(m:GetAttribute("AssetId"));if id then table.insert(catalogo,{nome=m.Name,id=id}) end
  end
  store:SetAsync("catalogoPistas",catalogo)
	end)
	pcall(function()
		store:SetAsync("boards", boards)
	end)
	pcall(function()
		store:SetAsync("papeis", papeis)
	end)
end

local function carregar()
	if not temStore then
		print("[OrdemP] TokenServer: DataStore desligado (nao vai salvar)")
		return
	end

	-- Restaura as fontes antes das pecas para os clientes nao perderem a geometria.
 local okcat,cat=pcall(function() return store:GetAsync("catalogoPistas") end)
 if okcat and type(cat)=="table" then
  for i,v in ipairs(cat) do
   if i>300 then break end
   if type(v)=="table" and type(v.nome)=="string" and #v.nome<=48 and tonumber(v.id) and not pastaPistas():FindFirstChild(v.nome) then
    local ok,model=pcall(function() return game:GetService("InsertService"):LoadAsset(tonumber(v.id)) end)
    if ok and model then
     limparPista(model)
     model.Name=v.nome;model:SetAttribute("AssetId",tonumber(v.id));model:SetAttribute("Pista",true);model.Parent=pastaPistas()
    else warn("[Nexora] Pista nao pode ser recarregada: "..v.nome) end
   end
  end
 end
 local ok, dados = pcall(function() return store:GetAsync("tabuleiro") end)
	if ok and type(dados) == "table" and type(dados.pecas) == "table" then
		for _, it in ipairs(dados.pecas) do
			local pos = Vector3.new(tonumber(it.x) or 0, tonumber(it.y) or 0, tonumber(it.z) or 0)
			local tipo = (it.t == "obj") and "obj" or "img"
			local w = tonumber(it.w) or PECA_W
			local h = tonumber(it.h) or PECA_H
			local m=montar(tipo, it.v or "", pos, w, h, it.r == true, it.l == true, tonumber(it.d) or 0)
   if it.profundidade then m:SetAttribute("D",tonumber(it.profundidade)) end
   m:SetAttribute("Invertido",it.invertido==true)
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
		end
	end

	local okp, pp = pcall(function() return store:GetAsync("papeis") end)
	if okp and type(pp) == "table" then
		for k, v in pairs(pp) do
			if type(k) == "string" and (v == "Mestre" or v == "Player") then
				papeis[k] = v
			end
		end
	end

	local ok2, bd = pcall(function() return store:GetAsync("boards") end)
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
     if clean and type(t.id)=="string" and #boards[k].tokens<400 then clean.id=t.id;table.insert(boards[k].tokens,clean) end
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
  pistas = b.pistas,
  cores = b.cores,
		objetos = listaObjetos(),
	}
end

local function avisar(p)
	if p and p.Parent then
		pcall(function() pecaAviso:FireClient(p, dadosDe(p)) end)
	end
end

-- Grade de superficies: valida destino em sua propria altura/andar.
local function novoGrid(excluir,cliente)
 local grid={celulas={},contador=0,excluir=excluir,passo=0.5,altura=2.5,margem=0.03}
 local rp=RaycastParams.new();rp.FilterType=Enum.RaycastFilterType.Exclude
 rp.RespectCanCollide=true;rp.IgnoreWater=true
 local op=OverlapParams.new();op.FilterType=Enum.RaycastFilterType.Exclude;op.RespectCanCollide=true
 local probe=Instance.new("Part")
 probe.Name=cliente and "NexoraGridProbeLocal" or "NexoraGridProbeServer";probe.Anchored=true;probe.CanCollide=false
 probe.CanTouch=false;probe.CanQuery=false;probe.Transparency=1
 probe.Parent=workspace
 grid.probe=probe
 function grid:params()
  local list=self.excluir();table.insert(list,self.probe)
  rp.FilterDescendantsInstances=list;op.FilterDescendantsInstances=list
  return rp,op
 end
 function grid:chave(p)
  return math.floor(p.X/self.passo)..":"..math.floor(p.Z/self.passo)..":"..math.floor(p.Y/0.5)
 end
 function grid:anotar(p,valido)
  self.contador=self.contador+1
  -- Limita memoria; reconsulta os pontos em cada uso para mapas dinamicos.
  if self.contador>2048 then self.celulas={};self.contador=0 end
  self.celulas[self:chave(p)]={p=p,valido=valido,t=os.clock()}
 end
 function grid:piso(x,z,y)
  local params,over=self:params()
  local footprint=Vector3.new(.6,.12,.6)
  -- Nunca inicia a busca dentro do degrau: levanta o volume ate estar livre.
  -- O cast descendente do pe encontra o TOPO, nao o piso sob a escada.
  for i=0,20 do
   local lifted=y+.08+i*(self.altura/20)
   self.probe.Shape=Enum.PartType.Cylinder
   self.probe.Size=Vector3.new(.12,.6,.6)
   self.probe.CFrame=CFrame.new(x,lifted+.06,z)*CFrame.Angles(0,0,math.pi/2)
   local occupied=false
   for _,part in ipairs(workspace:GetPartsInPart(self.probe,over)) do
    if part.CanCollide then occupied=true;break end
   end
   if not occupied then
    local hit=workspace:Blockcast(CFrame.new(x,lifted+.06,z),footprint,Vector3.new(0,-(lifted-y+self.altura+.25),0),params)
    if hit and hit.Normal.Y>=.55 and hit.Instance:GetAttribute("NexoraPiso")~=false then
     local supportY=lifted-hit.Distance
     return Vector3.new(x,supportY,z)
    end
    -- Cast iniciado fora do volume tambem funciona em lajes finas.
    -- Se nao houver apoio, nao troca silenciosamente para outro andar.
    if i==20 then return nil end
   end
  end
  return nil
 end
 -- Busca a face INFERIOR: apoio no teto, nunca a face de cima da laje.
 function grid:teto(x,z,y,alcance)
  local params=self:params()
  local start=Vector3.new(x,y-(alcance and .12 or self.altura+.08),z)
  local distance=alcance or (self.altura*2+.5)
  local hit=workspace:Raycast(start,Vector3.new(0,distance+.12,0),params)
  if hit and hit.Normal.Y<=-.55 and hit.Instance:GetAttribute("NexoraPiso")~=false then return hit.Position end
  return nil
 end
 function grid:livre(m,pe,w,h,d)
  if cliente then return true end
  local _,overlap=self:params()
  local obj=m:GetAttribute("Tipo")=="obj"
  w=w or tonumber(m:GetAttribute("W")) or 2.6
  h=h or tonumber(m:GetAttribute("H")) or 3.8
  d=d or tonumber(m:GetAttribute("D")) or w
  local sinal=m:GetAttribute("Invertido")==true and -1 or 1
  local center=pe+Vector3.new(0,sinal*(obj and h/2 or 0.06),0)
  self.probe.Shape=obj and Enum.PartType.Block or Enum.PartType.Cylinder
  self.probe.Size=obj and Vector3.new(w,math.max(.1,h),d) or Vector3.new(.12,.6,.6)
  self.probe.CFrame=CFrame.new(center)*(obj and CFrame.Angles(0,math.rad(tonumber(m:GetAttribute("RotacaoY")) or 0),0) or CFrame.Angles(0,0,math.pi/2))
  for _,part in ipairs(workspace:GetPartsInPart(self.probe,overlap)) do
   if part.CanCollide then return false end
  end
  -- Terrain nao e retornado por GetPartsInPart. Volume de teste em seis direcoes.
  local params=self:params()
  local size=obj and Vector3.new(w,math.max(.1,h),d) or Vector3.new(.6,.12,.6)
  for _,v in ipairs({Vector3.new(size.X/2,0,0),Vector3.new(-size.X/2,0,0),Vector3.new(0,size.Y/2,0),Vector3.new(0,-size.Y/2,0),Vector3.new(0,0,size.Z/2),Vector3.new(0,0,-size.Z/2)}) do
   local hit=workspace:Raycast(center,v,params)
   if hit and hit.Instance==workspace.Terrain then return false end
  end
  return true
 end
 function grid:destino(m,p,camada,w,h,d)
  local invertido=m:GetAttribute("Invertido")==true
  local floor
  if invertido then floor=self:teto(p.X,p.Z,camada or p.Y) else floor=self:piso(p.X,p.Z,camada or p.Y) end
  if not floor then self:anotar(p,false);return nil end
  -- Um unico cast do volume inteiro apoia todas as bordas do disco,
  -- inclusive entre dois degraus. Nao media os raios de pisos diferentes.
  local dest=Vector3.new(p.X,floor.Y+(invertido and -self.margem or self.margem),p.Z)
  local valid=self:livre(m,dest,w,h,d)
  self:anotar(dest,valid)
  if valid then return dest end
  return nil
 end
 function grid:plano(cam,x,y,altura,depthRef)
  local ray=cam:ViewportPointToRay(x,y)
  local den=ray.Direction.Y
  local depth=depthRef or math.max(2,math.abs(cam.CFrame.Position.Y-altura)*2)
  local finite=ray.Origin+ray.Direction*depth
  if math.abs(den)>.08 then
   local t=(altura-ray.Origin.Y)/den
   if t>0 and t<math.huge then
    local ground=ray.Origin+ray.Direction*t
    local blend=math.clamp((math.abs(den)-.08)/.17,0,1)
    return finite*(1-blend)+ground*blend
   end
  end
  -- Horizonte usa profundidade do token, sem teto fixo de 200 studs.
  return finite
 end
 function grid:superficieCursor(cam,x,y,invertido)
  local ray=cam:ViewportPointToRay(x,y)
  local params=self:params()
  local now=os.clock()
  if not self.mapReach or now-(self.boundsTime or 0)>.5 then
   local extent=1024
   for _,part in ipairs(workspace:GetDescendants()) do
    if part:IsA("BasePart") then extent=math.max(extent,part.Position.Magnitude+part.Size.Magnitude) end
   end
   self.mapReach=extent;self.boundsTime=now
  end
  local reach=cam.CFrame.Position.Magnitude+self.mapReach+1024
  local travelled=0;local start=ray.Origin
  -- Extensao dinamica ao tamanho do mapa; trechos <=12000 por limite da API.
  while travelled<reach do
   local length=math.min(12000,reach-travelled)
   local hit=workspace:Raycast(start,ray.Direction*length,params)
   if hit then
    travelled=travelled+(hit.Position-start).Magnitude+.03
    if (invertido and hit.Normal.Y<=-.55 or not invertido and hit.Normal.Y>=.55) and hit.Instance:GetAttribute("NexoraPiso")~=false then return hit.Position end
    start=hit.Position+ray.Direction*.03
   else
    travelled=travelled+length;start=start+ray.Direction*length
   end
  end
  return nil
 end
 function grid:segmento(m,a,b)
  local size=m:GetAttribute("Tipo")=="obj" and Vector3.new(tonumber(m:GetAttribute("W")) or 2.6,tonumber(m:GetAttribute("H")) or 3.8,tonumber(m:GetAttribute("D")) or 2.6) or Vector3.new(.6,.12,.6)
  if math.max(size.X,size.Y,size.Z)>512 then return false end
  local params=self:params()
  local delta=b-a;local length=delta.Magnitude
  if length<.001 then return true end
  local unit=delta.Unit;local walked=0;local checks=0
  while walked<length do
   checks=checks+1
   if checks>16 then return false end -- percurso extenso usa fallback, nao limita destino
   local piece=math.min(512,length-walked)
   local center=a+unit*walked+Vector3.new(0,(m:GetAttribute("Invertido")==true and -1 or 1)*size.Y/2,0)
   local cf=CFrame.new(center)*CFrame.Angles(0,math.rad(tonumber(m:GetAttribute("RotacaoY")) or 0),0)
   if workspace:Blockcast(cf,size,unit*piece,params) then return false end
   walked=walked+piece
  end
  return true
 end
 return grid
end


local grid=novoGrid(function()
 local list={pecasFolder,pastaObjetos(),pastaPistas()}
 for _,p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(list,p.Character) end end
 return list
end,false)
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
 local dest=grid:destino(m,pos,pos.Y)
 if not dest then
  m:Destroy();pecaAviso:FireClient(p,{erro="Sem piso ou espaco valido na grade neste ponto."});return nil
 end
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
pedidosDados.OnServerInvoke=function(p) return ehMestre(p) and snapshotPedidos() or {} end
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
  local ok,cf,size=pcall(function() if original:IsA("BasePart") then return original.CFrame,original.Size end return original:GetBoundingBox() end)
  local m=spawnSeguro(p,"obj",nome,pos,ok and size.X or PECA_W,ok and size.Y or PECA_H,ok and size.Z or nil)
  if m and ok then m:SetAttribute("D",size.Z) end
		avisar(p)
		return
	end

end
local function solicitar(p,acao,a,pos,yaw)
 if not posicaoOk(pos) then return end
 if ehMestre(p) then colocar(p,acao,a,pos,yaw);return end
 local nome
 if acao=="spawn" then local t=encontrarToken(p,a);if not t then return end;nome=t.nome
 else
  if type(a)~="string" then return end
  local original=pastaObjetos():FindFirstChild(a);if not original then return end;nome=a
 end
 snapshotPedidos()
 local total,meus=0,0
 for _,r in pairs(pedidos) do total=total+1;if r.p==p then meus=meus+1 end end
 if total>=100 or meus>=5 then pecaAviso:FireClient(p,{erro="Aguarde a decisao dos pedidos anteriores."});return end
 local id=HttpService:GenerateGUID(false)
 ordemPedidos=ordemPedidos+1
 pedidos[id]={ordem=ordemPedidos,p=p,acao=acao,a=a,pos=pos,yaw=yaw,nome=nome,instante=os.clock()}
 pecaAviso:FireClient(p,{aviso="Pedido enviado ao Mestre: "..nome})
 atualizarPedidos()
 task.delay(120,function()
  local r=pedidos[id]
  if r then pedidos[id]=nil;if p.Parent then pecaAviso:FireClient(p,{aviso="Pedido expirou: "..nome}) end;atualizarPedidos() end
 end)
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
	if type(acao) ~= "string" then return end

	if acao == "papel" then
  if p:GetAttribute("NexoraPapel") then avisar(p); return end
  if a~="Player" and a~="Mestre" then return end
		local novo = (a == "Mestre") and "Mestre" or "Player"
		papeis[chave(p)] = novo
  p:SetAttribute("NexoraPapel", novo)
		mudou = true
		-- grava na hora: se o jogador sair logo, o papel nao se perde
		pcall(function()
			if temStore then store:SetAsync("papeis", papeis) end
		end)
		avisar(p)
		print("[OrdemP] papel de " .. p.Name .. ": " .. novo)
		return
	end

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
  if not ok or info.AssetTypeId~=Enum.AssetType.Model.Value then erro("O ID precisa ser de um Model Roblox.");return end
  local certo,pacote=pcall(function() return game:GetService("InsertService"):LoadAsset(num) end)
  if not certo or not pacote then erro("Modelo nao autorizado para importacao nesta experiencia.");return end
  limparModelo(pacote)
  if not pacote:FindFirstChildWhichIsA("BasePart",true) then pacote:Destroy();erro("Modelo sem partes 3D.");return end
  if pasta:FindFirstChild(nome) then pacote:Destroy();erro("Nome ja utilizado.");return end
  pacote.Name=nome;pacote:SetAttribute("AssetId",num);pacote.Parent=pasta
  local d=dadosDe(p);d.modeloOk=nome;pecaAviso:FireClient(p,d)
  for _,pl in ipairs(Players:GetPlayers()) do if pl~=p then avisar(pl) end end
  return
 end
 if acao=="addToken" then
  local t,erro=validarToken(a)
  if not t then pecaAviso:FireClient(p,{erro=erro,cadastroErro=true});return end
  local bd=boardDe(p)
  if #bd.tokens>=400 then pecaAviso:FireClient(p,{erro="Limite de 400 tokens no board.",cadastroErro=true});return end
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
 if acao=="spawn" or acao=="spawnToken" then solicitar(p,acao,a,b,c);return end
 if acao=="decidirColocacao" then
  if not ehMestre(p) or type(a)~="string" or type(b)~="boolean" then return end
  snapshotPedidos();local r=pedidos[a];if not r then atualizarPedidos();return end
  pedidos[a]=nil;atualizarPedidos()
  if b then colocar(r.p,r.acao,r.a,r.pos,r.yaw)
  elseif r.p.Parent then pecaAviso:FireClient(r.p,{aviso="O Mestre recusou: "..r.nome}) end
  return
 end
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
   local anterior=m:GetAttribute("Invertido")==true
   local anchor=base.Position+Vector3.new(0,anterior and BASE_ALT/2 or -BASE_ALT/2,0)
   local surface
   if anterior then
    local params=grid:params();local hit=workspace:Raycast(anchor-Vector3.new(0,.1,0),Vector3.new(0,-150,0),params)
    if hit and hit.Normal.Y>=.55 and hit.Instance:GetAttribute("NexoraPiso")~=false then surface=hit.Position end
   else surface=grid:teto(anchor.X,anchor.Z,anchor.Y+0.1,150) end
   if not surface then pecaAviso:FireClient(p,{erro=anterior and "Nenhum piso abaixo para restaurar o token." or "Nenhum teto valido acima do token (ate 150 studs)."});return end
   local invertido=not anterior
   m:SetAttribute("Invertido",invertido)
   local dest=Vector3.new(surface.X,surface.Y+(invertido and -grid.margem or grid.margem),surface.Z)
   if not grid:livre(m,dest) then m:SetAttribute("Invertido",anterior);pecaAviso:FireClient(p,{erro="Sem espaco livre nesse apoio."});return end
   movimentacoes[p]=nil
   base.CFrame=CFrame.new(dest.X,dest.Y+(invertido and -BASE_ALT/2 or BASE_ALT/2),dest.Z)*CFrame.Angles(0,0,math.pi/2)
   aplicar(m)
  end
  mudou=true;return
 end

	if acao == "move" then
		local m = pecaDoCliente(p, a)
		local pos = posicaoOk(b)
		if not (m and pos) then return end
		if not podeMexer(p, m) then return end
		local base = m:FindFirstChild("Base")
		if not base then return end
		if m:GetAttribute("SelecionadorId") ~= p.UserId then return end
  -- Guarda o destino, nao descarta o percurso por credito/leash de rede.
  local pe=base.Position+Vector3.new(0,m:GetAttribute("Invertido")==true and BASE_ALT/2 or -BASE_ALT/2,0)
  local dest=grid:destino(m,pos,pos.Y)
  if not dest then
   movimentacoes[p]=nil
   if not p:GetAttribute("NexoraGridAviso") or os.clock()-p:GetAttribute("NexoraGridAviso")>1 then
    p:SetAttribute("NexoraGridAviso",os.clock())
    pecaAviso:FireClient(p,{erro="Destino sem piso livre na grade."})
   end
   return
  end
  movimentacoes[p]={m=m,alvo=dest}

		return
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
   if not ehMestre(p) then return end
   for i,v in ipairs(bd.pistas) do if v.id==tostring(a or "") then table.remove(bd.pistas,i);break end end
   mudou=true;avisar(p);return
  end

  if acao == "addPista" then
   if not ehMestre(p) then pecaAviso:FireClient(p,{erro="Somente o Mestre adiciona pistas."});return end
   if type(a)~="table" then return end
   local nome=tostring(a.nome or ""):gsub("^%s+",""):gsub("%s+$","")
   local num=tonumber(tostring(a.id or ""):match("(%d+)"))
   local function erro(t) pecaAviso:FireClient(p,{erro=t,pistaErro=true}) end
   if nome=="" or #nome>48 or not num then erro("Informe nome de ate 48 caracteres e ID valido.");return end
   if #bd.pistas>=60 then erro("Limite de 60 pistas.");return end
   for _,v in ipairs(bd.pistas) do if v.nome==nome then erro("Ja existe uma pista com esse nome.");return end end
   local pasta=pastaPistas();if not pasta then erro("Pasta Pistas indisponivel.");return end
   if pasta:FindFirstChild(nome) then erro("Ja existe um modelo com esse nome.");return end
   local ok,info=pcall(function() return game:GetService("MarketplaceService"):GetProductInfo(num) end)
   if not ok or info.AssetTypeId~=Enum.AssetType.Model.Value then erro("O ID precisa ser de um Model Roblox.");return end
   local certo,pacote=pcall(function() return game:GetService("InsertService"):LoadAsset(num) end)
   if not certo or not pacote then erro("Modelo nao autorizado para importacao nesta experiencia.");return end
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
   if #pecasFolder:GetChildren()>=LIMITE_TOTAL then return end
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
	return dadosDe(p)
end

-- Caminho livre: movimento continuo. Caminho bloqueado: reposiciona no
-- destino VALIDADO, conforme solicitado; nunca dentro de uma parede/sem piso.
RunService.Heartbeat:Connect(function(dt)
 for p,estado in pairs(movimentacoes) do
  local m=estado.m
  if not p.Parent or not m or not m.Parent or m:GetAttribute("SelecionadorId")~=p.UserId or not podeMexer(p,m) then
   movimentacoes[p]=nil
  else
   local base=m:FindFirstChild("Base")
   local dest=grid:destino(m,estado.alvo,estado.alvo.Y)
   if not base or not dest then movimentacoes[p]=nil else
    local pe=base.Position+Vector3.new(0,m:GetAttribute("Invertido")==true and BASE_ALT/2 or -BASE_ALT/2,0)
    local delta=dest-pe
    if delta.Magnitude<.005 then movimentacoes[p]=nil else
     local step=delta.Magnitude
     local candidate=pe+delta.Unit*step
     local nextPos=grid:destino(m,candidate,candidate.Y)
     if not nextPos or not grid:segmento(m,pe,nextPos) then
      nextPos=dest -- Fallback intencional: ignora SOMENTE bloqueio do trajeto.
     end
     base.CFrame=CFrame.new(nextPos.X,nextPos.Y+(m:GetAttribute("Invertido")==true and -BASE_ALT/2 or BASE_ALT/2),nextPos.Z)*CFrame.Angles(0,0,math.pi/2)
     aplicar(m);mudou=true
     if (nextPos-dest).Magnitude<.005 then movimentacoes[p]=nil end
    end
   end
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

game:BindToClose(function()
	salvar(true)
end)

task.spawn(function()
	while true do
		task.wait(8)
		salvar(false)
	end
end)

carregar()

remotes:SetAttribute("NexoraTokenVersao","2.9")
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
