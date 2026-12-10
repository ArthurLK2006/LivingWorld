extends GutTest
## LW-148 (parte 1): data/character/items.json e quality_tiers.json, lidos e validados pelo `ItemDefsLoader` (docs/fase-5/dados.md, seção 2). Os arquivos reais trazem as três linhas de item e as três faixas de partida [HIP]; dado inválido falha apontando arquivo, item e campo, com tabelas montadas em memória (nada é gravado em disco).

const DATA_DIR: String = "res://data/character"
const ITEM_COLUMNS: Array[String] = ["name_key", "slot", "combat_def_id", "weight", "base_value", "durability_max", "rarity"]
const TIER_COLUMNS: Array[String] = ["name_key", "min_quality", "value_bp"]


## Um valor DIFERENTE por coluna: se duas colunas se trocarem no carregador, a conferência pega.
func _item(item_id: String = "item_sword") -> Dictionary:
	return {"id": item_id, "name_key": "item.%s.name" % item_id, "slot": "weapon", "combat_def_id": "weapon_%s" % item_id, "weight": 5, "base_value": 61, "durability_max": 101, "rarity": "rare"}


## A coluna `value_bp` (contrato 5, C5-T1) é obrigatória: a faixa avulsa vale 10000 (o Comum, a única que passa sozinha na regra do conjunto); os dados e as quebras do `value_bp` são de `test_sale_data.gd`.
func _tier(tier_id: String, min_quality: int, value_bp: int = 10000) -> Dictionary:
	return {"id": tier_id, "name_key": "quality_tier.%s.name" % tier_id, "min_quality": min_quality, "value_bp": value_bp}


## `value_bp` DIFERENTE por faixa: se duas colunas se trocarem no carregador, a conferência pega.
func _tiers() -> Array[Dictionary]:
	return [_tier("common", 1), _tier("well_made", 50, 20000), _tier("excellent", 80, 25000)]


func _load(items: Array[Dictionary], tiers: Array[Dictionary]) -> ItemDefsLoader.LoadResult:
	var tables: Dictionary[String, Array] = {}
	tables[ItemDefsLoader.ITEMS_TABLE] = items
	tables[ItemDefsLoader.TIERS_TABLE] = tiers
	return ItemDefsLoader.from_tables(tables, DATA_DIR)


func _expect_failure(label: String, loaded: ItemDefsLoader.LoadResult, fragments: Array[String]) -> void:
	assert_false(loaded.result.ok, "%s: deveria falhar." % label)
	assert_eq(loaded.result.code, "CHARACTER_DATA_INVALID", label)
	assert_true(loaded.items.is_empty() and loaded.tiers.is_empty(), "%s: falha não devolve itens nem faixas." % label)
	for fragment: String in fragments:
		assert_string_contains(loaded.result.message, fragment, "%s: a mensagem deveria citar '%s'." % [label, fragment])


func _rows(loaded: ItemDefsLoader.LoadResult) -> Array[Array]:
	var rows: Array[Array] = [[], []]
	for def: ItemDef in loaded.items:
		rows[0].append(def.to_record())
	for tier: ItemDef.QualityTier in loaded.tiers:
		rows[1].append(tier.to_record())
	return rows


func test_the_real_files_load_the_three_starting_items_and_tiers() -> void:
	var loaded: ItemDefsLoader.LoadResult = ItemDefsLoader.load_dir()
	assert_true(loaded.result.ok, loaded.result.message)
	var items: Array = []
	for def: ItemDef in loaded.items:
		assert_eq(def.name_key, "item.%s.name" % def.id)
		items.append([def.id, def.slot, def.combat_def_id, def.weight, def.base_value, def.durability_max, def.rarity])
	var expected_items: Array = [["item_sword", "weapon", "weapon_sword", 4, 100, 100, "common"], ["item_armor_light", "armor", "armor_light", 6, 70, 80, "common"], ["item_armor_heavy", "armor", "armor_heavy", 12, 140, 120, "common"]]
	assert_eq(items, expected_items, "As três linhas de partida de dados.md, na ordem do arquivo.")
	var tiers: Array = []
	for tier: ItemDef.QualityTier in loaded.tiers:
		assert_eq(tier.name_key, "quality_tier.%s.name" % tier.id)
		tiers.append([tier.id, tier.min_quality])
	assert_eq(tiers, [["common", 1], ["well_made", 50], ["excellent", 80]] as Array, "As três faixas [HIP]: Comum 1, Bem-feito 50 e Excelente 80.")


func test_each_column_goes_to_its_own_field_and_a_new_item_needs_only_data() -> void:
	var loaded: ItemDefsLoader.LoadResult = _load([_item("item_sword"), _item("item_axe")], _tiers())
	assert_true(loaded.result.ok, loaded.result.message)
	assert_eq(loaded.items.size(), 2, "Um item novo (o machado do contrato 2) entra só por dado.")
	assert_eq(loaded.items[0].to_record(), _item("item_sword"), "Cada coluna vai para o seu campo (inclusive a raridade `rare`).")
	assert_eq(loaded.items[1].combat_def_id, "weapon_item_axe", "`combat_def_id` é só texto: a referência não é conferida (weapons.json nasce no contrato 2).")
	var expected_tiers: Array[Dictionary] = _tiers()
	assert_eq(loaded.tiers.size(), 3)
	for index: int in loaded.tiers.size():
		assert_eq(loaded.tiers[index].to_record(), expected_tiers[index], "Cada coluna da faixa vai para o seu campo.")


func test_the_rows_written_and_read_again_give_the_same_objects_every_time() -> void:
	var first: Array[Array] = _rows(ItemDefsLoader.load_dir())
	var parsed_items: Variant = JSON.parse_string(JSON.stringify(first[0]))  # Variant: fronteira com o JSON, tipada logo abaixo.
	var parsed_tiers: Variant = JSON.parse_string(JSON.stringify(first[1]))
	var item_rows: Array[Dictionary] = []
	item_rows.assign(parsed_items)
	var tier_rows: Array[Dictionary] = []
	tier_rows.assign(parsed_tiers)
	var again: ItemDefsLoader.LoadResult = _load(item_rows, tier_rows)
	assert_true(again.result.ok, again.result.message)
	assert_eq(_rows(again), first, "Linhas reescritas e relidas dão os mesmos objetos.")
	assert_eq(_rows(ItemDefsLoader.load_dir()), first, "Ler duas vezes dá o mesmo resultado.")


func test_both_ends_of_every_range_are_accepted() -> void:
	var lowest: Dictionary = {"id": "item_low", "name_key": "k", "slot": "armor", "combat_def_id": "c", "weight": 0, "base_value": 1, "durability_max": 1, "rarity": "common"}
	var highest: Dictionary = {"id": "item_high", "name_key": "k", "slot": "weapon", "combat_def_id": "c", "weight": 1000000, "base_value": 1000000, "durability_max": 1000000, "rarity": "rare"}
	var tiers: Array[Dictionary] = [_tier("a", 1), _tier("b", 2), _tier("c", 99), _tier("d", 100)]
	var loaded: ItemDefsLoader.LoadResult = _load([lowest, highest], tiers)
	assert_true(loaded.result.ok, loaded.result.message)
	assert_eq(loaded.items[0].to_record(), lowest, "Os mínimos valem (peso 0 é permitido).")
	assert_eq(loaded.items[1].to_record(), highest, "Os máximos valem.")
	assert_eq(loaded.tiers.size(), 4, "Faixas de 1 em 1 ponto e até o 100, inclusive, valem.")
	assert_true(_load([lowest], [_tier("only", 1)]).result.ok, "Uma faixa só (1 a 100) cobre tudo.")


func test_a_missing_column_is_refused_for_each_column() -> void:
	for column: String in ITEM_COLUMNS:
		var row: Dictionary = _item()
		row.erase(column)
		_expect_failure("coluna ausente do item: %s" % column, _load([row], _tiers()), ["items.json", "item 'item_sword'", "campo '%s'" % column, "obrigatório ausente"])
	for column: String in TIER_COLUMNS:
		var tier: Dictionary = _tier("well_made", 50)
		tier.erase(column)
		_expect_failure("coluna ausente da faixa: %s" % column, _load([_item()], [_tier("common", 1), tier]), ["quality_tiers.json", "item 'well_made'", "campo '%s'" % column, "obrigatório ausente"])


func test_invalid_item_rows_are_refused_pointing_at_file_item_and_field() -> void:
	var cases: Array[Dictionary] = [
		{"label": "tipo errado: texto no peso", "set": {"weight": "4"}, "expect": ["campo 'weight'", "tipo inválido"]},
		{"label": "tipo errado: decimal no valor", "set": {"base_value": 60.5}, "expect": ["campo 'base_value'", "tipo inválido"]},
		{"label": "tipo errado: booleano na durabilidade", "set": {"durability_max": true}, "expect": ["campo 'durability_max'", "tipo inválido"]},
		{"label": "nome não é texto", "set": {"name_key": 5}, "expect": ["campo 'name_key'", "tipo inválido"]},
		{"label": "slot não é texto", "set": {"slot": 1}, "expect": ["campo 'slot'", "tipo inválido"]},
		{"label": "raridade não é texto", "set": {"rarity": false}, "expect": ["campo 'rarity'", "tipo inválido"]},
		{"label": "combate não é texto", "set": {"combat_def_id": 7}, "expect": ["campo 'combat_def_id'", "tipo inválido"]},
		{"label": "slot desconhecido", "set": {"slot": "shield"}, "expect": ["campo 'slot'", "valor 'shield' inválido", "weapon, armor"]},
		{"label": "slot vazio", "set": {"slot": ""}, "expect": ["campo 'slot'", "valor '' inválido"]},
		{"label": "slot com outra caixa", "set": {"slot": "Weapon"}, "expect": ["campo 'slot'", "valor 'Weapon' inválido"]},
		{"label": "raridade desconhecida", "set": {"rarity": "epic"}, "expect": ["campo 'rarity'", "valor 'epic' inválido", "common, rare"]},
		{"label": "raridade vazia", "set": {"rarity": ""}, "expect": ["campo 'rarity'", "valor '' inválido"]},
		{"label": "peso negativo", "set": {"weight": -1}, "expect": ["campo 'weight'", "abaixo do mínimo"]},
		{"label": "peso acima de 1000000", "set": {"weight": 1000001}, "expect": ["campo 'weight'", "acima do máximo"]},
		{"label": "valor zero", "set": {"base_value": 0}, "expect": ["campo 'base_value'", "abaixo do mínimo"]},
		{"label": "valor acima de 1000000", "set": {"base_value": 1000001}, "expect": ["campo 'base_value'", "acima do máximo"]},
		{"label": "durabilidade zero", "set": {"durability_max": 0}, "expect": ["campo 'durability_max'", "abaixo do mínimo"]},
		{"label": "durabilidade negativa", "set": {"durability_max": -5}, "expect": ["campo 'durability_max'", "abaixo do mínimo"]},
		{"label": "durabilidade acima de 1000000", "set": {"durability_max": 1000001}, "expect": ["campo 'durability_max'", "acima do máximo"]},
		{"label": "chave de texto vazia", "set": {"name_key": "  "}, "expect": ["campo 'name_key'", "chave de texto vazia"]},
		{"label": "combate vazio", "set": {"combat_def_id": ""}, "expect": ["campo 'combat_def_id'", "id de combate vazio"]},
		{"label": "combate só com espaços", "set": {"combat_def_id": "   "}, "expect": ["campo 'combat_def_id'", "id de combate vazio"]},
		{"label": "id sem o prefixo item_", "set": {"id": "sword"}, "expect": ["campo 'id'", "item_<nome>"]},
		{"label": "id só com o prefixo", "set": {"id": "item_"}, "expect": ["campo 'id'", "item_<nome>"]},
		{"label": "id com o prefixo só no meio", "set": {"id": "my_item_sword"}, "expect": ["campo 'id'", "item_<nome>"]},
		{"label": "id fora de snake_case", "set": {"id": "Item_sword"}, "expect": ["campo 'id'", "id inválido"]},
		{"label": "campo desconhecido", "set": {"extra_column": 1}, "expect": ["campo 'extra_column'", "campo desconhecido"]},
		{"label": "a coluna `bound` saiu (D2, 28/11/2026)", "set": {"bound": false}, "expect": ["campo 'bound'", "campo desconhecido"]},
	]
	for test_case: Dictionary in cases:
		var row: Dictionary = _item()
		row.merge(test_case["set"], true)
		var fragments: Array[String] = ["items.json", "item '%s'" % row["id"]]
		var specific: Array[String] = []
		specific.assign(test_case["expect"])
		fragments.append_array(specific)
		_expect_failure(test_case["label"], _load([row], _tiers()), fragments)
	_expect_failure("id repetido", _load([_item("item_sword"), _item("item_sword")], _tiers()), ["items.json", "item 'item_sword'", "campo 'id'", "id duplicado"])
	_expect_failure("tabela de itens vazia", _load([], _tiers()), ["items.json", "esperado ao menos um item"])


func test_invalid_tiers_are_refused_pointing_at_file_item_and_field() -> void:
	var cases: Array[Dictionary] = [
		{"label": "tipo errado: decimal", "tiers": [_tier("common", 1), {"id": "well_made", "name_key": "k", "min_quality": 50.5, "value_bp": 10000}], "item": "well_made", "expect": ["campo 'min_quality'", "tipo inválido"]},
		{"label": "tipo errado: texto", "tiers": [{"id": "common", "name_key": "k", "min_quality": "1", "value_bp": 10000}], "item": "common", "expect": ["campo 'min_quality'", "tipo inválido"]},
		{"label": "nome não é texto", "tiers": [{"id": "common", "name_key": 1, "min_quality": 1, "value_bp": 10000}], "item": "common", "expect": ["campo 'name_key'", "tipo inválido"]},
		{"label": "chave de texto vazia", "tiers": [{"id": "common", "name_key": " ", "min_quality": 1, "value_bp": 10000}], "item": "common", "expect": ["campo 'name_key'", "chave de texto vazia"]},
		{"label": "BURACO: a primeira faixa começa em 2 e a qualidade 1 fica sem faixa", "tiers": [_tier("common", 2), _tier("well_made", 50)], "item": "common", "expect": ["campo 'min_quality'", "primeira faixa deve começar em 1", "buraco", "encontrado 2"]},
		{"label": "primeira faixa em 0", "tiers": [_tier("common", 0), _tier("well_made", 50)], "item": "common", "expect": ["campo 'min_quality'", "abaixo do mínimo"]},
		{"label": "faixa acima de 100", "tiers": [_tier("common", 1), _tier("excellent", 101)], "item": "excellent", "expect": ["campo 'min_quality'", "acima do máximo"]},
		{"label": "SOBREPOSIÇÃO: duas faixas começam no mesmo ponto", "tiers": [_tier("common", 1), _tier("well_made", 50), _tier("excellent", 50)], "item": "excellent", "expect": ["campo 'min_quality'", "sem sobreposição", "min_quality 50 não passa do da faixa anterior (50)"]},
		{"label": "SOBREPOSIÇÃO: a segunda repete o 1 da primeira", "tiers": [_tier("common", 1), _tier("well_made", 1)], "item": "well_made", "expect": ["campo 'min_quality'", "sem sobreposição", "(1)"]},
		{"label": "FORA DE ORDEM: a terceira vem abaixo da segunda", "tiers": [_tier("common", 1), _tier("excellent", 80), _tier("well_made", 50)], "item": "well_made", "expect": ["campo 'min_quality'", "sem sobreposição", "min_quality 50 não passa do da faixa anterior (80)"]},
		{"label": "campo desconhecido (`value_pct` não existe: a coluna do multiplicador é `value_bp`)", "tiers": [{"id": "common", "name_key": "k", "min_quality": 1, "value_bp": 10000, "value_pct": 100}], "item": "common", "expect": ["campo 'value_pct'", "campo desconhecido"]},
	]
	for test_case: Dictionary in cases:
		var tiers: Array[Dictionary] = []
		tiers.assign(test_case["tiers"])
		var fragments: Array[String] = ["quality_tiers.json", "item '%s'" % test_case["item"]]
		var specific: Array[String] = []
		specific.assign(test_case["expect"])
		fragments.append_array(specific)
		_expect_failure(test_case["label"], _load([_item()], tiers), fragments)
	_expect_failure("id de faixa repetido", _load([_item()], [_tier("common", 1), _tier("common", 50)]), ["quality_tiers.json", "item 'common'", "campo 'id'", "id duplicado"])
	_expect_failure("nenhuma faixa", _load([_item()], []), ["quality_tiers.json", "esperada ao menos uma faixa"])


func test_missing_files_fail_naming_the_file() -> void:
	_expect_failure("pasta sem os arquivos", ItemDefsLoader.load_dir("res://data/character_missing"), ["items.json", "quality_tiers.json", "arquivo não encontrado"])
	var only_items: Dictionary[String, Array] = {}
	only_items[ItemDefsLoader.ITEMS_TABLE] = [_item()]
	_expect_failure("sem as faixas", ItemDefsLoader.from_tables(only_items, DATA_DIR), ["quality_tiers.json", "arquivo não encontrado"])
	var only_tiers: Dictionary[String, Array] = {}
	only_tiers[ItemDefsLoader.TIERS_TABLE] = _tiers()
	_expect_failure("sem os itens", ItemDefsLoader.from_tables(only_tiers, DATA_DIR), ["items.json", "arquivo não encontrado"])
