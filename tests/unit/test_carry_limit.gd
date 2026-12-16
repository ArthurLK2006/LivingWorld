extends GutTest
## O limite de carga é DURO e conta PEÇAS e BENS somados (docs/modules/character.md, E1, "Limite duro (decisão 23)") na compra e na coleta do jogador, pelo jogo REAL e pela ponte.
## O jogador nasce com o kit (peças) e a conta aberta; pesos e capacidade vêm dos dados e as contas são deste teste.

const WORLD_DIR: String = "res://data/world"
const SETTLEMENT: String = "test_settlement_a"
const WOOD: String = "wood"
const BREAD: String = "bread"
## A ferramenta que o nó de madeira pede (S6b: machado nível 1; o bem genérico `tool` já não coleta madeira).
const TOOL: String = "axe_stone"
const WOOD_POI: String = "poi_wood_a"
const BUY: String = BridgePlayerEconomyReplies.SIDE_BUY
const BESIDE_M: float = 2.0
const MAX_STEPS: int = 200

var _places: Array[Place]
var _host: SimulationHostNode
var _app: GameAppNode
var _bridge: SimBridge
var _actor_id: int = 0
var _market_id: int = 0


func before_all() -> void:
	var terrain: TerrainLoader.LoadResult = TerrainLoader.load_dir(WORLD_DIR)
	assert_true(terrain.result.ok, terrain.result.message)
	var settlements: SettlementLoader.LoadResult = SettlementLoader.load_dir(WORLD_DIR, terrain.terrain)
	assert_true(settlements.result.ok, settlements.result.message)
	_places = settlements.places


func before_each() -> void:
	_host = SimulationHostNode.new()
	_app = GameAppNode.new()
	_app.bind_host(_host)
	_app.start_default_game(_host)
	_bridge = _app.peek_bridge()
	var spawned: BridgeReplies.SpawnCharacterReply = _bridge.request_spawn_character()
	assert_true(spawned.result.ok, spawned.result.message)
	_actor_id = spawned.actor_id
	assert_true(_bridge.request_open_player_account(_actor_id).ok)
	_market_id = _host.economy.peek_market_of(SETTLEMENT).market_id


func after_each() -> void:
	_app.free()
	if _host.runner != null:
		_host.runner.finish()
	_host.free()


func test_buying_up_to_the_exact_total_limit_passes_and_one_more_is_refused() -> void:
	_go_to_market()
	assert_gt(_pieces_weight(), 0, "Pré-condição: o kit pesa.")
	var unit: int = _weight_of(WOOD)
	assert_eq(_free_total() % unit, 0, "Pré-condição dos dados: o espaço que sobra é múltiplo do peso da lenha.")
	var exact: int = IntMath.floor_div(_free_total(), unit)
	var one_over: EconomyReplies.QuoteQuery = _host.economy.peek_quote(_actor_id, _market_id, WOOD, exact + 1, BUY)
	assert_true(one_over.result.ok and one_over.total <= _player().funds, "Pré-condição: há estoque e dinheiro para uma a mais.")
	_assert_refused_without_change(WOOD, exact + 1)
	var bought: BridgePlayerEconomyReplies.PlayerTradeReply = _buy(WOOD, exact)
	assert_true(bought.result.ok, "O limite exato passa: %s" % bought.result.message)
	assert_eq(_total(), _player().capacity, "Bens mais peças enchem a capacidade.")
	_assert_refused_without_change(BREAD, 1)
	# O limite só barra o que ENTRA: vender continua valendo no limite e acima dele.
	_give(BREAD, 5)
	assert_gt(_total(), _player().capacity, "Cenário: acima do limite (a transferência de teste não olha as peças).")
	var funds: int = _player().funds
	var sold: BridgePlayerEconomyReplies.PlayerTradeReply = _bridge.request_trade(_actor_id, _market_id, WOOD, 1, BridgePlayerEconomyReplies.SIDE_SELL)
	assert_true(sold.result.ok, "Vender passa acima do limite: %s" % sold.result.message)
	assert_gt(_player().funds, funds, "E paga.")


func test_gathering_delivers_only_what_fits_the_total_and_refuses_the_start_when_nothing_fits() -> void:
	_go_to_wood()
	_give(TOOL, 1)
	var unit: int = _weight_of(WOOD)
	_leave_free(2 * unit - 1)
	var held: int = _owned(WOOD)
	var started: BridgePlayerGatheringReplies.StartReply = _bridge.request_start_gather(_actor_id, WOOD_POI)
	assert_true(started.result.ok, started.result.message)
	_advance_to(started.ends_minute)
	var finished: BridgePlayerGatheringReplies.FinishReply = _bridge.request_finish_gather(_actor_id)
	assert_true(finished.result.ok, finished.result.message)
	assert_eq(finished.quantity, 1, "O rendimento é maior, mas só uma lenha cabe no total.")
	assert_eq(_owned(WOOD), held + 1)
	assert_eq(_free_total(), unit - 1, "O total ficou dentro da capacidade.")
	var refused: BridgePlayerGatheringReplies.StartReply = _bridge.request_start_gather(_actor_id, WOOD_POI)
	assert_eq([refused.result.ok, refused.result.code, refused.text_key], [false, EconomyCodes.CAPACITY_EXCEEDED, "gather.too_heavy"], "Nada cabe: o início é recusado.")
	assert_false(_host.economy.peek_activity(_actor_id).active, "Nenhuma coleta começou.")


func test_the_finish_is_refused_when_nothing_fits_the_total_and_the_activity_stays() -> void:
	_go_to_wood()
	_give(TOOL, 1)
	var started: BridgePlayerGatheringReplies.StartReply = _bridge.request_start_gather(_actor_id, WOOD_POI)
	assert_true(started.result.ok, started.result.message)
	_leave_free(_weight_of(WOOD) - 1)
	_advance_to(started.ends_minute)
	var goods: Array[Dictionary] = _player().goods
	var finished: BridgePlayerGatheringReplies.FinishReply = _bridge.request_finish_gather(_actor_id)
	assert_eq([finished.result.ok, finished.result.code, finished.quantity, finished.text_key], [false, EconomyCodes.CAPACITY_EXCEEDED, 0, "gather.too_heavy"])
	assert_eq(_player().goods, goods, "Nada entrou na mochila.")
	assert_true(_host.economy.peek_activity(_actor_id).active, "A coleta continua.")


func test_equipping_keeps_the_total_and_both_screens_show_the_backpack_total() -> void:
	_give(WOOD, 3)
	var total: int = _total()
	var backpack: BridgePlayerEquipmentReplies.InventoryViewReply = _bridge.peek_inventory_view(_actor_id)
	assert_eq(backpack.total_weight, total, "A mochila soma bens e peças, sem contar duas vezes.")
	_assert_screens_show(total)
	var equipped: BridgePlayerEquipmentReplies.EquipReply = _bridge.request_equip(_actor_id, backpack.items[0].item_id)
	assert_true(equipped.result.ok, equipped.result.message)
	assert_eq(_bridge.peek_inventory_view(_actor_id).total_weight, total, "Equipar não muda o total.")
	_assert_screens_show(total)
	assert_true(_bridge.request_unequip(_actor_id, equipped.slot).result.ok)
	assert_eq(_bridge.peek_inventory_view(_actor_id).total_weight, total, "Guardar não muda o total.")
	_assert_screens_show(total)


## As linhas de peso do mercado e da coleta vêm destes modelos; `weight` da resposta da economia segue sendo só o dos bens.
func _assert_screens_show(total: int) -> void:
	var market: MarketViewModel = MarketViewModel.new()
	assert_true(market.refresh(_bridge, _actor_id, _market_id))
	var gathering: GatherViewModel = GatherViewModel.new()
	assert_true(gathering.refresh(_bridge, _actor_id))
	assert_eq([market.weight(), gathering.weight()], [total, total], "Mercado e coleta mostram o total da mochila.")
	assert_eq([market.capacity(), gathering.capacity()], [_player().capacity, _player().capacity])
	assert_eq(_player().weight, total - _pieces_weight(), "`weight` continua sendo o peso dos bens.")


func _assert_refused_without_change(good_id: String, quantity: int) -> void:
	var before: Array = _snapshot(good_id)
	var refused: BridgePlayerEconomyReplies.PlayerTradeReply = _buy(good_id, quantity)
	assert_eq([refused.result.ok, refused.result.code, refused.text_key], [false, EconomyCodes.CAPACITY_EXCEEDED, "economy.trade.too_heavy"], "%d de %s passa do limite." % [quantity, good_id])
	assert_eq(_snapshot(good_id), before, "Dinheiro, bens, estoque e caixa do mercado não mudam.")


func _snapshot(good_id: String) -> Array:
	return [_player().funds, _player().goods, _host.economy.peek_stock(_market_id, good_id).value, _host.economy.peek_balance(_market_id).balance]


## O peso das peças (o `character` as guarda; a economia não as conhece).
func _pieces_weight() -> int:
	return _host.character.peek_inventory(_actor_id).total_weight


func _player() -> BridgePlayerEconomyReplies.PlayerEconomyReply:
	var reply: BridgePlayerEconomyReplies.PlayerEconomyReply = _bridge.peek_player_economy(_actor_id)
	assert_true(reply.result.ok, reply.result.message)
	return reply


func _total() -> int:
	return _player().weight + _pieces_weight()


func _free_total() -> int:
	return _player().capacity - _total()


func _owned(good_id: String) -> int:
	for row: Dictionary in _player().goods:
		if row["good_id"] == good_id:
			return int(row["quantity"])
	return 0


func _weight_of(good_id: String) -> int:
	return _host.economy.peek_good(good_id).weight


func _buy(good_id: String, quantity: int) -> BridgePlayerEconomyReplies.PlayerTradeReply:
	return _bridge.request_trade(_actor_id, _market_id, good_id, quantity, BUY)


## Passa bens do mercado para a mochila pelo comando genérico (que não olha as peças): só prepara o cenário.
func _give(good_id: String, quantity: int) -> void:
	if quantity > 0:
		var moved: Result = _host.economy.request_transfer_goods(_market_id, _actor_id, good_id, quantity)
		assert_true(moved.ok, moved.message)


## Enche a mochila com lenha e pão até sobrar exatamente `room` de peso no TOTAL.
func _leave_free(room: int) -> void:
	assert_eq(_weight_of(BREAD), 1, "Pré-condição dos dados: o pão pesa 1.")
	_give(WOOD, IntMath.floor_div(_free_total() - room, _weight_of(WOOD)))
	_give(BREAD, _free_total() - room)
	assert_eq(_free_total(), room, "Cenário: sobra o espaço pedido.")


## A primeira posição dos dados de onde a ponte alcança o mercado do povoado.
func _go_to_market() -> void:
	for place: Place in _places:
		assert_true(_bridge.request_report_position(_actor_id, place.position, 0.0).ok)
		if _bridge.peek_market_in_reach(_actor_id).market_id == _market_id:
			return
	assert_true(false, "Há um local de onde o mercado do povoado é alcançável.")


func _go_to_wood() -> void:
	for point: PointOfInterest in _host.interaction.peek_points():
		if point.id == WOOD_POI:
			assert_true(_bridge.request_report_position(_actor_id, point.position + Vector3(-BESIDE_M, 0.0, 0.0), 0.0).ok)
			return
	assert_true(false, "O ponto %s existe nos dados reais." % WOOD_POI)


func _advance_to(minute: int) -> void:
	for step: int in MAX_STEPS:
		if _host.runner.world.context.clock.total_minutes() >= minute:
			return
		_host.runner.run_steps(1)
	assert_true(false, "O relógio chegou ao minuto %d." % minute)
