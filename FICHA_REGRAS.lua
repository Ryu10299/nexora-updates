-- Nexora V1.1 Oficial 5.1.0
-- TIPO: ModuleScript | ONDE: ReplicatedStorage | NOME: FichaRegras
-- Regras compartilhadas: atributos, pericias, fotos, combate e historico.
local R={}
R.atributos={"Agilidade","Força","Vigor","Intelecto","Presença"}
R.siglas={Agilidade="AGI",["Força"]="FOR",Vigor="VIG",Intelecto="INT",["Presença"]="PRE"}
R.grupos={
 {atributo="Agilidade",pericias={
  {"Acrobacia"},{"Crime",true},{"Furtividade"},{"Iniciativa"},{"Pilotagem",true},{"Pontaria"},{"Reflexos"}}},
 {atributo="Intelecto",pericias={
  {"Atualidades"},{"Ciências",true},{"Investigação"},{"Medicina"},{"Ocultismo",true},{"Profissão",true},{"Sobrevivência"},{"Tática",true},{"Tecnologia",true}}},
 {atributo="Presença",pericias={
  {"Adestramento",true},{"Artes",true},{"Diplomacia"},{"Enganação"},{"Intimidação"},{"Intuição"},{"Percepção"},{"Religião",true},{"Vontade"}}},
 {atributo="Força",pericias={{"Atletismo"},{"Luta"}}},
 {atributo="Vigor",pericias={{"Fortitude"}}},
}
R.pericias={}
for _,g in ipairs(R.grupos) do for _,p in ipairs(g.pericias) do R.pericias[p[1]]={atributo=g.atributo,somenteTreinada=p[2]==true} end end
R.alias={Ciencias="Ciências",Investigacao="Investigação",Profissao="Profissão",Tatica="Tática",Enganacao="Enganação",Intimidacao="Intimidação",Intuicao="Intuição",Percepcao="Percepção",Religiao="Religião"}
function R.inteiro(v,lo,hi,default)
 v=tonumber(v)
 if not v or v~=v or math.abs(v)==math.huge then return default end
 return math.clamp(math.floor(v),lo,hi)
end
R.coresInimigo={
 {nome="Vermelho",cor={220,45,65}},{nome="Roxo",cor={148,92,255}},
 {nome="Amarelo Dourado",cor={224,178,42}},{nome="Cinza",cor={140,150,165}},
 {nome="Branca",cor={238,244,255}},{nome="Laranja",cor={240,130,45}},
 {nome="Verde",cor={52,196,120}},{nome="Azul",cor={45,140,240}},
 {nome="Rosa",cor={236,110,170}},{nome="Marrom",cor={150,96,62}},
 {nome="Turquesa",cor={40,200,200}},{nome="Preta",cor={26,30,42}},
}
function R.corInimigo(nome)
 for _,c in ipairs(R.coresInimigo) do if c.nome==nome then return Color3.fromRGB(c.cor[1],c.cor[2],c.cor[3]) end end
 return Color3.fromRGB(140,150,165)
end
function R.nomeCorValido(nome)
 for _,c in ipairs(R.coresInimigo) do if c.nome==nome then return true end end
 return false
end
function R.novosAtributos()
 local t={};for _,n in ipairs(R.atributos) do t[n]=1 end;return t
end
function R.sanearAtributos(t)
 local out=R.novosAtributos()
 if type(t)=="table" then for _,n in ipairs(R.atributos) do out[n]=R.inteiro(t[n],1,100,1) end end
 return out
end
function R.sanearPericias(t)
 local out={}
 if type(t)=="table" then for k,v in pairs(t) do local n=R.alias[k] or k;if R.pericias[n] then out[n]=R.inteiro(v,0,99,0) end end end
 return out
end
function R.sanearTreinamento(t,bonus)
 local out={}
 for nome in pairs(R.pericias) do
  local v=type(t)=="table" and t[nome] or nil
  if v==nil and type(t)=="table" then for old,new in pairs(R.alias) do if new==nome then v=t[old] end end end
  if type(v)=="boolean" then out[nome]=v else out[nome]=(tonumber((bonus or {})[nome]) or 0)>0 end
 end
 return out
end
function R.sanearTripla(t)
 local out={0,0,0}
 if type(t)=="table" then for i=1,3 do out[i]=R.inteiro(t[i],-9999,9999,0) end end
 return out
end

-- Texto curto: sem caracteres de controle, sem espacos nas pontas.
function R.limpo(v,max)
 if type(v)~="string" then return nil end
 v=v:gsub("[%z\1-\31]",""):gsub("^%s*(.-)%s*$","%1")
 if v=="" then return nil end
 return v:sub(1,max or 40)
end

-- Foto: aceita "1234567" ou "rbxassetid://1234567".
function R.foto(v)
 if type(v)~="string" then return "" end
 v=v:gsub("%s","")
 local n=v:match("^rbxassetid://(%d+)$") or v:match("^(%d+)$")
 if n and #n<=20 then return "rbxassetid://"..n end
 return ""
end

-- Circulos de ritual: 1 a 4 (o quinto nao existe nesta mesa).
function R.circuloRitual(v)
 return R.inteiro(v,1,4,1)
end

-- Rolagem de formula de dano: "2d6+3", "1d8-1", "3d6".
function R.formula(txt,rng)
 if type(txt)~="string" then return nil end
 txt=txt:lower():gsub("%s","")
 if txt=="" or #txt>60 then return nil end
 rng=rng or math.random
 local total,dados,count=0,{},0
 local pos,first=1,true
 while pos<=#txt do
  count=count+1;if count>20 then return nil end
  local sign=1
  local ch=txt:sub(pos,pos)
  if ch=="+" or ch=="-" then
   if first then return nil end
   if ch=="-" then sign=-1 end
   pos=pos+1
  elseif not first then return nil end
  first=false
  local rest=txt:sub(pos)
  local q,l,term=rest:match("^(%d*)d(%d+)()")
  if l then
   q=(q=="" and 1 or tonumber(q));l=tonumber(l)
   if not q or q<1 or q>100 or l<1 or l>1000000 or #dados+q>100 then return nil end
   for _=1,q do local d=rng(1,l);total=total+sign*d;table.insert(dados,{d=d,l=l}) end
   pos=pos+term-1
  else
   local n,fin=rest:match("^(%d+)()")
   n=tonumber(n)
   if not n or n>1000000 then return nil end
   total=total+sign*n;pos=pos+fin-1
  end
 end
 return total,dados
end

-- Item de combate: nada e obrigatorio.
function R.combateItem(t)
 if type(t)~="table" then return nil end
 local o={}
 o.nome=R.limpo(t.nome,40) or "Item"
 o.dano=R.limpo(t.dano,30) or ""
 o.critico=R.inteiro(t.critico,0,100,0)
 o.tipo=R.limpo(t.tipo,30) or ""
 o.valorCrit=R.inteiro(t.valorCrit,0,999,0)
 o.alcance=R.limpo(t.alcance,30) or ""
 local p=R.limpo(t.pericia,20) or ""
 if p~="Pontaria" and p~="Luta" then p="" end
 o.pericia=p
 o.bio=type(t.bio)=="string" and t.bio:gsub("[%z\1-\8\11\12\14-\31]",""):sub(1,3000) or ""
 if type(t.id)=="string" and #t.id<=60 and t.id:match("^[%w_%-]+$") then o.id=t.id end
 return o
end
function R.sanearCombate(t)
 local out={}
 if type(t)~="table" then return out end
 for _,it in ipairs(t) do
  if #out>=40 then break end
  local o=R.combateItem(it)
  if o and o.id then table.insert(out,o) end
 end
 return out
end

--==============================================================
-- RITUAIS: ficha propria, somente dano (nao rola ataque)
--==============================================================
R.ritualElementos={"Sangue","Conhecimento","Energia","Morte","Medo"}
R.ritualExecucoes={"Padrão","Movimento","Completa"}
R.ritualAlcances={"Pessoal","Toque","Curto","Médio","Longo","Extremo","Ilimitado"}

local function naLista(lista,valor)
 if type(valor)~="string" then return nil end
 for _,v in ipairs(lista) do if v==valor then return v end end
 return nil
end

function R.ritualItem(t)
 if type(t)~="table" then return nil end
 local o={}
 o.nome=R.limpo(t.nome or t.n,40) or "Ritual"
 o.dano=R.limpo(t.dano,30) or ""
 o.elemento=naLista(R.ritualElementos,t.elemento) or ""
 o.circulo=R.circuloRitual(t.circulo or t.c)
 o.execucao=naLista(R.ritualExecucoes,t.execucao) or "Padrão"
 o.alcance=naLista(R.ritualAlcances,t.alcance) or ""
 o.area=R.limpo(t.area,60) or ""
 o.alvo=R.limpo(t.alvo,60) or ""
 o.duracao=R.limpo(t.duracao,60) or ""
 o.efeito=R.limpo(t.efeito,600) or ""
 o.resistencia=R.limpo(t.resistencia,80) or ""
 o.pericia="Ocultismo" -- obrigatoria
 o.danoDiscente=R.limpo(t.danoDiscente,30) or ""
 o.danoVerdadeiro=R.limpo(t.danoVerdadeiro,30) or ""
 o.bio=type(t.bio)=="string" and t.bio:gsub("[%z\1-\8\11\12\14-\31]",""):sub(1,3000) or ""
 if type(t.id)=="string" and #t.id<=60 and t.id:match("^[%w_%-]+$") then o.id=t.id end
 return o
end
function R.sanearRituais(t)
 local out={}
 if type(t)~="table" then return out end
 for i,it in ipairs(t) do
  if #out>=40 then break end
  local o=R.ritualItem(it)
  if o and not o.id and type(it.n)=="string" then o.id="LEG_RIT_"..i end
  if o and o.id then table.insert(out,o) end
 end
 return out
end

-- Ataque (pericia + atributo) e dano (formula x multiplicador de critico).
function R.rolarAtaque(f,item,rng)
 if type(item)~="table" then return nil end
 rng=rng or math.random
 local res={}
 local regra=item.pericia~="" and R.pericias[item.pericia] or nil
 if regra then
  local qtd=R.inteiro((f.atributos or {})[regra.atributo],1,100,1)
  local bonus=R.inteiro((f.pericias or {})[item.pericia],0,99,0)
  local dados,maior={},0
  for i=1,qtd do local d=R.inteiro(rng(1,20),1,20,1);dados[i]=d;if d>maior then maior=d end end
  res.pericia=item.pericia;res.atributo=regra.atributo;res.dados=dados;res.maior=maior;res.bonus=bonus
  res.ataque=maior+bonus
  if (item.valorCrit or 0)>0 then res.critico=res.ataque>=item.valorCrit else res.critico=maior==20 end
 end
 if item.dano~="" then
  local total,dados=R.formula(item.dano,rng)
  if total then
   local mult=(item.critico or 0)>0 and item.critico or 2
   res.danoBase=total;res.danoDados=dados;res.mult=res.critico and mult or 1
   res.dano=total*res.mult
  end
 end
 if res.ataque==nil and res.dano==nil then return nil end
 res.nome=item.nome
 return res
end

function R.teste(f,nome,rng)
 local regra=R.pericias[nome]
 if not regra then return nil,"Perícia inválida." end
 if regra.somenteTreinada and not (f.treinamento and f.treinamento[nome]==true) then return nil,""..nome..": somente treinada. Marque Treinada antes do teste." end
 local qtd=R.inteiro((f.atributos or {})[regra.atributo],1,100,1)
 local bonus=R.inteiro((f.pericias or {})[nome],0,99,0)
 local dados={};local maior=0
 for i=1,qtd do local d=R.inteiro(rng(1,20),1,20,1);dados[i]=d;maior=math.max(maior,d) end
 return {pericia=nome,atributo=regra.atributo,dados=dados,maior=maior,bonus=bonus,total=maior+bonus,lados=20,critico=maior==20,instante=os.time()}
end

function R.sanearDados(t)
 local out={}
 for _,v in ipairs(type(t)=="table" and t or {}) do
  if #out>=100 then break end
  if type(v)=="table" then local l=R.inteiro(v.l,1,1000000,6);table.insert(out,{l=l,d=R.inteiro(v.d,1,l,1)}) end
 end
 return out
end
-- Historico: testes de pericia, rolagens de item (arma) e dados livres.
function R.sanearHistorico(t)
 local out={}
 if type(t)~="table" then return out end
 for _,it in ipairs(t) do
  if #out>=10 then break end
  if type(it)=="table" then
   local inst=R.inteiro(it.instante,0,2147483647,0)
   if it.tipo=="arma" then
    local o={tipo="arma",nome=R.limpo(it.nome,40) or "Item",instante=inst,critico=it.critico==true}
    if tonumber(it.ataque) then
     o.ataque=R.inteiro(it.ataque,-9999,9999,0)
     o.dados={}
     for _,d in ipairs(type(it.dados)=="table" and it.dados or {}) do if #o.dados>=100 then break end;table.insert(o.dados,R.inteiro(d,1,20,1)) end
     o.maior=R.inteiro(it.maior,1,20,1);o.bonus=R.inteiro(it.bonus,0,99,0)
     o.pericia=R.pericias[it.pericia] and it.pericia or ""
    end
    if tonumber(it.dano) then
     o.dano=R.inteiro(it.dano,-99999999999,99999999999,0)
     o.danoBase=R.inteiro(it.danoBase,-99999999999,99999999999,o.dano)
     o.mult=R.inteiro(it.mult,1,100,1);o.danoDados=R.sanearDados(it.danoDados)
    end
    table.insert(out,o)
   elseif it.tipo=="ritual" then
    table.insert(out,{tipo="ritual",nome=R.limpo(it.nome,60) or "Ritual",formula=R.limpo(it.formula,30) or "",danoDados=R.sanearDados(it.danoDados),total=R.inteiro(it.total,-999999999,999999999,0),instante=inst,critico=false})
   elseif it.tipo=="dado" then
    table.insert(out,{tipo="dado",nome=R.limpo(it.nome,30) or "Dados",formula=R.limpo(it.formula,60) or "",dadoDados=R.sanearDados(it.dadoDados),total=R.inteiro(it.total,-999999999,999999999,0),instante=inst})
   elseif R.pericias[it.pericia] and type(it.dados)=="table" then
    local dados={};local maior=0
    for _,d in ipairs(it.dados) do if #dados>=100 then break end;d=R.inteiro(d,1,20,1);table.insert(dados,d);maior=math.max(maior,d) end
    if #dados>0 then local bonus=R.inteiro(it.bonus,0,99,0);table.insert(out,{pericia=it.pericia,atributo=R.pericias[it.pericia].atributo,dados=dados,maior=maior,bonus=bonus,total=maior+bonus,lados=20,critico=maior==20,instante=inst}) end
   end
  end
 end
 return out
end
--==============================================================
-- TURNOS DE COMBATE (compartilhados)
--==============================================================
local function turnoOrdenar(c)
 table.sort(c.membros,function(a,b)
  if a.inic~=b.inic then return a.inic>b.inic end
  if a.nome~=b.nome then return a.nome<b.nome end
  return tostring(a.ref)<tostring(b.ref)
 end)
end
function R.turnoNovo(nome,id)
 return {id=id,nome=nome or "Combate",membros={},atual=1}
end
function R.turnoAchar(lista,id)
 if type(lista)~="table" then return nil end
 for _,c in ipairs(lista) do if c.id==id then return c end end
 return nil
end
function R.turnoEntrar(c,m)
 if type(c)~="table" or type(m)~="table" then return end
 local atualRef=c.iniciado and c.membros[c.atual] and c.membros[c.atual].ref or nil
 local achou=nil
 for _,v in ipairs(c.membros) do if v.ref==m.ref then achou=v end end
 if achou then achou.nome=m.nome;achou.inic=m.inic;achou.tipo=m.tipo
 else table.insert(c.membros,{ref=m.ref,nome=m.nome,inic=m.inic,tipo=m.tipo}) end
 turnoOrdenar(c)
 if not c.iniciado then c.atual=1 end
 if atualRef then for i,v in ipairs(c.membros) do if v.ref==atualRef then c.atual=i end end end
 if c.atual<1 then c.atual=1 end
 if c.atual>#c.membros then c.atual=math.max(1,#c.membros) end
end
function R.turnoAvancar(c)
 if type(c)~="table" then return end
 if #c.membros==0 then c.atual=1;return end
 c.iniciado=true;c.atual=c.atual%#c.membros+1
end
function R.turnoVoltar(c)
 if type(c)~="table" then return end
 if #c.membros==0 then c.atual=1;return end
 c.iniciado=true;c.atual=c.atual-1
 if c.atual<1 then c.atual=#c.membros end
end
function R.turnoRetirar(c,ref)
 if type(c)~="table" or ref==nil then return false end
 for i,v in ipairs(c.membros) do
  if tostring(v.ref)==tostring(ref) then
   local eraAtual=(i==c.atual)
   table.remove(c.membros,i)
   if eraAtual then
    if c.atual>#c.membros then c.atual=1 end
   elseif i<c.atual then c.atual=c.atual-1 end
   if c.atual<1 then c.atual=1 end
   return true
  end
 end
 return false
end
function R.turnoSair(lista,ref)
 for _,c in ipairs(lista or {}) do R.turnoRetirar(c,ref) end
end
function R.turnoSnapshot(estado)
 local out={combates={},ativo=estado and estado.ativo or nil}
 for _,c in ipairs((estado and estado.combates) or {}) do
  local m={}
  for _,v in ipairs(c.membros) do table.insert(m,{ref=v.ref,nome=v.nome,inic=v.inic,tipo=v.tipo}) end
  table.insert(out.combates,{id=c.id,nome=c.nome,atual=c.atual,membros=m})
 end
 return out
end
-- V4.2: recursos independentes e perfis sem referencias compartilhadas.
function R.copiar(v)
 if type(v)~="table" then return v end
 local r={};for k,x in pairs(v) do r[k]=R.copiar(x) end;return r
end
function R.sanearBarras(t)
 local out={};local ids={}
 if type(t)~="table" or #t==0 then t={{id="vida",nome="Vida",atual=20,maximo=20},{id="determinacao",nome="Pontos de Determinação",atual=10,maximo=10}} end
 for i,b in ipairs(t) do
  if #out>=12 then break end
  if type(b)=="table" then
   local id=R.limpo(b.id,80) or ("barra_"..i)
   if not ids[id] then
    ids[id]=true
    local max=R.inteiro(b.maximo,0,1000000,0)
    table.insert(out,{id=id,nome=R.limpo(b.nome,48) or ("Barra "..i),atual=R.inteiro(b.atual,0,max,0),maximo=max})
   end
  end
 end
 if #out==0 then return R.sanearBarras(nil) end
 return out
end
function R.sanearHabilidades(t)
 local out={};local ids={}
 for _,b in ipairs(type(t)=="table" and t or {}) do
  if #out>=40 then break end
  if type(b)=="table" and R.limpo(b.nome,48) then
   local id=R.limpo(b.id,80)
   if id and not ids[id] then
    ids[id]=true
    local bio=type(b.bio)=="string" and b.bio:gsub("[%z\1-\8\11\12\14-\31]",""):sub(1,8000) or ""
    table.insert(out,{id=id,nome=R.limpo(b.nome,48),bio=bio})
   end
  end
 end
 return out
end
R.camposPerfil={"nome","origem","classe","nex","nivel","pericias","atributos","treinamento","defesa","esquiva","resistencias","deslocamento","rolagens","itens","foto","combate","rituais","atk","dano","inic","barras","habilidades"}
function R.perfil(f)
 local r={};for _,k in ipairs(R.camposPerfil) do r[k]=R.copiar(f[k]) end;return r
end
function R.sanearPerfil(t)
 t=type(t)=="table" and t or {};local f={}
 f.nome=R.limpo(t.nome,24) or "Sem nome";f.origem=R.limpo(t.origem,24) or "Sem origem"
 f.classe=({Ocultista=true,Combatente=true,Especialista=true})[t.classe] and t.classe or "Nenhuma"
 f.nex=R.inteiro(t.nex,1,99,5);f.nivel=R.inteiro(t.nivel,1,20,1)
 f.atributos=R.sanearAtributos(t.atributos);f.pericias=R.sanearPericias(t.pericias)
 f.treinamento=R.sanearTreinamento(t.treinamento,f.pericias)
 f.defesa=R.sanearTripla(t.defesa);f.esquiva=R.sanearTripla(t.esquiva)
 f.resistencias=R.limpo(t.resistencias,300) or "";f.deslocamento=R.limpo(t.deslocamento,80) or ""
 f.rolagens=R.sanearHistorico(t.rolagens);f.foto=R.foto(t.foto);f.combate=R.sanearCombate(t.combate);f.rituais=R.sanearRituais(t.rituais)
 f.itens={};for _,it in ipairs(type(t.itens)=="table" and t.itens or {}) do
  if #f.itens>=40 then break end
  if type(it)=="table" and R.limpo(it.n,24) then table.insert(f.itens,{n=R.limpo(it.n,24),q=R.inteiro(it.q,1,999,1)}) end
 end
 f.atk=R.inteiro(t.atk,-50,99,0);f.inic=R.inteiro(t.inic,-50,99,0);f.dano=R.limpo(t.dano,20) or ""
 f.barras=R.sanearBarras(t.barras);f.habilidades=R.sanearHabilidades(t.habilidades)
 return f
end
function R.carregarPerfis(f,salvo)
 local t=type(salvo.perfis)=="table" and salvo.perfis or {}
 -- Legado: nao inventa a ficha anterior; preserva os dados antigos nos dois perfis.
 local base=R.perfil(f)
 f.perfis={normal=R.sanearPerfil(t.normal or base),transformada=R.sanearPerfil(t.transformada or base)}
 local ativo=f.intencao and "transformada" or "normal"
 for _,k in ipairs(R.camposPerfil) do f[k]=R.copiar(f.perfis[ativo][k]) end
 f.efeito=salvo.efeito~=false
end
function R.trocarPerfil(f,ligar)
 if f.intencao==ligar then return end
 if type(f.perfis)~="table" then f.perfis={normal=R.perfil(f),transformada=R.perfil(f)} end
 f.perfis[f.intencao and "transformada" or "normal"]=R.perfil(f)
 local destino=ligar and "transformada" or "normal"
 local perfil=f.perfis[destino] or R.perfil(f)
 for _,k in ipairs(R.camposPerfil) do f[k]=R.copiar(perfil[k]) end
 f.intencao=ligar
end
return R
