class_name NpcTrade
extends RefCounted
## O NPC no mercado (LW-093; docs/modules/npc.md, 14.2, 14.3 e 14.6): o que o `npc` faz com a porta da economia (`economy/api`, DEC-132) para comprar comida, comer do inventário e vender. O `npc` NUNCA altera saldo nem estoque:
## só pede `request_trade` e `request_consume`, que a economia valida e aplica de uma vez ou não aplica. Tudo aqui é inteiro e sem sorteio. As regras (PROPOSTAS, números em `data/npc_params.json`): o NPC compra a COMIDA que mais alivia a
## fome por moeda no mercado do povoado dele, até `buy_units` unidades, as que o saldo e o estoque deixam; come do inventário a comida de menor `good_id`, e o alívio vem do bem (a tabela de efeitos de `eat` fala de 60; o que o
## bem alivia a mais ou a menos entra como efeito extra); vende ao mercado o que tem no inventário (o primeiro bem, por id, que o mercado negocia). LW-098g: `sell` tem valor DERIVADO só para o comerciante (o total da cotação da sobra que o mercado aceita).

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

var _economy: EconomyModule
var _states: Dictionary[int, NpcState]
var _buy_units: int
var _price_percent: int
var _sell_percent: int
var _routine: RoutineTable
## Experimento consumo, flag J (nada disto é lido sem a flag): o minuto da última conta de cada morador e o crédito de cada bem dele (chave = `npc_id x J_KEY_STRIDE + índice do bem`, em milésimos de unidade x minuto).
const J_KEY_STRIDE: int = 8
var _j_last: Dictionary[int, int] = {}
var _j_credit: Dictionary[int, int] = {}


## `buy_units`: o teto de unidades de uma compra (`npc_params.json`); 0 = o NPC não compra. `price_percent`: quanto do preço pago desconta do valor de `buy` (100 = um ponto de alívio por moeda). `sell_percent` (LW-098g): pontos de utilidade por
## moeda do total vendido (`sell_value_percent`; 100 = um ponto por moeda; 0 = a `sell` não vale nada). `routine`: a tabela de ofícios, para saber quem é comerciante (sem ela, ninguém é).
func _init(economy: EconomyModule, states: Dictionary[int, NpcState], buy_units: int, price_percent: int = 0, sell_percent: int = 0, routine: RoutineTable = null) -> void:
	_economy = economy
	_states = states
	_buy_units = buy_units
	_price_percent = price_percent
	_sell_percent = sell_percent
	_routine = routine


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
## que o NPC tem. `eat` sem comida no inventário não faz nada aqui (vale o `FoodStub`, de reserva até a LW-094). Outra ação: nada.
func complete(npc_id: int, action_id: String) -> ActionConditionProvider.Completion:
	match action_id:
		BUY_ACTION_ID:
			return _complete_buy(npc_id)
		EAT_ACTION_ID:
			var meal: ActionConditionProvider.Completion = _complete_eat(npc_id)
			# Experimento consumo, flag J: terminada a refeição, o morador pode comprar (e consumir) os bens que não são comida.
			if ExpFlags.has("J") and meal.problem.is_empty():
				_household_demand(npc_id)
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
	ExpFlags.tally("buy_orders")
	ExpFlags.tally("buy_units", plan.units)
	ExpFlags.tally("buy_coins", traded.total)
	return ActionConditionProvider.Completion.new()


func _complete_eat(npc_id: int) -> ActionConditionProvider.Completion:
	var row: Dictionary = _food_row(npc_id)
	var meal_kind: String = "meal_paid_inventory"
	if row.is_empty():
		# Experimento comida, flag H: quem pode pagar compra no mercado do povoado (o fluxo do `buy`) e come do que comprou; sem plano de compra fica a refeição grátis do FoodStub.
		if not ExpFlags.has("H") or plan_food(npc_id).is_empty():
			if ExpFlags.counting:
				ExpFlags.tally("meal_free_" + _free_meal_reason(npc_id))
			return ActionConditionProvider.Completion.new()
		var bought: ActionConditionProvider.Completion = _complete_buy(npc_id)
		if not bought.problem.is_empty():
			ExpFlags.tally("meal_buy_failed")
			return bought
		row = _food_row(npc_id)
		meal_kind = "meal_paid_now"
	var eaten: EconomyReplies.ConsumeResult = _economy.request_consume(npc_id, str(row["good_id"]), 1)
	if not eaten.result.ok:
		return ActionConditionProvider.Completion.failed("o consumo de '%s' falhou: %s" % [row["good_id"], eaten.result.message])
	ExpFlags.tally(meal_kind)
	ExpFlags.tally("meal_good|" + str(row["good_id"]))
	var completion: ActionConditionProvider.Completion = ActionConditionProvider.Completion.new()
	completion.consumed_from_inventory = true
	completion.relieved_need_id = eaten.need_id
	completion.relief = eaten.relief
	return completion


## Experimento consumo, flag J: a demanda de bens que não são comida. Cada morador (o comerciante não: o dinheiro dele é capital de giro) acumula crédito de cada bem na taxa de `ExpFlags` (unidades por semana) pelos minutos desde a última
## conta; cada unidade inteira de crédito vira um pedido de compra, e o que não se compra (sem saldo acima da reserva, sem estoque, sem espaço na mochila) se PERDE: não há dívida nem acúmulo. A primeira conta do morador não tem atraso.
func _household_demand(npc_id: int) -> void:
	if not _states.has(npc_id) or is_merchant(npc_id):
		return
	var now: int = _states[npc_id].needs_updated_at
	var elapsed: int = maxi(0, now - int(_j_last.get(npc_id, now)))
	_j_last[npc_id] = now
	var unit_credit: int = ExpFlags.J_MILLI * ExpFlags.J_WEEK_MINUTES
	for index: int in ExpFlags.J_GOODS.size():
		var rate: int = ExpFlags.j_rate_milli(index)
		if rate < 1:
			continue
		var key: int = npc_id * J_KEY_STRIDE + index
		var credit: int = int(_j_credit.get(key, 0)) + rate * elapsed
		var due: int = IntMath.floor_div(credit, unit_credit)
		_j_credit[key] = credit - due * unit_credit
		if due > 0:
			_household_buy(npc_id, ExpFlags.J_GOODS[index], due)


## Compra `due` unidades (ou o que dá, em ordem decrescente) de `good_id` no mercado do povoado do morador, pelo `request_trade` de `buy`, SÓ se o saldo depois da compra fica na reserva (dias de refeição x refeições por dia x a comida mais barata
## à venda) e o peso cabe na mochila; depois destrói o que comprou (`consumed`, como a refeição). A moeda não é criada nem destruída: vai do morador ao caixa do mercado, e o `Ledger` a confere.
func _household_buy(npc_id: int, good_id: String, due: int) -> void:
	var market: EconomyReplies.MarketQuery = _economy.peek_market_of(_states[npc_id].settlement_id)
	if not market.result.ok:
		return
	var stock: int = _stock_of(market, good_id)
	if stock < 1:
		ExpFlags.tally("j|no_stock|" + good_id, due)
		return
	var balance: int = _economy.peek_balance(npc_id).balance
	var reserve: int = _household_reserve(npc_id, market)
	var pack: EconomyReplies.InventoryQuery = _economy.peek_inventory(npc_id)
	var unit_weight: int = _economy.peek_good(good_id).weight
	var why: String = "no_funds"
	var units: int = mini(due, stock)
	while units > 0:
		var quote: EconomyReplies.QuoteQuery = _economy.peek_quote(npc_id, market.market_id, good_id, units, BUY_SIDE)
		if not quote.result.ok:
			why = "quote_refused"
		elif balance - quote.total < reserve:
			why = "no_funds"
		elif pack.weight + units * unit_weight > pack.capacity:
			why = "no_room"
		else:
			var traded: EconomyReplies.TradeResult = _economy.request_trade(npc_id, market.market_id, good_id, units, BUY_SIDE)
			if not traded.result.ok:
				ExpFlags.tally("j|trade_failed|" + good_id, due)
				return
			# Só o experimento destrói bem do inventário do NPC (a ponte oficial só consome comida): acesso direto ao `GoodsStore`, com o motivo `consumed`.
			if not _economy._state.goods.destroy(npc_id, good_id, units, GoodsStore.REASON_CONSUMED).ok:
				ExpFlags.tally("j|destroy_failed|" + good_id, units)
			ExpFlags.tally("j|orders|" + good_id)
			ExpFlags.tally("j|units|" + good_id, units)
			ExpFlags.tally("j|coins|" + good_id, traded.total)
			if units < due:
				ExpFlags.tally("j|short|" + good_id, due - units)
			return
		units -= 1
	ExpFlags.tally("j|" + why + "|" + good_id, due)


## A reserva do morador (flag J), em moedas: `ExpFlags.j_reserve_days()` dias x `J_MEALS_PER_DAY` refeições x o preço da comida mais barata que o mercado tem (sem comida à venda, o menor valor-base entre as comidas).
func _household_reserve(npc_id: int, market: EconomyReplies.MarketQuery) -> int:
	var cheapest: int = -1
	var base: int = -1
	for good: EconomyReplies.GoodQuery in _economy.peek_goods_for_need(FOOD_NEED_ID).goods:
		if base < 0 or good.base_value < base:
			base = good.base_value
		if _stock_of(market, good.good_id) < 1:
			continue
		var quote: EconomyReplies.QuoteQuery = _economy.peek_quote(npc_id, market.market_id, good.good_id, 1, BUY_SIDE)
		if quote.result.ok and (cheapest < 0 or quote.total < cheapest):
			cheapest = quote.total
	return ExpFlags.j_reserve_days() * ExpFlags.J_MEALS_PER_DAY * (cheapest if cheapest >= 0 else maxi(0, base))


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


## Experimento comida, só medição (leitura pura): por que a refeição saiu de graça. `could_pay` = dava para comprar (só acontece sem a flag H); `no_money` = há comida à venda e o saldo não paga nem uma unidade da mais barata; `no_stock` = o mercado não tem comida; `other` = o resto (mochila sem espaço, cotação recusada).
func _free_meal_reason(npc_id: int) -> String:
	if not plan_food(npc_id).is_empty():
		return "could_pay"
	if not _states.has(npc_id):
		return "other"
	var market: EconomyReplies.MarketQuery = _economy.peek_market_of(_states[npc_id].settlement_id)
	if not market.result.ok:
		return "no_stock"
	var in_stock: bool = false
	var cheapest: int = -1
	for good: EconomyReplies.GoodQuery in _economy.peek_goods_for_need(FOOD_NEED_ID).goods:
		if _stock_of(market, good.good_id) < 1:
			continue
		in_stock = true
		var quote: EconomyReplies.QuoteQuery = _economy.peek_quote(npc_id, market.market_id, good.good_id, 1, BUY_SIDE)
		if quote.result.ok and (cheapest < 0 or quote.total < cheapest):
			cheapest = quote.total
	if not in_stock:
		return "no_stock"
	return "no_money" if cheapest > _economy.peek_balance(npc_id).balance else "other"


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
