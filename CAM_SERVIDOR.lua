-- Contexto validado antes de inicializar qualquer estado da mesa.
local NexoraContexto=require(script.Parent:WaitForChild("SalaContexto"))
local NexoraConfig=require(script.Parent:WaitForChild("NexoraConfig"))
if not NexoraConfig.ehPlaceMesa(game.PlaceId) then return end
NexoraContexto.wait()
-- Nexora V1.2 Oficial 5.2.1 | Script: CamServer em ServerScriptService
-- Permissoes e personagem no servidor; somente o Mestre lider envia o enquadramento.
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local pasta=RS:FindFirstChild("NexoraCamRemotes")
if not pasta then pasta=Instance.new("Folder");pasta.Name="NexoraCamRemotes";pasta.Parent=RS end
local function remote(nome,classe)
 local r=pasta:FindFirstChild(nome)
 if r and not r:IsA(classe) then r:Destroy();r=nil end
 if not r then r=Instance.new(classe);r.Name=nome;r.Parent=pasta end
 return r
end
local control=remote("Control","RemoteFunction")
local stateEvent=remote("Estado","RemoteEvent")
local frameEvent=remote("Enquadramento","RemoteEvent")
local avatarEvent=remote("AvatarPose","RemoteEvent")
local avatarPose={}
local avatarClock={}
local playersOn=false
local lider=nil
local livres={}
local backups={}
local lastFrame=0
local lastPose=nil
local lastFov=70
local function mestre(p) return p:GetAttribute("NexoraPapel")=="Mestre" end
local function modo(p)
 if lider then return p==lider and "lider" or "seguir" end
 return livres[p] and "livre" or "normal"
end
local function definir(record,obj,k,v)
 if record[obj] and record[obj][k]~=nil then return end
 local ok,old=pcall(function() return obj[k] end)
 if not ok then return end
 record[obj]=record[obj] or {};record[obj][k]=old
 pcall(function() obj[k]=v end)
end
local function ocultar(p)
 local char=p.Character
 if not char then return end
 local backup=backups[p]
 if backup and backup.char~=char then
  if backup.conn then backup.conn:Disconnect() end
  backups[p]=nil;backup=nil
 end
 if not backup then backup={char=char,props={}};backups[p]=backup end
 local function item(o)
  local rec=backup.props
  if o:IsA("BasePart") then
   definir(rec,o,"Transparency",1)
   definir(rec,o,"CanCollide",false);definir(rec,o,"CanTouch",false)
   if o.Name=="HumanoidRootPart" then definir(rec,o,"Anchored",true) end
  elseif o:IsA("Decal") or o:IsA("Texture") then definir(rec,o,"Transparency",1)
  elseif o:IsA("ParticleEmitter") or o:IsA("Trail") or o:IsA("Beam") or o:IsA("BillboardGui") then definir(rec,o,"Enabled",false)
  elseif o:IsA("Humanoid") then
   definir(rec,o,"WalkSpeed",0);definir(rec,o,"JumpPower",0);definir(rec,o,"JumpHeight",0)
   definir(rec,o,"AutoRotate",false);definir(rec,o,"DisplayDistanceType",Enum.HumanoidDisplayDistanceType.None)
  end
 end
 for _,o in ipairs(char:GetDescendants()) do item(o) end
 if not backup.conn then backup.conn=char.DescendantAdded:Connect(item) end
end
local function restaurar(p)
 local backup=backups[p]
 if not backup then return end
 if backup.conn then backup.conn:Disconnect() end
 for o,props in pairs(backup.props) do
  if o.Parent then for k,v in pairs(props) do pcall(function() o[k]=v end) end end
 end
 backups[p]=nil
end
local function snapshot(p)
 return {players=playersOn,seguir=lider~=nil,lider=lider and lider.UserId or nil,modo=modo(p),pose=lastPose,fov=lastFov}
end
local function divulgar()
 for _,p in ipairs(Players:GetPlayers()) do
  local m=modo(p)
  p:SetAttribute("NexoraCamModo",m)
  if m=="normal" then restaurar(p) else ocultar(p) end
  stateEvent:FireClient(p,snapshot(p))
 end
end
local function valido(cf)
 if typeof(cf)~="CFrame" then return false end
 for _,v in ipairs({cf:GetComponents()}) do if v~=v or math.abs(v)==math.huge then return false end end
 return cf.Position.Magnitude<1000000
end
local function acompanhar(p,cf)
 if not valido(cf) then return false end
 local char=p.Character;local root=char and char:FindFirstChild("HumanoidRootPart")
 if not root then return false end
 -- O avatar fica oculto e ancorado no servidor, acompanhando o ponto da camera.
 root.CFrame=CFrame.new(cf.Position)*CFrame.Angles(0,select(2,cf:ToOrientation()),0)
 root.AssemblyLinearVelocity=Vector3.new();root.AssemblyAngularVelocity=Vector3.new()
 avatarPose[p]=cf
 return true
end
local function finalizarPose(p,cf)
 if valido(cf) then acompanhar(p,cf) elseif avatarPose[p] then acompanhar(p,avatarPose[p]) end
end
avatarEvent.OnServerEvent:Connect(function(p,cf)
 if not NexoraContexto.authorize(p) then return end
 local m=modo(p)
 if m~="livre" and m~="lider" then return end
 if not valido(cf) then return end
 local now=os.clock();if now-(avatarClock[p] or 0)<1/25 then return end
 avatarClock[p]=now;acompanhar(p,cf)
end)
control.OnServerInvoke=function(p,acao,value,cfFinal)
 if not NexoraContexto.authorize(p) then return {erro="Sala nao autorizada."} end
 if acao=="dados" then return snapshot(p) end
 local papel=p:GetAttribute("NexoraPapel")
 if papel~="Mestre" and papel~="Player" then return {erro="Escolha seu papel."} end
 if acao=="players" then
  if not mestre(p) or type(value)~="boolean" then return {erro="Somente o Mestre altera Players."} end
  playersOn=value
  if not value then for pl in pairs(livres) do if not mestre(pl) then livres[pl]=nil end end end
 elseif acao=="seguir" then
  if not mestre(p) or type(value)~="boolean" then return {erro="Somente o Mestre controla Seguir Camera."} end
  if lider and lider~=p then return {erro="Outro Mestre esta controlando a camera compartilhada."} end
  if value==false and lider==p then
   finalizarPose(p,cfFinal)
   if valido(cfFinal) then for _,pl in ipairs(Players:GetPlayers()) do if pl~=p and modo(pl)=="seguir" then acompanhar(pl,cfFinal) end end end
  end
  livres={};lider=value and p or nil;lastPose=nil;lastFrame=0
 elseif acao=="livre" then
  if not mestre(p) and not playersOn then return {erro="Camera livre desativada pelo Mestre."} end
  if lider then
   if lider~=p then return {erro="A camera esta seguindo o Mestre."} end
   finalizarPose(p,cfFinal);lider=nil;livres={};lastPose=nil
  else
   if livres[p] then finalizarPose(p,cfFinal) end
   livres[p]=not livres[p] or nil
  end
 else return {erro="Acao invalida."} end
 divulgar();return snapshot(p)
end
frameEvent.OnServerEvent:Connect(function(p,cf,fov)
 if not NexoraContexto.authorize(p) then return end
 if p~=lider or not mestre(p) or not valido(cf) then return end
 local now=os.clock();if now-lastFrame<1/25 then return end;lastFrame=now
 acompanhar(p,cf)
 for _,pl in ipairs(Players:GetPlayers()) do if pl~=p and modo(pl)=="seguir" then acompanhar(pl,cf) end end
 local valorFov=tonumber(fov)
 if not valorFov or valorFov~=valorFov or math.abs(valorFov)==math.huge then return end
 lastPose=cf;lastFov=math.clamp(valorFov,1,120)
 if lastFov~=lastFov then lastFov=70 end
 for _,pl in ipairs(Players:GetPlayers()) do if pl~=p then frameEvent:FireClient(pl,lastPose,lastFov) end end
end)
local function ligar(p)
 p.CharacterAdded:Connect(function()
  task.defer(function() if modo(p)~="normal" then ocultar(p) end end)
 end)
 p:GetAttributeChangedSignal("NexoraPapel"):Connect(function()
  if lider==p and not mestre(p) then lider=nil;livres={};lastPose=nil end
  if not mestre(p) and not playersOn then livres[p]=nil end
  divulgar()
 end)
 p:SetAttribute("NexoraCamModo",modo(p))
 if modo(p)~="normal" then ocultar(p) end
end
Players.PlayerAdded:Connect(ligar)
Players.PlayerRemoving:Connect(function(p)
 restaurar(p);livres[p]=nil;avatarPose[p]=nil;avatarClock[p]=nil
 if lider==p then lider=nil;livres={};lastPose=nil end
 divulgar()
end)
for _,p in ipairs(Players:GetPlayers()) do ligar(p) end
game:BindToClose(function() for p in pairs(backups) do restaurar(p) end end)
print("[Nexora] CamServer V4.2 pronto")

local cameraReady=false
local function saveCamera()
 if not cameraReady or not NexoraContexto.valid then return end
 local pose=lastPose and {lastPose:GetComponents()} or nil
 local ok,err=pcall(NexoraContexto.write,"mesa","camera",{players=playersOn,pose=pose,fov=lastFov})
 if not ok then warn("[Nexora Cam] Configuracao anterior preservada: "..tostring(err)) end
end
local restoreOk,restoreErr=pcall(function()
 local d=NexoraContexto.read("mesa","camera")
 if d then
  playersOn=d.players==true;lastFov=math.clamp(tonumber(d.fov) or 70,1,120)
  if type(d.pose)=="table" and #d.pose==12 then local cf=CFrame.new(table.unpack(d.pose));if valido(cf) then lastPose=cf end end
 end
end)
if not restoreOk then NexoraContexto.stop("Falha ao ler camera; dados preservados: "..tostring(restoreErr));return end
cameraReady=true;divulgar()
 task.spawn(function() while NexoraContexto.valid do task.wait(NexoraConfig.AutoSaveSeconds);saveCamera() end end)
game:BindToClose(saveCamera)
