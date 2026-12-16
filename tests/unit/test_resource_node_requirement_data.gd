extends GutTest
## E4-1 (contrato 18.14, R5 e R6): o requisito de ferramenta do nó de recurso por TIPO e NÍVEL MÍNIMO (colunas OPCIONAIS `tool_kind` e `min_tool_level`; `tool_good_id` passa a opcional) e o `ResourceNodeLoader`. Aqui: o arquivo REAL e a forma antiga seguem iguais (campos novos nos padrões),
## a forma nova carrega cada coluna no seu campo e o dado inválido (os dois requisitos, nenhum, o par incompleto, o tipo que nenhum bem tem, o nível acima do maior do tipo) falha apontando arquivo, item e campo. Tabelas em memória (`from_tables`), sem escrever em disco; os bens com tipo e nível
## são montados aqui à mão, e o dado real não tem nenhum.

const DATA_DIR: String = "res://data/economy"
const NODES_FILE: String = "resource_nodes.json"
## Um nó como o arquivo o entrega: números decimais do JSON, que o validador converte em inteiros.
const JSON_NODE: String = '[{"id": "node_json", "good_id": "ore", "poi_id": "poi_json", "max_stock": 30, "regrow_units": 1, "regrow_minutes": 60, "yield_units": 2, "duration_minutes": 7, "difficulty": 10, "tool_kind": "pickaxe", "min_tool_level": 2}]'


func _real_goods() -> Array[GoodDef]:
	var loaded: GoodsLoader.LoadResult = GoodsLoader.load_dir(DATA_DIR)
	assert_true(loaded.result.ok, loaded.result.message)
	return loaded.goods


func _leveled_tool(good_id: String, kind: String, level: int) -> GoodDef:
	var good: GoodDef = GoodDef.new(good_id, "good.%s.name" % good_id, GoodDef.CATEGORY_TOOL, 30, 2, 0)
	good.tool_kind = kind
	good.tool_level = level
	return good


## Os bens reais mais cinco ferramentas com tipo e nível, FORA da ordem de nível (o maior da picareta, 4, o da de aço dos dados reais, não é o primeiro nem o último): picareta 2, 3 e 1; enxada 2 (um tipo que os bens reais não têm: os reais já têm os machados 1 a 4, S6b); pá 9 (o teto do esquema).
func _goods() -> Array[GoodDef]:
	var goods: Array[GoodDef] = _real_goods()
	goods.append(_leveled_tool("pickaxe_lv2", "pickaxe", 2))
	goods.append(_leveled_tool("pickaxe_lv3", "pickaxe", 3))
	goods.append(_leveled_tool("pickaxe_lv1", "pickaxe", 1))
	goods.append(_leveled_tool("hoe_lv2", "hoe", 2))
	goods.append(_leveled_tool("shovel_lv9", "shovel", 9))
	return goods


## Nó na forma ANTIGA (um bem exato). Um valor DIFERENTE por coluna numérica: se duas colunas se trocarem no carregador, a conferência pega.
func _old_record() -> Dictionary:
	return {"id": "node_test", "good_id": "wood", "poi_id": "poi_test", "max_stock": 41, "regrow_units": 3, "regrow_minutes": 61, "yield_units": 4, "duration_minutes": 11, "difficulty": 6, "tool_good_id": "tool"}


## Nó na forma NOVA: o par tipo + nível mínimo, sem `tool_good_id`.
func _kind_record() -> Dictionary:
	var record: Dictionary = _old_record()
	record.erase("tool_good_id")
	record.merge({"tool_kind": "pickaxe", "min_tool_level": 2}, true)
	return record


func _load_with(records: Array[Dictionary], goods: Array[GoodDef]) -> ResourceNodeLoader.LoadResult:
	var tables: Dictionary[String, Array] = {}
	tables[ResourceNodeLoader.NODES_TABLE] = records
	return ResourceNodeLoader.from_tables(tables, DATA_DIR, goods)


func _load(records: Array[Dictionary]) -> ResourceNodeLoader.LoadResult:
	return _load_with(records, _goods())


func _expect_failure_with(label: String, records: Array[Dictionary], goods: Array[GoodDef], fragments: Array[String]) -> void:
	var loaded: ResourceNodeLoader.LoadResult = _load_with(records, goods)
	assert_false(loaded.result.ok, "%s: deveria falhar." % label)
	assert_eq(loaded.result.code, EconomyCodes.DATA_INVALID, label)
	assert_true(loaded.nodes.is_empty(), "%s: falha não devolve nó." % label)
	for fragment: String in fragments:
		assert_string_contains(loaded.result.message, fragment, "%s: a mensagem deveria citar '%s'." % [label, fragment])


func _expect_failure(label: String, records: Array[Dictionary], fragments: Array[String]) -> void:
	_expect_failure_with(label, records, _goods(), fragments)


## Os dez campos do nó que já existiam, na ordem do arquivo.
func _values_of(node: ResourceNodeDef) -> Array:
	return [node.id, node.good_id, node.poi_id, node.max_stock, node.regrow_units, node.regrow_minutes, node.yield_units, node.duration_minutes, node.difficulty, node.tool_good_id]


## Os três campos do requisito de ferramenta (R5).
func _requirement_of(node: ResourceNodeDef) -> Array:
	return [node.tool_good_id, node.tool_kind, node.min_tool_level]


func test_the_real_file_loads_the_wood_in_the_old_form_and_the_ore_in_kind_and_level_and_the_old_form_still_loads() -> void:
	var loaded: ResourceNodeLoader.LoadResult = ResourceNodeLoader.load_dir(DATA_DIR, _real_goods())
	assert_true(loaded.result.ok, loaded.result.message)
	assert_eq(loaded.nodes.size(), 3, "Os dois nós de partida e o do minério de ferro (S5b).")
	assert_eq([loaded.nodes[0].id, loaded.nodes[1].id, loaded.nodes[2].id], ["node_wood_a", "node_ore_b", "node_iron_c"])
	var real_requirements: Dictionary = {"node_wood_a": ["", "axe", 1], "node_ore_b": ["", "pickaxe", 1], "node_iron_c": ["", "pickaxe", 2]}
	for node: ResourceNodeDef in loaded.nodes:
		assert_eq(_requirement_of(node), real_requirements[node.id], "%s: o requisito é o do dado (a madeira em tipo e nível, machado 1 (S6b), o minério em picareta 1, o minério de ferro em picareta 2)." % node.id)
	var old_form: ResourceNodeLoader.LoadResult = _load([_old_record()])
	assert_true(old_form.result.ok, old_form.result.message)
	assert_eq(_values_of(old_form.nodes[0]), _old_record().values(), "A forma antiga em memória: as dez colunas de sempre.")
	assert_eq(_requirement_of(old_form.nodes[0]), ["tool", "", 0])
	var exact: Dictionary = _old_record()
	exact["tool_good_id"] = "pickaxe_lv2"
	var exact_loaded: ResourceNodeLoader.LoadResult = _load([exact])
	assert_true(exact_loaded.result.ok, "A forma antiga aceita qualquer bem da categoria `tool`, inclusive um com tipo. %s" % exact_loaded.result.message)
	assert_eq(_requirement_of(exact_loaded.nodes[0]), ["pickaxe_lv2", "", 0])


func test_a_def_built_with_the_ten_old_arguments_still_works_and_the_two_new_ones_are_optional() -> void:
	var legacy: ResourceNodeDef = ResourceNodeDef.new("node_old", "wood", "poi_old", 10, 1, 60, 1, 10, 5, "tool")
	assert_eq(_values_of(legacy), ["node_old", "wood", "poi_old", 10, 1, 60, 1, 10, 5, "tool"])
	assert_eq([legacy.tool_kind, legacy.min_tool_level], ["", 0], "Sem os dois argumentos novos: nenhum requisito por tipo.")
	var typed: ResourceNodeDef = ResourceNodeDef.new("node_new", "ore", "poi_new", 10, 1, 60, 1, 10, 5, "", "pickaxe", 2)
	assert_eq(_requirement_of(typed), ["", "pickaxe", 2], "Os dois argumentos novos vão para os seus campos.")


func test_the_kind_and_level_form_is_valid_and_fills_every_field_from_its_own_column() -> void:
	var loaded: ResourceNodeLoader.LoadResult = _load([_kind_record()])
	assert_true(loaded.result.ok, loaded.result.message)
	assert_eq(_values_of(loaded.nodes[0]), ["node_test", "wood", "poi_test", 41, 3, 61, 4, 11, 6, ""], "As dez colunas de sempre, com o bem exato vazio.")
	assert_eq(_requirement_of(loaded.nodes[0]), ["", "pickaxe", 2], "O tipo e o nível mínimo vão para os seus campos.")


func test_the_lowest_level_the_highest_of_each_kind_and_the_schema_ceiling_are_accepted() -> void:
	var accepted: Array[Array] = [["pickaxe", 1], ["pickaxe", 3], ["pickaxe", 4], ["axe", 2], ["axe", 4], ["hoe", 2], ["shovel", 9]]
	for pair: Array in accepted:
		var row: Dictionary = _kind_record()
		row.merge({"tool_kind": pair[0], "min_tool_level": pair[1]}, true)
		var loaded: ResourceNodeLoader.LoadResult = _load([row])
		assert_true(loaded.result.ok, "%s no nível %d: %s" % [str(pair[0]), int(pair[1]), loaded.result.message])
		assert_eq(_requirement_of(loaded.nodes[0]), ["", pair[0], pair[1]])


func test_invalid_requirements_are_refused_pointing_at_file_item_and_field() -> void:
	var item: String = "item 'node_test'"
	var cases: Array[Dictionary] = [
		{"label": "R5: os dois requisitos", "set": {"tool_good_id": "tool"}, "expect": [item, "campo 'tool_good_id'", "OU o par", "nunca os dois"]},
		{"label": "R5: bem exato com tipo e nível", "base": "old", "set": {"tool_kind": "pickaxe", "min_tool_level": 1}, "expect": [item, "campo 'tool_good_id'", "nunca os dois"]},
		{"label": "R5: nenhum requisito", "base": "old", "erase": "tool_good_id", "expect": [item, "campo 'tool_good_id'", "não pede ferramenta"]},
		{"label": "R5: tipo sem nível", "erase": "min_tool_level", "expect": [item, "campo 'min_tool_level'", "vêm juntos ou nenhum"]},
		{"label": "R5: nível sem tipo", "erase": "tool_kind", "expect": [item, "campo 'tool_kind'", "vêm juntos ou nenhum"]},
		{"label": "R5: bem exato com só o tipo", "base": "old", "set": {"tool_kind": "pickaxe"}, "expect": [item, "campo 'min_tool_level'", "vêm juntos ou nenhum", "campo 'tool_good_id'", "nunca os dois"]},
		{"label": "R5: nível mínimo zero", "set": {"min_tool_level": 0}, "expect": [item, "campo 'min_tool_level'", "abaixo do mínimo"]},
		{"label": "R5: nível mínimo 10", "set": {"min_tool_level": 10}, "expect": [item, "campo 'min_tool_level'", "acima do máximo"]},
		{"label": "R5: nível mínimo com fração", "set": {"min_tool_level": 1.5}, "expect": [item, "campo 'min_tool_level'", "tipo inválido"]},
		{"label": "R5: nível mínimo em texto", "set": {"min_tool_level": "2"}, "expect": [item, "campo 'min_tool_level'", "tipo inválido"]},
		{"label": "R5: tipo de tipo errado", "set": {"tool_kind": 7}, "expect": [item, "campo 'tool_kind'", "tipo inválido"]},
		{"label": "R6: tipo que nenhum bem tem", "set": {"tool_kind": "ghost_kind"}, "expect": [item, "campo 'tool_kind'", "'ghost_kind'", "nenhum bem"]},
		{"label": "R6: tipo vazio", "set": {"tool_kind": ""}, "expect": [item, "campo 'tool_kind'", "nenhum bem"]},
		{"label": "R6: nível acima do maior do tipo", "set": {"min_tool_level": 5}, "expect": [item, "campo 'min_tool_level'", "nível mínimo 5", "'pickaxe' (4)"]},
		{"label": "R6: o maior nível é o de cada tipo, não o de outro", "set": {"tool_kind": "hoe", "min_tool_level": 3}, "expect": [item, "campo 'min_tool_level'", "nível mínimo 3", "'hoe' (2)"]},
	]
	for test_case: Dictionary in cases:
		var row: Dictionary = _old_record() if test_case.get("base", "kind") == "old" else _kind_record()
		if test_case.has("erase"):
			row.erase(test_case["erase"])
		else:
			row.merge(test_case["set"], true)
		var fragments: Array[String] = [NODES_FILE]
		fragments.append_array(test_case["expect"])
		_expect_failure(test_case["label"], [row], fragments)


func test_r6_the_generic_tool_good_has_no_kind_so_a_node_that_asks_for_kind_and_level_is_impossible() -> void:
	var shovel: Dictionary = _kind_record()
	shovel["tool_kind"] = "shovel"
	_expect_failure_with("R6: só os bens reais, que não têm pá (os machados são reais desde a S6b)", [shovel], _real_goods(), [NODES_FILE, "item 'node_test'", "campo 'tool_kind'", "'shovel'", "nenhum bem"])
	var too_high: Dictionary = _kind_record()
	too_high["tool_kind"] = "pickaxe"
	too_high["min_tool_level"] = 5
	_expect_failure_with("R6: só os bens reais, nível acima da picareta de aço", [too_high], _real_goods(), [NODES_FILE, "item 'node_test'", "campo 'min_tool_level'", "passa do maior nível"])
	var no_goods: Array[GoodDef] = []
	_expect_failure_with("R6: lista de bens vazia", [_kind_record()], no_goods, [NODES_FILE, "campo 'tool_kind'", "nenhum bem"])


func test_the_json_numbers_arrive_as_integers_and_the_level_rule_still_sees_them() -> void:
	var valid: ResourceNodeLoader.LoadResult = _load_json(JSON_NODE)
	assert_true(valid.result.ok, valid.result.message)
	assert_eq([typeof(valid.nodes[0].min_tool_level), valid.nodes[0].min_tool_level, valid.nodes[0].tool_kind], [TYPE_INT, 2, "pickaxe"], "O número do JSON (decimal) vira inteiro no nó.")
	var too_high: ResourceNodeLoader.LoadResult = _load_json(JSON_NODE.replace('"min_tool_level": 2', '"min_tool_level": 5'))
	assert_false(too_high.result.ok, "O nível 5 passa do maior da picareta (4), também com o número vindo do JSON.")
	assert_string_contains(too_high.result.message, "item 'node_json'")
	assert_string_contains(too_high.result.message, "campo 'min_tool_level'")


func _load_json(text: String) -> ResourceNodeLoader.LoadResult:
	var parsed: Variant = JSON.parse_string(text)
	assert_eq(typeof(parsed), TYPE_ARRAY, "O texto de teste é uma lista JSON.")
	var rows: Array = parsed if typeof(parsed) == TYPE_ARRAY else []
	var tables: Dictionary[String, Array] = {}
	tables[ResourceNodeLoader.NODES_TABLE] = rows
	return ResourceNodeLoader.from_tables(tables, DATA_DIR, _goods())
