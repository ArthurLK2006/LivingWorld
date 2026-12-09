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

**Não está provado:** por que o mercado de A teve caixa para comprar do coletor na bancada e não no código oficial. Só se sabe que o caixa de A no fim do dia é quase zero nos dois, e que na bancada o crédito de cada morador começa do zero, de modo que A comprou 120 unidades nos 10 primeiros dias contra 181 a 186 no oficial. É uma diferença observada, não uma causa demonstrada, em 1 semente.

**Conclusão:** a regra da DEC-248 como está implementada (compra em dia fixo, uma unidade, sem crédito guardado) leva o coletor de 95% para cerca de 50% parado, e não para menos de 30%. A diferença para a bancada está no abastecimento de A e no caixa dele, não na reserva. A causa de fundo é a da seção 1: os mercados ficam sem dinheiro (aqui, o de A).
