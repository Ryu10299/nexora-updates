-- Nao inicializa ficha/controles no lobby, mesmo em instalacao incorreta.
local NexoraRS=game:GetService("ReplicatedStorage")
local NexoraPlayer=game:GetService("Players").LocalPlayer
local NexoraStart=os.clock()
while not NexoraRS:GetAttribute("NexoraPlace") and os.clock()-NexoraStart<30 do task.wait(.1) end
if NexoraRS:GetAttribute("NexoraPlace")~="mesa" then return end
while not NexoraPlayer:GetAttribute("NexoraSalaPronta") and os.clock()-NexoraStart<180 do task.wait(.1) end
if not NexoraPlayer:GetAttribute("NexoraSalaPronta") then return end
-- Nexora V1.2 Oficial 5.2.1 | LocalScript MapGui em StarterPlayerScripts
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local UIS=game:GetService("UserInputService")
local p=Players.LocalPlayer
local pg=p:WaitForChild("PlayerGui")
local rem=RS:WaitForChild("OrdemRemotes",25)
local get=rem and rem:WaitForChild("MapasDados",15)
local control=rem and rem:WaitForChild("MapasControl",15)
local events=rem and rem:WaitForChild("MapasAviso",15)
if not get or not control or not events then warn("[Nexora] Instale MapServer e CenaRegras V4.2.");return end
local C={bg=Color3.fromRGB(9,8,16),card=Color3.fromRGB(33,29,58),white=Color3.fromRGB(240,236,255),cyan=Color3.fromRGB(170,130,240),red=Color3.fromRGB(210,75,90)}
local function make(cl,props,parent) local o=Instance.new(cl);for k,v in pairs(props or {}) do o[k]=v end;o.Parent=parent;return o end
local function round(o) make("UICorner",{CornerRadius=UDim.new(0,8)},o) end
local function button(parent,name,text,pos,size,fn,z)
 local o=make("TextButton",{Name=name,Text=text,Position=pos,Size=size,BackgroundColor3=C.card,TextColor3=C.white,TextSize=13,TextWrapped=true,Font=Enum.Font.GothamMedium,BorderSizePixel=0,ZIndex=z or 3},parent)
 round(o);o.Activated:Connect(fn);return o
end
local oldModal=pg:FindFirstChild("NexoraMapModalGui");if oldModal then oldModal:Destroy() end
local modalGui=make("ScreenGui",{Name="NexoraMapModalGui",ResetOnSpawn=false,IgnoreGuiInset=true,DisplayOrder=600,ZIndexBehavior=Enum.ZIndexBehavior.Sibling},pg)
local old=pg:FindFirstChild("NexoraMapGui");if old then old:Destroy() end
local gui=make("ScreenGui",{Name="NexoraMapGui",ResetOnSpawn=false,IgnoreGuiInset=true,DisplayOrder=435,ZIndexBehavior=Enum.ZIndexBehavior.Sibling},pg)
local board=make("Frame",{Name="BoardMap",AnchorPoint=Vector2.new(0,.5),Position=UDim2.new(0,12,.5,0),Size=UDim2.fromOffset(380,470),BackgroundColor3=C.bg,BorderSizePixel=0,Visible=false,Active=true,ClipsDescendants=true},gui);round(board)
make("UIStroke",{Color=C.cyan,Thickness=1.5},board)
local scale=make("UIScale",{Scale=1},board)
make("TextLabel",{Name="TituloMap",Position=UDim2.fromOffset(12,7),Size=UDim2.new(1,-200,0,26),Text="MAPA",TextColor3=C.cyan,TextSize=16,Font=Enum.Font.GothamBold,TextXAlignment=Enum.TextXAlignment.Left,BackgroundTransparency=1},board)
-- Secao 1: MAPAS (places chamadas Mesa, Mesa 2, Mesa 3...)
make("TextLabel",{Name="RotuloMapas",Position=UDim2.fromOffset(12,36),Size=UDim2.new(1,-24,0,16),Text="MAPAS · PLACES MESA (sala inteira)",TextColor3=C.white,TextSize=11,Font=Enum.Font.GothamBold,TextTransparency=.15,TextXAlignment=Enum.TextXAlignment.Left,BackgroundTransparency=1},board)
local mapsBar=make("ScrollingFrame",{Name="MapasBarra",Position=UDim2.fromOffset(12,56),Size=UDim2.new(1,-24,0,32),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=3,AutomaticCanvasSize=Enum.AutomaticSize.X,CanvasSize=UDim2.fromOffset(0,0),ScrollingDirection=Enum.ScrollingDirection.X,ClipsDescendants=true},board)
make("UIListLayout",{Padding=UDim.new(0,6),FillDirection=Enum.FillDirection.Horizontal,SortOrder=Enum.SortOrder.LayoutOrder,VerticalAlignment=Enum.VerticalAlignment.Center},mapsBar)
-- Secao 2: CENAS (pastas salvas deste usuario neste mapa)
make("TextLabel",{Name="RotuloCenas",Position=UDim2.fromOffset(12,94),Size=UDim2.new(1,-24,0,16),Text="CENAS · MINHAS PASTAS",TextColor3=C.white,TextSize=11,Font=Enum.Font.GothamBold,TextTransparency=.15,TextXAlignment=Enum.TextXAlignment.Left,BackgroundTransparency=1},board)
local search=make("TextBox",{Name="PesquisarMap",Position=UDim2.fromOffset(12,114),Size=UDim2.new(1,-24,0,32),Text="",PlaceholderText="Pesquisar pastas e objetos",ClearTextOnFocus=false,TextColor3=C.white,TextSize=13,BackgroundColor3=C.card,BorderSizePixel=0},board);round(search)
local list=make("ScrollingFrame",{Name="ArvoreMap",Position=UDim2.fromOffset(12,152),Size=UDim2.new(1,-24,1,-250),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=5,AutomaticCanvasSize=Enum.AutomaticSize.Y,CanvasSize=UDim2.fromOffset(0,0),ClipsDescendants=true},board)
make("UIListLayout",{Padding=UDim.new(0,4),SortOrder=Enum.SortOrder.LayoutOrder},list)
local status=make("TextLabel",{Name="StatusMap",Position=UDim2.new(0,12,1,-94),Size=UDim2.new(1,-24,0,38),Text="",TextColor3=C.cyan,TextSize=12,TextWrapped=true,BackgroundTransparency=1},board)
local data={pastas={},mapas={}};local selected=nil;local expanded={};local busy=false;local modal=nil;local request=0
local render=function() end
local open=function() end
local invoke=function() end
local function closeModal() if modal then modal:Destroy() end;modal=nil end
local function box(title,body)
 closeModal()
 modal=make("TextButton",{Name="ModalMapa",Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.new(0,0,0),BackgroundTransparency=.4,Text="",AutoButtonColor=false,ZIndex=90},modalGui)
 local panel=make("Frame",{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.new(1,-24,0,230),BackgroundColor3=C.bg,BorderSizePixel=0,ZIndex=91},modal);round(panel)
 make("UISizeConstraint",{MaxSize=Vector2.new(400,230)},panel)
 make("TextLabel",{Position=UDim2.fromOffset(14,12),Size=UDim2.new(1,-28,0,38),Text=title,TextColor3=C.cyan,TextSize=18,Font=Enum.Font.GothamBold,BackgroundTransparency=1,ZIndex=92},panel)
 make("TextLabel",{Position=UDim2.fromOffset(14,56),Size=UDim2.new(1,-28,0,90),Text=body,TextColor3=C.white,TextSize=14,TextWrapped=true,BackgroundTransparency=1,ZIndex=92},panel)
 return panel
end
local function confirm(title,body,fn)
 local panel=box(title,body)
 button(panel,"AceitarMapa","Aceitar",UDim2.new(0,14,1,-58),UDim2.new(.5,-21,0,42),function() if busy then return end;closeModal();fn() end,92)
 button(panel,"RecusarMapa","Recusar",UDim2.new(.5,7,1,-58),UDim2.new(.5,-21,0,42),function() closeModal() end,92)
end
invoke=function(action,arg)
 if busy then return end
 busy=true;status.Text="Processando..."
 task.spawn(function()
  local ok,d=pcall(function() return control:InvokeServer(action,arg) end)
  busy=false
  if not ok or type(d)~="table" then status.Text="Falha de comunicação.";return end
  if d.erro then
   status.Text=d.erro;warn("[Nexora Map] "..tostring(d.erro))
   local panel=box("Operação não concluída",d.erro)
   button(panel,"FecharErroMapa","Fechar",UDim2.new(0,14,1,-58),UDim2.new(1,-28,0,42),closeModal,92)
   return
  end
  data=d
  if d.criado then selected=d.criado end
  if action=="salvar" and selected then expanded[selected]=true end
  render()
  status.Text=action=="irMapa" and ("Viajando para "..tostring(d.nome or "o mapa").."…") or action=="salvar" and "Cena salva na nuvem." or action=="carregar" and "Cena carregada — colisões preservadas." or action=="apagarCena" and "Place limpa; pastas salvas preservadas." or "Pronto."
 end)
end
local function folderClick(f)
 selected=f.id;render()
 if not f.salva then status.Text="Pasta selecionada. Use Salvar para guardar a cena atual.";return end
 confirm("Carregar mapa","Carregar “"..f.nome.."”? A cena atual será substituída. Salve antes se quiser preservá-la.",function() invoke("carregar",{id=f.id}) end)
end
local function desenharMapas()
 for _,o in ipairs(mapsBar:GetChildren()) do if o:IsA("GuiObject") then o:Destroy() end end
 for i,m in ipairs(data.mapas or {}) do
  local atual=m.atual==true
  local b=make("TextButton",{Name="MapaPlace_"..tostring(m.placeId),LayoutOrder=i,Size=UDim2.fromOffset(0,26),AutomaticSize=Enum.AutomaticSize.X,Text=m.nome,TextSize=12,Font=Enum.Font.GothamBold,TextColor3=atual and C.bg or C.white,BackgroundColor3=atual and C.cyan or C.card,BorderSizePixel=0,AutoButtonColor=false},mapsBar)
  round(b)
  local pad=make("UIPadding",{PaddingLeft=UDim.new(0,10),PaddingRight=UDim.new(0,10)},b)
  if not atual then
   b.Activated:Connect(function()
    if busy then return end
    confirm("Ir para "..m.nome,"A sala inteira (ate "..tostring(12).." jogadores) sera teleportada para “"..m.nome.."”. A cena atual e salva antes de sair.",function() invoke("irMapa",{placeId=m.placeId}) end)
   end)
  end
 end
  if #(data.mapas or {})==0 then
  make("TextLabel",{LayoutOrder=1,Size=UDim2.fromOffset(240,26),Text="Nenhuma place chamada Mesa, Mesa 2...",TextColor3=C.white,TextSize=12,BackgroundTransparency=1,TextXAlignment=Enum.TextXAlignment.Left},mapsBar)
 end
end
render=function()
 desenharMapas()
 for _,o in ipairs(list:GetChildren()) do if o:IsA("GuiObject") then o:Destroy() end end
 if selected then local exists=false;for _,f in ipairs(data.pastas or {}) do if f.id==selected then exists=true;break end end;if not exists then selected=nil end end
 local query=search.Text:lower();local byId={};local children={}
 for _,f in ipairs(data.pastas or {}) do byId[f.id]=f;local parent=f.parent or "root";children[parent]=children[parent] or {};table.insert(children[parent],f) end
 for _,c in pairs(children) do table.sort(c,function(a,b) return a.nome:lower()<b.nome:lower() end) end
 local order=0
 local function matches(f)
  if query=="" or f.nome:lower():find(query,1,true) then return true end
  for _,item in ipairs(f.itens or {}) do if item.nome:lower():find(query,1,true) or item.tipo:lower():find(query,1,true) then return true end end
  for _,child in ipairs(children[f.id] or {}) do if matches(child) then return true end end
  return false
 end
 local function row(name,depth)
  order=order+1
  local o=make("Frame",{Name=name,LayoutOrder=order,Size=UDim2.new(1,-6,0,40),BackgroundColor3=C.card,BackgroundTransparency=.45,BorderSizePixel=0},list);round(o)
  return o,math.min(depth*14,84)
 end
 local visited={}
 local function draw(parent,depth)
  if depth>60 then return end
  for _,f in ipairs(children[parent] or {}) do if not visited[f.id] and matches(f) then
   visited[f.id]=true
   local entry=f;local line,indent=row("PastaCena_"..f.id,depth)
   if selected==f.id then make("UIStroke",{Color=C.cyan,Thickness=1,Transparency=.3},line) end
   local arrow=button(line,"SetaCena_"..f.id,expanded[f.id] and "v" or ">",UDim2.fromOffset(indent,0),UDim2.fromOffset(40,40),function() expanded[entry.id]=not expanded[entry.id];render() end)
   local name=button(line,"NomeCena_"..f.id,f.nome..(f.salva and "  • salva" or ""),UDim2.fromOffset(indent+42,0),UDim2.new(1,-indent-44,0,40),function() folderClick(entry) end)
   name.TextXAlignment=Enum.TextXAlignment.Left;name.TextTruncate=Enum.TextTruncate.AtEnd;name.TextWrapped=false;name.BackgroundColor3=selected==f.id and Color3.fromRGB(34,67,92) or C.card
   if expanded[f.id] or query~="" then
    if f.salva then
     local scene,off=row("CenaSalva_"..f.id,depth+1)
     local b=button(scene,"CarregarCena_"..f.id,"Cena salva ("..tostring(#(f.itens or {})).." objetos)",UDim2.fromOffset(off+12,0),UDim2.new(1,-off-14,0,40),function() folderClick(entry) end)
     b.TextXAlignment=Enum.TextXAlignment.Left
    end
    draw(f.id,depth+1)
    for _,item in ipairs(f.itens or {}) do
     if query=="" or f.nome:lower():find(query,1,true) or item.nome:lower():find(query,1,true) or item.tipo:lower():find(query,1,true) then
      local r,offset=row("ConteudoCena",depth+1)
      make("TextLabel",{Position=UDim2.fromOffset(offset+12,0),Size=UDim2.new(1,-offset-14,0,40),Text=item.nome.."  ["..item.tipo.."]",TextColor3=C.white,TextSize=12,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,BackgroundTransparency=1},r)
     end
    end
   end
  end end
 end
 draw("root",0)
 if order==0 then make("TextLabel",{Text=query~="" and "Nenhum resultado" or "Nenhuma pasta. Use + Pasta.",Size=UDim2.new(1,-6,0,48),TextColor3=C.white,TextSize=13,TextWrapped=true,BackgroundTransparency=1},list) end
end
local function newFolder()
 local panel=box("Criar pasta","")
 local field=make("TextBox",{Name="NomeNovaPasta",Position=UDim2.fromOffset(14,106),Size=UDim2.new(1,-28,0,38),Text="",ClearTextOnFocus=false,PlaceholderText="Nome",TextColor3=C.white,TextSize=14,BackgroundColor3=C.card,BorderSizePixel=0,ZIndex=92},panel);round(field)
 button(panel,"CriarPastaMapa","Criar",UDim2.new(0,14,1,-58),UDim2.new(.5,-21,0,42),function() if busy then return end;local name=field.Text;closeModal();invoke("criar",{nome=name,parent=selected}) end,92)
 button(panel,"CancelarPastaMapa","Cancelar",UDim2.new(.5,7,1,-58),UDim2.new(.5,-21,0,42),closeModal,92)
end
button(board,"RaizMap","Raiz",UDim2.new(1,-116,0,8),UDim2.fromOffset(62,28),function() selected=nil;render();status.Text="Raiz: novas pastas serão criadas aqui." end)
button(board,"AdicionarMapa","+ Mapa",UDim2.new(1,-190,0,8),UDim2.fromOffset(70,28),function()
 local panel=box("Adicionar Mesa (place)","Informe o ID numerico da place chamada Mesa 2, Mesa 3... da mesma experiencia (com o pacote instalado).")
 local field=make("TextBox",{Name="IdNovaMesa",Position=UDim2.fromOffset(14,106),Size=UDim2.new(1,-28,0,38),Text="",ClearTextOnFocus=false,PlaceholderText="ID da place (somente numeros)",TextColor3=C.white,TextSize=14,BackgroundColor3=C.card,BorderSizePixel=0,ZIndex=92},panel);round(field)
 button(panel,"ConfirmarNovaMesa","Adicionar",UDim2.new(0,14,1,-58),UDim2.new(.5,-21,0,42),function() if busy then return end;local id=field.Text;closeModal();invoke("adicionarMapa",{placeId=id}) end,92)
 button(panel,"CancelarNovaMesa","Cancelar",UDim2.new(.5,7,1,-58),UDim2.new(.5,-21,0,42),closeModal,92)
end,4)
button(board,"FecharMap","X",UDim2.new(1,-40,0,8),UDim2.fromOffset(28,28),function() open(false) end)
local footer={
 {"SalvarMapa","Salvar",function() if not selected then status.Text="Crie ou selecione uma pasta primeiro.";return end;invoke("salvar",{id=selected}) end},
 {"ApagarCenaMapa","Apagar",function() confirm("Apagar cena atual","Apaga os objetos da cena atual. As pastas salvas ficam intactas.",function() invoke("apagarCena",{}) end) end},
 {"AdicionarPastaMapa","+ Pasta",newFolder},
 {"ExcluirPastaMapa","− Pasta",function() if not selected then status.Text="Selecione uma pasta primeiro.";return end;local id=selected;confirm("Excluir pasta","Exclui esta pasta, suas subpastas e cenas salvas. A cena atual não será apagada.",function() invoke("excluir",{id=id});selected=nil end) end},
}
for i,item in ipairs(footer) do button(board,item[1],item[2],UDim2.new((i-1)/4,12-(i-1)*3,1,-50),UDim2.new(.25,-15,0,40),item[3]) end
local icon=button(gui,"BotaoMap","Map",UDim2.new(1,-14,0,338),UDim2.fromOffset(54,54),function() open(not board.Visible) end);icon.AnchorPoint=Vector2.new(1,0);icon.ZIndex=10
local function layout()
 local vp=workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280,720)
 local compact=vp.X<900 or vp.Y<620;local side=compact and 38 or 54
 icon.Size=UDim2.fromOffset(side,side);icon.Position=UDim2.new(1,-(compact and 10 or 14),0,(compact and 12 or 18)+5*(side+10))
 local w=math.min(380,math.max(280,vp.X-76));local h=math.min(470,math.max(240,vp.Y-124))
 board.Size=UDim2.fromOffset(w,h);scale.Scale=math.min(1,(vp.X-24)/w,(vp.Y-124)/h)
 icon.Visible=p:GetAttribute("NexoraPapel")=="Mestre"
 if not icon.Visible then board.Visible=false;closeModal() end
end
open=function(value)
 if value==false then board.Visible=false;closeModal();request=request+1;return end
 if p:GetAttribute("NexoraPapel")~="Mestre" then return end
 if _G.Nexora_FecharBoards then _G.Nexora_FecharBoards("mapas") end
 board.Visible=true;request=request+1;local seq=request
 task.spawn(function()
  local ok,d=pcall(function() return get:InvokeServer() end)
  if seq~=request or not board.Visible then return end
  if not ok or type(d)~="table" then status.Text="Falha ao ler pastas.";return end
  if d.erro then status.Text=d.erro;return end
  data=d;render();status.Text="Mapa: "..tostring(d.mapaNome or "").." — pastas de "..p.Name
 end)
end
_G.Nexora_MapAbrir=open
search:GetPropertyChangedSignal("Text"):Connect(render)
p:GetAttributeChangedSignal("NexoraPapel"):Connect(layout)
if workspace.CurrentCamera then workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(layout) end
layout()
UIS.InputBegan:Connect(function(input,processed) if not processed and input.KeyCode==Enum.KeyCode.Escape then if modal then closeModal() elseif board.Visible then open(false) end end end)
events.OnClientEvent:Connect(function(d)
 if type(d)~="table" then return end
 if d.tipo=="inicio" then _G.Nexora_CenaCarregando=true;status.Text="Carregando "..tostring(d.nome).."..."
 elseif d.tipo=="progresso" then status.Text="Carregando: "..tostring(d.atual).." / "..tostring(d.total)
 elseif d.tipo=="fim" then _G.Nexora_CenaCarregando=false;status.Text=d.ok and "Cena carregada." or (d.erro or "Falha ao carregar.") end
end)
script.Destroying:Connect(function() request=request+1;_G.Nexora_CenaCarregando=false;if _G.Nexora_MapAbrir==open then _G.Nexora_MapAbrir=nil end end)
