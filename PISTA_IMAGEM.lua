-- Nexora V1.1 Oficial 5.1.0 | ModuleScript PistaImagem em ServerScriptService
-- Fonte fisica editavel: duas faces independentes em uma parte de 0.1 stud.
local PistaImagem={}
function PistaImagem.criar(nome,frente,tras)
 local m=Instance.new("Model");m.Name=nome
 local p=Instance.new("Part");p.Name="ImagemPista";p.Size=Vector3.new(3,4,.1)
 p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
 p.Transparency=1;p.CastShadow=false
 p.Color=Color3.fromRGB(245,245,245);p.Material=Enum.Material.SmoothPlastic
 p.CFrame=CFrame.new(0,2,0);p.Parent=m;m.PrimaryPart=p
 for _,face in ipairs({{Enum.NormalId.Front,frente,"Frente"},{Enum.NormalId.Back,tras,"Tras"}}) do
  local d=Instance.new("Decal");d.Name=face[3];d.Face=face[1];d.Texture=face[2];d.Transparency=0;d.Parent=p
 end
 m:SetAttribute("ImagemPista",true);m:SetAttribute("Frente",frente);m:SetAttribute("Tras",tras)
 m:SetAttribute("Pista",true)
 return m
end
return PistaImagem
