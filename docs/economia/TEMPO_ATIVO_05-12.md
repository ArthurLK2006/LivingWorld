# Tempo ativo da progressão até Profissional (05/12/2026)

Pedido de Arthur: medir o tempo de dedicação (fabricação, coleta, preparação, negociação, deslocamento, espera por estoque, indisponibilidade econômica) **antes** de mexer nos limiares. Nenhum dado, regra ou limiar foi mudado.

**Como foi medido:** cálculo com a regra real de habilidade (`skill_rule.gd`), os dados do jogo (`skills.json`, `forge_recipes.json`, `resource_nodes.json`, `places.json`, `pois.json`), as velocidades do jogador (andar 4 m/s, correr 7 m/s) e o relógio (1 minuto de jogo = 1,25 s reais a 1x; 1 dia de jogo = 30 minutos reais). Disponibilidade de metal: matriz do experimento do circuito (sem jogador, hoje).
**Não é** um jogador-robô caminhando no jogo: o tempo de negociar e preparar é **hipótese** (10 s por ciclo de compra ou venda), e a venda recusada por mercado sem dinheiro vem da leitura do código (`ECON_MARKET_NO_FUNDS`).

## Resultado (nível 25, Profissional; tempos a 1x, andando)

| Parcela | Forja (só a espada está liberada) | Coleta (madeira no povoado A e minério no B) |
|---|---|---|
| Usos necessários | **228 espadas** (684 de metal) | **cerca de 650 coletas** |
| Fabricar ou coletar (barra) | 1,6 h | 2,8 h |
| Deslocamento | 0,3 h | 3,9 h (2,0 h até o mercado e 1,9 h entre os dois nós); correndo, cerca de 2,2 h |
| Negociar e preparar (hipótese) | 0,6 h | 0,5 h |
| **Soma ativa** | **cerca de 2,5 h** | **cerca de 7 h** |
| Espera por estoque | **sem fim:** os mercados têm cerca de 60 de metal e não recebem mais (a fundição só produz no 1º dia) = 20 espadas = **nível 13** | os nós renovam 28 coletas por dia: **no mínimo 23 a 26 dias de jogo (12 a 13 h reais a 1x)** |
| Indisponibilidade econômica | cada espada perde cerca de 26 moedas (compra 3 de metal por cerca de 56, vende por 30); com as 100 moedas iniciais, só 2 espadas (3 se vender a do kit): nível 3 ou 4 | a mochila enche em 3 ou 4 coletas e não há descarte; quando os mercados secam (cerca de 10 dias), a venda é recusada e a coleta **trava** |

Outros níveis de referência: a armadura leve (dificuldade 45) renderia muito mais (26 usos até o 25), mas exige o instrutor, bloqueado. Mestre (60) pela espada: 3.518 usos.

A simulação com jogador de 02/12 concorda: hoje ele fabrica 20 espadas e para por falta de metal.

## O que isso significa
1. **Hoje nenhuma das duas profissões com ação no jogo chega a Profissional.** A forja para no metal; a coleta para no dinheiro dos mercados.
2. A meta de 6 a 10 h ativas já seria atendida pela coleta (cerca de 7 h) **se** houvesse venda; a forja ficaria abaixo (cerca de 2,5 h) **se** houvesse metal e dinheiro.
3. **Recomendação:** não mudar limiares nem custos agora. Primeiro resolver a oferta de metal e a solvência dos mercados (experimento em andamento); depois medir de novo com um jogador-robô que caminha e vende de verdade.
