extends GutTest
## LW-160c2 (docs/modules/economy.md, 18.10): CANCELAR a coleta e SALVAR NO MEIO. `request_cancel_activity` apaga a atividade SEM entregar nada e sem mexer no nó (idempotente: sem atividade é sucesso sem efeito) e permite uma partida nova. Salvar no meio e carregar retoma a atividade, e terminar entrega UMA vez só (o segundo `finish` é `ECON_NO_ACTIVITY`); a ida e volta do save mantém os mesmos bytes. Economia REAL (data/economy), pela porta do módulo (`with_module`, passos de 1 minuto).
## A partida está em `test_gather_start.gd` e o fim em `test_gather_finish.gd`.

const START: int = 1000
const WOOD: String = ResourceRig.WOOD
const TIER: String = ResourceRig.TIER
const WOOD_MINUTES: int = 10
const WOOD_YIELD: int = 3
const REGROW_MINUTES: int = 60

var _rigs: Array[ResourceRig] = []


func after_each() -> void:
	for rig: ResourceRig in _rigs:
		rig.release()
	_rigs.clear()


func _track(rig: ResourceRig) -> ResourceRig:
	_rigs.append(rig)
	return rig


## Os campos da atividade que a ida e volta do save mantém (o `remaining_minutes` depende do relógio de quem pergunta).
func _kept(activity: ActivityReplies.ActivityQuery) -> Array:
	return [activity.active, activity.kind, activity.target_id, activity.started_minute, activity.ends_minute, activity.tier_id, activity.quantity]


func test_cancel_ends_the_activity_without_delivering_and_allows_a_new_start() -> void:
	var rig: ResourceRig = _track(ResourceRig.with_module(START))
	var seen: Array[SimEvent] = rig.listen_gathered()
	var player: int = rig.gather_start()
	var stock: int = rig.module.peek_resource_node(WOOD).stock
	rig.runner.run_steps(WOOD_MINUTES)
	var cancelled: Result = rig.module.request_cancel_activity(player)
	assert_true(cancelled.ok, cancelled.message)
	assert_false(rig.module.peek_activity(player).active, "`peek_activity` vazio")
	assert_eq([rig.held(player, "wood"), rig.held(player, rig.tool_good())], [0, 1], "nada foi entregue e a ferramenta continua")
	var node: ResourceNodeReplies.ResourceNodeQuery = rig.module.peek_resource_node(WOOD)
	assert_eq([node.opened, node.stock], [true, stock], "o nó continua aberto e intacto")
	assert_eq(rig.module.request_finish_gather(player).result.code, EconomyCodes.NO_ACTIVITY, "cancelada não entrega depois")
	assert_true(rig.module.request_start_gather(player, WOOD, TIER).result.ok, "uma partida nova é possível")
	rig.runner.run_steps(1)
	assert_eq(seen.size(), 0, "cancelar não publica")
	assert_true(rig.module.peek_goods_conservation().ok)


func test_cancel_without_activity_is_a_success_without_effect_and_does_not_touch_the_node() -> void:
	var rig: ResourceRig = _track(ResourceRig.with_module(START))
	var player: int = rig.open_player()
	var bytes: String = rig.module_bytes()
	var hash_before: String = rig.runner.world.state_hash()
	assert_true(rig.module.request_cancel_activity(player).ok, "dono sem atividade")
	assert_true(rig.module.request_cancel_activity(999).ok, "dono que nem existe")
	assert_eq(rig.module_bytes(), bytes, "nada mudou")
	assert_eq(rig.runner.world.state_hash(), hash_before)
	assert_false(rig.module.peek_resource_node(WOOD).opened, "o nó continua NÃO ABERTO")


func test_saving_in_the_middle_and_finishing_delivers_once_and_the_round_trip_keeps_the_bytes() -> void:
	var first: ResourceRig = _track(ResourceRig.with_module(START))
	var player: int = first.gather_start()
	var activity: ActivityReplies.ActivityQuery = first.module.peek_activity(player)
	var block: Dictionary = first.module.serialize()
	var bytes: String = first.module_bytes()
	var second: ResourceRig = _track(ResourceRig.with_module(START + WOOD_MINUTES, block))
	var seen: Array[SimEvent] = second.listen_gathered()
	var reloaded: ActivityReplies.ActivityQuery = second.module.peek_activity(player)
	assert_eq(_kept(reloaded), _kept(activity), "a atividade voltou igual")
	assert_eq(reloaded.remaining_minutes, 0, "e o relógio novo está no minuto do fim")
	assert_eq(second.module_bytes(), bytes, "a ida e volta do save mantém os mesmos bytes")
	var done: ActivityReplies.GatherResult = second.module.request_finish_gather(player)
	assert_true(done.result.ok, done.result.message)
	assert_eq(done.quantity, WOOD_YIELD)
	assert_eq(second.module.request_finish_gather(player).result.code, EconomyCodes.NO_ACTIVITY, "o segundo é recusado")
	second.runner.run_steps(1)
	assert_eq(seen.size(), 1, "o evento sai uma vez")
	assert_eq(second.held(player, "wood"), WOOD_YIELD, "entregue uma vez só")
	assert_true(second.module.peek_goods_conservation().ok)


func test_a_huge_yield_is_capped_at_the_full_stock_and_the_saved_activity_reloads() -> void:
	var small_stock: int = 7
	var first: ResourceRig = _track(ResourceRig.with_module(START))
	var node: ResourceNodeDef = ResourceNodeBook.definition_in(first.definitions, WOOD)
	node.max_stock = small_stock
	node.yield_units = ResourceNodeLoader.MAX_UNITS
	var tier: GatherTierDef = first.definitions.gather_tiers[0]
	tier.yield_bp = GatherTierLoader.MAX_YIELD_BP
	assert_gt(IntMath.floor_div(node.yield_units * tier.yield_bp, Gathering.BASIS_POINTS), ResourceNodeLoader.MAX_UNITS, "sem o limite a conta passaria do teto que o save aceita")
	var player: int = first.open_player()
	var started: ActivityReplies.ActivityResult = first.module.request_start_gather(player, WOOD, tier.id)
	assert_true(started.result.ok, started.result.message)
	assert_eq(first.module.peek_activity(player).quantity, small_stock, "a quantidade guardada é o estoque cheio do nó")
	var second: ResourceRig = _track(ResourceRig.with_module(START + node.duration_minutes, first.module.serialize()))
	assert_eq(second.module.peek_activity(player).quantity, small_stock, "salvar e carregar essa atividade funciona")
	var done: ActivityReplies.GatherResult = second.module.request_finish_gather(player)
	assert_true(done.result.ok, done.result.message)
	assert_eq(done.quantity, small_stock, "entrega o estoque inteiro, nunca mais")


func test_cancel_does_not_materialize_the_node() -> void:
	var rig: ResourceRig = _track(ResourceRig.with_module(START))
	var player: int = rig.gather_start()
	assert_true(rig.move(rig.node_owner(WOOD), rig.market_id(), "wood", 10).ok, "o nó perde 10: há regeneração por gravar")
	rig.runner.run_steps(2 * REGROW_MINUTES)
	var before: Dictionary = rig.module.serialize()
	assert_true(rig.module.request_cancel_activity(player).ok)
	var after: Dictionary = rig.module.serialize()
	assert_eq(after["goods"], before["goods"], "cancelar não materializa a regeneração")
	assert_eq(after["resource_nodes"], before["resource_nodes"], "nem mexe no relógio do nó")
	assert_false(after.has("activities"), "só a atividade saiu do save")
