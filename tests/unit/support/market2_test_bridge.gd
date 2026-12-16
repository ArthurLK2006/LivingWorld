class_name Market2TestBridge
extends SimBridge
## Uma ponte ROTEIRIZADA para os testes da tela de mercado no estilo B (`Market2Model`, `Market2Presenter`, `Market2Layout`): devolve o mercado, o jogador e as cotações que o teste manda, SEM jogo nenhum por baixo (nada de economia, relógio ou NPC).
## As cotações são PROGRESSIVAS como as do mercado de verdade: cada unidade a mais custa `step` a mais (compra) ou paga `step` a menos (venda). Uma recusa roteirizada (`refusals`, por "lado:bem") ganha o código que o teste escolher.

const MARKET_ID: int = 7
const SETTLEMENT: String = "test_settlement_a"

var cash: int = 500
var funds: int = 200
var carried_weight: int = 12
var capacity: int = 100
var step: int = 0
## Falso: a leitura do jogador falha (sem conta), como na ponte de verdade.
var player_readable: bool = true
## O que o jogador leva, por bem.
var held: Dictionary[String, int] = {}
## Recusas das cotações: "buy:bread" ou "sell:bread" → código da economia.
var refusals: Dictionary[String, String] = {}
var rows: Array[BridgeEconomyReplies.EconomyMarketRow] = []
var quotes_asked: int = 0


func _init() -> void:
	super(null, null)


## Um bem à venda no mercado: o preço de compra (`ask`), o de venda (`bid`), o estoque e a marca de falta.
func add_good(good_id: String, ask: int, bid: int, stock: int, is_in_shortage: bool = false) -> void:
	var row: BridgeEconomyReplies.EconomyMarketRow = BridgeEconomyReplies.EconomyMarketRow.new()
	row.good_id = good_id
	row.ask = ask
	row.bid = bid
	row.price = ask
	row.stock = stock
	row.is_in_shortage = is_in_shortage
	rows.append(row)


func peek_economy_markets() -> BridgeEconomyReplies.EconomyMarketsReply:
	var entry: BridgeEconomyReplies.EconomyMarketEntry = BridgeEconomyReplies.EconomyMarketEntry.new()
	entry.market_id = MARKET_ID
	entry.settlement_id = SETTLEMENT
	entry.cash = cash
	entry.rows = rows
	var listed: Array[BridgeEconomyReplies.EconomyMarketEntry] = [entry]
	return BridgeEconomyReplies.EconomyMarketsReply.new(Result.success(), listed)


func peek_player_economy(_actor_id: int) -> BridgePlayerEconomyReplies.PlayerEconomyReply:
	if not player_readable:
		return BridgePlayerEconomyReplies.PlayerEconomyReply.new(Result.failure("TEST_NO_ACCOUNT", "sem conta"))
	var goods: Array[Dictionary] = []
	for good_id: String in held:
		goods.append({"good_id": good_id, "quantity": held[good_id]})
	return BridgePlayerEconomyReplies.PlayerEconomyReply.new(Result.success(), funds, carried_weight, capacity, goods)


func peek_trade_quote(_actor_id: int, _market_id: int, good_id: String, quantity: int, side: String) -> BridgePlayerEconomyReplies.TradeQuoteReply:
	quotes_asked += 1
	var refused: String = refusals.get("%s:%s" % [side, good_id], "")
	if not refused.is_empty():
		return BridgePlayerEconomyReplies.TradeQuoteReply.new(Result.failure(refused, "recusa roteirizada"))
	var unit: int = _unit_price(good_id, side)
	var total: int = 0
	for index: int in quantity:
		total += maxi(0, unit + step * index if side == BridgePlayerEconomyReplies.SIDE_BUY else unit - step * index)
	return BridgePlayerEconomyReplies.TradeQuoteReply.new(Result.success(), quantity, total, IntMath.floor_div(total, maxi(1, quantity)), 0)


func _unit_price(good_id: String, side: String) -> int:
	for row: BridgeEconomyReplies.EconomyMarketRow in rows:
		if row.good_id == good_id:
			return row.ask if side == BridgePlayerEconomyReplies.SIDE_BUY else row.bid
	return 0
