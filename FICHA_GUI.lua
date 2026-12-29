-- Nao inicializa ficha/controles no lobby, mesmo em instalacao incorreta.
local NexoraRS=game:GetService("ReplicatedStorage")
local NexoraPlayer=game:GetService("Players").LocalPlayer
local NexoraStart=os.clock()
while not NexoraRS:GetAttribute("NexoraPlace") and os.clock()-NexoraStart<30 do task.wait(.1) end
if NexoraRS:GetAttribute("NexoraPlace")~="mesa" then return end
while not NexoraPlayer:GetAttribute("NexoraSalaPronta") and os.clock()-NexoraStart<180 do task.wait(.1) end
if not NexoraPlayer:GetAttribute("NexoraSalaPronta") then return end
-- Nexora V1.2 Oficial 5.2.1 - pacote completo
-- Ficha Universal tem interface propria (FichaUniversalGui); este arquivo e so Ordem Paranormal 1.
if NexoraPlayer:GetAttribute("NexoraSistema")~="ordem_paranormal_1" then
 -- Ficha Universal (V1.2.1): embutida aqui para o plugin nao precisar de arquivo novo.
 -- Se sobrou o LocalScript antigo "FichaUniversalGui" (pacote 5.2.0), ele e desligado para nao rodar duas vezes.
 do
  local psLegado=NexoraPlayer:FindFirstChild("PlayerScripts")
  local velho=psLegado and psLegado:FindFirstChild("FichaUniversalGui")
  if velho and velho:IsA("LocalScript") then
   warn("[Nexora] LocalScript antigo FichaUniversalGui encontrado e desligado: a Ficha Universal agora vem dentro do FichaGui. Pode apagar esse LocalScript.")
   pcall(function() velho.Disabled=true;velho:Destroy() end)
  end
 end
 do
  local p=NexoraPlayer

local Players=game:GetService("Players")
local UIS=game:GetService("UserInputService")
local pg=p:WaitForChild("PlayerGui")
local rem=NexoraRS:WaitForChild("OrdemRemotes",25)
if not rem then return end
local dadosRF=rem:WaitForChild("FUnivDados",20)
local ctlRF=rem:WaitForChild("FUnivControl",20)
local avisoRE=rem:WaitForChild("FUnivAviso",20)
if not (dadosRF and ctlRF and avisoRE) then return end

local COR={bg=Color3.fromRGB(9,8,16),painel=Color3.fromRGB(17,15,30),card=Color3.fromRGB(25,22,44),card2=Color3.fromRGB(33,29,58),
 borda=Color3.fromRGB(66,54,112),ciano=Color3.fromRGB(178,120,255),dourado=Color3.fromRGB(245,190,95),branco=Color3.fromRGB(240,236,255),
 fraco=Color3.fromRGB(160,150,196),ruim=Color3.fromRGB(255,96,120),ok=Color3.fromRGB(80,225,170)}

local velho=pg:FindFirstChild("NexoraFUnivGui");if velho then velho:Destroy() end
local function ui(classe,props,pai)
 local o=Instance.new(classe)
 for k,v in pairs(props or {}) do o[k]=v end
 if pai then o.Parent=pai end
 return o
end
local function canto(o,r) ui("UICorner",{CornerRadius=UDim.new(0,r or 8)},o) end

local gui=ui("ScreenGui",{Name="NexoraFUnivGui",ResetOnSpawn=false,IgnoreGuiInset=true,DisplayOrder=620,ZIndexBehavior=Enum.ZIndexBehavior.Sibling},pg)
local board=ui("Frame",{Name="BoardFUniv",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.new(1,-20,1,-40),BackgroundColor3=COR.bg,BorderSizePixel=0,Visible=false,Active=true,ClipsDescendants=true},gui)
canto(board,12)
ui("UISizeConstraint",{MaxSize=Vector2.new(760,620)},board)
ui("UIStroke",{Color=COR.ciano,Thickness=1.5},board)
local titulo=ui("TextLabel",{Name="TituloFUniv",Position=UDim2.fromOffset(14,10),Size=UDim2.new(1,-60,0,26),Text="FICHA UNIVERSAL",TextColor3=COR.ciano,TextSize=16,Font=Enum.Font.GothamBold,TextXAlignment=Enum.TextXAlignment.Left,BackgroundTransparency=1},board)
local sub=ui("TextLabel",{Name="SubFUniv",Position=UDim2.fromOffset(14,34),Size=UDim2.new(1,-60,0,14),Text="",TextColor3=COR.fraco,TextSize=11,Font=Enum.Font.GothamMedium,TextXAlignment=Enum.TextXAlignment.Left,BackgroundTransparency=1},board)
local fechar=ui("TextButton",{Name="FecharFUniv",Position=UDim2.new(1,-40,0,10),Size=UDim2.fromOffset(28,28),Text="X",TextColor3=COR.branco,TextSize=14,Font=Enum.Font.GothamBold,BackgroundColor3=COR.card,BorderSizePixel=0},board);canto(fechar,6)
local editar=ui("TextButton",{Name="EditarFichaUniv",Position=UDim2.new(1,-142,1,-44),Size=UDim2.fromOffset(128,32),Text="Editar Ficha",TextColor3=COR.branco,TextSize=12,Font=Enum.Font.GothamBold,BackgroundColor3=COR.card,BorderSizePixel=0,Visible=false},board);canto(editar,7)
ui("UIStroke",{Color=COR.ciano,Thickness=1},editar)
local status=ui("TextLabel",{Name="StatusFUniv",Position=UDim2.new(0,14,1,-44),Size=UDim2.new(1,-164,0,32),Text="",TextColor3=COR.fraco,TextSize=11,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Center,BackgroundTransparency=1},board)
local corpo=ui("ScrollingFrame",{Name="CorpoFUniv",Position=UDim2.fromOffset(12,54),Size=UDim2.new(1,-24,1,-106),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=5,AutomaticCanvasSize=Enum.AutomaticSize.Y,CanvasSize=UDim2.fromOffset(0,0),ClipsDescendants=true},board)
ui("UIListLayout",{Padding=UDim.new(0,6),SortOrder=Enum.SortOrder.LayoutOrder},corpo)

local souMestre=p:GetAttribute("NexoraPapel")=="Mestre"
local aberto=false;local modo="ficha";local listaTipo="players";local editando=false
local escopo="proprio";local alvoId=p.UserId;local ficha=nil;local lista={players={},inimigos={}};local ordemUI=0
local render,abrirLista,abrirFicha

local function proximo() ordemUI=ordemUI+1;return ordemUI end
local function limparCorpo() for _,o in ipairs(corpo:GetChildren()) do if not o:IsA("UIListLayout") then o:Destroy() end end;ordemUI=0 end
local function aviso(txt,cor) status.Text=txt;status.TextColor3=cor or COR.fraco end
local function chamar(acao,t)
 local ok,r=pcall(function() return ctlRF:InvokeServer(acao,t) end)
 if not ok or type(r)~="table" then return {erro="Falha de conexao."} end
 return r
end
local function pedirDados(acao,t)
 local ok,r=pcall(function() return dadosRF:InvokeServer(acao,t) end)
 if not ok or type(r)~="table" then return {erro="Falha de conexao."} end
 return r
end
local function botao(pai,texto,pos,size,fn,z)
 local b=ui("TextButton",{Text=texto,Position=pos,Size=size,BackgroundColor3=COR.card,TextColor3=COR.branco,TextSize=12,Font=Enum.Font.GothamBold,BorderSizePixel=0,AutoButtonColor=false,ZIndex=z or 3,TextTruncate=Enum.TextTruncate.AtEnd},pai)
 canto(b,6);b.Activated:Connect(fn);return b
end
local function caixa(pai,texto,pos,size,editavel,confirmar,placeholder)
 local t=ui("TextBox",{Text=tostring(texto or ""),Position=pos,Size=size,TextEditable=editavel==true,ClearTextOnFocus=false,TextColor3=COR.branco,TextSize=12,
  Font=Enum.Font.GothamMedium,BackgroundColor3=COR.card,BackgroundTransparency=editavel and 0 or 1,BorderSizePixel=0,TextXAlignment=Enum.TextXAlignment.Left,
  PlaceholderText=placeholder or "",PlaceholderColor3=COR.fraco,ClipsDescendants=true},pai)
 canto(t,6)
 if editavel then ui("UIPadding",{PaddingLeft=UDim.new(0,6),PaddingRight=UDim.new(0,6)},t) end
 if editavel then t.FocusLost:Connect(function() local v=t.Text;if confirmar then confirmar(v) end end) end
 return t
end
local function linha(h,ordem)
 local f=ui("Frame",{Size=UDim2.new(1,-8,0,h),BackgroundColor3=COR.painel,BorderSizePixel=0,LayoutOrder=ordem},corpo)
 canto(f,8);return f
end
local function secaoTitulo(texto)
 return ui("TextLabel",{Size=UDim2.new(1,-8,0,20),Text=texto,TextColor3=COR.ciano,TextSize=12,Font=Enum.Font.GothamBold,TextXAlignment=Enum.TextXAlignment.Left,BackgroundTransparency=1,LayoutOrder=proximo()},corpo)
end
local function copiarT(t)
 if type(t)~="table" then return t end
 local r={};for k,v in pairs(t) do r[k]=copiarT(v) end;return r
end
local function enviarItem(tipo,item)
 local r=chamar("item",{escopo=escopo,alvo=alvoId,tipo=tipo,dados=item})
 if r.erro then aviso(r.erro,COR.ruim);return end
 if r.ficha then ficha=r.ficha end
 aviso("Salvo.",COR.ok);render()
end
local function atualizarItem(tipo,item,campo,valor)
 local novo=copiarT(item);novo[campo]=valor;enviarItem(tipo,novo)
end
local function removerItem(tipo,id)
 local r=chamar("remover",{escopo=escopo,alvo=alvoId,tipo=tipo,id=id})
 if r.erro then aviso(r.erro,COR.ruim);return end
 if r.ficha then ficha=r.ficha end
 aviso("Removido.",COR.ok);render()
end
local function rolar(tipo,id,nivel)
 local r=chamar("rolar",{escopo=escopo,alvo=alvoId,tipo=tipo,id=id,nivel=nivel})
 if r.erro then aviso(r.erro,COR.ruim);return end
 local x=r.resultado
 if type(x)=="table" then aviso(tostring(x.titulo or "").." → "..tostring(x.total)..(x.detalhe and ("  ("..tostring(x.detalhe)..")") or ""),COR.dourado) end
end

local function podeApagar(item)
 if not editando then return false end
 if escopo=="proprio" and item.origem=="modelo" then return false end
 return true
end
local function podeEditarCampos(item)
 if editando then return true end
 return false
end

local nomesAtrib={}
local function nomeAtributo(id)
 for _,a in ipairs(ficha and ficha.atributos or {}) do if a.id==id then return a.nome end end
 return "—"
end
local function nomePericia(id)
 for _,x in ipairs(ficha and ficha.pericias or {}) do if x.id==id then return x.nome end end
 return "—"
end
local function ciclarAtributo(item)
 local lista2=ficha and ficha.atributos or {}
 if #lista2==0 then aviso("Adicione um atributo antes.",COR.ruim);return end
 local atual=0
 for i,a in ipairs(lista2) do if a.id==item.atributo then atual=i end end
 local prox=lista2[atual%#lista2+1]
 atualizarItem("pericia",item,"atributo",prox.id)
end
local function ciclarPericia(item)
 local lista2=ficha and ficha.pericias or {}
 local atual=0
 for i,x in ipairs(lista2) do if x.id==item.pericia then atual=i end end
 local prox=lista2[atual%#lista2+1]
 atualizarItem("magia",item,"pericia",prox and prox.id or "")
end

--==============================================================
-- DIALOGO DE NOVO ITEM
--==============================================================
local function dialogoItem(tipo)
 local campos
 if tipo=="barra" then campos={{"nome","Nome da barra",""},{"max","Máximo","10"}}
 elseif tipo=="atributo" then campos={{"nome","Nome do atributo",""},{"valor","Valor","0"}}
 elseif tipo=="pericia" then campos={{"nome","Nome da perícia",""},{"bonus","Bônus","0"}}
 elseif tipo=="habilidade" then campos={{"nome","Nome da habilidade",""},{"desc","Descrição",""}}
 else campos={{"nome","Nome da magia",""},{"elemento","Elemento",""},{"dano","Dano (ex: 2d6+1)",""}} end
 local overlay=ui("TextButton",{Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.new(0,0,0),BackgroundTransparency=.45,Text="",AutoButtonColor=false,ZIndex=90},gui)
 local painel=ui("Frame",{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.new(1,-60,0,90+#campos*50),BackgroundColor3=COR.painel,BorderSizePixel=0,ZIndex=91},overlay)
 canto(painel,10)
 ui("UISizeConstraint",{MaxSize=Vector2.new(420,400)},painel)
 ui("TextLabel",{Position=UDim2.fromOffset(14,10),Size=UDim2.new(1,-28,0,24),Text="NOVO: "..tipo:upper(),TextColor3=COR.ciano,TextSize=14,Font=Enum.Font.GothamBold,BackgroundTransparency=1,ZIndex=92},painel)
 local caixas={}
 for i,c in ipairs(campos) do
  local lbl=ui("TextLabel",{Position=UDim2.fromOffset(14,34+(i-1)*50),Size=UDim2.new(1,-28,0,14),Text=c[2],TextColor3=COR.fraco,TextSize=10,Font=Enum.Font.GothamMedium,BackgroundTransparency=1,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=92},painel)
  local t=ui("TextBox",{Position=UDim2.fromOffset(14,50+(i-1)*50),Size=UDim2.new(1,-28,0,30),Text="",ClearTextOnFocus=false,TextColor3=COR.branco,TextSize=12,Font=Enum.Font.GothamMedium,BackgroundColor3=COR.card,BorderSizePixel=0,ZIndex=92},painel)
  canto(t,6);caixas[c[1]]=t
 end
 local function fecharD() overlay:Destroy() end
 botao(painel,"Adicionar",UDim2.new(0,14,1,-48),UDim2.new(.5,-21,0,36),function()
  local d={}
  for _,c in ipairs(campos) do d[c[1]]=caixas[c[1]].Text end
  if tipo=="pericia" and ficha and ficha.atributos and ficha.atributos[1] then d.atributo=ficha.atributos[1].id end
  fecharD()
  enviarItem(tipo,d)
 end,92)
 botao(painel,"Cancelar",UDim2.new(.5,7,1,-48),UDim2.new(.5,-21,0,36),fecharD,92)
end

--==============================================================
-- RENDER DA FICHA
--==============================================================
local function renderBarra(item)
 local r=linha(40,proximo())
 caixa(r,item.nome,UDim2.fromOffset(6,5),UDim2.new(.40,-12,0,30),podeEditarCampos(item),function(v) atualizarItem("barra",item,"nome",v) end,"Nome")
 botao(r,"−",UDim2.new(.40,0,0,5),UDim2.fromOffset(26,30),function() local n=copiarT(item);n.atual=math.max(0,(tonumber(item.atual) or 0)-1);enviarItem("barra",n) end)
 caixa(r,item.atual,UDim2.new(.40,30,0,5),UDim2.new(.16,-36,0,30),true,function(v) atualizarItem("barra",item,"atual",tonumber(v) or 0) end)
 ui("TextLabel",{Position=UDim2.new(.56,-4,0,5),Size=UDim2.fromOffset(10,30),Text="/",TextColor3=COR.fraco,TextSize=13,BackgroundTransparency=1},r)
 caixa(r,item.max,UDim2.new(.56,10,0,5),UDim2.new(.16,-14,0,30),podeEditarCampos(item),function(v) atualizarItem("barra",item,"max",tonumber(v) or 0) end)
 botao(r,"+",UDim2.new(.72,0,0,5),UDim2.fromOffset(26,30),function() local n=copiarT(item);n.atual=math.min(tonumber(item.max) or 0,(tonumber(item.atual) or 0)+1);enviarItem("barra",n) end)
 if podeApagar(item) then botao(r,"x",UDim2.new(1,-34,0,5),UDim2.fromOffset(28,30),function() removerItem("barra",item.id) end) end
 return r
end
local function renderAtributo(item)
 local r=linha(38,proximo())
 caixa(r,item.nome,UDim2.fromOffset(6,4),UDim2.new(.55,-12,0,30),podeEditarCampos(item),function(v) atualizarItem("atributo",item,"nome",v) end,"Atributo")
 caixa(r,item.valor,UDim2.new(.55,0,0,4),UDim2.new(.18,0,0,30),podeEditarCampos(item),function(v) atualizarItem("atributo",item,"valor",tonumber(v) or 0) end)
 if podeApagar(item) then botao(r,"x",UDim2.new(1,-34,0,4),UDim2.fromOffset(28,30),function() removerItem("atributo",item.id) end) end
 return r
end
local function renderPericia(item)
 local r=linha(38,proximo())
 caixa(r,item.nome,UDim2.fromOffset(6,4),UDim2.new(.30,-12,0,30),podeEditarCampos(item),function(v) atualizarItem("pericia",item,"nome",v) end,"Perícia")
 local ab=botao(r,nomeAtributo(item.atributo),UDim2.new(.30,0,0,4),UDim2.new(.20,-4,0,30),function() if podeEditarCampos(item) or editando then ciclarAtributo(item) end end)
 ab.TextColor3=COR.ciano
 local bx=ui("TextBox",{Position=UDim2.new(.50,4,0,4),Size=UDim2.new(.10,-4,0,30),Text=tostring(item.bonus or 0),TextEditable=podeEditarCampos(item),ClearTextOnFocus=false,TextColor3=COR.branco,TextSize=12,Font=Enum.Font.GothamMedium,BackgroundColor3=COR.card,BackgroundTransparency=podeEditarCampos(item) and 0 or 1,BorderSizePixel=0,TextXAlignment=Enum.TextXAlignment.Center},r);canto(bx,6)
 if podeEditarCampos(item) then bx.FocusLost:Connect(function() atualizarItem("pericia",item,"bonus",tonumber(bx.Text) or 0) end) end
 botao(r,"Rolar",UDim2.new(.60,0,0,4),UDim2.new(.22,-6,0,30),function() rolar("pericia",item.id) end).TextColor3=COR.dourado
 if podeApagar(item) then botao(r,"x",UDim2.new(1,-34,0,4),UDim2.fromOffset(28,30),function() removerItem("pericia",item.id) end) end
 return r
end
local function renderHabilidade(item)
 local r=linha(88,proximo())
 caixa(r,item.nome,UDim2.fromOffset(6,4),UDim2.new(1,-44,0,28),podeEditarCampos(item),function(v) atualizarItem("habilidade",item,"nome",v) end,"Habilidade")
 local d=ui("TextBox",{Position=UDim2.fromOffset(6,36),Size=UDim2.new(1,-12,0,46),Text=tostring(item.desc or ""),TextEditable=podeEditarCampos(item),ClearTextOnFocus=false,TextColor3=COR.branco,TextSize=11,Font=Enum.Font.GothamMedium,BackgroundColor3=COR.card,BackgroundTransparency=podeEditarCampos(item) and 0 or 1,BorderSizePixel=0,TextWrapped=true,MultiLine=true,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top,PlaceholderText="Descrição",PlaceholderColor3=COR.fraco},r);canto(d,6)
 if podeEditarCampos(item) then d.FocusLost:Connect(function() atualizarItem("habilidade",item,"desc",d.Text) end) end
 if podeApagar(item) then botao(r,"x",UDim2.new(1,-34,0,4),UDim2.fromOffset(28,28),function() removerItem("habilidade",item.id) end) end
 return r
end
local function renderMagia(item)
 local r=linha(150,proximo())
 caixa(r,item.nome,UDim2.fromOffset(6,4),UDim2.new(1,-150,0,28),podeEditarCampos(item),function(v) atualizarItem("magia",item,"nome",v) end,"Magia")
 local b1=botao(r,"Rolar",UDim2.new(1,-140,0,4),UDim2.fromOffset(52,28),function() rolar("magia",item.id) end);b1.TextColor3=COR.dourado
 botao(r,"1",UDim2.new(1,-84,0,4),UDim2.fromOffset(20,28),function() rolar("magia",item.id,1) end)
 botao(r,"2",UDim2.new(1,-60,0,4),UDim2.fromOffset(20,28),function() rolar("magia",item.id,2) end)
 botao(r,"3",UDim2.new(1,-36,0,4),UDim2.fromOffset(20,28),function() rolar("magia",item.id,3) end)
 if podeApagar(item) then botao(r,"x",UDim2.new(1,-60,0,36),UDim2.fromOffset(24,26),function() removerItem("magia",item.id) end) end
 caixa(r,item.elemento,UDim2.fromOffset(6,36),UDim2.new(.22,-10,0,28),podeEditarCampos(item),function(v) atualizarItem("magia",item,"elemento",v) end,"Elemento")
 local bxDano=caixa(r,item.dano,UDim2.new(.22,0,0,36),UDim2.new(.15,0,0,28),podeEditarCampos(item),function(v) atualizarItem("magia",item,"dano",v) end,"Dano")
 local bd1=caixa(r,item.d1,UDim2.new(.37,0,0,36),UDim2.new(.115,0,0,28),podeEditarCampos(item),function(v) atualizarItem("magia",item,"d1",v) end,"Dano 1")
 local bd2=caixa(r,item.d2,UDim2.new(.485,0,0,36),UDim2.new(.115,0,0,28),podeEditarCampos(item),function(v) atualizarItem("magia",item,"d2",v) end,"Dano 2")
 local bd3=caixa(r,item.d3,UDim2.new(.60,0,0,36),UDim2.new(.115,0,0,28),podeEditarCampos(item),function(v) atualizarItem("magia",item,"d3",v) end,"Dano 3")
 ui("TextLabel",{Position=UDim2.new(.72,0,0,36),Size=UDim2.new(.12,0,0,28),Text="Per. usada:",TextColor3=COR.fraco,TextSize=10,BackgroundTransparency=1},r)
 local bp=botao(r,nomePericia(item.pericia),UDim2.new(.84,0,0,36),UDim2.new(.16,-6,0,28),function() if editando then ciclarPericia(item) end end);bp.TextColor3=COR.ciano;bp.TextSize=11
 local d=ui("TextBox",{Position=UDim2.fromOffset(6,70),Size=UDim2.new(1,-12,0,72),Text=tostring(item.desc or ""),TextEditable=podeEditarCampos(item),ClearTextOnFocus=false,TextColor3=COR.branco,TextSize=11,Font=Enum.Font.GothamMedium,BackgroundColor3=COR.card,BackgroundTransparency=podeEditarCampos(item) and 0 or 1,BorderSizePixel=0,TextWrapped=true,MultiLine=true,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top,PlaceholderText="Descrição",PlaceholderColor3=COR.fraco},r);canto(d,6)
 if podeEditarCampos(item) then d.FocusLost:Connect(function() atualizarItem("magia",item,"desc",d.Text) end) end
 return r
end

local function renderFicha()
 limparCorpo()
 if not ficha then return end
 titulo.Text=ficha.nome or "Modelo"
 if escopo=="modelo" then
  sub.Text="MODELO: o que você adicionar aqui vale para todos os Players."
 elseif escopo=="alvo" then
  sub.Text="Ficha somente deste alvo. Alterações aqui não copiam para os outros."
 else
  sub.Text="Sua ficha. Você pode editar os valores e adicionar seus próprios itens."
 end
 editar.Visible=true
 editar.Text=editando and "Concluir edição" or "Editar Ficha"
 editar.BackgroundColor3=editando and Color3.fromRGB(86,58,150) or COR.card
 -- Nome (primeiro, se houver)
 if escopo~="modelo" then
  local r=linha(38,proximo())
  ui("TextLabel",{Position=UDim2.fromOffset(6,4),Size=UDim2.fromOffset(56,30),Text="Nome:",TextColor3=COR.fraco,TextSize=12,BackgroundTransparency=1},r)
  caixa(r,ficha.nome,UDim2.fromOffset(60,4),UDim2.new(1,-66,0,30),podeEditarCampos(),function(v) local rr=chamar("nome",{escopo=escopo,alvo=alvoId,nome=v});if rr.erro then aviso(rr.erro,COR.ruim) elseif rr.ficha then ficha=rr.ficha;aviso("Salvo.",COR.ok);render() end end,"Nome")
 end
 secaoTitulo("BARRAS")
 for _,item in ipairs(ficha.barras or {}) do renderBarra(item) end
 if #(ficha.barras or {})==0 then ui("TextLabel",{Size=UDim2.new(1,-8,0,22),Text="Nenhuma barra. Use Editar Ficha.",TextColor3=COR.fraco,TextSize=11,BackgroundTransparency=1,LayoutOrder=proximo()},corpo) end
 secaoTitulo("ATRIBUTOS")
 for _,item in ipairs(ficha.atributos or {}) do renderAtributo(item) end
 if #(ficha.atributos or {})==0 then ui("TextLabel",{Size=UDim2.new(1,-8,0,22),Text="Nenhum atributo. Use Editar Ficha.",TextColor3=COR.fraco,TextSize=11,BackgroundTransparency=1,LayoutOrder=proximo()},corpo) end
 secaoTitulo("PERÍCIAS (ligadas a atributos)")
 for _,item in ipairs(ficha.pericias or {}) do renderPericia(item) end
 if #(ficha.pericias or {})==0 then ui("TextLabel",{Size=UDim2.new(1,-8,0,22),Text="Nenhuma perícia. Use Editar Ficha.",TextColor3=COR.fraco,TextSize=11,BackgroundTransparency=1,LayoutOrder=proximo()},corpo) end
 secaoTitulo("HABILIDADES")
 for _,item in ipairs(ficha.habilidades or {}) do renderHabilidade(item) end
 if #(ficha.habilidades or {})==0 then ui("TextLabel",{Size=UDim2.new(1,-8,0,22),Text="Nenhuma habilidade. Use Editar Ficha.",TextColor3=COR.fraco,TextSize=11,BackgroundTransparency=1,LayoutOrder=proximo()},corpo) end
 secaoTitulo("MAGIAS")
 for _,item in ipairs(ficha.magias or {}) do renderMagia(item) end
 if #(ficha.magias or {})==0 then ui("TextLabel",{Size=UDim2.new(1,-8,0,22),Text="Nenhuma magia. Use Editar Ficha.",TextColor3=COR.fraco,TextSize=11,BackgroundTransparency=1,LayoutOrder=proximo()},corpo) end
 if editando then
  local r=linha(40,proximo())
  local w=.19
  botao(r,"+ Barra",UDim2.new(0,4,0,5),UDim2.new(w,-6,0,30),function() dialogoItem("barra") end,4)
  botao(r,"+ Atributo",UDim2.new(w,4,0,5),UDim2.new(w,-6,0,30),function() dialogoItem("atributo") end,4)
  botao(r,"+ Perícia",UDim2.new(w*2,4,0,5),UDim2.new(w,-6,0,30),function() dialogoItem("pericia") end,4)
  botao(r,"+ Habilidade",UDim2.new(w*3,4,0,5),UDim2.new(w,-6,0,30),function() dialogoItem("habilidade") end,4)
  botao(r,"+ Magia",UDim2.new(w*4,4,0,5),UDim2.new(w,-6,0,30),function() dialogoItem("magia") end,4)
 end
end

--==============================================================
-- LISTAS (MESTRE)
--==============================================================
local function fetchLista()
 local d=pedirDados("lista",{})
 if d.erro then aviso(d.erro,COR.ruim);return false end
 lista={players=d.players or {},inimigos=d.inimigos or {}}
 return true
end
local function renderLista()
 limparCorpo()
 titulo.Text="FICHAS DA MESA"
 sub.Text="Escolha um Player, um inimigo ou abra o modelo global."
 editar.Visible=false
 local top=linha(40,proximo())
 botao(top,"Players",UDim2.new(0,4,0,5),UDim2.new(1/3,-6,0,30),function() listaTipo="players";fetchLista();render() end,4).TextColor3=listaTipo=="players" and COR.ciano or COR.branco
 botao(top,"Inimigos",UDim2.new(1/3,4,0,5),UDim2.new(1/3,-6,0,30),function() listaTipo="inimigos";fetchLista();render() end,4).TextColor3=listaTipo=="inimigos" and COR.ciano or COR.branco
 botao(top,"Modelo (todos)",UDim2.new(2/3,4,0,5),UDim2.new(1/3,-8,0,30),function() abrirFicha("modelo",nil) end,4).TextColor3=COR.dourado
 if listaTipo=="inimigos" then
  local r=linha(38,proximo())
  botao(r,"+ Criar inimigo",UDim2.fromOffset(4,4),UDim2.new(1,-8,0,30),function()
   local res=chamar("criarInimigo",{nome=""})
   if res.erro then aviso(res.erro,COR.ruim);return end
   fetchLista();if res.ficha then ficha=res.ficha;escopo="alvo";alvoId=res.ficha.alvo;modo="ficha";editando=false;render();aviso("Inimigo criado. Use Editar Ficha.",COR.ok) end
  end)
 end
 local itens=listaTipo=="players" and lista.players or lista.inimigos
 for _,it in ipairs(itens) do
  local r=linha(38,proximo())
  local b=botao(r,it.nome,UDim2.fromOffset(4,4),UDim2.new(1,-8,0,30),function() abrirFicha("alvo",it.id) end,3)
  b.TextXAlignment=Enum.TextXAlignment.Left
  if listaTipo=="inimigos" then
   botao(r,"x",UDim2.new(1,-34,0,4),UDim2.fromOffset(28,30),function()
    local res=chamar("excluirInimigo",{id=it.id});if res.erro then aviso(res.erro,COR.ruim);return end
    fetchLista();render();aviso("Inimigo excluído.",COR.ok)
   end)
   b.Size=UDim2.new(1,-76,0,30)
  end
 end
 if #itens==0 then
  ui("TextLabel",{Size=UDim2.new(1,-8,0,30),Text=listaTipo=="players" and "Nenhum Player na sala agora." or "Nenhum inimigo. Use + Criar inimigo.",TextColor3=COR.fraco,TextSize=12,BackgroundTransparency=1,LayoutOrder=proximo()},corpo)
 end
 if listaTipo=="inimigos" then
  ui("TextLabel",{Size=UDim2.new(1,-8,0,24),Text="Inimigos seguem o modelo da sala. Editar um inimigo não altera os Players.",TextColor3=COR.fraco,TextSize=11,TextWrapped=true,BackgroundTransparency=1,LayoutOrder=proximo()},corpo)
 end
end
render=function()
 if modo=="lista" then renderLista() else renderFicha() end
end
abrirFicha=function(esc,alv)
 local d=pedirDados("ficha",{escopo=esc,alvo=alv})
 if d.erro then aviso(d.erro,COR.ruim);return end
 ficha=d;escopo=esc;alvoId=(esc=="proprio") and p.UserId or alv;modo="ficha";editando=false
 board.Visible=true;aberto=true
 render();aviso("",COR.fraco)
end
abrirLista=function(tipo)
 if not souMestre then return end
 listaTipo=tipo or "players";modo="lista";editando=false
 board.Visible=true;aberto=true
 fetchLista();render()
end

fechar.Activated:Connect(function() board.Visible=false;aberto=false;aviso("",COR.fraco) end)
editar.Activated:Connect(function()
 if modo~="ficha" then return end
 editando=not editando
 render()
 if editando then aviso(escopo=="modelo" and "Editando o MODELO: tudo aqui aparece para todos os Players." or "Editando a ficha. Clique em Concluir edição para sair.",COR.dourado) end
end)

-- BOTOES: Fic (CLIMA_GUI chama _G) e Ini (rail da interface)
local ini=ui("TextButton",{Name="BotaoIni",AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-14,0,186),Size=UDim2.fromOffset(46,46),Text="Ini",TextColor3=COR.branco,TextSize=12,Font=Enum.Font.GothamBold,BackgroundColor3=COR.painel,BorderSizePixel=0,AutoButtonColor=false,ZIndex=10,Visible=false},gui)
canto(ini,8)
ui("UIStroke",{Color=COR.ciano,Thickness=1},ini)
local function layout()
 local cam=workspace.CurrentCamera;local vp=cam and cam.ViewportSize or Vector2.new(1280,720)
 local compact=vp.X<900 or vp.Y<620;local lado=compact and 38 or 54;local marg=compact and 10 or 14;local topo=compact and 12 or 18
 ini.Size=UDim2.fromOffset(lado,lado);ini.Position=UDim2.new(1,-marg,0,topo+4*(lado+10))
 souMestre=p:GetAttribute("NexoraPapel")=="Mestre"
 ini.Visible=souMestre
 if not souMestre and modo=="lista" then board.Visible=false;aberto=false end
end
layout()
if workspace.CurrentCamera then workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(layout) end
p:GetAttributeChangedSignal("NexoraPapel"):Connect(layout)
ini.Activated:Connect(function()
 if board.Visible and modo=="lista" and listaTipo=="inimigos" then board.Visible=false;aberto=false;return end
 abrirLista("inimigos")
end)

local function alternar(valor)
 local abrir
 if valor==nil then abrir=not aberto else abrir=valor==true end
 if not abrir then board.Visible=false;aberto=false;return end
 if _G.Nexora_FecharBoards then _G.Nexora_FecharBoards("ficha") end
 if souMestre then abrirLista("players") else abrirFicha("proprio",p.UserId) end
end
_G.Ordem_FichaAberta=function() return aberto end
_G.Ordem_FichaAbrir=function() alternar(nil) end
_G.Ordem_AlternarQuadro=function(valor) alternar(valor) end
_G.Ordem_FecharTudo=function() alternar(false) end
_G.Ordem_FichaLiberar=function() end
_G.Nexora_InimigosAbrir=function(valor)
 if not souMestre then return end
 if valor==false then board.Visible=false;aberto=false;return end
 abrirLista("inimigos")
end

UIS.InputBegan:Connect(function(input,processado)
 if not processado and input.KeyCode==Enum.KeyCode.Escape and board.Visible then board.Visible=false;aberto=false end
end)
avisoRE.OnClientEvent:Connect(function(d)
 if type(d)=="table" and d.tipo=="mudou" and aberto and modo=="ficha" and board.Visible then
  local res=pedirDados("ficha",{escopo=escopo,alvo=alvoId})
  if not res.erro then ficha=res.ficha or res; render() end
 end
end)
Players.PlayerRemoving:Connect(function(pl)
 if souMestre and aberto and modo=="lista" then task.delay(.3,function() if board.Visible and modo=="lista" then fetchLista();render() end end) end
 if souMestre and aberto and modo=="ficha" and alvoId==pl.UserId then abrirLista("players") end
end)
script.Destroying:Connect(function()
 if _G.Ordem_FichaAbrir==alternar then _G.Ordem_FichaAbrir=nil end
end)
print("[Nexora] FichaUniversal (embutida) V1.2.1 pronta")
 end
 return
end
--[[
TIPO: LocalScript
ONDE: StarterPlayer > StarterPlayerScripts
NOME: FichaGui
Ficha responsiva PC/mobile e lista de fichas do Mestre.
Substitua o conteudo inteiro; nao mantenha copias de versoes anteriores.
]]

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local mod=ReplicatedStorage:WaitForChild("FichaRegras",10)
if not mod or not mod:IsA("ModuleScript") then warn("[Nexora] Instale FichaRegras como ModuleScript em ReplicatedStorage.");return end
local okRegras,Regras=pcall(require,mod)
if not okRegras or type(Regras)~="table" or type(Regras.novosAtributos)~="function" then warn("[Nexora] FichaRegras invalido: "..tostring(Regras));return end

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local function log(txt)
	print("[OrdemP] FichaGui: " .. tostring(txt))
end

local COR = {
	fundo = Color3.fromRGB(9,8,16),
	painel = Color3.fromRGB(17,15,30),
	card = Color3.fromRGB(25,22,44),
	card2 = Color3.fromRGB(36,31,64),
	borda = Color3.fromRGB(66,54,112),
	ciano = Color3.fromRGB(178,120,255),
	roxo = Color3.fromRGB(245,190,95),
	branco = Color3.fromRGB(240,236,255),
	fraco = Color3.fromRGB(160,150,196),
	ruim = Color3.fromRGB(255,96,120),
	ok = Color3.fromRGB(80,225,170),
}

local CLASSES = { "Ocultista", "Combatente", "Especialista" }
local ELEMENTOS = { "Morte", "Sangue", "Conhecimento", "Energia" }
local CORES_ELEMENTO = {
	Morte = Color3.fromRGB(150, 150, 170),
	Sangue = Color3.fromRGB(220, 40, 70),
	Conhecimento = Color3.fromRGB(230, 200, 90),
	Energia = Color3.fromRGB(120, 60, 255),
}

local function criar(classe, props, pai)
	local o = Instance.new(classe)
	for k, v in pairs(props or {}) do
		o[k] = v
	end
	if pai then o.Parent = pai end
	return o
end

local function canto(raio, pai)
	return criar("UICorner", { CornerRadius = UDim.new(0, raio) }, pai)
end

--==============================================================
-- ESPERA OS REMOTES
--==============================================================
local remotes = ReplicatedStorage:WaitForChild("OrdemRemotes", 25)
if not remotes then
	log("PAROU: pasta OrdemRemotes nao existe (ligue o FichaServer)")
	return
end

local testePericia=remotes:WaitForChild("TestePericia",15)
local mudarFicha = remotes:WaitForChild("MudarFicha", 15)
local pedirFicha = remotes:WaitForChild("PedirFicha", 15)
local fichaAtualizada = remotes:WaitForChild("FichaAtualizada", 15)
local intencaoRemote = remotes:WaitForChild("Intencao", 15)
local avisoIntencao = remotes:WaitForChild("AvisoIntencao", 15)
-- Canais novos: se o servidor estiver desatualizado a ficha continua
-- funcionando; somente combate/turno avisam que precisam de atualizacao.
local function opcional(nome,classe)
 local r=remotes:FindFirstChild(nome)
 if r and r:IsA(classe) then return r end
 return nil
end

if not (mudarFicha and mudarFicha:IsA("RemoteEvent") and pedirFicha and pedirFicha:IsA("RemoteFunction") and fichaAtualizada and fichaAtualizada:IsA("RemoteEvent")) then
	log("PAROU: MudarFicha / PedirFicha nao existem (FichaServer desligado?)")
	return
end

log("remotes encontrados")

--==============================================================
-- ESTADO
--==============================================================
local ficha = {
	nome = "",
	origem = "",
	classe = "",
	nex = 1,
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
local aberto = false
local liberado = false
local souMestre = false
local alvoFicha = player.UserId
local mostrarLista = function() end
local listaVisivel = false
local vendoInimigo=false
local atualizarHistorico=function() end
local atualizarFoto=function() end
local abrirAbaInicial=function() end
local salvando = false
local carregou = false

--==============================================================
-- GUI
--==============================================================
local anterior=playerGui:FindFirstChild("NexoraFichaGui");if anterior then anterior:Destroy() end
local gui = criar("ScreenGui", {
	Name = "NexoraFichaGui",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 420,
})
gui.Parent = playerGui

local painel = criar("Frame", {
	Name = "Painel",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(1040, 480),
	BackgroundColor3 = COR.fundo,
	BackgroundTransparency = 0.03,
	BorderSizePixel = 0,
	Visible = false,
}, gui)
canto(12, painel)
local bordaPainel = criar("UIStroke", { Color = COR.ciano, Thickness = 1.5, Transparency = 0.3 }, painel)
local corPainelBase = COR.ciano
local corFundoBase = COR.fundo
criar("UIPadding", { PaddingTop = UDim.new(0, 12), PaddingLeft = UDim.new(0, 14),
	PaddingRight = UDim.new(0, 14), PaddingBottom = UDim.new(0, 12) }, painel)

local escala = criar("UIScale", { Scale = 1 }, painel)

-- celular = tela baixa ou estreita (nao depende de TouchEnabled,
-- que falha em varios aparelhos). No celular o board fica menor e
-- os 5 quadrados vao para a ESQUERDA do board.
local compacto = false
local aplicarLayout = function() end
-- Um unico arranjo para Player/inimigo e para PC/celular.
-- Medidas em coordenadas da interface, descontando o UIPadding do painel.
local function medidasFicha()
 local w=math.max(360,painel.Size.X.Offset-28)
 -- No PC, a animacao de abertura nao altera a altura logica das colunas.
 local h=compacto and math.max(220,painel.Size.Y.Offset-24) or 456
 local topo=compacto and 82 or 90
 local gap=compacto and 8 or 12
 local foto=0
 local hist=compacto and math.floor(w*.28) or 238
 local altura=h-topo-50
 local centro=w-hist-gap
 return {w=w,h=h,topo=topo,gap=gap,foto=foto,hist=hist,
  centro=centro,xCentro=0,xHist=w-hist,altura=altura}
end

task.spawn(function()
	local cam = workspace.CurrentCamera
	while cam == nil do
		task.wait(0.2)
		cam = workspace.CurrentCamera
	end
	local function ajustar()
		local vp = cam.ViewportSize
		local w, h = vp.X, vp.Y
		compacto = (h < 620) or (w < 900)
  if compacto then
   local sc=math.min(1,w/424)
   escala.Scale=sc
   painel.AnchorPoint=Vector2.new(0,0)
   painel.Position=UDim2.fromOffset(0,0)
   painel.Size=UDim2.fromOffset(w/sc,h/sc)
  else
   escala.Scale=math.min(1,(w-120)/1040,(h-40)/480)
   painel.AnchorPoint=Vector2.new(0.5,0.5)
   painel.Position=UDim2.fromScale(0.5,0.5)
   painel.Size=UDim2.fromOffset(1040,480)
  end
		aplicarLayout();atualizarHistorico();atualizarFoto()
	end
	ajustar()
	cam:GetPropertyChangedSignal("ViewportSize"):Connect(ajustar)
end)

-- cabecalho -----------------------------------------------------
criar("TextLabel", {
	Name = "Titulo",
	Size = UDim2.new(1, -30, 0, 22),
	BackgroundTransparency = 1,
	Text = "ORDEM PARANORMAL 1",
	TextColor3 = COR.ciano,
	TextSize = 15,
	Font = Enum.Font.GothamBold,
	TextXAlignment = Enum.TextXAlignment.Left,
}, painel)

local btnFechar = criar("TextButton", {
	Name = "X",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, 0, 0, -2),
	Size = UDim2.fromOffset(24, 24),
	BackgroundColor3 = COR.card,
	Text = "X",
	TextColor3 = COR.branco,
	TextSize = 13,
	Font = Enum.Font.GothamBold,
	AutoButtonColor = false,
	BorderSizePixel = 0,
}, painel)
canto(6, btnFechar)

local linha = criar("Frame", {
	Name = "Linha",
	Position = UDim2.fromOffset(0, 26),
	Size = UDim2.new(1, 0, 0, 1),
	BackgroundColor3 = COR.borda,
	BackgroundTransparency = 0.5,
	BorderSizePixel = 0,
}, painel)

-- corpo ---------------------------------------------------------
local corpo = criar("ScrollingFrame", {
 CanvasSize=UDim2.fromOffset(0,300),
 ScrollBarThickness=3,
	Name = "Corpo",
	Position = UDim2.fromOffset(0, compacto and 82 or 34),
	Size = UDim2.new(1, 0, 1, compacto and -118 or -70),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
}, painel)

local function rotulo(y, texto, x, largura)
	return criar("TextLabel", {
		Position = UDim2.fromOffset(x or 0, y),
		Size = UDim2.new(largura or 1, largura and 0 or 0, 0, 12),
		BackgroundTransparency = 1,
		Text = string.upper(texto),
		TextColor3 = COR.fraco,
		TextSize = 9,
		Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, corpo)
end

local function caixa(y, placeholder, x, largura)
	local t = criar("TextBox", {
		Position = UDim2.fromOffset(x or 0, y),
		Size = UDim2.new(largura or 1, 0, 0, 26),
		BackgroundColor3 = COR.painel,
		Text = "",
		PlaceholderText = placeholder or "",
		PlaceholderColor3 = COR.fraco,
		TextColor3 = COR.branco,
		TextSize = 11,
		Font = Enum.Font.Gotham,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		BorderSizePixel = 0,
	}, corpo)
	canto(6, t)
	criar("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, t)
	criar("UIStroke", { Color = COR.borda, Thickness = 1, Transparency = 0.25 }, t)
	return t
end

local function botao(pai, props)
	local b = criar("TextButton", props, pai)
	b.AutoButtonColor = false
	b.BorderSizePixel = 0
	b.BackgroundColor3 = props.BackgroundColor3 or COR.card
	b.TextColor3 = props.TextColor3 or COR.branco
	canto(6, b)
	criar("UIStroke", { Color = COR.borda, Thickness = 1, Transparency = 0.35 }, b)
	return b
end

-- Fotos retiradas da interface; dados antigos nao sao apagados.
atualizarFoto=function() end

-- NOME / ORIGEM
rotulo(0, "Nome")
local campoNome = caixa(14, "nome do personagem")

rotulo(46, "Origem")
local campoOrigem = caixa(60, "origem / ocupacao")

-- CLASSE
rotulo(92, "Classe")
-- uma linha com grade: os 3 botoes dividem a largura e SEMPRE sobram
-- 6 pixels de respiro entre eles (antes eram 126 fixos e encostavam)
local linhaClasse = criar("Frame", {
	Name = "LinhaClasse",
	Position = UDim2.fromOffset(0, 104),
	Size = UDim2.new(1, 0, 0, 26),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
}, corpo)
criar("UIGridLayout", {
	CellSize = UDim2.new(1 / 3, -6, 0, 26),
	CellPadding = UDim2.new(0, 6, 0, 0),
	FillDirection = Enum.FillDirection.Horizontal,
	SortOrder = Enum.SortOrder.LayoutOrder,
}, linhaClasse)

local botoesClasse = {}
for i, nome in ipairs(CLASSES) do
	botoesClasse[nome] = botao(linhaClasse, {
		Name = "Classe_" .. nome,
		LayoutOrder = i,
		Size = UDim2.new(1 / 3, -6, 0, 26),
		Text = nome,
		TextSize = 10,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Font = Enum.Font.GothamMedium,
	})
end

-- NEX / NIVEL
rotulo(138, "NEX (1-99)")
local btnNexMenos = botao(corpo, {
	Name = "NexMenos", Position = UDim2.fromOffset(0, 150), Size = UDim2.fromOffset(30, 26),
	Text = "-", TextSize = 16, Font = Enum.Font.GothamBold, BackgroundColor3 = COR.card2,
})
local lblNex = criar("TextLabel", {
	Name = "NexValor",
	Position = UDim2.fromOffset(32, 150),
	Size = UDim2.fromOffset(52, 26),
	BackgroundColor3 = COR.painel,
	Text = "1",
	TextColor3 = COR.ciano,
	TextSize = 13,
	Font = Enum.Font.GothamBold,
	BorderSizePixel = 0,
}, corpo)
canto(6, lblNex)
local btnNexMais = botao(corpo, {
	Name = "NexMais", Position = UDim2.fromOffset(86, 150), Size = UDim2.fromOffset(30, 26),
	Text = "+", TextSize = 16, Font = Enum.Font.GothamBold, BackgroundColor3 = COR.card2,
})

rotulo(138, "Nivel (1-20)", 137, 0.6)
local btnNivMenos = botao(corpo, {
	Name = "NivMenos", Position = UDim2.fromOffset(137, 150), Size = UDim2.fromOffset(30, 26),
	Text = "-", TextSize = 16, Font = Enum.Font.GothamBold, BackgroundColor3 = COR.card2,
})
local lblNivel = criar("TextLabel", {
	Name = "NivValor",
	Position = UDim2.fromOffset(169, 150),
	Size = UDim2.fromOffset(52, 26),
	BackgroundColor3 = COR.painel,
	Text = "1",
	TextColor3 = COR.ciano,
	TextSize = 13,
	Font = Enum.Font.GothamBold,
	BorderSizePixel = 0,
}, corpo)
canto(6, lblNivel)
local btnNivMais = botao(corpo, {
	Name = "NivMais", Position = UDim2.fromOffset(223, 150), Size = UDim2.fromOffset(30, 26),
	Text = "+", TextSize = 16, Font = Enum.Font.GothamBold, BackgroundColor3 = COR.card2,
})

-- ELEMENTO
rotulo(184, "Elemento")
local linhaElem = criar("Frame", {
	Name = "LinhaElemento",
	Position = UDim2.fromOffset(0, 196),
	Size = UDim2.new(1, 0, 0, 26),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
}, corpo)
criar("UIGridLayout", {
	CellSize = UDim2.new(0.25, -6, 0, 26),
	CellPadding = UDim2.new(0, 6, 0, 0),
	FillDirection = Enum.FillDirection.Horizontal,
	SortOrder = Enum.SortOrder.LayoutOrder,
}, linhaElem)

local botoesElemento = {}
for i, nome in ipairs(ELEMENTOS) do
	botoesElemento[nome] = botao(linhaElem, {
		Name = "Elem_" .. nome,
		LayoutOrder = i,
		Size = UDim2.new(0.25, -6, 0, 26),
		Text = nome,
		TextSize = 8,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Font = Enum.Font.GothamMedium,
	})
end

-- Efeito e independente da transformacao da ficha.
local btnEfeito=botao(corpo,{Name="EfeitoIntencao",Position=UDim2.fromOffset(0,230),Size=UDim2.new(1,0,0,24),Text="Efeito: ON",TextSize=11,Font=Enum.Font.GothamBold,BackgroundColor3=COR.card})
-- INTENCAO
local btnIntencao = botao(corpo, {
	Name = "Intencao",
	Position = UDim2.fromOffset(0, 260),
	Size = UDim2.new(1, 0, 0, 34),
	Text = "INTENCAO: DESLIGADA",
	TextSize = 11,
	Font = Enum.Font.GothamBold,
	BackgroundColor3 = COR.card,
})

local status = criar("TextLabel", {
	Name = "Status",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, 0),
	Size = UDim2.new(1, 0, 0, 12),
	BackgroundTransparency = 1,
	Text = "salva sozinho",
	TextColor3 = COR.fraco,
	TextSize = 9,
	Font = Enum.Font.Gotham,
}, painel)

-- aviso no topo da tela ------------------------------------------
local aviso = criar("Frame", {
	Name = "Aviso",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 14),
	Size = UDim2.fromOffset(320, 34),
	BackgroundColor3 = COR.fundo,
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 30,
}, gui)
canto(8, aviso)
local bordaAviso = criar("UIStroke", { Color = COR.roxo, Thickness = 1.5, Transparency = 1 }, aviso)
local textoAviso = criar("TextLabel", {
	Size = UDim2.new(1, -16, 1, 0),
	Position = UDim2.fromOffset(8, 0),
	BackgroundTransparency = 1,
	Text = "",
	TextColor3 = COR.branco,
	TextSize = 11,
	Font = Enum.Font.GothamMedium,
	TextWrapped = true,
}, aviso)

local function mostrarAviso(txt)
	textoAviso.Text = txt
	aviso.Visible = true
	TweenService:Create(aviso, TweenInfo.new(0.2), { BackgroundTransparency = 0.1 }):Play()
	TweenService:Create(bordaAviso, TweenInfo.new(0.2), { Transparency = 0.15 }):Play()
	task.delay(3.5, function()
		TweenService:Create(aviso, TweenInfo.new(0.4), { BackgroundTransparency = 1 }):Play()
		TweenService:Create(bordaAviso, TweenInfo.new(0.4), { Transparency = 1 }):Play()
		task.delay(0.45, function() aviso.Visible = false end)
	end)
end

--==============================================================
-- PINTURA
--==============================================================
local function pintarClasse()
	for nome, b in pairs(botoesClasse) do
		local ativo = (ficha.classe == nome)
		b.BackgroundColor3 = ativo and COR.ciano or COR.card
		b.TextColor3 = ativo and COR.fundo or COR.branco
	end
end

local function pintarElemento()
	for nome, b in pairs(botoesElemento) do
		local ativo = (ficha.elemento == nome)
		b.BackgroundColor3 = ativo and (CORES_ELEMENTO[nome] or COR.ciano) or COR.card
		b.TextColor3 = ativo and COR.branco or COR.fraco
	end
end

local function corDoElemento()
	return CORES_ELEMENTO[ficha.elemento] or COR.roxo
end


--==============================================================
-- EFEITOS DE TELA DA INTENCAO (so no seu cliente)
--  Morte ......... preto e branco
--  Sangue ........ vermelho, pulsando e a tela indo pra frente
--  Conhecimento .. dourado + letras/palavras/numeros aleatorios
--  Energia ....... roxo pulsando
--==============================================================
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

local guiEfeito = playerGui:FindFirstChild("NexoraIntencaoGui")
if guiEfeito then guiEfeito:Destroy() end
guiEfeito = criar("ScreenGui", {
	Name = "NexoraIntencaoGui",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	DisplayOrder = 300,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
guiEfeito.Parent = playerGui

local veu = criar("Frame", {
	Name = "Veu",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.fromRGB(0, 0, 0),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ZIndex = 1,
}, guiEfeito)

local cc = Lighting:FindFirstChild("NexoraIntencaoCor")
if cc then cc:Destroy() end
cc = criar("ColorCorrectionEffect", {
	Name = "NexoraIntencaoCor",
	Enabled = false,
}, Lighting)

local efeitoLigado = false
local efeitoElem = ""
local geracao = 0
local fovBase = nil
local textos = {}

local function limparTextos()
	for _, t in ipairs(textos) do
		if t and t.Parent then t:Destroy() end
	end
	textos = {}
end

local function pararEfeito()
	geracao = geracao + 1
	efeitoLigado = false
	efeitoElem = ""
	if cc then cc.Enabled = false end
	if veu then veu.BackgroundTransparency = 1 end
	limparTextos()
	local cam = workspace.CurrentCamera
	if cam and fovBase then cam.FieldOfView = fovBase end
	fovBase = nil
end

local function textoAleatorio()
	if math.random() < 0.45 then
		return tostring(math.random(1, 99))
	end
	local alfabeto = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
	local n = math.random(1, 3)
	local out = ""
	for _ = 1, n do
		local i = math.random(1, #alfabeto)
		out = out .. alfabeto:sub(i, i)
	end
	return out
end

local function loopConhecimento(ger)
	while efeitoLigado and efeitoElem == "Conhecimento" and geracao == ger do
		for _ = 1, math.random(3, 5) do
			local lbl = criar("TextLabel", {
				Name = "Ruido",
				Size = UDim2.fromOffset(90, 26),
				Position = UDim2.fromScale(math.random(-5, 95) / 100, math.random(-3, 96) / 100),
				BackgroundTransparency = 1,
				Text = textoAleatorio(),
				TextColor3 = Color3.fromRGB(255, 226, 140),
				TextTransparency = 0.1,
				TextSize = math.random(12, 26),
				Font = Enum.Font.Code,
				Rotation = math.random(-25, 25),
				ZIndex = 2,
			}, guiEfeito)
			table.insert(textos, lbl)
			TweenService:Create(lbl, TweenInfo.new(0.9), { TextTransparency = 1 }):Play()
			task.delay(1, function()
				if lbl and lbl.Parent then lbl:Destroy() end
			end)
			if #textos > 70 then
				local velho = table.remove(textos, 1)
				if velho and velho.Parent then velho:Destroy() end
			end
		end
		task.wait(1)
	end
end

local function iniciarEfeito(elem)
	pararEfeito()
	efeitoElem = elem
	efeitoLigado = true
	local ger = geracao

	local cam = workspace.CurrentCamera
	fovBase = cam and cam.FieldOfView or 70

	if cc then
		cc.Enabled = true
		cc.TintColor = Color3.fromRGB(255, 255, 255)
		cc.Saturation = 0
		cc.Contrast = 0
		cc.Brightness = 0
	end
	veu.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	veu.BackgroundTransparency = 1

	if elem == "Morte" then
		if cc then
			cc.Saturation = -1
			cc.Contrast = 0.18
			cc.Brightness = -0.03
		end
		veu.BackgroundTransparency = 1
	elseif elem == "Sangue" then
		if cc then
			cc.TintColor = Color3.fromRGB(255, 115, 115)
			cc.Saturation = 0.55
			cc.Contrast = 0.08
		end
		veu.BackgroundColor3 = Color3.fromRGB(150, 0, 12)
		veu.BackgroundTransparency = 0.82
	elseif elem == "Conhecimento" then
		if cc then
			cc.TintColor = Color3.fromRGB(255, 226, 150)
			cc.Saturation = 0.25
		end
		veu.BackgroundColor3 = Color3.fromRGB(120, 90, 20)
		veu.BackgroundTransparency = 0.9
		task.spawn(function() loopConhecimento(ger) end)
	elseif elem == "Energia" then
		if cc then
			cc.TintColor = Color3.fromRGB(148, 84, 255)
			cc.Saturation = 0.95
			cc.Contrast = 0.16
			cc.Brightness = 0.05
		end
		veu.BackgroundColor3 = Color3.fromRGB(92, 26, 198)
		veu.BackgroundTransparency = 0.68
	else
		pararEfeito()
	end
end

local function efeitoAtualizar()
 if souMestre then if efeitoLigado then pararEfeito() end; return end
	if ficha.intencao and ficha.efeito~=false and ficha.elemento ~= nil and ficha.elemento ~= "" then
		if efeitoLigado and efeitoElem == ficha.elemento then return end
		iniciarEfeito(ficha.elemento)
	else
		if efeitoLigado then pararEfeito() end
	end
end

RunService.Heartbeat:Connect(function()
	if not efeitoLigado then return end
	local t = os.clock()
	local cam = workspace.CurrentCamera
	if efeitoElem == "Sangue" then
		local pulso = 0.5 + 0.5 * math.sin(t * 2.4)
		veu.BackgroundTransparency = 0.86 - 0.10 * pulso
		if cam and fovBase then
			cam.FieldOfView = fovBase + 7 * math.sin(t * 2.4)
		end
	elseif efeitoElem == "Energia" then
		local pulso = 0.5 + 0.5 * math.sin(t * 2.8)
		veu.BackgroundTransparency = 0.74 - 0.16 * pulso
		if cc then
			cc.Brightness = 0.04 + 0.16 * pulso
			cc.Contrast = 0.10 + 0.12 * pulso
		end
		if cam and fovBase then
			cam.FieldOfView = fovBase + 4 * math.sin(t * 2.8)
		end
	elseif efeitoElem == "Conhecimento" then
		veu.BackgroundTransparency = 0.90
	elseif efeitoElem == "Morte" then
		veu.BackgroundTransparency = 1
	end
end)

-- intencao ligada -> a ficha inteira pega a cor do elemento
local pintarFichaExtra=function() end
local function pintarIntencao()
 btnEfeito.Text="Efeito: "..(ficha.efeito~=false and "ON" or "OFF")
	local cor = corDoElemento()
	local alvoBorda = ficha.intencao and cor or corPainelBase
	local alvoFundo = ficha.intencao and cor:Lerp(Color3.new(0, 0, 0), 0.86) or corFundoBase

	TweenService:Create(bordaPainel, TweenInfo.new(0.25), { Color = alvoBorda, Thickness = ficha.intencao and 2 or 1.5 }):Play()
	TweenService:Create(painel, TweenInfo.new(0.25), { BackgroundColor3 = alvoFundo }):Play()

	if ficha.intencao then
		btnIntencao.BackgroundColor3 = cor
		btnIntencao.TextColor3 = COR.branco
		btnIntencao.Text = "INTENCAO ATIVA - " .. (ficha.elemento ~= "" and string.upper(ficha.elemento) or "SEM ELEMENTO")
	else
		btnIntencao.BackgroundColor3 = COR.card
		btnIntencao.TextColor3 = COR.fraco
		btnIntencao.Text = "INTENCAO: DESLIGADA"
	end
	pintarElemento()
 pintarFichaExtra(cor,alvoFundo)
	pcall(efeitoAtualizar)
end

local function pintarTudo()
	if UIS:GetFocusedTextBox()~=campoNome then campoNome.Text = ficha.nome or "" end
	if UIS:GetFocusedTextBox()~=campoOrigem then campoOrigem.Text = ficha.origem or "" end
	lblNex.Text = tostring(ficha.nex or 1)
	lblNivel.Text = tostring(ficha.nivel or 1)
	pintarClasse()
	pintarElemento()
	pintarIntencao();atualizarFoto()
end

--==============================================================
-- SALVAR
--==============================================================
local function salvar(campo, valor)
 if ficha._carregando then status.Text="carregando ficha...";return end
	salvando = true
	status.Text = "salvando..."
	status.TextColor3 = COR.fraco

	local ok = pcall(function()
		mudarFicha:FireServer(campo, valor, alvoFicha)
	end)

	task.delay(0.4, function()
		salvando = false
		status.Text = ok and "enviado" or "falhou ao enviar"
		status.TextColor3 = ok and COR.ok or COR.ruim
	end)
end

local saveConfirmBusy=false
local btnSalvarNuvem=criar("TextButton",{Name="SalvarFichaNuvem",AnchorPoint=Vector2.new(1,1),Position=UDim2.new(1,0,1,-14),Size=UDim2.fromOffset(130,28),Text="Salvar ficha",BackgroundColor3=COR.card,TextColor3=COR.branco,TextSize=11,Font=Enum.Font.GothamMedium,BorderSizePixel=0,ZIndex=12},painel)
canto(6,btnSalvarNuvem)
btnSalvarNuvem.Activated:Connect(function()
 if saveConfirmBusy or ficha._carregando or (souMestre and listaVisivel) then return end
 saveConfirmBusy=true;btnSalvarNuvem.Text="Salvando..."
 local focused=UIS:GetFocusedTextBox()
 if focused then focused:ReleaseFocus() end
 local saveId=alvoFicha;local saveCampos={nome=campoNome.Text,origem=campoOrigem.Text}
 task.wait(.15)
 local ctl=remotes:FindFirstChild("ConfirmarSalvarFicha")
 local ok,result=pcall(function()
  if not ctl then error("Atualize FichaServer.") end
  return ctl:InvokeServer(saveId,saveCampos)
 end)
 status.Text=ok and type(result)=="table" and result.salvo and "salvo na nuvem" or (ok and type(result)=="table" and result.erro or "falha ao confirmar salvamento")
 status.TextColor3=ok and type(result)=="table" and result.salvo and COR.ok or COR.ruim
 saveConfirmBusy=false;btnSalvarNuvem.Text="Salvar ficha"
end)

--==============================================================
-- ABRIR / FECHAR (o coracao do problema)
--==============================================================
local function abrir(mostrar)
 if mostrar~=false and _G.Nexora_FecharBoards then _G.Nexora_FecharBoards("ficha") end
 local papel=player:GetAttribute("NexoraPapel");if papel then souMestre=papel=="Mestre" end
	aberto = (mostrar ~= false)
	painel.Visible = aberto

	if aberto then
  if not souMestre then
   local ok,d=pcall(function() return pedirFicha:InvokeServer(player.UserId) end)
   if ok and type(d)=="table" then ficha._carregando=d._carregando==true end
  end
  if souMestre and not vendoInimigo then mostrarLista() else abrirAbaInicial() end
		if not compacto then painel.Size = UDim2.fromOffset(1040, 46)
		TweenService:Create(painel, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Size = UDim2.fromOffset(1040, 480) }):Play() end
		pintarTudo()
		log("painel ABERTO")
	else
		if _G.Nexora_FecharAba then pcall(_G.Nexora_FecharAba) end
		corpo.Visible = true
		if not compacto then painel.Size = UDim2.fromOffset(1040, 480) end
		log("painel FECHADO")
	end
end

_G.Ordem_FichaAberta = function()
	return aberto
end

_G.Ordem_FichaAbrir = function()
	abrir(not aberto)
end

_G.Ordem_AlternarQuadro = function(valor)
	if valor == nil then
		abrir(not aberto)
	else
		abrir(valor == true)
	end
end

_G.Ordem_FecharTudo = function()
	abrir(false)
end

_G.Ordem_FichaLiberar = function(mestre)
	souMestre = (mestre == true)
	liberado = true
	log("liberada (papel: " .. (souMestre and "Mestre" or "Player") .. ")")
end

btnFechar.Activated:Connect(function()
	log("clique no X")
	abrir(false)
end)

UIS.InputBegan:Connect(function(input, processado)
	if input.KeyCode == Enum.KeyCode.Escape and aberto then
		abrir(false)
	end
end)

--==============================================================
-- CAMPOS
--==============================================================
local function mudarTexto(campo, caixa)
	local novo = tostring(caixa.Text or "")
	if #novo > 24 then
		novo = string.sub(novo, 1, 24)
		caixa.Text = novo
	end
	if ficha[campo] == novo then return end
	ficha[campo] = novo
	salvar(campo, novo)
	log(campo .. " = " .. novo)
end

campoNome.FocusLost:Connect(function() mudarTexto("nome", campoNome) end)
-- Nome tambem e enviado apos uma pausa na digitacao; a ultima letra nao
-- depende exclusivamente de sair do campo. Origem continua confirmada no foco.
local nomeEditSeq=0
campoNome:GetPropertyChangedSignal("Text"):Connect(function()
 if UIS:GetFocusedTextBox()~=campoNome then return end
 nomeEditSeq=nomeEditSeq+1
 local seq=nomeEditSeq;local id=alvoFicha
 task.delay(1,function()
  if seq==nomeEditSeq and id==alvoFicha and campoNome.Parent and UIS:GetFocusedTextBox()==campoNome then mudarTexto("nome",campoNome) end
 end)
end)

campoOrigem.FocusLost:Connect(function() mudarTexto("origem", campoOrigem) end)

for nome, b in pairs(botoesClasse) do
	b.Activated:Connect(function()
		ficha.classe = (ficha.classe == nome) and "" or nome
		pintarClasse()
		salvar("classe", ficha.classe)
		log("classe = " .. ficha.classe)
	end)
end

local function mudarNex(delta)
	local n = math.clamp((tonumber(ficha.nex) or 1) + delta, 1, 99)
	ficha.nex = n
	lblNex.Text = tostring(n)
	salvar("nex", n)
end

local function mudarNivel(delta)
	local n = math.clamp((tonumber(ficha.nivel) or 1) + delta, 1, 20)
	ficha.nivel = n
	lblNivel.Text = tostring(n)
	salvar("nivel", n)
end

btnNexMenos.Activated:Connect(function() mudarNex(-1) end)
btnNexMais.Activated:Connect(function() mudarNex(1) end)
btnNivMenos.Activated:Connect(function() mudarNivel(-1) end)
btnNivMais.Activated:Connect(function() mudarNivel(1) end)

for nome, b in pairs(botoesElemento) do
	b.Activated:Connect(function()
		ficha.elemento = (ficha.elemento == nome) and "" or nome
		pintarElemento()
		if ficha.intencao then pcall(efeitoAtualizar) end
		salvar("elemento", ficha.elemento)
		log("elemento = " .. ficha.elemento)
	end)
end

btnEfeito.Activated:Connect(function()
 if ficha._carregando then return end
 ficha.efeito=not ficha.efeito;salvar("efeito",ficha.efeito);pintarIntencao()
end)
btnIntencao.Activated:Connect(function()
 if ficha._carregando then status.Text="carregando ficha...";return end
 -- Nao troca localmente: o servidor devolve o perfil completo.
 pcall(function() intencaoRemote:FireServer(not ficha.intencao,alvoFicha) end)
end)

--==============================================================
-- TELA DE ELEMENTO (chamada pelo ClimaGui)
--==============================================================
local telaElemento = criar("Frame", {
	Name = "TelaElemento",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(340, 224),
	BackgroundColor3 = COR.fundo,
	BackgroundTransparency = 0.03,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 40,
}, gui)
canto(12, telaElemento)
criar("UIStroke", { Color = COR.ciano, Thickness = 1.5, Transparency = 0.3 }, telaElemento)
criar("UIPadding", { PaddingTop = UDim.new(0, 16), PaddingLeft = UDim.new(0, 16),
	PaddingRight = UDim.new(0, 16), PaddingBottom = UDim.new(0, 16) }, telaElemento)

criar("TextLabel", {
	Size = UDim2.new(1, 0, 0, 22),
	BackgroundTransparency = 1,
	Text = "ESCOLHA SEU ELEMENTO",
	TextColor3 = COR.ciano,
	TextSize = 13,
	Font = Enum.Font.GothamBold,
}, telaElemento)

local escolhaPendente = nil

local function fecharElemento()
	telaElemento.Visible = false
end

for i, nome in ipairs(ELEMENTOS) do
	local b = botao(telaElemento, {
		Name = "Esc_" .. nome,
		Position = UDim2.fromOffset(0, 34 + (i - 1) * 40),
		Size = UDim2.new(1, 0, 0, 32),
		Text = nome,
		TextSize = 12,
		Font = Enum.Font.GothamBold,
		BackgroundColor3 = COR.card,
		TextColor3 = CORES_ELEMENTO[nome] or COR.branco,
	})
	b.Activated:Connect(function()
		ficha.elemento = nome
		pintarElemento()
		salvar("elemento", nome)
		fecharElemento()
		log("elemento escolhido: " .. nome)
		local cb = escolhaPendente
		escolhaPendente = nil
		if cb then task.spawn(cb) end
	end)
end

_G.Ordem_PedirElemento = function(cb)
 if alvoFicha~=player.UserId or ficha._erroLeitura or player:GetAttribute("NexoraSistema")~="ordem_paranormal_1" or not player:GetAttribute("NexoraSalaPronta") then return end
 if not carregou then
		task.spawn(function()
			for _ = 1, 16 do
				if carregou then break end
				task.wait(0.25)
			end
			if carregou then _G.Ordem_PedirElemento(cb) else mostrarAviso("Ficha ainda nao carregou. Tente abrir Fic novamente.") end
		end)
		return
	end
	-- se ja tem elemento salvo, nao pergunta de novo
	if ficha.elemento and ficha.elemento ~= "" then
		log("elemento ja salvo: " .. ficha.elemento)
		if cb then task.spawn(cb) end
		return
	end
	escolhaPendente = cb
	telaElemento.Visible = true
	log("perguntando o elemento")
end

--==============================================================
-- SERVIDOR
--==============================================================
local function aplicar(d)
	if type(d) ~= "table" then return end
	carregou = d._carregando~=true
 ficha._carregando=d._carregando==true;ficha._erroLeitura=d._erroLeitura==true
 status.Text=ficha._carregando and "carregando ficha..." or (ficha._erroLeitura and "falha na leitura: salvamento bloqueado" or (d._salvamento=="semDataStore" and "sem DataStore: dados so na sessao" or d._salvamento=="erro" and "nao salvo: confira API Services" or d._salvamento=="salvo" and "salvo na nuvem" or "sincronizado (servidor)"))
	ficha.nome = tostring(d.nome or "")
	ficha.origem = tostring(d.origem or "")
	ficha.classe = tostring(d.classe or "")
	ficha.elemento = tostring(d.elemento or "")
	ficha.nex = tonumber(d.nex) or 1
	ficha.nivel = tonumber(d.nivel) or 1
	local mudouPerfil=ficha.intencao~=(d.intencao==true) or ficha._alvo~=alvoFicha
 ficha._alvo=alvoFicha
 ficha.intencao = (d.intencao == true)
 ficha.efeito=d.efeito~=false
 ficha.barras=Regras.sanearBarras(d.barras);ficha.habilidades=Regras.sanearHabilidades(d.habilidades)
 if mudouPerfil and _G.Nexora_ResetEditores then _G.Nexora_ResetEditores() end
	ficha.pericias=Regras.sanearPericias(d.pericias)
 ficha.atributos=Regras.sanearAtributos(d.atributos)
 ficha.treinamento=Regras.sanearTreinamento(d.treinamento,ficha.pericias)
 ficha.defesa=Regras.sanearTripla(d.defesa);ficha.esquiva=Regras.sanearTripla(d.esquiva)
 ficha.resistencias=tostring(d.resistencias or "");ficha.deslocamento=tostring(d.deslocamento or "")
 ficha.rolagens=Regras.sanearHistorico(d.rolagens)
 atualizarHistorico()
	if type(d.itens) == "table" then ficha.itens = d.itens end
	if type(d.rituais) == "table" then ficha.rituais = type(Regras.sanearRituais)=="function" and Regras.sanearRituais(d.rituais) or d.rituais end
	ficha.foto=Regras.foto(d.foto);ficha.combate=Regras.sanearCombate(d.combate);atualizarFoto()
 ficha.atk = tonumber(d.atk) or 0
	ficha.dano = tostring(d.dano or "")
	ficha.inic = tonumber(d.inic) or 0
	pintarTudo()
	if _G.Nexora_AbasAtualizar then pcall(_G.Nexora_AbasAtualizar) end
end

if fichaAtualizada then
	fichaAtualizada.OnClientEvent:Connect(function(d,id)
  if id and id~=alvoFicha then return end
  if not d and souMestre then
   if vendoInimigo then vendoInimigo=false;abrir(false);if _G.Nexora_InimigosAbrir then _G.Nexora_InimigosAbrir(true) end
   else mostrarLista() end
   return
  end
		aplicar(d)
  if id==player.UserId and carregou and not ficha._erroLeitura and (not ficha.elemento or ficha.elemento=="") then _G.Ordem_PedirElemento(function() end) end
		log("ficha atualizada pelo servidor")
	end)
end

if avisoIntencao then
	avisoIntencao.OnClientEvent:Connect(function(nome, elemento, ativo)
		local quem = tostring(nome or "")
		if quem == "" or quem == "nil" then quem = "Usuario" end
		local elem = tostring(elemento or "")
		if elem == "" or elem == "nil" then elem = "SEM ELEMENTO" end
		if ativo then
			mostrarAviso(quem .. " ativou sua intenção de " .. elem)
		else
			mostrarAviso(quem .. " desativou sua intenção")
		end
	end)
end


--==============================================================
-- ICONES EM QUADRADO AO LADO DIREITO DO BOARD
--   1) Pericias (lista)      2) Mochila (inventario)
--   3) Pentagrama (rituais)  4) Combate (ataque e dano)
--   5) Turno de combate
--==============================================================
local abaExtra = criar("Frame", {
	Name = "AbaExtra",
	Position = UDim2.fromOffset(0, compacto and 82 or 34),
	Size = UDim2.new(1, 0, 1, compacto and -118 or -70),
	BackgroundColor3 = COR.fundo,
	BackgroundTransparency = 0, -- 100% opaca: nada do corpo aparece por baixo
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 20,
}, painel)
canto(10, abaExtra)
criar("UIStroke", { Color = COR.ciano, Thickness = 1, Transparency = 0.55 }, abaExtra)

-- bloqueador: um botao invisivel do tamanho da aba. Frame nao consome
-- toque; este TextButton consome. Fica atras do conteudo (ZIndex 19),
-- entao nenhum clique atravessa para a ficha que esta embaixo.
local bloqueio = criar("TextButton", {
	Name = "Bloqueio",
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	Text = "",
	AutoButtonColor = false,
	ZIndex = 19,
}, abaExtra)
bloqueio.Activated:Connect(function() end)

local abaTitulo = criar("TextLabel", {
	Name = "TituloAba",
	Position = UDim2.fromOffset(10, 4),
	Size = UDim2.new(1, -70, 0, 18),
	TextTruncate = Enum.TextTruncate.AtEnd,
	BackgroundTransparency = 1,
	Text = "",
	TextColor3 = COR.ciano,
	TextSize = 11,
	Font = Enum.Font.GothamBold,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 21,
}, abaExtra)

local btnVoltarAba = botao(abaExtra, {
	Name = "VoltarAba",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -4, 0, 3),
	Size = UDim2.fromOffset(50, 20),
	Text = "VOLTAR",
	TextSize = 8,
	Font = Enum.Font.GothamBold,
	BackgroundColor3 = COR.card2,
})
btnVoltarAba.ZIndex = 21

local abaConteudo = criar("ScrollingFrame", {
 CanvasSize=UDim2.fromOffset(0,220),ScrollBarThickness=3,
	Name = "ConteudoAba",
	Position = UDim2.fromOffset(8, 26),
	Size = UDim2.new(1, -16, 1, -32),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ZIndex = 21,
}, abaExtra)

local abaAberta = nil

-- mostra a aba e ESCONDE o corpo da ficha (o "fantasma" era o corpo
-- continuando visivel e clicavel atras da aba)
local function mostrarAba(vis)
 if listaVisivel and vis then return end
	abaExtra.Visible = vis
	corpo.Visible = not vis
	bloqueio.Visible = vis
 if souMestre and listaVisivel then corpo.Visible=false end
	if not vis then
		abaAberta = nil
	end
end

local function limparAba()
	for _, c in ipairs(abaConteudo:GetChildren()) do
		c:Destroy()
	end
end

local function salvarTabela(campo, valor)
 if ficha._carregando then status.Text="carregando ficha...";return end
	if _G.Ordem_SalvarExtra then
		_G.Ordem_SalvarExtra(campo, valor)
	else
		pcall(function() mudarFicha:FireServer(campo, valor, alvoFicha) end)
	end
end

_G.Ordem_SalvarExtra = function(campo, valor)
 if ficha._carregando then status.Text="carregando ficha...";return end
	status.Text = "salvando..."
	pcall(function() mudarFicha:FireServer(campo, valor, alvoFicha) end)
	task.delay(0.4, function()
		status.Text = "enviado"
		status.TextColor3 = COR.ok
	end)
end

-- dados ---------------------------------------------------------
local function rolarDado(lados)
	return math.random(1, math.max(2, lados or 20))
end

local function rolarFormula(txt)
	txt = string.lower(tostring(txt or ""))
	txt = string.gsub(txt, "%s", "")
	local total, achou = 0, false
	for sinal, qtd, lados in string.gmatch(txt, "([%+%-]?)(%d*)d(%d+)") do
		local q = tonumber(qtd)
		if not q or q < 1 then q = 1 end
		if q > 50 then q = 50 end
		local l = tonumber(lados) or 6
		if l < 2 then l = 2 end
		if l > 1000 then l = 1000 end
		local soma = 0
		for _ = 1, q do soma = soma + math.random(1, l) end
		if sinal == "-" then total = total - soma else total = total + soma end
		achou = true
	end
	local mod = string.match(txt, "[%+%-]%d+$")
	if mod then total = total + tonumber(mod) end
	if not achou then total = total + (tonumber(txt) or 0) end
	return total
end

-- Recursos: delta atomico no servidor; edicao A/B em um unico salvamento.
local barrasEditando=false
local barrasOriginais=nil
local construirBarras
local function recursoBtn(parent,name,text,pos,size,fn)
 local b=botao(parent,{Name=name,Text=text,Position=pos,Size=size,TextSize=11,Font=Enum.Font.GothamBold,BackgroundColor3=COR.card2})
 b.ZIndex=24;b.Activated:Connect(fn);return b
end
construirBarras=function()
 ficha.barras=Regras.sanearBarras(ficha.barras)
 local y=0
 recursoBtn(abaConteudo,"EditarBarras",barrasEditando and "Cancelar" or "Editar",UDim2.new(1,-92,0,y),UDim2.fromOffset(88,28),function()
  if barrasEditando then
   if barrasOriginais then ficha.barras=Regras.copiar(barrasOriginais) end
   barrasOriginais=nil
  else barrasOriginais=Regras.copiar(ficha.barras) end
  barrasEditando=not barrasEditando
  limparAba();local h=construirBarras();abaConteudo.CanvasSize=UDim2.fromOffset(0,h)
  if not barrasEditando and _G.Nexora_AbasAtualizar then _G.Nexora_AbasAtualizar() end
 end)
 y=34
 if barrasEditando then
  local copia=Regras.copiar(ficha.barras)
  local campos={}
  local function row(b,i)
   local yy=y+(i-1)*90
   local function field(name,text,x,w,fy)
    local t=criar("TextBox",{Name=name,Position=UDim2.new(x,2,0,fy),Size=UDim2.new(w,-6,0,28),Text=tostring(text),ClearTextOnFocus=false,TextColor3=COR.branco,TextSize=12,BackgroundColor3=COR.painel,BorderSizePixel=0,ZIndex=24},abaConteudo);canto(5,t);return t
   end
   local nome=field("BarraNome_"..b.id,b.nome,0,(b.id=="vida" or b.id=="determinacao") and 1 or .72,yy)
   if b.id~="vida" and b.id~="determinacao" then
    local remover=recursoBtn(abaConteudo,"ApagarBarra_"..b.id,"Apagar",UDim2.new(.72,2,0,yy),UDim2.new(.28,-6,0,28),function()
     for j,v in ipairs(campos) do copia[j].nome=v.nome.Text;copia[j].atual=tonumber(v.atual.Text) or 0;copia[j].maximo=tonumber(v.maximo.Text) or 0 end
     table.remove(copia,i);ficha.barras=Regras.sanearBarras(copia)
     limparAba();local h=construirBarras();abaConteudo.CanvasSize=UDim2.fromOffset(0,h)
    end)
    remover.TextColor3=COR.ruim
   end
   criar("TextLabel",{Position=UDim2.fromOffset(2,yy+30),Size=UDim2.new(1,0,0,16),Text="A: atual                       B: máximo",TextSize=10,TextColor3=COR.ciano,BackgroundTransparency=1,ZIndex=24},abaConteudo)
   local atual=field("BarraAtual_"..b.id,b.atual,0,.5,yy+48)
   local maximo=field("BarraMaximo_"..b.id,b.maximo,.5,.5,yy+48)
   campos[i]={nome=nome,atual=atual,maximo=maximo}
  end
  for i,b in ipairs(copia) do row(b,i) end
  y=y+#copia*90
  recursoBtn(abaConteudo,"SalvarBarras","Salvar",UDim2.new(0,0,0,y),UDim2.new(.5,-4,0,30),function()
   for i,v in ipairs(campos) do
    copia[i].nome=v.nome.Text
    copia[i].maximo=Regras.inteiro(v.maximo.Text,0,1000000,copia[i].maximo)
    copia[i].atual=Regras.inteiro(v.atual.Text,0,copia[i].maximo,copia[i].atual)
   end
   barrasEditando=false;barrasOriginais=nil;ficha.barras=Regras.sanearBarras(copia)
   salvarTabela("barras",ficha.barras)
   if _G.Nexora_AbasAtualizar then _G.Nexora_AbasAtualizar() end
  end)
  recursoBtn(abaConteudo,"AdicionarBarra","+ Barra",UDim2.new(.5,4,0,y),UDim2.new(.5,-4,0,30),function()
   if #copia>=12 then mostrarAviso("Limite de 12 barras.");return end
   -- Conserva os campos digitados enquanto acrescenta outra linha.
   for i,v in ipairs(campos) do copia[i].nome=v.nome.Text;copia[i].atual=tonumber(v.atual.Text) or 0;copia[i].maximo=tonumber(v.maximo.Text) or 0 end
   local id="barra_"..tostring(os.clock()).."_"..tostring(#copia+1)
   table.insert(copia,{id=id,nome="Nova barra",atual=0,maximo=0})
   ficha.barras=copia
   limparAba();construirBarras()
   abaConteudo.CanvasSize=UDim2.fromOffset(0,80+#copia*90)
  end)
  return y+40,true
 end
 for i,b in ipairs(ficha.barras) do
  local id=b.id
  criar("TextLabel",{Name="NomeBarra_"..id,Position=UDim2.fromOffset(2,y),Size=UDim2.new(1,-4,0,20),Text=b.nome,TextSize=12,TextWrapped=true,Font=Enum.Font.GothamBold,TextColor3=COR.ciano,TextXAlignment=Enum.TextXAlignment.Left,BackgroundTransparency=1,ZIndex=23},abaConteudo)
  local line=criar("Frame",{Name="LinhaBarra_"..id,Position=UDim2.fromOffset(0,y+24),Size=UDim2.new(1,0,0,32),BackgroundTransparency=1,ZIndex=23},abaConteudo)
  local track=criar("Frame",{Name="Barra_"..id,Position=UDim2.fromOffset(64,0),Size=UDim2.new(1,-128,0,32),BackgroundColor3=COR.painel,BorderSizePixel=0,ClipsDescendants=true,ZIndex=23},line);canto(6,track)
  local cor=(i==1 and Color3.fromRGB(210,45,65) or (i==2 and Color3.fromRGB(92,70,215) or COR.ciano))
  local fill=criar("Frame",{Name="Preenchimento_"..id,Size=UDim2.new(b.maximo>0 and b.atual/b.maximo or 0,0,1,0),BackgroundColor3=cor,BorderSizePixel=0,ZIndex=24},track);canto(6,fill)
  criar("TextLabel",{Name="Calculo_"..id,Size=UDim2.new(1,0,1,0),Text=tostring(b.atual).."/"..tostring(b.maximo),TextColor3=COR.branco,TextSize=13,Font=Enum.Font.GothamBold,BackgroundTransparency=1,ZIndex=25},track)
  for _,v in ipairs({{-5,0},{-1,32},{1,-64},{5,-32}}) do
   local delta=v[1]
   recursoBtn(line,"Delta_"..id.."_"..delta,(delta>0 and "+" or "")..delta,UDim2.new(delta>0 and 1 or 0,v[2],0,0),UDim2.fromOffset(30,32),function()
    local ctl=opcional("CombateControl","RemoteFunction")
    if not ctl or ficha._carregando then return end
    local ok,d=pcall(function() return ctl:InvokeServer("barraDelta",{id=id,delta=delta},alvoFicha) end)
    if not ok then mostrarAviso("Falha ao alterar barra.") elseif d and d.erro then mostrarAviso(d.erro) end
   end)
  end
  y=y+64
 end
 return y+12,false
end
-- ATRIBUTOS (primeira aba)
local function construirAtributos()
 abaTitulo.Text="ATRIBUTOS"
 local altura,editando=construirBarras()
 abaConteudo.CanvasSize=UDim2.fromOffset(0,altura+(editando and 0 or 470))
 if editando then return end
 local atributosArea=criar("Frame",{Name="AtributosArea",Position=UDim2.fromOffset(0,altura),Size=UDim2.new(1,0,0,470),BackgroundTransparency=1,ZIndex=22},abaConteudo)
 for i,nome in ipairs(Regras.atributos) do
  local y=(i-1)*48
  criar("TextLabel",{Position=UDim2.fromOffset(0,y),Size=UDim2.new(1,-68,0,36),Text=nome,TextWrapped=true,TextSize=15,TextColor3=COR.branco,Font=Enum.Font.GothamBold,BackgroundTransparency=1,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=22},atributosArea)
  local field=criar("TextBox",{Name="Atributo_"..nome,Position=UDim2.new(1,-62,0,y),Size=UDim2.fromOffset(56,36),Text=tostring(ficha.atributos[nome] or 1),ClearTextOnFocus=false,TextColor3=COR.ciano,TextSize=19,Font=Enum.Font.GothamBold,BackgroundColor3=COR.painel,BorderSizePixel=0,ZIndex=22},atributosArea);canto(7,field)
  field.FocusLost:Connect(function()
   local n=Regras.inteiro(field.Text,1,100,ficha.atributos[nome] or 1)
   ficha.atributos[nome]=n;field.Text=tostring(n);salvarTabela("atributos",ficha.atributos)
  end)
 end
 local function tripla(nome,campo,y)
  criar("TextLabel",{Position=UDim2.fromOffset(0,y),Size=UDim2.new(1,0,0,18),Text=nome,TextSize=13,Font=Enum.Font.GothamBold,TextColor3=COR.branco,BackgroundTransparency=1,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=22},atributosArea)
  local soma=criar("TextLabel",{Name="Total_"..campo,Position=UDim2.new(1,-54,0,y+22),Size=UDim2.fromOffset(48,30),Text="",TextSize=16,TextColor3=COR.ciano,Font=Enum.Font.GothamBold,BackgroundTransparency=1,ZIndex=22},atributosArea)
  local function total() soma.Text="= "..tostring(ficha[campo][1]+ficha[campo][2]+ficha[campo][3]) end
  for i=1,3 do
   local t=criar("TextBox",{Name=campo..i,Position=UDim2.new((i-1)/3,0,0,y+22),Size=UDim2.new(1/3,-20,0,30),Text=tostring(ficha[campo][i]),TextColor3=COR.branco,TextSize=14,ClearTextOnFocus=false,BackgroundColor3=COR.painel,BorderSizePixel=0,ZIndex=22},atributosArea)
   -- Reserve fixed right column for the sum; three equal inputs in remaining width.
   t.Position=UDim2.new((i-1)/3,-((i-1)*60/3),0,y+22)
   t.Size=UDim2.new(1/3,-24,0,30);canto(5,t)
   t.FocusLost:Connect(function() ficha[campo][i]=Regras.inteiro(t.Text,-9999,9999,ficha[campo][i]);t.Text=tostring(ficha[campo][i]);total();salvarTabela(campo,ficha[campo]) end)
  end
  total()
 end
 tripla("Defesa","defesa",244)
 tripla("Esquiva","esquiva",310)
 for i,item in ipairs({{"resistencias","Resistências"},{"deslocamento","Deslocamento"}}) do
  local x=(i-1)*.5
  criar("TextLabel",{Position=UDim2.new(x,0,0,378),Size=UDim2.new(.5,-6,0,18),Text=item[2],TextWrapped=true,TextSize=11,Font=Enum.Font.GothamBold,TextColor3=COR.branco,BackgroundTransparency=1,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=22},atributosArea)
  local t=criar("TextBox",{Name=item[1],Position=UDim2.new(x,0,0,400),Size=UDim2.new(.5,-6,0,56),Text=ficha[item[1]],TextWrapped=true,ClearTextOnFocus=false,TextColor3=COR.branco,TextSize=12,Font=Enum.Font.Gotham,BackgroundColor3=COR.painel,BorderSizePixel=0,ZIndex=22},atributosArea);canto(6,t)
  t.FocusLost:Connect(function() ficha[item[1]]=t.Text:sub(1,item[1]=="resistencias" and 300 or 80);salvarTabela(item[1],ficha[item[1]]) end)
 end
end

local function construirPericias()
 abaTitulo.Text="PERÍCIAS"
 abaConteudo.CanvasSize=UDim2.fromOffset(0,1370)
 local y=0
 local alturaLinha=medidasFicha().centro<300 and 64 or 40
 for _,g in ipairs(Regras.grupos) do
  criar("TextLabel",{Position=UDim2.fromOffset(0,y),Size=UDim2.new(1,0,0,24),Text=g.atributo.." ("..#g.pericias..")",TextSize=13,Font=Enum.Font.GothamBold,TextColor3=COR.ciano,BackgroundTransparency=1,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=22},abaConteudo);y=y+28
  for _,item in ipairs(g.pericias) do
   local nome=item[1];local restrita=item[2]==true
   local row=criar("Frame",{Name="Pericia_"..nome,Position=UDim2.fromOffset(0,y),Size=UDim2.new(1,-5,0,alturaLinha),BackgroundColor3=COR.painel,BorderSizePixel=0,ZIndex=22},abaConteudo);canto(5,row)
   local click=botao(row,{Name="Rolar",Position=UDim2.fromOffset(3,2),Size=UDim2.new(1,-96,1,-4),Text=nome.." ("..Regras.siglas[g.atributo]..")"..(restrita and "\n(somente treinada)" or ""),TextSize=11,TextWrapped=true,Font=Enum.Font.GothamMedium,BackgroundColor3=COR.painel});click.ZIndex=23
   local bonus=criar("TextBox",{Name="Bonus",Position=UDim2.new(1,-90,0,3),Size=UDim2.fromOffset(36,34),Text=tostring(ficha.pericias[nome] or 0),TextColor3=COR.ciano,TextSize=13,ClearTextOnFocus=false,BackgroundColor3=COR.card2,BorderSizePixel=0,ZIndex=23},row);canto(5,bonus)
   local treinada=botao(row,{Name="Treinada",Position=UDim2.new(1,-50,0,3),Size=UDim2.fromOffset(46,34),Text=ficha.treinamento[nome] and "T ✓" or "T —",TextSize=11,Font=Enum.Font.GothamBold,TextColor3=ficha.treinamento[nome] and COR.ok or COR.fraco});treinada.ZIndex=23
   bonus.FocusLost:Connect(function() local n=Regras.inteiro(bonus.Text,0,99,ficha.pericias[nome] or 0);ficha.pericias[nome]=n;bonus.Text=tostring(n);salvarTabela("pericias",ficha.pericias) end)
   treinada.Activated:Connect(function() ficha.treinamento[nome]=not ficha.treinamento[nome];treinada.Text=ficha.treinamento[nome] and "T ✓" or "T —";treinada.TextColor3=ficha.treinamento[nome] and COR.ok or COR.fraco;salvarTabela("treinamento",ficha.treinamento) end)
   local busy=false
   click.Activated:Connect(function()
    testePericia=opcional("TestePericia","RemoteFunction")
    if not testePericia then mostrarAviso("TestePericia indisponivel: atualize FichaServer.");return end
    if busy or not alvoFicha then return end
    busy=true
    local id=alvoFicha
    task.spawn(function()
     local ok,d=pcall(function() return testePericia:InvokeServer(nome,id) end)
     busy=false
     if alvoFicha~=id then return end
     if not ok or type(d)~="table" then mostrarAviso("Não foi possível rolar o teste.");return end
     if d.erro then mostrarAviso(d.erro);return end
     ficha.rolagens=Regras.sanearHistorico(d.rolagens);atualizarHistorico()
     local r=d.resultado
     mostrarAviso(nome..": "..r.maior.." + "..r.bonus.." = "..r.total)
    end)
   end)
   y=y+alturaLinha+4
  end
  y=y+8
 end
 abaConteudo.CanvasSize=UDim2.fromOffset(0,y)
end

-- 2) INVENTARIO -------------------------------------------------
local function construirInventario()
	abaTitulo.Text = "INVENTARIO"

	local campo = criar("TextBox", {
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.new(1, -76, 0, 24),
		BackgroundColor3 = COR.painel,
		Text = "",
		PlaceholderText = "nome do item",
		PlaceholderColor3 = COR.fraco,
		TextColor3 = COR.branco,
		TextSize = 10,
		Font = Enum.Font.Gotham,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		BorderSizePixel = 0,
		ZIndex = 22,
	}, abaConteudo)
	canto(6, campo)
	criar("UIPadding", { PaddingLeft = UDim.new(0, 7) }, campo)

	local btn = botao(abaConteudo, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 0),
		Size = UDim2.fromOffset(70, 24),
		Text = "ADICIONAR",
		TextSize = 9,
		Font = Enum.Font.GothamBold,
		BackgroundColor3 = COR.ciano,
		TextColor3 = COR.fundo,
	})
	btn.ZIndex = 22

	local scroll = criar("ScrollingFrame", {
		Position = UDim2.fromOffset(0, 30),
		Size = UDim2.new(1, 0, 1, -30),
		CanvasSize = UDim2.new(0, 0, 0, #ficha.itens * 26),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = COR.ciano,
		ZIndex = 22,
	}, abaConteudo)

	local function redesenhar()
		for _, c in ipairs(scroll:GetChildren()) do
			if c:IsA("Frame") then c:Destroy() end
		end
		scroll.CanvasSize = UDim2.new(0, 0, 0, #ficha.itens * 26)
		for i, it in ipairs(ficha.itens) do
			local y = (i - 1) * 26
			local row = criar("Frame", {
				Position = UDim2.fromOffset(0, y),
				Size = UDim2.new(1, -6, 0, 23),
				BackgroundColor3 = COR.painel,
				BackgroundTransparency = 0.25,
				BorderSizePixel = 0,
				ZIndex = 22,
			}, scroll)
			canto(5, row)
			criar("TextLabel", {
				Position = UDim2.fromOffset(7, 0),
				Size = UDim2.new(1, -130, 1, 0),
				BackgroundTransparency = 1,
				Text = tostring(it.q or 1) .. "x  " .. tostring(it.n or "?"),
				TextColor3 = COR.branco,
				TextSize = 10,
				Font = Enum.Font.Gotham,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
				ZIndex = 23,
			}, row)

			local function mudar(delta)
				it.q = math.clamp((tonumber(it.q) or 1) + delta, 0, 999)
				if it.q <= 0 then
					table.remove(ficha.itens, i)
				end
				salvarTabela("itens", ficha.itens)
				redesenhar()
			end

			local men = botao(row, {
				AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -58, 0, 2),
				Size = UDim2.fromOffset(20, 19), Text = "-", TextSize = 13,
				Font = Enum.Font.GothamBold, BackgroundColor3 = COR.card2,
			})
			men.ZIndex = 23
			local mai = botao(row, {
				AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -34, 0, 2),
				Size = UDim2.fromOffset(20, 19), Text = "+", TextSize = 13,
				Font = Enum.Font.GothamBold, BackgroundColor3 = COR.card2,
			})
			mai.ZIndex = 23
			local apagar = botao(row, {
				AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 2),
				Size = UDim2.fromOffset(22, 19), Text = "x", TextSize = 11,
				Font = Enum.Font.GothamBold, BackgroundColor3 = COR.ruim, TextColor3 = COR.branco,
			})
			apagar.ZIndex = 23

			men.Activated:Connect(function() mudar(-1) end)
			mai.Activated:Connect(function() mudar(1) end)
			apagar.Activated:Connect(function()
				table.remove(ficha.itens, i)
				salvarTabela("itens", ficha.itens)
				redesenhar()
			end)
		end
	end

	btn.Activated:Connect(function()
		local nome = string.gsub(tostring(campo.Text or ""), "^%s*(.-)%s*$", "%1")
		if nome == "" then return end
		if #ficha.itens >= 40 then return end
		table.insert(ficha.itens, { n = string.sub(nome, 1, 24), q = 1 })
		campo.Text = ""
		salvarTabela("itens", ficha.itens)
		redesenhar()
	end)

	redesenhar()
end

-- 3) RITUAIS ----------------------------------------------------
-- Ficha propria de ritual: NAO rola ataque, apenas dano.
-- Cabecalho em neon; somente o que o jogador digita nao e neon.
-- Campos em fileira de 3. Dano normal ao lado do nome; ao expandir,
-- antes da biografia ficam Dano Discente e Dano Verdadeiro com rolagem.
-- helpers de UI (usados por Rituais e Combate)
local function uiLabel(parent,text,y,h)
 return criar("TextLabel",{Position=UDim2.fromOffset(4,y),Size=UDim2.new(1,-8,0,h or 22),Text=text,TextColor3=COR.branco,TextSize=12,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,Font=Enum.Font.Gotham,BackgroundTransparency=1,ZIndex=23},parent)
end
local function uiButton(parent,text,x,y,w,fn)
 local b=botao(parent,{Position=UDim2.new(x,0,0,y),Size=UDim2.new(w,-4,0,30),Text=text,TextSize=11,TextWrapped=true,Font=Enum.Font.GothamBold});b.ZIndex=24
 b.Activated:Connect(fn);return b
end
local function uiField(parent,name,label,y,text,h)
 uiLabel(parent,label,y,20)
 local t=criar("TextBox",{Name=name,Position=UDim2.fromOffset(4,y+22),Size=UDim2.new(1,-8,0,h or 30),Text=tostring(text or ""),TextColor3=COR.branco,TextSize=12,TextWrapped=true,ClearTextOnFocus=false,BackgroundColor3=COR.painel,BorderSizePixel=0,Font=Enum.Font.Gotham,ZIndex=24},parent);canto(5,t);return t
end
-- Biografia: MultiLine, texto no canto superior esquerdo.
-- Shift+Enter (PC) e a tecla de retorno do teclado (celular) quebram a linha.
local function uiBio(parent,name,label,y,text,h)
 uiLabel(parent,label,y,18)
 local t=criar("TextBox",{Name=name,Position=UDim2.fromOffset(4,y+20),Size=UDim2.new(1,-8,0,h or 90),Text=tostring(text or ""),TextColor3=COR.branco,TextSize=12,TextWrapped=true,MultiLine=true,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top,ClearTextOnFocus=false,BackgroundColor3=COR.painel,BorderSizePixel=0,Font=Enum.Font.Gotham,ZIndex=24},parent)
 canto(5,t)
 criar("UIPadding",{PaddingLeft=UDim.new(0,6),PaddingTop=UDim.new(0,4),PaddingRight=UDim.new(0,6),PaddingBottom=UDim.new(0,4)},t)
 return t
end

local ritualExpandido=nil
local ritualEditando=nil

local function construirRituais()
	abaTitulo.Text = "RITUAIS"
	combateRemote = opcional("CombateControl","RemoteFunction")
	if type(Regras.sanearRituais) == "function" then ficha.rituais = Regras.sanearRituais(ficha.rituais) end
	if type(ficha.rituais) ~= "table" then ficha.rituais = {} end

	local ALT_LINHA = 44
	local ALT_EFEITO = 46
	local ALT_BIO = 96
	local ALT_ACOES = 34
	local GAP = 6
	local ALT_ABERTA = 34 + 8 + 3 * ALT_LINHA + GAP + ALT_EFEITO + GAP + ALT_LINHA + GAP + ALT_BIO + GAP + ALT_ACOES + GAP

	if not combateRemote then
		uiLabel(abaConteudo,"Rituais precisam do FichaServer V4.2. Atualize o servidor e entre de novo.",8,60)
		abaConteudo.CanvasSize = UDim2.fromOffset(0,80)
		return
	end

	local campo = criar("TextBox", {
		Name = "NovoRitual",
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.new(1, -96, 0, 24),
		BackgroundColor3 = COR.painel,
		Text = "",
		PlaceholderText = "nome do ritual",
		PlaceholderColor3 = COR.fraco,
		TextColor3 = COR.branco,
		TextSize = 10,
		Font = Enum.Font.Gotham,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		BorderSizePixel = 0,
		ZIndex = 22,
	}, abaConteudo)
	canto(6, campo)
	criar("UIPadding", { PaddingLeft = UDim.new(0, 7) }, campo)

	local btn = botao(abaConteudo, {
		Name = "AdicionarRitual",
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0),
		Size = UDim2.fromOffset(88, 24), Text = "ADICIONAR", TextSize = 9,
		Font = Enum.Font.GothamBold, BackgroundColor3 = COR.ciano, TextColor3 = COR.fundo,
	})
	btn.ZIndex = 22

	local scroll = criar("ScrollingFrame", {
		Position = UDim2.fromOffset(0, 30),
		Size = UDim2.new(1, 0, 1, -30),
		CanvasSize = UDim2.fromOffset(0, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = COR.ciano,
		ZIndex = 22,
	}, abaConteudo)

	local function editarRitual(acao,data)
		combateRemote = opcional("CombateControl","RemoteFunction")
		if not combateRemote then mostrarAviso("Rituais precisam do FichaServer V4.2."); return false end
		local ok,d = pcall(function() return combateRemote:InvokeServer(acao,data,alvoFicha) end)
		if not ok or type(d) ~= "table" then mostrarAviso("Falha ao salvar ritual."); return false end
		if d.erro then mostrarAviso(d.erro); return false end
		ficha.rituais = type(Regras.sanearRituais)=="function" and Regras.sanearRituais(d.rituais or {}) or (d.rituais or {})
		return true
	end
	local function rolarDanoRitual(id,campoDano)
		rolagemRemote = opcional("RolarCombate","RemoteFunction")
		if not rolagemRemote then mostrarAviso("Rolagem indisponivel: atualize o FichaServer."); return end
		local ok,d = pcall(function() return rolagemRemote:InvokeServer("ritual",{id=id,campo=campoDano},alvoFicha) end)
		if not ok or type(d) ~= "table" then mostrarAviso("Falha ao rolar."); return end
		if d.erro then mostrarAviso(d.erro); return end
		ficha.rolagens = Regras.sanearHistorico(d.rolagens); atualizarHistorico()
	end

	local function valorOuTraco(v)
		v = tostring(v or "")
		return v ~= "" and v or "—"
	end

	local function celula(parent,col,y,titulo,valor)
		local box = criar("Frame", { Position = UDim2.new((col-1)/3,2,0,y), Size = UDim2.new(1/3,-6,0,ALT_LINHA), BackgroundTransparency = 1, ZIndex = 24 }, parent)
		criar("TextLabel", { Position = UDim2.fromOffset(0,0), Size = UDim2.new(1,0,0,13), Text = titulo, TextSize = 9, Font = Enum.Font.GothamBold, TextColor3 = COR.ciano, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, BackgroundTransparency = 1, ZIndex = 24 }, box)
		criar("TextLabel", { Position = UDim2.fromOffset(0,14), Size = UDim2.new(1,0,0,ALT_LINHA-14), Text = valorOuTraco(valor), TextWrapped = true, TextSize = 11, Font = Enum.Font.Gotham, TextColor3 = COR.branco, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextTruncate = Enum.TextTruncate.AtEnd, BackgroundTransparency = 1, ZIndex = 24 }, box)
	end

	local function linhaCheia(parent,y,titulo,valor,altura)
		local box = criar("Frame", { Position = UDim2.fromOffset(2,y), Size = UDim2.new(1,-4,0,altura), BackgroundTransparency = 1, ZIndex = 24 }, parent)
		criar("TextLabel", { Position = UDim2.fromOffset(0,0), Size = UDim2.new(1,0,0,13), Text = titulo, TextSize = 9, Font = Enum.Font.GothamBold, TextColor3 = COR.ciano, TextXAlignment = Enum.TextXAlignment.Left, BackgroundTransparency = 1, ZIndex = 24 }, box)
		criar("TextLabel", { Position = UDim2.fromOffset(0,14), Size = UDim2.new(1,0,0,altura-14), Text = valorOuTraco(valor), TextWrapped = true, TextSize = 11, Font = Enum.Font.Gotham, TextColor3 = COR.branco, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextTruncate = Enum.TextTruncate.AtEnd, BackgroundTransparency = 1, ZIndex = 24 }, box)
	end

	local function celulaDano(parent,col,y,titulo,valor,campoDano,id)
		local box = criar("Frame", { Position = UDim2.new((col-1)/2,2,0,y), Size = UDim2.new(1/2,-6,0,ALT_LINHA), BackgroundTransparency = 1, ZIndex = 24 }, parent)
		criar("TextLabel", { Position = UDim2.fromOffset(0,0), Size = UDim2.new(1,0,0,13), Text = titulo, TextSize = 9, Font = Enum.Font.GothamBold, TextColor3 = COR.ciano, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, BackgroundTransparency = 1, ZIndex = 24 }, box)
		criar("TextLabel", { Position = UDim2.fromOffset(0,14), Size = UDim2.new(1,-34,0,24), Text = valorOuTraco(valor), TextSize = 13, Font = Enum.Font.GothamBold, TextColor3 = COR.branco, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, BackgroundTransparency = 1, ZIndex = 24 }, box)
		if tostring(valor or "") ~= "" then
			local b = criar("TextButton", { Name = "Rolar_"..campoDano, Position = UDim2.new(1,-30,0,14), Size = UDim2.fromOffset(28,26), Text = "⚄", TextSize = 13, Font = Enum.Font.GothamBold, BackgroundColor3 = COR.card2, TextColor3 = COR.ciano, BorderSizePixel = 0, AutoButtonColor = false, ZIndex = 25 }, box)
			canto(5,b)
			b.Activated:Connect(function() rolarDanoRitual(id,campoDano) end)
		end
	end

	-- ---------------- editor ----------------
	local function campoTexto(parent,col,y,titulo,valor,h)
		local w = col and (1/3) or 1
		local x = col and ((col-1)/3) or 0
		local box = criar("Frame", { Position = UDim2.new(x,2,0,y), Size = UDim2.new(w,-6,0,h or 48), BackgroundTransparency = 1, ZIndex = 24 }, parent)
		criar("TextLabel", { Position = UDim2.fromOffset(0,0), Size = UDim2.new(1,0,0,14), Text = titulo, TextSize = 9, Font = Enum.Font.GothamBold, TextColor3 = COR.ciano, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, BackgroundTransparency = 1, ZIndex = 24 }, box)
		local t = criar("TextBox", { Position = UDim2.fromOffset(0,16), Size = UDim2.new(1,0,0,(h or 48)-16), Text = tostring(valor or ""), TextSize = 11, TextColor3 = COR.branco, ClearTextOnFocus = false, BackgroundColor3 = COR.painel, BorderSizePixel = 0, TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.Gotham, ZIndex = 24 }, box)
		canto(5,t)
		criar("UIPadding", { PaddingLeft = UDim.new(0,5), PaddingRight = UDim.new(0,5) }, t)
		return t
	end
	local function campoOpcao(parent,col,y,nome,titulo,opcoes,atual,aoMudar)
		local box = criar("Frame", { Position = UDim2.new((col-1)/3,2,0,y), Size = UDim2.new(1/3,-6,0,48), BackgroundTransparency = 1, ZIndex = 24 }, parent)
		criar("TextLabel", { Position = UDim2.fromOffset(0,0), Size = UDim2.new(1,0,0,14), Text = titulo, TextSize = 9, Font = Enum.Font.GothamBold, TextColor3 = COR.ciano, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, BackgroundTransparency = 1, ZIndex = 24 }, box)
		local b = criar("TextButton", { Name = nome, Position = UDim2.fromOffset(0,16), Size = UDim2.new(1,0,0,30), Text = (atual ~= "" and tostring(atual)) or "—", TextSize = 11, Font = Enum.Font.GothamBold, BackgroundColor3 = COR.painel, TextColor3 = COR.branco, BorderSizePixel = 0, AutoButtonColor = false, ZIndex = 24 }, box)
		canto(5,b)
		b.Activated:Connect(function()
			local idx = 0
			for i,v in ipairs(opcoes) do if tostring(v) == tostring(atual) then idx = i end end
			idx = idx % #opcoes + 1
			atual = opcoes[idx]
			b.Text = tostring(atual)
			aoMudar(atual)
		end)
		return b
	end

	local function montarEditor(item)
		local y = 0
		local campos = {}
		campos.nome = campoTexto(scroll,nil,y,"Nome",item.nome, 48)
		y = y + 54
		local elemento = item.elemento or ""
		local circulo = tonumber(item.circulo) or 1
		local execucao = item.execucao or "Padrão"
		local alcance = item.alcance or ""
		campoOpcao(scroll,1,y,"OpcaoElemento","Elemento",Regras.ritualElementos or {"Sangue","Conhecimento","Energia","Morte","Medo"},elemento,function(v) elemento = v end)
		campoOpcao(scroll,2,y,"OpcaoCirculo","Círculo",{"1","2","3","4"},tostring(circulo),function(v) circulo = tonumber(v) or 1 end)
		campoOpcao(scroll,3,y,"OpcaoExecucao","Execução",Regras.ritualExecucoes or {"Padrão","Movimento","Completa"},execucao,function(v) execucao = v end)
		y = y + 54
		campoOpcao(scroll,1,y,"OpcaoAlcance","Alcance",Regras.ritualAlcances or {"Pessoal","Toque","Curto","Médio","Longo","Extremo","Ilimitado"},alcance,function(v) alcance = v end)
		do
			local box = criar("Frame", { Position = UDim2.new(1/3,2,0,y), Size = UDim2.new(1/3,-6,0,48), BackgroundTransparency = 1, ZIndex = 24 }, scroll)
			criar("TextLabel", { Position = UDim2.fromOffset(0,0), Size = UDim2.new(1,0,0,14), Text = "Perícia", TextSize = 9, Font = Enum.Font.GothamBold, TextColor3 = COR.ciano, TextXAlignment = Enum.TextXAlignment.Left, BackgroundTransparency = 1, ZIndex = 24 }, box)
			criar("TextLabel", { Position = UDim2.fromOffset(0,16), Size = UDim2.new(1,0,0,30), Text = "Ocultismo (INT)", TextSize = 11, Font = Enum.Font.GothamBold, TextColor3 = COR.branco, TextXAlignment = Enum.TextXAlignment.Left, BackgroundColor3 = COR.card2, BackgroundTransparency = 0, ZIndex = 24 }, box)
		end
		campos.resistencia = campoTexto(scroll,3,y,"Resistência",item.resistencia)
		y = y + 54
		campos.area = campoTexto(scroll,1,y,"Área",item.area)
		campos.alvo = campoTexto(scroll,2,y,"Alvo",item.alvo)
		campos.duracao = campoTexto(scroll,3,y,"Duração",item.duracao)
		y = y + 54
		campos.efeito = campoTexto(scroll,nil,y,"Efeito",item.efeito, 62)
		y = y + 68
		campos.dano = campoTexto(scroll,1,y,"Dano",item.dano)
		campos.dd = campoTexto(scroll,2,y,"Dano Discente",item.danoDiscente)
		campos.dv = campoTexto(scroll,3,y,"Dano Verdadeiro",item.danoVerdadeiro)
		y = y + 54
		uiLabel(scroll,"Biografia",y,16)
		campos.bio = criar("TextBox", { Name="RitualBiografia", Position = UDim2.fromOffset(2,y+18), Size = UDim2.new(1,-6,0,104), Text = tostring(item.bio or ""), TextSize = 12, TextColor3 = COR.branco, TextWrapped = true, MultiLine = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ClearTextOnFocus = false, BackgroundColor3 = COR.painel, BorderSizePixel = 0, Font = Enum.Font.Gotham, ZIndex = 24 }, scroll)
		canto(6,campos.bio)
		criar("UIPadding", { PaddingLeft = UDim.new(0,6), PaddingRight = UDim.new(0,6), PaddingTop = UDim.new(0,4), PaddingBottom = UDim.new(0,4) }, campos.bio)
		y = y + 128
		local salvar = botao(scroll, { Position = UDim2.fromOffset(2,y), Size = UDim2.new(.5,-6,0,32), Text = "Salvar", TextSize = 12, Font = Enum.Font.GothamBold, BackgroundColor3 = COR.ciano, TextColor3 = COR.fundo })
		salvar.ZIndex = 25
		local cancelar = botao(scroll, { Position = UDim2.new(.5,4,0,y), Size = UDim2.new(.5,-6,0,32), Text = "Cancelar", TextSize = 12, Font = Enum.Font.GothamBold, BackgroundColor3 = COR.card2 })
		cancelar.ZIndex = 25
		scroll.CanvasSize = UDim2.fromOffset(0,y+42)
		salvar.Activated:Connect(function()
			if elemento == "" then mostrarAviso("Escolha o Elemento do ritual."); return end
			if alcance == "" then mostrarAviso("Escolha o Alcance do ritual."); return end
			local data = {
				id = item.id, nome = campos.nome.Text, dano = campos.dano.Text,
				elemento = elemento, circulo = circulo, execucao = execucao, alcance = alcance,
				area = campos.area.Text, alvo = campos.alvo.Text, duracao = campos.duracao.Text,
				efeito = campos.efeito.Text, resistencia = campos.resistencia.Text,
				pericia = "Ocultismo", danoDiscente = campos.dd.Text, danoVerdadeiro = campos.dv.Text,
				bio = campos.bio.Text,
			}
			if editarRitual("ritualSalvar",data) then
				ritualEditando = nil; ritualExpandido = item.id
				limparAba(); construirRituais()
			end
		end)
		cancelar.Activated:Connect(function()
			ritualEditando = nil; limparAba(); construirRituais()
		end)
	end

	-- ---------------- editor ou lista ----------------
	if ritualEditando then
		local editando
		for _,it in ipairs(ficha.rituais) do if it.id == ritualEditando then editando = it end end
		if editando then
			-- Editor ocupa a aba inteira: a linha de adicionar some.
			if campo then campo:Destroy() end
			if btn then btn:Destroy() end
			scroll.Position = UDim2.fromOffset(0,0)
			scroll.Size = UDim2.new(1,0,1,0)
			montarEditor(editando); return
		end
		ritualEditando = nil
	end
	local yLista = 0
	for i,it in ipairs(ficha.rituais) do
		do
			local id = it.id
			local expanded = ritualExpandido == id
			local dano = tostring(it.dano or "")
			local row = criar("Frame", { Name = "RitualItem_"..id, Position = UDim2.fromOffset(0,(i-1)*0), Size = UDim2.new(1,-6,0,expanded and ALT_ABERTA or 34), BackgroundColor3 = COR.card, BorderSizePixel = 0, ZIndex = 22 }, scroll)
			canto(6,row)
			row.Position = UDim2.fromOffset(0, yLista)
			if expanded then criar("UIStroke",{Color=COR.roxo,Thickness=1.2,Transparency=.35},row) end
			local header = criar("Frame", { Position = UDim2.fromOffset(0,0), Size = UDim2.new(1,0,0,34), BackgroundTransparency = 1, ZIndex = 23 }, row)
			local direita = (dano ~= "" and 116 or 4)
			local nome = botao(header, { Position = UDim2.fromOffset(2,2), Size = UDim2.new(1,-direita,0,30), Text = (expanded and "▾ " or "▸ ")..tostring(it.nome or "?"), TextSize = 11, Font = Enum.Font.GothamBold, BackgroundColor3 = COR.painel, TextXAlignment = Enum.TextXAlignment.Left })
			nome.ZIndex = 24
			nome.Activated:Connect(function()
				if expanded then ritualExpandido=nil else ritualExpandido=id end
				limparAba(); construirRituais()
			end)
			if dano ~= "" then
				local dmg = criar("TextLabel", { Position = UDim2.new(1,-114,0,2), Size = UDim2.fromOffset(82,30), Text = dano, TextSize = 13, Font = Enum.Font.GothamBold, TextColor3 = COR.ciano, TextXAlignment = Enum.TextXAlignment.Right, TextTruncate = Enum.TextTruncate.AtEnd, BackgroundTransparency = 1, ZIndex = 24 }, header)
				dmg.Name = "DanoRitual"
				local rb = criar("TextButton", { Name = "RolarNormal", Position = UDim2.new(1,-30,0,2), Size = UDim2.fromOffset(28,30), Text = "⚄", TextSize = 13, Font = Enum.Font.GothamBold, BackgroundColor3 = COR.card2, TextColor3 = COR.ciano, BorderSizePixel = 0, AutoButtonColor = false, ZIndex = 25 }, header)
				canto(5,rb)
				rb.Activated:Connect(function() rolarDanoRitual(id,"dano") end)
			end
			if expanded then
				local y = 40
				celula(row,1,y,"Elemento",it.elemento)
				celula(row,2,y,"Círculo",it.circulo)
				celula(row,3,y,"Execução",it.execucao)
				y = y + ALT_LINHA
				celula(row,1,y,"Alcance",it.alcance)
				celula(row,2,y,"Perícia","Ocultismo (INT)")
				celula(row,3,y,"Resistência",it.resistencia)
				y = y + ALT_LINHA
				celula(row,1,y,"Área",it.area)
				celula(row,2,y,"Alvo",it.alvo)
				celula(row,3,y,"Duração",it.duracao)
				y = y + ALT_LINHA
				linhaCheia(row,y,"Efeito",it.efeito,ALT_EFEITO)
				y = y + ALT_EFEITO + GAP
				celulaDano(row,1,y,"Dano Discente",it.danoDiscente,"discente",id)
				celulaDano(row,2,y,"Dano Verdadeiro",it.danoVerdadeiro,"verdadeiro",id)
				y = y + ALT_LINHA + GAP
				linhaCheia(row,y,"Biografia",it.bio,ALT_BIO-14)
				y = y + ALT_BIO
				local editar = botao(row, { Position = UDim2.fromOffset(2,y), Size = UDim2.new(.68,-6,0,30), Text = "Editar", TextSize = 11, Font = Enum.Font.GothamBold, BackgroundColor3 = COR.card2 })
				editar.ZIndex = 25
				editar.Activated:Connect(function()
					ritualEditando = id; limparAba(); construirRituais()
				end)
				local apagar = botao(row, { Position = UDim2.new(.68,4,0,y), Size = UDim2.new(.32,-6,0,30), Text = "Apagar", TextSize = 11, Font = Enum.Font.GothamBold, BackgroundColor3 = COR.card2, TextColor3 = COR.ruim })
				apagar.ZIndex = 25
				apagar.Activated:Connect(function()
					if editarRitual("ritualApagar",{id=id}) then
						if ritualExpandido == id then ritualExpandido = nil end
						limparAba(); construirRituais()
					end
				end)
			end
			yLista = yLista + (expanded and (ALT_ABERTA + GAP) or 40)
		end
	end

	local altura = 0
	for _,c in ipairs(scroll:GetChildren()) do
		if c:IsA("GuiObject") then
			altura = math.max(altura, c.Position.Y.Offset + c.Size.Y.Offset)
		end
	end
	scroll.CanvasSize = UDim2.fromOffset(0, altura + 12)
	abaConteudo.CanvasSize = UDim2.fromOffset(0, 0)

	btn.Activated:Connect(function()
		local nome = string.gsub(tostring(campo.Text or ""), "^%s*(.-)%s*$", "%1")
		if nome == "" then return end
		if #ficha.rituais >= 40 then mostrarAviso("Limite de 40 rituais."); return end
		local ok = editarRitual("ritualAdicionar",{nome=nome,circulo=1,execucao="Padrão",pericia="Ocultismo"})
		if ok then
			campo.Text = ""
			local novoId = ficha.rituais[#ficha.rituais] and ficha.rituais[#ficha.rituais].id
			ritualExpandido = nil
			limparAba(); construirRituais()
		end
	end)
end

-- 4) COMBATE: itens expansivos e editor --------------------------------
local combateExpandido=nil
local combateEditando=nil
local combateRemote=opcional("CombateControl","RemoteFunction")
local rolagemRemote=opcional("RolarCombate","RemoteFunction")
local turnoRemote=opcional("TurnoControl","RemoteFunction")
local turnosGet=opcional("TurnoDados","RemoteFunction")
local turnosEvent=opcional("TurnoAtualizado","RemoteEvent")
local turnoEstado={combates={}}
local combateVisto=nil
local turnoSelecionado=nil
local atualizarTurnos=function() end
local construirCombate
local construirTurno
local function pedirRolagem(acao,data)
 rolagemRemote=opcional("RolarCombate","RemoteFunction")
 if not rolagemRemote then mostrarAviso("Rolagem indisponivel: atualize o FichaServer.");return end
 local id=alvoFicha;if not id then return end
 local ok,d=pcall(function() return rolagemRemote:InvokeServer(acao,data,id) end)
 if id~=alvoFicha then return end
 if not ok or type(d)~="table" then mostrarAviso("Falha ao rolar.");return end
 if d.erro then mostrarAviso(d.erro);return end
 ficha.rolagens=Regras.sanearHistorico(d.rolagens);atualizarHistorico()
end
local function editarItem(acao,data)
 combateRemote=opcional("CombateControl","RemoteFunction")
 if not combateRemote then mostrarAviso("Itens indisponiveis: atualize o FichaServer.");return false end
 local id=alvoFicha;if not id then return false end
 local ok,d=pcall(function() return combateRemote:InvokeServer(acao,data,id) end)
 if id~=alvoFicha then return false end
 if not ok or type(d)~="table" then mostrarAviso("Falha ao salvar item.");return false end
 if d.erro then mostrarAviso(d.erro);return false end
 ficha.combate=Regras.sanearCombate(d.itens);return true
end
construirCombate=function()
 abaTitulo.Text="COMBATE"
 combateRemote=opcional("CombateControl","RemoteFunction")
 if not combateRemote then
  uiLabel(abaConteudo,"Itens de combate precisam do FichaServer V4.2. Atualize o servidor e entre de novo.",8,60)
  abaConteudo.CanvasSize=UDim2.fromOffset(0,80)
  return
 end
 if combateEditando then
  local item
  for _,it in ipairs(ficha.combate or {}) do if it.id==combateEditando then item=it end end
  if item then
   abaConteudo.CanvasSize=UDim2.fromOffset(0,720)
   local fields={}
   fields.nome=uiField(abaConteudo,"ItemNome","Nome",0,item.nome)
   fields.dano=uiField(abaConteudo,"ItemDano","Dano",58,item.dano)
   fields.critico=uiField(abaConteudo,"ItemCritico","Crítico",116,(item.critico or 0)>0 and item.critico or "")
   fields.tipo=uiField(abaConteudo,"ItemTipo","Tipo de Dano",174,item.tipo)
   fields.valorCrit=uiField(abaConteudo,"ItemValorCritico","Valor de Crítico",232,(item.valorCrit or 0)>0 and item.valorCrit or "")
   fields.alcance=uiField(abaConteudo,"ItemAlcance","Alcance",290,item.alcance)
   uiLabel(abaConteudo,"Perícia",348,20)
   local selected=item.pericia or ""
   local choices=criar("Frame",{Position=UDim2.fromOffset(4,404),Size=UDim2.new(1,-8,0,96),BackgroundColor3=COR.card2,BorderSizePixel=0,Visible=false,ZIndex=30},abaConteudo)
   local picker=uiButton(abaConteudo,selected=="" and "—" or selected..(selected=="Pontaria" and " (AGI)" or " (FOR)"),0,372,1,function() choices.Visible=not choices.Visible end)
   for i,p in ipairs({"—","Pontaria (AGI)","Luta (FOR)"}) do
    local raw=i==2 and "Pontaria" or (i==3 and "Luta" or "")
    local b=uiButton(choices,p,0,(i-1)*32,1,function() selected=raw;picker.Text=p;choices.Visible=false end);b.ZIndex=31
   end
   fields.bio=uiBio(abaConteudo,"ItemBiografia","Biografia",508,item.bio,100)
   local function redraw() limparAba();construirCombate() end
   uiButton(abaConteudo,"Salvar",0,634,.5,function()
    local data={id=item.id,pericia=selected}
    for k,t in pairs(fields) do data[k]=t.Text end
    if editarItem("salvar",data) then combateEditando=nil;combateExpandido=item.id;redraw() end
   end)
   uiButton(abaConteudo,"Cancelar",.5,634,.5,function() combateEditando=nil;redraw() end)
   return
  end
  combateEditando=nil
 end
 -- Campo superior centralizado para qualquer dado/formula.
 local title=uiLabel(abaConteudo,"Dados",0,20);title.TextXAlignment=Enum.TextXAlignment.Center;title.TextColor3=COR.ciano
 local formula=criar("TextBox",{Name="DadosLivres",Position=UDim2.new(.18,0,0,24),Size=UDim2.new(.48,0,0,30),Text="",ClearTextOnFocus=false,PlaceholderText="",TextColor3=COR.branco,TextSize=13,BackgroundColor3=COR.painel,BorderSizePixel=0,ZIndex=23},abaConteudo);canto(5,formula)
 uiButton(abaConteudo,"⚄",.68,24,.16,function() pedirRolagem("dados",formula.Text) end)
 local nome=criar("TextBox",{Name="NovoItemCombate",Position=UDim2.fromOffset(4,66),Size=UDim2.new(.65,-8,0,30),Text="",PlaceholderText="Nome",ClearTextOnFocus=false,TextSize=12,TextColor3=COR.branco,BackgroundColor3=COR.painel,BorderSizePixel=0,ZIndex=23},abaConteudo);canto(5,nome)
 uiButton(abaConteudo,"Adicionar",.65,66,.35,function()
  if editarItem("adicionar",{nome=nome.Text}) then limparAba();construirCombate() end
 end)
 local list=criar("ScrollingFrame",{Name="ListaItensCombate",Position=UDim2.fromOffset(0,108),Size=UDim2.new(1,0,1,-108),CanvasSize=UDim2.fromOffset(0,0),AutomaticCanvasSize=Enum.AutomaticSize.Y,BackgroundTransparency=1,ScrollBarThickness=3,BorderSizePixel=0,ZIndex=22},abaConteudo)
 criar("UIListLayout",{Padding=UDim.new(0,8),SortOrder=Enum.SortOrder.LayoutOrder},list)
 abaConteudo.CanvasSize=UDim2.fromOffset(0,0)
 for i,it in ipairs(ficha.combate or {}) do
  local id=it.id;local expanded=combateExpandido==id
  local row=criar("Frame",{Name="CombateItem_"..id,Size=UDim2.new(1,-6,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundColor3=COR.card,BorderSizePixel=0,ZIndex=22,LayoutOrder=i},list);canto(6,row)
  criar("UIPadding",{PaddingLeft=UDim.new(0,4),PaddingRight=UDim.new(0,4),PaddingTop=UDim.new(0,4),PaddingBottom=UDim.new(0,4)},row)
  criar("UIListLayout",{Padding=UDim.new(0,6),SortOrder=Enum.SortOrder.LayoutOrder},row)
  local header=criar("Frame",{Size=UDim2.new(1,0,0,34),BackgroundTransparency=1,LayoutOrder=1,ZIndex=23},row)
  local name=uiButton(header,(expanded and "▾ " or "▸ ")..it.nome,0,2,it.dano~="" and .82 or 1,function() if expanded then combateExpandido=nil else combateExpandido=id end;limparAba();construirCombate() end)
  name.TextXAlignment=Enum.TextXAlignment.Left
  if it.dano~="" then uiButton(header,"⚄",.82,2,.18,function() pedirRolagem("item",id) end) end
  if expanded then
   local order=2
   for _,spec in ipairs({{"dano","Dano"},{"critico","Crítico"},{"tipo","Tipo de Dano"},{"valorCrit","Valor de Crítico"},{"alcance","Alcance"},{"pericia","Perícia"},{"bio","Biografia"}}) do
    local value=it[spec[1]]
    if value and value~="" and value~=0 then
     if spec[1]=="pericia" then value=value..(value=="Pontaria" and " (AGI)" or " (FOR)") end
     local label=criar("TextLabel",{Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,Text=spec[2]..": "..tostring(value),TextWrapped=true,TextSize=12,TextColor3=COR.branco,TextXAlignment=Enum.TextXAlignment.Left,Font=Enum.Font.Gotham,BackgroundTransparency=1,ZIndex=23,LayoutOrder=order},row)
     order=order+1
    end
   end
   local actions=criar("Frame",{Size=UDim2.new(1,0,0,34),BackgroundTransparency=1,ZIndex=23,LayoutOrder=order},row)
   uiButton(actions,"Editar",0,2,.7,function() combateEditando=id;limparAba();construirCombate() end)
   local del=nil
   uiButton(actions,"...",.7,2,.3,function()
    if del then del:Destroy();del=nil;return end
    del=criar("Frame",{Size=UDim2.new(1,0,0,34),BackgroundColor3=COR.card2,BorderSizePixel=0,ZIndex=24,LayoutOrder=order+1},row)
    local b=uiButton(del,"Apagar item",0,2,1,function() if editarItem("apagar",{id=id}) then combateExpandido=nil;limparAba();construirCombate() end end);b.TextColor3=COR.ruim
   end)
  end
 end
end

-- 5) TURNOS: unica ordem compartilhada com todos os clientes -----------------
local function comandarTurnos(acao,data)
 turnoRemote=opcional("TurnoControl","RemoteFunction")
 if not turnoRemote then mostrarAviso("Turnos indisponiveis: atualize o FichaServer.");return false end
 local ok,d=pcall(function() return turnoRemote:InvokeServer(acao,data or {}) end)
 if not ok or type(d)~="table" then mostrarAviso("Falha nos turnos.");return false end
 if d.erro then mostrarAviso(d.erro);return false end
 turnoEstado=d;atualizarTurnos();return true
end
local function visto()
 local id=combateVisto or turnoEstado.ativo
 for _,c in ipairs(turnoEstado.combates or {}) do if c.id==id then return c end end
 combateVisto=nil
 for _,c in ipairs(turnoEstado.combates or {}) do if c.id==turnoEstado.ativo then return c end end
 return nil
end
construirTurno=function()
 abaTitulo.Text="TURNOS"
 turnosGet=opcional("TurnoDados","RemoteFunction")
 if not turnosGet then
  uiLabel(abaConteudo,"Turnos precisam do FichaServer V4.2. Atualize o servidor e entre de novo.",8,60)
  abaConteudo.CanvasSize=UDim2.fromOffset(0,80)
  return
 end
 local ok,d=pcall(function() return turnosGet:InvokeServer() end)
 if ok and type(d)=="table" and d.combates then turnoEstado=d end
 local c=visto();local y=0
 if turnoSelecionado then
  local valid=false
  for _,m in ipairs(c and c.membros or {}) do if m.ref==turnoSelecionado then valid=true end end
  if not valid then turnoSelecionado=nil end
 end
 local title=uiButton(abaConteudo,c and c.nome or "Combates",0,0,souMestre and .7 or 1,function() end)
 title.Name="NomeCombate";title.TextColor3=COR.ciano
 local menu=nil
 local function listaCombates()
  if menu then menu:Destroy();menu=nil;return end
  menu=criar("ScrollingFrame",{Name="ListaCombates",Position=UDim2.fromOffset(0,34),Size=UDim2.new(1,-4,0,math.min(192,math.max(38,#(turnoEstado.combates or {})*36))),CanvasSize=UDim2.fromOffset(0,#(turnoEstado.combates or {})*36),BackgroundColor3=COR.card2,ScrollBarThickness=3,BorderSizePixel=0,ZIndex=30},abaConteudo)
  for i,section in ipairs(turnoEstado.combates or {}) do
   local b=uiButton(menu,section.nome,0,(i-1)*36,1,function()
    if souMestre then combateVisto=nil;comandarTurnos("selecionar",{id=section.id})
    else combateVisto=section.id;limparAba();construirTurno() end
   end);b.ZIndex=31
  end
 end
 local ultimo=0
 title.Activated:Connect(function() local now=os.clock();if ultimo>0 and now-ultimo<.45 then ultimo=0;listaCombates() else ultimo=now end end)
 if souMestre then
  uiButton(abaConteudo,"+",.7,0,.15,function()
   local box=criar("Frame",{Name="NovoCombateDialog",Position=UDim2.fromOffset(0,34),Size=UDim2.new(1,-4,0,100),BackgroundColor3=COR.card2,BorderSizePixel=0,ZIndex=30},abaConteudo)
   local nome=uiField(box,"NovoCombateNome","Nome do combate",0,"");nome.ZIndex=31
   local b=uiButton(box,"Criar",0,62,.7,function() combateVisto=nil;turnoSelecionado=nil;comandarTurnos("criar",{nome=nome.Text}) end);b.ZIndex=31
   local cancel=uiButton(box,"X",.7,62,.3,function() box:Destroy() end);cancel.ZIndex=31
  end).Name="CriarCombate"
  uiButton(abaConteudo,"...",.85,0,.15,function()
   if not c then return end
   local box=criar("Frame",{Position=UDim2.new(.4,0,0,34),Size=UDim2.new(.6,-4,0,36),BackgroundColor3=COR.card2,BorderSizePixel=0,ZIndex=30},abaConteudo)
   local b=uiButton(box,"Apagar combate",0,2,1,function() combateVisto=nil;turnoSelecionado=nil;comandarTurnos("apagar",{id=c.id}) end);b.ZIndex=31;b.TextColor3=COR.ruim
  end).Name="MenuCombate"
 end
 y=42
 if c then
  local current=c.membros[c.atual]
  local label=uiLabel(abaConteudo,current and ("VEZ DE: "..current.nome) or "",y,32);label.TextColor3=COR.ciano;y=y+38
  if souMestre then
   uiButton(abaConteudo,"Retornar",0,y,.33,function() comandarTurnos("retornar",{}) end).Name="RetornarTurno"
   uiButton(abaConteudo,"Avançar",.33,y,.34,function() comandarTurnos("avancar",{}) end).Name="AvancarTurno"
   local remove=uiButton(abaConteudo,"Retirar",.67,y,.33,function() if turnoSelecionado then comandarTurnos("retirar",{ref=turnoSelecionado});turnoSelecionado=nil end end)
   remove.Name="RetirarTurno";remove.Visible=turnoSelecionado~=nil;y=y+40
  end
  for i,it in ipairs(c.membros or {}) do
   local row=uiButton(abaConteudo,tostring(it.inic).."   |   "..it.nome,0,y,1,function() if souMestre then turnoSelecionado=it.ref;limparAba();construirTurno() end end)
   row.Name="Turno_"..it.ref;row.TextXAlignment=Enum.TextXAlignment.Left
   if i==c.atual then row.BackgroundColor3=COR.ciano;row.TextColor3=COR.fundo end
   if turnoSelecionado==it.ref then criar("UIStroke",{Color=COR.roxo,Thickness=2},row) end
   y=y+36
  end
 end
 abaConteudo.CanvasSize=UDim2.fromOffset(0,math.max(220,y+16))
end
atualizarTurnos=function()
 if abaAberta==6 and abaExtra.Visible then limparAba();construirTurno() end
end
if turnosEvent then
 turnosEvent.OnClientEvent:Connect(function(d)
  if type(d)=="table" and type(d.combates)=="table" then if d.ativo~=turnoEstado.ativo then combateVisto=nil;turnoSelecionado=nil end;turnoEstado=d;atualizarTurnos() end
 end)
end
task.spawn(function()
 if not turnosGet then return end
 local ok,d=pcall(function() return turnosGet:InvokeServer() end)
 if ok and type(d)=="table" and d.combates then turnoEstado=d;atualizarTurnos() end
end)

-- Habilidades: somente nome e biografia, sem dados/ataques.
local habilidadeExpandida=nil
local habilidadeEditando=nil
local construirHabilidades
local function habilidadeAcao(acao,data)
 local ctl=opcional("CombateControl","RemoteFunction")
 if not ctl or ficha._carregando then return false end
 local ok,d=pcall(function() return ctl:InvokeServer(acao,data,alvoFicha) end)
 if not ok or not d then mostrarAviso("Falha ao salvar habilidade.");return false end
 if d.erro then mostrarAviso(d.erro);return false end
 ficha.habilidades=Regras.sanearHabilidades(d.habilidades);return true
end
construirHabilidades=function()
 abaTitulo.Text="HABILIDADES"
 if habilidadeEditando then
  local it;for _,v in ipairs(ficha.habilidades) do if v.id==habilidadeEditando then it=v end end
  if it then
   local nome=uiField(abaConteudo,"HabilidadeNome","Nome",0,it.nome)
   local bio=uiBio(abaConteudo,"HabilidadeBiografia","Biografia",60,it.bio,200)
   uiButton(abaConteudo,"Salvar",0,288,.5,function()
    if habilidadeAcao("habilidadeSalvar",{id=it.id,nome=nome.Text,bio=bio.Text}) then
     habilidadeEditando=nil;habilidadeExpandida=it.id;limparAba();construirHabilidades()
    end
   end)
   uiButton(abaConteudo,"Cancelar",.5,288,.5,function() habilidadeEditando=nil;limparAba();construirHabilidades() end)
   abaConteudo.CanvasSize=UDim2.fromOffset(0,328);return
  end
  habilidadeEditando=nil
 end
 local nome=criar("TextBox",{Name="NovaHabilidade",Position=UDim2.fromOffset(2,0),Size=UDim2.new(.65,-6,0,30),Text="",PlaceholderText="Nome da habilidade",ClearTextOnFocus=false,TextSize=12,TextColor3=COR.branco,BackgroundColor3=COR.painel,BorderSizePixel=0,ZIndex=24},abaConteudo)
 uiButton(abaConteudo,"Adicionar",.65,0,.35,function()
  if habilidadeAcao("habilidadeAdicionar",{nome=nome.Text}) then limparAba();construirHabilidades() end
 end)
 local y=40
 for _,it in ipairs(ficha.habilidades) do
  local id=it.id;local expanded=habilidadeExpandida==id
  local h=expanded and 236 or 36
  local card=criar("Frame",{Name="Habilidade_"..id,Position=UDim2.fromOffset(0,y),Size=UDim2.new(1,-4,0,h),BackgroundColor3=COR.card,BorderSizePixel=0,ZIndex=22},abaConteudo);canto(6,card)
  local title=uiButton(card,(expanded and "▾ " or "▸ ")..it.nome,0,0,1,function()
   if expanded then habilidadeExpandida=nil else habilidadeExpandida=id end
   limparAba();construirHabilidades()
  end);title.Name="ExpandirHabilidade_"..id
  if expanded then
   local scroll=criar("ScrollingFrame",{Position=UDim2.fromOffset(4,40),Size=UDim2.new(1,-8,0,150),CanvasSize=UDim2.fromOffset(0,0),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=3,BackgroundTransparency=1,BorderSizePixel=0,ZIndex=23},card)
   criar("TextLabel",{Size=UDim2.new(1,-8,0,0),AutomaticSize=Enum.AutomaticSize.Y,Text=it.bio,TextWrapped=true,TextSize=12,TextColor3=COR.branco,Font=Enum.Font.Gotham,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top,BackgroundTransparency=1,ZIndex=24},scroll)
   uiButton(card,"Editar",0,198,.75,function() habilidadeEditando=id;limparAba();construirHabilidades() end)
   uiButton(card,"...",.75,198,.25,function()
    local del=uiButton(card,"Apagar",.5,160,.5,function()
     if habilidadeAcao("habilidadeApagar",{id=id}) then habilidadeExpandida=nil;limparAba();construirHabilidades() end
    end);del.ZIndex=30
   end)
  end
  y=y+h+6
 end
 abaConteudo.CanvasSize=UDim2.fromOffset(0,y+8)
end
_G.Nexora_ResetEditores=function()
 ritualEditando=nil;ritualExpandido=nil;combateEditando=nil;combateExpandido=nil
 habilidadeEditando=nil;habilidadeExpandida=nil;barrasEditando=false
end
-- liga / desliga a aba ------------------------------------------
local CONSTRUTORES = {
 construirAtributos,
	construirPericias,
	construirInventario,
	construirRituais,
	construirCombate,
	construirTurno,
 construirHabilidades,
}

_G.Nexora_FecharAba = function()
	mostrarAba(false)
end

local function abrirAba(indice)
 if souMestre and listaVisivel then return end
	if abaAberta == indice then
		mostrarAba(false)
		return
	end
	limparAba()
	abaAberta = indice
	local ok,err=pcall(CONSTRUTORES[indice])
	if not ok then
		warn("[OrdemP] FichaGui: falha ao montar a aba "..tostring(indice)..": "..tostring(err))
		abaTitulo.Text="ERRO NA ABA"
		criar("TextLabel",{Position=UDim2.fromOffset(4,30),Size=UDim2.new(1,-8,0,80),Text="Nao foi possivel montar esta aba. Envie o Output [OrdemP] ao suporte.",TextWrapped=true,TextSize=12,TextColor3=COR.ruim,BackgroundTransparency=1,ZIndex=30},abaConteudo)
	end
	listaVisivel=false
 mostrarAba(true)
end

_G.Nexora_AbasAtualizar = function()
 if abaAberta==5 and combateEditando then return end
 if abaAberta==4 and ritualEditando then return end
 if abaAberta==7 and habilidadeEditando then return end
 if abaAberta==1 and barrasEditando then return end
 if abaAberta==6 and abaExtra.Visible then limparAba();construirTurno();return end
	if abaAberta and abaExtra.Visible then
		limparAba()
		local ok,err=pcall(CONSTRUTORES[abaAberta])
		if not ok then warn("[OrdemP] FichaGui: falha ao atualizar a aba: "..tostring(err)) end
	end
end

btnVoltarAba.Activated:Connect(function()
	mostrarAba(false)
end)

-- os 5 quadrados, encostados na direita do board
local ICONES = {
 { glifo="◆", rotulo="ATR", nome="Atributos" },
	{ glifo = "=", rotulo = "PER", nome = "Pericias" },
	{ glifo = "[]", rotulo = "INV", nome = "Inventario" },
	{ glifo = "*", rotulo = "RIT", nome = "Rituais" },
	{ glifo = "X", rotulo = "CMB", nome = "Combate" },
	{ glifo = ">", rotulo = "TRN", nome = "Turno" },
 {glifo="+",rotulo="HAB",nome="Habilidades"},
}

local icones = {}

for i, info in ipairs(ICONES) do
	local b = criar("TextButton", {
		Name = "Icone_" .. info.rotulo,
		AnchorPoint = Vector2.new(0, 0),
		Position = UDim2.new(1, 8, 0, 10 + (i - 1) * 50),
		Size = UDim2.fromOffset(44, 44),
		BackgroundColor3 = COR.card,
		Text = "",
		AutoButtonColor = false,
		BorderSizePixel = 0,
		ZIndex = 40,
	}, painel)
	canto(8, b)
	criar("UIStroke", { Color = COR.borda, Thickness = 1, Transparency = 0.2 }, b)

	criar("TextLabel", {
		Position = UDim2.fromOffset(0, 3),
		Size = UDim2.new(1, 0, 0, 20),
		BackgroundTransparency = 1,
		Text = info.glifo,
		TextColor3 = COR.ciano,
		TextSize = 16,
		Font = Enum.Font.GothamBold,
		ZIndex = 41,
	}, b)

	criar("TextLabel", {
		Position = UDim2.fromOffset(0, 24),
		Size = UDim2.new(1, 0, 0, 12),
		BackgroundTransparency = 1,
		Text = info.rotulo,
		TextColor3 = COR.fraco,
		TextSize = 8,
		Font = Enum.Font.GothamBold,
		ZIndex = 41,
	}, b)

	b.Activated:Connect(function()
		abrirAba(i)
		log("aba: " .. info.nome)
	end)

	icones[i] = b
end

-- A transformacao colore tambem a aba aberta, e nao apenas o painel atras.
local corAbaBase=abaExtra.BackgroundColor3
pintarFichaExtra=function(cor,fundo)
 abaExtra.BackgroundColor3=ficha.intencao and fundo or corAbaBase
 abaTitulo.TextColor3=ficha.intencao and cor or COR.ciano
 local stroke=abaExtra:FindFirstChildOfClass("UIStroke")
 if stroke then stroke.Color=ficha.intencao and cor or COR.ciano end
 for _,b in ipairs(icones) do
  local st=b:FindFirstChildOfClass("UIStroke")
  if st then st.Color=ficha.intencao and cor or COR.borda end
 end
end
-- Abas acima centralizadas; ficha ampla a esquerda e rolagens a direita.
-- Nenhuma coluna vai para baixo no celular, inclusive em modo retrato.
aplicarLayout = function()
 local m=medidasFicha()
 corpo.Position=UDim2.fromOffset(m.xCentro,m.topo)
 corpo.Size=UDim2.fromOffset(m.centro,m.altura)
 abaExtra.Position=corpo.Position;abaExtra.Size=corpo.Size
 atualizarFoto()
 local espaco=compacto and 4 or 8
 local lado=compacto and math.min(36,math.max(24,(painel.Size.X.Offset-(#icones-1)*espaco-16)/#icones)) or 44
 local largura=#icones*lado+(#icones-1)*espaco
 for i,b in ipairs(icones) do
  b.Size=UDim2.fromOffset(lado,lado)
  b.Position=UDim2.new(.5,-largura/2+(i-1)*(lado+espaco),0,32)
 end
 atualizarHistorico()
end
abrirAbaInicial=function()
 limparAba();abaAberta=1;local ok,err=pcall(construirAtributos);if not ok then warn("[Nexora] ATR: "..tostring(err)) end;mostrarAba(true)
end
aplicarLayout()

-- Ultimos dez testes da ficha observada: dono e Mestre veem os mesmos dados.
do
 local hist=criar("Frame",{Name="HistoricoRolagens",Position=UDim2.new(1,-238,0,34),Size=UDim2.new(0,238,1,-70),BackgroundColor3=COR.painel,BorderSizePixel=0},painel);canto(8,hist)
 criar("TextLabel",{Position=UDim2.fromOffset(7,4),Size=UDim2.new(1,-14,0,30),Text="ÚLTIMAS 10 ROLAGENS",TextWrapped=true,TextSize=11,TextColor3=COR.ciano,Font=Enum.Font.GothamBold,BackgroundTransparency=1},hist)
 local sc=criar("ScrollingFrame",{Position=UDim2.fromOffset(6,38),Size=UDim2.new(1,-12,1,-44),CanvasSize=UDim2.fromOffset(0,0),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=3,BackgroundTransparency=1,BorderSizePixel=0},hist)
 criar("UIListLayout",{Padding=UDim.new(0,6),SortOrder=Enum.SortOrder.LayoutOrder},sc)
 atualizarHistorico=function()
  hist.Visible=not listaVisivel
  local m=medidasFicha()
  hist.Position=UDim2.fromOffset(m.xHist,m.topo)
  hist.Size=UDim2.fromOffset(m.hist,m.altura)
  for _,o in ipairs(sc:GetChildren()) do if o:IsA("GuiObject") then o:Destroy() end end
  if listaVisivel then return end
  if #ficha.rolagens==0 then criar("TextLabel",{Size=UDim2.new(1,0,0,36),Text="Nenhum teste ainda",TextWrapped=true,TextSize=11,TextColor3=COR.fraco,BackgroundTransparency=1},sc) end
  for i,r in ipairs(ficha.rolagens) do
   local row=criar("Frame",{Size=UDim2.new(1,-4,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundColor3=COR.card,BorderSizePixel=0,LayoutOrder=i},sc);canto(6,row)
   criar("UIPadding",{PaddingTop=UDim.new(0,6),PaddingBottom=UDim.new(0,6),PaddingLeft=UDim.new(0,6),PaddingRight=UDim.new(0,6)},row)
   criar("UIListLayout",{SortOrder=Enum.SortOrder.LayoutOrder,Padding=UDim.new(0,4)},row)
   local titulo,grande,detalhe
   if r.tipo=="arma" then
    titulo=r.nome
    grande="Ataque: "..(r.ataque~=nil and tostring(r.ataque) or "—").." | Dano: "..(r.dano~=nil and tostring(r.dano) or "—")
    detalhe=""
    if r.dados then detalhe="d20: "..table.concat(r.dados,", ").." + "..tostring(r.bonus or 0) end
    local ds={};for _,d in ipairs(r.danoDados or {}) do table.insert(ds,"d"..d.l..": "..d.d) end
    if #ds>0 then detalhe=detalhe.."\n"..table.concat(ds,", ") end
    if r.danoBase~=nil then detalhe=detalhe.."\nDano: "..r.danoBase.." × "..tostring(r.mult or 1) end
   elseif r.tipo=="ritual" then
    titulo=r.nome;grande=tostring(r.total)
    local ds={}
    for _,d in ipairs(r.danoDados or {}) do table.insert(ds,"d"..d.l..": "..d.d) end
    detalhe=(r.formula and ("Dano "..r.formula.."\n") or "")..table.concat(ds,", ")
   elseif r.tipo=="dado" then
    titulo="Dados • "..r.formula;grande=tostring(r.total)
    local ds={};for _,d in ipairs(r.dadoDados or {}) do table.insert(ds,tostring(d.d)) end
    detalhe=table.concat(ds,", ")
   else
    titulo=r.pericia;grande=tostring(r.total)
    local ds={}
    for _,d in ipairs(r.dados or {}) do
     if d==20 then table.insert(ds,'<font color="#FF143C"><b>['..d..']</b></font>') else table.insert(ds,tostring(d)) end
    end
    detalhe="d20: "..table.concat(ds,", ").."\n"..r.maior.." + "..r.bonus
   end
   criar("TextLabel",{Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,Text=titulo,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,TextSize=11,TextColor3=COR.fraco,Font=Enum.Font.GothamBold,BackgroundTransparency=1,LayoutOrder=1},row)
   criar("TextLabel",{Name="ResultadoTotal",Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,Text=grande,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,TextSize=r.tipo=="arma" and 18 or 24,TextColor3=r.critico and COR.ruim or COR.branco,Font=Enum.Font.GothamBold,BackgroundTransparency=1,LayoutOrder=2},row)
   criar("TextLabel",{Name="DadosPequenos",Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,Text=detalhe,RichText=r.tipo==nil,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,TextSize=10,TextColor3=COR.fraco,BackgroundTransparency=1,LayoutOrder=3},row)
   if r.critico then
    criar("UIStroke",{Color=Color3.fromRGB(255,0,45),Thickness=1.5,Transparency=.1},row)
    criar("TextLabel",{Size=UDim2.new(1,0,0,16),Text="CRÍTICO",TextSize=10,TextColor3=COR.ruim,Font=Enum.Font.GothamBold,BackgroundTransparency=1,LayoutOrder=4},row)
   end
  end
 end
 atualizarHistorico()
end

local voltarLista=botao(painel,{Name="VoltarLista",Position=UDim2.fromOffset(0,3),Size=UDim2.fromOffset(64,20),Text="VOLTAR",TextSize=9,Font=Enum.Font.GothamBold,Visible=false,ZIndex=45})
local listaGui=criar("ScrollingFrame",{Name="ListaFichas",Position=UDim2.fromOffset(0,34),Size=UDim2.new(1,0,1,-48),CanvasSize=UDim2.fromOffset(0,0),ScrollBarThickness=4,BackgroundColor3=COR.fundo,BorderSizePixel=0,Visible=false,ZIndex=50},painel)
local tituloPrincipal=painel:FindFirstChild("Titulo")
mostrarLista=function()
 if not souMestre then return end
 _G.Nexora_FecharAba()
 vendoInimigo=false;listaVisivel=true; alvoFicha=nil;atualizarHistorico();atualizarFoto()
 corpo.Visible=false; listaGui.Visible=true; voltarLista.Visible=false
 tituloPrincipal.Text="FICHAS DA MESA"
 tituloPrincipal.Position=UDim2.fromOffset(0,0)
 tituloPrincipal.Size=UDim2.new(1,-30,0,22)
 for _,b in ipairs(icones) do b.Visible=false end
 for _,c in ipairs(listaGui:GetChildren()) do c:Destroy() end
 local r=remotes:WaitForChild("ListarFichas",10)
 local ok,lista=pcall(function() return r:InvokeServer() end)
 if not ok or type(lista)~="table" then log("nao foi possivel listar fichas: "..tostring(lista));criar("TextLabel",{Size=UDim2.new(1,0,0,50),Text="Servidor de fichas indisponivel. Confira o Output.",TextWrapped=true,TextColor3=COR.ruim,BackgroundTransparency=1},listaGui);return end
 -- V1.1: o Mestre nao tem ficha propria; a lista mostra somente os Players.
 listaGui.CanvasSize=UDim2.fromOffset(0,math.max(40,#lista*56))
 if #lista==0 then criar("TextLabel",{Size=UDim2.new(1,0,0,40),Text="Nenhum Player no jogo",TextSize=12,TextColor3=COR.fraco,BackgroundTransparency=1},listaGui) end
 for i,item in ipairs(lista) do
  local b=botao(listaGui,{Position=UDim2.fromOffset(0,(i-1)*56),Size=UDim2.new(1,-6,0,50),Text="",ZIndex=51})
  local foto=criar("ImageLabel",{Position=UDim2.fromOffset(5,5),Size=UDim2.fromOffset(40,40),BackgroundTransparency=1,Image="",ZIndex=52},b)
  criar("TextLabel",{Position=UDim2.fromOffset(54,0),Size=UDim2.new(1,-60,1,0),Text=item.nome,TextTruncate=Enum.TextTruncate.AtEnd,TextSize=13,Font=Enum.Font.GothamBold,TextColor3=COR.branco,BackgroundTransparency=1,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=52},b)
  task.spawn(function() local ok,url=pcall(function() return Players:GetUserThumbnailAsync(item.id,Enum.ThumbnailType.HeadShot,Enum.ThumbnailSize.Size100x100) end); if ok and foto.Parent then foto.Image=url end end)
  b.Activated:Connect(function()
   local ok,d=pcall(function() return pedirFicha:InvokeServer(item.id) end)
   if not ok or not d or d.erro then mostrarAviso(type(d)=="table" and d.erro or "Ficha ainda indisponivel. Tente novamente.");return end
   combateEditando=nil;combateExpandido=nil;alvoFicha=item.id; listaVisivel=false; listaGui.Visible=false; corpo.Visible=true
   voltarLista.Visible=true; tituloPrincipal.Text=item.nome
   tituloPrincipal.Position=UDim2.fromOffset(72,0); tituloPrincipal.Size=UDim2.new(1,-104,0,22)
   for _,icone in ipairs(icones) do icone.Visible=true end
   aplicar(d);abrirAbaInicial()
   if item.id==player.UserId then _G.Ordem_PedirElemento(function() end) end
  end)
 end
end
voltarLista.Activated:Connect(function()
 if vendoInimigo then
  vendoInimigo=false;abrir(false)
  if _G.Nexora_InimigosAbrir then _G.Nexora_InimigosAbrir(true) end
 else mostrarLista() end
end)
_G.Nexora_AbrirInimigo=function(id)
 if not souMestre then return false end
 local ok,d=pcall(function() return pedirFicha:InvokeServer(id) end)
 if not ok or not d then return false end
 combateEditando=nil;combateExpandido=nil;vendoInimigo=true;alvoFicha=id;listaVisivel=false;listaGui.Visible=false
 voltarLista.Visible=true;tituloPrincipal.Text=d.nome or "Inimigo"
 tituloPrincipal.Position=UDim2.fromOffset(72,0);tituloPrincipal.Size=UDim2.new(1,-104,0,22)
 for _,icone in ipairs(icones) do icone.Visible=true end
 aplicar(d);abrir(true)
 return true
end
Players.PlayerAdded:Connect(function() if souMestre and aberto and listaVisivel then task.delay(1,mostrarLista) end end)
Players.PlayerRemoving:Connect(function(p) if souMestre and aberto and (listaVisivel or alvoFicha==p.UserId) then task.delay(0.2,mostrarLista) end end)

alvoFicha=player.UserId
task.spawn(function()
	while not player:GetAttribute("NexoraPapel") do task.wait(0.1) end
 if player:GetAttribute("NexoraPapel")=="Mestre" then
  souMestre=true
  log("Mestre: sem ficha propria (V1.1)")
  return
 end

 local ok, d = pcall(function() return pedirFicha:InvokeServer(player.UserId) end)
	if ok and type(d) == "table" then
		aplicar(d)
  _G.Ordem_PedirElemento(function() end)
		log("ficha carregada: " .. tostring(d.nome))
	else
		log("PedirFicha falhou: " .. tostring(d))
	end
end)

player:GetAttributeChangedSignal("NexoraPapel"):Connect(function()
 local papel=player:GetAttribute("NexoraPapel")
 souMestre=papel=="Mestre";liberado=papel~=nil
 if papel=="Player" then
  alvoFicha=player.UserId;vendoInimigo=false;listaVisivel=false
  local ok,d=pcall(function() return pedirFicha:InvokeServer(player.UserId) end)
  if ok and type(d)=="table" then aplicar(d) end
 end
end)
souMestre=player:GetAttribute("NexoraPapel")=="Mestre"
log("V4.2 pronta - clique em Fic para abrir/fechar")
