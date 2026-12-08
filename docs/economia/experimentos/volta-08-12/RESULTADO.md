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
