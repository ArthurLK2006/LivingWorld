# combat

**Estado (LW-150 e LW-151, tarefas C-1, C-2a, C-2b, C-3a e C-3b): dados, regras e o módulo `combat` registrado no jogo, com save, com as intenções do jogador pela ponte (C-3a) e a leitura para a tela (C-3b).** Ainda não há evento nem tela. Contrato: `docs/modules/combat.md`; o contrato 2 (seção 16) ainda é rascunho, sem o "APROVADO" de Arthur.

- **Responsabilidade (hoje):** definições (`CombatDefs`, `CombatCatalog`), carga e validação (`CombatDefsLoader`), regras (`CombatRules`: dano, estamina, recusas, preparo e recuperação com fila, ataque automático, especial pela arma, alcance e alvo de treino) e o `CombatModule` (`combat`, registrado depois do `npc` quando há os catálogos do `character`).
- **Entradas:** `data/combat/*.json`; as referências dos itens (`CombatDefsLoader.ItemRefs`) e os ids de habilidade, montados pelo `GameModules`; no módulo, as intenções `request_select_target(actor_id, target_def_id)`, `request_clear_target`, `request_set_auto_attack`, `request_use_skill_in_combat`, `request_use_special` e o tempo `request_advance_encounters(dt_ms)`. Quem chama nunca envia distância, dano nem zona: o módulo os calcula das posições e usa a arma e a armadura equipadas.
- **Avanço do tempo:** `CombatRules.advance(clock, dt_ms, fighters, targets)`, uma chamada por avanço do encontro inteiro: o relógio anda uma vez, haja quantos lutadores houver. `fighters` (`CombatRules.Fighter`: combatente, distância e ângulo até o alvo do `engaged_target_id()`) agem na ordem da lista; `targets` são todos os alvos, e o caído volta na hora marcada mesmo sem ninguém mirando. Cada resultado traz `attacker_id` e, nos acertos, `target_id`.
- **Saídas:** `CombatDefsLoader.LoadResult`, ou o erro `COMBAT_DATA_INVALID` com arquivo, item e campo; `CombatRules.AttackResult` e `Result` com os códigos `COMBAT_NO_TARGET`, `COMBAT_NO_STAMINA`, `COMBAT_OUT_OF_RANGE`, `COMBAT_BUSY`, `COMBAT_NO_SPECIAL` e `COMBAT_UNKNOWN_SKILL`.
- **Dados que controla:** relógio, encontros, `CombatantState` e `TrainingTargetState` (`CombatWorldState`), gravados em listas por ordem de ID. Sem encontro e sem alvo caído, o bloco é omitido do save e o relógio zera; `on_load` recusa com `COMBAT_DATA_INVALID` sem mudar nada.
- **Eventos:** não publica nem ouve nenhum.
- **Encontro:** nasce na primeira seleção (o alvo de treino ganha ID aí). Acaba quando o alvo cai, quando o personagem passa de `disengage_distance_cm` ou quando, sem alvo selecionado, não resta golpe, estamina a recuperar nem intervalo. Trocar a arma no meio de um golpe cancela o golpe, sem devolver estamina.
- **Anfitrião:** `has_state()` diz se há algo no bloco (encontro, combatente ou alvo, inclusive o caído que ainda volta). O `SimulationHost` só chama `request_advance_encounters` quando ele é verdadeiro e fora da pausa, com o tempo real do quadro (a velocidade não conta).
- **Leitura para a tela (LW-151 C-3b):** `peek_hud(actor_id)` devolve um `CombatHudQuery` (`combat_hud_query.gd`; a montagem é a função pura `build`): arma, estamina em pontos, fase e golpe em curso, alvo selecionado, as habilidades regulares (sem as especiais de arma), todos os alvos de treino (sem registro no bloco: de pé e com a vida cheia) e a distância que encerra o encontro em metros (`disengage_distance_m`; a tela não oferece selecionar alvo mais longe). Só cópias: não muda o bloco, não pede ID, não anda o relógio e vale na pausa; a arma é sempre a equipada agora (também na pausa); sem combatente, o ator aparece descansado, livre e sem alvo; os instantes `*_ms` valem só na resposta (o relógio volta a 0 quando o bloco esvazia). Sem dano, distância, zona nem texto.
- **Dependências:** `core`, `data` e as consultas públicas do `character` (`peek_character`, `peek_inventory`).
- **Testes:** `tests/unit/test_combat_defs.gd`, `test_combat_state.gd`, `test_combat_rules.gd` (inclui a igualdade com o SP6), `test_combat_flow.gd`, `test_combat_module.gd`, `tests/integration/test_save_compat_combat.gd` (módulo real), `tests/unit/test_bridge_player_combat.gd` (as intenções pela ponte), `tests/unit/test_bridge_combat_hud.gd` (a leitura para a tela, pela ponte) e `tests/integration/test_sim_host_combat.gd` (o host faz o encontro andar).

## Números: todos são HIPÓTESE DE TESTE [HIP]

Status: **SP6** = jogado por Arthur no spike (`docs/decisions/0008-spike-sp6-combate.md`). **Contrato** = valor de trabalho do contrato ou de `docs/fase-5/dados.md`, nunca jogado. **Aguarda Arthur** = sem fonte, proposto no contrato 2 (16.10) para a Prova 1. **Implementação** = o contrato não traz o número; foi feita a escolha mais simples.

| Arquivo | O quê | Valor | Status |
|---|---|---|---|
| `combat_params` | ataque automático: dano, intervalo, estamina | 6, 1500 ms, 4 | SP6 |
| `combat_params` | estamina: máximo, ganho por segundo, espera | 100, 12, 1000 ms | SP6 |
| `combat_params` | tolerância de alcance; *buffer* | 50 cm; 200 ms | SP6 |
| `combat_params` | passo do relógio do encontro | 50 ms | Contrato |
| `combat_params` | distância que encerra o encontro | 4000 cm | Contrato |
| `combat_params` | `character_max_hp` (vida inicial) | 100 | Aguarda Arthur |
| `combat_params` | `skill_use_difficulty` | 10 | Implementação |
| `combat_params` | sem arma (`unarmed_weapon_id`) e sem armadura (`no_armor_id`) | `weapon_fists`, `armor_none` | Contrato |
| `combat_skills` | pesado, rápido, perfurante | 700/900/30/30; 200/400/10/12; 400/600/16/20, fura 50% | SP6 |
| `combat_skills` | `sword_power_strike` (preparo/recuperação/dano/estamina) | 900/1100/40/40, não fura | Aguarda Arthur (o id é Implementação) |
| `weapons` | espada: alcance, dano | 250 cm, 100% | SP6 |
| `weapons` | punhos: alcance, dano; sem especial | 150 cm, 50% | Contrato |
| `weapons`, `armors` | habilidade treinada; desgaste por golpe | `melee`; 1 | Contrato |
| `armors` | redução: nenhuma, leve, pesada | 0, 25, 50% | SP6 |
| `position_zones` | frente, lado, costas (ângulo, dano) | 60/100%, 120/125%, 180/150% | SP6 |
| `training_targets` | vida, volta, distância do nascimento | 200, 3000 ms, uns 8 m | SP6 |
| `training_targets` | armadura | `armor_light` | Aguarda Arthur |
| `training_targets` | posição (8 m a oeste de `a_home_01`) e frente (270 graus, virada para o nascimento) | 27700, 54200 | Implementação |

`facing_deg` segue o *yaw* do Godot em graus: 0 olha para -Z, 90 para -X, 270 para +X. As chaves `name_key` (`combat_skill.*`, `weapon.*`, `armor.*`) ainda não têm texto em `data/text/`.

## Ainda não está nos dados

- `s1_step_ms`, `wounded_below_permille`, `max_embodied_combatants`, `think_interval_ms`, `weapon_claws` e `default_loadouts.json`: entram com o inimigo que reage e as criaturas (LW-155 a LW-158).
- Esquiva (LW-153c) e derrota (LW-156). Machado, arco e armadura média: PR de dados próprio.
- `character_max_hp` fica aqui só enquanto não existe o `body_params.json` do `character` (LW-156), o dono definitivo da vida.
