# Proposta de balanceamento da venda e da progressão (02/12/2026)

**Estado: PROPOSTA para decisão de Arthur. Nada foi alterado:** os parâmetros atuais seguem valendo (recompra de 5000, ou seja, 50%). Pedido de Arthur em 02/12/2026: simulações reais com 50%, 60% e 70% por patamar, circulação do dinheiro, estoques, capacidade de recompra dos comerciantes e custo de oportunidade dos recursos coletados, sem dinheiro artificial. Medições: **E1** (forja e venda, 25 rodadas de 10 dias no jogo real com 138 NPCs), **E2** (outras fontes de renda e circulação, 9 cenários) e o soak da C5-T6; dados e scripts em `docs/economia/experimentos/venda-balanceamento-02-12/`. Todos os números são de UMA semente (a padrão) e de 10 dias de jogo; **nada** foi medido além disso.

> **Resposta de Arthur (02/12/2026): NÃO alterar a recompra para 70% ainda.** O problema envolve o abastecimento de metal, a rentabilidade, as fontes alternativas de renda e a progressão, e deve ser avaliado em conjunto, em especial a exigência de 228 espadas para o Profissional. A progressão deve ser alcançável por **diferentes receitas e atividades relacionadas à profissão**, sem obrigar o jogador a repetir centenas de vezes um único item, e **sem criar recursos ou dinheiro artificialmente** (a reposição por mecanismos coerentes com a simulação do mundo). Ele define primeiro o **ritmo da progressão profissional** e depois voltamos às demais decisões. **A recomendação da seção 6 fica SUSPENSA**; as medições valem como evidência.
>
> **2ª resposta de Arthur (02/12/2026):** também não aprova as alterações experimentais da fundição; quer a causa corrigida de forma **sistêmica** (cadeias produtivas sustentáveis inclusive sem o jogador e em condições diferentes, sem recurso nem dinheiro artificial), com alternativas pequenas, simulações comparáveis e verificação de efeitos colaterais, sem alterar os dados oficiais. A progressão será **híbrida e de múltiplos caminhos** (prática, contratos, descobertas, instrutores, receitas especiais, desafios e investimentos; nenhum obrigatório), com o ritmo definido por ele; **o número de espadas deixa de ser o parâmetro principal** e a seção 4 vale só como medida do custo de hoje.

## 1. O que a medição mostra

**Líquido por espada vendida** (o que o mercado paga menos o metal), média por ciclo, na recompra de 50% | 60% | 70%. "Paciente" = 1 ciclo por dia, comprando o metal no mercado mais barato; "insistente" = 3 por dia.

| Patamar (peça) | Paciente (10 espadas) | Insistente (28 espadas) | Por minuto real da forja (paciente) |
|---|---|---|---|
| Aprendiz (Comum, paga 30 \| 36 \| 42) | **-13,1 \| -7,1 \| -1,1** | -26,8 \| -20,8 \| -14,8 | -31 \| -17 \| -3 |
| Profissional (Bem-feita, paga 60 \| 72 \| 84) | **+16,9 \| +28,9 \| +40,9** | +3,2 \| +15,2 \| +27,2 | 41 \| 69 \| 98 |
| Mestre (Excelente, paga 75 \| 90 \| 105) | **+31,9 \| +46,9 \| +61,9** | +18,2 \| +33,2 \| +48,2 | 77 \| 113 \| 149 |

- O metal de uma espada custa cerca de **45** no ritmo paciente (3 unidades a 15, no mercado mais barato; o C repõe estoque). No insistente o **custo de 3 metais por ciclo sobe cerca de 79%** do início ao fim (43,2 para 77,4; o preço de tabela vai de 16 para 31 a 34), o estoque de A e B chega a 1 unidade no dia 8 e o de C no dia 10 (compras recusadas por `ECON_INSUFFICIENT_STOCK`; os dois últimos ciclos ficam sem metal): **o limite é o metal, não o dinheiro.**
- **Nenhuma venda foi recusada por falta de fundos nas 18 rodadas**, mas só porque o mercado da venda foi sempre o da compra (o desvio para outro mercado nunca foi preciso; a última venda em A foi no dia 7): "sem recusa" vale para esse protocolo, e o jogador que insistisse em vender em A depois do dia 9 seria recusado. O caixa de A vai de 3000 a 0 em 9 a 10 dias **com ou sem o jogador** (a folha dos postos, P15/P16); B e C não zeraram em 10 dias. A venda tirou do caixa de C de 300 a 1.050 (paciente, conforme o patamar e a recompra) e de 660 a 2.310 (insistente) contra o controle, e dos NPCs de 92 a 316 moedas (insistente); **138 NPCs vivos em todas as rodadas**.
- **Conservação:** 25 de 25 rodadas fecham (criado menos destruído menos o capital de teste = constante; todo `paid` = `max(1, floor(valor x recompra / 10000))`). O capital de teste (que NÃO é lucro) só foi preciso no Aprendiz.

**Outras fontes de renda (E2, moedas por minuto real de jogo ativo, sem contar o deslocamento):**

| Fonte | Dia 0 | Dia 1 | Dias 2 a 9 | Observação |
|---|---|---|---|---|
| Coleta de madeira (patamares 0 \| 25 \| 60) | 18 \| 25 \| 38 | 4 \| 7 \| 12 | poucas moedas (6 no total) | A e B ficam CHEIOS no dia 1 (`ECON_MARKET_FULL`); só o C paga, 1 por unidade |
| Coleta de minério (patamares 0 \| 25 \| 60) | 20 \| 30 \| 40 | 6 \| 10 \| 9 | poucas moedas (8 no total) | paga 4 por unidade no dia 0 e enche (A, B, C absorvem cerca de 95 madeiras e 65 minérios) |
| Contratos | 0 | 0 | 0 | **quadro VAZIO** em A, B e C até o dia 10: `data/economy/contract_templates.json` é `[]` (os modelos dormem em `contract_templates.initial.json`; a LW-107c3 opção B não está ligada) |

O patamar da coleta **não aumenta o rendimento** (o teto é o que o mercado absorve), só encurta o tempo. Em 10 dias a coleta rende cerca de **+90 (madeira) e +160 (minério)** já descontada a ferramenta (28), **84% a 91% deles no dia 0; depois quase nada**.

## 2. Cada etapa tem oportunidade viável de ganhar dinheiro?

| Etapa | O que ela pode fazer | Viável hoje (5000)? |
|---|---|---|
| **Aprendiz** (nível 0 a 24, 228 espadas Comuns) | forjar perde 13 por espada; a coleta só rende no dia 0; contratos vazios | **NÃO.** Graduar custa cerca de **3.000 moedas** que não existem (o jogador tem 100 mais cerca de 240 da coleta do dia 0) |
| **Profissional** (nível 25 a 59) | espadas Bem-feitas: +17 por espada no ritmo paciente (+3 no insistente) | sim, pequeno; a armadura leve exige o instrutor (400) ou o marco |
| **Mestre** (nível 60 em diante) | espadas Excelentes: +32 por espada (+18 no insistente) | sim |

Depois do dia 0 a coleta não paga; **a única atividade com retorno positivo é a forja do Profissional em diante**. O Aprendiz precisa passar por 228 usos de forja com prejuízo para chegar lá.

## 3. Causas comprovadas

1. **A margem do Aprendiz é negativa por construção:** a espada Comum vale 60 e o mercado paga 30 (50%), mas o metal custa cerca de 45. Com o `value_bp` do Comum fixo em 100% (decidido por Arthur), só a recompra o move: o ponto de equilíbrio fica entre **72% e 75%** (metal medido de 43 a 45 por espada).
2. **Não há renda alternativa no começo:** coleta esgotada no dia 0 e contratos desligados.
3. **A progressão é lenta por dois motivos somados:** a **dificuldade 20** da espada (a regra da habilidade faz o ganho por uso cair muito depois do nível 20: **228 usos** até o nível 25; com dificuldade 24 seriam 88, 26 seriam 69, 30 seriam 50) e o **metal**: **1 espada por dia de jogo** foi sustentável nas medições (3 por dia esgota A e B em 7 dias; 2 por dia não foi medido). Logo, 228 espadas pedem **no mínimo 228 dias de jogo** (cerca de **114 horas reais a 1x**, a 30 min por dia), contra os **95 minutos** que o desenho de 18.11 supunha com metal ilimitado. **E o metal pode nem existir em tal quantidade:** nos 10 dias o estoque de C caiu de 53 para 26 (3 por dia, **sem reposição depois do dia 1**), A e B ficaram em 10 sem repor, e no ritmo de 1 por dia o C zeraria por volta do dia 18 a 19; o mundo tem hoje cerca de 50 unidades no começo mais uma entrega de 23 a 28 em C no dia 1, ou seja, metal para **21 a 23 espadas** (medido em 30 dias com 3 e 6 compras por dia na seção 8). **A reposição sustentada medida é zero, e a graduação é impossível seja qual for a recompra.**
4. (Independente da venda) o **caixa do A zera no dia 9** pela folha dos postos (P16): continua uma decisão de Arthur e não muda com a recompra.

## 4. Mapa da graduação do Aprendiz (custo em moedas = usos x perda por espada, do ritmo paciente)

O jogador tem **100** moedas e a coleta do dia 0 rende cerca de **+90 (madeira) e +160 (minério)**, já descontada a ferramenta de 28 (que é a mesma para os dois pontos): orçamento de **cerca de 340**.

| Recompra \ dificuldade da espada | 20 (hoje: 228 usos) | 24 (88 usos) | 26 (69 usos) | 30 (50 usos) |
|---|---|---|---|---|
| 50% (hoje) | 2.987 **NÃO** | 1.153 **NÃO** | 904 **NÃO** | 655 **NÃO** |
| 60% | 1.619 **NÃO** | 625 **NÃO** | 490 **NÃO** | 355 **NÃO, por pouco** |
| 70% | **251 sim** | **97 sim** | **76 sim** | **55 sim** |

Tempo de jogo para graduar a 1 espada por dia: 228, 88, 69 e 50 dias (114, 44, 35 e 25 horas reais a 1x). **Só a recompra de 70% (ou 60% com dificuldade 30 ou mais) paga a graduação sem renda nova, SE o metal ficar perto de 43 a 45 por espada durante todos os usos e SE houver metal.** Nenhuma das duas condições está provada para 228 dias: com o metal médio a 45, graduar a 70% custaria 228 x 3 = 684 (e a 49, 1.596), acima do orçamento; a margem de -1,1 é menor que a oscilação do metal (36 a 52 por espada). **A matriz mostra o custo da margem; o que decide se a graduação é possível é o abastecimento de metal (seção 3, item 3).**

## 5. Opções (cada uma muda só dados; valores de referência de testes de partida longa NÃO mudam)

| Opção | O que muda | Efeito medido ou calculado | Risco |
|---|---|---|---|
| **O0** manter | nada | Aprendiz não gradua; contratos vazios | progressão travada |
| **O1** recompra de **7000** (uma linha, `buyback_params.json`) | Aprendiz quase empata (-1 por espada); Profissional +41 e Mestre +62 por espada (o dobro do Mestre a 50%); **medido** | a margem do Aprendiz some; graduar custaria cerca de 250 **só se o metal ficar a cerca de 43** (não provado para 228 dias); nenhuma venda recusada em 10 dias | lucro generoso do Mestre; cada venda tira 40% mais do caixa do mercado (pequeno perto da folha dos postos); **não torna a graduação possível sozinha** (depende do metal) |
| **O2** recompra de 6000 | Aprendiz -7 por espada; Profissional +29; Mestre +47 | graduar custa cerca de 1.600 | Aprendiz continua sem caminho |
| **O3** O1 mais dificuldade da espada de 20 para 24 a 26 (uma linha em `forge_recipes.json`) | graduação de 228 para 88 a 69 usos | custo cerca de 80 a 100; 69 a 88 dias de jogo | muda o ritmo desenhado; é decisão de design |
| **O4** ligar os contratos (LW-107c3 opção B) | renda adicional por contrato (estimativa por conta do E2, não medição: de -2 a +35 por contrato) | **não medida**; muda o equilíbrio aprovado e os valores de referência de partida longa (DEC-175) | exige ordem expressa de Arthur |
| **O5** abastecimento de metal (reposição do estoque pelos NPCs ou alvo do estoque em A e B de 10 para mais) | **pode ser pré-requisito, não só acelerador:** sem reposição o mundo tem metal para cerca de 25 espadas | **não medido** (o que repõe o estoque, e se algo repõe quando ele zera, só se sabe até o dia 10) | muda os preços do metal, a folha dos mercados e a escassez desejada |

## 6. Recomendação (a decisão é de Arthur)

1. **Aprovar a O1 (recompra de 7000)** como a menor correção da MARGEM: uma linha de dado, medida, que tira o prejuízo por espada do Aprendiz e mantém Profissional e Mestre lucrativos sem nenhum dinheiro artificial. Antes/depois (paciente, por espada): Aprendiz **-13,1 para -1,1**; Profissional **+16,9 para +40,9**; Mestre **+31,9 para +61,9**. Ela **não resolve sozinha** a progressão: ver o item 2.
2. **Responder duas perguntas de design, que são o centro do pacote:** (a) **o metal deve se renovar?** Hoje ele é praticamente finito (cerca de 50 unidades mais uma entrega no dia 1: metal para cerca de 25 espadas), o que torna a graduação (228 espadas) impossível seja qual for a recompra; renovar o metal (NPCs que produzem ou importam, ou a reposição quando o estoque zera) é uma decisão de escassez e de oferta que é sua; (b) **quanto tempo REAL deve levar chegar ao Profissional?** Hoje são no mínimo 114 horas a 1x (228 dias); a O3 (dificuldade 24 a 26) o reduz para 35 a 44 horas. **Proponho autorizar a medição do abastecimento de metal (O5, 30 dias ou mais, com o estoque chegando a zero)** antes de mexer na dificuldade.
3. **Deixar os contratos (O4) e a folha dos postos (P16, opção A) como estão** por ora: a venda não depende deles, e cada um muda o equilíbrio aprovado.
4. Depois da aprovação eu mudo o dado, ajusto os testes que fixam 30, 60 e 75 como pago ou a recompra de 5000 (`test_item_sale`, `test_sale_cycle`, `test_sale_soak`, `test_sale_data` e `test_item_sale_adapter`, que leem o arquivo real, e as telas), meço de novo antes e depois e abro o PR com revisão independente.

## 7. O que NÃO foi medido

**Os candidatos de dados do metal além dos dois medidos na seção 8** (saldo inicial dos locais, alvo de C, saída por lote e salário); mais de 10 dias de jogo nos experimentos E1 e E2; outra semente; armaduras e a rota do instrutor (400 e 1.200 moedas); o deslocamento entre pontos (o ritmo de 1 espada por dia é limite de metal, e a ida e volta ao mercado ainda não entrou na conta); contratos ligados; o efeito do jogador no fornecimento de metal dos NPCs; a tela e a jogabilidade (nada foi visto numa janela).

## 8. O abastecimento de metal (E3, 02/12/2026)

Medição só de leitura (60 dias sem jogador e 30 dias com o jogador esvaziando o metal, semente padrão); dados e scripts em `docs/economia/experimentos/venda-balanceamento-02-12/` (`LEIA-ME_metal.md`).

**De onde vem o metal hoje.** **Só o povoado C faz metal:** uma fundição com 6 artesãos (`data/economy/production_sites.json`, `data/population.json`) compra 4 minérios e 2 madeiras no mercado de C e vende 3 metais ao mesmo mercado, um lote por hora, até 72 por dia (`recipes.json`, `recipe_inputs.json`, `recipe_outputs.json`). O local tem uma conta própria de 200 moedas (`owner_kinds.json`), paga a folha (2 por hora) e **não olha o lucro**: só para por falta de trabalhador, de insumo, de dinheiro ou de comprador (`production_book.gd`). O mercado **não tem regra de reposição** (`initial_stock` só nasce no começo). **A e B só recebem metal por caravana** (`flow_rule.gd`, `caravan_params.json`), e só quando o estoque deles cai a cerca de 5 ou menos e o preço dispara (a caravana exige lucro de 20 ou mais e margem de 5%).

**Por que a produção acaba.** Com C acima do alvo (30) o preço cai (ask de 17 para 11) e o lote, que custa cerca de 46 (insumos mais folha), passa a dar prejuízo de 1 a 19 moedas. A conta de 200 moedas acaba na hora 20 do dia 0 (saldo 1, faltam 5 para a folha) e **nunca mais volta**, em 60 dias: sobram minério (120 em C) e madeira (506), falta dinheiro da fundição. Sem jogador o estoque fica em 10, 10 e 40 do dia 10 ao dia 60.

**Com o jogador.** Esvaziar A (10 compras de 1 em 1, ask de 17 a 51): em 4 horas três caravanas levam 16 unidades a A (11 de C e 5 de B) e A volta a 12; C volta a 60 (o teto) em 22 horas **enquanto a fundição tem dinheiro**; com a fundição sem dinheiro (dia 4), C zera e só chegam 10 por caravana. **Extração sustentável nos dados atuais: 0 por dia em todos os mercados.** Comprando 3 por dia o mundo dá 21 espadas e acaba no dia 21; com 6 por dia, 23 e no dia 11; dentro de +20% de preço cabem só 11 a 14. As 228, 88, 69 e 50 espadas são impossíveis (9% a 46% do necessário). Se uma correção sustentasse r espadas por dia, a graduação levaria 228, 88, 69 ou 50 dias para r = 1 e a metade para r = 2.

**Ajustes só de dados medidos numa cópia (nada foi aplicado; 6 espadas por dia).**
| Ajuste | Efeito medido | Risco |
|---|---|---|
| `market_targets.json` do metal de C, `buy_cap_bp` de 20000 para 10000 (teto de compra igual ao alvo) | a fundição só trabalha com lucro e repõe o que o jogador compra: preço médio 18,2 (+7%), ask máximo 20 (+18%), 36 espadas, fundição com 419 moedas no fim | sem demanda a fundição parada gasta manutenção e morre (no mundo livre: 10, 10, 30 e saldo de 188 para 0 em 30 dias); C nunca passa de 30 |
| `recipe_inputs.json`, minério por lote de 4 para 2 | o lote custa cerca de 15 a menos e dá lucro: C enche até 60, preço médio 9 a 10 (abaixo da tabela), 24 espadas na faixa, fundição com 169 a 399 | metal barato e C saturado no teto |
Não medidos: saldo inicial dos locais de 200 para 600 (cria moeda para 14 locais: **não é aceitável**), alvo de C de 30 para 60, saída de 3 para 6 e salário de 2 para 1.

**Achados extras.** (1) Nos dois ajustes a rodada parou porque o **caixa do mercado A (3.000) acabou** com a recompra das espadas (cerca de 26 vendidas, `ECON_MARKET_NO_FUNDS`): não é falta de metal, é o limite de dinheiro do mercado, e liga com a pendência P16. (2) Há um **elo de profissão já pronto**: o minério e a madeira que o jogador coleta e vende em C são os insumos que a fundição compra; a cadeia coleta, fundição, forja e venda fecha sem recurso nem dinheiro artificial, se a fundição for solvente.
