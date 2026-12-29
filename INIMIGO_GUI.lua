-- Nao inicializa ficha/controles no lobby, mesmo em instalacao incorreta.
local NexoraRS=game:GetService("ReplicatedStorage")
local NexoraPlayer=game:GetService("Players").LocalPlayer
local NexoraStart=os.clock()
while not NexoraRS:GetAttribute("NexoraPlace") and os.clock()-NexoraStart<30 do task.wait(.1) end
if NexoraRS:GetAttribute("NexoraPlace")~="mesa" then return end
while not NexoraPlayer:GetAttribute("NexoraSalaPronta") and os.clock()-NexoraStart<180 do task.wait(.1) end
if not NexoraPlayer:GetAttribute("NexoraSalaPronta") then return end
-- Nexora Tabletop V4.2
-- TIPO: LocalScript | ONDE: StarterPlayer > StarterPlayerScripts | NOME: InimigoGui
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local UIS=game:GetService("UserInputService")
local p=Players.LocalPlayer
local pg=p:WaitForChild("PlayerGui")
local mod=RS:WaitForChild("FichaRegras",10)
if not mod or not mod:IsA("ModuleScript") then warn("[Nexora] InimigoGui: instale o ModuleScript FichaRegras.");return end
local okR,R=pcall(require,mod)
if not okR or type(R)~="table" or type(R.coresInimigo)~="table" then warn("[Nexora] InimigoGui: FichaRegras invalido/desatualizado.");return end
local rem=RS:WaitForChild("OrdemRemotes",25)
if not rem then warn("[Nexora] InimigoGui: FichaServer indisponivel.");return end
local get=rem:WaitForChild("InimigosDados",10)
local control=rem:WaitForChild("InimigosControl",10)
if not get or not get:IsA("RemoteFunction") or not control or not control:IsA("RemoteFunction") then warn("[Nexora] InimigoGui: atualize FichaServer para V4.2.");return end
local C={bg=Color3.fromRGB(9,8,16),panel=Color3.fromRGB(17,15,30),card=Color3.fromRGB(33,29,58),cyan=Color3.fromRGB(178,120,255),white=Color3.fromRGB(240,236,255),red=Color3.fromRGB(255,96,120)}
local function make(cl,props,parent)
 local o=Instance.new(cl)
 for k,v in pairs(props or {}) do o[k]=v end
 o.Parent=parent
 return o
end
local function round(o) make("UICorner",{CornerRadius=UDim.new(0,7)},o) end
local function btn(parent,text,pos,size,fn,z)
 local b=make("TextButton",{Text=text,Position=pos,Size=size,BackgroundColor3=C.card,TextColor3=C.white,TextSize=12,Font=Enum.Font.GothamBold,BorderSizePixel=0,AutoButtonColor=false,ZIndex=z or 2},parent)
 round(b);b.Activated:Connect(fn);return b
end
local old=pg:FindFirstChild("NexoraInimigosGui");if old then old:Destroy() end
local gui=make("ScreenGui",{Name="NexoraInimigosGui",ResetOnSpawn=false,IgnoreGuiInset=true,DisplayOrder=430,ZIndexBehavior=Enum.ZIndexBehavior.Sibling},pg)
local board=make("Frame",{Name="BoardIni",AnchorPoint=Vector2.new(0,.5),Position=UDim2.new(0,12,.5,0),Size=UDim2.fromOffset(650,430),BackgroundColor3=C.bg,BorderSizePixel=0,Visible=false},gui);round(board)
make("UIStroke",{Color=C.cyan,Thickness=1.5},board)
local scale=make("UIScale",{Scale=1},board)
make("TextLabel",{Position=UDim2.fromOffset(12,6),Size=UDim2.new(1,-50,0,28),Text="FICHAS DE INIMIGOS",TextColor3=C.cyan,Font=Enum.Font.GothamBold,TextSize=16,TextXAlignment=Enum.TextXAlignment.Left,BackgroundTransparency=1},board)
local data={pastas={},inimigos={}}
local selected=nil
local modal=nil
local modalStatus=nil
local busy=false
local refresh=function() end
local abrir=function() end
local function fecharModal() if modal then modal:Destroy() end;modal=nil;modalStatus=nil end
local status=make("TextLabel",{Position=UDim2.new(0,12,1,-27),Size=UDim2.new(1,-24,0,20),Text="",TextSize=11,TextColor3=C.red,BackgroundTransparency=1,TextWrapped=true},board)
local list=make("ScrollingFrame",{Name="ListaInimigos",Position=UDim2.fromOffset(164,84),Size=UDim2.new(1,-176,1,-116),CanvasSize=UDim2.fromOffset(0,0),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=4,BackgroundTransparency=1,BorderSizePixel=0},board)
make("UIListLayout",{Padding=UDim.new(0,6),SortOrder=Enum.SortOrder.LayoutOrder},list)
local folders=make("ScrollingFrame",{Name="PastasInimigos",Position=UDim2.fromOffset(12,84),Size=UDim2.new(0,142,1,-116),CanvasSize=UDim2.fromOffset(0,0),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=3,BackgroundTransparency=1,BorderSizePixel=0},board)
make("UIListLayout",{Padding=UDim.new(0,5),SortOrder=Enum.SortOrder.LayoutOrder},folders)
local function invoke(action,t)
 if busy then return nil end
 busy=true
 local ok,d=pcall(function() return control:InvokeServer(action,t) end)
 busy=false
 if not ok or type(d)~="table" then status.Text="Falha de comunicacao com o servidor.";if modalStatus then modalStatus.Text=status.Text end;return nil end
 if d.erro then status.Text=d.erro;if modalStatus then modalStatus.Text=d.erro end;return nil end
 data=d;status.Text="";refresh();return d
end
local function modalBox(titulo,h)
 fecharModal()
 modal=make("TextButton",{Name="ModalIni",Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.new(0,0,0),BackgroundTransparency=.35,Text="",AutoButtonColor=false,ZIndex=70},gui)
 local box=make("Frame",{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.new(1,-24,1,-24),BackgroundColor3=C.bg,BorderSizePixel=0,ZIndex=71},modal);round(box)
 make("UISizeConstraint",{MaxSize=Vector2.new(380,h)},box)
 make("TextLabel",{Position=UDim2.fromOffset(12,7),Size=UDim2.new(1,-55,0,28),Text=titulo,TextSize=15,TextColor3=C.cyan,Font=Enum.Font.GothamBold,BackgroundTransparency=1,ZIndex=72},box)
 btn(box,"X",UDim2.new(1,-36,0,7),UDim2.fromOffset(28,28),fecharModal,72)
 modalStatus=make("TextLabel",{Name="ErroInimigo",Position=UDim2.new(0,12,1,-104),Size=UDim2.new(1,-24,0,38),Text="",TextWrapped=true,TextSize=11,TextColor3=C.red,BackgroundTransparency=1,ZIndex=73},box)
 return box
end
local function textfield(parent,name,y,text)
 make("TextLabel",{Position=UDim2.fromOffset(12,y),Size=UDim2.new(1,-24,0,18),Text=name,TextSize=12,TextColor3=C.white,BackgroundTransparency=1,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=72},parent)
 local t=make("TextBox",{Position=UDim2.fromOffset(12,y+21),Size=UDim2.new(1,-24,0,30),Text=text or "",ClearTextOnFocus=false,BackgroundColor3=C.panel,TextColor3=C.white,TextSize=13,BorderSizePixel=0,ZIndex=72},parent);round(t);return t
end
local function pastaDialog(folder)
 local box=modalBox(folder and "Editar pasta" or "Criar pasta",390)
 local field=textfield(box,"Nome da pasta",42,folder and folder.nome or "")
 local color=folder and folder.cor or "Vermelho"
 local colorList=make("ScrollingFrame",{Position=UDim2.fromOffset(12,100),Size=UDim2.new(1,-24,1,-210),CanvasSize=UDim2.fromOffset(0,0),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=3,BackgroundTransparency=1,BorderSizePixel=0,ZIndex=72},box)
 make("UIGridLayout",{CellSize=UDim2.new(.5,-5,0,30),CellPadding=UDim2.fromOffset(6,6),SortOrder=Enum.SortOrder.LayoutOrder},colorList)
 local buttons={}
 local function paint()
  for n,b in pairs(buttons) do b.Text=(n==color and "✓ " or "")..n end
 end
 for i,c in ipairs(R.coresInimigo) do
  local b=btn(colorList,c.nome,UDim2.fromOffset(0,0),UDim2.fromOffset(140,30),function() color=c.nome;paint() end,73)
  b.LayoutOrder=i;b.BackgroundColor3=R.corInimigo(c.nome)
  b.TextColor3=(c.nome=="Branca" or c.nome=="Amarelo Dourado" or c.nome=="Cinza") and C.bg or C.white
  b.TextSize=11;buttons[c.nome]=b
 end
 paint()
 btn(box,"Salvar",UDim2.new(0,12,1,-60),UDim2.new(1,-24,0,26),function()
  local d=invoke(folder and "editarPasta" or "pasta",{id=folder and folder.id,nome=field.Text,cor=color})
  if d then fecharModal() end
 end,72)
 if folder then
  local b=btn(box,"Apagar pasta (fichas ficam)",UDim2.new(0,12,1,-30),UDim2.new(1,-24,0,24),function()
   local d=invoke("apagarPasta",{id=folder.id});if d then if selected==folder.id then selected=nil;refresh() end;fecharModal() end
  end,72);b.TextColor3=C.red
 end
end
local function criarInimigo()
 local box=modalBox("Criar inimigo",284)
 local nome=textfield(box,"Nome do inimigo",42,"")
 local foto=textfield(box,"ID da foto",102,"")
 btn(box,"Criar inimigo",UDim2.new(0,12,1,-38),UDim2.new(1,-24,0,30),function()
  local clean=nome.Text:match("^%s*(.-)%s*$")
  if clean=="" then modalStatus.Text="Informe o nome do inimigo.";return end
  local d=invoke("criar",{nome=clean,foto=foto.Text,pasta=selected})
  if d then fecharModal() end
 end,72)
end
local function opcoes(entry)
 local box=modalBox(entry.nome,410)
 local sc=make("ScrollingFrame",{Position=UDim2.fromOffset(12,42),Size=UDim2.new(1,-24,1,-140),CanvasSize=UDim2.fromOffset(0,0),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=3,BackgroundTransparency=1,BorderSizePixel=0,ZIndex=72},box)
 make("UIListLayout",{Padding=UDim.new(0,5),SortOrder=Enum.SortOrder.LayoutOrder},sc)
 local i=0
 local function option(label,fn,red)
  i=i+1;local b=btn(sc,label,UDim2.fromOffset(0,0),UDim2.new(1,-5,0,32),fn,73);b.LayoutOrder=i;if red then b.TextColor3=C.red end
 end
 option("Abrir ficha",function() fecharModal();if _G.Nexora_AbrirInimigo and _G.Nexora_AbrirInimigo(entry.id) then board.Visible=false else status.Text="Nao foi possivel abrir a ficha." end end)
 option("Sem pasta",function() if invoke("mover",{id=entry.id}) then fecharModal() end end)
 for _,f in ipairs(data.pastas) do option("Mover: "..f.nome,function() if invoke("mover",{id=entry.id,pasta=f.id}) then fecharModal() end end) end
 option("Apagar ficha de inimigo",function() if invoke("apagar",{id=entry.id}) then fecharModal() end end,true)
end
refresh=function()
 for _,container in ipairs({folders,list}) do for _,o in ipairs(container:GetChildren()) do if o:IsA("GuiObject") then o:Destroy() end end end
 local all=btn(folders,"TODAS",UDim2.fromOffset(0,0),UDim2.new(1,-5,0,34),function() selected=nil;refresh() end)
 all.LayoutOrder=0;all.TextColor3=selected==nil and C.cyan or C.white
 local valid=selected==nil
 for i,f in ipairs(data.pastas) do
  if f.id==selected then valid=true end
  local row=make("Frame",{Size=UDim2.new(1,-5,0,36),BackgroundColor3=R.corInimigo(f.cor),BorderSizePixel=0,LayoutOrder=i},folders);round(row)
  local b=btn(row,f.nome,UDim2.fromOffset(0,0),UDim2.new(1,-28,1,0),function() selected=f.id;refresh() end)
  b.BackgroundTransparency=1;b.TextTruncate=Enum.TextTruncate.AtEnd;b.TextColor3=(f.cor=="Branca" or f.cor=="Amarelo Dourado" or f.cor=="Cinza") and C.bg or C.white
  btn(row,"...",UDim2.new(1,-26,0,3),UDim2.fromOffset(24,30),function() pastaDialog(f) end,3)
 end
 if not valid then selected=nil end
 local count=0
 for _,entry in ipairs(data.inimigos) do
  if not selected or entry.pasta==selected then
   count=count+1
   local row=make("Frame",{Size=UDim2.new(1,-5,0,56),BackgroundColor3=C.panel,BorderSizePixel=0,LayoutOrder=count},list);round(row)
   local iconColor=C.cyan
   for _,f in ipairs(data.pastas) do if f.id==entry.pasta then iconColor=R.corInimigo(f.cor) end end
   if entry.foto and entry.foto~="" then
    make("ImageLabel",{Position=UDim2.fromOffset(6,7),Size=UDim2.fromOffset(40,40),Image=R.foto(entry.foto),ScaleType=Enum.ScaleType.Fit,BackgroundColor3=iconColor,BorderSizePixel=0},row)
   else make("TextLabel",{Position=UDim2.fromOffset(6,7),Size=UDim2.fromOffset(40,40),Text="INI",TextSize=13,Font=Enum.Font.GothamBold,TextColor3=C.white,BackgroundColor3=iconColor,BorderSizePixel=0},row) end
   local b=btn(row,entry.nome,UDim2.fromOffset(52,5),UDim2.new(1,-88,1,-10),function()
    if _G.Nexora_AbrirInimigo and _G.Nexora_AbrirInimigo(entry.id) then board.Visible=false else status.Text="Nao foi possivel abrir a ficha." end
   end)
   b.TextXAlignment=Enum.TextXAlignment.Left;b.TextTruncate=Enum.TextTruncate.AtEnd;b.BackgroundTransparency=1
   btn(row,"...",UDim2.new(1,-32,0,14),UDim2.fromOffset(26,28),function() opcoes(entry) end,3)
  end
 end
 if count==0 then make("TextLabel",{Size=UDim2.new(1,-4,0,40),Text="Nenhum inimigo nesta pasta",TextWrapped=true,TextSize=12,TextColor3=C.white,BackgroundTransparency=1},list) end
end
btn(board,"X",UDim2.new(1,-36,0,7),UDim2.fromOffset(26,26),function() board.Visible=false;fecharModal() end)
btn(board,"Criar inimigo",UDim2.fromOffset(12,42),UDim2.new(.5,-18,0,32),criarInimigo)
btn(board,"Criar pasta",UDim2.new(.5,6,0,42),UDim2.new(.5,-18,0,32),function() pastaDialog(nil) end)
local ini=btn(gui,"Ini",UDim2.new(1,-14,0,186),UDim2.fromOffset(46,46),function() abrir(not board.Visible) end,10)
ini.Name="BotaoIni";ini.AnchorPoint=Vector2.new(1,0)
local function layout()
 local cam=workspace.CurrentCamera;local vp=cam and cam.ViewportSize or Vector2.new(1280,720)
 local compact=vp.X<900 or vp.Y<620
 local lado=compact and 38 or 54;local marg=compact and 10 or 14;local topo=compact and 12 or 18
 ini.Size=UDim2.fromOffset(lado,lado);ini.Position=UDim2.new(1,-marg,0,topo+4*(lado+10))
 scale.Scale=math.min(1,(vp.X-24)/650,(vp.Y-24)/430)
 ini.Visible=p:GetAttribute("NexoraPapel")=="Mestre"
 if not ini.Visible then board.Visible=false;fecharModal() end
end
abrir=function(value)
 if p:GetAttribute("NexoraPapel")~="Mestre" then return end
 if value==false then board.Visible=false;fecharModal();return end
 local ok,d=pcall(function() return get:InvokeServer() end)
 if not ok or type(d)~="table" or d.erro then return end
 if _G.Nexora_FecharBoards then _G.Nexora_FecharBoards("inimigos") end
 data=d;board.Visible=true;refresh()
end
_G.Nexora_InimigosAbrir=abrir
layout()
p:GetAttributeChangedSignal("NexoraPapel"):Connect(layout)
if workspace.CurrentCamera then workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(layout) end
UIS.InputBegan:Connect(function(input,processed) if not processed and input.KeyCode==Enum.KeyCode.Escape and board.Visible then abrir(false) end end)
