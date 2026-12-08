# E0: o medidor oficial no `main` reproduz a rodada preservada de 05/12 (resultado)

**Veredito: reproduz exatamente.** O aceite da delegação (passo 2 da seção 12) era diferença de até 5%; o medido foi **0 moedas de diferença em todos os 61 dias** nas três classes comparáveis, livro-razão idêntico, 0 de 14 locais e 0 de 6 postos rodando no dia 60 e conservação em todos os dias. O portão do E1 está aberto. Nada do jogo mudou: foi só uma rodada do medidor que já existe e a leitura do CSV.

## O que foi feito
- Worktree `eco-base` de `origin/main` `54d77168`; `godot --headless --import` (6 s) e `tools/measure_economy --days 60 --seed 1` (2 min 31 s), com `GODOT_BIN`, stdin fechado (`< /dev/null`), `nice -n 10` e fila `lockf`. Godot 4.7.2 estável; nenhuma janela aberta.
- A saída crua está em `saida/main_s1_60d.csv` (inclui a linha de versão do Godot antes do cabeçalho; o `saida/.gdignore` evita que o Godot importe o CSV como tradução).
- Comparação com `V0_p0_s1_k0.csv` da bancada de 05/12 (ramo `exp-comida-nao-integrar`; V0 = nenhuma regra experimental = o jogo de hoje), feita por `comparar_e0.py`. O medidor oficial só imprime o CSV; a bancada tem contadores extras. Compara-se o que os dois têm: dinheiro por classe de dono (no oficial os 6 comerciantes estão dentro de `money_npc_alive`, então soma-se `coins/npc + coins/merchant` da bancada) e o livro-razão acumulado por motivo.

## Como reproduzir
```bash
# na raiz de um worktree de origin/main, depois de `godot --headless --import`
GODOT_BIN="/Applications/Godot 2.app/Contents/MacOS/Godot" tools/measure_economy --days 60 --seed 1 < /dev/null > main_s1_60d.csv
git show origin/exp-comida-nao-integrar:docs/economia/experimentos/comida-05-12/saida/V0_p0_s1_k0.csv > V0_p0_s1_k0.csv
python3 -I docs/economia/experimentos/e0-06-12/comparar_e0.py V0_p0_s1_k0.csv main_s1_60d.csv
```

## Resultado
```
Oficial: 61 linhas (dias 0 a 60); 85 colunas

Comparação dia a dia (todos os dias de 0 a 60): oficial no main contra a bancada de 05/12 (V0, semente 1)
  dinheiro dos locais (money_site x coins/site): iguais em 61 de 61 dias; maior diferença absoluta 0 moedas
  caixa dos mercados, soma (money_market x coins/market): iguais em 61 de 61 dias; maior diferença absoluta 0 moedas
  moradores + comerciantes (money_npc_alive x coins/npc + coins/merchant): iguais em 61 de 61 dias; maior diferença absoluta 0 moedas

dia | moradores+comerciantes: oficial / bancada | locais: oficial / bancada | mercados (soma): oficial / bancada | locais rodando | postos rodando
  0 |   9720 /   9720 |  2800 /  2800 |  9000 /  9000 | 14/14 |  6/6
 10 |  15252 /  15252 |   531 /   531 |  5737 /  5737 |  0/14 |  4/6
 20 |  18443 /  18443 |   286 /   286 |  2791 /  2791 |  0/14 |  4/6
 30 |  20972 /  20972 |   181 /   181 |   367 /   367 |  0/14 |  2/6
 40 |  21380 /  21380 |   137 /   137 |     3 /     3 |  0/14 |  0/6
 50 |  21420 /  21420 |    95 /    95 |     5 /     5 |  0/14 |  0/6
 60 |  21465 /  21465 |    52 /    52 |     3 /     3 |  0/14 |  0/6

Livro-razão acumulado até o dia 60 (oficial led_* x soma dos fluxos da bancada por motivo):
  trade: oficial 23982, bancada 23982, diferença +0
  salary: oficial 17065, bancada 17065, diferença +0

Conferências de aceite (diferença <= 5%):
  caixa dos mercados no dia 10 (soma) dentro do limite: True
  dinheiro dos moradores no dia 60 dentro do limite (comerciantes somados dos dois lados): True
  locais rodando no dia 60: 0 de 14 (esperado 0); postos rodando: 0 de 6
  conservação em todos os dias: money_ok=True, goods_ok=True, problems=0: True, total=['21520'], mortos no fim=0, vivos=138
  maior diferença absoluta em qualquer classe e dia: 0 moedas
```

## O que isso diz e o que não diz
- **Diz:** o `main` de hoje, 48 commits à frente da base da bancada, se comporta como a bancada de 05/12 no V0: a simulação de 60 dias da semente 1 é idêntica nas grandezas comparadas. Logo o V0 da bancada vale pelo `main`, e o E1 pode medir fluxos por par de donos nela (o medidor oficial só tem o livro-razão por motivo).
- **Diz:** o diagnóstico da delegação (seção 2) vale no `main` de hoje: já no dia 10 nenhum dos 14 locais roda; os postos vão parando (4 de 6 rodando nos dias 10 e 20, 2 no dia 30, nenhum a partir do dia 40); o caixa dos 3 mercados soma 3 moedas no dia 60; 21.465 das 21.520 moedas estão com moradores e comerciantes (19.358 + 2.107).
- **Não diz:** o caixa de cada mercado (a delegação cita o de A em 1 por volta do dia 10): o medidor oficial só tem a soma, que bate exatamente; o caixa por povoado é uma das 3 colunas novas propostas. Também não cobre as sementes 2 e 3 no `main` nem 90 dias: esses dados vêm do E1, que roda na bancada validada aqui.
