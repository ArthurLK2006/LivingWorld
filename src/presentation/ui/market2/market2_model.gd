class_name Market2Model
extends RefCounted
## Os DADOS da tela de mercado no estilo B (UI-B4): as linhas dos bens, o dinheiro e o peso do jogador, o caixa do mercado e a conta de cada pedido ANTES de apertar. Sem nó e sem texto. Aproveita o `MarketViewModel` (preço, estoque, o que o jogador leva) sem mudar nada nele
## e soma o que a ponte já devolve: o caixa e o povoado do mercado (`peek_economy_markets`) e as COTAÇÕES (`peek_trade_quote`, a mesma conta de `request_trade` sem executar). O modelo NÃO decide nada de jogo: a recusa final é sempre da ponte, na resposta de `request_trade`;
## os avisos daqui só adiantam o que as cotações e os números lidos já mostram (MERCADO_2, seção 4), na ordem da tabela de lá. Falhou a leitura? Fica VAZIO e inválido: nenhum número velho aparece como atual. Quem decide QUANDO atualizar é a tela.

const SIDE_BUY: String = BridgePlayerEconomyReplies.SIDE_BUY
const SIDE_SELL: String = BridgePlayerEconomyReplies.SIDE_SELL
## O "Máx." procura a maior quantidade sem aviso entre 1 e este valor, só com cotações (MERCADO_2, seção 4).
const MAX_SEARCH: int = 50
## Os avisos que a tela calcula com os números lidos; os da recusa da cotação vêm de `PlayerTradeReply.FAILURE_KEYS`.
const KEY_NO_FUNDS: String = "economy.trade.no_funds"
const KEY_NO_GOODS: String = "economy.trade.no_goods"
const KEY_MARKET_NO_FUNDS: String = "economy.trade.market_no_funds"
const KEY_MARKET_FULL: String = "economy.trade.market_full"


## Uma linha de bem do mercado: o preço da UNIDADE para comprar (`ask`), o estoque e a marca de falta, quanto o jogador leva e, se leva, o que recebe por UMA unidade (a cotação de venda, não o `bid` da linha). Quando o mercado não paga nem por uma, `receive` é 0 e `refusal` guarda a chave do aviso.
class Line:
	extends RefCounted

	var good_id: String
	var ask: int
	var stock: int
	var is_in_shortage: bool
	var owned: int
	var receive: int = 0
	var refusal: String = ""

	func _init(row_good_id: String, row_ask: int, row_stock: int, row_is_in_shortage: bool, row_owned: int) -> void:
		good_id = row_good_id
		ask = row_ask
		stock = row_stock
		is_in_shortage = row_is_in_shortage
		owned = row_owned


## A conta de um pedido: `quoted` diz se a cotação deu certo; `total`, `average` (o total por unidade, para baixo) e `funds_after` (o dinheiro do jogador depois) só valem então; `warning_key` é a chave do aviso ("" = nenhum).
class Verdict:
	extends RefCounted

	var quoted: bool = false
	var total: int = 0
	var average: int = 0
	var funds_after: int = 0
	var warning_key: String = ""

	## O pedido pode ser enviado: a cotação deu certo e nenhum aviso o barra.
	func is_clear() -> bool:
		return quoted and warning_key.is_empty()


var _base: MarketViewModel = MarketViewModel.new()
var _bridge: SimBridge
var _actor_id: int = IdGenerator.NO_ID
var _market_id: int = IdGenerator.NO_ID
var _cash: int = 0
var _settlement_id: String = ""
var _owned: Dictionary[String, int] = {}
var _lines: Array[Line] = []


## Refaz o modelo inteiro (nunca soma à leitura anterior). Falso, com o modelo vazio, se a ponte é nula ou se qualquer leitura falha (sem jogo, sem economia, mercado que não existe, ator sem conta).
func refresh(bridge: SimBridge, actor_id: int, market_id: int) -> bool:
	_clear()
	if not _base.refresh(bridge, actor_id, market_id):
		return false
	var entry: BridgeEconomyReplies.EconomyMarketEntry = _entry_of(bridge.peek_economy_markets(), market_id)
	if entry == null:
		_base = MarketViewModel.new()
		return false
	_bridge = bridge
	_actor_id = actor_id
	_market_id = market_id
	_cash = entry.cash
	_settlement_id = entry.settlement_id
	for row: MarketViewModel.Row in _base.rows():
		_owned[row.good_id] = row.owned
	for row: MarketViewModel.Row in _base.rows():
		_lines.append(_line_of(row))
	return true


func is_valid() -> bool:
	return _bridge != null and _base.is_valid()


## O dinheiro do jogador, o peso que ele leva e a capacidade (copiados da ponte).
func funds() -> int:
	return _base.funds()


func weight() -> int:
	return _base.weight()


func capacity() -> int:
	return _base.capacity()


## O dinheiro que o mercado tem em caixa.
func cash() -> int:
	return _cash


## O povoado do mercado (a tela troca por nome); vazio se o modelo é inválido.
func settlement_id() -> String:
	return _settlement_id


## As linhas por `good_id` crescente, numa cópia da lista; vazia se o modelo é inválido.
func lines() -> Array[Line]:
	return _lines.duplicate()


## A linha do bem, ou nula se o mercado não o tem.
func line_of(good_id: String) -> Line:
	for line: Line in _lines:
		if line.good_id == good_id:
			return line
	return null


## A conta do pedido de `quantity` unidades de `good_id` (`SIDE_BUY` ou `SIDE_SELL`). Ordem dos avisos: a recusa da cotação (proibido, sem estoque, mercado cheio); comprando, sem dinheiro; vendendo, mercado sem caixa e depois o que o jogador não leva.
## O peso não entra: a ponte não informa o peso de cada bem (pedido U2); quem barra o peso demais é o pedido, com a frase da resposta.
func verdict(good_id: String, quantity: int, side: String) -> Verdict:
	var made: Verdict = Verdict.new()
	made.funds_after = _base.funds()
	if not is_valid():
		return made
	var reply: BridgePlayerEconomyReplies.TradeQuoteReply = _bridge.peek_trade_quote(_actor_id, _market_id, good_id, quantity, side)
	if not reply.result.ok:
		made.warning_key = BridgePlayerEconomyReplies.PlayerTradeReply.FAILURE_KEYS.get(reply.result.code, BridgePlayerEconomyReplies.PlayerTradeReply.FALLBACK_KEY)
		return made
	made.quoted = true
	made.total = reply.total
	made.average = reply.average_price
	if side == SIDE_BUY:
		made.funds_after = _base.funds() - reply.total
		if reply.total > _base.funds():
			made.warning_key = KEY_NO_FUNDS
	else:
		made.funds_after = _base.funds() + reply.total
		if reply.total > _cash:
			made.warning_key = KEY_MARKET_NO_FUNDS
		elif quantity > int(_owned.get(good_id, 0)):
			made.warning_key = KEY_NO_GOODS
	return made


## A maior quantidade de 1 a `MAX_SEARCH` cujo pedido sai sem aviso, só com cotações (uma por quantidade, parando na primeira com aviso). Se nem 1 sai, devolve 1 (o aviso aparece na barra).
func max_quantity(good_id: String, side: String) -> int:
	var best: int = 1
	for quantity: int in range(1, MAX_SEARCH + 1):
		if not verdict(good_id, quantity, side).is_clear():
			break
		best = quantity
	return best


func _line_of(row: MarketViewModel.Row) -> Line:
	var made: Line = Line.new(row.good_id, row.ask, row.stock, row.is_in_shortage, row.owned)
	if row.owned > 0:
		var unit: Verdict = verdict(row.good_id, 1, SIDE_SELL)
		if unit.is_clear():
			made.receive = unit.total
		else:
			made.refusal = unit.warning_key if not unit.warning_key.is_empty() else KEY_MARKET_FULL
	return made


func _clear() -> void:
	_base = MarketViewModel.new()
	_bridge = null
	_actor_id = IdGenerator.NO_ID
	_market_id = IdGenerator.NO_ID
	_cash = 0
	_settlement_id = ""
	_owned.clear()
	_lines.clear()


static func _entry_of(reply: BridgeEconomyReplies.EconomyMarketsReply, market_id: int) -> BridgeEconomyReplies.EconomyMarketEntry:
	if reply.result.ok:
		for entry: BridgeEconomyReplies.EconomyMarketEntry in reply.markets:
			if entry.market_id == market_id:
				return entry
	return null
