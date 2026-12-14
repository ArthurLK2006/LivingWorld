class_name MarketRenewal
extends RefCounted
## A renovação periódica dos mercados (direção aprovada por Arthur em 14/12/2026): a cada `period_days` dias o caixa do mercado que tem regra volta ao teto e os bens listados voltam ao piso; o que o mercado paga por uma peça cai a cada compra recente daquele tipo (`item_drop_bp`, até `item_floor_bp`) e se recupera por dia (`item_recovery_per_day`; 0 nos três = sem queda). Povoado sem regra não muda nada; sem as tabelas em `data/economy/` não há regra nenhuma.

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


func settlement_ids() -> Array[String]:
	var ids: Array[String] = []
	ids.assign(_rules.keys())
	ids.sort()
	return ids


func rule_of(settlement_id: String) -> Rule:
	return _rules.get(settlement_id)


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

	func _init(rule_settlement_id: String, rule_cash_cap: int, rule_period_days: int, rule_item_drop_bp: int = 0, rule_item_floor_bp: int = 0, rule_item_recovery_per_day: int = 0) -> void:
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
