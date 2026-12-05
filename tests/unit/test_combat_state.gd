extends GutTest
## LW-150 (tarefa C-2a1): o estado do combate (`CombatantState`, `TrainingTargetState`, `CombatClock`) vai e volta de um dicionário, e dado salvo inválido é recusado sem mudar nada. As regras ficam em `test_combat_rules.gd`.

const TARGET_DEF: String = "training_target_01"
const TARGET_ID: int = 7

var catalog: CombatCatalog


func before_all() -> void:
	var skill_ids: Array[String] = []
	for def: SkillDef in SkillDefsLoader.load_dir().skills:
		skill_ids.append(def.id)
	catalog = CombatCatalog.new(CombatDefsLoader.load_dir(CombatDefsLoader.DEFAULT_DIR, CombatDefsLoader.ItemRefs.new(), skill_ids))


## [relógio, combatente, alvo] recém-criados.
func _fresh() -> Array:
	return [CombatClock.new(), CombatantState.create(1, "weapon_sword", "", catalog.params), TrainingTargetState.create(TARGET_ID, catalog.training_targets[TARGET_DEF])]


## Valores fora do padrão, para um campo esquecido na ida ou na volta aparecer.
func _filled() -> Array:
	var states: Array = _fresh()
	var clock: CombatClock = states[0]
	var me: CombatantState = states[1]
	var foe: TrainingTargetState = states[2]
	clock.now_ms = 1500
	clock.carry_ms = 20
	me.target_id = TARGET_ID
	me.auto_attack_on = true
	me.stamina_milli = 61000
	me.stamina_regen_at_ms = 2100
	me.auto_next_ms = 3000
	foe.hp = 150
	return states


func _dicts(states: Array) -> Array:
	return [states[0].to_dict(), states[1].to_dict(), states[2].to_dict()]


## Aplica o dicionário ao estado da posição `index` (0 relógio, 1 combatente, 2 alvo).
func _read(states: Array, index: int, data: Dictionary) -> Result:
	if index == 0:
		return (states[0] as CombatClock).from_dict(data, catalog.params.encounter_step_ms)
	if index == 1:
		return (states[1] as CombatantState).from_dict(data, catalog)
	return (states[2] as TrainingTargetState).from_dict(data, catalog)


func test_new_states_start_free_and_full_with_the_empty_hands_filled_in() -> void:
	var states: Array = _fresh()
	var me: CombatantState = states[1]
	var foe: TrainingTargetState = states[2]
	assert_eq([me.phase, me.target_id, me.auto_attack_on, me.armor_id], [CombatantState.Phase.IDLE, IdGenerator.NO_ID, false, catalog.params.no_armor_id])
	assert_eq(me.stamina_milli, catalog.params.stamina_max * CombatantState.MILLI_PER_POINT)
	var bare: CombatantState = CombatantState.create(2, "", "", catalog.params)
	assert_eq(bare.weapon_id, catalog.params.unarmed_weapon_id)
	assert_true(foe.is_alive())
	assert_eq(foe.hp, catalog.training_targets[TARGET_DEF].max_hp)


func test_states_survive_the_trip_through_json() -> void:
	var source: Array = _filled()
	var saved: Array = JSON.parse_string(JSON.stringify(_dicts(source)))
	var target: Array = _fresh()
	for index: int in 3:
		assert_true(_read(target, index, saved[index]).ok, str(saved[index]))
	assert_eq(_dicts(target), _dicts(source))


## Um combatente salvo com todos os campos fora do valor em branco, mais as mudanças do caso.
func _saved_combatant(changes: Dictionary) -> Dictionary:
	var data: Dictionary = {
		"combatant_id": 9, "weapon_id": "weapon_fists", "armor_id": "armor_light", "target_id": 8, "auto_attack_on": true, "stamina_milli": 61000, "stamina_regen_at_ms": 2100,
		"auto_next_ms": 3000, "phase": CombatantState.Phase.IDLE, "phase_ends_ms": 0, "skill_id": "", "strike_target_id": IdGenerator.NO_ID, "buffered_skill_id": "",
	}
	data.merge(changes, true)
	return data


func _preparing() -> Dictionary:
	return _saved_combatant({"phase": CombatantState.Phase.PREPARING, "phase_ends_ms": 1700, "skill_id": "heavy_strike", "strike_target_id": 8})


func _recovering() -> Dictionary:
	return _saved_combatant({"phase": CombatantState.Phase.RECOVERING, "phase_ends_ms": 2500, "skill_id": "quick_strike", "buffered_skill_id": "heavy_strike"})


## Lê num estado EM BRANCO: um campo esquecido na cópia fica no valor em branco e aparece.
func test_every_field_is_copied_into_a_blank_state() -> void:
	var sword_special: Dictionary = _preparing()
	sword_special.merge({"weapon_id": "weapon_sword", "skill_id": "sword_power_strike"}, true)
	for data: Dictionary in [_saved_combatant({}), _preparing(), _recovering(), sword_special]:
		var me: CombatantState = CombatantState.new()
		assert_true(me.from_dict(JSON.parse_string(JSON.stringify(data)), catalog).ok, str(data))
		assert_eq(me.to_dict(), data)
	var fallen: Dictionary = {"target_id": 8, "def_id": TARGET_DEF, "hp": 0, "respawn_at_ms": 4500}
	var foe: TrainingTargetState = TrainingTargetState.new()
	assert_true(foe.from_dict(JSON.parse_string(JSON.stringify(fallen)), catalog).ok)
	assert_eq(foe.to_dict(), fallen)


func test_combatant_states_the_rules_never_produce_are_refused() -> void:
	# [estado válido de partida, campo, valor que o estraga]
	var cases: Array[Array] = [
		[_preparing(), "skill_id", "no_such_strike"], [_recovering(), "skill_id", "no_such_strike"], [_recovering(), "buffered_skill_id", "no_such_strike"],
		[_saved_combatant({}), "phase_ends_ms", 5], [_preparing(), "phase_ends_ms", 0], [_recovering(), "phase_ends_ms", 0],
		[_preparing(), "skill_id", "sword_power_strike"], [_recovering(), "skill_id", "sword_power_strike"], [_recovering(), "buffered_skill_id", "sword_power_strike"],
	]
	for case: Array in cases:
		var data: Dictionary = case[0]
		data[case[1]] = case[2]
		var me: CombatantState = CombatantState.new()
		var before: Dictionary = me.to_dict()
		assert_eq(me.from_dict(data, catalog).code, "COMBAT_DATA_INVALID", str(case))
		assert_eq(me.to_dict(), before, str(case))


func test_invalid_saved_state_is_refused_and_changes_nothing() -> void:
	var source: Array = _filled()
	var target: Array = _fresh()
	var step_ms: int = catalog.params.encounter_step_ms
	# Cada dado parte de um estado válido e DIFERENTE do que o recebe: qualquer campo copiado antes da recusa apareceria.
	var bad: Array[Array] = [
		[1, "combatant_id", 0], [1, "target_id", -1], [1, "stamina_milli", 100001], [1, "stamina_milli", 1.5], [1, "stamina_milli", "10"],
		[1, "phase", 3], [1, "weapon_id", "weapon_missing"], [1, "armor_id", 3], [1, "skill_id", "heavy_strike"],
		[1, "buffered_skill_id", "quick_strike"], [1, "strike_target_id", 7], [1, "auto_attack_on", 1], [1, "extra", 0],
		[1, "phase", CombatantState.Phase.PREPARING], [2, "def_id", "no_such_target"], [2, "target_id", 0], [2, "hp", 201],
		[2, "hp", 0], [2, "respawn_at_ms", 5], [0, "now_ms", -1], [0, "carry_ms", step_ms],
	]
	for case: Array in bad:
		var data: Dictionary = _dicts(source)[case[0]]
		data[case[1]] = case[2]
		var before: Array = _dicts(target)
		assert_eq(_read(target, case[0], data).code, "COMBAT_DATA_INVALID", str(case))
		assert_eq(_dicts(target), before, str(case))
	var missing: Dictionary = _dicts(source)[1]
	missing.erase("phase")
	assert_false(_read(target, 1, missing).ok)
	var no_target: Dictionary = _dicts(source)[1]
	no_target["target_id"] = IdGenerator.NO_ID
	assert_false(_read(target, 1, no_target).ok, "automático ligado sem alvo")
