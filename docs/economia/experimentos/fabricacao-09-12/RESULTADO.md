# Fabricação, ferramentas e progressão até Profissional (09/12/2026)

Frente Economia e Progressão. **Medição e proposta: nada foi mudado nos dados nem no jogo.** Pedido de Arthur de 09/12 depois de aprovar o pacote (lenha, dia de feira, folha do posto por hora de serviço, regra de rentabilidade da fundição): resolver o ferreiro que termina falido enquanto o coletor passa de 1.900 moedas, esclarecer a produção de ferramentas e dizer onde está a progressão até Profissional.

## 1. Em uma página

- **O ferreiro quebra.** Com o pacote começa com 100 moedas e termina com 27, 31 e 1 (sementes 1, 2 e 3, 40 dias) depois de 135 a 163 espadas, sem chegar a Profissional (nível 23). Com os dados de hoje, sem o pacote, é pior: gasta 95 moedas no dia 1, faz 8 espadas (semente 1) e fica parado, porque o mundo só produz metal nos 3 primeiros dias. O coletor, no mundo do pacote, termina com 1.956 a 1.982.
- **Duas causas separadas, as duas medidas:**
  1. **A conta da peça é negativa nos dois primeiros patamares** (seção 3): aprendiz vende a espada comum por 30 e paga 60 de metal; Profissional empata; só o Mestre (nível 60, fora de alcance) lucra.
  2. **Falta metal.** Sem jogador, o mundo inteiro produz 36 de metal em 40 dias (66 hoje), todos nos primeiros dias; o que o ferreiro compra depois é produção puxada pela própria compra dele (486, 399 e 462 de metal produzido com ele no pacote; seção 6).
- **Menor correção, só dados (proposta; precisa do seu OK):** a espada passa de 3 para 2 metais (R1) e a revenda sobe de uma de duas formas: recompra de 50% para 80% (R2-A, muda a sua decisão de 02/12) ou, mantendo os 50%, valor base da espada de 60 para 100 (R2-B). Medido em 3 sementes: com R2-A (variante v1) o aprendiz fica com 1.295 a 1.343 moedas no dia 10, faz 242 a 248 espadas, chega a Profissional no dia 32 e termina com 2.806 a 3.006; com R2-B (v6) fica com 1.537 a 1.585 no dia 10, faz 210 a 239 espadas, chega a Profissional no dia 33 em 2 das 3 sementes (na semente 1 termina no nível 24) e termina com 2.926 a 3.518.
- **O que essa correção não esconde:** o ofício em si ainda dá prejuízo (−3.500 de resultado das peças) quando o metal encarece para 33 por unidade; o saldo final vem de o ferreiro coletar minério e madeira para vender quando falta metal. Metal sustentável é outro problema (seção 8).
- **O que NÃO fazer:** baixar o custo de experiência da espada (dificuldade 28 ou 35, variantes v4, v5 e v2). O Profissional chega no dia 3 ou 4 (cerca de 2 horas reais), o ferreiro junta 3.200 a 5.300 moedas em 15 dias (4.500 a 6.500 no dia 40) e o metal some do mundo no dia 15. É inflar a experiência, o que você pediu para não fazer.
- **A regra de experiência já é compatível com 6 a 10 horas** (seção 7): 228 espadas até o nível 25, no ritmo do primeiro dia da v1 (14 por dia) = 16 dias de jogo = cerca de 8 horas reais. O que impede é dinheiro e metal, não a experiência.
- **Ferramentas (os 67% da tabela de 08/12):** são 24 ferramentas do pacote contra 36 da referência no mundo do ferreiro (24 ÷ 36 = 67%) e contra 46 no mundo do coletor (24 ÷ 46 = 52%), nas 3 sementes do pacote; toda a produção, hoje e no pacote, acontece nos primeiros dias. O estoque termina em 82, na meta (80), contra 104 hoje e 108 a 111 com a lenha sem a regra (acima da meta). É o efeito da regra de rentabilidade da fundição que você aprovou; não há falta (seção 6).

## 2. Método

- Corpo de prova `medir_jogador.gd` (`./medir_jogador.gd.txt`: a versão das corridas de 08 e 09/12, com a decisão de coleta que respeita o espaço do mercado e o ponto de leitura de integridade consistente; a de `../e45-07-12/` é a de 07/12), estratégia `ferreiro` (100 moedas, lotes de 3, vende onde o dinheiro está), 40 dias, sementes 1, 2 e 3, sem choque, só `--headless`. Cada corrida em cópia descartável do repositório, em pasta de saída própria. O estado de jogo termina conferido (dinheiro e bens conservados todos os dias).
- **"Pacote"** = os dados do ramo de ativação: lenha 3 por semana, dia de feira comum, folha do posto por hora de serviço e `only_if_profitable` na fundição. **"Hoje"** = `main` sem o pacote (só semente 1).
- **Variantes de fabricação** só em cópia (`variante_fab.py`): v1 recompra 80% e 2 metais por espada; v2 = v1 + dificuldade da espada 35; v3 recompra 100% e 3 metais; v4 = v1 + dificuldade 28; v5 = v4 + multiplicadores de qualidade 1,5 (bem feita) e 2,0 (excelente). Tabela gerada por `tabela_fab_md.py` a partir dos CSV das corridas (que ficam fora do repositório pelo tamanho; cada linha traz o começo do hash final do estado para conferir uma repetição).

## 3. Por que o ferreiro quebra: a conta de uma peça

Qualidade = qualidade da receita (30) + bônus do patamar (aprendiz 0, Profissional +25, Mestre +55). Faixas: comum (×1), bem feita (≥ 50, ×2) e excelente (≥ 80, ×2,5). Valores base: espada 60, armadura leve 70, armadura pesada 140. Resultado = valor da recompra menos o metal, com o metal a 20 (preço do dia 1; o base é 16) e a 33 (média medida quando ele fica escasso).

| peça (metais) | patamar | hoje (50%), metal 20 | proposta (espada 2 metais, 80%), metal 20 | idem, metal 33 |
|---|---|---|---|---|
| espada (3 hoje; 2 na proposta) | aprendiz, comum | 30 − 60 = **−30** | 48 − 40 = **+8** | 48 − 66 = −18 |
| | Profissional, bem feita | 60 − 60 = 0 | 96 − 40 = **+56** | 96 − 66 = +30 |
| | Mestre, excelente | 75 − 60 = +15 | 120 − 40 = **+80** | 120 − 66 = +54 |
| armadura leve (4; exige Profissional e instrutor de 400) | Profissional, bem feita | 70 − 80 = −10 | 112 − 80 = +32 | 112 − 132 = −20 |
| armadura pesada (8; exige Mestre e instrutor de 1.200) | Mestre, excelente | 175 − 160 = +15 | 280 − 160 = +120 | 280 − 264 = +16 |

Leitura: hoje a espada dá −30 por peça enquanto o ferreiro precisa de 228 peças para chegar a Profissional (6.840 moedas de prejuízo contra 100 de capital); a progressão é paga de um bolso que não existe. Na proposta o aprendiz tem margem pequena e positiva no preço normal, sai do zero com o metal caro e o Profissional tem vantagem real (+56 contra +8). Nenhuma receita tem lucro garantido: com o metal muito caro o aprendiz perde, e é o que o jogador deve perceber.

**Na forma R2-B** (espada com 2 metais, valor base da espada 100 em vez de 60, recompra mantida em 50%) a conta da espada é: comum 50 − 40 = **+10**, bem feita 100 − 40 = **+60**, excelente 125 − 40 = **+85** com o metal a 20; com o metal a 33, −16, +34 e +59. As armaduras **não mudam** nessa forma (leve −10 e pesada +15 com o metal a 20): só passam a compensar se também ganharem valor base, por exemplo ×1,6 como a espada de 60 para 96, que repete exatamente a conta de 80%.

## 4. O que cada ajuste faz (3 sementes quando há; fundos em moedas)

| caso | semente | fundos d10 | d20 | d30 | d40 | espadas | $/metal | $/espada | resultado do ofício | dia nível 20 | dia nível 25 | nível final | hash |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| hoje (oficial, sem pacote) | 1 | 8 | 38 | 38 | 38 | 8 | 17.5 | 30.0 | -180 | — | — | 8 | `1ba1f46381b2` |
| pacote (3 por semana, fundição) | 1 | 6 | 39 | 146 | 27 | 163 | 20.1 | 30.0 | -5013 | 17 | — | 23 | `f830e94a54e0` |
| pacote (3 por semana, fundição) | 2 | 32 | 42 | 53 | 31 | 135 | 22.1 | 30.0 | -4926 | 21 | — | 23 | `f5e7d40037e4` |
| pacote (3 por semana, fundição) | 3 | 1 | 107 | 9 | 1 | 152 | 20.4 | 30.0 | -4814 | 18 | — | 23 | `c907635d37d2` |
| v1: recompra 80%, 2 metais | 1 | 1338 | 991 | 732 | 2806 | 248 | 33.1 | 51.9 | -3594 | 4 | 32 | 25 | `0345c0cfda2c` |
| v1: recompra 80%, 2 metais | 2 | 1343 | 1276 | 918 | 3006 | 242 | 32.6 | 50.8 | -3509 | 4 | 32 | 25 | `212bd8635326` |
| v1: recompra 80%, 2 metais | 3 | 1295 | 1527 | 929 | 3006 | 242 | 32.5 | 50.8 | -3498 | 4 | 32 | 25 | `14ea1807724d` |
| v6: 2 metais, valor da espada 100, recompra 50% | 1 | 1537 | 1137 | 1656 | 3318 | 210 | 30.9 | 50.0 | -2513 | 5 | — | 24 | `ff5d3572fc8c` |
| v6: 2 metais, valor da espada 100, recompra 50% | 2 | 1585 | 1472 | 1311 | 3518 | 237 | 32.7 | 51.9 | -3253 | 5 | 33 | 25 | `b00d5cdd88ff` |
| v6: 2 metais, valor da espada 100, recompra 50% | 3 | 1537 | 1229 | 1042 | 2926 | 239 | 33.4 | 52.3 | -3444 | 5 | 33 | 25 | `1250de028f52` |
| v4: v1 + dificuldade 28 | 1 | 3717 | 5416 | 5776 | 6187 | 133 | 20.4 | 75.1 | +4565 | 3 | 4 | 30 | `4816eb741c21` |
| v4: v1 + dificuldade 28 | 2 | 3814 | 5408 | 5804 | 6032 | 125 | 19.6 | 73.7 | +4304 | 3 | 4 | 29 | `e388b0172190` |
| v4: v1 + dificuldade 28 | 3 | 3621 | 5408 | 5802 | 6021 | 134 | 20.7 | 75.2 | +4522 | 3 | 4 | 30 | `250e9e59c177` |
| v5: v4 + multiplicadores 1,5 e 2,0 | 1 | 2490 | 3789 | 4265 | 4522 | 148 | 22.7 | 62.6 | +2538 | 3 | 4 | 30 | `fff1b91f86e1` |
| v5: v4 + multiplicadores 1,5 e 2,0 | 2 | 2490 | 4025 | 4694 | 5015 | 151 | 23.0 | 62.8 | +2522 | 3 | 4 | 30 | `f3398ca50704` |
| v5: v4 + multiplicadores 1,5 e 2,0 | 3 | 2490 | 3935 | 4702 | 4934 | 158 | 24.1 | 63.2 | +2351 | 3 | 4 | 30 | `b897829ee909` |
| v2: v1 + dificuldade 35 | 1 | 4181 | 5580 | 6277 | 6481 | 127 | 20.7 | 81.6 | +5115 | 2 | 3 | 35 | `74c0bd735f95` |
| v3: recompra 100%, 3 metais | 1 | 99 | 21 | 40 | 89 | 216 | 32.6 | 60.0 | -8204 | 6 | — | 24 | `b7f7e4d74121` |

("Resultado do ofício" = o que as peças renderam menos o metal comprado; o saldo final inclui o que ele coletou e vendeu.)

Leitura:
- **Só mexer no valor não basta (v3):** recompra a 100% com 3 metais termina com 89 moedas. O custo do metal é o que pesa.
- **O caixa do mercado A acaba em todas as variantes:** o mercado A ficou sem dinheiro para pagar a peça em 63 a 179 tentativas por corrida (82 no pacote, 170 a 179 na v1, 63 a 69 na v4). Ele é o único comprador de peças; é o limite natural do lucro (não há dinheiro infinito), mas também o motivo de a procura precisar de outra fonte (seção 8).
- **v1 evita a falência nas 3 sementes e deixa o aprendiz crescer** (de 100 para mais de 1.300 em 10 dias, quando o metal ainda custa perto de 20) e chega ao nível 25 no dia 32. Depois do dia 12 o metal encarece (33 por unidade) e o ofício perde (−3.500); o saldo se sustenta porque o ferreiro vai coletar (renda de recursos de 6.328 na semente 1).
- **v6 (R2-B) repete a v1 sem mexer na revenda:** valor da espada 100 com recompra de 50% dá 50, 100 e 125 (comum, bem feita, excelente) contra 48, 96 e 120 da v1. Resultado: 2.926 a 3.518 moedas no dia 40, Profissional no dia 33 (semente 1: nível 24 no dia 40), 210 a 239 espadas. O ofício também perde com o metal caro (resultado das peças de −2.513 a −3.444) e o saldo se sustenta pela coleta (renda de recursos de 5.759 na semente 1); o mercado A fica sem caixa para a peça em 147 a 168 tentativas por corrida.
- **v4, v5 e v2 "funcionam" pelo motivo errado:** o Profissional chega no dia 3 ou 4 e passa a vender bem feitas (×2) com +56 por peça. Dá 3.200 a 5.300 moedas em 15 dias e o metal some do mundo no dia 15 (240 produzidos e nada mais). Os multiplicadores menores (v5) só diminuem o excesso (cerca de 1.250 moedas a menos no dia 40).

## 5. Proposta (menor correção; nada feito ainda)

1. **R1, só dados:** `forge_sword` com 2 metais em vez de 3 (`data/character/forge_recipes.json`).
2. **R2, só dados, em duas formas (a escolha é sua):** **R2-A** `buyback_bp` 8.000 em vez de 5.000 (`data/economy/buyback_params.json`): medido na v1, mas **muda a sua decisão de 02/12 (revenda de equipamento em 50%)**. **R2-B** mantém os 50% e sobe o valor base da espada de 60 para 100 (`data/character/items.json`; só a regra de venda lê esse número): comum 50, bem feita 100, excelente 125, contra 48, 96 e 120 do R2-A; medido na v6 (R1 + R2-B, 3 sementes): 2.926 a 3.518 moedas no dia 40 e Profissional no dia 33 em 2 das 3 sementes. Recomendação: R2-B, porque respeita a decisão em vigor; as armaduras ficam para o pacote seguinte, junto da receita intermediária.
3. **R3, opcional e só se o Profissional ficar rico demais:** multiplicadores 1,5 e 2,0 (`quality_tiers.json`); afeta todo item de qualidade, não só a espada. Não é necessário agora: com a dificuldade em 20 o Profissional só chega no dia 32.
4. **Dificuldade da espada, armaduras e instrutores ficam como estão.** Armaduras ficam com a conta de 4 e 8 metais; com R2 a leve é +32 e a pesada +120 nos patamares em que se desbloqueiam, e o aprendiz não as faz.
5. **Custo da mudança:** 2 arquivos de dados, mais a atualização dos números dos testes que citam a espada, a recompra ou o hash da forja (43 arquivos de teste mencionam esses nomes, entre eles `test_forging_hash_guard`, `test_sale_data`, `test_item_sale` e a jornada do jogador; quantos têm número fixo é medido antes do PR); sem código novo. Só entra com seu OK e como PR separado do pacote.
6. **O que a proposta não resolve:** com metal escasso o aprendiz ainda perde por peça. Para o ferreiro viver só do ofício falta oferta de metal estável e procura que não dependa do caixa do mercado A (seção 8).

## 6. Ferramentas e metal: o que os números dizem

Produção acumulada em 40 dias (peças produzidas pelos locais; sementes 1 a 3, iguais entre si dentro de cada linha, salvo onde há faixa):

| mundo | versão | metal | minério | ferramentas | estoque de ferramentas no dia 40 (meta 80) |
|---|---|---|---|---|---|
| coletor | hoje (semente 1) | 66 | 132 | 46 | 104 |
| coletor | lenha 2 por semana, sem a regra da fundição | 66 | 132 | 48 a 50 | 108 a 111 |
| coletor | pacote (lenha 3 por semana, com a regra) | 36 | 108 | 24 | 82 |
| ferreiro | hoje (igual com lenha 2 por semana, sem a regra) | 48 | 128 | 36 | — |
| ferreiro | pacote | 399 a 486 | 156 a 196 | 24 | — |

- **O que são os 67%:** a tabela de 08/12 comparava a produção de ferramentas com a de hoje (100%): 52% no mundo do coletor e 67% no do ferreiro. Em números: 24 ferramentas do pacote contra 36 **no mundo do ferreiro** (24 ÷ 36 = 67%) e contra 46 no do coletor (24 ÷ 46 = 52%). Com a lenha e sem a regra da fundição a produção não cai (48 a 50 no coletor, 36 no ferreiro): o que a reduz é a regra, como a tabela de 08/12 já mostrava com a regra sozinha. É igual nas 3 sementes (o pacote produz sempre 24). Toda a produção de ferramentas, hoje e no pacote, acontece até o dia 12; depois nenhuma versão produz nenhuma.
- **Causa:** a fundição passou a produzir só quando compensa. Hoje ela gasta o caixa nos primeiros dias fazendo metal sem procura (66 de metal sem jogador, estoque de ferramentas de 104, e de 108 a 111 com a lenha sem a regra, contra a meta de 80); no pacote faz 36 e a fábrica de ferramentas repõe o que o consumo pede: 80 de meta + 24 produzidas − 22 gastas (derivado) = 82.
- **Não há falta:** o estoque termina na meta. É produção puxada por procura e a procura dos moradores por metal e ferramenta é quase zero depois do dia 12.
- **Menor correção para voltar a 46:** nenhuma sem desfazer a regra que você aprovou. Se quiser mais produção no futuro, o caminho é procura (ver a seção 8), não mexer na fundição. **Não é regressão nova: é o efeito pedido da regra, e o estoque fica na meta em vez de acima dela.** Se você discordar desta leitura, é a pergunta 3 da seção 9.
- **Metal para o jogador:** com o pacote o mundo produz 486, 399 e 462 de metal quando há um ferreiro comprando (hoje, 48 e o ferreiro compra 24): a regra de rentabilidade deixa a fundição produzir quando o preço sobe. Mas a mina de C fica sem caixa no dia 12 (1 moeda; minério produzido: 108 sem jogador, 240 com o ferreiro) e depois o metal depende do minério que o próprio jogador coleta (v1 chega a 471 de metal; v4 para em 240 no dia 15).

## 7. Progressão até Profissional (estado)

Regras de dados: ganho por uso = 4 × (100 + 25% por nível de diferença para cima, −20% para baixo)/100, mínimo 1; custo do nível n para n+1 = 10 + 2n; Profissional = nível 25 (850 pontos acumulados), Mestre = 60. Receita ou nó abaixo do nível rende pouco, então a progressão exige subir a dificuldade.

| atividade (dificuldade) | usos até o nível 25 | tempo por uso | comentário |
|---|---|---|---|
| coletar madeira (5) | 748 | cerca de 11 min | impraticável: >100 dias de jogo |
| coletar minério (10) | 622 | cerca de 11 min | idem |
| espada (20) | 228 | 20 min | 16 dias de jogo (≈ 8 horas reais) no ritmo do primeiro dia da v1 (14 espadas por dia; depois o metal limita: 18 no dia 3 e cerca de 3 por dia nos últimos 10 dias) |
| armadura leve (45) | 26 | 30 min | exige já ser Profissional e 400 moedas de instrutor |
| armadura pesada (70) | 15 | 45 min | exige ser Mestre e 1.200 |

- **Tempo ativo, espera, caminhada e repetição (corpo de prova, ferreiro v1 semente 1):** 80% andando, 9% fabricando, 6% negociando, 5% coletando, 0% esperando. O ferreiro da v4 (sem metal depois do dia 15): 62% andando, 25% esperando, 5% fabricando. O corpo de prova caminha mais que uma pessoa (lotes pequenos, rota fixa): é um teto, não a vivência real.
- **Repetição:** 228 fabricações de 20 minutos = 76 horas de jogo de bancada (95 minutos reais) em 16 dias; o resto é logística. Os níveis 21 a 25 custam 12, 17, 27, 56 e 58 usos (170 no total): o final da espada é um grind. Os 135 a 163 usos do pacote param no nível 23 (114 usos) porque o 24 pede 170.
- **Dinheiro e investimento:** pelo caminho da espada o aprendiz não paga nada além do capital de giro (com R1 e R2 ele recicla o que ganha); o Profissional abre a armadura leve por 400 moedas (a v1 passa de 1.300 no dia 10). Hoje o caminho está fechado pelo dinheiro: com 100 moedas e −30 por peça, no dia 5 o ferreiro do pacote tem de 0 a 40 moedas.
- **Estado:** no pacote ninguém chega a Profissional em 40 dias (nível 23); com R1 e R2-A, no dia 32, e com R1 e R2-B, no dia 33 em 2 das 3 sementes (a semente 1 termina o dia 40 no nível 24); o metal limita: a 14 por dia seriam 16 dias. A hipótese de 6 a 10 horas ativas **é compatível com a regra de experiência**; ainda não está validada porque depende de metal e de dinheiro. Sem inflar experiência.
- **Saltos que faltam:** não há receita entre a espada (20) e a armadura leve (45); os níveis 20 a 25 só têm a espada, o que gera o grind acima. Receita intermediária é dado novo (item, definição de combate e receita) e é proposta, não está feita.

## 8. O que continua aberto (não escondido)

- Sustentabilidade monetária de longo prazo; caixa do mercado A esgotado por vendas de peças (63 a 179 recusas por corrida); outros mercados tendem a esgotar (projeção, não medido); impostos da Fase 4 não provados.
- Mina de C sem caixa depois do dia 12; oferta de metal que não depende do jogador coletar minério.
- Procura por equipamento além do caixa do mercado: pedidos (`contract_templates.json` vazio, poster desligado) ou consumo dos moradores.
- Receita intermediária entre espada e armadura leve; progressão do Profissional fora da espada.
- Produção de ferramentas: justificada acima, depende da sua leitura (seção 9, pergunta 3).

## 9. Decisões que dependem de Arthur

1. **Aprova R1 + R2-B** (espada com 2 metais e valor base 100, recompra mantida em 50%) como PR separado, com a atualização dos testes? Alternativa: R1 + R2-A (recompra 80%), se preferir mudar a revenda. Recomendação: R1 + R2-B.
2. **R3** (multiplicadores 1,5 e 2,0): só se o Profissional enriquecer demais depois de R1 + R2. Recomendação: deixar de fora agora.
3. **Ferramentas:** aceita a leitura de que produzir 67% da referência no mundo do ferreiro (52% no do coletor), com o estoque na meta, é o efeito pedido da regra de rentabilidade? Recomendação: sim.
4. **Próxima frente depois disso:** metal sustentável e procura além do caixa do mercado (pedidos), antes de mexer em mais dados de fabricação. Recomendação: sim.

## Reproduzir

Copiar o repositório para uma pasta descartável (`../preparar_copia.sh`, que roda o import do Godot: rode-o sob a trava única do projeto), pôr `medir_jogador.gd` (`./medir_jogador.gd.txt`) em `tests/manual/`, aplicar uma variante com `python3 -I variante_fab.py <cópia> <recompra_bp> <metais> <dificuldade> [bônus_profissional [mult_bem_feita_bp mult_excelente_bp [valor_espada]]]` (v1: `8000 2 20`; v6: `5000 2 20 25 20000 25000 100`; v4: `8000 2 28`; v5: `8000 2 28 25 15000 20000`) e rodar `godot --headless --path <cópia> -s res://tests/manual/medir_jogador.gd -- --days 40 --seed S --strategy ferreiro --shock 0 --shock-day 0 --out <csv>` com `S` de 1 a 3, uma pasta de saída por experimento. A tabela da seção 4 sai de `python3 -I tabela_fab_md.py` rodado na pasta das saídas.
