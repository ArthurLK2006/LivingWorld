class_name MarketRefill
extends RefCounted
## O passo da renovação (`MarketRenewal`), no fim do dia e ANTES de o mercado recalcular os preços (depois, o bem reposto sairia mais barato que o normal). Nos dias múltiplos do período, o mercado com regra volta ao teto de caixa (a moeda nasce no `Ledger` pelo motivo `external_trade`) e aos pisos de estoque (os bens nascem por `external_supply`, até onde a capacidade deixa). Acima do teto ou do piso nada se tira. Sem estado próprio: nada novo no save.


## O dia `day` é o que fecha (o dia 1 é o que fecha na hora 24).
static func run(state: EconomyState, day: int) -> void:
	var renewal: MarketRenewal = state.definitions.market_renewal
	if renewal == null or renewal.is_empty():
		return
	for market_id: int in state.markets.market_ids():
		var rule: MarketRenewal.Rule = renewal.rule_of(state.markets.settlement_of(market_id))
		if rule == null or day % rule.period_days != 0:
			continue
		_refill_cash(state.ledger, market_id, rule.cash_cap)
		_restock(state, market_id, renewal.restocks_of(rule.settlement_id))


static func _refill_cash(ledger: Ledger, market_id: int, cash_cap: int) -> void:
	var missing: int = cash_cap - ledger.balance_of(market_id)
	if missing <= 0:
		return
	var minted: Result = ledger.mint(market_id, missing, Ledger.REASON_EXTERNAL_TRADE)
	if not minted.ok:
		push_error("MarketRefill: o caixa do mercado %d não renovou: %s" % [market_id, minted.message])


## Completa até o piso o que couber na capacidade do mercado; bem que o mercado não negocia fica de fora.
static func _restock(state: EconomyState, market_id: int, restocks: Array[MarketRenewal.Restock]) -> void:
	for restock: MarketRenewal.Restock in restocks:
		if not state.markets.is_traded(market_id, restock.good_id):
			continue
		var missing: int = restock.floor_quantity - state.goods.quantity_of(market_id, restock.good_id)
		var weight: int = state.goods.weight_per_unit(restock.good_id)
		if weight > 0:
			missing = mini(missing, IntMath.floor_div(state.goods.capacity_of(market_id) - state.goods.weight_of(market_id), weight))
		if missing <= 0:
			continue
		var created: Result = state.goods.create(market_id, restock.good_id, missing, GoodsStore.REASON_EXTERNAL_SUPPLY)
		if not created.ok:
			push_error("MarketRefill: o estoque de '%s' no mercado %d não repôs: %s" % [restock.good_id, market_id, created.message])
