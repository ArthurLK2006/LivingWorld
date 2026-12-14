class_name RecentSalesBook
extends RefCounted
## Quantas peças de cada tipo cada mercado comprou há pouco: é o que faz o preço da próxima cair (`MarketRenewal.Rule.item_drop_bp`, até `item_floor_bp`). A memória esfria `item_recovery_per_day` por dia. Sem regra para o povoado nada se conta e nada entra no save.

## Teto das compras lembradas: um número absurdo vindo do save não pode estourar a conta do preço.
const MAX_RECENT: int = 1000000

var _renewal: MarketRenewal
var _markets: MarketBook
## `market_id` → { `item_def_id` → compras recentes (1 ou mais) }.
var _purchases: Dictionary[int, Dictionary] = {}


func _init(renewal: MarketRenewal = null, markets: MarketBook = null) -> void:
	_renewal = renewal
	_markets = markets


func recent_of(market_id: int, item_def_id: String) -> int:
	return int(_purchases.get(market_id, {}).get(item_def_id, 0))


## Que parte do preço normal (em pontos-base) o mercado paga agora por uma peça deste tipo.
func factor_bp(market_id: int, item_def_id: String) -> int:
	var rule: MarketRenewal.Rule = _rule_of_market(market_id)
	if rule == null:
		return PriceMath.BASIS
	return maxi(rule.item_floor_bp, PriceMath.BASIS - rule.item_drop_bp * recent_of(market_id, item_def_id))


## Uma peça comprada (só a venda que deu certo).
func note(market_id: int, item_def_id: String) -> void:
	if _rule_of_market(market_id) == null:
		return
	var counts: Dictionary = _purchases.get(market_id, {})
	counts[item_def_id] = mini(MAX_RECENT, int(counts.get(item_def_id, 0)) + 1)
	_purchases[market_id] = counts


## O fim de um dia: cada contagem perde `item_recovery_per_day` e some em zero.
func close_day() -> void:
	for market_id: int in _sorted_markets():
		var rule: MarketRenewal.Rule = _rule_of_market(market_id)
		if rule == null:
			continue
		var counts: Dictionary = _purchases[market_id]
		for def_id: String in counts.keys():
			var left: int = int(counts[def_id]) - rule.item_recovery_per_day
			if left > 0:
				counts[def_id] = left
			else:
				counts.erase(def_id)
		if counts.is_empty():
			_purchases.erase(market_id)


func is_pristine() -> bool:
	return _purchases.is_empty()


func serialize() -> Dictionary:
	var block: Dictionary = {}
	for market_id: int in _sorted_markets():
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
	# Como as outras chaves do bloco: o livro virgem nem leva a chave, então um objeto vazio é um save adulterado.
	if data.is_empty():
		return _invalid("a chave está presente e vazia")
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
		# Mercado sem regra não guarda memória: com a renovação desligada o save volta a não ter a chave.
		if _rule_of_market(market_id) != null:
			staged[market_id] = counts
	_purchases = staged
	return Result.success()


## O que não pode existir no livro (AGENTS 4.15); a carga já recusa tudo isto.
func validate() -> Array[String]:
	var problems: Array[String] = []
	for market_id: int in _sorted_markets():
		if _rule_of_market(market_id) == null:
			problems.append("o mercado %d guarda compras sem ter regra" % market_id)
		for def_id: String in _purchases[market_id]:
			var count: int = _purchases[market_id][def_id]
			if count < 1 or count > MAX_RECENT:
				problems.append("a contagem de '%s' no mercado %d está fora da faixa (%d)" % [def_id, market_id, count])
	return problems


func _invalid(problem: String) -> Result:
	return Result.failure(EconomyCodes.INVALID_SAVE, "RecentSalesBook.load_from: %s." % problem)


func _rule_of_market(market_id: int) -> MarketRenewal.Rule:
	if _renewal == null or _renewal.is_empty() or _markets == null or not _markets.has_market(market_id):
		return null
	return _renewal.rule_of(_markets.settlement_of(market_id))


func _sorted_markets() -> Array[int]:
	var market_ids: Array[int] = []
	market_ids.assign(_purchases.keys())
	market_ids.sort()
	return market_ids
