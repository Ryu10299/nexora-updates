# Nexora V1.1 Oficial (5.1.0)

Arquivos oficiais do Nexora Tabletop, linha **V1.1 Oficial** (semver 5.1.0, acima da 5.0.0 para o instalador aceitar como atualização).

## O que mudou nesta versão
- **Painel Map com duas seções**: "CENAS · MINHAS PASTAS" (pastas/cenas, como antes) e "MAPAS · PLACES MESA".
- A seção **MAPAS** lista **somente places chamadas `Mesa`, `Mesa 2`, `Mesa 3`...** (o nome real é consultado no Roblox). Clicar num mapa leva a sala inteira (até 12 jogadores) para lá, salvando a cena atual antes.
- Place nova chamada `Mesa 3` aparece sozinha: basta abrir nela uma vez com o pacote instalado (o servidor dela se registra). `NEXORA_CONFIG.MapaPlaces` continua existindo como atalho garantido, agora com nome `Mesa N`.
- **Privacidade**: os catálogos de modelos (`3DModelos`) e pistas (`Pistas`) agora são filtrados **no servidor** por dono. Player só vê/cria o que ele mesmo importou; o Mestre vê tudo. Player não consegue mais colocar no mapa um modelo importado pelo Mestre (spawn bloqueado no servidor).
- **Sistemas**: a ficha atual passou a se chamar **Ordem Paranormal 1** e foi criada a **Ficha Universal** (placeholder: painel avisa que a ficha genérica vem depois). Ao criar uma mesa aparece **Selecionar Sistema** com exatamente 2 opções: Ordem Paranormal 1 / Ficha Universal.
- **Mestre não tem ficha própria** em nenhum sistema: a lista de fichas do Mestre mostra só os Players (e inimigos da Ordem Paranormal 1); bloqueado no servidor criar/editar/rolar ficha do Mestre.
- Versão renomeada para **V1.1 Oficial** (semver 5.1.0).

## Como os mapas "Mesa" funcionam
1. Crie a place na mesma experiência e publique o pacote nela (instalador do Studio).
2. Dê à place o nome exato `Mesa 3` (ou `Mesa 4`...).
3. Abra a place uma vez (no Studio com API ligada ou publicada) para ela se registrar.
4. No painel Map do Mestre, a place aparece na seção MAPAS. Se quiser garantir sem abrir antes, adicione o ID em `NEXORA_CONFIG.MapaPlaces`.

Outras regras:
- Só aparecem places cujo nome seja `Mesa` ou `Mesa N` (N numérico). Outros nomes são ignorados.
- A `MesaPlaceId` sempre aparece. O `LobbyPlaceId` nunca aparece.
- O Registro usa o DataStore `Nexora_Mapas_v1` (chave `places`).

## Observações e limitações
- Validação feita apenas fora do Roblox (sintaxe de todos os arquivos e simulação das regras de sessão). **Não houve teste real no Roblox** — nem GPU/visual, nem mouse/toque, nem partida com dois PCs.
- As listas de catálogo são filtradas no servidor. As pastas-fonte `3DModelos`/`Pistas` continuam no workspace (os clientes precisam delas para desenhar tokens/pistas colocadas no mapa) e seguem ocultas visualmente pelo cliente; um cliente modificado ainda poderia inspecioná-las. O bloqueio de spawn/cópia de modelo de outro dono é feito no servidor.
- A Ficha Universal é um placeholder: sala criada com ela abre um painel informativo; a ficha genérica será detalhada em versão futura (o FichaServer não cria ficha de Ordem nesse sistema).
- Nomes de arquivos e instâncias permanecem iguais aos da 5.0.0; basta substituir os 35 scripts pelos enviados no ZIP.
