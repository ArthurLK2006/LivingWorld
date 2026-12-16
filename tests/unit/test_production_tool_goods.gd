extends GutTest
## E4-1 / S1c (contrato 18.14, R21): a FERRAMENTA POR NÍVEL (o bem com `tool_kind`) fica fora da regra "todo bem é produzido por exatamente uma receita de NPC": o jogador a compra ou a fabrica na oficina dele, e nenhum NPC precisa produzi-la. Ela pode ter ZERO receita de produção; o limite de UMA continua valendo, e o bem sem `tool_kind` continua exigindo exatamente uma. Os dados reais de hoje não têm bem com `tool_kind`: o teste monta a tabela de bens em memória, como `test_production_data` (o carregador de produção só lê o `id`, o `base_value` e o `tool_kind` do bem; as colunas da ferramenta são conferidas pelo `GoodsLoader`, nos testes dele).

const DATA_DIR: String = "res://data/economy"
const TOOL_GOOD: String = "pickaxe_test"
const RECIPE_COUNT: int = 10


func _tables() -> Dictionary[String, Array]:
	var bundle: DataBundle = DataLoader.load_all(DATA_DIR, ProductionLoader.build_schemas())
	assert_true(bundle.is_valid(), bundle.describe_issues())
	var copy: Dictionary[String, Array] = {}
	for table_id: String in bundle.tables:
		copy[table_id] = bundle.tables[table_id].duplicate(true)
	return copy


## Acrescenta o bem de teste (com `tool_kind` ou sem) à tabela de bens.
func _add_good(tables: Dictionary[String, Array], leveled: bool) -> void:
	var good: Dictionary = {"id": TOOL_GOOD, "name_key": "good.%s.name" % TOOL_GOOD, "category": "tool", "base_value": 20, "weight": 2, "perishability_days": 0}
	if leveled:
		good["tool_kind"] = "pickaxe"
		good["tool_level"] = 1
	tables["goods"].append(good)


## Acrescenta uma receita de NPC (sem insumo, como as de extração) que produz o bem de teste.
func _add_recipe(tables: Dictionary[String, Array], recipe_id: String) -> void:
	tables["recipes"].append({"id": recipe_id, "name_key": "recipe.%s.name" % recipe_id, "occupation_id": "artisan", "workers_per_batch": 2, "max_batches_per_hour": 1, "wage_per_hour": 1})
	tables["recipe_outputs"].append({"id": "%s_out_%s" % [recipe_id, TOOL_GOOD], "recipe_id": recipe_id, "good_id": TOOL_GOOD, "quantity": 1})


func _load(tables: Dictionary[String, Array]) -> ProductionLoader.LoadResult:
	return ProductionLoader.from_tables(tables, DATA_DIR)


func test_the_real_data_still_loads_with_every_good_produced_by_one_recipe() -> void:
	var loaded: ProductionLoader.LoadResult = _load(_tables())
	assert_true(loaded.result.ok, loaded.result.message)
	assert_eq(loaded.recipes.size(), RECIPE_COUNT, "As receitas de hoje.")


func test_a_leveled_tool_good_needs_no_npc_recipe() -> void:
	var tables: Dictionary[String, Array] = _tables()
	_add_good(tables, true)
	var loaded: ProductionLoader.LoadResult = _load(tables)
	assert_true(loaded.result.ok, loaded.result.message)
	assert_eq(loaded.recipes.size(), RECIPE_COUNT, "Nenhuma receita nasce por causa do bem novo.")


func test_a_good_without_tool_kind_still_needs_exactly_one_recipe() -> void:
	var tables: Dictionary[String, Array] = _tables()
	_add_good(tables, false)
	var loaded: ProductionLoader.LoadResult = _load(tables)
	assert_false(loaded.result.ok, "Sem `tool_kind` e sem receita: a regra de hoje recusa.")
	assert_eq(loaded.result.code, EconomyCodes.DATA_INVALID)
	assert_string_contains(loaded.result.message, TOOL_GOOD)
	assert_string_contains(loaded.result.message, "0 receita(s); esperada exatamente 1")


func test_a_leveled_tool_good_may_have_one_npc_recipe() -> void:
	var tables: Dictionary[String, Array] = _tables()
	_add_good(tables, true)
	_add_recipe(tables, "make_pickaxe_test")
	var loaded: ProductionLoader.LoadResult = _load(tables)
	assert_true(loaded.result.ok, loaded.result.message)
	assert_eq(loaded.recipes.size(), RECIPE_COUNT + 1, "A receita opcional entra como qualquer outra.")


func test_a_leveled_tool_good_never_has_two_npc_recipes() -> void:
	var tables: Dictionary[String, Array] = _tables()
	_add_good(tables, true)
	_add_recipe(tables, "make_pickaxe_test")
	_add_recipe(tables, "forge_pickaxe_test")
	var loaded: ProductionLoader.LoadResult = _load(tables)
	assert_false(loaded.result.ok, "Duas receitas para o mesmo bem continuam recusadas.")
	assert_eq(loaded.result.code, EconomyCodes.DATA_INVALID)
	assert_string_contains(loaded.result.message, TOOL_GOOD)
	assert_string_contains(loaded.result.message, "2 receita(s); esperada no máximo 1")


func test_the_exception_is_per_good_and_does_not_loosen_the_others() -> void:
	var tables: Dictionary[String, Array] = _tables()
	_add_good(tables, true)
	tables["goods"].append({"id": "salt_test", "name_key": "good.salt_test.name", "category": "raw_material", "base_value": 5, "weight": 1, "perishability_days": 0})
	var loaded: ProductionLoader.LoadResult = _load(tables)
	assert_false(loaded.result.ok, "O bem comum sem receita continua recusado, mesmo com o bem por nível ao lado.")
	assert_string_contains(loaded.result.message, "'salt_test'")
	assert_false(loaded.result.message.contains("'%s'" % TOOL_GOOD), "E a mensagem não cita o bem por nível, que está dentro da exceção.")
