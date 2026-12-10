class_name ServiceHoursLoader
extends RefCounted
## Lê e valida data/economy/service_hours.json pelo módulo `data` (economia, seção 6; docs/economy/dados.md): as horas de serviço dos postos, uma linha por JANELA (`id`, `occupation_id`, `from_hour` de 0 a 23 e `to_hour` de 1 a 24, exclusivo, com `from_hour` menor que `to_hour`);
## um ofício com várias linhas tem várias janelas. O arquivo é OPCIONAL: sem ele (ou com a tabela vazia) nenhum ofício tem janela e todo posto paga toda hora, como antes. O que o esquema não vê é conferido aqui: texto em branco e o início antes do fim. Falha com `ECON_DATA_INVALID`,
## arquivo, item e campo. Nunca carrega recurso nem executa nada do arquivo. O arquivo é OPCIONAL (nos dados oficiais ele existe): esta classe só lê.

const HOURS_TABLE: String = "service_hours"
const HOURS_FILE: String = "service_hours.json"


static func build_schemas() -> Array[DataSchema]:
	var hours: DataSchema = DataSchema.new(HOURS_TABLE, HOURS_FILE)
	hours.add_field("occupation_id", DataSchema.FieldType.STRING)
	hours.add_field("from_hour", DataSchema.FieldType.INT).set_range(0, SimClock.HOURS_PER_DAY - 1)
	hours.add_field("to_hour", DataSchema.FieldType.INT).set_range(1, SimClock.HOURS_PER_DAY)
	return [hours]


## Sem o arquivo na pasta não há janela (tabela vazia, sucesso): o arquivo é opcional.
static func load_dir(base_dir: String = GoodsLoader.DEFAULT_DIR) -> LoadResult:
	if not FileAccess.file_exists(base_dir.path_join(HOURS_FILE)):
		return LoadResult.new(Result.success(), ServiceHours.new())
	return _finish(DataLoader.load_all(base_dir, build_schemas()))


## Mesmo caminho a partir de tabelas já em memória (id da tabela -> registros), sem tocar em disco: para testar dado inválido.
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
	_check_rows(bundle)
	if not bundle.is_valid():
		return LoadResult.new(Result.failure(EconomyCodes.DATA_INVALID, bundle.describe_issues()), ServiceHours.new())
	var windows: Array[ServiceHours.ServiceWindow] = []
	for record: Dictionary in bundle.tables.get(HOURS_TABLE, []):
		windows.append(ServiceHours.ServiceWindow.new(str(record["occupation_id"]), record["from_hour"], record["to_hour"]))
	return LoadResult.new(Result.success(), ServiceHours.new(windows))


## O que o esquema não vê, linha a linha: texto em branco e o início antes do fim. Campo de tipo errado já tem o problema do esquema e é pulado aqui; o item é o `id` da linha (ou `#posição` se o `id` não presta).
static func _check_rows(bundle: DataBundle) -> void:
	if not bundle.tables.has(HOURS_TABLE):
		return
	var file_path: String = bundle.file_paths[HOURS_TABLE]
	var records: Array = bundle.tables[HOURS_TABLE]
	for index: int in records.size():
		var record: Dictionary = records[index]
		var item: String = record["id"] if typeof(record.get("id")) == TYPE_STRING else "#%d" % index
		if typeof(record.get("occupation_id")) == TYPE_STRING and str(record["occupation_id"]).strip_edges().is_empty():
			bundle.add_issue(file_path, item, "occupation_id", "o texto está em branco; esperado o id de um ofício")
		if typeof(record.get("from_hour")) != TYPE_INT or typeof(record.get("to_hour")) != TYPE_INT:
			continue
		var from_hour: int = record["from_hour"]
		var to_hour: int = record["to_hour"]
		if to_hour <= from_hour:
			bundle.add_issue(file_path, item, "to_hour", "a hora final %d não é maior que a inicial %d; esperado from_hour menor que to_hour" % [to_hour, from_hour])


## Resultado do carregamento: `hours` só vale se `result.ok` (recusado, vem vazio).
class LoadResult:
	extends RefCounted

	var result: Result
	var hours: ServiceHours

	func _init(load_result: Result, loaded_hours: ServiceHours) -> void:
		result = load_result
		hours = loaded_hours
