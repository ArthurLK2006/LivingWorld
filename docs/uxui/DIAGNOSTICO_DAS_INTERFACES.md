# Diagnóstico das interfaces do Living World (07/12/2026)

Pedido de Arthur. Fontes: `main` em `9e875b7`, ramos em rascunho, GDD seção 21, roadmap, delegação da frente e decisões de 05 a 07/12. **Lista só o que existe; não cria funcionalidade, atributo nem regra.** Nenhuma tela foi vista aberta para este diagnóstico: é leitura de código e documentos.

## 1. Panorama

| Interface | Hoje | De quem | Dá para começar já? |
|---|---|---|---|
| Inventário e equipamento | funciona; versão 2.0 em rascunho | UX | sim (demonstração) |
| Prévia 3D | não existe | UX (quadro) e Arte (peças) | não (portão do V1) |
| HUD de combate e habilidades | em rascunho (#309, #310) | Maestro; passa à UX depois da Prova 1 | só avaliação (seção 3) |
| Mercado, venda e contratos | no `main`, funcionam | UX depois do aceite do V1 | não |
| Oficina e coleta | no `main`, funcionam | idem | não |
| Perícias e aprendizado | só dois números dentro de outras telas | UX quando o roadmap liberar | não |
| Diário e Crônica | não existe | roadmap | não |
| NPCs e diálogo | uma frase por conversa | Maestro (contrato); UX depois | não |
| Mapa e telas estratégicas | não existe | Maestro (LW-170 a 173) | não |
| Menus, salvar e carregar, ajuda | não existe | roadmap (LW-175, 176, 186) | não |
| HUD base | título, data, pausa e velocidade | UX depois do HUD de combate | não |

## 2. Por interface

### 2.1 Inventário e equipamento
- **Funciona:** painel atual (tecla I) com arma e armadura, mochila, bens e peso. No 2.0 (`LW_INVENTORY_V2=1`): equipar e desequipar, categorias, filtros, busca, ordem, grade e lista, cartão do item, peso, capacidade e moedas.
- **Provisório:** ícones desenhados em código; a prévia é imagem local ou silhueta; atalhos.
- **Falta:** aceite visual; os outros 11 espaços (V4: regras, dados e saves aprovados por você); "Mover" e "Descartar" (não existem nas regras); categoria "Missão"; decidir como o novo vira o padrão (Maestro).
- **Dados:** `peek_inventory_view`, `request_equip`, `request_unequip`.

### 2.2 Prévia 3D do personagem
- **Existe:** o montador por peças (`CharacterAssembler`: 65 ossos, troca de peça) e o catálogo (2 corpos, 4 roupas, cabelos). **Nada no jogo o usa ainda** (o mundo usa outro caminho, a figura inteira `CharacterFigure`, só para NPC fixo); não há guerreira, espada nem armadura no catálogo do `main`.
- **Falta, nesta ordem:**
  1. aceite visual do V1 (seu; é o portão do quadro 3D);
  2. guerreira em peças e espada separada (#300, rascunho, espera seu aceite); ainda **fora do catálogo do jogo** (só os testes a acrescentam, informa a Arte);
  3. ligação do id do item com a arma, o encaixe e a postura (V2a): **não existe**; a Arte propõe uma receita pequena, só de apresentação, que precisa do OK do Maestro;
  4. arma presa à mão (#306) e posturas armadas (#308, #317, #320, #321), todos em rascunho. Segundo a Arte, o repouso desarmado e o armado já repetem em laço (o armado vem do `CharacterStateDriver`);
  5. armaduras leve e pesada como peças trocáveis: a troca de peça já existe (`swap_part`), mas os modelos esperam a questão do teto de tamanho ir a você; sem eles, trocar de armadura não muda a figura;
  6. o quadro 3D no painel (V2c, UX): mesmo montador do mundo, gira com o mouse, segue o inventário real, sem estado próprio.
- **A decidir depois:** o jogador não tem aparência na simulação. Na V2 vale a guerreira aprovada, local (sua decisão de 05/12); jogador visível no mundo é a V3.
- O `PEDIDO_ARTE_PREVIA_3D.md` (05/12) ainda dá V2a a V2c ao Maestro; vale a delegação de 06/12 (V2a e V2b: Arte; V2c: UX).

### 2.3 HUD de combate e barra de habilidades
- **Existe (ramo, não integrado):** estamina, nome da arma, até 4 habilidades com tecla, custo, estado e progresso; alvo com vida, "caído, volta em N s" e ataque automático; recusas em frase; some com painéis abertos; não captura o mouse.
- **Provisório:** tudo, até a Prova 1; visual padrão do Godot; a dica fala em "boneco de treino".
- **Falta:** a **vida do jogador** (a leitura `CombatHudReply` não a traz; a Prova 2 tem derrota); identidade visual; especial sem tecla (decisão sua).
- **Dados:** `peek_combat_hud`. Não há barra de habilidades fora do combate, nem como rearranjá-la (não há regra).

### 2.4 Mercado e comerciantes
- **Funciona:** três abas no mercado do povoado: comprar e vender bens (preço, estoque, quantidade, dinheiro e peso), contratos e vender equipamento (com confirmação).
- **Provisório:** visual do `MarketTheme`, sem ícones.
- **Falta:** identidade comum. Não há tela de um comerciante específico: o mercado é do povoado.
- **Dados:** `peek_market_in_reach`, `peek_trade_quote`, `request_trade`, `peek_sale_offers`, `request_sell_item`, `peek_player_economy`.

### 2.5 Oficina (fabricação) e coleta
- **Funciona:** receitas e matérias, iniciar e concluir com barra de progresso; coleta na floresta e na mina com barra; perícia mostrada nas duas.
- **Provisório:** a coleta usa o visual padrão do Godot e uma lista temporária da mochila (comentário no código).
- **Falta:** botão de cancelar. A ponte tem `request_cancel_craft` e `request_cancel_gather`, mas nenhuma tela os usa.
- **Dados:** `peek_recipes`, `peek_craft`, `request_*_craft`, `peek_gather`, `peek_gather_nodes`, `request_*_gather`.

### 2.6 Perícias, profissões e aprendizado
- **Existe:** 6 perícias nos dados (`melee`, `bow`, `stealth`, `trade`, `gathering`, `forging`). Na tela aparecem só **forja** e **coleta** (grau, nível, pontos).
- **Falta:** tela própria; leitura das outras 4 (pedido de dado, quando a tela for liberada); nomes em português (as chaves `skill.*.name` dos dados não existem no `pt_br.json`). Não achei regra de aprender com mestre: não desenhar.
- **Dados:** `peek_craft_skill`, `peek_gather_skill`.
- **Bloqueio:** a delegação condiciona a tela ao roadmap (LW-149, LW-172) e à frente de Economia e Progressão.

### 2.7 Contratos e diário
- **Funciona:** aceitar, entregar e abandonar (com confirmação) na aba do mercado.
- **Não existe:** diário ou Crônica (GDD, prioridade P1). A única leitura de contratos é por mercado (`peek_contract_board`): uma lista "meus contratos" em qualquer lugar pediria leitura nova.

### 2.8 Interações com NPCs
- **Funciona:** aviso de interação, conversar (uma frase na tela; a conversa grava relação e memória no NPC), pontos de mercado, coleta e oficina.
- **Não existe:** janela de diálogo com escolhas; relações e reputação (GDD, P1).
- **Dados:** `request_converse`. As leituras de relações e memórias são do painel de depuração: mostrá-las ao jogador exige decidir o que ele pode saber (GDD 21.1).

### 2.9 Mapa e telas estratégicas
- **Não existe** tela. Há leituras de relevo, lugares e pontos de interesse. Roadmap: LW-170, LW-172 e LW-173 (Maestro). Regra do GDD: mostrar só informação conhecida. Facção e comando tático são fase posterior.

### 2.10 Menus, configurações, salvar e ajuda
- **Existe:** pausa (P), velocidades (1 e 2), salvar e carregar rápido de desenvolvimento (F5, F9).
- **Não existe:** menu principal e de pausa, opções (volume, vídeo, teclas, idioma), salvar e carregar com vários espaços, ajuda. Roadmap: LW-175, LW-176, LW-186.

### 2.11 HUD base
- **Existe:** título, data e hora, pausa e velocidade, como texto simples.
- **Falta (GDD 21.2):** dinheiro; vida, estamina e alvo vêm com o HUD de combate.

### 2.12 Usabilidade e acessibilidade
- **Defeito confirmado por experimento (já existe no `main`):** segurando o Espaço com o inventário aberto, fechar com I ou Esc faz o personagem pular (1,27 m, um pulo normal), no painel atual e no 2.0. Causa: `player_body.gd` ressincroniza o pulo na pausa da simulação, mas não quando uma tela o congela. Correção é do Maestro.
- **Teclado nas telas de hoje (medido sem janela em 07/12):** nos contratos, na venda e na oficina o Tab alcança todos os controles. Na aba principal do mercado o Tab dá a volta sem passar pelas três abas (alcança 5 de 8); o Shift+Tab alcança as 8.
- **Já ajuda:** textos por chave; dicas leem as teclas do `InputMap`; estados com cor e palavra (inventário 2.0 e combate); confirmação ao vender equipamento e abandonar contrato; pausado não envia ações; o teclado alcança o inventário 2.0 (testado).
- **Falta:** escala em telas grandes (P43); tamanho de texto; remapear teclas pela tela; a ordem do Tab no mercado; medir o teclado da coleta e do HUD; um só estilo (hoje são três). O GDD põe acessibilidade em P2; não há tarefa no roadmap.

## 3. Avaliação do HUD de combate (pelo código; a conferir na tela)

**Bom:** alvo em cima e habilidades embaixo, centro livre; não rouba cliques; estado com cor e palavra; recusas claras; teclas lidas do `InputMap`.

**Eu mudaria, depois do seu retorno da Prova 1:**
1. mostrar a vida do jogador (antes da Prova 2);
2. dar fundo e cor própria às barras (hoje são a `ProgressBar` padrão, com texto só contornado);
3. desenhar cada habilidade como quadro com a tecla destacada, em vez do texto "[1] nome";
4. trocar a dica "boneco de treino" por uma que sirva a inimigos;
5. aplicar o tema comum e a escala (P43).

Nada disso foi alterado: o HUD é do Maestro até o portão.
