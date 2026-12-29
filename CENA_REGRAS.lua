-- Nexora V1.2 Oficial 5.2.1 | ModuleScript em ServerScriptService: CenaRegras
-- Serializacao sem scripts; luzes e referencias internas preservadas.
local Mesh=require(script.Parent:WaitForChild("MeshRegras"))
local Base=require(script.Parent:WaitForChild("MapaBase"))
local R={}
local COMMON={"Archivable"}
local GROUPS={
 {"PartOperation",{"UsePartColor","SmoothingAngle","CollisionFidelity"}},
 {"Model",{"PrimaryPart"}},
 {"BasePart",{"CFrame","PivotOffset","Size","Color","Material","MaterialVariant","Transparency","Reflectance","Anchored","CanCollide","CanTouch","CanQuery","CastShadow","CollisionGroup"}},
 {"Part",{"Shape","TopSurface","BottomSurface","LeftSurface","RightSurface","FrontSurface","BackSurface"}},
 {"MeshPart",{"MeshId","TextureID","RenderFidelity","CollisionFidelity"}},
 {"SpecialMesh",{"MeshType","MeshId","TextureId","Scale","Offset","VertexColor"}},
 {"SurfaceAppearance",{"ColorMap","MetalnessMap","NormalMap","RoughnessMap","AlphaMode"}},
 {"Decal",{"Texture","Color3","Transparency","Face"}},
 {"Texture",{"StudsPerTileU","StudsPerTileV","OffsetStudsU","OffsetStudsV"}},
 {"Attachment",{"CFrame","Visible"}},
 {"Humanoid",{"MaxHealth","Health","WalkSpeed","HipHeight","JumpPower","UseJumpPower","DisplayDistanceType"}},
 {"Motor6D",{"Transform"}},
 {"SpawnLocation",{"Neutral","TeamColor","Duration","Enabled"}},
 {"JointInstance",{"Part0","Part1","C0","C1","Enabled"}},
 {"WeldConstraint",{"Part0","Part1","Enabled"}},
 {"Constraint",{"Attachment0","Attachment1","Enabled","Visible"}},
 {"Light",{"Brightness","Color","Enabled","Shadows"}},
 {"PointLight",{"Range"}},
 {"SpotLight",{"Angle","Face","Range"}},
 {"SurfaceLight",{"Angle","Face","Range"}},
 {"SurfaceGui",{"Face","CanvasSize","PixelsPerStud","SizingMode","AlwaysOnTop","LightInfluence","Enabled"}},
 {"BillboardGui",{"Size","StudsOffset","AlwaysOnTop","LightInfluence","Enabled"}},
 {"GuiObject",{"Size","Position","AnchorPoint","BackgroundColor3","BackgroundTransparency","BorderSizePixel","Visible","ZIndex","Rotation","ClipsDescendants"}},
 {"TextLabel",{"Text","TextSize","TextColor3","TextTransparency","Font","TextWrapped","TextXAlignment","TextYAlignment"}},
 {"ImageLabel",{"Image","ImageColor3","ImageTransparency","ScaleType"}},
 {"Animation",{"AnimationId"}},
 {"UICorner",{"CornerRadius"}},
 {"UIStroke",{"Color","Thickness","Transparency","Enabled","ApplyStrokeMode"}},
 {"ValueBase",{"Value"}},
 {"ParticleEmitter",{"Enabled","Rate","Texture","Lifetime","Speed","Rotation","RotSpeed","SpreadAngle","Color","Transparency","Size","LightEmission"}},
 {"Sound",{"SoundId","Volume","PlaybackSpeed","Looped","RollOffMaxDistance","RollOffMinDistance"}},
}
local function encode(v,ids)
 local t=typeof(v)
 if t=="string" or t=="boolean" then return v end
 if t=="number" then if v~=v or math.abs(v)==math.huge then error("Numero invalido na cena") end;return v end
 if t=="Vector3" then return {k=t,v={v.X,v.Y,v.Z}} end
 if t=="Vector2" then return {k=t,v={v.X,v.Y}} end
 if t=="Color3" then return {k=t,v={v.R,v.G,v.B}} end
 if t=="CFrame" then return {k=t,v={v:GetComponents()}} end
 if t=="UDim" then return {k=t,v={v.Scale,v.Offset}} end
 if t=="UDim2" then return {k=t,v={v.X.Scale,v.X.Offset,v.Y.Scale,v.Y.Offset}} end
 if t=="EnumItem" then return {k=t,enum=tostring(v.EnumType):gsub("Enum%.",""),v=v.Name} end
 if t=="NumberRange" then return {k=t,v={v.Min,v.Max}} end
 if t=="NumberSequence" or t=="ColorSequence" then
  local pts={};for _,p in ipairs(v.Keypoints) do
   local point={p.Time,encode(p.Value,ids)};if t=="NumberSequence" then point[3]=p.Envelope end
   table.insert(pts,point)
  end
  return {k=t,v=pts}
 end
 if t=="Instance" then return ids[v] and {k="ref",v=ids[v]} or nil end
 return nil
end
local function decode(x,objects)
 if type(x)~="table" then return x end
 local v=x.v
 if x.k=="Vector3" then return Vector3.new(table.unpack(v)) end
 if x.k=="Vector2" then return Vector2.new(table.unpack(v)) end
 if x.k=="Color3" then return Color3.new(table.unpack(v)) end
 if x.k=="CFrame" then return CFrame.new(table.unpack(v)) end
 if x.k=="UDim" then return UDim.new(table.unpack(v)) end
 if x.k=="UDim2" then return UDim2.new(table.unpack(v)) end
 if x.k=="EnumItem" then return Enum[x.enum][v] end
 if x.k=="NumberRange" then return NumberRange.new(table.unpack(v)) end
 if x.k=="NumberSequence" then local pts={};for _,p in ipairs(v) do table.insert(pts,NumberSequenceKeypoint.new(p[1],p[2],p[3] or 0)) end;return NumberSequence.new(pts) end
 if x.k=="ColorSequence" then local pts={};for _,p in ipairs(v) do table.insert(pts,ColorSequenceKeypoint.new(p[1],decode(p[2],objects))) end;return ColorSequence.new(pts) end
 if x.k=="ref" then return objects[v] end
 return nil
end
local function skip(o) return Base.contains(o) or o:IsA("LuaSourceContainer") or o:IsA("Camera") or o:IsA("Terrain") or o:IsA("PackageLink") end
function R.capture(roots)
 local ids={};local list={};local top={}
 local function visit(o,parent)
  if skip(o) then return end

  if #list>=6000 then error("Cena excede 6000 objetos cenicos") end
  local n=#list+1;ids[o]=n;list[n]={id=n,parent=parent,class=o.ClassName,name=o.Name,props={},attrs={}};top[n]=o
  for _,child in ipairs(o:GetChildren()) do visit(child,n) end
 end
 for _,o in ipairs(roots) do visit(o,nil) end
 for i,node in ipairs(list) do
  local o=top[i]
  if o:IsA("MeshPart") or o:IsA("PartOperation") then
   node.mesh=Mesh.capture(o);node.class=node.mesh.sourceUnion and o.ClassName or "MeshPart"
  end
  local names={};for _,n in ipairs(COMMON) do names[n]=true end
  for _,g in ipairs(GROUPS) do if o:IsA(g[1]) then for _,n in ipairs(g[2]) do names[n]=true end end end
  for n in pairs(names) do local ok,v=pcall(function() return o[n] end);if ok then node.props[n]=encode(v,ids) end end
  for n,v in pairs(o:GetAttributes()) do node.attrs[n]=encode(v,ids) end
 end
 return list
end
function R.build(nodes)
 if type(nodes)~="table" or #nodes>6000 then error("Geometria de cena invalida") end
 -- Remove bases/spawns presentes em snapshots antigos e remapeia referencias.
 local index={};local excluded={};local filtered={}
 for i,node in ipairs(nodes) do
  if type(node)~="table" or type(node.name)~="string" or type(node.class)~="string" then error("Objeto de cena invalido") end
  if node.parent and (type(node.parent)~="number" or node.parent<1 or node.parent>=i or node.parent%1~=0) then error("Hierarquia invalida") end
  excluded[i]=Base.snapshotMarked(node) or (node.parent and excluded[node.parent]) or false
  if not excluded[i] then index[i]=#filtered+1;filtered[#filtered+1]=node end
 end
 local function remap(value)
  if type(value)~="table" then return value end
  if value.k=="ref" then return index[value.v] and {k="ref",v=index[value.v]} or nil end
  local copy={};for k,v in pairs(value) do copy[k]=remap(v) end;return copy
 end
 local kept={}
 for i,node in ipairs(filtered) do
  local copy=remap(node);copy.parent=node.parent and index[node.parent] or nil;copy.id=i;kept[i]=copy
 end
 nodes=kept
 local objects={};local roots={}
 local ok,err=pcall(function()
  for i,node in ipairs(nodes) do
   if type(node)~="table" or type(node.class)~="string" or type(node.name)~="string" then error("Objeto de cena invalido") end
   local o
   if node.class=="MeshPart" or (node.mesh and node.mesh.sourceUnion) then
    local ref=node.mesh
     local saved=(node.props or {}).CollisionFidelity
     if saved and ref and not ref.collision then
      local copy={};for k,v in pairs(ref) do copy[k]=v end
      copy.collision=type(saved)=="table" and saved.v or saved;ref=copy
     end
     o=Mesh.build(ref,(node.props or {}).MeshId)
   elseif node.class=="SurfaceAppearance" then
    local maps={}
    for _,name in ipairs({"ColorMap","MetalnessMap","NormalMap","RoughnessMap"}) do
     local uri=(node.props or {})[name];if type(uri)=="string" and uri~="" then maps[name]=Content.fromUri(uri) end
    end
    o=game:GetService("AssetService"):CreateSurfaceAppearanceAsync(maps)
   else o=Instance.new(node.class) end
   if skip(o) then o:Destroy();error("Classe nao permitida no snapshot") end
   o.Name=node.name;objects[i]=o
  end
  for i,node in ipairs(nodes) do
   if node.parent then
    if not objects[node.parent] or node.parent>=i then error("Hierarquia invalida") end
    objects[i].Parent=objects[node.parent]
   else table.insert(roots,objects[i]) end
  end
  for i,node in ipairs(nodes) do
   local o=objects[i]
   for name,value in pairs(node.props or {}) do
    local mapProperty=node.class=="SurfaceAppearance" and (name=="ColorMap" or name=="MetalnessMap" or name=="NormalMap" or name=="RoughnessMap")
    if not mapProperty and not (node.class=="MeshPart" and (name=="MeshId" or name=="DoubleSided" or name=="RenderFidelity" or name=="CollisionFidelity")) then
     local decoded=decode(value,objects)
     local set,why=pcall(function() o[name]=decoded end)
     if not set then
      local read,current=pcall(function() return o[name] end)
      if not read or current~=decoded then error(node.name.."."..name..": "..tostring(why)) end
     end
    end
   end
   for name,value in pairs(node.attrs or {}) do o:SetAttribute(name,decode(value,objects)) end
   if o:IsA("BasePart") then o.Anchored=true;o.CanCollide=(node.props or {}).CanCollide==true;o.CanTouch=(node.props or {}).CanTouch==true end
  end
 end)
 if not ok then for _,o in pairs(objects) do pcall(function() o:Destroy() end) end;error(err) end
 return roots
end
function R.summaries(nodes)
 local entries={}
 for _,n in ipairs(nodes or {}) do if not n.parent then table.insert(entries,{nome=n.name,tipo=n.class=="MeshPart" and "MeshPart" or "Modelo"}) end end
 return entries
end
return R
