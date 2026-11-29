# SP7 (LW-101): o fluxo agregado equivale aos comerciantes? Medição de 1 ano

**Status:** registro de MEDIÇÃO (29/11/2026): ferramenta nova e este relatório; nenhum código de produção, dado, contrato ou valor de referência mudou. O SP7 está no contrato aprovado `docs/modules/economy.md` 9.16 (linhas sobre o SPIKE) e no roadmap (LW-101). **O limite aceitável é de Arthur: os limites abaixo são só uma PROPOSTA; este documento mede e diz se passou, não decide.**

## 1. Resumo (em linguagem simples)

- **Pela PROPOSTA de limite, o fluxo NÃO passou em nenhum dos quatro critérios** (preço, estoque, volume, p95 do preço), com 1 ano de jogo, semente 1 e 2 comerciantes.
- **Mas a comparação pode estar torta do lado dos comerciantes (cenário A).** MEDIDO: em 1 ano os dois comerciantes fizeram só 110 viagens (1 650 unidades), enquanto o fluxo moveu 11 964 unidades (364 lotes), quase toda a produção do ano (12 775). O pão se acumulou no mercado A (até 4 349 unidades, com alvo de 60) e os dois mercados ficaram sem dinheiro no cenário A (o mercado B abaixo de 100 moedas no dia 18 e o A no dia 72): ao fim do ano os dois comerciantes tinham 6 563 das 6 600 moedas do mundo e os dois mercados somavam 37.
- **Leitura (INFERÊNCIA a partir do CSV; não há experimento que isole a causa):** o que se infere, e não se testou, é que a falta de dinheiro nos mercados (sem `npc` não há quem gaste o lucro dos comerciantes) explica o volume baixo e o estoque acumulado de A, de modo que o resultado de 1 ano mediria em boa parte o fim do cenário A, e não só a diferença de mecanismo. Isso vale para o estoque e o volume, **não para o preço**: o erro de preço é MAIOR no começo (37% nos dias 1-10 e 31% nos dias 11-30, boa parte antes de o dinheiro acabar, dias 18 e 72) do que do dia 91 em diante (14% a 15%). Nos 10 primeiros dias o erro coincide com o motorista partir já na 1ª hora (preços de partida) enquanto o fluxo só enviou o primeiro lote à 00:00 do dia 2 (causa não isolada).
- **O plano B está na seção 6 (sensibilidades medidas) e na seção 7 (o que olhar antes de decidir).** A decisão entre mudar o contrato (mais de um lote por dia) ou manter um modo só (e dispensar a LW-102) é de Arthur.

## 2. O que foi medido

2 mercados (povoados A e B dos dados reais), 1 rota (a `route_a_b`, 143 minutos por trecho), 1 ano de jogo (365 dias), em DOIS cenários separados, com a mesma semente, o mesmo estoque de partida e a mesma produção:

- **A:** só comerciantes (caravanas), com a chave do fluxo DESLIGADA. Quem viaja é um motorista dentro da ferramenta (sem sorteio), que copia a escolha do jogo (o plano de maior lucro do mercado onde o comerciante está) e age a cada 10 minutos.
- **B:** só o fluxo agregado (`TradeFlow`), com a chave LIGADA pelo comando de desenvolvimento `request_set_flow_enabled`; nenhum comerciante.

A ferramenta compara, todo dia às 23:59, o estoque e o preço de cada bem em cada mercado, o dinheiro dos mercados, o que está em trânsito e o volume movido. Confere também todo dia a conservação de bens e de dinheiro (fechou nos dois cenários, 365 dias).

## 3. Escolhas da medição ([HIP]: não são regras do jogo)

1. **Sem NPCs:** só `world` + `economy`, no passo de 1 minuto, com os dados reais. Sem locais de produção, postos de serviço nem contratos (nada mais mexe em bens ou dinheiro), como o `FlowRig` dos testes. Sem `npc` não há fome, salário nem quem gaste dinheiro.
2. **Isolamento:** a `route_a_c` e a `route_b_c` ficam fechadas nos dois cenários; só a A-B está aberta; o mercado C fica parado e fora do CSV (o teste confere).
3. **Desvio inicial igual nos dois:** pão em A a 3 vezes o alvo e em B a 0,25 vez; lenha ao contrário. Só pão e lenha têm desvio e produção; os outros 8 bens ficam parados nos dois cenários (por isso as estatísticas têm dois escopos: `active` = pão e lenha, usado no veredito, e `all` = os 10 bens).
4. **Produção e consumo exógenos e idênticos**, uma vez por dia às 12:00 (comando de desenvolvimento `request_set_stock`): pão +20 em A e -20 em B; lenha +15 em B e -15 em A; o consumo é limitado ao estoque. A soma (35 por dia) fica abaixo do teto do fluxo (50). Na mesma hora a produção vem antes do motorista. Se o mercado estiver cheio a produção é recusada e a recusa é contada.
5. **Motorista (cenário A):** a cada 10 minutos, para cada comerciante sem caravana, no mercado onde está, parte com o plano de maior lucro (empate: o de menor destino). São 2 comerciantes (`--traders`), começam no mercado A, **não dormem** (a opção `--daytime` os limita a 06:00-18:00).
6. **Amostra diária às 23:59, antes do `close_day`.** O jogo começa às 23:00 do "dia 0" (uma hora de preparo, sem amostra) para o primeiro envio do fluxo (00:00) e a primeira partida do motorista ficarem a 1 hora um do outro.
7. **Volume:** B = os lotes de `peek_flow_lots` lidos à 01:00 (os que saíram à 00:00), e entregue = enviado menos o que sobra no lote às 23:59; A = o que o motorista pede na partida, e entregue = lote menos a sobra no inventário do comerciante (contado quando a viagem fecha, no primeiro passo do motorista depois da chegada; a viagem que ainda estivesse na estrada no fim da corrida não entraria no entregue, mas nas corridas de 30 e de 365 dias não havia nada em trânsito no último dia: `transit_a` e `transit_b` valem 0).
8. **Estatística (tudo em inteiros):** erro de estoque = diferença entre A e B sobre o alvo; erro de preço = diferença sobre o preço de A (no mínimo 1). Médias sobre todas as linhas (dia x mercado x bem); p95 = o valor abaixo do qual ficam 95% das linhas (posto do vizinho mais próximo); janelas de 30 dias no começo e no fim.
9. **Sensibilidades** trocam o valor só em memória (`--risk-bp`, `--cap`); o `flow_params.json` não mudou.

## 4. Números de 1 ano (`tools/measure_flow_equivalence --days 365 --seed 1`)

Tempo: cerca de 57 segundos para os dois cenários juntos (corrida única, com `nice`; só informativo, não é medida de desempenho). A corrida repetida dá exatamente o mesmo CSV (conferido).

| Medida (pão e lenha, 1 460 linhas) | Valor |
|---|---|
| Diferença média de estoque (A contra B) | 683,70 unidades |
| Erro médio de estoque sobre o alvo | 1 154,86% |
| p95 do erro de estoque | 6 780,00% |
| Erro de estoque: primeiros 30 dias / últimos 30 dias | 119,00% / 1 739,74% |
| Diferença média de preço | 3,46 moedas |
| **Erro médio de preço sobre o preço de A** | **17,65%** |
| **p95 do erro de preço** | **56,66%** |
| Erro de preço: primeiros 30 dias / últimos 30 dias | 33,18% / 15,88% |

Com os 10 bens (8 deles parados nos dois cenários, o que dilui): erro médio de preço 3,53% (p95 33,33%) e de estoque 230,97%.

| Volume e trânsito | A (comerciantes) | B (fluxo) | Razão B/A |
|---|---|---|---|
| Enviado (unidades) | 1 650 | 11 964 | 7,250 |
| Entregue (unidades) | 1 594 | 11 882 | 7,454 |
| Viagens x lotes | 110 viagens (0 partidas recusadas) | 364 lotes | |
| Dias de mercado sem dinheiro | 2 | 0 | |
| Menor saldo de um mercado | 0 | 3 000 | |
| Produção exógena recusada (mercado cheio) | 412 vezes | 38 vezes | |

Trajetória do erro (pão e lenha), por período: erro de estoque / erro de preço: dias 1-10: 121% / 37%; 11-30: 118% / 31%; 31-90: 371% / 24%; 91-180: 937% / 14%; 181-365: 1 683% / 15%. Conservação de bens e de dinheiro e `validate`: sem nenhum problema nos dois cenários.

## 5. Veredito contra a PROPOSTA de limite (a decisão é de Arthur)

| Critério proposto | Limite | Medido (pão e lenha) | Passou? |
|---|---|---|---|
| Preço relativo médio anual | até 5% | 17,65% | NÃO |
| Estoque (diferença sobre o alvo) | até 10% | 1 154,86% | NÃO |
| Volume B/A | entre 0,85 e 1,15 | 7,250 (enviado) e 7,454 (entregue) | NÃO |
| p95 diário do preço | até 15% | 56,66% | NÃO |

Só o preço médio dos 10 bens juntos (3,53%) ficaria dentro, e isso é diluição pelos 8 bens parados; não uso como veredito.

## 6. Plano B, passo 1: sensibilidade só por dado (feita)

O mesmo ano foi repetido trocando em memória o `risk_bp_per_point` (0, 12 e 25, que é o dado) e o `daily_cap_units` (25, 50, que é o dado, e 100); o `flow_params.json` não mudou (o teste confere o texto do arquivo antes e depois). Duas linhas extras previstas (6 comerciantes, o número do jogo real, e comerciantes só de dia) NÃO foram rodadas nesta entrega; os comandos estão na seção 10. Todas com a semente 1 e 365 dias. O cenário A não depende dos parâmetros do fluxo, por isso é o mesmo em todas as linhas. Erros em pão e lenha; volume B/A = enviado (entregue).

| Variação | Preço médio | p95 do preço | Estoque médio | Volume B/A enviado (entregue) | Viagens A x lotes B | Produção recusada em B |
|---|---|---|---|---|---|---|
| Dados (risco 25, teto 50) | 17,65% | 56,66% | 1 154,86% | 7,250 (7,454) | 110 x 364 | 38 |
| Risco 0 | 18,07% | 56,66% | 1 147,89% | 7,212 (7,440) | 110 x 364 | 39 |
| Risco 12 | 16,37% | 56,66% | 1 156,48% | 7,415 (7,671) | 110 x 364 | 25 |
| Teto 25 | 11,48% | 80,00% | 1 052,00% | 5,355 (5,134) | 110 x 364 | 223 |
| Teto 100 | 17,65% | 56,66% | 1 154,86% | 7,250 (7,454) | 110 x 364 | 38 |

**Leitura:** o cenário A é o mesmo em todas as linhas (1 650 unidades em 110 viagens; os comerciantes ficam com 6 563 moedas). **Risco:** com 0, 12 ou 25 o erro médio de preço fica entre 16,37% e 18,07% e o volume B/A entre 7,212 e 7,415: o corte de risco quase não mexe no resultado. **Teto diário:** com 25 o erro médio de preço cai para 11,48%, mas o p95 sobe para 80,00% e o mercado B recusou 223 produções por falta de espaço (o fluxo deixou de escoar o suficiente); com 100 o resultado é IDÊNTICO ao do dado (17,65% e 7,250): o lote é o menor entre o teto do fluxo e o `max_order_quantity` das regras de preço (`flow_rule.gd`, a conta do `q_max`), e este vale 50 (`data/economy/price_params.json`), então um teto acima de 50 não muda nada. **Conclusão do passo 1:** em nenhuma variação o volume chegou perto da faixa proposta (o menor B/A enviado foi 5,355, a faixa é 0,85 a 1,15) nem o estoque ficou perto de 10% do alvo (o menor erro médio foi 1 052,00%); nenhum dos quatro critérios passou em nenhuma linha. **Mexer só nos dados do fluxo NÃO resolve:** a diferença vem do cenário A, não de um parâmetro do fluxo.

## 7. Plano B, passos 2 e 3: o que esta medição permite dizer (sem decidir)

- **Passo 2 (contrato novo, mais de um lote por dia):** nesta montagem o fluxo com UM lote por dia já moveu 11 964 das 12 775 unidades produzidas no ano (94%); quem ficou para trás foi o cenário A. Logo a granularidade de um lote por dia **não foi o que reprovou** o fluxo aqui, e mudar o contrato não mudaria estes números. (Ela pode pesar com mais mercados e rotas; esta medição não cobre isso.)
- **Passo 3 (modo único e LW-102 dispensada):** **a decisão é de Arthur**. Esta medição sozinha não a sustenta nem a derruba: ela reprova o fluxo contra os limites propostos, mas o termo de comparação (comerciantes sem NPCs para gastar o dinheiro) parou de funcionar no meio do ano.
- **Recomendação (precisa de autorização, porque exige desenho novo):** repetir o SP7 com o dinheiro dos comerciantes voltando aos mercados (NPCs de verdade comprando comida, ou um gasto exógeno equivalente) e/ou comparar só uma janela curta depois de um período de aquecimento, antes de o dinheiro acabar. A ferramenta já aceita `--days`; cada ano simulado custa cerca de 1 minuto de máquina.


## 8. Diferenças conhecidas e aceitas (e como aparecem)

- **Dinheiro:** o fluxo não move dinheiro (mercados B sempre com 3 000); os comerciantes tiram dinheiro dos mercados. Aqui é a diferença que mais pesa (seção 1).
- **Risco:** o fluxo corta o envio pelo risco da rota (`risk_bp_per_point`); o comerciante não perde carga nesta montagem.
- **Granularidade:** o fluxo envia no máximo UM lote por dia (um bem, um sentido, até 50 unidades), à 00:00; o comerciante parte a qualquer hora de 10 em 10 minutos, e pode levar bens diferentes em viagens diferentes no mesmo dia. Pão (20) e lenha (15) pedem sentidos opostos, então o fluxo alterna.
- **Atraso arredondado à hora:** o lote chega na primeira hora cheia depois do tempo de viagem (143 min); a caravana chega no minuto.

## 9. Pontos em aberto e limites desta medição

- Sem `npc` o dinheiro dos comerciantes não volta aos mercados. Não existe comando público para mover dinheiro entre donos; um "sumidouro" (como se NPCs gastassem) exigiria usar compras reais (`request_trade` mais `request_consume`) e uma decisão sobre o desenho.
- Uma só semente (1) e uma só montagem; a medição não tem sorteio (o resultado se repete igual), mas o desvio inicial (3 vezes e 0,25 vez) é forte e pode ter peso.
- O primeiro dia: o plano do fluxo estava vazio depois do primeiro fechamento do dia, e o primeiro lote saiu só à 00:00 do dia 2 (provável: o lucro esperado não passou dos limiares; não foi investigado); o motorista partiu na primeira hora.
- A produção exógena é recusada quando o mercado enche (412 vezes em A, 38 em B): a "mesma produção" vale só enquanto o mercado tem espaço.
- Os comerciantes reais do jogo são 6 e dormem; aqui são 2 e não dormem (`--traders 6` e `--daytime` existem na ferramenta, mas NÃO foram rodados).
- **Cobertura do teste:** a revisão independente aplicou 19 alterações de propósito na ferramenta (uma por vez) para ver se o teste as pega; as que passaram foram fechadas com testes novos (minutos e quantidades escritos à mão, o dado real do fluxo intocado, a escolha do plano com empate, o fecho da viagem e as linhas do resumo). O detalhe fica no PR.

## 10. Como reproduzir

`tools/measure_flow_equivalence --days 365 --seed 1` (padrões: 365 dias, semente 1, 2 comerciantes). Opções (as duas últimas só trocam o fluxo em memória; para as extras não rodadas: `--traders 6` e `--daytime`): `--days`, `--seed`, `--traders`, `--daytime`, `--risk-bp`, `--cap`. Só `--headless`, nada é gravado em disco (CSV e linhas `#summary`, `#series` e `#limits` no stdout). Sai com 0 se todos os dias fecharam e 1 se não ou se o argumento for inválido. Teste: `tools/run_tests res://tests/unit/test_measure_flow_equivalence.gd`.
