-- Nexora V1.2 Oficial 5.2.1 | ModuleScript MeshRegras em ServerScriptService
-- Conversao em copias; nao modifica nem remove Unions do Workspace.
local M={}
local Asset=game:GetService("AssetService")
local assetCache={};local cacheOrder={}
local function trimCache()
 while #cacheOrder>8 do local id=table.remove(cacheOrder,1);if assetCache[id] then assetCache[id]:Destroy();assetCache[id]=nil end end
end
local function vec(v) return {v.X,v.Y,v.Z} end
local function v3(a) return Vector3.new(a[1],a[2],a[3]) end
local function published(uri) return type(uri)=="string" and (uri:match("^rbxassetid://%d+$") or uri:match("^https?://") or uri:match("^rbxasset://")) end
local function sourceRef(o)
 local current=o;local path={}
 while current and current~=workspace do
  local id=current:GetAttribute("AssetId")
  if type(id)=="number" and id>0 then return {asset=id,path=path} end
  local parent=current.Parent;if not parent then break end
  local index=0
  for _,child in ipairs(parent:GetChildren()) do
   if child.Name==current.Name and child.ClassName==current.ClassName then index=index+1 end
   if child==current then break end
  end
  table.insert(path,1,{name=current.Name,class=current.ClassName,index=index});current=parent
 end
 return nil
end
local function editableData(part)
 local edit
 local ok,res=pcall(function()
  local sources={}
  pcall(function() table.insert(sources,part.MeshContent) end)
  pcall(function() table.insert(sources,Content.fromObject(part)) end)
  local last
  for _,source in ipairs(sources) do
   local ok,result=pcall(function() return Asset:CreateEditableMeshAsync(source,{FixedSize=true}) end)
   if ok and result then edit=result;break end;last=result
  end
  if not edit then error("Memoria de malha indisponivel"..(last and ": "..tostring(last) or "")) end
  local vertices=edit:GetVertices();local faces=edit:GetFaces()
  if #vertices>6000 or #faces>8000 then error("Malha excede 6000 vertices/8000 faces; publique-a como asset") end
  local d={vertices={},faces={}};local ids={}
  for i,id in ipairs(vertices) do ids[id]=i;d.vertices[i]=vec(edit:GetPosition(id)) end
  for _,f in ipairs(faces) do
   local points=edit:GetFaceVertices(f)
   if #points~=3 then error("Face nao triangular") end
   local item={v={ids[points[1]],ids[points[2]],ids[points[3]]},n={},uv={},c={}}
   local okN,normals=pcall(function() return edit:GetFaceNormals(f) end);if not okN then normals={} end
   local okU,uvs=pcall(function() return edit:GetFaceUVs(f) end);if not okU then uvs={} end
   local okC,colors=pcall(function() return edit:GetFaceColors(f) end);if not okC then colors={} end
   for i=1,3 do
    if normals[i] then item.n[i]=vec(edit:GetNormal(normals[i])) else item.n[i]={0,1,0} end
    if uvs[i] then local uv=edit:GetUV(uvs[i]);item.uv[i]={uv.X,uv.Y} else item.uv[i]={0,0} end
    if colors[i] then local c=edit:GetColor(colors[i]);item.c[i]={c.R,c.G,c.B,edit:GetColorAlpha(colors[i])} else item.c[i]={1,1,1,1} end
   end
   table.insert(d.faces,item)
  end
  return d
 end)
 if edit then edit:Destroy() end
 if not ok then error("Nao foi possivel guardar a geometria de '"..tostring(part.Name).."'. Unions sem asset de origem exigem leitura da malha gerada, que pode ser recusada pelo Roblox. Importe/publice um modelo com essa Union, ou use MeshPart publicado. Detalhe: "..tostring(res)) end
 return res
end
function M.convertUnion(o)
 if not o:IsA("PartOperation") then error("Objeto nao e uma Union/CSG") end
 -- Uma unica celula Voronoi conserva todo o volume, sem cortar em pedacos.
 -- Exige Solid Modeling On Meshes. Nunca usar Sweep: ele fecharia os buracos.
 local ok,result=pcall(function()
  return game:GetService("GeometryService"):FragmentAsync(o,{o.Position},{SplitApart=false,CollisionFidelity=Enum.CollisionFidelity.PreciseConvexDecomposition,RenderFidelity=Enum.RenderFidelity.Automatic})
 end)
 if not ok then error("Conversao de '"..o.Name.."' bloqueada. Habilite Solid Modeling On Meshes no Studio. "..tostring(result)) end
 if type(result)~="table" or #result~=1 or not result[1].Instance or not result[1].Instance:IsA("MeshPart") then
  for _,entry in ipairs(type(result)=="table" and result or {}) do if entry.Instance then entry.Instance:Destroy() end end
  error("Conversao nao produziu uma unica MeshPart para "..o.Name)
 end
 local mesh=result[1].Instance
 mesh.Name=o.Name;mesh.CFrame=o.CFrame;mesh.Size=o.Size;mesh.Anchored=true;mesh.CanCollide=false;mesh.CanTouch=false
 return mesh
end
local function fidelity(o)
 local value="PreciseConvexDecomposition"
 pcall(function() value=o.CollisionFidelity.Name end)
 return value
end
local function collisionEnum(name)
 return Enum.CollisionFidelity[name or "PreciseConvexDecomposition"] or Enum.CollisionFidelity.PreciseConvexDecomposition
end
function M.capture(o)
 if o:IsA("PartOperation") then
  local source=sourceRef(o)
  if source then return {source=source,sourceUnion=true,class=o.ClassName,collision=fidelity(o)} end
  local mesh=M.convertUnion(o)
  local ok,data=pcall(function() return {inline=editableData(mesh),converted=true,collision=fidelity(mesh)} end)
  mesh:Destroy()
  if not ok then error(data) end
  return data
 end
 if o:GetAttribute("NexoraMeshInline")==true then return {inline=editableData(o),converted=true,collision=fidelity(o)} end
 local uri=o.MeshId
 if not published(uri) then local ok,c=pcall(function() return o.MeshContent end);if ok and c then uri=c.Uri end end
 if published(uri) then
  local ref={uri=uri,source=sourceRef(o),collision=fidelity(o)}
  pcall(function() ref.render=o.RenderFidelity.Name end)
  pcall(function() ref.doubleSided=o.DoubleSided end)
  return ref
 end
 local ref=sourceRef(o)
 if ref then return {source=ref,collision=fidelity(o)} end
 return {inline=editableData(o),collision=fidelity(o)}
end
local function loadReference(ref,expected)
 local pack=assetCache[ref.asset];local ok=pack~=nil
 if not pack then ok,pack=pcall(function() return Asset:LoadAssetAsync(ref.asset) end) end
 if not ok or not pack then ok,pack=pcall(function() return game:GetService("InsertService"):LoadAsset(ref.asset) end) end
 if not ok or not pack then error("Sem permissao para asset "..tostring(ref.asset)) end
 if not assetCache[ref.asset] then
  for _,o in ipairs(pack:GetDescendants()) do if o:IsA("LuaSourceContainer") then o:Destroy() end end
  assetCache[ref.asset]=pack;table.insert(cacheOrder,ref.asset);trimCache()
 end
 local found=pack
 for _,step in ipairs(ref.path or {}) do
  local nextObject;local count=0
  for _,c in ipairs(found:GetChildren()) do
   if c.Name==step.name and c.ClassName==step.class then count=count+1;if count==step.index then nextObject=c;break end end
  end
  if not nextObject then error("Referencia de malha mudou no asset "..tostring(ref.asset)) end
  found=nextObject
 end
 if not found:IsA("MeshPart") and not found:IsA("PartOperation") then error("Referencia nao e MeshPart/Union") end
 if expected and found.ClassName~=expected then error("Classe da referencia mudou no asset "..tostring(ref.asset)) end
 local clone=found:Clone()
 if not clone then error("MeshPart nao clonavel") end
 for _,c in ipairs(clone:GetChildren()) do c:Destroy() end -- os filhos sao reconstruidos pelos nodes
 return clone
end
local function buildInline(d,collision)
 if type(d)~="table" or type(d.vertices)~="table" or type(d.faces)~="table" or #d.vertices>12000 or #d.faces>16000 then error("Dados da malha invalidos") end
 local edit=Asset:CreateEditableMesh();if not edit then error("Memoria de EditableMesh indisponivel") end
 local part
 local ok,err=pcall(function()
  local vertices={}
  for i,p in ipairs(d.vertices) do vertices[i]=edit:AddVertex(v3(p)) end
  for _,f in ipairs(d.faces) do
   local face=edit:AddTriangle(vertices[f.v[1]],vertices[f.v[2]],vertices[f.v[3]])
   local normals={};local uvs={};local colors={}
   for i=1,3 do
    normals[i]=edit:AddNormal(v3(f.n[i]));uvs[i]=edit:AddUV(Vector2.new(f.uv[i][1],f.uv[i][2]))
    local c=f.c[i];colors[i]=edit:AddColor(Color3.new(c[1],c[2],c[3]),c[4])
   end
   edit:SetFaceNormals(face,normals);edit:SetFaceUVs(face,uvs);edit:SetFaceColors(face,colors)
  end
  -- Conteudo replicavel para os clientes; nao guardar o URI efemero no DataStore.
  local result,content=Asset:CreateDataModelContentAsync(Content.fromObject(edit))
  if result~=Enum.CreateContentResult.Success then error("Falha ao replicar malha: "..tostring(result)) end
  part=Asset:CreateMeshPartAsync(content,{CollisionFidelity=collisionEnum(collision),RenderFidelity=Enum.RenderFidelity.Automatic})
 end)
 edit:Destroy()
 if not ok then if part then part:Destroy() end;error("Reconstrucao da malha bloqueada; habilite Mesh/Image APIs. "..tostring(err)) end
 return part
end
function M.build(ref,legacyUri)
 ref=ref or {uri=legacyUri}
 if ref.sourceUnion then return loadReference(ref.source,ref.class) end
 if ref.inline then local part=buildInline(ref.inline,ref.collision);part:SetAttribute("NexoraMeshInline",true);return part end
 -- A referencia ao modelo conserva propriedades de malha que nao sao gravaveis em runtime.
 if ref.source then
  local ok,part=pcall(loadReference,ref.source,"MeshPart")
  if ok then
   if ref.collision and part.CollisionFidelity~=collisionEnum(ref.collision) then
    local generated;local texture=part.TextureContent;local render=part.RenderFidelity
    local ready,why=pcall(function()
     generated=Asset:CreateMeshPartAsync(part.MeshContent,{CollisionFidelity=collisionEnum(ref.collision),RenderFidelity=render})
     part:ApplyMesh(generated);part.TextureContent=texture;part.RenderFidelity=render
    end)
    if generated then generated:Destroy() end
    if not ready then part:Destroy();error("Fidelidade de colisao da cena indisponivel: "..tostring(why)) end
   end
   return part
  end
  if not published(ref.uri) then error(part) end
 end
 if not published(ref.uri) then error("MeshPart sem referencia persistente de malha") end
 local part=Asset:CreateMeshPartAsync(Content.fromUri(ref.uri),{CollisionFidelity=collisionEnum(ref.collision),RenderFidelity=ref.render and Enum.RenderFidelity[ref.render] or Enum.RenderFidelity.Automatic})
 if ref.doubleSided==true and not part.DoubleSided then
  part:Destroy();error("Malha DoubleSided exige referencia de modelo importado para preservar as duas faces")
 end
 return part
end
-- Somente nas copias de colisao: o visual/catalogo nunca e alterado.
function M.collisionPart(o)
 local precise=Enum.CollisionFidelity.PreciseConvexDecomposition
 if o:IsA("MeshPart") then
  if o.CollisionFidelity~=precise then
   local generated
   local ok,err=pcall(function()
    generated=Asset:CreateMeshPartAsync(o.MeshContent,{CollisionFidelity=precise,RenderFidelity=o.RenderFidelity})
    o:ApplyMesh(generated)
   end)
   if generated then generated:Destroy() end
   if not ok then error("Colisao precisa indisponivel para '"..o.Name.."': "..tostring(err)) end
  end
 elseif o:IsA("PartOperation") and o.CollisionFidelity~=precise then
  local set=pcall(function() o.CollisionFidelity=precise end)
  if not set or o.CollisionFidelity~=precise then
   local part=M.convertUnion(o)
   for _,child in ipairs(o:GetChildren()) do child.Parent=part end
   part.Parent=o.Parent;o:Destroy();return part
  end
 elseif o:IsA("Part") then
  local mesh=o:FindFirstChildOfClass("SpecialMesh")
  if mesh and mesh.MeshType==Enum.MeshType.FileMesh then
   local part=Asset:CreateMeshPartAsync(Content.fromUri(mesh.MeshId),{CollisionFidelity=precise})
   part.Name=o.Name;part.Size=part.MeshSize*mesh.Scale;part.CFrame=o.CFrame*CFrame.new(mesh.Offset)
   part.Parent=o.Parent;o:Destroy();return part
  end
 end
 return o
end
return M
