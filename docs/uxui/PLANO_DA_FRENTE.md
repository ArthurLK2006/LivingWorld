# Plano da frente de UX/UI: marcos, panorama por interface e sequência (reorganizado em 09/12/2026, atualizado em 10/12)

Proposta da frente `lw-uxui`. **Não substitui o roadmap do Maestro**, não registra aceite e não libera tela nenhuma; o alinhamento dos marcos ao roadmap (seção 3) é proposta, a confirmar pelo Maestro. Reorganizado em 09/12 a pedido de Arthur: cinco marcos, cinco etapas separadas por interface e relatórios gerenciais simples (seção 8). Complementos: `DIAGNOSTICO_DAS_INTERFACES.md`, `KIT_DE_INTERFACE.md`, `MERCADO_2.md`, `OFICINA_E_COLETA.md` e `PREVIA_3D.md`.

**10/12:** os marcos de Arthur passaram a ser **M1 combate, M2 personagem, M3 inventário e M4 economia** (relatado pelo Maestro); as seções 3 a 5 usam essa numeração.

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
| Equipar | funciona no painel de hoje (botões Equipar e Desequipar); no mundo o corpo segue cápsula | comparação no Inventário 2.0; prévia 3D (M2) |
| Combater | **não está no jogo**: a cópia jogável da Prova 1 espera o teste de Arthur | avaliação do HUD depois da Prova 1 (o HUD é do Maestro até o portão) |
| Progredir | perícias de coleta e forja evoluem e aparecem nas telas | tela de perícias, depois dos quatro marcos |

## 3. Marcos (numeração de Arthur de 10/12; alinhamento ao roadmap: proposta, o Maestro confirma)

| Marco | O que a UX entrega nele | Tarefas do roadmap | Situação | Próxima entrega |
|---|---|---|---|---|
| M1 Combate | HUD de combate | LW-153b (HUD; a DEC-247 ainda é proposta), entregue pela Prova 1 nos passos C-5 e C-6a da LW-151 | em 09/12: HUD do Maestro em rascunho | Prova 1 (teste de Arthur); depois vida do jogador e identidade visual |
| M2 Personagem | ver o que se veste (prévia 3D e equipamento visível) | prévia 3D sem tarefa própria; personagem modular (Arte) | em 09/12: guerreira e salto no `main`, desligados; sem prévia 3D | catálogo da guerreira e ligação item → peça |
| M3 Inventário | a tecla I abre o Livro do mercador | sem tarefa própria; evolução da LW-148b (tela de inventário e equipamento, que já está no `main` em versão simples e não consta como concluída), sobre a LW-148; entrar no roadmap (protegido) pede autorização específica de Arthur | em 10/12: desenho aprovado (relatado pela interface, 08/12); todo o código em rascunho; demonstração local nova; aceite visual pendente | aceite de Arthur, junção e ligação |
| M4 Economia | telas novas de mercado, oficina e coleta | LW-106 (aceita em 13/11; o Mercado 2.0 é evolução dela, sem tarefa própria), LW-107 (contratos, inclui a 107c3), LW-148c (recompra) e LW-160e (coleta, no `main`, não consta como concluída) | as versões de hoje funcionam; oficina e coleta com 2 fatias cada em rascunho; Mercado 2.0 só desenhado | só trabalho leve até o inventário fechar (Maestro, 10/12) |
| Base | identidade visual compartilhada | sem tarefa própria; evolução da LW-148b e da LW-106 (GDD cap. 21); entrar no roadmap (protegido) pede autorização específica de Arthur | letras, imagens provisórias, gerador e manifesto no `main` (#346), inertes; escala das telas ativa (#340); tema em rascunho (#339); as telas de hoje seguem em 3 estilos | vem junto do M3 |
| Depois | profissões, contratos, NPCs, diário, mapa, menus e demais | LW-147 e 149 (perícias, origem), LW-140 (Por quê? e Crônica), LW-172 e 173 (contextos, mapa, painéis), LW-175, 176 e 186 (menus, salvar, ajuda) | só as telas simples de hoje | por último; o roadmap libera |

Estado formal (`ROADMAP_STATUS.md`): só a LW-106 consta como aceita (13/11). A LW-148b, a LW-160e e a LW-153b não constam como concluídas: aqui aparecem como "no `main`" ou "em rascunho", nunca como aceitas, e este plano não sugere mudança na contagem (98 de 192). Conferido pelo Maestro em 09/12: os títulos das LW-106, 107, 140, 147, 148c, 149, 172, 173, 175, 176 e 186 batem.

## 4. Panorama por interface (as cinco etapas, separadas)

| Interface (marco) | 1 Desenho | 2 Código | 3 No `main` | 4 Ativo | 5 Aceite | Falta (etapas técnicas) |
|---|---|---|---|---|---|---|
| Identidade visual (base) | feito | parcial | parcial | parcial (só a escala) | não | tema nas telas e imagens oficiais da Arte; acompanha o M3 |
| Inventário 2.0 (M3) | feito | feito (rascunhos) | parcial (letras, imagens, gerador) | não | não | **2** etapas técnicas depois do aceite: junção e ligação na cena |
| Mercado 2.0 (M4) | feito | não | não | não | não | **6** etapas, 8 a 12 PRs (`MERCADO_2.md`, seção 9) |
| Oficina, quadro de receitas (M4) | parcial (formato escolhido) | parcial (2 de 5) | não | não | não | **3** fatias e a junção |
| Coleta, cartão no canto (M4) | parcial (formato escolhido) | parcial (2 de 3) | não | não | não | **1** fatia (controlador e ligação) e a junção |
| Contratos (M4) | não | não | não | não | não | postador desligado; ativar é decisão de Arthur (LW-107, item 107c3); depois a aba do Mercado 2.0 |
| HUD de combate (M1) | parcial (provisório) | feito (rascunho do Maestro) | não | não | não | teste da Prova 1; depois vida do jogador e identidade visual |
| Prévia 3D e equipamento visível (M2) | não | não | parcial (peças da Arte, desligadas) | não | não | **5** pendências (P1 a P5 de `PREVIA_3D.md`; só a última é da UX) |
| Perícias e profissões (depois) | não | não | não | não | não | não determinável (LW-147, 149, 172) |
| NPCs e diálogo (depois) | não | não | não | não | não | não determinável (contratos do Maestro) |
| Diário e Crônica (depois) | não | não | não | não | não | não determinável (LW-140) |
| Mapa e telas estratégicas (depois) | não | não | não | não | não | não determinável (LW-170 a 173) |
| Menus, salvar e carregar, ajuda (depois) | não | não | não | não | não | não determinável (LW-175, 176, 186) |

Detalhe do que existe hoje em cada tela: `DIAGNOSTICO_DAS_INTERFACES.md`.

## 5. Sequência até o Inventário 2.0 jogável

| # | Etapa | Quem | Depende de |
|---|---|---|---|
| 0 | **feito em 10/12:** #355 no `main` e o `main` nos ramos de cima; ajustes da revisão do #350 e do #352; as peças e a janela do livro em dois PRs rascunho; demonstração local nova | UX | |
| 1 | Arthur abre a demonstração e dá o aceite visual, incluindo a largura em tela grande (cerca de 94% em 1920x1080) | Arthur; o Maestro apresenta | janela e aceite dele |
| 2 | junção da pilha do inventário (#339, #343, #352, a leitura #350 e os dois PRs novos), sem ativar; revisão por commit | Maestro | passo 1 |
| 3 | ligação na cena, com o painel de hoje de alternativa (variável de ambiente), e os testes de cena | UX; o Maestro libera | passo 2 |
| 4 | Arthur joga e dá o aceite final | Arthur | passo 3 |

Depois do inventário, na ordem de Arthur (09/12): oficina B, cartão da coleta, Mercado 2.0 (proposta A), prévia 3D só com o `CharacterAssembler` existente. Não há datas: o roadmap mede ritmo em tarefas verificadas.

## 6. Regras desta fase

- **Nada de pilhas novas** (Maestro, 10/12): o que faltava do inventário ficou em dois PRs rascunho, um commit por fatia; sem ativar e sem merge.
- **Nenhuma proposta visual nova**; sem novas rodadas de inventário ou mercado, salvo defeito concreto. Peça comum só nasce com o primeiro uso real.
- **Nada de cópia jogável do ciclo agora.** Só o Maestro decide, depois do veredito da Prova 1 e do aceite visual de Arthur, se uma cópia única do ciclo ajuda; se vier, ele a monta (os conflitos de `main_world_view.gd` e `pt_br.json` são dele) e pede à UX só as chaves de ligação.
- Janela do Godot só com autorização de Arthur para aquela execução; o resto roda sem janela.
- Custo adicional **zero**.

## 7. Dependências e pedidos

### Ao Maestro
| # | Pedido | Para quê |
|---|---|---|
| U1 | junção da pilha do inventário, com a leitura #350, e o 2.0 como padrão com o painel de hoje de alternativa | M3 |
| U2 | peso unitário de cada bem negociado, na leitura do mercado | Mercado 2.0 ("peso depois" e "peso demais" antes de apertar) |
| U3 | guerreira num catálogo sem entrar no sorteio das NPCs e a ligação id do item → arma e armadura (`PREVIA_3D.md`) | M2 |
| U4 | vida atual e máxima do jogador em `CombatHudReply` | HUD antes da Prova 2 (derrota) |
| U5 | corrigir o pulo ao fechar o inventário com o Espaço segurado | defeito de hoje no `main` |
| U6 | ~~escala das telas (P43)~~ | atendido: #340 no `main` |
| U7 | mais tarde: leitura de "meus contratos" e das perícias que faltam | depois |
| U8 | oficina e coleta: ponte do instrutor quando o ensino existir (P26) e leituras antes de coletar (opcional); o tipo no cancelar já foi corrigido (#341) | M4 |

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
Hoje dependem dele: o aceite visual da demonstração do Livro do mercador (passo 1) e o teste da Prova 1 do combate. A pergunta da junção virá do Maestro depois do aceite.

Respondido em 08/12: oficina no formato B; coleta no formato 2; o tempo da coleta passa a variar com ferramenta e perícia só depois, junto das ferramentas melhores (P45); o ensino por instrutor já tem decisão (P26), então a tela nova mostra só o patamar; o Mercado 2.0 **não** mostra preços de outros povoados por enquanto.

## 8. Relatório a Arthur (formato de 09/12)

Oito pontos, em linguagem simples: 1 onde estamos; 2 o que estamos construindo; 3 o que avançou desde a última entrega; 4 o que já dá para usar no jogo; 5 o que falta para a próxima entrega jogável; 6 bloqueios reais; 7 o que a UX fará em seguida; 8 decisões que dependem dele. Commits, testes, mutantes, nomes de arquivo e medidas ficam nos PRs e neste documento, não no relatório. Os pedidos às outras frentes vão por mensagem curta (`MAESTRO.md` §9); a fila e as pendências oficiais são do Maestro. Custo adicional: **zero** em todas as etapas.
