# Nexora V1.2 Oficial (5.2.1)

Arquivos oficiais do Nexora Tabletop, linha **V1.2 Oficial** (semver 5.2.1). Sao **35 scripts** — os mesmos nomes de instancia da V1.1/5.1.0 — e **nenhum arquivo novo**. A Ficha Universal agora vive dentro do **FichaServer** e do **FichaGui**, entao o botao **Atualizar** do plugin instala tudo sozinho, sem criar nada na mao.

## Por que mudou (5.2.0 -> 5.2.1)
- Na 5.2.0 a Ficha Universal eram dois arquivos novos (`FichaUniversalServer` e `FichaUniversalGui`). O plugin de atualizacao so substitui scripts que ja existem, entao esses dois nunca eram criados e a Ficha Universal nao aparecia.
- Agora o codigo dos dois foi **embutido no FichaServer e no FichaGui**: se a sala e do sistema **Ficha Universal**, eles rodam a parte universal e saem; se e **Ordem Paranormal 1**, rodam a ficha de sempre.
- Se voce criou `FichaUniversalServer`/`FichaUniversalGui` na mao (pacote 5.2.0), o proprio pacote **desliga e apaga** essas copias antigas para nao rodar duas vezes. Pode apagar tambem, se preferir.

## O que a V1.2 tem
- **Ficha Universal basica**: barras (atual/maximo com − e +), atributos, pericias **ligadas a atributos** (d20 + atributo + bonus), habilidades (nome e descricao) e magias (nome, elemento, dano, descricao, dano 1/2/3 e **pericia usada** escolhida entre as pericias da ficha).
- **Editar Ficha** (canto do quadro): Mestre cria/edita/exclui itens; o que ele poe no **Modelo (todos os Players)** aparece para todos os Players; o que edita na ficha de um Player ou de um inimigo fica so naquele alvo. Player edita so a propria ficha.
- **Botao Ini** do Mestre nos dois sistemas: cria/edita fichas de inimigos (na Ordem Paranormal 1 a ficha de inimigo de sempre; na Ficha Universal, ficha universal que nasce copiando o modelo da sala).
- **Criar mesa**: botao **Sistema** abre as 2 opcoes (Ordem Paranormal 1 / Ficha Universal); e obrigatorio escolher.
- **Mapas**: a lista mostra as places de mesa mesmo quando o Roblox nao informa o nome (Mesa 2/3/4 entram pelo registro automatico da place, por `MapaPlaces` ou pelo botao **+ Mapa** com o ID da place).
- Removido o botao **Importar V4.2**; cabecalho/Guide centralizado e itens alinhados.

## Instalacao
1. No plugin, clique em **Atualizar** (version.json 5.2.1, 35 arquivos). Nada de criar Script/LocalScript novo.
2. Se aparecer aviso de `FichaUniversalServer`/`FichaUniversalGui` antigos, e so apagar esses dois — o resto segue normalmente.
3. Entre pelo Lobby, crie ou abra a mesa e escolha o Sistema.

## Observacoes e limitacoes
- Validacao somente fora do Roblox (sintaxe dos 35 arquivos e conferencia do version.json). **Nao houve teste real no Roblox** (visual, mouse/toque, GPU, partida com dois PCs).
- O + Mapa guarda o ID no DataStore `Nexora_Mapas_v1` (chave `places`); a place precisa estar na mesma experiencia e com o pacote instalado.
- A Ficha Universal grava modelo, fichas e inimigos no armazenamento da sala (`fichauniversal`); sem DataStore ativo vale so para a sessao.
- Edicoes do Mestre chegam aos Players pelo aviso do servidor quando o quadro esta aberto; quem estiver fechado ve ao abrir.
