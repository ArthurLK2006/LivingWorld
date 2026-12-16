extends GutTest
## E4-1 (contrato 18.14, R1 a R4): o bem-ferramenta por tipo e nível em `goods.json` (colunas OPCIONAIS `tool_kind`, `tool_level`, `work_time_bp` e `yield_bonus`) e o `GoodsLoader`. Aqui: o arquivo REAL segue igual (os 10 bens e os 8 tipos de dono, colunas novas nos padrões, nenhum bem com tipo e nível),
## a ferramenta nova só por dado (cada coluna no seu campo, padrões das colunas ausentes, os dois extremos de cada faixa) e o dado inválido, que falha apontando arquivo, item e campo. Tabelas em memória (`from_tables`), sem escrever em disco; valores esperados escritos à mão.

const DATA_DIR: String = "res://data/economy"
const GOODS_FILE: String = "goods.json"
const GOOD_IDS: Array[String] = ["grain", "flour", "bread", "wood", "plank", "ore", "metal", "tool", "wool", "fabric"]
## S3a (ligação pedra e bronze): o arquivo real ganhou as duas picaretas do piloto (depois do `tool`) e, no S5b, a picareta, o minério e a barra de ferro (depois da picareta de bronze) e, no S6, a picareta e a barra de aço (depois da barra de ferro) e, no S6b, os quatro machados (depois da barra de aço); `GOOD_IDS` segue sendo os 10 de antes, base dos casos em memória.
const REAL_GOOD_IDS: Array[String] = ["grain", "flour", "bread", "wood", "plank", "ore", "metal", "tool", "pickaxe_stone", "pickaxe_bronze", "pickaxe_iron", "iron_ore", "iron_bar", "pickaxe_steel", "steel_bar", "axe_stone", "axe_bronze", "axe_iron", "axe_steel", "wool", "fabric"]
## As colunas novas das quatro picaretas e dos quatro machados reais (S6b): [tool_kind, tool_level, work_time_bp, yield_bonus].
const LEVELED_REAL: Dictionary = {"pickaxe_stone": ["pickaxe", 1, 10000, 0], "pickaxe_bronze": ["pickaxe", 2, 8000, 0], "pickaxe_iron": ["pickaxe", 3, 8000, 1], "pickaxe_steel": ["pickaxe", 4, 6500, 1], "axe_stone": ["axe", 1, 10000, 0], "axe_bronze": ["axe", 2, 8000, 0], "axe_iron": ["axe", 3, 8000, 1], "axe_steel": ["axe", 4, 6500, 1]}
const BASE_TOOL: String = "pickaxe_lv1"
## Uma ferramenta como o arquivo a entrega: números decimais do JSON, que o validador converte em inteiros.
const JSON_TOOL: String = '[{"id": "json_a", "name_key": "good.json_a.name", "category": "tool", "base_value": 12, "weight": 2, "perishability_days": 0, "tool_kind": "pickaxe", "tool_level": 3, "work_time_bp": 6500, "yield_bonus": 1}]'


func _tables() -> Dictionary[String, Array]:
	var bundle: DataBundle = DataLoader.load_all(DATA_DIR, GoodsLoader.build_schemas())
	assert_true(bundle.is_valid(), bundle.describe_issues())
	var copy: Dictionary[String, Array] = {}
	for table_id: String in bundle.tables:
		copy[table_id] = bundle.tables[table_id].duplicate(true)
	## Os casos em memória montam as SUAS ferramentas por tipo e nível, e o par (tipo, nível) é de um bem só (R4): a base é a dos 10 bens de antes (`GOOD_IDS`), sem as picaretas reais (que têm o teste delas em `test_the_real_data_...`) e sem o minério e a barra de ferro do S5b.
	var base_goods: Array = []
	for record: Dictionary in copy["goods"]:
		if GOOD_IDS.has(str(record["id"])):
			base_goods.append(record)
	copy["goods"] = base_goods
	return copy


## Um valor DIFERENTE por coluna: se duas colunas se trocarem no carregador, a conferência pega.
func _tool_row(good_id: String, kind: String, level: int) -> Dictionary:
	return {"id": good_id, "name_key": "good.%s.name" % good_id, "category": "tool", "base_value": 31, "weight": 3, "perishability_days": 0, "tool_kind": kind, "tool_level": level, "work_time_bp": 8000, "yield_bonus": 2}


func _json_rows(text: String) -> Array:
	var parsed: Variant = JSON.parse_string(text)
	assert_eq(typeof(parsed), TYPE_ARRAY, "O texto de teste é uma lista JSON.")
	return parsed if typeof(parsed) == TYPE_ARRAY else []


## As tabelas reais com as linhas de `rows` ao fim dos bens.
func _with_rows(rows: Array) -> Dictionary[String, Array]:
	var tables: Dictionary[String, Array] = _tables()
	tables["goods"].append_array(rows)
	return tables


func _expect_failure(label: String, tables: Dictionary[String, Array], fragments: Array[String]) -> void:
	var loaded: GoodsLoader.LoadResult = GoodsLoader.from_tables(tables, DATA_DIR)
	assert_false(loaded.result.ok, "%s: deveria falhar." % label)
	assert_eq(loaded.result.code, EconomyCodes.DATA_INVALID, label)
	assert_true(loaded.goods.is_empty() and loaded.kinds.is_empty(), "%s: falha não devolve definição." % label)
	for fragment: String in fragments:
		assert_string_contains(loaded.result.message, fragment, "%s: a mensagem deveria citar '%s'." % [label, fragment])


func _row(tables: Dictionary[String, Array], row_id: String) -> Dictionary:
	for record: Dictionary in tables["goods"]:
		if record["id"] == row_id:
			return record
	fail_test("A linha '%s' não existe em 'goods'." % row_id)
	return {}


func _good(goods: Array[GoodDef], good_id: String) -> GoodDef:
	for good: GoodDef in goods:
		if good.id == good_id:
			return good
	fail_test("O bem '%s' não foi carregado." % good_id)
	return null


func test_the_real_data_loads_the_old_goods_at_the_defaults_and_the_four_pickaxes_and_the_four_axes_with_their_levels() -> void:
	var loaded: GoodsLoader.LoadResult = GoodsLoader.load_dir(DATA_DIR)
	assert_true(loaded.result.ok, loaded.result.message)
	var good_ids: Array[String] = []
	for good: GoodDef in loaded.goods:
		good_ids.append(good.id)
		var expected: Array = LEVELED_REAL.get(good.id, ["", 0, 10000, 0])
		assert_eq([good.tool_kind, good.tool_level, good.work_time_bp, good.yield_bonus], expected, "%s: as colunas novas são as do dado (padrões, menos nas quatro picaretas e nos quatro machados)." % good.id)
		assert_eq(good.is_leveled_tool(), LEVELED_REAL.has(good.id), "%s: só as quatro picaretas e os quatro machados do piloto têm tipo e nível." % good.id)
	assert_eq(good_ids, REAL_GOOD_IDS, "Os 21 bens (os 10 de antes, as duas picaretas do S3a, a picareta, o minério e a barra de ferro do S5b, a picareta e a barra de aço do S6 e os quatro machados do S6b), na ordem do arquivo.")
	assert_eq(_good(loaded.goods, "tool").category, GoodDef.CATEGORY_TOOL, "O `tool` genérico segue ferramenta, só que sem tipo.")
	assert_eq(loaded.kinds.size(), 8, "Os 8 tipos de dono não mudam.")


func test_leveled_tool_goods_added_only_by_data_fill_every_field_from_their_own_column() -> void:
	var tables: Dictionary[String, Array] = _with_rows([_tool_row("pickaxe_lv2", "pickaxe", 2), _tool_row("axe_lv2", "axe", 2), _tool_row(BASE_TOOL, "pickaxe", 1)])
	var loaded: GoodsLoader.LoadResult = GoodsLoader.from_tables(tables, DATA_DIR)
	assert_true(loaded.result.ok, "Mesmo tipo em níveis diferentes e mesmo nível em tipos diferentes passam (R4). %s" % loaded.result.message)
	assert_eq(loaded.goods.size(), GOOD_IDS.size() + 3)
	assert_eq(loaded.goods[GOOD_IDS.size()].id, "pickaxe_lv2", "As novas entram depois das que já existiam, na ordem do arquivo.")
	var pickaxe: GoodDef = _good(loaded.goods, "pickaxe_lv2")
	assert_eq([pickaxe.category, pickaxe.base_value, pickaxe.weight, pickaxe.tool_kind, pickaxe.tool_level, pickaxe.work_time_bp, pickaxe.yield_bonus], ["tool", 31, 3, "pickaxe", 2, 8000, 2], "Cada coluna vai para o seu campo.")
	assert_true(pickaxe.is_leveled_tool())
	var axe: GoodDef = _good(loaded.goods, "axe_lv2")
	assert_eq([axe.tool_kind, axe.tool_level], ["axe", 2])
	assert_false(_good(loaded.goods, "tool").is_leveled_tool(), "O `tool` genérico não ganha tipo por existir uma ferramenta nova.")


func test_a_leveled_tool_without_the_optional_time_and_yield_columns_gets_the_defaults() -> void:
	var row: Dictionary = _tool_row(BASE_TOOL, "pickaxe", 1)
	row.erase("work_time_bp")
	row.erase("yield_bonus")
	var loaded: GoodsLoader.LoadResult = GoodsLoader.from_tables(_with_rows([row]), DATA_DIR)
	assert_true(loaded.result.ok, loaded.result.message)
	var good: GoodDef = _good(loaded.goods, BASE_TOOL)
	assert_eq([good.tool_kind, good.tool_level, good.work_time_bp, good.yield_bonus], ["pickaxe", 1, 10000, 0], "Sem as duas colunas: tempo cheio (100%) e nenhum rendimento extra.")
	assert_true(good.is_leveled_tool())


func test_both_ends_of_every_range_are_accepted() -> void:
	var extremes: Array[Dictionary] = [{"tool_level": 1, "work_time_bp": 1, "yield_bonus": 0}, {"tool_level": 9, "work_time_bp": 10000, "yield_bonus": 100}]
	for limits: Dictionary in extremes:
		var row: Dictionary = _tool_row("limit_tool", "digger", 5)
		row.merge(limits, true)
		var loaded: GoodsLoader.LoadResult = GoodsLoader.from_tables(_with_rows([row]), DATA_DIR)
		assert_true(loaded.result.ok, loaded.result.message)
		for field: String in limits:
			assert_eq(_good(loaded.goods, "limit_tool").get(field), limits[field], "O extremo de '%s' vale." % field)


func test_an_invalid_tool_column_is_refused_pointing_at_file_item_and_field() -> void:
	var item: String = "item '%s'" % BASE_TOOL
	var cases: Array[Dictionary] = [
		{"label": "R1: tipo sem nível", "erase": "tool_level", "expect": [item, "campo 'tool_level'", "vêm juntos ou nenhum"]},
		{"label": "R1: nível sem tipo", "erase": "tool_kind", "expect": [item, "campo 'tool_kind'", "vêm juntos ou nenhum"]},
		{"label": "R1: tipo e nível em bem que não é ferramenta", "set": {"category": "processed"}, "expect": [item, "campo 'tool_kind'", "só valem em bem da categoria 'tool'", "'processed'"]},
		{"label": "R1: tipo vazio", "set": {"tool_kind": ""}, "expect": [item, "campo 'tool_kind'", "snake_case"]},
		{"label": "R1: tipo com maiúscula", "set": {"tool_kind": "Pickaxe"}, "expect": [item, "campo 'tool_kind'", "'Pickaxe'", "snake_case"]},
		{"label": "R1: tipo com espaço", "set": {"tool_kind": "stone pickaxe"}, "expect": [item, "campo 'tool_kind'", "snake_case"]},
		{"label": "R1: tipo iniciado por dígito", "set": {"tool_kind": "2pickaxe"}, "expect": [item, "campo 'tool_kind'", "snake_case"]},
		{"label": "R1: tipo iniciado por sublinhado", "set": {"tool_kind": "_pickaxe"}, "expect": [item, "campo 'tool_kind'", "snake_case"]},
		{"label": "R1: tipo com quebra de linha no fim", "set": {"tool_kind": "pickaxe\n"}, "expect": [item, "campo 'tool_kind'", "snake_case"]},
		{"label": "R1: tipo de tipo errado", "set": {"tool_kind": 7}, "expect": [item, "campo 'tool_kind'", "tipo inválido"]},
		{"label": "R1: nível zero", "set": {"tool_level": 0}, "expect": [item, "campo 'tool_level'", "abaixo do mínimo"]},
		{"label": "R1: nível 10", "set": {"tool_level": 10}, "expect": [item, "campo 'tool_level'", "acima do máximo"]},
		{"label": "R1: nível com fração", "set": {"tool_level": 1.5}, "expect": [item, "campo 'tool_level'", "tipo inválido"]},
		{"label": "R2: tempo zero", "set": {"work_time_bp": 0}, "expect": [item, "campo 'work_time_bp'", "abaixo do mínimo"]},
		{"label": "R2: tempo acima de 100%", "set": {"work_time_bp": 10001}, "expect": [item, "campo 'work_time_bp'", "acima do máximo"]},
		{"label": "R3: rendimento extra negativo", "set": {"yield_bonus": -1}, "expect": [item, "campo 'yield_bonus'", "abaixo do mínimo"]},
		{"label": "R3: rendimento extra acima do teto", "set": {"yield_bonus": 101}, "expect": [item, "campo 'yield_bonus'", "acima do máximo"]},
		{"label": "R3: tempo em ferramenta sem tipo", "row": "tool", "set": {"work_time_bp": 8000}, "expect": ["item 'tool'", "campo 'work_time_bp'", "só vale em bem com 'tool_kind'"]},
		{"label": "R3: rendimento extra em ferramenta sem tipo", "row": "tool", "set": {"yield_bonus": 1}, "expect": ["item 'tool'", "campo 'yield_bonus'", "só vale em bem com 'tool_kind'"]},
		{"label": "R3: tempo em bem que não é ferramenta", "row": "bread", "set": {"work_time_bp": 5000}, "expect": ["item 'bread'", "campo 'work_time_bp'", "só vale em bem com 'tool_kind'"]},
	]
	for test_case: Dictionary in cases:
		var tables: Dictionary[String, Array] = _with_rows([_tool_row(BASE_TOOL, "pickaxe", 1)])
		var row: Dictionary = _row(tables, str(test_case.get("row", BASE_TOOL)))
		if test_case.has("erase"):
			row.erase(test_case["erase"])
		else:
			row.merge(test_case["set"], true)
		var fragments: Array[String] = [GOODS_FILE]
		fragments.append_array(test_case["expect"])
		_expect_failure(test_case["label"], tables, fragments)


func test_r4_a_kind_and_level_pair_belongs_to_one_good_only() -> void:
	var repeated: Dictionary[String, Array] = _with_rows([_tool_row(BASE_TOOL, "pickaxe", 1), _tool_row("pickaxe_twin", "pickaxe", 1)])
	_expect_failure("R4: par repetido", repeated, [GOODS_FILE, "item 'pickaxe_twin'", "campo 'tool_level'", "'pickaxe'", "já pertence ao bem '%s'" % BASE_TOOL, "cada par vale para um bem só"])
	var triple: Dictionary[String, Array] = _with_rows([_tool_row(BASE_TOOL, "pickaxe", 1), _tool_row("axe_lv1", "axe", 1), _tool_row("pickaxe_twin", "pickaxe", 1), _tool_row("pickaxe_third", "pickaxe", 1)])
	_expect_failure("R4: cada repetição é apontada, sempre contra o primeiro dono do par", triple, ["item 'pickaxe_twin'", "item 'pickaxe_third'", "já pertence ao bem '%s'" % BASE_TOOL])
	var distinct: Dictionary[String, Array] = _with_rows([_tool_row(BASE_TOOL, "pickaxe", 1), _tool_row("axe_lv1", "axe", 1), _tool_row("pickaxe_lv2", "pickaxe", 2)])
	assert_true(GoodsLoader.from_tables(distinct, DATA_DIR).result.ok, "Pares diferentes não repetem: o nível 1 de outro tipo e o nível 2 do mesmo tipo passam.")


func test_the_json_numbers_of_the_new_columns_arrive_as_integers_and_the_pair_rule_still_sees_them() -> void:
	var loaded: GoodsLoader.LoadResult = GoodsLoader.from_tables(_with_rows(_json_rows(JSON_TOOL)), DATA_DIR)
	assert_true(loaded.result.ok, loaded.result.message)
	var good: GoodDef = _good(loaded.goods, "json_a")
	assert_eq([typeof(good.tool_level), good.tool_level, good.work_time_bp, good.yield_bonus], [TYPE_INT, 3, 6500, 1], "O número do JSON (decimal) vira inteiro no bem.")
	var twice: Dictionary[String, Array] = _with_rows(_json_rows(JSON_TOOL) + _json_rows(JSON_TOOL.replace("json_a", "json_b")))
	_expect_failure("R4 com números vindos do JSON", twice, [GOODS_FILE, "item 'json_b'", "campo 'tool_level'", "já pertence ao bem 'json_a'"])
