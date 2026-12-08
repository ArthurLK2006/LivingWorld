# E1: onde o dinheiro fica preso (resultado, 90 dias, sementes 1 a 3)

**Resposta curta [MEDIDO].** Nos dois mundos o dinheiro **para numa classe que não o devolve**, e a régua reprova do mesmo jeito aos 90 dias: o jogo de hoje (V0) reprova **6 dos 9** itens e as regras A, B, F, G e H (V3), **8 dos 9**, nas 3 sementes. A identidade de fluxos fecha com **resíduo 0** nas 6 rodadas e nas 3 janelas de 30 dias (aceite: ±2). Nenhuma regra mudou; nada do jogo foi tocado.
- **V0: acumulam os moradores.** De 9.720 (moradores 7.920 + comerciantes 1.800) a 21.486 moedas de 21.520 (99,8%). **95% disso acontece nos dias 1 a 30** (+10.945 de +11.459). O fluxo líquido que alimenta: mercados → moradores 7.889 (folha dos postos, paga pela conta do mercado, menos a comida que eles compram de volta) e locais → moradores 3.570 (salários). **Sem volta:** quase toda refeição é grátis, então a folha que entra nos moradores não retorna aos mercados; sem dinheiro nos mercados e nos locais (no dia 30: 367 e 181), a circulação cai de 6,3% ao dia (dias 1 a 30) a 0,1% e a 0,0% e o mundo para.
- **V3: acumulam os locais.** De 2.800 a **13.798 moedas (64,1% do dinheiro)** no dia 90; passam de 25% **no dia 4** (nas 3 sementes) e, na semente 1, de 50% entre os dias 45 e 60; e **seguem subindo** (+6.009, +2.957 e +2.032 por janela de 30 dias). O fluxo líquido que alimenta: mercados → locais 25.962 (pagamento dos bens), contra locais → moradores 14.964 (salários). **Sem volta:** nada tira lucro dos locais (sem imposto, sem dono que retire, sem consumo de não comida), então a diferença de 10.998 fica na conta deles **[CONTA: identidade]**.
- **V3: os comerciantes quebram.** O caixa dos 6 cai de 1.800 a 6 moedas (comerciantes → mercados, líquido 1.794) e o dos mercados cai a 1.861 no total (A fica abaixo de 600 a partir do dia 24 a 27; C a partir do dia 20 a 21 em 2 das 3 sementes; B nunca) **[MEDIDO]**.
- **Entre sementes** a diferença é pequena: V0 moradores 19.348 a 19.379; V3 locais 13.605 a 13.798 e comerciantes 3 a 6.

## Como foi feito (e por que na bancada)
- 6 rodadas de 90 dias (V0 e V3 × sementes 1 a 3, sem jogador, sem choque) no ramo `exp-comida-nao-integrar` (worktree `eco-bancada`, destacado em `1fbd1803`), com `rodar_matriz.sh` (`DAYS=90 VARIANTS="V0 V3" PLAYERS=0 SEEDS="1 2 3" SHOCKS=0 REPETIR=0`), só `--headless`, stdin fechado, `nice -n 10` e `lockf`: 235 a 263 s cada, sem erro no log.
- **Rodam na bancada, e não no `main`, porque só ela tem os contadores de fluxo por PAR de donos** (`flow_coins`); o medidor oficial só tem o livro-razão por motivo. O **E0** (`../e0-06-12/RESULTADO.md`) provou que o V0 da bancada reproduz o `main` sem nenhuma moeda de diferença em 60 dias. (A frase "V0 no `main`" do plano do E1 em `REGUA_ECONOMIA_SUSTENTAVEL_06-12.md` fica substituída por este parágrafo.)
- Os 90 dias fecham o limite da linha de base: **a matriz da régua aos 90 dias dá o mesmo veredito dos 60 dias** (mesmos itens aprovados e reprovados).
- Os CSV brutos (1,5 MB no total) não entram no repositório: são determinísticos e se refazem com o comando acima; os hashes de estado estão em `saida/matriz_bancada.txt`. Entram as saídas dos scripts em `saida/`.

## Matriz da régua aos 90 dias (`regua.py`)
```
Item da régua                                     V0 s1     V0 s2     V0 s3     V3 s1     V3 s2     V3 s3
1 Integridade (conservação, 0 mortes)             ok        ok        ok        ok        ok        ok
2 Mercados (>= 600 do dia 10, inclinação >= 0)    FALHA     FALHA     FALHA     FALHA     FALHA     FALHA
3 Postos pagos (>= 95% das horas)                 FALHA     FALHA     FALHA     FALHA     FALHA     FALHA
4 Comerciantes (caixa não cai)                    ok        ok        ok        FALHA     FALHA     FALHA
5 Locais (nenhum parado > 7 dias)                 FALHA     FALHA     FALHA     FALHA     FALHA     FALHA
6 Fundição (lote em >= 50% dos dias)              FALHA     FALHA     FALHA     FALHA     FALHA     FALHA
7 Circulação (>= 10%/dia, últimos 30 dias)        FALHA     FALHA     FALHA     FALHA     FALHA     FALHA
8 Dinheiro parado (deriva <= 5%, locais <= 25%)   ok        ok        ok        FALHA     FALHA     FALHA
9 Refeições pagas (>= 90%)                        FALHA     FALHA     FALHA     FALHA     FALHA     FALHA
Reprovados                                        6         6         6         8         8         8

Medidas por rodada:
  V0_p0_s1_k0: mercado A/B/C mínimo 1/0/0, fim 3/0/0, inclinação/dia +0/+0/+0; locais parados 14/14 (lote em 3% dos dias-local); circulação 14.9% -> 0.0%; fundição 0%; refeições pagas 0%; postos sem fundo 100%; comerciantes +307; locais 0% do dinheiro; deriva máx. 0.1%; moradores 19379
  V0_p0_s2_k0: mercado A/B/C mínimo 0/0/1, fim 0/0/1, inclinação/dia +0/+0/+0; locais parados 14/14 (lote em 2% dos dias-local); circulação 14.5% -> 0.0%; fundição 0%; refeições pagas 0%; postos sem fundo 100%; comerciantes +299; locais 0% do dinheiro; deriva máx. 0.0%; moradores 19373
  V0_p0_s3_k0: mercado A/B/C mínimo 0/0/0, fim 5/1/0, inclinação/dia +0/-0/+0; locais parados 14/14 (lote em 3% dos dias-local); circulação 14.0% -> 0.0%; fundição 0%; refeições pagas 0%; postos sem fundo 100%; comerciantes +327; locais 0% do dinheiro; deriva máx. 0.1%; moradores 19348
  V3_p0_s1_k0: mercado A/B/C mínimo 521/783/492, fim 586/783/492, inclinação/dia -0/-78/+0; locais parados 10/14 (lote em 31% dos dias-local); circulação 21.7% -> 4.8%; fundição 0%; refeições pagas 34%; postos sem fundo 52%; comerciantes -1794; locais 64% do dinheiro; deriva máx. 11.0%; moradores 5855
  V3_p0_s2_k0: mercado A/B/C mínimo 529/877/569, fim 601/877/569, inclinação/dia +0/-78/+0; locais parados 10/14 (lote em 30% dos dias-local); circulação 21.9% -> 4.7%; fundição 0%; refeições pagas 34%; postos sem fundo 52%; comerciantes -1796; locais 64% do dinheiro; deriva máx. 10.8%; moradores 5694
  V3_p0_s3_k0: mercado A/B/C mínimo 526/943/600, fim 601/943/601, inclinação/dia +0/-78/+0; locais parados 11/14 (lote em 30% dos dias-local); circulação 22.1% -> 4.0%; fundição 0%; refeições pagas 30%; postos sem fundo 56%; comerciantes -1797; locais 63% do dinheiro; deriva máx. 10.8%; moradores 5767
```

## Fluxos por janela de 30 dias (`fluxos_janelas.py`): resumo entre as rodadas
```
== Resumo entre as rodadas ==
rodada        |  saldo no último dia (moradores/locais/mercados/comerciantes)  | locais% | circulação %/dia por janela (1-30 / 31-60 / 61-90) | maior |resíduo|
V0 s1         |  19379/    31/     3/  2107 |    0.1% |   6.3 /   0.1 /   0.0 | 0
V0 s2         |  19373/    47/     1/  2099 |    0.2% |   6.0 /   0.1 /   0.0 | 0
V0 s3         |  19348/    39/     6/  2127 |    0.2% |   6.5 /   0.1 /   0.0 | 0
V3 s1         |   5855/ 13798/  1861/     6 |   64.1% |  13.4 /   6.1 /   4.8 | 0
V3 s2         |   5694/ 13775/  2047/     4 |   64.0% |  13.5 /   6.2 /   4.7 | 0
V3 s3         |   5767/ 13605/  2145/     3 |   63.2% |  13.5 /   6.2 /   4.0 | 0
```

## Semente 1 em detalhe: V0 (jogo de hoje)
```
== V0 s1 (90 dias) ==
Saldo por classe no fim do dia (moedas) e circulação média dos 10 dias até a amostra (% do dinheiro total por dia):
  dia      moradores        locais      mercados  comerciantes  locais%  circulação%
    0           7920          2800          9000          1800    13.0           -
   10          13168           531          5737          2084     2.5        14.9
   20          16369           286          2791          2074     1.3         2.6
   30          18865           181           367          2107     0.8         1.3
   45          19313            95             5          2107     0.4         0.0
   60          19358            52             3          2107     0.2         0.0
   75          19371            37             5          2107     0.2         0.0
   90          19379            31             3          2107     0.1         0.0
Por janela: circulação média; variação do saldo de moradores/locais/mercados/comerciantes; resíduo da identidade (aceite <= 2):
  dias  1-30: circulação   6.3%/dia; variação +10945/-2619/-8633/+307; resíduo +0/+0/+0/+0
  dias 31-60: circulação   0.1%/dia; variação +493/-129/-364/+0; resíduo +0/+0/+0/+0
  dias 61-90: circulação   0.0%/dia; variação +21/-21/+0/+0; resíduo +0/+0/+0/+0
Fluxo líquido entre classes (X -> Y = o que vai de X a Y menos o que volta), maiores primeiro:
  mercados -> moradores 7889; locais -> moradores 3570; mercados -> locais 801; mercados -> comerciantes 307
Marcos: caixa abaixo de 600 pela 1ª vez (a partir do dia 10): A dia 10, B dia 29, C dia 20; locais acima de 25% do dinheiro: nunca.
```

## Semente 1 em detalhe: V3 (regras A, B, F, G, H)
```
== V3 s1 (90 dias) ==
Saldo por classe no fim do dia (moedas) e circulação média dos 10 dias até a amostra (% do dinheiro total por dia):
  dia      moradores        locais      mercados  comerciantes  locais%  circulação%
    0           7920          2800          9000          1800    13.0           -
   10           3152          6561         10334          1473    30.5        21.7
   20           4551          7841          7812          1316    36.4        11.6
   30           5399          8809          6214          1098    40.9         7.0
   45           5274         10355          5227           664    48.1         6.3
   60           5242         11766          4220           292    54.7         5.9
   75           5287         13068          3093            72    60.7         5.6
   90           5855         13798          1861             6    64.1         3.3
Por janela: circulação média; variação do saldo de moradores/locais/mercados/comerciantes; resíduo da identidade (aceite <= 2):
  dias  1-30: circulação  13.4%/dia; variação -2521/+6009/-2786/-702; resíduo +0/+0/+0/+0
  dias 31-60: circulação   6.1%/dia; variação -157/+2957/-1994/-806; resíduo +0/+0/+0/+0
  dias 61-90: circulação   4.8%/dia; variação +613/+2032/-2359/-286; resíduo +0/+0/+0/+0
Fluxo líquido entre classes (X -> Y = o que vai de X a Y menos o que volta), maiores primeiro:
  mercados -> locais 25962; moradores -> mercados 17029; locais -> moradores 14964; comerciantes -> mercados 1794
Marcos: caixa abaixo de 600 pela 1ª vez (a partir do dia 10): A dia 27, B nunca, C dia 21; locais acima de 25% do dinheiro: dia 4.
```
As sementes 2 e 3, e os marcos de cada uma, estão em `saida/fluxos_janelas.txt`.

## O que isso diz para os limiares e para o E2
- **Circulação (item 7, proposta ≥ 10% ao dia nos últimos 30 dias):** os dois mundos passam dos 10% só enquanto ainda operam (V0 14,9% e V3 21,7% nos dias 1 a 10) e nenhum sustenta além do dia 30 (V3 6,1% e 4,8%; V0 0,1% e 0,0%). O 10% fica **entre o nível inicial e o nível em que V3 se estabiliza**; **nenhum mundo permite calibrá-lo melhor**: fica como proposta até o primeiro mundo que passe (E2).
- **Dinheiro nos locais (item 8, proposta ≤ 25%):** a partida tem 13,0%; V0 vai a 0,1% e V3 passa de 25% no dia 4 e chega a 64%. O 25% (quase o dobro do inicial) separa os dois mundos e **também fica como proposta**.
- **Para o E2 (folha dos postos × caixa dos mercados):** o V0 mostra que a folha dos postos é o fluxo grande que sai dos mercados e não volta (13,5 mil em 60 dias, contra 5,6 mil de comida comprada); o V3 mostra que consertar só o caixa dos mercados (regra F) **desloca** o problema para os locais e para os comerciantes. Qualquer braço do E2 só vale se cumprir juntos os itens 2, 3, 4 e 8.
- **Decisão de projeto que isto aponta (de Arthur, não desta frente):** a moeda precisa de um **destino de consumo** fora da comida (consumo dos moradores de bens não comestíveis, o J) e/ou de uma **saída do lucro dos locais** (tributo, dono que gasta, reinvestimento). Sem isso, os dois mundos acumulam em alguma classe. Não é proposta de implementação: só o que a medição mostra.
- **Não diz:** nada sobre o V0 do `main` além do dia 60 e da semente 1 (o E0 cobre só isso); nada sobre jogador, choques ou o fim do `FoodStub`.
