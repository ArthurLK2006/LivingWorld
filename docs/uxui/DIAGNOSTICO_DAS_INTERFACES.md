# Diagnóstico das interfaces do Living World (07/12, atualizado em 08/12/2026)

Pedido de Arthur. Fontes: `main` em `f9bbbec6` (com o #332; oficina, coleta e prévia 3D revistas em `52b90f59`), ramos em rascunho, GDD seção 21, roadmap, delegação da frente e decisões de 05 a 08/12. **Lista só o que existe; não cria funcionalidade, atributo nem regra.** O Inventário 2.0 foi visto em 7 fotos numa janela (08/12, antes dos últimos ajustes); o mercado foi auditado por leitura de código e por uma sonda sem janela; as demais telas, só por código e documentos. Detalhes novos em `OFICINA_E_COLETA.md` e `PREVIA_3D.md`.

## 1. Panorama

| Interface | Hoje | De quem | Dá para avançar? |
|---|---|---|---|
| Inventário e equipamento | funciona; 2.0 com visual aprovado, integração pendente | UX (integra o Maestro) | sim: fatias sem conflito com o combate |
| Prévia 3D | não existe; peças da guerreira no `main` | UX (quadro) e Arte (peças) | não: faltam catálogo e ligação item → peça (`PREVIA_3D.md`) |
| HUD de combate e habilidades | em rascunho (#309, #310) | Maestro; passa à UX depois da Prova 1 | só avaliação (seção 3) |
| Mercado, venda e contratos | no `main`, funcionam; auditado | UX | desenho da proposta A aprovado (08/12); código depois do inventário |
| Oficina e coleta | no `main`, funcionam; auditadas | UX | formatos escolhidos (08/12): oficina B, coleta 2; código depois |
| Perícias e aprendizado | só dois números dentro de outras telas | UX quando o roadmap liberar | não |
| Diário e Crônica | não existe | roadmap | não |
| NPCs e diálogo | uma frase por conversa | Maestro (contrato); UX depois | não |
| Mapa e telas estratégicas | não existe | Maestro (LW-170 a 173) | não |
| Menus, salvar e carregar, ajuda | não existe | roadmap (LW-175, 176, 186) | não |
| HUD base | título, data, pausa e velocidade | UX depois do HUD de combate | não |

## 2. Por interface

### 2.1 Inventário e equipamento
- **Funciona:** painel atual (tecla I) com arma e armadura, mochila, bens e peso. No 2.0 (`LW_INVENTORY_V2=1`, desenho "Livro do mercador", #331): equipar e desequipar, categorias, filtros, busca, ordem, grade e lista, cartão com comparação, peso, capacidade e moedas.
- **Decidido por Arthur (08/12):** visual aprovado; o 2.0 vira o padrão depois de integrado e validado, com o painel antigo mantido por um tempo como alternativa. O registro do aceite é do Maestro.
- **Ajustes de 08/12 (no #331, ainda não conferidos na tela):** os textos atrás do livro somem enquanto ele está aberto; peça quebrada é dita pela palavra "quebrada" e a imagem do cartão fica apagada.
- **Provisório:** imagens dos itens, dos bens e da personagem (renders feitos no projeto).
- **Falta:** integração (sequência no #331; #333 a #335 prontas em rascunho; a ligação na cena espera o combate); os outros 6 lugares do boneco, hoje "em breve" (V4: regras, dados e saves aprovados por Arthur); "Mover" e "Descartar" (não existem nas regras); categoria "Missão".
- **Dados:** `peek_inventory_view`, `request_equip`, `request_unequip`; a categoria do bem e as moedas vêm de leituras que estão na base da pilha (`src/sim` e `src/bridge`, do Maestro).

### 2.2 Prévia 3D do personagem
- **Existe no `main` (#332):** guerreira em peças e espada (`assets/characters/lwae/guerreira/`), encaixe de arma, posturas armadas, trava de chão e o montador (`CharacterAssembler`). Segundo a Arte, uma tela já consegue montar a figura num quadro próprio (`SubViewport`); **não rodei isso**. Fora do módulo de personagens, nada no jogo usa o montador.
- **Falta:**
  1. a guerreira num catálogo que o jogo carregue, **sem entrar no sorteio de roupa das NPCs** (`PREVIA_3D.md`, P1);
  2. a ligação do id do item com os arquivos de arma e armadura (**não existe**; receita pequena, só de apresentação, precisa do OK do Maestro);
  3. outras armaduras: hoje só o conjunto aprovado (a leve). A pesada foi rejeitada e a Arte refaz por material, com e sem capacete (direção de 08/12);
  4. o quadro 3D no painel (UX): mesmo montador do mundo, gira com o mouse, segue o inventário real, sem estado próprio.
- **A decidir depois:** o jogador não tem aparência na simulação. Na V2 vale a guerreira aprovada, local (decisão de 05/12); jogador visível no mundo é a V3.
- O `PEDIDO_ARTE_PREVIA_3D.md` (05/12) ainda dá V2a a V2c ao Maestro; vale a delegação de 06/12 (V2a e V2b: Arte; V2c: UX).

### 2.3 HUD de combate e barra de habilidades
- **Existe (ramo, não integrado):** estamina, nome da arma, até 4 habilidades com tecla, custo, estado e progresso; alvo com vida, "caído, volta em N s" e ataque automático; recusas em frase; some com painéis abertos; não captura o mouse.
- **Provisório:** tudo, até a Prova 1; visual padrão do Godot; a dica fala em "boneco de treino".
- **Falta:** a **vida do jogador** (a leitura `CombatHudReply` não a traz; a Prova 2 tem derrota); identidade visual; especial sem tecla (decisão de Arthur).
- **Dados:** `peek_combat_hud`. Não há barra de habilidades fora do combate, nem como rearranjá-la (não há regra).

### 2.4 Mercado e comerciantes

**Hoje:** abre pela tecla de interação junto ao mercado do povoado; abas Mercado, Contratos e Vender equipamento; tema próprio escuro (`MarketTheme`), sem imagens; atualiza a cada segundo; quantidade num campo numérico.

**Funciona:**
- comprar e vender bens: preços, estoque, aviso de falta, ordem de 1 a 50, moedas, peso e capacidade, recusa em frase (sem dinheiro, sem estoque, sem o bem, peso demais, mercado cheio ou sem dinheiro, proibido, longe);
- vender equipamento por 50% do valor, com confirmação (não há compra de equipamento);
- contratos: aceitar, entregar e abandonar (com confirmação), com estimativa.

**Achados:**
1. **A coluna "Venda" mostra mais do que o jogador recebe**, nos 10 bens do Povoado A no primeiro dia (pão 9 → 8, grão 3 → 2, metal 15 → 13, ferramenta 24 → 23). A compra confere. A regra calcula a venda já com a unidade no estoque do mercado: **a regra não muda**; a tela nova deve mostrar a cotação real (`peek_trade_quote`) antes de confirmar.
2. **Nenhum contrato é publicado hoje, de propósito:** o postador está desligado (`data/economy/contract_templates.json` vazio) até Arthur decidir ativar ou descartar (`docs/backlog.md`, LW-107c3). A aba diz "Nenhum contrato agora: os mercados estão abastecidos", que é outra coisa (aviso da Economia); a tela nova usa um texto que vale nos dois casos (`MERCADO_2.md`, seção 5).
3. O total só aparece depois da compra. "Mercado cheio" e "mercado sem dinheiro" só se descobrem tentando, embora a cotação e o caixa permitam avisar antes.
4. Na aba principal o Tab não chega às três abas (ver 2.12).

**Não existe:** comerciante com nome, retrato ou diálogo (o mercado é do povoado); pechincha; reputação; carrinho; histórico ou tendência de preços; comparação entre povoados na tela (os dados brutos existem; mostrá-los é decisão de jogo); descartar.

**Falta dado:** o peso de um bem que o jogador não tem não chega à tela; mostrar o peso depois da compra pede uma leitura nova pequena (Maestro).

**Pedido da Economia (PR #336, proposta sem autorização ainda):** a tela dizer quando nenhum mercado compra a carga e por quê.

**Dados:** `peek_market_in_reach`, `peek_economy_markets`, `peek_player_economy`, `peek_trade_quote`, `request_trade`, `peek_sale_offers`, `request_sell_item`, `peek_contract_board`, `request_contract_accept`, `request_contract_deliver`, `request_contract_abandon`.

**Propostas para o Mercado 2.0** (maquetes num Canvas privado, entregue a Arthur). **Arthur escolheu a A em 08/12 e aprovou as telas desenhadas dela**; especificação em `MERCADO_2.md`; nada implementado:

| Proposta | Ideia | Forte em | Custa mais |
|---|---|---|---|
| A. Balcão de duas páginas | "o mercado vende" e "você leva", barra de pedido embaixo | coerência com o inventário, rapidez | comparar muitos números lado a lado |
| B. Livro-razão de preços | tabela ordenável com tudo e uma ficha de pedido | comparação e rapidez | menos imersão |
| C. Banca e balança | banca com etiquetas e balança com o antes e depois | imersão e clareza do negócio | mais arte nova e mais passos |

### 2.5 Oficina (fabricação) e coleta
- **Funciona:** três receitas de um só material (metal), iniciar e concluir com barra; coleta de madeira e minério com barra e entrega automática; perícia mostrada nas duas.
- **Provisório:** a coleta usa o visual padrão do Godot e fica sempre na tela.
- **Falta:** botão de cancelar (os comandos existem na ponte); avisar a falta de material antes do clique; dizer quanto foi coletado; o instrutor prometido no texto não existe na tela.
- **Escolhidos por Arthur (08/12):** quadro de receitas na oficina e cartão no canto na coleta. Detalhes, dados e propostas: `OFICINA_E_COLETA.md`.
- **Dados:** `peek_recipes`, `peek_craft`, `peek_craft_skill`, `request_*_craft`, `peek_gather`, `peek_gather_nodes`, `peek_gather_skill`, `request_*_gather`.

### 2.6 Perícias, profissões e aprendizado
- **Existe:** 6 perícias nos dados (`melee`, `bow`, `stealth`, `trade`, `gathering`, `forging`). Na tela aparecem só **forja** e **coleta** (grau, nível, pontos).
- **Falta:** tela própria; leitura das outras 4 (pedido de dado, quando a tela for liberada); nomes em português (as chaves `skill.*.name` dos dados não existem no `pt_br.json`). Aprender receita com instrutor tem regra na simulação (`request_learn_recipe`), mas não tem método na ponte nem tela: não desenhar como se funcionasse.
- **Dados:** `peek_craft_skill`, `peek_gather_skill`.
- **Bloqueio:** a delegação condiciona a tela ao roadmap (LW-149, LW-172) e à frente de Economia e Progressão.

### 2.7 Contratos e diário
- **Funciona:** aceitar, entregar e abandonar (com confirmação) na aba do mercado, mas hoje nenhum contrato é publicado (ver 2.4).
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
- **Defeito confirmado por experimento (segue no `main` em 08/12):** segurando o Espaço com o inventário aberto, fechar com I ou Esc faz o personagem pular (1,27 m, um pulo normal), no painel atual e no 2.0. Causa: `player_body.gd` ressincroniza o pulo na pausa da simulação, mas não quando uma tela o congela. Correção é do Maestro.
- **Teclado nas telas de hoje (medido sem janela em 07/12):** nos contratos, na venda e na oficina o Tab alcança todos os controles. Na aba principal do mercado o Tab dá a volta sem passar pelas três abas (alcança 5 de 8); o Shift+Tab alcança as 8.
- **Já ajuda:** textos por chave; dicas leem as teclas do `InputMap`; estados com cor e palavra (inventário 2.0 e combate); confirmação ao vender equipamento e abandonar contrato; pausado não envia ações; o teclado alcança o inventário 2.0 (testado).
- **Falta:** escala em telas grandes (P43); tamanho de texto; remapear teclas pela tela; a ordem do Tab no mercado; medir o teclado da coleta e do HUD; um só estilo (hoje são três). O GDD põe acessibilidade em P2; não há tarefa no roadmap.

## 3. Avaliação do HUD de combate (pelo código; a conferir na tela)

**Bom:** alvo em cima e habilidades embaixo, centro livre; não rouba cliques; estado com cor e palavra; recusas claras; teclas lidas do `InputMap`.

**Eu mudaria, depois do retorno da Prova 1:**
1. mostrar a vida do jogador (antes da Prova 2);
2. dar fundo e cor própria às barras (hoje são a `ProgressBar` padrão, com texto só contornado);
3. desenhar cada habilidade como quadro com a tecla destacada, em vez do texto "[1] nome";
4. trocar a dica "boneco de treino" por uma que sirva a inimigos;
5. aplicar o tema comum e a escala (P43).

Nada disso foi alterado: o HUD é do Maestro até o portão.
