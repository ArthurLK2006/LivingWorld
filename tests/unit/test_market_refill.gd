extends GutTest
## A renovação periódica dos mercados (direção aprovada por Arthur em 14/12/2026): o mercado que tem regra volta ao teto de caixa e ao piso de estoque nos dias do período; sem as tabelas nada muda. Economia REAL (data/economy), sem locais nem postos (só a renovação mexe no mercado).

const SETTLEMENT_A: String = "test_settlement_a"
const SETTLEMENT_B: String = "test_settlement_b"
const METAL: String = "metal"
const CASH_CAP: int = 3000
const METAL_FLOOR: int = 10
## Save gravado pelo `main` (commit 9aed46d7, antes desta renovação) com `JsonSaveCodec`: economia real, um dia rodado, o mercado A deixado com 100 moedas e 2 de metal.
const MAIN_SAVE_BASE64: String = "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"


func _renewal(settlement_id: String = SETTLEMENT_A) -> MarketRenewal:
	var rules: Array[MarketRenewal.Rule] = [MarketRenewal.Rule.new(settlement_id, CASH_CAP, 2)]
	var restocks: Array[MarketRenewal.Restock] = [MarketRenewal.Restock.new(settlement_id, METAL, METAL_FLOOR)]
	return MarketRenewal.new(rules, restocks)


func _game(renewal: MarketRenewal) -> Array:
	var setup: EconomySetup = EconomySetup.from_dir(EconomySetup.DEFAULT_DIR)
	assert_true(setup.result.ok, setup.result.message)
	setup.definitions.market_renewal = renewal
	setup.definitions.production_sites = []
	setup.definitions.service_posts = []
	var module: EconomyModule = EconomyModule.new(false, setup.definitions)
	var runner: SimulationRunner = SimulationRunner.new(1, 0)
	assert_true(runner.register_module("economy", module).ok)
	runner.start_new_game()
	return [module, runner]


func _market_of(state: EconomyState, settlement_id: String) -> int:
	for market_id: int in state.markets.market_ids():
		if state.markets.settlement_of(market_id) == settlement_id:
			return market_id
	return IdGenerator.NO_ID


func _cash_and_metal(state: EconomyState, market_id: int) -> Array:
	return [state.ledger.balance_of(market_id), state.goods.quantity_of(market_id, METAL)]


## Deixa o mercado com `cash` moedas e `metal` de metal, por saídas registradas.
func _drain(state: EconomyState, market_id: int, cash: int, metal: int) -> void:
	assert_true(state.ledger.burn(market_id, state.ledger.balance_of(market_id) - cash, Ledger.REASON_TRADE).ok)
	var held: int = state.goods.quantity_of(market_id, METAL)
	if held > metal:
		assert_true(state.goods.destroy(market_id, METAL, held - metal, GoodsStore.REASON_CONSUMED).ok)


func test_without_a_folder_table_there_is_no_rule() -> void:
	var loaded: MarketRenewalLoader.LoadResult = MarketRenewalLoader.load_dir("res://tests/unit")
	assert_true(loaded.result.ok, loaded.result.message)
	assert_true(loaded.renewal.is_empty())


func test_without_a_rule_nothing_is_created_and_nothing_new_is_saved() -> void:
	var game: Array = _game(MarketRenewal.new())
	var module: EconomyModule = game[0]
	var market: int = _market_of(module._state, SETTLEMENT_A)
	_drain(module._state, market, 100, 2)
	(game[1] as SimulationRunner).run_days(4)
	assert_eq(_cash_and_metal(module._state, market), [100, 2])
	var block: String = JSON.stringify(module.serialize())
	assert_false(block.contains(Ledger.REASON_EXTERNAL_TRADE) or block.contains(GoodsStore.REASON_EXTERNAL_SUPPLY))


func test_cash_and_stock_come_back_on_period_days_only_up_to_the_limit_and_only_where_there_is_a_rule() -> void:
	var game: Array = _game(_renewal())
	var module: EconomyModule = game[0]
	var runner: SimulationRunner = game[1]
	var state: EconomyState = module._state
	var a: int = _market_of(state, SETTLEMENT_A)
	var b: int = _market_of(state, SETTLEMENT_B)
	_drain(state, a, 100, 2)
	_drain(state, b, 100, 2)
	var created_before: int = state.ledger.total_created()
	runner.run_days(1)
	assert_eq(_cash_and_metal(state, a), [100, 2], "dia 1: fora do período de 2")
	runner.run_days(1)
	assert_eq(_cash_and_metal(state, a), [CASH_CAP, METAL_FLOOR])
	assert_eq(state.markets.ref_stock_of(a, METAL), METAL_FLOOR, "a reposição vem ANTES de o mercado recalcular o preço")
	assert_eq(_cash_and_metal(state, b), [100, 2], "B não tem regra")
	assert_eq(state.ledger.total_created() - created_before, CASH_CAP - 100, "só o que faltava nasce no livro")
	assert_true(module.peek_conservation().ok and module.peek_goods_conservation().ok, "moeda e bens fecham com a fonte declarada")
	assert_true(state.ledger.mint(a, 500, Ledger.REASON_GAME_START).ok)
	runner.run_days(2)
	assert_eq(state.ledger.balance_of(a), CASH_CAP + 500, "acima do teto não se soma nem se tira")
	var other: Array = _game(_renewal())
	assert_true((other[0] as EconomyModule).on_load(module.serialize()).ok, "o save fecha as contas com a moeda criada")


func test_the_restock_never_removes_stock_and_stops_at_the_market_capacity() -> void:
	var rules: Array[MarketRenewal.Rule] = [MarketRenewal.Rule.new(SETTLEMENT_A, CASH_CAP, 2)]
	var huge: Array[MarketRenewal.Restock] = [MarketRenewal.Restock.new(SETTLEMENT_A, METAL, 1000000)]
	var game: Array = _game(MarketRenewal.new(rules, huge))
	var state: EconomyState = (game[0] as EconomyModule)._state
	var a: int = _market_of(state, SETTLEMENT_A)
	var before: int = state.goods.quantity_of(a, METAL)
	(game[1] as SimulationRunner).run_days(2)
	assert_gt(state.goods.quantity_of(a, METAL), before)
	assert_true(state.goods.weight_of(a) <= state.goods.capacity_of(a), "não passa da capacidade")
	var small: Array = _game(_renewal())
	var other: EconomyState = (small[0] as EconomyModule)._state
	var market: int = _market_of(other, SETTLEMENT_A)
	assert_true(other.goods.create(market, METAL, METAL_FLOOR, GoodsStore.REASON_GAME_START).ok)
	var above: int = other.goods.quantity_of(market, METAL)
	(small[1] as SimulationRunner).run_days(2)
	assert_eq(other.goods.quantity_of(market, METAL), above, "acima do piso nada muda")


func test_the_loader_refuses_a_floor_without_a_rule_a_repeated_settlement_and_unknown_names() -> void:
	var rule: Dictionary = {"id": "r", "settlement_id": SETTLEMENT_A, "cash_cap": CASH_CAP, "period_days": 2}
	var restock: Dictionary = {"id": "s", "settlement_id": SETTLEMENT_A, "good_id": METAL, "floor": METAL_FLOOR}
	var good: MarketRenewalLoader.LoadResult = MarketRenewalLoader.from_tables({"market_renewal": [rule], "market_restock": [restock]}, "res://x")
	assert_true(good.result.ok, good.result.message)
	assert_eq([good.renewal.rule_of(SETTLEMENT_A).cash_cap, good.renewal.restocks_of(SETTLEMENT_A)[0].floor_quantity, good.renewal.rule_of(SETTLEMENT_B)], [CASH_CAP, METAL_FLOOR, null])
	assert_false(MarketRenewalLoader.from_tables({"market_restock": [restock]}, "res://x").result.ok)
	var twin: Dictionary = rule.duplicate()
	twin["id"] = "r2"
	assert_false(MarketRenewalLoader.from_tables({"market_renewal": [rule, twin]}, "res://x").result.ok)
	var no_period: Dictionary = rule.duplicate()
	no_period["period_days"] = 0
	assert_false(MarketRenewalLoader.from_tables({"market_renewal": [no_period]}, "res://x").result.ok)
	var targets: Array[MarketTargetDef] = EconomySetup.from_dir(EconomySetup.DEFAULT_DIR).definitions.market_targets
	assert_true(MarketRenewalLoader.check_references(_renewal(), targets).ok)
	assert_false(MarketRenewalLoader.check_references(_renewal("test_settlement_z"), targets).ok, "povoado sem mercado")
	var typo: Array[MarketRenewal.Restock] = [MarketRenewal.Restock.new(SETTLEMENT_A, "metl", 1)]
	var rules: Array[MarketRenewal.Rule] = [MarketRenewal.Rule.new(SETTLEMENT_A, CASH_CAP, 2)]
	assert_false(MarketRenewalLoader.check_references(MarketRenewal.new(rules, typo), targets).ok, "bem que o mercado não negocia")


func test_a_save_recorded_by_main_loads_and_the_market_starts_renewing() -> void:
	var decoded: DecodedSave = JsonSaveCodec.new().decode(Marshalls.base64_to_raw(MAIN_SAVE_BASE64))
	assert_true(decoded.result.ok, decoded.result.message)
	var setup: EconomySetup = EconomySetup.from_dir(EconomySetup.DEFAULT_DIR)
	setup.definitions.market_renewal = _renewal()
	var module: EconomyModule = EconomyModule.new(false, setup.definitions)
	var runner: SimulationRunner = SimulationRunner.new(1)
	assert_true(runner.register_module("economy", module).ok)
	var loaded: Result = runner.load_game(decoded.payload)
	assert_true(loaded.ok, loaded.message)
	var a: int = _market_of(module._state, SETTLEMENT_A)
	assert_eq(_cash_and_metal(module._state, a), [100, 2], "o save antigo entra como estava")
	runner.run_days(1)
	assert_gt(module._state.ledger.balance_of(a), 2000, "o segundo dia fecha e o caixa volta ao teto (menos o que o mercado gasta na mesma hora)")
	assert_true(JSON.stringify(module.serialize()).contains(Ledger.REASON_EXTERNAL_TRADE))
	assert_true(module.peek_conservation().ok and module.peek_goods_conservation().ok)


## O caminho que o jogo usa: as tabelas em disco, ao lado dos outros dados da economia, carregadas por `EconomySetup.from_dir`.
func test_the_game_loads_the_tables_from_the_data_folder() -> void:
	var folder: String = "user://renovacao_dados"
	DirAccess.make_dir_recursive_absolute(folder)
	for file_name: String in DirAccess.get_files_at(EconomySetup.DEFAULT_DIR):
		assert_eq(DirAccess.copy_absolute(EconomySetup.DEFAULT_DIR.path_join(file_name), folder.path_join(file_name)), OK)
	var rule: Dictionary = {"id": "r", "settlement_id": SETTLEMENT_A, "cash_cap": CASH_CAP, "period_days": 2}
	var restock: Dictionary = {"id": "s", "settlement_id": SETTLEMENT_A, "good_id": METAL, "floor": METAL_FLOOR}
	for table: Array in [["market_renewal.json", rule], ["market_restock.json", restock]]:
		var file: FileAccess = FileAccess.open(folder.path_join(table[0]), FileAccess.WRITE)
		file.store_string(JSON.stringify([table[1]]))
		file.close()
	var setup: EconomySetup = EconomySetup.from_dir(folder)
	assert_true(setup.result.ok, setup.result.message)
	var renewal: MarketRenewal = setup.definitions.market_renewal
	assert_eq([renewal.rule_of(SETTLEMENT_A).cash_cap, renewal.restocks_of(SETTLEMENT_A)[0].floor_quantity], [CASH_CAP, METAL_FLOOR])
	for file_name: String in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file_name))
	DirAccess.remove_absolute(folder)
