# E4a: diagnóstico sistêmico da sustentabilidade das cadeias produtivas (02/12/2026)

Experimento EXPERIMENTAL e só de leitura: nada daqui vai para o `main`. Não altera `src/`; os dados (`data/economy/*.json`) só mudam numa cópia durante cada rodada de choque e são restaurados (`git diff -- data` vazio ao fim). Nenhum dinheiro foi criado fora do jogo; o capital de teste do jogador (cenários `d_*`) é contado e vem no CSV `jogador` e `fim`.

## Como repetir
- Harness: `exp_sist.gd.txt` (copiar para `tests/integration/exp_sist.gd`; é um `GutTest` com UM teste, `test_mundo`). Ele abre o jogo real do app (`SaleCycleGame`) com a semente pedida e, sem jogador, só deixa o relógio andar. Um `Recorder` (subclasse de `TradeEngine`, mesma lógica) registra toda ordem por ator, mercado, bem e lado, e toda recusa com o código.
- Fila: `rodar_sist.sh <pasta-de-logs> <rotulo>:<choque>:<dias>:<semente>:<jogador-por-dia> ...` (um Godot por vez, `--headless`, `nice -n 10`, stdin fechado; restaura os JSON antes e depois de cada rodada). Choques de dados em `dados_choque.py`: `ore_meio`, `madeira_meio` (estoque inicial pela metade nos 3 mercados), `caixa_meio` (mercado 3000 para 1500), `pao_sem_demanda` (o pão deixa de aliviar a fome: nenhum NPC o compra), `metal_mais25`, `metal_menos25` (valor base do metal 20 e 12).
- Resumo: `resumir_sist.py <logs> <saida> <rotulos...>` escreve `saida/sist_<rotulo>.csv` (um resumo por dia) e `saida/sist_<rotulo>_<tipo>.csv` (um por tipo de linha, com cabeçalho). Leituras: `analise_sist.py <saida> <worktree> <secao> <rotulos...>` (teoria, demanda, solvencia, mercado, caixa, falhas, efeitos, fluxo).
- Variáveis do teste: `E4_LABEL`, `E4_DAYS`, `E4_SEED`, `E4_PLAYER` (compras de metal por dia; 0 = sem jogador).

## Convenções dos CSV
- Dia `k` = as 24 horas depois da hora 24(k-1); dia 0 = estado inicial. Estoque, preço e saldo são do FIM do dia; horas, folha e ordens são o acumulado do dia. `bens` e `dinheiro` são acumulados desde o início do jogo.
- `sitio`: uma linha por local e dia (equipe, saldo, dinheiro dos trabalhadores, eficiência, horas por motivo `RUN`/`NO_WORKER`/`NO_INPUT`/`NO_FUNDS`/`OUTPUT_FULL`, horas e moedas de folha, estoque do local). `OUTPUT_FULL` é a parada por falta de comprador OU de espaço (a regra E do `production_book.gd` usa o mesmo motivo).
- `mercado`: saldo do mercado, estoque, alvo, teto de compra (2 x alvo), preço de tabela, ask, bid e escassez. `comercio`/`falha`: ordens aceitas e recusadas por ator (`a_work_01`..., `npc`, `merchant`, `player`), mercado, bem e lado. `posto`: horas pagas pelos postos de serviço (o evento `WagesPaid` dos postos NÃO traz a lista de pagos, então as moedas saem de `service_posts.json`: equipe x salário por hora).
- `npc`, `caixa`, `dinheiro`, `bens`: vivos e mortos, dinheiro dos NPCs, soma por tipo de dono e conservação, o `Ledger` por motivo e os bens criados e destruídos por motivo.

## O que NÃO cobre
Não há suspensão de 10 dias da demanda de pão: sem mudar código só dá para tirar o pão da lista de comidas pelos 60 dias (cenário `c_pao`, mais severo). Não mede desempenho, não passa de 90 dias (o `FoodStub` de C ainda tinha comida), não varia a distribuição dos NPCs nem muda parâmetro algum (isso é a E4b).

## Resultado resumido (detalhe no relatório entregue ao Maestro)
- Sem jogador, as três sementes (1, 7 e 12345; 90 dias) dão o MESMO resultado: nenhuma das 14 unidades se sustenta. O caixa dos mercados fica abaixo de 50 moedas no dia 9 (A), 31 a 32 (B) e 22 a 29 (C); os NPCs terminam com 99,5% das moedas (9720 para cerca de 21480); ninguém morre (o `FoodStub` alimenta de graça); a eficiência de todos os locais cai a 30% (manutenção não paga) por volta do dia 30.
- Margem medida por lote (dias 1 a 10, semente 1): de -0,1 (tosa de lã) a -22,5 (moagem); nenhuma receita fecha positivo. Teórico nos preços BASE com a folha de todos os atribuídos: moagem -12,3, serraria -14,3, fundição -5,4, grão de A -0,4.
- Balanço de 90 dias (semente 1): os mercados pagaram 23258 e receberam 14261 (o déficit é o caixa inicial de 3 x 3000); a folha dos postos de serviço (13516, paga pelo caixa do mercado) é 79% de todo o salário que os NPCs receberam (17086); os NPCs gastaram só 5627 em comida.
- Conferência: `saldo(dia) = saldo(dia-1) + vendas - compras - folha` fecha em todas as 1260 linhas local-dia; a conservação do dinheiro fecha em todo dia de todas as rodadas.
- Os cenários de choque (a_ore, a_madeira, b_caixa, c_pao, d_jog1, d_jog3, e_mais25, e_menos25) estão em `saida/sist_<rotulo>*.csv`; os de 60 dias (a_*, b_caixa) são completos; os demais, mais curtos por limite de chamadas (ver o `fim` de cada rodada).
