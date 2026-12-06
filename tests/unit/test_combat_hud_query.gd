extends GutTest
## LW-151, tarefa C-3b: a MONTAGEM pura da leitura do combate (`CombatHudQuery.build`), sem módulo, sem ponte e sem jogo, com um catálogo de TRÊS alvos de treino (o dado real tem um só, então só aqui se vê "todos os alvos, em ordem de `def_id`").
## Confere: todos os alvos aparecem, ordenados por `def_id` e não pela ordem em que entraram no catálogo (nem pela inversa dela); o que ainda não nasceu no bloco aparece de pé e com a vida cheia; o que nasceu mostra a vida de agora (ferido, ou caído com a hora da volta); o alvo selecionado traz o máximo DELE (não o de outro alvo); e a arma que vale é a passada (a de agora), não a do registro do combatente.

const ACTOR_ID: int = 1
const REAL_DEF: String = "training_target_01"
## Entra no catálogo DEPOIS do real, mas o id vem antes na ordem.
const FIRST_DEF: String = "training_target_00"
## Entra por último e o id vem por último: a ordem de entrada ([01, 00, 02]) não é a ordenada ([00, 01, 02]) nem a inversa dela ([02, 00, 01]), então "não ordenar" e "ordenar ao contrário" falham os dois.
const LAST_DEF: String = "training_target_02"
const REAL_TARGET_ID: int = 7
const FIRST_TARGET_ID: int = 8
const FIRST_MAX_HP: int = 120
const FIRST_X_CM: int = 1000
const FIRST_Z_CM: int = 2000
const FIRST_FACING_DEG: int = 90
const LAST_MAX_HP: int = 90
const LAST_X_CM: int = 3000
const LAST_Z_CM: int = 4000
const LAST_FACING_DEG: int = 180
const WOUNDED_HP: int = 150
const BACK_AT_MS: int = 5000
const NOW_MS: int = 4200
const SWORD: String = "weapon_sword"
const FISTS: String = "weapon_fists"
const CM_PER_M: float = 100.0

var _catalog: CombatCatalog


func before_each() -> void:
	var skill_ids: Array[String] = []
	for def: SkillDef in SkillDefsLoader.load_dir().skills:
		skill_ids.append(def.id)
	_catalog = CombatCatalog.new(CombatDefsLoader.load_dir(CombatDefsLoader.DEFAULT_DIR, CombatDefsLoader.ItemRefs.new(), skill_ids))
	var first: CombatDefs.TrainingTarget = CombatDefs.TrainingTarget.new({"id": FIRST_DEF, "x_cm": FIRST_X_CM, "z_cm": FIRST_Z_CM, "facing_deg": FIRST_FACING_DEG, "max_hp": FIRST_MAX_HP, "armor_id": "armor_light", "respawn_ms": 3000})
	_catalog.training_targets[FIRST_DEF] = first
	var last: CombatDefs.TrainingTarget = CombatDefs.TrainingTarget.new({"id": LAST_DEF, "x_cm": LAST_X_CM, "z_cm": LAST_Z_CM, "facing_deg": LAST_FACING_DEG, "max_hp": LAST_MAX_HP, "armor_id": "armor_light", "respawn_ms": 3000})
	_catalog.training_targets[LAST_DEF] = last


func _real_max_hp() -> int:
	return _catalog.training_targets[REAL_DEF].max_hp


## Um estado com dois dos três alvos nascidos: o real ferido e o primeiro caído, com a hora da volta (o último ainda não nasceu).
func _born_state() -> CombatWorldState:
	var state: CombatWorldState = CombatWorldState.new()
	state.clock.now_ms = NOW_MS
	var real: TrainingTargetState = TrainingTargetState.create(REAL_TARGET_ID, _catalog.training_targets[REAL_DEF])
	real.hp = WOUNDED_HP
	state.targets[REAL_TARGET_ID] = real
	var first: TrainingTargetState = TrainingTargetState.create(FIRST_TARGET_ID, _catalog.training_targets[FIRST_DEF])
	first.hp = 0
	first.respawn_at_ms = BACK_AT_MS
	state.targets[FIRST_TARGET_ID] = first
	return state


func _fighter(weapon_id: String, target_id: int = IdGenerator.NO_ID) -> CombatantState:
	var fighter: CombatantState = CombatantState.create(ACTOR_ID, weapon_id, "", _catalog.params)
	fighter.target_id = target_id
	return fighter


## Cada linha como a tela a lê: [def_id, vida, vida máxima, de pé, hora da volta].
func _rows(query: CombatHudQuery) -> Array:
	return query.targets.map(func(row: CombatHudQuery.TargetRow) -> Array: return [row.def_id, row.hp, row.hp_max, row.alive, row.respawn_at_ms])


func test_every_target_is_listed_by_def_id_and_the_unborn_ones_stand_with_full_life() -> void:
	var query: CombatHudQuery = CombatHudQuery.build(_catalog, CombatWorldState.new(), _fighter(FISTS), FISTS)
	assert_eq(_rows(query), [[FIRST_DEF, FIRST_MAX_HP, FIRST_MAX_HP, true, 0], [REAL_DEF, _real_max_hp(), _real_max_hp(), true, 0], [LAST_DEF, LAST_MAX_HP, LAST_MAX_HP, true, 0]], "Em ordem de def_id (nem a de entrada no catálogo, nem a inversa dela), de pé e com a vida cheia.")
	var first: CombatHudQuery.TargetRow = query.targets[0]
	assert_eq([first.x_m, first.z_m, first.facing_deg], [FIRST_X_CM / CM_PER_M, FIRST_Z_CM / CM_PER_M, FIRST_FACING_DEG], "A posição sai em metros.")
	assert_false(query.has_target)


func test_the_born_targets_show_the_life_of_now_and_the_selected_one_brings_its_own_maximum() -> void:
	var fallen: CombatHudQuery = CombatHudQuery.build(_catalog, _born_state(), _fighter(FISTS, FIRST_TARGET_ID), FISTS)
	assert_eq(fallen.now_ms, NOW_MS)
	assert_eq(_rows(fallen), [[FIRST_DEF, 0, FIRST_MAX_HP, false, BACK_AT_MS], [REAL_DEF, WOUNDED_HP, _real_max_hp(), true, 0], [LAST_DEF, LAST_MAX_HP, LAST_MAX_HP, true, 0]])
	assert_eq([fallen.has_target, fallen.target_def_id, fallen.target_hp, fallen.target_hp_max, fallen.target_alive, fallen.target_respawn_at_ms], [true, FIRST_DEF, 0, FIRST_MAX_HP, false, BACK_AT_MS], "O selecionado caído traz o máximo DELE e a hora da volta.")
	var wounded: CombatHudQuery = CombatHudQuery.build(_catalog, _born_state(), _fighter(FISTS, REAL_TARGET_ID), FISTS)
	assert_eq([wounded.target_def_id, wounded.target_hp, wounded.target_hp_max, wounded.target_alive, wounded.target_respawn_at_ms], [REAL_DEF, WOUNDED_HP, _real_max_hp(), true, 0], "O selecionado ferido, de pé: a vida de agora e o máximo dele.")


func test_the_weapon_that_counts_is_the_one_passed_not_the_one_in_the_record() -> void:
	var armed: CombatHudQuery = CombatHudQuery.build(_catalog, CombatWorldState.new(), _fighter(FISTS), SWORD)
	assert_eq([armed.weapon_id, armed.special_skill_id], [SWORD, "sword_power_strike"], "O registro diz punhos, mas a espada está equipada agora.")
	var bare: CombatHudQuery = CombatHudQuery.build(_catalog, CombatWorldState.new(), _fighter(SWORD), FISTS)
	assert_eq([bare.weapon_id, bare.special_skill_id], [FISTS, ""], "O registro diz espada, mas ela já foi tirada.")
