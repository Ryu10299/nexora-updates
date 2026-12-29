-- Nexora V1.1 Oficial 5.1.0 | visual azul-escuro/preto da base preservado
local RS=game:GetService("ReplicatedStorage")
local Players=game:GetService("Players")
local p=Players.LocalPlayer
local pg=p:WaitForChild("PlayerGui")
local rem=RS:WaitForChild("NexoraMesaRemotes",30);if not rem then return end
local ctl=rem:WaitForChild("Control",10);if not ctl then return end
local g=Instance.new("ScreenGui");g.Name="NexoraMesaGui";g.ResetOnSpawn=false;g.Parent=pg
local b=Instance.new("TextButton");b.Name="VoltarLobby";b.Text="Lobby";b.Font=Enum.Font.GothamBold;b.TextSize=13
b.BackgroundColor3=Color3.fromRGB(25,22,44);b.TextColor3=Color3.fromRGB(240,236,255)
b.Size=UDim2.fromOffset(66,36);b.Position=UDim2.new(0,12,1,-48);b.Parent=g
local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,8);corner.Parent=b
local status=Instance.new("TextLabel");status.BackgroundTransparency=1;status.TextColor3=Color3.fromRGB(240,236,255)
status.TextSize=12;status.TextWrapped=true;status.Size=UDim2.new(.7,0,0,42);status.Position=UDim2.new(0,88,1,-50);status.Parent=g
b.Activated:Connect(function()
 b.Text="…";local ok,r=pcall(function() return ctl:InvokeServer("lobby") end)
 if not ok or (type(r)=="table" and r.erro) then status.Text=ok and r.erro or "Falha de conexão. Tente novamente.";b.Text="Lobby" end
end)
local recovery=Instance.new("Frame");recovery.Name="ErroEntradaMesa";recovery.AnchorPoint=Vector2.new(.5,.5)
recovery.Position=UDim2.fromScale(.5,.5);recovery.Size=UDim2.new(.9,0,.45,0);recovery.BackgroundColor3=Color3.fromRGB(17,15,30)
recovery.BorderSizePixel=0;recovery.Visible=false;recovery.Parent=g
local rc=Instance.new("UICorner");rc.CornerRadius=UDim.new(0,12);rc.Parent=recovery
local texto=Instance.new("TextLabel");texto.Position=UDim2.fromOffset(16,16);texto.Size=UDim2.new(1,-32,1,-88)
texto.BackgroundTransparency=1;texto.TextWrapped=true;texto.TextSize=15;texto.Font=Enum.Font.GothamMedium
texto.TextColor3=Color3.fromRGB(240,236,255);texto.Parent=recovery
local voltar=Instance.new("TextButton");voltar.Position=UDim2.new(0,16,1,-60);voltar.Size=UDim2.new(1,-32,0,44)
voltar.Text="Voltar ao Lobby";voltar.TextSize=15;voltar.Font=Enum.Font.GothamBold;voltar.BackgroundColor3=Color3.fromRGB(86,58,150)
voltar.TextColor3=Color3.fromRGB(240,236,255);voltar.Parent=recovery
voltar.Activated:Connect(function()
 local ok,res=pcall(function() return ctl:InvokeServer("lobby") end)
 if not ok or (type(res)=="table" and res.erro) then texto.Text=ok and res.erro or "Falha de conexao. Tente novamente." end
end)
rem.Aviso.OnClientEvent:Connect(function(d)
 status.Text=d.erro or d.mensagem or "";b.Text="Lobby"
 if d.erro then texto.Text=d.erro;recovery.Visible=true end
end)
-- Importação é explícita e disponível somente ao dono; nunca automática/global.
local function migrationButton()
 if p:GetAttribute("NexoraPapel")~="Mestre" then return end
 local i=b:Clone();i.Name="ImportarLegado";i.Text="Importar V4.2";i.Size=UDim2.fromOffset(118,36);i.Position=UDim2.new(0,12,1,-92);i.Parent=g
 local armed=false
 i.Activated:Connect(function()
  if not armed then armed=true;i.Text="Confirmar";status.Text="Importar somente seus dados legados nesta sala? Chaves antigas ficam intactas.";return end
  i.Text="…"
  local ok,r=pcall(function() return ctl:InvokeServer("importarLegado",{confirmar=true,sala=p:GetAttribute("NexoraSalaId")}) end)
  status.Text=ok and (r.erro or r.aviso or "Importação concluída. Retorne pelo lobby para recarregar.") or "Falha. Fonte legada preservada."
  i.Text="Importar V4.2";armed=false
 end)
end
local start=os.clock()
while not p:GetAttribute("NexoraSalaPronta") and os.clock()-start<90 do task.wait(.1) end
migrationButton()
