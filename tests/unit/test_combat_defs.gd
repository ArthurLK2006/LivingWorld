extends GutTest
## LW-150 (tarefa C-1): data/combat/ lidos e validados pelo `CombatDefsLoader`. Os arquivos reais trazem os números do SP6 e os de trabalho da Prova 1 (README de src/sim/combat/); cada defeito é recusado com arquivo, item e campo.

const DIR: String = "res://data/combat"
## [tabela, linha, coluna, valor ruim]: o erro cita, na mesma linha, o arquivo, o id do registro e a coluna.
const BAD_VALUES: Array[Array] = [
	["combat_params", 0, "id", "params"],
	["combat_params", 0, "stamina_max", 0],
	["combat_params", 0, "character_max_hp", 10.5],
	["combat_params", 0, "unarmed_weapon_id", "weapon_missing"],
	["combat_params", 0, "no_armor_id", "armor_missing"],
	["combat_skills", 3, "damage", 0],
	["combat_skills", 1, "prepare_ms", "200"],
	["combat_skills", 2, "armor_pierce_pct", 101],
	["combat_skills", 0, "name_key", " "],
	["weapons", 0, "id", "sword"],
	["weapons", 0, "range_cm", 0],
	["weapons", 0, "special_skill_id", "no_such_strike"],
	["weapons", 0, "special_skill_id", 3],
	["weapons", 1, "skill_id", "no_such_skill"],
	["armors", 1, "id", "light"],
	["armors", 1, "reduction_pct", 101],
	["armors", 0, "wear_per_hit_taken", 0],
	["position_zones", 0, "id", "fronte"],
	["position_zones", 0, "damage_pct", 0],
	["position_zones", 1, "max_angle_deg", 60],
	["position_zones", 2, "max_angle_deg", 179],
	["training_targets", 0, "armor_id", "armor_missing"],
	["training_targets", 0, "max_hp", 0],
	["training_targets", 0, "respawn_ms", 0],
	["training_targets", 0, "facing_deg", 360],
	["training_targets", 0, "x_cm", -1],
]


func _skill_ids() -> Array[String]:
	var ids: Array[String] = []
	for def: SkillDef in SkillDefsLoader.load_dir().skills:
		ids.append(def.id)
	return ids


## Cópia nova das tabelas reais a cada caso: o validador converte os valores no próprio registro.
func _tables() -> Dictionary[String, Array]:
	var tables: Dictionary[String, Array] = {}
	for table: String in CombatDefsLoader.TABLES:
		var rows: Array = JSON.parse_string(FileAccess.get_file_as_string(DIR.path_join(table + ".json")))
		tables[table] = rows
	return tables


## O que quem chama faz: tira dos itens do jogo só as referências que o combate confere.
func _item_refs(defs: Array[ItemDef] = ItemDefsLoader.load_dir().items) -> CombatDefsLoader.ItemRefs:
	var refs: CombatDefsLoader.ItemRefs = CombatDefsLoader.ItemRefs.new(ItemDefsLoader.DEFAULT_DIR.path_join(ItemDefsLoader.ITEMS_FILE))
	for def: ItemDef in defs:
		var side: Dictionary[String, String] = refs.weapons if def.slot == ItemDef.SLOT_WEAPON else refs.armors
		side[def.id] = def.combat_def_id
	return refs


func _load(tables: Dictionary[String, Array], items: CombatDefsLoader.ItemRefs = _item_refs()) -> CombatDefsLoader.LoadResult:
	return CombatDefsLoader.from_tables(tables, DIR, items, _skill_ids())


## A falha não devolve conteúdo e UMA linha da mensagem traz o arquivo, o item e o campo (os vazios não são exigidos).
func _expect_invalid(loaded: CombatDefsLoader.LoadResult, file: String, item: String = "", field: String = "") -> void:
	var label: String = "%s | %s | %s" % [file, item, field]
	assert_false(loaded.result.ok, "%s: deveria falhar." % label)
	assert_eq(loaded.result.code, "COMBAT_DATA_INVALID", label)
	assert_true(loaded.params == null and loaded.skills.is_empty() and loaded.weapons.is_empty(), "%s: falha não devolve conteúdo." % label)
	var found: bool = false
	for line: String in loaded.result.message.split("\n"):
		var cites_item: bool = item.is_empty() or line.contains("item '%s'" % item)
		var cites_field: bool = field.is_empty() or line.contains("campo '%s'" % field)
		found = found or (line.contains(file) and cites_item and cites_field)
	assert_true(found, "%s: nenhuma linha cita os três em: %s" % [label, loaded.result.message])


func test_real_data_loads_with_the_numbers_of_the_contract() -> void:
	var loaded: CombatDefsLoader.LoadResult = CombatDefsLoader.load_dir(DIR, _item_refs(), _skill_ids())
	assert_true(loaded.result.ok, loaded.result.message)
	if not loaded.result.ok:
		return
	var p: CombatDefs.Params = loaded.params
	assert_eq([p.auto_attack_damage, p.auto_attack_interval_ms, p.auto_attack_stamina], [6, 1500, 4])
	assert_eq([p.stamina_max, p.stamina_regen_per_s, p.stamina_regen_delay_ms], [100, 12, 1000])
	assert_eq([p.range_tolerance_cm, p.input_buffer_ms, p.encounter_step_ms, p.disengage_distance_cm], [50, 200, 50, 4000])
	assert_eq([p.skill_use_difficulty, p.character_max_hp], [10, 100])
	assert_eq([p.unarmed_weapon_id, p.no_armor_id], ["weapon_fists", "armor_none"])
	var rows: Array = []
	for s: CombatDefs.Skill in loaded.skills:
		rows.append([s.id, s.prepare_ms, s.recover_ms, s.damage, s.stamina_cost, s.armor_pierce_pct])
	assert_eq(rows, [["heavy_strike", 700, 900, 30, 30, 0], ["quick_strike", 200, 400, 10, 12, 0], ["piercing_strike", 400, 600, 16, 20, 50], ["sword_power_strike", 900, 1100, 40, 40, 0]])
	rows = []
	for w: CombatDefs.Weapon in loaded.weapons:
		rows.append([w.id, w.range_cm, w.damage_pct, w.skill_id, w.wear_per_hit, w.special_skill_id])
	assert_eq(rows, [["weapon_sword", 250, 100, "melee", 1, "sword_power_strike"], ["weapon_fists", 150, 50, "melee", 1, ""]])
	rows = []
	for a: CombatDefs.Armor in loaded.armors:
		rows.append([a.id, a.reduction_pct, a.wear_per_hit_taken])
	assert_eq(rows, [["armor_none", 0, 1], ["armor_light", 25, 1], ["armor_heavy", 50, 1]])
	rows = []
	for z: CombatDefs.Zone in loaded.zones:
		rows.append([z.id, z.max_angle_deg, z.damage_pct])
	assert_eq(rows, [["front", 60, 100], ["side", 120, 125], ["back", 180, 150]])
	assert_eq(loaded.training_targets.size(), 1)
	var t: CombatDefs.TrainingTarget = loaded.training_targets[0]
	assert_eq([t.id, t.x_cm, t.z_cm, t.facing_deg, t.max_hp, t.armor_id, t.respawn_ms], ["training_target_01", 27700, 54200, 270, 200, "armor_light", 3000])


## "A uns 8 m do nascimento": o jogo novo põe o personagem no local de partida da primeira origem.
func test_training_target_is_about_8_m_from_the_spawn() -> void:
	var origins: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/character/origins.json"))
	var places: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/places.json"))
	var target: Dictionary = _tables()["training_targets"][0]
	var distances: Array[float] = []
	for place: Dictionary in places:
		if place["id"] == origins[0]["start_place_id"]:
			distances.append(Vector2(target["x_cm"] - place["x_cm"], target["z_cm"] - place["z_cm"]).length())
	assert_eq(distances.size(), 1, "local de partida não encontrado")
	if distances.size() == 1:
		assert_between(distances[0], 700.0, 900.0)


func test_each_bad_value_is_refused_with_file_item_and_field() -> void:
	for case: Array in BAD_VALUES:
		var tables: Dictionary[String, Array] = _tables()
		var row: Dictionary = tables[case[0]][case[1]]
		row[case[2]] = case[3]
		_expect_invalid(_load(tables), "%s.json" % case[0], row["id"], case[2])


func test_bad_structure_is_refused() -> void:
	for table: String in CombatDefsLoader.TABLES:
		var empty: Dictionary[String, Array] = _tables()
		empty[table] = []
		_expect_invalid(_load(empty), "%s.json" % table)
		var missing: Dictionary[String, Array] = _tables()
		missing.erase(table)
		_expect_invalid(_load(missing), "%s.json" % table)
		var duplicated: Dictionary[String, Array] = _tables()
		var copy: Dictionary = duplicated[table][0].duplicate()
		duplicated[table].append(copy)
		_expect_invalid(_load(duplicated), "%s.json" % table)
		var no_column: Dictionary[String, Array] = _tables()
		var row: Dictionary = no_column[table][0]
		var column: String = row.keys()[1]
		row.erase(column)
		_expect_invalid(_load(no_column), "%s.json" % table, row["id"], column)
		var unknown: Dictionary[String, Array] = _tables()
		unknown[table][0]["extra"] = 1
		_expect_invalid(_load(unknown), "%s.json" % table, unknown[table][0]["id"], "extra")
	var two_zones: Dictionary[String, Array] = _tables()
	two_zones["position_zones"].remove_at(1)
	_expect_invalid(_load(two_zones), "position_zones.json")
	_expect_invalid(CombatDefsLoader.load_dir("res://data/no_such_folder", CombatDefsLoader.ItemRefs.new(), []), "combat_params.json")


func test_items_of_the_character_must_point_to_a_row_of_the_same_kind() -> void:
	var no_sword: Dictionary[String, Array] = _tables()
	no_sword["weapons"].remove_at(0)
	_expect_invalid(_load(no_sword), "items.json", "item_sword", "combat_def_id")
	var no_heavy: Dictionary[String, Array] = _tables()
	no_heavy["armors"].remove_at(2)
	_expect_invalid(_load(no_heavy), "items.json", "item_armor_heavy", "combat_def_id")
	var wrong_kind: ItemDef = ItemDef.new({"id": "item_wrong", "name_key": "item.item_wrong.name", "slot": "armor", "combat_def_id": "weapon_sword", "weight": 1, "base_value": 1, "durability_max": 1, "rarity": "common"})
	var items: Array[ItemDef] = [wrong_kind]
	_expect_invalid(_load(_tables(), _item_refs(items)), "items.json", "item_wrong", "combat_def_id")


## Outra arma com outra especial entra só por dado (contrato 2, ação especial).
func test_a_second_weapon_with_its_own_special_needs_no_code() -> void:
	var tables: Dictionary[String, Array] = _tables()
	var strike: Dictionary = tables["combat_skills"][3].duplicate()
	strike["id"] = "test_special"
	tables["combat_skills"].append(strike)
	var weapon: Dictionary = tables["weapons"][0].duplicate()
	weapon["id"] = "weapon_test"
	weapon["special_skill_id"] = "test_special"
	tables["weapons"].append(weapon)
	var loaded: CombatDefsLoader.LoadResult = _load(tables)
	assert_true(loaded.result.ok, loaded.result.message)
	if loaded.result.ok:
		assert_eq(loaded.weapons.back().special_skill_id, "test_special")
