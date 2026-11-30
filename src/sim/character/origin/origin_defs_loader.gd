class_name OriginDefsLoader
extends RefCounted
## Lê e valida data/character/origins.json pelo módulo `data` (LW-149a; docs/modules/character.md, E6; docs/fase-5/dados.md, `origins.json`). Origem: `id` (`origin_<nome>`), `name_key`, `birthplace_kind` (`field`, `city` ou `road`), `start_place_id` e `story_key`. O que o esquema não vê é conferido aqui: ao menos uma origem, o prefixo do id, textos não vazios, o tipo de nascimento dentro do vocabulário e SEM repetir entre as linhas, e o `start_place_id` entre os locais do `world` (`places`, de onde vem a `start_position`). Falha com `CHARACTER_DATA_INVALID`, arquivo, item e campo.
## Nunca executa nada do arquivo. O esquema é fechado: coluna desconhecida (bônus, kit, nível ou relação) é recusada, porque a origem é EXCLUSIVAMENTE narrativa. NÃO confere as chaves de texto contra `pt_br.json` (o `character` não lê textos; o teste de dados confere). INERTE até a LW-149b (aplicar a origem no jogo novo); mesmo padrão do `ItemDefsLoader`.

const ORIGINS_TABLE: String = "origins"
const DEFAULT_DIR: String = "res://data/character"
const ORIGINS_FILE: String = "origins.json"
const CODE_INVALID: String = "CHARACTER_DATA_INVALID"
## O id da origem é `origin_<nome>` (dados.md).
const ID_PREFIX: String = "origin_"
const KINDS: Array[String] = [OriginDef.KIND_FIELD, OriginDef.KIND_CITY, OriginDef.KIND_ROAD]


static func build_schemas() -> Array[DataSchema]:
	var origins: DataSchema = DataSchema.new(ORIGINS_TABLE, ORIGINS_FILE)
	origins.add_field("name_key", DataSchema.FieldType.STRING)
	origins.add_field("birthplace_kind", DataSchema.FieldType.STRING)
	origins.add_field("start_place_id", DataSchema.FieldType.STRING)
	origins.add_field("story_key", DataSchema.FieldType.STRING)
	var schemas: Array[DataSchema] = [origins]
	return schemas


## `places`: os locais do `world` (os que o `app` carrega em `_load_places`); o `start_place_id` de cada origem tem de estar entre eles.
static func load_dir(base_dir: String, places: Array[Place]) -> LoadResult:
	return _finish(DataLoader.load_all(base_dir, build_schemas()), places)


## Mesmo caminho a partir de tabelas já em memória (id da tabela -> registros), sem tocar em disco: para testar dado inválido. Tabela que falta vira "arquivo não encontrado", como na leitura do disco.
static func from_tables(tables: Dictionary[String, Array], base_dir: String, places: Array[Place]) -> LoadResult:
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
	return _finish(bundle, places)


static func _finish(bundle: DataBundle, places: Array[Place]) -> LoadResult:
	var positions: Dictionary[String, Vector3] = {}
	for place: Place in places:
		positions[place.id] = place.position
	_check_origins(bundle, positions)
	if not bundle.is_valid():
		return LoadResult.new(Result.failure(CODE_INVALID, bundle.describe_issues()), [])
	var origins: Array[OriginDef] = []
	for record: Dictionary in bundle.tables[ORIGINS_TABLE]:
		origins.append(OriginDef.new(record, positions[str(record["start_place_id"])]))
	return LoadResult.new(Result.success(), origins)


## O que o esquema não vê: ao menos uma origem, prefixo do id, textos não vazios, tipo de nascimento no vocabulário e sem repetir, e o local de partida entre os locais do `world` (`positions`: id do local -> posição).
static func _check_origins(bundle: DataBundle, positions: Dictionary[String, Vector3]) -> void:
	if not bundle.tables.has(ORIGINS_TABLE):
		return
	var file_path: String = bundle.file_paths[ORIGINS_TABLE]
	var records: Array = bundle.tables[ORIGINS_TABLE]
	if records.is_empty():
		bundle.add_issue(file_path, "", "", "esperada ao menos uma origem, encontradas 0")
	var kind_users: Dictionary[String, String] = {}  # tipo de nascimento -> id da primeira origem que o usa
	for record: Dictionary in records:
		var item: String = str(record.get("id", ""))
		if typeof(record.get("id")) == TYPE_STRING and (not item.begins_with(ID_PREFIX) or item.length() == ID_PREFIX.length()):
			bundle.add_issue(file_path, item, "id", "id de origem deve ser '%s<nome>'" % ID_PREFIX)
		_check_text(bundle, file_path, item, record, "name_key", "chave de texto vazia; esperado o nome de uma chave de data/text")
		_check_text(bundle, file_path, item, record, "story_key", "chave de texto vazia; esperado o nome de uma chave de data/text")
		_check_kind(bundle, file_path, item, record, kind_users)
		if typeof(record.get("start_place_id")) == TYPE_STRING and not positions.has(str(record["start_place_id"])):
			bundle.add_issue(file_path, item, "start_place_id", "o local '%s' não existe entre os locais do world; esperado o id de uma linha de data/world/places.json" % str(record["start_place_id"]))


## O tipo de nascimento: dentro do vocabulário e sem repetir entre as linhas (cada lugar de nascimento tem uma origem só). Só confere se o esquema já aceitou o campo como texto.
static func _check_kind(bundle: DataBundle, file_path: String, item: String, record: Dictionary, kind_users: Dictionary[String, String]) -> void:
	if typeof(record.get("birthplace_kind")) != TYPE_STRING:
		return
	var kind: String = str(record["birthplace_kind"])
	if not KINDS.has(kind):
		bundle.add_issue(file_path, item, "birthplace_kind", "valor '%s' inválido; esperado um destes: %s" % [kind, ", ".join(KINDS)])
	elif kind_users.has(kind):
		bundle.add_issue(file_path, item, "birthplace_kind", "tipo de nascimento '%s' repetido: já é da origem '%s'; cada lugar de nascimento tem uma origem só" % [kind, kind_users[kind]])
	else:
		kind_users[kind] = item


## Texto não vazio: só confere se o esquema já aceitou o campo como texto.
static func _check_text(bundle: DataBundle, file_path: String, item: String, record: Dictionary, field: String, message: String) -> void:
	if typeof(record.get(field)) == TYPE_STRING and str(record[field]).strip_edges().is_empty():
		bundle.add_issue(file_path, item, field, message)


## Resultado do carregamento: `origins` (na ordem do arquivo) só vale se `result.ok` (mesmo padrão dos outros carregadores).
class LoadResult:
	extends RefCounted

	var result: Result
	var origins: Array[OriginDef]

	func _init(load_result: Result, loaded_origins: Array[OriginDef]) -> void:
		result = load_result
		origins = loaded_origins
