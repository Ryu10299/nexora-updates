-- Nao inicializa ficha/controles no lobby, mesmo em instalacao incorreta.
local NexoraRS=game:GetService("ReplicatedStorage")
local NexoraPlayer=game:GetService("Players").LocalPlayer
local NexoraStart=os.clock()
while not NexoraRS:GetAttribute("NexoraPlace") and os.clock()-NexoraStart<30 do task.wait(.1) end
if NexoraRS:GetAttribute("NexoraPlace")~="mesa" then return end
while not NexoraPlayer:GetAttribute("NexoraSalaPronta") and os.clock()-NexoraStart<180 do task.wait(.1) end
if not NexoraPlayer:GetAttribute("NexoraSalaPronta") then return end
-- Nexora V1.1 Oficial 5.1.0 | LocalScript UIResponsiva em StarterPlayer > StarterPlayerScripts
-- Estilo quadrado de cantos arredondados; controles externos nunca cobrem boards.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local pg=Players.LocalPlayer:WaitForChild("PlayerGui")
local boards={Menu=true,Board=true,BoardIni=true,BoardMap=true,BoardCam=true,BoardClima=true,Painel=true,
 ExaminadorPista=true,BoardCentral=true,AdicionarTipo=true,ConfirmarLimparMapa=true,
 GuideOverlay=true,TelaElemento=true,TelaEntrada=true,ModalIni=true,ModalMapa=true,CadastroToken=true,EscolhaAdicionar=true}
local modals={ExaminadorPista=true,ConfirmarLimparMapa=true,GuideOverlay=true,
 TelaElemento=true,TelaEntrada=true,ModalIni=true,ModalMapa=true,CadastroToken=true,EscolhaAdicionar=true}
local outside={BotaoClima=true,BotaoFic=true,BotaoTkn=true,BotaoCam=true,BotaoIni=true,BotaoMap=true,
 Guide=true,GuideBotao=true,Alca1=true,Alca2=true,Alca3=true,Alca4=true,BolinhaRedim1=true,BolinhaRedim2=true,BolinhaRedim3=true,BolinhaRedim4=true}
local watched={}
local saved={}
local padLayout={}
local function nosso(o)
 local g=o:FindFirstAncestorOfClass("ScreenGui")
 return g and (g.Name:match("^Nexora") or g.Name=="ClimaInterface" or g.Name=="OrdemEntradaGui")
end
local function style(o)
 if not o:IsA("GuiButton") or not nosso(o) or watched[o] then return end
 watched[o]=true
 local c=o:FindFirstChildOfClass("UICorner")
 if not c then c=Instance.new("UICorner");c.Parent=o end
 local function square()
  if c.CornerRadius.Scale~=0 or c.CornerRadius.Offset>8 then c.CornerRadius=UDim.new(0,8) end
 end
 c.CornerRadius=UDim.new(0,8)
 for _,child in ipairs(o:GetChildren()) do if child:IsA("UIStroke") then child.ApplyStrokeMode=Enum.ApplyStrokeMode.Border end end
 if o:IsA("TextButton") and o.Text~="" then o.Font=Enum.Font.GothamMedium end
 c:GetPropertyChangedSignal("CornerRadius"):Connect(square)
 -- Later UI factories may add another corner; normalize that one too.
 o.ChildAdded:Connect(function(ch)
  if ch:IsA("UICorner") then
   ch.CornerRadius=UDim.new(0,8)
   ch:GetPropertyChangedSignal("CornerRadius"):Connect(function()
    if ch.CornerRadius.Scale~=0 or ch.CornerRadius.Offset>8 then ch.CornerRadius=UDim.new(0,8) end
   end)
  end
 end)
end
for _,o in ipairs(pg:GetDescendants()) do style(o) end
pg.DescendantAdded:Connect(function(o) task.defer(function() if o.Parent then style(o) end end) end)
local rail={BotaoClima=0,BotaoFic=1,BotaoTkn=2,BotaoCam=3,BotaoIni=4,BotaoMap=5}
local function refinarRail(o,vp)
 if not rail[o.Name] or not o:IsA("TextButton") then return end
 local compact=vp.X<900 or vp.Y<620
 local side=compact and 38 or 54
 o.AnchorPoint=Vector2.new(1,0)
 o.Size=UDim2.fromOffset(side,side)
 o.Position=UDim2.new(1,-(compact and 10 or 14),0,(compact and 12 or 18)+rail[o.Name]*(side+10))
 o.TextSize=compact and 11 or 13
 o.Font=Enum.Font.GothamBold
 o.BackgroundColor3=Color3.fromRGB(18,28,48)
 o.BackgroundTransparency=.04
 o.TextColor3=Color3.fromRGB(235,242,252)
 local stroke=o:FindFirstChildOfClass("UIStroke")
 if not stroke then stroke=Instance.new("UIStroke");stroke.Parent=o end
 stroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
 stroke.Color=Color3.fromRGB(110,170,195);stroke.Thickness=1;stroke.Transparency=.35
end
_G.Nexora_FecharBoards=function(exceto)
 local callbacks={tokens={_G.Nexora_TokenBoard,false},camera={_G.Nexora_CamFechar},clima={_G.ClimaFechar},ficha={_G.Ordem_AlternarQuadro,false},inimigos={_G.Nexora_InimigosAbrir,false},mapas={_G.Nexora_MapAbrir,false}}
 for name,entry in pairs(callbacks) do if name~=exceto and type(entry[1])=="function" then pcall(entry[1],entry[2]) end end
end
local function visible(o)
 local x=o
 while x and x~=pg do
  if x:IsA("GuiObject") and not x.Visible then return false end
  if x:IsA("ScreenGui") and not x.Enabled then return false end
  x=x.Parent
 end
 return true
end
_G.Nexora_SobreInterface=function(x,y)
 local ok,objects=pcall(function() return pg:GetGuiObjectsAtPosition(x,y) end)
 if not ok then return false end
 for _,o in ipairs(objects) do
  if visible(o) then
   if o:IsA("GuiButton") or o:IsA("TextBox") then return true end
   local current=o
   while current and current~=pg do
    if nosso(current) and boards[current.Name] then return true end
    current=current.Parent
   end
  end
 end
 return false
end
local function intersection(a,b)
 local ap,as=a.AbsolutePosition,a.AbsoluteSize
 local bp,bs=b.AbsolutePosition,b.AbsoluteSize
 return ap.X<bp.X+bs.X and ap.X+as.X>bp.X and ap.Y<bp.Y+bs.Y and ap.Y+as.Y>bp.Y
end
Run:BindToRenderStep("NexoraUIComposicao",Enum.RenderPriority.Last.Value+10,function(dt)
 local cam=workspace.CurrentCamera;if not cam then return end
 local vp=cam.ViewportSize
 for _,o in ipairs(pg:GetDescendants()) do if nosso(o) then refinarRail(o,vp) end end
 local active={};local full=false
 for _,o in ipairs(pg:GetDescendants()) do
  if o:IsA("GuiObject") and boards[o.Name] and nosso(o) and visible(o) and o.AbsoluteSize.X>10 and o.AbsoluteSize.Y>10 then
   table.insert(active,o)
   if o.AbsoluteSize.X>=vp.X*.82 and o.AbsoluteSize.Y>=vp.Y*.78 then full=true end
  end
 end
 local modalAberto=false
 for _,o in ipairs(active) do if modals[o.Name] then modalAberto=true end end
 _G.Nexora_UIBloqueada=modalAberto
 for _,o in ipairs(pg:GetDescendants()) do
  if o:IsA("GuiObject") and nosso(o) then
   local isExternal=outside[o.Name] or o.Name=="CamRapida" or o.Name=="MoverCameraTouch" or o.Name=="ControlesTokenMobile" or o.Name=="ControlePecaTouch"
   -- Any direct button outside a project board is a floating control.
   if o:IsA("GuiButton") and o.Parent and o.Parent:IsA("ScreenGui") and o.BackgroundTransparency>=.9 then
    -- Transparent modal overlays are not floating buttons.
   elseif o:IsA("GuiButton") and o.Parent and o.Parent:IsA("ScreenGui") then isExternal=true end
   if isExternal then
    -- Nunca ocultar o proprio board/overlay nem um pai que o contem.
    for _,b in ipairs(active) do if o==b or b:IsDescendantOf(o) then isExternal=false;break end end
   end
   if isExternal then
    if o.Name=="ControlePecaTouch" or o.Name=="MoverCameraTouch" then
     if #active>0 and not full and not modalAberto then
      local edge=12
      for _,b in ipairs(active) do edge=math.max(edge,b.AbsolutePosition.X+b.AbsoluteSize.X) end
      local room=vp.X-edge-24
      if room>=64 then
       if not padLayout[o] then padLayout[o]={anchor=o.AnchorPoint,position=o.Position} end
       o.AnchorPoint=Vector2.new(1,.5);o.Position=UDim2.new(1,-12,.5,0)
       local sc=o:FindFirstChildOfClass("UIScale")
       if not sc then sc=Instance.new("UIScale");sc.Parent=o end
       sc.Scale=math.min(1,room/math.max(1,o.Size.X.Offset),(vp.Y-24)/math.max(1,o.Size.Y.Offset))
      end
     elseif padLayout[o] then
      o.AnchorPoint=padLayout[o].anchor;o.Position=padLayout[o].position;padLayout[o]=nil
     end
    end
    local resizeHandle=o.Name:match("^BolinhaRedim") or o.Name:match("^Alca%d")
    local tokenActions=o.Name=="ControlesTokenMobile"
    -- A barra de acoes tem faixa superior propria: boards comuns nao a ocultam.
    local hide=full
    if tokenActions then hide=modalAberto end
    for _,b in ipairs(active) do
     if not tokenActions and o~=b and not o:IsDescendantOf(b) and intersection(o,b) then hide=true end
    end
    if resizeHandle or o.Name=="CamRapida" or o.Name=="MoverCameraTouch" or o.Name=="ControlesTokenMobile" or o.Name=="ControlePecaTouch" then
     if hide then o.Visible=false end
    elseif hide then
     if o.Visible then saved[o]=true end
     o.Visible=false
    elseif saved[o]~=nil then
     o.Visible=saved[o];saved[o]=nil
    end
   end
  end
 end
 for o in pairs(saved) do if not o.Parent then saved[o]=nil end end
end)
script.Destroying:Connect(function()
 Run:UnbindFromRenderStep("NexoraUIComposicao")
 for o,v in pairs(saved) do if o.Parent then o.Visible=v end end
 _G.Nexora_UIBloqueada=false
 _G.Nexora_FecharBoards=nil
 _G.Nexora_SobreInterface=nil
end)
