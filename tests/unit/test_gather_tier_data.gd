extends GutTest
## LW-160b1 (docs/modules/economy.md, 18.10; docs/fase-5/dados.md): os dados dos patamares de rendimento da coleta (`data/economy/gather_tiers.json`) e o `GatherTierLoader`. Valores esperados ESCRITOS À MÃO a partir do `dados.md` ([HIP], partida: 10000, 15000 e 20000 pontos-base). Os ids são os patamares da
## habilidade (constantes de `SkillRule`) e a igualdade dos conjuntos é conferida aqui. Dado inválido falha apontando arquivo, item e campo, com tabelas montadas em memória; só o arquivo presente e inválido usa pasta temporária. O `EconomySetup` entregar os patamares é conferido em `test_resource_node_data.gd`.

const DATA_DIR: String = "res://data/economy"
const TIERS_FILE: String = "gather_tiers.json"
## A base dos pontos: 10000 = 100%.
const BASIS_POINTS: int = 10000

var _temp_dirs: Array[DirAccess] = []


func after_each() -> void:
	for dir: DirAccess in _temp_dirs:
		for file_name: String in dir.get_files():
			dir.remove(file_name)
		DirAccess.remove_absolute(dir.get_current_dir())
	_temp_dirs.clear()


func _record() -> Dictionary:
	return {"id": "tier_test", "yield_bp": 11111}


func _load(records: Array[Dictionary]) -> GatherTierLoader.LoadResult:
	var tables: Dictionary[String, Array] = {}
	tables[GatherTierLoader.TIERS_TABLE] = records
	return GatherTierLoader.from_tables(tables, DATA_DIR)


func _expect_failure(label: String, records: Array[Dictionary], fragments: Array[String]) -> void:
	var loaded: GatherTierLoader.LoadResult = _load(records)
	assert_false(loaded.result.ok, "%s: deveria falhar." % label)
	assert_eq(loaded.result.code, EconomyCodes.DATA_INVALID, label)
	assert_true(loaded.tiers.is_empty(), "%s: falha não devolve patamar." % label)
	for fragment: String in fragments:
		assert_string_contains(loaded.result.message, fragment, "%s: a mensagem deveria citar '%s'." % [label, fragment])


func _pairs(tiers: Array[GatherTierDef]) -> Array:
	var pairs: Array = []
	for tier: GatherTierDef in tiers:
		pairs.append([tier.id, tier.yield_bp])
	return pairs


func test_the_real_file_loads_the_three_tiers_with_the_values_of_the_data_doc() -> void:
	var loaded: GatherTierLoader.LoadResult = GatherTierLoader.load_dir(DATA_DIR)
	assert_true(loaded.result.ok, loaded.result.message)
	assert_eq(_pairs(loaded.tiers), [["apprentice", 10000], ["professional", 15000], ["master", 20000]], "Partida: 100%, 150% e 200%, na ordem do arquivo.")
	assert_eq(_pairs(GatherTierLoader.load_dir(DATA_DIR).tiers), _pairs(loaded.tiers), "Carregar duas vezes dá o mesmo.")


## A propriedade que dá sentido ao patamar (LW-160f): em CADA nó dos dados reais o rendimento cresce ESTRITAMENTE do Aprendiz ao Profissional e ao Mestre, pela conta do `dados.md` (`max(1, floor_div(yield_units x yield_bp, 10000))`) feita sobre os
## arquivos, sem número fixo. Com os dados antigos (100%, 125% e 150%) o Profissional rendia o mesmo que o Aprendiz por arredondamento (madeira 3 x 12500 / 10000 = 3,75 virava 3; minério 2 x 12500 / 10000 = 2,5 virava 2).
func test_every_real_node_yields_strictly_more_at_each_higher_tier() -> void:
	var setup: EconomySetup = EconomySetup.from_dir(DATA_DIR)
	assert_true(setup.result.ok, setup.result.message)
	assert_false(setup.definitions.resource_nodes.is_empty(), "Há nós nos dados reais.")
	var basis_by_tier: Dictionary[String, int] = {}
	for tier: GatherTierDef in setup.definitions.gather_tiers:
		basis_by_tier[tier.id] = tier.yield_bp
	var ranked: Array[String] = [SkillRule.TIER_APPRENTICE, SkillRule.TIER_PROFESSIONAL, SkillRule.TIER_MASTER]
	for node: ResourceNodeDef in setup.definitions.resource_nodes:
		var yields: Array[int] = []
		for tier_id: String in ranked:
			assert_true(basis_by_tier.has(tier_id), "O patamar %s existe nos dados." % tier_id)
			yields.append(maxi(1, IntMath.floor_div(node.yield_units * basis_by_tier.get(tier_id, 0), BASIS_POINTS)))
		assert_lt(yields[0], yields[1], "%s: o Profissional rende mais que o Aprendiz (rendimentos %s)." % [node.id, yields])
		assert_lt(yields[1], yields[2], "%s: o Mestre rende mais que o Profissional (rendimentos %s)." % [node.id, yields])


func test_the_tier_ids_are_the_skill_tiers() -> void:
	var tier_ids: Array[String] = []
	for tier: GatherTierDef in GatherTierLoader.load_dir(DATA_DIR).tiers:
		tier_ids.append(tier.id)
	var skill_ids: Array[String] = [SkillRule.TIER_APPRENTICE, SkillRule.TIER_PROFESSIONAL, SkillRule.TIER_MASTER]
	tier_ids.sort()
	skill_ids.sort()
	assert_eq(tier_ids, skill_ids, "Os patamares da coleta são os da habilidade (conjuntos iguais).")


func test_the_in_memory_path_builds_the_tier_from_its_own_columns() -> void:
	var loaded: GatherTierLoader.LoadResult = _load([_record()])
	assert_true(loaded.result.ok, loaded.result.message)
	assert_eq(_pairs(loaded.tiers), [["tier_test", 11111]])


func test_both_ends_of_the_range_are_accepted() -> void:
	for value: int in [1, GatherTierLoader.MAX_YIELD_BP]:
		var row: Dictionary = _record()
		row["yield_bp"] = value
		var loaded: GatherTierLoader.LoadResult = _load([row])
		assert_true(loaded.result.ok, loaded.result.message)
		assert_eq(loaded.tiers[0].yield_bp, value, "Os extremos da faixa valem.")


func test_invalid_rows_are_refused_pointing_at_file_item_and_field() -> void:
	var cases: Array[Dictionary] = [
		{"label": "campo ausente", "erase": "yield_bp", "expect": ["gather_tiers.json", "item 'tier_test'", "campo 'yield_bp'", "obrigatório ausente"]},
		{"label": "tipo errado: texto", "set": {"yield_bp": "10000"}, "expect": ["item 'tier_test'", "campo 'yield_bp'", "tipo inválido"]},
		{"label": "tipo errado: decimal", "set": {"yield_bp": 12500.5}, "expect": ["item 'tier_test'", "campo 'yield_bp'", "tipo inválido"]},
		{"label": "campo desconhecido", "set": {"extra_column": 1}, "expect": ["item 'tier_test'", "campo 'extra_column'", "campo desconhecido"]},
		{"label": "id fora de snake_case", "set": {"id": "Master"}, "expect": ["item 'Master'", "campo 'id'", "snake_case"]},
		{"label": "rendimento zero", "set": {"yield_bp": 0}, "expect": ["item 'tier_test'", "campo 'yield_bp'", "abaixo do mínimo"]},
		{"label": "rendimento negativo", "set": {"yield_bp": -1}, "expect": ["item 'tier_test'", "campo 'yield_bp'", "abaixo do mínimo"]},
		{"label": "rendimento acima do teto", "set": {"yield_bp": GatherTierLoader.MAX_YIELD_BP + 1}, "expect": ["item 'tier_test'", "campo 'yield_bp'", "acima do máximo"]},
	]
	for test_case: Dictionary in cases:
		var row: Dictionary = _record()
		if test_case.has("erase"):
			row.erase(test_case["erase"])
		else:
			row.merge(test_case["set"], true)
		var records: Array[Dictionary] = [row]
		var fragments: Array[String] = []
		fragments.assign(test_case["expect"])
		_expect_failure(test_case["label"], records, fragments)
	var twice: Array[Dictionary] = [_record(), _record()]
	_expect_failure("id repetido", twice, ["gather_tiers.json", "item 'tier_test'", "campo 'id'", "id duplicado"])


func test_a_missing_file_is_an_empty_list_and_a_present_invalid_file_fails() -> void:
	var missing: GatherTierLoader.LoadResult = GatherTierLoader.load_dir("res://data/economy_missing")
	assert_true(missing.result.ok, "O arquivo é opcional: pasta sem ele dá lista vazia e sucesso.")
	assert_true(missing.tiers.is_empty())
	var no_tables: Dictionary[String, Array] = {}
	var without_table: GatherTierLoader.LoadResult = GatherTierLoader.from_tables(no_tables, DATA_DIR)
	assert_true(without_table.result.ok and without_table.tiers.is_empty(), "Sem a tabela em memória: lista vazia.")
	var dir: DirAccess = DirAccess.create_temp("lw160b1")
	_temp_dirs.append(dir)
	var file: FileAccess = FileAccess.open(dir.get_current_dir().path_join(TIERS_FILE), FileAccess.WRITE)
	file.store_string("[{\"id\": \"apprentice\", \"yield_bp\": 0}]")
	file.close()
	var invalid: GatherTierLoader.LoadResult = GatherTierLoader.load_dir(dir.get_current_dir())
	assert_false(invalid.result.ok, "Arquivo presente e inválido falha: não vira lista vazia.")
	assert_eq(invalid.result.code, EconomyCodes.DATA_INVALID)
	assert_string_contains(invalid.result.message, TIERS_FILE)
	assert_string_contains(invalid.result.message, "campo 'yield_bp'")
