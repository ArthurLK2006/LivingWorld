extends GutTest
## SP7 (LW-101): a ferramenta de medição da equivalência entre comerciantes e fluxo (`tools/measure/flow_equivalence_run.gd`). 3 dias nos dois cenários, com a economia e as rotas REAIS: determinismo (mesmo `state_hash` e mesmo CSV), isolamento (só a A-B aberta; a C não se mexe; a chave do fluxo só no cenário B), desvio inicial igual, conservação diária, volume nos dois, o minuto de cada ação (motorista a cada 10 minutos, produção às 12:00, amostra às 23:59 antes do `close_day`; os minutos e quantidades escritos à mão aqui), o dado real do fluxo intocado pelas trocas em memória, a escolha do plano (empate: o primeiro), o fecho da viagem (lote menos a sobra), as linhas do resumo (razão B sobre A e a faixa) e a estatística em pares sintéticos (conta à mão).

const DAYS: int = 3
const SEED: int = 1
## Os minutos do relógio e as quantidades, ESCRITOS À MÃO (não lidos da ferramenta), para o teste pegar quem os mexer: o dia 1 começa à 00:00 do minuto 24 x 60; a produção e o consumo são às 12:00; o motorista `--daytime` vale de 06:00 a 18:00 e age a cada 10 minutos; o pão sobe 20 e a lenha 15 por dia.
const DAY_ONE_START: int = 24 * 60
const DAY_ONE_NOON: int = DAY_ONE_START + 12 * 60
const DAY_ONE_END: int = DAY_ONE_START + 24 * 60
const DAYTIME_FROM: int = 6 * 60
const DAYTIME_TO: int = 18 * 60
const DRIVER_PERIOD: int = 10
const BREAD_PER_DAY: int = 20
const WOOD_PER_DAY: int = 15
const FLOW_PARAMS_PATH: String = "res://data/economy/flow_params.json"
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
		assert_eq(minute % DRIVER_PERIOD, 0, "a partida do minuto %d cai na grade de 10 minutos" % minute)
	var night_departures: int = 0
	for minute: int in around_the_clock.departures:
		var around_minute_of_day: int = minute % (24 * 60)
		night_departures += 1 if around_minute_of_day < DAYTIME_FROM or around_minute_of_day >= DAYTIME_TO else 0
	assert_gt(night_departures, 0, "sem --daytime o motorista também parte à noite (é o que o --daytime corta)")
	var daytime_only: FlowEquivalenceRun = _make(FlowEquivalenceRun.SCENARIO_CARAVANS, DAYS, true)
	assert_false(daytime_only.departures.is_empty(), "com --daytime o motorista também parte")
	for minute: int in daytime_only.departures:
		var minute_of_day: int = minute % (24 * 60)
		assert_eq(minute % DRIVER_PERIOD, 0, "e a do minuto %d também cai na grade de 10 minutos" % minute)
		assert_true(minute_of_day >= DAYTIME_FROM and minute_of_day < DAYTIME_TO, "a partida do minuto %d (%d no dia) é de 06:00 a 18:00" % [minute, minute_of_day])


func test_the_driver_acts_every_ten_minutes_and_by_day_only_from_six_to_eighteen() -> void:
	assert_true(FlowEquivalenceRun.driver_acts_at(0, false), "meia-noite, sem --daytime")
	assert_true(FlowEquivalenceRun.driver_acts_at(23 * 60 + 50, false), "23:50, sem --daytime: a noite também vale")
	assert_false(FlowEquivalenceRun.driver_acts_at(7, false), "o minuto 7 está fora da grade de 10 minutos")
	assert_false(FlowEquivalenceRun.driver_acts_at(12 * 60 + 5, false), "12:05 também")
	assert_false(FlowEquivalenceRun.driver_acts_at(5 * 60 + 50, true), "05:50 com --daytime: antes das 06:00")
	assert_true(FlowEquivalenceRun.driver_acts_at(DAYTIME_FROM, true), "06:00 com --daytime: a primeira hora do dia (inclusive)")
	assert_true(FlowEquivalenceRun.driver_acts_at(17 * 60 + 50, true), "17:50 com --daytime: ainda de dia")
	assert_false(FlowEquivalenceRun.driver_acts_at(DAYTIME_TO, true), "18:00 com --daytime: já não (exclusivo)")
	assert_false(FlowEquivalenceRun.driver_acts_at(19 * 60, true), "19:00 com --daytime: não")
	assert_false(FlowEquivalenceRun.driver_acts_at(20 * 60, true), "20:00 com --daytime: não")
	assert_false(FlowEquivalenceRun.driver_acts_at(6 * 60 + 3, true), "de dia, mas fora da grade de 10 minutos")


func test_production_comes_at_noon_and_the_sample_is_taken_before_close_day() -> void:
	var scenario_run: FlowEquivalenceRun = _make(FlowEquivalenceRun.SCENARIO_FLOW, 0)
	scenario_run.advance_to(DAY_ONE_NOON - 1)
	var bread_a: int = _stocks(scenario_run, scenario_run.market_a)[FlowEquivalenceRun.BREAD]
	var bread_b: int = _stocks(scenario_run, scenario_run.market_b)[FlowEquivalenceRun.BREAD]
	var wood_a: int = _stocks(scenario_run, scenario_run.market_a)[FlowEquivalenceRun.WOOD]
	var wood_b: int = _stocks(scenario_run, scenario_run.market_b)[FlowEquivalenceRun.WOOD]
	scenario_run.advance_to(DAY_ONE_NOON + 1)
	assert_eq(_stocks(scenario_run, scenario_run.market_a)[FlowEquivalenceRun.BREAD], bread_a + BREAD_PER_DAY, "12:00: pão +20 em A")
	assert_eq(_stocks(scenario_run, scenario_run.market_b)[FlowEquivalenceRun.BREAD], maxi(bread_b - BREAD_PER_DAY, 0), "12:00: pão -20 em B, limitado ao estoque")
	assert_eq(_stocks(scenario_run, scenario_run.market_a)[FlowEquivalenceRun.WOOD], maxi(wood_a - WOOD_PER_DAY, 0), "12:00: lenha -15 em A, limitado ao estoque")
	assert_eq(_stocks(scenario_run, scenario_run.market_b)[FlowEquivalenceRun.WOOD], wood_b + WOOD_PER_DAY, "12:00: lenha +15 em B")
	scenario_run.advance_to(DAY_ONE_END - 1)
	var live_at_2359: Array[String] = _live_lines(scenario_run)
	assert_true(scenario_run.samples.is_empty(), "as 23:59 a amostra do dia ainda não foi tirada")
	scenario_run.advance_to(DAY_ONE_END)
	assert_eq(_sample_lines(scenario_run, 1), live_at_2359, "a amostra do dia 1 é o que valia às 23:59")
	assert_ne(_live_lines(scenario_run), live_at_2359, "depois do close_day o mercado mudou (a amostra não pode ser dali)")


func test_flow_overrides_change_the_memory_copy_only() -> void:
	var data_text_before: String = FileAccess.get_file_as_string(FLOW_PARAMS_PATH)
	assert_false(data_text_before.is_empty(), "o dado real do fluxo existe e foi lido")
	var cap_before: int = int(FlowParamsLoader.load_dir(EconomySetup.DEFAULT_DIR).params.to_record()["daily_cap_units"])
	var default_run: FlowEquivalenceRun = _make(FlowEquivalenceRun.SCENARIO_FLOW)
	var capped_run: FlowEquivalenceRun = _make(FlowEquivalenceRun.SCENARIO_FLOW, DAYS, false, {"daily_cap_units": 10})
	assert_gt(capped_run.movements, 0, "com o teto de 10 o fluxo ainda envia")
	assert_true(capped_run.sent <= 10 * capped_run.movements, "nenhum lote passa do teto de 10 unidades")
	assert_gt(default_run.sent, 10 * default_run.movements, "com o teto dos dados (50) há lote maior que 10 (a prova que o teto de 10 é visível)")
	assert_eq(FileAccess.get_file_as_string(FLOW_PARAMS_PATH), data_text_before, "o flow_params.json não mudou (a troca vale só na cópia em memória)")
	assert_eq(int(FlowParamsLoader.load_dir(EconomySetup.DEFAULT_DIR).params.to_record()["daily_cap_units"]), cap_before, "e o teto lido do dado continua o de antes")
	assert_ne(cap_before, 10, "o teto dos dados não é o 10 da troca (senão o teste não provaria nada)")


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


## Um plano de viagem só com o que a escolha do motorista lê (destino e lucro líquido).
func _plan(destination_market_id: int, net_profit: int) -> CaravanReplies.PlanQuery:
	var plan: TradePlanner.Plan = TradePlanner.Plan.new()
	plan.destination_market_id = destination_market_id
	plan.good_id = FlowEquivalenceRun.BREAD
	plan.net_profit = net_profit
	return CaravanReplies.PlanQuery.new(plan)


func test_the_driver_takes_the_best_plan_and_the_first_of_a_tie_like_the_game() -> void:
	var plans: Array[CaravanReplies.PlanQuery] = [_plan(2, 10), _plan(3, 30), _plan(4, 30), _plan(5, 5)]
	assert_eq(FlowEquivalenceRun.best_plan_of(plans).destination_market_id, 3, "o maior lucro líquido; no empate (30 e 30) o primeiro da lista, como o MerchantTrade.best_plan do jogo")
	var all_equal: Array[CaravanReplies.PlanQuery] = [_plan(7, 8), _plan(6, 8)]
	assert_eq(FlowEquivalenceRun.best_plan_of(all_equal).destination_market_id, 7, "todos iguais: o primeiro")
	var rising: Array[CaravanReplies.PlanQuery] = [_plan(2, 1), _plan(3, 2), _plan(4, 3)]
	assert_eq(FlowEquivalenceRun.best_plan_of(rising).destination_market_id, 4, "o maior mesmo sendo o último")
	assert_null(FlowEquivalenceRun.best_plan_of([] as Array[CaravanReplies.PlanQuery]), "sem plano, nada")


func test_a_closed_trip_counts_the_load_minus_what_stays_with_the_trader() -> void:
	var scenario_run: FlowEquivalenceRun = _make(FlowEquivalenceRun.SCENARIO_CARAVANS, 0)
	var trader_id: int = scenario_run.traders[0]
	assert_true(scenario_run.module.request_transfer_goods(scenario_run.market_a, trader_id, FlowEquivalenceRun.BREAD, 7).ok, "7 pães ficam com o comerciante (a sobra de uma venda)")
	scenario_run._trips[trader_id] = FlowEquivalenceRun.Trip.new(FlowEquivalenceRun.BREAD, 20, 0)
	scenario_run._close_trip(trader_id)
	assert_eq(scenario_run.delivered, 13, "lote de 20 menos a sobra de 7 (ele tinha 0 antes de partir)")
	assert_false(scenario_run._trips.has(trader_id), "a viagem fechada sai da lista")
	scenario_run._trips[trader_id] = FlowEquivalenceRun.Trip.new(FlowEquivalenceRun.BREAD, 20, 7)
	scenario_run._close_trip(trader_id)
	assert_eq(scenario_run.delivered, 33, "os 7 já eram dele antes de partir: não é sobra, o lote inteiro (20) foi entregue")
	scenario_run._trips[trader_id] = FlowEquivalenceRun.Trip.new(FlowEquivalenceRun.BREAD, 5, 0)
	scenario_run._close_trip(trader_id)
	assert_eq(scenario_run.delivered, 33, "a sobra (7) maior que o lote (5): entregue 0, nunca negativo")
	scenario_run._trips[trader_id] = FlowEquivalenceRun.Trip.new(FlowEquivalenceRun.BREAD, 20, 10)
	scenario_run._close_trip(trader_id)
	assert_eq(scenario_run.delivered, 53, "ele tinha 10 e tem 7: não há sobra, o lote inteiro (20), nunca mais que o lote")
	scenario_run._close_trip(trader_id)
	assert_eq(scenario_run.delivered, 53, "fechar sem viagem aberta não muda nada")


func test_summary_lines_give_the_volume_ratio_as_b_over_a_and_judge_the_range() -> void:
	var run_a: FlowEquivalenceRun = FlowEquivalenceRun.new()
	var run_b: FlowEquivalenceRun = FlowEquivalenceRun.new()
	run_a.sent = 100
	run_a.delivered = 80
	run_a.movements = 10
	run_a.refused_starts = 2
	run_b.sent = 95
	run_b.delivered = 100
	run_b.movements = 7
	var outside: PackedStringArray = FlowEquivalenceRun.summary_lines(run_a, run_b)
	assert_true(outside.has("#summary volume sent_a=100 sent_b=95 delivered_a=80 delivered_b=100 ratio_sent_b_over_a=0.950 ratio_delivered_b_over_a=1.250 trips_a=10 lots_b=7 refused_starts_a=2"), "o volume: B sobre A (95 sobre 100 e 100 sobre 80), viagens de A e lotes de B")
	assert_true(outside[outside.size() - 1].contains("volume_b_over_a em [0.850, 1.150] FALHOU"), "o entregue em 1,250 reprova o volume, mesmo com o enviado em 0,950")
	run_b.delivered = 88
	var inside: PackedStringArray = FlowEquivalenceRun.summary_lines(run_a, run_b)
	assert_true(inside.has("#summary volume sent_a=100 sent_b=95 delivered_a=80 delivered_b=88 ratio_sent_b_over_a=0.950 ratio_delivered_b_over_a=1.100 trips_a=10 lots_b=7 refused_starts_a=2"), "com 88 entregues a razão é 1,100")
	assert_true(inside[inside.size() - 1].contains("volume_b_over_a em [0.850, 1.150] ok"), "as duas razões (0,950 e 1,100) dentro da faixa passam")
	run_b.sent = 130
	var too_much: PackedStringArray = FlowEquivalenceRun.summary_lines(run_a, run_b)
	assert_true(too_much[too_much.size() - 1].contains("volume_b_over_a em [0.850, 1.150] FALHOU"), "o enviado em 1,300 reprova, mesmo com o entregue dentro")
