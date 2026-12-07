# Régua de 06/12: linha de base e controle do instrumento (resultado)

**Estado:** medição **só de leitura** sobre rodadas já preservadas de 05/12 (ramo `exp-comida-nao-integrar`; 60 dias; sementes 1 a 3). Nenhum Godot rodado e nenhum dado, regra, hash ou arquivo protegido alterado. A régua é **PROPOSTA**: Arthur valida o P29. Definição, limiares e leitura: `docs/economia/REGUA_ECONOMIA_SUSTENTAVEL_06-12.md`.

## Como reproduzir (nada é simulado; só lê CSV do git)
```bash
PASTA=$(mktemp -d)   # fora do repositório
for r in V0_p0_s1_k0 V0_p0_s1_k0_rep V0_p0_s2_k0 V0_p0_s3_k0 V3_p0_s1_k0 V3_p0_s2_k0 V3_p0_s3_k0; do
  git show origin/exp-comida-nao-integrar:docs/economia/experimentos/comida-05-12/saida/$r.csv > "$PASTA/$r.csv"
done
R=docs/economia/experimentos/regua-06-12/regua.py
python3 -I $R "$PASTA" V0_p0_s1_k0 V0_p0_s2_k0 V0_p0_s3_k0 V3_p0_s1_k0 V3_p0_s2_k0 V3_p0_s3_k0 V0_p0_s1_k0_rep
python3 -I $R --fluxos "$PASTA" V0_p0_s1_k0
python3 -I $R --fluxos "$PASTA" V3_p0_s1_k0
python3 -I $R --autoteste
```
V0 = o jogo de hoje; V3 = regras A, B, F, G e H (não aprovadas); `_rep` = repetição da semente 1, só para o determinismo.

## 1. Matriz de veredito (9 itens mensuráveis; o 10º, do jogador, precisa do jogador-robô)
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
  V0_p0_s1_k0: mercado A/B/C mínimo 1/0/0, fim 3/0/0, inclinação/dia +0/-12/+0; locais parados 14/14 (lote em 4% dos dias-local); circulação 14.9% -> 0.1%; fundição 0%; refeições pagas 0%; postos sem fundo 97%; comerciantes +307; locais 0% do dinheiro; deriva máx. 2.3%; moradores 19358
  V0_p0_s2_k0: mercado A/B/C mínimo 0/0/1, fim 0/0/1, inclinação/dia +0/-14/+0; locais parados 14/14 (lote em 4% dos dias-local); circulação 14.5% -> 0.1%; fundição 0%; refeições pagas 0%; postos sem fundo 97%; comerciantes +299; locais 0% do dinheiro; deriva máx. 2.5%; moradores 19373
  V0_p0_s3_k0: mercado A/B/C mínimo 0/0/0, fim 5/2/0, inclinação/dia +0/-7/+0; locais parados 14/14 (lote em 4% dos dias-local); circulação 14.0% -> 0.1%; fundição 0%; refeições pagas 0%; postos sem fundo 98%; comerciantes +327; locais 0% do dinheiro; deriva máx. 1.6%; moradores 19335
  V3_p0_s1_k0: mercado A/B/C mínimo 521/3133/492, fim 595/3133/492, inclinação/dia -0/-66/+0; locais parados 10/14 (lote em 32% dos dias-local); circulação 21.7% -> 6.1%; fundição 0%; refeições pagas 43%; postos sem fundo 47%; comerciantes -1508; locais 55% do dinheiro; deriva máx. 13.7%; moradores 5242
  V3_p0_s2_k0: mercado A/B/C mínimo 536/3204/569, fim 594/3204/569, inclinação/dia -0/-65/+0; locais parados 10/14 (lote em 32% dos dias-local); circulação 21.9% -> 6.2%; fundição 0%; refeições pagas 43%; postos sem fundo 46%; comerciantes -1561; locais 55% do dinheiro; deriva máx. 14.0%; moradores 5043
  V3_p0_s3_k0: mercado A/B/C mínimo 528/3277/600, fim 591/3277/601, inclinação/dia -0/-65/+0; locais parados 10/14 (lote em 32% dos dias-local); circulação 22.1% -> 6.2%; fundição 0%; refeições pagas 43%; postos sem fundo 46%; comerciantes -1530; locais 56% do dinheiro; deriva máx. 13.7%; moradores 4785

Determinismo V0 s1: original 191f0ad2e2c2 / repetição 191f0ad2e2c2 -> idêntico
```

## 2. Para onde foi o dinheiro (semente 1, dias 1 a 60)
Variação do saldo de cada classe = entradas − saídas, com **resíduo 0** nas duas versões. V0 (jogo de hoje):
```
Fluxos de moeda de V0_p0_s1_k0, dias 1 a 60 (origem>destino:motivo):
  market>merchant:trade            4177
  market>npc:salary               13495
  market>site:trade                5565
  merchant>market:trade            3870
  npc>market:trade                 5627
  site>market:trade                4743
  site>npc:salary                  3570

Identidade por classe (saldo no fim - saldo no início = entradas - saídas):
  npc       entradas   17065  saídas    5627  entradas-saídas  +11438  variação do saldo  +11438  resíduo +0
  site      entradas    5565  saídas    8313  entradas-saídas   -2748  variação do saldo   -2748  resíduo +0
  market    entradas   14240  saídas   23237  entradas-saídas   -8997  variação do saldo   -8997  resíduo +0
  merchant  entradas    4177  saídas    3870  entradas-saídas    +307  variação do saldo    +307  resíduo +0
```
V3 (regras A, B, F, G, H):
```
Fluxos de moeda de V3_p0_s1_k0, dias 1 a 60 (origem>destino:motivo):
  market>merchant:trade            5526
  market>npc:salary               29896
  market>site:trade               24418
  merchant>market:trade            7034
  npc>market:trade                43988
  site>market:trade                4038
  site>npc:salary                 11414

Identidade por classe (saldo no fim - saldo no início = entradas - saídas):
  npc       entradas   41310  saídas   43988  entradas-saídas   -2678  variação do saldo   -2678  resíduo +0
  site      entradas   24418  saídas   15452  entradas-saídas   +8966  variação do saldo   +8966  resíduo +0
  market    entradas   55060  saídas   59840  entradas-saídas   -4780  variação do saldo   -4780  resíduo +0
  merchant  entradas    5526  saídas    7034  entradas-saídas   -1508  variação do saldo   -1508  resíduo +0
```

## 3. Controle do instrumento (`--autoteste`)
Mundo **artificial** (não é solução nem calibragem; não vai para o jogo) que deve passar nos 9 itens, mais 12 defeitos plantados que devem reprovar cada um só o seu item:
```
Controle do instrumento (mundo ARTIFICIAL: não é solução, nem calibragem, nem vai para o jogo)
  medidas do controle positivo: mercado A/B/C mínimo 3000/3000/3000, fim 3000/3000/3000, inclinação/dia +0/+0/+0; locais parados 0/14 (lote em 71% dos dias-local); circulação 16.2% -> 16.2%; fundição 73%; refeições pagas 100%; postos sem fundo 3%; comerciantes +0; locais 13% do dinheiro; deriva máx. 0.0%; moradores 7920

Verificação                                         esperado              obtido                resultado
controle positivo: itens que leem ok                9 de 9                9 de 9                certo
controle positivo: resíduo dos fluxos por classe    0/0/0/0               0/0/0/0               certo
defeito 1a conservação quebrada num dia             reprova só o 1        reprova 1             certo
defeito 1b um morador morto                         reprova só o 1        reprova 1             certo
defeito 2a mercado B com 500 do dia 40 em diante    reprova só o 2        reprova 2             certo
defeito 2b mercado C perdendo 10 por dia no fim     reprova só o 2        reprova 2             certo
defeito 3 postos sem fundo em 28% das horas         reprova só o 3        reprova 3             certo
defeito 4 comerciantes perdem 300                   reprova só o 4        reprova 4             certo
defeito 5 um local 11 dias parado                   reprova só o 5        reprova 5             certo
defeito 6 fundição com lote em 33% dos dias         reprova só o 6        reprova 6             certo
defeito 7 circulação de 3,2% ao dia no fim          reprova só o 7        reprova 7             certo
defeito 8a locais com 28% do dinheiro               reprova só o 8        reprova 8             certo
defeito 8b classe derivando 7% em 30 dias           reprova só o 8        reprova 8             certo
defeito 9 refeições pagas em 80%                    reprova só o 9        reprova 9             certo

14 de 14 verificações certas
```
Com um limiar sabotado de propósito (piso dos mercados em 3.500), o autoteste acusa o erro e devolve falha (código 1): ele não é vazio.

## 4. O que se conclui e o que não
- O jogo de hoje reprova **6 dos 9** itens e as regras A, B, F, G e H reprovam **8 dos 9**, com o mesmo veredito nas 3 sementes. Só a integridade (conservação, 0 mortes) passa nas duas; em V0, o item 8 passa porque o mundo está parado, com 19,3 mil moedas nas mãos dos moradores.
- O dinheiro fica parado onde não há volta: com os moradores em V0 (a comida é grátis) e nos locais em V3 (8.966 moedas retidas). É a parte já medida do E1.
- A semente 1 de V0 repetida dá o mesmo hash de estado (191f0ad2e2c2): a bancada é determinística.
- O instrumento sabe ler "passou" e reprovar pelo motivo certo (14 de 14); isso **não** diz que o jogo tenha um caminho até lá.
- **Não diz:** nada sobre 90 dias nem sobre o `main` atual (60 dias, base do ramo da bancada atrás do `main`); o **E0** confere isso antes de qualquer outra rodada. Os limiares de 10% (circulação) e 25% (locais) ainda se calibram no E1.
