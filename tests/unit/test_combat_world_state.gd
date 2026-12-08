extends GutTest
## LW-150, tarefa C-2b (parte A1): o bloco do `combat` no save (`CombatWorldState`). Vazio não grava nada; o cheio vai e
## volta igual; bloco incoerente é recusado por `read` ou apontado por `problems`.

const TARGET_DEF: String = "training_target_01"
const ACTOR_ID: int = 1
const ENCOUNTER_ID: int = 6
const TARGET_ID: int = 7

var catalog: CombatCatalog


func before_all() -> void:
	var skill_ids: Array[String] = []
	for def: SkillDef in SkillDefsLoader.load_dir().skills:
		skill_ids.append(def.id)
	catalog = CombatCatalog.new(CombatDefsLoader.load_dir(CombatDefsLoader.DEFAULT_DIR, CombatDefsLoader.ItemRefs.new(), skill_ids))


## Um encontro coerente: o personagem mira o alvo de pé, com o relógio andado.
func _fight() -> CombatWorldState:
	var state: CombatWorldState = CombatWorldState.new()
	state.clock.now_ms = 1500
	state.clock.carry_ms = 20
	var me: CombatantState = CombatantState.create(ACTOR_ID, "weapon_sword", "", catalog.params)
	me.target_id = TARGET_ID
	state.combatants[ACTOR_ID] = me
	state.targets[TARGET_ID] = TrainingTargetState.create(TARGET_ID, catalog.training_targets[TARGET_DEF])
	state.encounters[ACTOR_ID] = CombatWorldState.Encounter.new(ENCOUNTER_ID, ACTOR_ID, TARGET_ID)
	return state


func _read(data: Dictionary) -> String:
	return CombatWorldState.new().read(data, catalog)


func test_the_empty_state_writes_nothing_and_reads_back_empty() -> void:
	var state: CombatWorldState = CombatWorldState.new()
	assert_true(state.is_empty())
	assert_eq(state.to_dict(), {})
	assert_eq(state.read({}, catalog), "")
	assert_true(state.is_empty())
	assert_eq(state.problems(), [] as Array[String])


func test_a_fight_goes_to_a_dictionary_and_comes_back_the_same() -> void:
	var written: Dictionary = _fight().to_dict()
	var back: CombatWorldState = CombatWorldState.new()
	assert_eq(back.read(written, catalog), "")
	assert_eq(back.problems(), [] as Array[String])
	assert_eq(back.to_dict(), written)
	assert_true(back.is_referenced(TARGET_ID))


func test_a_malformed_block_is_refused_by_read() -> void:
	var good: Dictionary = _fight().to_dict()
	var missing: Dictionary = good.duplicate(true)
	missing.erase("targets")
	assert_ne(_read(missing), "", "Falta um campo.")
	var not_a_list: Dictionary = good.duplicate(true)
	not_a_list["encounters"] = {}
	assert_ne(_read(not_a_list), "", "A lista virou objeto.")
	var repeated: Dictionary = good.duplicate(true)
	(repeated["combatants"] as Array).append((repeated["combatants"] as Array)[0])
	assert_ne(_read(repeated), "", "Combatente repetido.")
	var unknown: Dictionary = good.duplicate(true)
	(unknown["targets"] as Array)[0]["def_id"] = "unknown_target"
	assert_ne(_read(unknown), "", "Alvo que não existe nos dados.")
	var hollow: Dictionary = good.duplicate(true)
	hollow["encounters"] = []
	hollow["combatants"] = []
	hollow["targets"] = []
	assert_ne(_read(hollow), "", "Estado vazio não é gravado.")


func test_crossed_references_are_reported_by_problems() -> void:
	var orphan_encounter: CombatWorldState = _fight()
	orphan_encounter.combatants.clear()
	assert_false(orphan_encounter.problems().is_empty(), "Encontro sem combatente.")
	var orphan_combatant: CombatWorldState = _fight()
	orphan_combatant.encounters.clear()
	assert_false(orphan_combatant.problems().is_empty(), "Combatente sem encontro e alvo de pé sem encontro.")
	var repeated_id: CombatWorldState = _fight()
	repeated_id.encounters[ACTOR_ID].encounter_id = TARGET_ID
	assert_false(repeated_id.problems().is_empty(), "ID repetido.")
	var fallen: CombatWorldState = _fight()
	fallen.targets[TARGET_ID].hp = 0
	fallen.targets[TARGET_ID].respawn_at_ms = fallen.clock.now_ms
	assert_false(fallen.problems().is_empty(), "Alvo caído com a volta vencida.")


## Cada caso tem UM só problema, para a regra que o aponta não poder sumir sem o teste ver.
func test_each_incoherence_is_reported_alone() -> void:
	var aiming_elsewhere: CombatWorldState = _fight()
	aiming_elsewhere.combatants[ACTOR_ID].target_id = TARGET_ID + 1
	assert_eq(aiming_elsewhere.problems().size(), 1, "O combatente mira outro alvo.")
	var lost_strike: CombatWorldState = _fight()
	lost_strike.combatants[ACTOR_ID].strike_target_id = TARGET_ID + 1
	assert_eq(lost_strike.problems().size(), 1, "Golpe em alvo que não existe.")
	var twins: CombatWorldState = _fight()
	twins.targets[TARGET_ID + 1] = TrainingTargetState.create(TARGET_ID + 1, catalog.training_targets[TARGET_DEF])
	twins.combatants[ACTOR_ID].strike_target_id = TARGET_ID + 1
	assert_eq(twins.problems().size(), 1, "Dois alvos da mesma definição.")
	var ghost_clock: CombatWorldState = CombatWorldState.new()
	ghost_clock.clock.now_ms = 100
	assert_eq(ghost_clock.problems().size(), 1, "Relógio andado sem encontro nem alvo.")


func test_the_target_locked_in_a_strike_still_counts_as_referenced() -> void:
	var state: CombatWorldState = _fight()
	state.encounters[ACTOR_ID].target_id = TARGET_ID + 1
	state.combatants[ACTOR_ID].target_id = TARGET_ID + 1
	state.combatants[ACTOR_ID].strike_target_id = TARGET_ID
	assert_true(state.is_referenced(TARGET_ID), "Trocar de alvo no meio do golpe não pode apagar o alvo antigo.")
