extends GutTest
## LW-160c2 e P55 (docs/modules/economy.md, 18.10): PARAR a coleta e SALVAR NO MEIO. `request_cancel_activity` entrega a parte cumprida; a regeneração é gravada e o resto fica no nó (idempotente: sem atividade é sucesso sem efeito) e permite uma partida nova. Salvar no meio e carregar retoma a atividade, e terminar entrega UMA vez só (o segundo `finish` é `ECON_NO_ACTIVITY`); a ida e volta do save mantém os mesmos bytes. Economia REAL (data/economy), pela porta do módulo (`with_module`, passos de 1 minuto).
## A partida está em `test_gather_start.gd` e o fim em `test_gather_finish.gd`.

const START: int = 1000
const WOOD: String = ResourceRig.WOOD
const TIER: String = ResourceRig.TIER
const WOOD_MINUTES: int = 9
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


func _stop(rig: ResourceRig, player: int, carried: int = 0) -> ActivityReplies.CancelResult:
	return rig.module.request_cancel_activity(player, carried) as ActivityReplies.CancelResult


func test_cancel_at_the_end_brings_the_whole_part_without_the_event_and_allows_a_new_start() -> void:
	var rig: ResourceRig = _track(ResourceRig.with_module(START))
	var seen: Array[SimEvent] = rig.listen_gathered()
	var player: int = rig.gather_start()
	var stock: int = rig.module.peek_resource_node(WOOD).stock
	rig.runner.run_steps(WOOD_MINUTES)
	var cancelled: ActivityReplies.CancelResult = _stop(rig, player)
	assert_true(cancelled.ok, cancelled.message)
	assert_eq([cancelled.quantity, cancelled.good_id], [WOOD_YIELD, "wood"], "quem para fica sabendo quanto veio")
	assert_false(rig.module.peek_activity(player).active, "`peek_activity` vazio")
	assert_eq([rig.held(player, "wood"), rig.held(player, rig.tool_good())], [WOOD_YIELD, 1], "entrou a parte cumprida e a ferramenta continua")
	assert_eq(rig.module.peek_resource_node(WOOD).stock, stock - WOOD_YIELD, "o que entrou saiu do nó")
	assert_eq(rig.module.request_finish_gather(player).result.code, EconomyCodes.NO_ACTIVITY, "parada não entrega de novo")
	assert_true(rig.module.request_start_gather(player, WOOD, TIER).result.ok, "uma partida nova é possível")
	rig.runner.run_steps(1)
	assert_eq(seen.size(), 0, "parar não publica: a habilidade só sobe na conclusão inteira")
	assert_true(rig.module.peek_goods_conservation().ok)


## Madeira do Aprendiz: 3 unidades em 9 minutos; a parte é o piso da fração cumprida, e o que se consulta é o que entra.
func test_the_part_is_the_floor_of_the_elapsed_fraction_and_zero_at_the_start() -> void:
	for step: Array in [[0, 0], [2, 0], [3, 1], [5, 1], [6, 2], [8, 2], [20, 3]]:
		var rig: ResourceRig = _track(ResourceRig.with_module(START))
		var player: int = rig.gather_start()
		rig.runner.run_steps(step[0])
		assert_eq(rig.module.peek_gather_part(player), step[1], "consulta no minuto %d" % step[0])
		var cancelled: ActivityReplies.CancelResult = _stop(rig, player)
		assert_eq([cancelled.ok, cancelled.quantity, rig.held(player, "wood")], [true, step[1], step[1]], "parada no minuto %d" % step[0])


func test_the_part_stops_at_the_backpack_and_at_the_node_and_the_rest_stays() -> void:
	var rig: ResourceRig = _track(ResourceRig.with_module(START))
	var player: int = rig.gather_start()
	var goods: GoodsStore = rig.module._state.goods
	var all_but_one: int = goods.capacity_of(player) - goods.weight_of(player) - goods.weight_per_unit("wood")
	var stock: int = rig.module.peek_resource_node(WOOD).stock
	rig.runner.run_steps(WOOD_MINUTES)
	assert_eq(rig.module.peek_gather_part(player, all_but_one), 1, "as peças carregadas contam no que cabe")
	assert_eq(_stop(rig, player, all_but_one).quantity, 1)
	assert_eq([rig.held(player, "wood"), rig.module.peek_resource_node(WOOD).stock], [1, stock - 1])
	var empty: ResourceRig = _track(ResourceRig.with_module(START))
	var other: int = empty.gather_start()
	assert_true(empty.move(empty.node_owner(WOOD), empty.market_id(), "wood", empty.held(empty.node_owner(WOOD), "wood")).ok, "o nó esvazia")
	empty.runner.run_steps(WOOD_MINUTES)
	var nothing: ActivityReplies.CancelResult = _stop(empty, other)
	assert_eq([nothing.ok, nothing.quantity, empty.held(other, "wood")], [true, 0, 0])
	assert_false(empty.module.peek_activity(other).active)
	assert_true(empty.module.peek_goods_conservation().ok)


func test_stopping_again_and_again_never_yields_more_than_finishing() -> void:
	var rig: ResourceRig = _track(ResourceRig.with_module(START))
	var player: int = rig.gather_start()
	rig.runner.run_steps(5)
	assert_eq(_stop(rig, player).quantity, 1)
	var twice: ActivityReplies.CancelResult = _stop(rig, player)
	assert_eq([twice.ok, twice.quantity, twice.good_id], [true, 0, ""], "parar sem coleta não entrega")
	assert_true(rig.module.request_start_gather(player, WOOD, TIER).result.ok)
	rig.runner.run_steps(WOOD_MINUTES - 5)
	assert_eq(_stop(rig, player).quantity, 1)
	assert_eq(rig.held(player, "wood"), 2, "em 9 minutos aos pedaços vieram 2; inteiros seriam 3")


func test_saving_in_the_middle_and_stopping_after_the_load_brings_the_part_once() -> void:
	var first: ResourceRig = _track(ResourceRig.with_module(START))
	var player: int = first.gather_start()
	first.runner.run_steps(5)
	var second: ResourceRig = _track(ResourceRig.with_module(START + 5, first.module.serialize()))
	assert_eq(_stop(second, player).quantity, 1)
	assert_eq(second.held(player, "wood"), 1)
	assert_false(second.module.serialize().has("activities"))
	assert_true(second.module.peek_goods_conservation().ok)


func test_stopping_a_craft_still_brings_nothing() -> void:
	var rig: CraftRig = CraftRig.build()
	_track(rig.res)
	assert_true(rig.start().result.ok)
	rig.res.runner.run_steps(CraftRig.MINUTES)
	var cancelled: ActivityReplies.CancelResult = rig.module.request_cancel_activity(rig.player) as ActivityReplies.CancelResult
	assert_eq([cancelled.ok, cancelled.quantity, cancelled.good_id], [true, 0, ""])
	assert_eq([rig.held(), rig.forged_total()], [CraftRig.HELD, 0])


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


## O estoque GUARDADO do dono do nó (sem a reposição projetada).
func _raw_wood(rig: ResourceRig) -> int:
	for row: Dictionary in rig.module.peek_inventory(rig.node_owner(WOOD)).rows:
		if row["good_id"] == "wood":
			return row["quantity"]
	return 0


func test_cancel_materializes_the_regrowth_and_moves_only_the_done_part() -> void:
	var rig: ResourceRig = _track(ResourceRig.with_module(START))
	var player: int = rig.gather_start()
	assert_true(rig.move(rig.node_owner(WOOD), rig.market_id(), "wood", 10).ok, "o nó perde 10: há regeneração por gravar")
	rig.runner.run_steps(2 * REGROW_MINUTES)
	var stock: int = rig.module.peek_resource_node(WOOD).stock
	assert_lt(_raw_wood(rig), stock, "há reposição que ainda não entrou no estoque guardado")
	assert_eq(_stop(rig, player).quantity, WOOD_YIELD)
	assert_eq(_raw_wood(rig), stock - WOOD_YIELD, "a reposição foi gravada antes de sair a parte")
	assert_eq(rig.module.peek_resource_node(WOOD).stock, stock - WOOD_YIELD, "regenerou e saiu só a parte")
	assert_false(rig.module.serialize().has("activities"), "a atividade saiu do save")
	assert_true(rig.module.peek_goods_conservation().ok)
