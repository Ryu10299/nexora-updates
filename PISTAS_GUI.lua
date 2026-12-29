-- Nao inicializa ficha/controles no lobby, mesmo em instalacao incorreta.
local NexoraRS=game:GetService("ReplicatedStorage")
local NexoraPlayer=game:GetService("Players").LocalPlayer
local NexoraStart=os.clock()
while not NexoraRS:GetAttribute("NexoraPlace") and os.clock()-NexoraStart<30 do task.wait(.1) end
if NexoraRS:GetAttribute("NexoraPlace")~="mesa" then return end
while not NexoraPlayer:GetAttribute("NexoraSalaPronta") and os.clock()-NexoraStart<180 do task.wait(.1) end
if not NexoraPlayer:GetAttribute("NexoraSalaPronta") then return end
-- Nexora V1.2 Oficial 5.2.1 | LocalScript PistasGui em StarterPlayer > StarterPlayerScripts
-- O examinador usa uma copia LOCAL em WorldModel. Nenhuma rotacao e enviada ao servidor.
local Players=game:GetService("Players")
local UIS=game:GetService("UserInputService")
local CP=game:GetService("ContentProvider")
local p=Players.LocalPlayer
local pg=p:WaitForChild("PlayerGui")
local old=pg:FindFirstChild("NexoraPistasGui");if old then old:Destroy() end
local function make(c,props,parent)
 local o=Instance.new(c);for k,v in pairs(props) do o[k]=v end;o.Parent=parent;return o
end
local gui=make("ScreenGui",{Name="NexoraPistasGui",ResetOnSpawn=false,IgnoreGuiInset=true,DisplayOrder=900,ZIndexBehavior=Enum.ZIndexBehavior.Sibling},pg)
-- A biblioteca e apenas a fonte: nao desenhar copias extras no mapa.
local observed={}
local function observarBiblioteca(f)
 if (f.Name~="Pistas" and f.Name~="3DModelos") or observed[f] then return end
 observed[f]=true
 local function hide(o) if o:IsA("BasePart") then o.LocalTransparencyModifier=1 end end
 for _,o in ipairs(f:GetDescendants()) do hide(o) end
 f.DescendantAdded:Connect(hide)
end
for _,name in ipairs({"Pistas","3DModelos"}) do local lib=workspace:FindFirstChild(name);if lib then observarBiblioteca(lib) end end
workspace.ChildAdded:Connect(observarBiblioteca)
local overlay=nil
local model=nil
local camera=nil
local viewport=nil
local drag=nil
local axis="Livre"
local orient=CFrame.new()
local defaultOrient=CFrame.new()
local pivotOffset=CFrame.new()
local radius=1
local zoom=1
local generation=0
local restoreMouse=nil
local buttons={}
local cc=Color3.fromRGB(178,120,255)
local function fechar()
 generation=generation+1;drag=nil
 if overlay then overlay:Destroy() end
 overlay=nil;model=nil;viewport=nil;camera=nil;buttons={}
 _G.Nexora_PistaAberta=false
 if restoreMouse then UIS.MouseBehavior=restoreMouse.behavior;UIS.MouseIconEnabled=restoreMouse.icon;restoreMouse=nil end
end
local function render()
 if not model or not viewport or not camera then return end
 -- O centro geometrico e a origem, mesmo quando o pivot original e deslocado.
 model:PivotTo(orient*pivotOffset)
 local size=viewport.AbsoluteSize
 local aspect=math.max(.1,(size.X or 1)/math.max(1,size.Y or 1))
 local half=math.rad(camera.FieldOfView/2)
 local limiting=math.min(half,math.atan(math.tan(half)*aspect))
 local distance=(radius/math.sin(limiting))*1.12*zoom
 camera.CFrame=CFrame.lookAt(Vector3.new(0,0,math.max(.1,distance)),Vector3.new(0,0,0))
 for name,b in pairs(buttons) do b.BackgroundColor3=name==axis and Color3.fromRGB(70,50,120) or Color3.fromRGB(36,31,64) end
end
local function button(parent,name,text,x,w,fn)
 local b=make("TextButton",{Name=name,Position=UDim2.new(x,0,1,-44),Size=UDim2.new(w,-4,0,32),Text=text,TextSize=12,TextColor3=Color3.fromRGB(235,243,255),BackgroundColor3=Color3.fromRGB(36,31,64),Font=Enum.Font.GothamBold,BorderSizePixel=0,ZIndex=905},parent)
 make("UICorner",{CornerRadius=UDim.new(0,7)},b);b.Activated:Connect(fn);return b
end
local function prepararFacesPista(clone)
 for _,face in ipairs(clone:GetDescendants()) do
  if face:IsA("Decal") or face:IsA("Texture") then
   local original=face.Texture
   if type(original)=="string" and original~="" then
    task.spawn(function()
     local loaded=false
     local ok=pcall(function() CP:PreloadAsync({face},function(_,status) if status==Enum.AssetFetchStatus.Success then loaded=true end end) end)
     if not face.Parent then return end
     if not ok or not loaded then
      local num=original:match("(%d+)")
      if num then
       local fallback="rbxthumb://type=Asset&id="..num.."&w=420&h=420"
       local probe=Instance.new("ImageLabel");probe.Image=fallback
       local preview=false
       pcall(function() CP:PreloadAsync({probe},function(_,status) if status==Enum.AssetFetchStatus.Success then preview=true end end) end)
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

local function abrir(m)
 if typeof(m)~="Instance" or not m:IsA("Model") or m:GetAttribute("Pista")~=true then return false end
 local placed=workspace:FindFirstChild("OrdemPecas")
 if m.Parent~=placed then return false end
 local library=workspace:FindFirstChild("Pistas")
 local source=library and library:FindFirstChild(tostring(m:GetAttribute("TokenName") or ""))
 if not source then warn("[Nexora] Fonte da pista indisponivel.");return false end
 fechar()
 restoreMouse={behavior=UIS.MouseBehavior,icon=UIS.MouseIconEnabled}
 UIS.MouseBehavior=Enum.MouseBehavior.Default;UIS.MouseIconEnabled=true
 _G.Nexora_PistaAberta=true
 overlay=make("TextButton",{Name="ExaminadorPista",Size=UDim2.fromScale(1,1),Text="",AutoButtonColor=false,BackgroundColor3=Color3.fromRGB(4,3,10),BackgroundTransparency=.12,BorderSizePixel=0,ZIndex=901},gui)
 local box=make("Frame",{Name="PistaPainel",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.new(1,-20,1,-20),BackgroundColor3=Color3.fromRGB(9,8,16),BorderSizePixel=0,ZIndex=902},overlay)
 make("UISizeConstraint",{MaxSize=Vector2.new(1100,820)},box)
 make("UICorner",{CornerRadius=UDim.new(0,12)},box)
 make("UIStroke",{Color=cc,Thickness=1.5},box)
 make("TextLabel",{Name="NomePista",Position=UDim2.fromOffset(14,10),Size=UDim2.new(1,-70,0,26),Text=m:GetAttribute("NomeToken") or source.Name,TextTruncate=Enum.TextTruncate.AtEnd,TextSize=17,Font=Enum.Font.GothamBold,TextColor3=cc,BackgroundTransparency=1,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=904},box)
 local close=make("TextButton",{Name="FecharPista",Position=UDim2.new(1,-44,0,8),Size=UDim2.fromOffset(36,36),Text="X",TextSize=20,TextColor3=Color3.new(1,1,1),BackgroundColor3=Color3.fromRGB(36,31,64),BorderSizePixel=0,ZIndex=907},box)
 close.Activated:Connect(fechar)
 viewport=make("ViewportFrame",{Name="PistaViewport",Position=UDim2.fromOffset(10,46),Size=UDim2.new(1,-20,1,-104),BackgroundColor3=Color3.fromRGB(14,12,24),BorderSizePixel=0,Ambient=Color3.fromRGB(175,185,210),LightColor=Color3.fromRGB(255,244,225),LightDirection=Vector3.new(-1,-1,-.6),Active=true,ZIndex=903},box)
 local world=make("WorldModel",{Name="PistaMundoLocal"},viewport)
 model=source:Clone()
 prepararFacesPista(model)
 if model:IsA("BasePart") then local wrap=Instance.new("Model");model.Parent=wrap;wrap.PrimaryPart=model;model=wrap end
 for _,o in ipairs(model:GetDescendants()) do
  if o:IsA("LuaSourceContainer") or o:IsA("ClickDetector") or o:IsA("ProximityPrompt") or o:IsA("Sound") then o:Destroy()
  elseif o:IsA("BasePart") then
   o.LocalTransparencyModifier=0;if source:GetAttribute("ImagemPista")==true then o.Transparency=1 end;o.Anchored=true;o.CanCollide=false;o.CanTouch=false;o.CanQuery=false
   if o:IsA("MeshPart") then pcall(function() o.RenderFidelity=Enum.RenderFidelity.Precise end) end
  end
 end
 local ok,cf,size=pcall(function() return model:GetBoundingBox() end)
 if not ok or size.Magnitude<=0 or size.Magnitude~=size.Magnitude then fechar();return false end
 radius=math.max(.05,size.Magnitude/2)
 pivotOffset=cf:ToObjectSpace(model:GetPivot())
 model.Parent=world
 camera=make("Camera",{FieldOfView=40},viewport);viewport.CurrentCamera=camera
 axis="Livre";defaultOrient=source:GetAttribute("ImagemPista")==true and CFrame.Angles(0,math.pi,0) or CFrame.new();orient=defaultOrient;zoom=1
 for i,name in ipairs({"Livre","X","Y","Z"}) do
  local selected=name
  buttons[name]=button(box,"EixoPista_"..name,name,(i-1)*.14,.14,function() axis=selected;render() end)
 end
 button(box,"PistaZoomMais","+",.56,.10,function() zoom=math.clamp(zoom-.15,.4,3);render() end)
 button(box,"PistaZoomMenos","−",.66,.10,function() zoom=math.clamp(zoom+.15,.4,3);render() end)
 button(box,"PistaReset","Repor",.76,.24,function() orient=defaultOrient;zoom=1;render() end)
 viewport.InputBegan:Connect(function(input)
  if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
   drag={input=input,last=input.Position,touch=input.UserInputType==Enum.UserInputType.Touch}
  end
 end)
 viewport:GetPropertyChangedSignal("AbsoluteSize"):Connect(render)
 render()
 -- Preload conserva meshes/texturas; usa geracao para nao interferir em outro exame.
 local gen=generation;local clone=model
 task.spawn(function()
  pcall(function() CP:PreloadAsync({clone}) end)
  if gen==generation and clone==model then render() end
 end)
 return true
end
UIS.InputChanged:Connect(function(input)
 if not overlay then return end
 if input.UserInputType==Enum.UserInputType.MouseWheel then zoom=math.clamp(zoom-input.Position.Z*.1,.4,3);render();return end
 if not drag then return end
 if drag.touch and input~=drag.input then return end
 if input.UserInputType~=Enum.UserInputType.MouseMovement and input.UserInputType~=Enum.UserInputType.Touch then return end
 local delta=input.Position-drag.last;drag.last=input.Position
 local dx,dy=delta.X*.009,delta.Y*.009
 local rotation
 if axis=="X" then rotation=CFrame.Angles(dy,0,0)
 elseif axis=="Y" then rotation=CFrame.Angles(0,dx,0)
 elseif axis=="Z" then rotation=CFrame.Angles(0,0,dx+dy)
 else rotation=CFrame.Angles(dy,dx,0) end
 orient=rotation*orient;render()
end)
UIS.InputEnded:Connect(function(input)
 if drag and (input==drag.input or (not drag.touch and input.UserInputType==Enum.UserInputType.MouseButton1)) then drag=nil end
end)
UIS.InputBegan:Connect(function(input)
 if overlay and input.KeyCode==Enum.KeyCode.Escape then fechar() end
end)
_G.Nexora_VerPista=abrir
_G.Nexora_FecharPista=fechar
script.Destroying:Connect(function() fechar();_G.Nexora_VerPista=nil;_G.Nexora_FecharPista=nil end)
print("[Nexora] PistasGui V4.2 pronto")
