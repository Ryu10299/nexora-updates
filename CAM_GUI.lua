-- Nao inicializa ficha/controles no lobby, mesmo em instalacao incorreta.
local NexoraRS=game:GetService("ReplicatedStorage")
local NexoraPlayer=game:GetService("Players").LocalPlayer
local NexoraStart=os.clock()
while not NexoraRS:GetAttribute("NexoraPlace") and os.clock()-NexoraStart<30 do task.wait(.1) end
if NexoraRS:GetAttribute("NexoraPlace")~="mesa" then return end
while not NexoraPlayer:GetAttribute("NexoraSalaPronta") and os.clock()-NexoraStart<180 do task.wait(.1) end
if not NexoraPlayer:GetAttribute("NexoraSalaPronta") then return end
-- Nexora V1.1 Oficial 5.1.0 | LocalScript: CamGui em StarterPlayer > StarterPlayerScripts
-- Barra rapida pequena ao lado de Guide; board CAM com Balancar e Zoom.
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local UIS=game:GetService("UserInputService")
local Run=game:GetService("RunService")
local p=Players.LocalPlayer
local pg=p:WaitForChild("PlayerGui")
local rem=RS:WaitForChild("NexoraCamRemotes",25)
if not rem then warn("[Nexora] CamGui: instale CamServer.");return end
local control=rem:WaitForChild("Control",10)
local stateEvent=rem:WaitForChild("Estado",10)
local frameEvent=rem:WaitForChild("Enquadramento",10)
local avatarEvent=rem:WaitForChild("AvatarPose",10)
if not control or not stateEvent or not frameEvent or not avatarEvent then warn("[Nexora] CamGui: canais de camera indisponiveis.");return end
local old=pg:FindFirstChild("NexoraCamGui");if old then old:Destroy() end
local function make(cl,props,parent)
 local o=Instance.new(cl);for k,v in pairs(props) do o[k]=v end;o.Parent=parent;return o
end
local gui=make("ScreenGui",{Name="NexoraCamGui",ResetOnSpawn=false,IgnoreGuiInset=true,DisplayOrder=470,ZIndexBehavior=Enum.ZIndexBehavior.Sibling},pg)
local C={bg=Color3.fromRGB(9,8,16),card=Color3.fromRGB(36,31,64),text=Color3.fromRGB(240,236,255),cyan=Color3.fromRGB(178,120,255)}
local function btn(parent,name,text,pos,size,fn,textSize)
 local o=make("TextButton",{Name=name,Text=text,Position=pos,Size=size,BackgroundColor3=C.card,TextColor3=C.text,TextSize=textSize or 13,Font=Enum.Font.GothamBold,BorderSizePixel=0},parent)
 make("UICorner",{CornerRadius=UDim.new(0,8)},o);o.Activated:Connect(fn);return o
end

--==============================================================
-- BOARD CAM (Mestre): Players / Livre / Seguir / Balancar / Zoom
--==============================================================
local board=make("Frame",{Name="BoardCam",AnchorPoint=Vector2.new(0,.5),Position=UDim2.new(1,-78,0,210),Size=UDim2.fromOffset(248,334),BackgroundColor3=C.bg,BorderSizePixel=0,Visible=false},gui)
make("UICorner",{CornerRadius=UDim.new(0,10)},board)
make("UIStroke",{Color=C.cyan,Thickness=1.5},board)
make("TextLabel",{Position=UDim2.fromOffset(12,8),Size=UDim2.new(1,-52,0,24),Text="CAMERA",TextColor3=C.cyan,TextSize=16,Font=Enum.Font.GothamBold,BackgroundTransparency=1},board)
btn(board,"FecharCam","X",UDim2.new(1,-36,0,8),UDim2.fromOffset(26,26),function() board.Visible=false end)
local status=make("TextLabel",{Position=UDim2.fromOffset(12,268),Size=UDim2.new(1,-24,0,60),Text="",TextWrapped=true,TextColor3=C.text,TextSize=11,BackgroundTransparency=1},board)

--==============================================================
-- BARRA RAPIDA: pequena, ao lado do Guide (canto inferior esquerdo)
--==============================================================
local rapida=make("Frame",{Name="CamRapida",AnchorPoint=Vector2.new(0,1),Position=UDim2.new(0,94,1,-14),Size=UDim2.fromOffset(244,32),BackgroundColor3=C.bg,BackgroundTransparency=0.06,BorderSizePixel=0,Visible=false},gui)
make("UICorner",{CornerRadius=UDim.new(0,10)},rapida)
make("UIStroke",{Color=C.cyan,Thickness=1,Transparency=.35},rapida)
local lblVel=make("TextLabel",{Position=UDim2.fromOffset(4,0),Size=UDim2.fromOffset(58,32),Text="V1 OF 5.0",TextColor3=C.cyan,TextSize=10,Font=Enum.Font.GothamBold,BackgroundTransparency=1,TextWrapped=true},rapida)

--==============================================================
-- ESTADO
--==============================================================
local state={players=false,seguir=false,modo="normal"}
local saved=nil
local velocidade=25
local zoom=70
local balanco=0
local pos=Vector3.new()
local yaw,pitch,roll=0,0,0
local mouseLook=false
local keys={}
local touchMove={}
local moveInputs={}
local lookTouch=nil
local touchLast=nil
local targetPose=nil
local targetFov=70
local lastSend=0
local lastAvatarSend=0
local lastBasePose=nil
local bPlayers,bLivre,bSeguir,bBalanco,lblZoom,barra,barraFill,zMenos,zMais,bSair
local function mobile() return UIS.TouchEnabled==true and UIS.KeyboardEnabled~=true end
local function mestre() return p:GetAttribute("NexoraPapel")=="Mestre" end
local function controlador() return state.modo=="livre" or state.modo=="lider" end
local function velocidadeDelta(v) velocidade=math.clamp(velocidade+v,1,150) end
local function zoomDelta(v) zoom=math.clamp(zoom+v,1,120) end
local function balancoDefinir(v) balanco=math.clamp(math.floor((tonumber(v) or 0)+0.5),0,100) end
local function iniciar()
 local cam=workspace.CurrentCamera;if not cam or saved then return end
 saved={cam=cam,tipo=cam.CameraType,subject=cam.CameraSubject,cf=cam.CFrame,focus=cam.Focus,fov=cam.FieldOfView,mouse=UIS.MouseBehavior,icon=UIS.MouseIconEnabled}
 pos=cam.CFrame.Position
 lastBasePose=cam.CFrame;lastAvatarSend=0
 pitch,yaw,roll=cam.CFrame:ToOrientation()
 roll=math.clamp(roll,-math.pi,math.pi)
 zoom=math.clamp(cam.FieldOfView,1,120)
 cam.CameraType=Enum.CameraType.Scriptable
 keys={};touchMove={};moveInputs={};mouseLook=false
end
local function terminar()
 if not saved then return end
 local cam=workspace.CurrentCamera
 UIS.MouseBehavior=saved.mouse;UIS.MouseIconEnabled=saved.icon
 if cam then
  cam.CFrame=lastBasePose or cam.CFrame;cam.Focus=cam.CFrame*CFrame.new(0,0,-20);cam.FieldOfView=saved.fov
  local subject=saved.subject
  if not subject or not subject.Parent then subject=p.Character and p.Character:FindFirstChildOfClass("Humanoid") end
  cam.CameraSubject=subject;cam.CameraType=saved.tipo
 end
 saved=nil;keys={};touchMove={};moveInputs={};mouseLook=false;lookTouch=nil;touchLast=nil;targetPose=nil
end
local function aplicar(d)
 if type(d)~="table" or d.erro then if d and d.erro then status.Text=d.erro end;return end
 local anterior=state.modo
 state=d
 if state.modo=="normal" then terminar() elseif not saved then iniciar() end
 if state.modo=="seguir" then balanco=0 end
 if state.pose then targetPose=state.pose;targetFov=state.fov or 70 end
 if anterior=="seguir" and controlador() and workspace.CurrentCamera then
  pos=workspace.CurrentCamera.CFrame.Position;pitch,yaw,roll=workspace.CurrentCamera.CFrame:ToOrientation()
 end
 bPlayers.Text="Players: "..(state.players and "ON" or "OFF")
 bLivre.Text="Camera Livre: "..(controlador() and "ON" or "OFF")
 bSeguir.Text="Seguir Camera: "..(state.seguir and "ON" or "OFF")
 if not mestre() then board.Visible=false end
 status.Text=""
end
local function invoke(acao,v)
 local final=controlador() and (lastBasePose or (workspace.CurrentCamera and workspace.CurrentCamera.CFrame)) or nil
 local ok,d=pcall(function() return control:InvokeServer(acao,v,final) end)
 if ok then aplicar(d) else status.Text="Servidor de camera indisponivel.";warn("[Nexora] Camera: "..tostring(d)) end
end
bPlayers=btn(board,"CamPlayers","Players: OFF",UDim2.fromOffset(12,40),UDim2.new(1,-24,0,34),function() invoke("players",not state.players) end)
bLivre=btn(board,"CamLivre","Camera Livre: OFF",UDim2.fromOffset(12,80),UDim2.new(1,-24,0,34),function() invoke("livre") end)
bSeguir=btn(board,"CamSeguir","Seguir Camera: OFF",UDim2.fromOffset(12,120),UDim2.new(1,-24,0,34),function() invoke("seguir",not state.seguir) end)

-- Balancar: barra 0% a 100%
bBalanco=make("TextLabel",{Position=UDim2.fromOffset(12,158),Size=UDim2.new(1,-24,0,16),Text="Balançar câmera 0%",TextColor3=C.cyan,TextSize=11,Font=Enum.Font.GothamBold,BackgroundTransparency=1,TextXAlignment=Enum.TextXAlignment.Left},board)
barra=make("TextButton",{Name="BarraBalanco",Position=UDim2.fromOffset(12,174),Size=UDim2.new(1,-24,0,28),Text="",AutoButtonColor=false,BackgroundColor3=C.card,BorderSizePixel=0},board)
make("UICorner",{CornerRadius=UDim.new(0,8)},barra)
barraFill=make("Frame",{Name="Preenchimento",Position=UDim2.fromOffset(0,0),Size=UDim2.new(0,0,1,0),BackgroundColor3=C.cyan,BorderSizePixel=0},barra)
make("UICorner",{CornerRadius=UDim.new(0,8)},barraFill)
local arrastandoBarra=false
local toqueBarra=nil
local function definirBarra(x)
 local largura=barra.AbsoluteSize.X
 if largura<=0 then return end
 balancoDefinir(((x-barra.AbsolutePosition.X)/largura)*100)
end
barra.InputBegan:Connect(function(input)
 if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
  arrastandoBarra=true;toqueBarra=input.UserInputType==Enum.UserInputType.Touch and input or nil;definirBarra(input.Position.X)
 end
end)

-- Zoom (tambem no celular)
lblZoom=make("TextLabel",{Position=UDim2.fromOffset(12,207),Size=UDim2.new(1,-24,0,16),Text="Zoom 70",TextColor3=C.cyan,TextSize=11,Font=Enum.Font.GothamBold,BackgroundTransparency=1,TextXAlignment=Enum.TextXAlignment.Left},board)
zMenos=btn(board,"CamZoomMenos","-",UDim2.fromOffset(12,227),UDim2.fromOffset(42,34),function() zoomDelta(-1) end,15)
zMais=btn(board,"CamZoomMais","+",UDim2.fromOffset(60,227),UDim2.fromOffset(42,34),function() zoomDelta(1) end,15)

_G.Nexora_CamClique=function()
 if mestre() then invoke("dados");local abrir=not board.Visible;if abrir and _G.Nexora_FecharBoards then _G.Nexora_FecharBoards("camera") end;board.Visible=abrir
 elseif p:GetAttribute("NexoraPapel")=="Player" and state.players and not state.seguir then invoke("livre") end
end

_G.Nexora_CamFechar=function() board.Visible=false end

-- botoes rapidos ao lado do Guide
local bMenos=btn(rapida,"CamVelMenos","-",UDim2.fromOffset(64,0),UDim2.fromOffset(24,32),function() velocidadeDelta(-1) end,15)
local bMais=btn(rapida,"CamVelMais","+",UDim2.fromOffset(90,0),UDim2.fromOffset(24,32),function() velocidadeDelta(1) end,15)
local bQ=btn(rapida,"CamQ","Q",UDim2.fromOffset(118,0),UDim2.fromOffset(24,32),function() roll=math.clamp(roll-math.rad(15),-math.pi,math.pi) end,12)
local bE=btn(rapida,"CamE","E",UDim2.fromOffset(144,0),UDim2.fromOffset(24,32),function() roll=math.clamp(roll+math.rad(15),-math.pi,math.pi) end,12)
local bP=btn(rapida,"CamP","P",UDim2.fromOffset(170,0),UDim2.fromOffset(24,32),function() roll=0 end,12)
bSair=btn(rapida,"SairCamera","Sair",UDim2.fromOffset(198,0),UDim2.fromOffset(40,32),function() if state.modo=="lider" then invoke("seguir",false) elseif state.modo=="livre" then invoke("livre") end end,11)
for _,o in ipairs({bMenos,bMais,bQ,bE,bP,bSair}) do o.Visible=true end

local movePad=make("Frame",{Name="MoverCameraTouch",Position=UDim2.new(0,14,1,-186),Size=UDim2.fromOffset(184,132),BackgroundTransparency=1,Visible=false},gui)
for i,item in ipairs({{"W",60,0},{"A",0,44},{"S",60,44},{"D",120,44},{"Subir",0,88},{"Descer",92,88}}) do
 local o=btn(movePad,"CamMove_"..item[1],item[1],UDim2.fromOffset(item[2],item[3]),UDim2.fromOffset(i>4 and 88 or 56,40),function() end,12)
 o.InputBegan:Connect(function(input) if input.UserInputType==Enum.UserInputType.Touch or input.UserInputType==Enum.UserInputType.MouseButton1 then touchMove[item[1]]=true;moveInputs[input]=item[1] end end)
 o.InputEnded:Connect(function(input) if input.UserInputType==Enum.UserInputType.Touch or input.UserInputType==Enum.UserInputType.MouseButton1 then touchMove[item[1]]=nil;moveInputs[input]=nil end end)
end

local function layout()
 local cam=workspace.CurrentCamera;if not cam then return end
 local vp=cam.ViewportSize;local compact=vp.X<900 or vp.Y<620
 local lado=compact and 38 or 54;local marg=compact and 10 or 14;local topo=compact and 12 or 18
 board.Position=UDim2.new(0,12,.5,0)
 board.Size=UDim2.fromOffset(248,334)
 local scale=board:FindFirstChildOfClass("UIScale") or make("UIScale",{Scale=1},board)
 scale.Scale=math.min(1,(vp.X-24)/248,(vp.Y-24)/334)
 local celular=mobile() or vp.X<600
 local width=celular and math.min(280,math.max(180,vp.X-104)) or 412
 local height=celular and 116 or 44
 rapida.Position=UDim2.new(0,94,1,-14)
 rapida.Size=UDim2.fromOffset(width,height)
 local rs=rapida:FindFirstChildOfClass("UIScale") or make("UIScale",{Scale=1},rapida)
 rs.Scale=math.min(1,math.max(.5,(vp.X-104)/width))
 lblVel.Position=UDim2.fromOffset(6,0)
 lblVel.Size=celular and UDim2.new(1,-12,0,22) or UDim2.fromOffset(70,44)
 local quick={bMenos,bMais,bQ,bE,bP,bSair}
 for i,o in ipairs(quick) do
  if celular then
   local w=math.floor((width-20)/3)
   o.Size=UDim2.fromOffset(w,40)
   o.Position=UDim2.fromOffset(4+((i-1)%3)*(w+4),24+math.floor((i-1)/3)*44)
  else
   o.Size=UDim2.fromOffset(i==6 and 64 or 44,40)
   o.Position=UDim2.fromOffset(76+(i-1)*48,2)
  end
 end
 movePad.Position=UDim2.new(0,14,1,-(height+156))

end
local camLayoutConn=nil
local function ligarCameraLayout()
 if camLayoutConn then camLayoutConn:Disconnect();camLayoutConn=nil end
 local cam=workspace.CurrentCamera
 if cam then camLayoutConn=cam:GetPropertyChangedSignal("ViewportSize"):Connect(layout);layout() end
end
ligarCameraLayout()
local cameraChanged=workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(ligarCameraLayout)
UIS.InputBegan:Connect(function(input,processed)
 if _G.Nexora_PistaAberta or _G.Nexora_UIBloqueada or _G.Nexora_MovendoPeca then return end
 if not controlador() or UIS:GetFocusedTextBox() then return end
 local pointer=input.UserInputType~=Enum.UserInputType.Keyboard
 if pointer and (processed or (_G.Nexora_SobreInterface and _G.Nexora_SobreInterface(input.Position.X,input.Position.Y))) then return end
 if not pointer and processed then return end
 if input.UserInputType==Enum.UserInputType.Keyboard then
  if input.KeyCode==Enum.KeyCode.Escape then if state.modo=="lider" then invoke("seguir",false) else invoke("livre") end;return end
  if input.KeyCode==Enum.KeyCode.P then roll=0;return end
  keys[input.KeyCode]=true
 elseif input.UserInputType==Enum.UserInputType.MouseButton2 then
  mouseLook=true;UIS.MouseBehavior=Enum.MouseBehavior.LockCurrentPosition;UIS.MouseIconEnabled=false
 elseif input.UserInputType==Enum.UserInputType.Touch and mobile() and not _G.Nexora_TokenSelecionado then
  lookTouch=input;touchLast=input.Position
 end
end)
UIS.InputEnded:Connect(function(input)
 if input.KeyCode then keys[input.KeyCode]=nil end
 if input.UserInputType==Enum.UserInputType.MouseButton2 then mouseLook=false;if saved and not _G.Nexora_PistaAberta then UIS.MouseBehavior=saved.mouse;UIS.MouseIconEnabled=saved.icon end end
 if input==lookTouch then lookTouch=nil;touchLast=nil end
 if arrastandoBarra and ((toqueBarra and input==toqueBarra) or (not toqueBarra and input.UserInputType==Enum.UserInputType.MouseButton1)) then
  definirBarra(input.Position.X);arrastandoBarra=false;toqueBarra=nil
 end
 local moveKey=moveInputs[input]
 if moveKey then touchMove[moveKey]=nil;moveInputs[input]=nil end
end)
UIS.InputChanged:Connect(function(input,processed)
 -- Gestos iniciados no board nao capturam o mapa; sliders mantem o proprio toque.
 if arrastandoBarra and ((toqueBarra and input==toqueBarra) or (not toqueBarra and input.UserInputType==Enum.UserInputType.MouseMovement)) then definirBarra(input.Position.X);return end
 if _G.Nexora_PistaAberta or _G.Nexora_UIBloqueada or _G.Nexora_MovendoPeca then return end
 if not controlador() or UIS:GetFocusedTextBox() then return end
 if input.UserInputType==Enum.UserInputType.MouseWheel then
  if processed or (_G.Nexora_SobreInterface and _G.Nexora_SobreInterface(input.Position.X,input.Position.Y)) then return end
  local ctrl=UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.RightControl)
  if ctrl then zoomDelta(input.Position.Z) else velocidadeDelta(input.Position.Z) end
 elseif input.UserInputType==Enum.UserInputType.MouseMovement and mouseLook then
  yaw=yaw-input.Delta.X*.004;pitch=math.clamp(pitch-input.Delta.Y*.004,-math.rad(89),math.rad(89))
 elseif input==lookTouch and touchLast then
  local d=input.Position-touchLast;touchLast=input.Position
  yaw=yaw-d.X*.005;pitch=math.clamp(pitch-d.Y*.005,-math.rad(89),math.rad(89))
 end
end)
stateEvent.OnClientEvent:Connect(aplicar)
frameEvent.OnClientEvent:Connect(function(cf,fov)
 if state.modo=="seguir" and typeof(cf)=="CFrame" then targetPose=cf;targetFov=fov end
end)
Run:BindToRenderStep("NexoraCamera",Enum.RenderPriority.Camera.Value+1,function(dt)
 local cam=workspace.CurrentCamera;if not cam then return end
 local livre=controlador()
 rapida.Visible=livre and not _G.Nexora_UIBloqueada and not _G.Nexora_PistaAberta
 movePad.Visible=mobile() and livre and not _G.Nexora_UIBloqueada and not _G.Nexora_TokenSelecionado and not _G.Nexora_PistaAberta
 lblVel.Text="V"..velocidade.." Z"..zoom
 bBalanco.Text="Balançar câmera "..balanco.."%"
 lblZoom.Text="Zoom "..zoom
 barraFill.Size=UDim2.new(balanco/100,0,1,0)
 if state.modo=="normal" then return end
 cam.CameraType=Enum.CameraType.Scriptable
 local t=os.clock()
 local amp=balanco/100
 -- Respiracao + tremor leve de mao. Zero desativa ambos; sem deriva.
 local ciclo=math.sin(t*(2*math.pi/4.8))
 local lateral=math.sin(t*7.3)*.55+math.sin(t*11.7)*.45
 local vertical=math.sin(t*8.1)*.6+math.sin(t*13.1)*.4
 local rot=CFrame.Angles((ciclo*.9+vertical*.28)*math.rad(1)*amp,lateral*math.rad(.22)*amp,lateral*math.rad(.18)*amp)
 local jit=Vector3.new(lateral*.035*amp,(ciclo*.16+vertical*.025)*amp,0)

 if state.modo=="seguir" then
  if targetPose then cam.CFrame=targetPose;cam.FieldOfView=targetFov;cam.Focus=targetPose*CFrame.new(0,0,-20) end
  return
 end
 if _G.Nexora_PistaAberta or _G.Nexora_UIBloqueada or _G.Nexora_MovendoPeca then
  keys={};touchMove={};moveInputs={};mouseLook=false;lookTouch=nil;touchLast=nil
  if saved and not _G.Nexora_PistaAberta then UIS.MouseBehavior=saved.mouse;UIS.MouseIconEnabled=saved.icon end
  return
 end
 local function down(k) return keys[Enum.KeyCode[k]] or touchMove[k] end
 if UIS:GetFocusedTextBox() then keys={} end
 local x=(down("D") and 1 or 0)-(down("A") and 1 or 0)
 local z=(down("S") and 1 or 0)-(down("W") and 1 or 0)
 local y=((down("Space") or touchMove.Subir) and 1 or 0)-((down("LeftShift") or down("RightShift") or touchMove.Descer) and 1 or 0)
 local giro=(down("E") and 1 or 0)-(down("Q") and 1 or 0)
 roll=math.clamp(roll+giro*math.rad(90)*dt,-math.pi,math.pi)
 local orientation=CFrame.fromOrientation(pitch,yaw,roll)
 local v=orientation:VectorToWorldSpace(Vector3.new(x,0,z))+Vector3.new(0,y,0)
 if v.Magnitude>1 then v=v.Unit end
 pos=pos+v*velocidade*math.min(dt,.1)
 local basePose=CFrame.new(pos)*orientation
 lastBasePose=basePose
 local cf=CFrame.new(pos+jit)*orientation*rot
 cam.CFrame=cf;cam.FieldOfView=zoom;cam.Focus=cf*CFrame.new(0,0,-20)
 if os.clock()-lastAvatarSend>=1/25 then
  lastAvatarSend=os.clock();avatarEvent:FireServer(basePose)
 end
 if state.modo=="lider" and os.clock()-lastSend>=1/25 then lastSend=os.clock();frameEvent:FireServer(cf,zoom) end
end)
p.CharacterAdded:Connect(function() if state.modo=="normal" then terminar() end end)
p:GetAttributeChangedSignal("NexoraPapel"):Connect(function() invoke("dados") end)
invoke("dados")
print("[Nexora] CamGui V4.2 pronto")

script.Destroying:Connect(function() if camLayoutConn then camLayoutConn:Disconnect() end;if cameraChanged then cameraChanged:Disconnect() end;terminar();Run:UnbindFromRenderStep("NexoraCamera");_G.Nexora_CamClique=nil;_G.Nexora_CamFechar=nil end)
