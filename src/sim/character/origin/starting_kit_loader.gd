class_name StartingKitLoader
extends RefCounted
## Lê e valida data/character/starting_kit.json pelo módulo `data` (LW-149a; docs/modules/character.md, E6; docs/fase-5/dados.md, `starting_kit.json`). Linha: `id` (`kit__<item>`), `item_def_id`, `count` (1 a 1.000) e `quality` (1 a 100). O que o esquema não vê é conferido aqui: o `id` é `kit__` mais o `item_def_id` e o `item_def_id` está entre os itens do catálogo (`item_ids`, de `items.json`). O kit é UM SÓ, igual em toda origem: o carregador NÃO recebe a origem e o esquema é fechado (coluna desconhecida, como `origin_id`, é recusada). O kit pode ser vazio (zero linhas é válido; o ARQUIVO tem de existir). Falha com `CHARACTER_DATA_INVALID`, arquivo, item e campo.
## Nunca executa nada do arquivo. A coluna `quality` não estava no desenho de dados.md (só `id`, `item_def_id` e `count`): é decisão do Maestro [HIP; 30 cai na faixa Comum], para o número não ficar escondido no código. INERTE até a LW-149b (criar as instâncias no jogo novo); mesmo padrão do `ItemDefsLoader`.

const KIT_TABLE: String = "starting_kit"
const DEFAULT_DIR: String = "res://data/character"
const KIT_FILE: String = "starting_kit.json"
const CODE_INVALID: String = "CHARACTER_DATA_INVALID"
## O id da linha é `kit__<item>` (dados.md): o prefixo mais o `item_def_id`.
const ID_PREFIX: String = "kit__"
## Faixa de segurança [HIP] (não é limite de design): quantas instâncias de um item o kit cria.
const MIN_COUNT: int = 1
const MAX_COUNT: int = 1000


static func build_schemas() -> Array[DataSchema]:
	var kit: DataSchema = DataSchema.new(KIT_TABLE, KIT_FILE)
	kit.add_field("item_def_id", DataSchema.FieldType.STRING)
	kit.add_field("count", DataSchema.FieldType.INT).set_range(MIN_COUNT, MAX_COUNT)
	kit.add_field("quality", DataSchema.FieldType.INT).set_range(ItemRule.QUALITY_MIN, ItemRule.QUALITY_MAX)
	var schemas: Array[DataSchema] = [kit]
	return schemas


## `item_ids`: os ids do catálogo de itens (`ItemDefsLoader`); o `item_def_id` de cada linha tem de estar entre eles.
static func load_dir(base_dir: String, item_ids: Array[String]) -> LoadResult:
	return _finish(DataLoader.load_all(base_dir, build_schemas()), item_ids)


## Mesmo caminho a partir de tabelas já em memória (id da tabela -> registros), sem tocar em disco: para testar dado inválido. Tabela que falta vira "arquivo não encontrado", como na leitura do disco.
static func from_tables(tables: Dictionary[String, Array], base_dir: String, item_ids: Array[String]) -> LoadResult:
	var schemas: Array[DataSchema] = build_schemas()
	var bundle: DataBundle = DataBundle.new()
	for schema: DataSchema in schemas:
		var file_path: String = base_dir.path_join(schema.file_name)
		if tables.has(schema.table_id):
			bundle.tables[schema.table_id] = tables[schema.table_id]
			bundle.file_paths[schema.table_id] = file_path
		else:
			bundle.add_issue(file_path, "", "", "arquivo não encontrado")
	DataValidator.new().validate(bundle, schemas)
	return _finish(bundle, item_ids)


static func _finish(bundle: DataBundle, item_ids: Array[String]) -> LoadResult:
	_check_entries(bundle, item_ids)
	if not bundle.is_valid():
		return LoadResult.new(Result.failure(CODE_INVALID, bundle.describe_issues()), [])
	var entries: Array[KitEntry] = []
	for record: Dictionary in bundle.tables[KIT_TABLE]:
		entries.append(KitEntry.new(record))
	return LoadResult.new(Result.success(), entries)


## O que o esquema não vê: o `id` é `kit__` mais o `item_def_id` e o item existe no catálogo. Sem `item_def_id` (ausente ou de tipo errado, que o esquema já apontou) não há o que comparar.
static func _check_entries(bundle: DataBundle, item_ids: Array[String]) -> void:
	if not bundle.tables.has(KIT_TABLE):
		return
	var file_path: String = bundle.file_paths[KIT_TABLE]
	for record: Dictionary in bundle.tables[KIT_TABLE]:
		if typeof(record.get("item_def_id")) != TYPE_STRING:
			continue
		var item: String = str(record.get("id", ""))
		var item_def_id: String = str(record["item_def_id"])
		if typeof(record.get("id")) == TYPE_STRING and item != ID_PREFIX + item_def_id:
			bundle.add_issue(file_path, item, "id", "o id da linha deve ser '%s<item_def_id>' (esperado '%s%s')" % [ID_PREFIX, ID_PREFIX, item_def_id])
		if not item_ids.has(item_def_id):
			bundle.add_issue(file_path, item, "item_def_id", "o item '%s' não existe no catálogo de itens; esperado o id de uma linha de items.json" % item_def_id)


## Resultado do carregamento: `entries` (na ordem do arquivo) só vale se `result.ok` (mesmo padrão dos outros carregadores).
class LoadResult:
	extends RefCounted

	var result: Result
	var entries: Array[KitEntry]

	func _init(load_result: Result, loaded_entries: Array[KitEntry]) -> void:
		result = load_result
		entries = loaded_entries
