# Economia: escopo, efeitos e a ordem dos PRs (04/12/2026)

**Estado: PROPOSTA para a decisão de Arthur. Nenhuma regra, dado, teste ou arquivo protegido mudou.** Complementa a [proposta das cadeias](proposta-cadeias-sustentaveis-02-12.md) com a medida **por empresa**, a renda dos NPCs, o efeito nos mercados e a ordem de implementação. Medido nas saídas do E4b já no `main` (semente 1, 60 dias, **sem o jogador**): `cd docs/economia/experimentos/venda-balanceamento-02-12 && python3 -I inatividade.py saida`. Nenhuma rodada nova foi feita.

## 1. O ponto principal

**As quatro regras (A+B+F+G) não criam uma economia dinâmica: trocam "empresas paradas e quebradas" por "empresas paradas e solventes".** Sem o jogador, as 14 unidades ficam paradas quase o tempo todo nos dois mundos (hoje: 98,6% das horas; com ABFG: 99,5%). Isso **não atende** o seu pedido de não aceitar empresas que só sobrevivem paradas. Faltam, pelo menos, duas coisas:

1. **Procura.** Quase ninguém compra: o `FoodStub` alimenta os NPCs de graça e, no ABFG, os NPCs gastaram **164 moedas** nos mercados em 60 dias (hoje: 5.627) e o mercador 273 (hoje: 3.870). A causa da queda não foi investigada (no dia 60 do ABFG havia pão em A e B).
2. **Margem em duas receitas.** **Moagem e serraria dão prejuízo no preço base** (-6,3 e -8,3 moedas por lote) e no ABFG fazem 0 hora em 60 dias: só produziriam se a escassez subisse o preço (pode chegar a 3x o base) ou, talvez, com o ajuste de dados (alternativa E da proposta). **Não foi medido com procura de farinha e tábua.**

## 2. Por empresa (hoje = sem regras; ABFG = com as quatro)

"Em marcha" = fração das horas em que o local pagou folha e trabalhou (amostra a cada hora). "Maior parada" = dias seguidos sem produzir.

| Local | Receita | Hoje: em marcha | Hoje: maior parada | Hoje: capital no dia 60 (inicial 200) | ABFG: em marcha | ABFG: maior parada | ABFG: capital no dia 60 |
|---|---|---|---|---|---|---|---|
| a_work_01 | grão | 0,8% | 59 d | 4 | 0,2% | 59 d | 224 |
| a_work_02 | grão | 1,0% | 52 d | 1 | 0,1% | 59 d | 216 |
| a_work_03 | lenha | 1,4% | 59 d | 1 | 0,2% | 59 d | 212 |
| a_work_04 | moagem | 0,6% | 59 d | 3 | 0,0% | 60 d | 200 |
| a_work_05 | serraria | 0,6% | 55 d | 4 | 0,0% | 60 d | 200 |
| b_work_01 | grão | 0,8% | 51 d | 0 | 0,2% | 59 d | 220 |
| b_work_02 | grão | 0,7% | 52 d | 5 | 0,2% | 59 d | 218 |
| b_work_03 | lenha | 0,6% | 59 d | 0 | 0,1% | 59 d | 208 |
| b_work_04 | padaria | 6,3% | 52 d | 0 | 0,5% | 59 d | 258 |
| b_work_05 | tecido | 0,8% | 49 d | 1 | 0,3% | 58 d | 206 |
| b_work_06 | lã | 1,5% | 39 d | 22 | 0,3% | 59 d | 223 |
| c_work_01 | minério | 2,3% | 58 d | 5 | 2,1% | 58 d | 344 |
| c_work_02 | fundição | 1,1% | 59 d | 1 | 1,2% | 57 d | 258 |
| c_work_03 | forja de ferramentas | 1,2% | 55 d | 5 | 1,2% | 48 d | 251 |
| **Total** | | **1,4%** | | **52 (2% do inicial)** | **0,5%** | | **3.238 (116%)** |

Hoje o que para os locais é saída cheia, caixa zerado ou falta de insumo (padaria). No ABFG o motivo principal é "sem margem", um contador **do experimento**: o patch grava "saída cheia", então o PR de verdade precisa de um motivo próprio, senão o jogo mostraria o motivo errado.

## 3. Renda dos NPCs e mercados (60 dias, sem o jogador)

| Medida | Hoje | ABFG | Diferença |
|---|---|---|---|
| Salários pagos (locais + postos) | 17.065 | 7.053 | **−59%** |
| Salários dos locais de produção | 3.570 | 678 | −81% |
| Salários dos 6 postos de serviço | 13.495 | 6.375 | −53% |
| Dinheiro nas mãos dos NPCs no dia 60 | 21.465 | 16.660 | −22% |
| Mediana por NPC no dia 60 | 82 | 64 | −22% |
| NPCs com menos de 10 moedas / com zero | 7 / 1 | 0 / 0 | |
| Compras dos NPCs nos mercados | 5.627 | 164 | −97% |
| Mortes | 0 | 0 | o `FoodStub` alimenta |
| Caixa dos 3 mercados no dia 60 (inicial 9.000) | 3 (3 / 0 / 0) | **1.622** (601 / 421 / 600), 18% | mercados deixam de zerar **sem o jogador** |

Conservação (`dinheiro_ok` e `bens_ok`) fecha nas rodadas e a repetição é idêntica (determinismo).

**Com procura** (o jogador comprando metal por 30 dias, [seção 5.2](proposta-cadeias-sustentaveis-02-12.md)): a 3 por dia entrega 90 de 90; a 6, 132 de 180; a 9, 138 de 270 (não faltou metal: o limite foi o caixa do mercado A, que acaba; nas rodadas com 3 e 6 por dia ele termina com 1 moeda). A cadeia do metal acorda pouco: a fundição trabalha 40 a 54 das 720 horas (6% a 8%). **Só o metal foi testado.**

## 4. Implementação em PRs pequenos (nenhum autorizado)

Cada um é uma regra de jogo, com teste próprio, repetição determinística, conservação e revisão. O código do experimento está em `patches/alt_*.patch.txt` e `aplicar_G.py` (não vai para o `main` como está).

| PR | Regra | Linhas acrescentadas no experimento | O que muda | Efeito medido (sem jogador) |
|---|---|---|---|---|
| E-G | Manutenção só em uso | cerca de 7 | local parado não compra manutenção nem envelhece | **é ela que preserva o capital dos locais**: A+B termina com 105 de 2.800; A+B+G, com 3.238; mas o dinheiro dos NPCs cai 15% a mais |
| E-F | Posto pago só com o que sobra | cerca de 29 | postos recebem só do caixa do mercado acima de 600 moedas (20% do caixa inicial) | mercados não zeram (com A+B+F: 601 / 601 / 601; com ABFG: 601 / 421 / 600); renda dos postos cai (dinheiro dos NPCs −8% sobre A+B) |
| E-A | Só produz se compensa | cerca de 34 | sem margem, o local espera (não paga salário nem insumo) | para de produzir no prejuízo; **sozinha não preserva o capital** (termina com 10%); precisa de motivo próprio de parada |
| E-B | Folha só do lote | cerca de 13 | paga só a equipe do lote, em rodízio | menos salário por hora |
| E-E | Ajuste de dados (3 quantidades de saída) | só dados | dá margem a farinha, tábua e metal | não é necessária para o ABFG preservar capital; **pode ser necessária para moagem e serraria produzirem** (não medido com procura) |
| E-D | **Procura** (a desenhar) | contrato novo | o que mantém empresas em marcha sem o jogador | **não medido** |

- **Saves:** nenhuma das regras cria estado novo (a parada já é salva; B e F giram pela hora absoluta); saves atuais devem carregar e, depois de carregar, seguem a regra nova. Carga de um save antigo com os patches **não foi testada**.
- **Hashes de referência:** as regras mudam o resultado de partidas longas; regravar **uma vez** exige a sua autorização escrita (DEC-175).
- **Ordem recomendada:** **não integrar as regras sem a procura**, para o mundo não ficar "parado e solvente". Primeiro medir fontes de procura em experimento (descartável); só então os PRs.

## 5. O que eu recomendo e o que depende de você

1. **Próximo experimento (autônomo, sem tocar o `main`):** ABFG **com procura simulada** (um comprador periódico no lugar dos contratos básicos), com e sem o ajuste E, e à parte com o `FoodStub` desligado (o estudo LW-094a mostrou risco de mortes; vale medir de novo com as regras). Medidas: fração das horas em marcha por empresa, maior parada, mortes, caixa dos mercados, compras e dinheiro dos NPCs.
2. **Critério proposto de "dinâmica e sustentável"** (ajuste o que quiser): sem o jogador, em 60 dias, nenhuma empresa parada por mais de 7 dias seguidos; nenhuma morte; cada mercado com pelo menos 20% do caixa inicial; dinheiro e bens conservados; mesmo resultado na repetição. **O ABFG medido não passa** (paradas de até 60 dias; mercado B com 14%).
3. **Decisões suas, depois do experimento:** (a) qual fonte de procura levar ao jogo (contratos básicos opcionais, aprovados como direção e ainda sem contrato técnico; fim do `FoodStub`; consumo de manutenção); (b) aceitar ou não a queda de salários dos NPCs (−59% no fluxo sem procura); (c) autorizar as regras e a regravação dos hashes, quando os números fecharem.
