# Proposta de balanceamento da venda e da progressão (02/12/2026)

**Estado: PROPOSTA para decisão de Arthur. Nada foi alterado:** os parâmetros atuais seguem valendo (recompra de 5000, ou seja, 50%). Pedido de Arthur em 02/12/2026: simulações reais com 50%, 60% e 70% por patamar, circulação do dinheiro, estoques, capacidade de recompra dos comerciantes e custo de oportunidade dos recursos coletados, sem dinheiro artificial. Medições: **E1** (forja e venda, 25 rodadas de 10 dias no jogo real com 138 NPCs), **E2** (outras fontes de renda e circulação, 9 cenários) e o soak da C5-T6; dados e scripts em `docs/economia/experimentos/venda-balanceamento-02-12/`. Todos os números são de UMA semente (a padrão) e de 10 dias de jogo; **nada** foi medido além disso.

## 1. O que a medição mostra

**Líquido por espada vendida** (o que o mercado paga menos o metal), média por ciclo, na recompra de 50% | 60% | 70%. "Paciente" = 1 ciclo por dia, comprando o metal no mercado mais barato; "insistente" = 3 por dia.

| Patamar (peça) | Paciente (10 espadas) | Insistente (28 espadas) | Por minuto real da forja (paciente) |
|---|---|---|---|
| Aprendiz (Comum, paga 30 \| 36 \| 42) | **-13,1 \| -7,1 \| -1,1** | -26,8 \| -20,8 \| -14,8 | -31 \| -17 \| -3 |
| Profissional (Bem-feita, paga 60 \| 72 \| 84) | **+16,9 \| +28,9 \| +40,9** | +3,2 \| +15,2 \| +27,2 | 41 \| 69 \| 98 |
| Mestre (Excelente, paga 75 \| 90 \| 105) | **+31,9 \| +46,9 \| +61,9** | +18,2 \| +33,2 \| +48,2 | 77 \| 113 \| 149 |

- O metal de uma espada custa cerca de **45** no ritmo paciente (3 unidades a 15, no mercado mais barato; o C repõe estoque). No insistente o preço do metal sobe cerca de **79%** do início ao fim e o estoque acaba no dia 7 (compras recusadas por `ECON_INSUFFICIENT_STOCK`; os dois últimos ciclos ficam sem metal): **o limite é o metal, não o dinheiro.**
- **Nenhuma venda foi recusada por falta de fundos nas 18 rodadas** (o jogador vende em B ou C quando o A zera). O caixa de A vai de 3000 a 0 em 9 a 10 dias **com ou sem o jogador** (a folha dos postos, P15/P16); B e C não zeraram em 10 dias. A venda tirou do caixa de C de 300 a 1.050 (paciente, conforme o patamar e a recompra) e de 660 a 2.310 (insistente) contra o controle, e dos NPCs de 92 a 316 moedas (insistente); **138 NPCs vivos em todas as rodadas**.
- **Conservação:** 25 de 25 rodadas fecham (criado menos destruído menos o capital de teste = constante; todo `paid` = `max(1, floor(valor x recompra / 10000))`). O capital de teste (que NÃO é lucro) só foi preciso no Aprendiz.

**Outras fontes de renda (E2, moedas por minuto real de jogo ativo, sem contar o deslocamento):**

| Fonte | Dia 0 | Dia 1 | Dias 2 a 9 | Observação |
|---|---|---|---|---|
| Coleta de madeira (patamares 0 \| 25 \| 60) | 18 \| 25 \| 38 | 4 \| 7 \| 12 | cerca de 0 | A e B ficam CHEIOS no dia 1 (`ECON_MARKET_FULL`); só o C paga, 1 por unidade |
| Coleta de minério (patamares 0 \| 25 \| 60) | 20 \| 30 \| 40 | 6 \| 10 \| 9 | cerca de 0 | paga 4 por unidade no dia 0 e enche (A, B, C absorvem cerca de 95 madeiras e 65 minérios) |
| Contratos | 0 | 0 | 0 | **quadro VAZIO** em A, B e C até o dia 10: `data/economy/contract_templates.json` é `[]` (os modelos dormem em `contract_templates.initial.json`; a LW-107c3 opção B não está ligada) |

O patamar da coleta **não aumenta o rendimento** (o teto é o que o mercado absorve), só encurta o tempo. Em 10 dias a coleta rende cerca de **+90 (madeira) e +160 (minério)** já descontada a ferramenta (28), **90% deles no dia 0; depois quase nada**.

## 2. Cada etapa tem oportunidade viável de ganhar dinheiro?

| Etapa | O que ela pode fazer | Viável hoje (5000)? |
|---|---|---|
| **Aprendiz** (nível 0 a 24, 228 espadas Comuns) | forjar perde 13 por espada; a coleta só rende no dia 0; contratos vazios | **NÃO.** Graduar custa cerca de **3.000 moedas** que não existem (o jogador tem 100 mais cerca de 250 da coleta do dia 0) |
| **Profissional** (nível 25 a 59) | espadas Bem-feitas: +17 por espada no ritmo paciente (+3 no insistente) | sim, pequeno; a armadura leve exige o instrutor (400) ou o marco |
| **Mestre** (nível 60 em diante) | espadas Excelentes: +32 por espada (+18 no insistente) | sim |

Depois do dia 0 a coleta não paga; **a única atividade com retorno positivo é a forja do Profissional em diante**. O Aprendiz precisa passar por 228 usos de forja com prejuízo para chegar lá.

## 3. Causas comprovadas

1. **A margem do Aprendiz é negativa por construção:** a espada Comum vale 60 e o mercado paga 30 (50%), mas o metal custa cerca de 45. Com o `value_bp` do Comum fixo em 100% (decidido por Arthur), só a recompra o move: o ponto de equilíbrio fica perto de **75%**.
2. **Não há renda alternativa no começo:** coleta esgotada no dia 0 e contratos desligados.
3. **A progressão é lenta por dois motivos somados:** a **dificuldade 20** da espada (a regra da habilidade faz o ganho por uso cair muito depois do nível 20: **228 usos** até o nível 25; com dificuldade 24 seriam 88, 26 seriam 69, 30 seriam 50) e o **metal**: **1 espada por dia de jogo** foi sustentável nas medições (3 por dia esgota A e B em 7 dias; 2 por dia não foi medido). Logo, 228 espadas pedem **228 dias de jogo** (cerca de **114 horas reais a 1x**, a 30 min por dia), contra os **95 minutos** que o desenho de 18.11 supunha com metal ilimitado.
4. (Independente da venda) o **caixa do A zera no dia 9** pela folha dos postos (P16): continua uma decisão de Arthur e não muda com a recompra.

## 4. Mapa da graduação do Aprendiz (custo em moedas = usos x perda por espada, do ritmo paciente)

O jogador tem **100** moedas e pode juntar cerca de **250** na coleta do dia 0: orçamento de **cerca de 350**.

| Recompra \ dificuldade da espada | 20 (hoje: 228 usos) | 24 (88 usos) | 26 (69 usos) | 30 (50 usos) |
|---|---|---|---|---|
| 50% (hoje) | 2.987 **NÃO** | 1.153 **NÃO** | 904 **NÃO** | 655 **NÃO** |
| 60% | 1.619 **NÃO** | 625 **NÃO** | 490 **NÃO** | 355 **no limite** |
| 70% | **251 sim** | **97 sim** | **76 sim** | **55 sim** |

Tempo de jogo para graduar a 1 espada por dia: 228, 88, 69 e 50 dias (114, 44, 35 e 25 horas reais a 1x). **Só a recompra de 70% (ou 60% com dificuldade 30 ou mais) paga a graduação sem renda nova.**

## 5. Opções (cada uma muda só dados; valores de referência de testes de partida longa NÃO mudam)

| Opção | O que muda | Efeito medido ou calculado | Risco |
|---|---|---|---|
| **O0** manter | nada | Aprendiz não gradua; contratos vazios | progressão travada |
| **O1** recompra de **7000** (uma linha, `buyback_params.json`) | Aprendiz quase empata (-1 por espada); Profissional +41 e Mestre +62 por espada (o dobro do Mestre a 50%); **medido** | graduar custa cerca de 250, dentro do orçamento; nenhuma venda recusada em 10 dias | lucro generoso do Mestre; cada venda tira 40% mais do caixa do mercado (pequeno perto da folha dos postos); a graduação segue longa (228 dias) |
| **O2** recompra de 6000 | Aprendiz -7 por espada; Profissional +29; Mestre +47 | graduar custa cerca de 1.600 | Aprendiz continua sem caminho |
| **O3** O1 mais dificuldade da espada de 20 para 24 a 26 (uma linha em `forge_recipes.json`) | graduação de 228 para 88 a 69 usos | custo cerca de 80 a 100; 69 a 88 dias de jogo | muda o ritmo desenhado; é decisão de design |
| **O4** ligar os contratos (LW-107c3 opção B) | renda adicional por contrato (a conta do E2: de 0 a 35 por contrato) | **não medida**; muda o equilíbrio aprovado e os valores de referência de partida longa (DEC-175) | exige ordem expressa de Arthur |
| **O5** abastecimento de metal (alvo do estoque em A e B de 10 para mais) | acelera a graduação | **não medido** | muda os preços do metal e a folha dos mercados |

## 6. Recomendação (a decisão é de Arthur)

1. **Aprovar a O1 (recompra de 7000)** como a menor correção: uma linha de dado, medida, que dá ao Aprendiz um caminho de graduação com o que ele tem e mantém Profissional e Mestre lucrativos sem nenhum dinheiro artificial. Antes/depois (paciente, por espada): Aprendiz **-13,1 para -1,1**; Profissional **+16,9 para +40,9**; Mestre **+31,9 para +61,9**.
2. **Responder uma pergunta de design:** quanto tempo REAL deve levar chegar ao Profissional? Hoje são 114 horas a 1x (228 dias) pelo metal e pela dificuldade 20. Se for demais, a O3 (dificuldade 24 a 26) o reduz para 35 a 44 horas; só depois medimos o abastecimento de metal (O5).
3. **Deixar os contratos (O4) e a folha dos postos (P16, opção A) como estão** por ora: a venda não depende deles, e cada um muda o equilíbrio aprovado.
4. Depois da aprovação eu mudo o dado, ajusto os testes que fixam 30, 60 e 75 como pago (`test_item_sale`, `test_sale_cycle`, `test_sale_soak` e as telas), meço de novo antes e depois e abro o PR com revisão independente.

## 7. O que NÃO foi medido

Mais de 10 dias de jogo; outra semente; armaduras e a rota do instrutor (400 e 1.200 moedas); o deslocamento entre pontos (o ritmo de 1 espada por dia é limite de metal, e a ida e volta ao mercado ainda não entrou na conta); contratos ligados; o efeito do jogador no fornecimento de metal dos NPCs; a tela e a jogabilidade (nada foi visto numa janela).
