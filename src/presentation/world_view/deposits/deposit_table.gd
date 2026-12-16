class_name DepositTable
extends RefCounted
## Tabela de apresentação das jazidas (data/presentation/deposit_models.json): qual modelo 3D cada ponto de coleta mostra no mundo, e o registro de cada modelo (caminho, bytes,
## SHA-256 e triângulos) que a regra dos ativos (tests/unit/test_deposit_assets.gd) confere contra o arquivo. Só apresentação: a posição do ponto vem da ponte, nada daqui entra
## na simulação nem no save. Não usa src/data (o DataLoader exige um `id` por registro). Só dados simples: nunca carrega recurso nem executa nada do arquivo.

const DEFAULT_PATH: String = "res://data/presentation/deposit_models.json"
const MODEL_DIR: String = "res://assets/world/jazidas/"
const MODEL_EXTENSION: String = "glb"
const VERSION: int = 1
## Teto de triângulos por modelo de jazida [HIP]; o teste dos ativos mede a malha real contra ele.
const MAX_TRIANGLES: int = 1000
const SHA256_LENGTH: int = 64
const CODE_INVALID: String = "DEPOSIT_TABLE_INVALID"
const KEY_VERSION: String = "version"
const KEY_MODELS: String = "models"
const KEY_DEPOSITS: String = "deposits"
const ROOT_FIELDS: Array[String] = [KEY_VERSION, KEY_MODELS, KEY_DEPOSITS]
const MODEL_FIELDS: Array[String] = ["id", "path", "bytes", "sha256", "triangles"]
const DEPOSIT_FIELDS: Array[String] = ["poi_id", "model"]


## Um modelo registrado: o arquivo, o tamanho e o SHA-256 que ele deve ter e quantos triângulos tem.
class Model:
	extends RefCounted

	var id: String = ""
	var path: String = ""
	var bytes: int = 0
	var sha256: String = ""
	var triangles: int = 0


## Uma linha da tabela: o ponto de coleta e o modelo que o representa.
class Deposit:
	extends RefCounted

	var poi_id: String = ""
	var model_id: String = ""


class LoadResult:
	extends RefCounted

	var result: Result = Result.success()
	var models: Dictionary[String, Model] = {}
	var deposits: Array[Deposit] = []


## Lê o arquivo. Qualquer problema vira falha com o arquivo e o motivo, e nenhuma linha (listas vazias).
static func from_file(path: String = DEFAULT_PATH) -> LoadResult:
	if not FileAccess.file_exists(path):
		return _failure(LoadResult.new(), path, "arquivo não encontrado")
	var text: String = FileAccess.get_file_as_string(path)
	var open_error: Error = FileAccess.get_open_error()
	if open_error != OK:
		return _failure(LoadResult.new(), path, "não foi possível ler o arquivo (erro %d)" % open_error)
	return parse(text, path)


## Lê e valida o texto; `source` só nomeia a origem nas mensagens.
static func parse(text: String, source: String) -> LoadResult:
	var outcome: LoadResult = LoadResult.new()
	var parser: JSON = JSON.new()
	if parser.parse(text) != OK:
		return _failure(outcome, source, "JSON inválido (linha %d): %s" % [parser.get_error_line(), parser.get_error_message()])
	# Variant é inevitável aqui: é a fronteira com o JSON, conferida logo abaixo.
	var data: Variant = parser.data
	var problem: String = _record_problem(data, ROOT_FIELDS, "o arquivo")
	if problem.is_empty():
		problem = _read_root(outcome, data)
	return outcome if problem.is_empty() else _failure(outcome, source, problem)


static func _failure(outcome: LoadResult, source: String, message: String) -> LoadResult:
	outcome.models.clear()
	outcome.deposits.clear()
	outcome.result = Result.failure(CODE_INVALID, "%s: %s." % [source, message])
	return outcome


static func _read_root(outcome: LoadResult, root: Dictionary) -> String:
	if not _is_whole(root[KEY_VERSION]) or int(root[KEY_VERSION]) != VERSION:
		return "'%s' deve ser %d" % [KEY_VERSION, VERSION]
	for key: String in [KEY_MODELS, KEY_DEPOSITS]:
		if typeof(root[key]) != TYPE_ARRAY:
			return "'%s' deve ser uma lista" % key
	var models: Array = root[KEY_MODELS]
	for index: int in models.size():
		var problem: String = _read_model(outcome, models[index], "models[%d]" % index)
		if not problem.is_empty():
			return problem
	var deposits: Array = root[KEY_DEPOSITS]
	for index: int in deposits.size():
		var problem: String = _read_deposit(outcome, deposits[index], "deposits[%d]" % index)
		if not problem.is_empty():
			return problem
	return ""


static func _read_model(outcome: LoadResult, row: Variant, where: String) -> String:
	var problem: String = _record_problem(row, MODEL_FIELDS, where)
	if not problem.is_empty():
		return problem
	var record: Dictionary = row
	for field_name: String in ["id", "path", "sha256"]:
		if typeof(record[field_name]) != TYPE_STRING or str(record[field_name]).is_empty():
			return "%s: '%s' deve ser um texto não vazio" % [where, field_name]
	for field_name: String in ["bytes", "triangles"]:
		if not _is_whole(record[field_name]) or int(record[field_name]) < 1:
			return "%s: '%s' deve ser um inteiro positivo" % [where, field_name]
	var model: Model = Model.new()
	model.id = str(record["id"])
	model.path = str(record["path"])
	model.bytes = int(record["bytes"])
	model.sha256 = str(record["sha256"])
	model.triangles = int(record["triangles"])
	if outcome.models.has(model.id):
		return "%s: id '%s' repetido" % [where, model.id]
	if not model.path.begins_with(MODEL_DIR) or model.path.get_extension() != MODEL_EXTENSION:
		return "%s: 'path' deve ficar em %s e terminar em .%s" % [where, MODEL_DIR, MODEL_EXTENSION]
	if model.sha256.length() != SHA256_LENGTH:
		return "%s: 'sha256' deve ter %d caracteres" % [where, SHA256_LENGTH]
	if model.triangles > MAX_TRIANGLES:
		return "%s: 'triangles' = %d passa do teto de %d" % [where, model.triangles, MAX_TRIANGLES]
	outcome.models[model.id] = model
	return ""


static func _read_deposit(outcome: LoadResult, row: Variant, where: String) -> String:
	var problem: String = _record_problem(row, DEPOSIT_FIELDS, where)
	if not problem.is_empty():
		return problem
	var record: Dictionary = row
	for field_name: String in DEPOSIT_FIELDS:
		if typeof(record[field_name]) != TYPE_STRING or str(record[field_name]).is_empty():
			return "%s: '%s' deve ser um texto não vazio" % [where, field_name]
	var deposit: Deposit = Deposit.new()
	deposit.poi_id = str(record["poi_id"])
	deposit.model_id = str(record["model"])
	if not outcome.models.has(deposit.model_id):
		return "%s: o modelo '%s' não está em '%s'" % [where, deposit.model_id, KEY_MODELS]
	for earlier: Deposit in outcome.deposits:
		if earlier.poi_id == deposit.poi_id:
			return "%s: ponto '%s' repetido" % [where, deposit.poi_id]
	outcome.deposits.append(deposit)
	return ""


## O problema de um objeto (vazio se está certo): tem de ser objeto, ter todos os campos e nenhum a mais.
static func _record_problem(row: Variant, fields: Array[String], where: String) -> String:
	if typeof(row) != TYPE_DICTIONARY:
		return "%s deve ser um objeto" % where
	var record: Dictionary = row
	for field_name: String in fields:
		if not record.has(field_name):
			return "%s: campo '%s' ausente" % [where, field_name]
	for key: Variant in record:
		if not fields.has(str(key)):
			return "%s: campo desconhecido '%s'" % [where, str(key)]
	return ""


## Inteiro de verdade (o JSON do Godot entrega números como float).
static func _is_whole(raw: Variant) -> bool:
	return (typeof(raw) == TYPE_INT or typeof(raw) == TYPE_FLOAT) and float(raw) == floorf(float(raw))
