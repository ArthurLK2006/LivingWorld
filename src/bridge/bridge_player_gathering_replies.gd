class_name BridgePlayerGatheringReplies
extends RefCounted
## Tipos de resposta da COLETA do JOGADOR na ponte (LW-160d2; contrato em docs/modules/bridge.md, "Coleta", e docs/modules/economy.md, 18.10). Como em `BridgePlayerEconomyReplies`, cada resposta traz um `Result` e CÓPIAS dos valores, só com campos simples, para a apresentação nunca citar tipo de `sim/`.
## Sem estado e sem regra de jogo: é o lugar dos tipos e da tabela das chaves de texto (DEC-036: a resposta traz a CHAVE, nunca o texto).

## As chaves do texto do sucesso de cada comando e a de reserva da recusa (`data/text/pt_br.json`; `tests/unit/test_bridge_player_gathering.gd` confere que todas existem).
const KEY_STARTED: String = "gather.started"
const KEY_FINISHED: String = "gather.finished"
const FALLBACK_KEY: String = "gather.failed"
## A chave de cada recusa que tem texto próprio, pelo código de quem recusou (a economia, o `world` ou a ponte). Os outros códigos (`ECON_NO_ACTIVITY`, `ECON_BAD_TIER`, `ECON_NOT_GATHERER`, os do `character`) usam `FALLBACK_KEY`.
const FAILURE_KEYS: Dictionary[String, String] = {
	EconomyCodes.TOOL_MISSING: "gather.tool_missing",
	EconomyCodes.TOOL_LEVEL_TOO_LOW: "gather.tool_level_too_low",
	EconomyCodes.NODE_EMPTY: "gather.node_empty",
	EconomyCodes.ACTIVITY_BUSY: "gather.busy",
	EconomyCodes.CAPACITY_EXCEEDED: "gather.too_heavy",
	EconomyCodes.ACTIVITY_NOT_DONE: "gather.not_done",
	InteractionService.CODE_TOO_FAR: "gather.too_far",
	BridgePlayerGathering.CODE_NO_NODE_AT_POINT: "gather.no_node",
}


## A chave do texto da recusa com o código dado (`FALLBACK_KEY` se o código não tem texto próprio).
static func failure_key(code: String) -> String:
	var key: String = FAILURE_KEYS.get(code, FALLBACK_KEY)
	return key


## `request_start_gather`: o desfecho de PARTIR a coleta. `node_id` (o nó do ponto) e `ends_minute` (o minuto de simulação em que ela termina) só valem se `result.ok`. `text_key` é SEMPRE a chave do texto a mostrar, nunca o texto:
## no sucesso, `gather.started`; na recusa, a do código (`FAILURE_KEYS`) ou a de reserva.
class StartReply:
	extends RefCounted

	var result: Result
	var node_id: String
	var ends_minute: int
	var text_key: String

	func _init(reply_result: Result, started_node_id: String = "", end_minute: int = 0) -> void:
		result = reply_result
		node_id = started_node_id
		ends_minute = end_minute
		text_key = BridgePlayerGatheringReplies.KEY_STARTED if reply_result.ok else BridgePlayerGatheringReplies.failure_key(reply_result.code)


## `request_finish_gather`: o desfecho de TERMINAR a coleta. `quantity` (o TOTAL que a coleta pôs na mochila, durante a atividade e neste pedido, já limitado pelo estoque e pelo peso; 0 se nada entrou), `delivered_now` (só o que entrou neste pedido) e `good_id` só valem se `result.ok`. `text_key` como em `StartReply`:
## no sucesso, `gather.finished`; na recusa, a do código ou a de reserva.
class FinishReply:
	extends RefCounted

	var result: Result
	var quantity: int
	var good_id: String
	var text_key: String
	var delivered_now: int

	func _init(reply_result: Result, total: int = 0, delivered_good_id: String = "", last_delivered: int = 0) -> void:
		result = reply_result
		quantity = total
		good_id = delivered_good_id
		delivered_now = last_delivered
		text_key = BridgePlayerGatheringReplies.KEY_FINISHED if reply_result.ok else BridgePlayerGatheringReplies.failure_key(reply_result.code)


## `peek_gather`: a coleta em andamento do ator, SÓ LEITURA, em cópia (sem `text_key`: é consulta, não comando). `active` falso sem atividade (e então os outros campos ficam nos valores iniciais); com atividade: o nó, o ponto dele, o bem, o minuto da partida e o do fim,
## o que falta até o fim (0 depois dele) e a quantidade que a coleta vai render. Os valores são os de `peek_activity` e `peek_resource_node` da economia, sem conta nova.
class GatherViewReply:
	extends RefCounted

	var result: Result
	var active: bool
	var node_id: String
	var poi_id: String
	var good_id: String
	var started_minute: int
	var ends_minute: int
	var remaining_minutes: int
	var quantity: int
	## Quantas unidades desta coleta JÁ entraram na mochila (0 a `quantity`; 18.10, emenda de 14/12/2026).
	var done_quantity: int = 0

	func _init(reply_result: Result, is_active: bool = false, id_of_node: String = "", id_of_poi: String = "", id_of_good: String = "", minute_started: int = 0, minute_ending: int = 0, minutes_left: int = 0, units: int = 0) -> void:
		result = reply_result
		active = is_active
		node_id = id_of_node
		poi_id = id_of_poi
		good_id = id_of_good
		started_minute = minute_started
		ends_minute = minute_ending
		remaining_minutes = minutes_left
		quantity = units


## Uma linha de `peek_gather_nodes`: o nó, o ponto dele, o bem, o estoque PROJETADO para agora, o estoque cheio e se o nó já foi aberto (falso antes do primeiro uso: mostra o estoque cheio), e o requisito de ferramenta do nó (contrato 18.14, R19; só leitura): `tool_good_id` (a forma antiga: o bem exato)
## OU `tool_kind` e `min_tool_level` (o tipo e o nível mínimo); o que o nó não usa fica vazio ou 0.
class GatherNodeEntry:
	extends RefCounted

	var node_id: String
	var poi_id: String
	var good_id: String
	var stock: int
	var max_stock: int
	var opened: bool
	var tool_kind: String
	var min_tool_level: int
	var tool_good_id: String

	func _init(id_of_node: String, id_of_poi: String, id_of_good: String, units_in_stock: int, stock_limit: int, was_opened: bool, kind_of_tool: String = "", level_of_tool: int = 0, id_of_tool_good: String = "") -> void:
		node_id = id_of_node
		poi_id = id_of_poi
		good_id = id_of_good
		stock = units_in_stock
		max_stock = stock_limit
		opened = was_opened
		tool_kind = kind_of_tool
		min_tool_level = level_of_tool
		tool_good_id = id_of_tool_good


## `peek_gather_nodes`: todos os nós de recurso, SÓ LEITURA, em cópias e por `node_id` crescente (o repasse de `peek_resource_nodes`). `nodes` só vale se `result.ok`.
class GatherNodesReply:
	extends RefCounted

	var result: Result
	var nodes: Array[GatherNodeEntry]

	func _init(reply_result: Result, node_entries: Array[GatherNodeEntry] = []) -> void:
		result = reply_result
		nodes = node_entries


## `peek_gather_skill` (LW-160e): a habilidade de coleta (`gathering`) do ator, SÓ LEITURA e em cópia (sem `text_key`: é consulta, não comando). `level`, `points` e `tier` (o id do patamar: `apprentice`, `professional` ou `master`) só valem se `result.ok`;
## ator desconhecido ou habilidade ausente: a falha do `character`.
class GatherSkillReply:
	extends RefCounted

	var result: Result
	var level: int
	var points: int
	var tier: String

	func _init(reply_result: Result, current_level: int = 0, current_points: int = 0, current_tier: String = "") -> void:
		result = reply_result
		level = current_level
		points = current_points
		tier = current_tier
