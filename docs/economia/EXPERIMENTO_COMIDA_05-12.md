# Experimento: comida gratuita só para quem não pode pagar (05/12/2026)

**Experimento descartável, fora do `main`. Nada aqui está integrado, e nenhuma regra nem dado mudou.** Código e CSVs: worktree local `.worktrees/exp-comida`, pasta `docs/economia/experimentos/comida-05-12/`.

## Pergunta
Fazer a refeição provisória gratuita valer só para quem não tem dinheiro (regra **H**) devolve o dinheiro à economia? E junto com as quatro regras propostas (**A** só produz se compensa, **B** folha só do lote, **F** posto pago com o que sobra, **G** manutenção só em uso)?

| Variante | Regras |
|---|---|
| V0 | hoje |
| V1 | A+B+F+G |
| V2 | H |
| V3 | A+B+F+G+H |

49 execuções de 60 dias: 4 variantes × com e sem jogador × 3 sementes × com e sem choque no dia 20, mais uma repetição. A repetição deu CSV idêntico; a conservação de moedas e bens fechou em todas; a instrumentação desligada não muda o resultado.

## Resultado (sem jogador, sem choque, média de 3 sementes; "por dia" = últimos 10 dias)

| Medida | V0 | V1 | V2 | V3 |
|---|---|---|---|---|
| Caixa dos mercados no dia 60 (começa perto de 8 mil) | **4** | 1.622 | 2.742 | 4.352 |
| Dinheiro com os NPCs | 90% | 69% | 77% | 23% |
| Dinheiro nos locais de produção | 0% | 15% | 0% | **55%** |
| Refeições pagas | 4% | 0% | 22% | 50% |
| Compra de comida pelos NPCs por dia (moedas) | 0 | 0 | 0 | 543 |
| Lotes produzidos por dia | 0 | 0 | 0 | 18 |
| Locais sem produzir, por dia (de 14) | 14 | 14 | 14 | 10 |
| Comida nos mercados no fim | 622 | 605 | **0** | 443 |
| Vivos | 138 | 138 | 138 | 138 |

- **Com choque no dia 20:** a ordem se mantém. A V3 termina com 3.704 de caixa e 10 lotes por dia.
- **Com jogador:** nas variantes com A+B+F+G, ele fabrica 120 espadas em 60 dias e nunca fica sem metal à venda; em V0 e V2, 20 espadas e 50 dias sem metal.
- **Tendência da V3 (semente 1):** o caixa dos mercados continua caindo: 11.388 (dia 5), 7.812 (dia 20), 5.536 (dia 40), 4.220 (dia 60). **Ainda não é estável.**

## Leitura
1. **H sozinha não resolve.** O dinheiro fica nos mercados, mas a produção continua parada e a comida à venda acaba.
2. **A V3 é a única em que a economia ainda produz e os NPCs ainda compram no dia 60.** Mesmo assim: 10 dos 14 locais parados, metade das refeições de graça, o dinheiro se acumulando nos locais de produção e o caixa dos mercados caindo. **Não é sustentável.**
3. **Progressão:** o que destrava o metal para o jogador são as regras A+B+F+G, não a H.

## Por onde o dinheiro vaza na V3 (semente 1, sem jogador, 60 dias)

| Fluxo | Moedas |
|---|---|
| Mercado → locais de produção (compra a produção) | 24.418 |
| Locais → NPCs (salário) | 11.414 |
| Locais → mercado (insumos) | 4.038 |
| **Sobra que fica nos locais** | **8.966** |
| Mercado → NPCs (salário dos postos) | 29.896 |
| NPCs → mercado (comida) | 43.988 |

Os locais vendem mais do que gastam e **não há caminho para o excedente voltar**: eles terminam com 11.766 moedas. Nos últimos 20 dias não compraram insumo nenhum. É o que medir a seguir; qualquer regra para devolver esse dinheiro é decisão sua.

## Ressalvas
- Na H, quem paga come em casa sem andar até o mercado.
- O pão pago alivia 30 de fome; a refeição gratuita, 60. Por isso a V3 conta mais refeições.
- O choque destrói bens como "estragados".
- O jogador simulado não para ao chegar a Mestre.
- O código do experimento não respeita as regras do repositório (AGENTS 4.7 e 4.10) e não pode ir para o `main` como está.

## Recomendação
Não integrar. Antes de propor regras, o próximo experimento deve medir **o que devolve ao circuito o dinheiro que se acumula nos locais de produção** (55% na V3). Medir o tempo de progressão com um jogador que anda e vende de verdade fica para depois disso.
