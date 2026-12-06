extends GutTest
## LW-150, tarefa C-2b: o `CombatModule` num mundo só com o `character` (terreno, habilidades, itens e dados do combate do jogo). Sem tela e sem ponte.

const SEED: int = 20261205
const TERRAIN_DIR: String = "res://data/world"
const MODULE: String = "combat"
const TARGET: String = "training_target_01"
const HEAVY: String = "heavy_strike"

var _terrain: TerrainData
var _setup: CharacterSetup
var _items: CombatDefsLoader.ItemRefs
var _catalog: CombatCatalog
var _runners: Array[SimulationRunner] = []


class Rig:
	extends RefCounted

	var runner: SimulationRunner
	var character: CharacterModule
	var combat: CombatModule
	var actor: int
	var sword: int
	var armor: int


func before_all() -> void:
	var terrain: TerrainLoader.LoadResult = TerrainLoader.load_dir(TERRAIN_DIR)
	assert_true(terrain.result.ok, terrain.result.message)
	_terrain = terrain.terrain
	_setup = CharacterSetup.from_dir()
	assert_true(_setup.result.ok, _setup.result.message)
	_items = CombatDefsLoader.ItemRefs.new("items.json")
	for def: ItemDef in _setup.items.items:
		if def.slot == ItemDef.SLOT_WEAPON:
			_items.weapons[def.id] = def.combat_def_id
		else:
			_items.armors[def.id] = def.combat_def_id
	var skill_ids: Array[String] = []
	for def: SkillDef in _setup.skills.skills:
		skill_ids.append(def.id)
	var loaded: CombatDefsLoader.LoadResult = CombatDefsLoader.load_dir(CombatDefsLoader.DEFAULT_DIR, _items, skill_ids)
	assert_true(loaded.result.ok, loaded.result.message)
	_catalog = CombatCatalog.new(loaded)


func after_each() -> void:
	for runner: SimulationRunner in _runners:
		runner.finish()
	_runners.clear()


## O personagem nasce com uma espada e uma armadura leve no inventário, nada equipado, 2 m à frente do alvo. Dois `_rig` iguais dão os mesmos IDs.
func _rig(spawn: bool = true) -> Rig:
	var rig: Rig = Rig.new()
	rig.runner = SimulationRunner.new(SEED)
	_runners.append(rig.runner)
	rig.character = CharacterModule.new(_terrain, _setup.skills, _setup.items)
	rig.combat = CombatModule.new(_catalog, _items, rig.character)
	assert_true(rig.runner.register_module(GameModules.CHARACTER_NAME, rig.character).ok)
	assert_true(rig.runner.register_module(MODULE, rig.combat).ok)
	rig.runner.start_new_game()
	if not spawn:
		return rig
	rig.actor = rig.character.request_spawn().actor_id
	rig.sword = rig.character.request_create_item(rig.actor, "item_sword", 50).item_id
	rig.armor = rig.character.request_create_item(rig.actor, "item_armor_light", 50).item_id
	_stand(rig, 2.0, 0.0)
	return rig


## Põe o personagem a (dx, dz) metros do alvo de treino. Nos dados o alvo olha para +X (270 graus): dx positivo é a frente dele.
func _stand(rig: Rig, dx_m: float, dz_m: float) -> void:
	var def: CombatDefs.TrainingTarget = _catalog.training_targets[TARGET]
	var moved: Result = rig.character.report_position(rig.actor, Vector3(def.x_cm / 100.0 + dx_m, 0.0, def.z_cm / 100.0 + dz_m), 0.0)
	assert_true(moved.ok, moved.message)


## Arma e armadura equipadas e o alvo selecionado.
func _armed_rig() -> Rig:
	var rig: Rig = _rig()
	assert_true(rig.character.request_equip(rig.actor, rig.sword).ok)
	assert_true(rig.character.request_equip(rig.actor, rig.armor).ok)
	assert_true(rig.combat.request_select_target(rig.actor, TARGET).ok)
	return rig


func _next_id(rig: Rig) -> int:
	return rig.runner.world.context.ids.serialize()["next_id"]


## Como no arquivo: o bloco passa pelo JSON (inteiros viram decimais).
func _through_json(block: Dictionary) -> Dictionary:
	return JSON.parse_string(JSON.stringify(block))


func _hits(results: Array[CombatRules.AttackResult]) -> Array:
	return results.map(func(hit: CombatRules.AttackResult) -> Array: return [hit.skill_id, hit.damage, hit.target_hp, hit.position_zone])


func test_a_new_game_holds_no_state_asks_for_no_id_and_refusals_change_nothing() -> void:
	var empty: Rig = _rig(false)
	assert_true(empty.combat.omits_empty_state())
	assert_eq(empty.combat.serialize(), {})
	assert_eq(_next_id(empty), IdGenerator.FIRST_ID)
	assert_false(empty.runner.world.serialize()["modules"].has(MODULE))
	var rig: Rig = _rig()
	var next: int = _next_id(rig)
	assert_eq(rig.combat.request_use_skill_in_combat(rig.actor, HEAVY).result.code, CombatRules.CODE_NO_TARGET)
	assert_eq(rig.combat.request_use_special(rig.actor).result.code, CombatRules.CODE_NO_TARGET)
	assert_eq(rig.combat.request_set_auto_attack(rig.actor, true).code, CombatRules.CODE_NO_TARGET)
	assert_true(rig.combat.request_set_auto_attack(rig.actor, false).ok)
	assert_true(rig.combat.request_clear_target(rig.actor).ok)
	assert_eq(rig.combat.request_select_target(rig.actor, "training_target_99").code, CombatRules.CODE_NO_TARGET)
	assert_eq(rig.combat.request_select_target(rig.actor + 1000, TARGET).code, CharacterModule.CODE_UNKNOWN_ACTOR)
	assert_eq(rig.combat.request_advance_encounters(5000).size(), 0)
	assert_eq(rig.combat.serialize(), {})
	assert_eq(_next_id(rig), next)


func test_the_target_is_born_on_the_first_interaction_and_selecting_does_not_attack() -> void:
	var rig: Rig = _rig()
	var next: int = _next_id(rig)
	assert_true(rig.combat.request_select_target(rig.actor, TARGET).ok)
	var block: Dictionary = rig.combat.serialize()
	assert_eq(block["targets"], [{"target_id": next, "def_id": TARGET, "hp": 200, "respawn_at_ms": 0}])
	assert_eq(block["encounters"], [{"encounter_id": next + 1, "actor_id": rig.actor, "target_id": next}])
	var combatant: Dictionary = block["combatants"][0]
	assert_eq([combatant["combatant_id"], combatant["target_id"], combatant["auto_attack_on"], combatant["weapon_id"], combatant["armor_id"]], [rig.actor, next, false, "weapon_fists", "armor_none"])
	assert_true(rig.combat.request_select_target(rig.actor, TARGET).ok)
	assert_eq(_next_id(rig), next + 2, "Selecionar de novo não pede ID.")
	assert_eq(rig.combat.request_advance_encounters(5000).size(), 0, "R1: selecionar não ataca.")


func test_distance_and_zone_come_from_the_positions() -> void:
	var offsets: Array[Vector2] = [Vector2(2.0, 0.0), Vector2(0.0, -2.0), Vector2(-2.0, 0.0)]
	for index: int in offsets.size():
		var rig: Rig = _armed_rig()
		_stand(rig, offsets[index].x, offsets[index].y)
		assert_true(rig.combat.request_set_auto_attack(rig.actor, true).ok)
		var happened: Array[CombatRules.AttackResult] = rig.combat.request_advance_encounters(50)
		var zone: CombatDefs.Zone = _catalog.zones[index]
		var damage: int = CombatRules.resolve_hit(_catalog.params.auto_attack_damage, _catalog.weapons["weapon_sword"], _catalog.armors["armor_light"], zone, 0)
		assert_eq(_hits(happened), [["", damage, 200 - damage, zone.id]])
	var far: Rig = _armed_rig()
	_stand(far, 3.0, 0.0)
	assert_eq(far.combat.request_use_skill_in_combat(far.actor, HEAVY).result.code, CombatRules.CODE_OUT_OF_RANGE, "300 cm passam do alcance da espada.")
	assert_true(far.combat.request_set_auto_attack(far.actor, true).ok)
	assert_eq(far.combat.request_advance_encounters(3000).size(), 0)
	_stand(far, 2.0, 0.0)
	assert_true(far.combat.request_use_skill_in_combat(far.actor, HEAVY).result.ok)


func test_the_equipment_decides_the_weapon_and_a_swap_cancels_the_strike() -> void:
	var rig: Rig = _rig()
	assert_true(rig.combat.request_select_target(rig.actor, TARGET).ok)
	assert_eq(rig.combat.request_use_special(rig.actor).result.code, CombatRules.CODE_NO_SPECIAL, "Punhos não têm especial.")
	assert_true(rig.character.request_equip(rig.actor, rig.sword).ok)
	assert_true(rig.character.request_equip(rig.actor, rig.armor).ok)
	var special: CombatRules.AttackResult = rig.combat.request_use_special(rig.actor)
	assert_true(special.result.ok, special.result.message)
	assert_eq([special.skill_id, rig.combat.serialize()["combatants"][0]["armor_id"]], ["sword_power_strike", "armor_light"])
	rig.combat.request_advance_encounters(300)
	assert_true(rig.character.request_unequip(rig.actor, ItemDef.SLOT_WEAPON).ok)
	assert_eq(rig.combat.request_advance_encounters(2000).size(), 0, "O golpe da espada não cai.")
	var combatant: Dictionary = rig.combat.serialize()["combatants"][0]
	assert_eq([combatant["weapon_id"], combatant["phase"], combatant["skill_id"], combatant["strike_target_id"]], ["weapon_fists", CombatantState.Phase.IDLE, "", IdGenerator.NO_ID])
	assert_eq(rig.combat.serialize()["targets"][0]["hp"], 200)
	var other: Rig = _rig()
	var loaded: Result = other.combat.on_load(_through_json(rig.combat.serialize()))
	assert_true(loaded.ok, loaded.message)


func test_a_save_in_the_middle_of_a_strike_comes_back_identical() -> void:
	var rig: Rig = _armed_rig()
	assert_true(rig.combat.request_set_auto_attack(rig.actor, true).ok)
	assert_true(rig.combat.request_use_special(rig.actor).result.ok)
	rig.combat.request_advance_encounters(330)
	var other: Rig = _armed_rig()
	var loaded: Result = other.combat.on_load(_through_json(rig.combat.serialize()))
	assert_true(loaded.ok, loaded.message)
	assert_eq(other.combat.serialize(), rig.combat.serialize())
	for _step: int in 100:
		assert_eq(_hits(other.combat.request_advance_encounters(37)), _hits(rig.combat.request_advance_encounters(37)))
	assert_eq(other.combat.serialize(), rig.combat.serialize())
	assert_lt(rig.combat.serialize()["targets"][0]["hp"], 200)


func test_releasing_or_walking_away_ends_the_encounter_without_refilling_stamina() -> void:
	var rig: Rig = _armed_rig()
	assert_true(rig.combat.request_clear_target(rig.actor).ok)
	assert_eq(rig.combat.serialize(), {}, "Soltar sem nada pendente não deixa estado.")
	assert_true(rig.combat.request_select_target(rig.actor, TARGET).ok)
	assert_true(rig.combat.request_use_skill_in_combat(rig.actor, HEAVY).result.ok)
	assert_true(rig.combat.request_clear_target(rig.actor).ok)
	assert_true(rig.combat.request_select_target(rig.actor, TARGET).ok)
	assert_lt(rig.combat.serialize()["combatants"][0]["stamina_milli"], _catalog.params.stamina_max * CombatantState.MILLI_PER_POINT)
	assert_true(rig.combat.request_clear_target(rig.actor).ok)
	assert_eq(rig.combat.request_advance_encounters(1000).size(), 1, "O golpe já iniciado segue.")
	assert_ne(rig.combat.serialize(), {})
	rig.combat.request_advance_encounters(10000)
	assert_eq(rig.combat.serialize(), {})
	assert_true(rig.combat.request_select_target(rig.actor, TARGET).ok)
	assert_eq(rig.combat.serialize()["clock"], {"now_ms": 0, "carry_ms": 0}, "Sem estado, o relógio recomeça: igual ao jogo carregado.")
	_stand(rig, 41.0, 0.0)
	rig.combat.request_advance_encounters(50)
	assert_eq(rig.combat.serialize(), {}, "Passou de disengage_distance_cm.")


func test_releasing_the_target_waits_for_the_stamina_and_for_the_auto_attack_interval() -> void:
	var full: int = _catalog.params.stamina_max * CombatantState.MILLI_PER_POINT
	var tired: Rig = _armed_rig()
	assert_true(tired.combat.request_use_skill_in_combat(tired.actor, HEAVY).result.ok)
	for _step: int in 100:
		tired.combat.request_advance_encounters(50)
		if tired.combat.serialize()["combatants"][0]["phase"] == CombatantState.Phase.IDLE:
			break
	assert_lt(tired.combat.serialize()["combatants"][0]["stamina_milli"], full, "Golpe terminado, estamina por voltar.")
	assert_true(tired.combat.request_clear_target(tired.actor).ok)
	assert_ne(tired.combat.serialize(), {}, "Soltar e escolher de novo não pode encher a estamina.")
	var waiting: Rig = _armed_rig()
	assert_true(waiting.combat.request_set_auto_attack(waiting.actor, true).ok)
	assert_eq(waiting.combat.request_advance_encounters(50).size(), 1)
	assert_true(waiting.combat.request_clear_target(waiting.actor).ok)
	waiting.combat.request_advance_encounters(1350)
	assert_ne(waiting.combat.serialize(), {}, "Soltar e escolher de novo não pode adiantar o golpe automático.")
	assert_eq(waiting.combat.serialize()["combatants"][0]["stamina_milli"], full, "A estamina já voltou; só o intervalo segura.")
	waiting.combat.request_advance_encounters(200)
	assert_eq(waiting.combat.serialize(), {}, "Passado o intervalo, o encontro acaba.")


func test_the_fallen_target_ends_the_encounter_and_is_saved_until_it_returns() -> void:
	var rig: Rig = _armed_rig()
	_stand(rig, -2.0, 0.0)
	assert_true(rig.combat.request_set_auto_attack(rig.actor, true).ok)
	var died: bool = false
	for _step: int in 2000:
		for hit: CombatRules.AttackResult in rig.combat.request_advance_encounters(100):
			died = died or hit.target_died
		if died:
			break
	assert_true(died)
	var block: Dictionary = rig.combat.serialize()
	assert_eq([block["encounters"].size(), block["combatants"].size(), block["targets"].size(), block["targets"][0]["hp"]], [0, 0, 1, 0])
	var next: int = _next_id(rig)
	assert_eq(rig.combat.request_select_target(rig.actor, TARGET).code, CombatRules.CODE_NO_TARGET)
	assert_eq([rig.combat.serialize(), _next_id(rig)], [block, next], "Recusar o alvo caído não cria encontro nem gasta ID.")
	var other: Rig = _rig()
	var loaded: Result = other.combat.on_load(_through_json(block))
	assert_true(loaded.ok, loaded.message)
	for combat: CombatModule in [rig.combat, other.combat]:
		combat.request_advance_encounters(_catalog.training_targets[TARGET].respawn_ms)
		assert_eq(combat.serialize(), {})


func test_on_load_refuses_invalid_data_without_changing_anything() -> void:
	var rig: Rig = _armed_rig()
	assert_true(rig.combat.request_use_special(rig.actor).result.ok)
	var before: Dictionary = rig.combat.serialize()
	var cases: Dictionary[String, Callable] = {
		"campo a mais": func(block: Dictionary) -> void: block["extra"] = 1,
		"lista que não é lista": func(block: Dictionary) -> void: block["targets"] = 7,
		"vida acima do máximo": func(block: Dictionary) -> void: block["targets"][0]["hp"] = 201,
		"fase inexistente": func(block: Dictionary) -> void: block["combatants"][0]["phase"] = 9,
		"especial de outra arma": func(block: Dictionary) -> void: block["combatants"][0]["weapon_id"] = "weapon_fists",
		"alvo que não existe": func(block: Dictionary) -> void: block["encounters"][0]["target_id"] = 999,
		"combatente sem encontro": func(block: Dictionary) -> void: block["encounters"] = [],
		"alvo repetido": func(block: Dictionary) -> void: block["targets"].append(block["targets"][0]),
		"golpe vencido": func(block: Dictionary) -> void: block["clock"]["now_ms"] = 100000,
		"personagem inexistente": _move_to_unknown_actor,
		"bloco sem nada": func(block: Dictionary) -> void:
			for key: String in ["encounters", "combatants", "targets"]:
				block[key] = [],
	}
	for label: String in cases:
		var broken: Dictionary = _through_json(before)
		cases[label].call(broken)
		assert_eq(rig.combat.on_load(broken).code, CombatDefsLoader.CODE_INVALID, label)
		assert_eq(rig.combat.serialize(), before, label)


func _move_to_unknown_actor(block: Dictionary) -> void:
	block["encounters"][0]["actor_id"] = 999
	block["combatants"][0]["combatant_id"] = 999


func test_validate_lists_the_inconsistencies() -> void:
	var rig: Rig = _armed_rig()
	assert_eq(rig.combat.validate().size(), 0)
	# Estraga o estado por dentro: nenhum comando consegue produzir isto.
	rig.combat._state.targets.clear()
	assert_eq(rig.combat.validate().size(), 1)
