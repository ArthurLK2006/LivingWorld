class_name ResourceNodeBook
extends RefCounted
## O livro dos nós de recurso do jogador (LW-160b2; docs/modules/economy.md, 18.10): por nó JÁ ABERTO, o dono (`owner_id`, do tipo `resource_node`; o estoque do nó é o inventário dele no `GoodsStore`) e o `last_regrow_minute`, de onde a regeneração preguiçosa conta (`RegrowthRule`). O nó só entra aqui no PRIMEIRO USO (`ResourceNodes.open_if_needed`), então o livro de um jogo novo é VIRGEM (`is_pristine`) e o `serialize` devolve `{}`:
## a chave `resource_nodes` do save só existe para o livro que NÃO é virgem, e um jogo novo salva e entra no hash exatamente como antes (DEC-175). Sem preço, dinheiro nem cópia de estoque. Tempo em minutos de simulação; nunca sorteia nem olha o relógio. O save é um objeto `{node_id: {"owner_id": n, "last_regrow_minute": m}}`, por `node_id` crescente, só com inteiros. O `load_from` confere tudo o que o livro sabe sozinho (tipos, campos, faixas, chave e dono sem repetição) e é TUDO OU NADA;
## o `validate` confere o livro contra as definições, o cadastro de donos e o estoque (cada nó consta de `resource_nodes.json`, o dono existe, está aberto e é do tipo `resource_node`, o estoque vai de 0 a `max_stock`).

const KEY_OWNER: String = "owner_id"
const KEY_LAST: String = "last_regrow_minute"
## O id do tipo de dono do nó (`owner_kinds.json`; 18.10): só inventário (peso grande em dados), saldo inicial 0.
const KIND_NODE: String = "resource_node"

var _rows: Dictionary[String, ResourceNodeRow] = {}
## Os livros de fora, só para as conferências cruzadas do `validate`; sem eles o livro guarda e serializa igual.
var _owners: OwnerBook
var _store: GoodsStore
var _definitions: EconomyDefinitions


func _init(owner_book: OwnerBook = null, goods_store: GoodsStore = null, economy_definitions: EconomyDefinitions = null) -> void:
	_owners = owner_book
	_store = goods_store
	_definitions = economy_definitions


## A linha de um nó aberto: o dono e o minuto de onde a regeneração conta.
class ResourceNodeRow:
	extends RefCounted

	var owner_id: int
	var last_regrow_minute: int

	func _init(row_owner_id: int = IdGenerator.NO_ID, row_last_regrow_minute: int = 0) -> void:
		owner_id = row_owner_id
		last_regrow_minute = row_last_regrow_minute


## A definição do nó em `resource_nodes.json` (nula se o arquivo não o tem).
static func definition_in(definitions: EconomyDefinitions, node_id: String) -> ResourceNodeDef:
	for node: ResourceNodeDef in definitions.resource_nodes:
		if node.id == node_id:
			return node
	return null


## Virgem: nenhum nó foi aberto ainda (o jogo novo, e todo jogo em que o jogador nunca usou um nó).
func is_pristine() -> bool:
	return _rows.is_empty()


## Os nós abertos, por `node_id` crescente (nunca a ordem do `Dictionary`, que muda depois de carregar um save).
func node_ids() -> Array[String]:
	var ids: Array[String] = []
	ids.assign(_rows.keys())
	ids.sort()
	return ids


## A linha VIVA do nó (nula se ele ainda não foi aberto).
func row_of(node_id: String) -> ResourceNodeRow:
	return _rows.get(node_id)


## Guarda a linha do nó que acabou de abrir; nó já aberto NÃO é reaberto (falso e nada muda).
func add(node_id: String, owner_id: int, last_regrow_minute: int) -> bool:
	if _rows.has(node_id):
		return false
	_rows[node_id] = ResourceNodeRow.new(owner_id, last_regrow_minute)
	return true


func set_last_regrow_minute(node_id: String, minute: int) -> bool:
	if not _rows.has(node_id):
		return false
	_rows[node_id].last_regrow_minute = minute
	return true


## `{}` no livro virgem; senão um objeto por nó aberto, por `node_id` crescente: os mesmos bytes para os mesmos dados.
func serialize() -> Dictionary:
	var data: Dictionary = {}
	for node_id: String in node_ids():
		data[node_id] = {KEY_OWNER: _rows[node_id].owner_id, KEY_LAST: _rows[node_id].last_regrow_minute}
	return data


## Troca o estado pelo `data` (o formato de `serialize`) SE tudo conferir; senão o livro fica como estava (TUDO OU NADA: a leitura é feita num livro de rascunho). O objeto vazio é recusado: o livro virgem nem leva a chave no save.
func load_from(data: Dictionary) -> Result:
	var staged: ResourceNodeBook = ResourceNodeBook.new()
	var problem: String = staged._load(data)
	if not problem.is_empty():
		return Result.failure(EconomyCodes.INVALID_SAVE, "ResourceNodeBook.load_from: %s." % problem)
	_rows = staged._rows
	return Result.success()


## As conferências do livro, uma frase por problema (o `EconomyPersistence` as chama no `validate()`, prefixo `[resource_node]`, e antes de trocar o estado ao carregar o save). Livro virgem: nada a conferir. Repete o que o `load_from` confere (reusa o `_load` num rascunho do próprio `serialize`) e, com os livros de fora, confere cada nó contra as definições, o dono (existe, aberto, tipo `resource_node`) e o estoque (0 a `max_stock`).
func validate() -> Array[String]:
	var problems: Array[String] = []
	if is_pristine():
		return problems
	var internal: String = ResourceNodeBook.new()._load(serialize())
	if not internal.is_empty():
		problems.append(internal)
	if _owners == null or _store == null or _definitions == null:
		return problems
	for node_id: String in node_ids():
		var problem: String = _node_problem(node_id)
		if not problem.is_empty():
			problems.append(problem)
	return problems


## Lê o `data` para ESTE livro e devolve o primeiro problema, uma frase (vazio se tudo confere). Os nós são lidos por `node_id` crescente: o primeiro problema não depende da ordem do objeto.
func _load(data: Dictionary) -> String:
	if data.is_empty():
		return "o objeto está vazio; o livro virgem nem leva a chave"
	var names: Array[String] = []
	for key: Variant in data.keys():
		if typeof(key) != TYPE_STRING or (key as String).is_empty():
			return "a chave de cada nó deve ser um texto não vazio"
		names.append(key as String)
	names.sort()
	var owners: Dictionary[int, String] = {}
	for node_id: String in names:
		var problem: String = _read_row(node_id, data[node_id], owners)
		if not problem.is_empty():
			return "o nó '%s': %s" % [node_id, problem]
	return ""


## Guarda a linha do registro cru e devolve o problema dela (vazio se está certa): campos exatos, tipos, faixas e um dono para um só nó.
func _read_row(node_id: String, raw_row: Variant, owners: Dictionary[int, String]) -> String:
	if typeof(raw_row) != TYPE_DICTIONARY:
		return "esperado um objeto com '%s' e '%s'" % [KEY_OWNER, KEY_LAST]
	var entry: Dictionary = raw_row
	for key: Variant in entry.keys():
		if not [KEY_OWNER, KEY_LAST].has(key):
			return "o campo '%s' não existe" % str(key)
	for key: String in [KEY_OWNER, KEY_LAST]:
		if not entry.has(key):
			return "falta o campo '%s'" % key
		if not EconomyJson.is_int_like(entry[key]):
			return "'%s' deve ser um inteiro" % key
	var owner_id: int = EconomyJson.to_int(entry[KEY_OWNER])
	var last_regrow_minute: int = EconomyJson.to_int(entry[KEY_LAST])
	if owner_id < IdGenerator.FIRST_ID or owner_id > IdGenerator.MAX_ID:
		return "'%s' é %d; esperado de %d a %d" % [KEY_OWNER, owner_id, IdGenerator.FIRST_ID, IdGenerator.MAX_ID]
	if last_regrow_minute < 0:
		return "'%s' é %d; esperado 0 ou mais" % [KEY_LAST, last_regrow_minute]
	if owners.has(owner_id):
		return "o dono %d já é do nó '%s'" % [owner_id, owners[owner_id]]
	owners[owner_id] = node_id
	_rows[node_id] = ResourceNodeRow.new(owner_id, last_regrow_minute)
	return ""


## O primeiro problema do nó contra as definições e os livros de fora (vazio se está certo).
func _node_problem(node_id: String) -> String:
	var node: ResourceNodeDef = ResourceNodeBook.definition_in(_definitions, node_id)
	if node == null:
		return "o nó '%s' não existe em resource_nodes.json" % node_id
	var owner_id: int = _rows[node_id].owner_id
	var opened: Result = _owners.check_open(owner_id)
	if not opened.ok:
		return "o nó '%s': %s" % [node_id, opened.message.trim_suffix(".")]
	if _owners.kind_of(owner_id) != KIND_NODE:
		return "o nó '%s': o dono %d é do tipo '%s'; esperado '%s'" % [node_id, owner_id, _owners.kind_of(owner_id), KIND_NODE]
	var stock: int = _store.quantity_of(owner_id, node.good_id)
	if stock < 0 or stock > node.max_stock:
		return "o nó '%s': o estoque é %d de '%s'; esperado de 0 a %d (max_stock)" % [node_id, stock, node.good_id, node.max_stock]
	return ""
