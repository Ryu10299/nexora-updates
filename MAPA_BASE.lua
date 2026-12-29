-- Nexora V1.1 Oficial 5.1.0 | ModuleScript MapaBase em ServerScriptService
-- Template/spawn permanentes: nao entram em cenas nem sao apagados.
local B={}
local Players=game:GetService("Players")
local names={template=true,baseplate=true,spawnpoint=true,spawpoint=true,spawnlocation=true}
local INTERNAL={OrdemPecas=true,["3DModelos"]=true,Pistas=true,NexoraVisualTokens=true,NexoraColisoes=true,Mapas=true}
local function clean(s) return tostring(s):lower():gsub("[%s_%-]","") end
local function internal(o)
 local n=o
 while n and n~=workspace do
  if INTERNAL[n.Name] or Players:GetPlayerFromCharacter(n) then return true end
  n=n.Parent
 end
 return false
end
function B.marked(o)
 return o:GetAttribute("NexoraPermanente")==true or o:IsA("SpawnLocation") or names[clean(o.Name)]==true
end
function B.snapshotMarked(node)
 local attr=(node.attrs or {}).NexoraPermanente
 return attr==true or node.class=="SpawnLocation" or names[clean(node.name)]==true or node.name=="NexoraBasePermanente"
end
function B.contains(o)
 local n=o
 while n and n~=workspace do if B.marked(n) or n.Name=="NexoraBasePermanente" then return true end;n=n.Parent end
 return false
end
function B.solid(o)
 local all={o};for _,d in ipairs(o:GetDescendants()) do all[#all+1]=d end
 for _,p in ipairs(all) do if p:IsA("BasePart") then p.Anchored=true;p.CanCollide=true;p.CanTouch=true end end
end
function B.refresh()
 local fixed=workspace:FindFirstChild("NexoraBasePermanente")
 if not fixed then fixed=Instance.new("Folder");fixed.Name="NexoraBasePermanente";fixed:SetAttribute("NexoraGerenciado",true);fixed.Parent=workspace end
 -- Promove bases/spawns aninhados antes de apagar o modelo pai; CFrame global permanece.
 for _,o in ipairs(workspace:GetDescendants()) do
  if o.Parent and not internal(o) and B.marked(o) then
   local protectedAncestor=false;local a=o.Parent
   while a and a~=workspace do if B.marked(a) or a==fixed then protectedAncestor=true;break end;a=a.Parent end
   if not protectedAncestor and o.Parent~=workspace then o.Parent=fixed end
   B.solid(o)
  end
 end
 B.solid(fixed)
 return fixed
end
function B.freezePlayers()
 local saved={}
 for _,p in ipairs(Players:GetPlayers()) do
  local character=p.Character;local root=character and character:FindFirstChild("HumanoidRootPart")
  if root and root:IsA("BasePart") then
   saved[#saved+1]={part=root,anchored=root.Anchored,cf=root.CFrame};root.Anchored=true
  end
 end
 return saved
end
function B.releasePlayers(saved)
 B.refresh()
 for _,state in ipairs(saved or {}) do
  pcall(function()
   if state.part.Parent then state.part.CFrame=state.cf;state.part.AssemblyLinearVelocity=Vector3.new(0,0,0);state.part.AssemblyAngularVelocity=Vector3.new(0,0,0);state.part.Anchored=state.anchored end
  end)
 end
end
return B
