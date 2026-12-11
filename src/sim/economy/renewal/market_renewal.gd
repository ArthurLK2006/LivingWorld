class_name MarketRenewal
extends RefCounted
## As regras da renovação comercial dos mercados (PROVA da economia híbrida, autorizada por Arthur em 11/12/2026; desligada por padrão): a cada `period_days` dias o caixa do mercado volta ao teto e os bens listados voltam ao piso; o que o mercado paga por uma peça de equipamento cai a cada compra recente daquele tipo e se recupera por dia. Povoado sem regra (o jogo de hoje) não muda nada.

var _rules: Dictionary[String, Rule] = {}
var _restocks: Dictionary[String, Array] = {}


func _init(rule_defs: Array[Rule] = [], restock_defs: Array[Restock] = []) -> void:
	for rule: Rule in rule_defs:
		_rules[rule.settlement_id] = rule
	for restock: Restock in restock_defs:
		if not _restocks.has(restock.settlement_id):
			_restocks[restock.settlement_id] = []
		(_restocks[restock.settlement_id] as Array).append(restock)
	for settlement_id: String in _restocks:
		(_restocks[settlement_id] as Array).sort_custom(func(a: Restock, b: Restock) -> bool: return a.good_id < b.good_id)


func is_empty() -> bool:
	return _rules.is_empty()


## Os povoados com regra, em ordem.
func settlement_ids() -> Array[String]:
	var ids: Array[String] = []
	ids.assign(_rules.keys())
	ids.sort()
	return ids


## A regra do povoado, ou `null` (o povoado não renova).
func rule_of(settlement_id: String) -> Rule:
	return _rules.get(settlement_id)


## Os pisos de estoque do povoado, na ordem dos ids dos bens.
func restocks_of(settlement_id: String) -> Array[Restock]:
	var restocks: Array[Restock] = []
	restocks.assign(_restocks.get(settlement_id, []))
	return restocks


class Rule:
	extends RefCounted

	var settlement_id: String
	var cash_cap: int
	var period_days: int
	var item_drop_bp: int
	var item_floor_bp: int
	var item_recovery_per_day: int

	func _init(rule_settlement_id: String, rule_cash_cap: int, rule_period_days: int, rule_item_drop_bp: int, rule_item_floor_bp: int, rule_item_recovery_per_day: int) -> void:
		settlement_id = rule_settlement_id
		cash_cap = rule_cash_cap
		period_days = rule_period_days
		item_drop_bp = rule_item_drop_bp
		item_floor_bp = rule_item_floor_bp
		item_recovery_per_day = rule_item_recovery_per_day


class Restock:
	extends RefCounted

	var settlement_id: String
	var good_id: String
	var floor_quantity: int

	func _init(restock_settlement_id: String, restock_good_id: String, restock_floor: int) -> void:
		settlement_id = restock_settlement_id
		good_id = restock_good_id
		floor_quantity = restock_floor
