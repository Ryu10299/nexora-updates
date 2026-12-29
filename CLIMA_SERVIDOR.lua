-- Contexto validado antes de inicializar qualquer estado da mesa.
local NexoraContexto=require(script.Parent:WaitForChild("SalaContexto"))
local NexoraConfig=require(script.Parent:WaitForChild("NexoraConfig"))
if not NexoraConfig.ehPlaceMesa(game.PlaceId) then return end
NexoraContexto.wait()
-- Nexora V1.2 Oficial 5.2.1 - pacote completo
--[[
TIPO: Script
ONDE: ServerScriptService
NOME: ClimaServer
Clima e transicoes de iluminacao; autorizacao do Mestre no servidor.
Substitua o conteudo inteiro; nao mantenha copias de versoes anteriores.
]]

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

print("[ClimaServer] iniciando...")

--==============================================================
-- REMOTE
--==============================================================
local pasta = ReplicatedStorage:FindFirstChild("ClimaRemotes")
if not pasta then
	pasta = Instance.new("Folder")
	pasta.Name = "ClimaRemotes"
	pasta.Parent = ReplicatedStorage
end

local remote = pasta:FindFirstChild("MudarClima")
if not remote or not remote:IsA("RemoteEvent") then
	if remote then remote:Destroy() end
	remote = Instance.new("RemoteEvent")
	remote.Name = "MudarClima"
	remote.Parent = pasta
end
print("[ClimaServer] remote em: " .. remote:GetFullName())

--==============================================================
-- ATMOSFERA / NEVOA / COR  (exatamente um de cada)
--==============================================================
local function garantir(nome, classe)
	local obj = Lighting:FindFirstChild(nome)
	if obj and not obj:IsA(classe) then
		obj:Destroy()
		obj = nil
	end
	if not obj then
		obj = Instance.new(classe)
		obj.Name = nome
		obj.Parent = Lighting
	end
	return obj
end

-- UMA SO atmosfera. E nela que a nevoa aparece (Density reforcada por cena).
-- Duas atmosferas no Lighting brigam entre si e a nevoa "some" -- era esse
-- o motivo de a nevoa nao ativar em nenhuma cena na versao anterior.
local atmosfera = garantir("AtmosferaClima", "Atmosphere")
local correcao = garantir("CorClima", "ColorCorrectionEffect")

local DENSIDADE_NEVOA = 0.68 -- V4.2: nevoa mais forte nas cenas normais
local DENSIDADE_NEVOA_SANGUE = 0.82
local OFFSET_NEVOA = 0      -- pedido: offset 0 em toda cena
local HAZE_NEVOA = 2.8     -- pedido: Haze reforcado nas cenas normais

-- limpa atmosferas antigas/sobrando (so pode existir uma)
for _, obj in ipairs(Lighting:GetDescendants()) do
	if obj:IsA("Atmosphere") and obj ~= atmosfera then
		obj:Destroy()
	end
end

correcao.Enabled = true

-- (o script antigo as vezes deixava o Lighting.Brightness alto; aqui garantimos)
print("[ClimaServer] atmosfera, nevoa e correcao de cor prontas")

--==============================================================
-- TABELA DAS CENAS
--==============================================================
local CLIMAS = {}

local function cena(t)
	t.sat = t.sat or 0
	t.contrast = t.contrast or 0
	t.cor = t.cor or 0
	t.tint = t.tint or Color3.fromRGB(255, 255, 255)
	t.fogStart = t.fogStart or 0
	t.escuro = t.escuro or 1 -- multiplicador de luz (1 = normal, 0.4 = noite escura)
	return t
end

-- MANHA = por do sol (pedido do usuario)
CLIMAS.Manha = cena({
	clockTime = 17.6,
	brightness = 2.1,
	ambient = Color3.fromRGB(168, 132, 118),
	outdoor = Color3.fromRGB(238, 176, 124),
	fogColor = Color3.fromRGB(252, 190, 140),
	fogStart = 0,
	fogEnd = 5200,
	atmColor = Color3.fromRGB(255, 186, 132),
	atmDecay = Color3.fromRGB(196, 96, 84),
	atmGlare = 0.06,
	sat = 0.1,
	contrast = 0.02,
	cor = -0.005,
	tint = Color3.fromRGB(255, 236, 220),
})

CLIMAS.Dia = cena({
	clockTime = 13.5,
	brightness = 2.5,
	ambient = Color3.fromRGB(126, 136, 158),
	outdoor = Color3.fromRGB(170, 186, 210),
	fogColor = Color3.fromRGB(218, 232, 250),
	fogStart = 0,
	fogEnd = 5200,
	atmColor = Color3.fromRGB(202, 218, 238),
	atmDecay = Color3.fromRGB(112, 148, 194),
	atmGlare = 0,
})

CLIMAS.Tarde = cena({
	clockTime = 17.8,
	brightness = 0.85,
	ambient = Color3.fromRGB(64, 58, 68),
	outdoor = Color3.fromRGB(94, 76, 72),
	fogColor = Color3.fromRGB(164, 138, 120),
	fogStart = 0,
	fogEnd = 3600,
	atmColor = Color3.fromRGB(150, 124, 108),
	atmDecay = Color3.fromRGB(96, 74, 88),
	atmGlare = 0.01,
	sat = -0.04,
	cor = -0.045,
	contrast = 0.08,
	tint = Color3.fromRGB(236, 222, 214),
})

CLIMAS.Noite = cena({
	clockTime = 0,
	brightness = 1.0,
	ambient = Color3.fromRGB(88, 98, 132),
	outdoor = Color3.fromRGB(104, 118, 158),
	fogColor = Color3.fromRGB(14, 18, 36),
	fogStart = 0,
	fogEnd = 2400,
	atmColor = Color3.fromRGB(44, 54, 96),
	atmDecay = Color3.fromRGB(20, 26, 52),
	atmGlare = 0,
	contrast = 0.04,
	cor = -0.035,
	sat = -0.12,
	tint = Color3.fromRGB(200, 216, 255),
	escuro = 1,
})

CLIMAS.Sangue = cena({
	clockTime = 0.4,
	brightness = 0.95,
	ambient = Color3.fromRGB(120, 52, 48),
	outdoor = Color3.fromRGB(140, 64, 58),
	fogColor = Color3.fromRGB(92, 16, 16),
	fogStart = 0,
	fogEnd = 1900,
	-- valores pedidos para a cena de Lua de Sangue
	atmColor = Color3.fromRGB(85, 0, 0),
	atmDecay = Color3.fromRGB(165, 0, 0),
	atmHaze = 10,
	atmGlare = 10,
	sat = 0.22,
	contrast = 0.1,
	cor = -0.04,
	tint = Color3.fromRGB(255, 215, 215),
	escuro = 1,
})

--==============================================================
-- ANACRONISMO: passagem temporal rapida (manha -> noite, com nevoa opcional)
--==============================================================
local CICLO_ANACRONISMO = 5 -- 24 horas em 5 segundos; encerra automaticamente
local ANACRO = {
	{ h = 6, c = cena({ clockTime = 6, brightness = 1.8, ambient = Color3.fromRGB(120, 110, 120), outdoor = Color3.fromRGB(205, 170, 146), fogColor = Color3.fromRGB(252, 196, 150), fogStart = 0, fogEnd = 5200, atmColor = Color3.fromRGB(255, 190, 150), atmDecay = Color3.fromRGB(175, 112, 100), atmGlare = 0.05, sat = 0.05 }) },
	{ h = 12, c = cena({ clockTime = 12, brightness = 2.5, ambient = Color3.fromRGB(126, 136, 158), outdoor = Color3.fromRGB(170, 186, 210), fogColor = Color3.fromRGB(218, 232, 250), fogStart = 0, fogEnd = 5200, atmColor = Color3.fromRGB(202, 218, 238), atmDecay = Color3.fromRGB(112, 148, 194), atmGlare = 0 }) },
	{ h = 18, c = cena({ clockTime = 18, brightness = 1.5, ambient = Color3.fromRGB(96, 86, 90), outdoor = Color3.fromRGB(150, 118, 100), fogColor = Color3.fromRGB(164, 138, 120), fogStart = 0, fogEnd = 3600, atmColor = Color3.fromRGB(150, 124, 108), atmDecay = Color3.fromRGB(96, 74, 88), atmGlare = 0.01, sat = 0.03, contrast = 0.05 }) },
	{ h = 22, c = cena({ clockTime = 22, brightness = 0.95, ambient = Color3.fromRGB(88, 98, 132), outdoor = Color3.fromRGB(104, 118, 158), fogColor = Color3.fromRGB(14, 18, 36), fogStart = 0, fogEnd = 2400, atmColor = Color3.fromRGB(44, 54, 96), atmDecay = Color3.fromRGB(20, 26, 52), atmGlare = 0, sat = -0.12, tint = Color3.fromRGB(200, 216, 255) }) },
}
ANACRO[#ANACRO + 1] = { h = 30, c = ANACRO[1].c }

--==============================================================
-- NEVOA  (usa a MESMA atmosfera do ceu)
-- Pedido do usuario: Density 0.68 nas cenas normais e Offset SEMPRE 0.
-- O que muda e so a COR: branca nas cenas normais, vermelha no Ceu de Sangue.
--==============================================================
local NEVOA = {
	Dia   = { density = DENSIDADE_NEVOA, haze = HAZE_NEVOA, offset = OFFSET_NEVOA, color = Color3.fromRGB(255, 255, 255), decay = Color3.fromRGB(232, 238, 248) },
	Manha = { density = DENSIDADE_NEVOA, haze = HAZE_NEVOA, offset = OFFSET_NEVOA, color = Color3.fromRGB(255, 246, 238), decay = Color3.fromRGB(240, 226, 216) },
	Tarde = { density = DENSIDADE_NEVOA, haze = HAZE_NEVOA, offset = OFFSET_NEVOA, color = Color3.fromRGB(255, 250, 246), decay = Color3.fromRGB(236, 232, 230) },
	Noite = { density = DENSIDADE_NEVOA, haze = HAZE_NEVOA, offset = OFFSET_NEVOA, color = Color3.fromRGB(228, 236, 250), decay = Color3.fromRGB(170, 184, 210) },
}

-- nevoa desligada: mesma cor, so a densidade vai a zero (transicao suave)
local function semNevoa(t)
	return { density = 0, haze = 0, offset = OFFSET_NEVOA, color = t.color, decay = t.decay, corCeu = true }
end

-- nevoa da Lua de Sangue: sobe aos poucos (transicao continua de cor).
local SANGUE = {
	-- Paleta vermelha: a cena nao reinicia a nevoa ao ser ativada.
	estagios = {
		{ density = 0.55, haze = 10, glare = 2, offset = OFFSET_NEVOA, color = Color3.fromRGB(85, 0, 0), decay = Color3.fromRGB(165, 0, 0) },
		{ density = 0.70, haze = 10, glare = 2, offset = OFFSET_NEVOA, color = Color3.fromRGB(85, 0, 0), decay = Color3.fromRGB(165, 0, 0) },
		{ density = DENSIDADE_NEVOA_SANGUE, haze = 10, glare = 2, offset = OFFSET_NEVOA, color = Color3.fromRGB(85, 0, 0), decay = Color3.fromRGB(165, 0, 0) },
	},
	intervalo = 1.4, -- segundos de cada estagio (3 x 1.4 = 4.2s, dentro do limite de 6s)
}

--==============================================================
-- UTILITARIOS
--==============================================================
local DURACAO_CENA = 2.5   -- segundos da transicao entre cenas
local DURACAO_NEVOA = 2.0  -- segundos para ligar/desligar a nevoa branca
-- SANGUE: cena (2.5s) + nevoa (2.0s) = tudo pronto em ~4.5s (limite 6s)

local function lerp(a, b, t)
	return a + (b - a) * t
end

local function lerpCor(a, b, t)
	return Color3.new(lerp(a.R, b.R, t), lerp(a.G, b.G, t), lerp(a.B, b.B, t))
end

local function suavizar(t)
	return t * t * (3 - 2 * t) -- comeca e termina devagar
end

local function copiar(c)
	local n = {}
	for k, v in pairs(c) do n[k] = v end
	return n
end

local function interpolar(a, b, t)
	local r = {}
	for k, v in pairs(b) do
		local av = a[k]
		if type(v) == "number" and type(av) == "number" then
			r[k] = lerp(av, v, t)
		elseif typeof(v) == "Color3" and typeof(av) == "Color3" then
			r[k] = lerpCor(av, v, t)
		else
			r[k] = (t >= 1) and v or av
		end
	end
	return r
end

-- Cena interpolada do ciclo de 24h do Anacronismo.
local function paletaAnacronismo(hora)
	local h = hora % 24
	if h < 6 then h = h + 24 end
	for i = 1, #ANACRO - 1 do
		local a, b = ANACRO[i], ANACRO[i + 1]
		if h >= a.h and h <= b.h then
			local t = suavizar((h - a.h) / (b.h - a.h))
			local c = interpolar(a.c, b.c, t)
			c.clockTime = h % 24
			return c
		end
	end
	return ANACRO[1].c
end

-- A Atmosfera do Roblox deixa o ceu claro mesmo de madrugada (ela "brilha").
-- Por isso a noite tem, alem de ClockTime 0, brilho baixo e atmosfera fraca,
-- um "filtro" de escurecimento no ColorCorrection (multiplicando a cor).

local atualNevoa = nil -- declarado aqui para o escrever poder consultar

local function escurecer(cor, m)
	if m >= 1 then return cor end
	return Color3.new(cor.R * m, cor.G * m, cor.B * m)
end

local function escrever(c)
	local m = c.escuro or 1
	Lighting.ClockTime = c.clockTime
	Lighting.Brightness = c.brightness * m
	-- Ambiente/OutdoorAmbient garantem que o mapa continue visivel a noite
	Lighting.Ambient = escurecer(c.ambient, m)
	Lighting.OutdoorAmbient = escurecer(c.outdoor, m)
	Lighting.FogColor = c.fogColor
	Lighting.FogStart = c.fogStart
	Lighting.FogEnd = c.fogEnd

	correcao.Enabled = true
	correcao.Saturation = c.sat
	correcao.Contrast = c.contrast
	correcao.Brightness = c.cor
	correcao.TintColor = c.tint

	-- COR DO CEU na atmosfera: e isso que deixa o ceu vermelho no sangue.
	-- Se a nevoa (branca) estiver ligada, a nevoa mantem a cor dela.
	atmosfera.Glare = c.atmGlare or 0
	if not (atualNevoa and (atualNevoa.density or 0) > 0.02) then
		atmosfera.Haze = c.atmHaze or HAZE_NEVOA
	end
	if not (atualNevoa and (atualNevoa.density or 0) > 0.02) then
		atmosfera.Color = c.atmColor
		atmosfera.Decay = c.atmDecay
	end
end

-- a nevoa e escrita NA MESMA atmosfera do ceu (so uma no Lighting)
-- a nevoa mexe em Density/Offset/Haze. A COR vem dela quando a nevoa esta
-- ligada (>0) e vem da cena quando esta desligada (nevoa.corCeu = true).
local function escreverNevoa(n)
	atmosfera.Density = n.density
	atmosfera.Haze = n.haze
	atmosfera.Offset = n.offset
	if n.glare then atmosfera.Glare = n.glare end
	if not n.corCeu then
		atmosfera.Color = n.color
		atmosfera.Decay = n.decay
	end
end

--==============================================================
-- V4.2: uma unica atmosfera, sem resets entre Lua de Sangue e nevoa.
--==============================================================
local ajustesNevoa={normal={densidade=.68,forca=2.8},sangue={densidade=.82,forca=10}}
local ultimoAjuste={}
local climaAtual="Dia"
local nevooLigada=false
local anacronismoAtivo=false
local anacronismoHora=6
local anacronismoTempo=0
local atualCena=copiar(CLIMAS.Dia)
atualNevoa=semNevoa(NEVOA.Dia)
local trCena=nil
local trNevoa=nil
local anacroNevoaInicio=nil
local function novo(tipo,de,para,total)
 local tr={de=copiar(de),para=copiar(para),tempo=0,total=math.max(.01,total)}
 if tipo=="cena" then trCena=tr else trNevoa=tr end
end
local function estado()
 return {clima=climaAtual,nevoa=nevooLigada,sangue=climaAtual=="Sangue" and not anacronismoAtivo,
  anacronismo=anacronismoAtivo,duracaoAnacronismo=CICLO_ANACRONISMO,
  ajustesNevoa={normal=copiar(ajustesNevoa.normal),sangue=copiar(ajustesNevoa.sangue)},
  nevoaAtual={densidade=atualNevoa.density,forca=atualNevoa.haze}}
end
local function avisar()
 for _,p in ipairs(Players:GetPlayers()) do remote:FireClient(p,estado()) end
end
local function alvoNevoa()
 local alvo=climaAtual=="Sangue" and SANGUE.estagios[3] or (NEVOA[climaAtual] or NEVOA.Dia)
 if not nevooLigada then return semNevoa(alvo) end
 local n=copiar(alvo)
 local ajuste=ajustesNevoa[climaAtual=="Sangue" and "sangue" or "normal"]
 n.density=ajuste.densidade;n.haze=ajuste.forca
 return n
end
local function transicionar(nome)
 if not CLIMAS[nome] then return false end
 climaAtual=nome
 novo("cena",atualCena,CLIMAS[nome],DURACAO_CENA)
 -- Parte do estado REAL atual. Nao zera Density/Color para iniciar Sangue.
 local alvo=alvoNevoa()
 novo("nevoa",atualNevoa,alvo,nome=="Sangue" and 4.2 or DURACAO_NEVOA)
 avisar();return true
end
local function encerrarAnacronismo()
 if not anacronismoAtivo then return end
 anacronismoAtivo=false
 transicionar(climaAtual)
end
local syncNevoa=0
RunService.Heartbeat:Connect(function(dt)
 syncNevoa=syncNevoa+dt
 if syncNevoa>=.1 then syncNevoa=0;if trNevoa or trCena or anacronismoAtivo then avisar() end end
 if anacronismoAtivo then
  anacronismoTempo=math.min(CICLO_ANACRONISMO,anacronismoTempo+dt)
  local progress=anacronismoTempo/CICLO_ANACRONISMO
  anacronismoHora=6+24*progress
  atualCena=paletaAnacronismo(anacronismoHora)
  if nevooLigada then
   local ajuste=ajustesNevoa[climaAtual=="Sangue" and "sangue" or "normal"]
   local alvo={density=ajuste.densidade,haze=ajuste.forca,offset=0,
    color=atualCena.atmColor,decay=atualCena.atmDecay}
   -- Entrada/saida de cor progressiva, preservando a densidade existente.
   atualNevoa=interpolar(anacroNevoaInicio or alvo,alvo,suavizar(math.min(1,anacronismoTempo/.8)))
  else atualNevoa=semNevoa(NEVOA.Dia) end
  escrever(atualCena);escreverNevoa(atualNevoa)
  if progress>=1 then encerrarAnacronismo() end
  return
 end
 if trCena then
  trCena.tempo=trCena.tempo+dt
  local p=math.clamp(trCena.tempo/trCena.total,0,1)
  atualCena=interpolar(trCena.de,trCena.para,suavizar(p))
  if p>=1 then atualCena=copiar(trCena.para);trCena=nil end
 end
 if trNevoa then
  trNevoa.tempo=trNevoa.tempo+dt
  local p=math.clamp(trNevoa.tempo/trNevoa.total,0,1)
  atualNevoa=interpolar(trNevoa.de,trNevoa.para,suavizar(p))
  if p>=1 then atualNevoa=copiar(trNevoa.para);trNevoa=nil;avisar() end
 end
 -- Ordem unica por frame impede a cena de sobrescrever a cor da nevoa.
 escrever(atualCena);escreverNevoa(atualNevoa)
end)
remote.OnServerEvent:Connect(function(plr,acao,valor)
 if not NexoraContexto.authorize(plr) then return end
 if acao=="Estado" then remote:FireClient(plr,estado());return end
 if plr:GetAttribute("NexoraPapel")~="Mestre" then return end
 if acao=="AjustarNevoa" then
  if type(valor)~="table" or (valor.modo~="normal" and valor.modo~="sangue") then return end
  local d,f=valor.densidade,valor.forca
  if type(d)~="number" or type(f)~="number" or d~=d or f~=f or math.abs(d)==math.huge or math.abs(f)==math.huge then return end
  -- O cliente envia no maximo 12.5 pedidos/s. O servidor limita abusos.
  local agora=os.clock()
  local rate=ultimoAjuste[plr]
  if not rate or agora-rate.inicio>=1 then rate={inicio=agora,count=0};ultimoAjuste[plr]=rate end
  rate.count=rate.count+1;if rate.count>30 then return end
  local ajuste=ajustesNevoa[valor.modo]
  ajuste.densidade=math.clamp(d,0,1);ajuste.forca=math.clamp(f,0,10)
  local modoAtual=climaAtual=="Sangue" and "sangue" or "normal"
  if nevooLigada and modoAtual==valor.modo then
   -- Atualiza a intensidade sem reiniciar a transicao de cor.
   atualNevoa.density=ajuste.densidade;atualNevoa.haze=ajuste.forca
   if trNevoa then
    trNevoa.de.density=ajuste.densidade;trNevoa.para.density=ajuste.densidade
    trNevoa.de.haze=ajuste.forca;trNevoa.para.haze=ajuste.forca
   end
   if anacroNevoaInicio then anacroNevoaInicio.density=ajuste.densidade;anacroNevoaInicio.haze=ajuste.forca end
   escreverNevoa(atualNevoa)
  end
  avisar();return
 end
 if acao=="Nevoa" then
  nevooLigada=valor==true
  if anacronismoAtivo then
   anacroNevoaInicio=copiar(atualNevoa)
  else novo("nevoa",atualNevoa,alvoNevoa(),DURACAO_NEVOA) end
  avisar();return
 end
 if acao=="Anacronismo" then
  if valor==true and not anacronismoAtivo then
   anacronismoAtivo=true;anacronismoTempo=0;anacronismoHora=6
   anacroNevoaInicio=copiar(atualNevoa);trCena=nil;trNevoa=nil
  elseif valor~=true then encerrarAnacronismo() end
  avisar();return
 end
 if not CLIMAS[acao] then return end
 anacronismoAtivo=false
 if acao=="Sangue" then nevooLigada=true end
 transicionar(acao)
end)
Players.PlayerRemoving:Connect(function(p) ultimoAjuste[p]=nil end)
Players.PlayerAdded:Connect(function(p)
 p.CharacterAdded:Connect(function() task.wait(1);remote:FireClient(p,estado()) end)
end)

local climateReady=false
local function saveClimate()
 if not climateReady or not NexoraContexto.valid then return end
 local d=estado();d.hora=anacronismoHora;d.tempo=anacronismoTempo
 local ok,err=pcall(NexoraContexto.write,"mesa","clima",d)
 if not ok then warn("[Nexora Clima] Configuracao anterior preservada: "..tostring(err)) end
end
local okRestore,restoreError=pcall(function()
 local d=NexoraContexto.read("mesa","clima")
 if d then
  if CLIMAS[d.clima] then climaAtual=d.clima end
  nevooLigada=d.nevoa==true
  for _,kind in ipairs({"normal","sangue"}) do
   local v=d.ajustesNevoa and d.ajustesNevoa[kind]
   if v then ajustesNevoa[kind]={densidade=math.clamp(tonumber(v.densidade) or .68,0,1),forca=math.clamp(tonumber(v.forca) or 2.8,0,10)} end
  end
  atualCena=copiar(CLIMAS[climaAtual]);atualNevoa=alvoNevoa()
  anacronismoAtivo=d.anacronismo==true;anacronismoHora=tonumber(d.hora) or 6;anacronismoTempo=tonumber(d.tempo) or 0
 end
end)
if not okRestore then NexoraContexto.stop("Falha ao ler clima; dados preservados: "..tostring(restoreError));return end
climateReady=true
 task.spawn(function() while NexoraContexto.valid do task.wait(NexoraConfig.AutoSaveSeconds);saveClimate() end end)
game:BindToClose(saveClimate)
-- A flag e a atmosfera comecam ambas desligadas, antes de qualquer pedido.
escrever(atualCena);escreverNevoa(atualNevoa)
print("[ClimaServer] V4.2 pronto; nevoa inicial OFF")
