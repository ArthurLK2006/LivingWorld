# combat

**Estado (LW-150, tarefas C-1 e C-2a): dados, validação e regras puras com estado em memória.** Não há módulo registrado no `World`, save no jogo, evento nem tela (tarefa C-2b em diante). Contrato: `docs/modules/combat.md`; o contrato 2 (seção 16) ainda é rascunho, sem o "APROVADO" de Arthur.

- **Responsabilidade (hoje):** definições do combate (`CombatDefs`, `CombatCatalog`), carga e validação (`CombatDefsLoader`) e as regras (`CombatRules`): dano, estamina, recusas, preparo e recuperação com fila, ataque automático, especial pela arma, alcance e alvo de treino.
- **Entradas:** `data/combat/*.json`; as referências dos itens do jogo (`CombatDefsLoader.ItemRefs`: id do item e `combat_def_id`) e os ids de habilidade, montados por quem chama `load_dir` (o combate não conhece as classes do `character`); nas regras, distância (cm), ângulo (0 = de frente, 180 = pelas costas), ids de arma e armadura e o `dt` em ms.
- **Avanço do tempo:** `CombatRules.advance(clock, dt_ms, fighters, targets)`, uma chamada por avanço do encontro inteiro: o relógio anda uma vez, haja quantos lutadores houver. `fighters` (`CombatRules.Fighter`: combatente, distância e ângulo até o alvo do `engaged_target_id()`) agem na ordem da lista; `targets` são todos os alvos, e o caído volta na hora marcada mesmo sem ninguém mirando. Cada resultado traz `attacker_id` e, nos acertos, `target_id`.
- **Saídas:** `CombatDefsLoader.LoadResult`, ou o erro `COMBAT_DATA_INVALID` com arquivo, item e campo; `CombatRules.AttackResult` e `Result` com os códigos `COMBAT_NO_TARGET`, `COMBAT_NO_STAMINA`, `COMBAT_OUT_OF_RANGE`, `COMBAT_BUSY`, `COMBAT_NO_SPECIAL` e `COMBAT_UNKNOWN_SKILL`.
- **Dados que controla:** `CombatantState`, `TrainingTargetState` e `CombatClock`, em memória, com `to_dict`/`from_dict` (quem os grava no save é a C-2b).
- **Eventos:** não publica nem ouve nenhum.
- **Dependências:** `core` e `data`. Os testes montam as referências a partir dos itens do `character`.
- **Testes:** `tests/unit/test_combat_defs.gd`, `tests/unit/test_combat_state.gd`, `tests/unit/test_combat_rules.gd` (inclui a igualdade com o SP6) e `tests/unit/test_combat_flow.gd` (vários lutadores e alvos no tempo).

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
