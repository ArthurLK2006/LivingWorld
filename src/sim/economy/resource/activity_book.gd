class_name ActivityBook
extends RefCounted
## O livro da atividade do jogador (LW-160c1; docs/modules/economy.md, 18.10): NO MÁXIMO UMA por dono do tipo `player`, com `kind` (`gather` e, desde a LW-148 T2b, `craft`; `ACTIVITY_KINDS` é o ÚNICO lugar da lista), `target_id` (o `node_id` da coleta), `started_minute`, `ends_minute`, `tier_id` e `quantity` (já calculada na partida). Vale o RELÓGIO DA SIMULAÇÃO (pausar congela; jogo fechado não avança) e nada se perde nem se duplica: a entrega só acontecerá no comando de terminar (LW-160c2); este livro só GUARDA o estado.
## Sem preço, dinheiro nem bem. O livro nasce VIRGEM (`is_pristine`) e o `serialize` devolve `{}`: a chave `activities` do save só existe para o livro que NÃO é virgem, e um jogo novo salva e entra no hash exatamente como antes (DEC-175; `save_version` segue 2). O save é um objeto `{"<owner_id>": {kind, target_id, started_minute, ends_minute, tier_id, quantity}}` (mais as chaves opcionais da `craft` e da coleta por tipo e nível, abaixo), com o ID do dono EM TEXTO, por ID crescente, só com textos e inteiros. O `load_from` confere tudo o que o livro sabe sozinho (chaves, campos, tipos, faixas e o tipo de atividade) e é TUDO OU NADA;
## o `validate` confere o livro contra o cadastro de donos e as definições (o dono existe, está aberto e é do tipo `player`; a coleta aponta um nó de `resource_nodes.json` e um patamar de `gather_tiers.json`). Duração e quantidade NÃO são conferidas contra os dados: um dado mudado entre dois builds não pode invalidar um save.

const KEY_KIND: String = "kind"
const KEY_TARGET: String = "target_id"
const KEY_STARTED: String = "started_minute"
const KEY_ENDS: String = "ends_minute"
const KEY_TIER: String = "tier_id"
const KEY_QUANTITY: String = "quantity"
## Os campos exatos de cada linha do save (na ordem do `serialize`) e, entre eles, os que são texto (os outros são inteiros).
const FIELDS: Array[String] = [KEY_KIND, KEY_TARGET, KEY_STARTED, KEY_ENDS, KEY_TIER, KEY_QUANTITY]
const TEXT_FIELDS: Array[String] = [KEY_KIND, KEY_TARGET, KEY_TIER]
## A linha `craft` (LW-148 T2b; 18.11) tem os campos da `gather` MAIS `good_id` (o bem que a conclusão destrói) e `item_def_id` (o item que a porta entrega), gravados SÓ nela: a linha `gather` NÃO ganha campo algum (byte a byte igual; um save antigo com coleta carrega). Na `craft`, `target_id` é o `recipe_id`, `quantity` são as unidades do bem a destruir (1 ou mais, sem o teto dos nós) e o `tier_id` pode ser VAZIO (o patamar que vale é o da hora da entrega, lido pelo `character`).
const KEY_GOOD: String = "good_id"
const KEY_ITEM_DEF: String = "item_def_id"
const CRAFT_FIELDS: Array[String] = [KEY_KIND, KEY_TARGET, KEY_STARTED, KEY_ENDS, KEY_TIER, KEY_QUANTITY, KEY_GOOD, KEY_ITEM_DEF]
const CRAFT_TEXT_FIELDS: Array[String] = [KEY_KIND, KEY_TARGET, KEY_TIER, KEY_GOOD, KEY_ITEM_DEF]
## A linha `gather` de um nó por TIPO e NÍVEL (contrato 18.14, R11) pode ter, além dos campos da `gather`, `tool_good_id`: a ferramenta que a partida usou, chave NOVA e OPCIONAL gravada SÓ nessa linha. A `gather` sem ferramenta (nó da forma antiga) salva e carrega como antes, byte a byte, e a `craft` NUNCA aceita a chave (cai em "o campo não existe"). Chave presente e vazia, ou que não é texto, é save inválido. O bem da chave NÃO é conferido contra os dados (um build novo pode tê-lo tirado: quem lê é o `Gathering`, que então rende sem ferramenta).
const KEY_TOOL: String = "tool_good_id"
const GATHER_TOOL_FIELDS: Array[String] = [KEY_KIND, KEY_TARGET, KEY_STARTED, KEY_ENDS, KEY_TIER, KEY_QUANTITY, KEY_TOOL]
const GATHER_TOOL_TEXT_FIELDS: Array[String] = [KEY_KIND, KEY_TARGET, KEY_TIER, KEY_TOOL]
## A linha `craft` de uma receita com SAÍDA EM BEM (contrato 18.14, R15 e R16) pode ter, além dos campos da `craft`, `output_good_id` (o bem que a conclusão cria) e `output_quantity` (quantas unidades, 1 ou mais): chaves NOVAS e OPCIONAIS, SEMPRE JUNTAS e gravadas SÓ nessa linha. Nela o `item_def_id` fica VAZIO (a receita tem o item OU o bem, nunca os dois e nunca nenhum). A `craft` de item salva e carrega como antes, byte a byte, e a `gather` NUNCA aceita as chaves (caem em "o campo não existe"). Uma sem a outra, o bem vazio, tipo errado e a quantidade menor que 1 são save inválido. O bem da chave NÃO é conferido contra os dados (um build novo pode tê-lo tirado: tolerância, como a ferramenta da coleta).
const KEY_OUTPUT_GOOD: String = "output_good_id"
const KEY_OUTPUT_QUANTITY: String = "output_quantity"
const CRAFT_OUTPUT_FIELDS: Array[String] = [KEY_KIND, KEY_TARGET, KEY_STARTED, KEY_ENDS, KEY_TIER, KEY_QUANTITY, KEY_GOOD, KEY_ITEM_DEF, KEY_OUTPUT_GOOD, KEY_OUTPUT_QUANTITY]
const CRAFT_OUTPUT_TEXT_FIELDS: Array[String] = [KEY_KIND, KEY_TARGET, KEY_TIER, KEY_GOOD, KEY_ITEM_DEF, KEY_OUTPUT_GOOD]
## Os tipos de atividade (18.10 e 18.11): `ACTIVITY_KINDS` é o ÚNICO lugar da lista.
const ACTIVITY_GATHER: String = "gather"
const ACTIVITY_CRAFT: String = "craft"
const ACTIVITY_KINDS: Array[String] = [ACTIVITY_GATHER, ACTIVITY_CRAFT]
## O id do tipo de dono que pode ter atividade (`owner_kinds.json`).
const KIND_PLAYER: String = "player"

var _rows: Dictionary[int, ActivityRow] = {}
## Os livros de fora, só para as conferências cruzadas do `validate`; sem eles o livro guarda e serializa igual.
var _owners: OwnerBook
var _definitions: EconomyDefinitions


func _init(owner_book: OwnerBook = null, economy_definitions: EconomyDefinitions = null) -> void:
	_owners = owner_book
	_definitions = economy_definitions


## A linha da atividade de um dono: o que ele faz, onde, de quando a quando (minutos de simulação), o patamar e a quantidade já calculada.
class ActivityRow:
	extends RefCounted

	var kind: String
	var target_id: String
	var started_minute: int
	var ends_minute: int
	var tier_id: String
	var quantity: int
	## Só da `craft` (vazios na `gather`): o bem a destruir e o item a entregar.
	var good_id: String
	var item_def_id: String
	## Só da `gather` de um nó por tipo e nível (vazio nas outras): a ferramenta que a partida usou; o total e as entregas da coleta se calculam por ela.
	var tool_good_id: String
	## Só da `craft` de uma receita com saída em BEM (vazio e 0 nas outras; 18.14, R16): o bem que a conclusão cria e quantas unidades. O `item_def_id` fica vazio nessa linha.
	var output_good_id: String
	var output_quantity: int

	func _init(row_kind: String = "", row_target_id: String = "", row_started_minute: int = 0, row_ends_minute: int = 0, row_tier_id: String = "", row_quantity: int = 0, row_good_id: String = "", row_item_def_id: String = "", row_tool_good_id: String = "", row_output_good_id: String = "", row_output_quantity: int = 0) -> void:
		kind = row_kind
		target_id = row_target_id
		started_minute = row_started_minute
		ends_minute = row_ends_minute
		tier_id = row_tier_id
		quantity = row_quantity
		good_id = row_good_id
		item_def_id = row_item_def_id
		tool_good_id = row_tool_good_id
		output_good_id = row_output_good_id
		output_quantity = row_output_quantity


## Virgem: ninguém tem atividade (o jogo novo, e todo jogo em que o jogador nunca coletou).
func is_pristine() -> bool:
	return _rows.is_empty()


## Os donos com atividade, por ID crescente (nunca a ordem do `Dictionary`, que muda depois de carregar um save).
func owner_ids() -> Array[int]:
	var ids: Array[int] = []
	ids.assign(_rows.keys())
	ids.sort()
	return ids


## A linha VIVA da atividade do dono (nula se não há).
func row_of(owner_id: int) -> ActivityRow:
	return _rows.get(owner_id)


func has_activity(owner_id: int) -> bool:
	return _rows.has(owner_id)


## Guarda a atividade que acabou de partir; o dono que já tem uma NÃO a troca (falso e nada muda). A conta (duração, quantidade) e a conferência dos dados são do comando da 160c2.
## `good_id` e `item_def_id` só valem na `craft` (T2b); a conta e a conferência dos dados são do comando.
## `tool_good_id` (E4-1; contrato 18.14, R11) só vale na `gather` de um nó por tipo e nível (vazio = sem ferramenta guardada, como sempre foi).
## `output_good_id` e `output_quantity` (E3-1; 18.14, R15 e R16) só valem na `craft` de uma receita com saída em BEM, SEMPRE juntos (vazio e 0 = a fabricação de item de sempre); a conferência é do comando (`Crafting.start`), e o `validate` do livro confere o que o save guardaria.
func begin(owner_id: int, kind: String, target_id: String, started_minute: int, ends_minute: int, tier_id: String, quantity: int, good_id: String = "", item_def_id: String = "", tool_good_id: String = "", output_good_id: String = "", output_quantity: int = 0) -> bool:
	if _rows.has(owner_id):
		return false
	_rows[owner_id] = ActivityRow.new(kind, target_id, started_minute, ends_minute, tier_id, quantity, good_id, item_def_id, tool_good_id, output_good_id, output_quantity)
	return true


## Apaga a atividade do dono (terminou ou foi cancelada); falso se ele não tinha.
func end(owner_id: int) -> bool:
	return _rows.erase(owner_id)


## `{}` no livro virgem; senão um objeto por dono com atividade, por ID crescente: os mesmos bytes para os mesmos dados.
func serialize() -> Dictionary:
	var data: Dictionary = {}
	for owner_id: int in owner_ids():
		var row: ActivityRow = _rows[owner_id]
		var entry: Dictionary = {KEY_KIND: row.kind, KEY_TARGET: row.target_id, KEY_STARTED: row.started_minute, KEY_ENDS: row.ends_minute, KEY_TIER: row.tier_id, KEY_QUANTITY: row.quantity}
		if row.kind == ACTIVITY_CRAFT:
			entry[KEY_GOOD] = row.good_id
			entry[KEY_ITEM_DEF] = row.item_def_id
		elif row.kind == ACTIVITY_GATHER and not row.tool_good_id.is_empty():
			entry[KEY_TOOL] = row.tool_good_id
		# As duas chaves da saída em bem saem JUNTAS e só na linha que as tem (a de item e a de coleta ficam com as chaves de sempre); numa linha de COLETA elas são gravadas de propósito, para o `validate` acusar o que o livro carrega por engano.
		if not row.output_good_id.is_empty() or row.output_quantity != 0:
			entry[KEY_OUTPUT_GOOD] = row.output_good_id
			entry[KEY_OUTPUT_QUANTITY] = row.output_quantity
		data[str(owner_id)] = entry
	return data


## Troca o estado pelo `data` (o formato de `serialize`) SE tudo conferir; senão o livro fica como estava (TUDO OU NADA: a leitura é feita num livro de rascunho). O objeto vazio é recusado: o livro virgem nem leva a chave no save.
func load_from(data: Dictionary) -> Result:
	var staged: ActivityBook = ActivityBook.new()
	var problem: String = staged._load(data)
	if not problem.is_empty():
		return Result.failure(EconomyCodes.INVALID_SAVE, "ActivityBook.load_from: %s." % problem)
	_rows = staged._rows
	return Result.success()


## As conferências do livro, uma frase por problema (o `EconomyPersistence` as chama no `validate()`, prefixo `[activity]`, e antes de trocar o estado ao carregar o save). Livro virgem: nada a conferir. Repete o que o `load_from` confere (reusa o `_load` num rascunho do próprio `serialize`) e, com os livros de fora, confere cada atividade contra o cadastro de donos e as definições.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if is_pristine():
		return problems
	var internal: String = ActivityBook.new()._load(serialize())
	if not internal.is_empty():
		problems.append(internal)
	if _owners == null or _definitions == null:
		return problems
	for owner_id: int in owner_ids():
		var problem: String = _activity_problem(owner_id)
		if not problem.is_empty():
			problems.append(problem)
	return problems


## Lê o `data` para ESTE livro e devolve o primeiro problema, uma frase (vazio se tudo confere). Chave que não é ID vem primeiro (a primeira por ordem de texto); depois as linhas, por ID crescente: o primeiro problema não depende da ordem do objeto.
func _load(data: Dictionary) -> String:
	if data.is_empty():
		return "o objeto está vazio; o livro virgem nem leva a chave"
	var ids: Array[int] = []
	var bad_keys: Array[String] = []
	for key: Variant in data.keys():
		var owner_id: int = EconomyJson.id_of_key(key)
		if owner_id == IdGenerator.NO_ID:
			bad_keys.append(str(key))
		else:
			ids.append(owner_id)
	if not bad_keys.is_empty():
		bad_keys.sort()
		return "a chave '%s' deve ser o ID inteiro canônico de um dono, de %d a %d" % [bad_keys[0], IdGenerator.FIRST_ID, IdGenerator.MAX_ID]
	ids.sort()
	for owner_id: int in ids:
		var problem: String = _read_row(owner_id, data[str(owner_id)])
		if not problem.is_empty():
			return "o dono %d: %s" % [owner_id, problem]
	return ""


## Guarda a linha do registro cru e devolve o problema dela (vazio se está certa): campos exatos, tipos e faixas.
func _read_row(owner_id: int, raw_row: Variant) -> String:
	if typeof(raw_row) != TYPE_DICTIONARY:
		return "esperado um objeto com %s" % ", ".join(FIELDS)
	var entry: Dictionary = raw_row
	# O tipo da atividade escolhe os campos EXATOS da linha (a `craft` tem dois a mais); tipo que não é texto ou é desconhecido cai na lista da `gather` e é recusado adiante. A chave opcional da ferramenta só abre a lista da `gather` com ela; na `craft` a lista é a da `craft` e a chave cai no "campo que não existe". As chaves opcionais da saída em bem (R15) só abrem a lista da `craft` com saída (basta UMA delas para abrir: a falta da outra é recusada adiante); na `gather` elas caem no "campo que não existe".
	var is_craft: bool = typeof(entry.get(KEY_KIND)) == TYPE_STRING and entry[KEY_KIND] == ACTIVITY_CRAFT
	var has_tool: bool = not is_craft and entry.has(KEY_TOOL)
	var has_output: bool = is_craft and (entry.has(KEY_OUTPUT_GOOD) or entry.has(KEY_OUTPUT_QUANTITY))
	var fields: Array[String] = FIELDS
	var text_fields: Array[String] = TEXT_FIELDS
	if has_output:
		fields = CRAFT_OUTPUT_FIELDS
		text_fields = CRAFT_OUTPUT_TEXT_FIELDS
	elif is_craft:
		fields = CRAFT_FIELDS
		text_fields = CRAFT_TEXT_FIELDS
	elif has_tool:
		fields = GATHER_TOOL_FIELDS
		text_fields = GATHER_TOOL_TEXT_FIELDS
	for key: Variant in entry.keys():
		if not fields.has(key):
			return "o campo '%s' não existe" % str(key)
	for key: String in fields:
		if not entry.has(key):
			return "falta o campo '%s'" % key
	for key: String in fields:
		if text_fields.has(key):
			if typeof(entry[key]) != TYPE_STRING:
				return "'%s' deve ser um texto" % key
		elif not EconomyJson.is_int_like(entry[key]):
			return "'%s' deve ser um inteiro" % key
	var kind: String = entry[KEY_KIND]
	var target_id: String = entry[KEY_TARGET]
	var tier_id: String = entry[KEY_TIER]
	var started_minute: int = EconomyJson.to_int(entry[KEY_STARTED])
	var ends_minute: int = EconomyJson.to_int(entry[KEY_ENDS])
	var quantity: int = EconomyJson.to_int(entry[KEY_QUANTITY])
	if not ACTIVITY_KINDS.has(kind):
		return "'%s' é '%s'; esperado um de: %s" % [KEY_KIND, kind, ", ".join(ACTIVITY_KINDS)]
	if target_id.is_empty():
		return "'%s' está vazio" % KEY_TARGET
	if tier_id.is_empty() and not is_craft:
		return "'%s' está vazio" % KEY_TIER
	var good_id: String = entry[KEY_GOOD] if is_craft else ""
	var item_def_id: String = entry[KEY_ITEM_DEF] if is_craft else ""
	var tool_good_id: String = entry[KEY_TOOL] if has_tool else ""
	var output_good_id: String = entry[KEY_OUTPUT_GOOD] if has_output else ""
	var output_quantity: int = EconomyJson.to_int(entry[KEY_OUTPUT_QUANTITY]) if has_output else 0
	if has_tool and tool_good_id.is_empty():
		return "'%s' está vazio" % KEY_TOOL
	if is_craft and good_id.is_empty():
		return "'%s' está vazio" % KEY_GOOD
	if is_craft and not has_output and item_def_id.is_empty():
		return "'%s' está vazio" % KEY_ITEM_DEF
	if has_output and output_good_id.is_empty():
		return "'%s' está vazio" % KEY_OUTPUT_GOOD
	if has_output and not item_def_id.is_empty():
		return "'%s' é '%s' numa linha com saída em bem; esperado vazio (a receita tem o item OU o bem)" % [KEY_ITEM_DEF, item_def_id]
	if started_minute < 0:
		return "'%s' é %d; esperado 0 ou mais" % [KEY_STARTED, started_minute]
	if ends_minute < started_minute:
		return "'%s' é %d; esperado %d ('%s') ou mais" % [KEY_ENDS, ends_minute, started_minute, KEY_STARTED]
	if is_craft and quantity < 1:
		return "'%s' é %d; esperado 1 ou mais" % [KEY_QUANTITY, quantity]
	if has_output and output_quantity < 1:
		return "'%s' é %d; esperado 1 ou mais" % [KEY_OUTPUT_QUANTITY, output_quantity]
	if not is_craft and (quantity < 1 or quantity > ResourceNodeLoader.MAX_UNITS):
		return "'%s' é %d; esperado de 1 a %d" % [KEY_QUANTITY, quantity, ResourceNodeLoader.MAX_UNITS]
	_rows[owner_id] = ActivityRow.new(kind, target_id, started_minute, ends_minute, tier_id, quantity, good_id, item_def_id, tool_good_id, output_good_id, output_quantity)
	return ""


## O primeiro problema da atividade do dono contra o cadastro e as definições (vazio se está certa).
func _activity_problem(owner_id: int) -> String:
	var opened: Result = _owners.check_open(owner_id)
	if not opened.ok:
		return opened.message.trim_suffix(".")
	if _owners.kind_of(owner_id) != KIND_PLAYER:
		return "o dono %d é do tipo '%s'; esperado '%s'" % [owner_id, _owners.kind_of(owner_id), KIND_PLAYER]
	var row: ActivityRow = _rows[owner_id]
	if row.kind == ACTIVITY_GATHER:
		if ResourceNodeBook.definition_in(_definitions, row.target_id) == null:
			return "o dono %d: o nó '%s' não existe em resource_nodes.json" % [owner_id, row.target_id]
		if not _has_tier(row.tier_id):
			return "o dono %d: o patamar '%s' não existe em gather_tiers.json" % [owner_id, row.tier_id]
	if row.kind == ACTIVITY_CRAFT and not _forges(KIND_PLAYER, row.good_id):
		return "o dono %d: o bem '%s' da produção não consta de forgeable_goods.json para o tipo '%s'" % [owner_id, row.good_id, KIND_PLAYER]
	return ""


## O bem consta de `forgeable_goods.json` para o tipo de dono (a mesma lista que o `ForgeGoods` confere).
func _forges(kind_id: String, good_id: String) -> bool:
	for entry: ForgeableGoodDef in _definitions.forgeable_goods:
		if entry.owner_kind_id == kind_id and entry.good_id == good_id:
			return true
	return false


func _has_tier(tier_id: String) -> bool:
	for tier: GatherTierDef in _definitions.gather_tiers:
		if tier.id == tier_id:
			return true
	return false
