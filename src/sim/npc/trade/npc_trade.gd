class_name NpcTrade
extends RefCounted
## O NPC no mercado (LW-093; docs/modules/npc.md, 14.2, 14.3 e 14.6): o que o `npc` faz com a porta da economia (`economy/api`, DEC-132) para comprar comida, comer do inventário e vender. O `npc` NUNCA altera saldo nem estoque:
## só pede `request_trade` e `request_consume`, que a economia valida e aplica de uma vez ou não aplica. Tudo aqui é inteiro e sem sorteio. As regras (PROPOSTAS, números em `data/npc_params.json`): o NPC compra a COMIDA que mais alivia a
## fome por moeda no mercado do povoado dele, até `buy_units` unidades, as que o saldo e o estoque deixam; come do inventário a comida de menor `good_id`, e o alívio vem do bem (a tabela de efeitos de `eat` fala de 60; o que o
## bem alivia a mais ou a menos entra como efeito extra); vende ao mercado o que tem no inventário (o primeiro bem, por id, que o mercado negocia). LW-098g: `sell` tem valor DERIVADO só para o comerciante (o total da cotação da sobra que o mercado aceita).
## DEC-248: terminada a refeição, o morador cuida da casa (compra e gasta os bens de casa da economia; npc.md, 14.12).

## Escalas das contas inteiras (não são valores de jogo): a porcentagem tem base 100 e o alívio por moeda é medido em milésimos (base 1000), para a divisão inteira não perder precisão.
const PERCENT_SCALE: int = 100
const PERMILLE_SCALE: int = 1000
## A necessidade que a comida alivia (id de `data/needs.json`).
const FOOD_NEED_ID: String = "hunger"
## Os dois lados de `request_trade` (`economy.md`, seção 5).
const BUY_SIDE: String = "buy"
const SELL_SIDE: String = "sell"
const BUY_ACTION_ID: String = "buy"
const SELL_ACTION_ID: String = "sell"
const EAT_ACTION_ID: String = "eat"
## A semana dos dias de compra da casa (calendário, não é valor de jogo).
const DAYS_PER_WEEK: int = 7

var _economy: EconomyModule
var _states: Dictionary[int, NpcState]
var _buy_units: int
var _price_percent: int
var _sell_percent: int
var _routine: RoutineTable
var _household_units: int
var _household_reserve_relief: int


## `buy_units`: o teto de unidades de uma compra (`npc_params.json`); 0 = o NPC não compra. `price_percent`: quanto do preço pago desconta do valor de `buy` (100 = um ponto de alívio por moeda). `sell_percent` (LW-098g): pontos de utilidade por
## moeda do total vendido (`sell_value_percent`; 100 = um ponto por moeda; 0 = a `sell` não vale nada). `routine`: a tabela de ofícios, para saber quem é comerciante (sem ela, ninguém é). `household_units_per_week` (DEC-248):
## unidades de cada bem de casa por semana (0 = desligado); `household_reserve_relief`: pontos de fome que o morador conserva em dinheiro ao comprá-los (`reserve_relief`).
func _init(economy: EconomyModule, states: Dictionary[int, NpcState], buy_units: int, price_percent: int = 0, sell_percent: int = 0, routine: RoutineTable = null, household_units_per_week: int = 0, household_reserve_relief: int = 0) -> void:
	_economy = economy
	_states = states
	_buy_units = buy_units
	_price_percent = price_percent
	_sell_percent = sell_percent
	_routine = routine
	_household_units = household_units_per_week
	_household_reserve_relief = household_reserve_relief


## Os pontos de fome de `days` dias, pela taxa da necessidade de fome (`data/needs.json`): a medida da reserva de comida da casa (DEC-248).
static func reserve_relief(need_defs: Array[NeedDef], days: int) -> int:
	for need: NeedDef in need_defs:
		if need.id == FOOD_NEED_ID:
			return days * SimClock.HOURS_PER_DAY * maxi(0, need.rate_per_hour)
	return 0


## A melhor compra de comida do NPC agora (`FoodPlan.is_empty()` se não há): a comida do mercado do povoado dele que mais alivia por moeda, na quantidade que o saldo e o estoque deixam.
func plan_food(npc_id: int) -> FoodPlan:
	var plan: FoodPlan = FoodPlan.new()
	if not _states.has(npc_id) or _buy_units < 1:
		return plan
	var market: EconomyReplies.MarketQuery = _economy.peek_market_of(_states[npc_id].settlement_id)
	if not market.result.ok:
		return plan
	var balance: int = _economy.peek_balance(npc_id).balance
	var pack: EconomyReplies.InventoryQuery = _economy.peek_inventory(npc_id)
	for good: EconomyReplies.GoodQuery in _economy.peek_goods_for_need(FOOD_NEED_ID).goods:
		var stock: int = _stock_of(market, good.good_id)
		var units: int = mini(_buy_units, stock)
		while units > 0:
			var quote: EconomyReplies.QuoteQuery = _economy.peek_quote(npc_id, market.market_id, good.good_id, units, BUY_SIDE)
			## LW-098h0: só planeja o que cabe na mochila (a mesma conta de `GoodsStore._check_room`); com a mochila cheia a compra falhava ao terminar e o pensador a repetia a cada 10 minutos.
			if quote.result.ok and quote.total <= balance and pack.weight + units * good.weight <= pack.capacity:
				plan.consider(market.market_id, good, units, quote.total)
				break
			units -= 1
	return plan


## O valor DERIVADO de `buy` (Q19, decidida por Arthur): o alívio da melhor compra de comida, em pontos de necessidade, menos o preço (o total pago vezes `price_percent` / 100); 0 se não há compra ou se o preço come o alívio todo.
## É o que o pensador usa para pontuar `buy`: a utilidade dela herda o alívio da comida, sem rotina fixa e sem planejador.
func buy_value(npc_id: int) -> int:
	var plan: FoodPlan = plan_food(npc_id)
	if plan.is_empty():
		return 0
	return maxi(0, plan.relief - IntMath.floor_div(plan.total * _price_percent, PERCENT_SCALE))


## O NPC tem comida no inventário (algum bem que alivia a fome)?
func has_food(npc_id: int) -> bool:
	return not _food_row(npc_id).is_empty()


## O NPC tem algum bem no inventário?
func has_goods(npc_id: int) -> bool:
	return _economy.peek_inventory(npc_id).rows.size() > 0


## O NPC é comerciante, isto é, o ofício dele abre conta do tipo `merchant` (LW-098f1)? Só ele vende (DEC-168): o NPC comum compra comida para si e não a devolve ao mercado. Sem tabela de rotina, ninguém é.
func is_merchant(npc_id: int) -> bool:
	return _routine != null and _states.has(npc_id) and _routine.peek_owner_kind(_states[npc_id].occupation_id) == EconomyModule.KIND_MERCHANT


## A melhor venda do comerciante agora (`SalePlan.is_empty()` se não há; LW-098g): do inventário dele, o primeiro bem (por id) que NÃO é comida, que o mercado do povoado negocia e ACEITA, na maior quantidade aceita. A comida fica de fora: é a refeição dele
## (`eat` come do inventário, `consumed`, e o T2 da 098f2 o exige), então a sobra de comida não se vende e a `sell` nunca compete com a refeição. "Aceita" é o que o `execute` da economia confere: a cotação vale (regras e teto de compra), o total cabe no saldo
## do mercado e o peso cabe nele; a cotação sozinha não confere os dois últimos, e sem eles uma venda que a economia recusaria teria valor e o comerciante a repetiria sem fim (npc.md, 14.11: "destino cheio ou sem fundos").
func plan_sale(npc_id: int) -> SalePlan:
	var plan: SalePlan = SalePlan.new()
	var rows: Array[Dictionary] = _sellable_rows(npc_id)
	var market: EconomyReplies.MarketQuery = null if rows.is_empty() else _economy.peek_market_of(_states[npc_id].settlement_id)
	if market == null or not market.result.ok:
		return plan
	var funds: int = _economy.peek_balance(market.market_id).balance
	var room: EconomyReplies.InventoryQuery = _economy.peek_inventory(market.market_id)
	for row: Dictionary in rows:
		var good_id: String = str(row["good_id"])
		if not _traded_in(market, good_id):
			continue
		var unit_weight: int = _economy.peek_good(good_id).weight
		var units: int = int(row["quantity"])
		while units > 0:
			var quote: EconomyReplies.QuoteQuery = _economy.peek_quote(npc_id, market.market_id, good_id, units, SELL_SIDE)
			if quote.result.ok and quote.total <= funds and room.weight + units * unit_weight <= room.capacity:
				plan.market_id = market.market_id
				plan.good_id = good_id
				plan.units = units
				plan.total = quote.total
				return plan
			units -= 1
	return plan


## O valor DERIVADO de `sell` (LW-098g; DEC-168): o total da cotação do que o mercado aceita da sobra do comerciante vezes `sell_percent` / 100 (npc.md, 14.11); 0 se o NPC não é comerciante ou se não há venda que o mercado aceite (a sobra fica com ele).
func sell_value(npc_id: int) -> int:
	if not is_merchant(npc_id):
		return 0
	return IntMath.floor_div(plan_sale(npc_id).total * _sell_percent, PERCENT_SCALE)


## O que a economia faz quando a ação COMPLETA (ver `ActionConditionProvider.complete_action`): `buy` compra a comida planejada, `eat` consome uma unidade de comida do inventário e devolve o alívio do bem, `sell` vende ao mercado o
## que o NPC tem. `eat` sem comida no inventário não consome nada aqui (vale o `FoodStub`, de reserva até a LW-094); toda refeição concluída é a hora de cuidar da casa (`_keep_house`). Outra ação: nada.
func complete(npc_id: int, action_id: String) -> ActionConditionProvider.Completion:
	match action_id:
		BUY_ACTION_ID:
			return _complete_buy(npc_id)
		EAT_ACTION_ID:
			var meal: ActionConditionProvider.Completion = _complete_eat(npc_id)
			if meal.problem.is_empty():
				_keep_house(npc_id)
			return meal
		SELL_ACTION_ID:
			return _complete_sell(npc_id)
	return ActionConditionProvider.Completion.new()


## A necessidade que `complete` aliviaria para esta ação, sem mudar nada: a da comida que o `eat` consumiria do inventário (`need_id` do bem, da economia); vazio para as outras ações ou sem comida no inventário (R6-I1).
func completion_need_id(npc_id: int, action_id: String) -> String:
	if action_id != EAT_ACTION_ID:
		return ""
	var row: Dictionary = _food_row(npc_id)
	return "" if row.is_empty() else _economy.peek_good(str(row["good_id"])).need_id


func _complete_buy(npc_id: int) -> ActionConditionProvider.Completion:
	var plan: FoodPlan = plan_food(npc_id)
	if plan.is_empty():
		return ActionConditionProvider.Completion.failed("o NPC %d não tem dinheiro e comida à venda no mercado do povoado" % npc_id)
	var traded: EconomyReplies.TradeResult = _economy.request_trade(npc_id, plan.market_id, plan.good_id, plan.units, BUY_SIDE)
	if not traded.result.ok:
		return ActionConditionProvider.Completion.failed("a compra de %d de '%s' falhou: %s" % [plan.units, plan.good_id, traded.result.message])
	return ActionConditionProvider.Completion.new()


func _complete_eat(npc_id: int) -> ActionConditionProvider.Completion:
	var row: Dictionary = _food_row(npc_id)
	if row.is_empty():
		return ActionConditionProvider.Completion.new()
	var eaten: EconomyReplies.ConsumeResult = _economy.request_consume(npc_id, str(row["good_id"]), 1)
	if not eaten.result.ok:
		return ActionConditionProvider.Completion.failed("o consumo de '%s' falhou: %s" % [row["good_id"], eaten.result.message])
	var completion: ActionConditionProvider.Completion = ActionConditionProvider.Completion.new()
	completion.consumed_from_inventory = true
	completion.relieved_need_id = eaten.need_id
	completion.relief = eaten.relief
	return completion


func _complete_sell(npc_id: int) -> ActionConditionProvider.Completion:
	if not _states.has(npc_id):
		return ActionConditionProvider.Completion.failed("o NPC %d não existe" % npc_id)
	if is_merchant(npc_id):
		return _complete_merchant_sale(npc_id)
	var market: EconomyReplies.MarketQuery = _economy.peek_market_of(_states[npc_id].settlement_id)
	if not market.result.ok:
		return ActionConditionProvider.Completion.failed("o povoado do NPC %d não tem mercado" % npc_id)
	for row: Dictionary in _economy.peek_inventory(npc_id).rows:
		var good_id: String = str(row["good_id"])
		if not _traded_in(market, good_id):
			continue
		var units: int = int(row["quantity"])
		while units > 0:
			var sold: EconomyReplies.TradeResult = _economy.request_trade(npc_id, market.market_id, good_id, units, SELL_SIDE)
			if sold.result.ok:
				return ActionConditionProvider.Completion.new()
			units -= 1
	return ActionConditionProvider.Completion.failed("o mercado não comprou nada do NPC %d" % npc_id)


## A conclusão da `sell` do COMERCIANTE (LW-098g): vende o que `plan_sale` planeja agora (a conta é refeita: o mercado pode ter mudado desde a decisão), o mesmo do valor que o pensador viu, e nunca a comida dele. A economia confere de novo (troca
## atômica); sem venda que ela aceite, ou com a recusa, é falha por regra: nada muda e o comerciante fica livre.
func _complete_merchant_sale(npc_id: int) -> ActionConditionProvider.Completion:
	var plan: SalePlan = plan_sale(npc_id)
	if plan.is_empty():
		return ActionConditionProvider.Completion.failed("o mercado não comprou nada da sobra do comerciante %d" % npc_id)
	var sold: EconomyReplies.TradeResult = _economy.request_trade(npc_id, plan.market_id, plan.good_id, plan.units, SELL_SIDE)
	if not sold.result.ok:
		return ActionConditionProvider.Completion.failed("a venda de %d de '%s' falhou: %s" % [plan.units, plan.good_id, sold.result.message])
	return ActionConditionProvider.Completion.new()


## Bens de casa (DEC-248; npc.md, 14.12). No dia de compra (o dia de feira, o mesmo para todos os moradores), o morador sem o bem na mochila compra 1 no mercado do povoado dele; nos outros dias gasta 1 do que tem. A mochila é a memória (nada novo no save): quem
## já comprou hoje tem o bem e não compra de novo, e não gasta no próprio dia da compra. O comerciante fica de fora (o dinheiro dele é capital de giro e o que carrega é carga). Nada aqui estraga a refeição.
func _keep_house(npc_id: int) -> void:
	if _household_units < 1 or not _states.has(npc_id) or is_merchant(npc_id):
		return
	var buying: bool = _is_buying_day(npc_id)
	for good: EconomyReplies.GoodQuery in _economy.peek_household_goods().goods:
		var held: bool = _holds(npc_id, good.good_id)
		if buying and not held:
			_buy_for_house(npc_id, good)
		elif not buying and held:
			var spent: Result = _economy.request_use_household_good(npc_id, good.good_id, 1)
			if not spent.ok:
				push_error("NpcTrade: o morador %d não gastou o bem de casa '%s' que tem na mochila: %s" % [npc_id, good.good_id, spent.message])


## `_household_units` dias de compra em cada semana, nunca dois seguidos (o carregador limita a 3), os MESMOS para todos os moradores ("dia de feira"): a demanda do povoado chega junta ao mercado em vez de se diluir em gotas que a folha horária engole. O dia é o do fim da refeição.
func _is_buying_day(npc_id: int) -> bool:
	var day: int = IntMath.floor_div(_states[npc_id].needs_updated_at, SimClock.MINUTES_PER_DAY)
	var position: int = day % DAYS_PER_WEEK
	return IntMath.floor_div((position + 1) * _household_units, DAYS_PER_WEEK) > IntMath.floor_div(position * _household_units, DAYS_PER_WEEK)


## Compra 1 unidade se ela cabe na mochila e o saldo que sobra cobre a reserva de comida; sem mercado, estoque, cotação, espaço ou saldo, a unidade se perde (é regra, não erro). Recusa da economia depois disso é erro.
func _buy_for_house(npc_id: int, good: EconomyReplies.GoodQuery) -> void:
	var market: EconomyReplies.MarketQuery = _economy.peek_market_of(_states[npc_id].settlement_id)
	if not market.result.ok or _stock_of(market, good.good_id) < 1:
		return
	var pack: EconomyReplies.InventoryQuery = _economy.peek_inventory(npc_id)
	var quote: EconomyReplies.QuoteQuery = _economy.peek_quote(npc_id, market.market_id, good.good_id, 1, BUY_SIDE)
	if not quote.result.ok or pack.weight + good.weight > pack.capacity:
		return
	if _economy.peek_balance(npc_id).balance - quote.total < _food_money(npc_id, market):
		return
	var bought: EconomyReplies.TradeResult = _economy.request_trade(npc_id, market.market_id, good.good_id, 1, BUY_SIDE)
	if not bought.result.ok:
		push_error("NpcTrade: a compra de '%s' para a casa do morador %d falhou: %s" % [good.good_id, npc_id, bought.result.message])


## O dinheiro que a casa não gasta (DEC-248): quanto custa hoje, na comida mais barata à venda no mercado do morador, aliviar `_household_reserve_relief` pontos de fome (unidades inteiras vezes o preço de uma); sem comida à venda, pelo menor
## valor-base. É uma estimativa: não conta a alta do preço a cada unidade comprada nem o estoque menor que a conta.
func _food_money(npc_id: int, market: EconomyReplies.MarketQuery) -> int:
	var cheapest: int = -1
	var base: int = -1
	for good: EconomyReplies.GoodQuery in _economy.peek_goods_for_need(FOOD_NEED_ID).goods:
		var units: int = IntMath.floor_div(_household_reserve_relief + good.need_relief - 1, good.need_relief)
		if base < 0 or units * good.base_value < base:
			base = units * good.base_value
		if _stock_of(market, good.good_id) < 1:
			continue
		var quote: EconomyReplies.QuoteQuery = _economy.peek_quote(npc_id, market.market_id, good.good_id, 1, BUY_SIDE)
		if quote.result.ok and (cheapest < 0 or units * quote.total < cheapest):
			cheapest = units * quote.total
	return cheapest if cheapest >= 0 else maxi(0, base)


func _holds(npc_id: int, good_id: String) -> bool:
	for row: Dictionary in _economy.peek_inventory(npc_id).rows:
		if str(row["good_id"]) == good_id and int(row["quantity"]) > 0:
			return true
	return false


## A linha do inventário do NPC com a comida de menor `good_id` (vazio se não há).
func _food_row(npc_id: int) -> Dictionary:
	var food_ids: Array[String] = _food_ids()
	for row: Dictionary in _economy.peek_inventory(npc_id).rows:
		if food_ids.has(str(row["good_id"])) and int(row["quantity"]) > 0:
			return row
	return {}


## Os ids dos bens que são comida (aliviam a fome), em ordem.
func _food_ids() -> Array[String]:
	var food_ids: Array[String] = []
	for good: EconomyReplies.GoodQuery in _economy.peek_goods_for_need(FOOD_NEED_ID).goods:
		food_ids.append(good.good_id)
	return food_ids


## As linhas do inventário do NPC que a `sell` do comerciante pode vender: tudo o que não é comida, por id (vazio se o NPC não existe).
func _sellable_rows(npc_id: int) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	if not _states.has(npc_id):
		return rows
	var food_ids: Array[String] = _food_ids()
	for row: Dictionary in _economy.peek_inventory(npc_id).rows:
		if not food_ids.has(str(row["good_id"])) and int(row["quantity"]) > 0:
			rows.append(row)
	return rows


func _stock_of(market: EconomyReplies.MarketQuery, good_id: String) -> int:
	for row: Dictionary in market.rows:
		if row["good_id"] == good_id:
			return int(row["stock"])
	return 0


func _traded_in(market: EconomyReplies.MarketQuery, good_id: String) -> bool:
	for row: Dictionary in market.rows:
		if row["good_id"] == good_id:
			return true
	return false


## A melhor venda: o bem, a quantidade e o total da cotação. Vazia = nada a vender que o mercado aceite.
class SalePlan:
	extends RefCounted

	var market_id: int = IdGenerator.NO_ID
	var good_id: String = ""
	var units: int = 0
	var total: int = 0

	func is_empty() -> bool:
		return units < 1


## A melhor compra de comida: o mercado, o bem, a quantidade, o total e o alívio por moeda (em milésimos, para comparar sem divisão). Vazia = nada a comprar.
class FoodPlan:
	extends RefCounted

	var market_id: int = IdGenerator.NO_ID
	var good_id: String = ""
	var units: int = 0
	var total: int = 0
	var relief: int = 0
	var relief_per_coin_permille: int = 0

	func is_empty() -> bool:
		return units < 1

	## Fica com a oferta se alivia mais por moeda que a atual (empate: o menor `good_id`, que já chega primeiro).
	func consider(market: int, good: EconomyReplies.GoodQuery, offered_units: int, offered_total: int) -> void:
		var per_coin: int = IntMath.floor_div(good.need_relief * offered_units * PERMILLE_SCALE, offered_total)
		if is_empty() or per_coin > relief_per_coin_permille:
			market_id = market
			good_id = good.good_id
			units = offered_units
			total = offered_total
			relief = good.need_relief * offered_units
			relief_per_coin_permille = per_coin
