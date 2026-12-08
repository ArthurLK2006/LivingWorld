class_name CombatDefsLoader
extends RefCounted
## Lê e valida data/combat/ pelo módulo `data` (LW-150, tarefa C-1; contrato 2 do `combat`; docs/fase-5/dados.md, seção 1). Números e status no README desta pasta. O que o esquema não vê é conferido aqui: uma linha de parâmetros, tabelas não vazias, `name_key` e prefixo do id, as três zonas em ordem até 180 graus, a ação especial apontando um golpe existente e as referências que saem do módulo. Estas entram por parâmetro (como no `StartingKitLoader`): `items` (o `combat_def_id` de cada item existe em `weapons.json` ou `armors.json`, conforme o slot) e `skill_ids` (`weapons.skill_id`). Falha com `COMBAT_DATA_INVALID`, arquivo, item e campo.
## Nunca executa nada do arquivo. INERTE até a tarefa C-2b (módulo e save).

const DEFAULT_DIR: String = "res://data/combat"
const CODE_INVALID: String = "COMBAT_DATA_INVALID"
## Cada tabela vem do arquivo `<tabela>.json`.
const PARAMS_TABLE: String = "combat_params"
const SKILLS_TABLE: String = "combat_skills"
const WEAPONS_TABLE: String = "weapons"
const ARMORS_TABLE: String = "armors"
const ZONES_TABLE: String = "position_zones"
const TARGETS_TABLE: String = "training_targets"
const TABLES: Array[String] = [PARAMS_TABLE, SKILLS_TABLE, WEAPONS_TABLE, ARMORS_TABLE, ZONES_TABLE, TARGETS_TABLE]
## O `id` da única linha de `combat_params.json`.
const PARAMS_ROW_ID: String = "combat_params"
const PARAM_FIELDS: Array[String] = ["auto_attack_damage", "auto_attack_interval_ms", "auto_attack_stamina", "stamina_max", "stamina_regen_per_s", "stamina_regen_delay_ms", "range_tolerance_cm", "input_buffer_ms", "encounter_step_ms", "disengage_distance_cm", "skill_use_difficulty", "character_max_hp"]
const WEAPON_PREFIX: String = "weapon_"
const ARMOR_PREFIX: String = "armor_"
## As zonas do SP6, na ordem do ângulo; a última cobre até as costas (meio círculo).
const ZONE_IDS: Array[String] = ["front", "side", "back"]
const BACK_ANGLE_DEG: int = 180
const MAX_FACING_DEG: int = 359
const MAX_PCT: int = 100
## Faixa de segurança [HIP] (não é limite de design): longe do teto exato do save.
const MAX_NUMBER: int = 1000000


static func build_schemas() -> Array[DataSchema]:
	var params: DataSchema = _schema(PARAMS_TABLE, PARAM_FIELDS, [])
	params.add_field("unarmed_weapon_id", DataSchema.FieldType.STRING).set_ref(WEAPONS_TABLE)
	params.add_field("no_armor_id", DataSchema.FieldType.STRING).set_ref(ARMORS_TABLE)
	var skills: DataSchema = _schema(SKILLS_TABLE, ["prepare_ms", "recover_ms", "damage", "stamina_cost"], ["name_key"])
	skills.add_field("armor_pierce_pct", DataSchema.FieldType.INT).set_range(0, MAX_PCT)
	var weapons: DataSchema = _schema(WEAPONS_TABLE, ["range_cm", "damage_pct", "wear_per_hit"], ["name_key", "skill_id", "special_skill_id"])
	var armors: DataSchema = _schema(ARMORS_TABLE, ["wear_per_hit_taken"], ["name_key"])
	armors.add_field("reduction_pct", DataSchema.FieldType.INT).set_range(0, MAX_PCT)
	var zones: DataSchema = _schema(ZONES_TABLE, ["damage_pct"], [])
	zones.add_field("max_angle_deg", DataSchema.FieldType.INT).set_range(1, BACK_ANGLE_DEG)
	var targets: DataSchema = _schema(TARGETS_TABLE, ["max_hp", "respawn_ms"], [])
	targets.add_field("x_cm", DataSchema.FieldType.INT).set_range(0, MAX_NUMBER)
	targets.add_field("z_cm", DataSchema.FieldType.INT).set_range(0, MAX_NUMBER)
	targets.add_field("facing_deg", DataSchema.FieldType.INT).set_range(0, MAX_FACING_DEG)
	targets.add_field("armor_id", DataSchema.FieldType.STRING).set_ref(ARMORS_TABLE)
	var schemas: Array[DataSchema] = [params, skills, weapons, armors, zones, targets]
	return schemas


## `positive_ints`: colunas inteiras de 1 para cima; `texts`: colunas de texto.
static func _schema(table: String, positive_ints: Array[String], texts: Array[String]) -> DataSchema:
	var schema: DataSchema = DataSchema.new(table, table + ".json")
	for field: String in positive_ints:
		schema.add_field(field, DataSchema.FieldType.INT).set_range(1, MAX_NUMBER)
	for field: String in texts:
		schema.add_field(field, DataSchema.FieldType.STRING)
	return schema


static func load_dir(base_dir: String, items: ItemRefs, skill_ids: Array[String]) -> LoadResult:
	return _finish(DataLoader.load_all(base_dir, build_schemas()), items, skill_ids)


## Mesmo caminho a partir de tabelas já em memória (id da tabela -> registros), sem tocar em disco: para testar dado inválido. Tabela que falta vira "arquivo não encontrado", como na leitura do disco.
static func from_tables(tables: Dictionary[String, Array], base_dir: String, items: ItemRefs, skill_ids: Array[String]) -> LoadResult:
	var schemas: Array[DataSchema] = build_schemas()
	var bundle: DataBundle = DataBundle.new()
	for schema: DataSchema in schemas:
		var file_path: String = base_dir.path_join(schema.file_name)
		if tables.has(schema.table_id):
			bundle.tables[schema.table_id] = tables[schema.table_id]
			bundle.file_paths[schema.table_id] = file_path
		else:
			bundle.add_issue(file_path, "", "", "arquivo não encontrado")
	DataValidator.new().validate(bundle, schemas)
	return _finish(bundle, items, skill_ids)


static func _finish(bundle: DataBundle, items: ItemRefs, skill_ids: Array[String]) -> LoadResult:
	for table: String in TABLES:
		if bundle.tables.has(table) and bundle.tables[table].is_empty():
			bundle.add_issue(bundle.file_paths[table], "", "", "esperada ao menos uma linha, encontradas 0")
	_check_params(bundle)
	_check_named(bundle, SKILLS_TABLE, "")
	_check_named(bundle, WEAPONS_TABLE, WEAPON_PREFIX)
	_check_named(bundle, ARMORS_TABLE, ARMOR_PREFIX)
	_check_weapon_refs(bundle, skill_ids)
	_check_zones(bundle)
	_check_items(bundle, items)
	if not bundle.is_valid():
		return LoadResult.new(Result.failure(CODE_INVALID, bundle.describe_issues()))
	var loaded: LoadResult = LoadResult.new(Result.success())
	loaded.params = CombatDefs.Params.new(bundle.tables[PARAMS_TABLE][0])
	for record: Dictionary in bundle.tables[SKILLS_TABLE]:
		loaded.skills.append(CombatDefs.Skill.new(record))
	for record: Dictionary in bundle.tables[WEAPONS_TABLE]:
		loaded.weapons.append(CombatDefs.Weapon.new(record))
	for record: Dictionary in bundle.tables[ARMORS_TABLE]:
		loaded.armors.append(CombatDefs.Armor.new(record))
	for record: Dictionary in bundle.tables[ZONES_TABLE]:
		loaded.zones.append(CombatDefs.Zone.new(record))
	for record: Dictionary in bundle.tables[TARGETS_TABLE]:
		loaded.training_targets.append(CombatDefs.TrainingTarget.new(record))
	return loaded


static func _check_params(bundle: DataBundle) -> void:
	var records: Array = bundle.tables.get(PARAMS_TABLE, [])
	if records.size() > 1:
		bundle.add_issue(bundle.file_paths[PARAMS_TABLE], "", "", "esperada exatamente 1 linha de parâmetros do combate (id '%s'), encontradas %d" % [PARAMS_ROW_ID, records.size()])
	for record: Dictionary in records:
		var item: String = str(record.get("id", ""))
		if item != PARAMS_ROW_ID:
			bundle.add_issue(bundle.file_paths[PARAMS_TABLE], item, "id", "o id da única linha deve ser '%s'" % PARAMS_ROW_ID)


## Linhas com texto ao jogador: `name_key` não vazio e o id com o prefixo da tabela (vazio = sem prefixo).
static func _check_named(bundle: DataBundle, table: String, prefix: String) -> void:
	for record: Dictionary in bundle.tables.get(table, []):
		var item: String = str(record.get("id", ""))
		if not item.begins_with(prefix):
			bundle.add_issue(bundle.file_paths[table], item, "id", "o id deve começar com '%s'" % prefix)
		if typeof(record.get("name_key")) == TYPE_STRING and str(record["name_key"]).strip_edges().is_empty():
			bundle.add_issue(bundle.file_paths[table], item, "name_key", "chave de texto vazia; esperado o nome de uma chave de data/text")


## `special_skill_id` e `skill_id` aceitam vazio, por isso não usam o `set_ref` do esquema.
static func _check_weapon_refs(bundle: DataBundle, skill_ids: Array[String]) -> void:
	for record: Dictionary in bundle.tables.get(WEAPONS_TABLE, []):
		var item: String = str(record.get("id", ""))
		var special: String = str(record.get("special_skill_id", ""))
		if not special.is_empty() and bundle.tables.has(SKILLS_TABLE) and not _ids(bundle, SKILLS_TABLE).has(special):
			bundle.add_issue(bundle.file_paths[WEAPONS_TABLE], item, "special_skill_id", "referência a id inexistente '%s' na tabela '%s'" % [special, SKILLS_TABLE])
		var skill: String = str(record.get("skill_id", ""))
		if not skill.is_empty() and not skill_ids.has(skill):
			bundle.add_issue(bundle.file_paths[WEAPONS_TABLE], item, "skill_id", "habilidade inexistente '%s' em data/character/skills.json" % skill)


## Exatamente as três zonas, nesta ordem, com o ângulo crescendo e a última cobrindo até 180 graus.
static func _check_zones(bundle: DataBundle) -> void:
	if not bundle.tables.has(ZONES_TABLE):
		return
	var file_path: String = bundle.file_paths[ZONES_TABLE]
	var records: Array = bundle.tables[ZONES_TABLE]
	if records.size() != ZONE_IDS.size():
		bundle.add_issue(file_path, "", "", "esperadas exatamente as zonas %s, encontradas %d linhas" % [str(ZONE_IDS), records.size()])
		return
	var previous: int = 0
	for index: int in records.size():
		var record: Dictionary = records[index]
		var item: String = str(record.get("id", ""))
		if item != ZONE_IDS[index]:
			bundle.add_issue(file_path, item, "id", "a linha %d deve ser a zona '%s'" % [index, ZONE_IDS[index]])
		if typeof(record.get("max_angle_deg")) != TYPE_INT:
			continue # o esquema já apontou o problema
		var angle: int = record["max_angle_deg"]
		if angle <= previous:
			bundle.add_issue(file_path, item, "max_angle_deg", "os ângulos devem crescer: %d não é maior que %d" % [angle, previous])
		if index == records.size() - 1 and angle != BACK_ANGLE_DEG:
			bundle.add_issue(file_path, item, "max_angle_deg", "a última zona deve ir até %d, encontrado %d" % [BACK_ANGLE_DEG, angle])
		previous = angle


## Toda arma e armadura dos itens do jogo aponta uma linha do combate do mesmo tipo. O erro cita o arquivo do ITEM.
static func _check_items(bundle: DataBundle, items: ItemRefs) -> void:
	_check_item_refs(bundle, items.file_path, items.weapons, WEAPONS_TABLE)
	_check_item_refs(bundle, items.file_path, items.armors, ARMORS_TABLE)


static func _check_item_refs(bundle: DataBundle, file_path: String, refs: Dictionary[String, String], table: String) -> void:
	if not bundle.tables.has(table):
		return
	var known: Array[String] = _ids(bundle, table)
	for item_id: String in refs:
		if not known.has(refs[item_id]):
			bundle.add_issue(file_path, item_id, "combat_def_id", "referência a id inexistente '%s' na tabela '%s'" % [refs[item_id], table])


static func _ids(bundle: DataBundle, table: String) -> Array[String]:
	var ids: Array[String] = []
	for record: Dictionary in bundle.tables.get(table, []):
		ids.append(str(record.get("id", "")))
	return ids


## As referências dos itens do jogo a conferir contra os dados do combate. Quem chama (que enxerga os dois módulos) monta: o combate não conhece as classes de item (AGENTS 5.1).
class ItemRefs:
	extends RefCounted

	## Arquivo dos itens, citado no erro.
	var file_path: String
	## id do item -> `combat_def_id`, separado pelo espaço que o item ocupa.
	var weapons: Dictionary[String, String] = {}
	var armors: Dictionary[String, String] = {}

	func _init(source_file: String = "") -> void:
		file_path = source_file


## Resultado do carregamento: o conteúdo (na ordem dos arquivos) só vale se `result.ok`.
class LoadResult:
	extends RefCounted

	var result: Result
	var params: CombatDefs.Params = null
	var skills: Array[CombatDefs.Skill] = []
	var weapons: Array[CombatDefs.Weapon] = []
	var armors: Array[CombatDefs.Armor] = []
	var zones: Array[CombatDefs.Zone] = []
	var training_targets: Array[CombatDefs.TrainingTarget] = []

	func _init(load_result: Result) -> void:
		result = load_result
