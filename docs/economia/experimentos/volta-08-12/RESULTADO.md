# A volta do dinheiro aos mercados e a fundição com a regra nova — 08/12/2026

> Frente Economia e Progressão. Medido em cópias descartáveis, só `--headless`. **Nada integrado; nenhum parâmetro oficial alterado.** Continua o `../e45-07-12/RESULTADO.md`. 1 dia de jogo = 30 minutos reais.

## 1. Estudo: qual a menor regra mantém os mercados pagando?

**Resposta: nenhuma das combinações testadas.** O critério era, em 60 dias, os mercados ainda pagando e os postos ainda recebendo, sem criar moeda. 1 semente, jogador roteirizado de ferreiro; como uma semente reprovada já basta para recusar, as outras duas não foram rodadas.

Letras: **J** = moradores compram lenha (versão da bancada, não a regra oficial); **A** = a fundição só produz quando a venda paga; **H** = quem pode paga a refeição; **K** = posto pago só nas horas de trabalho.

| Combinação | Caixa dos 3 mercados no 30º / 45º / 60º dia | Salário de posto por dia (dias 1–10 → 51–60) | Metal por dia (dias 11–30 → 31–60) | Jogador no 60º dia (moedas; patrimônio) |
|---|---|---|---|---|
| J A | 1.076 / 5 / 27 | 652 → 38 | 10,1 → 1,1 | 44; 84 |
| J A H | 10.740 / 5.981 / 3.078 | 720 → 229 | 5,8 → 2,5 | 66; 102 |
| J A K | 7.422 / 5.811 / 3.319 | 330 → 176 | 11,1 → 11,0 | 54; 155 |
| J A H K | 16.517 / 13.458 / 10.707 | 330 → 183 | 3,0 → 8,5 | 1; 63 |
| A (sem lenha) | 415 / 1 / 0 | 641 → 1 | 0 → 0 | 37; 37 |
| A H (sem lenha) | 11.086 / 6.041 / 3.203 | 720 → 192 | 0 → 0 | 30; 66 |
| A H K (sem lenha) | 16.364 / 12.790 / 9.781 | 330 → 176 | 0 → 0 | 30; 66 |

Sem mortes; dinheiro e bens conservados nas 7.

**Por que cada uma reprova**
- O mercado do povoado A termina o 60º dia com 0 a 4 moedas **nas 7**, mesmo nas combinações sem lenha, em que o jogador quase não vende.
- O caixa somado dos mercados cai do 30º para o 60º dia nas 7 (em algumas mais devagar), e o salário dos postos cai junto.
- A maior saída é o salário dos postos, pago pelos mercados (DEC-164). O dinheiro fica com os moradores (com J A: 18,8 mil de 21,6 mil moedas).
- **H quase não cobra:** falta comida à venda. Com J A H K, do 31º ao 60º dia, 7.700 de cerca de 8.270 refeições foram de graça por falta de estoque no mercado; só 37 foram pagas.
- Sem lenha, a fundição não produz do 11º dia em diante. O metal não falta ao jogador só porque, sem renda, ele quase não forja.

**Recomendação:** não integrar nenhuma regra de dinheiro agora. A forma já prevista de esse dinheiro voltar são os impostos da Fase 4 (a DEC-164 trata o salário pago pelo mercado como provisório até lá). A reserva de caixa não foi rodada de novo: já está medida em `../e45-07-12/`.

**Aviso de integridade:** a corrida J A acusou 1 problema, um evento interno ainda na fila no momento da medição. Repetida, deu o mesmo estado final; é o efeito já explicado em `../e45-07-12/RESULTADO.md`.

## 2. As duas correções juntas, no código real (fundição #338 e lenha DEC-248, #342)

Medido com as duas ligadas só em cópias descartáveis, 40 dias, `--headless`; o jogador é roteirizado (não é uma pessoa). **Os critérios combinados NÃO foram atingidos.** Basta uma semente reprovada para recusar, por isso o critério foi medido em 1 semente; a demonstração, em 3 (ferreiro) e 1 (coletor).

| Corrida | Metal por dia (dezenas 1/2/3/4) | Forja no 10º/20º/40º dia | Moedas do jogador no 40º dia | Tempo parado | Falta metal ao jogador |
|---|---|---|---|---|---|
| Ferreiro, jogo de hoje | 4,8 / 0 / 0 / 0 | 8 / 8 / 8 | 38 | 95% | não (quase não forja) |
| Ferreiro, fundição + lenha | 8,4 / 12,3 / 3,6 / 0,3 | 13 / 19 / 21 | 25 | 22% | não |
| Ferreiro, demonstração (3 sementes) | 15,9–16,5 / 4,8–7,5 / 0 / 0 | 28 / 37–38 / 37–38 | 1.882–2.346 | 19%–29% | **sim, a partir do 16º dia nas 3** |
| Coletor, jogo de hoje | 6,6 / 0 / 0 / 0 | — | 292 | 95% | — |
| Coletor, fundição + lenha (igual à demonstração) | 3,6 / 0 / 0 / 0 | — | 944 | 55% | — |

"Demonstração" = fundição + lenha + os números da P22 (Profissional 20, Mestre 45; metal 2/2/4), que existem só no ramo local dela.

**Contra os critérios**

| Critério | Resultado |
|---|---|
| Fundição: pelo menos 6 de metal por dia em cada dezena, do 11º ao 30º dia | **reprova** (3,6 do 21º ao 30º) |
| Fundição: o jogador nunca fica sem metal | passa sem a P22; **reprova** na demonstração (16º dia) |
| Fundição: os outros locais com pelo menos 95% de hoje | **reprova na ferramenta** (52% com o coletor, 67% com o ferreiro); a soma dos outros bens fica em 107%–111% |
| Lenha: coletor parado menos de 30% do tempo | **reprova** (48% só com a lenha, 55% com a fundição; hoje são 95%; a bancada tinha 19% a 22%, ver 2.1) |
| Sem mortes; dinheiro e bens conservados | passa |
| Sem ligar, igual ao `main` | passa (mesma impressão final do mundo) |
| Determinismo | passa (repetição com a mesma impressão final) |

**O que explica**
- Os mercados ficam sem dinheiro em **todas** as versões, inclusive a de hoje: de 5.600 a 6.500 moedas no 10º dia e no máximo 52 no 40º. Sem comprador que pague, a fundição para e o metal acaba. É o problema da seção 1, que estas duas correções não tratam.
- A ferramenta só é produzida nos 10 primeiros dias em todas as versões. Com a fundição produzindo só quando a venda paga, entra menos metal para ela quando ninguém mais compra metal (com o coletor: 36 contra 66 hoje), e a ferramenta cai.

**Aviso de integridade:** a semente 3 da demonstração acusou 1 problema, um evento interno ainda na fila no momento da medição; repetida, deu a mesma impressão final.

**Limites:** jogador roteirizado; 1 semente para os critérios; a corrida da demonstração com coletor é idêntica à de fundição + lenha, porque os números da P22 só afetam a forja.

### 2.1 Por que a lenha não repetiu o resultado da bancada

A proposta (entrega 2) trazia 19% a 22% de espera do coletor, medidos na bancada, e avisava que o desenho oficial "precisa ser medido de novo": a bancada guardava um crédito de compra em memória, o oficial não guarda estado. Medido de novo no código real (coletor, semente 1, 40 dias). Os contadores existem só em cópias descartáveis; com eles, o estado final do mundo é idêntico ao da corrida sem eles.

| Coletor, semente 1 | Parado | Moedas do coletor no 10º / 20º / 30º / 40º dia | Lenha comprada pelos moradores, por dezena de dias |
|---|---|---|---|
| Hoje | 95% | 291 / 292 / 292 / 292 | — |
| Bancada (crédito em memória, sem a regra da fundição) | 21% (19% e 22% nas sementes 2 e 3) | 438 / 893 / 1.451 / 2.204 | 218 / 327 / 322 / 282 |
| Código oficial, só a lenha, reserva de 2 dias (a regra da DEC-248) | 48% | 489 / 819 / 1.459 / 1.560 | 334 / 298 / 263 / 137 |
| Oficial, lenha + fundição, reserva de 2 dias | 55% | 410 / 696 / 836 / 944 | 338 / 282 / 148 / 137 |
| O mesmo, reserva de 1 dia | 50% | 424 / 735 / 961 / 1.078 | 347 / 304 / 165 / 151 |
| O mesmo, sem reserva | 47% | 461 / 912 / 1.062 / 1.215 | 394 / 343 / 166 / 163 |

**O que as medições mostram**
- **A reserva não é a causa.** Passar de 2 dias para 1 dia e para nenhum muda o parado só de 55% para 50% e 47%. Ela pesa no povoado C, onde os moradores têm poucas moedas (na corrida com a fundição, a reserva recusa de 71% a 84% das compras de C), mas C compra pouco também na bancada.
- **A lenha do povoado A acaba.** A é o que mais compra (181 / 175 / 139 compras por dezena sem nenhuma recusa por saldo). Do 11º ao 30º dia o mercado de A não tem caixa para comprar lenha do coletor (10 a 39 moedas por visita, o que paga 3 a 4 unidades) e o estoque dele chega a zero no 29º dia (só a lenha) ou no 20º (com a fundição). Sem lenha à venda, as compras de A caem a zero. Na bancada o coletor vendeu 385 unidades a A (138 / 111 / 71 / 65 por dezena) e A seguiu abastecido.
- **Onde há espaço para vender, a lenha vale 1 moeda.** Em B e C o estoque fica no teto (cerca de 72 em B e 530 em C) e o mercado paga 1 moeda por unidade ao coletor, enquanto o morador paga cerca de 3. Só A pagaria mais (de 2,6 a 8), mas sem caixa.
- **A regra da fundição pesa pouco aqui:** 48% sem ela, 55% com ela.

**Não está provado:** por que o mercado de A teve caixa para comprar do coletor na bancada e não no código oficial. Só se sabe que o caixa de A no fim do dia é quase zero nos dois, e que na bancada o crédito de cada morador começa do zero, de modo que A comprou 120 unidades nos 10 primeiros dias contra 181 a 186 no oficial. É uma diferença observada, não uma causa demonstrada, em 1 semente. **Resolvido em 09/12: a causa é o dia da compra (seção 2.2).**

**Conclusão:** a regra da DEC-248 como está implementada (compra em dia fixo, uma unidade, sem crédito guardado) leva o coletor de 95% para cerca de 50% parado, e não para menos de 30%. A diferença para a bancada está no abastecimento de A e no caixa dele, não na reserva. A causa de fundo é a da seção 1: os mercados ficam sem dinheiro (aqui, o de A).

### 2.2 A causa provada: o dia da compra dos moradores (09/12)

Teste curto no código oficial (coletor, só a lenha, 40 dias, 3 sementes). A **única** mudança é o dia em que o morador compra (o de sempre é `(dia + id) % 7`, um dia diferente por morador; no teste é `dia % 7`, o mesmo para todo o povoado).

| Dia de compra dos moradores | Parado (sem. 1 / 2 / 3) | Moedas do coletor no 40º dia | Madeira de A no 30º dia | Compras dos moradores em A, do 11º ao 40º dia |
|---|---|---|---|---|
| Um dia por morador (como no #342) | 48% / 48% / 48% | 1.560 / 1.528 / 1.407 | 0 / 0 / 0 | 2.252 / 1.892 / 2.044 |
| O mesmo dia para o povoado | 24% / 22% / 25% | 2.290 / 2.736 / 2.531 | 43 / 23 / 61 | 3.258 / 3.306 / 3.139 |
| Bancada (para comparar) | 21% / 19% / 22% | 2.204 / 2.827 / 2.513 | 38 / 33 / 28 | 3.473 / 3.353 / 3.291 |

**Por que** (hora a hora no mercado A, 12º dia, semente 1): a folha dos postos é paga **toda hora, antes de qualquer compra do mercado**, tudo ou nada por posto. No oficial entram 48 moedas no dia, em gotas de 0 a 24 por hora, e a folha leva 42: o caixa de A fica entre 0 e 19 o dia inteiro, não paga madeira ao coletor (3 moedas) nem repõe o estoque; entre o 25º e o 30º dia a madeira de A zera e as compras dos moradores de A caem a zero (nenhuma entrada do 30º ao 40º dia). Na bancada, onde as compras chegam juntas, entram 74 a 130 moedas numa só hora, o caixa chega a 131 e dura até as 14 h: a folha leva 106 e o coletor recebe 45.

**O que isso não resolve:** sozinho, o dia comum não fecha o laço. No 40º dia os três mercados terminam com 0 a 2 moedas, como antes, e a madeira de A ainda cai (18). Só adia o travamento. A seção 2.3 trata disso.

### 2.3 O que mantém os mercados pagando por mais tempo: a folha dos postos só nas horas de serviço (09/12)

Código oficial, cópias descartáveis, só `--headless`; jogador roteirizado (não é uma pessoa); 40 dias; 3 sementes (1, 2 e 3). **Nada integrado.** O código das mudanças novas está no rascunho #354 (desligado por padrão); com os dados do pacote de 2 por semana, a corrida de 40 dias do coletor, semente 1, termina com o mesmo hash de estado completo da cópia medida aqui. Cada linha soma à de cima:

1. **Lenha do #342 como está** (compra defasada por morador).
2. **Dia de feira:** todos os moradores compram no mesmo dia da semana (seção 2.2).
3. **Folha dos postos só nas horas de serviço:** o posto continua pagando 1 moeda por hora **de trabalho**, mas deixa de pagar as 24 horas do dia. Guarda 7–13 e 15–20, estalajadeiro 9–14 e 15–21 (as horas de trabalho da rotina). Os 30 trabalhadores de posto passam de 24 para 11 moedas por dia (a folha total, de 720 para 330 por dia). Nenhum salário, preço ou moeda muda e nada é criado.
4. **Regra da fundição** (#338): é o **pacote**, com 2 compras de lenha por semana, como a DEC-248.
5. O mesmo pacote com **3 compras por semana**. Cada dia de compra é uma lenha, então 3 por semana **muda o número da DEC-248** (“cerca de 2”) e vira emenda dela.

**Coletor**

| Arranjo | Parado (sem. 1 / 2 / 3) | Perda líquida dos mercados para os moradores, 40 dias (folha menos compras) | Caixa no 40º dia: B / C | Madeira de A no 30º dia | Moedas do jogador; nível de coleta |
|---|---|---|---|---|---|
| 1. Lenha do #342 como está | 48 / 48 / 48% | 5,8 / 6,0 / 6,0 mil | 0 / 0 | 0 / 0 / 0 | 1.560 / 1.528 / 1.407; 17 |
| 2. + dia de feira | 24 / 22 / 25% | 5,1 / 4,6 / 5,0 mil | 0 / 0 | 43 / 23 / 61 | 2.290 / 2.736 / 2.531; 18 |
| 3. + folha só nas horas | 19 / 17 / 21% | 1,1 / 1,8 / 1,5 mil | 2.720–3.196 / 1.962–2.010 | 105 / 104 / 105 | 1.481 / 1.468 / 1.464; 19 |
| 4. + fundição (**pacote, 2 por semana**) | **53 / 52 / 50%** | 1,7 / 1,9 / 1,8 mil | 3.069–3.201 / 1.870–1.928 | 120 / 120 / 120 | 1.329 / 1.380 / 1.376; 18 |
| 5. pacote com **3 por semana** | **27 / 26 / 26%** | 0,7 / 0,9 / 0,8 mil | 3.506–3.665 / 1.854–2.028 | 87 / 90 / 90 | 1.975 / 1.982 / 1.956; 22 |

A folha dos mercados em 40 dias vai de 17,1–17,6 mil (linha 1) para 11,3–11,4 mil (linhas 3 e 4) e 12,1 mil (linha 5). O mercado de A termina com 0 a 21 moedas em todas as linhas.

**Ferreiro**

| Arranjo | Metal por dia (dezenas 1 / 2 / 3 / 4) | Nível da forja no 10º / 20º / 40º dia | Dia em que a forja chega ao nível 20 | Parado | Moedas no 40º dia (começa com 100) |
|---|---|---|---|---|---|
| Jogo de hoje (sem. 1) | 4,8 / 0 / 0 / 0 | 8 / 8 / 8 | — | 95% | 38 |
| #338 + #342 como estão (sem. 1) | 8,4 / 12,3 / 3,6 / 0,3 | 13 / 19 / 21 | 21 | 22% | 25 |
| Folha por horas + dia de feira, **sem** a fundição (3 sementes) | 4,8 / 0 / 0 / 0 nas 3 | 10 / 12 / 13 nas 3 | nunca | 56 / 53 / 53% | 277 / 246 / 247 |
| Pacote, 2 por semana, sem. 1 | 7,2 / **0** / 12,9 / 10,5 | 10 / 13 / 22 | 29 | 40% | 11 |
| Pacote, 2 por semana, sem. 2 | 12,0 / 12,0 / 13,5 / 11,7 | 15 / 21 / 23 | 17 | 9% | 7 |
| Pacote, 2 por semana, sem. 3 | 6,3 / 10,8 / 14,4 / 11,1 | 10 / 19 / 23 | 21 | 18% | 3 |
| Pacote, 3 por semana, sem. 1 | 11,7 / 12,9 / 12,0 / 12,0 | 16 / 21 / 23 | 17 | 5% | 27 |
| Pacote, 3 por semana, sem. 2 | 6,6 / 12,0 / 11,7 / 9,6 | 11 / 19 / 23 | 21 | 19% | 31 |
| Pacote, 3 por semana, sem. 3 | 10,2 / 12,9 / 12,0 / 11,1 | 15 / 21 / 23 | 18 | 5% | 1 |

**A regra da fundição continua necessária:** sem ela o metal acaba no 10º dia mesmo com a folha corrigida (3 sementes; o ferreiro fica 159 vezes sem metal no mundo na semente 1, e nunca chega ao nível 20). Com a regra da fundição o ferreiro termina com 1 a 31 das 100 moedas iniciais (sem ela, com 246 a 277, mas sem metal e sem passar do nível 13), porque a forja ainda perde dinheiro por peça: nas 6 corridas do pacote a venda das peças rende 3,1 a 4,9 mil moedas e o metal comprado custa 6,3 a 9,9 mil. É a entrega 5 da proposta, que este pacote não trata.

**Contra os critérios** (os mesmos da seção 2; não foram alterados)

| Critério | Pacote, 2 por semana | Pacote, 3 por semana |
|---|---|---|
| Fundição: pelo menos 6 de metal por dia em cada dezena, do 11º ao 30º dia | passa em 2 de 3 sementes (mínimo 10,8); a semente 1 **reprova** a 2ª dezena: 0 de metal (a fundição só compra insumo quando fabricar paga e ficou sem minério e sem lenha do 8º ao 20º dia, com 185 a 256 moedas em caixa; os 58 de metal que já estavam nos mercados bastaram ao ferreiro e a produção volta no 21º dia) | **passa nas 3** (mínimo 11,7) |
| O jogador nunca fica sem metal | passa | passa |
| Fundição: os outros locais com pelo menos 95% de hoje | **reprova na ferramenta** (67%: só nos 10 primeiros dias, como no jogo de hoje); os outros bens ficam em 98% a 106% do jogo de hoje da semente 1 | igual: ferramenta 67%; outros bens 102% a 106% |
| Lenha: coletor parado menos de 30% do tempo | **reprova** (53 / 52 / 50%) | **passa** (27 / 26 / 26%) |
| Sem mortes; dinheiro e bens conservados | passa (138 vivos; criado 21.620, destruído 0, inexplicado 0, em todos os dias) | passa |
| Sem ligar, igual ao jogo de hoje | passa (testes do #354, inclusive os hashes gravados do `test_npc_split_oracle` e do `real_game`) | passa |
| Determinismo | passa (2 repetições, ferreiro e coletor, mesmo hash) | mesmo código; não repetido |

Indicador de circulação (não é critério da seção 2): no 40º dia, nas corridas do pacote, B tem 3,1 a 4,0 mil moedas em caixa, C 1,9 a 5,0 mil e A 1 a 21.

**Aviso do mundo ao fim da corrida.** Em 8 das 26 corridas com jogador (5 de coletor e 3 de ferreiro) a leitura final do mundo (`world.validate()`) devolveu 1 aviso: “[core] EventBus: 1 eventos pendentes não entregues.” É um evento emitido no último passo e ainda na fila no instante da leitura (o jogo entrega os eventos a cada tique). Repeti as 8 com uma segunda leitura 1 minuto de jogo depois da primeira: nas 8 o aviso some (0) e o hash final é idêntico ao da corrida original. **O ponto de leitura de integridade passa a ser esse (1 minuto depois do último passo, fila de eventos entregue)**, sem afrouxar o critério (zero avisos); o hash continua lido antes. O mesmo sintoma no jogo (salvar recusado cerca de 1 s depois de coletar, fabricar ou vender) está na fila do Maestro. A régua da E4/E5 (O1, `regua_v2.py`) reprova qualquer aviso do mundo; lida ao pé da letra, reprovaria essas 8 pelo instante da leitura. Registro aqui sem escondê-lo: dinheiro e bens ficam conservados em todos os dias de todas as corridas e nenhuma acusa problema da bancada.

**Por que o coletor fica parado com a fundição ligada.** Contador do motivo de cada espera (cópia só de leitura, mesma impressão final): nas 3 sementes, 100% das esperas (512, 495 e 481) são “nenhum ponto de coleta serve, com carga na mochila”. O motivo é o **teto de estoque dos mercados, nunca o caixa**: em todas as esperas nenhum mercado tem espaço para o minério, e para a lenha em 503, 486 e 472 (nas outras 9 de cada semente, mochila ou ponto); em nenhuma o que faltava era dinheiro dos mercados. O minério fica no teto porque a fundição, com a regra, só compra quando o metal paga (o coletor junta 26 minérios em 40 dias e vende 24, contra 48 e 44 sem a regra); a lenha fica no teto porque a oferta passa da compra dos moradores. Com 3 por semana a compra nominal sobe 50%, o coletor vende 1.638 lenhas (semente 1) em vez de 1.047 e as esperas caem para 257, 245 e 246 (lenha no teto em 208, 201 e 206 delas). Sem a regra da fundição são 182, 168 e 203 esperas (19%, 17% e 21%).

**O que isto NÃO resolve: 60 dias, sem jogador, 2 sementes**

| Pacote | Caixa de B no 30º / 40º / 50º / 60º dia | Caixa de C no 30º / 40º / 50º / 60º dia | A |
|---|---|---|---|
| 2 por semana, sem. 1 | 3.937 / 3.169 / 2.337 / 1.508 | 3.600 / 2.971 / 2.243 / 1.531 | 1 |
| 2 por semana, sem. 2 | 3.746 / 2.909 / 2.073 / 1.248 | 3.946 / 3.366 / 2.700 / 2.084 | 2 a 3 |
| 3 por semana, sem. 1 | 3.838 / 3.085 / 2.251 / 1.411 | 4.272 / 3.707 / 3.289 / 2.838 | 0 a 4 |
| 3 por semana, sem. 2 | 3.889 / 3.060 / 2.229 / 1.394 | 4.014 / 3.454 / 2.893 / 2.447 | 1 a 10 |

- B e C ainda pagam no 60º dia, mas caem 0,4 a 0,8 mil a cada 10 dias; **projeção linear sobre a última dezena medida, não medição:** B chegaria a zero entre o 75º e o 80º dia e C entre o 80º e o 125º. **O mercado de A fica sem caixa entre o 20º e o 30º dia:** a folha dos 14 postos dele é de 154 moedas por dia e as compras dos moradores de A caem de 134–197 por dia (11º ao 20º dia) para 0–97 (21º ao 30º) e 0 depois.
- A causa é a da seção 1: as compras dos moradores nos três mercados juntos caem de 4,5–5,7 mil (1º ao 10º dia) para 0,34–0,45 mil (31º ao 40º) e 0,14–0,46 mil por dezena do 41º ao 60º, contra cerca de 1,8 mil de folha por dezena. Os moradores têm o dinheiro (15,2 a 16,4 mil das 21,5 mil no 60º dia): falta **motivo para gastar** (comem de graça, FoodStub provisório; a lenha de casa pesa pouco), não dinheiro a quem compra. A direção prevista para o dinheiro voltar aos mercados são os impostos da Fase 4 (DEC-164); **não está demonstrado que resolvam**, e isso só se valida lá. **O pacote adia o fim dos mercados, não o evita.**

**Alternativas medidas e descartadas**
- **Cobrar a refeição de quem pode pagar (H):** na seção 1 quase não cobra (falta comida à venda); na bancada com folha por horas (HK) mantém os mercados ricos (B 8,3 mil e C 3,3 mil no 40º dia), mas o coletor fica 95% parado e termina com 291 moedas; com a lenha dos moradores também (JHK), B 8,7 mil e C 2,6 mil, 82% parado e 498 moedas (1 semente cada).
- **Dia de feira sozinho:** só adia (seção 2.2).
- **Folha por horas com a compra defasada** (1 semente): 47% parado.
- **Reserva de caixa:** não autorizada; não testada aqui.

**Como reproduzir.** Código: #338, #342 e #354. Dados (todos desligados na data deste relatório): `data/economy/service_hours.json` com as 4 janelas acima (uma linha por janela: `id`, `occupation_id`, `from_hour`, `to_hour`); `"only_if_profitable": true` na receita `smelt_metal`; `"household_use": true` no bem `wood`; `household_units_per_week` 2 (ou 3) e `household_reserve_days` 2 em `npc_params.json`. Medidor: o jogador roteirizado (versão de 07/12 em `../e45-07-12/medir_jogador.gd.txt`; a das corridas de 09/12, com a decisão de coleta que respeita o espaço do mercado, em `../fabricacao-09-12/medir_jogador.gd.txt`), em cópia descartável, `--headless`, com contadores só de leitura que não vão para o repositório (mesma impressão final com e sem eles).
