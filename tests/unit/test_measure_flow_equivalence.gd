extends GutTest
## SP7 (LW-101): a ferramenta de medição da equivalência entre comerciantes e fluxo (`tools/measure/flow_equivalence_run.gd`). 3 dias nos dois cenários, com a economia e as rotas REAIS: determinismo (mesmo `state_hash` e mesmo CSV), isolamento (só a A-B aberta; a C não se mexe; a chave do fluxo só no cenário B), desvio inicial igual, conservação diária, volume nos dois, o minuto de cada ação (motorista a cada 10 minutos, produção às 12:00, amostra às 23:59 antes do `close_day`) e a estatística em pares sintéticos (conta à mão).

const DAYS: int = 3
const SEED: int = 1
const DAY_ONE_NOON: int = FlowEquivalenceRun.FIRST_DAY_MINUTE + FlowEquivalenceRun.PRODUCTION_MINUTE
const BOTH: Array[String] = [FlowEquivalenceRun.SCENARIO_CARAVANS, FlowEquivalenceRun.SCENARIO_FLOW]

var _service: RouteService
var _runs: Array[FlowEquivalenceRun] = []


func before_all() -> void:
	_service = FlowEquivalenceRun.load_routes()


func after_each() -> void:
	for scenario_run: FlowEquivalenceRun in _runs:
		scenario_run.release()
	_runs.clear()


## O cenário pronto; `days` 0 deixa no minuto de partida (só o desvio inicial).
func _make(scenario_id: String, days: int = DAYS, daytime: bool = false, overrides: Dictionary = {}) -> FlowEquivalenceRun:
	var scenario_run: FlowEquivalenceRun = FlowEquivalenceRun.create(_service, scenario_id, SEED, 2, daytime, overrides)
	_runs.append(scenario_run)
	if days > 0:
		scenario_run.run(days)
	return scenario_run


## O estoque de cada bem de um mercado, na hora (bem -> estoque).
func _stocks(scenario_run: FlowEquivalenceRun, market_id: int) -> Dictionary:
	var stocks: Dictionary = {}
	for row: Dictionary in scenario_run.module.peek_market(market_id).rows:
		stocks[str(row["good_id"])] = int(row["stock"])
	return stocks


## "povoado|bem|estoque|preço" de cada linha dos dois mercados, na hora (a mesma forma das amostras).
func _live_lines(scenario_run: FlowEquivalenceRun) -> Array[String]:
	var lines: Array[String] = []
	for market_id: int in [scenario_run.market_a, scenario_run.market_b]:
		var market: EconomyReplies.MarketQuery = scenario_run.module.peek_market(market_id)
		for row: Dictionary in market.rows:
			lines.append("%s|%s|%d|%d" % [market.settlement_id, str(row["good_id"]), int(row["stock"]), int(row["price"])])
	return lines


func _sample_lines(scenario_run: FlowEquivalenceRun, day: int) -> Array[String]:
	var lines: Array[String] = []
	for row: FlowEquivalenceRun.Sample in scenario_run.samples:
		if row.day == day:
			lines.append("%s|%s|%d|%d" % [row.settlement_id, row.good_id, row.stock, row.price])
	return lines


func test_same_seed_gives_the_same_hash_and_series_in_each_scenario() -> void:
	var hashes: Array[String] = []
	for scenario_id: String in BOTH:
		var first: FlowEquivalenceRun = _make(scenario_id)
		var second: FlowEquivalenceRun = _make(scenario_id)
		assert_false(first.state_hash().is_empty(), "o hash do cenário %s existe" % scenario_id)
		assert_eq(first.state_hash(), second.state_hash(), "duas execuções do cenário %s dão o mesmo state_hash" % scenario_id)
		assert_eq(FlowEquivalenceRun.csv_lines(first, first), FlowEquivalenceRun.csv_lines(second, second), "e a mesma série diária")
		hashes.append(first.state_hash())
	assert_ne(hashes[0], hashes[1], "os dois cenários são mesmo diferentes")


func test_only_route_a_b_is_open_and_market_c_stays_still() -> void:
	for scenario_id: String in BOTH:
		var scenario_run: FlowEquivalenceRun = _make(scenario_id, 0)
		var market_c: int = scenario_run.module.peek_market_of(FlowEquivalenceRun.SETTLEMENT_C).market_id
		var stocks_before: Dictionary = _stocks(scenario_run, market_c)
		var money_before: int = scenario_run.module.peek_balance(market_c).balance
		scenario_run.run(DAYS)
		assert_eq(scenario_run.routes.peek_route(FlowEquivalenceRun.ROUTE_A_B).state, WorldModule.STATE_OPEN, "%s: a A-B segue aberta" % scenario_id)
		for route_id: String in FlowEquivalenceRun.CLOSED_ROUTES:
			assert_eq(scenario_run.routes.peek_route(route_id).state, WorldModule.STATE_CLOSED, "%s: a rota %s está fechada" % [scenario_id, route_id])
		assert_eq(_stocks(scenario_run, market_c), stocks_before, "%s: o estoque do mercado C não se mexeu" % scenario_id)
		assert_eq(scenario_run.module.peek_balance(market_c).balance, money_before, "%s: nem o dinheiro dele" % scenario_id)
		for lot: FlowReplies.LotQuery in scenario_run.module.peek_flow_lots("").rows:
			assert_eq(lot.route_id, FlowEquivalenceRun.ROUTE_A_B, "%s: todo lote é da A-B" % scenario_id)


func test_flow_switch_is_on_only_in_scenario_b_and_merchants_only_in_a() -> void:
	var caravans_run: FlowEquivalenceRun = _make(FlowEquivalenceRun.SCENARIO_CARAVANS)
	assert_true(caravans_run.module.peek_flow_routes().rows.is_empty(), "A: a chave do fluxo nunca foi ligada")
	assert_true(caravans_run.module.peek_flow_lots("").rows.is_empty(), "A: nenhum lote de fluxo")
	assert_eq(caravans_run.traders.size(), 2, "A: os dois comerciantes")
	var flow_run: FlowEquivalenceRun = _make(FlowEquivalenceRun.SCENARIO_FLOW)
	var rows: Array[FlowReplies.RouteQuery] = flow_run.module.peek_flow_routes().rows
	assert_eq(rows.size(), 1, "B: só uma rota com a chave")
	assert_eq(rows[0].route_id, FlowEquivalenceRun.ROUTE_A_B, "B: a A-B")
	assert_true(rows[0].enabled, "B: ligada")
	assert_true(flow_run.traders.is_empty(), "B: nenhum comerciante")
	assert_true(flow_run.module.peek_caravans().caravans.is_empty(), "B: nenhuma caravana")


func test_initial_deviation_is_the_same_in_both_scenarios() -> void:
	var caravans_run: FlowEquivalenceRun = _make(FlowEquivalenceRun.SCENARIO_CARAVANS, 0)
	var flow_run: FlowEquivalenceRun = _make(FlowEquivalenceRun.SCENARIO_FLOW, 0)
	for market_id: int in [caravans_run.market_a, caravans_run.market_b]:
		assert_eq(_stocks(flow_run, market_id), _stocks(caravans_run, market_id), "o estoque de partida do mercado %d é igual nos dois" % market_id)
	var a_rows: Array[Dictionary] = caravans_run.module.peek_market(caravans_run.market_a).rows
	var b_rows: Array[Dictionary] = caravans_run.module.peek_market(caravans_run.market_b).rows
	assert_eq(_stocks(caravans_run, caravans_run.market_a)[FlowEquivalenceRun.BREAD], 3 * _target(a_rows, FlowEquivalenceRun.BREAD), "pão em A: 3 vezes o alvo")
	assert_eq(_stocks(caravans_run, caravans_run.market_b)[FlowEquivalenceRun.BREAD], IntMath.floor_div(_target(b_rows, FlowEquivalenceRun.BREAD), 4), "pão em B: 0,25 vez o alvo")
	assert_eq(_stocks(caravans_run, caravans_run.market_a)[FlowEquivalenceRun.WOOD], IntMath.floor_div(_target(a_rows, FlowEquivalenceRun.WOOD), 4), "lenha em A: 0,25 vez o alvo")
	assert_eq(_stocks(caravans_run, caravans_run.market_b)[FlowEquivalenceRun.WOOD], 3 * _target(b_rows, FlowEquivalenceRun.WOOD), "lenha em B: 3 vezes o alvo")


func _target(rows: Array[Dictionary], good_id: String) -> int:
	for row: Dictionary in rows:
		if str(row["good_id"]) == good_id:
			return int(row["target_stock"])
	return -1


func test_goods_and_money_are_conserved_every_day() -> void:
	for scenario_id: String in BOTH:
		var scenario_run: FlowEquivalenceRun = _make(scenario_id)
		assert_true(scenario_run.problems.is_empty(), "%s: sem problema de montagem: %s" % [scenario_id, scenario_run.problems])
		assert_true(scenario_run.conserved, "%s: bens e dinheiro conservados em todos os dias" % scenario_id)
		assert_eq(scenario_run.validate_problems, 0, "%s: validate limpo" % scenario_id)
		assert_true(scenario_run.is_clean(), "%s: a corrida fechou" % scenario_id)
		var per_day: int = scenario_run.module.peek_market(scenario_run.market_a).rows.size() + scenario_run.module.peek_market(scenario_run.market_b).rows.size()
		assert_eq(scenario_run.samples.size(), DAYS * per_day, "%s: uma linha por dia, mercado e bem" % scenario_id)
		assert_eq(scenario_run.samples[0].day, 1, "%s: a série começa no dia 1" % scenario_id)
		assert_eq(scenario_run.samples[-1].day, DAYS, "%s: e termina no último dia" % scenario_id)


func test_both_scenarios_move_goods_between_the_two_markets() -> void:
	for scenario_id: String in BOTH:
		var scenario_run: FlowEquivalenceRun = _make(scenario_id)
		assert_gt(scenario_run.sent, 0, "%s: saiu volume" % scenario_id)
		assert_gt(scenario_run.delivered, 0, "%s: chegou volume" % scenario_id)
		assert_gt(scenario_run.movements, 0, "%s: houve viagem ou lote" % scenario_id)
		assert_true(scenario_run.delivered <= scenario_run.sent, "%s: não chega mais do que sai" % scenario_id)


func test_driver_acts_only_on_the_ten_minute_grid_and_by_day_when_asked() -> void:
	var around_the_clock: FlowEquivalenceRun = _make(FlowEquivalenceRun.SCENARIO_CARAVANS)
	assert_false(around_the_clock.departures.is_empty(), "o motorista partiu")
	for minute: int in around_the_clock.departures:
		assert_eq(minute % FlowEquivalenceRun.DRIVER_PERIOD_MIN, 0, "a partida do minuto %d cai na grade de 10 minutos" % minute)
	var daytime_only: FlowEquivalenceRun = _make(FlowEquivalenceRun.SCENARIO_CARAVANS, DAYS, true)
	assert_false(daytime_only.departures.is_empty(), "com --daytime o motorista também parte")
	for minute: int in daytime_only.departures:
		var minute_of_day: int = minute % FlowEquivalenceRun.MINUTES_PER_DAY
		assert_true(minute_of_day >= FlowEquivalenceRun.DAYTIME_FROM_MIN and minute_of_day < FlowEquivalenceRun.DAYTIME_TO_MIN, "a partida do minuto %d é de dia" % minute)


func test_production_comes_at_noon_and_the_sample_is_taken_before_close_day() -> void:
	var scenario_run: FlowEquivalenceRun = _make(FlowEquivalenceRun.SCENARIO_FLOW, 0)
	scenario_run.advance_to(DAY_ONE_NOON - 1)
	var bread_a: int = _stocks(scenario_run, scenario_run.market_a)[FlowEquivalenceRun.BREAD]
	var bread_b: int = _stocks(scenario_run, scenario_run.market_b)[FlowEquivalenceRun.BREAD]
	var wood_a: int = _stocks(scenario_run, scenario_run.market_a)[FlowEquivalenceRun.WOOD]
	var wood_b: int = _stocks(scenario_run, scenario_run.market_b)[FlowEquivalenceRun.WOOD]
	scenario_run.advance_to(DAY_ONE_NOON + 1)
	assert_eq(_stocks(scenario_run, scenario_run.market_a)[FlowEquivalenceRun.BREAD], bread_a + FlowEquivalenceRun.BREAD_PER_DAY, "12:00: pão +20 em A")
	assert_eq(_stocks(scenario_run, scenario_run.market_b)[FlowEquivalenceRun.BREAD], maxi(bread_b - FlowEquivalenceRun.BREAD_PER_DAY, 0), "12:00: pão -20 em B, limitado ao estoque")
	assert_eq(_stocks(scenario_run, scenario_run.market_a)[FlowEquivalenceRun.WOOD], maxi(wood_a - FlowEquivalenceRun.WOOD_PER_DAY, 0), "12:00: lenha -15 em A, limitado ao estoque")
	assert_eq(_stocks(scenario_run, scenario_run.market_b)[FlowEquivalenceRun.WOOD], wood_b + FlowEquivalenceRun.WOOD_PER_DAY, "12:00: lenha +15 em B")
	var day_end: int = FlowEquivalenceRun.FIRST_DAY_MINUTE + FlowEquivalenceRun.MINUTES_PER_DAY
	scenario_run.advance_to(day_end - 1)
	var live_at_2359: Array[String] = _live_lines(scenario_run)
	assert_true(scenario_run.samples.is_empty(), "as 23:59 a amostra do dia ainda não foi tirada")
	scenario_run.advance_to(day_end)
	assert_eq(_sample_lines(scenario_run, 1), live_at_2359, "a amostra do dia 1 é o que valia às 23:59")
	assert_ne(_live_lines(scenario_run), live_at_2359, "depois do close_day o mercado mudou (a amostra não pode ser dali)")


func test_flow_overrides_change_the_memory_copy_only() -> void:
	var default_run: FlowEquivalenceRun = _make(FlowEquivalenceRun.SCENARIO_FLOW)
	var capped_run: FlowEquivalenceRun = _make(FlowEquivalenceRun.SCENARIO_FLOW, DAYS, false, {"daily_cap_units": 10})
	assert_gt(capped_run.movements, 0, "com o teto de 10 o fluxo ainda envia")
	assert_true(capped_run.sent <= 10 * capped_run.movements, "nenhum lote passa do teto de 10 unidades")
	assert_gt(default_run.sent, 10 * default_run.movements, "com o teto dos dados (50) há lote maior que 10 (a prova que o teto de 10 é visível)")


func test_statistics_on_a_synthetic_pair_computed_by_hand() -> void:
	var rows_a: Array[FlowEquivalenceRun.Sample] = []
	var rows_b: Array[FlowEquivalenceRun.Sample] = []
	for k: int in range(20):
		rows_a.append(FlowEquivalenceRun.Sample.new(k + 1, "m", "bread", 100, 200, 100, 0, 0))
		rows_b.append(FlowEquivalenceRun.Sample.new(k + 1, "m", "bread", 100 + k, 200, 100 + k, 0, 0))
	var summary: FlowEquivalenceRun.Summary = FlowEquivalenceRun.summarize(rows_a, rows_b, 5)
	assert_eq(summary.count, 20, "20 linhas")
	assert_eq(summary.stock_abs_mean_x100, 950, "estoque: |a-b| médio 9,50 unidades (soma 190 / 20)")
	assert_eq(summary.price_abs_mean_x100, 950, "preço: |a-b| médio 9,50")
	assert_eq(summary.stock_rel_mean_bp, 475, "estoque: erro de k x 50 pontos-base (k x 10000 / alvo 200), média 475")
	assert_eq(summary.price_rel_mean_bp, 950, "preço: erro de k x 100 pontos-base (k x 10000 / preço de A 100), média 950")
	assert_eq(summary.stock_rel_p95_bp, 900, "p95 do estoque: o 19º de 20 (k = 18)")
	assert_eq(summary.price_rel_p95_bp, 1800, "p95 do preço: o 19º de 20 (k = 18)")
	assert_eq(summary.stock_rel_first_bp, 100, "primeiros 5 dias, estoque (k de 0 a 4)")
	assert_eq(summary.price_rel_first_bp, 200, "primeiros 5 dias, preço")
	assert_eq(summary.stock_rel_last_bp, 850, "últimos 5 dias, estoque (k de 15 a 19)")
	assert_eq(summary.price_rel_last_bp, 1700, "últimos 5 dias, preço")


func test_statistics_guard_zero_denominators_and_use_a_as_the_base() -> void:
	var zero_a: Array[FlowEquivalenceRun.Sample] = [FlowEquivalenceRun.Sample.new(1, "m", "wood", 0, 0, 0, 0, 0)]
	var zero_b: Array[FlowEquivalenceRun.Sample] = [FlowEquivalenceRun.Sample.new(1, "m", "wood", 2, 0, 3, 0, 0)]
	var guarded: FlowEquivalenceRun.Summary = FlowEquivalenceRun.summarize(zero_a, zero_b)
	assert_eq(guarded.price_rel_mean_bp, 30000, "preço de A 0: a base é 1 (3 x 10000 / 1)")
	assert_eq(guarded.stock_rel_mean_bp, 20000, "alvo 0: a base é 1 (2 x 10000 / 1)")
	var base_a: Array[FlowEquivalenceRun.Sample] = [FlowEquivalenceRun.Sample.new(1, "m", "wood", 50, 100, 10, 0, 0)]
	var base_b: Array[FlowEquivalenceRun.Sample] = [FlowEquivalenceRun.Sample.new(1, "m", "wood", 50, 100, 5, 0, 0)]
	assert_eq(FlowEquivalenceRun.summarize(base_a, base_b).price_rel_mean_bp, 5000, "a base do preço é o de A: |10-5| / 10")
	assert_eq(FlowEquivalenceRun.summarize(base_b, base_a).price_rel_mean_bp, 10000, "trocando os lados a base é 5: |5-10| / 5")
	assert_eq(FlowEquivalenceRun.summarize([], []).count, 0, "sem linhas, tudo zero")


func test_percentile_ratio_and_formatting() -> void:
	var twenty: Array[int] = []
	for value: int in range(1, 21):
		twenty.append(value)
	assert_eq(FlowEquivalenceRun.percentile_95(twenty), 19, "p95 de 1 a 20 é o 19º")
	assert_eq(FlowEquivalenceRun.percentile_95([9, 1, 5, 3, 7] as Array[int]), 9, "p95 de 5 valores fora de ordem é o maior")
	assert_eq(FlowEquivalenceRun.percentile_95([] as Array[int]), 0, "p95 de nada é 0")
	assert_eq(FlowEquivalenceRun.ratio_permille(95, 100), 950, "razão B/A em milésimos")
	assert_eq(FlowEquivalenceRun.ratio_permille(5, 0), 5000, "A zerado usa a base 1")
	assert_eq(FlowEquivalenceRun.fixed2(950), "9.50", "centésimos")
	assert_eq(FlowEquivalenceRun.fixed2(-5), "-0.05", "negativo")
	assert_eq(FlowEquivalenceRun.fixed3(1150), "1.150", "milésimos")


func test_arguments_are_parsed_and_validated() -> void:
	var defaults: FlowEquivalenceRun.Options = FlowEquivalenceRun.Options.parse(PackedStringArray())
	assert_eq([defaults.error, defaults.days, defaults.world_seed, defaults.traders, defaults.daytime], ["", 365, 1, 2, false], "os padrões")
	assert_true(defaults.flow_overrides().is_empty(), "sem troca no fluxo por padrão")
	var given: FlowEquivalenceRun.Options = FlowEquivalenceRun.Options.parse(PackedStringArray(["--days", "30", "--seed", "7", "--traders", "3", "--daytime", "--risk-bp", "0", "--cap", "30"]))
	assert_eq([given.error, given.days, given.world_seed, given.traders, given.daytime], ["", 30, 7, 3, true], "os valores dados")
	assert_eq(given.flow_overrides(), {"risk_bp_per_point": 0, "daily_cap_units": 30}, "o risco 0 é uma troca válida")
	for bad: Array in [["--days", "abc"], ["--bogus", "1"], ["--days"], ["--days", "0"], ["--traders", "0"], ["--risk-bp", "-5"], ["--cap", "0"]]:
		var refused: FlowEquivalenceRun.Options = FlowEquivalenceRun.Options.parse(PackedStringArray(bad))
		assert_false(refused.error.is_empty(), "recusa %s" % [bad])
