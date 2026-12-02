-- Nexora V3.2.5 - pacote completo
--[[
TIPO: LocalScript
ONDE: StarterPlayer > StarterPlayerScripts
NOME: ClimaGui
Escolha Player/Mestre, botoes Fic/Clima e entrada do Player.
Substitua o conteudo inteiro; nao mantenha copias de versoes anteriores.
]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
print("[ClimaGui] iniciando...")

local playerGui = player:WaitForChild("PlayerGui", 30)
if not playerGui then
	warn("[ClimaGui] PlayerGui nao carregou")
	return
end

-- celular = touch sem mouse OU tela baixa/estreita (varios aparelhos
-- reportam MouseEnabled = true e o layout saia em tamanho de PC)
local isMobile = UserInputService.TouchEnabled and not UserInputService.MouseEnabled
do
	local cam = workspace.CurrentCamera
	local vp = (cam and cam.ViewportSize) or Vector2.new(1280, 720)
	if (vp.Y > 0 and vp.Y < 620) or (vp.X > 0 and vp.X < 900) then
		isMobile = true
	end
end

--==============================================================
-- TELA DE ENTRADA: ScreenGui proprio, acima de qualquer painel
--==============================================================
local guiEntrada = playerGui:FindFirstChild("OrdemEntradaGui")
if not guiEntrada then
	guiEntrada = Instance.new("ScreenGui")
	guiEntrada.Name = "OrdemEntradaGui"
	guiEntrada.ResetOnSpawn = false
	guiEntrada.IgnoreGuiInset = true
	guiEntrada.DisplayOrder = 5000
	guiEntrada.ZIndexBehavior = Enum.ZIndexBehavior.Global
	guiEntrada.Parent = playerGui
end
guiEntrada.Enabled = true
for _, velho in ipairs(guiEntrada:GetChildren()) do
	if velho.Name == "TelaEntrada" or velho.Name == "Escolha" then
		velho:Destroy()
	end
end

local COR = {
	FUNDO    = Color3.fromRGB(10, 18, 34),
	PAINEL   = Color3.fromRGB(16, 30, 56),
	BRANCO   = Color3.fromRGB(240, 250, 255),
	CIANO    = Color3.fromRGB(130, 225, 255),
	AZUL     = Color3.fromRGB(70, 140, 240),
	VERMELHO = Color3.fromRGB(255, 70, 90),
	VERDE    = Color3.fromRGB(90, 240, 160),
	LARANJA  = Color3.fromRGB(255, 185, 105),
	LAVANDA  = Color3.fromRGB(160, 175, 255),
	CINZA    = Color3.fromRGB(190, 205, 225),
	APAGADO  = Color3.fromRGB(150, 172, 200),
}

local BTN  = isMobile and 38 or 54   -- mesmo tamanho do Fic e do Tkn
local MARG = isMobile and 10 or 14
local TOPO = isMobile and 12 or 18

local function criar(cls, props, pai)
	local obj = Instance.new(cls)
	for k, v in pairs(props or {}) do
		obj[k] = v
	end
	if pai then obj.Parent = pai end
	return obj
end

local function tween(obj, tempo, props)
	TweenService:Create(obj, TweenInfo.new(tempo or 0.2), props):Play()
end

--==============================================================
-- TELA
--==============================================================
local gui = playerGui:FindFirstChild("ClimaInterface")
if not gui then
	gui = criar("ScreenGui", {
		Name = "ClimaInterface",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 60,
		ZIndexBehavior = Enum.ZIndexBehavior.Global,
	}, playerGui)
end
gui.Enabled = true

--==============================================================
-- BOTAO "Clima"
--==============================================================
for _, velho in ipairs(gui:GetChildren()) do
	if velho.Name == "BotaoClima" or velho.Name == "BoardClima" or velho.Name == "Diagnostico"
		or velho.Name == "BotaoFic" or velho.Name == "BoardFic" or velho.Name == "TelaEntrada"
		or velho.Name == "BotaoTkn" then
		velho:Destroy()
	end
end

local btn = criar("TextButton", {
	Name = "BotaoClima",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -MARG, 0, TOPO),
	Size = UDim2.fromOffset(BTN, BTN),
	BackgroundColor3 = COR.PAINEL,
	BackgroundTransparency = 0.05,
	AutoButtonColor = false,
	Text = "Clima",
	TextColor3 = COR.BRANCO,
	TextSize = isMobile and 11 or 12,
	Font = Enum.Font.GothamBold,
	ZIndex = 10,
	Visible = false, -- so aparece se o jogador escolher "Mestre"
}, gui)
criar("UICorner", { CornerRadius = UDim.new(0, 8) }, btn)
local bordaBtn = criar("UIStroke", { Color = COR.CIANO, Thickness = 2, Transparency = 0.2 }, btn)
TweenService:Create(bordaBtn, TweenInfo.new(1.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
	{ Transparency = 0.6 }):Play()

--==============================================================
-- BOARD
--==============================================================
local largura = isMobile and 260 or 280
local board = criar("Frame", {
	Name = "BoardClima",
	-- celular: encostado no canto inferior direito e crescendo pra cima,
	-- assim nunca sai cortado embaixo nem cobre os botoes Clima/Fic/Tkn.
	AnchorPoint = Vector2.new(0, .5),
	Position = UDim2.new(0, 12, .5, 0),
	Size = UDim2.fromOffset(largura, 0),
	BackgroundColor3 = COR.FUNDO,
	BackgroundTransparency = 0.03,
	BorderSizePixel = 0,
	ClipsDescendants = true,
	Visible = false,
	ZIndex = 20,
}, gui)
criar("UICorner", { CornerRadius = UDim.new(0, 12) }, board)
local bordaBoard = criar("UIStroke", { Color = COR.AZUL, Thickness = 1.4, Transparency = 0.3 }, board)

local conteudo = criar("ScrollingFrame", {
	Name = "Conteudo",
 BorderSizePixel=0, ScrollBarThickness=3, ScrollingDirection=Enum.ScrollingDirection.Y,
 AutomaticCanvasSize=Enum.AutomaticSize.Y, CanvasSize=UDim2.new(), ClipsDescendants=true,
	Position = UDim2.fromOffset(10, 10),
	Size = UDim2.new(1, -20, 1, -20),
	BackgroundTransparency = 1,
	ZIndex = 21,
}, board)
local layout = criar("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6) }, conteudo)

criar("TextLabel", {
	BackgroundTransparency = 1,
	Size = UDim2.new(1, 0, 0, 18),
	LayoutOrder = 1,
	Font = Enum.Font.GothamBold,
	Text = "CLIMA - transicao suave",
	TextColor3 = COR.CIANO,
	TextSize = isMobile and 11 or 12,
	TextTruncate = Enum.TextTruncate.AtEnd,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 22,
}, conteudo)

--==============================================================
-- LINHAS
--==============================================================
local linhas = {}

local function novaRow(nome, ordem, altura)
	local row = criar("TextButton", {
		Name = nome,
		Size = UDim2.new(1, 0, 0, altura or (isMobile and 30 or 34)),
		LayoutOrder = ordem,
		BackgroundColor3 = Color3.fromRGB(12, 20, 40),
		BackgroundTransparency = 0.25,
		AutoButtonColor = false,
		Text = "",
		ZIndex = 22,
	}, conteudo)
	criar("UICorner", { CornerRadius = UDim.new(0, 8) }, row)
	return row
end

local function linha(ordem, id, texto, cor)
	local row = novaRow("Item_" .. id, ordem, altura)
	local stroke = criar("UIStroke", { Color = cor, Thickness = 1, Transparency = 0.75 }, row)
	local dot = criar("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 10, 0.5, 0),
		Size = UDim2.fromOffset(7, 7),
		BackgroundColor3 = cor,
		BackgroundTransparency = 0.7,
		BorderSizePixel = 0,
		ZIndex = 23,
	}, row)
	criar("UICorner", { CornerRadius = UDim.new(0, 8) }, dot)
	criar("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(24, 0),
		Size = UDim2.new(1, -32, 1, 0),
		Font = Enum.Font.Gotham,
		Text = texto,
		TextColor3 = COR.BRANCO,
		TextSize = isMobile and 12 or 14,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 23,
	}, row)
	linhas[id] = { row = row, stroke = stroke, dot = dot, cor = cor }
	return linhas[id]
end

linha(2, "Manha", "Manha  -  por do sol", COR.LARANJA)
linha(3, "Dia", "Dia", COR.CIANO)
linha(4, "Tarde", "Tarde", Color3.fromRGB(245, 200, 130))
linha(5, "Noite", "Noite", COR.LAVANDA)

criar("Frame", {
	Size = UDim2.new(1, 0, 0, 1), LayoutOrder = 6,
	BackgroundColor3 = COR.AZUL, BackgroundTransparency = 0.55, BorderSizePixel = 0, ZIndex = 22,
}, conteudo)

-- nevoa
local nevoaRow = novaRow("Item_Nevoa", 7, isMobile and 30 or 36)
local nevoaStroke = criar("UIStroke", { Color = COR.CINZA, Thickness = 1, Transparency = 0.75 }, nevoaRow)
criar("TextLabel", {
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(10, 0),
	Size = UDim2.new(1, -80, 1, 0),
	Font = Enum.Font.Gotham,
	Text = "Névoa",
	TextColor3 = COR.BRANCO,
	TextSize = isMobile and 12 or 14,
	TextTruncate = Enum.TextTruncate.AtEnd,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 23,
}, nevoaRow)
local nevoaSelo = criar("TextLabel", {
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -10, 0.5, 0),
	Size = UDim2.fromOffset(64, 20),
	BackgroundColor3 = Color3.fromRGB(30, 40, 60),
	BackgroundTransparency = 0.2,
	Font = Enum.Font.GothamBold,
	Text = "ON",
	TextColor3 = COR.APAGADO,
	TextSize = 10,
	ZIndex = 24,
}, nevoaRow)
criar("UICorner", { CornerRadius = UDim.new(0, 6) }, nevoaSelo)

criar("Frame", {
	Size = UDim2.new(1, 0, 0, 1), LayoutOrder = 8,
	BackgroundColor3 = COR.AZUL, BackgroundTransparency = 0.55, BorderSizePixel = 0, ZIndex = 22,
}, conteudo)

criar("TextLabel", {
	BackgroundTransparency = 1,
	Size = UDim2.new(1, 0, 0, 18),
	LayoutOrder = 9,
	Font = Enum.Font.GothamBold,
	Text = "CENA",
	TextColor3 = COR.VERMELHO,
	TextSize = 12,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 22,
}, conteudo)

linha(10, "Sangue", "Ceu de Sangue", COR.VERMELHO)

criar("Frame", {
	Size = UDim2.new(1, 0, 0, 1), LayoutOrder = 11,
	BackgroundColor3 = COR.AZUL, BackgroundTransparency = 0.55, BorderSizePixel = 0, ZIndex = 22,
}, conteudo)

-- Anacronismo: ciclo temporal de 5 segundos (manha -> noite, com nevoa opcional).
local anacRow = novaRow("Item_Anacronismo", 12, isMobile and 40 or 46)
local anacStroke = criar("UIStroke", { Color = COR.CIANO, Thickness = 1, Transparency = 0.75 }, anacRow)
local anacDot = criar("Frame", {
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 10, 0.5, 0),
	Size = UDim2.fromOffset(7, 7),
	BackgroundColor3 = COR.CIANO,
	BackgroundTransparency = 0.7,
	BorderSizePixel = 0,
	ZIndex = 23,
}, anacRow)
criar("UICorner", { CornerRadius = UDim.new(0, 8) }, anacDot)
criar("TextLabel", {
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(24, 3),
	Size = UDim2.new(1, -100, 0, 15),
	Font = Enum.Font.Gotham,
	Text = "Anacronismo",
	TextColor3 = COR.BRANCO,
	TextSize = isMobile and 12 or 14,
	TextTruncate = Enum.TextTruncate.AtEnd,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 23,
}, anacRow)
criar("TextLabel", {
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(24, 17),
	Size = UDim2.new(1, -100, 0, 14),
	Font = Enum.Font.Gotham,
	Text = "ciclo temporal de 5 segundos",
	TextColor3 = COR.APAGADO,
	TextSize = isMobile and 9 or 10,
	TextTruncate = Enum.TextTruncate.AtEnd,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 23,
}, anacRow)
local anacSelo = criar("TextLabel", {
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -10, 0.5, 0),
	Size = UDim2.fromOffset(64, 20),
	BackgroundColor3 = Color3.fromRGB(30, 40, 60),
	BackgroundTransparency = 0.2,
	Font = Enum.Font.GothamBold,
	Text = "OFF",
	TextColor3 = COR.APAGADO,
	TextSize = 10,
	ZIndex = 24,
}, anacRow)
criar("UICorner", { CornerRadius = UDim.new(0, 6) }, anacSelo)


local aberto = false -- estado do board do clima (usado tambem pela tela de entrada)


--==============================================================
-- LOG (so no Output, nao aparece mais na tela)
--==============================================================
local function log(msg)
	print("[ClimaGui] " .. msg)
end

--==============================================================
-- ESTADO
--==============================================================
local selecionado = "Dia"
local nevooLigada = false -- estado inicial do servidor: OFF
local emSangue = false
local anacronismoAtivo = false
local remote = nil
local ajustesNevoa={normal={densidade=.68,forca=2.8},sangue={densidade=.82,forca=10}}
local sliders={}
local visualNevoa={densidade=0,forca=0}
local atualServidor={densidade=0,forca=0}
local ultimoModoNevoa="normal"
local arrastoNevoa=nil
local pendenteNevoa=nil
local ultimoEnvioNevoa=0
local function modoNevoa() return emSangue and "sangue" or "normal" end
local function desenharSliders()
 local modo=modoNevoa();local ajuste=ajustesNevoa[modo]
 for chave,slider in pairs(sliders) do
  local v=(arrastoNevoa or pendenteNevoa) and ajuste[chave] or visualNevoa[chave];local t=math.clamp(v/slider.max,0,1)
  slider.fill.Size=UDim2.new(t,0,1,0)
  slider.handle.Position=UDim2.new(t,0,.5,0)
  slider.value.Text=string.format(chave=="densidade" and "%.2f" or "%.1f",v)
  slider.title.Text=(chave=="densidade" and "Densidade" or "Força").." • "..(modo=="sangue" and "Lua de Sangue" or "Normal")
 end
end
local function enviarAjuste(final)
 if not pendenteNevoa or not remote then return end
 local agora=os.clock()
 if not final and agora-ultimoEnvioNevoa<.08 then return end
 ultimoEnvioNevoa=agora
 local pacote=pendenteNevoa;pendenteNevoa=nil
 local ok,err=pcall(function() remote:FireServer("AjustarNevoa",pacote) end)
 if not ok then warn("[ClimaGui] Ajuste de nevoa: "..tostring(err)) end
end
local function moverSlider(slider,x)
 local size=slider.track.AbsoluteSize.X
 if size<=0 then return end
 local t=math.clamp((x-slider.track.AbsolutePosition.X)/size,0,1)
 local modo=modoNevoa();local ajuste=ajustesNevoa[modo]
 ajuste[slider.key]=math.floor(t*slider.max*100+.5)/100
 pendenteNevoa={modo=modo,densidade=ajuste.densidade,forca=ajuste.forca}
 desenharSliders();enviarAjuste(false)
end
local function criarSlider(chave,maximo,ordem)
 local row=criar("Frame",{Name="Slider_"..chave,Size=UDim2.new(1,0,0,68),LayoutOrder=ordem,BackgroundTransparency=1,ZIndex=22},conteudo)
 local title=criar("TextLabel",{Name="Titulo",Size=UDim2.new(1,-42,0,22),Text="",TextSize=12,Font=Enum.Font.Gotham,TextXAlignment=Enum.TextXAlignment.Left,TextColor3=COR.CIANO,BackgroundTransparency=1,ZIndex=23},row)
 local value=criar("TextLabel",{Name="Valor",Position=UDim2.new(1,-42,0,0),Size=UDim2.fromOffset(42,22),Text="",TextSize=12,Font=Enum.Font.GothamBold,TextColor3=COR.CIANO,BackgroundTransparency=1,ZIndex=23},row)
 local hit=criar("TextButton",{Name="Controle",Position=UDim2.fromOffset(0,24),Size=UDim2.new(1,0,0,40),Text="",BackgroundTransparency=1,AutoButtonColor=false,ZIndex=23},row)
 local track=criar("Frame",{Name="Barra",Position=UDim2.new(0,8,.5,-4),Size=UDim2.new(1,-16,0,8),BackgroundColor3=COR.AZUL,BorderSizePixel=0,ZIndex=24},hit)
 criar("UICorner",{CornerRadius=UDim.new(0,4)},track)
 local fill=criar("Frame",{Name="Preenchimento",Size=UDim2.fromScale(0,1),BackgroundColor3=COR.CIANO,BorderSizePixel=0,ZIndex=25},track)
 criar("UICorner",{CornerRadius=UDim.new(0,4)},fill)
 local handle=criar("Frame",{Name="Alca",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(0,.5),Size=UDim2.fromOffset(18,18),BackgroundColor3=COR.CIANO,BorderSizePixel=0,ZIndex=26},track)
 criar("UICorner",{CornerRadius=UDim.new(0,6)},handle)
 local slider={key=chave,max=maximo,title=title,value=value,track=track,fill=fill,handle=handle}
 sliders[chave]=slider
 hit.InputBegan:Connect(function(input)
  if player:GetAttribute("NexoraPapel")~="Mestre" then return end
  if input.UserInputType~=Enum.UserInputType.MouseButton1 and input.UserInputType~=Enum.UserInputType.Touch then return end
  arrastoNevoa={slider=slider,input=input,touch=input.UserInputType==Enum.UserInputType.Touch}
  moverSlider(slider,input.Position.X)
 end)
end
-- Ordens 71/72 deixam as barras depois da linha 7 e antes das linhas deslocadas.
criarSlider("densidade",1,71)
criarSlider("forca",10,72)
-- UIListLayout usa numeros inteiros: desloca as linhas posteriores.
for _,child in ipairs(conteudo:GetChildren()) do
 if child:IsA("GuiObject") and child.LayoutOrder>=8 and child.LayoutOrder<71 then child.LayoutOrder=child.LayoutOrder+100 end
end
UserInputService.InputChanged:Connect(function(input)
 local drag=arrastoNevoa;if not drag then return end
 if (drag.touch and input==drag.input) or (not drag.touch and input.UserInputType==Enum.UserInputType.MouseMovement) then moverSlider(drag.slider,input.Position.X) end
end)
UserInputService.InputEnded:Connect(function(input)
 local drag=arrastoNevoa;if not drag then return end
 if (drag.touch and input==drag.input) or (not drag.touch and input.UserInputType==Enum.UserInputType.MouseButton1) then
  moverSlider(drag.slider,input.Position.X);enviarAjuste(true);arrastoNevoa=nil
 end
end)
RunService.Heartbeat:Connect(function(dt)
 enviarAjuste(false)
 local a=1-math.exp(-12*math.max(0,dt or .016))
 for _,k in ipairs({"densidade","forca"}) do visualNevoa[k]=visualNevoa[k]+(atualServidor[k]-visualNevoa[k])*a end
 desenharSliders()
end)
desenharSliders()

local function destacar(id)
	for chave, l in pairs(linhas) do
		local ativo = (chave == id)
		l.stroke.Transparency = ativo and 0 or 0.75
		l.stroke.Thickness = ativo and 1.8 or 1
		l.row.BackgroundTransparency = ativo and 0 or 0.25
		l.dot.BackgroundTransparency = ativo and 0 or 0.7
		l.dot.Size = UDim2.fromOffset(ativo and 10 or 7, ativo and 10 or 7)
	end
end

local function atualizarNevoa()
	if nevooLigada then
		nevoaSelo.Text = "ON"
		nevoaSelo.TextColor3 = COR.CIANO
		nevoaSelo.BackgroundColor3 = Color3.fromRGB(20, 60, 80)
		nevoaStroke.Color = COR.CINZA
		nevoaStroke.Transparency = 0.05
		nevoaRow.BackgroundTransparency = 0.05
	else
		nevoaSelo.Text = "OFF"
		nevoaSelo.TextColor3 = COR.APAGADO
		nevoaSelo.BackgroundColor3 = Color3.fromRGB(30, 40, 60)
		nevoaStroke.Color = COR.CINZA
		nevoaStroke.Transparency = 0.75
		nevoaRow.BackgroundTransparency = 0.25
	end
end

local function atualizarAnacronismo()
	if anacronismoAtivo then
		anacSelo.Text = "ON"
		anacSelo.TextColor3 = COR.CIANO
		anacSelo.BackgroundColor3 = Color3.fromRGB(20, 60, 80)
		anacStroke.Color = COR.CIANO
		anacStroke.Transparency = 0.1
		anacDot.BackgroundTransparency = 0
		anacRow.BackgroundTransparency = 0.05
	else
		anacSelo.Text = "OFF"
		anacSelo.TextColor3 = COR.APAGADO
		anacSelo.BackgroundColor3 = Color3.fromRGB(30, 40, 60)
		anacStroke.Color = COR.CIANO
		anacStroke.Transparency = 0.75
		anacDot.BackgroundTransparency = 0.7
		anacRow.BackgroundTransparency = 0.25
	end
end

--==============================================================
-- REMOTE
--==============================================================
local function conectar(r)
	remote = r
	log("remote OK: " .. r:GetFullName())
	r.OnClientEvent:Connect(function(estado)
		if type(estado) ~= "table" then return end
		if estado.clima then
			selecionado = estado.clima
			emSangue = (estado.clima == "Sangue")
			destacar(estado.clima)
		end
		if estado.nevoa ~= nil then nevooLigada = estado.nevoa end
  if type(estado.nevoaAtual)=="table" then
   if type(estado.nevoaAtual.densidade)=="number" then atualServidor.densidade=estado.nevoaAtual.densidade end
   if type(estado.nevoaAtual.forca)=="number" then atualServidor.forca=estado.nevoaAtual.forca end
  end
  if type(estado.ajustesNevoa)=="table" and not arrastoNevoa and not pendenteNevoa then
   for _,modo in ipairs({"normal","sangue"}) do
    local a=estado.ajustesNevoa[modo]
    if type(a)=="table" and type(a.densidade)=="number" and type(a.forca)=="number" then ajustesNevoa[modo]={densidade=a.densidade,forca=a.forca} end
   end
  end
  desenharSliders()
		if estado.anacronismo ~= nil then anacronismoAtivo = (estado.anacronismo == true) end
		atualizarNevoa()
		atualizarAnacronismo()
		-- Atualizacao silenciosa da intensidade atual.
	end)
	pcall(function() r:FireServer("Estado") end)
end

task.spawn(function()
	for _ = 1, 60 do
		local pasta = ReplicatedStorage:FindFirstChild("ClimaRemotes")
		local r = pasta and pasta:FindFirstChild("MudarClima")
		if r and r:IsA("RemoteEvent") then
			conectar(r)
			return
		end
		task.wait(0.25)
	end
	log("ERRO: remote nao existe. O Script do servidor esta em ServerScriptService?")
end)

local function enviar(acao, valor)
	if not remote then
		log("sem remote: pedido descartado (" .. tostring(acao) .. ")")
		return
	end
	local ok, err = pcall(function() remote:FireServer(acao, valor) end)
	if ok then
		log("enviado: " .. tostring(acao))
	else
		log("falha ao enviar: " .. tostring(err))
	end
end

--==============================================================
-- CLIQUE
--==============================================================
local function escolher(id)
 enviarAjuste(true);arrastoNevoa=nil
	selecionado = id
	emSangue = (id == "Sangue")
 if emSangue then nevooLigada=true end
 desenharSliders()
	destacar(id)
	atualizarNevoa()
	enviar(id)
end

for chave, l in pairs(linhas) do
	l.row.Activated:Connect(function() escolher(chave) end)
end

nevoaRow.Activated:Connect(function()

	nevooLigada = not nevooLigada
	atualizarNevoa()
	enviar("Nevoa", nevooLigada)
end)

anacRow.Activated:Connect(function()
	anacronismoAtivo = not anacronismoAtivo
	atualizarAnacronismo()
	enviar("Anacronismo", anacronismoAtivo)
	log("anacronismo " .. (anacronismoAtivo and "ON" or "OFF"))
end)

--==============================================================
-- ABRIR / FECHAR
--==============================================================
local botaoVisivel = true
local permissaoMestre = false -- so o Mestre pode ver/usar o Clima

local function altura()
 local h=math.max(110,layout.AbsoluteContentSize.Y+20)
 local cam=workspace.CurrentCamera;local vp=cam and cam.ViewportSize or Vector2.new(1280,720)
 largura=math.min(isMobile and 260 or 280,math.max(180,vp.X-24))
 local scale=board:FindFirstChildOfClass("UIScale") or criar("UIScale",{Scale=1},board)
 scale.Scale=math.min(1,math.max(.1,(vp.X-24)/largura))
 -- Conteudo rola em telas baixas, em vez de encolher os textos.
 return math.min(h,math.max(160,vp.Y-24))
end

local function abrir()
 if _G.Nexora_FecharBoards then _G.Nexora_FecharBoards("clima") end
	if _G.InventarioFechar then pcall(_G.InventarioFechar) end
	aberto = true
	board.Visible = true
	board.Size = UDim2.fromOffset(largura, 0)
	tween(board, 0.22, { Size = UDim2.fromOffset(largura, altura()) })
	tween(bordaBoard, 0.2, { Transparency = 0.1 })
	task.delay(0.28, function()
		if aberto then board.Size = UDim2.fromOffset(largura, altura()) end
	end)
end

local function fechar()
 enviarAjuste(true);arrastoNevoa=nil
	aberto = false
	tween(board, 0.16, { Size = UDim2.fromOffset(largura, 0) })
	tween(bordaBoard, 0.2, { Transparency = 0.35 })
	task.delay(0.18, function() if not aberto then board.Visible = false end end)
end

btn.Activated:Connect(function()
	log("clique no botao Clima")
	if aberto then fechar() else abrir() end
end)

layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
	if aberto and board.Size.Y.Offset > 10 then
		board.Size = UDim2.fromOffset(largura, altura())
	end
end)

if workspace.CurrentCamera then
 workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
  if aberto then local h=altura();board.Size=UDim2.fromOffset(largura,h) end
 end)
end

-- C: mostra / esconde o botao (se algum HUD antigo sumiu com ele)
UserInputService.InputBegan:Connect(function(input, processado)
	if processado then return end
	if input.KeyCode == Enum.KeyCode.C and not UserInputService:GetFocusedTextBox() then
		botaoVisivel = not botaoVisivel
		btn.Visible = botaoVisivel and permissaoMestre
		if not botaoVisivel and aberto then fechar() end
		log("botao Clima " .. (botaoVisivel and "visivel" or "escondido") .. " (tecla C)")
	end
end)

UserInputService.InputBegan:Connect(function(input, processado)
	if processado then return end
	if input.KeyCode == Enum.KeyCode.Escape then
		if aberto then fechar() end
		if _G.Ordem_FecharTudo then _G.Ordem_FecharTudo() end
	end
end)

_G.ClimaFechar = fechar

--==============================================================
-- BOTAO "Fic" (abre o card Ordem Paranormal 1)
--==============================================================
local btnFic = criar("TextButton", {
	Name = "BotaoFic",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -MARG, 0, TOPO + BTN + 10),
	Size = UDim2.fromOffset(BTN, BTN),
	BackgroundColor3 = COR.PAINEL,
	BackgroundTransparency = 0.05,
	AutoButtonColor = false,
	Text = "Fic",
	TextColor3 = COR.BRANCO,
	TextSize = isMobile and 11 or 12,
	Font = Enum.Font.GothamBold,
	ZIndex = 10,
	Visible = false,
}, gui)
criar("UICorner", { CornerRadius = UDim.new(0, 8) }, btnFic)
local bordaFic = criar("UIStroke", { Color = COR.ROXO, Thickness = 2, Transparency = 0.2 }, btnFic)
TweenService:Create(bordaFic, TweenInfo.new(1.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
	{ Transparency = 0.6 }):Play()

--==============================================================
-- TELA DE ENTRADA: Player ou Mestre
--==============================================================
local telaEntrada = criar("Frame", {
	Name = "TelaEntrada",
	Size = UDim2.fromScale(1, 1),
	Position = UDim2.fromScale(0, 0),
	BackgroundColor3 = Color3.fromRGB(0, 0, 0),
	BackgroundTransparency = 0,
	BorderSizePixel = 0,
	ZIndex = 200,
}, guiEntrada)

local caixa = criar("Frame", {
	Name = "Escolha",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(isMobile and 262 or 420, isMobile and 184 or 210),
	BackgroundTransparency = 1,
	ZIndex = 201,
}, telaEntrada)

criar("TextLabel", {
	Name = "Subtitulo",
	BackgroundTransparency = 1,
	Position = UDim2.new(0, 0, 0, 0),
	Size = UDim2.new(1, 0, 0, 34),
	Font = Enum.Font.GothamMedium,
	Text = "Selecione sua participação na mesa",
	TextColor3 = COR.BRANCO,
	TextSize = isMobile and 13 or 18,
	TextWrapped = true,
	ZIndex = 202,
}, caixa)

local function botaoEscolha(nome, texto, desloc, cor)
	local b = criar("TextButton", {
		Name = nome,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, desloc, 0, isMobile and 86 or 100),
		Size = UDim2.fromOffset(isMobile and 104 or 160, isMobile and 42 or 54),
		BackgroundColor3 = Color3.fromRGB(10, 18, 34),
		BackgroundTransparency = 0.05,
		AutoButtonColor = false,
		Text = texto,
		TextColor3 = COR.BRANCO,
		TextSize = isMobile and 14 or 17,
		Font = Enum.Font.GothamBold,
		ZIndex = 202,
	}, caixa)
	criar("UICorner", { CornerRadius = UDim.new(0, 10) }, b)
	local st = criar("UIStroke", { Color = cor, Thickness = 2, Transparency = 0.15 }, b)
	TweenService:Create(st, TweenInfo.new(1.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Transparency = 0.55 }):Play()
	return b
end

local btnPlayer = botaoEscolha("BotaoPlayer", "Player", isMobile and -58 or -92, COR.CIANO)
local btnMestre = botaoEscolha("BotaoMestre", "Mestre", isMobile and 58 or 92, Color3.fromRGB(255, 90, 110))

local participacao = nil

local function esconderTelaEntrada()
	local alvo = telaEntrada
	local info = TweenInfo.new(0.45)
	TweenService:Create(alvo, info, { BackgroundTransparency = 1 }):Play()
	TweenService:Create(caixa, info, { BackgroundTransparency = 1 }):Play()
	for _, obj in ipairs(caixa:GetDescendants()) do
		if obj:IsA("TextLabel") or obj:IsA("TextButton") then
			TweenService:Create(obj, info, { BackgroundTransparency = 1, TextTransparency = 1 }):Play()
		elseif obj:IsA("UIStroke") then
			TweenService:Create(obj, info, { Transparency = 1 }):Play()
		end
	end
	task.delay(0.5, function()
		telaEntrada.Visible = false
  guiEntrada.Enabled = false
	end)
end

local function pedirElemento(cb)
	-- a tela preta continua na tela: quem escolhe o elemento aparece por cima
	if _G.Ordem_PedirElemento then
		_G.Ordem_PedirElemento(cb)
		return true
	end
	task.spawn(function()
		for _ = 1, 40 do
			if _G.Ordem_PedirElemento then
				_G.Ordem_PedirElemento(cb)
				return
			end
			task.wait(0.25)
		end
		log("aviso: FichaGui nao respondeu (tela do elemento nao abriu)")
		if cb then cb() end
	end)
	return true
end

local avisouServidor = false

local function mandarPapel(novo)
	if avisouServidor then return end
	task.spawn(function()
		local pasta = ReplicatedStorage:WaitForChild("OrdemRemotes", 30)
		local ctl = pasta and pasta:WaitForChild("PecaControl",30)
		if not ctl then
			log("aviso: PecaControl nao existe (TokenServer esta ligado?)")
			return
		end
		local ok=pcall(function() ctl:FireServer("papel", novo) end)
  avisouServidor=ok
		log("papel enviado ao servidor: " .. novo)
	end)
end

local function liberarInterface(mestre)
	if participacao then return end -- escolhe uma vez so
	participacao = mestre and "Mestre" or "Player"
	_G.Ordem_Papel = participacao

	btnFic.Visible = true
	permissaoMestre = mestre
	btn.Visible = mestre
	botaoVisivel = mestre

	if not mestre then
		fechar()
		btn.Visible = false
		botaoVisivel = false
	end

	mandarPapel(participacao)
	print("[ClimaGui] participacao escolhida: " .. participacao)

	-- libera os outros paineis (ficha) pra todos
	if _G.Ordem_FichaLiberar then
		task.spawn(_G.Ordem_FichaLiberar, mestre)
	else
		task.spawn(function()
			for _ = 1, 40 do
				if _G.Ordem_FichaLiberar then
					_G.Ordem_FichaLiberar(mestre)
					return
				end
				task.wait(0.25)
			end
			log("aviso: FichaGui nao respondeu (esta em StarterPlayerScripts?)")
		end)
	end

	if mestre then
		esconderTelaEntrada()
	else
  esconderTelaEntrada()
  task.delay(0.55,function() pedirElemento(function() end) end)
	end

	-- fecha apenas apos concluir escolha/elemento, sem temporizador cego
end

-- Escolha visivel em PC/celular a cada entrada. O servidor aplica as permissoes.
guiEntrada.Enabled=true
telaEntrada.Visible=true
btnFic.Activated:Connect(function()
	log("clique no botao Fic")
	-- SEMPRE alterna: abre se estiver fechada, fecha se estiver aberta
	local abrirFicha = function()
		local ok, erro = pcall(function() _G.Ordem_FichaAbrir() end)
		if ok then
			local estado = "?"
			if _G.Ordem_FichaAberta then
				local ok2, v = pcall(_G.Ordem_FichaAberta)
				if ok2 then estado = v and "ABERTA" or "FECHADA" end
			end
			log("ficha agora: " .. estado)
			return true
		end
		log("erro ao abrir a ficha: " .. tostring(erro))
		return false
	end

	if _G.Ordem_FichaAbrir then
		abrirFicha()
		return
	end

	task.spawn(function()
		for _ = 1, 40 do
			if _G.Ordem_FichaAbrir then
				abrirFicha()
				return
			end
			task.wait(0.25)
		end
		log("FichaGui nao respondeu (esta em StarterPlayerScripts?)")
	end)
end)

btnMestre.Activated:Connect(function() liberarInterface(true) end)
btnPlayer.Activated:Connect(function() liberarInterface(false) end)

destacar("Dia")
nevooLigada = true
atualizarNevoa()
atualizarAnacronismo()

log("interface pronta, procurando remote...")
print("[ClimaGui] interface pronta")
