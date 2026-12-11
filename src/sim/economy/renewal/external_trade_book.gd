class_name ExternalTradeBook
extends RefCounted
## O estado e o passo da renovação comercial (`MarketRenewal`): quantas peças de cada tipo cada mercado comprou há pouco (é o que baixa o preço) e o fim do dia, que roda ANTES de o mercado recalcular os preços (depois, o bem reposto sairia mais barato que o normal). A moeda nasce no `Ledger` pelo motivo `external_trade`, e os bens, no estoque, por `external_supply`. Sem regra para o povoado nada muda e nada entra no save.

## Teto das compras lembradas: um número absurdo vindo do save não pode estourar a conta do preço.
const MAX_RECENT: int = 1000000

var _renewal: MarketRenewal
var _ledger: Ledger
var _goods: GoodsStore
var _markets: MarketBook
## `market_id` → { `item_def_id` → compras recentes (1 ou mais) }.
var _purchases: Dictionary[int, Dictionary] = {}


func _init(renewal: MarketRenewal = null, ledger: Ledger = null, goods: GoodsStore = null, markets: MarketBook = null) -> void:
	_renewal = renewal
	_ledger = ledger
	_goods = goods
	_markets = markets


func recent_purchases_of(market_id: int, item_def_id: String) -> int:
	return int(_purchases.get(market_id, {}).get(item_def_id, 0))


## Que parte do preço normal (em pontos-base) o mercado paga agora por uma peça deste tipo.
func item_factor_bp(market_id: int, item_def_id: String) -> int:
	var rule: MarketRenewal.Rule = _rule_of_market(market_id)
	if rule == null:
		return PriceMath.BASIS
	return maxi(rule.item_floor_bp, PriceMath.BASIS - rule.item_drop_bp * recent_purchases_of(market_id, item_def_id))


func note_item_bought(market_id: int, item_def_id: String) -> void:
	if _rule_of_market(market_id) == null:
		return
	var counts: Dictionary = _purchases.get(market_id, {})
	counts[item_def_id] = mini(MAX_RECENT, int(counts.get(item_def_id, 0)) + 1)
	_purchases[market_id] = counts


## O fim do dia `day` (o dia 1 é o que fecha na hora 24): as compras recentes esfriam todo dia; caixa e estoque voltam ao teto e ao piso nos dias múltiplos do período.
func close_day(day: int) -> void:
	if _markets == null or _renewal == null or _renewal.is_empty():
		return
	for market_id: int in _markets.market_ids():
		var rule: MarketRenewal.Rule = _rule_of_market(market_id)
		if rule == null:
			continue
		_recover(market_id, rule.item_recovery_per_day)
		if day % rule.period_days == 0:
			_refill_cash(market_id, rule.cash_cap)
			_restock(market_id, rule.settlement_id)


func is_pristine() -> bool:
	return _purchases.is_empty()


func serialize() -> Dictionary:
	var block: Dictionary = {}
	var market_ids: Array[int] = []
	market_ids.assign(_purchases.keys())
	market_ids.sort()
	for market_id: int in market_ids:
		var def_ids: Array[String] = []
		def_ids.assign(_purchases[market_id].keys())
		def_ids.sort()
		var ordered: Dictionary = {}
		for def_id: String in def_ids:
			ordered[def_id] = _purchases[market_id][def_id]
		block[str(market_id)] = ordered
	return block


## Tudo ou nada: com qualquer linha inválida o livro fica como estava.
# Variant: o que vem do save não é confiável; tipo e faixa são conferidos antes de usar.
func load_from(data: Dictionary) -> Result:
	var staged: Dictionary[int, Dictionary] = {}
	for key: Variant in data:
		var market_id: int = EconomyJson.id_of_key(key)
		if market_id == IdGenerator.NO_ID or typeof(data[key]) != TYPE_DICTIONARY or (data[key] as Dictionary).is_empty():
			return _invalid("a linha do mercado '%s' é inválida" % str(key))
		if _markets == null or not _markets.has_market(market_id):
			return _invalid("o mercado %d não existe" % market_id)
		var counts: Dictionary = {}
		var raw: Dictionary = data[key]
		for def_id: Variant in raw:
			if typeof(def_id) != TYPE_STRING or not EconomyJson.is_int_like(raw[def_id]) or EconomyJson.to_int(raw[def_id]) < 1 or EconomyJson.to_int(raw[def_id]) > MAX_RECENT:
				return _invalid("a contagem de '%s' no mercado %d é inválida" % [str(def_id), market_id])
			counts[str(def_id)] = EconomyJson.to_int(raw[def_id])
		# Mercado sem regra não guarda memória: com a renovação desligada o save volta a ser o de hoje.
		if _rule_of_market(market_id) != null:
			staged[market_id] = counts
	_purchases = staged
	return Result.success()


## O que não pode existir no livro (AGENTS 4.15); a carga já recusa tudo isto.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var market_ids: Array[int] = []
	market_ids.assign(_purchases.keys())
	market_ids.sort()
	for market_id: int in market_ids:
		if _rule_of_market(market_id) == null:
			problems.append("o mercado %d guarda compras sem ter regra" % market_id)
		for def_id: String in _purchases[market_id]:
			var count: int = _purchases[market_id][def_id]
			if count < 1 or count > MAX_RECENT:
				problems.append("a contagem de '%s' no mercado %d está fora da faixa (%d)" % [def_id, market_id, count])
	return problems


func _invalid(problem: String) -> Result:
	return Result.failure(EconomyCodes.INVALID_SAVE, "ExternalTradeBook.load_from: %s." % problem)


func _rule_of_market(market_id: int) -> MarketRenewal.Rule:
	if _renewal == null or _renewal.is_empty() or _markets == null or not _markets.has_market(market_id):
		return null
	return _renewal.rule_of(_markets.settlement_of(market_id))


func _recover(market_id: int, recovery: int) -> void:
	if not _purchases.has(market_id):
		return
	var counts: Dictionary = _purchases[market_id]
	for def_id: String in counts.keys():
		var left: int = int(counts[def_id]) - recovery
		if left > 0:
			counts[def_id] = left
		else:
			counts.erase(def_id)
	if counts.is_empty():
		_purchases.erase(market_id)


func _refill_cash(market_id: int, cash_cap: int) -> void:
	var missing: int = cash_cap - _ledger.balance_of(market_id)
	if missing <= 0:
		return
	var minted: Result = _ledger.mint(market_id, missing, Ledger.REASON_EXTERNAL_TRADE)
	if not minted.ok:
		push_error("ExternalTradeBook: o caixa do mercado %d não renovou: %s" % [market_id, minted.message])


## Completa até o piso o que couber na capacidade do mercado; bem que o mercado não negocia fica de fora.
func _restock(market_id: int, settlement_id: String) -> void:
	for restock: MarketRenewal.Restock in _renewal.restocks_of(settlement_id):
		if not _markets.is_traded(market_id, restock.good_id):
			continue
		var missing: int = restock.floor_quantity - _goods.quantity_of(market_id, restock.good_id)
		var weight: int = _goods.weight_per_unit(restock.good_id)
		if weight > 0:
			missing = mini(missing, IntMath.floor_div(_goods.capacity_of(market_id) - _goods.weight_of(market_id), weight))
		if missing <= 0:
			continue
		var created: Result = _goods.create(market_id, restock.good_id, missing, GoodsStore.REASON_EXTERNAL_SUPPLY)
		if not created.ok:
			push_error("ExternalTradeBook: o estoque de '%s' no mercado %d não repôs: %s" % [restock.good_id, market_id, created.message])
