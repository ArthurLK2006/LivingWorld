extends SceneTree
## Medidor SP7 (LW-101), sem janela: `tools/measure_flow_equivalence [--days N] [--seed S] [--traders K] [--daytime] [--risk-bp N] [--cap N]`.
## Joga DOIS cenários separados de 2 mercados e 1 rota (a `route_a_b`) pelo mesmo tempo, com a mesma semente, o mesmo desvio inicial e a mesma produção exógena: A = só comerciantes (chave do fluxo desligada), B = só o fluxo agregado (chave ligada). Sem `npc`.
## Saída (só stdout, nada em disco): o CSV `day,market,good,stock_a,stock_b,price_a,price_b,target,money_a,money_b,transit_a,transit_b` (uma linha por dia, mercado e bem, amostrada às 23:59) e linhas `#summary`, `#series` e `#limits` (a PROPOSTA de limite; a decisão é de Arthur). Padrão: 365 dias, semente 1, 2 comerciantes que não dormem (`--daytime` os limita a 06:00-18:00).
## `--risk-bp` e `--cap` trocam em MEMÓRIA o `risk_bp_per_point` e o `daily_cap_units` do fluxo (sensibilidade; o `data/economy/flow_params.json` não muda). Sai com 0 se todos os dias fecharam (bens e dinheiro conservados, `validate` limpo) e 1 se não ou se o argumento for inválido. O trabalho todo está em `tools/measure/flow_equivalence_run.gd` (decisões [HIP] no comentário dele).


func _initialize() -> void:
	var options: FlowEquivalenceRun.Options = FlowEquivalenceRun.Options.parse(OS.get_cmdline_user_args())
	if not options.error.is_empty():
		printerr("ERRO: " + options.error)
		quit(1)
		return
	var service: RouteService = FlowEquivalenceRun.load_routes()
	var finished: Array[FlowEquivalenceRun] = []
	for scenario_id: String in [FlowEquivalenceRun.SCENARIO_CARAVANS, FlowEquivalenceRun.SCENARIO_FLOW]:
		var scenario_run: FlowEquivalenceRun = FlowEquivalenceRun.create(service, scenario_id, options.world_seed, options.traders, options.daytime, options.flow_overrides())
		scenario_run.run(options.days)
		finished.append(scenario_run)
	print("#config days=%d seed=%d traders=%d daytime=%s risk_bp=%s cap=%s" % [options.days, options.world_seed, options.traders, options.daytime, "dados" if options.risk_bp < 0 else str(options.risk_bp), "dados" if options.daily_cap < 0 else str(options.daily_cap)])
	for line: String in FlowEquivalenceRun.csv_lines(finished[0], finished[1]):
		print(line)
	for line: String in FlowEquivalenceRun.summary_lines(finished[0], finished[1]):
		print(line)
	for problem: String in finished[0].problems + finished[1].problems:
		printerr("ERRO de montagem: " + problem)
	var is_valid: bool = finished[0].is_clean() and finished[1].is_clean()
	for scenario_run: FlowEquivalenceRun in finished:
		scenario_run.release()
	quit(0 if is_valid else 1)
