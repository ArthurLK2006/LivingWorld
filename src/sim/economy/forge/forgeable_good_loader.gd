class_name ForgeableGoodLoader
extends RefCounted
## Lê e valida data/economy/forgeable_goods.json pelo módulo `data` (LW-148 T2a; docs/modules/economy.md, 18.3 e 18.11; docs/fase-5/dados.md): os bens que cada tipo de dono pode forjar (`id`, `good_id` e `owner_kind_id`).
## O arquivo é OPCIONAL, como `resource_nodes.json`: sem ele a lista é vazia (sucesso) e nenhum tipo de dono forja. O esquema do módulo `data` já recusa `id` repetido ou fora de snake_case, campo ausente ou desconhecido e
## tipo errado; o que ele não vê é conferido aqui: o `id` é `forge_<good_id>__<owner_kind_id>` (o id nunca diverge da linha, e o id único garante o par único), `good_id` é um bem de `goods` e `owner_kind_id` um tipo de
## `owner_kinds`. Falha com `ECON_DATA_INVALID`, arquivo, item e campo. Nunca carrega recurso, executa nada do arquivo, lança erro nem escreve no log. Moldes: `ResourceNodeLoader` e `GatherTierLoader`.

const FORGEABLE_TABLE: String = "forgeable_goods"
const FORGEABLE_FILE: String = "forgeable_goods.json"
const ID_PREFIX: String = "forge_"
const ID_SEPARATOR: String = "__"


## O esquema da tabela (ela não cita outra: os bens e os tipos chegam prontos em `load_dir`).
static func build_schemas() -> Array[DataSchema]:
	var entries: DataSchema = DataSchema.new(FORGEABLE_TABLE, FORGEABLE_FILE)
	entries.add_field("good_id", DataSchema.FieldType.STRING)
	entries.add_field("owner_kind_id", DataSchema.FieldType.STRING)
	var schemas: Array[DataSchema] = [entries]
	return schemas


## O id que a linha deve ter: `forge_<bem>__<tipo de dono>`.
static func id_of(good_id: String, owner_kind_id: String) -> String:
	return "%s%s%s%s" % [ID_PREFIX, good_id, ID_SEPARATOR, owner_kind_id]


## Lê o arquivo de `base_dir`, valida e monta as linhas, na ordem do arquivo. `goods` e `kinds` são os bens e os tipos de dono já carregados. Sem o arquivo na pasta a lista é vazia (sucesso): o arquivo é opcional.
static func load_dir(base_dir: String, goods: Array[GoodDef], kinds: Array[OwnerKindDef]) -> LoadResult:
	if not FileAccess.file_exists(base_dir.path_join(FORGEABLE_FILE)):
		return LoadResult.new(Result.success(), [] as Array[ForgeableGoodDef])
	return _finish(DataLoader.load_all(base_dir, build_schemas()), goods, kinds)


## Mesmo caminho a partir de tabelas já em memória (id da tabela -> registros), sem tocar em disco: para testar dado inválido. Sem a tabela a lista é vazia, como sem o arquivo. `base_dir` só rotula o arquivo nas mensagens.
static func from_tables(tables: Dictionary[String, Array], base_dir: String, goods: Array[GoodDef], kinds: Array[OwnerKindDef]) -> LoadResult:
	if not tables.has(FORGEABLE_TABLE):
		return LoadResult.new(Result.success(), [] as Array[ForgeableGoodDef])
	var schemas: Array[DataSchema] = build_schemas()
	var bundle: DataBundle = DataBundle.new()
	bundle.tables[FORGEABLE_TABLE] = tables[FORGEABLE_TABLE]
	bundle.file_paths[FORGEABLE_TABLE] = base_dir.path_join(FORGEABLE_FILE)
	DataValidator.new().validate(bundle, schemas)
	return _finish(bundle, goods, kinds)


static func _finish(bundle: DataBundle, goods: Array[GoodDef], kinds: Array[OwnerKindDef]) -> LoadResult:
	_check_entries(bundle, goods, kinds)
	if not bundle.is_valid():
		return LoadResult.new(Result.failure(EconomyCodes.DATA_INVALID, bundle.describe_issues()), [] as Array[ForgeableGoodDef])
	var entries: Array[ForgeableGoodDef] = []
	for record: Dictionary in bundle.tables.get(FORGEABLE_TABLE, []):
		entries.append(ForgeableGoodDef.new(str(record["id"]), str(record["good_id"]), str(record["owner_kind_id"])))
	return LoadResult.new(Result.success(), entries)


## O que o esquema não vê, linha a linha. Campo de tipo errado já tem o problema do esquema e é pulado aqui; o item é o `id` da linha (ou `#posição` se o `id` não presta).
static func _check_entries(bundle: DataBundle, goods: Array[GoodDef], kinds: Array[OwnerKindDef]) -> void:
	if not bundle.tables.has(FORGEABLE_TABLE):
		return
	var good_ids: Array[String] = []
	for good: GoodDef in goods:
		good_ids.append(good.id)
	var kind_ids: Array[String] = []
	for kind: OwnerKindDef in kinds:
		kind_ids.append(kind.id)
	var file_path: String = bundle.file_paths[FORGEABLE_TABLE]
	var records: Array = bundle.tables[FORGEABLE_TABLE]
	for index: int in records.size():
		var record: Dictionary = records[index]
		var has_id: bool = typeof(record.get("id")) == TYPE_STRING
		var item: String = record["id"] if has_id else "#%d" % index
		var has_good: bool = typeof(record.get("good_id")) == TYPE_STRING
		var has_kind: bool = typeof(record.get("owner_kind_id")) == TYPE_STRING
		if has_good and not good_ids.has(str(record["good_id"])):
			bundle.add_issue(file_path, item, "good_id", "o bem '%s' não existe na lista de bens; esperado um de: %s" % [record["good_id"], ", ".join(good_ids)])
		if has_kind and not kind_ids.has(str(record["owner_kind_id"])):
			bundle.add_issue(file_path, item, "owner_kind_id", "o tipo de dono '%s' não existe na lista de tipos; esperado um de: %s" % [record["owner_kind_id"], ", ".join(kind_ids)])
		if has_id and has_good and has_kind and item != id_of(str(record["good_id"]), str(record["owner_kind_id"])):
			bundle.add_issue(file_path, item, "id", "o id deve ser '%s' (forge_<bem>__<tipo de dono>)" % id_of(str(record["good_id"]), str(record["owner_kind_id"])))


## Resultado do carregamento: `entries` (na ordem do arquivo) só vale se `result.ok`.
class LoadResult:
	extends RefCounted

	var result: Result
	var entries: Array[ForgeableGoodDef]

	func _init(load_result: Result, loaded_entries: Array[ForgeableGoodDef]) -> void:
		result = load_result
		entries = loaded_entries
