-- Nexora Tabletop V3.5 oficial
-- Script | ServerScriptService | MapServer
-- Explorador somente leitura, restrito ao Mestre e a Workspace.Mapas.
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local function ensure(parent,name,class)
 local o=parent:FindFirstChild(name)
 if o then
  if not o:IsA(class) then warn("[Nexora] Objeto incompatível: "..name);return nil end
  return o
 end
 o=Instance.new(class);o.Name=name;o.Parent=parent;return o
end
local function root() return ensure(workspace,"Mapas","Folder") end
root()
local rem=ensure(RS,"OrdemRemotes","Folder");if not rem then return end
local browse=ensure(rem,"MapasDados","RemoteFunction");if not browse then return end
local ids=setmetatable({},{__mode="k"})
local objects=setmetatable({},{__mode="v"})
local sequence=0
local function id(o,r)
 if o==r then return "root" end
 if not ids[o] then sequence=sequence+1;ids[o]="map_"..sequence;objects[ids[o]]=o end
 return ids[o]
end
local last={}
local function details(o)
 local d={{campo="Nome",valor=o.Name},{campo="Classe",valor=o.ClassName}}
 local function add(name)
  local ok,v=pcall(function() return o[name] end)
  if ok then table.insert(d,{campo=name,valor=tostring(v)}) end
 end
 if o:IsA("BasePart") then
  for _,n in ipairs({"Position","Size","Anchored","CanCollide","Transparency"}) do add(n) end
 elseif o:IsA("Light") then
  for _,n in ipairs({"Enabled","Brightness","Color","Shadows"}) do add(n) end
 elseif o:IsA("Decal") or o:IsA("Texture") then add("Texture")
 elseif o:IsA("ValueBase") then add("Value") end
 return d
end
browse.OnServerInvoke=function(player,nodeId,offset)
 if player:GetAttribute("NexoraPapel")~="Mestre" then return {erro="Explorador disponível apenas ao Mestre."} end
 local now=os.clock()
 if last[player] and now-last[player]<.15 then return {erro="Aguarde um instante.",limite=true} end
 last[player]=now
 local r=root();if not r then return {erro="Workspace.Mapas existe, mas não é uma Folder. Renomeie esse objeto antes de usar Map."} end
 if nodeId~=nil and type(nodeId)~="string" then return {erro="Nó inválido."} end
 local node=(not nodeId or nodeId=="root") and r or objects[nodeId]
 if not node or (node~=r and not node:IsDescendantOf(r)) then return {erro="Objeto removido ou fora de Mapas.",removido=true} end
 offset=tonumber(offset) or 0
 if offset~=offset or offset<0 or offset>100000 or offset%1~=0 then return {erro="Página inválida."} end
 local children=node:GetChildren()
 table.sort(children,function(a,b)
  local af,bf=a:IsA("Folder") or a:IsA("Model"),b:IsA("Folder") or b:IsA("Model")
  if af~=bf then return af end
  if a.Name~=b.Name then return a.Name:lower()<b.Name:lower() end
  if a.ClassName~=b.ClassName then return a.ClassName<b.ClassName end
  return id(a,r)<id(b,r)
 end)
 local entries={}
 for i=offset+1,math.min(#children,offset+150) do
  local o=children[i]
  table.insert(entries,{id=id(o,r),nome=o.Name,classe=o.ClassName,filhos=#o:GetChildren()})
 end
 local crumbs={};local current=node
 while current do
  table.insert(crumbs,1,{id=id(current,r),nome=current.Name})
  if current==r then break end;current=current.Parent
 end
 return {id=id(node,r),nome=node.Name,classe=node.ClassName,parent=node~=r and id(node.Parent,r) or nil,
  caminho=crumbs,propriedades=details(node),itens=entries,total=#children,offset=offset,
  proxima=offset+150<#children and offset+150 or nil}
end
Players.PlayerRemoving:Connect(function(p) last[p]=nil end)
print("[Nexora] MapServer V3.5 pronto; Workspace.Mapas, somente leitura.")
