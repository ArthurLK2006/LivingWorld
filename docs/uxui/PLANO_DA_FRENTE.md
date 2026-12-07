# Plano da frente de UX/UI: sequência, o que começa já e dependências (07/12/2026)

Proposta da frente `lw-uxui`. **Não substitui o roadmap**, não registra aceite e não libera tela nenhuma. Parte da ordem que Arthur deu para depois da Prova 1 (07/12, item 7) e dos portões da delegação. Complementos: `DIAGNOSTICO_DAS_INTERFACES.md` e `KIT_DE_INTERFACE.md`.

## 1. Sequência proposta

| Etapa | O que a UX entrega | Abre quando | Ordem sugerida por Arthur |
|---|---|---|---|
| **A. Agora** | demonstração única do Inventário 2.0; kit e diagnóstico (documentos); avaliação do HUD de combate | já | 1, 2 e 3 (só avaliação) |
| **B. Combate** | correções de tela que Arthur pedir na Prova 1; vida do jogador no HUD antes da Prova 2 | retorno da Prova 1 | 3 |
| **C. Inventário pronto** | ajustes do aceite; entrega ao Maestro para virar o padrão | demonstração avaliada | 1 |
| **D. Base comum** | `ui/common/` com o tema do estudo B e os componentes; escala das telas (P43), se aprovada | aceite do V1 | 2 |
| **E. Prévia 3D (V2c)** | quadro 3D no inventário | aceite do V1 e peças da Arte | 1 |
| **F. Mercado** | mercado, contratos e venda com a base comum, um PR por aba | etapa D | 4 |
| **G. Fabricação** | oficina e coleta, com cancelar | etapa D | 5 |
| **H. Perícias** | tela de perícias | roadmap liberar e leituras das 4 que faltam | 5 |
| **I. Exploração** | contratos fora do mercado, diário, diálogo | contratos de dados do Maestro | 6 |
| **J. Estratégicas e acabamento** | mapa, painéis, menus, salvar, ajuda, acessibilidade | LW-170 a 176 e 186 | 7 |

**Diferenças em relação à ordem sugerida, e por quê:** a prévia 3D entra cedo, como na ordem que Arthur deu para o jogo (depende da Arte); o HUD de combate só muda depois do retorno da Prova 1; perícias ficam depois da fabricação porque faltam dados; estratégicas e menus dependem de tarefas ainda não começadas.

## 2. O que pode começar imediatamente
1. Mostrar a demonstração do inventário e recolher o retorno.
2. Conferir, sem janela e sem mudar código, se o teclado alcança todos os botões do mercado e da oficina (medição para as etapas F e G).
3. Preparar, para a etapa F, a lista dos testes de mercado e contratos que o redesenho precisa manter.
4. Enviar os pedidos abaixo.

Nada de tela nova nem de estudo visual concorrente antes da avaliação do inventário.

## 3. Dependências

### Ao Maestro
| # | Pedido | Para quê |
|---|---|---|
| M1 | autorização de Arthur para **uma** captura real do Inventário 2.0 | demonstração da etapa A |
| M2 | vida atual e máxima do jogador em `CombatHudReply` | HUD antes da Prova 2 (derrota) |
| M3 | integração do 2.0 como padrão, depois do aceite | etapa C |
| M4 | decisão P43 (escala), quando o V1 for aceito | etapa D |
| M5 | ícones finais, se um dia entrarem (pela delegação, passam por ele) | etapas D a G |
| M6 | mais tarde, só quando a tela for liberada: leitura de "meus contratos" e das perícias que faltam | etapas H e I |
| M7 | corrigir o pulo ao fechar o inventário com o Espaço segurado (`player_body.gd`) | defeito de hoje no `main` |

### À Arte (`lw-arte`)
| # | Pedido | Situação |
|---|---|---|
| A1 | guerreira em peças e espada separada no formato do montador | #300, espera o aceite de Arthur |
| A2 | ligação id do item → peça visual; arma presa à mão; repouso armado | #306, #308, #317 a #321, rascunhos |
| A3 | armaduras leve e pesada como peças trocáveis | não começadas |
| A4 | para o quadro: figura em escala fixa, pés no chão, repouso sem e com arma | a confirmar na entrega do A1 |

### À Economia e Progressão (`lw-economia`)
| # | Pedido | Para quê |
|---|---|---|
| E1 | avisar antes de mudar leituras de mercado, venda, contratos, oficina ou coleta | etapas F e G |
| E2 | avisar antes de criar bem ou item novo (precisa de nome e ícone) | inventário e mercado |

**Interfaces econômicas que já têm contrato** (podem ser redesenhadas assim que a base comum existir, sem pedir nada à simulação): mercado, venda de equipamento, contratos, oficina e coleta.

## 4. Registro
Os pedidos vão por mensagem curta a cada frente (`MAESTRO.md` §9); a fila e as pendências oficiais são do Maestro, que decide o que entra nelas. Custo adicional: **zero** em todas as etapas.
