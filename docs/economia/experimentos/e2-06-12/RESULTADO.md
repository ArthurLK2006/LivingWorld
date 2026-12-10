# E2: a folha dos postos de serviço e o caixa dos mercados (resultado, 90 dias, sementes 1 a 3)

Hipótese 2 da régua (P16): os mercados esvaziam porque pagam a folha dos 6 postos (3 de guardas, 3 de estalagem; 30 trabalhadores; 720 moedas por dia) e quase nada volta.

**Resposta curta.** Nenhum braço passa no aceite do E2 (mercado com caixa e postos pagos), em nenhuma das 3 sementes. Pagar o posto só nas horas de trabalho adia o problema; segurar uma reserva no caixa mantém os mercados com dinheiro, mas não faz a produção continuar. Nenhum arranjo passa em tudo o que esta frente propõe cobrar (seção 6 do plano). O que chega mais perto é o V3 com a K1 (E2c): recupera de um choque e, em tempo normal, mantém os mercados com dinheiro; mas os comerciantes quebram, o dinheiro se acumula nos produtores e, depois do choque, o mercado de C fica quase sem moedas.

## Os braços
Variantes da bancada experimental (`exp-comida-nao-integrar`); as flags não existem no jogo.

| Braço | Flags | O que muda nos postos | O que muda no resto |
|---|---|---|---|
| V0 hoje | nenhuma | pagos 24 h por dia | nada |
| V0 + K1 | K1 | pagos só nas 11 h de trabalho da rotina (a opção B da P16) | nada |
| V0 + F | F | pagos só com o caixa do mercado acima de 600 | nada |
| V3 sem F | A, B, G, H | pagos 24 h | produz só se compensa (A), folha do lote (B), manutenção só em uso (G), comida paga por quem pode (H) |
| V3 sem F + K1 | A, B, G, H, K1 | só nas 11 h | as quatro acima |
| V3 | A, B, F, G, H | só com o caixa acima de 600 | A, B, G, H |
| V3 + K1 (E2c) | A, B, F, G, H, K1 | só nas 11 h e só com o caixa acima de 600 | A, B, G, H |

O E2b (V3 sem F + L) está descrito na sua própria seção.

A "outra fonte" (tributo, dono do lucro, fim do `FoodStub`) **não foi simulada**: é escolha de projeto. O que se mede é o tamanho dela: quanto precisaria entrar por dia nos mercados para pagar a folha inteira sem o caixa cair.

## Como foi feito
- 18 rodadas novas de 90 dias (V0 + K1, V0 + F, V3 sem F, V3 sem F + K1, V3 sem F + L e V3 + K1 × sementes 1 a 3, sem jogador, sem choque), mais as 6 do E1 (V0 e V3, mesma bancada); e 12 rodadas de 60 dias com choque no dia 20 (V3 sem F, V3 sem F + K1, V3 sem F + L e V3 + K1). Só `--headless`.
- Bancada: `1fbd1803` mais a flag K1 de `k1_bancada.patch` (`git apply`). Sem a flag nada muda: o V0 semente 1 repetiu o hash do E1 (`e68923f92ff7…`).
- Rodar: `DAYS=90 VARIANTS="E0K E0F E3N E3K" PLAYERS=0 SEEDS="1 2 3" SHOCKS=0 sh docs/economia/experimentos/comida-05-12/rodar_matriz.sh` (e, para o choque, `DAYS=60 VARIANTS="E3N E3K" SHOCKS=1`). Para o E2b, aplicar também `l_bancada.patch` (variante `E3L`). Para o E2c, acrescentar `V3K) echo "A,B,F,G,H,K1" ;;` à função `flags_of` do script e rodar `VARIANTS="V3K"`.
- Analisar: juntar os CSV numa pasta e rodar `python3 -I analisar_e2.py PASTA` (usa a régua de `../regua-06-12/regua.py`).
- Os CSV brutos não entram no repositório; os hashes de estado estão em `saida/matriz_bancada.txt`.

## Horas devidas, pagas e disponíveis
São três coisas diferentes, e só as duas primeiras mudam entre os braços.

- **Devidas:** o que o jogo cobra do mercado: 720 horas-trabalhador por dia (30 pessoas × 24 h), ou 330 com a K1.
- **Pagas:** o que o mercado de fato pagou (1 moeda por hora-trabalhador; posto sem dinheiro para a equipe inteira não paga a hora).
- **Disponíveis:** o serviço que existe no mundo. Guarda e estalajadeiro comparecem conforme a **rotina** (11 h por dia; 330 horas-trabalhador), com ou sem pagamento: o comparecimento não depende de o posto ter sido pago (o pagamento só alivia a necessidade de renda de quem recebeu) [CÓDIGO]. A presença real não foi medida.

Média das 3 sementes, em horas-trabalhador por dia (pagas = moedas de salário de posto, a 1 por hora).

| Braço | Devidas | Pagas nos dias 1-30 / 31-60 / 61-90 | Disponíveis (pela rotina) |
|---|---|---|---|
| V0 hoje | 720 | 446 / 15 / 0 | 330 |
| V0 + K1 | 330 | 275 / 182 / 21 | 330 |
| V0 + F | 720 | 402 / 4 / 0 | 330 |
| V3 sem F | 720 | 674 / 349 / 227 | 330 |
| V3 sem F + K1 | 330 | 330 / 311 / 242 | 330 |
| V3 | 720 | 624 / 367 / 293 | 330 |

No jogo de hoje o mercado deve mais que o dobro das horas em que o serviço existe e, a partir do dia 31, já não paga quase nada, com o guarda e o estalajadeiro seguindo a mesma rotina.

## Matriz da régua aos 90 dias
```
1) Itens da régua: em quantas sementes cada braço passa (o item 3 usa as horas-posto devidas do braço)
Item da régua                                     V0 hoje        V0 + K1        V0 + F         V3 sem F       V3 sem F + K1  V3 (com F)
1 Integridade (conservação, 0 mortes)             3/3            3/3            3/3            3/3            3/3            3/3
2 Mercados (>= 600 do dia 10, inclinação >= 0)    0/3            0/3            0/3            0/3            0/3            0/3
3 Postos pagos (>= 95% das horas)                 0/3            0/3            0/3            0/3            0/3            0/3
4 Comerciantes (caixa não cai)                    3/3            3/3            3/3            0/3            0/3            0/3
5 Locais (nenhum parado > 7 dias)                 0/3            0/3            0/3            0/3            0/3            0/3
6 Fundição (lote em >= 50% dos dias)              0/3            0/3            0/3            0/3            0/3            0/3
7 Circulação (>= 10%/dia, últimos 30 dias)        0/3            0/3            0/3            0/3            0/3            0/3
8 Dinheiro parado (deriva <= 5%, locais <= 25%)   3/3            3/3            3/3            0/3            0/3            0/3
9 Refeições pagas (>= 90%)                        0/3            0/3            0/3            0/3            0/3            0/3
Passa os itens 2 E 3 juntos (aceite do E2)        0/3            0/3            0/3            0/3            0/3            0/3
Reprovados (média dos 9 itens)                    6.0            6.0            6.0            8.0            8.0            8.0
```

O item 3 de cada braço usa as horas que o braço deve (66 horas-posto por dia com a K1, 144 sem ela). **Nenhum braço passa nos itens 2 e 3 juntos, em nenhuma semente.** A reserva (F) não passa nem no item 2: ela só segura a folha, e o mercado cai abaixo de 600 pelas compras (semente 1: folha 11.928, compras de produtores 5.583 e de comerciantes 4.398 em 90 dias).

## Folha e dinheiro por janela de 30 dias
```
2) Folha dos postos e o que falta entrar nos mercados (moedas por dia, média das sementes; janelas de 30 dias)
braço            janela   devida   paga   compras dos moradores (volta)   queda do caixa   entrada externa que faltaria
V0 hoje           1-30      720    446       198 (  44% da paga)              +289           563
V0 hoje          31-60      720     15         0 (   0% da paga)               +11           716
V0 hoje          61-90      720      0         0 (   0% da paga)                +0           720
V0 + K1           1-30      330    275       181 (  66% da paga)              +126           180
V0 + K1          31-60      330    182        26 (  14% da paga)              +154           302
V0 + K1          61-90      330     21         0 (   0% da paga)               +21           329
V0 + F            1-30      720    402       198 (  49% da paga)              +245           563
V0 + F           31-60      720      4         0 (   0% da paga)                +0           717
V0 + F           61-90      720      0         -                                -0           720
V3 sem F          1-30      720    674       975 ( 145% da paga)              +118           164
V3 sem F         31-60      720    349       518 ( 148% da paga)               +62           433
V3 sem F         61-90      720    227       254 ( 112% da paga)               +76           569
V3 sem F + K1     1-30      330    330       779 ( 236% da paga)              -114             0
V3 sem F + K1    31-60      330    311       426 ( 137% da paga)               +50            69
V3 sem F + K1    61-90      330    242       349 ( 144% da paga)               +41           129
V3 (com F)        1-30      720    624       944 ( 151% da paga)               +89           185
V3 (com F)       31-60      720    367       525 ( 143% da paga)               +66           419
V3 (com F)       61-90      720    293       379 ( 130% da paga)               +78           505
```

"Entrada externa que faltaria" = queda do caixa + folha devida − folha paga: quanto teria de entrar por dia nos mercados para pagar a folha inteira sem o caixa cair. No jogo de hoje é a folha toda depois do primeiro mês; o menor valor medido é o de V3 sem F + K1 (0, 69 e 129). A conta soma os três mercados, e a sobra de B esconde A e C: nesse mesmo braço, C fica abaixo de 100 moedas em 43% dos dias.

## Horizontes (30, 60 e 90 dias)
```
4) Horizontes: em quantas sementes passam os itens 2, 3, 4, 7 e 8 e o 2 E 3 juntos (30, 60 e 90 dias)
braço            dias  item 2  item 3  item 4  item 7  item 8  2 e 3
V0 hoje            30  0/3     0/3     3/3     0/3     0/3     0/3
V0 hoje            60  0/3     0/3     3/3     0/3     3/3     0/3
V0 hoje            90  0/3     0/3     3/3     0/3     3/3     0/3
V0 + K1            30  0/3     0/3     3/3     0/3     0/3     0/3
V0 + K1            60  0/3     0/3     3/3     0/3     0/3     0/3
V0 + K1            90  0/3     0/3     3/3     0/3     3/3     0/3
V0 + F             30  0/3     0/3     3/3     0/3     0/3     0/3
V0 + F             60  0/3     0/3     3/3     0/3     3/3     0/3
V0 + F             90  0/3     0/3     3/3     0/3     3/3     0/3
V3 sem F           30  0/3     0/3     0/3     3/3     0/3     0/3
V3 sem F           60  0/3     0/3     0/3     0/3     0/3     0/3
V3 sem F           90  0/3     0/3     0/3     0/3     0/3     0/3
V3 sem F + K1      30  0/3     3/3     0/3     3/3     0/3     0/3
V3 sem F + K1      60  0/3     0/3     0/3     0/3     0/3     0/3
V3 sem F + K1      90  0/3     0/3     0/3     0/3     0/3     0/3
V3 (com F)         30  0/3     0/3     0/3     3/3     0/3     0/3
V3 (com F)         60  0/3     0/3     0/3     0/3     0/3     0/3
V3 (com F)         90  0/3     0/3     0/3     0/3     0/3     0/3
```

## Produção que sobra em cada janela
```
5) Cadeias que ainda produzem em cada janela (receitas com algum lote; mínimo e máximo entre as sementes) e as paradas na semente 1
V0 hoje           1-30   10 de 10   paradas: nenhuma
V0 hoje          31-60   0 de 10   paradas: bake_bread, cut_wood, forge_tool, grow_grain, mill_flour, mine_ore, saw_plank, shear_wool, smelt_metal, weave_fabric
V0 hoje          61-90   0 de 10   paradas: bake_bread, cut_wood, forge_tool, grow_grain, mill_flour, mine_ore, saw_plank, shear_wool, smelt_metal, weave_fabric
V0 + K1           1-30   10 de 10   paradas: nenhuma
V0 + K1          31-60   0 a 1 de 10   paradas: bake_bread, cut_wood, forge_tool, grow_grain, mill_flour, mine_ore, saw_plank, shear_wool, smelt_metal, weave_fabric
V0 + K1          61-90   0 de 10   paradas: bake_bread, cut_wood, forge_tool, grow_grain, mill_flour, mine_ore, saw_plank, shear_wool, smelt_metal, weave_fabric
V0 + F            1-30   10 de 10   paradas: nenhuma
V0 + F           31-60   0 de 10   paradas: bake_bread, cut_wood, forge_tool, grow_grain, mill_flour, mine_ore, saw_plank, shear_wool, smelt_metal, weave_fabric
V0 + F           61-90   0 de 10   paradas: bake_bread, cut_wood, forge_tool, grow_grain, mill_flour, mine_ore, saw_plank, shear_wool, smelt_metal, weave_fabric
V3 sem F          1-30   8 de 10   paradas: mill_flour, saw_plank
V3 sem F         31-60   1 a 2 de 10   paradas: cut_wood, forge_tool, mill_flour, mine_ore, saw_plank, shear_wool, smelt_metal, weave_fabric
V3 sem F         61-90   1 a 2 de 10   paradas: cut_wood, forge_tool, mill_flour, mine_ore, saw_plank, shear_wool, smelt_metal, weave_fabric
V3 sem F + K1     1-30   8 de 10   paradas: mill_flour, saw_plank
V3 sem F + K1    31-60   2 de 10   paradas: cut_wood, forge_tool, mill_flour, mine_ore, saw_plank, shear_wool, smelt_metal, weave_fabric
V3 sem F + K1    61-90   1 de 10   paradas: bake_bread, cut_wood, forge_tool, mill_flour, mine_ore, saw_plank, shear_wool, smelt_metal, weave_fabric
V3 (com F)        1-30   8 de 10   paradas: mill_flour, saw_plank
V3 (com F)       31-60   1 a 2 de 10   paradas: bake_bread, cut_wood, forge_tool, mill_flour, mine_ore, saw_plank, shear_wool, smelt_metal, weave_fabric
V3 (com F)       61-90   1 a 2 de 10   paradas: cut_wood, forge_tool, mill_flour, mine_ore, saw_plank, shear_wool, smelt_metal, weave_fabric
```

## Choque no dia 20 (rodadas de 60 dias, sementes 1 a 3)
No começo do dia 20 o pão e o grão dos três mercados são destruídos, e a lenha e o minério, cortados pela metade; o que está guardado nos locais não é tocado. V0 e V3 vêm das rodadas de 05/12; os outros foram rodados no E2. Estoque do dia 50 (30 dias depois) em % do alvo, somados os três mercados.

| Braço | Pão | Grão | Lotes de pão / grão, dias 21-60 | Mercados A / B / C no dia 60 |
|---|---|---|---|---|
| V0 hoje | 0% | 80% a 91% | 0 / 0 | 2 / 1 a 2 / 1 a 2 |
| V3 | 34% a 46% | 98% a 123% | 6 a 12 / 572 a 675 | 598 a 601 / 3.041 a 3.178 / 6 a 20 |
| V3 sem F | 20% a 30% | 50% a 58% | 10 a 18 / 454 a 544 | 0 a 1 / 2.790 a 3.263 / 1 |
| V3 sem F + K1 | 66% a 73% | 124% a 128% | 22 a 28 / 563 a 570 | 1.022 a 1.289 / 7.070 a 7.675 / 0 a 1 |
| V3 sem F + L (E2b) | 41% a 42% | 104% a 124% | 11 a 15 / 771 a 788 | 6 a 23 / 7.762 a 8.353 / 0 a 2 |
| V3 + K1 (E2c) | 66% a 76% | 124% a 135% | 22 a 28 / 556 a 566 | 1.027 a 1.290 / 6.884 a 7.689 / 10 a 48 |

Lenha e minério terminam entre 92% e 118% do alvo em todos, sem nenhum lote nos dias 21 a 60: voltam com o que já estava guardado e com poucos lotes no próprio dia 20. O grão do V0 é o mesmo caso: no dia 20 o mercado de B ainda tinha dinheiro, comprou o que os locais guardavam e produziram naquele dia, e depois nada mais se produz.

No V3 + K1 o pão volta, mas **o mercado de C fica abaixo de 30 moedas (o que o mercado paga por uma espada comum) em 38 dos 41 dias a partir do choque nas sementes 1 e 2**; na semente 3 ele não desce de 48. No V3 o mesmo acontece (40 ou 41 dias). A reserva da F só segura a folha: as compras continuam saindo do caixa.

## Medição complementar (E2b): o excedente do produtor volta ao mercado
Pergunta: se o acúmulo nos produtores (V3) é o que falta resolver, devolver o excedente basta?
Braço **V3 sem F + L** (A, B, G, H, L): no fim de cada dia, o que cada local tem acima do capital inicial (200 moedas) passa ao caixa do mercado do povoado. É transferência (nada nasce nem some) e **é instrumento de diagnóstico, não proposta de regra**: na prática seria um imposto sobre o lucro, assunto da Fase 4.
Código: `l_bancada.patch` sobre a K1. Na cópia com o código novo, e sem a flag, o V3 sem F semente 1 repetiu o hash (`af94a2de9cb3…`).

```
1) Itens da régua: em quantas sementes cada braço passa (o item 3 usa as horas-posto devidas do braço)
Item da régua                                     V3 sem F       V3 sem F + L
1 Integridade (conservação, 0 mortes)             3/3            3/3
2 Mercados (>= 600 do dia 10, inclinação >= 0)    0/3            0/3
3 Postos pagos (>= 95% das horas)                 0/3            0/3
4 Comerciantes (caixa não cai)                    0/3            0/3
5 Locais (nenhum parado > 7 dias)                 0/3            0/3
6 Fundição (lote em >= 50% dos dias)              0/3            0/3
7 Circulação (>= 10%/dia, últimos 30 dias)        0/3            0/3
8 Dinheiro parado (deriva <= 5%, locais <= 25%)   0/3            0/3
9 Refeições pagas (>= 90%)                        0/3            0/3
Passa os itens 2 E 3 juntos (aceite do E2)        0/3            0/3
Reprovados (média dos 9 itens)                    8.0            8.0

2) Folha dos postos e o que falta entrar nos mercados (moedas por dia, média das sementes; janelas de 30 dias)
braço            janela   devida   paga   compras dos moradores (volta)   queda do caixa   entrada externa que faltaria
V3 sem F          1-30      720    674       975 ( 145% da paga)              +118           164
V3 sem F         31-60      720    349       518 ( 148% da paga)               +62           433
V3 sem F         61-90      720    227       254 ( 112% da paga)               +76           569
V3 sem F + L      1-30      720    694       987 ( 142% da paga)               -76             0
V3 sem F + L     31-60      720    526       525 ( 100% da paga)              +124           318
V3 sem F + L     61-90      720    447       537 ( 120% da paga)               +45           318
```

Dia 90, sementes 1 a 3 (moedas):

| | Mercados A / B / C | Moradores | Locais | Comerciantes |
|---|---|---|---|---|
| V3 sem F | 2 a 5 / 1.213 a 1.369 / 2 | 5.883 a 6.029 | 14.261 a 14.294 | 3 a 9 |
| V3 sem F + L | 5 a 13 / 5.872 a 6.506 / 1 | 12.175 a 12.826 | 2.800 a 2.832 | 1 a 8 |

**Leitura:** o excedente volta (os locais ficam perto do capital inicial) e o posto pago no 3º mês sobe de 227 para 447 por dia. Mas o dinheiro se junta no mercado de B e nos moradores: o de A termina quase vazio, o de C fica com 1 moeda e os comerciantes quebram do mesmo jeito. No choque o pão chega a 41% a 42% do alvo. **O que sobra nos produtores não é o único nó: falta o caminho de volta para A e C.**

## Medição complementar (E2c): V3 com a K1
Pergunta: com as regras de produção, a reserva (F) e o posto pago nas horas de trabalho (K1) juntos fazem as duas coisas? É a última medição desta série. 90 dias sem choque, sementes 1 a 3 (`saida/analise_e2c.txt`):

| | V3 | V3 sem F + K1 | V3 + K1 |
|---|---|---|---|
| Passa os itens 2 e 3 juntos | 0 de 3 | 0 de 3 | 0 de 3 |
| Salário de posto pago por dia, em moedas (= horas de trabalhador) (dias 1-30 / 31-60 / 61-90) | 624 / 367 / 293 de 720 | 330 / 311 / 242 de 330 | 330 / 278 / 242 de 330 |
| Menor caixa em 90 dias, mercados A / B / C | 521 / 783 / 492 | 1.577 / 3.144 / 0 | 1.655 / 3.144 / 508 |
| Dias com o mercado de C abaixo de 100 moedas | 0% | 43% | 0% |
| Moradores no dia 90 (moedas) | 5.694 a 5.855 | 300 a 345 | 275 a 321 |
| Produtores no dia 90 | 13.605 a 13.798 | 11.362 a 11.545 | 11.171 a 11.419 |
| Comerciantes no dia 90 | 3 a 6 | 4 a 166 | 1 a 41 |

**Leitura:** a reserva junto com a K1 impede que o mercado de C esvazie em tempo normal, e o 2º mês paga um pouco menos de posto (278 contra 311). O resto não muda: os comerciantes quebram, os produtores ficam com cerca de metade do dinheiro e os moradores terminam com cerca de 300 moedas somados (no jogo de hoje, cerca de 19 mil), com só 31% das refeições pagas (semente 1).

## Leitura sob a direção de 07/12
A direção não pede que toda produção rode o tempo todo nem que o dinheiro se espalhe por igual. O que ela não aceita é o colapso permanente que impeça o mundo de funcionar ou o jogador de progredir.

- **O aceite do E2 é mais estrito que isso.** Ele pede os itens 2 (600 moedas ou mais em cada mercado a partir do dia 10, sem tendência de queda) e 3 (95% das horas de posto pagas) juntos. Nenhum braço chega lá. Para esta frente, as perguntas úteis passam a ser: o mercado consegue pagar o jogador? o mundo se recupera de um choque? os comerciantes sobrevivem?
- **Caixa:** a reserva da F segura os três mercados (nenhum abaixo de 293 moedas em 90 dias sozinha; abaixo de 492 nunca, junto de A, B, G e H). A K1 sozinha não basta: o mercado de A fica abaixo de 100 moedas em 81% dos dias.
- **Postos:** as horas disponíveis (330 por dia, pela rotina) são as mesmas em todos os braços; muda só quanto o guarda e o estalajadeiro recebem.
- **Recuperação:** só aparece quando o dinheiro volta aos mercados e o produtor não quebra produzindo no prejuízo. Nenhuma das regras cria moeda.
- **O V3 + K1 foi o único que recuperou no choque e manteve os três mercados com dinheiro em tempo normal.** Não está pronto: os comerciantes quebram, o mercado de C fica quase vazio depois do choque e o dinheiro se acumula nos produtores.

## Recomendação
1. **Nada é integrado por este relatório.**
2. **Para a venda do jogador** (decisão de Arthur, seção 9 do plano): a reserva de 600 sozinha (F) manteve os três mercados com 293 moedas ou mais em 90 dias sem jogador. É a menor mudança medida para isso, não resolve a produção e é uma exceção à condição de 05/12 (P29).
3. **Para a economia base:** não integrar o V3 + K1 agora. Ele é o candidato a levar a contrato depois de resolver o mercado de C, os comerciantes, o dinheiro parado nos produtores e os moradores quase sem dinheiro, e de ser testado com o jogador (condição de 05/12). Os próximos experimentos devem atacar um desses de cada vez.
4. **Outra fonte de dinheiro** (tributo, dono do lucro, obras) continua sendo escolha de projeto. A medição L mostrou que devolver o excedente do produtor ao mercado, sozinho, não fecha o circuito.

## Limites
- Sem jogador: o efeito das compras e vendas do jogador sobre os mercados não foi medido.
- Bancada com regras experimentais que não existem no jogo, sobre o commit `1fbd1803`, anterior ao `main` atual (o E0 conferiu que o jogo de hoje se comporta igual nela, semente 1, 60 dias).
- 90 dias (60 no choque). O portão oficial de ausência de colapso é o soak de 1 ano (LW-110).
- Um único tipo de choque. A presença real do guarda e do estalajadeiro no posto não foi medida.
- Não foi isolado qual das regras A, B e G é indispensável, nem o porquê de a K1 ajudar o pão a se recuperar.
- A regra L é instrumento de diagnóstico: no jogo seria um imposto sobre o lucro (Fase 4).
