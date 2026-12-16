extends GutTest
## E4-1 / S1d (contrato 18.14, R21 ampliada): o bem MARCADO `player_sourced` (a matéria-prima que o jogador coleta e a barra que ele funde: só ele a obtém, e a reposição do mercado a supre) fica fora da regra "todo bem é produzido por exatamente uma receita de NPC", mas com o sinal TROCADO: a marca é uma declaração e a carga a CONFERE, então nenhuma receita de NPC pode produzi-lo. O bem sem a marca segue exigindo exatamente uma; a ferramenta por nível (S1c) segue de zero a uma. Tabelas em memória (`from_tables`), sem escrever em disco; os dados reais só são lidos.

const DATA_DIR: String = "res://data/economy"
const SOURCED_GOOD: String = "ore_test"
const RECIPE_COUNT: int = 10


func _tables() -> Dictionary[String, Array]:
	var bundle: DataBundle = DataLoader.load_all(DATA_DIR, ProductionLoader.build_schemas())
	assert_true(bundle.is_valid(), bundle.describe_issues())
	var copy: Dictionary[String, Array] = {}
	for table_id: String in bundle.tables:
		copy[table_id] = bundle.tables[table_id].duplicate(true)
	return copy


## Acrescenta o bem de teste: `sourced` é a marca (true ou false) ou null para o campo AUSENTE; `leveled` o faz ferramenta por nível.
func _add_good(tables: Dictionary[String, Array], sourced: Variant, leveled: bool = false) -> void:
	var good: Dictionary = {"id": SOURCED_GOOD, "name_key": "good.%s.name" % SOURCED_GOOD, "category": "tool" if leveled else "raw_material", "base_value": 9, "weight": 2, "perishability_days": 0}
	if sourced != null:
		good["player_sourced"] = sourced
	if leveled:
		good["tool_kind"] = "pickaxe"
		good["tool_level"] = 1
	tables["goods"].append(good)


## Acrescenta uma receita de NPC (sem insumo, como as de extração) que produz o bem de teste.
func _add_recipe(tables: Dictionary[String, Array], recipe_id: String) -> void:
	tables["recipes"].append({"id": recipe_id, "name_key": "recipe.%s.name" % recipe_id, "occupation_id": "artisan", "workers_per_batch": 2, "max_batches_per_hour": 1, "wage_per_hour": 1})
	tables["recipe_outputs"].append({"id": "%s_out_%s" % [recipe_id, SOURCED_GOOD], "recipe_id": recipe_id, "good_id": SOURCED_GOOD, "quantity": 1})


func _load(tables: Dictionary[String, Array]) -> ProductionLoader.LoadResult:
	return ProductionLoader.from_tables(tables, DATA_DIR)


func test_the_real_data_loads_and_no_npc_recipe_produces_a_marked_good() -> void:
	var goods: GoodsLoader.LoadResult = GoodsLoader.load_dir(DATA_DIR)
	assert_true(goods.result.ok, goods.result.message)
	var loaded: ProductionLoader.LoadResult = ProductionLoader.load_dir(DATA_DIR)
	assert_true(loaded.result.ok, loaded.result.message)
	assert_eq(loaded.recipes.size(), RECIPE_COUNT, "A marca não faz nascer receita de NPC.")
	for good: GoodDef in goods.goods:
		if not good.player_sourced:
			continue
		for recipe_id: String in loaded.recipes:
			assert_false(loaded.recipes[recipe_id].outputs.has(good.id), "%s: bem só do jogador (`player_sourced`) não sai da receita de NPC '%s'." % [good.id, recipe_id])


func test_a_marked_good_needs_no_npc_recipe() -> void:
	var tables: Dictionary[String, Array] = _tables()
	_add_good(tables, true)
	var loaded: ProductionLoader.LoadResult = _load(tables)
	assert_true(loaded.result.ok, loaded.result.message)
	assert_eq(loaded.recipes.size(), RECIPE_COUNT, "Nenhuma receita nasce por causa do bem novo.")


func test_a_marked_good_refuses_an_npc_recipe_that_produces_it() -> void:
	var tables: Dictionary[String, Array] = _tables()
	_add_good(tables, true)
	_add_recipe(tables, "mine_ore_test")
	var loaded: ProductionLoader.LoadResult = _load(tables)
	assert_false(loaded.result.ok, "A marca diz que nenhum NPC o produz: a receita que o produz é dado inválido.")
	assert_eq(loaded.result.code, EconomyCodes.DATA_INVALID)
	assert_string_contains(loaded.result.message, SOURCED_GOOD)
	assert_string_contains(loaded.result.message, "player_sourced")
	assert_string_contains(loaded.result.message, "1 receita(s); esperada nenhuma")


func test_without_the_mark_a_good_with_no_recipe_is_still_refused() -> void:
	for sourced: Variant in [false, null]:
		var tables: Dictionary[String, Array] = _tables()
		_add_good(tables, sourced)
		var loaded: ProductionLoader.LoadResult = _load(tables)
		assert_false(loaded.result.ok, "Marca falsa ou ausente e nenhuma receita: a regra de hoje recusa (%s)." % str(sourced))
		assert_eq(loaded.result.code, EconomyCodes.DATA_INVALID)
		assert_string_contains(loaded.result.message, SOURCED_GOOD)
		assert_string_contains(loaded.result.message, "0 receita(s); esperada exatamente 1")


func test_the_unmarked_good_with_one_recipe_still_passes() -> void:
	var tables: Dictionary[String, Array] = _tables()
	_add_good(tables, false)
	_add_recipe(tables, "mine_ore_test")
	var loaded: ProductionLoader.LoadResult = _load(tables)
	assert_true(loaded.result.ok, loaded.result.message)
	assert_eq(loaded.recipes.size(), RECIPE_COUNT + 1, "O bem comum com a sua receita entra como sempre.")


func test_the_mark_is_per_good_and_does_not_loosen_the_others() -> void:
	var tables: Dictionary[String, Array] = _tables()
	_add_good(tables, true)
	tables["goods"].append({"id": "salt_test", "name_key": "good.salt_test.name", "category": "raw_material", "base_value": 5, "weight": 1, "perishability_days": 0})
	var loaded: ProductionLoader.LoadResult = _load(tables)
	assert_false(loaded.result.ok, "O bem comum sem receita continua recusado, mesmo com o bem marcado ao lado.")
	assert_string_contains(loaded.result.message, "'salt_test'")
	assert_false(loaded.result.message.contains("'%s'" % SOURCED_GOOD), "E a mensagem não cita o bem marcado, que está dentro da exceção.")


func test_a_leveled_tool_that_is_also_marked_takes_the_stricter_rule() -> void:
	var without_recipe: Dictionary[String, Array] = _tables()
	_add_good(without_recipe, true, true)
	var passed: ProductionLoader.LoadResult = _load(without_recipe)
	assert_true(passed.result.ok, passed.result.message)
	var with_recipe: Dictionary[String, Array] = _tables()
	_add_good(with_recipe, true, true)
	_add_recipe(with_recipe, "make_pickaxe_test")
	var refused: ProductionLoader.LoadResult = _load(with_recipe)
	assert_false(refused.result.ok, "A ferramenta por nível só vale de zero a uma receita, mas marcada vale NENHUMA.")
	assert_string_contains(refused.result.message, "esperada nenhuma")


func test_the_mark_must_be_a_boolean_in_the_goods_table() -> void:
	var tables: Dictionary[String, Array] = _tables()
	_add_good(tables, "sim")
	var loaded: GoodsLoader.LoadResult = GoodsLoader.from_tables(tables, DATA_DIR)
	assert_false(loaded.result.ok, "A marca é verdadeiro ou falso, nunca texto.")
	assert_eq(loaded.result.code, EconomyCodes.DATA_INVALID)
	assert_string_contains(loaded.result.message, "goods.json")
	assert_string_contains(loaded.result.message, "item '%s'" % SOURCED_GOOD)
	assert_string_contains(loaded.result.message, "campo 'player_sourced'")
	assert_string_contains(loaded.result.message, "verdadeiro/falso")
