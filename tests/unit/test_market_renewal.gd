extends GutTest
## PROVA da economia híbrida (autorizada por Arthur em 11/12/2026, desligada por padrão): o mercado que tem regra renova caixa e estoque, paga menos a cada peça recente e nada disso existe sem a tabela.

const SaleRig = preload("res://tests/unit/support/sale_rig.gd")
const SETTLEMENT_A: String = "test_settlement_a"
const SETTLEMENT_B: String = "test_settlement_b"
const METAL: String = "metal"
const CASH_CAP: int = 3000
const METAL_FLOOR: int = 10
const SWORD: String = "item_sword"
const ARMOR: String = "item_armor_light"


## Porta que, como o adaptador real, diz o tipo de cada peça.
class TypedPort:
	extends ItemSalePort

	var types: Dictionary[int, String] = {}

	func can_take(_owner_id: int, item_id: int) -> ItemSalePort.CanTakeResult:
		return ItemSalePort.CanTakeResult.new(Result.success(), SaleRig.VALUE, types[item_id])

	func take(_owner_id: int, _market_id: int, item_id: int) -> Result:
		types.erase(item_id)
		return Result.success()


func _renewal(settlement_id: String = SETTLEMENT_A, drop_bp: int = 2000, floor_bp: int = 5000, recovery: int = 1) -> MarketRenewal:
	var rules: Array[MarketRenewal.Rule] = [MarketRenewal.Rule.new(settlement_id, CASH_CAP, 2, drop_bp, floor_bp, recovery)]
	var restocks: Array[MarketRenewal.Restock] = [MarketRenewal.Restock.new(settlement_id, METAL, METAL_FLOOR)]
	return MarketRenewal.new(rules, restocks)


## Só o módulo da economia, com os dados REAIS e a renovação pedida, sem locais nem postos: nada além da renovação mexe no caixa.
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


## Deixa o mercado com `cash` moedas e `metal` de metal, por saídas registradas.
func _drain(state: EconomyState, market_id: int, cash: int, metal: int) -> void:
	assert_true(state.ledger.burn(market_id, state.ledger.balance_of(market_id) - cash, Ledger.REASON_TRADE).ok)
	var held: int = state.goods.quantity_of(market_id, METAL)
	if held > metal:
		assert_true(state.goods.destroy(market_id, METAL, held - metal, GoodsStore.REASON_CONSUMED).ok)


func test_the_game_data_does_not_turn_the_renewal_on() -> void:
	var loaded: MarketRenewalLoader.LoadResult = MarketRenewalLoader.load_dir()
	assert_true(loaded.result.ok, loaded.result.message)
	assert_true(loaded.renewal.is_empty(), "a prova fica desligada: data/economy não tem as tabelas")
	var setup: EconomySetup = EconomySetup.from_dir(EconomySetup.DEFAULT_DIR)
	assert_true(setup.definitions.market_renewal.is_empty())


func test_without_a_rule_nothing_is_created_and_nothing_new_is_saved() -> void:
	var game: Array = _game(MarketRenewal.new())
	var module: EconomyModule = game[0]
	var market: int = _market_of(module._state, SETTLEMENT_A)
	_drain(module._state, market, 100, 2)
	(game[1] as SimulationRunner).run_days(4)
	assert_eq([module._state.ledger.balance_of(market), module._state.goods.quantity_of(market, METAL)], [100, 2])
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
	assert_eq([state.ledger.balance_of(a), state.goods.quantity_of(a, METAL)], [100, 2], "dia 1: fora do período de 2")
	runner.run_days(1)
	assert_eq([state.ledger.balance_of(a), state.goods.quantity_of(a, METAL)], [CASH_CAP, METAL_FLOOR])
	assert_eq(state.markets.ref_stock_of(a, METAL), METAL_FLOOR, "a reposição vem ANTES de o mercado recalcular o preço")
	assert_eq([state.ledger.balance_of(b), state.goods.quantity_of(b, METAL)], [100, 2], "B não tem regra")
	assert_eq(state.ledger.total_created() - created_before, CASH_CAP - 100, "só o que faltava nasce no livro")
	assert_true(JSON.stringify(module.serialize()).contains(Ledger.REASON_EXTERNAL_TRADE))
	assert_true(state.ledger.mint(a, 500, Ledger.REASON_GAME_START).ok)
	runner.run_days(2)
	assert_eq(state.ledger.balance_of(a), CASH_CAP + 500, "acima do teto não se soma nem se tira")
	var other: Array = _game(_renewal())
	assert_true((other[0] as EconomyModule).on_load(module.serialize()).ok, "o save fecha as contas com a moeda criada")


func test_the_price_of_a_piece_falls_with_recent_sales_down_to_the_floor_and_recovers() -> void:
	var rig: SaleRig = SaleRig.build(5000)
	var state: EconomyState = rig.state()
	state.renewal = ExternalTradeBook.new(_renewal(state.markets.settlement_of(rig.market)), state.ledger, state.goods, state.markets)
	var paid: Array[int] = []
	for item_id: int in [SaleRig.ITEM, 7002, 7003, 7004]:
		if item_id != SaleRig.ITEM:
			rig.port.add_item(item_id, rig.player, SaleRig.VALUE)
		var quoted: int = rig.quote(item_id).paid
		var sold: SaleReplies.SellResult = rig.sell(item_id)
		assert_true(sold.result.ok, sold.result.message)
		assert_eq(sold.paid, quoted, "a cotação mostra o que a venda paga")
		paid.append(sold.paid)
	var balance_after: int = state.ledger.balance_of(rig.player)
	assert_eq(paid, [87, 69, 52, 43] as Array[int], "87 cheio, depois 80%, 60% e o piso de 50%")
	assert_eq(state.renewal.recent_purchases_of(rig.market, ""), 4)
	assert_eq(state.renewal.item_factor_bp(rig.market, ""), 5000, "não passa do piso")
	rig.port.add_item(7005, rig.player, SaleRig.VALUE)
	assert_eq(rig.quote(7005).paid, 43, "metade de 87, arredondada para baixo")
	assert_eq(state.ledger.balance_of(rig.player), balance_after, "cotar não paga")
	rig.craft.res.runner.run_days(3)
	assert_eq([state.renewal.recent_purchases_of(rig.market, ""), state.renewal.item_factor_bp(rig.market, "")], [1, 8000])
	assert_eq(rig.quote(7005).paid, 69, "80% de 87")


func test_each_piece_type_has_its_own_price_and_a_market_without_a_rule_keeps_the_full_price() -> void:
	var game: Array = _game(_renewal())
	var state: EconomyState = (game[0] as EconomyModule)._state
	var a: int = _market_of(state, SETTLEMENT_A)
	var b: int = _market_of(state, SETTLEMENT_B)
	state.renewal.note_item_bought(a, "item_sword")
	state.renewal.note_item_bought(b, "item_sword")
	assert_eq([state.renewal.item_factor_bp(a, "item_sword"), state.renewal.item_factor_bp(a, "item_armor"), state.renewal.item_factor_bp(b, "item_sword")], [8000, 10000, 10000])
	assert_eq(state.renewal.recent_purchases_of(b, "item_sword"), 0, "sem regra nem se conta")


func test_recent_sales_are_saved_an_old_save_loads_and_a_broken_line_is_refused() -> void:
	var game: Array = _game(_renewal())
	var module: EconomyModule = game[0]
	var a: int = _market_of(module._state, SETTLEMENT_A)
	var old_block: Dictionary = module.serialize()
	assert_false(old_block.has("external_trade"))
	module._state.renewal.note_item_bought(a, "item_sword")
	var block: Dictionary = module.serialize()
	assert_eq(block.get("external_trade"), {str(a): {"item_sword": 1}})
	var loaded: EconomyModule = _game(_renewal())[0]
	assert_true(loaded.on_load(JSON.parse_string(JSON.stringify(block, "", true, true))).ok)
	assert_eq(loaded._state.renewal.recent_purchases_of(a, "item_sword"), 1)
	assert_true(loaded.on_load(old_block).ok, "save sem a chave nova carrega")
	assert_eq(loaded._state.renewal.recent_purchases_of(a, "item_sword"), 0)
	var broken: Dictionary = block.duplicate(true)
	broken["external_trade"] = {str(a): {"item_sword": 0}}
	assert_true(loaded.on_load(block).ok)
	for bad: Dictionary in [{str(a): {"item_sword": 0}}, {"0" + str(a): {"item_sword": 1}}, {str(a): {"item_sword": 1000001}}]:
		broken["external_trade"] = bad
		assert_false(loaded.on_load(broken).ok, str(bad))
	assert_eq(loaded._state.renewal.recent_purchases_of(a, "item_sword"), 1, "carga recusada não mexe no estado")
	var turned_off: EconomyModule = _game(MarketRenewal.new())[0]
	assert_true(turned_off.on_load(block).ok)
	assert_false(turned_off.serialize().has("external_trade"), "com a regra desligada a memória não fica no save")


func test_the_loader_refuses_a_floor_without_a_rule_and_a_repeated_settlement() -> void:
	var rule: Dictionary = {"id": "r", "settlement_id": SETTLEMENT_A, "cash_cap": CASH_CAP, "period_days": 2, "item_drop_bp": 2000, "item_floor_bp": 5000, "item_recovery_per_day": 1}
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
	var rules: Array[MarketRenewal.Rule] = [MarketRenewal.Rule.new(SETTLEMENT_A, CASH_CAP, 2, 0, 0, 0)]
	assert_false(MarketRenewalLoader.check_references(MarketRenewal.new(rules, typo), targets).ok, "bem que o mercado não negocia")


func test_the_restock_never_removes_stock_and_stops_at_the_market_capacity() -> void:
	var rules: Array[MarketRenewal.Rule] = [MarketRenewal.Rule.new(SETTLEMENT_A, CASH_CAP, 2, 0, 0, 0)]
	var huge: Array[MarketRenewal.Restock] = [MarketRenewal.Restock.new(SETTLEMENT_A, METAL, 1000000)]
	var game: Array = _game(MarketRenewal.new(rules, huge))
	var state: EconomyState = (game[0] as EconomyModule)._state
	var a: int = _market_of(state, SETTLEMENT_A)
	var before: int = state.goods.quantity_of(a, METAL)
	(game[1] as SimulationRunner).run_days(2)
	var full: int = state.goods.quantity_of(a, METAL)
	assert_gt(full, before)
	assert_true(state.goods.weight_of(a) <= state.goods.capacity_of(a), "não passa da capacidade")
	var small: Array = _game(_renewal())
	var other: EconomyState = (small[0] as EconomyModule)._state
	var market: int = _market_of(other, SETTLEMENT_A)
	assert_true(other.goods.create(market, METAL, METAL_FLOOR, GoodsStore.REASON_GAME_START).ok)
	var above: int = other.goods.quantity_of(market, METAL)
	(small[1] as SimulationRunner).run_days(2)
	assert_eq(other.goods.quantity_of(market, METAL), above, "acima do piso nada muda")


func test_the_piece_type_goes_from_the_sale_port_to_the_price_and_a_refused_sale_does_not_count() -> void:
	var rig: SaleRig = SaleRig.build(5000)
	var state: EconomyState = rig.state()
	state.renewal = ExternalTradeBook.new(_renewal(state.markets.settlement_of(rig.market)), state.ledger, state.goods, state.markets)
	var port: TypedPort = TypedPort.new()
	port.types = {7001: SWORD, 7002: ARMOR}
	rig.module.set_item_sale_port(port)
	assert_true(rig.sell(7001).result.ok)
	assert_eq([state.renewal.recent_purchases_of(rig.market, SWORD), state.renewal.recent_purchases_of(rig.market, ARMOR)], [1, 0])
	assert_eq(rig.quote(7002).paid, SaleRig.PAID, "a espada vendida não baixa o preço da armadura")
	assert_true(state.ledger.burn(rig.market, state.ledger.balance_of(rig.market), Ledger.REASON_TRADE).ok)
	assert_false(rig.sell(7002).result.ok, "sem caixa não há venda")
	assert_eq(state.renewal.recent_purchases_of(rig.market, ARMOR), 0)


func test_the_real_sale_adapter_tells_the_economy_which_piece_it_is() -> void:
	var terrain: TerrainLoader.LoadResult = TerrainLoader.load_dir("res://tests/fixtures/world/terrain_ok")
	var setup: CharacterSetup = CharacterSetup.from_dir()
	var module: CharacterModule = CharacterModule.new(terrain.terrain, setup.skills, setup.items)
	var runner: SimulationRunner = SimulationRunner.new(1, 1000)
	assert_true(runner.register_module(GameModules.CHARACTER_NAME, module).ok)
	runner.start_new_game()
	var actor: int = module.request_spawn().actor_id
	var adapter: ItemSaleAdapter = ItemSaleAdapter.new(module)
	for def_id: String in [SWORD, ARMOR]:
		var item: int = module.request_create_item(actor, def_id, 30).item_id
		assert_eq(adapter.can_take(actor, item).item_def_id, def_id)
	runner.finish()
