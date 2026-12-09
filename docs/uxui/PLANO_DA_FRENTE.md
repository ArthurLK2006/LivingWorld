# Plano da frente de UX/UI: marcos, panorama por interface e sequência (reorganizado em 09/12/2026)

Proposta da frente `lw-uxui`. **Não substitui o roadmap do Maestro**, não registra aceite e não libera tela nenhuma; o alinhamento dos marcos ao roadmap (seção 3) é proposta, a confirmar pelo Maestro. Reorganizado em 09/12 a pedido de Arthur: cinco marcos, cinco etapas separadas por interface e relatórios gerenciais simples (seção 8). Complementos: `DIAGNOSTICO_DAS_INTERFACES.md`, `KIT_DE_INTERFACE.md`, `MERCADO_2.md`, `OFICINA_E_COLETA.md` e `PREVIA_3D.md`.

## 1. Como ler: as cinco etapas (nunca contar uma pela outra)

| Etapa | Quer dizer | Quem decide |
|---|---|---|
| 1. Desenho | maquete ou protótipo aprovado por Arthur | Arthur |
| 2. Código | implementado e testado num PR (rascunho ou não) | revisão independente |
| 3. No `main` | integrado; pode estar desligado e sem efeito no jogo | Maestro, com ordem de Arthur nos portões |
| 4. Ativo no jogo | ligado na cena; o jogador usa | Maestro (a cena e `pt_br.json` são compartilhados com o combate) |
| 5. Aceite | Arthur usou no jogo e aceitou | Arthur; o registro é do Maestro |

Valores: **feito**, **parcial**, **não**. Rascunho em PR é etapa 2, não etapa 3. No `main` e desligado é etapa 3, não etapa 4.

Origem de cada "aprovado": o que Arthur disse à frente de UX/UI, relatado pela interface (08/12: "Aprovo o visual" do Inventário 2.0, com o Livro B1 e B2, e "Telas aprovadas" do Mercado 2.0); o registro formal do aceite é do Maestro. O aceite visual do Inventário 2.0 e da demonstração consolidada continua **pendente**. Nenhuma tela nova está ligada ao jogo: o que existe está em rascunho ou no `main` e desligado; só a escala das telas (#340) está ativa.

## 2. Meta: o primeiro ciclo jogável

Coletar madeira e minérios, organizar no inventário, fabricar equipamentos, comprar e vender, equipar itens melhores, combater e progredir. A progressão avançada (materiais, ferramentas melhores, armaduras, magias, encantamentos) segue planejada e fora deste ciclo (Maestro e Economia).

| Passo | Hoje no jogo (`main`, telas de hoje) | O que a UX entrega para ele |
|---|---|---|
| Coletar | funciona: barra no canto, entrega automática, exige ferramenta; sem botão de cancelar | cartão da coleta (2 de 3 fatias prontas, em rascunho) |
| Organizar | funciona: painel de hoje (tecla I) com arma, armadura, mochila, bens e peso | Inventário 2.0 |
| Fabricar | funciona: três receitas de metal; no início só a espada está liberada | quadro de receitas da oficina (2 de 5 fatias prontas, em rascunho) |
| Comprar e vender | funciona (a LW-106 consta como aceita em 13/11, ROADMAP_STATUS); a coluna Venda mostra 1 a 2 moedas a mais do que se recebe | Mercado 2.0 (só desenho) |
| Equipar | funciona no painel de hoje (botões Equipar e Desequipar); no mundo o corpo segue cápsula | comparação no Inventário 2.0; prévia 3D (Marco 4) |
| Combater | **não está no jogo**: a cópia jogável da Prova 1 espera o teste de Arthur | avaliação do HUD depois da Prova 1 (o HUD é do Maestro até o portão) |
| Progredir | perícias de coleta e forja evoluem e aparecem nas telas | tela de perícias (Marco 5), depois |

## 3. Cinco marcos (alinhamento ao roadmap: proposta, o Maestro confirma)

| Marco | Entrega jogável | Tarefas do roadmap | Situação em 09/12 | Próxima entrega |
|---|---|---|---|---|
| 1. Identidade visual compartilhada | um só estilo nas telas | sem tarefa própria; evolução da LW-148b e da LW-106 (GDD cap. 21); entrar no roadmap (protegido) pede autorização específica de Arthur | letras, imagens provisórias, gerador e manifesto no `main` (#346), inertes; escala das telas ativa (#340); tema em rascunho (#339); as telas de hoje seguem em 3 estilos | tema aplicado ao Inventário 2.0 (vem com o Marco 2) |
| 2. Inventário 2.0 | a tecla I abre o Livro do mercador | sem tarefa própria; evolução da LW-148b (tela de inventário e equipamento, que já está no `main` em versão simples e não consta como concluída), sobre a LW-148; entrar no roadmap (protegido) pede autorização específica de Arthur | desenho aprovado (relatado pela interface, 08/12); código em rascunho (tema, janela, barra, leitura); faltam 5 fatias; aceite visual pendente | demonstração consolidada, depois a junção |
| 3. Economia: mercado, oficina, fabricação, coleta e mineração | telas novas de mercado, oficina e coleta | LW-106 (aceita em 13/11; o Mercado 2.0 é evolução dela, sem tarefa própria), LW-107 (contratos, inclui a 107c3), LW-148c (recompra) e LW-160e (coleta, no `main`, não consta como concluída) | as versões de hoje funcionam; oficina e coleta com 2 fatias cada em rascunho; Mercado 2.0 só desenhado | coleta (1 fatia) e oficina (3 fatias), na ordem que o Maestro liberar |
| 4. Prévia 3D, equipamentos, personagem e HUD de combate | ver o que se veste; combate com HUD | LW-153b (HUD; a DEC-247 ainda é proposta), entregue pela Prova 1 nos passos C-5 e C-6a da LW-151; prévia 3D sem tarefa própria; personagem modular (Arte) | guerreira e salto no `main`, desligados; HUD do Maestro em rascunho; sem prévia 3D | Prova 1 (teste de Arthur); catálogo da guerreira e ligação item → peça |
| 5. Profissões, contratos, NPCs, diário, mapa, menus e demais | telas do restante do jogo | LW-147 e 149 (perícias, origem), LW-140 (Por quê? e Crônica), LW-172 e 173 (contextos, mapa, painéis), LW-175, 176 e 186 (menus, salvar, ajuda) | só as telas simples de hoje | por último; o roadmap libera |

Estado formal (`ROADMAP_STATUS.md`): só a LW-106 consta como aceita (13/11). A LW-148b, a LW-160e e a LW-153b não constam como concluídas: aqui aparecem como "no `main`" ou "em rascunho", nunca como aceitas, e este plano não sugere mudança na contagem (98 de 192). Conferido pelo Maestro em 09/12: os títulos das LW-106, 107, 140, 147, 148c, 149, 172, 173, 175, 176 e 186 batem.

## 4. Panorama por interface (as cinco etapas, separadas)

| Interface (marco) | 1 Desenho | 2 Código | 3 No `main` | 4 Ativo | 5 Aceite | Falta (etapas técnicas) |
|---|---|---|---|---|---|---|
| Identidade visual (1) | feito | parcial | parcial | parcial (só a escala) | não | tema nas telas e imagens oficiais da Arte; acompanha o Marco 2 |
| Inventário 2.0 (2) | feito | parcial | parcial (letras, imagens, gerador) | não | não | **8**: 2 junções, 5 fatias, 1 ligação na cena |
| Mercado 2.0 (3) | feito | não | não | não | não | **6** etapas, 8 a 12 PRs (`MERCADO_2.md`, seção 9) |
| Oficina, quadro de receitas (3) | parcial (formato escolhido) | parcial (2 de 5) | não | não | não | **3** fatias e a junção |
| Coleta, cartão no canto (3) | parcial (formato escolhido) | parcial (2 de 3) | não | não | não | **1** fatia (controlador e ligação) e a junção |
| Contratos (3) | não | não | não | não | não | postador desligado; ativar é decisão de Arthur (LW-107, item 107c3); depois a aba do Mercado 2.0 |
| HUD de combate (4) | parcial (provisório) | feito (rascunho do Maestro) | não | não | não | teste da Prova 1; depois vida do jogador e identidade visual |
| Prévia 3D e equipamento visível (4) | não | não | parcial (peças da Arte, desligadas) | não | não | **5** pendências (P1 a P5 de `PREVIA_3D.md`; só a última é da UX) |
| Perícias e profissões (5) | não | não | não | não | não | não determinável (LW-147, 149, 172) |
| NPCs e diálogo (5) | não | não | não | não | não | não determinável (contratos do Maestro) |
| Diário e Crônica (5) | não | não | não | não | não | não determinável (LW-140) |
| Mapa e telas estratégicas (5) | não | não | não | não | não | não determinável (LW-170 a 173) |
| Menus, salvar e carregar, ajuda (5) | não | não | não | não | não | não determinável (LW-175, 176, 186) |

Detalhe do que existe hoje em cada tela: `DIAGNOSTICO_DAS_INTERFACES.md`.

## 5. Sequência até o Inventário 2.0 jogável

| # | Etapa | Quem | Depende de |
|---|---|---|---|
| 0 | #355 no `main` (menores do #346); troca em `inventory2_icon.gd`; merge do `main` nos ramos dependentes | UX | CI do #355; só depois do aviso do Maestro (nada de merge do `main` no #343 antes) |
| 1 | demonstração consolidada (pronta, local): Arthur abre, vê e dá o aceite visual; inclui a largura em tela grande (cerca de 94% em 1920x1080) | Arthur; o Maestro apresenta | janela e aceite dele |
| 2 | pergunta única do Maestro: 1ª junção, da pilha pronta (#339, #343, #352, #345, #349, #351, #353 e a leitura #350, que é classe 3 e pede emenda de `bridge.md` e `economy.md`) | Maestro | passo 1 |
| 3 | 1ª junção revisada, CI e `main`, sem ativar | Maestro e UX | passo 2 |
| 4 | cinco fatias novas: entradas e comparação; casas e linhas; cartão e ficha; boneco e "Vestindo agora"; o livro e a tela | UX | passo 3 |
| 5 | 2ª junção, **única** (uma revisão da junção, um CI), das cinco fatias; o Maestro pede a ordem de Arthur quando as fatias existirem e estiverem revisadas, não antes | Maestro e UX | passo 4 |
| 6 | ligação na cena e teste na cena real (`main_world_view.gd`, `pt_br.json`) | UX; o Maestro libera | decisão do combate |
| 7 | o Livro vira o padrão, o painel de hoje fica como alternativa (decisão de Arthur, 08/12) | Maestro | passos 5 e 6 |
| 8 | Arthur joga e dá o aceite final | Arthur | passo 7 |

Depois do inventário, na ordem de Arthur (09/12): oficina B, cartão da coleta, Mercado 2.0 (proposta A), prévia 3D só com o `CharacterAssembler` existente. Não há datas: o roadmap mede ritmo em tarefas verificadas.

## 6. Regras desta fase

- **Não empilhar fatias novas** até a demonstração consolidada (Maestro, 09/12); só rascunhos enquanto o CI do `main` das junções de 09/12 não fechar.
- **Nenhuma proposta visual nova**; sem novas rodadas de inventário ou mercado, salvo defeito concreto. Peça comum só nasce com o primeiro uso real.
- **Nada de cópia jogável do ciclo agora.** Só o Maestro decide, depois do veredito da Prova 1 e do aceite visual de Arthur, se uma cópia única do ciclo ajuda; se vier, ele a monta (os conflitos de `main_world_view.gd` e `pt_br.json` são dele) e pede à UX só as chaves de ligação.
- Janela do Godot só com autorização de Arthur para aquela execução; o resto roda sem janela.
- Custo adicional **zero**.

## 7. Dependências e pedidos

### Ao Maestro
| # | Pedido | Para quê |
|---|---|---|
| M1 | junção da pilha pronta, com as leituras de categoria e moedas (#350), e o 2.0 como padrão com o painel de hoje de alternativa | Marco 2 |
| M2 | peso unitário de cada bem negociado, na leitura do mercado | Mercado 2.0 ("peso depois" e "peso demais" antes de apertar) |
| M3 | guerreira num catálogo sem entrar no sorteio das NPCs e a ligação id do item → arma e armadura (`PREVIA_3D.md`) | Marco 4 |
| M4 | vida atual e máxima do jogador em `CombatHudReply` | HUD antes da Prova 2 (derrota) |
| M5 | corrigir o pulo ao fechar o inventário com o Espaço segurado | defeito de hoje no `main` |
| M6 | ~~escala das telas (P43)~~ | atendido: #340 no `main` |
| M7 | mais tarde: leitura de "meus contratos" e das perícias que faltam | Marco 5 |
| M8 | oficina e coleta: ponte do instrutor quando o ensino existir (P26) e leituras antes de coletar (opcional); o tipo no cancelar já foi corrigido (#341) | Marco 3 |

### À Arte (`lw-arte`)
| # | Pedido | Situação |
|---|---|---|
| A1 | miniaturas oficiais dos itens e dos bens | as de hoje são provisórias |
| A2 | armaduras por material como peças trocáveis, com e sem capacete | em produção, fora do jogo; peça nova só com o aceite visual específico de Arthur (P48) |
| A3 | se a proposta C do mercado vencer: banca e balança | só depois da escolha |

### À Economia e Progressão (`lw-economia`)
| # | Pedido | Situação |
|---|---|---|
| E1 | avisar antes de mudar leituras de mercado, venda, contratos, oficina ou coleta | vale sempre |
| E2 | avisar antes de criar bem ou item novo (precisa de nome e imagem) | vale sempre |
| E3 | tela dizer quando nenhum mercado compra a carga (pedido deles, #336) | espera decisão |
| E4 | contratos: postador desligado até a decisão de Arthur (LW-107c3); a tela nova usa um texto que vale com o postador ligado ou desligado | respondido em 08/12 |

### A Arthur
Hoje dependem dele: o aceite visual da demonstração consolidada (passo 1) e o teste da Prova 1 do combate. A pergunta única da junção virá do Maestro depois do aceite.

Respondido em 08/12: oficina no formato B; coleta no formato 2; o tempo da coleta passa a variar com ferramenta e perícia só depois, junto das ferramentas melhores (P45); o ensino por instrutor já tem decisão (P26), então a tela nova mostra só o patamar; o Mercado 2.0 **não** mostra preços de outros povoados por enquanto.

## 8. Relatório a Arthur (formato de 09/12)

Oito pontos, em linguagem simples: 1 onde estamos; 2 o que estamos construindo; 3 o que avançou desde a última entrega; 4 o que já dá para usar no jogo; 5 o que falta para a próxima entrega jogável; 6 bloqueios reais; 7 o que a UX fará em seguida; 8 decisões que dependem dele. Commits, testes, mutantes, nomes de arquivo e medidas ficam nos PRs e neste documento, não no relatório. Os pedidos às outras frentes vão por mensagem curta (`MAESTRO.md` §9); a fila e as pendências oficiais são do Maestro. Custo adicional: **zero** em todas as etapas.
