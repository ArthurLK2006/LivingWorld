extends GutTest
## E3-1 / S2a (contrato 18.14, R15; docs/economia/CONTRATO_18-14_PROPOSTA_15-12.md): a receita do jogador com SAÍDA EM BEM no `ForgeRecipeLoader` e no `ForgeCatalog`, sem tocar nos dados reais (a ligação é da S2b). Quase tudo por `from_tables` (dado em memória); um teste lê o `forge_recipes.json` REAL: ele carrega igual a antes (as mesmas três receitas de item, cada `to_record()` com as mesmas 11 colunas e os mesmos valores).
## A receita tem `item_def_id` (item) OU `output_good_id` (bem), nunca os dois nem nenhum; `output_quantity` vem com o bem e só com ele; a receita de item exige `quality` e a de bem não pode ter; várias receitas de bem podem fazer o mesmo bem; a receita de bem não cruza com a regra "uma receita por item" nem com o catálogo de itens.

const DATA_DIR: String = "res://data/character"
const INVALID_CODE: String = "CHARACTER_DATA_INVALID"
## As 11 colunas de uma receita de item (as do arquivo de hoje) e as 11 de uma receita de bem.
const ITEM_COLUMNS: Array[String] = ["id", "item_def_id", "good_id", "quantity", "quality", "station_kind", "duration_minutes", "difficulty", "milestone_tier", "instructor_occupation_id", "instructor_price"]
const GOOD_COLUMNS: Array[String] = ["id", "good_id", "quantity", "output_good_id", "output_quantity", "station_kind", "duration_minutes", "difficulty", "milestone_tier", "instructor_occupation_id", "instructor_price"]
## O que o arquivo real tem hoje, escrito à mão a partir do JSON (as três receitas de item, na ordem do arquivo).
## S3a (ligação pedra e bronze): as duas receitas de BEM que o arquivo real ganhou (fundição e picareta de bronze) e, no S5b, as duas do ferro (fundição e picareta de ferro) e, no S6, as duas do aço (fundição e picareta de aço) e, no S6b, as três dos machados (bronze, ferro e aço), na ordem do arquivo, depois das três de item.
const REAL_GOOD_IDS: Array[String] = ["forge_smelt_bronze", "forge_pickaxe_bronze", "forge_smelt_iron", "forge_pickaxe_iron", "forge_smelt_steel", "forge_pickaxe_steel", "forge_axe_bronze", "forge_axe_iron", "forge_axe_steel"]
const REAL_RECORDS: Array = [
	{"id": "forge_sword", "item_def_id": "item_sword", "good_id": "metal", "quantity": 2, "quality": 30, "station_kind": "workshop", "duration_minutes": 18, "difficulty": 20, "milestone_tier": "apprentice", "instructor_occupation_id": "", "instructor_price": 0},
	{"id": "forge_armor_light", "item_def_id": "item_armor_light", "good_id": "metal", "quantity": 4, "quality": 30, "station_kind": "workshop", "duration_minutes": 26, "difficulty": 45, "milestone_tier": "professional", "instructor_occupation_id": "artisan", "instructor_price": 400},
	{"id": "forge_armor_heavy", "item_def_id": "item_armor_heavy", "good_id": "metal", "quantity": 8, "quality": 30, "station_kind": "workshop", "duration_minutes": 38, "difficulty": 70, "milestone_tier": "master", "instructor_occupation_id": "artisan", "instructor_price": 1200},
]

var _items: ItemCatalog
var _tiers: ForgeTierLoader.LoadResult


func before_each() -> void:
	var items: ItemDefsLoader.LoadResult = ItemDefsLoader.load_dir(DATA_DIR)
	_tiers = ForgeTierLoader.load_dir(DATA_DIR)
	assert_true(items.result.ok and _tiers.result.ok, "Os dados reais de itens e de patamares carregam.")
	_items = ItemCatalog.new(items)


# ---------------------------------------------------------------- ajudantes

## Uma receita de ITEM válida, com valores todos diferentes entre si (usa um item que existe nos dados reais).
func _item_row() -> Dictionary:
	return {"id": "forge_test", "item_def_id": "item_sword", "good_id": "ore", "quantity": 2, "quality": 31, "station_kind": "workshop", "duration_minutes": 11, "difficulty": 12, "milestone_tier": "professional", "instructor_occupation_id": "artisan", "instructor_price": 250}


## Uma receita de BEM válida: uma entrada (`good_id`, `quantity`) e uma saída (`output_good_id`, `output_quantity`).
func _good_row(recipe_id: String = "forge_ingot", output_good_id: String = "metal") -> Dictionary:
	return {"id": recipe_id, "good_id": "ore", "quantity": 2, "output_good_id": output_good_id, "output_quantity": 3, "station_kind": "workshop", "duration_minutes": 11, "difficulty": 12, "milestone_tier": "professional", "instructor_occupation_id": "artisan", "instructor_price": 250}


func _load(records: Array[Dictionary]) -> ForgeRecipeLoader.LoadResult:
	var tables: Dictionary[String, Array] = {}
	tables[ForgeRecipeLoader.RECIPES_TABLE] = records
	return ForgeRecipeLoader.from_tables(tables, DATA_DIR)


func _expect_failure(label: String, records: Array[Dictionary], fragments: Array[String]) -> void:
	var loaded: ForgeRecipeLoader.LoadResult = _load(records)
	assert_false(loaded.result.ok, "%s: deveria falhar." % label)
	assert_eq(loaded.result.code, INVALID_CODE, label)
	assert_true(loaded.recipes.is_empty(), "%s: falha não devolve receita." % label)
	for fragment: String in fragments:
		assert_string_contains(loaded.result.message, fragment, "%s: a mensagem deveria citar '%s'." % [label, fragment])


## As três receitas reais de hoje, como linhas (o ponto de partida dos testes do catálogo).
func _real_rows() -> Array[Dictionary]:
	var loaded: ForgeRecipeLoader.LoadResult = ForgeRecipeLoader.load_dir(DATA_DIR)
	assert_true(loaded.result.ok, loaded.result.message)
	var rows: Array[Dictionary] = []
	for recipe: ForgeRecipeDef in loaded.recipes:
		rows.append(recipe.to_record())
	return rows


func _catalog(records: Array[Dictionary]) -> ForgeCatalog:
	var loaded: ForgeRecipeLoader.LoadResult = _load(records)
	assert_true(loaded.result.ok, loaded.result.message)
	return ForgeCatalog.new(_items, loaded, _tiers)


func _sorted_keys(record: Dictionary) -> Array[String]:
	var keys: Array[String] = []
	keys.assign(record.keys())
	keys.sort()
	return keys


func _sorted(columns: Array[String]) -> Array[String]:
	var copy: Array[String] = []
	copy.assign(columns)
	copy.sort()
	return copy


# ---------------------------------------------------------------- o carregador

func test_a_goods_recipe_loads_with_its_own_columns() -> void:
	var loaded: ForgeRecipeLoader.LoadResult = _load([_good_row()] as Array[Dictionary])
	assert_true(loaded.result.ok, loaded.result.message)
	var recipe: ForgeRecipeDef = loaded.recipes[0]
	assert_true(recipe.produces_good(), "A receita com `output_good_id` é de bem.")
	assert_eq([recipe.id, recipe.good_id, recipe.quantity, recipe.output_good_id, recipe.output_quantity], ["forge_ingot", "ore", 2, "metal", 3], "Entrada e saída vão cada uma para o seu campo.")
	assert_eq([recipe.item_def_id, recipe.quality], ["", 0], "Sem item e sem qualidade na receita de bem.")
	assert_eq(recipe.to_record(), _good_row(), "O registro de volta é a linha: sem `item_def_id` nem `quality`, com as duas colunas novas.")
	assert_eq(_sorted_keys(recipe.to_record()), _sorted(GOOD_COLUMNS), "Exatamente as 11 colunas da receita de bem.")


func test_an_item_recipe_keeps_exactly_the_eleven_columns_of_today() -> void:
	var loaded: ForgeRecipeLoader.LoadResult = _load([_item_row()] as Array[Dictionary])
	assert_true(loaded.result.ok, loaded.result.message)
	var recipe: ForgeRecipeDef = loaded.recipes[0]
	assert_false(recipe.produces_good(), "Receita de item não é de bem.")
	assert_eq([recipe.output_good_id, recipe.output_quantity], ["", 0], "Sem saída em bem na receita de item.")
	assert_eq(recipe.to_record(), _item_row(), "O registro de volta é a linha, sem coluna nova.")
	assert_eq(_sorted_keys(recipe.to_record()), _sorted(ITEM_COLUMNS), "Exatamente as 11 colunas de sempre: a coluna nova não vaza para a receita de item.")


func test_the_output_quantity_accepts_both_ends_of_its_range_and_refuses_outside() -> void:
	for accepted: int in [1, ForgeRecipeLoader.MAX_NUMBER]:
		var row: Dictionary = _good_row()
		row["output_quantity"] = accepted
		var loaded: ForgeRecipeLoader.LoadResult = _load([row] as Array[Dictionary])
		assert_true(loaded.result.ok, "output_quantity %d: %s" % [accepted, loaded.result.message])
		if loaded.result.ok:
			assert_eq(loaded.recipes[0].output_quantity, accepted)
	var zero: Dictionary = _good_row()
	zero["output_quantity"] = 0
	_expect_failure("quantidade de saída zero", [zero] as Array[Dictionary], ["item 'forge_ingot'", "campo 'output_quantity'", "abaixo do mínimo"])
	var too_many: Dictionary = _good_row()
	too_many["output_quantity"] = ForgeRecipeLoader.MAX_NUMBER + 1
	_expect_failure("quantidade de saída acima do teto", [too_many] as Array[Dictionary], ["item 'forge_ingot'", "campo 'output_quantity'", "acima do máximo"])


func test_each_wrong_form_of_output_is_refused_pointing_at_file_item_and_field() -> void:
	var cases: Array[Dictionary] = [
		{"label": "os dois: item e bem", "base": "good", "set": {"item_def_id": "item_sword", "quality": 30}, "erase": [], "expect": ["forge_recipes.json", "item 'forge_ingot'", "campo 'output_good_id'", "os dois", "exatamente um"]},
		{"label": "os dois, sem as colunas acessórias", "base": "item", "set": {"output_good_id": "metal"}, "erase": [], "expect": ["item 'forge_test'", "campo 'output_good_id'", "os dois"]},
		{"label": "nenhum dos dois", "base": "good", "set": {}, "erase": ["output_good_id", "output_quantity"], "expect": ["forge_recipes.json", "item 'forge_ingot'", "campo 'item_def_id'", "obrigatório ausente", "exatamente um"]},
		{"label": "output_quantity sem bem (receita de item)", "base": "item", "set": {"output_quantity": 2}, "erase": [], "expect": ["item 'forge_test'", "campo 'output_quantity'", "só vale com `output_good_id`"]},
		{"label": "output_quantity sozinha, sem saída nenhuma", "base": "item", "set": {"output_quantity": 2}, "erase": ["item_def_id", "quality"], "expect": ["campo 'item_def_id'", "obrigatório ausente", "campo 'output_quantity'", "só vale com `output_good_id`"]},
		{"label": "receita de bem sem output_quantity", "base": "good", "set": {}, "erase": ["output_quantity"], "expect": ["item 'forge_ingot'", "campo 'output_quantity'", "obrigatório ausente", "receita de bem"]},
		{"label": "quality em receita de bem", "base": "good", "set": {"quality": 30}, "erase": [], "expect": ["item 'forge_ingot'", "campo 'quality'", "receita de bem não tem `quality`"]},
		{"label": "receita de item sem quality", "base": "item", "set": {}, "erase": ["quality"], "expect": ["item 'forge_test'", "campo 'quality'", "obrigatório ausente", "receita de item"]},
		{"label": "bem de saída vazio", "base": "good", "set": {"output_good_id": ""}, "erase": [], "expect": ["item 'forge_ingot'", "campo 'output_good_id'", "vazio"]},
		{"label": "item vazio na receita de item", "base": "item", "set": {"item_def_id": ""}, "expect": ["item 'forge_test'", "campo 'item_def_id'", "vazio"], "erase": []},
		{"label": "tipo errado no bem de saída", "base": "good", "set": {"output_good_id": 5}, "erase": [], "expect": ["item 'forge_ingot'", "campo 'output_good_id'", "tipo inválido"]},
		{"label": "tipo errado na quantidade de saída", "base": "good", "set": {"output_quantity": "muitos"}, "erase": [], "expect": ["item 'forge_ingot'", "campo 'output_quantity'", "tipo inválido"]},
		{"label": "id sem o prefixo forge_ na receita de bem", "base": "good", "set": {"id": "ingot"}, "erase": [], "expect": ["item 'ingot'", "campo 'id'", "forge_"]},
		{"label": "campo desconhecido na receita de bem", "base": "good", "set": {"extra_column": 1}, "erase": [], "expect": ["item 'forge_ingot'", "campo 'extra_column'", "campo desconhecido"]},
		{"label": "item_def_id presente e vazio junto de output_good_id", "base": "good", "set": {"item_def_id": ""}, "erase": [], "expect": ["item 'forge_ingot'", "campo 'output_good_id'", "os dois", "campo 'item_def_id'", "vazio"]},
		{"label": "output_good_id presente e vazio junto de item_def_id", "base": "item", "set": {"output_good_id": ""}, "erase": [], "expect": ["item 'forge_test'", "campo 'output_good_id'", "os dois", "vazio"]},
		{"label": "saída igual à entrada (devolve o mesmo bem que consome)", "base": "good", "set": {"output_good_id": "ore"}, "erase": [], "expect": ["forge_recipes.json", "item 'forge_ingot'", "campo 'output_good_id'", "mesmo bem", "`good_id`"]},
	]
	for test_case: Dictionary in cases:
		var row: Dictionary = _good_row() if test_case["base"] == "good" else _item_row()
		row.merge(test_case["set"], true)
		var erased: Array = test_case["erase"]
		for column: String in erased:
			row.erase(column)
		var fragments: Array[String] = []
		fragments.assign(test_case["expect"])
		_expect_failure(test_case["label"], [row] as Array[Dictionary], fragments)


func test_two_goods_recipes_with_the_same_output_are_valid() -> void:
	var rows: Array[Dictionary] = [_good_row("forge_ingot_a", "metal"), _good_row("forge_ingot_b", "metal")]
	rows[1]["good_id"] = "scrap"
	var loaded: ForgeRecipeLoader.LoadResult = _load(rows)
	assert_true(loaded.result.ok, loaded.result.message)
	assert_eq([loaded.recipes[0].output_good_id, loaded.recipes[1].output_good_id], ["metal", "metal"], "Duas receitas fazem o mesmo bem (por entradas diferentes): válido.")
	var same_input: Array[Dictionary] = [_good_row("forge_ingot_a", "metal"), _good_row("forge_ingot_b", "metal")]
	assert_true(_load(same_input).result.ok, "Até com a mesma entrada: o que repete é o id, não a saída.")


# ---------------------------------------------------------------- o catálogo

func test_a_goods_recipe_enters_the_catalog_without_crossing_with_items() -> void:
	var rows: Array[Dictionary] = _real_rows()
	rows.append(_good_row("forge_ingot", "item_sword"))
	var catalog: ForgeCatalog = _catalog(rows)
	assert_eq(catalog.problem, "", "Receita de bem entre as de item: o catálogo serve (o bem 'item_sword' não é conferido contra os itens).")
	assert_eq(catalog.recipes().size(), REAL_RECORDS.size() + REAL_GOOD_IDS.size() + 1, "A de bem entra em `recipes()`.")
	assert_eq(catalog.recipes()[REAL_RECORDS.size() + REAL_GOOD_IDS.size()].id, "forge_ingot", "Na ordem do arquivo (depois das do arquivo real).")
	var ingot: ForgeRecipeDef = catalog.recipe_of("forge_ingot")
	assert_not_null(ingot, "A de bem se acha pelo id da receita.")
	assert_true(ingot.produces_good())
	assert_true(catalog.known_ids().has("forge_ingot"))
	assert_null(catalog.recipe_for_item(""), "A receita de bem não responde por item algum.")
	assert_eq(catalog.recipe_for_item("item_sword").id, "forge_sword", "O item que tem o mesmo texto do bem de saída segue sendo da receita de item.")


func test_goods_recipes_with_the_same_output_do_not_collide_in_the_catalog() -> void:
	var rows: Array[Dictionary] = _real_rows()
	rows.append(_good_row("forge_ingot_a", "metal"))
	rows.append(_good_row("forge_ingot_b", "metal"))
	var catalog: ForgeCatalog = _catalog(rows)
	assert_eq(catalog.problem, "", "A regra 'uma receita por item' não vale para a receita de bem.")
	assert_eq(catalog.recipes().size(), REAL_RECORDS.size() + REAL_GOOD_IDS.size() + 2)
	assert_not_null(catalog.recipe_of("forge_ingot_a"))
	assert_not_null(catalog.recipe_of("forge_ingot_b"))
	var only_goods: Array[Dictionary] = [_good_row("forge_ingot_a", "metal"), _good_row("forge_ingot_b", "metal")]
	assert_eq(_catalog(only_goods).problem, "", "Só receitas de bem também servem.")


func test_the_item_rules_of_the_catalog_still_hold_next_to_goods_recipes() -> void:
	var twice: Array[Dictionary] = _real_rows()
	twice.append(_good_row())
	var again: Dictionary = _item_row()
	again["id"] = "forge_sword_again"
	twice.append(again)
	var duplicated: ForgeCatalog = _catalog(twice)
	assert_string_contains(duplicated.problem, "uma receita por item", "Dois itens iguais continuam recusados.")
	assert_string_contains(duplicated.problem, "forge_sword_again")
	var ghost_rows: Array[Dictionary] = _real_rows()
	ghost_rows.append(_good_row())
	var ghost: Dictionary = _item_row()
	ghost["id"] = "forge_ghost"
	ghost["item_def_id"] = "item_ghost"
	ghost_rows.append(ghost)
	var unknown_item: ForgeCatalog = _catalog(ghost_rows)
	assert_string_contains(unknown_item.problem, "item_ghost", "Item que não consta do catálogo de itens continua recusado.")
	assert_string_contains(unknown_item.problem, "não consta do catálogo de itens")


# ---------------------------------------------------------------- os dados reais

func test_the_real_file_keeps_the_three_item_recipes_with_the_same_records_and_adds_the_nine_good_recipes() -> void:
	var loaded: ForgeRecipeLoader.LoadResult = ForgeRecipeLoader.load_dir(DATA_DIR)
	assert_true(loaded.result.ok, loaded.result.message)
	var expected_total: int = REAL_RECORDS.size() + REAL_GOOD_IDS.size()
	assert_eq(loaded.recipes.size(), expected_total, "As três receitas de item de antes e as nove de bem do piloto (bronze, ferro e aço, e os três machados).")
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_DIR.path_join(ForgeRecipeLoader.RECIPES_FILE)))  # Variant: fronteira com o JSON, tipada logo abaixo.
	var raw_rows: Array = []
	if typeof(parsed) == TYPE_ARRAY:
		raw_rows = parsed
	assert_eq(raw_rows.size(), expected_total, "O arquivo tem as três linhas de item e as nove de bem.")
	for index: int in loaded.recipes.size():
		var recipe: ForgeRecipeDef = loaded.recipes[index]
		if index < REAL_RECORDS.size():
			assert_false(recipe.produces_good(), "%s: segue sendo receita de item." % recipe.id)
			assert_eq(recipe.to_record(), REAL_RECORDS[index], "%s: o registro é idêntico ao de antes." % recipe.id)
			assert_eq(_sorted_keys(recipe.to_record()), _sorted(ITEM_COLUMNS), "%s: as 11 colunas de sempre." % recipe.id)
		else:
			assert_true(recipe.produces_good(), "%s: é receita de bem." % recipe.id)
			assert_eq(recipe.id, REAL_GOOD_IDS[index - REAL_RECORDS.size()], "A receita de bem, na ordem do arquivo.")
			assert_eq(_sorted_keys(recipe.to_record()), _sorted(GOOD_COLUMNS), "%s: as 11 colunas da receita de bem." % recipe.id)
		var raw_row: Dictionary = raw_rows[index]
		assert_eq(_sorted_keys(raw_row), _sorted_keys(recipe.to_record()), "%s: as colunas do arquivo são as do registro." % recipe.id)