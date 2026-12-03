-- Nexora V3.2.6 - pacote completo
--[[
TIPO: ModuleScript
ONDE: ReplicatedStorage
NOME: UI_Kit
Utilitarios de interface. Sem dependencia do sistema de movimento.
Substitua o conteudo inteiro; nao mantenha copias de versoes anteriores.
]]

local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Kit = {}

Kit.isMobile = UserInputService.TouchEnabled and not UserInputService.MouseEnabled

Kit.COR = {
	FUNDO    = Color3.fromRGB(10, 18, 34),
	PAINEL   = Color3.fromRGB(16, 30, 56),
	LINHA    = Color3.fromRGB(12, 20, 40),
	BRANCO   = Color3.fromRGB(240, 250, 255),
	CIANO    = Color3.fromRGB(130, 225, 255),
	AZUL     = Color3.fromRGB(70, 140, 240),
	VERMELHO = Color3.fromRGB(255, 70, 90),
	VERDE    = Color3.fromRGB(90, 240, 160),
	LARANJA  = Color3.fromRGB(255, 185, 105),
	LAVANDA  = Color3.fromRGB(160, 175, 255),
	CINZA    = Color3.fromRGB(190, 205, 225),
	APAGADO  = Color3.fromRGB(150, 172, 200),
	ROXO     = Color3.fromRGB(170, 120, 255),
	SANGUE   = Color3.fromRGB(200, 40, 60),
}

Kit.BTN  = Kit.isMobile and 46 or 60
Kit.MARG = Kit.isMobile and 10 or 14
Kit.TOPO = Kit.isMobile and 12 or 18

function Kit.criar(cls, props, pai)
	local obj = Instance.new(cls)
	for k, v in pairs(props or {}) do
		obj[k] = v
	end
	if pai then obj.Parent = pai end
	return obj
end

function Kit.tween(obj, tempo, props)
	TweenService:Create(obj, TweenInfo.new(tempo or 0.2), props):Play()
end

Kit.log = function(msg)
	print("[OrdemP] " .. tostring(msg))
end

-- Botao redondo de canto (Clima / Fic / Ficha)
function Kit.botaoRedondo(pai, nome, texto, indice, cor)
	local b = Kit.criar("TextButton", {
		Name = nome,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -Kit.MARG, 0, Kit.TOPO + indice * (Kit.BTN + 10)),
		Size = UDim2.fromOffset(Kit.BTN, Kit.BTN),
		BackgroundColor3 = Kit.COR.PAINEL,
		BackgroundTransparency = 0.05,
		AutoButtonColor = false,
		Text = texto,
		TextColor3 = Kit.COR.BRANCO,
		TextSize = Kit.isMobile and 11 or 12,
		Font = Enum.Font.GothamBold,
		ZIndex = 10,
		Visible = false,
	}, pai)
	Kit.criar("UICorner", { CornerRadius = UDim.new(1, 0) }, b)
	local st = Kit.criar("UIStroke", { Color = cor or Kit.COR.CIANO, Thickness = 2, Transparency = 0.2 }, b)
	TweenService:Create(st, TweenInfo.new(1.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Transparency = 0.6 }):Play()
	return b, st
end

-- Linha clicavel padrao (usada nos menus)
function Kit.linha(pai, ordem, texto, cor, altura)
	local row = Kit.criar("TextButton", {
		Size = UDim2.new(1, 0, 0, altura or (Kit.isMobile and 34 or 36)),
		LayoutOrder = ordem,
		BackgroundColor3 = Kit.COR.LINHA,
		BackgroundTransparency = 0.2,
		AutoButtonColor = false,
		Text = "",
		ZIndex = 22,
	}, pai)
	Kit.criar("UICorner", { CornerRadius = UDim.new(0, 8) }, row)
	local st = Kit.criar("UIStroke", { Color = cor, Thickness = 1, Transparency = 0.7 }, row)
	Kit.criar("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(12, 0),
		Size = UDim2.new(1, -24, 1, 0),
		Font = Enum.Font.Gotham,
		Text = texto,
		TextColor3 = Kit.COR.BRANCO,
		TextSize = Kit.isMobile and 13 or 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 23,
	}, row)
	return row, st
end

-- Botao pequeno de escolha (Classe / Clima etc.)
function Kit.chip(pai, ordem, texto, cor, altura)
	local b = Kit.criar("TextButton", {
		Size = UDim2.fromOffset(0, altura or 30),
		LayoutOrder = ordem,
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = Kit.COR.PAINEL,
		BackgroundTransparency = 0.1,
		AutoButtonColor = false,
		Text = texto,
		TextColor3 = Kit.COR.APAGADO,
		TextSize = Kit.isMobile and 12 or 13,
		Font = Enum.Font.GothamBold,
		ZIndex = 23,
	}, pai)
	local pad = Kit.criar("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }, b)
	local canto = Kit.criar("UICorner", { CornerRadius = UDim.new(0, 8) }, b)
	local st = Kit.criar("UIStroke", { Color = cor, Thickness = 1, Transparency = 0.75 }, b)
	return b, st, pad, canto
end

return Kit
