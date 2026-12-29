# nexora-updates — V1 Oficial (5.0.0)

Arquivos oficiais de atualização do Nexora Tabletop, linha **V1 Oficial**.
A versão numérica continua em semver (`5.0.0`) para o instalador aceitar como atualização sobre a 4.8.3; o nome da linha é "V1 Oficial".

## O que mudou nesta versão
- Nova estética compartilhada (obsidiana, violeta e dourado) em todas as interfaces.
- **Map com vários mapas (places)**: barra de mapas no topo do painel do Mestre. Cada item vem de `NEXORA_CONFIG.MapaPlaces`; clicar leva a sala inteira (limite de 12 jogadores) para a outra place, salvando a cena atual antes.
- Teleporte em grupo com 3 tentativas em lote e, se preciso, envio individual; a sessão da sala é transferida (lease liberado e ticket único de transferência), funcionando em servidor reservado.
- **Cena salva por usuário e por mapa**: cada place tem seu próprio banco de cenas e seu próprio tabuleiro; ao voltar, os tokens voltam na posição salva, sem reposicionar.
- **Place limpa**: o botão Apagar remove objetos, colisões auxiliares, fontes de cena antigas e pedidos pendentes, sem deixar modelos presos.
- Comandos da linha V1 Oficial: `X` deita o token de imagem (botão D no celular), `Ctrl+C` / `Ctrl+V` duplica o token ao lado, limites de 500 tokens, 350 modelos e 400 pistas por place.

## Como configurar os mapas extras
Em `NEXORA_CONFIG.lua`:

```lua
MapaPlaces={
  {nome="Mansão", placeId=000000000000},
  {nome="Floresta", placeId=000000000000},
},
```

- Todas as places precisam estar na **mesma experiência** e com este pacote instalado (o instalador do Studio já instala em todas as places da experiência).
- A `MesaPlaceId` é o mapa principal e não precisa entrar na lista.
- Place com ID 0, igual ao Lobby ou igual à Mesa é ignorada.

## Observações
- Testes feitos apenas fora do Roblox (sintaxe e simulação das regras de sessão/transferência). Não houve partida real em servidor público/privado, com dois PCs ou em dispositivo móvel.
- Se a place de mapa não existir ou não estiver publicada na mesma experiência, o botão mostra erro e a sala continua onde está.
