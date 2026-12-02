# Liquidez dos mercados: por que o saldo cai a quase zero em cerca de 10 dias (diagnóstico de 01/12/2026)

> **Documento de operação (não protegido), pedido por Arthur em 01/12/2026:** "investigar a causa com evidências, utilizando os testes, medições e mecanismos econômicos existentes (salários, produção, transferências, comerciantes, consumo, circulação monetária e concentrações de dinheiro); não criar dinheiro artificial, não eliminar a escassez e não alterar preços indiscriminadamente; **antes de modificar o equilíbrio, apresentar a causa comprovada, a menor correção possível e uma comparação antes/depois**." **Nada do jogo foi alterado**: a correção candidata (K1) só foi medida numa cópia, e ela muda o equilíbrio aprovado e os hashes de referência, então é **decisão de Arthur (P16 em [PENDENCIAS.md](../operacao/PENDENCIAS.md))**. Medido com `tools/measure_economy --days 30` e um script próprio, no jogo real, semente padrão, sem o jogador. **Scripts e saídas arquivados** em [experimentos/liquidez-01-12/](experimentos/liquidez-01-12/LEIA-ME.md) (como refazer).

Jogo real, semente padrão, 30 dias, sem jogador, só `--headless`. Uso o `tools/measure_economy` e um script de medição (arquivado em `experimentos/liquidez-01-12/`; ele só liga o histórico do livro-razão, sem alterar nada do jogo). Em todas as rodadas a conservação, os bens e a validação fecham nos 31 dias (21.520 moedas criadas no início, 0 destruídas). Os números batem com a validação do C5 (A 599 no dia 7 e 1 no 10; B 364 no 30; C 4.008 no 2 e 0 no 30).
## 1) Causa provada
**A folha dos 6 postos de serviço (30 guardas e estalajadeiros x 1 moeda x 24 h = 720 por dia: A 336, B 192, C 192) sai do caixa dos mercados e quase nada volta: os locais de produção já param no dia 1 (10 a 12 de 14 ficam com o estoque cheio e o mercado não compra mais deles; só 0 a 2 de 14 rodam depois do dia ~10) e, depois do dia ~10, os NPC comem do FoodStub (a comida grátis provisória do povoado) em vez de comprar.** É ESTRUTURAL: a saída é constante enquanto houver caixa (13.002 pagas em 30 dias, 57% de tudo o que sai dos mercados); a entrada é transitória (estoque inicial, compras dos NPC e dos comerciantes nos dias 1 a 14) e cai a ~0.
| mercado | dia 10: entra / sai | dia 30: entra / sai | dias 1-10: entra / sai | dias 11-30: entra / sai | saldo dia 10 / 30 |
|---|---|---|---|---|---|
| A | 10 / 9 (folha 6) | 0 / 0 | 618 / 3.617 (folha 2.820) | 72 / 70 | 1 / 3 |
| B | 145 (locais) / 204 (folha 192, locais 12) | 0 / 192 (folha) | 6.504 / 5.463 (folha 1.920) | 438 / 4.115 (folha 3.840 = 93%) | 4.041 / 364 |
| C | 259 (NPC dos postos 191, comerciantes 44, locais 24) / 192 (folha) | 0 / 0 | 5.521 / 6.826 (folha 1.920) | 954 / 2.649 (folha 2.432 = 92%) | 1.695 / 0 |
O resto do que sai: compra da produção dos locais (5.561) e de comerciantes (4.177). O caixa de A zera no dia 9, o de C no 23 e o de B perto do 32.
## 2) Onde está o dinheiro (nada some, só muda de mãos)
Dia 10: mercados 27%, 30 NPC de posto 27%, outros 102 NPC 34%, 6 comerciantes 10%, locais 2%. Dia 30: **30 NPC de posto 11.427 (53%, média 381, máximo individual 780; não há um acumulador isolado)**, outros NPC 7.438 (35%), comerciantes 2.107, locais 181, mercados 367 (2%). Guarda e estalajadeiro ganham 24 por dia e gastam quase nada.
## 3) Por que não volta (e o que os documentos antigos dizem hoje)
Só dois laços devolvem dinheiro e os dois pararam: (a) NPC comprando comida: A nunca recebeu compra de NPC em 30 dias, B só nos dias 5-8 (1.188), C quase tudo nos dias 1-14 (4.439). Pelo código, `buy` só vale com fome URGENTE (65) e o `eat` do FoodStub abre em 40; o estoque do stub fica em 355-370 (A, B; os lavradores repõem 5 por trabalho) e C tem 6.000 (inferência, não isolei o gatilho); (b) locais pagando salário, insumo e manutenção: param no dia 1 porque o teto de compra do mercado é 2x o alvo (10 a 12 de 14 `OUTPUT_FULL`). Confronto: "folha maior que a receita" CONFIRMA; "dinheiro preso nos mercados" e "sem postos" NÃO valem mais (os postos existem e são o ralo; o dinheiro está nos NPC). Os números de 23/11 (caixa 8.145 para 367; folha 13.002; postos 2.137 para 11.427) batem EXATOS com os de hoje: comerciantes, caravanas, fluxos e postadores não mudaram o equilíbrio base.
## 4) Correção: menor primeiro, antes e depois (30 dias, mesma semente)
- **K0, só dados: não achei uma que sirva.** `wage_per_hour` já é o menor salário que ainda paga (o carregador aceita 0, que cortaria toda a renda dos postos); cortar `workers_wanted` demite NPC; mais saldo inicial é dinheiro novo (proibido). Teste de causa, NÃO proposta: `food_stub.json` sem colheita (`work_yield` 5 para 0): as compras em A sobem de 690 para 6.619, mas morrem 36 NPC no dia 10 e 108 de 138 no 30 (laço da comida ainda não aguenta: é a LW-094). Rejeitada.
- **K1, regra (1 função, `ServicePostBook.hour_step`, MAIS a origem das horas: hoje ela não recebe a hora e a economia não lê a rotina, que é do `npc`; seriam colunas novas em `service_posts.json` com carregador e teste, ou a leitura da rotina: pede código e dado): pagar só as horas de `work` da rotina** (guarda 7-13 e 15-20, estalajadeiro 9-14 e 15-21 = 11 h; 720 para 330 por dia). É o C4 de 23/11. Medi emulando (salário do posto zerado em memória fora do `work`), sem editar arquivo.
| | ANTES (base) | DEPOIS (K1) |
|---|---|---|
| saldo A dia 5 / 10 / 20 / 30 | 1.259 / 1 / 4 / 3 | 2.029 / 1.283 / 2 / 4 |
| saldo B | 2.643 / 4.041 / 2.275 / 364 | 3.091 / 4.592 / 3.792 / 3.036 |
| saldo C | 3.066 / 1.695 / 512 / 0 | 3.234 / 2.451 / 2.549 / 2.166 |
| folha paga; postos rodando no dia 30; dinheiro dos 30 NPC de posto | 13.002; 2 de 6; 11.427 | 8.316; 6 de 6; 6.696 |
| mortos; dinheiro total; conferência | 0; 21.520; OK | 0; 21.520; OK |
| preço de tabela dia 30 (min-max) | pão 9-13, grão 2, metal 12-16, madeira 2 | pão 12-17, grão 2-10, metal 12-16, madeira 2 |
| estoque metal A/B/C e madeira A/B/C (dias 10 e 30) | 10/10/40 e 120/80/506 | idêntico |
Resultado: B e C passam dos 30 dias; **A ainda zera por volta do dia 20** (14 postos num caixa de 3.000, sem compra de NPC). K1 não resolve A sozinha.
## 5) Riscos e hashes
K1 muda o equilíbrio aprovado (renda dos 30 NPC de 24 para 11 por dia; texto "a cada hora" e DEC-152): é DECISÃO de Arthur. Muda todos os hashes de partida longa (real_game, run_npc_life_30d, soak) a partir da hora 6 do dia 0: exige regravação autorizada (DEC-175); nenhum teste foi rodado. Qualquer troca em `data/` do jogo novo muda o hash do jogo novo. Os preços de tabela reagiram dentro do normal (grão de 2 para 2-10 e pão de 9-13 para 12-17: reação do mercado, não preço mexido); sem mortos.
## 6) Contrato 5 (1 dia simulado = 30 min reais na velocidade 1; **[HIP]** 3 vendas por hora real = 6 por dia: é um ritmo de teste, sem fonte; supõe que o pagamento inteiro sai do mercado, e comprar o metal no mesmo mercado devolve parte dele; a esse ritmo B e C duram 3,8 dias, cerca de 1,9 hora real)
Vendas de 30 / 100 / 175 moedas (recompra 50%) que o caixa paga até zerar: A dia 0: 100/30/17, dia 5: 41/12/7, dia 10: 0; B: 100/30/17, 88/26/15, 134/40/23; C: 100/30/17, 102/30/17, 56/16/9. A 6 vendas de 100 por dia o caixa mais a folha acabam em 3,2 dias (A) e 3,8 (B, C); de 175: 2,2 e 2,4; de 30: 5,8 e 8,1; com K1: 4,0 e 4,4 (de 100). Recompra de 60% (pagamentos 36/120/210): ~17% menos vendas por caixa (A dia 0: 25 em vez de 30 de 100) e ~12% menos dias: **sem o jogador, o que zera os caixas é a folha; vendendo no ritmo acima, a venda pesa mais que a folha** (6 vendas de 100 = 600 por dia, contra a folha de 336 em A e 192 em B e C), e 60% custa cerca de 12% da vida do caixa (A de 3,2 para 2,8 dias; B e C de 3,8 para 3,3). Se o jogador compra o metal no MESMO mercado onde vende, o mercado perde só a margem do jogador (de -25 a +59 por peça com 60%, relatório do C5), não o pagamento inteiro.
## 7) Não medi
Jogador vendendo e comprando de fato (a venda não existe); outras sementes; K1 por "serviço executado" (emulei pela agenda da rotina); hashes e testes afetados; o gatilho exato do fim das compras de NPC em B e C; K1 mais igualar as vagas de A (14 para 8); obras do povoado e tributos da Fase 4.

**Recomendação: PERGUNTAR a Arthur (aprovar K1, que dobra a vida do caixa mas deixa A zerar no dia ~20, ou deixar como está até os tributos da Fase 4) e, em qualquer caso, a venda do contrato 5 não deve contar com o caixa de A depois do dia ~9.**

## 8) Recomendação do Maestro (o que fazer com isto)
**Deixar como está por ora (opção A do P16) e tratar a correção estrutural junto com a LW-094/095 (a sustentabilidade da comida) e os tributos da Fase 4.** Motivos: (1) o primeiro ciclo jogável dura poucas horas reais (um dia simulado = 30 minutos reais a 1x): o caixa de A dura cerca de 4,5 horas reais (zera no dia ~9), o de C cerca de 11 (dia ~23) e o de B cerca de 16 (dia ~32); a venda pode usar B ou C; (2) o K1 sozinho **não resolve** o povoado A (zera por volta do dia 20) e muda o equilíbrio aprovado (a renda dos 30 NPC dos postos cai de 24 para 11 por dia) e **todos** os hashes de partida longa (regravação com autorização específica, DEC-175); (3) a venda do contrato 5 já recusa com "o mercado não tem dinheiro" (`ECON_MARKET_NO_FUNDS`, decisão C5-5) e **não deve contar com o caixa de A depois do dia ~9** (o jogador pode vender em B ou C); (4) o dinheiro não some, só se concentra nos 30 NPC dos postos (53% no dia 30): o problema é de **circulação**, e criar dinheiro para compensar seria o erro (DEC-156).

## 9) Medição do soak da venda (C5-T6; 01/12/2026)
**Como foi medido:** `tools/run_tests res://tests/integration/test_sale_soak.gd` (jogo real do app, 138 NPCs, semente padrão, só `--headless`; os números saem com `gut.p`). O jogador cumpre 3 dias simulados, 3 ciclos por dia (comprar 3 de metal, fabricar a espada, vendê-la ao mercado A), um patamar por dia; os níveis 25 e 60 são dados de teste. A rodada de CONTROLE faz tudo igual mas NÃO vende. Duas rodadas iguais deram o mesmo `state_hash` e o mesmo estado serializado. **Sem proposta nova.**

| Patamar (dia; qualidade) | A peça vale / o mercado paga | Metal dos 3 ciclos (sempre em A) | Líquido por ciclo | Soma |
|---|---|---|---|---|
| Aprendiz (dia 0; 30, Comum) | 60 / 30 | 56, 86, 63 | -26, -56, -33 | **-115** |
| Profissional (dia 1; 55, Bem-feita) | 120 / 60 | 71, 102, 29 | -11, -42, +31 | **-22** |
| Mestre (dia 2; 85, Excelente) | 150 / 75 | 60, 92, 79 | +15, -17, -4 | **-6** |

**A tabela da 18.12: CONFIRMA** (nenhum número corrigido). O metal no dia 0, antes de qualquer compra (3, 4 e 8 unidades): **A 56, 80 e 235; B 56, 80 e 235; C 52, 70 e 151**; as 9 combinações pagam 30, 60 e 75 (espada), 35, 70 e 87 (leve) e 70, 140 e 175 (pesada). Logo, os resultados da tabela (-26 | -22, +4 | +8, +19 | +23 e as armaduras) valem **na primeira compra do dia 0 com o estoque de A cheio**; na corrida seguida a 2ª compra de cada dia custa bem mais (86, 102 e 92) e a 3ª varia com o estoque (63, 29 e 79), e o 1º ciclo do dia 1 (+4 pela tabela) saiu **-11**, porque o estoque de A estava em 6 e o metal custou 71.

| Começo do... | Saldo de A | Saldo de B | Saldo de C | Estoque de metal A/B/C | Dinheiro do jogador |
|---|---|---|---|---|---|
| dia 0 | 3000 | 3000 | 3000 | 10/10/30 | 100 |
| dia 1 | 2406 | 2436 | 3379 | 6/10/45 | 30 |
| dia 2 | 1880 | 2324 | 4144 | 10/6/36 | 91 |
| fim do dia 2 | 1466 | 2316 | 4194 | 5/6/32 | 85 |

- **Recusas em 3 dias:** `ECON_MARKET_NO_FUNDS` **0**, `ECON_INSUFFICIENT_STOCK` **0**, nenhuma outra. O menor saldo de A foi 1466; o jogador sempre achou metal em A.
- **Capital de teste:** o jogador precisou de **128 moedas** além das 100 iniciais (45 no dia 0 e 83 no dia 1; 0 no dia 2) para comprar o metal dos 9 ciclos; é dinheiro criado pelo `Ledger` de teste (motivo `game_start`), somado e igual nas duas rodadas.
- **Efeito de C5-5 (o jogador esvazia o mercado):** no controle (sem vender) o saldo de A termina em **1961**; com as 9 vendas, em **1466**: a diferença é **495, exatamente a soma paga** (3 x 30 + 3 x 60 + 3 x 75). A queda de A foi de cerca de 346 por dia sem as vendas e de cerca de 511 com elas (extrapolação linear, NÃO medida: A zeraria no dia ~6 em vez de ~9). B e C ficaram iguais nas duas rodadas.
- **Efeito nos NPCs (só métrica):** com e sem a venda, **138 vivos e 0 mortos** e o mesmo dinheiro somado dos NPCs (**12453**) nas duas rodadas; em 3 dias a venda do jogador não mexeu em nenhum NPC.
- **P13b por conta à mão (NÃO medida, NÃO decidida):** sobre os mesmos custos medidos, uma recompra de 6000 pagaria 36, 72 e 90 e o resultado dos 9 ciclos seria -97, +14 e +39 (total **-44**, contra **-143** a 5000).
- **Não medi:** mais de 3 dias, outras sementes, vendas em B e C, o custo de chegar ao nível 25 e ao 60 pela fabricação (228 espadas e 1.656 armaduras, 18.11), o jogador pagando instrutores e a tela.
