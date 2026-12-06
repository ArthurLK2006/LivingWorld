# Consumo de bens que não são comida (flag J): resultado de 06/12/2026
Experimento, fora do `main`. V3 = flags A,B,F,G,H; J1 a J4 = V3 + J. 60 dias, sementes 1 a 3, médias dos dias 51 a 60. Tabela completa em `resumo.md`; CSV e logs em `saida/`; para repetir: `rodar_tudo.sh`.
O morador (comerciante não) compra no mercado do próprio povoado, ao preço dele, pelo `request_trade` (`Ledger`) quando termina uma refeição, e o bem é destruído (`consumed`). Un./morador/semana: J1 madeira 2; J2 + tecido 1; J3 + ferramenta 0,25; J4 = 4, 2 e 0,5; J4r0 = J4 sem reserva (extra). Reserva: 2 dias de refeição (cerca de 24 moedas).

| | V3 | J1 | J2 | J3 | J4 | J4r0 |
|---|---|---|---|---|---|---|
| Lotes por dia | 18,3 | 20,6 | 16,9 | 13,7 | 10,0 | 10,1 |
| Locais com 0,5 lote/dia ou mais (de 14) | 4 | 4 | 4 | 4 | 3 | 3 |
| Refeições pagas / grátis por dia | 152 / 207 | 157 / 205 | 131 / 218 | 104 / 230 | 68 / 245 | 68 / 245 |
| Caixa dos mercados no dia 60 | 4 352 | 4 634 | 5 539 | 6 155 | 7 572 | 7 793 |
| Moedas dos moradores no dia 60 | 5 023 | 4 317 | 3 066 | 2 621 | 1 081 | 930 |
| Moedas dos locais no dia 60 | 11 878 | 12 264 | 12 332 | 12 084 | 12 108 | 11 895 |
| Vivos no dia 60 (de 138) | 138 | 138 | 138 | 138 | 138 | 138 |
| Renda / gasto por morador por dia (moedas) | 3,90 / 3,91 | 4,04 / 4,17 | 3,42 / 3,40 | 2,79 / 2,83 | 2,06 / 2,05 | 2,06 / 2,07 |
| Gasto em J por morador por dia (moedas) | 0 | 0,12 | 0,12 | 0,30 | 0,38 | 0,44 |
| Demanda de J atendida (o resto: sem saldo) | - | 13% | 6% | 4 a 6% | 4 a 6% | 4 a 6% |

**Quais locais:** só os 4 de grão passam de 0,5 lote/dia. Com J surgem lotes pequenos de madeira (A 0,4, só em J1; B 0,3 a 0,7), tecido (B 0,2 a 0,4), lã (B 0,2 a 0,4) e pão (B até 0,1); a madeira acompanha a demanda 1 para 1 (4 un./dia = 0,7 lote/dia). C (minério, metal, ferramenta), farinha e tábua de A nunca produzem; a ferramenta consumida sai do estoque que os mercados já tinham. Em J4 os dois grãos de A param (menos refeições pagas).
**Conservação de moeda:** em todas as variantes a soma de todos os saldos de todos os donos é 21 520 no dia 0 e no dia 60; criada 21 520 (só `game_start`), destruída 0, não explicado 0, moeda e bens conferem todo dia. A moeda do consumo vai do morador ao caixa do mercado.
**Neutralidade sem J:** V3 nas 3 sementes dá CSV byte a byte igual e o mesmo hash de 05/12; `provar_neutralidade.sh 5`: sem flags = base do `main` (11f5e01b...), com H diferente: OK.
**Limites:** sem deslocamento até o mercado; demanda não atendida se perde; só V3+J (V0+J não rodou); a demanda realizada foi cerca de 80% da nominal (J1: 30,4 contra 37,7 un./dia), causa não investigada.
**Conclusão:** nenhuma intensidade basta para reativar os locais parados e os moradores não aguentam o gasto: a renda média (3,9 moedas/dia) já vai toda para a comida (3,9/dia); o consumo só passa se tirar da comida (pagas 152 para 68/dia em J4) e a renda cai a 2,1. Só J1 é tolerável e quase não muda nada; o dinheiro parado em V3 está nos locais (11,9 mil), não nos moradores (5,0 mil).
