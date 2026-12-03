-- Nexora Tabletop V3.5 oficial
-- LocalScript | StarterPlayer > StarterPlayerScripts | MapGui
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local UIS=game:GetService("UserInputService")
local Run=game:GetService("RunService")
local p=Players.LocalPlayer
local pg=p:WaitForChild("PlayerGui")
local rem=RS:WaitForChild("OrdemRemotes",25)
local get=rem and rem:WaitForChild("MapasDados",15)
if not get or not get:IsA("RemoteFunction") then warn("[Nexora] Instale MapServer V3.5.");return end
local C={bg=Color3.fromRGB(8,11,22),card=Color3.fromRGB(23,33,58),white=Color3.fromRGB(232,240,255),cyan=Color3.fromRGB(110,170,195)}
local function make(cl,props,parent)
 local o=Instance.new(cl);for k,v in pairs(props or {}) do o[k]=v end;o.Parent=parent;return o
end
local function round(o) make("UICorner",{CornerRadius=UDim.new(0,8)},o) end
local function button(parent,name,text,pos,size,fn)
 local o=make("TextButton",{Name=name,Text=text,Position=pos,Size=size,BackgroundColor3=C.card,TextColor3=C.white,TextSize=12,TextWrapped=true,Font=Enum.Font.GothamMedium,BorderSizePixel=0,ZIndex=3},parent)
 round(o);o.Activated:Connect(fn);return o
end
local old=pg:FindFirstChild("NexoraMapGui");if old then old:Destroy() end
local gui=make("ScreenGui",{Name="NexoraMapGui",ResetOnSpawn=false,IgnoreGuiInset=true,DisplayOrder=435,ZIndexBehavior=Enum.ZIndexBehavior.Sibling},pg)
local board=make("Frame",{Name="BoardMap",AnchorPoint=Vector2.new(0,.5),Position=UDim2.new(0,12,.5,0),Size=UDim2.fromOffset(650,430),BackgroundColor3=C.bg,BorderSizePixel=0,Visible=false,Active=true,ClipsDescendants=true},gui);round(board)
make("UIStroke",{Color=C.cyan,Thickness=1.5},board)
local scale=make("UIScale",{Scale=1},board)
make("TextLabel",{Name="TituloMap",Position=UDim2.fromOffset(12,6),Size=UDim2.new(1,-58,0,28),Text="MAP — WORKSPACE / MAPAS",TextTruncate=Enum.TextTruncate.AtEnd,TextColor3=C.cyan,TextSize=16,Font=Enum.Font.GothamBold,TextXAlignment=Enum.TextXAlignment.Left,BackgroundTransparency=1},board)
local path=make("TextLabel",{Name="CaminhoMap",Position=UDim2.fromOffset(12,42),Size=UDim2.new(1,-24,0,34),Text="Workspace / Mapas",TextColor3=C.white,TextSize=12,TextWrapped=true,TextTruncate=Enum.TextTruncate.AtEnd,TextXAlignment=Enum.TextXAlignment.Left,BackgroundTransparency=1},board)
local status=make("TextLabel",{Name="StatusMap",Position=UDim2.new(0,12,1,-30),Size=UDim2.new(1,-24,0,24),Text="",TextColor3=C.cyan,TextSize=11,TextWrapped=true,BackgroundTransparency=1},board)
local list=make("ScrollingFrame",{Name="ListaMap",Position=UDim2.fromOffset(12,120),Size=UDim2.new(.62,-18,1,-160),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=5,AutomaticCanvasSize=Enum.AutomaticSize.Y,CanvasSize=UDim2.fromOffset(0,0)},board)
make("UIListLayout",{Padding=UDim.new(0,5),SortOrder=Enum.SortOrder.LayoutOrder},list)
local props=make("ScrollingFrame",{Name="PropriedadesMap",Position=UDim2.new(.62,0,0,120),Size=UDim2.new(.38,-12,1,-160),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=4,AutomaticCanvasSize=Enum.AutomaticSize.Y,CanvasSize=UDim2.fromOffset(0,0)},board)
make("UIListLayout",{Padding=UDim.new(0,6),SortOrder=Enum.SortOrder.LayoutOrder},props)
local data={id="root",itens={}}
local busy=false
local alive=true
local generation=0
local open=function() end
local fetch=function() end
local function clear(container)
 for _,o in ipairs(container:GetChildren()) do if o:IsA("GuiObject") then o:Destroy() end end
end
local function render()
 clear(list);clear(props)
 local names={"Workspace"};for _,c in ipairs(data.caminho or {}) do table.insert(names,c.nome) end
 path.Text=table.concat(names," / ")
 for i,item in ipairs(data.itens or {}) do
  local entry=item
  local prefix=entry.filhos>0 and "> " or "· "
  local b=button(list,"MapItem_"..entry.id,prefix..entry.nome.." ["..entry.classe.."]",UDim2.fromOffset(0,0),UDim2.new(1,-6,0,40),function() fetch(entry.id,0) end)
  b.TextXAlignment=Enum.TextXAlignment.Left;b.LayoutOrder=i
 end
 if #(data.itens or {})==0 then
  make("TextLabel",{Text="Sem objetos neste nível",Size=UDim2.new(1,-6,0,40),TextColor3=C.white,TextWrapped=true,TextSize=12,BackgroundTransparency=1},list)
 end
 if data.offset and data.offset>0 then local b=button(list,"MapAnterior","Página anterior",UDim2.fromOffset(0,0),UDim2.new(1,-6,0,38),function() fetch(data.id,math.max(0,data.offset-150)) end);b.LayoutOrder=151 end
 if data.proxima then local b=button(list,"MapProxima","Próxima página",UDim2.fromOffset(0,0),UDim2.new(1,-6,0,38),function() fetch(data.id,data.proxima) end);b.LayoutOrder=152 end
 for i,d in ipairs(data.propriedades or {}) do
  make("TextLabel",{Name="MapProp_"..i,LayoutOrder=i,Text=d.campo..":\n"..d.valor,Size=UDim2.new(1,-5,0,0),AutomaticSize=Enum.AutomaticSize.Y,TextColor3=C.white,TextSize=12,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,BackgroundTransparency=1},props)
 end
 status.Text=tostring(data.total or 0).." objetos neste nível • somente leitura"
end
fetch=function(node,offset,silent)
 if busy or not alive or not board.Visible then return end
 busy=true;local request=generation
 if not silent then status.Text="Carregando..." end
 task.spawn(function()
  local ok,d=pcall(function() return get:InvokeServer(node or "root",offset or 0) end)
  busy=false
  if not alive or request~=generation or not board.Visible then return end
  if not ok or type(d)~="table" then status.Text="Falha de comunicação. Use Atualizar.";return end
  if d.erro then
   status.Text=d.erro
   if d.removido then data={id="root",itens={}};task.delay(.2,function() fetch("root",0) end) end
   return
  end
  -- Keep scrolling during polling; user navigation resets the list.
  local scroll=list.CanvasPosition
  data=d;render()
  if silent then list.CanvasPosition=scroll else list.CanvasPosition=Vector2.new(0,0) end
 end)
end
button(board,"FecharMap","X",UDim2.new(1,-40,0,8),UDim2.fromOffset(28,28),function() open(false) end)
button(board,"RaizMap","Mapas",UDim2.fromOffset(12,82),UDim2.new(1/3,-16,0,30),function() fetch("root",0) end)
button(board,"VoltarMap","Voltar",UDim2.new(1/3,4,0,82),UDim2.new(1/3,-16,0,30),function() fetch(data.parent or "root",0) end)
button(board,"AtualizarMap","Atualizar",UDim2.new(2/3,-4,0,82),UDim2.new(1/3,-8,0,30),function() fetch(data.id or "root",data.offset or 0) end)
local icon=button(gui,"BotaoMap","Map",UDim2.new(1,-14,0,338),UDim2.fromOffset(54,54),function() open(not board.Visible) end)
icon.AnchorPoint=Vector2.new(1,0);icon.ZIndex=10
local function layout()
 local cam=workspace.CurrentCamera;local vp=cam and cam.ViewportSize or Vector2.new(1280,720)
 local compact=vp.X<900 or vp.Y<620
 local side=compact and 38 or 54
 icon.Size=UDim2.fromOffset(side,side);icon.Position=UDim2.new(1,-(compact and 10 or 14),0,(compact and 12 or 18)+5*(side+10))
 -- Layout reflows rather than shrinking desktop text to unreadable phone size.
 local w=math.min(650,math.max(280,vp.X-76));local h=math.min(430,math.max(220,vp.Y-124))
 board.Size=UDim2.fromOffset(w,h);scale.Scale=math.min(1,(vp.X-24)/w,(vp.Y-124)/h)
 icon.Visible=p:GetAttribute("NexoraPapel")=="Mestre"
 if not icon.Visible then board.Visible=false;generation=generation+1 end
end
open=function(value)
 if value==false then board.Visible=false;generation=generation+1;return end
 if p:GetAttribute("NexoraPapel")~="Mestre" then return end
 if _G.Nexora_FecharBoards then _G.Nexora_FecharBoards("mapas") end
 board.Visible=true;generation=generation+1
 fetch(data.id or "root",data.offset or 0)
end
_G.Nexora_MapAbrir=open
layout();p:GetAttributeChangedSignal("NexoraPapel"):Connect(layout)
local cameraConnection
local function bindCamera()
 if cameraConnection then cameraConnection:Disconnect() end
 if workspace.CurrentCamera then cameraConnection=workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(layout) end
 layout()
end
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindCamera);bindCamera()
UIS.InputBegan:Connect(function(input,processed) if not processed and input.KeyCode==Enum.KeyCode.Escape and board.Visible then open(false) end end)
local elapsed=0
local poll=Run.Heartbeat:Connect(function(dt)
 if not board.Visible then elapsed=0;return end
 elapsed=elapsed+dt
 if elapsed>=2 then elapsed=0;fetch(data.id or "root",data.offset or 0,true) end
end)
script.Destroying:Connect(function()
 alive=false;poll:Disconnect();if cameraConnection then cameraConnection:Disconnect() end
 if _G.Nexora_MapAbrir==open then _G.Nexora_MapAbrir=nil end
end)
