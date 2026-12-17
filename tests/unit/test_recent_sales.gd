extends GutTest
## O preço que cai nas vendas repetidas de peça (E1-2; direção aprovada por Arthur em 14/12/2026): o mercado com regra paga menos a cada compra recente do mesmo tipo, até o piso, e se recupera por dia; sem regra nada se conta e nada entra no save.

const RefillTest = preload("res://tests/unit/test_market_refill.gd")
const SETTLEMENT_A: String = "test_settlement_a"
const SETTLEMENT_B: String = "test_settlement_b"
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


var _rigs: Array[SaleRig] = []


func after_each() -> void:
	for rig: SaleRig in _rigs:
		rig.release()
	_rigs.clear()


func _sale_rig() -> SaleRig:
	var rig: SaleRig = SaleRig.build(5000)
	_rigs.append(rig)
	return rig


func _renewal(settlement_id: String, drop_bp: int = 2000, floor_bp: int = 5000, recovery: int = 1) -> MarketRenewal:
	var rules: Array[MarketRenewal.Rule] = [MarketRenewal.Rule.new(settlement_id, 3000, 2, drop_bp, floor_bp, recovery)]
	return MarketRenewal.new(rules)


func _game(renewal: MarketRenewal) -> Array:
	var setup: EconomySetup = EconomySetup.from_dir(EconomySetup.DEFAULT_DIR)
	setup.definitions.market_renewal = renewal
	setup.definitions.production_sites = []
	setup.definitions.service_posts = []
	var module: EconomyModule = EconomyModule.new(false, setup.definitions)
	var runner: SimulationRunner = SimulationRunner.new(1, 0)
	assert_true(runner.register_module("economy", module).ok)
	runner.start_new_game()
	return [module, runner]


func _market_of(state: EconomyState, settlement_id: String) -> int:
	return state.markets.market_of(settlement_id)


func test_the_price_of_a_piece_falls_with_recent_sales_down_to_the_floor_and_recovers() -> void:
	var rig: SaleRig = _sale_rig()
	var state: EconomyState = rig.state()
	state.recent_sales = RecentSalesBook.new(_renewal(state.markets.settlement_of(rig.market)), state.markets)
	var paid: Array[int] = []
	for item_id: int in [SaleRig.ITEM, 7002, 7003, 7004]:
		if item_id != SaleRig.ITEM:
			rig.port.add_item(item_id, rig.player, SaleRig.VALUE)
		var quoted: int = rig.quote(item_id).paid
		var sold: SaleReplies.SellResult = rig.sell(item_id)
		assert_true(sold.result.ok, sold.result.message)
		assert_eq(sold.paid, quoted, "a cotação mostra o que a venda paga")
		paid.append(sold.paid)
	assert_eq(paid, [87, 69, 52, 43] as Array[int], "87 cheio, depois 80%, 60% e o piso de 50%")
	assert_eq([state.recent_sales.recent_of(rig.market, ""), state.recent_sales.factor_bp(rig.market, "")], [4, 5000])
	rig.port.add_item(7005, rig.player, SaleRig.VALUE)
	var balance: int = rig.balance(rig.player)
	assert_eq(rig.quote(7005).paid, 43, "metade de 87, arredondada para baixo")
	assert_eq(rig.balance(rig.player), balance, "cotar não paga")
	rig.craft.res.runner.run_days(3)
	assert_eq([state.recent_sales.recent_of(rig.market, ""), state.recent_sales.factor_bp(rig.market, "")], [1, 8000])
	assert_eq(rig.quote(7005).paid, 69, "80% de 87")


func test_each_piece_type_has_its_own_price_and_a_market_without_a_rule_keeps_the_full_price() -> void:
	var game: Array = _game(_renewal(SETTLEMENT_A))
	var state: EconomyState = (game[0] as EconomyModule)._state
	var a: int = _market_of(state, SETTLEMENT_A)
	var b: int = _market_of(state, SETTLEMENT_B)
	state.recent_sales.note(a, SWORD)
	state.recent_sales.note(b, SWORD)
	assert_eq([state.recent_sales.factor_bp(a, SWORD), state.recent_sales.factor_bp(a, ARMOR), state.recent_sales.factor_bp(b, SWORD)], [8000, 10000, 10000])
	assert_eq(state.recent_sales.recent_of(b, SWORD), 0, "sem regra nem se conta")


func test_the_piece_type_goes_from_the_sale_port_to_the_price_and_a_refused_sale_does_not_count() -> void:
	var rig: SaleRig = _sale_rig()
	var state: EconomyState = rig.state()
	state.recent_sales = RecentSalesBook.new(_renewal(state.markets.settlement_of(rig.market)), state.markets)
	var port: TypedPort = TypedPort.new()
	port.types = {7001: SWORD, 7002: ARMOR}
	rig.module.set_item_sale_port(port)
	assert_true(rig.sell(7001).result.ok)
	assert_eq([state.recent_sales.recent_of(rig.market, SWORD), state.recent_sales.recent_of(rig.market, ARMOR)], [1, 0])
	assert_eq(rig.quote(7002).paid, SaleRig.PAID, "a espada vendida não baixa o preço da armadura")
	assert_true(state.ledger.burn(rig.market, state.ledger.balance_of(rig.market), Ledger.REASON_TRADE).ok)
	assert_false(rig.sell(7002).result.ok, "sem caixa não há venda")
	assert_eq(state.recent_sales.recent_of(rig.market, ARMOR), 0)


func test_recent_sales_are_saved_an_older_save_loads_and_a_broken_line_is_refused() -> void:
	var game: Array = _game(_renewal(SETTLEMENT_A))
	var module: EconomyModule = game[0]
	var a: int = _market_of(module._state, SETTLEMENT_A)
	var old_block: Dictionary = module.serialize()
	assert_false(old_block.has("recent_item_sales"))
	module._state.recent_sales.note(a, SWORD)
	var block: Dictionary = module.serialize()
	assert_eq(block.get("recent_item_sales"), {str(a): {SWORD: 1}})
	var loaded: EconomyModule = _game(_renewal(SETTLEMENT_A))[0]
	assert_true(loaded.on_load(JSON.parse_string(JSON.stringify(block, "", true, true))).ok)
	assert_eq(loaded._state.recent_sales.recent_of(a, SWORD), 1)
	assert_true(loaded.on_load(old_block).ok, "save sem a chave nova carrega")
	assert_eq(loaded._state.recent_sales.recent_of(a, SWORD), 0)
	assert_true(loaded.on_load(block).ok)
	var broken: Dictionary = block.duplicate(true)
	for bad: Dictionary in [{}, {str(a): {}}, {str(a): {SWORD: 0}}, {"0" + str(a): {SWORD: 1}}, {str(a): {SWORD: 1000001}}]:
		broken["recent_item_sales"] = bad
		assert_false(loaded.on_load(broken).ok, str(bad))
	assert_eq(loaded._state.recent_sales.recent_of(a, SWORD), 1, "carga recusada não mexe no estado")
	var turned_off: EconomyModule = _game(MarketRenewal.new())[0]
	assert_true(turned_off.on_load(block).ok)
	assert_false(turned_off.serialize().has("recent_item_sales"), "com a regra desligada a memória não fica no save")


func test_the_loader_accepts_the_price_drop_fields_and_keeps_them_optional() -> void:
	var plain: Dictionary = {"id": "r", "settlement_id": SETTLEMENT_A, "cash_cap": 3000, "period_days": 2}
	var full: Dictionary = plain.duplicate()
	full.merge({"item_drop_bp": 1000, "item_floor_bp": 3000, "item_recovery_per_day": 2})
	var loaded: MarketRenewalLoader.LoadResult = MarketRenewalLoader.from_tables({"market_renewal": [full]}, "res://x")
	assert_true(loaded.result.ok, loaded.result.message)
	var rule: MarketRenewal.Rule = loaded.renewal.rule_of(SETTLEMENT_A)
	assert_eq([rule.item_drop_bp, rule.item_floor_bp, rule.item_recovery_per_day], [1000, 3000, 2])
	var bare: MarketRenewal.Rule = MarketRenewalLoader.from_tables({"market_renewal": [plain]}, "res://x").renewal.rule_of(SETTLEMENT_A)
	assert_eq(bare.item_drop_bp, 0, "sem os campos não há queda")
	var bad: Dictionary = full.duplicate()
	bad["item_drop_bp"] = 10001
	assert_false(MarketRenewalLoader.from_tables({"market_renewal": [bad]}, "res://x").result.ok)


func test_a_save_recorded_by_main_loads_and_sales_from_then_on_are_remembered() -> void:
	var decoded: DecodedSave = JsonSaveCodec.new().decode(Marshalls.base64_to_raw(RefillTest.MAIN_SAVE_BASE64))
	assert_true(decoded.result.ok, decoded.result.message)
	var setup: EconomySetup = EconomySetup.from_dir(EconomySetup.DEFAULT_DIR)
	setup.definitions.market_renewal = _renewal(SETTLEMENT_A)
	setup.definitions.buyback_params = BuybackParamsLoader.load_dir(EconomySetup.DEFAULT_DIR).params
	var module: EconomyModule = EconomyModule.new(false, setup.definitions)
	var runner: SimulationRunner = SimulationRunner.new(1)
	assert_true(runner.register_module("economy", module).ok)
	var loaded: Result = runner.load_game(decoded.payload)
	assert_true(loaded.ok, loaded.message)
	var seller: int = runner.world.context.ids.next_id()
	assert_true(module.request_open_owner(seller, "player").ok)
	var port: SaleRig.PortDouble = SaleRig.PortDouble.new()
	port.add_item(SaleRig.ITEM, seller, SaleRig.VALUE)
	module.set_item_sale_port(port)
	var a: int = _market_of(module._state, SETTLEMENT_A)
	var sold: SaleReplies.SellResult = module.request_sell_item(a, seller, SaleRig.ITEM)
	assert_true(sold.result.ok, sold.result.message)
	assert_eq(module._state.recent_sales.recent_of(a, ""), 1)
	assert_true(module.serialize().has("recent_item_sales"))
