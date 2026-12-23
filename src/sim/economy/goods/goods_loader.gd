class_name GoodsLoader
extends RefCounted
## Lê e valida data/economy/goods.json e data/economy/owner_kinds.json pelo módulo `data` (LW-089; docs/economy/dados.md). Bem: `id`, `name_key`, `category` (vocabulário fechado de `GoodDef.CATEGORIES`),
## `base_value` e `weight` (inteiros de 1 ou mais), `perishability_days` (0 ou mais) e, só no bem de consumo do NPC, `need_id` e `need_relief` JUNTOS (1 ou mais); `household_use` (opcional, DEC-248) marca o bem
## de casa, que não alivia necessidade e por isso não vem com `need_id`. Ferramenta com tipo e nível (contrato 18.14, R1 a R4; tudo opcional): `tool_kind` (snake_case) e `tool_level` (1 a 9) JUNTOS e só na categoria `tool`; `work_time_bp` (1 a 10000) e `yield_bonus` (0 a 100) só em bem com `tool_kind`; o par
## (`tool_kind`, `tool_level`) pertence a um bem só. Tipo de dono: `id`, `weight_capacity` e `initial_balance` (0 ou mais). `player_sourced` (opcional, contrato 18.14, R21) marca o bem que só o jogador obtém (coleta ou fabricação) e que nenhuma receita de NPC produz. Qualquer problema vira `ECON_DATA_INVALID` com arquivo, item e campo. Nunca carrega recurso nem executa nada do arquivo. Mesmo padrão dos outros carregadores. Não exige
## que os ids sejam exatamente os do contrato: um bem novo só por dado também funciona (a quantidade de bens e a receita que o produz são conferidas pelas tarefas seguintes).

const GOODS_TABLE: String = "goods"
const OWNER_KINDS_TABLE: String = "owner_kinds"
const DEFAULT_DIR: String = "res://data/economy"
const GOODS_FILE: String = "goods.json"
const OWNER_KINDS_FILE: String = "owner_kinds.json"
## Faixa de segurança [HIP] de valor, peso, capacidade e saldo inicial (não é limite de design): longe do teto exato do save.
const MAX_VALUE: int = 1000000000
## As colunas da ferramenta que só existem em bem com `tool_kind` (R3).
const LEVELED_TOOL_COLUMNS: Array[String] = ["work_time_bp", "yield_bonus"]


static func build_schemas() -> Array[DataSchema]:
	var goods: DataSchema = DataSchema.new(GOODS_TABLE, GOODS_FILE)
	goods.add_field("name_key", DataSchema.FieldType.STRING)
	goods.add_field("category", DataSchema.FieldType.STRING)
	goods.add_field("base_value", DataSchema.FieldType.INT).set_range(1, MAX_VALUE)
	goods.add_field("weight", DataSchema.FieldType.INT).set_range(1, MAX_VALUE)
	goods.add_field("perishability_days", DataSchema.FieldType.INT).set_range(0, MAX_VALUE)
	goods.add_field("need_id", DataSchema.FieldType.STRING, false)
	goods.add_field("need_relief", DataSchema.FieldType.INT, false).set_range(1, MAX_VALUE)
	goods.add_field("household_use", DataSchema.FieldType.BOOL, false)
	goods.add_field("player_sourced", DataSchema.FieldType.BOOL, false)
	goods.add_field("tool_kind", DataSchema.FieldType.STRING, false)
	goods.add_field("tool_level", DataSchema.FieldType.INT, false).set_range(GoodDef.MIN_TOOL_LEVEL, GoodDef.MAX_TOOL_LEVEL)
	goods.add_field("work_time_bp", DataSchema.FieldType.INT, false).set_range(1, GoodDef.FULL_WORK_TIME_BP)
	goods.add_field("yield_bonus", DataSchema.FieldType.INT, false).set_range(0, GoodDef.MAX_YIELD_BONUS)
	var kinds: DataSchema = DataSchema.new(OWNER_KINDS_TABLE, OWNER_KINDS_FILE)
	kinds.add_field("weight_capacity", DataSchema.FieldType.INT).set_range(0, MAX_VALUE)
	kinds.add_field("initial_balance", DataSchema.FieldType.INT).set_range(0, MAX_VALUE)
	var schemas: Array[DataSchema] = [goods, kinds]
	return schemas


## Lê os dois arquivos de `base_dir`, valida e monta as definições, na ordem dos arquivos.
static func load_dir(base_dir: String = DEFAULT_DIR) -> LoadResult:
	return _finish(DataLoader.load_all(base_dir, build_schemas()))


## Mesmo caminho a partir de tabelas já em memória (id da tabela -> registros), sem tocar em disco: para testar dado inválido. `base_dir` só rotula os arquivos nas mensagens.
static func from_tables(tables: Dictionary[String, Array], base_dir: String) -> LoadResult:
	var schemas: Array[DataSchema] = build_schemas()
	var bundle: DataBundle = DataBundle.new()
	for schema: DataSchema in schemas:
		if tables.has(schema.table_id):
			bundle.tables[schema.table_id] = tables[schema.table_id]
			bundle.file_paths[schema.table_id] = base_dir.path_join(schema.file_name)
	DataValidator.new().validate(bundle, schemas)
	return _finish(bundle)


static func _finish(bundle: DataBundle) -> LoadResult:
	_check_goods(bundle)
	if not bundle.is_valid():
		return LoadResult.new(Result.failure(EconomyCodes.DATA_INVALID, bundle.describe_issues()), [], [])
	return _build(bundle)


## O que o esquema não vê: categoria do vocabulário, nome de chave não vazio, `need_id` e `need_relief` sempre juntos, `household_use` nunca com eles e a ferramenta com tipo e nível (R1, R3 e R4).
static func _check_goods(bundle: DataBundle) -> void:
	if not bundle.tables.has(GOODS_TABLE):
		return
	var file_path: String = bundle.file_paths[GOODS_TABLE]
	for record: Dictionary in bundle.tables[GOODS_TABLE]:
		var item: String = str(record.get("id", ""))
		var category: Variant = record.get("category")
		if typeof(category) == TYPE_STRING and not GoodDef.CATEGORIES.has(str(category)):
			bundle.add_issue(file_path, item, "category", "categoria '%s' fora do vocabulário; esperado uma de: %s" % [str(category), ", ".join(GoodDef.CATEGORIES)])
		if typeof(record.get("name_key")) == TYPE_STRING and str(record["name_key"]).strip_edges().is_empty():
			bundle.add_issue(file_path, item, "name_key", "chave de texto vazia; esperado o nome de uma chave de data/text")
		var has_need: bool = record.has("need_id")
		if has_need != record.has("need_relief"):
			bundle.add_issue(file_path, item, "need_relief" if has_need else "need_id", "'need_id' e 'need_relief' vêm juntos ou nenhum")
		elif has_need and typeof(record["need_id"]) == TYPE_STRING and str(record["need_id"]).is_empty():
			bundle.add_issue(file_path, item, "need_id", "necessidade vazia; esperado o id de uma necessidade ou omitir o campo")
		var household: Variant = record.get("household_use", false)
		if has_need and typeof(household) == TYPE_BOOL and household:
			bundle.add_issue(file_path, item, "household_use", "bem de casa não alivia necessidade; use 'household_use' ou 'need_id', nunca os dois")
		_check_tool_fields(bundle, file_path, item, record)
	_check_tool_pairs(bundle, file_path)


## R1: `tool_kind` e `tool_level` vêm JUNTOS ou nenhum, só em bem da categoria `tool`, e o tipo é texto snake_case não vazio. R3: `work_time_bp` e `yield_bonus` só em bem com `tool_kind`. A faixa de cada coluna é do esquema; coluna de tipo errado já tem o problema dele.
static func _check_tool_fields(bundle: DataBundle, file_path: String, item: String, record: Dictionary) -> void:
	var has_kind: bool = record.has("tool_kind")
	if has_kind != record.has("tool_level"):
		bundle.add_issue(file_path, item, "tool_level" if has_kind else "tool_kind", "'tool_kind' e 'tool_level' vêm juntos ou nenhum")
	elif has_kind:
		var category: Variant = record.get("category")
		if typeof(category) == TYPE_STRING and str(category) != GoodDef.CATEGORY_TOOL:
			bundle.add_issue(file_path, item, "tool_kind", "'tool_kind' e 'tool_level' só valem em bem da categoria '%s'; o bem é da categoria '%s'" % [GoodDef.CATEGORY_TOOL, str(category)])
		var kind: Variant = record["tool_kind"]
		if typeof(kind) == TYPE_STRING and not _is_snake_case(str(kind)):
			bundle.add_issue(file_path, item, "tool_kind", "tipo de ferramenta '%s' fora do padrão; esperado texto não vazio em snake_case (minúsculas, dígitos e '_', iniciado por letra)" % str(kind))
	if not has_kind:
		for field: String in LEVELED_TOOL_COLUMNS:
			if record.has(field):
				bundle.add_issue(file_path, item, field, "'%s' só vale em bem com 'tool_kind' e 'tool_level'" % field)


## R4: um par (`tool_kind`, `tool_level`) pertence a UM bem só (sem empate na escolha da melhor ferramenta). O apontado é o segundo bem do par, na ordem do arquivo.
static func _check_tool_pairs(bundle: DataBundle, file_path: String) -> void:
	var owners: Dictionary[String, String] = {}
	for record: Dictionary in bundle.tables[GOODS_TABLE]:
		var kind: Variant = record.get("tool_kind")
		var level: Variant = record.get("tool_level")
		if typeof(kind) != TYPE_STRING or typeof(level) != TYPE_INT:
			continue
		var pair: String = "%s:%d" % [str(kind), int(level)]
		var item: String = str(record.get("id", ""))
		if owners.has(pair):
			bundle.add_issue(file_path, item, "tool_level", "o par 'tool_kind' '%s' e 'tool_level' %d já pertence ao bem '%s'; cada par vale para um bem só" % [str(kind), int(level), owners[pair]])
		else:
			owners[pair] = item


## Texto em snake_case iniciado por letra minúscula (o mesmo padrão do `id` de toda tabela); o texto vazio não passa.
static func _is_snake_case(text: String) -> bool:
	return RegEx.create_from_string(DataValidator.ID_PATTERN).search(text) != null


static func _build(bundle: DataBundle) -> LoadResult:
	var goods: Array[GoodDef] = []
	for record: Dictionary in bundle.tables.get(GOODS_TABLE, []):
		var good: GoodDef = GoodDef.new(str(record["id"]), str(record["name_key"]), str(record["category"]), record["base_value"], record["weight"], record["perishability_days"], str(record.get("need_id", "")), int(record.get("need_relief", 0)))
		good.household_use = record.get("household_use", false)
		good.player_sourced = record.get("player_sourced", false)
		good.tool_kind = str(record.get("tool_kind", ""))
		good.tool_level = int(record.get("tool_level", 0))
		good.work_time_bp = int(record.get("work_time_bp", GoodDef.FULL_WORK_TIME_BP))
		good.yield_bonus = int(record.get("yield_bonus", 0))
		goods.append(good)
	var kinds: Array[OwnerKindDef] = []
	for record: Dictionary in bundle.tables.get(OWNER_KINDS_TABLE, []):
		kinds.append(OwnerKindDef.new(str(record["id"]), record["weight_capacity"], record["initial_balance"]))
	return LoadResult.new(Result.success(), goods, kinds)


## Resultado do carregamento: `goods` e `kinds` só valem se `result.ok` (mesmo padrão dos outros carregadores).
class LoadResult:
	extends RefCounted

	var result: Result
	var goods: Array[GoodDef]
	var kinds: Array[OwnerKindDef]

	func _init(load_result: Result, loaded_goods: Array[GoodDef], loaded_kinds: Array[OwnerKindDef]) -> void:
		result = load_result
		goods = loaded_goods
		kinds = loaded_kinds
