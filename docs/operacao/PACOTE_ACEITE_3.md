# Pacote de aceite 3 — LW-100, LW-147, LW-148 e LW-101: já no `main`, esperando o seu aceite

Preparado em 30/11/2026 sobre o `main` 034a871 (CI verde nesse commit e no 0b3b9c2, o último com código). **Nenhuma tarefa foi marcada como aceita e o `ROADMAP_STATUS.md` não foi alterado:** o aceite formal é seu, e o `ROADMAP_STATUS.md` é arquivo protegido (atualizar o placar pede a sua autorização: P5 em [PENDENCIAS.md](PENDENCIAS.md)). Levantei o roadmap, os contratos e os testes por leitura (contei as funções `test_` de cada arquivo); o CI verde do `main` mostra que passam, e nada foi reexecutado além dele.

**Como o placar conta.** Conta **tarefa numerada**; subtarefa com letra ou parte (100b1, 148 parte 2a…) **não entra**. Aceitar LW-100 e LW-147 soma **2 tarefas numeradas**; a LW-148 e a LW-101 ficam de fora, pelos motivos abaixo. O `ROADMAP_STATUS.md` traz a data de 14/11/2026 (11 de 30 na Fase 3); aceites posteriores só entram nele quando você autorizar a atualização (P5).

| Grupo | Tarefa | Proposta |
|---|---|---|
| A. Integrada e verificada (aguarda o seu aceite) | LW-100 fluxo agregado (`TradeFlow`) | **aceitar** |
| A. Integrada e verificada (aguarda o seu aceite) | LW-147 habilidades por uso | **aceitar** |
| B. Parcial | LW-148 itens e inventário do personagem | **não aceitar a tarefa inteira agora** (falta 1 de 6 critérios) |
| C. Decisão sua | LW-101 SP7, equivalência de comércio | **não aceitar agora** (o fechamento é a sua decisão P9) |

## A1. LW-100 — o fluxo agregado entre mercados
- *Em linguagem de jogador:* além dos comerciantes que viajam de verdade, o mundo tem um "carreto automático" por estrada: uma vez por dia ele tira um lote de um mercado e o entrega no outro depois do tempo da estrada, sem ninguém andando. O risco da estrada corta parte do envio; estrada fechada segura o lote e a reaberta o retoma; nada de bem ou dinheiro nasce ou some. **No jogo real a chave do fluxo está DESLIGADA:** ligá-la é a P7 (classe 4, depende da P9).
- *Critério (linha 790):* o fluxo move estoque entre mercados com atraso; rota fechada interrompe; risco reduz a entrega esperada; conservação de bens.
- *Evidência:* 11 arquivos de teste, 75 testes. **Atraso:** `test_economy_flow_dispatch` (8: envia no começo do dia e o destino só ganha na hora da entrega; a entrega que cai numa hora cheia vale naquela hora), `test_flow_rule` (10: a entrega é a primeira hora cheia). **Rota fechada:** `test_economy_flow_route_state` (9: fechar segura o lote e reabrir o retoma, a rota fechada não envia, o lote já vencido chega, caravana e lote da mesma rota usam o mesmo evento). **Risco:** `test_flow_rule` (risco 0 não corta nada e 10.000 não envia nada, o corte soma exatamente o piso da fração), `test_economy_flow_limits` (7: risco 0 entrega tudo; o resto do corte fica guardado). **Conservação:** `test_goods_are_conserved_and_the_transit_owner_matches_the_lots_at_every_hour`, `test_no_money_moves`, `test_economy_flow_property` (fechamentos aleatórios, determinístico, o fluxo roda antes da produção da mesma hora); mais `_cadence` (2), `_queries` (6), `_save` (10), `_wiring` (5), `test_flow_book` (9) e `test_flow_params` (7).
- *PRs:* #190 (contrato, aprovado por você em 27/11), #191, #192, #193, #194, #195, #196, #202 (rota fechada segura e reaberta retoma) e #203 (o jogo montado carrega o `flow_params.json`).
- *Hashes:* nenhum valor de referência foi regravado (DEC-175); com a chave desligada o jogo novo é idêntico ao de antes.
- *Ressalva:* a medição do SP7 (seção C) mostrou que o fluxo, com 1 lote por dia, **move bem mais** que os comerciantes sem NPCs; isso não afeta os critérios da LW-100, só a decisão de ligar.
- **Proposta: aceitar.**

## A2. LW-147 — habilidades por uso
- *Em linguagem de jogador:* quem usa uma habilidade melhora nela: o ganho diminui quanto mais alto o nível, uma tarefa mais difícil rende mais, e o nível cai num dos três patamares (Aprendiz, Profissional, Mestre). Há 4 habilidades em dados (corpo a corpo, arco, furtividade e comércio); o progresso entra no save e um jogo novo, sem uso, salva e calcula o hash exatamente como antes.
- *Critério (linha 1148):* ganho diminui com o nível; dificuldade acima do nível rende mais; ida e volta de save; vale para jogador e T2/T3.
- *Evidência:* 39 testes (+ 9 da ligação no jogo montado). **Ganho:** `test_skill_rule` (13: `test_the_gain_falls_as_the_level_rises_for_the_same_difficulty`, o piso do ganho, o teto, os patamares nos limites). **Dificuldade:** `test_the_same_difficulty_pays_the_base_and_a_harder_one_pays_more`. **Save:** `test_character_skills` (18: ida e volta pelo JSON, save antigo carrega e salva igual, jogo novo igual ao de antes, o que o `load` recusa e o `validate` aponta). **Vale para qualquer ator:** o comando guarda o progresso por ator (`test_two_actors_and_two_skills_progress_independently`); `test_skill_defs` (8) confere o arquivo `data/character/skills.json`; `test_character_wiring` (9) confere que o jogo montado entrega os dados reais.
- *PRs:* #204 (dados e regra pura), #206 (`request_use_skill`, `peek_skill`, o evento `SkillImproved` e o save), #211 (o `app` passa os dados reais ao personagem).
- *Ressalva (não é critério):* o comando existe e funciona para o jogador e para qualquer NPC, mas **quem o chama ainda não existe**: a coleta (LW-160d) e o combate (LW-150 em diante) o chamarão. Hoje nenhuma ação do jogo ganha habilidade sozinha.
- **Proposta: aceitar.**

## B. LW-148 — itens e inventário (parcial: 5 de 6 critérios)
- *Em linguagem de jogador:* o personagem carrega itens como peças únicas (cada espada tem a sua qualidade, de 1 a 100, que cai em Comum, Bem-feito ou Excelente), com peso e um limite de carga que não deixa passar um grama; equipa em espaços (troca se ocupado), o item gasta e quebra no zero sem sumir, e tudo vai para o save.
- *Critério (linha 1149), um por um:* (1) item não está em dois lugares: **com teste** (`test_the_same_item_in_two_actors_is_refused_by_the_load_and_pointed_out_by_validate`); (2) peso e capacidade, o limite exato passa e um a mais é recusado: **com teste** (`test_the_capacity_limit_is_exact_and_one_more_is_refused_without_spending_an_id`, `test_character_items_limits`, e a capacidade do jogador vem da economia em `test_character_wiring`); (3) a qualidade cai no nível certo nos limites: **com teste** (`test_item_rule`: `test_the_tier_changes_exactly_at_the_limits`); (4) durabilidade zero deixa o item inoperante sem destruí-lo: **com teste** (`test_zero_durability_is_inoperative_and_one_is_not`, `test_wear_goes_down_to_zero_and_publishes_item_broken_exactly_once`); (5) **receita do ferreiro produz instância com qualidade: SEM implementação nem teste** (é o contrato 4, rascunho #208, que espera a sua P1); (6) save preserva instâncias: **com teste** (`test_character_items` e `test_character_equipment_save`).
- *Evidência:* 63 testes: `test_item_defs` (8), `test_item_rule` (11), `test_character_items` (22), `test_character_items_limits` (3), `test_character_equipment` (11), `test_character_equipment_save` (8).
- *PRs:* #205 (parte 1: itens em dados e regras puras), #209 (parte 2a: instâncias e inventário), #210 (parte 2b: equipar, desequipar, desgaste, `ItemEquipped` e `ItemBroken`), #211 (ligação ao jogo montado).
- **Proposta: não aceitar a tarefa agora.** Aceitar só as partes (não mexe no placar) e fechar a LW-148 quando a forja (contrato 4) entrar. Saída alternativa, se você preferir: declarar que a LW-148 fecha agora com a ressalva da forja, como fez com a LW-097.

## C. LW-101 — SP7, equivalência de comércio (decisão sua)
- *Em linguagem de jogador:* medi 1 ano de jogo em 2 mercados e 1 estrada, uma vez só com comerciantes e outra só com o fluxo, e comparei preços, estoques e volume.
- *Critério (linha 791):* o relatório mostra a diferença média abaixo do limite que você aprovou; ou plano B (ajustar fórmulas ou usar um só modo), com a decisão registrada.
- *Resultado (PR #213, relatório `docs/economia/sp7_equivalencia_fluxo.md`):* pela **proposta** de limite (5% no preço, 10% no estoque, volume entre 0,85 e 1,15, p95 do preço 15%) o fluxo **não passou em nenhum dos 4 critérios**; mas o cenário dos comerciantes ficou sem dinheiro nos mercados (**inferência**: sem NPCs o lucro não volta; vale para estoque e volume, não para o preço). O limite aceitável é seu e o desenho do cenário também: **P9**.
- *Evidência:* ferramenta `tools/measure_flow_equivalence` e 17 testes (28 alterações de propósito aplicadas à ferramenta, nenhuma sobrevive).
- **Proposta: não aceitar agora.** Responder a P9 (limite e desenho do cenário); depois a LW-101 fecha com o resultado ou com o plano B, e a LW-102 (condicional) é dispensada ou não.

## Fora deste pacote
- **LW-099 (viagem visível dos comerciantes):** as partes estão no `main` (#161, #166, #168, #169, #172, #176), mas é tarefa de tela: o aceite pede a sua conferência na janela (veja o pacote de decisão de 26/11).
- **LW-094, LW-095, LW-103 e LW-104** (a economia que se sustenta sozinha): não estão concluídas e não fazem parte deste pacote.

## Referências que o aceite valida
Os testes de referência de hash passam sem nenhuma regravação (DEC-175): no CI do `main` (0b3b9c2 e 034a871) e na guarda que rodei no último commit do PR #213 (f773eee): `test_npc_split_oracle.gd` (2 testes, 8.823 asserts), `test_game_world_save.gd` (5), `test_merchant_saves.gd` (3), `test_economy_flow_save.gd` (10), `test_character_module.gd` (16) e `tests/test_run_sim.sh`.

## Como aceitar
Responda, por exemplo, **"Aceito LW-100 e LW-147"** (e, se quiser, autorize o Maestro a atualizar o placar do `ROADMAP_STATUS.md`, arquivo protegido). Qualquer outra combinação vale: o Maestro registra a sua frase e só então muda o status.
