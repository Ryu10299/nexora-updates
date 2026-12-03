-- Nexora V3.2.7: ponte de compatibilidade (opcional).
-- TIPO: ModuleScript | ONDE: ReplicatedStorage | NOME: TurnoRegras
local R=require(script.Parent:WaitForChild("FichaRegras"))
return {novo=R.turnoNovo,achar=R.turnoAchar,entrar=R.turnoEntrar,avancar=R.turnoAvancar,
 voltar=R.turnoVoltar,retirar=R.turnoRetirar,sair=R.turnoSair,snapshot=R.turnoSnapshot}
