class_name FlowEquivalenceRun
extends RefCounted
## SP7 (LW-101; docs/modules/economy.md, 9.16; relatório em docs/economia/sp7_equivalencia_fluxo.md): UM cenário da medição que compara os comerciantes (caravanas) com o fluxo agregado, sem janela e sem `npc`. SÓ `world` + `economy` dentro do `SimulationRunner` (cadência de 1 minuto), dados REAIS, build de desenvolvimento, sem produção, postos nem contratos (ninguém mais mexe em bens ou dinheiro) e só a `route_a_b` aberta (a A-C e a B-C fecham; o mercado C fica inerte).
## Cenário A: só o MOTORISTA (comerciantes roteirizados, chave do fluxo DESLIGADA). Cenário B: só o fluxo (chave LIGADA na A-B). Mesma semente, mesmo desvio inicial e mesma produção EXÓGENA nos dois.
## [HIP] ESCOLHAS da medição, não regras do jogo: (1) o motorista copia `MerchantTrade.best_plan` (maior `net_profit` do mercado onde está), age a cada 10 minutos, NÃO dorme (`daytime` o limita a 06:00-18:00) e começa no mercado A; (2) desvio inicial por `request_set_stock`: pão em A a 3x o alvo e em B a 0,25x, lenha ao contrário; (3) produção e consumo às 12:00, por `request_set_stock`: pão +20 em A e -20 em B, lenha +15 em B e -15 em A (consumo limitado ao estoque); na mesma hora a produção vem ANTES do motorista; (4) a amostra do dia é às 23:59, antes do `close_day`; (5) o jogo começa às 23:00 do "dia 0" (uma hora de preparo, sem amostra) para que o 1º envio do fluxo (00:00) e a 1ª partida do motorista fiquem a 1 hora um do outro.
## Volume: B = lotes de `peek_flow_lots` lidos à 01:00 (`departed_at` do dia; entregue = enviado menos o que sobra no lote às 23:59); A = o que o motorista pede em `request_start_caravan`; entregue = lote menos a sobra no inventário do comerciante.

const WORLD_DIR: String = "res://data/world"
const SCENARIO_CARAVANS: String = "A"
const SCENARIO_FLOW: String = "B"
const SETTLEMENT_A: String = "test_settlement_a"
const SETTLEMENT_B: String = "test_settlement_b"
const SETTLEMENT_C: String = "test_settlement_c"
const ROUTE_A_B: String = "route_a_b"
const CLOSED_ROUTES: Array[String] = ["route_a_c", "route_b_c"]
const BREAD: String = "bread"
const WOOD: String = "wood"
const ACTIVE_GOODS: Array[String] = [BREAD, WOOD]
const SURPLUS_FACTOR: int = 3
const SCARCE_DIVISOR: int = 4
const BREAD_PER_DAY: int = 20
const WOOD_PER_DAY: int = 15
const MINUTES_PER_DAY: int = SimClock.MINUTES_PER_HOUR * SimClock.HOURS_PER_DAY
const FIRST_DAY_MINUTE: int = MINUTES_PER_DAY
const START_MINUTE: int = FIRST_DAY_MINUTE - SimClock.MINUTES_PER_HOUR
const DRIVER_PERIOD_MIN: int = 10
const LOTS_READ_MINUTE: int = 60
const PRODUCTION_MINUTE: int = 720
const SAMPLE_MINUTE: int = MINUTES_PER_DAY - 1
const DAYTIME_FROM_MIN: int = 360
const DAYTIME_TO_MIN: int = 1080
const BP: int = 10000
const DRIFT_WINDOW_DAYS: int = 30
const CSV_HEADER: String = "day,market,good,stock_a,stock_b,price_a,price_b,target,money_a,money_b,transit_a,transit_b"
## PROPOSTA de limite aceitável (a decisão é de Arthur): o relatório diz se passou.
const LIMIT_PRICE_MEAN_BP: int = 500
const LIMIT_STOCK_MEAN_BP: int = 1000
const LIMIT_PRICE_P95_BP: int = 1500
const LIMIT_RATIO_MIN_PERMILLE: int = 850
const LIMIT_RATIO_MAX_PERMILLE: int = 1150

var scenario: String = ""
var runner: SimulationRunner
var module: EconomyModule
var routes: WorldModule
var market_a: int = 0
var market_b: int = 0
var traders: Array[int] = []
var samples: Array[Sample] = []
var departures: Array[int] = []
var problems: Array[String] = []
var sent: int = 0
var delivered: int = 0
var movements: int = 0
var refused_starts: int = 0
var stock_refusals: int = 0
var zero_money_days: int = 0
var money_floor: int = -1
var validate_problems: int = 0
var conserved: bool = true
var _daytime: bool = false
var _trader_market: Dictionary[int, int] = {}
var _trips: Dictionary[int, Trip] = {}
var _day_lots: Dictionary[int, int] = {}


## Uma linha do CSV de um cenário: o estado de um (mercado, bem) às 23:59 do dia.
class Sample:
	extends RefCounted

	var day: int
	var settlement_id: String
	var good_id: String
	var stock: int
	var target: int
	var price: int
	var money: int
	var transit: int

	func _init(day_number: int, settlement: String, good: String, units: int, target_units: int, table_price: int, balance: int, in_transit: int) -> void:
		day = day_number
		settlement_id = settlement
		good_id = good
		stock = units
		target = target_units
		price = table_price
		money = balance
		transit = in_transit


## Uma viagem do motorista em andamento: o bem, o lote e o que o comerciante já tinha do bem antes de partir.
class Trip:
	extends RefCounted

	var good_id: String
	var quantity: int
	var held_before: int

	func _init(good: String, units: int, held: int) -> void:
		good_id = good
		quantity = units
		held_before = held


## Os números de um par de cenários, tudo em inteiros: erros em pontos-base (1 = 0,01%) e médias absolutas em centésimos de unidade.
class Summary:
	extends RefCounted

	var count: int = 0
	var stock_abs_mean_x100: int = 0
	var stock_rel_mean_bp: int = 0
	var price_abs_mean_x100: int = 0
	var price_rel_mean_bp: int = 0
	var stock_rel_p95_bp: int = 0
	var price_rel_p95_bp: int = 0
	var stock_rel_first_bp: int = 0
	var stock_rel_last_bp: int = 0
	var price_rel_first_bp: int = 0
	var price_rel_last_bp: int = 0


## Os argumentos da linha de comando (`--days N --seed S --traders K [--daytime] [--risk-bp N] [--cap N]`); `error` vazio se valem.
class Options:
	extends RefCounted

	var error: String = ""
	var days: int = 365
	var world_seed: int = 1
	var traders: int = 2
	var daytime: bool = false
	var risk_bp: int = -1
	var daily_cap: int = -1

	static func parse(arguments: PackedStringArray) -> Options:
		var options: Options = Options.new()
		var index: int = 0
		while index < arguments.size():
			var flag: String = arguments[index]
			if flag == "--daytime":
				options.daytime = true
				index += 1
				continue
			var value: String = arguments[index + 1] if index + 1 < arguments.size() else ""
			if not ["--days", "--seed", "--traders", "--risk-bp", "--cap"].has(flag) or not value.is_valid_int():
				options.error = "argumento inválido: '%s %s'. Uso: tools/measure_flow_equivalence [--days N] [--seed S] [--traders K] [--daytime] [--risk-bp N] [--cap N]" % [flag, value]
				return options
			var number: int = value.to_int()
			if flag != "--seed" and number < (0 if flag == "--risk-bp" else 1):
				options.error = "valor fora da faixa: '%s %s' (--days, --traders e --cap pedem 1 ou mais; --risk-bp, 0 ou mais)" % [flag, value]
				return options
			match flag:
				"--days":
					options.days = number
				"--seed":
					options.world_seed = number
				"--traders":
					options.traders = number
				"--risk-bp":
					options.risk_bp = number
				_:
					options.daily_cap = number
			index += 2
		return options

	## Só os parâmetros do fluxo que a linha de comando trocou (em memória; o `flow_params.json` não muda).
	func flow_overrides() -> Dictionary:
		var overrides: Dictionary = {}
		if risk_bp >= 0:
			overrides["risk_bp_per_point"] = risk_bp
		if daily_cap > 0:
			overrides["daily_cap_units"] = daily_cap
		return overrides


## O `RouteService` com as rotas reais dos dados (a mesma montagem do `CaravanRig`, sem importar de `tests/`).
static func load_routes() -> RouteService:
	var terrain: TerrainLoader.LoadResult = TerrainLoader.load_dir(WORLD_DIR)
	var settlements: SettlementLoader.LoadResult = SettlementLoader.load_dir(WORLD_DIR, terrain.terrain)
	var loaded: RouteLoader.LoadResult = RouteLoader.load_dir(WORLD_DIR, settlements.settlements)
	if not loaded.result.ok:
		push_error(loaded.result.message)
	return RouteService.new(loaded.routes, settlements.settlements)


## O cenário pronto no minuto de partida (23:00 do "dia 0"), com o desvio inicial já posto e as rotas C fechadas. `flow_overrides`: parâmetros do fluxo trocados em memória (plano B da medição).
static func create(route_service: RouteService, scenario_id: String, world_seed: int, trader_count: int, daytime: bool, flow_overrides: Dictionary = {}) -> FlowEquivalenceRun:
	var rig: FlowEquivalenceRun = FlowEquivalenceRun.new()
	rig.scenario = scenario_id
	rig._daytime = daytime
	var definitions: EconomyDefinitions = EconomySetup.from_dir(EconomySetup.DEFAULT_DIR, true).definitions
	definitions.caravan_params = CaravanParamsLoader.load_dir(EconomySetup.DEFAULT_DIR).params
	var flow_record: Dictionary = FlowParamsLoader.load_dir(EconomySetup.DEFAULT_DIR).params.to_record()
	flow_record.merge(flow_overrides, true)
	definitions.flow_params = FlowParams.new(flow_record)
	definitions.recipes = {}
	definitions.production_sites = []
	definitions.service_posts = []
	definitions.contract_templates = []
	rig.routes = WorldModule.new(route_service, true)
	rig.module = EconomyModule.new(false, definitions, rig.routes)
	rig.runner = SimulationRunner.new(world_seed, START_MINUTE)
	for entry: Array in [["world", rig.routes], ["economy", rig.module]]:
		if not rig.runner.register_module(entry[0], entry[1]).ok:
			rig.problems.append("módulo '%s' não registrado" % entry[0])
	rig._start(trader_count)
	return rig


## Roda `days` dias inteiros (do "dia 1", a partir da 00:00, ao fim do último, 23:59).
func run(days: int) -> void:
	advance_to(FIRST_DAY_MINUTE + days * MINUTES_PER_DAY)


## Avança com as ações do cenário até o relógio chegar a `minute`; as ações do próprio `minute` ficam para a chamada seguinte.
func advance_to(minute: int) -> void:
	while _now() < minute:
		var now: int = _now()
		_act(now)
		runner.run_steps(mini(_next_event(now), minute) - now)


func state_hash() -> String:
	return str(runner.world.state_hash())


## Sem problema de montagem, bens e dinheiro conservados e `validate` limpo em todos os dias.
func is_clean() -> bool:
	return problems.is_empty() and conserved and validate_problems == 0


## O dinheiro que ficou com os comerciantes (o motorista não gasta nem devolve; no cenário B não há comerciante).
func traders_money() -> int:
	var total: int = 0
	for trader_id: int in traders:
		total += module.peek_balance(trader_id).balance
	return total


func release() -> void:
	runner.finish()


func _now() -> int:
	return runner.world.context.clock.total_minutes()


func _start(trader_count: int) -> void:
	runner.start_new_game(func(scheduler: Scheduler) -> void: scheduler.configure_module("economy", 1))
	market_a = module.peek_market_of(SETTLEMENT_A).market_id
	market_b = module.peek_market_of(SETTLEMENT_B).market_id
	for route_id: String in CLOSED_ROUTES:
		if not routes.request_close_route(route_id).ok:
			problems.append("a rota '%s' não fechou" % route_id)
	runner.world.context.events.dispatch()
	_set_stock(market_a, BREAD, _row_of(market_a, BREAD, "target_stock") * SURPLUS_FACTOR)
	_set_stock(market_b, BREAD, IntMath.floor_div(_row_of(market_b, BREAD, "target_stock"), SCARCE_DIVISOR))
	_set_stock(market_a, WOOD, IntMath.floor_div(_row_of(market_a, WOOD, "target_stock"), SCARCE_DIVISOR))
	_set_stock(market_b, WOOD, _row_of(market_b, WOOD, "target_stock") * SURPLUS_FACTOR)
	if scenario == SCENARIO_FLOW:
		if not module.request_set_flow_enabled(ROUTE_A_B, true).ok:
			problems.append("a chave do fluxo não ligou")
		return
	for _index: int in range(trader_count):
		var trader_id: int = runner.world.context.ids.next_id()
		if not module.request_open_owner(trader_id, EconomyModule.KIND_MERCHANT).ok:
			problems.append("o comerciante %d não abriu" % trader_id)
		traders.append(trader_id)
		_trader_market[trader_id] = market_a


## O próximo minuto com ação: o próximo múltiplo de 10 ou a amostra das 23:59, o que vier antes.
func _next_event(now: int) -> int:
	var next_tick: int = now + DRIVER_PERIOD_MIN - now % DRIVER_PERIOD_MIN
	var sample_at: int = now - now % MINUTES_PER_DAY + SAMPLE_MINUTE
	return sample_at if sample_at > now and sample_at < next_tick else next_tick


## As ações do minuto `now`, nesta ordem: ler os lotes (B, 01:00), produção e consumo (12:00), motorista (A, a cada 10 minutos) e amostra (23:59, do dia 1 em diante).
func _act(now: int) -> void:
	var minute: int = now % MINUTES_PER_DAY
	if minute == LOTS_READ_MINUTE and scenario == SCENARIO_FLOW:
		_read_lots(now - LOTS_READ_MINUTE)
	if minute == PRODUCTION_MINUTE:
		_add_stock(market_a, BREAD, BREAD_PER_DAY)
		_add_stock(market_b, BREAD, -BREAD_PER_DAY)
		_add_stock(market_b, WOOD, WOOD_PER_DAY)
		_add_stock(market_a, WOOD, -WOOD_PER_DAY)
	if scenario == SCENARIO_CARAVANS and driver_acts_at(minute, _daytime):
		_drive(now)
	if minute == SAMPLE_MINUTE and now >= FIRST_DAY_MINUTE:
		_sample(IntMath.floor_div(now, MINUTES_PER_DAY))


## Se o motorista age no minuto `minute_of_day` (0 a 1439): nos múltiplos de 10 minutos; com `daytime`, só de 06:00 (inclusive) a 18:00 (exclusive).
static func driver_acts_at(minute_of_day: int, daytime: bool) -> bool:
	return minute_of_day % DRIVER_PERIOD_MIN == 0 and (not daytime or (minute_of_day >= DAYTIME_FROM_MIN and minute_of_day < DAYTIME_TO_MIN))


## O motorista: cada comerciante sem caravana, no mercado onde está, parte com o plano de maior `net_profit` (empate: o primeiro, o de menor destino).
func _drive(now: int) -> void:
	for trader_id: int in traders:
		if module.peek_caravan(trader_id).found:
			continue
		_close_trip(trader_id)
		var origin: int = _trader_market[trader_id]
		var best: CaravanReplies.PlanQuery = best_plan_of(module.peek_trade_plans(trader_id, origin).plans)
		if best == null:
			continue
		var held: int = _held(trader_id, best.good_id)
		if not module.request_start_caravan(trader_id, origin, best.destination_market_id, best.good_id, best.quantity).result.ok:
			refused_starts += 1
			continue
		_trips[trader_id] = Trip.new(best.good_id, best.quantity, held)
		_trader_market[trader_id] = best.destination_market_id
		departures.append(now)
		sent += best.quantity
		movements += 1


## O plano de maior `net_profit`; no empate, o primeiro da lista: a MESMA escolha de `MerchantTrade.best_plan` (src/sim/npc/trade/merchant_trade.gd). Nulo se a lista é vazia.
static func best_plan_of(plans: Array[CaravanReplies.PlanQuery]) -> CaravanReplies.PlanQuery:
	var best: CaravanReplies.PlanQuery = null
	for plan: CaravanReplies.PlanQuery in plans:
		if best == null or plan.net_profit > best.net_profit:
			best = plan
	return best


## Fecha a viagem que acabou: entregue = lote menos o que sobrou no inventário (a venda na chegada deixa a sobra com o comerciante). A viagem ainda na estrada quando a corrida termina NÃO fecha: o `enviado` de A a conta (na partida) e o `entregue`, não.
func _close_trip(trader_id: int) -> void:
	if not _trips.has(trader_id):
		return
	var trip: Trip = _trips[trader_id]
	delivered += maxi(trip.quantity - maxi(_held(trader_id, trip.good_id) - trip.held_before, 0), 0)
	_trips.erase(trader_id)


## O fluxo: os lotes que saíram à 00:00 do dia (`day_start`), lidos à 01:00.
func _read_lots(day_start: int) -> void:
	for lot: FlowReplies.LotQuery in module.peek_flow_lots(ROUTE_A_B).rows:
		if lot.departed_at == day_start:
			sent += lot.quantity
			movements += 1
			_day_lots[lot.lot_id] = lot.quantity


## As 23:59: confere o dia e grava uma linha por (mercado, bem); fecha o entregue dos lotes do dia (o que não está mais no lote chegou).
func _sample(day: int) -> void:
	var caravans: Array[CaravanReplies.CaravanQuery] = module.peek_caravans().caravans
	var lots: Array[FlowReplies.LotQuery] = module.peek_flow_lots(ROUTE_A_B).rows
	var checked: bool = module.peek_goods_conservation().ok and module.peek_conservation().ok
	conserved = conserved and checked
	validate_problems += module.validate().size()
	for lot: FlowReplies.LotQuery in lots:
		if _day_lots.has(lot.lot_id):
			_day_lots[lot.lot_id] -= lot.quantity
	for lot_id: int in _day_lots:
		delivered += _day_lots[lot_id]
	_day_lots.clear()
	for market_id: int in [market_a, market_b]:
		var money: int = module.peek_balance(market_id).balance
		zero_money_days += 1 if money == 0 else 0
		money_floor = money if money_floor < 0 else mini(money_floor, money)
		var market: EconomyReplies.MarketQuery = module.peek_market(market_id)
		for row: Dictionary in market.rows:
			var good_id: String = str(row["good_id"])
			samples.append(Sample.new(day, market.settlement_id, good_id, int(row["stock"]), int(row["target_stock"]), int(row["price"]), money, _in_transit(market_id, good_id, caravans, lots)))


func _in_transit(market_id: int, good_id: String, caravans: Array[CaravanReplies.CaravanQuery], lots: Array[FlowReplies.LotQuery]) -> int:
	var total: int = 0
	for caravan: CaravanReplies.CaravanQuery in caravans:
		total += caravan.quantity if caravan.destination_market_id == market_id and caravan.good_id == good_id else 0
	for lot: FlowReplies.LotQuery in lots:
		total += lot.quantity if lot.destination_market_id == market_id and lot.good_id == good_id else 0
	return total


func _held(owner_id: int, good_id: String) -> int:
	for row: Dictionary in module.peek_inventory(owner_id).rows:
		if str(row["good_id"]) == good_id:
			return int(row["quantity"])
	return 0


func _row_of(market_id: int, good_id: String, field: String) -> int:
	for row: Dictionary in module.peek_market(market_id).rows:
		if str(row["good_id"]) == good_id:
			return int(row[field])
	problems.append("o mercado %d não negocia '%s'" % [market_id, good_id])
	return 0


func _add_stock(market_id: int, good_id: String, delta: int) -> void:
	_set_stock(market_id, good_id, maxi(module.peek_stock(market_id, good_id).value + delta, 0), true)


func _set_stock(market_id: int, good_id: String, quantity: int, count_refusal: bool = false) -> void:
	var done: Result = module.request_set_stock(market_id, good_id, quantity)
	if done.ok:
		return
	if count_refusal:
		stock_refusals += 1
	else:
		problems.append("o estoque inicial de '%s' no mercado %d não coube: %s" % [good_id, market_id, done.message])


## As linhas de `samples` de um bem dentro de `goods` (todas se vazio), na mesma ordem (a correspondência por índice entre A e B se mantém).
static func filtered(rows: Array[Sample], goods: Array[String]) -> Array[Sample]:
	var kept: Array[Sample] = []
	for row: Sample in rows:
		if goods.is_empty() or goods.has(row.good_id):
			kept.append(row)
	return kept


## Compara A e B linha a linha (mesmo índice = mesmo dia, mercado e bem). Estoque: |a - b| sobre o alvo (mínimo 1); preço: |a - b| sobre o preço de A (mínimo 1). Janelas: os primeiros e os últimos `window_days` dias. p95: o posto 95% pelo método do vizinho mais próximo.
static func summarize(rows_a: Array[Sample], rows_b: Array[Sample], window_days: int = DRIFT_WINDOW_DAYS) -> Summary:
	var summary: Summary = Summary.new()
	summary.count = mini(rows_a.size(), rows_b.size())
	if summary.count == 0:
		return summary
	var last_day: int = 0
	for index: int in range(summary.count):
		last_day = maxi(last_day, rows_a[index].day)
	var stock_errors: Array[int] = []
	var price_errors: Array[int] = []
	var stock_abs: int = 0
	var price_abs: int = 0
	var first: Array[int] = [0, 0, 0]
	var last: Array[int] = [0, 0, 0]
	for index: int in range(summary.count):
		var left: Sample = rows_a[index]
		var right: Sample = rows_b[index]
		var stock_error: int = IntMath.floor_div(absi(left.stock - right.stock) * BP, maxi(left.target, 1))
		var price_error: int = IntMath.floor_div(absi(left.price - right.price) * BP, maxi(left.price, 1))
		stock_errors.append(stock_error)
		price_errors.append(price_error)
		stock_abs += absi(left.stock - right.stock)
		price_abs += absi(left.price - right.price)
		for window: Array in [[left.day <= window_days, first], [left.day > last_day - window_days, last]]:
			if window[0]:
				var sums: Array[int] = window[1]
				sums[0] += stock_error
				sums[1] += price_error
				sums[2] += 1
	summary.stock_abs_mean_x100 = IntMath.floor_div(stock_abs * 100, summary.count)
	summary.price_abs_mean_x100 = IntMath.floor_div(price_abs * 100, summary.count)
	summary.stock_rel_mean_bp = IntMath.floor_div(_total(stock_errors), summary.count)
	summary.price_rel_mean_bp = IntMath.floor_div(_total(price_errors), summary.count)
	summary.stock_rel_p95_bp = percentile_95(stock_errors)
	summary.price_rel_p95_bp = percentile_95(price_errors)
	summary.stock_rel_first_bp = IntMath.floor_div(first[0], maxi(first[2], 1))
	summary.price_rel_first_bp = IntMath.floor_div(first[1], maxi(first[2], 1))
	summary.stock_rel_last_bp = IntMath.floor_div(last[0], maxi(last[2], 1))
	summary.price_rel_last_bp = IntMath.floor_div(last[1], maxi(last[2], 1))
	return summary


static func percentile_95(values: Array[int]) -> int:
	if values.is_empty():
		return 0
	var ordered: Array[int] = []
	ordered.assign(values)
	ordered.sort()
	return ordered[clampi(IntMath.floor_div(95 * ordered.size() + 99, 100) - 1, 0, ordered.size() - 1)]


static func _total(values: Array[int]) -> int:
	var total: int = 0
	for value: int in values:
		total += value
	return total


## O CSV dos dois cenários lado a lado (cabeçalho e uma linha por dia, mercado e bem).
static func csv_lines(run_a: FlowEquivalenceRun, run_b: FlowEquivalenceRun) -> PackedStringArray:
	var lines: PackedStringArray = [CSV_HEADER]
	for index: int in range(mini(run_a.samples.size(), run_b.samples.size())):
		var left: Sample = run_a.samples[index]
		var right: Sample = run_b.samples[index]
		lines.append("%d,%s,%s,%d,%d,%d,%d,%d,%d,%d,%d,%d" % [left.day, left.settlement_id, left.good_id, left.stock, right.stock, left.price, right.price, left.target, left.money, right.money, left.transit, right.transit])
	return lines


## As linhas `#summary` (erros, volume, conferências) e `#limits` (a PROPOSTA de limite, com ok ou FALHOU), por escopo: `active` = pão e lenha (os bens com desvio e produção) e `all` = todos os bens.
static func summary_lines(run_a: FlowEquivalenceRun, run_b: FlowEquivalenceRun, window_days: int = DRIFT_WINDOW_DAYS) -> PackedStringArray:
	var lines: PackedStringArray = []
	var active: Summary = summarize(filtered(run_a.samples, ACTIVE_GOODS), filtered(run_b.samples, ACTIVE_GOODS), window_days)
	for entry: Array in [["active", active], ["all", summarize(run_a.samples, run_b.samples, window_days)]]:
		var found: Summary = entry[1]
		lines.append("#summary scope=%s rows=%d stock_abs_mean=%s stock_rel_mean_pct=%s stock_rel_p95_pct=%s stock_rel_first%d_pct=%s stock_rel_last%d_pct=%s price_abs_mean=%s price_rel_mean_pct=%s price_rel_p95_pct=%s price_rel_first%d_pct=%s price_rel_last%d_pct=%s" % [entry[0], found.count, fixed2(found.stock_abs_mean_x100), fixed2(found.stock_rel_mean_bp), fixed2(found.stock_rel_p95_bp), window_days, fixed2(found.stock_rel_first_bp), window_days, fixed2(found.stock_rel_last_bp), fixed2(found.price_abs_mean_x100), fixed2(found.price_rel_mean_bp), fixed2(found.price_rel_p95_bp), window_days, fixed2(found.price_rel_first_bp), window_days, fixed2(found.price_rel_last_bp)])
	for good_id: String in ACTIVE_GOODS:
		for settlement_id: String in [SETTLEMENT_A, SETTLEMENT_B]:
			lines.append("#series market=%s good=%s mean_stock_a=%d mean_stock_b=%d mean_price_a=%d mean_price_b=%d" % [settlement_id, good_id, _mean_of(run_a.samples, settlement_id, good_id, true), _mean_of(run_b.samples, settlement_id, good_id, true), _mean_of(run_a.samples, settlement_id, good_id, false), _mean_of(run_b.samples, settlement_id, good_id, false)])
	var sent_ratio: int = ratio_permille(run_b.sent, run_a.sent)
	var delivered_ratio: int = ratio_permille(run_b.delivered, run_a.delivered)
	lines.append("#summary volume sent_a=%d sent_b=%d delivered_a=%d delivered_b=%d ratio_sent_b_over_a=%s ratio_delivered_b_over_a=%s trips_a=%d lots_b=%d refused_starts_a=%d" % [run_a.sent, run_b.sent, run_a.delivered, run_b.delivered, fixed3(sent_ratio), fixed3(delivered_ratio), run_a.movements, run_b.movements, run_a.refused_starts])
	lines.append("#summary money_zero_days_a=%d money_zero_days_b=%d money_floor_a=%d money_floor_b=%d traders_money_end_a=%d stock_refusals_a=%d stock_refusals_b=%d" % [run_a.zero_money_days, run_b.zero_money_days, run_a.money_floor, run_b.money_floor, run_a.traders_money(), run_a.stock_refusals, run_b.stock_refusals])
	lines.append("#summary check conserved_a=%s conserved_b=%s validate_problems_a=%d validate_problems_b=%d setup_problems_a=%d setup_problems_b=%d" % [run_a.conserved, run_b.conserved, run_a.validate_problems, run_b.validate_problems, run_a.problems.size(), run_b.problems.size()])
	var in_range: bool = true
	for ratio: int in [sent_ratio, delivered_ratio]:
		in_range = in_range and ratio >= LIMIT_RATIO_MIN_PERMILLE and ratio <= LIMIT_RATIO_MAX_PERMILLE
	lines.append("#limits PROPOSTA (a decisão é de Arthur; escopo active): price_rel_mean<=%s%% %s; stock_rel_mean<=%s%% %s; volume_b_over_a em [%s, %s] %s; price_rel_p95<=%s%% %s" % [fixed2(LIMIT_PRICE_MEAN_BP), _verdict(active.price_rel_mean_bp <= LIMIT_PRICE_MEAN_BP), fixed2(LIMIT_STOCK_MEAN_BP), _verdict(active.stock_rel_mean_bp <= LIMIT_STOCK_MEAN_BP), fixed3(LIMIT_RATIO_MIN_PERMILLE), fixed3(LIMIT_RATIO_MAX_PERMILLE), _verdict(in_range), fixed2(LIMIT_PRICE_P95_BP), _verdict(active.price_rel_p95_bp <= LIMIT_PRICE_P95_BP)])
	return lines


## B sobre A em milésimos (A com no mínimo 1).
static func ratio_permille(volume_b: int, volume_a: int) -> int:
	return IntMath.floor_div(volume_b * 1000, maxi(volume_a, 1))


## Centésimos como "12.34" (também percentual: pontos-base / 100).
static func fixed2(value_x100: int) -> String:
	return "%s%d.%02d" % ["-" if value_x100 < 0 else "", IntMath.floor_div(absi(value_x100), 100), absi(value_x100) % 100]


static func fixed3(value_x1000: int) -> String:
	return "%d.%03d" % [IntMath.floor_div(value_x1000, 1000), value_x1000 % 1000]


static func _verdict(passed: bool) -> String:
	return "ok" if passed else "FALHOU"


## A média inteira do estoque (`stock`) ou do preço de um (mercado, bem) nos dias da amostra.
static func _mean_of(rows: Array[Sample], settlement_id: String, good_id: String, use_stock: bool) -> int:
	var total: int = 0
	var count: int = 0
	for row: Sample in rows:
		if row.settlement_id == settlement_id and row.good_id == good_id:
			total += row.stock if use_stock else row.price
			count += 1
	return IntMath.floor_div(total, maxi(count, 1))
