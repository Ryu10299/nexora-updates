-- Nexora V1.1 Oficial 5.1.0 | evolução integrada da V4.2
local Http=game:GetService("HttpService")
local U={}
function U.id() return (Http:GenerateGUID(false):gsub("%-","")) end
function U.validId(s) return type(s)=="string" and #s==32 and s:match("^%x+$")~=nil end
function U.copy(t) if type(t)~="table" then return t end local r={};for k,v in pairs(t) do r[k]=U.copy(v) end;return r end
function U.retry(fn)
 local ok,r
 for n=1,3 do ok,r=pcall(fn);if ok then return r end;if n<3 then task.wait(n) end end
 error("Serviço Roblox indisponível. Tente novamente. "..tostring(r))
end
function U.read(store,key)
 local opt=Instance.new("DataStoreGetOptions");opt.UseCache=false
 return U.retry(function() return store:GetAsync(key,opt) end)
end
function U.hash(s)
 local a,b=1,0
 for i=1,#s do a=(a+s:byte(i))%65521;b=(b+a)%65521 end
 return tostring(b*65536+a)
end
function U.rate(cache,p,limit,window)
 local now=os.clock();local v=cache[p]
 if not v or now-v.t>=window then v={t=now,n=0};cache[p]=v end
 v.n=v.n+1;return v.n<=limit
end
function U.ensure(parent,name,class)
 local o=parent:FindFirstChild(name)
 if o and not o:IsA(class) then error("Objeto incompatível: "..name) end
 if not o then o=Instance.new(class);o.Name=name;o.Parent=parent end
 return o
end
return U
