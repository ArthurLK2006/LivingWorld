# Plano da frente de UX/UI: roteiro, o que anda já e dependências (08/12/2026)

Proposta da frente `lw-uxui`. **Não substitui o roadmap do Maestro**, não registra aceite e não libera tela nenhuma. Segue o direcionamento de Arthur de 08/12 (nove frentes, nesta ordem) e os portões da delegação. Complementos: `DIAGNOSTICO_DAS_INTERFACES.md` e `KIT_DE_INTERFACE.md`.

## 1. Roteiro

| # | Frente | Situação em 08/12 | O que a UX entrega | Abre quando |
|---|---|---|---|---|
| 01 | Inventário 2.0 | visual aprovado; integração pendente | #333 a #335 prontas; as demais peças em fatias | ordem do Maestro; ligação na cena depois do combate |
| 02 | Biblioteca visual | padrões levantados | o kit; `ui/common/` nasce quando a segunda tela usar | junto com o mercado |
| 03 | Mercado e comerciantes | auditado; três propostas no Canvas | detalhar a escolhida; depois, um PR por aba | escolha de Arthur e inventário integrado |
| 04 | Prévia 3D e equipamentos | peças da guerreira no `main` | quadro 3D no inventário | catálogo e ligação item → peça (Maestro e Arte) |
| 05 | HUD de combate | em rascunho (#309, #310), do Maestro | avaliação e acabamento; **sem HUD concorrente** | combate integrado e retorno da Prova 1 |
| 06 | Fabricação e profissões | oficina e coleta funcionam, estilo antigo | as duas com a base comum e o "cancelar"; depois perícias | base comum; perícias: leituras novas e roadmap (LW-149, LW-172) |
| 07 | NPCs, contratos e diário | uma frase por conversa; sem diário; sem contrato publicado | telas quando houver dado | contratos de dados do Maestro |
| 08 | Mapa e exploração | não existe | tela de mapa | LW-170, LW-172, LW-173 |
| 09 | Menus, configurações e estratégicas | só pausa e salvar rápido | menus, opções, salvar, ajuda, acessibilidade | LW-175, LW-176, LW-186 |

Se uma frente estiver parada por dependência (04 ou 05), a UX segue na próxima que não dependa dela.

## 2. O que anda já, sem atrapalhar o combate
1. Integrar o inventário até onde não há arquivo compartilhado: #333 a #335 e, depois, as peças novas (a forma, em fatias ou num PR único, é do Maestro).
2. Detalhar a proposta de mercado que Arthur escolher, em maquete, sem código de jogo.
3. Listar os testes de mercado e contratos que o redesenho precisa manter.

Fora do alcance agora: ligar o inventário na cena (`main_world_view.gd` e `data/text/pt_br.json` são do combate) e qualquer código do mercado novo.

## 3. Dependências e pedidos

### Ao Maestro
| # | Pedido | Para quê |
|---|---|---|
| M1 | integrar o 2.0 (sequência no #331), incluindo as leituras de categoria e moedas, e torná-lo o padrão com o antigo de alternativa | frente 01 |
| M2 | peso de um bem que o jogador não tem, na leitura do mercado | frente 03 ("carga depois da compra") |
| M3 | guerreira no catálogo e a ligação id do item → arma e armadura | frente 04 |
| M4 | vida atual e máxima do jogador em `CombatHudReply` | HUD antes da Prova 2 (derrota) |
| M5 | corrigir o pulo ao fechar o inventário com o Espaço segurado | defeito de hoje no `main` |
| M6 | decisão P43 (escala das telas) | frentes 02 em diante |
| M7 | mais tarde: leitura de "meus contratos" e das perícias que faltam | frentes 06 e 07 |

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
| E4 | contratos: postador desligado até a decisão de Arthur (LW-107c3); o texto da aba vazia diz outra coisa | respondido em 08/12; a tela nova deve dizer que as encomendas ainda não estão disponíveis |

### A Arthur
1. Escolher a proposta de mercado (A, B ou C, ou a mistura).
2. Decidir se a tela pode mostrar preços de outros povoados (é decisão de jogo, não de layout).
3. Quando quiser conferir os ajustes de 08/12 na tela: autorizar uma execução com janela.

## 4. Registro
Os pedidos vão por mensagem curta a cada frente (`MAESTRO.md` §9); a fila e as pendências oficiais são do Maestro, que decide o que entra nelas. Custo adicional: **zero** em todas as etapas.
