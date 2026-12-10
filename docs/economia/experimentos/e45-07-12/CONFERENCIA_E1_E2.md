# Conferência de unidades e de concentração (E1, E2, E2b, E2c)

Pedido de Arthur de 07/12. Só dados já guardados; nenhuma simulação foi repetida.

## Unidades dos postos
- **6 postos** (3 de guarda, 3 de estalagem), **30 trabalhadores** (8, 6, 5, 3, 5 e 3), **1 moeda por hora de trabalhador** (`service_posts.json`).
- **Horas de posto** (posto × hora): 144 por dia (6 × 24); com o posto pago só nas horas de trabalho (K1), 66 (6 × 11). É a unidade do item 3 da régua e da coluna `posts_paid_hours`.
- **Horas de trabalhador = moedas de salário:** 720 por dia (30 × 24); com a K1, 330 (30 × 11). É a unidade das colunas "devida" e "paga" do E2.
- **Correção de texto:** onde o plano de 07/12 diz "o mercado deve 720 **horas de posto** por dia para um serviço que existe 330", o certo é **720 horas de trabalhador** (moedas) contra 330. O mesmo vale para "402 contra 446 **horas pagas** por dia" (são moedas) e para a linha "Horas de posto pagas por dia ... de 720" do relatório do E2.

## Concentração da moeda: por que os percentuais pareciam diferentes
Total sempre 21.520 moedas (nada se cria nem se destrói). Categorias: **moradores** (`npc`), **comerciantes** (`merchant`), **produtores** ou "locais" (`site`) e **mercados** (`market`). Dia 0: moradores 36,8%, comerciantes 8,4%, produtores 13,0%, mercados 41,8%.

| Número citado | O que é | Braço, dia, sementes |
|---|---|---|
| E1: **99,8%** | moradores **mais** comerciantes (21.486, semente 1) | hoje (V0), dia 90 |
| E2/plano: "cerca de 19 mil" (**90%**) | **só** moradores (19.348 a 19.379) | hoje (V0), dia 90 |
| E1: **64,1%** | produtores (13.798, semente 1; 63,2% a 64,1% nas três) | V3 (A,B,F,G,H), dia 90 |
| E2: "cerca de metade" (**52% a 53%**) | produtores (11.171 a 11.419) | **outro braço:** V3 + K1, dia 90 |
| E2: moradores com "cerca de 300 moedas" (**1,3% a 1,5%**) | só moradores (275 a 321) | V3 + K1, dia 90 |

Não há contradição: mudam a categoria somada ou o braço.

### Todos os braços no dia 90 (faixa das 3 sementes)
| Braço | Moradores | Comerciantes | Produtores | Mercados |
|---|---|---|---|---|
| Hoje (V0) | 89,9% a 90,1% | 9,8% a 9,9% | 0,1% a 0,2% | 0,0% |
| V0 + K1 | 90,4% a 90,7% | 9,1% a 9,4% | 0,2% | 0,0% |
| V0 + F | 81,5% a 82,8% | 9,9% a 10,0% | 0,2% | 7,0% a 8,2% |
| V3 | 26,5% a 27,2% | 0,0% | 63,2% a 64,1% | 8,6% a 10,0% |
| V3 sem F | 27,3% a 28,0% | 0,0% | 66,3% a 66,4% | 5,7% a 6,4% |
| V3 sem F + K1 | 1,4% a 1,6% | 0,0% a 0,8% | 52,8% a 53,6% | 44,7% a 45,7% |
| V3 sem F + L | 56,6% a 59,6% | 0,0% | 13,0% a 13,2% | 27,4% a 30,3% |
| V3 + K1 | 1,3% a 1,5% | 0,0% a 0,2% | 51,9% a 53,1% | 45,5% a 46,6% |

Dias 30 e 60 por braço: `saida/concentracao.txt` (gerado por `concentracao.py`; os CSVs brutos não entram no repositório).
