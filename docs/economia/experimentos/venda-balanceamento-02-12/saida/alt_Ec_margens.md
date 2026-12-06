# Flag E: margem estrutural por receita no preço base (equipe mínima; ASK nos insumos, BID nas saídas, manutenção/hora)

| receita | equipe x salário | saída | insumos (ask) | margem naive | margem na curva (pior povoado) | exigido (10% insumos) | passa |
|---|---|---|---|---|---|---|---|
| grow_grain | 4 x 2 | grain:8 | 0 | +15.64 | +7.64 | 0.00 | sim |
| cut_wood | 4 x 2 | wood:6 | 0 | +9.62 | +3.62 | 0.00 | sim |
| mine_ore | 4 x 2 | ore:4 | 0 | +11.44 | +7.42 | 0.00 | sim |
| shear_wool | 4 x 2 | wool:4 | 0 | +7.80 | +3.80 | 0.00 | sim |
| mill_flour | 3 x 2 | flour:6 | 30 | -6.34 | -12.34 | 3.00 | NAO |
| bake_bread | 3 x 2 | bread:6 | 42 | +5.76 | -2.24 | 4.20 | NAO |
| saw_plank | 3 x 2 | plank:4 | 30 | -8.25 | -12.25 | 3.00 | NAO |
| smelt_metal | 3 x 2 | metal:3 | 38 | +0.65 | -3.37 | 3.80 | NAO |
| forge_tool | 3 x 2 | tool:2 | 34 | +7.73 | +2.72 | 3.40 | NAO |
| weave_fabric | 3 x 2 | fabric:4 | 24 | +5.80 | +0.80 | 2.40 | NAO |

## Menor mudança (uma por receita) que leva a margem a >= +10% do custo dos insumos, nas duas contas

- mill_flour: quantidade de saída (flour) 6 -> 11 (83%, margem naive +18.66, curva +3.66); quantidade de saída (flour) 6 -> 12 (100%, margem naive +23.66, curva +6.66); quantidade de saída (flour) 6 -> 13 (117%, margem naive +28.66, curva +9.66); quantidade de saída (flour) 6 -> 14 (133%, margem naive +33.66, curva +12.66)
- bake_bread: quantidade de saída (bread) 6 -> 7 (17%, margem naive +14.76, curva +4.76); quantidade de saída (bread) 6 -> 8 (33%, margem naive +23.76, curva +11.76); quantidade de saída (bread) 6 -> 9 (50%, margem naive +32.76, curva +18.76); quantidade de saída (bread) 6 -> 10 (67%, margem naive +41.76, curva +25.76)
- saw_plank: quantidade de saída (plank) 4 -> 8 (100%, margem naive +19.75, curva +7.75); quantidade de saída (plank) 4 -> 9 (125%, margem naive +26.75, curva +12.75); quantidade de saída (plank) 4 -> 10 (150%, margem naive +33.75, curva +17.75); quantidade de saída (plank) 4 -> 11 (175%, margem naive +40.75, curva +21.75)
- smelt_metal: quantidade de saída (metal) 3 -> 4 (33%, margem naive +15.65, curva +9.63); quantidade de saída (metal) 3 -> 5 (67%, margem naive +30.65, curva +21.63); quantidade de saída (metal) 3 -> 6 (100%, margem naive +45.65, curva +33.63); quantidade de saída (metal) 3 -> 7 (133%, margem naive +60.65, curva +44.63)
- forge_tool: workers_per_batch 3 -> 2 (33%, margem naive +9.73, curva +4.72); quantidade de saída (tool) 2 -> 3 (50%, margem naive +31.73, curva +22.72); wage_per_hour 2 -> 1 (50%, margem naive +10.73, curva +5.72); workers_per_batch 3 -> 1 (67%, margem naive +11.73, curva +6.72)
- weave_fabric: quantidade de saída (fabric) 4 -> 5 (25%, margem naive +14.80, curva +7.80); workers_per_batch 3 -> 2 (33%, margem naive +7.80, curva +2.80); quantidade de saída (fabric) 4 -> 6 (50%, margem naive +23.80, curva +14.80); wage_per_hour 2 -> 1 (50%, margem naive +8.80, curva +3.80)
