# Por que 10 dos 14 locais não produzem (diagnóstico experimental, 05/12/2026)

**Experimento, fora do `main`:** nada aqui muda regra, preço ou dado oficial. Simulação sem jogador, 60 dias, 3 sementes; médias dos dias 51 a 60. Código de medição no worktree descartável `exp-comida` (`tests/manual/diag_locais.gd`).

## Resumo
1. **Só a comida tem consumidor de verdade** (as refeições dos moradores). Madeira, lã, minério e os processados só servem de insumo e de manutenção das próprias produções.
2. **No jogo de hoje** (V0): os mercados enchem e não compram mais as matérias-primas; as oficinas de transformação ficam sem dinheiro para o salário. No dia 60 ninguém produz, toda refeição é grátis e os moradores guardam 19 mil moedas paradas.
3. **Com as regras testadas** (V3: produzir só com margem, folha só da equipe do lote, comida paga por quem pode): produzem só as 4 fazendas de grão. Nos outros 10 locais, o que se faz em uma hora vale menos que o salário da hora (2 moedas por trabalhador).

## Números gerais por variante
| | V0 (hoje) | V3 (regras testadas) |
|---|---|---|
| Lotes por dia | 0 | 18 |
| Locais que produzem | 0 de 14 | 4 de 14 |
| Refeições pagas / grátis por dia | 0 / 276 | 152 / 207 |
| Caixa dos mercados no dia 60 | 4 | 4 352 |
| Moedas com os moradores | 19 355 | 5 023 |

## Por local, na V3: valor de venda de uma hora (já descontados os insumos) contra o salário da hora
| Local | Venda | Salário | Situação |
|---|---|---|---|
| A, grão (2 fazendas) | 9 | 8 | produz 20% a 25% das horas |
| B, grão (2 fazendas) | 8 | 8 | produz cerca de 15% das horas |
| A e B, madeira | 6 | 8 | parado |
| A, farinha | 3 | 6 | parado |
| A, tábua | 0 | 6 | parado |
| B, pão | 4 | 6 | parado |
| B, tecido | -4 (insumo custa mais que o produto) | 6 | parado |
| B, lã | 8 | 8 | parado (empata com o salário; a manutenção deixa no prejuízo) |
| C, minério | 8 | 8 | parado (mesmo caso) |
| C, metal | 2 | 6 | parado |
| C, ferramenta | 2 | 6 | parado |

Os preços são os do momento: com estoque cheio, o preço cai.

## Intervenção testada: um arredondamento por ordem (I1)
Calcular o preço em milésimos e arredondar uma vez por ordem **piorou**: 9 lotes por dia em vez de 18, 2 locais produzindo em vez de 4, 75 refeições pagas em vez de 152 e caixa dos mercados em 1 694 em vez de 4 352. **Descartada.** O problema não é de arredondamento.

A medição não muda a simulação: nas 6 execuções comparáveis (V0 e V3, 3 sementes), o estado final tem o mesmo hash com e sem os contadores.

## Próximo experimento recomendado (ainda experimental)
1. **Dar um comprador real aos bens que não são comida:** os moradores compram lenha, tecido e ferramenta com o dinheiro que já têm (nenhuma moeda é criada). Ataca a causa principal e usa as 19 mil moedas paradas.
2. **Separadamente, rever o quanto a transformação agrega** (preço do produto contra insumo mais salário) para farinha, tábua, pão, tecido, metal e ferramenta.
Medir os dois em separado, nas mesmas sementes, antes de propor qualquer mudança no jogo.
