-- Nao inicializa ficha/controles no lobby, mesmo em instalacao incorreta.
local NexoraRS=game:GetService("ReplicatedStorage")
local NexoraPlayer=game:GetService("Players").LocalPlayer
local NexoraStart=os.clock()
while not NexoraRS:GetAttribute("NexoraPlace") and os.clock()-NexoraStart<30 do task.wait(.1) end
if NexoraRS:GetAttribute("NexoraPlace")~="mesa" then return end
while not NexoraPlayer:GetAttribute("NexoraSalaPronta") and os.clock()-NexoraStart<180 do task.wait(.1) end
if not NexoraPlayer:GetAttribute("NexoraSalaPronta") then return end
-- Nexora V1.2 Oficial 5.2.1 - pacote completo
--[[
TIPO: LocalScript
ONDE: StarterPlayer > StarterPlayerScripts
NOME: TokenGui
Board, selecao, imagem/Model, arrasto mouse/camera e redimensionamento. Grade interna: nao depende do UI_Kit.
Substitua o conteudo inteiro; nao mantenha copias de versoes anteriores.
]]

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ContentProvider = game:GetService("ContentProvider")

local function entradaTouch()
 local ok,value=pcall(function() return UIS.PreferredInput==Enum.PreferredInput.Touch end)
 return ok and value==true
end

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local function log(txt)
	print("[OrdemP] TokenGui: " .. tostring(txt))
end

--==============================================================
-- CORES
--==============================================================
local COR = {
	fundo = Color3.fromRGB(9,8,16),
	painel = Color3.fromRGB(17,15,30),
	card = Color3.fromRGB(25,22,44),
	card2 = Color3.fromRGB(33,29,58),
	borda = Color3.fromRGB(66,54,112),
	ciano = Color3.fromRGB(178,120,255),
	roxo = Color3.fromRGB(245,190,95),
	branco = Color3.fromRGB(240,236,255),
	fraco = Color3.fromRGB(160,150,196),
	ok = Color3.fromRGB(80,225,170),
	ruim = Color3.fromRGB(255,96,120),
	bolinha = Color3.fromRGB(14, 112, 56),   -- preta/verde do token revelado
	luz = Color3.fromRGB(225,205,255),     -- cone de luz
}

local function criar(classe,props,pai)
 local obj=Instance.new(classe)
 if obj:IsA("BasePart") and props and props.CanCollide~=nil then obj.CanCollide=props.CanCollide end
 for k,v in pairs(props or {}) do if k~="CanCollide" then obj[k]=v end end
 if pai then obj.Parent=pai end
 return obj
end

local function canto(raio, pai)
	return criar("UICorner", { CornerRadius = UDim.new(0, raio) }, pai)
end

--==============================================================
-- TEXTURA DAS IMAGENS
-- No jogo publicado, ID de ADESIVO nao carrega em ImageLabel
-- com "rbxassetid". Entao o cartao usa o thumbnail do asset,
-- quando a miniatura estiver disponivel. A imagem no mapa usa rbxassetid (recorte
-- limpo); se nao carregar, cai no thumbnail.
--==============================================================
local cacheTextura = {}

local function thumbDe(num)
	return "rbxthumb://type=Asset&id=" .. tostring(num) .. "&w=420&h=420"
end

local function texturaDe(idOuNome, aplicar)
	local num = tostring(idOuNome or ""):match("(%d+)")
	if not num then
		aplicar("")
		return
	end
	local cache = cacheTextura[num]
	if cache ~= nil then
		aplicar(cache)
		return
	end
	local url = "rbxassetid://" .. num
	task.spawn(function()
		local boa = url
		local okPreload = pcall(function()
			local probe = Instance.new("ImageLabel")
			probe.Name = "NexoraProbe"
			probe.Size = UDim2.fromOffset(8, 8)
			probe.BackgroundTransparency = 1
			probe.Visible = false
			probe.Image = url
			probe.Parent = playerGui
			local carregou = false
			ContentProvider:PreloadAsync({ probe }, function(_, status)
				if status == Enum.AssetFetchStatus.Success then
					carregou = true
				end
			end)
			probe:Destroy()
			if not carregou then
				boa = thumbDe(num)
			end
		end)
		if not okPreload then
			boa = thumbDe(num)
		end
		cacheTextura[num] = boa
		pcall(function()
			aplicar(boa)
		end)
	end)
end

local function prepararFacesPista(clone)
 for _,face in ipairs(clone:GetDescendants()) do
  if face:IsA("Decal") or face:IsA("Texture") then
   local original=face.Texture
   if type(original)=="string" and original~="" then
    task.spawn(function()
     local loaded=false
     local ok=pcall(function() ContentProvider:PreloadAsync({face},function(_,status) if status==Enum.AssetFetchStatus.Success then loaded=true end end) end)
     if not face.Parent then return end
     if not ok or not loaded then
      local num=original:match("(%d+)")
      if num then
       local fallback="rbxthumb://type=Asset&id="..num.."&w=420&h=420"
       local probe=Instance.new("ImageLabel");probe.Image=fallback
       local preview=false
       pcall(function() ContentProvider:PreloadAsync({probe},function(_,status) if status==Enum.AssetFetchStatus.Success then preview=true end end) end)
       probe:Destroy()
       if face.Parent and preview then face.Texture=fallback end
      end
      warn("[Nexora] Face da pista nao carregou diretamente: "..original..". Verifique permissoes/moderacao; miniatura e apenas contingencia.")
     end
    end)
   end
  end
 end
end

--==============================================================
-- ESPERA O SERVIDOR
--==============================================================
local remotes = ReplicatedStorage:WaitForChild("OrdemRemotes", 25)
if not remotes then
	log("PAROU: pasta OrdemRemotes nao existe (ligue o TokenServer)")
	return
end

local pecaControl = remotes:WaitForChild("PecaControl", 15)
local getDados = remotes:WaitForChild("GetPecaDados", 15)
local pecaAviso = remotes:WaitForChild("PecaAviso", 15)

if not (pecaControl and getDados and pecaAviso) then
	log("PAROU: PecaControl / GetPecaDados nao existem (TokenServer desligado?)")
	return
end

local pecasFolder = workspace:WaitForChild("OrdemPecas", 20)
if not pecasFolder then
	log("PAROU: Workspace.OrdemPecas nao existe")
	return
end

log("remotes e OrdemPecas encontrados")

--==============================================================
-- ESTADO
--==============================================================
local dados = {
	papel = "Player",
	id = "",
	imagens = {},
 tokens = {},
	pastas = {},
	mapa = {},
	objetos = {},
}
local CORES_PASTAS={
 {"Vermelho",220,45,65},{"Roxo",148,92,255},{"Amarelo Dourado",224,178,42},
 {"Cinza",140,150,165},{"Branca",238,244,255},{"Laranja",240,130,45},
 {"Verde",52,196,120},{"Azul",45,140,240},{"Rosa",236,110,170},
 {"Marrom",150,96,62},{"Turquesa",40,200,200},{"Preta",26,30,42}}
local function corPasta(nome)
 for _,v in ipairs(CORES_PASTAS) do if v[1]==nome then return Color3.fromRGB(v[2],v[3],v[4]) end end
 return COR.card
end
local abrirSeletorCor=function() end
local souMestre = false
local minhaId = ""
local pastaAtual = "TODAS"
local cliquePista=nil
local modo = nil            -- nil | "revelar" | "apagar" | "redim" | "luz"
local selecionarRemote = remotes:WaitForChild("SelecionarToken",25)
if not selecionarRemote then warn("[OrdemP] TokenGui: falta SelecionarToken. Atualize TokenServer.");return end
local selecionada = nil
local copiaToken = nil -- Ctrl+C guarda o token; Ctrl+V pede a copia ao servidor
local function selecionarToken(m)
 local ok,livre=pcall(function() return selecionarRemote:InvokeServer(m) end)
 if ok and livre then selecionada=m; return true end
 log(ok and "token ocupado ou sem permissao" or ("erro ao selecionar: "..tostring(livre)))
 return false
end
local visuais = {}          -- [Model] = visual
local donoDoVisual = {}     -- [BasePart] = Model
local arrastando = nil
local alcaArrasto = nil

local pastaVisual = criar("Folder", { Name = "NexoraVisualTokens" })
pastaVisual.Parent = workspace

--==============================================================
-- PARTICULAS DE TELA / BOARD
--==============================================================
local anterior=playerGui:FindFirstChild("NexoraTokenGui")
if anterior then anterior:Destroy() end
local gui = criar("ScreenGui", {
	Name = "NexoraTokenGui",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 215,
})
gui.Parent = playerGui

local guideOverlay=nil
local painel = criar("Frame", {
	Name = "Board",
	AnchorPoint = Vector2.new(0, .5),
	Position = UDim2.new(0, 12, .5, 0),
	Size = UDim2.fromOffset(520, 460),
	BackgroundColor3 = COR.fundo,
	BackgroundTransparency = 0.04,
	BorderSizePixel = 0,
	Visible = false,
}, gui)
canto(12, painel)
criar("UIStroke", { Color = COR.ciano, Thickness = 1.5, Transparency = 0.35 }, painel)
criar("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingLeft = UDim.new(0, 8),
	PaddingRight = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }, painel)

local escala = criar("UIScale", { Scale = 1 }, painel)

-- cabecalho -----------------------------------------------------
criar("TextLabel", {
	Name = "Titulo",
	Position = UDim2.fromOffset(2, 0),
	Size = UDim2.fromOffset(80, 20),
	BackgroundTransparency = 1,
	Text = "PASTAS",
	TextColor3 = COR.ciano,
	TextSize = 13,
	Font = Enum.Font.GothamBold,
	TextXAlignment = Enum.TextXAlignment.Left,
}, painel)

local contador = criar("TextLabel", {
	Name = "Contador",
	Position = UDim2.fromOffset(70, 1),
	Size = UDim2.fromOffset(150, 18),
	BackgroundTransparency = 1,
	Text = "0 no mapa",
	TextColor3 = COR.fraco,
	TextSize = 10,
	Font = Enum.Font.Gotham,
	TextXAlignment = Enum.TextXAlignment.Left,
}, painel)

local btnFechar = criar("TextButton", {
	Name = "X",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, 0, 0, -1),
	Size = UDim2.fromOffset(22, 22),
	BackgroundColor3 = COR.card,
	Text = "X",
	TextColor3 = COR.branco,
	TextSize = 12,
	Font = Enum.Font.GothamBold,
	AutoButtonColor = false,
	BorderSizePixel = 0,
}, painel)
canto(6, btnFechar)

-- abas ----------------------------------------------------------
local abas = criar("ScrollingFrame", {
	Name = "Abas",
	Position = UDim2.fromOffset(0, 28),
	Size = UDim2.new(0, 120, 1, -62),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 0,
	ScrollingDirection = Enum.ScrollingDirection.Y,
	CanvasSize = UDim2.new(0, 0, 0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	ClipsDescendants = true,
}, painel)
criar("UIListLayout", { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 4),
	SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center }, abas)

-- grade ---------------------------------------------------------
local grade = criar("ScrollingFrame", {
	Name = "Grade",
	Position = UDim2.fromOffset(128, 28),
	Size = UDim2.new(1, -274, 1, -62),
	BackgroundColor3 = COR.painel,
	BackgroundTransparency = 0.35,
	BorderSizePixel = 0,
	ScrollBarThickness = 3,
	ScrollBarImageColor3 = COR.borda,
	CanvasSize = UDim2.new(0, 0, 0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	ClipsDescendants = true,
}, painel)
canto(8, grade)
criar("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4),
	PaddingRight = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4) }, grade)
criar("UIGridLayout", { CellSize = UDim2.fromOffset(50, 50), CellPadding = UDim2.fromOffset(4, 4),
	SortOrder = Enum.SortOrder.LayoutOrder, FillDirectionMaxCells = 4 }, grade)

-- coluna de acoes ------------------------------------------------
local btnAcao = {}
local acoes = {
	{ chave = "revelar", texto = "Revelar", cor = COR.ciano },
	{ chave = "apagar", texto = "Apagar", cor = COR.ruim },
	{ chave = "redim", texto = "Red", cor = COR.roxo },
 { chave = "colisao", texto = "Colisão", cor = COR.ciano },
 { chave = "travar", texto = "Travar", cor = COR.roxo },
}

for i, a in ipairs(acoes) do
	local b = criar("TextButton", {
		Name = "B_" .. a.chave,
		Position = UDim2.new(1, -138 + ((i-1)%2)*68, 0, 50 + math.floor((i-1)/2)*68),
		Size = UDim2.fromOffset(62, 62),
  TextWrapped = true,
		BackgroundColor3 = COR.card,
		Text = a.texto,
		TextColor3 = COR.branco,
		TextSize = 11,
		Font = Enum.Font.GothamMedium,
		AutoButtonColor = false,
		BorderSizePixel = 0,
	}, painel)
	canto(6, b)
	criar("UIStroke", { Color = COR.borda, Thickness = 1, Transparency = 0.3 }, b)
	btnAcao[a.chave] = b
end

-- rodape ---------------------------------------------------------
local btnCriar = criar("TextButton", {
	Name = "Criar",
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, 0, 1, 0),
	Size = UDim2.new(1, 0, 0, 32),
	BackgroundColor3 = COR.ciano,
	Text = "Adicionar",
	TextColor3 = COR.fundo,
	TextSize = 11,
	Font = Enum.Font.GothamBold,
	AutoButtonColor = false,
	BorderSizePixel = 0,
}, painel)
canto(6, btnCriar)

-- botao Tkn ------------------------------------------------------
local btnTkn = criar("TextButton", {
	Name = "BotaoTkn",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -14, 0, 138),
	Size = UDim2.fromOffset(50, 50),
	BackgroundColor3 = COR.painel,
	BackgroundTransparency = 0.05,
	Text = "Tkn",
	TextColor3 = COR.branco,
	TextSize = 11,
	Font = Enum.Font.GothamBold,
	AutoButtonColor = false,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 10,
}, gui)
canto(8, btnTkn)
criar("UIStroke", { Color = COR.ciano, Thickness = 2, Transparency = 0.25 }, btnTkn)

local btnCam=criar("TextButton",{Name="BotaoCam",AnchorPoint=Vector2.new(1,0),Text="Cam",Size=UDim2.fromOffset(54,54),BackgroundColor3=COR.painel,TextColor3=COR.branco,TextSize=13,Font=Enum.Font.GothamBold,BorderSizePixel=0,ZIndex=10,Visible=false},gui)
canto(8,btnCam);criar("UIStroke",{Color=COR.ciano,Thickness=2,Transparency=.25},btnCam)
btnCam.Activated:Connect(function()
 if _G.Nexora_CamClique then _G.Nexora_CamClique() else warn("[Nexora] Instale CamGui e CamServer da V4.2.") end
end)
local tituloOpcoes=criar("TextLabel",{Name="TituloOpcoes",Text="Opções",BackgroundTransparency=1,TextColor3=COR.branco,TextSize=12,Font=Enum.Font.GothamMedium,TextXAlignment=Enum.TextXAlignment.Left},painel)
local function ajustarTamanhos()
 local cam=workspace.CurrentCamera
 local vp=(cam and cam.ViewportSize) or Vector2.new(1280,720)
 local celular=UIS.TouchEnabled==true and (UIS.KeyboardEnabled~=true or entradaTouch())
 local bw=math.min(celular and 320 or 520,math.max(240,vp.X-(celular and 76 or 24)))
 local bh=math.min(460,math.max(300,vp.Y*.64))
 painel.Size=UDim2.fromOffset(bw,bh)
 escala.Scale=math.min(1,math.max(.1,(vp.Y-(celular and 124 or 24))/bh),math.max(.1,(vp.X-24)/bw))

 painel.AnchorPoint=Vector2.new(0,.5)
 painel.Position=UDim2.new(0,12,.5,0)
 -- Coluna esquerda permanente de pastas; catalogo e opcoes a direita.
 local baixo=bh<380
 local folderW=celular and 92 or 128
 local rightX=folderW+8
 local rightW=bw-16-rightX
 local actionGap=4
 local actionWidth=bw-16
 local actionSide=math.min(celular and 48 or (baixo and 40 or 56),math.floor((actionWidth-3*actionGap)/4))
 local actionsH=2*actionSide+actionGap
 local actionTop=bh-16-32-8-actionsH
 abas.Position=UDim2.fromOffset(0,28)
 abas.Size=UDim2.fromOffset(folderW,math.max(40,actionTop-54))
 abas.ScrollBarThickness=3
 local foldersLayout=abas:FindFirstChildOfClass("UIListLayout")
 if foldersLayout then foldersLayout.VerticalAlignment=Enum.VerticalAlignment.Top end
 grade.Position=UDim2.fromOffset(rightX,28)
 grade.Size=UDim2.fromOffset(rightW,math.max(40,actionTop-60))
 local gridLayout=grade:FindFirstChildOfClass("UIGridLayout")
 if gridLayout then
  local count=rightW<200 and 2 or 3
  local cell=math.floor((rightW-12-(count-1)*4)/count)
  gridLayout.CellSize=UDim2.fromOffset(cell,cell)
  gridLayout.FillDirectionMaxCells=count
 end
 tituloOpcoes.Position=UDim2.fromOffset(0,actionTop-22)
 tituloOpcoes.Size=UDim2.fromOffset(actionWidth,18)
 btnCriar.Size=UDim2.fromOffset(rightW,32)
 -- Grade fixa: quatro colunas e duas linhas, sem duplicar acoes.
 local start=math.max(0,(actionWidth-(4*actionSide+3*actionGap))/2)
 local compactActions={"revelar","apagar","redim","colisao","travar"}
 for i,key in ipairs(compactActions) do
  local btn=btnAcao[key]
  btn.Size=UDim2.fromOffset(actionSide,actionSide)
  btn.Position=UDim2.fromOffset(start+((i-1)%4)*(actionSide+actionGap),actionTop+math.floor((i-1)/4)*(actionSide+actionGap))
  btn.TextSize=celular and 10 or 11
 end
 local lado=celular and 38 or 54
 local marg=celular and 10 or 14
 local topo=celular and 12 or 18
 btnCam.Size=UDim2.fromOffset(lado,lado)
 btnCam.Position=UDim2.new(1,-marg,0,topo+3*(lado+10))
 btnCam.TextSize=celular and 11 or 13
 btnTkn.TextSize=celular and 11 or 13
 btnTkn.Size=UDim2.fromOffset(lado,lado)
 btnTkn.Position=UDim2.new(1,-marg,0,topo+2*(lado+10))
 local c=btnTkn:FindFirstChildOfClass("UICorner")
 if c then c.CornerRadius=UDim.new(0,8) end
end

task.spawn(function()
	local cam = workspace.CurrentCamera
	while cam == nil do
		task.wait(0.2)
		cam = workspace.CurrentCamera
	end
	ajustarTamanhos()
	cam:GetPropertyChangedSignal("ViewportSize"):Connect(ajustarTamanhos)
end)


local btnLimpar=criar("TextButton",{Name="LimparMapa",Text="Limpar",Position=UDim2.new(1,-70,0,186),Size=UDim2.fromOffset(62,62),TextWrapped=true,BackgroundColor3=COR.card,TextColor3=COR.ruim,TextSize=12,Font=Enum.Font.GothamBold,BorderSizePixel=0,Visible=false},painel);canto(6,btnLimpar)
local function ajustarLimpar()
 local bw=painel.Size.X.Offset
 local bh=painel.Size.Y.Offset
 local rightX=abas.Size.X.Offset+8
 local rightW=bw-16-rightX
 local side=math.min(bh<380 and 40 or 56,math.floor((rightW-8)/3))
 local start=rightX+math.max(0,(rightW-(3*side+8))/2)
 local actionTop=bh-16-32-8-(2*side+8+36+6)
 btnLimpar.Size=UDim2.fromOffset(side,side)
 btnLimpar.Position=UDim2.fromOffset(start+2*(side+4),actionTop+36+6+side+8)
end
ajustarLimpar()
if workspace.CurrentCamera then workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(ajustarLimpar) end
btnLimpar.Activated:Connect(function()
 if not souMestre then return end
 if gui:FindFirstChild("ConfirmarLimparMapa") then return end
 local overlay=criar("TextButton",{Name="ConfirmarLimparMapa",Size=UDim2.fromScale(1,1),Text="",BackgroundColor3=Color3.new(0,0,0),BackgroundTransparency=.35,AutoButtonColor=false,ZIndex=120},gui)
 local box=criar("Frame",{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.new(1,-24,0,174),BackgroundColor3=COR.painel,ZIndex=121},overlay);canto(10,box)
 criar("UISizeConstraint",{MaxSize=Vector2.new(430,174)},box)
 criar("TextLabel",{Position=UDim2.fromOffset(14,14),Size=UDim2.new(1,-28,0,86),Text="Apagar todos os tokens e modelos colocados no mapa?\nEsta acao nao pode ser desfeita.",TextWrapped=true,TextSize=16,TextColor3=COR.branco,BackgroundTransparency=1,ZIndex=122},box)
 for i,label in ipairs({"Cancelar","Confirmar"}) do
  local btn=criar("TextButton",{Name="Limpar_"..label,Text=label,Position=UDim2.new((i-1)*.5,12,1,-56),Size=UDim2.new(.5,-24,0,40),BackgroundColor3=COR.card,TextColor3=i==2 and COR.ruim or COR.branco,TextSize=14,ZIndex=122},box);canto(6,btn)
  btn.Activated:Connect(function() if i==2 then pecaControl:FireServer("limparMapa",true) end;overlay:Destroy() end)
 end
end)
RunService.RenderStepped:Connect(function() btnLimpar.Visible=souMestre end)

-- borda de selecao + alcas ----------------------------------------
local selBorda = criar("Frame", {
	Name = "Selecao",
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 5,
}, gui)
criar("UIStroke", { Color = COR.ciano, Thickness = 2, Transparency = 0.1 }, selBorda)

-- Quatro bolinhas: topo, base, direita e esquerda. Sem setas nem cantos.
local SINAIS_ALCA={{0,-1},{0,1},{1,0},{-1,0}}
local alcas={}
for i=1,4 do
 local al=criar("TextButton",{
  Name="BolinhaRedim"..i,Size=UDim2.fromOffset(28,28),
  BackgroundTransparency=1,Text="",AutoButtonColor=false,
  BorderSizePixel=0,Visible=false,ZIndex=8,
 },gui)
 local disco=criar("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(16,16),BackgroundColor3=COR.ciano,BorderSizePixel=0,ZIndex=9},al)
 criar("UICorner",{CornerRadius=UDim.new(0,4)},disco)
 criar("UIStroke",{Color=COR.fundo,Thickness=2},disco)
 alcas[i]=al
end

--==============================================================
-- DADOS
--==============================================================
local atualizarGrade
local atualizarAbas
local atualizarContador
local pontoNaFrente
local abrirMenuPasta
local abrirNovaPasta
local abrirMini
local fecharMini
local atualizarMini
local arrasteBoard          -- arrastar imagem do board pro mapa
local pontoSolta            -- onde o mouse soltou (chao)
local formulario
local mini, miniAlvo, miniDrag
local miniFiltro = "TODAS"
local miniAba, miniAbas, miniGrade

local function limparId(t)
	local s = tostring(t or "")
	local melhor = nil
	for num in string.gmatch(s, "%d+") do
		if #num >= 1 and #num <= 20 then
			if not melhor or #num > #melhor then melhor = num end
		end
	end
	return melhor
end

local function aplicarDados(d)
	if type(d) ~= "table" then return end
 if d.erro then warn("[OrdemP] "..d.erro);return end
 if d.aviso then return end
 if d.imagens==nil and d.objetos==nil and d.papel==nil then return end
	dados = d
	souMestre = (d.papel == "Mestre")
	minhaId = tostring(d.id or "")
	if d.imagens == nil then d.imagens = {} end
 if d.tokens == nil then d.tokens = {} end
	if d.pastas == nil then d.pastas = {} end
	if d.mapa == nil then d.mapa = {} end
	if d.objetos == nil then d.objetos = {} end
	btnTkn.Visible = (d.papel == "Mestre" or d.papel == "Player")
 btnCam.Visible=btnTkn.Visible
	btnAcao.revelar.Visible = souMestre
	atualizarAbas()
	atualizarGrade()
	atualizarContador()
end

local function pedirDados()
	task.spawn(function()
		local ok, d = pcall(function() return getDados:InvokeServer() end)
		if ok and type(d) == "table" then
			aplicarDados(d)
		else
			log("GetPecaDados falhou: " .. tostring(d))
		end
	end)
end

atualizarContador = function()
	local n = 0
	for _, m in ipairs(pecasFolder:GetChildren()) do
		if m:IsA("Model") then n = n + 1 end
	end
	contador.Text = n .. " no mapa"
end

atualizarAbas = function()
	for _, c in ipairs(abas:GetChildren()) do
		if c:IsA("TextButton") then c:Destroy() end
	end

	local lista = { "TODAS", "3DModelos", "Pistas" }
	for _, n in ipairs(dados.pastas) do
		table.insert(lista, n)
	end

	for i, nome in ipairs(lista) do
		local ativo = (pastaAtual == nome)
		local b = criar("TextButton", {
			Name = "Aba_" .. i,
			Size = UDim2.new(1,-6,0,32),
			BackgroundColor3 = (nome=="TODAS" or nome=="3DModelos" or nome=="Pistas") and Color3.fromRGB(0,0,0) or corPasta((dados.cores or {})[nome]),
			Text = nome=="TODAS" and "Todos" or (nome=="3DModelos" and "Modelos" or nome),
			TextColor3 = (dados.cores or {})[nome]=="Branca" and COR.fundo or COR.branco,
			TextSize = 11,
   TextStrokeTransparency=1,
			Font = Enum.Font.GothamMedium,
			AutoButtonColor = false,
			BorderSizePixel = 0,
			LayoutOrder = i,
		}, abas)
		canto(5, b)
		criar("UIStroke", { Color = ativo and COR.branco or COR.borda, Thickness = 1, Transparency = ativo and 0.4 or 0.65, ApplyStrokeMode=Enum.ApplyStrokeMode.Border }, b)

  if nome~="TODAS" and nome~="3DModelos" and nome~="Pistas" then
   b.TextXAlignment=Enum.TextXAlignment.Left;b.TextTruncate=Enum.TextTruncate.AtEnd
   criar("UIPadding",{PaddingLeft=UDim.new(0,5),PaddingRight=UDim.new(0,24)},b)
   local dots=criar("TextButton",{Name="OpcoesPasta",AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,0,0,0),Size=UDim2.fromOffset(30,32),Text="...",BackgroundColor3=COR.card2,TextColor3=COR.ciano,TextSize=13,BorderSizePixel=0,ZIndex=3},b)
   dots.Activated:Connect(function() abrirMenuPasta(nome) end)
  end

		b.Activated:Connect(function()
			pastaAtual = nome
			atualizarAbas()
			atualizarGrade()
		end)
	end

	local mais = criar("TextButton", {
		Name = "Nova",
		Size = UDim2.new(1,-6,0,32),
		BackgroundColor3 = COR.card2,
		Text = "+",
		TextColor3 = COR.ciano,
		TextSize = 13,
		Font = Enum.Font.GothamBold,
		AutoButtonColor = false,
		BorderSizePixel = 0,
		LayoutOrder = 100,
	}, abas)
	canto(5, mais)
	mais.Activated:Connect(function() abrirNovaPasta() end)
end

atualizarGrade = function()
	for _, c in ipairs(grade:GetChildren()) do
		if c:IsA("TextButton") or c:IsA("Frame") or c:IsA("TextLabel") then c:Destroy() end
	end

	local mostrando = {}
 if pastaAtual=="3DModelos" or pastaAtual=="TODAS" then
  for _,nome in ipairs(dados.objetos or {}) do table.insert(mostrando,{id=nome,ref=nome,obj=true}) end
 end
 if pastaAtual=="Pistas" or pastaAtual=="TODAS" then
  for _,pista in ipairs(dados.pistas or {}) do
   table.insert(mostrando,{id=pista.id,ref=pista.id,nome=pista.nome,modelo=pista.modelo,obj=true,pista=true})
  end
 end
 for _,t in ipairs(dados.tokens or {}) do
  local pasta=dados.mapa[t.id]
  if pastaAtual=="TODAS" or pasta==pastaAtual then
   table.insert(mostrando,{id=t.frente1:match("(%d+)"),ref=t.id,nome=t.nome})
  end
 end

	if #mostrando == 0 then
		local vazio = criar("TextLabel", {
			Size = UDim2.new(1, 0, 0, 40),
			BackgroundTransparency = 1,
			Text = (pastaAtual == "TODAS") and "sem tokens - clique em Adicionar" or "pasta vazia",
			TextColor3 = COR.fraco,
			TextSize = 10,
			Font = Enum.Font.Gotham,
		}, grade)
		return
	end

	for i, item in ipairs(mostrando) do
		local card = criar("Frame", {
			Name = "Card_" .. item.id,
			Size = UDim2.fromOffset(50, 50),
			BackgroundColor3 = COR.card,
			BorderSizePixel = 0,
			LayoutOrder = i,
			ClipsDescendants = true,
		}, grade)
		canto(6, card)
		criar("UIStroke", { Color = COR.borda, Thickness = 1, Transparency = 0.4 }, card)

		local foto = criar("ImageLabel", {
			Size = UDim2.new(1, -4, 1, -4),
			Position = UDim2.fromOffset(2, 2),
			BackgroundTransparency = 1,
			Image = item.obj and "" or thumbDe(item.id),
			ScaleType = Enum.ScaleType.Fit,
			Visible = true,
		}, card)
		-- se o thumbnail falhar, tenta o ID cru uma vez
		if item.obj then
   foto.Visible=false
   local vp=criar("ViewportFrame",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1},card)
   local origem=workspace:FindFirstChild(item.pista and "Pistas" or "3DModelos")
   local original=origem and origem:FindFirstChild(item.modelo or item.ref)
   if original then
    local clone=original:Clone()
    if item.pista then prepararFacesPista(clone) end
    if clone:IsA("BasePart") then local wrap=Instance.new("Model");clone.Parent=wrap;wrap.PrimaryPart=clone;clone=wrap end
    for _,o in ipairs(clone:GetDescendants()) do
     if o:IsA("LuaSourceContainer") or o:IsA("Light") then o:Destroy()
     elseif o:IsA("BasePart") then o.LocalTransparencyModifier=0;if original:GetAttribute("ImagemPista")==true then o.Transparency=1 end end
    end
    clone.Parent=vp
    local ok,cf,size=pcall(function() return clone:GetBoundingBox() end)
    if ok then
     local cam=criar("Camera",{},vp)
     cam.CFrame=CFrame.lookAt(cf.Position+Vector3.new(1,0.6,1).Unit*size.Magnitude*1.1,cf.Position)
     vp.CurrentCamera=cam
    end
   end
   criar("TextLabel",{Position=UDim2.new(0,0,1,-12),Size=UDim2.new(1,0,0,12),Text=item.nome or item.ref,TextSize=8,TextTruncate=Enum.TextTruncate.AtEnd,TextColor3=COR.branco,BackgroundColor3=COR.fundo,BackgroundTransparency=0.3},card)
  else
   foto.Image = thumbDe(item.id)
   foto.Size=UDim2.new(1,-4,1,-16)
   criar("TextLabel",{Position=UDim2.new(0,0,1,-13),Size=UDim2.new(1,0,0,13),Text=item.nome or "Token",TextSize=8,TextTruncate=Enum.TextTruncate.AtEnd,TextColor3=COR.branco,BackgroundColor3=COR.fundo,BackgroundTransparency=0.15},card)
  end

		local clicar = criar("TextButton", {
			Name = "Clicar",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Text = "",
			AutoButtonColor = false,
		}, card)
		-- clicar NAO cria mais token: tem que ARRASTAR a imagem
		-- para o mapa e soltar onde quer o token
		clicar.InputBegan:Connect(function(inp)
   if item.pista and not souMestre then return end
			if inp.UserInputType ~= Enum.UserInputType.MouseButton1
				and inp.UserInputType ~= Enum.UserInputType.Touch then return end
			arrasteBoard = {
				ref = item.ref,
    obj = item.obj,pista=item.pista,
				id = item.id,
				x = inp.Position.X,
				y = inp.Position.Y,
				ativo = false,
			}
		end)

		local bPasta = criar("TextButton", {
			Name = "Pasta",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -1, 0, 1),
			Size = UDim2.fromOffset(28, 28),
			BackgroundColor3 = COR.fundo,
			BackgroundTransparency = 0.15,
			Text = "...",
			TextColor3 = COR.ciano,
			TextSize = 12,
			Font = Enum.Font.GothamBold,
			AutoButtonColor = false,
			BorderSizePixel = 0,
			ZIndex = 3,
		}, card)
		canto(4, bPasta)
		bPasta.Activated:Connect(function() arrasteBoard=nil;abrirMenuPasta(item.ref,item.pista and "pista" or (item.obj and "modelo" or "token")) end)
	end
end

--==============================================================
-- MENUS DE PASTA
--==============================================================
local menu = nil
local function fecharMenu()
	if menu then menu:Destroy(); menu = nil end
end

local function painelMenu(titulo)
	fecharMenu()
	menu = criar("Frame", {
		Name = "Menu",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(240, 176),
		BackgroundColor3 = COR.fundo,
		BorderSizePixel = 0,
		ZIndex = 50,
	}, gui)
	canto(10, menu)
	criar("UIStroke", { Color = COR.ciano, Thickness = 1.5, Transparency = 0.3 }, menu)
	criar("TextLabel", {
		Position = UDim2.fromOffset(12, 8),
		Size = UDim2.new(1, -24, 0, 20),
		BackgroundTransparency = 1,
		Text = titulo,
		TextColor3 = COR.ciano,
		TextSize = 12,
		Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, menu)
 local scale=criar("UIScale",{Scale=1},menu)
 local function adaptarMenu()
  local cam=workspace.CurrentCamera;local vp=cam and cam.ViewportSize or Vector2.new(1280,720)
  scale.Scale=math.min(1,(vp.X-24)/math.max(1,menu.Size.X.Offset),(vp.Y-24)/math.max(1,menu.Size.Y.Offset))
 end
 menu:GetPropertyChangedSignal("Size"):Connect(adaptarMenu);adaptarMenu()
 return menu
end

local function botaoMenu(pai, y, texto, cor, funcao)
	local b = criar("TextButton", {
		Position = UDim2.fromOffset(12, y),
		Size = UDim2.new(1, -24, 0, 38),
		BackgroundColor3 = COR.card,
		Text = texto,
		TextColor3 = cor or COR.branco,
		TextSize = 11,
		Font = Enum.Font.GothamMedium,
		AutoButtonColor = false,
		BorderSizePixel = 0,
	}, pai)
	canto(6, b)
	criar("UIStroke", { Color = COR.borda, Thickness = 1, Transparency = 0.35 }, b)
	b.Activated:Connect(funcao)
	return b
end

abrirMenuPasta = function(id,tipoItem)
	-- id pode ser o ID de uma imagem ou o nome de uma pasta
	local ehPasta = false
	for _, n in ipairs(dados.pastas) do
		if n == id then ehPasta = true end
	end

	if ehPasta and not tipoItem then
		local p = painelMenu("PASTA: " .. id)
  p.Size=UDim2.fromOffset(270,214)
		local campo = criar("TextBox", {
			Position = UDim2.fromOffset(12, 34),
			Size = UDim2.new(1, -24, 0, 26),
			BackgroundColor3 = COR.painel,
			Text = id,
			TextColor3 = COR.branco,
			TextSize = 11,
			Font = Enum.Font.Gotham,
			ClearTextOnFocus = false,
			BorderSizePixel = 0,
		}, p)
		canto(6, campo)
		criar("UIPadding", { PaddingLeft = UDim.new(0, 6) }, campo)

		botaoMenu(p, 66, "Renomear para o nome acima", COR.ciano, function()
			local novo = campo.Text
			pecaControl:FireServer("renomearPasta", id, novo)
			pastaAtual = novo
			fecharMenu()
		end)
		botaoMenu(p, 110, "Apagar pasta (os tokens ficam)", COR.ruim, function()
			pecaControl:FireServer("delFolder", id)
			if pastaAtual == id then pastaAtual = "TODAS" end
			fecharMenu()
		end)
		botaoMenu(p, 164, "Fechar", COR.fraco, fecharMenu)
		return
	end

	local p = painelMenu(tipoItem=="pista" and "OPCOES DA PISTA" or (tipoItem=="modelo" and "OPCOES DO MODELO" or "OPCOES DO TOKEN"))
 p.Size=UDim2.fromOffset(270,344)
 local content=criar("ScrollingFrame",{Position=UDim2.fromOffset(0,30),Size=UDim2.new(1,0,1,-64),CanvasSize=UDim2.fromOffset(0,0),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=3,BackgroundTransparency=1,BorderSizePixel=0,ZIndex=51},p)
 local isToken=false
 for _,t in ipairs(dados.tokens or {}) do if t.id==id then isToken=true end end
 local offset=0
 if isToken or tipoItem=="token" then
  botaoMenu(content,0,"Apagar token do board",COR.ruim,function() pecaControl:FireServer("deleteToken",id);fecharMenu() end)
  offset=44
 elseif tipoItem=="modelo" then
  botaoMenu(content,0,"Apagar modelo do board",COR.ruim,function() pecaControl:FireServer("deleteModel",id);fecharMenu() end)
  offset=44
 elseif tipoItem=="pista" and souMestre then
  botaoMenu(content,0,"Apagar pista do board",COR.ruim,function() pecaControl:FireServer("delPista",id);fecharMenu() end)
  offset=44
 end
 if tipoItem=="modelo" or tipoItem=="pista" then
  criar("TextLabel",{Position=UDim2.fromOffset(12,offset),Size=UDim2.new(1,-24,0,76),Text="Remove do catalogo. Copias ja colocadas no mapa permanecem. Para apaga-las, use Apagar e clique na peca.",TextWrapped=true,TextSize=12,TextColor3=COR.branco,BackgroundTransparency=1},content)
  botaoMenu(p,294,"Fechar",COR.fraco,fecharMenu)
  return
 end
 botaoMenu(p,294,"Fechar",COR.fraco,fecharMenu)
	local y = offset
	local opcoes = { { "Sem pasta (Todas)", nil } }
	for _, n in ipairs(dados.pastas) do table.insert(opcoes, { n, n }) end

	for _, op in ipairs(opcoes) do
		botaoMenu(content, y, op[1], op[2] and COR.branco or COR.fraco, function()
			pecaControl:FireServer("assign", id, op[2])
			fecharMenu()
		end)
		y = y + 44
	end
	botaoMenu(content, y, "Nova pasta...", COR.ciano, function()
		abrirNovaPasta()
	end)
end

abrirSeletorCor=function(p,y,selected,onChange)
 for i,v in ipairs(CORES_PASTAS) do
  local nome=v[1]
  local b=criar("TextButton",{Name="CorPasta_"..nome,Position=UDim2.new(((i-1)%4)/4,12,0,y+math.floor((i-1)/4)*32),Size=UDim2.new(.25,-18,0,26),Text=selected==nome and "✓" or "",TextColor3=nome=="Branca" and COR.fundo or COR.branco,TextSize=13,BackgroundColor3=Color3.fromRGB(v[2],v[3],v[4]),BorderSizePixel=0,ZIndex=85},p);canto(4,b)
  b.Activated:Connect(function()
   onChange(nome)
   for _,c in ipairs(p:GetChildren()) do if c:IsA("TextButton") and c.Name:sub(1,9)=="CorPasta_" then c.Text=c==b and "✓" or "" end end
  end)
 end
end
abrirNovaPasta = function()
 local p=painelMenu("NOVA PASTA")
 p.Size=UDim2.fromOffset(280,268)
 local campo=criar("TextBox",{Name="NomeNovaPasta",Position=UDim2.fromOffset(12,38),Size=UDim2.new(1,-24,0,28),BackgroundColor3=COR.painel,Text="",PlaceholderText="nome da pasta",TextColor3=COR.branco,TextSize=11,ClearTextOnFocus=false,BorderSizePixel=0},p);canto(6,campo)
 local cor="Azul"
 abrirSeletorCor(p,76,cor,function(v) cor=v end)
 botaoMenu(p,176,"Criar",COR.ciano,function()
  local nome=campo.Text
  if nome and nome~="" then pecaControl:FireServer("newFolder",nome,cor);pastaAtual=nome end
  fecharMenu()
 end)
 botaoMenu(p,220,"Cancelar",COR.fraco,fecharMenu)
end

--==============================================================
-- VISUAL NO MAPA
--==============================================================
local function souDono(m,movimento)
 if m:GetAttribute("Pista")==true and not souMestre then return false end
 local donoLock=m:GetAttribute("SelecionadorId")
 if donoLock and donoLock~=player.UserId then return false end
	if souMestre then return true end
 if movimento and m:GetAttribute("MovimentoLivre")==true then return true end
	local d = tonumber(m:GetAttribute("Dono"))
	if d == nil or d == 0 then return true end   -- token antigo, sem dono
	return d == player.UserId
end

local function visivel(m)
 if m:GetAttribute("Pista")==true then return true end
	if m:GetAttribute("Revelado") == true then return true end
	if m:GetAttribute("Dono") == player.UserId then return true end
	return souMestre
end

local function removerVisual(m)
	local v = visuais[m]
	if not v then return end
	for _, p in ipairs(v.partes) do
		donoDoVisual[p] = nil
	end
	if v.hit then v.hit:Destroy() end
 if v.raiz then v.raiz:Destroy() end
	if v.bola then v.bola:Destroy() end
	if v.luzPart then v.luzPart:Destroy() end
 if v.disco then v.disco:Destroy() end
	visuais[m] = nil
end

-- Estado visivel ao dono/Mestre: vermelho oculto, verde revelado, azul ocupado.
local function criarBolinha(m)
 if m:GetAttribute("Tipo")=="obj" then return nil end
	local b = criar("Part", {
		Name = "Bolinha_" .. m.Name,
		Size = Vector3.new(0.42, 0.42, 0.42),
		Shape = Enum.PartType.Ball,
		Anchored = true,
		CanCollide = false,
		CanTouch = false,
		CanQuery = false,
		CastShadow = false,
		Material = Enum.Material.Neon,
		Color = COR.bolinha,
		Transparency = 1,
		TopSurface = Enum.SurfaceType.Smooth,
		BottomSurface = Enum.SurfaceType.Smooth,
	})
	b.Parent = pastaVisual
	return b
end

-- SpotLight nativo: cone real de iluminacao, sem cilindros/PointLight.
local function anexarLuz(v)
 local foco=criar("Part",{Name="FocoSpot",Size=Vector3.new(0.1,0.1,0.1),Anchored=true,CanCollide=false,CanTouch=false,CanQuery=false,CastShadow=false,Transparency=1},pastaVisual)
 v.luzPart=foco
 v.luz=criar("SpotLight",{Name="ConeLighting",Face=Enum.NormalId.Front,Angle=180,Range=35,Brightness=2.5,Shadows=true,Color=COR.luz,Enabled=false},foco)
 if not v.pista then v.disco=criar("Part",{Name="PeCircular",Shape=Enum.PartType.Cylinder,Size=Vector3.new(0.12,0.6,0.6),Anchored=true,CanCollide=false,CanTouch=false,CanQuery=false,CastShadow=false,Material=Enum.Material.SmoothPlastic,Color=Color3.fromRGB(20,65,75),Transparency=0.2},pastaVisual) end
end

-- area de PEGAR do token = a imagem inteira (nao 90%).
-- o pe (disco circular de colisao) fica embaixo e NAO faz parte daqui:
-- clicar nele nao arrasta nada.
local function tamanhoHit(w, h)
	return Vector3.new(math.max(0.05, w + 0.06), math.max(0.05, h + 0.06), 0.25)
end

local function cloneComoModel(original)
 local clone=original:Clone()
 if clone:IsA("BasePart") then
  local wrapper=Instance.new("Model");wrapper.Name=clone.Name
  clone.Parent=wrapper;wrapper.PrimaryPart=clone
  return wrapper
 end
 return clone
end
local function acharModelo(nome,pista)
 local pasta = workspace:FindFirstChild(pista and "Pistas" or "3DModelos")
 return pasta and pasta:FindFirstChild(tostring(nome))
end
local function prepararEntrada(m,v)
 if m:GetAttribute("Entrando")~=true then return end
 v.entrada=os.clock();v.fade={}
 for _,part in ipairs(v.partes) do if part:IsA("BasePart") then table.insert(v.fade,{o=part,b=part.Transparency}) end end
 for _,decal in ipairs({v.frenteDecal,v.costasDecal}) do if decal then table.insert(v.fade,{o=decal,b=decal.Transparency or 0}) end end
end
local function criarVisual(m)
	local tipo = m:GetAttribute("Tipo")
	local v = { tipo = tipo, pista = m:GetAttribute("Pista")==true, partes = {}, raiz = nil, base = nil, img = nil, modelo = nil, luz = nil }

	if tipo == "obj" then
		local original = acharModelo(m:GetAttribute("TokenName"),m:GetAttribute("Pista")==true)
		if not original then
			v.raiz = criar("Model", { Name = "FaltaModelo" })
			v.raiz.Parent = pastaVisual
			visuais[m] = v
			return v
		end

		local clone = cloneComoModel(original)
		clone.Name = "Vis_" .. m.Name
  if m:GetAttribute("Pista")==true then prepararFacesPista(clone) end
		v.modelo = clone
		v.raiz = clone

		for _, p in ipairs(clone:GetDescendants()) do
			if p:IsA("BasePart") then
				p.Anchored = true
    p.LocalTransparencyModifier=0
    if original:GetAttribute("ImagemPista")==true then p.Transparency=1 end
				p.CanCollide = false
				p.CanTouch = false
				p.CastShadow = false
				p.CanQuery = m:GetAttribute("Pista")~=true
    if p:IsA("MeshPart") then pcall(function() p.RenderFidelity=Enum.RenderFidelity.Precise end) end
				donoDoVisual[p] = m
				table.insert(v.partes, p)
			elseif p:IsA("LuaSourceContainer") or p:IsA("Light") or p:IsA("ClickDetector") then
				p:Destroy()
			end
		end

		local ok, cf, size = pcall(function() return clone:GetBoundingBox() end)
		if ok and size.X > 0 then
			v.tam0 = size
   v.escalaOriginal=clone:GetScale()
   v.offsetPivot=cf:ToObjectSpace(clone:GetPivot())
   v.rot0=cf.Rotation
		end
		clone.Parent = pastaVisual
  -- Area clicavel propria: Models sem geometria opaca tambem podem ser pegos.
  v.hit=criar("Part",{Name="HitModel_"..m.Name,Size=ok and size or Vector3.new(2,2,2),Anchored=true,CanCollide=false,CanTouch=false,CanQuery=true,Transparency=1},pastaVisual)
  donoDoVisual[v.hit]=m; table.insert(v.partes,v.hit)
		v.nome = m.Name
		-- Modelos e pistas nao recebem bolinha; apenas tokens de imagem.
		anexarLuz(v)
  prepararEntrada(m,v)
		visuais[m] = v
		return v
	end

	-- imagem: parte transparente + decal, e uma hitbox 10% menor
	local w = tonumber(m:GetAttribute("W")) or 2.6
	local h = tonumber(m:GetAttribute("H")) or 3.8
	local id = tostring(m:GetAttribute("ImageId") or ""):match("(%d+)") or ""

	local img = criar("Part", {
		Name = "Img_" .. m.Name,
		Size = Vector3.new(w, h, 0.06),
		Anchored = true,
		CanCollide = false,
		CanTouch = false,
		CanQuery = false,
		CastShadow = false,
		Transparency = 1,
		Material = Enum.Material.SmoothPlastic,
		TopSurface = Enum.SurfaceType.Smooth,
		BottomSurface = Enum.SurfaceType.Smooth,
	})
 local d1 = criar("Decal", { Face = Enum.NormalId.Front, Texture = "" }, img)
 local d2 = criar("Decal", { Face = Enum.NormalId.Back, Texture = "" }, img)
 v.frenteDecal=d1;v.costasDecal=d2

	local hit = criar("Part", {
		Name = "Hit_" .. m.Name,
		Size = tamanhoHit(w, h),
		Anchored = true,
		CanCollide = false,
		CanTouch = false,
		CanQuery = true,
		CastShadow = false,
		Transparency = 1,
		Material = Enum.Material.SmoothPlastic,
	})

	v.img = img
	v.hit = hit
	v.raiz = img
	v.nome = m.Name
	v.imgId = tostring(m:GetAttribute("ImageId") or "")
	v.bola = criarBolinha(m)
	anexarLuz(v)

	donoDoVisual[hit] = m
	table.insert(v.partes, hit)
	table.insert(v.partes, img)

	img.Parent = pastaVisual
	hit.Parent = pastaVisual
 prepararEntrada(m,v)
	visuais[m] = v
	return v
end

--==============================================================
-- POSICAO / RAIOS
--==============================================================
-- altura do chao/piso NAQUELE ponto.
-- Antes o raio comecava 60 studs ACIMA da referencia: dentro de uma casa
-- ele acertava o TELHADO primeiro e o token ia parar no teto. Agora o raio
-- comeca logo acima da altura do token (dentro do comodo) e, se ainda
-- pegar uma laje acima da referencia, procura o piso por baixo dela.
local function raioChao(x, z, yInicio)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { pastaVisual, pecasFolder }
	params.IgnoreWater = true
	local r = workspace:Raycast(Vector3.new(x, yInicio, z), Vector3.new(0, -900, 0), params)
	if r then return r.Position.Y end
	return nil
end

local function chaoDe(x, z, yRef)
	-- comeca praticamente na altura do token: assim o raio nasce DENTRO do
	-- comodo e acha o piso, em vez de bater no telhado por cima
	local y0 = yRef + 0.2
	local y = raioChao(x, z, y0)
	if y and y > yRef + 2.5 then
		-- bateu em teto/laje acima de onde o token esta: desce a partir
		-- da propria altura dele pra achar o piso do comodo
		local y2 = raioChao(x, z, yRef - 0.3)
		if y2 then y = y2 end
	end
	return y
end

local function peDaPeca(m)
	local base = m:FindFirstChild("Base")
	local corpo = m:FindFirstChild("Corpo")
	if base then
		return Vector3.new(base.Position.X, base.Position.Y + (m:GetAttribute("Invertido")==true and 1 or -1)*(tonumber(m:GetAttribute("BaseAlt")) or 0.12)/2, base.Position.Z)
	elseif corpo then
		return Vector3.new(corpo.Position.X, corpo.Position.Y - corpo.Size.Y / 2, corpo.Position.Z)
	end
	return Vector3.new(0, 0, 0)
end

pontoNaFrente = function()
	local cam = workspace.CurrentCamera
	local olhar = Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z)
	if olhar.Magnitude < 0.01 then olhar = Vector3.new(0, 0, -1) end
	local alvo = cam.CFrame.Position + olhar.Unit * 14
	local y = chaoDe(alvo.X, alvo.Z, cam.CFrame.Position.Y)
	return Vector3.new(alvo.X, y or cam.CFrame.Position.Y, alvo.Z)
end

local function tokenNoPonto(x,y)
 local cam=workspace.CurrentCamera;if not cam then return nil end
 local ray=cam:ViewportPointToRay(x,y)
  -- Precise projected quadrilateral of hitbox is handled by ray/OBB slabs.
 local best,bestPoint,bestT=nil,nil,math.huge
 for m,v in pairs(visuais) do
  local hit=v.hit
  if hit and hit.Parent and visivel(m) then
   local localO=hit.CFrame:PointToObjectSpace(ray.Origin)
   local localD=hit.CFrame:VectorToObjectSpace(ray.Direction)
   local enter,leave=0,math.huge
   for _,k in ipairs({"X","Y","Z"}) do
    local half=hit.Size[k]/2;local o,d=localO[k],localD[k]
    if math.abs(d)<1e-7 then if math.abs(o)>half then enter=math.huge;leave=-math.huge;break end
    else
     local t0,t1=(-half-o)/d,(half-o)/d
     if t0>t1 then t0,t1=t1,t0 end
     enter=math.max(enter,t0);leave=math.min(leave,t1)
    end
   end
   if enter<=leave and enter<bestT then best,bestT=m,enter;bestPoint=ray.Origin+ray.Direction*enter end
  end
 end
 return best,bestPoint
end

local function pontoNoPlano(x, y, plano)
	local cam = workspace.CurrentCamera
	local raio = cam:ViewportPointToRay(x, y)
	local den = raio.Direction:Dot(plano.n)
	if math.abs(den) < 1e-5 then return nil end
	local t = (plano.p - raio.Origin):Dot(plano.n) / den
	if t <= 0 then return nil end
	return raio.Origin + raio.Direction * t
end

-- Cursor livre: aceita pisos consultaveis mesmo sem CanCollide e Terrain.
local grid={altura=2.5}
function grid:params()
 local list={pastaVisual,pecasFolder}
 for _,name in ipairs({"3DModelos","Pistas"}) do local f=workspace:FindFirstChild(name);if f then table.insert(list,f) end end
 for _,p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(list,p.Character) end end
 local rp=RaycastParams.new();rp.FilterType=Enum.RaycastFilterType.Exclude;rp.FilterDescendantsInstances=list;rp.RespectCanCollide=false;rp.IgnoreWater=false
 return rp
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
 local ray=cam:ViewportPointToRay(x,y);local rp=self:params()
 local start=ray.Origin
 for i=1,24 do
  local hit=workspace:Raycast(start,ray.Direction*12000,rp)
  if not hit then return nil end
  if (invertido and hit.Normal.Y<-.01) or (not invertido and hit.Normal.Y>.01) then return hit.Position end
  -- RaycastParams returns a copy of its filter; reassign explicitly.
  local list=rp.FilterDescendantsInstances;table.insert(list,hit.Instance);rp.FilterDescendantsInstances=list
  start=hit.Position+ray.Direction*.02
 end
 return nil
end
pontoSolta=function(x,y)
 local cam=workspace.CurrentCamera;if not cam then return nil end
 return grid:superficieCursor(cam,x,y) or grid:plano(cam,x,y,0,24)
end

local function sobreInterface(x,y)
 if _G.Nexora_SobreInterface and _G.Nexora_SobreInterface(x,y) then return true end
 local ok,lista=pcall(function() return playerGui:GetGuiObjectsAtPosition(x,y) end)
 if not ok then return false end
 for _,o in ipairs(lista) do
  if o.Visible and (o:IsA("GuiButton") or o:IsA("TextBox")) then return true end
  if o.Visible and o:IsDescendantOf(painel) and painel.Visible then return true end
  if o.Visible and mini and o:IsDescendantOf(mini) then return true end
 end
 return false
end

--==============================================================
-- MODO / SELECAO
--==============================================================
local function pintarAcoes()
 btnAcao.redim.Visible=true
	for chave, b in pairs(btnAcao) do
		local ativo = (modo == chave)
		b.BackgroundColor3 = ativo and COR.ciano or COR.card
		b.TextColor3 = ativo and COR.fundo or COR.branco
	end
	if modo == "apagar" then
		btnAcao.apagar.BackgroundColor3 = COR.ruim
		btnAcao.apagar.TextColor3 = COR.branco
	elseif modo == "revelar" then
		btnAcao.revelar.BackgroundColor3 = COR.ciano
		btnAcao.revelar.TextColor3 = COR.fundo
	elseif modo == "colisao" then
		btnAcao.colisao.BackgroundColor3 = COR.ciano
		btnAcao.colisao.TextColor3 = COR.fundo
	end
 local modelo=selecionada and selecionada:GetAttribute("Tipo")=="obj"
 btnAcao.travar.Text=modelo and selecionada:GetAttribute("Travado")==true and "Destravar" or "Travar"
 btnAcao.colisao.Visible=true
 if modelo then btnAcao.colisao.Text=selecionada:GetAttribute("Colisao")==true and "Colisão ON" or "Colisão" end
end

-- token mais perto da camera (pra abrir as bolinhas na hora)
local function tokenMaisPerto()
	local cam = workspace.CurrentCamera
	if not cam then return nil end
	local melhor, dist = nil, 1e9
	for m, v in pairs(visuais) do
		if m.Parent and v.raiz and v.raiz.Parent and souDono(m) then
			local d = (peDaPeca(m) - cam.CFrame.Position).Magnitude
			if d < dist then melhor, dist = m, d end
		end
	end
	if dist > 220 then return nil end
	return melhor
end

local function setModo(novo)
	modo = novo
	pintarAcoes()
	if novo == "redim" then
		-- ja seleciona o token mais proximo: as setas aparecem na hora
		if not selecionada then selecionarToken(tokenMaisPerto()) end
		if selecionada then
			log("modo: redim - setas no token mais perto (clique em outro pra trocar)")
			return
		end
	end
	if novo == nil then
		-- mantem selecionado ate clicar fora
		log("modo: normal (arrastar)")
	else
		log("modo: " .. novo .. " - clique num token")
	end
end

--==============================================================
-- ARRASTO LIMITADO EM COORDENADAS DE TELA
--==============================================================
local function terminarArrasto(enviar)
	local a = arrastando
	if not a then return end
	arrastando = nil
	if enviar and a.ativo and a.m and a.m.Parent then
		log(string.format("soltei o token em %.1f, %.1f, %.1f", a.alvo.X, a.alvo.Y, a.alvo.Z))
		pecaControl:FireServer("move", a.m, a.alvo)
	end
end

-- V4.2: plano estavel da V4.2, limite por gesto e clique sem deslocamento.
local LIMITE_ARRASTO=30 -- studs a partir do inicio; Alt remove somente este limite
local function iniciarArrasto(m,x,y,pontoPego)
 local cam=workspace.CurrentCamera
 if not cam or not selecionarToken(m) then return end
 if m:GetAttribute("Travado")==true then log("modelo travado");return end
 local pe=peDaPeca(m)
 local altura=pontoPego and (pontoPego.Y-pe.Y) or 0
 local depth=((pontoPego or pe)-cam.CFrame.Position).Magnitude
 arrastando={m=m,invertido=m:GetAttribute("Invertido")==true,input=nil,alvo=pe,origem=pe,
  ultimo=0,px=x,py=y,inicioX=x,inicioY=y,anteriorX=x,anteriorY=y,
  alturaPega=altura,camada=pe.Y,planoY=pe.Y+altura,depth=depth,ativo=false}
 log("token selecionado; arraste para mover, Alt libera distancia")
end
local function atualizarDestinoArrasto()
 local a=arrastando;local cam=workspace.CurrentCamera
 if not a or not cam or not a.m.Parent or a.pad then return end
 if a.m:GetAttribute("Travado")==true then arrastando=nil;return end
 local dx,dy=a.px-a.inicioX,a.py-a.inicioY
 if not a.ativo then
  local threshold=a.input and a.input.UserInputType==Enum.UserInputType.Touch and 10 or 6
  if dx*dx+dy*dy<threshold*threshold then return end
  a.ativo=true
 end
 if a.px==a.anteriorX and a.py==a.anteriorY then return false end
 local livre=UIS:IsKeyDown(Enum.KeyCode.LeftAlt) or UIS:IsKeyDown(Enum.KeyCode.RightAlt)
 local invertido=a.m:GetAttribute("Invertido")==true
 if a.invertido~=invertido then
  a.invertido=invertido;a.alvo=peDaPeca(a.m);a.camada=a.alvo.Y;a.planoY=a.camada
  a.anteriorX,a.anteriorY=a.px,a.py
 end
 -- Projeta ambos os pontos com a MESMA camera e na mesma altura.
 -- Camera Seguir nao se soma ao deslocamento e nao gera realimentacao.
 local prev=grid:plano(cam,a.anteriorX,a.anteriorY,a.planoY,a.depth)
 local now=grid:plano(cam,a.px,a.py,a.planoY,a.depth)
 local point=a.alvo+Vector3.new(now.X-prev.X,0,now.Z-prev.Z)
 local surface=grid:superficieCursor(cam,a.px,a.py,invertido)
 local ref=a.camada
 if livre and surface then
  point=surface;ref=surface.Y+.03*(invertido and -1 or 1)
 elseif surface then
  local horizontal=Vector3.new(surface.X-point.X,0,surface.Z-point.Z).Magnitude
  if math.abs(surface.Y-a.camada)<=grid.altura and horizontal<=.75 then
   ref=surface.Y+.03*(invertido and -1 or 1)
  end
 end
 local dest=Vector3.new(point.X,ref,point.Z)
 if not livre then
  local delta=dest-a.origem
  if delta.Magnitude>LIMITE_ARRASTO then dest=a.origem+delta.Unit*LIMITE_ARRASTO end
 end
 a.alvo=dest;a.camada=dest.Y
 a.anteriorX,a.anteriorY=a.px,a.py
 a.pendente=true
end
local function moverArrasto(x,y)
 local a=arrastando;if not a or a.pad or x~=x or y~=y then return end
 a.px,a.py=x,y
 atualizarDestinoArrasto()
end
RunService.RenderStepped:Connect(function()
 local a=arrastando
 if a then
  atualizarDestinoArrasto()
  if a.ativo and a.pendente and a.m.Parent and a.m:GetAttribute("Travado")~=true and os.clock()-a.ultimo>=1/30 then
   a.pendente=false;a.ultimo=os.clock();pecaControl:FireServer("move",a.m,a.alvo)
  end
 end
end)

-- Controles de toque: nunca aparecem num PC apenas por sua janela ser pequena.
local oldTouch=playerGui:FindFirstChild("NexoraTokenTouchGui");if oldTouch then oldTouch:Destroy() end
local touchGui=criar("ScreenGui",{Name="NexoraTokenTouchGui",ResetOnSpawn=false,IgnoreGuiInset=true,DisplayOrder=500,ZIndexBehavior=Enum.ZIndexBehavior.Sibling},playerGui)
local touchBar=criar("Frame",{Name="ControlesTokenMobile",AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,12),Size=UDim2.fromOffset(234,44),BackgroundColor3=COR.painel,BorderSizePixel=0,Visible=false,ZIndex=80},touchGui)
canto(9,touchBar)
local touchBtns={}
for i,item in ipairs({{"1","aparencia",1,42},{"2","aparencia",2,42},{"F","luz",nil,42},{"Z","turn",nil,42},{"T","inverter",nil,42},{"D","deitar",nil,42}}) do
 local x=({4,50,96,142,188,234})[i]
 local btn=criar("TextButton",{Name="Mobile_"..item[1],Text=item[1],Position=UDim2.fromOffset(x,4),Size=UDim2.fromOffset(item[4],36),BackgroundColor3=COR.card,TextColor3=COR.branco,TextSize=15,Font=Enum.Font.GothamBold,BorderSizePixel=0,ZIndex=81},touchBar);canto(6,btn)
 btn.Activated:Connect(function()
  local m=selecionada
  if m and m.Parent and souDono(m) and (m:GetAttribute("SelecionadorId")==nil or m:GetAttribute("SelecionadorId")==player.UserId) then pecaControl:FireServer(item[2],m,item[3]) end
 end)
 touchBtns[item[1]]=btn
end
RunService.RenderStepped:Connect(function()
 local m=selecionada
 local mobile=UIS.TouchEnabled==true and (UIS.KeyboardEnabled~=true or entradaTouch())
 local lock=m and m:GetAttribute("SelecionadorId")
 local selected=m and m.Parent and (lock==nil or lock==player.UserId) and souDono(m)
 touchBar.Visible=mobile and selected and not guideOverlay and not formulario and not _G.Nexora_UIBloqueada or false
 local vp=workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280,720)
 touchBar.AnchorPoint=Vector2.new(.5,0)
 local inset=game:GetService("GuiService"):GetGuiInset()
 touchBar.Position=UDim2.new(.5,0,0,math.max(12,inset.Y+8))
 local sc=touchBar:FindFirstChildOfClass("UIScale")
 if not sc then sc=criar("UIScale",{Scale=1},touchBar) end
 sc.Scale=math.min(1,math.max(.1,(vp.X-24)/280))
 if selected then
  local image=m:GetAttribute("Tipo")=="img"
  for _,n in ipairs({"1","2","T","D"}) do touchBtns[n].Visible=image end
  touchBtns["1"].BackgroundColor3=m:GetAttribute("Aparencia")==1 and COR.roxo or COR.card
  touchBtns["2"].BackgroundColor3=m:GetAttribute("Aparencia")==2 and COR.roxo or COR.card
  touchBtns["F"].BackgroundColor3=m:GetAttribute("Luz")==true and COR.roxo or COR.card
  touchBtns["T"].BackgroundColor3=m:GetAttribute("Invertido")==true and COR.roxo or COR.card
  touchBtns["D"].BackgroundColor3=m:GetAttribute("Deitado")==true and COR.roxo or COR.card
 end
end)

--==============================================================
-- CLIQUE NO MAPA
--==============================================================
-- V4.2: touchpad exclusivo de pecas; o dedo nao precisa acompanhar a hitbox.
local function celularReal() return UIS.TouchEnabled==true and (UIS.KeyboardEnabled~=true or entradaTouch()) end
local pad=criar("Frame",{Name="ControlePecaTouch",AnchorPoint=Vector2.new(0,.5),Position=UDim2.new(0,12,.5,0),Size=UDim2.fromOffset(178,216),BackgroundColor3=COR.painel,Visible=false,ZIndex=70},gui);canto(10,pad)
criar("TextLabel",{Position=UDim2.fromOffset(8,4),Size=UDim2.new(1,-16,0,24),Text="Mover seleção",TextColor3=COR.ciano,TextSize=13,BackgroundTransparency=1,ZIndex=71},pad)
local area=criar("TextButton",{Name="AreaTouchPeca",Position=UDim2.fromOffset(8,32),Size=UDim2.fromOffset(162,128),Text="Arraste aqui",TextColor3=COR.branco,TextSize=15,BackgroundColor3=COR.card,AutoButtonColor=false,Active=true,ZIndex=71},pad);canto(8,area)
local sairPad=criar("TextButton",{Name="SoltarSelecao",Position=UDim2.fromOffset(8,168),Size=UDim2.fromOffset(78,38),Text="Soltar",TextColor3=COR.branco,TextSize=12,BackgroundColor3=COR.card,ZIndex=71},pad);canto(8,sairPad)
local examinarPad=criar("TextButton",{Name="ExaminarSelecao",Position=UDim2.fromOffset(92,168),Size=UDim2.fromOffset(78,38),Text="Examinar",TextColor3=COR.branco,TextSize=12,BackgroundColor3=COR.card,ZIndex=71},pad);canto(8,examinarPad)
sairPad.Activated:Connect(function() terminarArrasto(true);selecionarToken(nil);_G.Nexora_TokenSelecionado=false end)
examinarPad.Activated:Connect(function()
 if selecionada and selecionada:GetAttribute("Pista")==true and _G.Nexora_VerPista then _G.Nexora_VerPista(selecionada) end
end)
area.InputBegan:Connect(function(input)
 if input.UserInputType~=Enum.UserInputType.Touch or not celularReal() then return end
 local m=selecionada
 if not m or not m.Parent or m:GetAttribute("Travado")==true or not souDono(m,true) then return end
 terminarArrasto(true)
 local pe=peDaPeca(m)
 arrastando={m=m,input=input,pad=true,ativo=true,pendente=false,origem=pe,alvo=pe,ultimo=0,last=input.Position}
 _G.Nexora_MovendoPeca=true
end)
UIS.InputChanged:Connect(function(input)
 local a=arrastando
 if not a or not a.pad or input~=a.input then return end
 if a.m:GetAttribute("Travado")==true then terminarArrasto(false);return end
 local cam=workspace.CurrentCamera;if not cam then return end
 local delta=input.Position-a.last;a.last=input.Position
 local right=Vector3.new(cam.CFrame.RightVector.X,0,cam.CFrame.RightVector.Z)
 local forward=Vector3.new(cam.CFrame.LookVector.X,0,cam.CFrame.LookVector.Z)
 if right.Magnitude<.01 then right=Vector3.new(1,0,0) else right=right.Unit end
 if forward.Magnitude<.01 then forward=Vector3.new(0,0,-1) else forward=forward.Unit end
 local target=a.alvo+(right*delta.X-forward*delta.Y)*.08
 local shift=target-a.origem
 if shift.Magnitude>LIMITE_ARRASTO then target=a.origem+shift.Unit*LIMITE_ARRASTO end
 -- Acompanha degraus locais sem trocar de andar a distancia.
 local invertido=a.m:GetAttribute("Invertido")==true
 local origin=target+Vector3.new(0,invertido and -grid.altura or grid.altura,0)
 local direction=Vector3.new(0,invertido and grid.altura*2 or -grid.altura*2,0)
 local hit=workspace:Raycast(origin,direction,grid:params())
 if hit and ((invertido and hit.Normal.Y<-.01) or (not invertido and hit.Normal.Y>.01)) then
  target=Vector3.new(target.X,hit.Position.Y+(invertido and -.03 or .03),target.Z)
 end
 local supportShift=target-a.origem
 if supportShift.Magnitude>LIMITE_ARRASTO then target=a.origem+supportShift.Unit*LIMITE_ARRASTO end
 a.alvo=target;a.pendente=true
end)
RunService.RenderStepped:Connect(function()
 local m=selecionada
 if m and (not m.Parent or not visivel(m) or not souDono(m,true)) then selecionada=nil;m=nil end
 if arrastando and arrastando.m:GetAttribute("Travado")==true then terminarArrasto(false) end
 local blocked=formulario~=nil or guideOverlay~=nil or _G.Nexora_PistaAberta or _G.Nexora_UIBloqueada
 pad.Visible=celularReal() and m~=nil and m:GetAttribute("Travado")~=true and not blocked
 examinarPad.Visible=m~=nil and m:GetAttribute("Pista")==true
 _G.Nexora_TokenSelecionado=celularReal() and m~=nil
 _G.Nexora_MovendoPeca=arrastando~=nil and arrastando.pad==true
 if blocked and arrastando then terminarArrasto(false) end
 pintarAcoes()
 local cam=workspace.CurrentCamera
 if cam then
  local vp=cam.ViewportSize
  local ps=pad:FindFirstChildOfClass("UIScale") or criar("UIScale",{Scale=1},pad)
  ps.Scale=math.min(1,(vp.Y-32)/216,(vp.X*.45)/178)
 end
end)

UIS.InputBegan:Connect(function(input, processado)
 if _G.Nexora_PistaAberta or _G.Nexora_UIBloqueada then return end
	local tipo = input.UserInputType
 if tipo==Enum.UserInputType.Keyboard then
  if processado or guideOverlay or formulario or UIS:GetFocusedTextBox() then return end
  local m=selecionada
  local ctrl=UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.RightControl)
  if ctrl and input.KeyCode==Enum.KeyCode.C then
   if m and m.Parent and m:GetAttribute("Tipo")=="img" then copiaToken=m;log("token copiado — Ctrl+V cola uma copia ao lado") end
   return
  end
  if ctrl and input.KeyCode==Enum.KeyCode.V then
   local alvo=copiaToken
   if not (alvo and alvo.Parent and souDono(alvo)) then alvo=m end
   if alvo and alvo.Parent and souDono(alvo) then pecaControl:FireServer("duplicar",alvo) end
   return
  end
  if m and m.Parent and souDono(m) then
   if input.KeyCode==Enum.KeyCode.One or input.KeyCode==Enum.KeyCode.KeypadOne then
    pecaControl:FireServer("aparencia",m,1)
   elseif input.KeyCode==Enum.KeyCode.Two or input.KeyCode==Enum.KeyCode.KeypadTwo then
    pecaControl:FireServer("aparencia",m,2)
   elseif input.KeyCode==Enum.KeyCode.T then pecaControl:FireServer("inverter",m)
   elseif input.KeyCode==Enum.KeyCode.X and m:GetAttribute("Tipo")=="img" then pecaControl:FireServer("deitar",m)
   elseif input.KeyCode==Enum.KeyCode.R and m:GetAttribute("Tipo")=="obj" then pecaControl:FireServer("rotate",m)
   elseif input.KeyCode==Enum.KeyCode.Z then pecaControl:FireServer("turn",m)
   elseif input.KeyCode==Enum.KeyCode.F then pecaControl:FireServer("luz",m) end
  end
  return
 end

	if tipo ~= Enum.UserInputType.MouseButton1 and tipo ~= Enum.UserInputType.Touch then return end

	if arrastando or alcaArrasto then return end
	local x, y = input.Position.X, input.Position.Y

	if processado or guideOverlay or formulario or sobreInterface(x, y) then return end

	local m, pontoPego = tokenNoPonto(x, y)
 if celularReal() and modo==nil then
  if not m then terminarArrasto(false);selecionarToken(nil);return end
  if m:GetAttribute("Pista")==true and not souMestre then
   if _G.Nexora_VerPista then _G.Nexora_VerPista(m) end
   return
  end
  if souDono(m,true) then terminarArrasto(false);selecionarToken(m) end
  return
 end
 if m and m:GetAttribute("Pista")==true then
  if not souMestre then
   if _G.Nexora_VerPista then _G.Nexora_VerPista(m) else warn("[Nexora] Instale PistasGui.") end
   return
  end
  if modo==nil then
   cliquePista={m=m,input=input,x=x,y=y,ponto=pontoPego,mexeu=false}
   return -- nao selecionar, mover ou abrir ate diferenciar clique de arrasto
  end
 end

	-- sem modo: arrastar
	if modo == nil then
		if not m then selecionarToken(nil); return end
		if not souDono(m,true) then
			log("token de outro jogador")
			return
		end
		iniciarArrasto(m, x, y, pontoPego)
		if arrastando then
			arrastando.input = input
			arrastando.mouse = (input.UserInputType == Enum.UserInputType.MouseButton1)
			if input.UserInputType == Enum.UserInputType.Touch then
				arrastando.toque0 = os.clock()
				arrastando.x0 = x
				arrastando.y0 = y
				arrastando.px = x
				arrastando.py = y
			end
		end
		return
	end

	-- modos: precisa acertar um token
	if not m then
		selecionarToken(nil)
		return
	end

	if not (modo=="travar" and souMestre) and not souDono(m,modo=="colisao" or modo=="travar") then
		log("esse token nao e seu")
		return
	end

	if modo == "revelar" then
		local novo = not (m:GetAttribute("Revelado") == true)
		pecaControl:FireServer("reveal", m, novo)
		log("revelar: " .. tostring(novo))
		setModo(nil)
	elseif modo == "apagar" then
		pecaControl:FireServer("remove", m)
		log("token apagado")
		setModo(nil)
	elseif modo == "luz" then
  if not selecionarToken(m) then return end
		pecaControl:FireServer("luz", m)
		log("luz do token alternada")
		setModo(nil)
	elseif modo == "travar" then
  if m:GetAttribute("Tipo")=="obj" then pecaControl:FireServer("travar",m);setModo(nil) end
 elseif modo == "colisao" then
  if m:GetAttribute("Tipo")=="obj" then pecaControl:FireServer("colisao",m);setModo(nil) end
 elseif modo == "redim" then
		selecionarToken(m)
		log("token selecionado - arraste as alcas")
	end
end)

UIS.InputChanged:Connect(function(input)
 local c=cliquePista
 if c and ((c.input.UserInputType==Enum.UserInputType.MouseButton1 and input.UserInputType==Enum.UserInputType.MouseMovement) or input==c.input) then
  local dx,dy=input.Position.X-c.x,input.Position.Y-c.y
  local threshold=c.input.UserInputType==Enum.UserInputType.Touch and 16 or 10
  if not c.mexeu and dx*dx+dy*dy>=threshold*threshold then
   c.mexeu=true
   iniciarArrasto(c.m,c.x,c.y,c.ponto)
   if arrastando then arrastando.input=c.input;arrastando.mouse=c.input.UserInputType==Enum.UserInputType.MouseButton1 end
  end
 end
	if not arrastando then return end
 if input.UserInputType==Enum.UserInputType.Touch and arrastando.input~=input then return end
	local tipo = input.UserInputType
	if tipo == Enum.UserInputType.MouseMovement or tipo == Enum.UserInputType.Touch then
		local a = arrastando
		if a.x0 then
			a.px, a.py = input.Position.X, input.Position.Y
			if math.abs(a.px - a.x0) + math.abs(a.py - a.y0) > 18 then
				a.mexeu = true
			end
		end
		moverArrasto(input.Position.X, input.Position.Y)
	end
end)

UIS.InputEnded:Connect(function(input)
	local tipo = input.UserInputType
	if tipo ~= Enum.UserInputType.MouseButton1 and tipo ~= Enum.UserInputType.Touch then return end
	if tipo==Enum.UserInputType.Touch and arrastando and arrastando.input and arrastando.input ~= input then return end
	terminarArrasto(true)
end)


UIS.InputEnded:Connect(function(input)
 local c=cliquePista
 if c and (input==c.input or (c.input.UserInputType==Enum.UserInputType.MouseButton1 and input.UserInputType==Enum.UserInputType.MouseButton1)) then
  cliquePista=nil
  local dx,dy=input.Position.X-c.x,input.Position.Y-c.y
  local threshold=c.input.UserInputType==Enum.UserInputType.Touch and 16 or 10
  if not c.mexeu and dx*dx+dy*dy<threshold*threshold and c.m.Parent and _G.Nexora_VerPista then
   task.defer(function() _G.Nexora_VerPista(c.m) end)
  end
 end
end)
-- rede de seguranca: se o "soltar" se perder, encerra o arrasto
task.spawn(function()
	while true do
		task.wait(0.12)
		if arrastando and not UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
			if arrastando and arrastando.mouse then
				terminarArrasto(true)
			end
		end
	end
end)

-- V4.2: 1/2 escolhem aparencia, T inverte, Z gira 180 e F alterna luz.

--==============================================================
-- BOTOES DO BOARD
--==============================================================
local function alternarBoard(forcar)
	local abrir
	if forcar == nil then
		abrir = not painel.Visible
	else
		abrir = forcar and true or false
	end
	if abrir and _G.Nexora_FecharBoards then _G.Nexora_FecharBoards("tokens") end
 painel.Visible = abrir
	selBorda.Visible = false
	for _, al in ipairs(alcas) do al.Visible = false end
	if not abrir then
		setModo(nil)
		-- mantem o token selecionado ate clicar fora
		fecharMenu()
		fecharMini()
		terminarArrasto(true)
	end
	log("board " .. (abrir and "aberto" or "fechado"))
end

btnTkn.Activated:Connect(function() alternarBoard(nil) end)
btnFechar.Activated:Connect(function() alternarBoard(false) end)

_G.Nexora_TokenBoard = alternarBoard

for chave, b in pairs(btnAcao) do
	b.Activated:Connect(function()
		if modo == chave then
			setModo(nil)
		else
			setModo(chave)
		end
	end)
end

-- Cadastro centralizado; confirmacao so fecha depois de aceito pelo servidor.
fecharMini=function() end
abrirMini=function() end
formulario=nil
local camposCadastro={}
local avisoCadastro=nil
local cadastroPendente=false
local function fecharCadastro()
 if formulario then formulario:Destroy() end
 formulario=nil;camposCadastro={};avisoCadastro=nil;cadastroPendente=false
end
local function abrirCadastro()
 if formulario then return end
 formulario=criar("TextButton",{Name="CadastroToken",Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.new(0,0,0),BackgroundTransparency=0.4,Text="",AutoButtonColor=false,ZIndex=100},gui)
 local box=criar("Frame",{Name="BoardCentral",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.new(1,-24,1,-24),BackgroundColor3=COR.fundo,BorderSizePixel=0,ZIndex=101},formulario)
 criar("UISizeConstraint",{MaxSize=Vector2.new(440,400)},box);canto(12,box)
 criar("UIStroke",{Color=COR.ciano,Thickness=1.5},box)
 criar("TextLabel",{Size=UDim2.new(1,-60,0,36),Position=UDim2.fromOffset(16,0),Text="Adicionar token",TextXAlignment=Enum.TextXAlignment.Left,BackgroundTransparency=1,TextColor3=COR.ciano,Font=Enum.Font.GothamBold,TextSize=17,ZIndex=102},box)
 local x=criar("TextButton",{Position=UDim2.new(1,-36,0,7),Size=UDim2.fromOffset(28,28),Text="X",BackgroundColor3=COR.card,TextColor3=COR.branco,ZIndex=102},box)
 x.Activated:Connect(fecharCadastro)
 local sc=criar("ScrollingFrame",{Position=UDim2.fromOffset(12,42),Size=UDim2.new(1,-24,1,-108),CanvasSize=UDim2.fromOffset(0,270),ScrollBarThickness=3,BackgroundTransparency=1,BorderSizePixel=0,ZIndex=102},box)
 for i,item in ipairs({{"nome","Nome :","Nome do token"},{"frente1","Frente 1","Colar ID da imagem"},{"costas1","Costas 1","Colar ID da imagem"},{"frente2","Frente 2","Colar ID da imagem (opcional)"},{"costas2","Costas 2","Colar ID da imagem (opcional)"}}) do
  local y=(i-1)*54
  criar("TextLabel",{Position=UDim2.fromOffset(0,y),Size=UDim2.new(1,0,0,18),Text=item[2],TextXAlignment=Enum.TextXAlignment.Left,BackgroundTransparency=1,TextColor3=COR.branco,TextSize=12,Font=Enum.Font.GothamMedium,ZIndex=103},sc)
  local field=criar("TextBox",{Position=UDim2.fromOffset(0,y+20),Size=UDim2.new(1,-5,0,28),Text="",PlaceholderText=item[3],ClearTextOnFocus=false,TextXAlignment=Enum.TextXAlignment.Left,BackgroundColor3=COR.painel,TextColor3=COR.branco,PlaceholderColor3=COR.fraco,TextSize=12,Font=Enum.Font.Gotham,BorderSizePixel=0,ZIndex=103},sc)
  canto(6,field);criar("UIPadding",{PaddingLeft=UDim.new(0,8)},field);camposCadastro[item[1]]=field
 end
 avisoCadastro=criar("TextLabel",{Position=UDim2.new(0,12,1,-64),Size=UDim2.new(1,-24,0,24),Text="",TextWrapped=true,BackgroundTransparency=1,TextColor3=COR.ruim,TextSize=11,ZIndex=102},box)
 local salvarBtn=criar("TextButton",{Position=UDim2.new(0,12,1,-36),Size=UDim2.new(1,-24,0,28),Text="Adicionar",BackgroundColor3=COR.ciano,TextColor3=COR.fundo,Font=Enum.Font.GothamBold,TextSize=13,BorderSizePixel=0,ZIndex=102},box);canto(6,salvarBtn)
 salvarBtn.Activated:Connect(function()
  if cadastroPendente then return end
  local t={};for k,v in pairs(camposCadastro) do t[k]=v.Text:match("^%s*(.-)%s*$") end
  if t.nome=="" then avisoCadastro.Text="Informe o nome.";return end
  if not limparId(t.frente1) or not limparId(t.costas1) then avisoCadastro.Text="Informe IDs validos em Frente 1 e Costas 1.";return end
  if (t.frente2~="" or t.costas2~="") and (not limparId(t.frente2) or not limparId(t.costas2)) then avisoCadastro.Text="Preencha as duas faces da aparencia 2, ou deixe ambas vazias.";return end
  cadastroPendente=true;avisoCadastro.Text="Adicionando...";pecaControl:FireServer("addToken",t)
  task.delay(8,function() if formulario and cadastroPendente then cadastroPendente=false;avisoCadastro.Text="Sem confirmacao. Tente novamente." end end)
 end)
end
-- Adicionar: escolha entre Tokens e Modelos.
do
 local function modal(titulo,w,h)
  fecharCadastro()
  formulario=criar("TextButton",{Name="EscolhaAdicionar",Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.new(0,0,0),BackgroundTransparency=.4,Text="",AutoButtonColor=false,ZIndex=100},gui)
  local box=criar("Frame",{Name="AdicionarTipo",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.new(1,-24,1,-24),BackgroundColor3=COR.fundo,BorderSizePixel=0,ZIndex=101},formulario)
  criar("UISizeConstraint",{MaxSize=Vector2.new(w,h)},box);canto(12,box);criar("UIStroke",{Color=COR.ciano,Thickness=1.5},box)
  criar("TextLabel",{Position=UDim2.fromOffset(14,8),Size=UDim2.new(1,-60,0,30),Text=titulo,TextColor3=COR.ciano,TextSize=16,Font=Enum.Font.GothamBold,BackgroundTransparency=1,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=102},box)
  local x=criar("TextButton",{Position=UDim2.new(1,-36,0,8),Size=UDim2.fromOffset(28,28),Text="X",BackgroundColor3=COR.card,TextColor3=COR.branco,ZIndex=102},box);x.Activated:Connect(fecharCadastro)
  return box
 end
 local function modelo(pista)
  local box=modal(pista and "Adicionar pista" or "Adicionar modelo",420,pista and 400 or 250)
  local sc=criar("ScrollingFrame",{Name="CamposPista",Position=UDim2.fromOffset(14,44),Size=UDim2.new(1,-28,1,-114),CanvasSize=UDim2.fromOffset(0,pista and 244 or 128),ScrollBarThickness=4,BackgroundTransparency=1,BorderSizePixel=0,ZIndex=102},box)
  local campos={}
  local specs=pista and {{"nome","Nome da pista"},{"frente","Frente — imagem 1"},{"tras","Trás — imagem 2"},{"id","ID de modelo (se a pista for modelo)"}} or {{"nome","Nome do modelo"},{"id","ID de modelo"}}
  for i,item in ipairs(specs) do
   local y=(i-1)*60
   criar("TextLabel",{Position=UDim2.fromOffset(0,y),Size=UDim2.new(1,-4,0,18),Text=item[2],TextSize=12,TextColor3=COR.branco,Font=Enum.Font.GothamBold,BackgroundTransparency=1,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=103},sc)
   local t=criar("TextBox",{Name=item[1],Position=UDim2.fromOffset(0,y+20),Size=UDim2.new(1,-6,0,32),Text="",PlaceholderText=item[1]=="nome" and "Nome" or "ID ou link",ClearTextOnFocus=false,TextSize=12,TextColor3=COR.branco,BackgroundColor3=COR.painel,BorderSizePixel=0,ZIndex=103},sc);canto(6,t);campos[item[1]]=t
  end
  avisoCadastro=criar("TextLabel",{Position=UDim2.new(0,14,1,-62),Size=UDim2.new(1,-28,0,26),Text="",TextWrapped=true,TextSize=11,TextColor3=COR.ruim,BackgroundTransparency=1,ZIndex=102},box)
  local b=criar("TextButton",{Position=UDim2.new(0,14,1,-32),Size=UDim2.new(1,-28,0,26),Text="Adicionar",TextSize=13,Font=Enum.Font.GothamBold,TextColor3=COR.fundo,BackgroundColor3=COR.ciano,BorderSizePixel=0,ZIndex=102},box);canto(6,b)
  b.Activated:Connect(function()
   if cadastroPendente then return end
   local nome=campos.nome.Text:match("^%s*(.-)%s*$")
   local id=limparId(campos.id.Text)
   local frente=pista and limparId(campos.frente.Text) or nil
   local tras=pista and limparId(campos.tras.Text) or nil
   if nome=="" or (not id and not (frente and tras)) then avisoCadastro.Text="Informe nome e imagens Frente/Trás, ou ID de modelo.";return end
   if id and (frente or tras) then avisoCadastro.Text="Use imagens OU modelo.";return end
   cadastroPendente=true;avisoCadastro.Text=id and "Importando modelo..." or "Criando pista..."
   pecaControl:FireServer(pista and "addPista" or "addModel",{nome=nome,id=id,frente=frente,tras=tras})
   task.delay(10,function() if formulario and cadastroPendente then cadastroPendente=false;avisoCadastro.Text="Sem confirmacao. Tente novamente." end end)
  end)
 end

 btnCriar.Activated:Connect(function()
  local box=modal("Adicionar",360,souMestre and 236 or 180)
  local opcoes={{"Tokens",function() fecharCadastro();abrirCadastro() end},{"Modelos",function() modelo(false) end}}
  if souMestre then table.insert(opcoes,{"Pistas",function() modelo(true) end}) end
  for i,item in ipairs(opcoes) do
   local b=criar("TextButton",{Name=item[1],Position=UDim2.fromOffset(14,48+(i-1)*54),Size=UDim2.new(1,-28,0,42),Text=item[1],TextSize=15,TextColor3=COR.branco,Font=Enum.Font.GothamBold,BackgroundColor3=COR.card,BorderSizePixel=0,ZIndex=102},box);canto(7,b);b.Activated:Connect(item[2])
  end
 end)
end

--==============================================================
-- ARRASTAR IMAGEM DO BOARD PARA O MAPA
-- segura a imagem, arrasta ate o lugar e solta -> token nasce ali
--==============================================================
UIS.InputChanged:Connect(function(input)
	if not arrasteBoard then return end
	local tipo = input.UserInputType
	if tipo ~= Enum.UserInputType.MouseMovement and tipo ~= Enum.UserInputType.Touch then return end
	local d = arrasteBoard
	if math.abs(input.Position.X - d.x) + math.abs(input.Position.Y - d.y) > 7 then
		d.ativo = true
	end
	if d.ativo then
		if not d.fantasma then
			d.fantasma = criar("ImageLabel", {
				Name = "FantasmaBoard",
				Size = UDim2.fromOffset(54, 54),
				BackgroundTransparency = 1,
				Image = thumbDe(d.id),
				ScaleType = Enum.ScaleType.Fit,
				ZIndex = 95,
			}, gui)
		end
		d.fantasma.Position = UDim2.fromOffset(input.Position.X - 27, input.Position.Y - 27)
	end
end)

UIS.InputEnded:Connect(function(input)
	if not arrasteBoard then return end
	local tipo = input.UserInputType
	if tipo ~= Enum.UserInputType.MouseButton1 and tipo ~= Enum.UserInputType.Touch then return end
	local d = arrasteBoard
	arrasteBoard = nil
	if d.fantasma then d.fantasma:Destroy() end
	if not d.ativo then return end   -- clique curto nao cria nada

	local px, py = input.Position.X, input.Position.Y
	if guideOverlay or formulario or sobreInterface(px, py) then
		log("soltei em cima do board - token nao criado")
		return
	end
	local pos = pontoSolta(px, py)
	if not pos then
		log("nao achei o chao onde soltei")
		return
	end
	local yaw=0
 local cam=workspace.CurrentCamera
 if cam then
  local look=Vector3.new(cam.CFrame.Position.X-pos.X,0,cam.CFrame.Position.Z-pos.Z)
  if look.Magnitude>.001 then local cf=CFrame.lookAt(pos,pos+look);local _,y,_=cf:ToOrientation();yaw=math.deg(y) end
 end
 pecaControl:FireServer(d.pista and "spawnPista" or (d.obj and "spawnToken" or "spawn"), d.ref, pos,yaw)
	log(string.format("token criado onde soltei (%.1f, %.1f, %.1f)", pos.X, pos.Y, pos.Z))
end)

--==============================================================
-- ALCAS DE REDIMENSIONAMENTO
--==============================================================
local function projetar(p3)
	local cam = workspace.CurrentCamera
	if not cam then return nil end
	-- WorldToViewportPoint devolve um Vector3 (x,y,z) na API atual,
	-- mas em versoes antigas devolvia 3 numeros. Aceita os dois.
	local ok, a1, a2, a3 = pcall(function() return cam:WorldToViewportPoint(p3) end)
	if not ok or a1 == nil then return nil end
	local px, py, pz
	if type(a1) == "number" then
		px, py, pz = a1, a2, a3
	else
		px, py, pz = a1.X, a1.Y, a1.Z
	end
	if type(px) ~= "number" or type(py) ~= "number" then return nil end
	if type(pz) == "number" and pz <= 0 then return nil end
	return Vector2.new(px, py)
end

local function dadosTela(m)
	local v = visuais[m]
	if not v then return nil end
	local cam = workspace.CurrentCamera
	if not cam then return nil end

	local centro
	local w, h
	if v.tipo == "obj" then
		if not v.modelo then return nil end
		local ok, cf, size = pcall(function() return v.modelo:GetBoundingBox() end)
		if not ok then return nil end
		centro = cf.Position
		w, h = size.X, size.Y
	else
		if not v.img then return nil end
		centro = v.img.Position
		w = v.img.Size.X
		h = v.img.Size.Y
	end

	local p = projetar(centro)
	if not p then return nil end
	local pa = projetar(centro + cam.CFrame.RightVector * (w / 2))
	local pb = projetar(centro + cam.CFrame.UpVector * (h / 2))
	if not (pa and pb) then return nil end

	local pw = math.abs(pa.X - p.X) * 2
	local ph = math.abs(pb.Y - p.Y) * 2
	if pw < 2 or ph < 2 then return nil end
	return p, pw, ph
end

local sinais=SINAIS_ALCA

local function calcularRedim(a,x,y)
 local dx,dy=x-a.x0,y-a.y0
 local w,h=a.w0,a.h0
 local ganho=0.65
 if a.sx~=0 then w=math.max(0.05,a.w0+2*dx*a.escW*a.sx*ganho) end
 if a.sy~=0 then h=math.max(0.05,a.h0+dy*a.escH*a.sy*ganho) end
 if a.m:GetAttribute("Tipo")=="obj" then
  local ratio=a.sx~=0 and w/a.w0 or h/a.h0
  ratio=math.clamp(ratio,0.05,20)
  w,h=a.w0*ratio,a.h0*ratio
 end
 return math.clamp(w,0.05,50000),math.clamp(h,0.05,50000)
end
local function aplicarAlca(a,x,y)
 if not a or a.recusado then return end
 if x~=x or y~=y then return end
 a.w,a.h=calcularRedim(a,x,y)
 local agora=os.clock()
 if agora-(a.ultimo or 0)>0.06 then
  a.ultimo=agora;pecaControl:FireServer("resize",a.m,a.w,a.h)
 end
end

for i, al in ipairs(alcas) do
	al.InputBegan:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
		if alcaArrasto then return end
		local m = selecionada
		if not m then return end
		local _, pw, ph = dadosTela(m)
		if not pw then return end
		local v = visuais[m]
		if not v then return end

  -- Os atributos sao medidas canonicas, nao o bounding box ja rotacionado.
  local w0=tonumber(m:GetAttribute("W")) or 2.6
  local h0=tonumber(m:GetAttribute("H")) or 3.8

		alcaArrasto = {
			i = i,
			m = m,
			w0 = w0,
			h0 = h0,
			escW = math.min(0.12,w0 / math.max(60, pw)),
			escH = math.min(0.12,h0 / math.max(60, ph)),
			sx = sinais[i][1],
			sy = sinais[i][2],
			x0 = input.Position.X,
			y0 = input.Position.Y,
			ultimo = 0,
   input=input,
		}
		log("alca " .. i .. ": arraste para redimensionar")
	end)

	al.InputChanged:Connect(function(input)
		local a = alcaArrasto
		if not a or a.i ~= i then return end
		if input.UserInputType == Enum.UserInputType.Touch and input ~= a.input then return end
		local tipo = input.UserInputType
		if tipo ~= Enum.UserInputType.MouseMovement and tipo ~= Enum.UserInputType.Touch then return end
		aplicarAlca(a, input.Position.X, input.Position.Y)
	end)

	al.InputEnded:Connect(function(input)
		local a = alcaArrasto
		if not a or a.i ~= i then return end
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
		if input.UserInputType == Enum.UserInputType.Touch and input ~= a.input then return end
		alcaArrasto = nil
		if a.w and a.h then
			pecaControl:FireServer("resize", a.m, a.w, a.h)
			log(string.format("tamanho enviado: %.2f x %.2f", a.w, a.h))
		end
	end)
end

UIS.InputChanged:Connect(function(input)
 local a=alcaArrasto
 if not a then return end
 if input.UserInputType==Enum.UserInputType.Touch and input~=a.input then return end
 if input.UserInputType==Enum.UserInputType.MouseMovement or input.UserInputType==Enum.UserInputType.Touch then
  aplicarAlca(a,input.Position.X,input.Position.Y)
 end
end)
UIS.InputEnded:Connect(function(input)
 if input.UserInputType~=Enum.UserInputType.MouseButton1 and input.UserInputType~=Enum.UserInputType.Touch then return end
 local a=alcaArrasto; if not a then return end
 if input.UserInputType==Enum.UserInputType.Touch and input~=a.input then return end
 alcaArrasto=nil
 if a.w and a.h then pecaControl:FireServer("resize",a.m,a.w,a.h) end
end)
--==============================================================
-- DESENHO
--==============================================================
local function desenhar(m, v)
 if v.fade then
  local a=math.clamp((os.clock()-(v.entrada or 0))/.45,0,1)
  for _,f in ipairs(v.fade) do pcall(function() f.o.Transparency=f.b+(1-f.b)*(1-a) end) end
  if a>=1 then v.fade=nil;v.entrada=nil end
 end
	local cam = workspace.CurrentCamera
	if not cam then return end

	-- Usa posicoes aceitas pelo servidor, suavizadas no cliente.
	local base = peDaPeca(m)
	local alvo = base
 -- Todos usam posicao aceita: fallback de teleporte nao interpola pela parede.
 if selecionada==m and m:GetAttribute("SelecionadorId") and m:GetAttribute("SelecionadorId")~=player.UserId then
  selecionada=nil; arrastando=nil; alcaArrasto=nil
 end

	-- durante o redimensionamento vale o tamanho da alca
	local cresce = (alcaArrasto and alcaArrasto.m == m and alcaArrasto.w) and alcaArrasto or nil

	local topoY = alvo.Y + 3

	if v.tipo == "obj" then
		if not v.modelo then return end

		local w = tonumber(m:GetAttribute("W")) or 2.6
		if cresce then w = cresce.w end
		if v.tam0 and v.tam0.X > 0.01 then
			local alvoEscala = (v.escalaOriginal or 1)*w / v.tam0.X
			if math.abs((v.escalaAtual or v.escalaOriginal or 1) - alvoEscala) > math.max(0.00001,alvoEscala*0.0001) then
				local ok=pcall(function() v.modelo:ScaleTo(alvoEscala) end)
    if ok then v.escalaAtual=alvoEscala end
			end
		end

  if v.tam0 and v.offsetPivot then
   local factor=w/v.tam0.X
   local size=v.tam0*factor
   local pos=Vector3.new(alvo.X,alvo.Y+size.Y/2,alvo.Z)
   local yaw=math.rad(tonumber(m:GetAttribute("RotacaoY")) or 0)
   local box=CFrame.new(pos)*CFrame.Angles(0,yaw,0)*(v.rot0 or CFrame.new())
   local pivotOffset=CFrame.new(v.offsetPivot.Position*factor)*v.offsetPivot.Rotation
   v.modelo:PivotTo(box*pivotOffset)
   if v.hit then v.hit.Size=size;v.hit.CFrame=box end
   topoY=alvo.Y+size.Y
  end
	else
		if not v.img then return end

		local w = tonumber(m:GetAttribute("W")) or 2.6
		local h = tonumber(m:GetAttribute("H")) or 3.8
		if cresce then w, h = cresce.w, cresce.h end

		if math.abs(v.img.Size.X - w) > 0.01 or math.abs(v.img.Size.Y - h) > 0.01 then
			v.img.Size = Vector3.new(w, h, 0.06)
			v.hit.Size = tamanhoHit(w, h)
		end

		local centro = Vector3.new(alvo.X, alvo.Y + (m:GetAttribute("Invertido")==true and -1 or 1)*h / 2, alvo.Z)
  -- Setor frontal de 180 graus centrado no rumo (norte) do token.
  -- Os 180 graus restantes, atras (sul), mostram as costas.
  local olhar=Vector3.new(cam.CFrame.Position.X-centro.X,0,cam.CFrame.Position.Z-centro.Z)
  if olhar.Magnitude<.001 then olhar=Vector3.new(0,0,-1) end
  local cf=CFrame.lookAt(centro,centro+olhar.Unit)
  local _,cameraYaw,_=cf:ToOrientation()
  local yaw=math.rad(tonumber(m:GetAttribute("RotacaoY")) or 0)
  local delta=(cameraYaw-yaw+math.pi)%(2*math.pi)-math.pi
  local costasAtiva=math.abs(delta)>math.rad(90)+1e-6
  v.setorFrontal=not costasAtiva
  local aparencia=m:GetAttribute("Aparencia")==2 and "2" or "1"
  local frente=m:GetAttribute("frente"..aparencia) or m:GetAttribute("ImageId") or ""
  local costas=m:GetAttribute("costas"..aparencia) or frente
  local chosen=costasAtiva and costas or frente
  if v.faces~=chosen then
   v.faces=chosen
   texturaDe(chosen,function(url)
    if v.faces==chosen then
     if v.frenteDecal.Parent then v.frenteDecal.Texture=url end
     if v.costasDecal.Parent then v.costasDecal.Texture=url end
    end
   end)
  end
  local deitado=m:GetAttribute("Deitado")==true
  local orientado
  if deitado then
   -- V1 Oficial: token deitado no chao, face para cima
   local yawD=math.rad(tonumber(m:GetAttribute("RotacaoY")) or 0)
   orientado=CFrame.new(alvo.X, alvo.Y+0.05, alvo.Z)*CFrame.Angles(0,yawD,0)*CFrame.Angles(math.pi/2,0,0)
   topoY = alvo.Y + 0.12
  else
   orientado=cf*CFrame.Angles(0,0,m:GetAttribute("Invertido")==true and math.pi or 0)
   topoY = m:GetAttribute("Invertido")==true and alvo.Y or alvo.Y+h
  end
		v.img.CFrame = orientado
		v.hit.CFrame = orientado
	end

 -- bolinha e nome sao desenhados em todos os clientes a partir do lock do servidor
 if v.bola then
  local podeVer=visivel(m)
  local nome=m:GetAttribute("SelecionadorNome") or ""
  v.bola.Transparency=podeVer and 0 or 1
  v.bola.Color=nome~="" and Color3.fromRGB(30,150,255) or (m:GetAttribute("Revelado")==true and Color3.fromRGB(30,235,100) or Color3.fromRGB(240,45,45))
  v.bola.Position=Vector3.new(alvo.X,topoY+0.55,alvo.Z)
  if not v.nomeGui then
   v.nomeGui=criar("BillboardGui",{Name="Selecionador",Size=UDim2.fromOffset(170,28),StudsOffset=Vector3.new(0,0.6,0),AlwaysOnTop=false},v.bola)
   v.nomeLabel=criar("TextLabel",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,TextColor3=Color3.new(1,1,1),TextStrokeTransparency=0.4,TextSize=14,Font=Enum.Font.GothamBold,Text=""},v.nomeGui)
  end
  v.nomeGui.Enabled=podeVer and nome~=""
  v.nomeLabel.Text=nome
 end

 -- Abertura da luz continua 180. No setor frontal de 180 ela mira a
 -- camera no plano horizontal; no setor sul volta ao rumo do token.
 local origem=Vector3.new(alvo.X,alvo.Y+(m:GetAttribute("Invertido")==true and -.5 or .5),alvo.Z)
 if v.luzPart then
  local foco=CFrame.new(origem)*CFrame.Angles(0,math.rad(tonumber(m:GetAttribute("RotacaoY")) or 0),0)
  if v.tipo=="img" and v.setorFrontal then
   local dir=Vector3.new(cam.CFrame.Position.X-origem.X,0,cam.CFrame.Position.Z-origem.Z)
   if dir.Magnitude>.001 then foco=CFrame.lookAt(origem,origem+dir.Unit) end
  end
  v.luzPart.CFrame=foco
 end
 if v.luz then v.luz.Enabled=(m:GetAttribute("Luz")==true) end
 if v.disco then v.disco.CFrame=CFrame.new(alvo.X,alvo.Y+(m:GetAttribute("Invertido")==true and -.06 or .06),alvo.Z)*CFrame.Angles(0,0,math.pi/2+(m:GetAttribute("Invertido")==true and math.pi or 0)) end

end

local function esconderVisual(v)
	if v.raiz then v.raiz.Parent = nil end
	if v.hit and v.hit.Parent then v.hit.Parent = nil end
	if v.bola then v.bola.Parent = nil end
	if v.luzPart then v.luzPart.Parent = nil end
 if v.disco then v.disco.Parent=nil end
end

local function mostrarVisual(v)
	if v.raiz and not v.raiz.Parent then v.raiz.Parent = pastaVisual end
	if v.hit and not v.hit.Parent then v.hit.Parent = pastaVisual end
	if v.bola and not v.bola.Parent then v.bola.Parent = pastaVisual end
	if v.luzPart and not v.luzPart.Parent then v.luzPart.Parent = pastaVisual end
 if v.disco and not v.disco.Parent then v.disco.Parent=pastaVisual end
end

RunService.RenderStepped:Connect(function()
	local vivos = {}

	for _, m in ipairs(pecasFolder:GetChildren()) do
		if m:IsA("Model") then
			vivos[m] = true
			local vis = visivel(m)
			local v = visuais[m]

			if vis then
				-- trocou a imagem (flip) ou o tipo: refaz o visual
				local tipoAgora = m:GetAttribute("Tipo")
				local idAgora = tostring(m:GetAttribute("ImageId") or "")
				if v and (v.pista ~= (m:GetAttribute("Pista")==true) or v.tipo ~= tipoAgora or (v.tipo == "img" and v.imgId ~= idAgora) or (v.tipo=="obj" and not v.modelo and acharModelo(m:GetAttribute("TokenName"),m:GetAttribute("Pista")==true))) then
					removerVisual(m)
					v = nil
				end
				if not v then v = criarVisual(m) end
				if v then
					mostrarVisual(v)
					desenhar(m, v)
				end
			elseif v then
				esconderVisual(v)
			end
		end
	end

	for m in pairs(visuais) do
		if not vivos[m] then removerVisual(m) end
	end

	-- borda de selecao
	local m = selecionada
	if m and m.Parent and visuais[m] and modo == "redim" then
		local p, pw, ph = dadosTela(m)
		if p then
			selBorda.Visible = true
			selBorda.Position = UDim2.fromOffset(p.X - pw / 2, p.Y - ph / 2)
			selBorda.Size = UDim2.fromOffset(pw, ph)

   local pos={
    {p.X,p.Y-ph/2}, {p.X,p.Y+ph/2},
    {p.X+pw/2,p.Y}, {p.X-pw/2,p.Y},
   }
			for i, al in ipairs(alcas) do
				al.Visible = true
				al.Position = UDim2.fromOffset(pos[i][1] - 14, pos[i][2] - 14)
			end
		else
			selBorda.Visible = false
			for _, al in ipairs(alcas) do al.Visible = false end
		end
	else
		selBorda.Visible = false
		for _, al in ipairs(alcas) do al.Visible = false end
	end
end)

--==============================================================
-- AVISOS DO SERVIDOR
--==============================================================
pecaAviso.OnClientEvent:Connect(function(d)
 if type(d)=="table" and d.redimRecusado and alcaArrasto and alcaArrasto.m==d.redimRecusado then alcaArrasto=nil end
	if type(d)=="table" then
  if d.cadastroOk or (d.modeloOk or d.pistaOk) then fecharCadastro()
  elseif (d.cadastroErro or (d.modeloErro or d.pistaErro)) and avisoCadastro then cadastroPendente=false;avisoCadastro.Text=d.erro or "Cadastro recusado." end
 end
 aplicarDados(d)
 log("board atualizado pelo servidor")
end)

pecasFolder.ChildAdded:Connect(function() atualizarContador() end)
pecasFolder.ChildRemoved:Connect(function() atualizarContador() end)

-- Guide: painel rolavel com atalhos, acessivel sem abrir o board.
do
 local btn=criar("TextButton",{Name="Guide",Text="Guide",AnchorPoint=Vector2.new(0,1),Position=UDim2.new(0,14,1,-14),Size=UDim2.fromOffset(72,34),BackgroundColor3=COR.painel,TextColor3=COR.ciano,Font=Enum.Font.GothamBold,TextSize=13,BorderSizePixel=0,ZIndex=20},gui)
 canto(9,btn);criar("UIStroke",{Color=COR.ciano,Thickness=1},btn)
 local function layout()
  local cam=workspace.CurrentCamera;local vp=cam and cam.ViewportSize
  local mobile=UIS.TouchEnabled and (not UIS.KeyboardEnabled or entradaTouch())
  btn.AnchorPoint=Vector2.new(0,1)
  btn.Position=UDim2.new(0,14,1,-14)
 end
 layout()
 if workspace.CurrentCamera then workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(layout) end
 btn.Activated:Connect(function()
  if guideOverlay then guideOverlay:Destroy();guideOverlay=nil;return end
  guideOverlay=criar("TextButton",{Name="GuideOverlay",Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.new(0,0,0),BackgroundTransparency=.4,Text="",AutoButtonColor=false,ZIndex=110},gui)
  local box=criar("Frame",{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.new(1,-24,1,-32),BackgroundColor3=COR.fundo,BorderSizePixel=0,ZIndex=111},guideOverlay)
  criar("UISizeConstraint",{MaxSize=Vector2.new(520,560)},box);canto(12,box)
  criar("UIStroke",{Color=COR.ciano,Thickness=1.5},box)
  criar("TextLabel",{Position=UDim2.fromOffset(44,8),Size=UDim2.new(1,-88,0,48),Text="Nexora Tabletop\nGuide • V1.2 Oficial 5.2.1",TextXAlignment=Enum.TextXAlignment.Center,BackgroundTransparency=1,TextColor3=COR.ciano,TextSize=16,Font=Enum.Font.GothamBold,ZIndex=112},box)
  local x=criar("TextButton",{Position=UDim2.new(1,-38,0,10),Size=UDim2.fromOffset(28,28),Text="X",BackgroundColor3=COR.card,TextColor3=COR.branco,ZIndex=112},box)
  x.Activated:Connect(function() guideOverlay:Destroy();guideOverlay=nil end)
  local sc=criar("ScrollingFrame",{Position=UDim2.fromOffset(14,65),Size=UDim2.new(1,-28,1,-79),BackgroundTransparency=1,BorderSizePixel=0,AutomaticCanvasSize=Enum.AutomaticSize.Y,CanvasSize=UDim2.fromOffset(0,0),ScrollBarThickness=4,ZIndex=112},box)
  criar("UIListLayout",{Padding=UDim.new(0,10),SortOrder=Enum.SortOrder.LayoutOrder},sc)
  local items={
   {"Selecionar e mover","PC: clique seleciona, arraste para mover. Celular: toque na peca e arraste o dedo no painel esquerdo. Soltar libera a selecao."},
   {"1 / 2 — Aparencia","Com um token selecionado, 1 escolhe a primeira aparencia e 2 escolhe a segunda. No celular, botoes no topo."},
   {"T — Inverter","Com token selecionado, inverte, leva o apoio/colisao ao teto e permite arrastar no teto. T novamente retorna ao piso."},
   {"X — Deitar","Deita o token de imagem no chao, com a face para cima. X novamente coloca o token de pe. No celular, botao D no topo."},
   {"Colisão — Modelos e pistas","Ative Colisão e clique num modelo ou pista para alternar o bloqueio fisico."},
   {"Travar","Ative Travar e clique num modelo ou pista. Nem o Mestre move uma peca travada. Clique novamente no modo para destravar."},
   {"Pistas de imagem","No cadastro: Frente (imagem 1), Tras (imagem 2) OU ID de modelo. Imagens geram uma parte de 0.1 stud; cada face tem sua textura."},
   {"Respirar / Anacronismo","Respirar controla um movimento vertical lento da camera. Anacronismo dura 5 segundos; a nevoa continua opcional durante o ciclo."},
   {"R — Model 3D","Gira apenas um Model 3D selecionado em 90 graus; nao troca aparencias de imagem."},
   {"Z — Inverter","Gira o rumo 180 graus. No token de imagem, troca frente/costas da aparencia atual."},
   {"F — Iluminacao","Com a peca selecionada, liga/desliga a luz frontal de 180 graus. Em imagens, a luz segue a camera dentro do setor frontal de 180; atras volta ao rumo."},
   {"ALT + arrastar","Remove o limite de 30 studs por arrasto e permite apontar outro andar. Sem ALT, preserva o andar e acompanha degraus."},
   {"Camera — Frente e costas","A imagem continua em pe e acompanha a camera. Setor frontal de 180 graus mostra Frente 1/2; os 180 graus atras mostram Costas. 1/2 preservam o lado; Z inverte o rumo."},
   {"Ctrl+C / Ctrl+V","Ctrl+C guarda o token de imagem selecionado; Ctrl+V cola uma copia ao lado dele, no primeiro espaco livre. Respeita o limite de tokens."},
   {"Adicionar / arrastar card","Cadastre nome e faces. Arraste o card ao mapa para colocar diretamente, sem pedidos ao Mestre. Aceita Terrain, andares e pisos sem colisao."},
   {"Limpar","Exclusivo do Mestre: confirma antes de apagar todos os tokens e Models colocados no mapa. Preserva o catalogo."},
   {"Cam","Mestre: Players OFF/ON, Camera Livre e Seguir Camera. Player: Camera Livre se autorizado. O avatar invisivel acompanha a camera e reaparece no ponto final ao sair."},
   {"Tres pontinhos","No card: organizar ou apagar do board. Na pasta: renomear ou apagar a pasta. Apagar pasta preserva os tokens."},
   {"Apagar / Revelar","Apagar no board remove uma peca do mapa. Revelar e exclusivo do Mestre. Vermelho: oculto; verde: revelado; azul: selecionado."},
   {"Red","Ative o modo e arraste uma das quatro bolinhas. Models mantem escala proporcional."},
   {"Adicionar — Tokens / Modelos","Escolha Tokens para cadastrar as faces ou Modelos para informar nome e ID. Models importados entram em 3DModelos."},
   {"ATR — Atributos","Primeira aba da ficha: Agilidade, Força, Vigor, Intelecto e Presença. Clique no numero para editar; cada ponto vale um d20."},
   {"PER — Testes de pericia","Clique no nome da pericia para rolar os d20 do atributo. O maior dado + bonus forma o teste. T marca treinamento nas pericias restritas."},
   {"Historico / critico","A direita da ficha ficam os ultimos 10 testes daquele Player. Todos os d20 que tiram 20 aparecem em vermelho neon."},
   {"Defesa / Esquiva","Na aba Atributos, cada linha soma seus tres campos. Resistencias e Deslocamento ficam abaixo."},
   {"Map — Mapas","Mestre: barra de mapas no topo leva a sala inteira (ate 12 jogadores) para outra place configurada em NEXORA_CONFIG.MapaPlaces; a cena atual e salva antes. Abaixo, cenas em pastas por usuario: Salvar grava na pasta selecionada; Apagar limpa a place (objetos, colisoes e fontes da cena) preservando as pastas salvas."},
   {"Ini — Inimigos","Mestre: fichas de inimigos em pastas coloridas com 12 cores. Clique na ficha para editar; tres pontinhos renomeiam, mudam de pasta ou excluem."},
   {"Tkn / Fic / Clima","Tkn abre o board. Fic abre a ficha; Mestre acessa fichas dos Players. Clima fica disponivel ao Mestre."},
   {"Movimento e salvamento","Clique seleciona sem mover. Arrasto limitado a 30 studs por gesto; segure ALT para mover sem limite de distancia. Colisao ON continua bloqueando o percurso. Limites por place: 500 tokens, 350 modelos e 400 pistas. Persistencia requer DataStore ativo."},
  }
  for i,item in ipairs(items) do
   local row=criar("Frame",{Size=UDim2.new(1,-6,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundColor3=COR.painel,BorderSizePixel=0,LayoutOrder=i,ZIndex=113},sc);canto(7,row)
   criar("UIPadding",{PaddingTop=UDim.new(0,8),PaddingBottom=UDim.new(0,8),PaddingLeft=UDim.new(0,9),PaddingRight=UDim.new(0,9)},row)
   criar("UIListLayout",{Padding=UDim.new(0,5),SortOrder=Enum.SortOrder.LayoutOrder},row)
   criar("TextLabel",{Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,Text=item[1],TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,BackgroundTransparency=1,TextColor3=COR.ciano,Font=Enum.Font.GothamBold,TextSize=13,LayoutOrder=1,ZIndex=114},row)
   criar("TextLabel",{Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,Text=item[2],TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,BackgroundTransparency=1,TextColor3=COR.branco,Font=Enum.Font.Gotham,TextSize=12,LayoutOrder=2,ZIndex=114},row)
  end
 end)
end

--==============================================================
-- INICIO
--==============================================================
pedirDados()

player:GetAttributeChangedSignal("NexoraPapel"):Connect(pedirDados)

log("pronto")
