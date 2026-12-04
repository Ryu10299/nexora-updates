-- Nexora V4.6 | visual azul-escuro/preto da base preservado
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local Http=game:GetService("HttpService")
local Tween=game:GetService("TweenService")
local Social=game:GetService("SocialService")
local p=Players.LocalPlayer
local pg=p:WaitForChild("PlayerGui")
local boot=os.clock()
while not RS:GetAttribute("NexoraPlace") and os.clock()-boot<12 do task.wait(.1) end
if RS:GetAttribute("NexoraPlace")=="mesa" then return end
local old=pg:FindFirstChild("NexoraLobbyGui");if old then old:Destroy() end
local gui=Instance.new("ScreenGui");gui.Name="NexoraLobbyGui";gui.ResetOnSpawn=false;gui.DisplayOrder=1000;gui.Parent=pg
local COR={fundo=Color3.fromRGB(8,11,22),painel=Color3.fromRGB(13,19,34),card=Color3.fromRGB(18,26,46),
 borda=Color3.fromRGB(42,62,104),ciano=Color3.fromRGB(0,224,255),branco=Color3.fromRGB(232,240,255),fraco=Color3.fromRGB(140,160,196),ruim=Color3.fromRGB(255,84,112)}
local function create(class,props,parent)
 local o=Instance.new(class);for k,v in pairs(props) do o[k]=v end;o.Parent=parent;return o
end
local function style(o)
 create("UICorner",{CornerRadius=UDim.new(0,8)},o)
 create("UIStroke",{Color=COR.borda,Thickness=1,ApplyStrokeMode=Enum.ApplyStrokeMode.Border},o)
end
local function label(parent,text,height,color)
 return create("TextLabel",{Size=UDim2.new(1,0,0,height or 26),Text=text,TextSize=14,TextWrapped=true,
  TextXAlignment=Enum.TextXAlignment.Left,Font=Enum.Font.GothamMedium,TextColor3=color or COR.branco,BackgroundTransparency=1},parent)
end
local function button(parent,text,fn)
 local b=create("TextButton",{Size=UDim2.new(1,0,0,40),Text=text,TextSize=14,Font=Enum.Font.GothamBold,
  TextColor3=COR.branco,BackgroundColor3=COR.card,AutoButtonColor=false},parent);style(b)
 b.Activated:Connect(fn)
 b.MouseEnter:Connect(function() Tween:Create(b,TweenInfo.new(.15),{BackgroundColor3=Color3.fromRGB(24,34,60)}):Play() end)
 b.MouseLeave:Connect(function() Tween:Create(b,TweenInfo.new(.15),{BackgroundColor3=COR.card}):Play() end)
 return b
end
local function box(parent,placeholder,text)
 local b=create("TextBox",{Size=UDim2.new(1,0,0,42),PlaceholderText=placeholder,Text=text or "",ClearTextOnFocus=false,
  TextSize=14,Font=Enum.Font.GothamMedium,TextColor3=COR.branco,PlaceholderColor3=COR.fraco,BackgroundColor3=COR.card},parent)
 style(b);return b
end
local background=create("Frame",{Size=UDim2.fromScale(1,1),BackgroundColor3=COR.fundo,BorderSizePixel=0},gui)
local header=label(background,"NEXORA  /  MESAS PERSISTENTES",32,COR.ciano);header.Position=UDim2.fromOffset(16,10);header.Size=UDim2.new(1,-32,0,32)
local status=label(background,"Carregando lobby…",42,COR.fraco);status.Position=UDim2.new(0,16,1,-46);status.Size=UDim2.new(1,-32,0,42)
local nav=create("Frame",{BackgroundTransparency=1,Position=UDim2.fromOffset(16,52),Size=UDim2.new(1,-32,0,88)},background)
local navGrid=create("UIGridLayout",{CellSize=UDim2.new(.25,-6,0,38),CellPadding=UDim2.fromOffset(8,8),SortOrder=Enum.SortOrder.LayoutOrder},nav)
local sidebar=create("ScrollingFrame",{BackgroundColor3=COR.painel,BorderSizePixel=0,ScrollBarThickness=4,AutomaticCanvasSize=Enum.AutomaticSize.Y,CanvasSize=UDim2.new()},background);style(sidebar)
local main=create("ScrollingFrame",{BackgroundColor3=COR.painel,BorderSizePixel=0,ScrollBarThickness=4,AutomaticCanvasSize=Enum.AutomaticSize.Y,CanvasSize=UDim2.new()},background);style(main)
local function layout(parent)
 create("UIPadding",{PaddingTop=UDim.new(0,12),PaddingBottom=UDim.new(0,12),PaddingLeft=UDim.new(0,12),PaddingRight=UDim.new(0,12)},parent)
 create("UIListLayout",{Padding=UDim.new(0,10),SortOrder=Enum.SortOrder.LayoutOrder},parent)
end
layout(sidebar);layout(main)
local function clear(parent)
 for _,o in ipairs(parent:GetChildren()) do if o:IsA("GuiObject") then o:Destroy() end end
end
local function message(s,bad) status.Text=s;status.TextColor3=bad and COR.ruim or COR.fraco end
local remote,notice
local busy=false
local function call(action,a)
 if not remote then message("Servidor de lobby indisponível. Configure as places e tente reconectar.",true);return nil end
 if busy then message("Aguarde o pedido atual.");return nil end
 busy=true;message("Carregando…")
 local ok,r=pcall(function() return remote:InvokeServer(action,a or {}) end);busy=false
 if not ok or type(r)~="table" then message("Falha de conexão. Tente novamente.",true);return nil end
 if r.erro then message(r.erro,true);return nil end
 message(r.mensagem or "Pronto.");return r
end
local selectedRoom=nil;local tab="publicas";local compact=false
local refreshMine,show
local function join(a)
 local d=call("entrar",a)
 if d and d.conectando then
  message("Conectando à mesa… Se falhar, você poderá tentar novamente.")
  task.delay(125,function() if gui.Parent then message("Se você ainda está no lobby, a conexão expirou. Use Entrar novamente.") end end)
 end
end
local function roomCard(parent,r)
 local card=create("Frame",{Size=UDim2.new(1,-2,0,178),BackgroundColor3=COR.card},parent);style(card)
 local title=label(card,r.nome,32,COR.branco);title.Position=UDim2.fromOffset(10,8);title.Size=UDim2.new(1,-20,0,32)
 local present=r.online==nil and "presença indisponível" or (r.online.." / "..r.capacidade.." online")
 local detail=label(card,r.sistema.."  •  "..r.visibilidade.."\nMestre: "..tostring(r.donoNome).."\n"..present.."  •  "..tostring(r.participantes or 1).." vinculados",65,COR.fraco)
 detail.Position=UDim2.fromOffset(10,43);detail.Size=UDim2.new(1,-20,0,65)
 local b=button(card,(r.online and r.online>=r.capacidade) and "Sala cheia" or "Entrar",function() join({id=r.id}) end)
 b.Position=UDim2.new(0,10,1,-48);b.Size=UDim2.new(.5,-15,0,38)
 local select=button(card,r.dono==p.UserId and "Gerenciar" or "Selecionar",function()
  selectedRoom=r;message("Mesa selecionada: "..r.nome)
  if r.dono==p.UserId then show("gerenciar") end
 end)
 select.Position=UDim2.new(.5,5,1,-48);select.Size=UDim2.new(.5,-15,0,38)
 return card
end
local function renderRooms(parent,rows,append)
 if not append then clear(parent) end
 if #rows==0 and not append then label(parent,"Nenhuma mesa nesta lista.",44,COR.fraco) end
 for _,r in ipairs(rows) do
  local duplicate=false
  for _,o in ipairs(parent:GetChildren()) do if o:GetAttribute("SalaId")==r.id then duplicate=true end end
  if not duplicate then local card=roomCard(parent,r);card:SetAttribute("SalaId",r.id) end
 end
end
refreshMine=function(append)
 local d=call("minhas",{mais=append==true});if not d then return end
 renderRooms(sidebar,d.salas,append)
 for _,o in ipairs(sidebar:GetChildren()) do if o.Name=="Mais" then o:Destroy() end end
 if d.mais then local b=button(sidebar,"Mais mesas",function() refreshMine(true) end);b.Name="Mais" end
end
local function formCreate()
 clear(main);label(main,"CRIAR SALA",30,COR.ciano)
 local name=box(main,"Nome da sua mesa");name.LayoutOrder=1
 local visibility="Pública";local capacity=box(main,"Capacidade: 1 a 12, incluindo você","12");capacity.LayoutOrder=2
 
 local vis
 vis=button(main,"Visibilidade: Pública",function() visibility=visibility=="Pública" and "Privada" or "Pública";vis.Text="Visibilidade: "..visibility end);vis.LayoutOrder=3
 local system=nil;local element=nil;local elementArea=create("Frame",{Size=UDim2.new(1,0,0,256),BackgroundTransparency=1,Visible=false},main);layout(elementArea)
 local sys
 sys=button(main,"Sistema: selecionar Ordem Paranormal 1",function()
  system="ordem_paranormal_1";sys.Text="Sistema: Ordem Paranormal 1";elementArea.Visible=true
 end)
 sys.LayoutOrder=4;elementArea.LayoutOrder=5
 label(elementArea,"Elemento da SUA ficha (não da mesa)",30,COR.fraco)
 local elems={};for _,e in ipairs({"Morte","Sangue","Conhecimento","Energia"}) do
  elems[e]=button(elementArea,e,function() element=e;for n,b in pairs(elems) do b.Text=(n==e and "✓ " or "")..n end end)
 end
 local createButton=button(main,"Criar e salvar sala",function()
  if not system or not element then message("Selecione o sistema e o elemento da sua ficha.",true);return end
  local d=call("criar",{nome=name.Text,visibilidade=visibility,capacidade=tonumber(capacity.Text),sistema=system,elemento=element})
  if d and d.sala then selectedRoom=d.sala;show("gerenciar");refreshMine(false) end
 end);createButton.LayoutOrder=6
 label(main,"A única ficha disponível é Ordem Paranormal 1. O papel de Mestre é atribuído pelo servidor ao dono.",56,COR.fraco).LayoutOrder=7
end
local function friends(append)
 local d=call("amigos",{mais=append==true});if not d then return end
 if not append then clear(main);label(main,"AMIGOS DO ROBLOX",30,COR.ciano) end
 if #d.amigos==0 then label(main,"Nenhum amigo disponível nesta página.",40,COR.fraco) end
 for _,f in ipairs(d.amigos) do
  local avail=f.online==true and "online" or "disponibilidade não informada"
  button(main,f.nome.."  /  "..avail.."  •  Convidar",function()
   if not selectedRoom or selectedRoom.dono~=p.UserId then message("Selecione uma mesa sua em Minhas mesas antes de convidar.",true);return end
   local result=call("convidar",{id=selectedRoom.id,userId=f.id})
   if result then
    task.spawn(function()
     local ok,can=pcall(function() return Social:CanSendGameInviteAsync(p) end)
     if ok and can then
      local options=Instance.new("ExperienceInviteOptions")
      options.InviteUser=result.recipient
      options.LaunchData=Http:JSONEncode({nexoraInvite=result.token})
      pcall(function() Social:PromptGameInvite(p,options) end)
     end
    end)
   end
  end)
 end
 if d.mais then button(main,"Mais amigos",function() friends(true) end) end
end
show=function(newTab)
 tab=newTab or tab
 if tab=="minhas" then
  if compact then sidebar.Visible=true;main.Visible=false end
  refreshMine(false);return
 end
 if compact then sidebar.Visible=false;main.Visible=true end
 if tab=="criar" then formCreate();return end
 if tab=="amigos" then friends(false);return end
 clear(main)
 if tab=="codigo" then
  label(main,"ENTRAR POR CÓDIGO",30,COR.ciano)
  local code=box(main,"Código de 16 caracteres")
  button(main,"Entrar",function() join({codigo=code.Text}) end)
  label(main,"O código não é a credencial do servidor reservado. Não compartilhe códigos de mesas privadas publicamente.",65,COR.fraco)
 elseif tab=="publicas" then
  local function page(append)
   local d=call("publicas",{mais=append==true});if not d then return end
   renderRooms(main,d.salas,append)
   for _,o in ipairs(main:GetChildren()) do if o.Name=="Mais" then o:Destroy() end end
   if d.mais then local b=button(main,"Mais salas públicas",function() page(true) end);b.Name="Mais" end
  end
  page(false)
 elseif tab=="privadas" then
  local d=call("minhas");if not d then return end
  local rows={};for _,r in ipairs(d.salas) do if r.visibilidade=="Privada" then rows[#rows+1]=r end end
  renderRooms(main,rows,false)
  if d.mais then button(main,"Ver todas em Minhas mesas",function() show("minhas") end) end
 elseif tab=="convites" then
  local d=call("convites");if not d then return end
  label(main,"CONVITES RECEBIDOS",30,COR.ciano)
  if #d.convites==0 then label(main,"Nenhum convite ativo.",40,COR.fraco) end
  for _,v in ipairs(d.convites) do
   label(main,v.nome.."  •  Mestre: "..v.donoNome,44)
   button(main,"Aceitar e entrar",function() join({id=v.id,convite=v.token}) end)
   button(main,"Recusar",function() if call("recusar",{token=v.token}) then show("convites") end end)
  end
 elseif tab=="gerenciar" and selectedRoom then
  roomCard(main,selectedRoom)
  if selectedRoom.codigo then box(main,"Código da sua mesa",selectedRoom.codigo) end
  button(main,"Convidar amigos",function() show("amigos") end)
  if selectedRoom.dono==p.UserId then
   local uid=box(main,"UserId para revogar acesso")
   button(main,"Revogar acesso deste participante",function() call("revogar",{id=selectedRoom.id,userId=tonumber(uid.Text)}) end)
  end
 end
end
for i,t in ipairs({{"Criar sala","criar"},{"Entrar por código","codigo"},{"Salas públicas","publicas"},{"Minhas mesas","minhas"},{"Privadas autorizadas","privadas"},{"Amigos","amigos"},{"Convites","convites"},{"Atualizar","publicas"}}) do
 local b=button(nav,t[1],function() show(t[2]) end);b.LayoutOrder=i
end
local function resize()
 local vp=workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280,720)
 compact=vp.X<760
 main.Position=compact and UDim2.fromOffset(16,150) or UDim2.fromOffset(324,150)
 main.Size=compact and UDim2.new(1,-32,1,-202) or UDim2.new(1,-340,1,-202)
 sidebar.Position=UDim2.fromOffset(16,150)
 sidebar.Size=compact and UDim2.new(1,-32,1,-202) or UDim2.new(0,292,1,-202)
 sidebar.Visible=not compact or tab=="minhas";main.Visible=not compact or tab~="minhas"
 for _,b in ipairs(nav:GetChildren()) do if b:IsA("TextButton") then b.TextSize=compact and 10 or 13 end end
end
resize()
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
 if workspace.CurrentCamera then workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(resize) end;resize()
end)
if workspace.CurrentCamera then workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(resize) end
local rem=RS:WaitForChild("NexoraLobbyRemotes",30)
if not rem then message("Lobby não inicializado. Configure NexoraConfig e instale o pacote Lobby na place inicial.",true);return end
remote=rem:WaitForChild("Control",10);notice=rem:WaitForChild("Aviso",10)
if not remote then message("Servidor indisponível.",true);return end
if notice then notice.OnClientEvent:Connect(function(d) message(d.erro or d.mensagem or "Pronto.",d.erro~=nil) end) end
refreshMine(false);show("publicas")
