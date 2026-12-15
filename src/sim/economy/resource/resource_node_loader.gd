class_name ResourceNodeLoader
extends RefCounted
## Lê e valida data/economy/resource_nodes.json pelo módulo `data` (LW-160b1; docs/modules/economy.md, 18.10; docs/fase-5/dados.md): os nós de recurso do jogador. O arquivo é OPCIONAL, como `contract_limits.json`: sem ele a lista é vazia (sucesso); presente e inválido é falha. O esquema confere campos, tipos e faixas (nenhum FLOAT);
## o que ele não vê é conferido aqui: o `id` começa com `node_`, `good_id` é um bem de `goods` da categoria `raw_material`, `tool_good_id` (quando existe) um bem da categoria `tool` e `poi_id` é texto não vazio. Requisito de ferramenta (contrato 18.14, R5 e R6): EXATAMENTE UMA forma, `tool_good_id` (um bem exato)
## OU o par `tool_kind` + `min_tool_level` (1 a 9, os dois juntos); o tipo pedido existe em algum bem de `goods` com `tool_kind` e o nível mínimo não passa do maior nível desse tipo (senão o nó seria impossível). A existência do ponto de interesse NÃO é conferida aqui (a economia não importa o `world`): é do verificador de ids
## (`tools/check_content_ids`). Falha com `ECON_DATA_INVALID`, arquivo, item e campo. Nunca carrega recurso, executa nada do arquivo, lança erro nem escreve no log. Moldes: `ContractLimitLoader` (arquivo opcional) e `GoodsLoader` (tabela de linhas).

const NODES_TABLE: String = "resource_nodes"
const NODES_FILE: String = "resource_nodes.json"
const ID_PREFIX: String = "node_"
## Tetos de segurança [HIP] (não são limite de design): quantidades de 1 a 100 mil unidades e tempos de 1 minuto a um ano simulado, longe do teto exato do save.
const MAX_UNITS: int = 100000
const MAX_MINUTES: int = 525600
## A dificuldade que o `app` passa à habilidade (0 a 100).
const MIN_DIFFICULTY: int = 0
const MAX_DIFFICULTY: int = 100


## O esquema da tabela dos nós (ela não cita outra tabela: os bens chegam prontos em `load_dir`).
static func build_schemas() -> Array[DataSchema]:
	var nodes: DataSchema = DataSchema.new(NODES_TABLE, NODES_FILE)
	nodes.add_field("good_id", DataSchema.FieldType.STRING)
	nodes.add_field("poi_id", DataSchema.FieldType.STRING)
	nodes.add_field("max_stock", DataSchema.FieldType.INT).set_range(1, MAX_UNITS)
	nodes.add_field("regrow_units", DataSchema.FieldType.INT).set_range(1, MAX_UNITS)
	nodes.add_field("regrow_minutes", DataSchema.FieldType.INT).set_range(1, MAX_MINUTES)
	nodes.add_field("yield_units", DataSchema.FieldType.INT).set_range(1, MAX_UNITS)
	nodes.add_field("duration_minutes", DataSchema.FieldType.INT).set_range(1, MAX_MINUTES)
	nodes.add_field("difficulty", DataSchema.FieldType.INT).set_range(MIN_DIFFICULTY, MAX_DIFFICULTY)
	nodes.add_field("tool_good_id", DataSchema.FieldType.STRING, false)
	nodes.add_field("tool_kind", DataSchema.FieldType.STRING, false)
	nodes.add_field("min_tool_level", DataSchema.FieldType.INT, false).set_range(GoodDef.MIN_TOOL_LEVEL, GoodDef.MAX_TOOL_LEVEL)
	var schemas: Array[DataSchema] = [nodes]
	return schemas


## Lê o arquivo de `base_dir`, valida e monta os nós, na ordem do arquivo. `goods` são os bens já carregados (a categoria de `good_id` e de `tool_good_id`). Sem o arquivo na pasta a lista é vazia (sucesso): o arquivo é opcional.
static func load_dir(base_dir: String, goods: Array[GoodDef]) -> LoadResult:
	if not FileAccess.file_exists(base_dir.path_join(NODES_FILE)):
		return LoadResult.new(Result.success(), [] as Array[ResourceNodeDef])
	return _finish(DataLoader.load_all(base_dir, build_schemas()), goods)


## Mesmo caminho a partir de tabelas já em memória (id da tabela -> registros), sem tocar em disco: para testar dado inválido. Sem a tabela a lista é vazia, como sem o arquivo. `base_dir` só rotula o arquivo nas mensagens.
static func from_tables(tables: Dictionary[String, Array], base_dir: String, goods: Array[GoodDef]) -> LoadResult:
	if not tables.has(NODES_TABLE):
		return LoadResult.new(Result.success(), [] as Array[ResourceNodeDef])
	var schemas: Array[DataSchema] = build_schemas()
	var bundle: DataBundle = DataBundle.new()
	bundle.tables[NODES_TABLE] = tables[NODES_TABLE]
	bundle.file_paths[NODES_TABLE] = base_dir.path_join(NODES_FILE)
	DataValidator.new().validate(bundle, schemas)
	return _finish(bundle, goods)


static func _finish(bundle: DataBundle, goods: Array[GoodDef]) -> LoadResult:
	_check_nodes(bundle, goods)
	if not bundle.is_valid():
		return LoadResult.new(Result.failure(EconomyCodes.DATA_INVALID, bundle.describe_issues()), [] as Array[ResourceNodeDef])
	var nodes: Array[ResourceNodeDef] = []
	for record: Dictionary in bundle.tables.get(NODES_TABLE, []):
		nodes.append(ResourceNodeDef.new(str(record["id"]), str(record["good_id"]), str(record["poi_id"]), record["max_stock"], record["regrow_units"], record["regrow_minutes"], record["yield_units"], record["duration_minutes"], record["difficulty"], str(record.get("tool_good_id", "")), str(record.get("tool_kind", "")), int(record.get("min_tool_level", 0))))
	return LoadResult.new(Result.success(), nodes)


## O que o esquema não vê, linha a linha. Campo de tipo errado já tem o problema do esquema e é pulado aqui; o item é o `id` da linha (ou `#posição` se o `id` não presta).
static func _check_nodes(bundle: DataBundle, goods: Array[GoodDef]) -> void:
	if not bundle.tables.has(NODES_TABLE):
		return
	var categories: Dictionary[String, String] = {}
	var top_levels: Dictionary[String, int] = {}
	for good: GoodDef in goods:
		categories[good.id] = good.category
		if good.is_leveled_tool():
			top_levels[good.tool_kind] = maxi(top_levels.get(good.tool_kind, 0), good.tool_level)
	var file_path: String = bundle.file_paths[NODES_TABLE]
	var records: Array = bundle.tables[NODES_TABLE]
	for index: int in records.size():
		var record: Dictionary = records[index]
		var has_id: bool = typeof(record.get("id")) == TYPE_STRING
		var item: String = record["id"] if has_id else "#%d" % index
		if has_id and not item.begins_with(ID_PREFIX):
			bundle.add_issue(file_path, item, "id", "o id deve começar com '%s'" % ID_PREFIX)
		_check_good(bundle, file_path, item, record, "good_id", GoodDef.CATEGORY_RAW_MATERIAL, categories)
		if record.has("tool_good_id"):
			_check_good(bundle, file_path, item, record, "tool_good_id", GoodDef.CATEGORY_TOOL, categories)
		_check_requirement(bundle, file_path, item, record, top_levels)
		if typeof(record.get("poi_id")) == TYPE_STRING and str(record["poi_id"]).strip_edges().is_empty():
			bundle.add_issue(file_path, item, "poi_id", "ponto de interesse vazio; esperado o id de um ponto de data/world/pois.json")


## R5: o requisito de ferramenta tem UMA forma só, `tool_good_id` (um bem exato) OU o par `tool_kind` + `min_tool_level` (os dois juntos); os dois, ou nenhum, é dado inválido. R6: o tipo pedido existe em algum bem-ferramenta e o nível mínimo não passa do maior nível desse tipo (`top_levels`:
## tipo -> maior nível). Campo de tipo errado já tem o problema do esquema e é pulado aqui.
static func _check_requirement(bundle: DataBundle, file_path: String, item: String, record: Dictionary, top_levels: Dictionary[String, int]) -> void:
	var has_good: bool = record.has("tool_good_id")
	var has_kind: bool = record.has("tool_kind")
	var has_level: bool = record.has("min_tool_level")
	if has_kind != has_level:
		bundle.add_issue(file_path, item, "min_tool_level" if has_kind else "tool_kind", "'tool_kind' e 'min_tool_level' vêm juntos ou nenhum")
	if has_good and (has_kind or has_level):
		bundle.add_issue(file_path, item, "tool_good_id", "o nó pede 'tool_good_id' OU o par 'tool_kind' e 'min_tool_level', nunca os dois")
	elif not has_good and not has_kind and not has_level:
		bundle.add_issue(file_path, item, "tool_good_id", "o nó não pede ferramenta; esperado 'tool_good_id' (um bem exato) ou o par 'tool_kind' e 'min_tool_level'")
	if typeof(record.get("tool_kind")) != TYPE_STRING or typeof(record.get("min_tool_level")) != TYPE_INT:
		return
	var kind: String = record["tool_kind"]
	var level: int = record["min_tool_level"]
	if not top_levels.has(kind):
		bundle.add_issue(file_path, item, "tool_kind", "nenhum bem da lista de bens é ferramenta do tipo '%s'; esperado o 'tool_kind' de algum bem" % kind)
	elif level > top_levels[kind]:
		bundle.add_issue(file_path, item, "min_tool_level", "o nível mínimo %d passa do maior nível do tipo '%s' (%d); o nó seria impossível de coletar" % [level, kind, top_levels[kind]])


## O bem citado em `field` existe na lista de bens e é da categoria `category`.
static func _check_good(bundle: DataBundle, file_path: String, item: String, record: Dictionary, field: String, category: String, categories: Dictionary[String, String]) -> void:
	if typeof(record.get(field)) != TYPE_STRING:
		return
	var good_id: String = record[field]
	if not categories.has(good_id):
		bundle.add_issue(file_path, item, field, "o bem '%s' não existe na lista de bens; esperado um bem da categoria '%s'" % [good_id, category])
	elif categories[good_id] != category:
		bundle.add_issue(file_path, item, field, "o bem '%s' é da categoria '%s'; esperado a categoria '%s'" % [good_id, categories[good_id], category])


## Resultado do carregamento: `nodes` (na ordem do arquivo) só vale se `result.ok`.
class LoadResult:
	extends RefCounted

	var result: Result
	var nodes: Array[ResourceNodeDef]

	func _init(load_result: Result, loaded_nodes: Array[ResourceNodeDef]) -> void:
		result = load_result
		nodes = loaded_nodes
