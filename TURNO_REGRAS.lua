-- Nexora V1.1 Oficial 5.1.0: ponte de compatibilidade (opcional).
-- TIPO: ModuleScript | ONDE: ReplicatedStorage | NOME: TurnoRegras
local R=require(script.Parent:WaitForChild("FichaRegras"))
return {novo=R.turnoNovo,achar=R.turnoAchar,entrar=R.turnoEntrar,avancar=R.turnoAvancar,
 voltar=R.turnoVoltar,retirar=R.turnoRetirar,sair=R.turnoSair,snapshot=R.turnoSnapshot}
