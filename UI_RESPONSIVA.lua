-- Nexora V3.2.3 | LocalScript UIResponsiva em StarterPlayer > StarterPlayerScripts
-- Estilo quadrado de cantos arredondados; controles externos nunca cobrem boards.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local pg=Players.LocalPlayer:WaitForChild("PlayerGui")
local boards={Board=true,BoardIni=true,BoardCam=true,BoardClima=true,Painel=true,
 ExaminadorPista=true,BoardCentral=true,AdicionarTipo=true,ConfirmarLimparMapa=true,
 GuideOverlay=true,TelaElemento=true,TelaEntrada=true}
local outside={BotaoClima=true,BotaoFic=true,BotaoTkn=true,BotaoCam=true,BotaoIni=true,
 Guide=true,GuideBotao=true,Alca1=true,Alca2=true,Alca3=true,Alca4=true,BolinhaRedim1=true,BolinhaRedim2=true,BolinhaRedim3=true,BolinhaRedim4=true}
local watched={}
local saved={}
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
local function visible(o)
 local x=o
 while x and x~=pg do
  if x:IsA("GuiObject") and not x.Visible then return false end
  if x:IsA("ScreenGui") and not x.Enabled then return false end
  x=x.Parent
 end
 return true
end
local function intersection(a,b)
 local ap,as=a.AbsolutePosition,a.AbsoluteSize
 local bp,bs=b.AbsolutePosition,b.AbsoluteSize
 return ap.X<bp.X+bs.X and ap.X+as.X>bp.X and ap.Y<bp.Y+bs.Y and ap.Y+as.Y>bp.Y
end
Run:BindToRenderStep("NexoraUIComposicao",Enum.RenderPriority.Last.Value+10,function(dt)
 local cam=workspace.CurrentCamera;if not cam then return end
 local vp=cam.ViewportSize
 local active={};local full=false
 for _,o in ipairs(pg:GetDescendants()) do
  if o:IsA("GuiObject") and boards[o.Name] and nosso(o) and visible(o) and o.AbsoluteSize.X>10 and o.AbsoluteSize.Y>10 then
   table.insert(active,o)
   if o.AbsoluteSize.X>=vp.X*.82 and o.AbsoluteSize.Y>=vp.Y*.78 then full=true end
  end
 end
 _G.Nexora_UIBloqueada=#active>0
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
    local hide=full
    for _,b in ipairs(active) do
     if o~=b and not o:IsDescendantOf(b) and intersection(o,b) then hide=true end
    end
    if o.Name=="CamRapida" or o.Name=="MoverCameraTouch" or o.Name=="ControlesTokenMobile" or o.Name=="ControlePecaTouch" then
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
end)
