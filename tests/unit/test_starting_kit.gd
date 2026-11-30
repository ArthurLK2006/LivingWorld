extends GutTest
## LW-149a: data/character/starting_kit.json, lido e validado pelo `StartingKitLoader` (docs/fase-5/dados.md, `starting_kit.json`; docs/modules/character.md, E6). O kit é UM SÓ, igual nas três origens: espada e armadura leve, 1 de cada, qualidade 30 [HIP]. O carregador NÃO recebe a origem e o esquema não tem coluna de origem. Dado inválido falha apontando arquivo, item e campo, com tabelas montadas em memória (nada é gravado em disco). As origens são de `test_origin_defs.gd`.

const DATA_DIR: String = "res://data/character"
const LOADER_PATH: String = "res://src/sim/character/origin/starting_kit_loader.gd"
const KIT_COLUMNS: Array[String] = ["item_def_id", "count", "quality"]
const ITEM_IDS: Array[String] = ["item_sword", "item_armor_light", "item_armor_heavy"]


## Um valor DIFERENTE por coluna (count 3, quality 77): se duas colunas se trocarem no carregador, a conferência pega.
func _entry(item_def_id: String = "item_sword") -> Dictionary:
	return {"id": "kit__%s" % item_def_id, "item_def_id": item_def_id, "count": 3, "quality": 77}


func _load(entries: Array[Dictionary]) -> StartingKitLoader.LoadResult:
	return _load_with(entries, ITEM_IDS)


func _load_with(entries: Array[Dictionary], item_ids: Array[String]) -> StartingKitLoader.LoadResult:
	var tables: Dictionary[String, Array] = {}
	tables[StartingKitLoader.KIT_TABLE] = entries
	return StartingKitLoader.from_tables(tables, DATA_DIR, item_ids)


func _expect_failure(label: String, loaded: StartingKitLoader.LoadResult, fragments: Array[String]) -> void:
	assert_false(loaded.result.ok, "%s: deveria falhar." % label)
	assert_eq(loaded.result.code, "CHARACTER_DATA_INVALID", label)
	assert_true(loaded.entries.is_empty(), "%s: falha não devolve linhas do kit." % label)
	for fragment: String in fragments:
		assert_string_contains(loaded.result.message, fragment, "%s: a mensagem deveria citar '%s'." % [label, fragment])


## Os ids do catálogo REAL de itens (o que o `app` passa ao carregador).
func _real_item_ids() -> Array[String]:
	var items: ItemDefsLoader.LoadResult = ItemDefsLoader.load_dir()
	assert_true(items.result.ok, items.result.message)
	var ids: Array[String] = []
	for def: ItemDef in items.items:
		ids.append(def.id)
	return ids


func _records(loaded: StartingKitLoader.LoadResult) -> Array[Dictionary]:
	var records: Array[Dictionary] = []
	for entry: KitEntry in loaded.entries:
		records.append(entry.to_record())
	return records


## As linhas do arquivo JSON (sem passar pelo carregador).
func _raw_rows(file_name: String) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("%s/%s" % [DATA_DIR, file_name]))
	assert_eq(typeof(parsed), TYPE_ARRAY, "%s é uma lista de linhas." % file_name)
	if typeof(parsed) == TYPE_ARRAY:
		rows.assign(parsed)
	return rows


## A união das colunas das linhas do arquivo, em ordem alfabética.
func _raw_columns(file_name: String) -> Array[String]:
	var columns: Array[String] = []
	for row: Dictionary in _raw_rows(file_name):
		for column: String in row.keys():
			if not columns.has(column):
				columns.append(column)
	columns.sort()
	return columns


func test_the_real_file_loads_sword_and_light_armor_one_of_each_at_quality_30() -> void:
	var loaded: StartingKitLoader.LoadResult = StartingKitLoader.load_dir(DATA_DIR, _real_item_ids())
	assert_true(loaded.result.ok, loaded.result.message)
	var rows: Array = []
	for entry: KitEntry in loaded.entries:
		rows.append([entry.id, entry.item_def_id, entry.count, entry.quality])
	var expected: Array = [["kit__item_sword", "item_sword", 1, 30], ["kit__item_armor_light", "item_armor_light", 1, 30]]
	assert_eq(rows, expected, "Espada e armadura leve, 1 de cada, qualidade 30 (faixa Comum) [HIP], na ordem do arquivo.")


func test_the_kit_is_the_same_for_every_origin_because_the_loader_never_receives_one() -> void:
	var loader_script: GDScript = load(LOADER_PATH) as GDScript
	var parameter_counts: Dictionary = {}
	for method: Dictionary in loader_script.get_script_method_list():
		var parameters: Array = method["args"]
		parameter_counts[str(method["name"])] = parameters.size()
		for parameter: Dictionary in parameters:
			assert_false(str(parameter["name"]).to_lower().contains("origin"), "%s: nenhum parâmetro de origem." % str(method["name"]))
	assert_eq(parameter_counts.get("load_dir"), 2, "`load_dir(base_dir, item_ids)`: o kit nem recebe a origem.")
	assert_eq(parameter_counts.get("from_tables"), 3, "`from_tables(tables, base_dir, item_ids)`: o kit nem recebe a origem.")
	var item_ids: Array[String] = _real_item_ids()
	var first: Array[Dictionary] = _records(StartingKitLoader.load_dir(DATA_DIR, item_ids))
	assert_eq(first.size(), 2)
	var origin_ids: Array[String] = []
	for row: Dictionary in _raw_rows("origins.json"):
		origin_ids.append(str(row["id"]))
	assert_eq(origin_ids, ["origin_field", "origin_city", "origin_road"] as Array[String], "As três origens reais.")
	for origin_id: String in origin_ids:
		assert_eq(_records(StartingKitLoader.load_dir(DATA_DIR, item_ids)), first, "%s: o kit é o mesmo (espada e armadura leve, count 1, quality 30)." % origin_id)


func test_each_column_goes_to_its_own_field_and_the_rows_survive_a_rewrite() -> void:
	var loaded: StartingKitLoader.LoadResult = _load([_entry("item_sword"), _entry("item_armor_heavy")])
	assert_true(loaded.result.ok, loaded.result.message)
	var expected: Array[Dictionary] = [_entry("item_sword"), _entry("item_armor_heavy")]
	assert_eq(_records(loaded), expected, "Cada coluna vai para o seu campo (count 3 e quality 77 não se confundem).")
	var item_ids: Array[String] = _real_item_ids()
	var first: Array[Dictionary] = _records(StartingKitLoader.load_dir(DATA_DIR, item_ids))
	var parsed: Variant = JSON.parse_string(JSON.stringify(first))  # Variant: fronteira com o JSON, tipada logo abaixo.
	var rows: Array[Dictionary] = []
	rows.assign(parsed)
	var again: StartingKitLoader.LoadResult = _load_with(rows, item_ids)
	assert_true(again.result.ok, again.result.message)
	assert_eq(_records(again), first, "Linhas reescritas e relidas dão as mesmas linhas do kit.")


func test_both_ends_of_every_range_are_accepted_and_an_empty_kit_is_valid() -> void:
	var lowest: Dictionary = {"id": "kit__item_sword", "item_def_id": "item_sword", "count": 1, "quality": 1}
	var highest: Dictionary = {"id": "kit__item_armor_light", "item_def_id": "item_armor_light", "count": 1000, "quality": 100}
	var loaded: StartingKitLoader.LoadResult = _load([lowest, highest])
	assert_true(loaded.result.ok, loaded.result.message)
	var expected: Array[Dictionary] = [lowest, highest]
	assert_eq(_records(loaded), expected, "count 1 e 1.000, quality 1 e 100 valem.")
	var empty: StartingKitLoader.LoadResult = _load([])
	assert_true(empty.result.ok, empty.result.message)
	assert_true(empty.entries.is_empty(), "Um kit vazio (zero linhas) é válido; só o arquivo tem de existir.")


func test_a_missing_column_is_refused_for_each_column() -> void:
	for column: String in KIT_COLUMNS:
		var row: Dictionary = _entry()
		row.erase(column)
		_expect_failure("coluna ausente: %s" % column, _load([row]), ["starting_kit.json", "item 'kit__item_sword'", "campo '%s'" % column, "obrigatório ausente"])


func test_invalid_rows_are_refused_pointing_at_file_item_and_field() -> void:
	var cases: Array[Dictionary] = [
		{"label": "tipo errado: número no item", "set": {"item_def_id": 5}, "expect": ["campo 'item_def_id'", "tipo inválido"]},
		{"label": "tipo errado: texto na quantidade", "set": {"count": "1"}, "expect": ["campo 'count'", "tipo inválido"]},
		{"label": "tipo errado: decimal na quantidade", "set": {"count": 1.5}, "expect": ["campo 'count'", "tipo inválido"]},
		{"label": "tipo errado: booleano na quantidade", "set": {"count": true}, "expect": ["campo 'count'", "tipo inválido"]},
		{"label": "tipo errado: texto na qualidade", "set": {"quality": "30"}, "expect": ["campo 'quality'", "tipo inválido"]},
		{"label": "tipo errado: decimal na qualidade", "set": {"quality": 30.5}, "expect": ["campo 'quality'", "tipo inválido"]},
		{"label": "quantidade zero", "set": {"count": 0}, "expect": ["campo 'count'", "abaixo do mínimo"]},
		{"label": "quantidade negativa", "set": {"count": -1}, "expect": ["campo 'count'", "abaixo do mínimo"]},
		{"label": "quantidade acima de 1.000", "set": {"count": 1001}, "expect": ["campo 'count'", "acima do máximo"]},
		{"label": "qualidade zero", "set": {"quality": 0}, "expect": ["campo 'quality'", "abaixo do mínimo"]},
		{"label": "qualidade negativa", "set": {"quality": -5}, "expect": ["campo 'quality'", "abaixo do mínimo"]},
		{"label": "qualidade acima de 100", "set": {"quality": 101}, "expect": ["campo 'quality'", "acima do máximo"]},
		{"label": "o kit não tem coluna de origem (origin_id)", "set": {"origin_id": "origin_field"}, "expect": ["campo 'origin_id'", "campo desconhecido"]},
		{"label": "o kit não tem coluna de origem (origin)", "set": {"origin": "field"}, "expect": ["campo 'origin'", "campo desconhecido"]},
		{"label": "campo desconhecido", "set": {"extra_column": 1}, "expect": ["campo 'extra_column'", "campo desconhecido"]},
		{"label": "id com um sublinhado só", "set": {"id": "kit_item_sword"}, "expect": ["campo 'id'", "esperado 'kit__item_sword'"]},
		{"label": "id sem o prefixo kit__", "set": {"id": "item_sword"}, "expect": ["campo 'id'", "esperado 'kit__item_sword'"]},
		{"label": "id só com o prefixo", "set": {"id": "kit__"}, "expect": ["campo 'id'", "esperado 'kit__item_sword'"]},
		{"label": "id de OUTRO item", "set": {"id": "kit__item_armor_light"}, "expect": ["campo 'id'", "esperado 'kit__item_sword'"]},
		{"label": "id fora de snake_case", "set": {"id": "Kit__item_sword"}, "expect": ["campo 'id'", "id inválido"]},
		{"label": "item que não existe no catálogo", "set": {"id": "kit__item_axe", "item_def_id": "item_axe"}, "expect": ["campo 'item_def_id'", "o item 'item_axe' não existe"]},
		{"label": "item vazio", "set": {"id": "kit__", "item_def_id": ""}, "expect": ["campo 'item_def_id'", "o item '' não existe"]},
	]
	for test_case: Dictionary in cases:
		var row: Dictionary = _entry()
		row.merge(test_case["set"], true)
		var fragments: Array[String] = ["starting_kit.json", "item '%s'" % row["id"]]
		var specific: Array[String] = []
		specific.assign(test_case["expect"])
		fragments.append_array(specific)
		_expect_failure(test_case["label"], _load([row]), fragments)
	_expect_failure("id repetido", _load([_entry("item_sword"), _entry("item_sword")]), ["starting_kit.json", "item 'kit__item_sword'", "campo 'id'", "id duplicado"])
	_expect_failure("catálogo sem nenhum item", _load_with([_entry()], [] as Array[String]), ["starting_kit.json", "campo 'item_def_id'", "o item 'item_sword' não existe"])


func test_missing_files_fail_naming_the_file() -> void:
	_expect_failure("pasta sem o arquivo", StartingKitLoader.load_dir("res://data/character_missing", ITEM_IDS), ["starting_kit.json", "arquivo não encontrado"])
	var no_tables: Dictionary[String, Array] = {}
	_expect_failure("sem a tabela", StartingKitLoader.from_tables(no_tables, DATA_DIR, ITEM_IDS), ["starting_kit.json", "arquivo não encontrado"])


## Teste de dados (dados.md, `starting_kit.json`): nem o kit nem o nível inicial das habilidades têm referência à origem, e a origem não traz kit, nível, item nem relação.
func test_no_data_file_ties_the_kit_or_the_starting_level_to_the_origin() -> void:
	assert_eq(_raw_columns("starting_kit.json"), ["count", "id", "item_def_id", "quality"] as Array[String], "O kit tem só estas quatro colunas: nenhuma de origem.")
	assert_eq(_raw_columns("origins.json"), ["birthplace_kind", "id", "name_key", "start_place_id", "story_key"] as Array[String], "A origem tem só estas cinco colunas: nenhuma de kit, nível, item nem relação.")
	for file_name: String in ["starting_kit.json", "character_params.json", "skills.json"]:
		for column: String in _raw_columns(file_name):
			assert_false(column.to_lower().contains("origin"), "%s: a coluna '%s' não pode se referir à origem." % [file_name, column])
