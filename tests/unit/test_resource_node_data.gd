extends GutTest
## LW-160b1 (docs/modules/economy.md, 18.10; docs/fase-5/dados.md): os dados dos nós de recurso do jogador (`data/economy/resource_nodes.json`) e o `ResourceNodeLoader`, o tipo de dono `resource_node`, os dois pontos de interesse da coleta, o motivo novo `regrowth` do `GoodsStore` e a entrega dos nós e dos patamares
## pelo `EconomySetup`. Valores esperados ESCRITOS À MÃO a partir do `dados.md` ([HIP], partida). Dado inválido falha apontando arquivo, item e campo, com tabelas montadas em memória; só o arquivo presente e inválido e o `EconomySetup` usam pasta temporária. Nenhum comportamento muda: "jogo novo igual" é provado pelos
## testes de guarda (`test_economy_flow_save`, `test_game_world_save`, `test_merchant_saves`, `test_npc_split_oracle`), que seguem iguais com os dados novos.

const DATA_DIR: String = "res://data/economy"
const WORLD_DIR: String = "res://data/world"
const TEXT_FILE: String = "res://data/text/pt_br.json"
const NODES_FILE: String = "resource_nodes.json"
const TIERS_FILE: String = "gather_tiers.json"
const NODE_KIND: String = "resource_node"
const OWNER: int = 1

var _temp_dirs: Array[DirAccess] = []


func after_each() -> void:
	for dir: DirAccess in _temp_dirs:
		for file_name: String in dir.get_files():
			dir.remove(file_name)
		DirAccess.remove_absolute(dir.get_current_dir())
	_temp_dirs.clear()


func _goods() -> Array[GoodDef]:
	var loaded: GoodsLoader.LoadResult = GoodsLoader.load_dir(DATA_DIR)
	assert_true(loaded.result.ok, loaded.result.message)
	return loaded.goods


## Um valor DIFERENTE por coluna numérica: se duas colunas se trocarem no carregador, a conferência pega.
func _record() -> Dictionary:
	return {"id": "node_test", "good_id": "wood", "poi_id": "poi_test", "max_stock": 41, "regrow_units": 3, "regrow_minutes": 61, "yield_units": 4, "duration_minutes": 11, "difficulty": 6, "tool_good_id": "tool"}


func _load(records: Array[Dictionary]) -> ResourceNodeLoader.LoadResult:
	var tables: Dictionary[String, Array] = {}
	tables[ResourceNodeLoader.NODES_TABLE] = records
	return ResourceNodeLoader.from_tables(tables, DATA_DIR, _goods())


func _expect_failure(label: String, records: Array[Dictionary], fragments: Array[String]) -> void:
	var loaded: ResourceNodeLoader.LoadResult = _load(records)
	assert_false(loaded.result.ok, "%s: deveria falhar." % label)
	assert_eq(loaded.result.code, EconomyCodes.DATA_INVALID, label)
	assert_true(loaded.nodes.is_empty(), "%s: falha não devolve nó." % label)
	for fragment: String in fragments:
		assert_string_contains(loaded.result.message, fragment, "%s: a mensagem deveria citar '%s'." % [label, fragment])


## Os dez campos do nó, na ordem do arquivo.
func _values_of(node: ResourceNodeDef) -> Array:
	return [node.id, node.good_id, node.poi_id, node.max_stock, node.regrow_units, node.regrow_minutes, node.yield_units, node.duration_minutes, node.difficulty, node.tool_good_id]


func _temp_dir() -> DirAccess:
	var dir: DirAccess = DirAccess.create_temp("lw160b1")
	_temp_dirs.append(dir)
	return dir


func _write(dir: DirAccess, file_name: String, text: String) -> void:
	var file: FileAccess = FileAccess.open(dir.get_current_dir().path_join(file_name), FileAccess.WRITE)
	assert_not_null(file, "A pasta temporária aceita o arquivo '%s'." % file_name)
	file.store_string(text)
	file.close()


## Cópia dos .json de `data/economy` numa pasta temporária, sem os de `skipped`; `file_name` (se não vazio) recebe `text`.
func _economy_copy(skipped: Array[String], file_name: String = "", text: String = "") -> String:
	var dir: DirAccess = _temp_dir()
	for source: String in DirAccess.get_files_at(DATA_DIR):
		if source.ends_with(".json") and not skipped.has(source):
			_write(dir, source, FileAccess.get_file_as_string(DATA_DIR.path_join(source)))
	if not file_name.is_empty():
		_write(dir, file_name, text)
	return dir.get_current_dir()


func _store() -> GoodsStore:
	var loaded: GoodsLoader.LoadResult = GoodsLoader.load_dir(DATA_DIR)
	var book: OwnerBook = OwnerBook.new()
	assert_true(book.open_owner(OWNER, NODE_KIND).ok, "O tipo de dono '%s' abre um dono." % NODE_KIND)
	return GoodsStore.new(book, loaded.goods, loaded.kinds)


func test_the_real_file_loads_the_three_nodes_with_the_values_of_the_data_doc() -> void:
	var loaded: ResourceNodeLoader.LoadResult = ResourceNodeLoader.load_dir(DATA_DIR, _goods())
	assert_true(loaded.result.ok, loaded.result.message)
	assert_eq(loaded.nodes.size(), 3, "Os dois nós de partida e o do minério de ferro (S5b).")
	## S6b (18.14, seção 4): a madeira também pede tipo e nível, machado nível 1, no lugar do bem `tool` exato; a coluna `tool_good_id` saiu da linha (o `tool` genérico segue só nas manutenções dos locais dos NPCs).
	assert_eq(_values_of(loaded.nodes[0]), ["node_wood_a", "wood", "poi_wood_a", 40, 2, 60, 3, 5, 5, ""])
	assert_eq([loaded.nodes[0].tool_kind, loaded.nodes[0].min_tool_level], ["axe", 1], "O nó da madeira pede machado de nível 1.")
	## S3a (18.14, seção 4): o minério pede picareta nível 1 (tipo e nível mínimo) no lugar do bem `tool` exato; a coluna `tool_good_id` saiu da linha.
	assert_eq(_values_of(loaded.nodes[1]), ["node_ore_b", "ore", "poi_ore_b", 30, 1, 60, 2, 7, 10, ""])
	assert_eq([loaded.nodes[1].tool_kind, loaded.nodes[1].min_tool_level], ["pickaxe", 1], "O nó do minério pede picareta de nível 1.")
	## S5b (18.14, seção 4): o nó do minério de ferro, junto do ponto `poi_iron_c`, pede picareta de nível 2 (a de bronze).
	assert_eq(_values_of(loaded.nodes[2]), ["node_iron_c", "iron_ore", "poi_iron_c", 30, 1, 60, 2, 8, 20, ""])
	assert_eq([loaded.nodes[2].tool_kind, loaded.nodes[2].min_tool_level], ["pickaxe", 2], "O nó do minério de ferro pede picareta de nível 2.")
	assert_eq(_values_of(ResourceNodeLoader.load_dir(DATA_DIR, _goods()).nodes[0]), _values_of(loaded.nodes[0]), "Carregar duas vezes dá o mesmo.")


func test_the_in_memory_path_builds_every_field_from_its_own_column() -> void:
	var loaded: ResourceNodeLoader.LoadResult = _load([_record()])
	assert_true(loaded.result.ok, loaded.result.message)
	assert_eq(_values_of(loaded.nodes[0]), _record().values(), "Cada coluna vai para o seu campo.")


func test_both_ends_of_every_range_are_accepted() -> void:
	var lowest: Dictionary = {"max_stock": 1, "regrow_units": 1, "regrow_minutes": 1, "yield_units": 1, "duration_minutes": 1, "difficulty": 0}
	var highest: Dictionary = {"max_stock": ResourceNodeLoader.MAX_UNITS, "regrow_units": ResourceNodeLoader.MAX_UNITS, "regrow_minutes": ResourceNodeLoader.MAX_MINUTES, "yield_units": ResourceNodeLoader.MAX_UNITS, "duration_minutes": ResourceNodeLoader.MAX_MINUTES, "difficulty": 100}
	for limits: Dictionary in [lowest, highest]:
		var row: Dictionary = _record()
		row.merge(limits, true)
		var loaded: ResourceNodeLoader.LoadResult = _load([row])
		assert_true(loaded.result.ok, loaded.result.message)
		for field: String in limits:
			assert_eq(loaded.nodes[0].get(field), limits[field], "O extremo de '%s' vale." % field)


func test_invalid_rows_are_refused_pointing_at_file_item_and_field() -> void:
	var cases: Array[Dictionary] = [
		{"label": "campo ausente: bem", "erase": "good_id", "expect": ["resource_nodes.json", "item 'node_test'", "campo 'good_id'", "obrigatório ausente"]},
		{"label": "campo ausente: dificuldade", "erase": "difficulty", "expect": ["item 'node_test'", "campo 'difficulty'", "obrigatório ausente"]},
		{"label": "tipo errado: texto no número", "set": {"max_stock": "40"}, "expect": ["item 'node_test'", "campo 'max_stock'", "tipo inválido"]},
		{"label": "tipo errado: decimal", "set": {"yield_units": 2.5}, "expect": ["item 'node_test'", "campo 'yield_units'", "tipo inválido"]},
		{"label": "tipo errado: número no texto", "set": {"poi_id": 7}, "expect": ["item 'node_test'", "campo 'poi_id'", "tipo inválido"]},
		{"label": "campo desconhecido", "set": {"extra_column": 1}, "expect": ["item 'node_test'", "campo 'extra_column'", "campo desconhecido"]},
		{"label": "id sem o prefixo node_", "set": {"id": "wood_a"}, "expect": ["item 'wood_a'", "campo 'id'", "node_"]},
		{"label": "bem que não existe", "set": {"good_id": "ghost"}, "expect": ["campo 'good_id'", "'ghost'", "não existe"]},
		{"label": "bem que não é matéria-prima", "set": {"good_id": "plank"}, "expect": ["campo 'good_id'", "'plank'", "processed", "raw_material"]},
		{"label": "ferramenta que não existe", "set": {"tool_good_id": "ghost"}, "expect": ["campo 'tool_good_id'", "'ghost'", "não existe"]},
		{"label": "ferramenta que não é ferramenta", "set": {"tool_good_id": "wood"}, "expect": ["campo 'tool_good_id'", "'wood'", "raw_material", "'tool'"]},
		{"label": "ponto vazio", "set": {"poi_id": "  "}, "expect": ["campo 'poi_id'", "vazio"]},
		{"label": "dificuldade negativa", "set": {"difficulty": -1}, "expect": ["campo 'difficulty'", "abaixo do mínimo"]},
		{"label": "dificuldade 101", "set": {"difficulty": 101}, "expect": ["campo 'difficulty'", "acima do máximo"]},
	]
	for field: String in ["max_stock", "regrow_units", "yield_units"]:
		cases.append({"label": "%s zero" % field, "set": {field: 0}, "expect": ["item 'node_test'", "campo '%s'" % field, "abaixo do mínimo"]})
		cases.append({"label": "%s negativo" % field, "set": {field: -1}, "expect": ["campo '%s'" % field, "abaixo do mínimo"]})
		cases.append({"label": "%s acima do teto" % field, "set": {field: ResourceNodeLoader.MAX_UNITS + 1}, "expect": ["campo '%s'" % field, "acima do máximo"]})
	for field: String in ["regrow_minutes", "duration_minutes"]:
		cases.append({"label": "%s zero" % field, "set": {field: 0}, "expect": ["item 'node_test'", "campo '%s'" % field, "abaixo do mínimo"]})
		cases.append({"label": "%s negativo" % field, "set": {field: -1}, "expect": ["campo '%s'" % field, "abaixo do mínimo"]})
		cases.append({"label": "%s acima do teto" % field, "set": {field: ResourceNodeLoader.MAX_MINUTES + 1}, "expect": ["campo '%s'" % field, "acima do máximo"]})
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
	_expect_failure("id repetido", twice, ["resource_nodes.json", "item 'node_test'", "campo 'id'", "id duplicado"])


func test_a_missing_file_is_an_empty_list_and_a_present_invalid_file_fails() -> void:
	var missing: ResourceNodeLoader.LoadResult = ResourceNodeLoader.load_dir("res://data/economy_missing", _goods())
	assert_true(missing.result.ok, "O arquivo é opcional: pasta sem ele dá lista vazia e sucesso.")
	assert_true(missing.nodes.is_empty())
	var no_tables: Dictionary[String, Array] = {}
	var without_table: ResourceNodeLoader.LoadResult = ResourceNodeLoader.from_tables(no_tables, DATA_DIR, _goods())
	assert_true(without_table.result.ok and without_table.nodes.is_empty(), "Sem a tabela em memória: lista vazia.")
	var dir: DirAccess = _temp_dir()
	_write(dir, NODES_FILE, "[{\"id\": \"node_x\"}]")
	var invalid: ResourceNodeLoader.LoadResult = ResourceNodeLoader.load_dir(dir.get_current_dir(), _goods())
	assert_false(invalid.result.ok, "Arquivo presente e inválido falha: não vira lista vazia.")
	assert_eq(invalid.result.code, EconomyCodes.DATA_INVALID)
	assert_string_contains(invalid.result.message, NODES_FILE)
	assert_string_contains(invalid.result.message, "campo 'good_id'")


func test_the_resource_node_owner_kind_holds_a_full_node_and_starts_without_money() -> void:
	var loaded: GoodsLoader.LoadResult = GoodsLoader.load_dir(DATA_DIR)
	assert_true(loaded.result.ok, loaded.result.message)
	var kind: OwnerKindDef = null
	for candidate: OwnerKindDef in loaded.kinds:
		if candidate.id == NODE_KIND:
			kind = candidate
	assert_not_null(kind, "O tipo de dono '%s' existe em owner_kinds.json." % NODE_KIND)
	if kind == null:
		return
	assert_eq([kind.weight_capacity, kind.initial_balance], [5000, 0], "Só inventário: 5000 de capacidade (a do dados.md, como o mercado e o fluxo) e nenhum dinheiro.")
	var weights: Dictionary[String, int] = {}
	for good: GoodDef in loaded.goods:
		weights[good.id] = good.weight
	for node: ResourceNodeDef in ResourceNodeLoader.load_dir(DATA_DIR, loaded.goods).nodes:
		assert_true(node.max_stock * weights[node.good_id] <= kind.weight_capacity, "O nó '%s' cheio cabe no inventário do tipo." % node.id)


func test_the_nodes_cite_real_points_of_the_right_kind_inside_the_map() -> void:
	var terrain_loaded: TerrainLoader.LoadResult = TerrainLoader.load_dir(WORLD_DIR)
	assert_true(terrain_loaded.result.ok, terrain_loaded.result.message)
	var points_loaded: PointOfInterestLoader.LoadResult = PointOfInterestLoader.load_dir(WORLD_DIR, terrain_loaded.terrain)
	assert_true(points_loaded.result.ok, points_loaded.result.message)
	var points: Dictionary[String, PointOfInterest] = {}
	for point: PointOfInterest in points_loaded.points:
		points[point.id] = point
	var expected_kinds: Dictionary[String, String] = {"node_wood_a": "wood_node", "node_ore_b": "ore_node", "node_iron_c": "ore_node"}
	var nodes: Array[ResourceNodeDef] = ResourceNodeLoader.load_dir(DATA_DIR, _goods()).nodes
	assert_eq(nodes.size(), expected_kinds.size())
	for node: ResourceNodeDef in nodes:
		assert_true(points.has(node.poi_id), "O ponto '%s' do nó '%s' existe em pois.json." % [node.poi_id, node.id])
		if not points.has(node.poi_id):
			continue
		var point: PointOfInterest = points[node.poi_id]
		assert_eq(point.kind, expected_kinds[node.id], "O ponto de '%s' tem o tipo certo." % node.id)
		assert_eq(point.text_key, "poi.%s" % point.id, "A chave de texto segue o nome do ponto.")
		assert_true(terrain_loaded.terrain.peek_height(point.position.x, point.position.z).result.ok, "O ponto '%s' está dentro do mapa." % point.id)


func test_the_two_point_texts_exist_and_are_not_empty() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(TEXT_FILE))
	assert_eq(typeof(parsed), TYPE_DICTIONARY)
	var texts: Dictionary = parsed if typeof(parsed) == TYPE_DICTIONARY else {}
	for key: String in ["poi.poi_wood_a", "poi.poi_ore_b"]:
		assert_true(texts.has(key), "A chave '%s' existe em pt_br.json." % key)
		assert_false(str(texts.get(key, "")).strip_edges().is_empty(), "%s: o texto não é vazio." % key)


func test_the_regrowth_reason_creates_goods_counts_as_created_and_closes_the_conservation() -> void:
	var store: GoodsStore = _store()
	assert_true(store.create(OWNER, "wood", 7, GoodsStore.REASON_REGROWTH).ok, "`regrowth` é um motivo de criação.")
	assert_eq(store.quantity_of(OWNER, "wood"), 7)
	assert_eq([store.total_by_reason("wood", GoodsStore.REASON_REGROWTH), store.total_by_reason("wood", GoodsStore.REASON_PRODUCED), store.total_by_reason("wood", GoodsStore.REASON_GAME_START)], [7, 0, 0])
	assert_eq(store.conservation_rows(), [{"good_id": "wood", "in_stock": 7, "created": 7, "destroyed": 0, "ok": true}], "Entra em 'criado' e a conta fecha.")
	assert_true(store.is_conserved())
	var saved: Dictionary = store.serialize()
	assert_eq(saved["created"], {"wood": {"regrowth": 7}}, "O total do motivo só aparece no save quando há valor.")
	var again: GoodsStore = _store()
	assert_true(again.load_from(saved).ok, "O save com `regrowth` volta.")
	assert_eq(again.total_by_reason("wood", GoodsStore.REASON_REGROWTH), 7)


func test_an_unknown_reason_is_still_refused_and_regrowth_cannot_destroy() -> void:
	var store: GoodsStore = _store()
	var unknown: Result = store.create(OWNER, "wood", 1, "growth")
	assert_false(unknown.ok, "Motivo fora do conjunto fechado segue recusado.")
	assert_eq(unknown.code, EconomyCodes.DATA_INVALID)
	assert_eq(store.quantity_of(OWNER, "wood"), 0, "A recusa não muda nada.")
	assert_true(store.create(OWNER, "wood", 2, GoodsStore.REASON_REGROWTH).ok)
	assert_false(store.destroy(OWNER, "wood", 1, GoodsStore.REASON_REGROWTH).ok, "`regrowth` é motivo de criação, não de destruição.")
	assert_eq(store.quantity_of(OWNER, "wood"), 2)


func test_the_economy_setup_hands_over_the_nodes_and_the_tiers_and_refuses_an_invalid_file() -> void:
	var setup: EconomySetup = EconomySetup.from_dir(DATA_DIR)
	assert_true(setup.result.ok, setup.result.message)
	var node_ids: Array[String] = []
	for node: ResourceNodeDef in setup.definitions.resource_nodes:
		node_ids.append(node.id)
	assert_eq(node_ids, ["node_wood_a", "node_ore_b", "node_iron_c"], "Os três nós (os dois de partida e o do minério de ferro, S5b) chegam nas definições, na ordem do arquivo.")
	var tier_values: Array = []
	for tier: GatherTierDef in setup.definitions.gather_tiers:
		tier_values.append([tier.id, tier.yield_bp])
	assert_eq(tier_values, [["apprentice", 10000], ["professional", 15000], ["master", 20000]], "Os três patamares chegam nas definições.")
	var bare: EconomySetup = EconomySetup.from_dir(_economy_copy([NODES_FILE, TIERS_FILE]))
	assert_true(bare.result.ok, "Os dois arquivos são opcionais: sem eles o jogo monta. %s" % bare.result.message)
	assert_true(bare.definitions.resource_nodes.is_empty() and bare.definitions.gather_tiers.is_empty(), "Sem os arquivos as listas são vazias.")
	var broken_files: Array[Array] = [[NODES_FILE, "[{\"id\": \"node_x\"}]", "nós de recurso", "campo 'good_id'"], [TIERS_FILE, "[{\"id\": \"apprentice\", \"yield_bp\": 0}]", "patamares de coleta", "campo 'yield_bp'"]]
	for broken_file: Array in broken_files:
		var skipped: Array[String] = [str(broken_file[0])]
		var broken: EconomySetup = EconomySetup.from_dir(_economy_copy(skipped, str(broken_file[0]), str(broken_file[1])))
		assert_false(broken.result.ok, "%s: arquivo presente e inválido é falha tratada." % str(broken_file[0]))
		assert_eq(broken.result.code, EconomySetup.CODE_INVALID)
		assert_string_contains(broken.result.message, str(broken_file[2]))
		assert_string_contains(broken.result.message, str(broken_file[3]))
