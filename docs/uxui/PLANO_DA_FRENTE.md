# Plano da frente de UX/UI: roteiro, linhas de trabalho e dependências (08/12/2026, atualizado à tarde)

Proposta da frente `lw-uxui`. **Não substitui o roadmap do Maestro**, não registra aceite e não libera tela nenhuma. Segue o direcionamento de Arthur de 08/12 (nove frentes, nesta ordem) e os portões da delegação. Complementos: `DIAGNOSTICO_DAS_INTERFACES.md`, `KIT_DE_INTERFACE.md`, `MERCADO_2.md`, `OFICINA_E_COLETA.md` e `PREVIA_3D.md`.

## 1. Roteiro

| # | Frente | Situação em 08/12 | O que a UX entrega | Abre quando |
|---|---|---|---|---|
| 01 | Inventário 2.0 | visual aprovado; #333 a #335 aguardam a confirmação de Arthur ao Maestro; #339 (tema) e #343 (janela, imagem do item, placa e nós) em rascunho sobre elas; a ligação na cena depois do combate | as demais peças em fatias | ordem do Maestro; ligação na cena depois do combate |
| 02 | Biblioteca visual | padrões levantados | o kit; `ui/common/` nasce quando a segunda tela usar | junto com o mercado |
| 03 | Mercado e comerciantes | proposta A: telas desenhadas aprovadas (08/12) e especificadas (`MERCADO_2.md`) | implementar em fatias | inventário integrado |
| 04 | Prévia 3D e equipamentos | peças da guerreira no `main`; encaminhamento em `PREVIA_3D.md` | quadro 3D no inventário | catálogo sem entrar no sorteio das NPCs e ligação item → peça (Maestro e Arte) |
| 05 | HUD de combate | em rascunho (#309, #310), do Maestro | avaliação e acabamento; **sem HUD concorrente** | combate integrado e retorno da Prova 1 |
| 06 | Fabricação e profissões | formatos escolhidos por Arthur (08/12): quadro de receitas na oficina (B) e cartão no canto na coleta (2); nada implementado | oficina B em rascunho (liberada pelo Maestro; o #340 já entrou no `main`): cartão de receita no #345; coleta depois; perícias por último | coleta: liberação do Maestro; perícias: leituras novas e roadmap (LW-149, LW-172) |
| 07 | NPCs, contratos e diário | uma frase por conversa; sem diário; sem contrato publicado | telas quando houver dado | contratos de dados do Maestro |
| 08 | Mapa e exploração | não existe | tela de mapa | LW-170, LW-172, LW-173 |
| 09 | Menus, configurações e estratégicas | só pausa e salvar rápido | menus, opções, salvar, ajuda, acessibilidade | LW-175, LW-176, LW-186 |

Se uma frente estiver parada por dependência (04 ou 05), a UX segue na próxima que não dependa dela.

## 2. Duas linhas de trabalho
**Linha 1: transformar em jogo o que já foi aprovado.** Inventário 2.0 primeiro (#333 a #335 e, depois, as peças novas), mercado em seguida. O Maestro liberou antecipar peças novas do inventário que não toquem o combate, o `pt_br.json` nem a cena, em rascunho e dentro do teto; peça comum só nasce com o primeiro uso real.

**Linha 2: preparar o próximo desenho.** Oficina (formato B) e coleta (formato 2) escolhidos, em maquete. **No máximo uma grande etapa de desenho à frente do código** (Arthur, 08/12): hoje o mercado já está à frente, então não preparo desenho novo até o inventário e o mercado avançarem. Sem novas rodadas de inventário ou mercado, salvo defeito concreto.

Fora do alcance agora: ligar o inventário na cena (`main_world_view.gd` e `data/text/pt_br.json` são do combate) e código do mercado ou da coleta. A oficina B está em rascunho desde que o #340 entrou no `main` (Maestro, 08/12); o primeiro pedaço, o cartão de receita, é o #345.

Progressão (materiais e elementos): a UX apresenta as propriedades no momento certo; nada a implementar agora (Maestro, 08/12).

## 3. Dependências e pedidos

### Ao Maestro
| # | Pedido | Para quê |
|---|---|---|
| M1 | integrar o 2.0 (sequência no #331), incluindo as leituras de categoria e moedas, e torná-lo o padrão com o antigo de alternativa | frente 01 |
| M2 | peso unitário de cada bem negociado, na leitura do mercado (o Maestro fará junto da implementação do mercado) | frente 03 ("peso depois" e "peso demais" antes de apertar) |
| M3 | guerreira num catálogo sem entrar no sorteio das NPCs e a ligação id do item → arma e armadura (`PREVIA_3D.md`) | frente 04 |
| M4 | vida atual e máxima do jogador em `CombatHudReply` | HUD antes da Prova 2 (derrota) |
| M5 | corrigir o pulo ao fechar o inventário com o Espaço segurado | defeito de hoje no `main` |
| M6 | decisão P43 (escala das telas); o Maestro vai apresentar a mudança e os testes | frentes 02 em diante |
| M7 | mais tarde: leitura de "meus contratos" e das perícias que faltam | frentes 06 e 07 |
| M8 | oficina e coleta (`OFICINA_E_COLETA.md`): ponte do instrutor quando o ensino for implementado (P26), leituras antes de coletar (opcional) e tipo no cancelar (corrigido num ramo do Maestro); o clique na tela do mundo foi respondido | frente 06 |

### À Arte (`lw-arte`)
| # | Pedido | Situação |
|---|---|---|
| A1 | miniaturas oficiais dos itens e dos bens | as de hoje são provisórias |
| A2 | armaduras por material como peças trocáveis, com e sem capacete | em produção; fora do jogo |
| A3 | se a proposta C vencer: banca e balança | só depois da escolha |

### À Economia e Progressão (`lw-economia`)
| # | Pedido | Situação |
|---|---|---|
| E1 | avisar antes de mudar leituras de mercado, venda, contratos, oficina ou coleta | vale sempre |
| E2 | avisar antes de criar bem ou item novo (precisa de nome e imagem) | vale sempre |
| E3 | tela dizer quando nenhum mercado compra a carga (pedido deles, #336) | espera decisão |
| E4 | contratos: postador desligado até a decisão de Arthur (LW-107c3); o texto da aba vazia diz outra coisa | respondido em 08/12; a tela nova usa um texto que vale com o postador ligado ou desligado |

### A Arthur
Nenhuma pergunta desta frente em aberto.

Respondido em 08/12: oficina no formato B (quadro de receitas); coleta no formato 2 (cartão no canto); o tempo da coleta passa a variar com a ferramenta e a perícia depois, junto das ferramentas melhores (P45); o ensino por instrutor já tem decisão (P26), então a tela nova mostra só o patamar; a tela de mercado **não** mostra preços de outros povoados por enquanto.

## 4. Registro
Os pedidos vão por mensagem curta a cada frente (`MAESTRO.md` §9); a fila e as pendências oficiais são do Maestro, que decide o que entra nelas. Custo adicional: **zero** em todas as etapas.
