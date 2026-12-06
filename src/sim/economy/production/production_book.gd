class_name ProductionBook
extends RefCounted
## Os locais de produção da economia (LW-092b; docs/modules/economy.md, seção 6). O `site_id` é o ID do dono do tipo `site` (a conta e o inventário dele são do `Ledger` e do `GoodsStore`). Aqui mora o que é do local: a receita, a equipe
## (`worker_ids`, em ordem crescente), a eficiência, o progresso do lote, o estado (produzindo ou parado, com o MOTIVO) e há quantos dias cada regra de manutenção foi paga. A cada HORA (`hour_step`), por local na ordem do rodízio pela hora absoluta (LW-094b, regra R, PROPOSTA; com a hora 0, em ordem de ID): (0) sem comprador (regra E, PROPOSTA) para em `OUTPUT_FULL` sem comprar, pagar nem produzir; (1) compra do mercado
## do povoado o que falta (insumos dos lotes que a equipe faz e o bem de uma regra vencida), pelo mesmo `TradeEngine`; (2) confere a equipe (`NO_WORKER`), os insumos (`NO_INPUT`) e o espaço (`OUTPUT_FULL`); (4) faz os lotes (`consumed` e `produced`);
## (3) paga a folha (`WagePayer`: o local paga `wage_per_hour` a cada trabalhador, motivo `salary`; sem o dinheiro todo, a regra P da LW-094b, PROPOSTA, paga as equipes inteiras que cabem e só elas rodam; sem nenhuma, `NO_FUNDS` e ninguém recebe; um `WagesPaid` por local e por hora, com a lista dos pagos), (5) vende ao mercado o produto, até o espaço do teto de compra. Sem `Ledger` (testes antigos) não há folha. Ao FIM DO DIA (`end_of_day`) cada regra de manutenção cujo prazo venceu e cujas peças o local tem é
## paga (as peças são destruídas com o motivo `maintenance`); com regra vencida e não paga a eficiência cai um degrau (nunca abaixo do piso, que é maior que 0), senão sobe um degrau. Eventos só na MUDANÇA de estado. Nunca sorteia nem olha o relógio. O save (`serialize`, `load_from`, `validate`) é do módulo: o bloco `production` da economia.

const NO_WORKER: String = "NO_WORKER"
const NO_INPUT: String = "NO_INPUT"
const OUTPUT_FULL: String = "OUTPUT_FULL"
const NO_FUNDS: String = "NO_FUNDS"
const REASONS: Array[String] = [NO_WORKER, NO_INPUT, OUTPUT_FULL, NO_FUNDS]
## Id do tipo de dono do local de produção (`owner_kinds.json`).
const KIND_SITE: String = "site"
const FULL_EFFICIENCY_BP: int = 10000
const KEY_SITES: String = "sites"
const KEY_SETTLEMENT: String = "settlement_id"
const KEY_PLACE: String = "place_id"
const KEY_RECIPE: String = "recipe_id"
const KEY_WANTED: String = "workers_wanted"
const KEY_WORKERS: String = "worker_ids"
const KEY_EFFICIENCY: String = "efficiency_bp"
const KEY_PROGRESS: String = "batch_progress_bp"
const KEY_STOPPED: String = "stopped"
const KEY_REASON: String = "reason"
const KEY_UPKEEP: String = "upkeep_days"

var _recipes: Dictionary[String, RecipeDef]
var _params: SiteParams
var _max_order: int
var _book: OwnerBook
var _goods: GoodsStore
var _markets: MarketBook
var _engine: TradeEngine
var _payer: WagePayer
var _ledger: Ledger
var _sites: Dictionary[int, Dictionary] = {}


func _init(book: OwnerBook, goods: GoodsStore, markets: MarketBook, engine: TradeEngine, recipes: Dictionary[String, RecipeDef], params: SiteParams, max_order_quantity: int, ledger: Ledger = null) -> void:
	_book = book
	_goods = goods
	_markets = markets
	_engine = engine
	_recipes = recipes
	_params = params
	_max_order = max_order_quantity
	_payer = null if ledger == null else WagePayer.new(book, ledger)
	_ledger = ledger


## Registra o local `site_id` (dono do tipo `site` já aberto): produzindo, eficiência cheia, sem equipe, nenhuma regra paga ainda.
func register_site(site_id: int, definition: SiteDef) -> Result:
	if not _book.has_owner(site_id) or _book.kind_of(site_id) != KIND_SITE:
		return Result.failure(EconomyCodes.UNKNOWN_OWNER, "ProductionBook.register_site: o dono %d não existe ou não é do tipo '%s'; esperado um dono desse tipo, já aberto." % [site_id, KIND_SITE])
	if not _recipes.has(definition.recipe_id):
		return Result.failure(EconomyCodes.DATA_INVALID, "ProductionBook.register_site: a receita '%s' do local '%s' não existe; esperada uma de: %s." % [definition.recipe_id, definition.id, ", ".join(_recipes.keys())])
	var upkeep: Dictionary = {}
	for rule: UpkeepRule in _recipes[definition.recipe_id].upkeep:
		upkeep[rule.good_id] = 0
	_sites[site_id] = {KEY_SETTLEMENT: definition.settlement_id, KEY_PLACE: definition.place_id, KEY_RECIPE: definition.recipe_id, KEY_WANTED: definition.workers_wanted, KEY_WORKERS: [], KEY_EFFICIENCY: FULL_EFFICIENCY_BP, KEY_PROGRESS: 0, KEY_STOPPED: false, KEY_REASON: "", KEY_UPKEEP: upkeep}
	return Result.success()


func has_site(site_id: int) -> bool:
	return _sites.has(site_id)


## Os locais, por ID crescente.
func site_ids() -> Array[int]:
	var ids: Array[int] = []
	ids.assign(_sites.keys())
	ids.sort()
	return ids


## O local de produção que ocupa o local `place_id` (`IdGenerator.NO_ID` se nenhum).
func site_at(place_id: String) -> int:
	for site_id: int in site_ids():
		if _sites[site_id][KEY_PLACE] == place_id:
			return site_id
	return IdGenerator.NO_ID


func sites_of(settlement_id: String) -> Array[int]:
	var ids: Array[int] = []
	for site_id: int in site_ids():
		if _sites[site_id][KEY_SETTLEMENT] == settlement_id:
			ids.append(site_id)
	return ids


func assign_worker(site_id: int, worker_id: int) -> Result:
	if not _sites.has(site_id):
		return Result.failure(EconomyCodes.UNKNOWN_OWNER, "ProductionBook.assign_worker: o local de produção %d não existe." % site_id)
	var workers: Array = _sites[site_id][KEY_WORKERS]
	if not workers.has(worker_id):
		workers.append(worker_id)
		workers.sort()
	return Result.success()


## Tira o trabalhador de todo local (morte ou troca de emprego): quem não está em nenhum não é erro.
func remove_worker(worker_id: int) -> void:
	for site_id: int in site_ids():
		(_sites[site_id][KEY_WORKERS] as Array).erase(worker_id)


## Uma cópia do estado do local: o que o `peek_site` mostra.
func state_of(site_id: int) -> Dictionary:
	var state: Dictionary = (_sites.get(site_id, {}) as Dictionary).duplicate(true)
	if not state.is_empty():
		state["running"] = not state[KEY_STOPPED]
	return state


## A HORA de produção de todos os locais; devolve os eventos (`ProductionStopped` e `ProductionResumed`, só na mudança) para quem chama publicar. `hour` é a hora absoluta que a economia processa (LW-094b, regra R, PROPOSTA): a ordem dos
## locais gira por ela (`SupplyRules.rotated_order`); com 0 (o padrão dos testes de livro) é a ordem crescente de antes.
func hour_step(hour: int = 0) -> Array[SimEvent]:
	var events: Array[SimEvent] = []
	for site_id: int in SupplyRules.rotated_order(site_ids(), hour):
		var state: Dictionary = _sites[site_id]
		var recipe: RecipeDef = _recipes[state[KEY_RECIPE]]
		var has_buyer: bool = _has_buyer(site_id, state, recipe)
		var seen: Dictionary = _diag_before(site_id, state, recipe, has_buyer) if ExpFlags.diag else {}
		# E4b flag A: só roda se a margem esperada da hora é >= 0; senão para (OUTPUT_FULL) sem comprar insumo, pagar folha nem produzir; recalculado a cada hora, sem estado novo.
		if has_buyer and ExpFlags.has("A") and not _pays_off(site_id, state, recipe):
			ExpFlags.a_blocked[site_id] = int(ExpFlags.a_blocked.get(site_id, 0)) + 1
			has_buyer = false
		_buy_what_is_missing(site_id, state, recipe, _batches_by_workers(state, recipe) if has_buyer else 0)
		var reason: String = _stop_reason(site_id, state, recipe)
		if not has_buyer and reason != NO_WORKER:
			reason = OUTPUT_FULL
		if reason.is_empty():
			var plan: Array = _payroll_plan(site_id, state, recipe, hour)
			if int(plan[0]) < 1:
				reason = NO_FUNDS
			else:
				_pay_wages(site_id, recipe, plan[1], events)
				_run_batches(site_id, state, recipe, int(plan[0]))
		if ExpFlags.diag:
			_diag_after(site_id, state, recipe, seen, has_buyer, reason)
		_sell_surplus(site_id, state, recipe)
		var was_stopped: bool = state[KEY_STOPPED]
		state[KEY_STOPPED] = not reason.is_empty()
		state[KEY_REASON] = reason
		if not was_stopped and not reason.is_empty():
			events.append(ProductionStopped.new(site_id, state[KEY_SETTLEMENT], state[KEY_RECIPE], reason))
		elif was_stopped and reason.is_empty():
			events.append(ProductionResumed.new(site_id, state[KEY_SETTLEMENT], state[KEY_RECIPE]))
	return events


## O FIM DO DIA: paga a manutenção vencida de quem tem as peças e move a eficiência um degrau.
func end_of_day() -> void:
	for site_id: int in site_ids():
		var state: Dictionary = _sites[site_id]
		# E4b flag G (EXTRA): local parado no fim do dia não envelhece (o prazo da manutenção não avança e a eficiência não muda).
		if ExpFlags.has("G") and bool(state[KEY_STOPPED]):
			continue
		var unpaid_due: bool = false
		var upkeep: Dictionary = state[KEY_UPKEEP]
		for rule: UpkeepRule in _recipes[state[KEY_RECIPE]].upkeep:
			var days: int = int(upkeep[rule.good_id]) + 1
			if days >= rule.period_days:
				if _goods.destroy(site_id, rule.good_id, rule.quantity, GoodsStore.REASON_MAINTENANCE).ok:
					days = 0
				else:
					unpaid_due = true
			upkeep[rule.good_id] = days
		var efficiency: int = state[KEY_EFFICIENCY]
		state[KEY_EFFICIENCY] = maxi(_params.min_efficiency_bp, efficiency - _params.efficiency_step_bp) if unpaid_due else mini(FULL_EFFICIENCY_BP, efficiency + _params.efficiency_recover_bp)


func is_pristine() -> bool:
	return _sites.is_empty()


func serialize() -> Dictionary:
	var sites: Dictionary = {}
	for site_id: int in site_ids():
		sites[str(site_id)] = _sites[site_id].duplicate(true)
	return {KEY_SITES: sites}


## Confere tudo antes de alterar o estado: o local é um dono do tipo `site`, a receita existe, a equipe é uma lista de IDs sem repetição, a eficiência está entre o piso e 10000, o progresso é menor que um lote, o estado e o motivo
## combinam e as regras de manutenção são exatamente as da receita. Se algo for inválido, o livro fica como estava.
func load_from(data: Dictionary) -> Result:
	var raw_sites: Variant = data.get(KEY_SITES)
	if typeof(raw_sites) != TYPE_DICTIONARY:
		return _invalid_save("campo '%s' ausente ou não é um objeto" % KEY_SITES)
	var sites: Dictionary[int, Dictionary] = {}
	var places: Dictionary[String, int] = {}
	var raw_table: Dictionary = raw_sites
	for key: Variant in raw_table.keys():
		var site_id: int = EconomyJson.id_of_key(key)
		var parsed: Variant = _parse_site(site_id, raw_table[key])
		if typeof(parsed) == TYPE_STRING:
			return _invalid_save("local '%s': %s" % [str(key), str(parsed)])
		var state: Dictionary = parsed
		if places.has(state[KEY_PLACE]):
			return _invalid_save("local '%s': o local '%s' já tem um local de produção (%d)" % [str(key), state[KEY_PLACE], places[state[KEY_PLACE]]])
		places[state[KEY_PLACE]] = site_id
		sites[site_id] = state
	_sites = sites
	return Result.success()


func validate() -> Array[String]:
	var problems: Array[String] = []
	for site_id: int in site_ids():
		if not _book.has_owner(site_id) or _book.kind_of(site_id) != KIND_SITE:
			problems.append("o local de produção %d não é um dono do tipo '%s'" % [site_id, KIND_SITE])
	return problems


func _market_of(state: Dictionary) -> int:
	return _markets.market_of(state[KEY_SETTLEMENT])


func _batches_by_workers(state: Dictionary, recipe: RecipeDef) -> int:
	return mini(recipe.max_batches_per_hour, IntMath.floor_div((state[KEY_WORKERS] as Array).size(), recipe.workers_per_batch))


## (0) LW-094b, regra E (PROPOSTA): o local tem comprador? Não tem quando, para TODO bem de saída, já guarda a saída de um lote sem vender e o mercado do povoado não COMPRARIA mais um lote agora (`SupplyRules.has_buyer`): a cotação
## de venda de um lote (`TradeEngine.quote`, a mesma conferência da venda: teto de compra, regras, ordem) falha, ou o saldo do mercado não paga o total cotado (o `MARKET_NO_FUNDS` da venda). Sem mercado a regra não se aplica. Sem
## comprador o local não compra insumo, não paga folha nem produz (motivo `OUTPUT_FULL`) e ainda tenta vender o que tem.
func _has_buyer(site_id: int, state: Dictionary, recipe: RecipeDef) -> bool:
	var market_id: int = _market_of(state)
	if market_id == IdGenerator.NO_ID:
		return true
	var held: Dictionary[String, int] = {}
	var sellable: Dictionary[String, bool] = {}
	for good_id: String in recipe.outputs:
		held[good_id] = _goods.quantity_of(site_id, good_id)
		var quoted: TradeEngine.Outcome = _engine.quote(market_id, good_id, mini(recipe.outputs[good_id], _max_order), TradeEngine.SIDE_SELL, site_id)
		sellable[good_id] = quoted.result.ok and (_ledger == null or _ledger.balance_of(market_id) >= quoted.total)
	return SupplyRules.has_buyer(recipe.outputs, held, sellable)


## E4b flag A: a margem ESPERADA de UMA hora de produção com os preços de agora, em milésimos de moeda: receita (o que o mercado pagaria por um lote de cada saída, 0 sem comprador) menos os insumos de um lote ao `ask`, os dois vezes a fração
## de lote que a eficiência rende na hora, menos a folha que seria paga (inteira, todo trabalhador pago) e a parte HORÁRIA da manutenção (cada regra: quantidade x ask ÷ (prazo em dias x 24)). Compensa quando for >= 0.
func _pays_off(site_id: int, state: Dictionary, recipe: RecipeDef) -> bool:
	var market_id: int = _market_of(state)
	var teams: int = _batches_by_workers(state, recipe)
	if market_id == IdGenerator.NO_ID or teams < 1:
		return true
	var revenue: int = 0
	for good_id: String in recipe.outputs:
		var quoted: TradeEngine.Outcome = _engine.quote(market_id, good_id, mini(recipe.outputs[good_id], _max_order), TradeEngine.SIDE_SELL, site_id)
		if quoted.result.ok and (_ledger == null or _ledger.balance_of(market_id) >= quoted.total):
			revenue += quoted.total
	var inputs_cost: int = 0
	for good_id: String in recipe.inputs:
		inputs_cost += _markets.quote_buy(market_id, good_id, recipe.inputs[good_id])
	var paid_heads: int = mini((state[KEY_WORKERS] as Array).size(), teams * recipe.workers_per_batch) if ExpFlags.has("B") else (state[KEY_WORKERS] as Array).size()
	var upkeep_milli: int = 0
	for rule: UpkeepRule in recipe.upkeep:
		if _markets.is_traded(market_id, rule.good_id):
			upkeep_milli += IntMath.floor_div(rule.quantity * _markets.quote_buy(market_id, rule.good_id, 1) * 1000, rule.period_days * 24)
	var gain_milli: int = IntMath.floor_div(teams * int(state[KEY_EFFICIENCY]) * (revenue - inputs_cost) * 1000, FULL_EFFICIENCY_BP)
	return gain_milli - recipe.wage_per_hour * paid_heads * 1000 - upkeep_milli >= 0


## DIAGNÓSTICO (só leitura): o que o local via ANTES de decidir a hora: se o mercado compraria um lote de saída (e por que não) e as parcelas da conta da flag A (receita, insumos em moedas; folha, manutenção e ganho em milésimos).
func _diag_before(site_id: int, state: Dictionary, recipe: RecipeDef, has_buyer: bool) -> Dictionary:
	var seen: Dictionary = {"raw_buyer": has_buyer, "sell": "ok", "revenue": 0, "list": 0, "inputs": 0, "wages": 0, "upkeep": 0, "gain": 0}
	var market_id: int = _market_of(state)
	var teams: int = _batches_by_workers(state, recipe)
	if market_id == IdGenerator.NO_ID or teams < 1:
		return seen
	for good_id: String in recipe.outputs:
		var quantity: int = mini(recipe.outputs[good_id], _max_order)
		var quoted: TradeEngine.Outcome = _engine.quote(market_id, good_id, quantity, TradeEngine.SIDE_SELL, site_id)
		seen["list"] += _markets.quote_sell(market_id, good_id, quantity)
		if not quoted.result.ok:
			seen["sell"] = quoted.result.code
		elif _ledger != null and _ledger.balance_of(market_id) < quoted.total:
			seen["sell"] = "MARKET_NO_FUNDS"
		else:
			seen["revenue"] += quoted.total
	for good_id: String in recipe.inputs:
		seen["inputs"] += _markets.quote_buy(market_id, good_id, recipe.inputs[good_id])
	var paid_heads: int = mini((state[KEY_WORKERS] as Array).size(), teams * recipe.workers_per_batch) if ExpFlags.has("B") else (state[KEY_WORKERS] as Array).size()
	for rule: UpkeepRule in recipe.upkeep:
		if _markets.is_traded(market_id, rule.good_id):
			seen["upkeep"] += IntMath.floor_div(rule.quantity * _markets.quote_buy(market_id, rule.good_id, 1) * 1000, rule.period_days * 24)
	seen["wages"] = recipe.wage_per_hour * paid_heads * 1000
	seen["gain"] = IntMath.floor_div(teams * int(state[KEY_EFFICIENCY]) * (int(seen["revenue"]) - int(seen["inputs"])) * 1000, FULL_EFFICIENCY_BP)
	# Autoconferência: a mesma conta da flag A tem de dar o mesmo veredito.
	if (int(seen["gain"]) - int(seen["wages"]) - int(seen["upkeep"]) >= 0) != _pays_off(site_id, state, recipe):
		ExpFlags.note("selfcheck_mismatch")
	return seen


## DIAGNÓSTICO (só leitura): um motivo por local e por hora, DEPOIS da compra e antes da venda.
func _diag_after(site_id: int, state: Dictionary, recipe: RecipeDef, seen: Dictionary, has_buyer: bool, reason: String) -> void:
	var cause: String = "ran"
	var staffed: bool = _batches_by_workers(state, recipe) >= 1
	if not staffed:
		cause = "no_worker"
	elif not bool(seen["raw_buyer"]):
		cause = "no_buyer:%s" % seen["sell"]
	elif not has_buyer:
		cause = "a_block:%s" % (seen["sell"] if str(seen["sell"]) != "ok" else "negative_margin")
	elif reason == NO_INPUT:
		cause = "no_input:%s" % _diag_input_problem(site_id, state, recipe)
	elif reason == OUTPUT_FULL:
		cause = "inventory_full"
	elif reason == NO_FUNDS:
		cause = "no_wage_funds"
	ExpFlags.note("h|%d|%s" % [site_id, cause])
	if staffed:
		ExpFlags.note("m|%d|n" % site_id)
		for key: String in ["revenue", "list", "inputs", "wages", "upkeep", "gain"]:
			ExpFlags.note("m|%d|%s" % [site_id, key], int(seen[key]))


func _diag_input_problem(site_id: int, state: Dictionary, recipe: RecipeDef) -> String:
	var market_id: int = _market_of(state)
	for good_id: String in _sorted(recipe.inputs):
		if _goods.quantity_of(site_id, good_id) >= recipe.inputs[good_id]:
			continue
		var missing: int = mini(recipe.inputs[good_id] * _batches_by_workers(state, recipe) - _goods.quantity_of(site_id, good_id), _max_order)
		var quoted: TradeEngine.Outcome = _engine.quote(market_id, good_id, missing, TradeEngine.SIDE_BUY, site_id)
		if not quoted.result.ok:
			return "%s:%s" % [quoted.result.code, good_id]
		if _ledger != null and _ledger.balance_of(site_id) < quoted.total:
			return "SITE_NO_FUNDS:%s" % good_id
		return "OTHER:%s" % good_id
	return "NONE"


## (1) Compra o que falta: os insumos dos `batches` lotes que a equipe faz (0 sem comprador) e o bem de uma regra de manutenção vencida.
func _buy_what_is_missing(site_id: int, state: Dictionary, recipe: RecipeDef, batches: int) -> void:
	var market_id: int = _market_of(state)
	if market_id == IdGenerator.NO_ID:
		return
	for good_id: String in _sorted(recipe.inputs):
		_buy(site_id, market_id, good_id, recipe.inputs[good_id] * batches - _goods.quantity_of(site_id, good_id))
	var upkeep: Dictionary = state[KEY_UPKEEP]
	for rule: UpkeepRule in recipe.upkeep:
		# E4b flag G (EXTRA): a manutenção só é comprada por quem tem lotes a fazer (em operação); parado não gasta.
		if ExpFlags.has("G") and batches < 1:
			break
		if int(upkeep[rule.good_id]) >= rule.period_days:
			_buy(site_id, market_id, rule.good_id, rule.quantity - _goods.quantity_of(site_id, rule.good_id))


## Compra `missing` unidades em ordens de até a ordem máxima; para na primeira que falhar (o que falta aparece como `NO_INPUT` ou como manutenção não paga).
func _buy(site_id: int, market_id: int, good_id: String, missing: int) -> void:
	var left: int = missing
	while left > 0:
		var quantity: int = mini(left, _max_order)
		if not _engine.execute(site_id, market_id, good_id, quantity, TradeEngine.SIDE_BUY).result.ok:
			return
		left -= quantity


## (2) Por que o local não produz nesta hora (texto vazio = produz): equipe, insumos de um lote e espaço para os produtos de um lote.
func _stop_reason(site_id: int, state: Dictionary, recipe: RecipeDef) -> String:
	if _batches_by_workers(state, recipe) < 1:
		return NO_WORKER
	for good_id: String in recipe.inputs:
		if _goods.quantity_of(site_id, good_id) < recipe.inputs[good_id]:
			return NO_INPUT
	if not _goods.has_room_for(site_id, recipe.outputs):
		return OUTPUT_FULL
	return ""


## (3) Quantas equipes rodam e quem recebe: `[equipes, pagos]`. Se a folha inteira cabe na conta do local (ou não há `Ledger` ou salário), todas as equipes rodam e todos recebem, como antes. Senão (LW-094b, regra P, PROPOSTA: folha parcial
## por equipe), o MAIOR número de equipes inteiras que cabe no dinheiro E que o local consegue rodar nesta hora (no máximo os lotes que os insumos e o espaço permitem, `_batches_possible`: assim nenhum trabalho pago se perde no teto do
## progresso), com os trabalhadores girados pela hora absoluta (`SupplyRules.rotated_team`); se a janela da hora tem uma conta fechada ou no teto de saldo, tenta as janelas seguintes. 0 equipes = `NO_FUNDS` (ninguém recebe, nada roda,
## ninguém é demitido: DEC-169).
func _payroll_plan(site_id: int, state: Dictionary, recipe: RecipeDef, hour: int) -> Array:
	var teams: int = _batches_by_workers(state, recipe)
	var workers: Array[int] = []
	workers.assign(state[KEY_WORKERS])
	# E4b flag B: folha só da equipe do lote (`workers_per_batch` x lotes que rodam), em rodízio pela hora absoluta entre os atribuídos; as equipes inteiras que não cabem no caixa saem uma a uma (como na folha parcial).
	if ExpFlags.has("B"):
		for paid_teams: int in range(mini(teams, _batches_possible(site_id, recipe)), 0, -1):
			var team: Array[int] = SupplyRules.rotated_team(workers, hour, paid_teams * recipe.workers_per_batch)
			if _payer == null or _payer.can_pay(site_id, recipe.wage_per_hour, team):
				return [paid_teams, team]
		return [0, [] as Array[int]]
	if _payer == null or _payer.can_pay(site_id, recipe.wage_per_hour, workers):
		return [teams, workers]
	for paid_teams: int in range(mini(teams, _batches_possible(site_id, recipe)), 0, -1):
		var size: int = paid_teams * recipe.workers_per_batch
		for shift: int in workers.size() if size < workers.size() else 0:
			var team: Array[int] = SupplyRules.rotated_team(workers, hour + shift, size)
			if _payer.can_pay(site_id, recipe.wage_per_hour, team):
				return [paid_teams, team]
	return [0, [] as Array[int]]


## Quantos lotes os insumos que o local tem e o espaço do inventário dele permitem fazer em seguida (a mesma conta de `_batch_is_possible`, lote após lote, sem mexer em nada).
func _batches_possible(site_id: int, recipe: RecipeDef) -> int:
	var batches: int = recipe.max_batches_per_hour
	var delta: int = 0
	for good_id: String in recipe.inputs:
		batches = mini(batches, IntMath.floor_div(_goods.quantity_of(site_id, good_id), recipe.inputs[good_id]))
		delta -= recipe.inputs[good_id] * _goods_weight(good_id)
	for good_id: String in recipe.outputs:
		delta += recipe.outputs[good_id] * _goods_weight(good_id)
	if delta > 0:
		batches = mini(batches, IntMath.floor_div(_goods.capacity_of(site_id) - _goods.weight_of(site_id), delta))
	return maxi(batches, 0)


## (3) Paga a folha de `payees` (só depois de `_payroll_plan`) e anuncia UM `WagesPaid` do local nesta hora, com a lista dos pagos.
func _pay_wages(site_id: int, recipe: RecipeDef, payees: Array[int], events: Array[SimEvent]) -> void:
	if _payer == null or recipe.wage_per_hour <= 0:
		return
	var paid: Result = _payer.pay(site_id, recipe.wage_per_hour, payees)
	if not paid.ok:
		push_error("ProductionBook.hour_step: a folha do local %d não foi paga: %s" % [site_id, paid.message])
		return
	events.append(WagesPaid.new(site_id, recipe.wage_per_hour, payees))


## (4) Soma `eficiência × equipes que rodam` (as pagas) ao progresso e faz um lote por 10000 acumulados, até onde os insumos e o espaço deixam; o resto passa para a hora seguinte.
func _run_batches(site_id: int, state: Dictionary, recipe: RecipeDef, teams: int) -> void:
	var progress: int = int(state[KEY_PROGRESS]) + int(state[KEY_EFFICIENCY]) * teams
	while progress >= FULL_EFFICIENCY_BP and _batch_is_possible(site_id, recipe):
		for good_id: String in recipe.inputs:
			_goods.destroy(site_id, good_id, recipe.inputs[good_id], GoodsStore.REASON_CONSUMED)
		for good_id: String in recipe.outputs:
			_goods.create(site_id, good_id, recipe.outputs[good_id], GoodsStore.REASON_PRODUCED)
			if ExpFlags.counting:
				ExpFlags.tally("out|%d|%s" % [site_id, good_id], recipe.outputs[good_id])
		if ExpFlags.counting:
			ExpFlags.tally("batch|%d" % site_id)
		progress -= FULL_EFFICIENCY_BP
	state[KEY_PROGRESS] = mini(progress, FULL_EFFICIENCY_BP - 1)


func _batch_is_possible(site_id: int, recipe: RecipeDef) -> bool:
	for good_id: String in recipe.inputs:
		if _goods.quantity_of(site_id, good_id) < recipe.inputs[good_id]:
			return false
	var freed: int = 0
	for good_id: String in recipe.inputs:
		freed += recipe.inputs[good_id] * _goods_weight(good_id)
	var needed: int = 0
	for good_id: String in recipe.outputs:
		needed += recipe.outputs[good_id] * _goods_weight(good_id)
	return _goods.weight_of(site_id) - freed + needed <= _goods.capacity_of(site_id)


func _goods_weight(good_id: String) -> int:
	return _goods.weight_per_unit(good_id)


## (5) Vende ao mercado do povoado o produto que o local tem, até o espaço que o teto de compra deixa; o que sobra fica no inventário do local.
func _sell_surplus(site_id: int, state: Dictionary, recipe: RecipeDef) -> void:
	var market_id: int = _market_of(state)
	if market_id == IdGenerator.NO_ID:
		return
	for good_id: String in _sorted(recipe.outputs):
		var space: int = _markets.buy_cap_of(market_id, good_id) - _goods.quantity_of(market_id, good_id)
		var left: int = mini(_goods.quantity_of(site_id, good_id), space)
		while left > 0:
			var quantity: int = mini(left, _max_order)
			if not _engine.execute(site_id, market_id, good_id, quantity, TradeEngine.SIDE_SELL).result.ok:
				return
			left -= quantity


func _sorted(table: Dictionary[String, int]) -> Array[String]:
	var keys: Array[String] = []
	keys.assign(table.keys())
	keys.sort()
	return keys


## Devolve o estado montado, ou o TEXTO do problema (o chamador o prefixa com o local).
func _parse_site(site_id: int, raw_entry: Variant) -> Variant:
	if not _book.has_owner(site_id) or _book.kind_of(site_id) != KIND_SITE or typeof(raw_entry) != TYPE_DICTIONARY:
		return "esperado o ID de um dono do tipo '%s' e um objeto" % KIND_SITE
	var entry: Dictionary = raw_entry
	var recipe_id: Variant = entry.get(KEY_RECIPE)
	if typeof(recipe_id) != TYPE_STRING or not _recipes.has(str(recipe_id)):
		return "'%s' deve ser o id de uma receita (%s)" % [KEY_RECIPE, ", ".join(_recipes.keys())]
	var recipe: RecipeDef = _recipes[str(recipe_id)]
	for field: String in [KEY_SETTLEMENT, KEY_PLACE]:
		if typeof(entry.get(field)) != TYPE_STRING or str(entry[field]).is_empty():
			return "'%s' deve ser texto não vazio" % field
	for field: String in [KEY_WANTED, KEY_EFFICIENCY, KEY_PROGRESS]:
		if not EconomyJson.is_int_like(entry.get(field)):
			return "'%s' deve ser um inteiro" % field
	var wanted: int = EconomyJson.to_int(entry[KEY_WANTED])
	var efficiency: int = EconomyJson.to_int(entry[KEY_EFFICIENCY])
	var progress: int = EconomyJson.to_int(entry[KEY_PROGRESS])
	if wanted < 1 or efficiency < _params.min_efficiency_bp or efficiency > FULL_EFFICIENCY_BP or progress < 0 or progress >= FULL_EFFICIENCY_BP:
		return "'%s' deve ser 1 ou mais, '%s' de %d a %d e '%s' de 0 a %d" % [KEY_WANTED, KEY_EFFICIENCY, _params.min_efficiency_bp, FULL_EFFICIENCY_BP, KEY_PROGRESS, FULL_EFFICIENCY_BP - 1]
	var stopped: Variant = entry.get(KEY_STOPPED)
	var reason: Variant = entry.get(KEY_REASON)
	if typeof(stopped) != TYPE_BOOL or typeof(reason) != TYPE_STRING or bool(stopped) != REASONS.has(str(reason)) or (not bool(stopped) and not str(reason).is_empty()):
		return "'%s' deve ser verdadeiro ou falso e '%s' um motivo de %s só quando parado" % [KEY_STOPPED, KEY_REASON, ", ".join(REASONS)]
	var workers: Array[int] = []
	var raw_workers: Variant = entry.get(KEY_WORKERS)
	if typeof(raw_workers) != TYPE_ARRAY:
		return "'%s' deve ser uma lista de IDs" % KEY_WORKERS
	for raw_worker: Variant in raw_workers:
		if not EconomyJson.is_int_like(raw_worker) or EconomyJson.to_int(raw_worker) < IdGenerator.FIRST_ID or (workers.size() > 0 and EconomyJson.to_int(raw_worker) <= workers[workers.size() - 1]):
			return "'%s' deve ter IDs inteiros positivos, em ordem crescente e sem repetição" % KEY_WORKERS
		workers.append(EconomyJson.to_int(raw_worker))
	var raw_upkeep: Variant = entry.get(KEY_UPKEEP)
	if typeof(raw_upkeep) != TYPE_DICTIONARY or (raw_upkeep as Dictionary).size() != recipe.upkeep.size():
		return "'%s' deve ter exatamente as %d regras de manutenção da receita" % [KEY_UPKEEP, recipe.upkeep.size()]
	var upkeep: Dictionary = {}
	for rule: UpkeepRule in recipe.upkeep:
		var days: Variant = (raw_upkeep as Dictionary).get(rule.good_id)
		if not EconomyJson.is_int_like(days) or EconomyJson.to_int(days) < 0:
			return "'%s' deve ter um inteiro de 0 ou mais para '%s'" % [KEY_UPKEEP, rule.good_id]
		upkeep[rule.good_id] = EconomyJson.to_int(days)
	return {KEY_SETTLEMENT: str(entry[KEY_SETTLEMENT]), KEY_PLACE: str(entry[KEY_PLACE]), KEY_RECIPE: str(recipe_id), KEY_WANTED: wanted, KEY_WORKERS: workers, KEY_EFFICIENCY: efficiency, KEY_PROGRESS: progress, KEY_STOPPED: bool(stopped), KEY_REASON: str(reason), KEY_UPKEEP: upkeep}


func _invalid_save(detail: String) -> Result:
	return Result.failure(EconomyCodes.INVALID_SAVE, "ProductionBook.load_from: %s." % detail)
