-- Nexora V1.2 Oficial 5.2.1 | lobby enxuto, tela cheia, 3 abas
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local Http=game:GetService("HttpService")
local Tween=game:GetService("TweenService")
local Social=game:GetService("SocialService")
local UIS=game:GetService("UserInputService")
local p=Players.LocalPlayer
local pg=p:WaitForChild("PlayerGui")
local boot=os.clock()
while not RS:GetAttribute("NexoraPlace") and os.clock()-boot<12 do task.wait(.1) end
if RS:GetAttribute("NexoraPlace")=="mesa" then return end
local old=pg:FindFirstChild("NexoraLobbyGui");if old then old:Destroy() end
local oldBg=pg:FindFirstChild("NexoraLobbyBackground");if oldBg then oldBg:Destroy() end
local COR={fundo=Color3.fromRGB(9,8,16),painel=Color3.fromRGB(17,15,30),card=Color3.fromRGB(25,22,44),
 borda=Color3.fromRGB(66,54,112),ciano=Color3.fromRGB(178,120,255),branco=Color3.fromRGB(240,236,255),
 fraco=Color3.fromRGB(160,150,196),ruim=Color3.fromRGB(255,96,120),ok=Color3.fromRGB(70,214,160)}
local touch=UIS.TouchEnabled and not UIS.KeyboardEnabled
local H=touch and 48 or 40
local content
local function create(class,props,parent)
 local o=Instance.new(class)
 if parent and parent==content and o:IsA("GuiObject") then props.LayoutOrder=#parent:GetChildren()+1 end
 -- Campos e botoes de modais ficam na camada do painel, nunca sob a sombra.
 if o:IsA("GuiObject") and parent and parent:IsA("GuiObject") and props.ZIndex==nil then
  props.ZIndex=parent.ZIndex
 end
 for k,v in pairs(props) do o[k]=v end;o.Parent=parent;return o
end
local function style(o,borda)
 create("UICorner",{CornerRadius=UDim.new(0,10)},o)
 create("UIStroke",{Color=borda or COR.borda,Thickness=1,ApplyStrokeMode=Enum.ApplyStrokeMode.Border},o)
end
local function label(parent,text,height,color,size)
 return create("TextLabel",{Size=UDim2.new(1,0,0,height or 24),Text=text,TextSize=size or (touch and 15 or 14),TextWrapped=true,
  TextXAlignment=Enum.TextXAlignment.Left,Font=Enum.Font.GothamMedium,TextColor3=color or COR.branco,BackgroundTransparency=1},parent)
end
local function button(parent,text,fn,kind)
 local bg=kind=="primary" and Color3.fromRGB(86,58,150) or (kind=="danger" and Color3.fromRGB(88,22,38) or COR.card)
 local b=create("TextButton",{Size=UDim2.new(1,0,0,H),Text=text,TextSize=touch and 15 or 14,Font=Enum.Font.GothamBold,
  TextColor3=kind=="danger" and COR.ruim or COR.branco,BackgroundColor3=bg,AutoButtonColor=false},parent)
 style(b,kind=="primary" and COR.ciano or (kind=="danger" and COR.ruim or COR.borda))
 b.Activated:Connect(fn)
 b.MouseEnter:Connect(function() Tween:Create(b,TweenInfo.new(.12),{BackgroundColor3=Color3.fromRGB(26,38,66)}):Play() end)
 b.MouseLeave:Connect(function() Tween:Create(b,TweenInfo.new(.12),{BackgroundColor3=bg}):Play() end)
 return b
end
local function box(parent,placeholder,text)
 local b=create("TextBox",{Size=UDim2.new(1,0,0,H+2),PlaceholderText=placeholder,Text=text or "",ClearTextOnFocus=false,
  TextSize=touch and 15 or 14,Font=Enum.Font.GothamMedium,TextColor3=COR.branco,PlaceholderColor3=COR.fraco,
  BackgroundColor3=COR.card,TextXAlignment=Enum.TextXAlignment.Left},parent)
 create("UIPadding",{PaddingLeft=UDim.new(0,12),PaddingRight=UDim.new(0,12)},b);style(b);return b
end
-- Fundo cobre TODOS os pixels; controles ficam na area segura do Roblox.
local backdrop=create("ScreenGui",{Name="NexoraLobbyBackground",ResetOnSpawn=false,DisplayOrder=999,IgnoreGuiInset=true,
 ScreenInsets=Enum.ScreenInsets.None,ClipToDeviceSafeArea=false},pg)
create("Frame",{Name="FundoTelaInteira",Size=UDim2.fromScale(1,1),Position=UDim2.fromScale(0,0),
 BackgroundColor3=COR.fundo,BorderSizePixel=0},backdrop)
local gui=create("ScreenGui",{Name="NexoraLobbyGui",ResetOnSpawn=false,DisplayOrder=1000,IgnoreGuiInset=false,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,
 ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets},pg)
local root=create("Frame",{Size=UDim2.fromScale(1,1),BackgroundColor3=COR.fundo,BorderSizePixel=0},gui)
local header=create("Frame",{Size=UDim2.new(1,0,0,58),BackgroundColor3=COR.painel,BorderSizePixel=0},root)
create("Frame",{Size=UDim2.new(1,0,0,1),Position=UDim2.new(0,0,1,-1),BackgroundColor3=COR.borda,BorderSizePixel=0},header)
local marca=create("TextLabel",{Position=UDim2.fromOffset(16,9),Size=UDim2.new(0,150,0,24),Text="NEXORA",TextSize=touch and 20 or 19,
 Font=Enum.Font.GothamBold,TextColor3=COR.ciano,BackgroundTransparency=1,TextXAlignment=Enum.TextXAlignment.Left},header)
local sub=create("TextLabel",{Position=UDim2.fromOffset(16,32),Size=UDim2.new(0,190,0,16),Text="Mesas persistentes",TextSize=11,
 Font=Enum.Font.GothamMedium,TextColor3=COR.fraco,BackgroundTransparency=1,TextXAlignment=Enum.TextXAlignment.Left},header)
sub.Visible=not touch
local pill=create("TextLabel",{AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-16,0.5,0),Size=UDim2.new(0.46,-16,0,26),Text="Conectando…",
 TextSize=11,Font=Enum.Font.GothamMedium,TextColor3=COR.fraco,BackgroundColor3=COR.card,TextTruncate=Enum.TextTruncate.AtEnd},header)
create("UICorner",{CornerRadius=UDim.new(1,0)},pill)
local tabs=create("Frame",{Position=UDim2.fromOffset(0,58),Size=UDim2.new(1,0,0,H+14),BackgroundTransparency=1},root)
local tabGrid=create("UIGridLayout",{CellSize=UDim2.new(1/3,-8,0,H),CellPadding=UDim2.fromOffset(8,0),FillDirectionMaxCells=3,
 SortOrder=Enum.SortOrder.LayoutOrder,HorizontalAlignment=Enum.HorizontalAlignment.Center},tabs)
create("UIPadding",{PaddingLeft=UDim.new(0,10),PaddingRight=UDim.new(0,10),PaddingTop=UDim.new(0,7)},tabs)
content=create("ScrollingFrame",{AnchorPoint=Vector2.new(0.5,0),Position=UDim2.new(0.5,0,0,58+H+18),Size=UDim2.new(1,-20,1,-(58+H+18)-10),
 BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=4,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,
 ScrollingDirection=Enum.ScrollingDirection.Y},root)
create("UIListLayout",{Padding=UDim.new(0,10),SortOrder=Enum.SortOrder.LayoutOrder},content)
create("UIPadding",{PaddingTop=UDim.new(0,8),PaddingBottom=UDim.new(0,24),PaddingLeft=UDim.new(0,4),PaddingRight=UDim.new(0,4)},content)
local modal=create("Frame",{Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.new(0,0,0),BackgroundTransparency=.55,Name="ModalLobby",Visible=false,ZIndex=60,Active=false},root)
local modalBackdrop=create("TextButton",{Name="FecharModalFundo",Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Text="",AutoButtonColor=false,ZIndex=60},modal)
local sheet=create("ScrollingFrame",{Name="PainelModalLobby",Active=true,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.new(.92,0,0,300),BackgroundColor3=COR.painel,ZIndex=61,AutomaticCanvasSize=Enum.AutomaticSize.Y,CanvasSize=UDim2.new(),ScrollBarThickness=4,ScrollingDirection=Enum.ScrollingDirection.Y,BorderSizePixel=0},modal)
create("UISizeConstraint",{MaxSize=Vector2.new(460,520)},sheet)
style(sheet,COR.ciano)
local sheetList=create("UIListLayout",{Padding=UDim.new(0,9),SortOrder=Enum.SortOrder.LayoutOrder},sheet)
create("UIPadding",{PaddingTop=UDim.new(0,16),PaddingBottom=UDim.new(0,16),PaddingLeft=UDim.new(0,16),PaddingRight=UDim.new(0,16)},sheet)
local busy=false;local remote,notice;local selected=nil;local tab="salas"
local errorMessage=create("TextButton",{AnchorPoint=Vector2.new(.5,1),Position=UDim2.new(.5,0,1,-12),Size=UDim2.new(.94,0,0,88),
 Text="",TextSize=13,TextWrapped=true,Font=Enum.Font.GothamMedium,TextColor3=COR.ruim,BackgroundColor3=COR.painel,ZIndex=55,Visible=false},root)
style(errorMessage,COR.ruim)
errorMessage.Activated:Connect(function() errorMessage.Visible=false end)
local function status(text,bad)
 errorMessage.Text=text.."\n(toque para fechar)";errorMessage.Visible=bad==true
 pill.Text=text;pill.TextColor3=bad and COR.ruim or COR.ok
 pill.Size=UDim2.new(0.46,-16,0,26)
end
local function call(action,a)
 if not remote then status("Servidor indisponível",true);return nil end
 if busy then return nil end
 busy=true;status("Carregando…")
 local finished=false;local ok,r
 task.spawn(function()
  ok,r=pcall(function() return remote:InvokeServer(action,a or {}) end)
  finished=true
 end)
 local deadline=os.clock()+20
 while not finished and os.clock()<deadline and gui.Parent do task.wait(.1) end
 busy=false
 if not finished then
  status("O servidor demorou a responder. Tente a aba novamente e confira o console do servidor.",true)
  return nil -- resposta atrasada nao altera a tela de um pedido novo
 end
 if not ok or type(r)~="table" then status("Falha de conexão",true);return nil end
 if r.erro then status(tostring(r.erro),true);return nil end
 status(r.mensagem or "Pronto");return r
end
local function clearContent() for _,o in ipairs(content:GetChildren()) do if o:IsA("GuiObject") then o:Destroy() end end end
local function closeModal() modal.Visible=false;for _,o in ipairs(sheet:GetChildren()) do if o:IsA("GuiObject") then o:Destroy() end end end
local function openModal(titulo,altura)
 for _,o in ipairs(sheet:GetChildren()) do if o:IsA("GuiObject") then o:Destroy() end end
 sheet.Size=UDim2.new(.92,0,.88,0);sheet.CanvasPosition=Vector2.new(0,0)
 label(sheet,titulo,26,COR.ciano,13).LayoutOrder=0
 modal.Visible=true
 return sheet
end
local function section(text)
 label(content,text,22,COR.fraco,12)
end
local function entrar(a)
 local d=call("entrar",a)
 if d and d.conectando then status("Conectando à mesa…")
  task.delay(120,function() if gui.Parent then status("Se ainda está no lobby, tente entrar novamente.",true) end end) end
end
local manage,showCampanhas,pintarAbas
local function roomCard(r,mode)
 local card=create("Frame",{Size=UDim2.new(1,-2,0,touch and 126 or 112),BackgroundColor3=COR.card,LayoutOrder=#content:GetChildren()+1},content)
 card:SetAttribute("SalaId",r.id);style(card)
 create("TextLabel",{Position=UDim2.fromOffset(12,8),Size=UDim2.new(1,-24,0,24),Text=r.nome,TextSize=touch and 15 or 14,
  Font=Enum.Font.GothamBold,TextColor3=COR.branco,TextXAlignment=Enum.TextXAlignment.Left,
  TextTruncate=Enum.TextTruncate.AtEnd,BackgroundTransparency=1},card)
 local presenca=r.online~=nil and (r.online.."/"..r.capacidade) or "—/"..r.capacidade
 create("TextLabel",{Position=UDim2.fromOffset(12,33),Size=UDim2.new(1,-24,0,32),Text="Mestre: "..tostring(r.donoNome).."  •  "..presenca.."  •  "..tostring(r.visibilidade)..(r.sistema and ("  •  "..tostring(r.sistema)) or ""),
  TextSize=11,Font=Enum.Font.GothamMedium,TextColor3=COR.fraco,TextXAlignment=Enum.TextXAlignment.Left,TextWrapped=true,BackgroundTransparency=1},card)
 local y=UDim2.new(0,12,1,-(H+10))
 local cheia=r.online~=nil and r.online>=r.capacidade
 if r.dono==p.UserId then
  local a=button(card,"Abrir",function() entrar({id=r.id}) end,"primary");a.Position=y;a.Size=UDim2.new(.48,-18,0,H)
  local b=button(card,"Gerenciar",function() manage(r) end);b.Position=UDim2.new(.52,6,1,-(H+10));b.Size=UDim2.new(.48,-18,0,H)
 else
  local a=button(card,cheia and "Sala cheia" or "Entrar",function() if not cheia then entrar({id=r.id}) else status("Sala cheia",true) end end,"primary")
  a.Position=y;a.Size=UDim2.new(1,-24,0,H)
 end
 return card
end
local function showSalas()
 clearContent()
 local d=call("publicas");if not d then return end
 local top=create("Frame",{Size=UDim2.new(1,-2,0,touch and 124 or 112),BackgroundColor3=COR.card,LayoutOrder=0},content);style(top,COR.ciano)
 label(top,"Criar uma mesa",26,COR.branco,16).Position=UDim2.fromOffset(14,10)
 label(top,"Crie a mesa e escolha o sistema (ficha).",20,COR.fraco,12).Position=UDim2.fromOffset(14,36)
 local b=button(top,"Criar mesa",function()
  local s=openModal("CRIAR MESA",touch and 470 or 430)
  local nome=box(s,"Nome da mesa");nome.LayoutOrder=1
  local cap=box(s,"Vagas (1 a 12, contando você)","12");cap.LayoutOrder=2
  -- V1.2: clicar em "Sistema" abre as opcoes (Ordem Paranormal 1 / Ficha Universal).
  local sistemas={{id="ordem_paranormal_1",nome="Ordem Paranormal 1"},{id="ficha_universal",nome="Ficha Universal"}}
  local resp=call("sistemas")
  if resp and type(resp.sistemas)=="table" and #resp.sistemas>0 then sistemas=resp.sistemas end
  local sistema=nil
  local rotuloSis="Sistema: (selecione)"
  local menuSis
  local btnSis
  local function pintarSis()
   btnSis.Text=rotuloSis..(menuSis and menuSis.Visible and "  ▲" or "  ▼")
   if menuSis then menuSis.Size=UDim2.new(1,0,0,menuSis.Visible and (#sistemas*H+6) or 0) end
  end
  btnSis=button(s,"Sistema: (selecione)  ▼",function()
   menuSis.Visible=not menuSis.Visible
   pintarSis()
  end);btnSis.LayoutOrder=3
  menuSis=create("Frame",{Size=UDim2.new(1,0,0,0),BackgroundColor3=COR.painel,Visible=false,LayoutOrder=4},s)
  style(menuSis)
  local ops={}
  local function pintarOps()
   for id,bt in pairs(ops) do
    local sel=id==sistema
    bt.BackgroundColor3=sel and Color3.fromRGB(86,58,150) or COR.card
    local st=bt:FindFirstChildOfClass("UIStroke");if st then st.Color=sel and COR.ciano or COR.borda end
   end
  end
  for k,sis in ipairs(sistemas) do
   local id,nomeSis=sis.id,sis.nome
   local bt=button(menuSis,nomeSis,function()
    sistema=id;rotuloSis="Sistema: "..nomeSis;menuSis.Visible=false;pintarSis();pintarOps()
   end)
   bt.Size=UDim2.new(1,-8,0,H-2);bt.Position=UDim2.fromOffset(4,4+(k-1)*H);bt.ZIndex=4
   ops[id]=bt
  end
  pintarOps()
  local ordem=5
  local vis="Pública"
  local vb
  vb=button(s,"Visibilidade: Pública",function() vis=vis=="Pública" and "Privada" or "Pública";vb.Text="Visibilidade: "..vis end);vb.LayoutOrder=ordem;ordem=ordem+1
  button(s,"Criar",function()
   if not sistema then status("Selecione o Sistema (ficha) da mesa.",true);return end
   local d2=call("criar",{nome=nome.Text,visibilidade=vis,capacidade=tonumber(cap.Text),sistema=sistema})
   if d2 and d2.sala then closeModal();selected=d2.sala;tab="campanhas";pintarAbas();showCampanhas() end
  end,"primary").LayoutOrder=ordem;ordem=ordem+1
  button(s,"Cancelar",closeModal).LayoutOrder=ordem
 end,"primary")
 b.Position=UDim2.fromOffset(14,touch and 62 or 58);b.Size=UDim2.new(.5,-20,0,H-2)
 local codigo=button(top,"Entrar por código",function()
  local s=openModal("ENTRAR POR CÓDIGO",200)
  local campo=box(s,"Código da mesa");campo.LayoutOrder=1
  button(s,"Entrar",function() local texto=campo.Text;closeModal();entrar({codigo=texto}) end,"primary").LayoutOrder=2
  button(s,"Cancelar",closeModal).LayoutOrder=3
 end)
 codigo.Position=UDim2.new(.5,6,0,touch and 62 or 58);codigo.Size=UDim2.new(.5,-20,0,H-2)
 local count=0
 for _,r in ipairs(d.salas) do
  count=count+1;r.__ordem=count;roomCard(r,"publica")
 end
 if count==0 then label(content,"Nenhuma mesa pública agora. Crie a sua.",44,COR.fraco) end
 local more
 local function nextPage()
  local page=call("publicas",{mais=true});if not page then return end
  if more then more:Destroy();more=nil end
  for _,r in ipairs(page.salas) do count=count+1;roomCard(r,"publica") end
  if page.mais then more=button(content,"Ver mais salas",nextPage) end
 end
 if d.mais then more=button(content,"Ver mais salas",nextPage) end
end
local function showConvites()
 clearContent()
 local d=call("convites");if not d then return end
 if #d.convites==0 then label(content,"Você não tem convites no momento.",50,COR.fraco);return end
 for i,v in ipairs(d.convites) do
  local card=create("Frame",{Size=UDim2.new(1,-2,0,touch and 118 or 106),BackgroundColor3=COR.card,LayoutOrder=i},content);style(card)
  local titulo=label(card,v.nome,24,COR.branco,15);titulo.Position=UDim2.fromOffset(12,8);titulo.Size=UDim2.new(1,-24,0,24);titulo.TextWrapped=false;titulo.TextTruncate=Enum.TextTruncate.AtEnd
  label(card,"Convite de "..tostring(v.donoNome),20,COR.fraco,12).Position=UDim2.fromOffset(12,34)
  local a=button(card,"Entrar",function() entrar({id=v.id,convite=v.token}) end,"primary")
  a.Position=UDim2.new(0,12,1,-(H+10));a.Size=UDim2.new(.58,-16,0,H)
  local b=button(card,"Recusar",function() if call("recusar",{token=v.token}) then showConvites() end end)
  b.Position=UDim2.new(.62,6,1,-(H+10));b.Size=UDim2.new(.38,-16,0,H)
 end
end
local function bloco(titulo,lista)
 section(titulo)
 if #lista==0 then label(content,"Nada aqui ainda.",34,COR.fraco,12);return end
 for i,r in ipairs(lista) do r.__ordem=i;roomCard(r,"campanha") end
end
showCampanhas=function()
 clearContent()
 local d=call("minhas");if not d then return end
 local rows=d.salas
 local mestre,jogador={},{}
 for _,r in ipairs(rows) do
  if r.dono==p.UserId then mestre[#mestre+1]=r else jogador[#jogador+1]=r end
 end
 bloco("COMO MESTRE",mestre)
 bloco("COMO PARTICIPANTE",jogador)
 local more
 local function nextPage()
  local page=call("minhas",{mais=true});if not page then return end
  for _,r in ipairs(page.salas) do rows[#rows+1]=r end
  clearContent();mestre={};jogador={}
  for _,r in ipairs(rows) do if r.dono==p.UserId then mestre[#mestre+1]=r else jogador[#jogador+1]=r end end
  bloco("COMO MESTRE",mestre);bloco("COMO PARTICIPANTE",jogador)
  if page.mais then more=button(content,"Ver mais campanhas",nextPage) end
 end
 if d.mais then more=button(content,"Ver mais campanhas",nextPage) end
end
manage=function(r)
 local s=openModal(r.nome,330)
 label(s,"Mestre: "..tostring(r.donoNome).."  •  "..tostring(r.visibilidade).."  •  até "..tostring(r.capacidade),22,COR.fraco,12).LayoutOrder=1
 if r.codigo then
  local code=box(s,"Selecione e copie o código",r.codigo);code.LayoutOrder=2
  code.FocusLost:Connect(function() if code.Parent then code.Text=r.codigo end end)
 end
 button(s,"Entrar na mesa",function() closeModal();entrar({id=r.id}) end,"primary").LayoutOrder=4
 button(s,"Convidar amigos",function()
  local d=call("amigos");if not d then return end
  local s2=openModal("CONVIDAR AMIGOS",touch and 420 or 380)
  if #d.amigos==0 then label(s2,"Nenhum amigo disponível.",40,COR.fraco).LayoutOrder=1 end
  local n=0
  local more,close
  local appendFriends
  appendFriends=function(page)
  if more then more:Destroy();more=nil end
  if close then close:Destroy();close=nil end
  for _,f in ipairs(page.amigos) do n=n+1
   local linha=create("Frame",{Size=UDim2.new(1,0,0,H+4),BackgroundColor3=COR.card,LayoutOrder=n},s2);style(linha)
   local nomeAmigo=label(linha,f.nome,20,COR.branco,13);nomeAmigo.Position=UDim2.fromOffset(10,4);nomeAmigo.Size=UDim2.new(1,-124,0,28);nomeAmigo.TextWrapped=false;nomeAmigo.TextTruncate=Enum.TextTruncate.AtEnd
   local conv=button(linha,"Convidar",function()
    local res=call("convidar",{id=r.id,userId=f.id})
    if res then
     task.spawn(function()
      local ok,can=pcall(function() return Social:CanSendGameInviteAsync(p) end)
      if ok and can then
       local opt=Instance.new("ExperienceInviteOptions")
       opt.InviteUser=res.recipient
       opt.LaunchData=Http:JSONEncode({nexoraInvite=res.token})
       pcall(function() Social:PromptGameInvite(p,opt) end)
      end
     end)
     status("Convite salvo para "..f.nome)
    end
   end,"primary")
   conv.Position=UDim2.new(1,-104,0,2);conv.Size=UDim2.fromOffset(94,H-2)
  end
  if page.mais then
   more=button(s2,"Mais amigos",function()
    local nextPage=call("amigos",{mais=true});if nextPage then appendFriends(nextPage) end
   end);more.LayoutOrder=n+1
  end
  close=button(s2,"Fechar",closeModal);close.LayoutOrder=n+2
  end
  appendFriends(d)
 end).LayoutOrder=5
 if r.dono==p.UserId then
  button(s,"Excluir mesa",function()
   local s2=openModal("EXCLUIR MESA",190)
   label(s2,"A mesa sai das listas e ninguém mais entra. Fichas e cenas já salvas não são apagadas.",46,COR.fraco,12).LayoutOrder=1
   button(s2,"Excluir agora",function()
    if call("excluir",{id=r.id}) then closeModal();selected=nil;tab="campanhas";pintarAbas();showCampanhas() end
   end,"danger").LayoutOrder=2
   button(s2,"Cancelar",closeModal).LayoutOrder=3
  end,"danger").LayoutOrder=6
 end
 button(s,"Participantes / revogar acesso",function()
  local s2=openModal("GERENCIAR ACESSO",230)
  label(s2,"Revoga o acesso e os convites deste jogador para esta mesa.",40,COR.fraco,12).LayoutOrder=1
  local campo=box(s2,"UserId do participante");campo.LayoutOrder=2
  button(s2,"Revogar acesso",function() call("revogar",{id=r.id,userId=tonumber(campo.Text)}) end,"danger").LayoutOrder=3
  button(s2,"Voltar",function() manage(r) end).LayoutOrder=4
 end).LayoutOrder=7
 button(s,"Fechar",closeModal).LayoutOrder=8
end
local function show()
 clearContent()
 if tab=="convites" then showConvites() elseif tab=="campanhas" then showCampanhas() else showSalas() end
end
local botoes={}
pintarAbas=function()
 for nome,b in pairs(botoes) do
  local ativo=nome==tab
  b.BackgroundColor3=ativo and Color3.fromRGB(0,64,88) or COR.card
  b.TextColor3=ativo and COR.ciano or COR.fraco
 end
end
for i,t in ipairs({{"salas","Salas"},{"convites","Convites"},{"campanhas","Campanhas"}}) do
 local b=button(tabs,t[2],function() tab=t[1];pintarAbas();show() end)
 b.LayoutOrder=i;botoes[t[1]]=b
end
pintarAbas()
-- Fechar pelo fundo: nao usar coordenadas de toque nem InputBegan no pai.
-- Assim o clique que abre o formulario nao o fecha e os campos recebem input.
modalBackdrop.Activated:Connect(closeModal)
local rem=RS:WaitForChild("NexoraLobbyRemotes",30)
if not rem then status("Lobby não configurado",true);return end
remote=rem:WaitForChild("Control",10);notice=rem:WaitForChild("Aviso",10)
if notice then notice.OnClientEvent:Connect(function(d) status(tostring(d.erro or d.mensagem or "Pronto"),d.erro~=nil) end) end
show()
