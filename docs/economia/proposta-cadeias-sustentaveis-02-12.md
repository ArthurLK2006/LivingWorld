# Proposta técnica: cadeias produtivas sustentáveis, a fundição, os mercados e a renda inicial (02/12/2026)

**Estado: PROPOSTA para o aceite de Arthur. Nenhum dado, regra, teste ou arquivo protegido foi alterado; a recompra segue 5000.** Responde ao item 3 do relatório pedido na orientação de 02/12 (`docs/operacao/ORIENTACAO_ARTHUR_02-12.md`, decisões O-8, O-10 e O-11). Base: o **E3** (abastecimento de metal; `docs/economia/balanceamento-venda-02-12.md` seção 8), o **E4a** (diagnóstico de todas as 14 unidades de produção, só leitura, 90 dias, 3 sementes e 7 choques) e o **E4b** (alternativas pequenas, implementadas só em cópia descartável, com simulações comparáveis). Dados, scripts e saídas: `docs/economia/experimentos/venda-balanceamento-02-12/` (`LEIA-ME_sistemico.md` e `LEIA-ME_alternativas.md`). O estudo anterior LW-094a (`docs/economia/lw-094a-estudo-21-11.md`) já tinha provado que calibrar só preços ou só procura não fecha a economia e **não foi repetido**.

## 1. O que as medições mostram

- **Em nenhum cenário alguma das 14 unidades de produção fica em marcha sem perder caixa.** As unidades trabalharam **8% das horas** nos dias 1 a 10 (281 de 3.360 horas), 3 horas do dia 11 ao 30 e nenhuma depois. A fundição de C (E3) **não é um caso à parte**: 12 das 14 unidades têm o mesmo padrão.
- **Sempre insolventes:** serraria `a_work_05` (dia 1), fundição `c_work_02` (dia 2), forja `c_work_03` (para por falta de comprador no dia 2 e fica sem caixa no dia 10). **Paradas sem comprador desde o dia 1 ou 2:** grão (4 fazendas), lenha (2), moagem, minério, lã e tecido. A **padaria** `b_work_04` é a única com procura real e quebra no dia 8 ou 9, quando os NPCs param de comprar pão.
- **Caixa dos mercados:** o de A cai abaixo de 50 moedas no **dia 9**, o de B no dia 32 e o de C no dia 23; no dia 90 sobram 3, 0 e 0 moedas (semente 12345: dias 9, 32 e 22 e 0, 2 e 0 moedas).
- **Os choques não mudam o desfecho:** minério ou madeira pela metade, sem pão, metal 25% mais caro e o jogador comprando 1 e 3 metais por dia (6 e 20 espadas). Caixa dos mercados pela metade só antecipa a queda. **A causa é de desenho, não de cenário.**
- **Efeito de uma quebra:** a fundição para no dia 2; os 6 artesãos perdem 12 moedas por hora de folha (o dinheiro deles cai de 360 para 130); a mina perde o único comprador (o minério vai ao teto e o preço a 3); a forja trava; o metal de C fica parado em 40. **Ninguém morre** (0 mortes em todas as rodadas), porque o `FoodStub` alimenta todos de graça.

### O grafo das cadeias e quem consome cada bem

grão (A2, B2) para farinha (A) para pão (B); grão para os NPCs; lenha (A, B) para tábua (A) e para metal (C); minério (C) mais lenha para metal para ferramenta (C); lã (B) para tecido (B); tábua, ferramenta e tecido para a manutenção dos 14 locais.

| Com procura final | Sem procura final |
|---|---|
| grão e pão (os NPCs compram: 4 grãos e 46 pães por dia nos dias 1 a 5, **zero a partir do dia 15**, porque o `FoodStub` dá comida de graça); ferramenta, tábua e tecido (manutenção, no máximo 2,6, 1,8 e 1,9 por dia contra capacidade de 48, 96 e 96 por dia) | farinha, lenha, minério, lã e **metal** (só são insumo; o único consumidor final do metal é o jogador) |

### Margem por lote, em moedas (recebe menos insumos, folha e manutenção)

| Receita | Preço base, equipe mínima | Preço base, todos os atribuídos pagos | Preço no piso (0,5x) | Medido por hora em marcha (dias 1 a 10) |
|---|---|---|---|---|
| grão A | +15,6 | -0,4 | -16,4 | -17,8 |
| grão B | +15,6 | +7,6 | -8,4 | -11,8 |
| lenha A | +9,6 | -2,4 | -14,4 | -9,9 |
| lenha B | +9,6 | +1,6 | -10,4 | -17,1 |
| minério | +11,4 | +3,4 | -8,6 | -4,0 |
| lã | +7,8 | +7,8 | -4,2 | -0,1 |
| **farinha** | **-6,3** | -12,3 | -18,3 | -22,5 |
| pão | +5,8 | +3,8 | -8,2 | -2,2 |
| **tábua** | **-8,3** | -14,3 | -18,3 | -21,8 |
| **metal (fundição)** | +0,6 | **-5,4** | -13,4 | -12,4 |
| ferramenta | +7,7 | +1,7 | -6,3 | -11,0 |
| tecido | +5,8 | +3,8 | -4,2 | -14,8 |

O carregador (`production_loader.gd:129`) só exige margem positiva no preço base com a equipe mínima e sem manutenção; por isso farinha e tábua passam na carga e dão prejuízo em marcha.

## 2. As quatro causas encadeadas (as 12 unidades) e os três casos particulares

| # | Causa | Evidência |
|---|---|---|
| 1 | **Capacidade acima da procura:** cada local vende 1 lote por hora até o teto do mercado (2x o alvo); o grão de A vai de 120 a 240 em 24 h e o preço ao piso em 2 dias; com o teto cheio o local para (OUTPUT_FULL) | `production_book.gd:341-352`, `trade_engine.gd:48`, `price_math.gd:17-18`, `supply_rules.gd:37-43`, `production_book.gd:219-229` |
| 2 | **Custo fixo sem critério de lucro:** `_payroll_plan` paga TODOS os atribuídos por hora (a fazenda de A: 12 x 2 = 24 por lote de 8 grãos que valem de 8 a 24); `hour_step` nunca olha a margem; o capital do local (200) dura de 8 a 20 horas; no dia 30, 13 dos 14 locais têm 5 moedas ou menos | `production_book.gd:271-276`, `owner_kinds.json` |
| 3 | **Spread por arredondamento:** o teto e o piso inteiros dão ask 5 e bid 3 no grão (40% de ida e volta) | `price_math.gd:50-61` |
| 4 | **Circuito aberto:** 99,8% das moedas terminam nos NPCs (9.720 para 21.486); em 90 dias os mercados pagaram 23.258 e receberam 14.261 (o déficit é o capital inicial de 9.000); a folha dos postos de serviço (13.516, paga pelo caixa do mercado) é 79% do salário dos NPCs e eles gastam só 5.627 em comida e param no dia 15; sem caixa o mercado não compra, os locais não pagam a manutenção (cerca de 2.000 recusas por local) e a eficiência cai a 30% por volta do dia 30 | `service_post_book.gd:102`, `food_stub.gd:80-89`, `production_book.gd:149-163` |

**Particulares:** serraria e fundição (margem negativa mesmo no preço base com a folha cheia; quebram no dia 1 a 2), moagem (A não tem comprador de farinha; B guarda 1.620) e padaria (de +99 por dia no dia 3 a -93 no dia 8, quando os NPCs param de comprar pão).

## 3. Alavancas que o código e os dados oferecem (levantadas no E4a; só fatos)

- **Procura e teto:** `market_targets.json` (alvo e `buy_cap_bp`), `site_upkeep.json`, `goods.json` (`need_id`, `need_relief`), o `FoodStub` (`food_stub.json`), a tarifa calculada e não cobrada (`trade_engine.gd:6`).
- **Custo:** `production_sites.json` (`workers_wanted`), `recipes.json` (`workers_per_batch`, `max_batches_per_hour`, `wage_per_hour`), `production_book.gd:271-276` e o `hour_step`.
- **Preço:** `price_params.json` (`min_factor_bp`, `spread_bp`, `smoothing_bp`), `price_math.gd:50-61`, `base_value`, a regra de margem do carregador.
- **Circuito:** `service_posts.json`, `owner_kinds.json` (200, 3.000 e 60).

## 4. As alternativas pequenas (E4b)

Todas foram implementadas **só numa cópia descartável** do `main` (`exp-e4b`), cada uma atrás de um interruptor (`ExpFlags`, lido de `LW_FLAGS`); **sem interruptor o comportamento é o do `main`**. Os patches e os scripts estão em `docs/economia/experimentos/venda-balanceamento-02-12/` (`patches/`, `LEIA-ME_alternativas.md`) e **nada foi aplicado ao jogo**.

| Interruptor | O que muda | Onde (cópia) | Tamanho |
|---|---|---|---|
| **A** "só produz se compensa" | antes de rodar o lote, a hora calcula a **margem esperada** com os preços de agora (saída pela cotação de venda do lote, zero sem comprador ou sem caixa no mercado; insumos pela cotação de compra; a folha que seria paga; a manutenção por hora); se for negativa o local fica parado, sem comprar, sem pagar folha e sem produzir. Recalculado a cada hora, **sem estado novo no save** | `production_book.gd:126` e `:239-263` | 4 + 24 linhas |
| **B** "folha só do lote" | paga por hora só `workers_per_batch` vezes os lotes (rodízio pela hora entre os atribuídos), não todos os atribuídos | `production_book.gd:309-316` | 7 linhas |
| **D** "rodízio dos locais" | **já existe no `main`** (LW-094b, regra R: `economy_runtime.gd:61`, `production_book.gd:122`); A+B+D é igual a A+B | nenhum | 0 |
| **E** "margem estrutural positiva" | **só dados** (`recipe_outputs.json`, 3 números: farinha 8, tábua 6 e metal 4 por lote): a menor mudança que dá margem positiva às receitas que perdem mesmo no preço base | `patches/alt_E.patch.txt` | 3 números |
| **F** "posto pago só com o que sobra" | os postos de serviço só recebem do caixa do mercado **acima de uma reserva** (600, 20% de 3.000), em partes iguais da equipe | `service_post_book.gd:92-125`, `wage_payer.gd:16`, `economy_runtime.gd:58` | 29 linhas |
| **G** (extra, achada na medição) "manutenção só em uso" | o local parado **não compra manutenção** e não envelhece; sem isso o local parado sangrava o capital até zerar | `production_book.gd:156` e `:272` | 6 linhas |

## 5. Resultados (comparáveis: mesma semente e o mesmo harness do E4a)

### 5.1. Sem o jogador, 60 dias, semente 1

"Sem queda" é o critério do harness: caixa de 100 ou mais **ou** sem queda nos últimos 10 dias e fora de NO_FUNDS (um local parado com 3 moedas conta como "sem queda", por isso a coluna seguinte mostra quantos têm 100 ou mais).

| Rodada | Locais sem queda e sem NO_FUNDS (de 14) | Locais com caixa de 100 ou mais | Capital dos locais (inicial 2.800) | Caixa dos mercados A / B / C (inicial 3.000) | Dinheiro dos NPCs (dia 60) | Horas em marcha |
|---|---|---|---|---|---|---|
| R0 (sem interruptores) | 13 (4 em NO_FUNDS no dia 60) | **0** | **52 (2%)** | 3 / 0 / 0 | 21.465 | 1% |
| A | 14 | 1 | 289 (10%) | 3 / 2 / 2 | 21.224 | 0% (99% "sem margem") |
| A+B | 14 | 0 | 105 (4%) | 5 / 1 / 2 | 21.407 | 0% |
| A+B+F | 14 | 0 | 77 (3%) | **601 / 601 / 601** | 19.640 | 0% |
| A+B+G (sem F) | 14 | **14** | **3.238 (116%)** | 0 / 2 / 1 | 18.279 | 0% |
| **A+B+F+G** | 14 | **14 (mínimo 200)** | **3.238 (116%)** | 601 / 421 / 600 | 16.660 | 0% a 2% (só os locais de C) |
| A+B+F+G com os dados E | 14 | 14 | 3.342 (119%) | 408 / 421 / 577 | 16.772 | idem |

**Cada peça faz uma coisa:** a **G** é a que preserva o **capital dos locais** (sem ela o local parado continuava comprando manutenção e sangrando até zerar); a **F** é a que preserva o **caixa dos mercados** (sem ela os três mercados ficam em 0, 2 e 1 moeda, porque a folha dos postos os esvazia); **A** e **B** põem o local parado sem gastar. Só o conjunto faz as duas coisas. O dinheiro e os bens se conservam em todos os dias de todas as rodadas (`dinheiro_ok` e `bens_ok`).

### 5.2. Com o jogador comprando metal (30 dias; o capital de teste do jogador é contado)

| Rodada | Metal por dia | Entregue em 30 dias | Preço médio (base 16) | Fundição `c_work_02` | Metal no dia 30 (A / B / C; alvo 10 / 10 / 30) |
|---|---|---|---|---|---|
| R0 | 3, 6 e 9 | **62 em todos** (50 do estoque inicial e 12 da fundição antes de quebrar) | 1,35x a 1,55x | 16 h em marcha, **701 h sem caixa** | **0 / 0 / 0** |
| A+B+F+G | 3 | **90 de 90** | 0,78x | 40 h em marcha, caixa 296 | 10 / 10 / 39 |
| A+B+F+G | 6 | 132 de 180 (ver abaixo) | 0,86x | 53 h, caixa 454 | 10 / 10 / 35 |
| A+B+F+G | 9 | 138 de 270 (ver abaixo) | 0,86x | 54 h, caixa 456 | 8 / 8 / 39 |
| com os dados E | 3, 6 e 9 | 90 de 90; 132; 138 | 0,69x, 0,71x e 0,75x | 35 a 46 h, caixa de 430 a 631 | 9 a 10 / 10 / 46 a 49 |

**O mundo corrigido acompanha a procura:** o preço do metal sobe quando o estoque cai, a fundição passa a ser lucrativa, compra minério e lenha (que já sobravam em C) e repõe. **Nenhum mercado ficou sem metal** (o menor estoque total em 30 dias foi 46 a 64 unidades). O que parou o jogador de teste nas rodadas de 6 e 9 por dia **não foi o metal**: foi o **caixa do mercado A**, que pagava as espadas vendidas (de 3.000 a 1 moeda por volta do dia 16 com 6 por dia; a venda de espadas para no dia 21); sem comprador as espadas encheram a mochila (limite de peso 60), a forja falhou (`CHARACTER_TOO_HEAVY`) e a compra de metal foi recusada (`ECON_CAPACITY_EXCEEDED`) a partir do dia 23 (com 6 por dia) e do dia 16 (com 9). **Até lá o mundo entregou 6 por dia durante 22 dias (132 metais) e 9 por dia durante 15 dias mais 3 (138), sem esgotar.**

### 5.3. Recuperação depois da procura (o jogador compra 6 por dia nos dias 10 a 30 e para)

Com A+B+F+G, no dia 31 todos os locais voltam a ficar parados **com o caixa preservado** (capital dos locais **3.389, igual no dia 30, no 45 e no 60**, contra 181 no dia 30 e 52 no dia 60 na linha de base). Os preços de alguns bens que ninguém consome (grão, por exemplo) continuam fora da faixa de 0,7x a 1,5x do base; **só a procura os leva de volta**, e hoje o único consumidor desses bens é o `FoodStub`, que dá comida de graça.

### 5.4. Outras sementes, o choque do minério e o determinismo (60 dias, sem o jogador)

| Rodada | Locais solventes (14) | Capital dos locais | Caixa dos mercados A / B / C | Dinheiro dos NPCs |
|---|---|---|---|---|
| R0, semente 7 | 13, 4 em NO_FUNDS | 65 (2%) | 5 / 0 / 2 | 21.448 |
| R0, semente 12345 (E4a, 90 dias) | nenhuma das 14 se sustenta (4 a 5 sem caixa e 9 sem comprador no fim) | - | 9 / 32 / 22 | - |
| A+B+F+G, semente 7 | **14, todos com caixa de 100 ou mais** | **3.238 (116%)** | 601 / 421 / 600 | 16.660 |
| A+B+F+G, semente 12345 | **14, todos com caixa de 100 ou mais** | **3.238 (116%)** | 601 / 421 / 600 | 16.660 |
| A+B+F+G, minério pela metade (semente 1) | **14, todos com caixa de 100 ou mais** | **3.494 (125%)** | 601 / 438 / 601 | 16.386 |

- **As três sementes dão o mesmo resultado**, como o E4a já tinha achado para a linha de base: sem o jogador o mundo é determinístico e a semente muda pouco.
- **O choque do minério pela metade não muda o desfecho** (a oferta corrigida não depende de estoque abundante, porque os locais param quando não compensa).
- **Determinismo:** a repetição da rodada de 60 dias (semente 1) deu **todos os CSV idênticos** aos da primeira (só o rótulo do `inicio` muda).
- **Conservação:** `dinheiro_ok` e `bens_ok` fecham em **todas** as rodadas e em todos os dias.



### 5.5. Efeitos colaterais (por interruptor)

| Interruptor | O que piora ou muda |
|---|---|
| A | o mundo fica **parado** quando não há procura (99% das horas "sem margem"); só a procura (o jogador, contratos) o acorda |
| B | menos folha por hora (paga só a equipe do lote); a renda dos NPCs cai |
| F | protege o caixa dos mercados e tira renda dos postos: com A+B, **F sozinha** deixa o dinheiro dos NPCs em 19.640 contra 21.407 (**-8%**) e a folha dos postos em 153 contra 185 por dia |
| G | preserva o capital dos locais; **junto com A e B** o dinheiro dos NPCs vai a 18.279 (**-15%** contra A+B), porque o local parado deixa de gastar e de pagar |
| **A+B+F+G** | **o conjunto**: dinheiro dos NPCs **16.660 contra 21.465 (-22%)** no dia 60 e folha dos postos de 225 para 106 por dia; **os NPCs não morrem** (o `FoodStub` os alimenta), mas deixam de acumular renda de postos e de locais |
| E (dados) | muda 3 quantidades de saída; **não é necessária** (A+B+F+G já basta) e baixa o preço do metal em 12% a 17% |

**Nada disso fecha o circuito do dinheiro:** os NPCs seguem com o dinheiro parado (16.660) e os mercados só recebem do jogador e dos locais quando há procura.

## 6. A menor correção que funciona e o que fica fora

1. **Regras de oferta, pequenas e sem estado novo (classe 3, com o rito da DEC-175 para os valores de referência):** **A** "só produz se compensa", **B** "folha só do lote" e **G** "manutenção só em uso" (cerca de 40 linhas no total: 28 + 7 + 6) tornam as 14 unidades **solventes e responsivas**; **F** "postos pagos só com o que sobra" (29 linhas) protege o caixa dos mercados, com a perda de renda dos NPCs declarada na seção 5.5 (-8% por F; -22% no conjunto). A **D** já existe e os dados **E** não são necessários.
2. **O que isso entrega ao jogador:** o mundo **sustenta pelo menos 6 metais por dia** (22 dias seguidos, até o limite do jogador de teste) e 9 por dia (15 dias) sem esgotar o estoque, o preço do metal fica em cerca de 0,8x a 0,9x do base e a fundição de C funciona sob demanda. É o suprimento que a proposta de progressão exige (`docs/economia/proposta-progressao-hibrida-02-12.md`, seção 5).
3. **O que fica fora e é decisão de Arthur (P23):** **o fechamento do circuito do dinheiro.** O caixa dos mercados é a fonte da renda do jogador (o mercado paga 50% das espadas que o jogador vende e o item some); com 6 por dia o caixa de A zera por volta do dia 16, como zera sem o jogador no dia 9. Para sustentar a renda do jogador no Profissional e no Mestre é preciso uma entrada de dinheiro nos mercados: NPCs que **comprem** (fim do `FoodStub` com a oferta corrigida, que o LW-094a mostrou que não fecha sozinho), a 6ª necessidade (descartada por ele por ora), a realocação de ocupação (LW-103) ou os contratos pagos por quem tem caixa.



## 7. Renda inicial do Aprendiz (decisões O-8 e O-11): de onde pode vir

| Fonte | Hoje (medido) | O que a sustentaria |
|---|---|---|
| **Forja** | o Aprendiz perde de 13 a 18 por espada (3 metais a cerca de 15 cada, para 30 pagos) | a alteração 2 da proposta de progressão (metal 2 por espada) leva a perda a cerca de 2, **sem mexer na recompra de 50%** |
| **Coleta** de madeira e minério | só rende no dia 0 (de 18 a 38 moedas por minuto de jogo ativo, conforme o patamar; 84% a 91% dos ganhos de 10 dias saem no dia 0); A e B enchem no dia 1 (`ECON_MARKET_FULL`) e só C paga (1 por unidade) | um **comprador contínuo**: o local que usa o bem (serraria, fundição) precisa estar solvente e comprando; sem ele a coleta só vira estoque parado |
| **Contratos** de entrega | quadro **vazio** (`contract_templates.json` é `[]`; os 3 modelos de comida em `contract_templates.initial.json` não são carregados); a recompensa é só dinheiro; não há campo de urgência; o postador (LW-107c3) **não está autorizado** | modelos básicos de madeira e minério em dados, a ordem expressa dele para a LW-107c3, o contrato técnico e **caixa no mercado** (o pagamento sai da conta dele, que hoje zera) |
| **Encomendas de fabricação** (material do cliente) | não existem | contrato técnico novo (a alavanca de contratos da proposta de progressão) |

Ou seja, a renda inicial **depende de a cadeia estar viva** (compradores e caixa) e de um quadro de contratos básico opcional; nenhuma das duas existe hoje.

## 8. O que NÃO foi medido

O fechamento do circuito de dinheiro com o fim do `FoodStub` (o LW-094a já mostrou que não fecha sem um sumidouro de consumo; a 6ª necessidade está descartada por ele por ora); a fome dos NPCs; o `FoodStub` de C acabando (cerca do dia 110); a folha dos postos em moedas é estimada (equipe cheia); o desempenho; choques de `c`, `d` e `e` só por 20 dias; a suspensão de 10 dias do pão (só dá tirar o pão da lista de comidas na rodada toda); metal 25% mais barato (o carregador recusa o dado).
